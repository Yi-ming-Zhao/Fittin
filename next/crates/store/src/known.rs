//! What has been read already. Parsing the stored text of a workout or a program takes
//! far longer than anything that is calculated from it, and almost every answer needs all
//! workouts of a run. So the workouts as they stand and the programs are kept in memory.
//!
//! This is never the truth: a workout is forgotten before it is written to, and everything
//! is forgotten after a restore or when another connection has written to the file. Nothing
//! is remembered while a transaction is open: it borrows the connection for itself, so the
//! functions here cannot be called, and a write that is undone leaves nothing behind.

use std::cell::{Cell, RefCell};
use std::collections::HashMap;
use std::sync::Arc;

use fittin_plan::program::Program;
use fittin_session::Workout;
use rusqlite::Connection;

use crate::{Result, Store};

#[derive(Debug, Default)]
pub(crate) struct Known {
    workouts: RefCell<HashMap<String, Arc<Workout>>>,
    /// By id and version. A saved version never changes.
    programs: RefCell<HashMap<(String, i64), Arc<Program>>>,
    /// SQLite's count of the writes of other connections, when it was last looked at.
    others: Cell<i64>,
}

impl Known {
    pub(crate) fn forget(&self, workout: &str) {
        self.workouts.borrow_mut().remove(workout);
    }

    pub(crate) fn forget_all(&self) {
        self.workouts.borrow_mut().clear();
        self.programs.borrow_mut().clear();
    }

    /// Forgets everything when another connection has written since the last look.
    fn look(&self, conn: &Connection) -> Result<()> {
        let mut select = conn.prepare_cached("PRAGMA data_version")?;
        let others = select.query_row([], |r| r.get(0))?;
        if self.others.replace(others) != others {
            self.forget_all();
        }
        Ok(())
    }
}

impl Store {
    /// The workout as it stands after all its commands. `None` when there is none.
    pub fn workout_now(&self, id: &str) -> Result<Option<Arc<Workout>>> {
        self.known.look(&self.conn)?;
        if let Some(workout) = self.known.workouts.borrow().get(id) {
            return Ok(Some(Arc::clone(workout)));
        }
        let Some(record) = self.workout(id)? else { return Ok(None) };
        let workout = Arc::new(record.workout());
        self.known.workouts.borrow_mut().insert(id.to_owned(), Arc::clone(&workout));
        Ok(Some(workout))
    }

    pub fn program(&self, id: &str, version: i64) -> Result<Option<Arc<Program>>> {
        self.known.look(&self.conn)?;
        let key = (id.to_owned(), version);
        if let Some(program) = self.known.programs.borrow().get(&key) {
            return Ok(Some(Arc::clone(program)));
        }
        let Some(program) = self.read_program(id, version)?.map(Arc::new) else { return Ok(None) };
        self.known.programs.borrow_mut().insert(key, Arc::clone(&program));
        Ok(Some(program))
    }
}
