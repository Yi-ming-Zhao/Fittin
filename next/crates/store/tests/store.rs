use fittin_engine::{ProgramEngine, ProgramInstance};
use fittin_plan::builtin;
use fittin_store::migrations::{LATEST, MIGRATIONS};
use fittin_store::{Store, StoreError};
use serde_json::json;

fn temp_db(name: &str) -> std::path::PathBuf {
    let dir = std::env::temp_dir().join(format!("fittin-store-{}-{name}", std::process::id()));
    std::fs::create_dir_all(&dir).unwrap();
    let path = dir.join("app.db");
    let _ = std::fs::remove_file(&path);
    path
}

#[test]
fn fresh_database_is_migrated_and_reopening_is_a_no_op() {
    let path = temp_db("reopen");
    assert_eq!(Store::open(&path).unwrap().schema_version().unwrap(), LATEST);
    assert_eq!(Store::open(&path).unwrap().schema_version().unwrap(), LATEST);
}

#[test]
fn a_database_from_the_first_schema_gains_the_newer_tables_and_keeps_its_rows() {
    let path = temp_db("upgrade");
    let mut conn = rusqlite::Connection::open(&path).unwrap();
    let tx = conn.transaction().unwrap();
    (fittin_store::migrations::MIGRATIONS[0].apply)(&tx).unwrap();
    tx.pragma_update(None, "user_version", 1).unwrap();
    tx.execute(
        "INSERT INTO plan_templates (id, name, engine_family, doc, updated_at_ms)
         VALUES ('mine', 'Mine', 'linear', '{}', 5)",
        [],
    )
    .unwrap();
    tx.commit().unwrap();
    drop(conn);

    let mut store = Store::open(&path).unwrap();
    assert_eq!(store.schema_version().unwrap(), LATEST);
    assert_eq!(store.template_names().unwrap(), [("mine".to_string(), "Mine".to_string())]);
    store.set_setting("unit", "lbs", 6).unwrap();
    assert_eq!(store.setting("unit").unwrap().as_deref(), Some("lbs"));
}

#[test]
fn migrations_are_numbered_in_order() {
    // At the merge: by position again. 5 and 6 are on other branches until then.
    let numbers: Vec<i64> = MIGRATIONS.iter().map(|migration| migration.version).collect();
    assert_eq!(numbers[0], 1);
    assert!(numbers.is_sorted_by(|a, b| a < b), "{numbers:?}");
    assert_eq!(numbers.last(), Some(&LATEST));
}

#[test]
fn settings_with_the_same_beginning_come_the_last_one_first_and_can_be_removed() {
    let mut store = Store::open_in_memory().unwrap();
    store.set_setting("draft:a", "1", 5).unwrap();
    store.set_setting("draft:b", "2", 7).unwrap();
    store.set_setting("drafty", "no", 8).unwrap();
    // The characters SQL searches with are not special here.
    store.set_setting("draft%c", "no", 9).unwrap();
    let under = |store: &Store, prefix| -> Vec<String> {
        store.settings_under(prefix).unwrap().into_iter().map(|(key, _, _)| key).collect()
    };
    assert_eq!(under(&store, "draft:"), ["draft:b", "draft:a"]);
    assert_eq!(under(&store, "draft%"), ["draft%c"]);
    store.set_setting("draft:a", "3", 10).unwrap();
    assert_eq!(store.settings_under("draft:").unwrap()[0], ("draft:a".into(), "3".into(), 10));
    store.remove_setting("draft:a").unwrap();
    store.remove_setting("draft:never").unwrap();
    assert_eq!(under(&store, "draft:"), ["draft:b"]);
}

#[test]
fn a_setting_keeps_its_last_value_and_survives_reopening() {
    let path = temp_db("settings");
    let mut store = Store::open(&path).unwrap();
    assert_eq!(store.setting("unit").unwrap(), None);
    store.set_setting("unit", "kg", 1).unwrap();
    store.set_setting("unit", "lbs", 2).unwrap();
    store.set_setting("theme", "dark", 3).unwrap();
    drop(store);

    let store = Store::open(&path).unwrap();
    assert_eq!(store.setting("unit").unwrap().as_deref(), Some("lbs"));
    assert_eq!(store.setting("theme").unwrap().as_deref(), Some("dark"));
    assert_eq!(store.setting("missing").unwrap(), None);
    assert_eq!(store.setting_changed_at("unit").unwrap(), Some(2));
    assert_eq!(store.setting_changed_at("missing").unwrap(), None);
}

