//! 2.0 programs and the runs through them.
//!
//! The state of a run is never stored. [`Store::run_events`] gives what it is calculated
//! from, in order, for `fittin_engine::run::replay`.

use fittin_engine::run::{Change, Checkpoint, Event, Timed, Timeline};
use fittin_plan::program::Program;
use rusqlite::{OptionalExtension, params};

use crate::{Result, Store};

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Run {
    pub id: String,
    pub program_id: String,
    pub program_version: i64,
    pub checkpoint: Checkpoint,
    pub started_at_ms: i64,
    pub ended_at_ms: Option<i64>,
    pub active: bool,
}

impl Store {
    /// Saves a program and gives its version: a new one, unless the newest saved version
    /// is exactly this program. A program that was deleted is there again.
    pub fn save_program(&mut self, program: &Program, now_ms: i64) -> Result<i64> {
        let doc = serde_json::to_string(program)?;
        let tx = self.conn.transaction()?;
        let newest: Option<(i64, String)> = tx
            .query_row(
                "SELECT version, doc FROM programs WHERE id = ?1 ORDER BY version DESC LIMIT 1",
                [&program.id],
                |r| Ok((r.get(0)?, r.get(1)?)),
            )
            .optional()?;
        let version = match newest {
            Some((version, saved)) if saved == doc => {
                tx.execute(
                    "UPDATE programs SET deleted = 0 WHERE id = ?1 AND version = ?2 AND deleted = 1",
                    params![program.id, version],
                )?;
                tx.commit()?;
                return Ok(version);
            }
            Some((version, _)) => version + 1,
            None => 1,
        };
        tx.execute(
            "INSERT INTO programs (id, version, name, doc, created_at_ms)
             VALUES (?1, ?2, ?3, ?4, ?5)",
            params![program.id, version, program.name.text, doc, now_ms],
        )?;
        tx.commit()?;
        Ok(version)
    }

    /// Also a deleted one: a run through it can still be read.
    pub(crate) fn read_program(&self, id: &str, version: i64) -> Result<Option<Program>> {
        let doc: Option<String> = self
            .conn
            .query_row(
                "SELECT doc FROM programs WHERE id = ?1 AND version = ?2",
                params![id, version],
                |r| r.get(0),
            )
            .optional()?;
        Ok(match doc {
            Some(doc) => Some(serde_json::from_str(&doc)?),
            None => None,
        })
    }

    pub fn newest_program_version(&self, id: &str) -> Result<Option<i64>> {
        Ok(self.conn.query_row(
            "SELECT max(version) FROM programs WHERE id = ?1 AND deleted = 0",
            [id],
            |r| r.get(0),
        )?)
    }

    /// The programs the lifter made or imported, the one saved last first: their ids and
    /// newest versions. The runs of a built-in program save versions of it too, and those
    /// are not listed.
    pub fn own_programs(&self) -> Result<Vec<(String, i64)>> {
        let mut select = self.conn.prepare_cached(
            "SELECT id, max(version) AS version FROM programs
             WHERE deleted = 0 AND id NOT IN (SELECT id FROM plan_templates WHERE built_in = 1)
             GROUP BY id ORDER BY max(created_at_ms) DESC, id",
        )?;
        let rows = select.query_map([], |r| Ok((r.get(0)?, r.get(1)?)))?;
        Ok(rows.collect::<rusqlite::Result<_>>()?)
    }

    /// Takes a program out of the list. Its runs and their workouts stay and can still be
    /// read. `false` when there is no such program.
    pub fn delete_program(&mut self, id: &str, now_ms: i64) -> Result<bool> {
        let tx = self.conn.transaction()?;
        let saved =
            tx.execute("UPDATE programs SET deleted = 1 WHERE id = ?1 AND deleted = 0", [id])?;
        // One that 1.x made and nobody has saved since.
        let old = tx.execute(
            "UPDATE plan_templates SET deleted = 1, updated_at_ms = ?2
             WHERE id = ?1 AND deleted = 0 AND built_in = 0",
            params![id, now_ms],
        )?;
        tx.commit()?;
        Ok(saved + old > 0)
    }

    /// Saves a new run. `false` when a run with this id is there already, or its program
    /// version is not saved; nothing is changed then. `active` and `ended_at_ms` of `run`
    /// are not used: a new run is neither.
    pub fn add_run(&mut self, run: &Run) -> Result<bool> {
        let tx = self.conn.transaction()?;
        let program: bool = tx.query_row(
            "SELECT count(*) FROM programs WHERE id = ?1 AND version = ?2 AND deleted = 0",
            params![run.program_id, run.program_version],
            |r| r.get(0),
        )?;
        if !program {
            return Ok(false);
        }
        let added = tx.execute(
            "INSERT INTO runs (id, program_id, program_version, checkpoint, started_at_ms)
             VALUES (?1, ?2, ?3, ?4, ?5) ON CONFLICT(id) DO NOTHING",
            params![
                run.id,
                run.program_id,
                run.program_version,
                serde_json::to_string(&run.checkpoint)?,
                run.started_at_ms
            ],
        )? == 1;
        tx.commit()?;
        Ok(added)
    }

