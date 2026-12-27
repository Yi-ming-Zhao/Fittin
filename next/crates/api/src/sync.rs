//! The account: what `fittin_sync` found, in words and numbers the app can show, and what
//! the lifter chose about it.

use std::collections::BTreeMap;

use fittin_core::GymDoc;
use fittin_plan::program::{Program, Role};
use fittin_session::merge::{Beside, Wrote};
use fittin_session::{Change, Command, On, Workout};
use fittin_store::StoreError;
use fittin_store::aside::can_be_account;
use fittin_sync::{Account, Choice, Kind, SyncError};
use fittin_sync_protocol::Device;
use fittin_sync_protocol::docs::Version;
use serde_json::{Value, json};

use crate::agent::Assistant;
use crate::convert::{bad, done, ms};
use crate::numbers::timed;
use crate::wire::{
    AccountDevice, AccountOwner, AccountView, Conflict, ConflictAbout, ConflictShows,
    ConflictVersion, ConflictWorkout, Failure, OtherAccount, Response, ServerCall, Synced,
};
use crate::{Core, Shown};

/// The version that counts for now.
const NOW: &str = "now";
const MAX_EMAIL: usize = 320;
const MAX_ID: usize = 120;
const MAX_NAME: usize = 80;

impl From<SyncError> for Failure {
    fn from(error: SyncError) -> Self {
        match error {
            SyncError::Store(error) => error.into(),
            error => bad(error.to_string()),
        }
    }
}

/// The devices of the account by their ids.
struct Devices {
    names: BTreeMap<String, String>,
    this: String,
}

/// A conflict as it is shown, and what choosing each of its versions means.
struct Found {
    shown: Conflict,
    kind: Kind,
    key: String,
    item: String,
    /// For every version of `shown`.
    means: Vec<Means>,
}

enum Means {
    Stay,
    Document(Value),
    Written(Beside),
}

/// "Garage" → "Garage (2)", with room for it.
fn second(name: &str) -> String {
    let start: String = name.chars().take(40).collect();
    format!("{} (2)", start.trim_end())
}

/// A copy of a document under a new id, so that both are there. Its key and its body.
fn copy(kind: Kind, body: &Value, new_id: &str) -> Option<(String, Value)> {
    let mut body = body.clone();
    let doc = body.get_mut("doc")?;
    let renamed = |of: &Value| of.as_str().map(|name| Value::String(second(name)));
    let key = match kind {
        Kind::Gym => format!("gym:{new_id}"),
        Kind::Exercise => format!("user-exercise:{new_id}"),
        Kind::Palette => format!("user-palette:{new_id}"),
        Kind::Program => format!("user-program:{new_id}"),
        Kind::CardioActivity => format!("user-cardio:{new_id}"),
        _ => return None,
    };
    match kind {
        Kind::Exercise | Kind::CardioActivity => {
            for name in doc.get_mut("names")?.as_object_mut()?.values_mut() {
                if name.as_str().is_some_and(|name| !name.is_empty()) {
                    *name = renamed(name)?;
                }
            }
        }
        Kind::Program => {
            let name = renamed(&doc["name"]["text"])?;
            doc["name"] = json!({ "text": name });
            body["name"] = name;
        }
        _ => doc["name"] = renamed(&doc["name"])?,
    }
    if kind != Kind::Gym {
        body["doc"]["id"] = key.clone().into();
    }
    Some((key, body))
}

fn deleted(body: &Value) -> bool {
    body.get("deleted").is_some_and(|deleted| *deleted != 0)
}

impl Core {
    pub(crate) fn account(&mut self) -> Result<AccountView, Failure> {
        let state = fittin_sync::state(&self.store)?;
        if state.is_some() {
            let now = self.now_ms();
            fittin_sync::gather(&mut self.store, now)?;
        }
        let counts = self.store.sync_counts()?;
        let devices = self.store.sync_devices()?.into_iter().map(|(id, name, at)| AccountDevice {
            this_device: state.as_ref().is_some_and(|state| state.device == id),
            id,
            name,
            synced_at: ms(at),
        });
        Ok(AccountView {
            devices: devices.collect(),
            synced_at: state.as_ref().and_then(|state| state.synced_at_ms).map(ms),
            waiting_workouts: counts.waiting_workouts as u32,
            waiting_changes: counts.waiting_changes as u32,
            refused: counts.refused as u32,
            unread: counts.unread as u32,
            needs_update: state.as_ref().is_some_and(|state| state.needs_update),
            conflicts: self.found_conflicts()?.len() as u32,
            owner: state
                .map(|state| AccountOwner { id: state.account.id, email: state.account.email }),
        })
    }

