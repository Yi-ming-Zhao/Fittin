//! A file with everything is read back: whole or not at all, in the place of what is here
//! or beside it.

mod common;

use std::collections::BTreeSet;

use common::{command, done_and_finished, kg, program, started, with};
use fittin_core::{Gym, WeightUnit};
use fittin_engine::run::{Change as RunChange, Checkpoint};
use fittin_plan::builtin;
use fittin_plan::program::{Program, Text};
use fittin_session::{Change, Record};
use fittin_store::migrations::LATEST;
use fittin_store::runs::Run;
use fittin_store::taken::Kind;
use fittin_store::{Store, StoreError};
use serde_json::{Map, Value, json};

fn store() -> Store {
    Store::open_in_memory().unwrap()
}

fn finished(id: &str, run: &str, at: i64, reps: u32) -> Record {
    let workout = started(id, &program("p"), run, 0, at);
    with(&workout, &[done_and_finished(&workout, "c1", at + 1_000, reps)])
}

fn working(weight: f64) -> RunChange {
    RunChange::SetWorking { track: "squat".into(), weight: kg(weight) }
}

/// Saves `program` and starts a run of its newest version, the active one from now on.
fn run(store: &mut Store, id: &str, program: &Program) {
    let run = Run {
        id: id.into(),
        program_id: program.id.clone(),
        program_version: store.save_program(program, 1).unwrap(),
        checkpoint: Checkpoint::default(),
        started_at_ms: 10,
        ended_at_ms: None,
        active: false,
    };
    assert!(store.add_run(&run).unwrap());
    store.set_active_run(Some(id)).unwrap();
}

fn gym(name: &str) -> Gym {
    Gym::standard(name, WeightUnit::Kg).unwrap()
}

fn named(name: &str) -> Program {
    Program { name: Text::plain(name), ..program("p") }
}

