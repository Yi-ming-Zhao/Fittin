//! Workouts: the start and the commands of each (`fittin_session::Record`).

use fittin_session::{Command, Record, Start, Workout};
use rusqlite::{OptionalExtension, Transaction, params};

use crate::{Result, Store};

/// What became of a command that was to be saved.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Pushed {
    Added,
    /// A command with this id is saved already; nothing changed.
    Known,
    NoSuchWorkout,
}

/// A line of a list of workouts.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct WorkoutRow {
    pub id: String,
    pub run: Option<String>,
    pub started_at_ms: i64,
    pub finished_at_ms: Option<i64>,
    pub discarded_at_ms: Option<i64>,
}

const ROW: &str = "id, run_id, started_at_ms, finished_at_ms, discarded_at_ms";

fn row(r: &rusqlite::Row<'_>) -> rusqlite::Result<WorkoutRow> {
    Ok(WorkoutRow {
        id: r.get(0)?,
        run: r.get(1)?,
        started_at_ms: r.get(2)?,
        finished_at_ms: r.get(3)?,
        discarded_at_ms: r.get(4)?,
    })
}

pub(crate) fn load(tx: &rusqlite::Connection, id: &str) -> Result<Option<Record>> {
    let start: Option<String> = tx
        .query_row("SELECT start FROM workouts WHERE id = ?1 AND deleted = 0", [id], |r| r.get(0))
        .optional()?;
    let Some(start) = start else { return Ok(None) };
    let start: Start = serde_json::from_str(&start)?;
    let mut select = tx.prepare_cached(
        "SELECT id, at_ms, changes FROM workout_commands WHERE workout_id = ?1 AND held = 0
         ORDER BY position",
    )?;
    let rows = select.query_map([id], |r| {
        Ok((r.get::<_, String>(0)?, r.get::<_, i64>(1)?, r.get::<_, String>(2)?))
    })?;
    let mut commands = Vec::new();
    for row in rows {
        let (id, at, changes) = row?;
        commands.push(Command { id, at, changes: serde_json::from_str(&changes)? });
    }
    Ok(Some(Record { id: id.to_owned(), start, commands }))
}

/// Whether the command is there, but kept out of the record ([`fittin_session::merge::held`]).
fn is_held(tx: &Transaction<'_>, workout: &str, command: &str) -> Result<bool> {
    Ok(tx.query_row(
        "SELECT EXISTS (SELECT 1 FROM workout_commands
                        WHERE workout_id = ?1 AND id = ?2 AND held = 1)",
        [workout, command],
        |r| r.get(0),
    )?)
}

/// Adds a command after all others.
pub(crate) fn add_command(tx: &Transaction<'_>, workout: &str, command: &Command) -> Result<()> {
    tx.execute(
        "INSERT INTO workout_commands (workout_id, position, id, at_ms, changes)
         VALUES (?1, (SELECT coalesce(max(position) + 1, 0) FROM workout_commands
                      WHERE workout_id = ?1), ?2, ?3, ?4)",
        params![workout, command.id, command.at, serde_json::to_string(&command.changes)?],
    )?;
    Ok(())
}

/// Writes the copies of what the record amounts to.
pub(crate) fn write_summary(tx: &Transaction<'_>, workout: &Workout) -> Result<()> {
    tx.execute(
        "UPDATE workouts SET run_id = ?2, started_at_ms = ?3, finished_at_ms = ?4,
             discarded_at_ms = ?5 WHERE id = ?1",
        params![
            workout.id,
            workout.source.as_ref().map(|source| &source.run),
            workout.started_at,
            workout.finished_at,
            workout.discarded_at
        ],
    )?;
    Ok(())
}

impl Store {
    /// Saves a new workout with the commands it has. `false` when a workout with this id
    /// is there already; nothing is changed then.
    pub fn add_workout(&mut self, record: &Record) -> Result<bool> {
        Ok(self.add_workouts(std::slice::from_ref(record))? == 1)
    }

    /// Adds workouts, all of them or none. A workout whose id is there already is left as
    /// it is. Gives how many were added.
    pub fn add_workouts(&mut self, records: &[Record]) -> Result<usize> {
        for record in records {
            self.known.forget(&record.id);
        }
        // One that was only started is in no timeline.
        if records.iter().any(|record| !record.commands.is_empty()) {
            self.known.forget_timelines();
        }
        let tx = self.conn.transaction()?;
        let mut count = 0;
        for record in records {
            count += usize::from(add(&tx, record)?);
        }
        tx.commit()?;
        Ok(count)
    }

    /// Whether there is or was a workout with this id, also one that is purged.
    pub fn has_workout_id(&self, id: &str) -> Result<bool> {
        Ok(self.conn.query_row("SELECT count(*) FROM workouts WHERE id = ?1", [id], |row| {
            row.get::<_, i64>(0)
        })? > 0)
    }