    /// Makes the data on this device that of `account`, unless it is somebody else's. Data
    /// of nobody becomes theirs when they have none here. Otherwise their own comes back, and
    /// that of nobody is kept in a backup.
    pub(crate) fn open_account(
        &mut self,
        account: &AccountOwner,
        device: &str,
        device_name: &str,
    ) -> Result<Response, Failure> {
        can_be_opened(account, device)?;
        if fittin_sync::state(&self.store)?.is_none() && self.store.has_aside(&account.id)? {
            self.write_live()?;
            let in_a_backup = self.backup_before_taking()?;
            self.store.bring_back(&account.id, !in_a_backup)?;
            self.forget_who_was_here();
        }
        let name = device_name.trim().chars().take(MAX_NAME).collect();
        let device = Device { id: device.to_string(), name };
        let opened = Account { id: account.id.clone(), email: account.email.clone() };
        Ok(match fittin_sync::open(&mut self.store, &opened, &device)? {
            None => Response::Account(self.account()?),
            Some(owner) => {
                let now = self.now_ms();
                fittin_sync::gather(&mut self.store, now)?;
                let counts = self.store.sync_counts()?;
                Response::OtherAccount(OtherAccount {
                    email: owner.email,
                    workouts: self.store.finished_workouts()?.len() as u32,
                    waiting_workouts: counts.waiting_workouts as u32,
                    waiting_changes: counts.waiting_changes as u32,
                })
            }
        })
    }

    /// Puts the data of whoever was signed in before aside, and goes on with that of
    /// `account`.
    pub(crate) fn switch_account(
        &mut self,
        account: &AccountOwner,
        device: &str,
        device_name: &str,
    ) -> Result<Response, Failure> {
        can_be_opened(account, device)?;
        let owner = fittin_sync::state(&self.store)?.map(|state| state.account.id);
        if let Some(owner) = owner.filter(|owner| *owner != account.id) {
            self.write_live()?;
            self.store.change_owner(&owner, &account.id)?;
            self.forget_who_was_here();
        }
        self.open_account(account, device, device_name)
    }

    /// What is in memory is of the one whose data was here.
    fn forget_who_was_here(&mut self) {
        (self.live, self.upload) = (None, None);
        self.assistant = Assistant::default();
    }

    pub(crate) fn sync_call(&mut self) -> Result<ServerCall, Failure> {
        let now = self.now_ms();
        let call = fittin_sync::next(&mut self.store, now)?;
        Ok(ServerCall { path: call.path.to_string(), body: call.body })
    }

    pub(crate) fn sync_answer(&mut self, status: u32, body: &str) -> Result<Synced, Failure> {
        let now = self.now_ms();
        let step = fittin_sync::answer(&mut self.store, status, body.as_bytes(), now)?;
        Ok(Synced { more: step.more, changed: step.changed })
    }

    pub(crate) fn conflicts(&self) -> Result<Vec<Conflict>, Failure> {
        Ok(self.found_conflicts()?.into_iter().map(|found| found.shown).collect())
    }

    fn found_conflicts(&self) -> Result<Vec<Found>, Failure> {
        let all = fittin_sync::conflicts(&self.store)?;
        if all.documents.is_empty() && all.workouts.is_empty() {
            return Ok(Vec::new());
        }
        let shown = self.shown()?;
        let devices = Devices {
            names: self.store.sync_devices()?.into_iter().map(|(id, name, _)| (id, name)).collect(),
            this: fittin_sync::state(&self.store)?.map(|state| state.device).unwrap_or_default(),
        };
        let mut found = Vec::new();
        // The versions of one set are one conflict, from however many devices.
        let mut sets: BTreeMap<(String, String), Vec<Beside>> = BTreeMap::new();
        for (workout, beside) in all.workouts {
            sets.entry((workout, beside.name())).or_default().push(beside);
        }
        for ((id, item), beside) in sets {
            let Some(workout) = self.store.workout_now(&id)? else { continue };
            found.push(self.written_twice(&workout, item, beside, &shown, &devices)?);
        }
        let started = |found: &Found| match &found.shown.about {
            ConflictAbout::Set { workout, .. } | ConflictAbout::Note { workout, .. } => {
                workout.started_at
            }
            _ => 0.0,
        };
        found.sort_by(|a, b| started(b).total_cmp(&started(a)));
        for (kind, key, doc) in all.documents {
            let Some(head) = doc.head else { continue };
            found.extend(self.changed_twice(kind, key, head, doc.beside, &shown, &devices)?);
        }
        Ok(found)
    }

