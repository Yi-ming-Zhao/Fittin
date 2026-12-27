//! What the account needs of the database: what is new here, and a place for what comes from
//! elsewhere. The rules are in `fittin-sync`, `fittin-sync-protocol` and
//! `fittin_session::merge`; this is only their SQL.
//!
//! Everything happens in one transaction ([`Syncing`]): an answer of the server is taken in
//! whole or not at all, so a kill in the middle changes nothing.

use std::collections::BTreeMap;

pub use fittin_session::merge::Beside;
use fittin_session::merge::{Placed as PlacedCommand, held, keep_beside};
use fittin_session::{Command, Start};
use fittin_sync_protocol::docs::Doc;
use fittin_sync_protocol::{Event, Kind, Placed};
use rusqlite::{OptionalExtension, Transaction, params};
use serde_json::{Map, Value, json};

use crate::workouts::{load, write_summary};
use crate::{Result, Store, StoreError, known};

/// Tables of documents: an id, the document, when it was saved, whether it is deleted, and
/// for some a time that puts them in order.
///
/// Photos are not among them: the pictures stay on the device, and a photo without its picture
/// is of no use to the others.
const TABLES: [(Kind, &str, Option<&str>); 6] = [
    (Kind::Exercise, "exercises", None),
    (Kind::Gym, "gyms", None),
    (Kind::Palette, "palettes", Some("created_at_ms")),
    (Kind::Measurement, "measurements", Some("at_ms")),
    (Kind::CardioActivity, "cardio_activities", Some("at_ms")),
    (Kind::CardioRecord, "cardio_records", Some("at_ms")),
];

/// The kinds of documents, in the order they are sent: a run needs its program, and which run
/// is trained now needs the run.
pub const DOCUMENTS: [Kind; 10] = [
    Kind::Program,
    Kind::Run,
    Kind::ActiveRun,
    Kind::Setting,
    TABLES[0].0,
    TABLES[1].0,
    TABLES[2].0,
    TABLES[3].0,
    TABLES[4].0,
    TABLES[5].0,
];

/// Something new that is only added: the start of a workout, a command, a change of a run.
#[derive(Debug, Clone, PartialEq)]
pub struct Added {
    pub kind: Kind,
    pub key: String,
    pub item: String,
    pub at_ms: i64,
    pub body: Value,
}

/// A document as it is on this device now.
#[derive(Debug, Clone, PartialEq)]
pub struct Document {
    pub key: String,
    pub body: Value,
    /// For a version of a program that was never sent.
    pub version: Option<i64>,
}

/// How much is on its way or needs a look. Read outside of a sync, for the screen.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub struct Counts {
    /// Events the server does not have yet.
    pub waiting: i64,
    /// The workouts they are about, and the other things.
    pub waiting_workouts: i64,
    pub waiting_changes: i64,
    /// Events the server does not take.
    pub refused: i64,
    /// Events of the account this app cannot read.
    pub unread: i64,
}

/// A transaction over everything that syncs. Without [`Syncing::commit`] nothing happened.
#[derive(Debug)]
pub struct Syncing<'a> {
    tx: Transaction<'a>,
    known: &'a known::Known,
}

fn number(value: &Value, name: &str) -> Result<i64> {
    value.get(name).and_then(Value::as_i64).ok_or_else(|| missing(name))
}

fn text<'a>(value: &'a Value, name: &str) -> Result<&'a str> {
    value.get(name).and_then(Value::as_str).ok_or_else(|| missing(name))
}

fn missing(name: &str) -> StoreError {
    StoreError::Damaged(format!("an event without {name}"))
}

/// The document in `name`, as it is stored.
fn doc(value: &Value, name: &str) -> Result<String> {
    Ok(serde_json::to_string(value.get(name).ok_or_else(|| missing(name))?)?)
}

/// Whether the body of a document says that it is deleted.
pub fn is_deleted(body: &Value) -> bool {
    body.get("deleted").and_then(Value::as_i64).is_some_and(|deleted| deleted != 0)
}

/// Whether a document from elsewhere can be read here. One that cannot would break every
/// list it is in.
fn readable(kind: Kind, doc: &str) -> Result<()> {
    match kind {
        Kind::Exercise => drop(serde_json::from_str::<fittin_library::Exercise>(doc)?),
        Kind::Gym => drop(serde_json::from_str::<fittin_core::Gym>(doc)?),
        Kind::Palette => drop(serde_json::from_str::<fittin_look::Palette>(doc)?),
        Kind::Measurement => drop(serde_json::from_str::<fittin_body::Measurement>(doc)?),
        Kind::CardioRecord => drop(serde_json::from_str::<fittin_cardio::Record>(doc)?),
        Kind::CardioActivity => drop(serde_json::from_str::<fittin_cardio::Activity>(doc)?),
        _ => {}
    }
    Ok(())
}

