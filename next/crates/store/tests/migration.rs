//! The migrations from 3 on, on a database that migrations 1 and 2 made and that has data in it.

mod common;

use std::path::Path;

use common::{TempDir, program, started};
use fittin_engine::ProgramInstance;
use fittin_plan::builtin;
use fittin_store::Store;
use fittin_store::migrations::{LATEST, MIGRATIONS};
use rusqlite::Connection;
use rusqlite::types::Value;
use serde_json::json;

const OLD_TABLES: [&str; 4] =
    ["plan_templates", "program_instances", "exercise_states", "settings"];
const NEW_TABLES: [&str; 23] = [
    "programs",
    "runs",
    "run_changes",
    "workouts",
    "workout_commands",
    "exercises",
    "gyms",
    "palettes",
    "measurements",
    "photos",
    "set_clips",
    "cardio_records",
    "cardio_activities",
    "cardio_routes",
    "cardio_recordings",
    "cardio_recording_parts",
    "agent_settings",
    "agent_conversations",
    "agent_messages",
    "agent_proposals",
    "agent_preferences",
    "agent_events",
    "check_ins",
];

fn instance(id: &str) -> ProgramInstance {
    serde_json::from_value(json!({
        "instanceId": id, "templateId": "gzclp-4day-12week", "currentWorkoutIndex": 2,
        "trainingMaxProfile": { "squat": 120.0, "bench": 82.5 },
        "engineState": { "workbookScheduleVersion": 1, "microcycleGeneration": 3,
                         "planStartLoadReviewV1": { "schemaVersion": 1 } },
        "states": [
            { "workoutId": "day2", "exerciseId": "day2-bench", "exerciseName": "Bench",
              "baseWeight": 85.0, "currentStageId": "t1-4x3", "history": ["day2"] },
            { "workoutId": "day1", "exerciseId": "day1-squat", "exerciseName": "Squat",
              "baseWeight": 140.0, "currentStageId": "t1-3x5", "history": [] }
        ]
    }))
    .unwrap()
}

/// A file at schema 2 with templates (one deleted), two programs in progress (one
/// active), their exercise states and settings, some with a server revision.
fn version_2(dir: &TempDir) -> std::path::PathBuf {
    // The rows as the store writes them, copied into a file that has only the old tables.
    let source = dir.file("source.db");
    let mut store = Store::open(&source).unwrap();
    let templates = builtin::all().unwrap();
    for template in &templates {
        store.save_template(template, true, 1).unwrap();
    }
    assert!(store.delete_template(&templates[1].id, 2).unwrap());
    store.save_instance(&instance("a"), 3).unwrap();
    store.save_instance(&instance("b"), 4).unwrap();
    store.set_active_instance("b").unwrap();
    store.set_setting("unit", "lbs", 5).unwrap();
    store.set_setting("theme", "dark", 6).unwrap();
    drop(store);

    let path = dir.file("app.db");
    let mut conn = Connection::open(&path).unwrap();
    let tx = conn.transaction().unwrap();
    for migration in &MIGRATIONS[..2] {
        (migration.apply)(&tx).unwrap();
    }
    tx.pragma_update(None, "user_version", 2).unwrap();
    tx.commit().unwrap();
    conn.execute("ATTACH DATABASE ?1 AS source", [source.to_str().unwrap()]).unwrap();
    for table in OLD_TABLES {
        conn.execute(&format!("INSERT INTO {table} SELECT * FROM source.{table}"), []).unwrap();
    }
    conn.execute("DETACH DATABASE source", []).unwrap();
    conn.execute("UPDATE plan_templates SET rev = 7 WHERE built_in = 1", []).unwrap();
    conn.execute("UPDATE settings SET rev = 8 WHERE key = 'unit'", []).unwrap();
    path
}