    fn written_twice(
        &self,
        workout: &Workout,
        item: String,
        beside: Vec<Beside>,
        shown: &Shown,
        devices: &Devices,
    ) -> Result<Found, Failure> {
        let of = ConflictWorkout {
            id: workout.id.clone(),
            title: self.title_of(workout, shown)?,
            started_at: ms(workout.started_at),
        };
        let shows = |wrote: &Wrote| match wrote {
            Wrote::Set { entry, done: set, .. } => ConflictShows::Set {
                done: done(*set),
                timed: workout.entry(entry).is_some_and(timed),
            },
            Wrote::Note(text) => ConflictShows::Note { text: text.clone() },
        };
        let first = &beside[0];
        let entry_of = |id: &str| workout.entries.iter().find(|entry| entry.id == id);
        let (about, now) = match (&first.on, &first.wrote) {
            (On::Set(id), Wrote::Set { exercise, number, role, .. }) => {
                let now = workout.set(id).and_then(|(entry, set)| Some((entry, set.done?)));
                let now = now.map(|(entry, set)| ConflictShows::Set {
                    done: done(set),
                    timed: timed(entry),
                });
                let about = ConflictAbout::Set {
                    workout: of,
                    exercise: shown.title(exercise),
                    number: *number,
                    warm_up: *role == Role::Warmup,
                };
                (about, now)
            }
            (on, _) => {
                let (entry, note) = match on {
                    On::Workout => (None, workout.note.as_str()),
                    On::Entry(id) => {
                        let entry = entry_of(id);
                        (entry, entry.map_or("", |entry| entry.note.as_str()))
                    }
                    On::Set(id) => match workout.set(id) {
                        Some((entry, set)) => (Some(entry), set.note.as_str()),
                        None => (None, ""),
                    },
                };
                let exercise = entry.map(|entry| shown.title(&entry.exercise));
                let now = (!note.is_empty()).then(|| ConflictShows::Note { text: note.into() });
                (ConflictAbout::Note { workout: of, exercise }, now)
            }
        };
        let mut versions = vec![ConflictVersion {
            id: NOW.into(),
            device: None,
            this_device: false,
            at: None,
            shows: now.unwrap_or(ConflictShows::Nothing),
        }];
        versions.extend(beside.iter().map(|beside| ConflictVersion {
            id: beside.seq.to_string(),
            device: devices.names.get(&beside.device).cloned(),
            this_device: devices.this == beside.device,
            at: Some(ms(beside.at)),
            shows: shows(&beside.wrote),
        }));
        // With nothing there, taking the other one keeps all there is.
        let both = versions[0].shows != ConflictShows::Nothing;
        let mut means = vec![Means::Stay];
        means.extend(beside.into_iter().map(Means::Written));
        let id = format!("workout:{}:{item}", workout.id);
        let shown = Conflict { id, about, versions, both };
        Ok(Found { shown, kind: Kind::Workout, key: workout.id.clone(), item, means })
    }

    /// `None` when a newer app changed something this one does not show.
    fn changed_twice(
        &self,
        kind: Kind,
        key: String,
        head: Version,
        beside: Vec<Version>,
        shown: &Shown,
        devices: &Devices,
    ) -> Result<Option<Found>, Failure> {
        let mut versions = Vec::new();
        for version in [&head].into_iter().chain(&beside) {
            versions.push(ConflictVersion {
                id: if version.seq == head.seq { NOW.into() } else { version.seq.to_string() },
                device: devices.names.get(&version.device).cloned(),
                this_device: devices.this == version.device,
                at: Some(ms(version.at)),
                shows: self.document(kind, &version.body, shown)?,
            });
        }
        let name = versions.iter().find_map(|version| match &version.shows {
            ConflictShows::Program { name, .. }
            | ConflictShows::Exercise { name }
            | ConflictShows::Gym { name, .. }
            | ConflictShows::Palette { name, .. }
            | ConflictShows::Activity { name } => Some(name.clone()),
            ConflictShows::Cardio { card, .. } => Some(card.name.clone()),
            _ => None,
        });
        let name = name.unwrap_or_default();
        let at = versions.iter().find_map(|version| match &version.shows {
            ConflictShows::Measurement { at, .. } => Some(*at),
            ConflictShows::Cardio { card, .. } => Some(card.at),
            _ => None,
        });
        let at = at.unwrap_or_default();
        let about = match kind {
            Kind::ActiveRun => ConflictAbout::ActiveProgram,
            Kind::Program => ConflictAbout::Program { name },
            Kind::Exercise => ConflictAbout::Exercise { name },
            Kind::Gym => ConflictAbout::Gym { name },
            Kind::Palette => ConflictAbout::Palette { name },
            Kind::Measurement => ConflictAbout::Measurement { at },
            Kind::CardioRecord => ConflictAbout::Cardio { name, at },
            Kind::CardioActivity => ConflictAbout::Activity { name },
            _ => return Ok(None),
        };
        // One is trained with, and the lifter weighed or ran once.
        let one = matches!(kind, Kind::ActiveRun | Kind::Measurement | Kind::CardioRecord);
        let both = !one && versions.iter().all(|version| version.shows != ConflictShows::Nothing);
        let mut means = vec![Means::Stay];
        means.extend(beside.into_iter().map(|version| Means::Document(version.body)));
        let id = format!("{}:{key}", kind.word());
        let shown = Conflict { id, about, versions, both };
        Ok(Some(Found { shown, kind, key, item: String::new(), means }))
    }

