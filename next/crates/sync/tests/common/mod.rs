//! A server in memory and devices that sync with it, for the tests of `fittin_sync`.
#![allow(dead_code)]

#[path = "../../../store/tests/common/mod.rs"]
mod store;

use std::collections::{BTreeMap, BTreeSet};

use fittin_store::Store;
use fittin_sync::{Account, Call, Step, SyncError, answer, conflicts, next, open};
use fittin_sync_protocol::{
    Answer, BEHIND, Device as Name, Event, News, Placed, Push, Refused, SeenDevice, Trouble,
};
use serde_json::{Map, Value};
pub use store::*;

/// The list of events of one account, as `backend/` keeps it in PostgreSQL.
#[derive(Debug, Default)]
pub struct Server {
    pub events: Vec<Placed>,
    /// The most events in one answer; 0 is all.
    pub page: usize,
    /// Events it does not take.
    pub refuses: BTreeSet<String>,
}

impl Server {
    pub fn answer(&mut self, call: &Call) -> (u32, Vec<u8>) {
        assert_eq!(call.path, "/v2/sync");
        let push: Push = serde_json::from_str(&call.body).unwrap();
        let after = push.after as usize;
        if after > self.events.len() {
            return (409, serde_json::to_vec(&Trouble { code: BEHIND.into() }).unwrap());
        }
        let sent: BTreeMap<String, Event> =
            push.events.iter().map(|event| (event.id.clone(), event.clone())).collect();
        let mut refused = Vec::new();
        for event in push.events {
            assert!(event.base <= self.events.len() as u64);
            if self.refuses.contains(&event.id) {
                refused.push(Refused { id: event.id, why: "too_large".into() });
            } else if self.events.iter().all(|known| known.event.id != event.id) {
                self.events.push(Placed { seq: self.events.len() as u64 + 1, event });
            }
        }
        let page = if self.page == 0 { usize::MAX } else { self.page };
        let news: Vec<News> = self
            .events
            .iter()
            .skip(after)
            .take(page)
            .map(|placed| match sent.get(&placed.event.id) {
                Some(sent) if *sent == placed.event => {
                    News::Own { seq: placed.seq, id: placed.event.id.clone() }
                }
                _ => News::Event(placed.clone()),
            })
            .collect();
        let upto = (after + news.len()) as u64;
        let more = upto < self.events.len() as u64;
        let devices = vec![SeenDevice { id: push.device.id, name: push.device.name, seen_at: 1 }];
        let answer = Answer { after: push.after, events: news, upto, more, refused, devices };
        (200, serde_json::to_vec(&answer).unwrap())
    }

    /// What was said about something, in order.
    pub fn about(&self, kind: &str) -> Vec<&Placed> {
        self.events.iter().filter(|placed| placed.event.kind.word() == kind).collect()
    }
}

pub fn account() -> Account {
    Account { id: "u1".into(), email: "lifter@example.com".into() }
}

pub fn named(id: &str) -> Name {
    Name { id: id.into(), name: format!("phone {id}") }
}

pub struct Device {
    pub store: Store,
    pub now: i64,
    /// A file with everything, written some time ago.
    pub file: Option<Map<String, Value>>,
    /// How often such a file took the place of everything.
    pub replaced: u32,
}

impl Device {
    /// A device where somebody has just signed in.
    pub fn new(id: &str) -> Self {
        let mut device = Self::signed_out();
        assert_eq!(open(&mut device.store, &account(), &named(id)).unwrap(), None);
        device
    }

    pub fn signed_out() -> Self {
        Self { store: Store::open_in_memory().unwrap(), now: 1_000, file: None, replaced: 0 }
    }

    /// One question and its answer.
    pub fn step(&mut self, server: &mut Server) -> Result<Step, SyncError> {
        self.now += 1;
        let call = next(&mut self.store, self.now)?;
        let (status, body) = server.answer(&call);
        answer(&mut self.store, status, &body, self.now)
    }

    /// Syncs to the end. Says whether anything new came.
    pub fn sync(&mut self, server: &mut Server) -> bool {
        let mut changed = false;
        for _ in 0..500 {
            let step = self.step(server).unwrap();
            changed |= step.changed;
            if !step.more {
                assert_eq!(self.store.sync_counts().unwrap().waiting, 0);
                return changed;
            }
        }
        panic!("it never ends");
    }

    /// Everything of the lifter on this device, also what is kept beside.
    pub fn everything(&self) -> Value {
        let mut all = self.store.everything().unwrap();
        // Plans of the app and settings of the device are not in the account.
        all.remove("plan_templates");
        if let Some(Value::Array(settings)) = all.get_mut("settings") {
            settings.retain(|row| row["key"] != "language");
            settings.iter_mut().for_each(|row| drop(row["updated_at_ms"].take()));
            settings.sort_by_key(|row| row["key"].to_string());
        }
        for table in [
            "exercises",
            "gyms",
            "palettes",
            "measurements",
            "cardio_records",
            "cardio_activities",
            "programs",
            "runs",
            "run_changes",
            "workouts",
            "workout_commands",
        ] {
            let Some(Value::Array(rows)) = all.get_mut(table) else { panic!("no table {table}") };
            let documents = !["programs", "run_changes", "workouts", "workout_commands", "runs"]
                .contains(&table);
            if documents {
                // Made and deleted before the account heard of it: nobody else needs to know.
                // A workout or a record can name one of the others.
                if !["exercises", "gyms", "cardio_activities"].contains(&table) {
                    rows.retain(|row| row["deleted"] == 0);
                }
                // Saved again without a change is not told either.
                rows.iter_mut().for_each(|row| drop(row["updated_at_ms"].take()));
            }
            for row in rows.iter_mut() {
                // Not used for what is read as a document.
                if !["programs", "run_changes", "workouts", "workout_commands"].contains(&table) {
                    row.as_object_mut().unwrap().remove("rev");
                }
            }
            rows.sort_by_key(Value::to_string);
        }
        let sets = self.store.workouts_beside().unwrap();
        all.insert("beside in workouts".into(), format!("{sets:?}").into());
        let beside = self.store.documents_beside().unwrap();
        let beside = beside.iter().map(|(kind, key, doc)| (kind.word(), key, doc));
        all.insert("beside".into(), serde_json::json!(beside.collect::<Vec<_>>()));
        Value::Object(all)
    }

    pub fn conflicts(&self) -> fittin_sync::Conflicts {
        conflicts(&self.store).unwrap()
    }
}
