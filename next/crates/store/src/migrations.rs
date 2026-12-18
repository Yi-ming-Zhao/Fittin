//! Numbered schema migrations. The schema version is SQLite's `user_version`.
//!
//! Rules: never edit a migration that has shipped; add a new one. Each migration runs in the
//! same transaction as the version bump, so a crash leaves the old schema intact.

use rusqlite::{Connection, Transaction};

use crate::{Result, StoreError};

#[derive(Debug)]
pub struct Migration {
    pub version: i64,
    pub name: &'static str,
    pub apply: fn(&Transaction<'_>) -> rusqlite::Result<()>,
}

/// All migrations, in order. `version` must equal the position + 1.
pub const MIGRATIONS: &[Migration] = &[
    Migration { version: 1, name: "plans and programs", apply: v1 },
    Migration { version: 2, name: "settings", apply: v2 },
];

pub const LATEST: i64 = MIGRATIONS.len() as i64;

pub(crate) fn migrate(conn: &mut Connection) -> Result<()> {
    let tx = conn.transaction()?;
    let found: i64 = tx.pragma_query_value(None, "user_version", |r| r.get(0))?;
    if found > LATEST {
        return Err(StoreError::NewerSchema { found, supported: LATEST });
    }
    for m in MIGRATIONS.iter().filter(|m| m.version > found) {
        (m.apply)(&tx)?;
        tx.pragma_update(None, "user_version", m.version)?;
    }
    tx.commit()?;
    Ok(())
}

fn v1(tx: &Transaction<'_>) -> rusqlite::Result<()> {
    tx.execute_batch(
        "
        -- Sync columns on every syncable table: `rev` is the server revision (NULL until the
        -- first push), `deleted` is a tombstone kept until the server confirms it.
        CREATE TABLE plan_templates (
            id            TEXT PRIMARY KEY,
            name          TEXT NOT NULL,
            engine_family TEXT NOT NULL,
            built_in      INTEGER NOT NULL DEFAULT 0,
            doc           TEXT NOT NULL,            -- 1.x template JSON
            updated_at_ms INTEGER NOT NULL,
            rev           INTEGER,
            deleted       INTEGER NOT NULL DEFAULT 0
        ) STRICT;

        CREATE TABLE program_instances (
            id                    TEXT PRIMARY KEY,
            template_id           TEXT NOT NULL,
            current_workout_index INTEGER NOT NULL,
            training_maxes        TEXT NOT NULL,    -- {lift: kg}
            progress              TEXT NOT NULL,    -- engineState JSON
            active                INTEGER NOT NULL DEFAULT 0,
            updated_at_ms         INTEGER NOT NULL,
            rev                   INTEGER,
            deleted               INTEGER NOT NULL DEFAULT 0
        ) STRICT;
        -- At most one active program.
        CREATE UNIQUE INDEX one_active_program ON program_instances(active) WHERE active = 1;

        CREATE TABLE exercise_states (
            instance_id   TEXT NOT NULL REFERENCES program_instances(id) ON DELETE CASCADE,
            position      INTEGER NOT NULL,         -- keeps the 1.x list order
            exercise_id   TEXT NOT NULL,            -- template exercise slot
            workout_id    TEXT NOT NULL,
            exercise_name TEXT NOT NULL,
            base_weight   REAL NOT NULL,
            stage_id      TEXT NOT NULL,
            history       TEXT NOT NULL,            -- JSON array of workout ids
            PRIMARY KEY (instance_id, position)
        ) STRICT;
        ",
    )
}

fn v2(tx: &Transaction<'_>) -> rusqlite::Result<()> {
    tx.execute_batch(
        "
        -- One row per preference the athlete has chosen. A missing row means the default.
        CREATE TABLE settings (
            key           TEXT PRIMARY KEY,
            value         TEXT NOT NULL,
            updated_at_ms INTEGER NOT NULL,
            rev           INTEGER
        ) STRICT;
        ",
    )
}