    fn document(&self, kind: Kind, body: &Value, shown: &Shown) -> Result<ConflictShows, Failure> {
        if deleted(body) {
            return Ok(ConflictShows::Nothing);
        }
        let doc = || body.get("doc").cloned().unwrap_or_default();
        let unreadable = |error: serde_json::Error| Failure::from(StoreError::from(error));
        Ok(match kind {
            Kind::ActiveRun => {
                let id = body.get("run").and_then(Value::as_str).unwrap_or_default();
                let run = self.store.run(id)?;
                let program = match run {
                    Some(run) => self.store.program(&run.program_id, run.program_version)?,
                    None => None,
                };
                let name = program.map(|program| program.name.in_language(&shown.language).into());
                name.map_or(ConflictShows::Nothing, |name| ConflictShows::ActiveProgram { name })
            }
            Kind::Program => {
                let program: Program = serde_json::from_value(doc()).map_err(unreadable)?;
                let weeks = program.blocks.iter().flat_map(|block| &block.weeks);
                ConflictShows::Program {
                    name: program.name.in_language(&shown.language).to_string(),
                    weeks: weeks.clone().count() as u32,
                    days: weeks.map(|week| week.days.len()).max().unwrap_or(0) as u32,
                }
            }
            Kind::Exercise => {
                let exercise: fittin_library::Exercise =
                    serde_json::from_value(doc()).map_err(unreadable)?;
                ConflictShows::Exercise {
                    name: exercise.names.in_language(&shown.language).to_string(),
                }
            }
            Kind::Gym => {
                let gym: GymDoc = serde_json::from_value(doc()).map_err(unreadable)?;
                let bars = gym
                    .items
                    .values()
                    .filter(|item| matches!(item.how, fittin_core::How::Plates { .. }));
                ConflictShows::Gym {
                    name: gym.name.clone(),
                    bars: bars.map(|bar| bar.name.clone()).collect(),
                }
            }
            Kind::Palette => {
                let palette: fittin_look::Palette =
                    serde_json::from_value(doc()).map_err(unreadable)?;
                ConflictShows::Palette {
                    name: palette.name,
                    colors: palette.colors.values().map(ToString::to_string).collect(),
                }
            }
            Kind::Measurement => {
                let doc = serde_json::from_value(doc()).map_err(unreadable)?;
                self.measurement_beside(&doc)?
            }
            Kind::CardioRecord => {
                let record: fittin_cardio::Record =
                    serde_json::from_value(doc()).map_err(unreadable)?;
                ConflictShows::Cardio {
                    card: self.activities()?.card(&record),
                    note: record.note.clone(),
                }
            }
            Kind::CardioActivity => {
                let activity: fittin_cardio::Activity =
                    serde_json::from_value(doc()).map_err(unreadable)?;
                ConflictShows::Activity {
                    name: activity.names.in_language(&shown.language).to_string(),
                }
            }
            _ => ConflictShows::Nothing,
        })
    }

