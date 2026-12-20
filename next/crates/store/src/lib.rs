//! `fittin-store`: the only crate that writes SQL on the device.
//!
//! * [`Store::open`] applies pragmas and runs pending [`migrations`] in one transaction.
//! * One module per aggregate ([`plans`], [`programs`], [`runs`], [`workouts`], [`settings`])
//!   owns that aggregate's tables.
//!   Every write that touches more than one row runs in a single transaction.
//! * A workout and the state of a run are never stored as a finished result: a workout is its
//!   start plus its commands, a run is its checkpoint plus its events. Writing is adding a
//!   row, so there is no moment at which a kill leaves half a workout.
//! * Documents the app edits as whole trees (plan templates, program progress) are stored
//!   as JSON in the 1.x wire format; rows the app queries are normal columns.

pub mod migrations;
pub mod plans;
pub mod programs;
pub mod runs;
pub mod settings;
pub mod workouts;

use std::path::Path;

use rusqlite::Connection;

#[derive(Debug, thiserror::Error)]
pub enum StoreError {
    #[error("database error: {0}")]
    Sqlite(#[from] rusqlite::Error),
    #[error("stored document is not valid: {0}")]
    Document(#[from] serde_json::Error),
    /// The file was written by a newer app version. Opening it could lose data.
    #[error("database schema {found} is newer than this app supports ({supported})")]
    NewerSchema { found: i64, supported: i64 },
}

pub type Result<T> = std::result::Result<T, StoreError>;

#[derive(Debug)]
pub struct Store {
    conn: Connection,
}

impl Store {
    /// Opens (or creates) the database file and brings its schema up to date.
    pub fn open(path: impl AsRef<Path>) -> Result<Self> {
        let conn = Connection::open(path)?;
        if cfg!(target_family = "wasm") {
            // Browser storage has no shared memory, so no WAL. One worker owns the file.
            conn.pragma_update(None, "journal_mode", "TRUNCATE")?;
            conn.pragma_update(None, "synchronous", "FULL")?;
        } else {
            conn.pragma_update(None, "journal_mode", "WAL")?;
            conn.pragma_update(None, "synchronous", "NORMAL")?;
        }
        Self::init(conn)
    }

    /// A private in-memory database, for tests and previews.
    pub fn open_in_memory() -> Result<Self> {
        Self::init(Connection::open_in_memory()?)
    }

    fn init(mut conn: Connection) -> Result<Self> {
        conn.pragma_update(None, "foreign_keys", "ON")?;
        conn.busy_timeout(std::time::Duration::from_secs(5))?;
        migrations::migrate(&mut conn)?;
        Ok(Self { conn })
    }

    /// Current schema version (`PRAGMA user_version`).
    pub fn schema_version(&self) -> Result<i64> {
        Ok(self.conn.pragma_query_value(None, "user_version", |r| r.get(0))?)
    }
}