impl Store {
    pub fn syncing(&mut self) -> Result<Syncing<'_>> {
        Ok(Syncing { tx: self.conn.transaction()?, known: &self.known })
    }

    /// One of the values of [`Syncing::set_state`].
    pub fn sync_state(&self, key: &str) -> Result<Option<String>> {
        Ok(self
            .conn
            .query_row("SELECT value FROM sync_state WHERE key = ?1", [key], |r| r.get(0))
            .optional()?)
    }

    pub fn sync_counts(&self) -> Result<Counts> {
        Ok(self.conn.query_row(
            "SELECT count(*), count(DISTINCT iif(kind IN ('workout', 'command'), key, NULL)),
                    count(DISTINCT iif(kind IN ('workout', 'command'), NULL, kind || ':' || key)),
                    (SELECT count(*) FROM sync_out WHERE refused IS NOT NULL),
                    (SELECT count(*) FROM sync_unread)
             FROM sync_out WHERE sent = 0 AND refused IS NULL",
            [],
            |r| {
                Ok(Counts {
                    waiting: r.get(0)?,
                    waiting_workouts: r.get(1)?,
                    waiting_changes: r.get(2)?,
                    refused: r.get(3)?,
                    unread: r.get(4)?,
                })
            },
        )?)
    }

    /// The devices of the account: id, name, and when each synced last, the newest first.
    pub fn sync_devices(&self) -> Result<Vec<(String, String, i64)>> {
        let mut select = self.conn.prepare(
            "SELECT id, name, seen_at_ms FROM sync_devices ORDER BY seen_at_ms DESC, id",
        )?;
        let rows = select.query_map([], |r| Ok((r.get(0)?, r.get(1)?, r.get(2)?)))?;
        Ok(rows.collect::<rusqlite::Result<_>>()?)
    }

    /// The documents that have versions beside the one that counts.
    pub fn documents_beside(&self) -> Result<Vec<(Kind, String, Doc)>> {
        let mut select = self.conn.prepare(
            "SELECT kind, key, doc FROM sync_docs WHERE json_array_length(doc, '$.beside') > 0
             ORDER BY kind, key",
        )?;
        let rows = select.query_map([], |r| {
            Ok((r.get::<_, String>(0)?, r.get::<_, String>(1)?, r.get::<_, String>(2)?))
        })?;
        let mut found = Vec::new();
        for row in rows {
            let (kind, key, doc) = row?;
            let Some(kind) = Kind::from_word(&kind) else { continue };
            found.push((kind, key, serde_json::from_str(&doc)?));
        }
        Ok(found)
    }

    /// The sets and notes kept beside workouts, by the id of the workout.
    pub fn workouts_beside(&self) -> Result<Vec<(String, Beside)>> {
        beside_where(&self.conn, "1 = 1", [])
    }

    /// What this device did in the events that are not read back yet.
    pub fn waiting_events(&self, kind: Kind) -> Result<Vec<Event>> {
        let mut select =
            self.conn.prepare("SELECT event FROM sync_out WHERE kind = ?1 ORDER BY position")?;
        let events = select.query_map([kind.word()], |r| r.get::<_, String>(0))?;
        events.map(|event| Ok(serde_json::from_str(&event?)?)).collect()
    }
}

fn beside_where<P: rusqlite::Params>(
    conn: &rusqlite::Connection,
    condition: &str,
    values: P,
) -> Result<Vec<(String, Beside)>> {
    let mut select = conn.prepare_cached(&format!(
        "SELECT workout_id, device, seq, at_ms, on_what, wrote FROM sync_beside
         WHERE {condition} ORDER BY workout_id, seq, name"
    ))?;
    let rows = select.query_map(values, |r| {
        Ok((
            r.get::<_, String>(0)?,
            r.get::<_, String>(1)?,
            r.get::<_, i64>(2)?,
            r.get::<_, i64>(3)?,
            r.get::<_, String>(4)?,
            r.get::<_, String>(5)?,
        ))
    })?;
    let mut found = Vec::new();
    for row in rows {
        let (workout, device, seq, at, on, wrote) = row?;
        let on = serde_json::from_str(&on)?;
        let wrote = serde_json::from_str(&wrote)?;
        found.push((workout, Beside { on, wrote, device, seq: seq as u64, at }));
    }
    Ok(found)
}