    /// The lifter chose the version `keep` of a conflict; with `both` the one that counts
    /// stays too. A conflict that is gone, because somebody chose on another device, is
    /// nothing to complain about.
    pub(crate) fn settle(
        &mut self,
        id: &str,
        keep: &str,
        both: bool,
        new_id: &str,
    ) -> Result<(), Failure> {
        let found = self.found_conflicts()?;
        let Some(found) = found.into_iter().find(|found| found.shown.id == id) else {
            return Ok(());
        };
        let Found { shown, kind, key, item, means } = found;
        let at = shown.versions.iter().position(|version| version.id == keep);
        let Some(means) = at.and_then(|at| means.into_iter().nth(at)) else {
            return Err(bad(format!("{id} has no version {keep}")));
        };
        if both && (!shown.both || new_id.is_empty()) {
            return Err(bad(format!("not both versions of {id} can be kept")));
        }
        let now = self.now_ms();
        let copied;
        let choice = match &means {
            Means::Stay => Choice::Stay,
            Means::Written(beside) => {
                let Some(workout) = self.store.workout_now(&key)? else { return Ok(()) };
                let changes = write_again(&workout, beside, both, new_id);
                let id = format!("settle:{new_id}");
                self.store.push_command(&key, &Command { id, at: now, changes })?;
                Choice::Stay
            }
            Means::Document(body) if both => {
                copied = copy(kind, body, new_id)
                    .ok_or_else(|| bad(format!("{id} cannot be copied")))?;
                Choice::Add { key: &copied.0, body: &copied.1 }
            }
            Means::Document(body) => Choice::Take(body),
        };
        fittin_sync::settle(&mut self.store, kind, &key, &item, choice, now)?;
        Ok(())
    }

    /// The account was deleted, or the lifter keeps this device out of it from now on. All
    /// data stays, and belongs to nobody.
    pub(crate) fn leave_account(&mut self) -> Result<AccountView, Failure> {
        let now = self.now_ms();
        fittin_sync::leave(&mut self.store, now)?;
        self.account()
    }
}

/// Refused before anything is changed.
fn can_be_opened(account: &AccountOwner, device: &str) -> Result<(), Failure> {
    let fits = |text: &str, most: usize| !text.is_empty() && text.chars().count() <= most;
    if !can_be_account(&account.id)
        || !fits(&account.id, MAX_ID)
        || !fits(&account.email, MAX_EMAIL)
        || !fits(device, MAX_ID)
    {
        return Err(bad("an account needs an id and an e-mail address, a device an id"));
    }
    Ok(())
}

/// The changes that put what another device wrote into the workout: in its place, or beside
/// what is there.
fn write_again(workout: &Workout, beside: &Beside, both: bool, new_id: &str) -> Vec<Change> {
    let (entry, exercise, role, performed) = match &beside.wrote {
        Wrote::Note(text) => return vec![note_again(workout, &beside.on, text, both)],
        Wrote::Set { entry, exercise, role, done, .. } => (entry, exercise, *role, *done),
    };
    let fits = |entry: &&fittin_session::Entry| entry.exercise.id == exercise.id;
    if let On::Set(id) = &beside.on
        && !both
        && workout.set(id).is_some_and(|(entry, _)| fits(&entry))
    {
        return vec![Change::Record { set: id.clone(), done: performed }];
    }
    let same = workout.entries.iter().find(|there| there.id == *entry).filter(fits);
    let entry = same.or_else(|| workout.entries.iter().find(fits));
    let mut changes = Vec::new();
    let (to, after) = match entry {
        Some(entry) => {
            // After the set it was meant for, or after the last of its kind.
            let own = match &beside.on {
                On::Set(id) => entry.sets.iter().find(|set| set.id == *id),
                _ => None,
            };
            let last = entry.sets.iter().rfind(|set| set.role == role);
            (entry.id.clone(), own.or(last).map(|set| set.id.clone()))
        }
        // Its exercise was taken out of the workout: it comes back with this set.
        None => {
            let to = format!("e:{new_id}");
            let after = workout.entries.last().map(|entry| entry.id.clone());
            let exercise = exercise.clone();
            changes.push(Change::AddEntry { entry: to.clone(), after, exercise });
            (to, None)
        }
    };
    let set = format!("s:{new_id}");
    let (weight, reps) = (performed.weight, Some(performed.reps));
    changes.push(Change::AddSet { entry: to, set: set.clone(), after, role, weight, reps });
    changes.push(Change::Record { set, done: performed });
    changes
}

/// A note about something that is gone goes to the workout.
fn note_again(workout: &Workout, on: &On, text: &str, both: bool) -> Change {
    let there = match on {
        On::Workout => Some(&workout.note),
        On::Entry(id) => workout.entry(id).map(|entry| &entry.note),
        On::Set(id) => workout.set(id).map(|(_, set)| &set.note),
    };
    let (on, now, both) = match there {
        Some(now) => (on.clone(), now, both),
        None => (On::Workout, &workout.note, true),
    };
    let text = if both && !now.is_empty() { format!("{now}\n{text}") } else { text.to_string() };
    Change::Note { on, text }
}
