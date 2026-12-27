//! `fittin-store`: the only crate that writes SQL on the device.
//!
//! * [`Store::open`] applies pragmas and runs pending [`migrations`] in one transaction.
//! * One module per aggregate ([`agent`], [`body`], [`cardio`], [`check_ins`], [`exercises`],
//!   [`gyms`], [`palettes`], [`plans`], [`programs`], [`runs`], [`workouts`], [`settings`]) owns that
//!   aggregate's tables.
//!   Every write that touches more than one row runs in a single transaction.
//! * A workout and the state of a run are never stored as a finished result: a workout is its
//!   start plus its commands, a run is its checkpoint plus its events. Writing is adding a
//!   row, so there is no moment at which a kill leaves half a workout.
//! * What has been read is kept in memory (`known`), as parsing it is the slow part.
//! * [`backup`] copies the whole database: daily, before a schema update, before a restore.
//! * [`sync`] reads what changed for the account and writes what comes from it, in one
//!   transaction.
//! * `aside` keeps the data of other accounts, each a whole database of its own.
//! * [`whole`] writes everything out for the lifter, or deletes everything.
//! * [`taken`] reads back in what `whole` wrote.
//! * Documents the app edits as whole trees (plan templates, program progress) are stored
//!   as JSON in the 1.x wire format; rows the app queries are normal columns.

pub mod agent;
pub mod aside;
pub mod backup;
pub mod body;
pub mod cardio;
pub mod check_ins;
pub mod clips;
mod documents;
pub mod exercises;
pub mod gyms;
mod known;
pub mod migrations;
pub mod palettes;
pub mod plans;
pub mod programs;
pub mod runs;
pub mod settings;
pub mod sync;
pub mod taken;
pub mod whole;
pub mod workouts;

use std::path::Path;

use rusqlite::Connection;

pub use documents::Kept;

#[derive(Debug, thiserror::Error)]
pub enum StoreError {
    #[error("database error: {0}")]
    Sqlite(#[from] rusqlite::Error),
    #[error("stored document is not valid: {0}")]
    Document(#[from] serde_json::Error),
    /// The file was written by a newer app version. Opening it could lose data.
    #[error("database schema {found} is newer than this app supports ({supported})")]
    NewerSchema { found: i64, supported: i64 },
    /// The file is not a whole database.
    #[error("the database file is damaged: {0}")]
    Damaged(String),
    #[error("file error: {0}")]
    Io(#[from] std::io::Error),
    #[error("the path of a database must be valid UTF-8")]
    Path,
}

impl StoreError {
    /// A row did not fit the rules of its table, for example a command without its workout.
    /// The database itself is fine.
    pub fn is_broken_rule(&self) -> bool {
        matches!(
            self,
            Self::Sqlite(rusqlite::Error::SqliteFailure(error, _))
                if error.code == rusqlite::ErrorCode::ConstraintViolation
        )
    }
}

pub type Result<T> = std::result::Result<T, StoreError>;

#[derive(Debug)]
pub struct Store {
    conn: Connection,
    known: known::Known,
}

impl Store {
    /// Opens (or creates) the database file and brings its schema up to date.
    pub fn open(path: impl AsRef<Path>) -> Result<Self> {
        Self::init(Self::connect(path)?)
    }

    fn connect(path: impl AsRef<Path>) -> Result<Connection> {
        let conn = Connection::open(path)?;
        // Browser storage has no shared memory, so no WAL. One worker owns the file.
        let journal = if cfg!(target_family = "wasm") { "TRUNCATE" } else { "WAL" };
        conn.pragma_update(None, "journal_mode", journal)?;
        // Every command is on the disk before it is answered: a set that the app showed
        // as saved survives a dead battery. It costs one sync for each tap.
        conn.pragma_update(None, "synchronous", "FULL")?;
        // On Apple systems a plain sync leaves the data in the drive's cache.
        conn.pragma_update(None, "fullfsync", "ON")?;
        Ok(conn)
    }

    /// A private in-memory database, for tests and previews.
    pub fn open_in_memory() -> Result<Self> {
        Self::init(Connection::open_in_memory()?)
    }

    fn init(mut conn: Connection) -> Result<Self> {
        conn.pragma_update(None, "foreign_keys", "ON")?;
        // What is deleted is overwritten, not only left out.
        conn.pragma_update(None, "secure_delete", "ON")?;
        conn.busy_timeout(std::time::Duration::from_secs(5))?;
        migrations::migrate(&mut conn)?;
        Ok(Self { conn, known: known::Known::default() })
    }

    /// Current schema version (`PRAGMA user_version`).
    pub fn schema_version(&self) -> Result<i64> {
        Ok(self.conn.pragma_query_value(None, "user_version", |r| r.get(0))?)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn only_a_row_against_the_rules_is_a_broken_rule() {
        let failure = |code| {
            let error = rusqlite::ffi::Error::new(code);
            StoreError::Sqlite(rusqlite::Error::SqliteFailure(error, None))
        };
        assert!(failure(rusqlite::ffi::SQLITE_CONSTRAINT).is_broken_rule());
        assert!(!failure(rusqlite::ffi::SQLITE_FULL).is_broken_rule());
        assert!(!StoreError::Path.is_broken_rule());
    }
}