#[test]
fn a_newer_schema_is_refused_instead_of_damaged() {
    let path = temp_db("newer");
    drop(Store::open(&path).unwrap());
    let conn = rusqlite::Connection::open(&path).unwrap();
    conn.pragma_update(None, "user_version", LATEST + 1).unwrap();
    drop(conn);
    match Store::open(&path) {
        Err(StoreError::NewerSchema { found, supported }) => {
            assert_eq!((found, supported), (LATEST + 1, LATEST));
        }
        other => panic!("expected NewerSchema, got {:?}", other.map(|_| ())),
    }
}

#[test]
fn built_in_templates_round_trip_through_the_store() {
    let store = Store::open_in_memory().unwrap();
    let all = builtin::all().unwrap();
    for t in &all {
        store.save_template(t, true, 1).unwrap();
    }
    for t in &all {
        assert_eq!(store.template(&t.id).unwrap().as_ref(), Some(t));
    }
    assert_eq!(store.template_names().unwrap().len(), all.len());

    assert!(store.delete_template(&all[0].id, 2).unwrap());
    assert!(!store.delete_template(&all[0].id, 3).unwrap(), "already deleted");
    assert_eq!(store.template(&all[0].id).unwrap(), None);
    store.save_template(&all[0], true, 4).unwrap();
    assert!(store.template(&all[0].id).unwrap().is_some(), "saving restores a tombstone");
}

fn sample_instance(id: &str) -> ProgramInstance {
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

#[test]
fn instances_round_trip_with_state_order_and_unknown_progress_keys() {
    let mut store = Store::open_in_memory().unwrap();
    let instance = sample_instance("a");
    store.save_instance(&instance, 1).unwrap();
    assert_eq!(store.instance("a").unwrap().as_ref(), Some(&instance));

    let mut fewer = instance.clone();
    fewer.states.truncate(1);
    fewer.current_workout_index = 3;
    store.save_instance(&fewer, 2).unwrap();
    assert_eq!(store.instance("a").unwrap(), Some(fewer));
    assert_eq!(store.instance("missing").unwrap(), None);
}

#[test]
fn only_one_program_is_active() {
    let mut store = Store::open_in_memory().unwrap();
    store.save_instance(&sample_instance("a"), 1).unwrap();
    store.save_instance(&sample_instance("b"), 1).unwrap();
    store.set_active_instance("a").unwrap();
    store.set_active_instance("b").unwrap();
    assert_eq!(store.active_instance_id().unwrap().as_deref(), Some("b"));
}

#[test]
fn a_concluded_workout_persists_the_engine_result() {
    let mut store = Store::open_in_memory().unwrap();
    let template =
        builtin::all().unwrap().into_iter().find(|t| t.id == "gzclp-4day-12week").unwrap();
    store.save_template(&template, true, 1).unwrap();
    let mut instance = sample_instance("a");
    instance.current_workout_index = 0;
    instance.states = template
        .workouts()
        .flat_map(|w| w.exercises.iter().map(move |e| (w, e)))
        .map(|(w, e)| fittin_engine::TrainingState {
            workout_id: w.id.clone(),
            exercise_id: e.id.clone(),
            exercise_name: e.name.clone(),
            base_weight: 50.0,
            current_stage_id: e.stages[0].id.clone(),
            history: vec![],
        })
        .collect();
    store.save_instance(&instance, 1).unwrap();

    let loaded_template = store.template(&template.id).unwrap().unwrap();
    let loaded = store.instance("a").unwrap().unwrap();
    let engine = ProgramEngine::for_template(&loaded_template);
    let workout = loaded_template.workout_by_index(loaded.current_workout_index).unwrap();
    let mut session = engine.build_session(&loaded_template, &loaded, workout).unwrap();
    for ex in &mut session.exercises {
        for set in &mut ex.sets {
            set.is_completed = true;
        }
    }
    let result = engine.conclude(&loaded_template, &loaded, &session).unwrap();
    let next = ProgramInstance {
        current_workout_index: result.next_workout_index,
        states: result.updated_states,
        engine_state: result.updated_engine_state,
        ..loaded
    };
    store.save_instance(&next, 2).unwrap();
    let reloaded = store.instance("a").unwrap().unwrap();
    assert_eq!(reloaded, next);
    assert_eq!(reloaded.current_workout_index, 1);
    assert!(
        reloaded.states.iter().filter(|s| s.workout_id == "day1").all(|s| s.history == ["day1"])
    );
}