impl Syncing<'_> {
    /// Keeps what was done. `changed`: the lifter's data is not what it was.
    pub fn commit(self, changed: bool) -> Result<()> {
        if changed {
            self.known.forget_all();
        }
        Ok(self.tx.commit()?)
    }

    // ---- How far the account is read ----

    pub fn state(&self, key: &str) -> Result<Option<String>> {
        Ok(self
            .tx
            .query_row("SELECT value FROM sync_state WHERE key = ?1", [key], |r| r.get(0))
            .optional()?)
    }

    pub fn set_state(&self, key: &str, value: &str) -> Result<()> {
        self.tx.execute(
            "INSERT INTO sync_state (key, value) VALUES (?1, ?2)
             ON CONFLICT (key) DO UPDATE SET value = excluded.value",
            [key, value],
        )?;
        Ok(())
    }

    pub fn clear_state(&self, key: &str) -> Result<()> {
        self.tx.execute("DELETE FROM sync_state WHERE key = ?1", [key])?;
        Ok(())
    }

    pub fn set_devices<'d>(
        &self,
        devices: impl Iterator<Item = (&'d str, &'d str, i64)>,
    ) -> Result<()> {
        self.tx.execute("DELETE FROM sync_devices", [])?;
        for (id, name, seen_at_ms) in devices {
            self.tx.execute(
                "INSERT OR REPLACE INTO sync_devices (id, name, seen_at_ms) VALUES (?1, ?2, ?3)",
                params![id, name, seen_at_ms],
            )?;
        }
        Ok(())
    }

    /// Sends what the server did not take once more.
    pub fn send_refused_again(&self) -> Result<()> {
        self.tx.execute("UPDATE sync_out SET refused = NULL WHERE refused IS NOT NULL", [])?;
        Ok(())
    }

    /// Forgets everything about the account except whose it is: all data here is new again.
    pub fn forget_account(&self) -> Result<()> {
        self.tx.execute_batch(
            "DELETE FROM sync_docs; DELETE FROM sync_out; DELETE FROM sync_unread;
             DELETE FROM sync_devices;
             UPDATE programs SET rev = NULL, event = NULL;
             UPDATE run_changes SET rev = NULL;
             UPDATE workouts SET rev = NULL;
             UPDATE workout_commands SET rev = NULL, device = NULL, base = NULL;",
        )?;
        Ok(())
    }

    // ---- What is new here ----

    /// The documents of a kind as they are on this device, deleted ones too. Of programs only
    /// the versions that were never sent, oldest first: the others cannot change
    /// ([`Syncing::programs_put_away`] says which were deleted).
    pub fn documents(&self, kind: Kind) -> Result<Vec<Document>> {
        match kind {
            Kind::Setting => {
                let mut select = self
                    .tx
                    .prepare("SELECT key, value, updated_at_ms FROM settings ORDER BY key")?;
                let rows = select.query_map([], |r| {
                    let body = json!({
                        "value": r.get::<_, String>(1)?, "updated_at_ms": r.get::<_, i64>(2)?,
                    });
                    Ok(Document { key: r.get(0)?, body, version: None })
                })?;
                Ok(rows.collect::<rusqlite::Result<_>>()?)
            }
            Kind::ActiveRun => {
                let run: Option<String> = self
                    .tx
                    .query_row("SELECT id FROM runs WHERE active = 1 AND deleted = 0", [], |r| {
                        r.get(0)
                    })
                    .optional()?;
                // No run is like a deleted one: it does not win against a run somebody
                // started without knowing of it.
                let body = json!({ "run": run, "deleted": i32::from(run.is_none()) });
                Ok(vec![Document { key: String::new(), body, version: None }])
            }
            Kind::Program => self.program_documents(),
            Kind::Run => self.run_documents(),
            _ => self.table_documents(kind),
        }
    }

    fn table_documents(&self, kind: Kind) -> Result<Vec<Document>> {
        let Some((_, table, order)) = TABLES.iter().find(|(of, ..)| *of == kind) else {
            return Ok(Vec::new());
        };
        let extra = order.unwrap_or("NULL");
        let mut select = self.tx.prepare(&format!(
            "SELECT id, doc, updated_at_ms, deleted, {extra} FROM {table} ORDER BY id"
        ))?;
        let rows = select.query_map([], |r| {
            Ok((
                r.get::<_, String>(0)?,
                r.get::<_, String>(1)?,
                r.get::<_, i64>(2)?,
                r.get::<_, i64>(3)?,
                r.get::<_, Option<i64>>(4)?,
            ))
        })?;
        let mut found = Vec::new();
        for row in rows {
            let (key, doc, updated, deleted, extra) = row?;
            let mut body = Map::new();
            body.insert("doc".into(), serde_json::from_str(&doc)?);
            body.insert("updated_at_ms".into(), updated.into());
            body.insert("deleted".into(), deleted.into());
            if let (Some(order), Some(extra)) = (order, extra) {
                body.insert((*order).into(), extra.into());
            }
            found.push(Document { key, body: Value::Object(body), version: None });
        }
        Ok(found)
    }

    fn program_documents(&self) -> Result<Vec<Document>> {
        let mut select = self.tx.prepare(
            "SELECT id, version, name, doc, created_at_ms,
                    id IN (SELECT id FROM plan_templates WHERE built_in = 1)
             FROM programs WHERE rev IS NULL ORDER BY id, version",
        )?;
        let rows = select.query_map([], |r| {
            Ok((
                r.get::<_, String>(0)?,
                r.get::<_, i64>(1)?,
                r.get::<_, String>(2)?,
                r.get::<_, String>(3)?,
                r.get::<_, i64>(4)?,
                r.get::<_, bool>(5)?,
            ))
        })?;
        let mut found = Vec::new();
        for row in rows {
            let (key, version, name, doc, created, built_in) = row?;
            let doc: Value = serde_json::from_str(&doc)?;
            let mut body =
                json!({ "name": name, "doc": doc, "created_at_ms": created, "deleted": 0 });
            if built_in {
                body["built_in"] = true.into();
            }
            found.push(Document { key, body, version: Some(version) });
        }
        Ok(found)
    }

    /// The programs that were deleted here, or brought back, and are not said to be.
    /// Finding out in the database is much quicker than reading every program.
    pub fn programs_put_away(&self) -> Result<Vec<(String, bool)>> {
        let mut select = self.tx.prepare(
            "SELECT id, min(deleted) AS gone,
                    coalesce(
                        (SELECT json_extract(event, '$.body.deleted') FROM sync_out
                         WHERE kind = 'program' AND key = programs.id
                         ORDER BY position DESC LIMIT 1),
                        (SELECT json_extract(doc, '$.head.body.deleted') FROM sync_docs
                         WHERE kind = 'program' AND key = programs.id)) AS said
             FROM programs GROUP BY id HAVING said IS NOT NULL AND gone != said ORDER BY id",
        )?;
        let rows = select.query_map([], |r| Ok((r.get(0)?, r.get(1)?)))?;
        Ok(rows.collect::<rusqlite::Result<_>>()?)
    }

    fn run_documents(&self) -> Result<Vec<Document>> {
        let mut select = self.tx.prepare(
            "SELECT runs.id, runs.program_id, programs.event, runs.checkpoint, runs.started_at_ms,
                    runs.ended_at_ms
             FROM runs JOIN programs ON programs.id = runs.program_id
                                    AND programs.version = runs.program_version
             WHERE runs.deleted = 0 ORDER BY runs.started_at_ms, runs.id",
        )?;
        let rows = select.query_map([], |r| {
            Ok((
                r.get::<_, String>(0)?,
                r.get::<_, String>(1)?,
                r.get::<_, Option<String>>(2)?,
                r.get::<_, String>(3)?,
                r.get::<_, i64>(4)?,
                r.get::<_, Option<i64>>(5)?,
            ))
        })?;
        let mut found = Vec::new();
        for row in rows {
            let (key, program, event, checkpoint, started, ended) = row?;
            let checkpoint: Value = serde_json::from_str(&checkpoint)?;
            let body = json!({
                "program": program, "event": event, "checkpoint": checkpoint,
                "started_at_ms": started, "ended_at_ms": ended,
            });
            found.push(Document { key, body, version: None });
        }
        Ok(found)
    }

    /// Notes that a version of a program is on its way with this event.
    pub fn program_sent(&self, id: &str, version: i64, event: &str) -> Result<()> {
        self.tx.execute(
            "UPDATE programs SET rev = 0, event = ?3 WHERE id = ?1 AND version = ?2",
            params![id, version, event],
        )?;
        Ok(())
    }

    /// Everything that was added since the last time, in the order of each workout. Asking
    /// again gives nothing: it is on its way now.
    pub fn take_added(&self) -> Result<Vec<Added>> {
        let mut added = Vec::new();
        let mut select = self.tx.prepare(
            "SELECT run_id, id, at_ms, doc FROM run_changes WHERE rev IS NULL
             ORDER BY at_ms, run_id, id",
        )?;
        let rows = select.query_map([], |r| {
            Ok((r.get(0)?, r.get(1)?, r.get::<_, i64>(2)?, r.get::<_, String>(3)?))
        })?;
        for row in rows {
            let (key, item, at_ms, change) = row?;
            let body = json!({ "change": serde_json::from_str::<Value>(&change)? });
            added.push(Added { kind: Kind::RunChange, key, item, at_ms, body });
        }
        let mut starts: BTreeMap<String, (i64, Value)> = BTreeMap::new();
        let mut select = self.tx.prepare(
            "SELECT id, start, started_at_ms FROM workouts WHERE rev IS NULL AND deleted = 0",
        )?;
        let rows = select.query_map([], |r| {
            Ok((r.get::<_, String>(0)?, r.get::<_, String>(1)?, r.get::<_, i64>(2)?))
        })?;
        for row in rows {
            let (id, start, at) = row?;
            starts.insert(id, (at, serde_json::from_str(&start)?));
        }
        let mut select = self.tx.prepare(
            "SELECT workouts.id, workout_commands.id, workout_commands.at_ms,
                    workout_commands.changes
             FROM workouts LEFT JOIN workout_commands
                  ON workout_commands.workout_id = workouts.id AND workout_commands.rev IS NULL
             WHERE workouts.deleted = 0
               AND (workouts.rev IS NULL OR workout_commands.id IS NOT NULL)
             ORDER BY workouts.started_at_ms, workouts.id, workout_commands.position",
        )?;
        let rows = select.query_map([], |r| {
            Ok((
                r.get::<_, String>(0)?,
                r.get::<_, Option<String>>(1)?,
                r.get::<_, Option<i64>>(2)?,
                r.get::<_, Option<String>>(3)?,
            ))
        })?;
        for row in rows {
            let (key, command, at_ms, changes) = row?;
            if let Some((at_ms, start)) = starts.remove(&key) {
                let body = json!({ "start": start });
                let (kind, item) = (Kind::Workout, String::new());
                added.push(Added { kind, key: key.clone(), item, at_ms, body });
            }
            if let (Some(item), Some(at_ms), Some(changes)) = (command, at_ms, changes) {
                let body = json!({ "changes": serde_json::from_str::<Value>(&changes)? });
                added.push(Added { kind: Kind::Command, key, item, at_ms, body });
            }
        }
        drop(select);
        self.tx.execute_batch(
            "UPDATE run_changes SET rev = 0 WHERE rev IS NULL;
             UPDATE workouts SET rev = 0 WHERE rev IS NULL AND deleted = 0;
             UPDATE workout_commands SET rev = 0 WHERE rev IS NULL;",
        )?;
        Ok(added)
    }

    // ---- What waits to be sent ----

    pub fn push_out(&self, event: &Event) -> Result<()> {
        self.tx.execute(
            "INSERT INTO sync_out (id, kind, key, event) VALUES (?1, ?2, ?3, ?4)
             ON CONFLICT (id) DO NOTHING",
            [&event.id, event.kind.word(), &event.key, &serde_json::to_string(event)?],
        )?;
        Ok(())
    }

    /// The first events the server does not have, at most `count` of them and about `bytes`.
    pub fn to_send(&self, count: usize, bytes: usize) -> Result<Vec<Event>> {
        let mut select = self.tx.prepare(
            "SELECT event FROM sync_out WHERE sent = 0 AND refused IS NULL ORDER BY position
             LIMIT ?1",
        )?;
        let rows = select.query_map([count as i64], |r| r.get::<_, String>(0))?;
        let (mut events, mut size) = (Vec::new(), 0);
        for event in rows {
            let event = event?;
            size += event.len();
            if size > bytes && !events.is_empty() {
                break;
            }
            events.push(serde_json::from_str(&event)?);
        }
        Ok(events)
    }

    /// The server answered a push that ended with this event: it has all up to there, except
    /// those it says it does not take.
    pub fn sent_up_to(&self, id: &str) -> Result<()> {
        self.tx.execute(
            "UPDATE sync_out SET sent = 1
             WHERE refused IS NULL AND position <= (SELECT position FROM sync_out WHERE id = ?1)",
            [id],
        )?;
        Ok(())
    }

    pub fn refused(&self, id: &str, why: &str) -> Result<()> {
        self.tx.execute("UPDATE sync_out SET refused = ?2, sent = 0 WHERE id = ?1", [id, why])?;
        Ok(())
    }

    /// The event with this id, which has its place in the account now and waits no longer.
    pub fn take_out(&self, id: &str) -> Result<Option<Event>> {
        let event: Option<String> = self
            .tx
            .query_row("DELETE FROM sync_out WHERE id = ?1 RETURNING event", [id], |r| r.get(0))
            .optional()?;
        Ok(event.map(|event| serde_json::from_str(&event)).transpose()?)
    }

    /// The last event about a document that is not read back yet.
    pub fn last_waiting(&self, kind: Kind, key: &str) -> Result<Option<Event>> {
        let event: Option<String> = self
            .tx
            .prepare_cached(
                "SELECT event FROM sync_out WHERE kind = ?1 AND key = ?2
                 ORDER BY position DESC LIMIT 1",
            )?
            .query_row([kind.word(), key], |r| r.get(0))
            .optional()?;
        Ok(event.map(|event| serde_json::from_str(&event)).transpose()?)
    }

    pub fn anything_to_send(&self) -> Result<bool> {
        Ok(self.tx.query_row(
            "SELECT EXISTS (SELECT 1 FROM sync_out WHERE sent = 0 AND refused IS NULL)",
            [],
            |r| r.get(0),
        )?)
    }

    // ---- What comes from the account ----

    /// A document as the account has it.
    pub fn doc(&self, kind: Kind, key: &str) -> Result<Doc> {
        let doc: Option<String> = self
            .tx
            .prepare_cached("SELECT doc FROM sync_docs WHERE kind = ?1 AND key = ?2")?
            .query_row([kind.word(), key], |r| r.get(0))
            .optional()?;
        Ok(doc.map(|doc| serde_json::from_str(&doc)).transpose()?.unwrap_or_default())
    }

    /// Writes down how the account has a document.
    pub fn set_doc(&self, kind: Kind, key: &str, doc: &Doc) -> Result<()> {
        self.tx.execute(
            "INSERT INTO sync_docs (kind, key, doc) VALUES (?1, ?2, ?3)
             ON CONFLICT (kind, key) DO UPDATE SET doc = excluded.doc",
            [kind.word(), key, &serde_json::to_string(doc)?],
        )?;
        Ok(())
    }

    /// Writes down that a document is not on this device as the account has it, although
    /// nobody changed it here: an active run that ended, or something this app cannot read.
    /// Without it, that would look like a change of the lifter. `None`: it is the same.
    pub fn set_here(&self, kind: Kind, key: &str, body: Option<&Value>) -> Result<()> {
        let body = body.map(serde_json::to_string).transpose()?;
        self.tx.execute(
            "UPDATE sync_docs SET here = ?3 WHERE kind = ?1 AND key = ?2",
            params![kind.word(), key, body],
        )?;
        Ok(())
    }

    /// What was last said or read about a document, or how it was here after that.
    pub fn last_known(&self, kind: Kind, key: &str) -> Result<Option<Value>> {
        if let Some(event) = self.last_waiting(kind, key)? {
            return Ok(Some(event.body));
        }
        let here: Option<Option<String>> = self
            .tx
            .prepare_cached("SELECT here FROM sync_docs WHERE kind = ?1 AND key = ?2")?
            .query_row([kind.word(), key], |r| r.get(0))
            .optional()?;
        match here {
            Some(Some(here)) => Ok(Some(serde_json::from_str(&here)?)),
            Some(None) => Ok(self.doc(kind, key)?.head.map(|head| head.body)),
            None => Ok(None),
        }
    }

    /// Puts a document of the account in its table, in the place of what is there.
    pub fn write_document(&self, kind: Kind, key: &str, body: &Value) -> Result<()> {
        match kind {
            Kind::Setting => {
                self.tx.execute(
                    "INSERT INTO settings (key, value, updated_at_ms) VALUES (?1, ?2, ?3)
                     ON CONFLICT (key) DO UPDATE SET value = excluded.value,
                                                     updated_at_ms = excluded.updated_at_ms",
                    params![key, text(body, "value")?, number(body, "updated_at_ms")?],
                )?;
            }
            Kind::ActiveRun => {
                self.tx.execute("UPDATE runs SET active = 0 WHERE active = 1", [])?;
                if let Some(run) = body.get("run").and_then(Value::as_str) {
                    self.tx.execute(
                        "UPDATE runs SET active = 1
                         WHERE id = ?1 AND deleted = 0 AND ended_at_ms IS NULL",
                        [run],
                    )?;
                }
            }
            // Its versions have their places already ([`Syncing::place_program`]).
            Kind::Program => {
                self.tx.execute(
                    "UPDATE programs SET deleted = ?2 WHERE id = ?1",
                    params![key, number(body, "deleted")?],
                )?;
            }
            Kind::Run => self.write_run(key, body)?,
            _ => self.write_in_table(kind, key, body)?,
        }
        Ok(())
    }

    fn write_run(&self, id: &str, body: &Value) -> Result<()> {
        let program = text(body, "program")?;
        let version: Option<i64> = self
            .tx
            .query_row(
                "SELECT version FROM programs WHERE id = ?1 AND event = ?2",
                [program, text(body, "event")?],
                |r| r.get(0),
            )
            .optional()?;
        let version = version.ok_or_else(|| missing("its program"))?;
        let checkpoint = doc(body, "checkpoint")?;
        let _: fittin_engine::run::Checkpoint = serde_json::from_str(&checkpoint)?;
        let ended = body.get("ended_at_ms").and_then(Value::as_i64);
        self.tx.execute(
            "INSERT INTO runs (id, program_id, program_version, checkpoint, started_at_ms,
                               ended_at_ms)
             VALUES (?1, ?2, ?3, ?4, ?5, ?6)
             ON CONFLICT (id) DO UPDATE SET program_version = excluded.program_version,
                 checkpoint = excluded.checkpoint, started_at_ms = excluded.started_at_ms,
                 ended_at_ms = excluded.ended_at_ms,
                 active = active AND excluded.ended_at_ms IS NULL",
            params![id, program, version, checkpoint, number(body, "started_at_ms")?, ended],
        )?;
        Ok(())
    }

    fn write_in_table(&self, kind: Kind, key: &str, body: &Value) -> Result<()> {
        let Some((_, table, order)) = TABLES.iter().find(|(of, ..)| *of == kind) else {
            return Err(StoreError::Damaged(format!("no table for {}", kind.word())));
        };
        let doc = doc(body, "doc")?;
        readable(kind, &doc)?;
        let (updated, deleted) = (number(body, "updated_at_ms")?, number(body, "deleted")?);
        match order {
            None => self.tx.execute(
                &format!(
                    "INSERT INTO {table} (id, doc, updated_at_ms, deleted) VALUES (?1, ?2, ?3, ?4)
                     ON CONFLICT (id) DO UPDATE SET doc = excluded.doc, deleted = excluded.deleted,
                                                    updated_at_ms = excluded.updated_at_ms"
                ),
                params![key, doc, updated, deleted],
            )?,
            Some(order) => self.tx.execute(
                &format!(
                    "INSERT INTO {table} (id, doc, updated_at_ms, deleted, {order})
                     VALUES (?1, ?2, ?3, ?4, ?5)
                     ON CONFLICT (id) DO UPDATE SET doc = excluded.doc, deleted = excluded.deleted,
                         updated_at_ms = excluded.updated_at_ms, {order} = excluded.{order}"
                ),
                params![key, doc, updated, deleted, number(body, order)?],
            )?,
        };
        Ok(())
    }

    /// The lifter chose this version of a document: it is written as a change of theirs.
    pub fn choose(&self, kind: Kind, key: &str, body: &Value, now_ms: i64) -> Result<()> {
        let mut body = body.clone();
        for name in ["updated_at_ms", "created_at_ms"] {
            // A palette keeps its place in the list, by when it was made.
            if kind != Kind::Palette || name == "updated_at_ms" {
                if let Some(time) = body.get_mut(name) {
                    *time = now_ms.into();
                }
            }
        }
        if kind == Kind::Program {
            self.add_version(key, &body, None)?;
        }
        self.write_document(kind, key, &body)
    }

    /// Gives a version of a program its place in the account. Every version that was ever sent
    /// is kept, also one that does not count: a run may go through it.
    pub fn place_program(&self, placed: &Placed) -> Result<()> {
        let Placed { seq, event } = placed;
        if is_deleted(&event.body) {
            return Ok(());
        }
        let known = self.tx.execute(
            "UPDATE programs SET rev = ?2 WHERE id = ?1 AND event = ?3",
            params![event.key, *seq as i64, event.id],
        )?;
        if known == 0 {
            self.add_version(&event.key, &event.body, Some((*seq as i64, &event.id)))?;
        }
        self.number_versions(&event.key)
    }

    /// Adds a version of a program after all others: one that has its place in the account,
    /// or a new one of this device.
    fn add_version(&self, key: &str, body: &Value, placed: Option<(i64, &str)>) -> Result<()> {
        let doc = doc(body, "doc")?;
        let _: fittin_plan::program::Program = serde_json::from_str(&doc)?;
        self.tx.execute(
            "INSERT INTO programs (id, version, name, doc, created_at_ms, rev, event, deleted)
             SELECT ?1, coalesce(max(version), 0) + 1, ?2, ?3, ?4, ?5, ?6, coalesce(min(deleted), 0)
             FROM programs WHERE id = ?1",
            params![
                key,
                text(body, "name")?,
                doc,
                number(body, "created_at_ms")?,
                placed.map(|(rev, _)| rev),
                placed.map(|(_, event)| event)
            ],
        )?;
        Ok(())
    }

    /// Versions are numbered in the order of the account, those not sent yet after them, so
    /// that the newest is the same on every device.
    fn number_versions(&self, program: &str) -> Result<()> {
        let mut select = self.tx.prepare_cached(
            "SELECT version FROM programs WHERE id = ?1
             ORDER BY coalesce(rev, 0) = 0, rev, version",
        )?;
        let versions: Vec<i64> =
            select.query_map([program], |r| r.get(0))?.collect::<rusqlite::Result<_>>()?;
        if versions.iter().zip(1..).all(|(version, wanted)| *version == wanted) {
            return Ok(());
        }
        // Runs point to a version, and no two versions have one number, not even for a moment.
        self.tx.pragma_update(None, "defer_foreign_keys", "ON")?;
        for (version, wanted) in versions.iter().zip(1_i64..) {
            for sql in [
                "UPDATE programs SET version = -?3 WHERE id = ?1 AND version = ?2",
                "UPDATE runs SET program_version = -?3
                 WHERE program_id = ?1 AND program_version = ?2",
            ] {
                self.tx.execute(sql, params![program, version, wanted])?;
            }
        }
        for sql in [
            "UPDATE programs SET version = -version WHERE id = ?1 AND version < 0",
            "UPDATE runs SET program_version = -program_version
             WHERE program_id = ?1 AND program_version < 0",
        ] {
            self.tx.execute(sql, [program])?;
        }
        self.tx.pragma_update(None, "defer_foreign_keys", "OFF")?;
        Ok(())
    }

    /// Gives something that is only added its place in the account, and adds it when it is
    /// not here yet. Says whether it met something its author did not know of.
    pub fn place(&self, placed: &Placed) -> Result<bool> {
        let Placed { seq, event } = placed;
        let seq = *seq as i64;
        match event.kind {
            Kind::RunChange => {
                let change = doc(&event.body, "change")?;
                let _: fittin_engine::run::Change = serde_json::from_str(&change)?;
                self.tx.execute(
                    "INSERT INTO run_changes (run_id, id, at_ms, doc, rev)
                     VALUES (?1, ?2, ?3, ?4, ?5)
                     ON CONFLICT (run_id, id) DO UPDATE SET rev = excluded.rev",
                    params![event.key, event.item, event.at, change, seq],
                )?;
            }
            Kind::Workout => {
                let start = doc(&event.body, "start")?;
                let read: Start = serde_json::from_str(&start)?;
                self.tx.execute(
                    "INSERT INTO workouts (id, start, run_id, started_at_ms, rev)
                     VALUES (?1, ?2, ?3, ?4, ?5)
                     ON CONFLICT (id) DO UPDATE SET rev = excluded.rev",
                    params![event.key, start, read.source.map(|source| source.run), read.at, seq],
                )?;
            }
            Kind::Command => return self.place_command(event, seq),
            _ => return Err(StoreError::Damaged(format!("{} is a document", event.kind.word()))),
        }
        Ok(false)
    }

    fn place_command(&self, event: &Event, seq: i64) -> Result<bool> {
        let changes = doc(&event.body, "changes")?;
        let _: Vec<fittin_session::Change> = serde_json::from_str(&changes)?;
        self.tx
            .prepare_cached(
                "INSERT INTO workout_commands
                     (workout_id, position, id, at_ms, changes, rev, device, base)
                 VALUES (?1, (SELECT coalesce(max(position) + 1, 0) FROM workout_commands
                              WHERE workout_id = ?1), ?2, ?3, ?4, ?5, ?6, ?7)
                 ON CONFLICT (workout_id, id) DO UPDATE SET rev = excluded.rev,
                     device = excluded.device, base = excluded.base",
            )?
            .execute(params![
                event.key,
                event.item,
                event.at,
                changes,
                seq,
                event.device,
                event.base as i64
            ])?;
        // Nearly always its author knew of all there is, and nothing is left beside.
        let look: bool = self
            .tx
            .prepare_cached(
                "SELECT EXISTS (SELECT 1 FROM workout_commands
                                WHERE workout_id = ?1 AND rev > ?2 AND rev < ?3 AND device != ?4)
                     OR EXISTS (SELECT 1 FROM sync_beside WHERE workout_id = ?1)",
            )?
            .query_row(params![event.key, event.base as i64, seq, event.device], |r| r.get(0))?;
        if look {
            self.look_beside(&event.key)?;
        }
        Ok(look)
    }

    /// The commands of a workout that have their place in the account.
    fn placed_commands(&self, workout: &str) -> Result<Vec<PlacedCommand>> {
        let mut select = self.tx.prepare_cached(
            "SELECT id, at_ms, changes, rev, device, base FROM workout_commands
             WHERE workout_id = ?1 AND rev > 0 ORDER BY rev",
        )?;
        let rows = select.query_map([workout], |r| {
            Ok((
                r.get::<_, String>(0)?,
                r.get::<_, i64>(1)?,
                r.get::<_, String>(2)?,
                r.get::<_, i64>(3)?,
                r.get::<_, String>(4)?,
                r.get::<_, i64>(5)?,
            ))
        })?;
        let mut commands = Vec::new();
        for row in rows {
            let (id, at, changes, seq, device, base) = row?;
            let command = Command { id, at, changes: serde_json::from_str(&changes)? };
            commands.push(PlacedCommand { command, seq: seq as u64, device, base: base as u64 });
        }
        Ok(commands)
    }

    /// Brings what is kept beside a workout, and which commands are held, up to date with its
    /// last command.
    fn look_beside(&self, workout: &str) -> Result<()> {
        let start: String =
            self.tx
                .query_row("SELECT start FROM workouts WHERE id = ?1", [workout], |r| r.get(0))?;
        let start: Start = serde_json::from_str(&start)?;
        let commands = self.placed_commands(workout)?;
        let kept = beside_where(&self.tx, "workout_id = ?1", [workout])?;
        let mut kept: Vec<Beside> = kept.into_iter().map(|(_, beside)| beside).collect();
        keep_beside(workout, &start, &commands, &mut kept);
        self.tx.execute("DELETE FROM sync_beside WHERE workout_id = ?1", [workout])?;
        for beside in kept {
            self.tx.execute(
                "INSERT INTO sync_beside (workout_id, name, device, seq, at_ms, on_what, wrote)
                 VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7)",
                params![
                    workout,
                    beside.name(),
                    beside.device,
                    beside.seq as i64,
                    beside.at,
                    serde_json::to_string(&beside.on)?,
                    serde_json::to_string(&beside.wrote)?
                ],
            )?;
        }
        for (command, held) in commands.iter().zip(held(&commands)) {
            self.tx.execute(
                "UPDATE workout_commands SET held = ?3 WHERE workout_id = ?1 AND id = ?2",
                params![workout, command.command.id, held],
            )?;
        }
        Ok(())
    }

    /// The lifter chose about a set or a note, having read the account up to `base`, or
    /// all there is.
    pub fn settle_workout(&self, workout: &str, name: &str, base: Option<u64>) -> Result<()> {
        self.tx.execute(
            "DELETE FROM sync_beside
             WHERE workout_id = ?1 AND name = ?2 AND seq <= coalesce(?3, seq)",
            params![workout, name, base.map(|base| base as i64)],
        )?;
        Ok(())
    }

    /// Puts the commands of a workout in the order of the account, those not sent yet after
    /// them, and writes what they amount to.
    pub fn order_workout(&self, workout: &str) -> Result<()> {
        let mut select = self.tx.prepare_cached(
            "SELECT position FROM workout_commands WHERE workout_id = ?1
             ORDER BY coalesce(rev, 0) = 0, rev, position",
        )?;
        let order: Vec<i64> =
            select.query_map([workout], |r| r.get(0))?.collect::<rusqlite::Result<_>>()?;
        if order.iter().zip(0..).any(|(position, wanted)| *position != wanted) {
            for (position, wanted) in order.iter().zip(1_i64..) {
                self.tx.execute(
                    "UPDATE workout_commands SET position = -?3
                     WHERE workout_id = ?1 AND position = ?2",
                    params![workout, position, wanted],
                )?;
            }
            self.tx.execute(
                "UPDATE workout_commands SET position = -position - 1
                 WHERE workout_id = ?1 AND position < 0",
                [workout],
            )?;
        }
        if let Some(record) = load(&self.tx, workout)? {
            write_summary(&self.tx, &record.workout())?;
        }
        Ok(())
    }

    /// Keeps an event this app cannot read. It is safe in the account.
    pub fn unread(&self, seq: u64, event: &Value, why: &str) -> Result<()> {
        self.tx.execute(
            "INSERT OR REPLACE INTO sync_unread (seq, event, why) VALUES (?1, ?2, ?3)",
            params![seq as i64, serde_json::to_string(event)?, why],
        )?;
        Ok(())
    }
}
