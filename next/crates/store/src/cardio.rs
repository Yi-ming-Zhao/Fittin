//! Cardio: the records, the lifter's own activities, routes, and what is being recorded.

use fittin_cardio::{Activity, Event, Packed, Record, Route};
use rusqlite::{Connection, OptionalExtension, params};
use serde::{Deserialize, Serialize};

use crate::documents::{self, Kept};
use crate::{Result, Store};

const RECORDS: &str = "cardio_records";
const ACTIVITIES: &str = "cardio_activities";

/// How a recording began.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct RecordingStart {
    pub id: String,
    /// As it was then: a change of the activity does not change what goes on.
    pub activity: Activity,
    /// Milliseconds since 1970.
    pub at: i64,
    pub auto_pause: bool,
}

/// What is in a list of routes.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct RouteRow {
    pub record: String,
    pub bytes: i64,
}

fn save_route(conn: &Connection, record: &str, route: &Route) -> Result<()> {
    // A route without a place may still have laps.
    if route.is_empty() && route.laps.is_empty() {
        return Ok(());
    }
    conn.execute(
        "INSERT INTO cardio_routes (record_id, doc) VALUES (?1, ?2)
         ON CONFLICT (record_id) DO UPDATE SET doc = excluded.doc",
        params![record, serde_json::to_string(&Packed::from(route))?],
    )?;
    Ok(())
}

impl Store {
    pub fn save_cardio_record(&mut self, record: &Record, now_ms: i64) -> Result<()> {
        documents::save(&self.conn, RECORDS, (&record.id, record.at), record, now_ms)
    }

    /// Saves activities of a file with their routes: all of them or none.
    pub fn import_cardio(&mut self, found: &[(Record, Route)], now_ms: i64) -> Result<()> {
        let tx = self.conn.transaction()?;
        for (record, route) in found {
            documents::save(&tx, RECORDS, (&record.id, record.at), record, now_ms)?;
            save_route(&tx, &record.id, route)?;
        }
        tx.commit()?;
        Ok(())
    }

    /// Deletes a record, or takes that back. `false` when nothing changed. Its route stays
    /// until [`Store::forget_routes`].
    pub fn delete_cardio_record(&mut self, id: &str, deleted: bool, now_ms: i64) -> Result<bool> {
        documents::set_deleted(&self.conn, RECORDS, id, deleted, now_ms)
    }

    pub fn cardio_record(&self, id: &str) -> Result<Option<Kept<Record>>> {
        documents::find(&self.conn, RECORDS, id)
    }

    /// Newest first, also the deleted ones.
    pub fn cardio_records(&self) -> Result<Vec<Kept<Record>>> {
        documents::all(&self.conn, RECORDS)
    }

    pub fn save_cardio_activity(&mut self, activity: &Activity, now_ms: i64) -> Result<()> {
        // The time stays that of the first save, so that the list keeps its order.
        let made: Option<i64> = self
            .conn
            .query_row("SELECT at_ms FROM cardio_activities WHERE id = ?1", [&activity.id], |r| {
                r.get(0)
            })
            .optional()?;
        let key = (activity.id.as_str(), made.unwrap_or(now_ms));
        documents::save(&self.conn, ACTIVITIES, key, activity, now_ms)
    }

    /// Deletes an activity of the lifter, or takes that back. `false` when nothing changed.
    pub fn delete_cardio_activity(&mut self, id: &str, deleted: bool, now_ms: i64) -> Result<bool> {
        documents::set_deleted(&self.conn, ACTIVITIES, id, deleted, now_ms)
    }

    /// The lifter's own, newest first, also the deleted ones: old records still have them.
    pub fn cardio_activities(&self) -> Result<Vec<Kept<Activity>>> {
        documents::all(&self.conn, ACTIVITIES)
    }

    pub fn cardio_route(&self, record: &str) -> Result<Option<Route>> {
        let doc: Option<String> = self
            .conn
            .query_row("SELECT doc FROM cardio_routes WHERE record_id = ?1", [record], |r| r.get(0))
            .optional()?;
        Ok(doc.map(|doc| serde_json::from_str::<Packed>(&doc)).transpose()?.map(Route::from))
    }