/// The schema of the old tables and every row in them.
fn old_data(path: &Path) -> Vec<Vec<Value>> {
    let conn = Connection::open(path).unwrap();
    let mut all = Vec::new();
    for table in OLD_TABLES {
        let mut select = conn
            .prepare("SELECT type, name, tbl_name, sql FROM sqlite_master WHERE tbl_name = ?1 ORDER BY name")
            .unwrap();
        let rows = select.query_map([table], |r| (0..4).map(|at| r.get(at)).collect());
        all.extend(rows.unwrap().map(Result::unwrap));
        let mut select = conn.prepare(&format!("SELECT * FROM {table} ORDER BY rowid")).unwrap();
        let columns = select.column_count();
        let rows = select.query_map([], |r| (0..columns).map(|at| r.get(at)).collect());
        let rows: Vec<Vec<Value>> = rows.unwrap().map(Result::unwrap).collect();
        assert!(!rows.is_empty(), "{table} has rows");
        all.extend(rows);
    }
    all
}

fn version(path: &Path) -> i64 {
    let conn = Connection::open(path).unwrap();
    conn.pragma_query_value(None, "user_version", |r| r.get(0)).unwrap()
}

fn tables(path: &Path) -> Vec<String> {
    let conn = Connection::open(path).unwrap();
    let mut select =
        conn.prepare("SELECT name FROM sqlite_master WHERE type = 'table' ORDER BY name").unwrap();
    select.query_map([], |r| r.get(0)).unwrap().map(Result::unwrap).collect()
}

#[test]
fn the_later_migrations_add_the_new_tables_and_leaves_the_old_data_as_it_was() {
    let dir = TempDir::new("migration-3");
    let path = version_2(&dir);
    let before = old_data(&path);
    assert_eq!(
        tables(&path),
        ["exercise_states", "plan_templates", "program_instances", "settings"]
    );

    let mut store = Store::open(&path).unwrap();
    assert_eq!(store.schema_version().unwrap(), LATEST);
    assert_eq!(old_data(&path), before);
    let conn = Connection::open(&path).unwrap();
    for table in NEW_TABLES {
        let rows: i64 =
            conn.query_row(&format!("SELECT count(*) FROM {table}"), [], |r| r.get(0)).unwrap();
        assert_eq!(rows, 0, "{table}");
    }

    // The store reads the old data as it wrote it.
    let templates = builtin::all().unwrap();
    assert_eq!(store.template(&templates[0].id).unwrap().as_ref(), Some(&templates[0]));
    assert_eq!(store.template(&templates[1].id).unwrap(), None, "deleted");
    assert_eq!(store.template_names().unwrap().len(), templates.len() - 1);
    assert_eq!(store.instance("a").unwrap(), Some(instance("a")));
    assert_eq!(store.active_instance_id().unwrap().as_deref(), Some("b"));
    assert_eq!(store.setting("unit").unwrap().as_deref(), Some("lbs"));
    assert_eq!(store.setting_changed_at("theme").unwrap(), Some(6));

    // The new tables work, and the old data is still as it was.
    assert_eq!(store.save_program(&program("p"), 10).unwrap(), 1);
    let record = started("w", &program("p"), "r", 0, 11);
    assert!(store.add_workout(&record).unwrap());
    assert_eq!(store.workout("w").unwrap(), Some(record));
    drop(store);
    assert_eq!(old_data(&path), before);
    // Opening again changes nothing.
    drop(Store::open(&path).unwrap());
    assert_eq!(old_data(&path), before);
}

#[test]
fn a_migration_that_fails_leaves_the_file_as_it_was() {
    let dir = TempDir::new("migration-fails");
    let path = version_2(&dir);
    // A table in the way: migration 3 cannot create its own.
    let conn = Connection::open(&path).unwrap();
    conn.execute("CREATE TABLE workouts (id TEXT)", []).unwrap();
    drop(conn);
    let before = old_data(&path);
    let tables_before = tables(&path);

    assert!(matches!(Store::open(&path), Err(fittin_store::StoreError::Sqlite(_))));
    assert_eq!(version(&path), 2);
    assert_eq!(tables(&path), tables_before, "programs, runs and run_changes are not there");
    assert_eq!(old_data(&path), before);
}