    /// Saves one command of a workout, in one transaction.
    pub fn push_command(&mut self, workout: &str, command: &Command) -> Result<Pushed> {
        // With nothing to keep, no run is looked at.
        self.push_command_keeping(workout, command, "", &[])
    }

    /// Saves one command of a workout together with changes of its run, all or nothing:
    /// a correction of an old workout, and the changes that hold on to the loads the
    /// lifter chose to keep. When the command is saved already, nothing is added.
    pub fn push_command_keeping(
        &mut self,
        workout: &str,
        command: &Command,
        run: &str,
        keep: &[(String, i64, fittin_engine::run::Change)],
    ) -> Result<Pushed> {
        self.known.forget(workout);
        let tx = self.conn.transaction()?;
        let Some(mut record) = load(&tx, workout)? else { return Ok(Pushed::NoSuchWorkout) };
        if !record.push(command.clone()) || is_held(&tx, workout, &command.id)? {
            return Ok(Pushed::Known);
        }
        add_command(&tx, workout, command)?;
        let now = record.workout();
        // Finished now, or the run changes with it.
        if now.finished_at.is_some() || !keep.is_empty() {
            self.known.forget_timelines();
        }
        write_summary(&tx, &now)?;
        for (id, at_ms, change) in keep {
            tx.execute(
                "INSERT INTO run_changes (run_id, id, at_ms, doc)
                 SELECT ?1, ?2, ?3, ?4
                 WHERE EXISTS (SELECT 1 FROM runs WHERE id = ?1 AND deleted = 0)
                 ON CONFLICT(run_id, id) DO NOTHING",
                params![run, id, at_ms, serde_json::to_string(change)?],
            )?;
        }
        tx.commit()?;
        Ok(Pushed::Added)
    }

    pub fn workout(&self, id: &str) -> Result<Option<Record>> {
        load(&self.conn, id)
    }

    fn workout_rows(&self, condition: &str) -> Result<Vec<WorkoutRow>> {
        let sql = format!(
            "SELECT {ROW} FROM workouts WHERE deleted = 0 AND {condition}
             ORDER BY started_at_ms, id"
        );
        let mut select = self.conn.prepare_cached(&sql)?;
        let rows = select.query_map([], row)?;
        Ok(rows.collect::<rusqlite::Result<_>>()?)
    }

    /// Workouts that are neither finished nor put away, oldest first. There can be more
    /// than one: nothing is closed or removed for the lifter.
    pub fn open_workouts(&self) -> Result<Vec<WorkoutRow>> {
        self.workout_rows("finished_at_ms IS NULL AND discarded_at_ms IS NULL")
    }

    pub fn finished_workouts(&self) -> Result<Vec<WorkoutRow>> {
        self.workout_rows("finished_at_ms IS NOT NULL AND discarded_at_ms IS NULL")
    }

    /// Workouts the lifter put away. They can be restored until they are purged.
    pub fn discarded_workouts(&self) -> Result<Vec<WorkoutRow>> {
        self.workout_rows("discarded_at_ms IS NOT NULL")
    }

    /// Removes for good the workouts that were put away before `before_ms`, and says how
    /// many. Their rows stay as empty markers. A workout that is in the account stays: another
    /// device may still have a set for it that is not sent.
    pub fn purge_discarded(&mut self, before_ms: i64) -> Result<usize> {
        self.known.forget_all();
        let tx = self.conn.transaction()?;
        tx.execute(
            "DELETE FROM workout_commands WHERE workout_id IN (SELECT id FROM workouts
                 WHERE deleted = 0 AND rev IS NULL AND discarded_at_ms < ?1)",
            [before_ms],
        )?;
        let purged = tx.execute(
            "UPDATE workouts SET deleted = 1, start = '{\"at\":0}', run_id = NULL
             WHERE deleted = 0 AND rev IS NULL AND discarded_at_ms < ?1",
            [before_ms],
        )?;
        tx.commit()?;
        Ok(purged)
    }
}

fn add(tx: &rusqlite::Transaction<'_>, record: &Record) -> Result<bool> {
    let added = tx.execute(
        "INSERT INTO workouts (id, start, started_at_ms) VALUES (?1, ?2, ?3)
         ON CONFLICT(id) DO NOTHING",
        params![record.id, serde_json::to_string(&record.start)?, record.start.at],
    )? == 1;
    if added {
        // A record with the same command twice is saved as it is read: once.
        let mut kept = Record::new(record.id.clone(), record.start.clone());
        for command in &record.commands {
            if kept.push(command.clone()) {
                add_command(tx, &record.id, command)?;
            }
        }
        write_summary(tx, &kept.workout())?;
    }
    Ok(added)
}
