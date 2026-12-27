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

/// All migrations, in order.
pub const MIGRATIONS: &[Migration] = &[
    Migration { version: 1, name: "plans and programs", apply: v1 },
    Migration { version: 2, name: "settings", apply: v2 },
    Migration { version: 3, name: "programs, runs and workouts", apply: v3 },
    Migration { version: 4, name: "exercises of the lifter", apply: v4 },
    Migration { version: 5, name: "gyms and palettes", apply: v5 },
    Migration { version: 6, name: "body and cardio", apply: v6 },
    Migration { version: 7, name: "the assistant", apply: v7 },
    Migration { version: 8, name: "sync", apply: v8 },
    Migration { version: 9, name: "videos of sets", apply: v9 },
    Migration { version: 10, name: "private check-ins", apply: v10 },
];

pub const LATEST: i64 = MIGRATIONS[MIGRATIONS.len() - 1].version;

pub(crate) fn migrate(conn: &mut Connection) -> Result<()> {
    migrate_to(conn, LATEST)
}

/// Brings a database to an older schema than today's, to read data that was written with it.
pub(crate) fn migrate_to(conn: &mut Connection, version: i64) -> Result<()> {
    let tx = conn.transaction()?;
    let found: i64 = tx.pragma_query_value(None, "user_version", |r| r.get(0))?;
    if found > LATEST {
        return Err(StoreError::NewerSchema { found, supported: LATEST });
    }
    for m in MIGRATIONS.iter().filter(|m| m.version > found && m.version <= version) {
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

fn v3(tx: &Transaction<'_>) -> rusqlite::Result<()> {
    tx.execute_batch(
        "
        -- A 2.0 program. Every edit is a new version, so a run keeps the program it was
        -- started with and old workouts can always be replayed.
        CREATE TABLE programs (
            id            TEXT NOT NULL,
            version       INTEGER NOT NULL,
            name          TEXT NOT NULL,
            doc           TEXT NOT NULL,            -- fittin_plan::program::Program
            created_at_ms INTEGER NOT NULL,
            rev           INTEGER,
            deleted       INTEGER NOT NULL DEFAULT 0,
            PRIMARY KEY (id, version)
        ) STRICT;

        -- One go through a program. Its state is not stored: it is the checkpoint, the
        -- finished workouts of the run and the changes below, replayed in order.
        CREATE TABLE runs (
            id              TEXT PRIMARY KEY,
            program_id      TEXT NOT NULL,
            program_version INTEGER NOT NULL,
            checkpoint      TEXT NOT NULL,          -- fittin_engine::run::Checkpoint
            started_at_ms   INTEGER NOT NULL,
            ended_at_ms     INTEGER,
            active          INTEGER NOT NULL DEFAULT 0,
            rev             INTEGER,
            deleted         INTEGER NOT NULL DEFAULT 0,
            FOREIGN KEY (program_id, program_version) REFERENCES programs(id, version)
        ) STRICT;
        CREATE UNIQUE INDEX one_active_run ON runs(active) WHERE active = 1;

        -- What the lifter decided by hand in a run. Rows are only added.
        CREATE TABLE run_changes (
            run_id TEXT NOT NULL REFERENCES runs(id) ON DELETE CASCADE,
            id     TEXT NOT NULL,                   -- given by the app; a repeat is not added
            at_ms  INTEGER NOT NULL,
            doc    TEXT NOT NULL,                   -- fittin_engine::run::Change
            rev    INTEGER,
            PRIMARY KEY (run_id, id)
        ) STRICT;

        -- A workout is its start and its commands. The other columns are copies of what
        -- the commands amount to, written in the same transaction as each command, for
        -- lists and for finding the workouts of a run.
        CREATE TABLE workouts (
            id              TEXT PRIMARY KEY,
            start           TEXT NOT NULL,          -- fittin_session::Start, never changed
            run_id          TEXT,                   -- no foreign key: a workout outlives its run
            started_at_ms   INTEGER NOT NULL,
            finished_at_ms  INTEGER,
            discarded_at_ms INTEGER,
            rev             INTEGER,
            deleted         INTEGER NOT NULL DEFAULT 0
        ) STRICT;
        CREATE INDEX workouts_by_run ON workouts(run_id, started_at_ms);
        CREATE INDEX workouts_by_time ON workouts(started_at_ms);

        -- Rows are only added: saving a command is one insert.
        CREATE TABLE workout_commands (
            workout_id TEXT NOT NULL REFERENCES workouts(id) ON DELETE CASCADE,
            position   INTEGER NOT NULL,            -- its place in the record, from 0
            id         TEXT NOT NULL,               -- given by the app; a repeat is not added
            at_ms      INTEGER NOT NULL,
            changes    TEXT NOT NULL,               -- [fittin_session::Change]
            rev        INTEGER,
            PRIMARY KEY (workout_id, position),
            UNIQUE (workout_id, id)
        ) STRICT;
        ",
    )
}

fn v4(tx: &Transaction<'_>) -> rusqlite::Result<()> {
    tx.execute_batch(
        "
        -- Exercises the lifter made. A deleted one keeps its document: workouts that have
        -- it are still shown with its name.
        CREATE TABLE exercises (
            id            TEXT PRIMARY KEY,
            doc           TEXT NOT NULL,            -- fittin_library::Exercise
            updated_at_ms INTEGER NOT NULL,
            rev           INTEGER,
            deleted       INTEGER NOT NULL DEFAULT 0
        ) STRICT;
        ",
    )
}

fn v5(tx: &Transaction<'_>) -> rusqlite::Result<()> {
    tx.execute_batch(
        "
        -- Where the lifter trains. A deleted gym keeps its document: the workouts that were
        -- done there are still explained with its plates.
        CREATE TABLE gyms (
            id            TEXT PRIMARY KEY,
            doc           TEXT NOT NULL,            -- fittin_core::GymDoc
            updated_at_ms INTEGER NOT NULL,
            rev           INTEGER,
            deleted       INTEGER NOT NULL DEFAULT 0
        ) STRICT;

        -- Palettes the lifter made.
        CREATE TABLE palettes (
            id            TEXT PRIMARY KEY,
            doc           TEXT NOT NULL,            -- fittin_look::Palette
            created_at_ms INTEGER NOT NULL,
            updated_at_ms INTEGER NOT NULL,
            rev           INTEGER,
            deleted       INTEGER NOT NULL DEFAULT 0
        ) STRICT;
        ",
    )
}

fn v6(tx: &Transaction<'_>) -> rusqlite::Result<()> {
    tx.execute_batch(
        "
        -- What the lifter keeps about body and cardio. All of these have the same shape:
        -- a document, and when it is about, for lists. A deleted one stays as a tombstone.
        CREATE TABLE measurements (
            id            TEXT PRIMARY KEY,
            at_ms         INTEGER NOT NULL,
            doc           TEXT NOT NULL,            -- fittin_body::Measurement
            updated_at_ms INTEGER NOT NULL,
            rev           INTEGER,
            deleted       INTEGER NOT NULL DEFAULT 0
        ) STRICT;
        -- The pictures are files of the app.
        CREATE TABLE photos (
            id            TEXT PRIMARY KEY,
            at_ms         INTEGER NOT NULL,
            doc           TEXT NOT NULL,            -- fittin_body::Photo
            updated_at_ms INTEGER NOT NULL,
            rev           INTEGER,
            deleted       INTEGER NOT NULL DEFAULT 0
        ) STRICT;
        CREATE TABLE cardio_records (
            id            TEXT PRIMARY KEY,
            at_ms         INTEGER NOT NULL,
            doc           TEXT NOT NULL,            -- fittin_cardio::Record
            updated_at_ms INTEGER NOT NULL,
            rev           INTEGER,
            deleted       INTEGER NOT NULL DEFAULT 0
        ) STRICT;
        CREATE TABLE cardio_activities (
            id            TEXT PRIMARY KEY,
            at_ms         INTEGER NOT NULL,         -- when it was made
            doc           TEXT NOT NULL,            -- fittin_cardio::Activity
            updated_at_ms INTEGER NOT NULL,
            rev           INTEGER,
            deleted       INTEGER NOT NULL DEFAULT 0
        ) STRICT;

        -- Where the lifter was. Stays on this device: no `rev`, and nothing that syncs
        -- records looks here.
        CREATE TABLE cardio_routes (
            record_id TEXT PRIMARY KEY,
            doc       TEXT NOT NULL                 -- fittin_cardio::Packed
        ) STRICT;

        -- An activity that is being recorded, or waits to be saved: its start and all that
        -- happened. Rows are only added, so a kill loses a few seconds at most. All of it
        -- goes when the record is saved.
        CREATE TABLE cardio_recordings (
            id            TEXT PRIMARY KEY,
            started_at_ms INTEGER NOT NULL,
            doc           TEXT NOT NULL             -- the start
        ) STRICT;
        CREATE TABLE cardio_recording_parts (
            recording_id TEXT NOT NULL REFERENCES cardio_recordings(id) ON DELETE CASCADE,
            position     INTEGER NOT NULL,
            events       TEXT NOT NULL,             -- [fittin_cardio::Event]
            PRIMARY KEY (recording_id, position)
        ) STRICT;
        ",
    )
}

fn v7(tx: &Transaction<'_>) -> rusqlite::Result<()> {
    tx.execute_batch(
        "
        -- The assistant. All of it stays on this device: no `rev`, and nothing that syncs
        -- looks here. The key of the service is not in the database at all.
        CREATE TABLE agent_settings (
            key   TEXT PRIMARY KEY,
            value TEXT NOT NULL
        ) STRICT;

        CREATE TABLE agent_conversations (
            id            TEXT PRIMARY KEY,
            title         TEXT NOT NULL,
            created_at_ms INTEGER NOT NULL,
            updated_at_ms INTEGER NOT NULL
        ) STRICT;

        -- Rows are only added.
        CREATE TABLE agent_messages (
            conversation_id TEXT NOT NULL REFERENCES agent_conversations(id) ON DELETE CASCADE,
            position        INTEGER NOT NULL,       -- its place in the conversation, from 0
            doc             TEXT NOT NULL,          -- fittin_agent::Message
            PRIMARY KEY (conversation_id, position)
        ) STRICT;

        -- What the assistant proposed and what became of it. No foreign key: a change can
        -- be undone after its conversation was deleted.
        CREATE TABLE agent_proposals (
            id              TEXT PRIMARY KEY,
            conversation_id TEXT NOT NULL,
            at_ms           INTEGER NOT NULL,
            state           TEXT NOT NULL,          -- fittin_agent::proposal::State
            decided_at_ms   INTEGER,
            doc             TEXT NOT NULL
        ) STRICT;

        CREATE TABLE agent_preferences (
            id    TEXT PRIMARY KEY,
            text  TEXT NOT NULL,
            at_ms INTEGER NOT NULL
        ) STRICT;

        -- For finding faults: what happened and how long it took, never what was said.
        CREATE TABLE agent_events (
            id    INTEGER PRIMARY KEY,
            at_ms INTEGER NOT NULL,
            doc   TEXT NOT NULL
        ) STRICT;
        ",
    )
}

fn v8(tx: &Transaction<'_>) -> rusqlite::Result<()> {
    tx.execute_batch(
        "
        -- What syncs has a `rev`: NULL is new, 0 waits to be sent, and from 1 on it is its
        -- place in the account. Tables without one stay on this device.

        -- Who did a command, and how far that device had read (`fittin_session::merge`).
        ALTER TABLE workout_commands ADD COLUMN device TEXT;
        ALTER TABLE workout_commands ADD COLUMN base INTEGER;
        -- Kept, but not part of the workout: it would have put away a workout that went on
        -- on another device.
        ALTER TABLE workout_commands ADD COLUMN held INTEGER NOT NULL DEFAULT 0;
        CREATE INDEX workout_commands_to_send ON workout_commands(workout_id) WHERE rev IS NULL;

        -- The event a version of a program was sent with. Runs of other devices name it:
        -- the numbers of versions can differ until both have synced.
        ALTER TABLE programs ADD COLUMN event TEXT;

        -- Whose data this is and how far it is read: `account`, `email`, `device`, `cursor`...
        CREATE TABLE sync_state (
            key   TEXT PRIMARY KEY,
            value TEXT NOT NULL
        ) STRICT;

        -- Documents as the account has them, without what is not sent yet.
        CREATE TABLE sync_docs (
            kind TEXT NOT NULL,
            key  TEXT NOT NULL,
            doc  TEXT NOT NULL,                     -- fittin_sync_protocol::docs::Doc
            here TEXT,                              -- as it is here, when that is not the same
            PRIMARY KEY (kind, key)
        ) STRICT;

        -- What this device did and has not read back from the account yet, in order.
        CREATE TABLE sync_out (
            position INTEGER PRIMARY KEY,
            id       TEXT NOT NULL UNIQUE,
            kind     TEXT NOT NULL,
            key      TEXT NOT NULL,
            event    TEXT NOT NULL,                 -- fittin_sync_protocol::Event
            sent     INTEGER NOT NULL DEFAULT 0,    -- 1: the server has it
            refused  TEXT                           -- why the server does not take it
        ) STRICT;
        CREATE INDEX sync_out_by_document ON sync_out(kind, key);

        -- Events of the account this app could not read. They are safe there.
        CREATE TABLE sync_unread (
            seq   INTEGER PRIMARY KEY,
            event TEXT NOT NULL,
            why   TEXT NOT NULL
        ) STRICT;

        CREATE TABLE sync_devices (
            id         TEXT PRIMARY KEY,
            name       TEXT NOT NULL,
            seen_at_ms INTEGER NOT NULL
        ) STRICT;

        -- The data of other accounts that were signed in on this device, each a whole
        -- database (`aside`).
        CREATE TABLE sync_aside (
            account TEXT PRIMARY KEY,
            file    BLOB NOT NULL
        ) STRICT;

        -- Sets and notes another device wrote in a workout and that do not show in it, until
        -- the lifter chose.
        CREATE TABLE sync_beside (
            workout_id TEXT NOT NULL REFERENCES workouts(id) ON DELETE CASCADE,
            name       TEXT NOT NULL,               -- fittin_session::merge::Beside::name
            device     TEXT NOT NULL,
            seq        INTEGER NOT NULL,
            at_ms      INTEGER NOT NULL,
            on_what    TEXT NOT NULL,               -- fittin_session::On
            wrote      TEXT NOT NULL,               -- fittin_session::merge::Wrote
            PRIMARY KEY (workout_id, name, device)
        ) STRICT;
        ",
    )
}

fn v9(tx: &Transaction<'_>) -> rusqlite::Result<()> {
    tx.execute_batch(
        "
        -- The videos are files of the app. No reference to the workouts: those change with
        -- the account, the files stay on this device.
        CREATE TABLE set_clips (
            id         TEXT PRIMARY KEY,
            workout_id TEXT NOT NULL,
            set_id     TEXT NOT NULL,
            at_ms      INTEGER NOT NULL,
            file       TEXT NOT NULL,
            bytes      INTEGER NOT NULL,
            seconds    REAL NOT NULL,
            aspect     REAL NOT NULL,               -- width by height
            notes      TEXT NOT NULL,               -- JSON: a list of ClipNote
            from_s     REAL,                        -- the part to play; NULL: all of it
            to_s       REAL,
            UNIQUE (workout_id, set_id)
        ) STRICT;
        ",
    )
}

fn v10(tx: &Transaction<'_>) -> rusqlite::Result<()> {
    tx.execute_batch(
        "
        -- How the lifter slept and feels (`check_ins`). It stays on this device: it is not
        -- synced and in no backup and no file.
        CREATE TABLE check_ins (
            account       TEXT NOT NULL,            -- empty: whoever's data is here now
            day           INTEGER NOT NULL,         -- days since 1970
            kind          TEXT NOT NULL,            -- 'form', or fittin_body::PrivateKind::key
            doc           TEXT NOT NULL,            -- fittin_body::CheckIn, or words
            updated_at_ms INTEGER NOT NULL,
            PRIMARY KEY (account, day, kind)
        ) STRICT;
        ",
    )
}