    pub fn run(&self, id: &str) -> Result<Option<Run>> {
        let found = self
            .conn
            .query_row(
                "SELECT program_id, program_version, checkpoint, started_at_ms, ended_at_ms, active
                 FROM runs WHERE id = ?1 AND deleted = 0",
                [id],
                |r| {
                    Ok((
                        r.get::<_, String>(0)?,
                        r.get::<_, i64>(1)?,
                        r.get::<_, String>(2)?,
                        r.get::<_, i64>(3)?,
                        r.get::<_, Option<i64>>(4)?,
                        r.get::<_, bool>(5)?,
                    ))
                },
            )
            .optional()?;
        let Some((program_id, program_version, checkpoint, started_at_ms, ended_at_ms, active)) =
            found
        else {
            return Ok(None);
        };
        Ok(Some(Run {
            id: id.to_owned(),
            program_id,
            program_version,
            checkpoint: serde_json::from_str(&checkpoint)?,
            started_at_ms,
            ended_at_ms,
            active,
        }))
    }

    /// Makes `id` the only active run, or no run when it is `None` or not a run that
    /// goes on.
    pub fn set_active_run(&mut self, id: Option<&str>) -> Result<()> {
        let tx = self.conn.transaction()?;
        tx.execute("UPDATE runs SET active = 0 WHERE active = 1", [])?;
        if let Some(id) = id {
            tx.execute(
                "UPDATE runs SET active = 1 WHERE id = ?1 AND deleted = 0 AND ended_at_ms IS NULL",
                [id],
            )?;
        }
        tx.commit()?;
        Ok(())
    }

    pub fn active_run_id(&self) -> Result<Option<String>> {
        Ok(self
            .conn
            .query_row("SELECT id FROM runs WHERE active = 1 AND deleted = 0", [], |r| r.get(0))
            .optional()?)
    }

    /// The lifter ended the run. Its workouts stay; it is no longer the active one.
    /// `false` when there is no such run or it was ended before.
    pub fn end_run(&mut self, id: &str, at_ms: i64) -> Result<bool> {
        Ok(self.conn.execute(
            "UPDATE runs SET ended_at_ms = ?2, active = 0
             WHERE id = ?1 AND deleted = 0 AND ended_at_ms IS NULL",
            params![id, at_ms],
        )? == 1)
    }

    /// The run goes on where it was. `false` when there is no such run or it was not ended.
    pub fn resume_run(&mut self, id: &str) -> Result<bool> {
        Ok(self.conn.execute(
            "UPDATE runs SET ended_at_ms = NULL
             WHERE id = ?1 AND deleted = 0 AND ended_at_ms IS NOT NULL",
            [id],
        )? == 1)
    }

    /// The runs of a program, the one started last first.
    pub fn runs_of(&self, program: &str) -> Result<Vec<String>> {
        let mut select = self.conn.prepare_cached(
            "SELECT id FROM runs WHERE program_id = ?1 AND deleted = 0
             ORDER BY started_at_ms DESC, id DESC",
        )?;
        let rows = select.query_map([program], |r| r.get(0))?;
        Ok(rows.collect::<rusqlite::Result<_>>()?)
    }

    /// Saves something the lifter decided by hand. `false` when a change with this id is
    /// saved for the run already, or there is no such run.
    pub fn push_run_change(
        &mut self,
        run: &str,
        id: &str,
        at_ms: i64,
        change: &Change,
    ) -> Result<bool> {
        self.known.forget_timelines();
        Ok(self.conn.execute(
            "INSERT INTO run_changes (run_id, id, at_ms, doc)
             SELECT ?1, ?2, ?3, ?4 WHERE EXISTS (SELECT 1 FROM runs WHERE id = ?1 AND deleted = 0)
             ON CONFLICT(run_id, id) DO NOTHING",
            params![run, id, at_ms, serde_json::to_string(change)?],
        )? == 1)
    }

    /// Everything the state of a run is calculated from: its finished workouts and the
    /// lifter's changes, in the order they took place.
    ///
    /// A workout stands where it was started, a change where it was made. Those are the
    /// times the lifter sees and can correct, so the order is the same on every device
    /// that has the same records; at the same millisecond the ids decide.
    pub fn run_events(&self, run: &str) -> Result<Vec<Event>> {
        let timeline = self.run_timeline(run)?;
        Ok(timeline.events().iter().map(|timed| timed.event.clone()).collect())
    }

    /// The events of [`Store::run_events`], each with its time and id.
    pub(crate) fn read_timeline(&self, run: &str) -> Result<Timeline> {
        let mut events = Vec::new();
        let mut select = self.conn.prepare_cached(
            "SELECT id FROM workouts WHERE run_id = ?1 AND deleted = 0
                 AND finished_at_ms IS NOT NULL AND discarded_at_ms IS NULL",
        )?;
        let ids: Vec<String> =
            select.query_map([run], |r| r.get(0))?.collect::<rusqlite::Result<_>>()?;
        for id in ids {
            let done = self.workout_now(&id)?;
            if let Some((at, done)) = done.and_then(|w| Some((w.started_at, w.done()?))) {
                events.push(Timed { at, id, event: Event::Workout(done) });
            }
        }
        let mut select =
            self.conn.prepare_cached("SELECT id, at_ms, doc FROM run_changes WHERE run_id = ?1")?;
        let rows = select.query_map([run], |r| {
            Ok((r.get::<_, String>(0)?, r.get::<_, i64>(1)?, r.get::<_, String>(2)?))
        })?;
        for row in rows {
            let (id, at, doc) = row?;
            events.push(Timed { at, id, event: Event::Change(serde_json::from_str(&doc)?) });
        }
        Ok(Timeline::new(events))
    }
}