    /// Gives a record that is there a route, in the place of the one it had.
    pub fn save_cardio_route(&mut self, record: &str, route: &Route) -> Result<()> {
        save_route(&self.conn, record, route)
    }

    /// `false` when there is none.
    pub fn delete_cardio_route(&mut self, record: &str) -> Result<bool> {
        let deleted = "DELETE FROM cardio_routes WHERE record_id = ?1";
        Ok(self.conn.execute(deleted, [record])? == 1)
    }

    /// The records that have a route, without reading the routes.
    pub fn cardio_routes(&self) -> Result<Vec<RouteRow>> {
        let mut select =
            self.conn.prepare("SELECT record_id, length(doc) FROM cardio_routes ORDER BY 1")?;
        let rows =
            select.query_map([], |r| Ok(RouteRow { record: r.get(0)?, bytes: r.get(1)? }))?;
        Ok(rows.collect::<rusqlite::Result<_>>()?)
    }

    /// Lets go of the routes of deleted records. Done when the app starts: until then a
    /// delete can be taken back.
    pub fn forget_routes(&mut self) -> Result<usize> {
        Ok(self.conn.execute(
            "DELETE FROM cardio_routes WHERE record_id IN
                 (SELECT id FROM cardio_records WHERE deleted = 1)",
            [],
        )?)
    }

    /// `false` when there is one with this id already; nothing is changed then.
    pub fn start_recording(&mut self, start: &RecordingStart) -> Result<bool> {
        let added = self.conn.execute(
            "INSERT INTO cardio_recordings (id, started_at_ms, doc) VALUES (?1, ?2, ?3)
             ON CONFLICT (id) DO NOTHING",
            params![start.id, start.at, serde_json::to_string(start)?],
        )?;
        Ok(added == 1)
    }

    /// Adds what happened to a recording.
    pub fn add_events(&mut self, recording: &str, events: &[Event]) -> Result<()> {
        if events.is_empty() {
            return Ok(());
        }
        self.conn.execute(
            "INSERT INTO cardio_recording_parts (recording_id, position, events)
             SELECT ?1, coalesce(max(position) + 1, 0), ?2 FROM cardio_recording_parts
             WHERE recording_id = ?1",
            params![recording, serde_json::to_string(events)?],
        )?;
        Ok(())
    }

    /// The start of a recording and all that happened since.
    pub fn recording(&self, id: &str) -> Result<Option<(RecordingStart, Vec<Event>)>> {
        let start: Option<String> = self
            .conn
            .query_row("SELECT doc FROM cardio_recordings WHERE id = ?1", [id], |r| r.get(0))
            .optional()?;
        let Some(start) = start else { return Ok(None) };
        let mut select = self.conn.prepare(
            "SELECT events FROM cardio_recording_parts WHERE recording_id = ?1 ORDER BY position",
        )?;
        let mut events = Vec::new();
        for part in select.query_map([id], |r| r.get::<_, String>(0))? {
            events.extend(serde_json::from_str::<Vec<Event>>(&part?)?);
        }
        Ok(Some((serde_json::from_str(&start)?, events)))
    }

    /// The ids of the recordings that are not saved yet, newest first.
    pub fn recordings(&self) -> Result<Vec<String>> {
        let mut select = self
            .conn
            .prepare("SELECT id FROM cardio_recordings ORDER BY started_at_ms DESC, id DESC")?;
        let rows = select.query_map([], |r| r.get(0))?;
        Ok(rows.collect::<rusqlite::Result<_>>()?)
    }

    /// The recording becomes a record with a route, all at once.
    pub fn finish_recording(&mut self, record: &Record, route: &Route, now_ms: i64) -> Result<()> {
        let tx = self.conn.transaction()?;
        documents::save(&tx, RECORDS, (&record.id, record.at), record, now_ms)?;
        save_route(&tx, &record.id, route)?;
        tx.execute("DELETE FROM cardio_recordings WHERE id = ?1", [&record.id])?;
        tx.commit()?;
        Ok(())
    }

    /// Lets go of a recording and all that happened in it. `false` when there is none.
    pub fn discard_recording(&mut self, id: &str) -> Result<bool> {
        Ok(self.conn.execute("DELETE FROM cardio_recordings WHERE id = ?1", [id])? == 1)
    }
}