/// What the lifter has who made the file.
fn full() -> Store {
    let mut store = store();
    store.save_template(&builtin::all().unwrap()[0], false, 1).unwrap();
    store.set_setting("unit", "lbs", 1).unwrap();
    store.set_setting("milestones", r#"["squat"]"#, 1).unwrap();
    store.save_gym("gym:a", &gym("Garage"), 1).unwrap();
    run(&mut store, "r", &program("p"));
    assert!(store.push_run_change("r", "own-1", 2_500, &working(102.5)).unwrap());
    store.add_workout(&finished("w1", "r", 1_000, 5)).unwrap();
    store.add_workout(&finished("w2", "r", 3_000, 4)).unwrap();
    store.add_workout(&started("w3", &program("p"), "r", 1, 5_000)).unwrap();
    store
}

fn read(file: &Map<String, Value>) -> Store {
    Store::of_everything(LATEST, file).unwrap()
}

fn damaged(schema: i64, file: &Map<String, Value>) -> String {
    match Store::of_everything(schema, file) {
        Err(StoreError::Damaged(detail)) => detail,
        other => panic!("{other:?}"),
    }
}

fn changes(store: &Store, run: &str) -> Vec<String> {
    let timeline = store.run_timeline(run).unwrap();
    timeline.events().iter().map(|event| event.id.clone()).collect()
}

#[test]
fn what_was_written_is_read_back_exactly() {
    let file = full().everything().unwrap();
    let read = read(&file);
    assert_eq!(read.everything().unwrap(), file);
    // Also as text and back, which is how it is in the file.
    let text = Value::Object(file.clone()).to_string();
    let again: Map<String, Value> = serde_json::from_str(&text).unwrap();
    assert_eq!(self::read(&again).everything().unwrap(), file);

    let mut empty = store();
    empty.replace_with(&read).unwrap();
    assert_eq!(empty.everything().unwrap(), file);
}

#[test]
fn what_a_server_knows_of_the_rows_is_not_taken_over() {
    let mut file = full().everything().unwrap();
    file["workouts"][0]["rev"] = json!(7);
    assert_eq!(read(&file).everything().unwrap()["workouts"][0]["rev"], Value::Null);
}

#[test]
fn a_file_of_an_older_app_is_brought_up_to_date() {
    // At version 2 there were settings and the programs of 1.x.
    let file = json!({
        "plan_templates": [],
        "program_instances": [{
            "id": "i", "template_id": "t", "current_workout_index": 3,
            "training_maxes": {"squat": 180.5}, "progress": {}, "active": 1,
            "updated_at_ms": 5, "rev": null, "deleted": 0
        }],
        "exercise_states": [],
        "settings": [{"key": "unit", "value": "lbs", "updated_at_ms": 5, "rev": null}]
    });
    let store = Store::of_everything(2, file.as_object().unwrap()).unwrap();
    assert_eq!(store.schema_version().unwrap(), LATEST);
    assert_eq!(store.setting("unit").unwrap().as_deref(), Some("lbs"));
    let all = store.everything().unwrap();
    assert_eq!(all["program_instances"][0]["training_maxes"], json!({"squat": 180.5}));
    // Gyms came later.
    let gyms = json!({"gyms": []});
    assert_eq!(damaged(2, gyms.as_object().unwrap()), "there is no table gyms");
}

#[test]
fn a_file_that_is_not_whole_is_refused() {
    let file = full().everything().unwrap();
    let newer = Store::of_everything(LATEST + 1, &file);
    assert!(matches!(newer, Err(StoreError::NewerSchema { .. })));
    assert_eq!(damaged(0, &file), "there is no schema 0");

    let refused = |change: fn(&mut Map<String, Value>)| {
        let mut file = file.clone();
        change(&mut file);
        damaged(LATEST, &file)
    };
    assert_eq!(refused(|file| file["gyms"] = json!(3)), "gyms is no list");
    assert_eq!(refused(|file| file["gyms"][0] = json!(3)), "a row of gyms");
    assert_eq!(refused(|file| file["gyms"][0]["x"] = json!(3)), "there is no column gyms.x");
    refused(|file| file["gyms"][0]["updated_at_ms"] = json!("yesterday"));
    refused(|file| file["gyms"][0]["doc"] = Value::Null);
    // The same workout twice.
    refused(|file| {
        let again = file["workouts"][0].clone();
        file["workouts"].as_array_mut().unwrap().push(again);
    });
    // The commands of a workout that is not in the file.
    refused(|file| drop(file["workouts"].as_array_mut().unwrap().remove(0)));
    refused(|file| drop(file.remove("programs")));
}

#[test]
fn a_replace_leaves_nothing_of_what_was_here() {
    let file = full().everything().unwrap();
    let mut here = store();
    here.set_setting("palette", "x", 1).unwrap();
    here.save_gym("gym:b", &gym("Iron House"), 1).unwrap();
    here.add_workout(&finished("old", "r", 1, 5)).unwrap();
    // Read before, so it is in memory.
    assert!(here.workout_now("old").unwrap().is_some());
    assert_eq!(here.gyms().unwrap().len(), 1);
    here.replace_with(&read(&file)).unwrap();
    assert_eq!(here.everything().unwrap(), file);
    assert!(here.workout_now("old").unwrap().is_none());
    assert_eq!(here.gyms().unwrap()[0].id, "gym:a");
}

#[test]
fn what_is_missing_is_added_and_what_is_here_stays() {
    let file = read(&full().everything().unwrap());
    let mut here = store();
    here.set_setting("palette", "x", 1).unwrap();
    here.save_gym("gym:a", &gym("Another name"), 1).unwrap();
    here.save_gym("gym:b", &gym("Iron House"), 1).unwrap();
    // The same workout, with other reps and one more command.
    let mine = finished("w1", "r", 1_000, 3);
    let mine = with(&mine, &[command("c2", 9_000, vec![Change::Reopen])]);
    here.add_workout(&mine).unwrap();
    here.add_from(&file).unwrap();

    assert_eq!(here.workout("w1").unwrap().unwrap(), mine);
    assert_eq!(here.workout("w2").unwrap(), file.workout("w2").unwrap());
    assert_eq!(here.workout("w3").unwrap(), file.workout("w3").unwrap());
    let gyms = here.gyms().unwrap();
    let gyms: Vec<_> = gyms.iter().map(|gym| (gym.id.as_str(), gym.gym.name())).collect();
    assert_eq!(gyms, [("gym:a", "Another name"), ("gym:b", "Iron House")]);
    // Settings are the lifter's choice here, also those that were never made.
    assert_eq!(here.setting("unit").unwrap(), None);
    assert_eq!(here.setting("palette").unwrap().as_deref(), Some("x"));
    // There was no run, so the one of the file goes on.
    assert_eq!(here.active_run_id().unwrap().as_deref(), Some("r"));
    assert_eq!(here.own_programs().unwrap(), [("p".to_string(), 1)]);

    // A second time there is nothing left to add.
    let once = here.everything().unwrap();
    here.add_from(&file).unwrap();
    assert_eq!(here.everything().unwrap(), once);
}

#[test]
fn a_run_that_is_here_gets_the_workouts_and_changes_it_lacks() {
    let file = read(&full().everything().unwrap());
    let mut here = store();
    run(&mut here, "r", &program("p"));
    here.add_workout(&finished("w1", "r", 1_000, 5)).unwrap();
    assert!(here.push_run_change("r", "own-2", 9_000, &working(90.0)).unwrap());
    here.add_from(&file).unwrap();
    assert_eq!(changes(&here, "r"), ["w1", "own-1", "w2", "own-2"]);
}

#[test]
fn the_run_that_goes_on_here_goes_on() {
    let file = read(&full().everything().unwrap());
    let mut here = store();
    run(&mut here, "mine", &Program { id: "q".into(), ..program("q") });
    here.add_from(&file).unwrap();
    assert_eq!(here.active_run_id().unwrap().as_deref(), Some("mine"));
    let run = here.run("r").unwrap().unwrap();
    assert!(!run.active && run.ended_at_ms.is_none());
}

#[test]
fn a_program_that_is_here_stays_and_the_runs_of_the_file_keep_theirs() {
    let mut other = store();
    run(&mut other, "old", &named("First"));
    run(&mut other, "new", &named("Changed there"));
    let mut here = store();
    run(&mut here, "mine", &named("First"));
    here.save_program(&named("Changed here"), 2).unwrap();
    here.add_from(&read(&other.everything().unwrap())).unwrap();

    let version = here.newest_program_version("p").unwrap().unwrap();
    assert_eq!(here.program("p", version).unwrap().unwrap().name.text, "Changed here");
    assert_eq!(here.own_programs().unwrap(), [("p".to_string(), version)]);
    let program_of = |run: &str| {
        let run = here.run(run).unwrap().unwrap();
        here.program(&run.program_id, run.program_version).unwrap().unwrap().name.text.clone()
    };
    assert_eq!(program_of("old"), "First");
    assert_eq!(program_of("new"), "Changed there");
    assert_eq!(program_of("mine"), "First");
    // The next change goes on from there.
    here.save_program(&named("Changed again"), 3).unwrap();
    assert_eq!(here.newest_program_version("p").unwrap(), Some(version + 2));
}

#[test]
fn a_program_that_was_deleted_here_does_not_come_back() {
    let file = read(&full().everything().unwrap());
    let mut here = store();
    here.save_program(&program("p"), 1).unwrap();
    here.delete_program("p", 2).unwrap();
    here.add_from(&file).unwrap();
    assert_eq!(here.own_programs().unwrap(), []);
    assert!(here.run("r").unwrap().is_some());
}

#[test]
fn an_id_is_known_whatever_became_of_it() {
    let mut store = full();
    let ids = |store: &Store, kind| Vec::from_iter(store.ids(kind).unwrap());
    let old = builtin::all().unwrap()[0].id.clone();
    assert_eq!(ids(&store, Kind::Workouts), ["w1", "w2", "w3"]);
    assert_eq!(ids(&store, Kind::Runs), ["r"]);
    assert_eq!(store.ids(Kind::Programs).unwrap(), BTreeSet::from([old, "p".into()]));
    assert_eq!(ids(&store, Kind::Gyms), ["gym:a"]);
    assert!(ids(&store, Kind::Exercises).is_empty() && ids(&store, Kind::Palettes).is_empty());
    let put_away = command("c9", 9_000, vec![Change::Discard]);
    store.push_command("w3", &put_away).unwrap();
    store.purge_discarded(10_000).unwrap();
    assert!(store.workout("w3").unwrap().is_none());
    assert_eq!(ids(&store, Kind::Workouts), ["w1", "w2", "w3"]);
    // And it stays away when a file has it.
    store.add_from(&full()).unwrap();
    assert!(store.workout("w3").unwrap().is_none());
}

#[test]
fn a_file_of_the_first_version_is_read() {
    assert_eq!(Store::of_everything(1, &Map::new()).unwrap().schema_version().unwrap(), LATEST);
}

#[test]
fn a_workout_that_is_here_gets_no_commands_of_the_file() {
    let mine = started("w", &program("p"), "r", 0, 1_000);
    let mut there = store();
    let longer = with(&mine, &[command("c1", 2_000, vec![]), command("c2", 3_000, vec![])]);
    there.add_workout(&longer).unwrap();
    let mut here = store();
    let mine = with(&mine, &[command("c1", 2_000, vec![])]);
    here.add_workout(&mine).unwrap();
    here.add_from(&read(&there.everything().unwrap())).unwrap();
    assert_eq!(here.workout("w").unwrap().unwrap(), mine);
}

#[test]
fn a_deleted_program_stays_away_however_often_it_was_changed_in_the_file() {
    let mut there = store();
    // Back and forth: the file has more versions than are new here.
    for (name, at) in ["One", "Two", "One", "Two", "Three"].into_iter().zip(1..) {
        there.save_program(&named(name), at).unwrap();
    }
    assert_eq!(there.newest_program_version("p").unwrap(), Some(5));
    let mut here = store();
    here.save_program(&named("One"), 1).unwrap();
    here.delete_program("p", 2).unwrap();
    here.add_from(&read(&there.everything().unwrap())).unwrap();
    assert_eq!(here.own_programs().unwrap(), []);
}
