//! What belongs to the lifter and not to a program: gyms, palettes, and all data at once.

mod common;

use common::{TempDir, done_and_finished, program, started, with};
use fittin_core::{Gym, WeightUnit};
use fittin_look::Palette;
use fittin_plan::builtin;
use fittin_session::Record;
use fittin_store::Store;
use fittin_store::backup::{Backups, Contents, Why, contents};
use fittin_store::gyms::StoredGym;

fn gym(name: &str) -> Gym {
    Gym::standard(name, WeightUnit::Kg).unwrap()
}

fn names(gyms: &[StoredGym]) -> Vec<(&str, &str, bool)> {
    gyms.iter().map(|one| (one.id.as_str(), one.gym.name(), one.deleted)).collect()
}

#[test]
fn a_gym_is_saved_changed_deleted_and_brought_back() {
    let mut store = Store::open_in_memory().unwrap();
    assert!(store.gyms().unwrap().is_empty());
    store.save_gym("gym:b", &gym("Iron House"), 1).unwrap();
    store.save_gym("gym:a", &gym("Garage"), 2).unwrap();
    let both = [("gym:a", "Garage", false), ("gym:b", "Iron House", false)];
    assert_eq!(names(&store.gyms().unwrap()), both);

    store.save_gym("gym:b", &gym("Iron Hall"), 3).unwrap();
    assert!(store.delete_gym("gym:a", 4).unwrap());
    assert!(!store.delete_gym("gym:a", 5).unwrap());
    assert!(!store.delete_gym("gym:c", 5).unwrap());
    let one_left = [("gym:a", "Garage", true), ("gym:b", "Iron Hall", false)];
    assert_eq!(names(&store.gyms().unwrap()), one_left);

    store.save_gym("gym:a", &gym("Garage"), 6).unwrap();
    assert!(!store.gyms().unwrap()[0].deleted);
}

#[test]
fn a_gym_that_another_connection_saved_is_seen() {
    let dir = TempDir::new("gyms");
    let path = dir.file("app.db");
    let store = Store::open(&path).unwrap();
    assert!(store.gyms().unwrap().is_empty());
    let mut other = Store::open(&path).unwrap();
    other.save_gym("gym:a", &gym("Garage"), 1).unwrap();
    assert_eq!(names(&store.gyms().unwrap()), [("gym:a", "Garage", false)]);
}

fn palette(id: &str, name: &str) -> Palette {
    let doc = format!(
        r##"{{"id":"{id}","name":"{name}","brightness":"dark","colors":{{"accent":"#C9A85C"}}}}"##
    );
    serde_json::from_str(&doc).unwrap()
}

#[test]
fn palettes_are_listed_in_the_order_they_were_made() {
    let mut store = Store::open_in_memory().unwrap();
    let (first, second) = (palette("user-palette:z", "One"), palette("user-palette:a", "Two"));
    store.save_palette(&first, 1).unwrap();
    store.save_palette(&second, 2).unwrap();
    // A change does not move it.
    let changed = palette("user-palette:z", "Uno");
    store.save_palette(&changed, 3).unwrap();
    assert_eq!(store.palettes().unwrap(), [changed.clone(), second]);
    assert!(store.delete_palette("user-palette:a", 4).unwrap());
    assert!(!store.delete_palette("user-palette:a", 5).unwrap());
    assert_eq!(store.palettes().unwrap(), [changed]);
}

/// A finished workout that started at `at`.
fn finished(id: &str, at: i64) -> Record {
    let workout = started(id, &program("p"), "r", 0, at);
    with(&workout, &[done_and_finished(&workout, "c1", at + 1_000, 5)])
}

/// A store with a row in every kind of table that has one of the lifter's.
fn full(mut store: Store) -> Store {
    store.save_template(&builtin::all().unwrap()[0], true, 1).unwrap();
    store.set_setting("unit", "lbs", 1).unwrap();
    store.set_setting("milestones", r#"["squat"]"#, 1).unwrap();
    store.set_setting("display_name", "{Al", 1).unwrap();
    store.save_gym("gym:a", &gym("Garage"), 1).unwrap();
    store.save_palette(&palette("user-palette:z", "One"), 1).unwrap();
    store.add_workout(&finished("w1", 1_000)).unwrap();
    store
}

#[test]
fn everything_has_every_table_and_documents_as_they_are() {
    let store = full(Store::open_in_memory().unwrap());
    let all = store.everything().unwrap();
    let tables: Vec<&str> = all.keys().map(String::as_str).collect();
    // Without the photos, whose pictures are files of the app, and what the assistant has for
    // this device.
    let known = [
        "agent_conversations",
        "agent_messages",
        "agent_preferences",
        "agent_proposals",
        "cardio_activities",
        "cardio_recording_parts",
        "cardio_recordings",
        "cardio_records",
        "cardio_routes",
        "exercise_states",
        "exercises",
        "gyms",
        "measurements",
        "palettes",
        "plan_templates",
        "program_instances",
        "programs",
        "run_changes",
        "runs",
        "settings",
        "workout_commands",
        "workouts",
    ];
    assert_eq!(tables, known);
    // The plan of the app is not the lifter's.
    assert_eq!(all["plan_templates"], serde_json::json!([]));
    assert_eq!(all["gyms"][0]["doc"]["name"], "Garage");
    assert_eq!(all["gyms"][0]["updated_at_ms"], 1);
    assert_eq!(all["gyms"][0]["rev"], serde_json::Value::Null);
    assert_eq!(all["settings"][0]["value"], "lbs");
    assert_eq!(all["settings"][1]["value"], serde_json::json!(["squat"]));
    // Text that only looks like a document stays text.
    assert_eq!(all["settings"][2]["value"], "{Al");
    let commands = all["workout_commands"].as_array().unwrap();
    assert_eq!(commands.len(), finished("w1", 1_000).commands.len());
    assert!(commands[0]["changes"].is_array(), "{}", commands[0]);
}

#[test]
fn a_plan_of_the_lifter_is_part_of_everything() {
    let store = Store::open_in_memory().unwrap();
    store.save_template(&builtin::all().unwrap()[0], false, 1).unwrap();
    assert_eq!(store.everything().unwrap()["plan_templates"].as_array().unwrap().len(), 1);
}

#[test]
fn erase_leaves_nothing_in_any_table_or_in_the_file() {
    let dir = TempDir::new("erase");
    let path = dir.file("app.db");
    let mut store = full(Store::open(&path).unwrap());
    let named = |path: &std::path::Path| {
        let bytes = std::fs::read(path).unwrap_or_default();
        bytes.windows(6).any(|part| part == b"Garage")
    };
    assert!(store.workout_now("w1").unwrap().is_some());
    assert_eq!(store.gyms().unwrap().len(), 1);
    let wal = dir.file("app.db-wal");
    assert!(named(&path) || named(&wal));
    store.erase().unwrap();
    for (table, rows) in store.everything().unwrap() {
        assert_eq!(rows, serde_json::json!([]), "{table}");
    }
    assert!(store.template_names().unwrap().is_empty());
    // Also not in memory, and not in the free pages of the file.
    assert!(store.workout_now("w1").unwrap().is_none());
    assert!(store.gyms().unwrap().is_empty());
    assert!(!named(&path) && !named(&wal));
    // And it goes on.
    store.save_gym("gym:a", &gym("Garage"), 9).unwrap();
    drop(store);
    assert_eq!(Store::open(&path).unwrap().gyms().unwrap().len(), 1);
}

#[test]
fn a_backup_says_how_many_workouts_it_has_and_when_the_newest_was() {
    let dir = TempDir::new("contents");
    let mut store = Store::open(dir.file("app.db")).unwrap();
    let backups = Backups::new(dir.file("backups"));
    let empty = backups.make(&store, 1, Why::Asked).unwrap();
    assert_eq!(contents(&empty.path).unwrap(), Contents::default());

    store.add_workout(&finished("w1", 5_000)).unwrap();
    store.add_workout(&finished("w2", 7_000)).unwrap();
    // One that is still open does not count.
    store.add_workout(&started("w3", &program("p"), "r", 1, 9_000)).unwrap();
    let full = backups.make(&store, 2, Why::Asked).unwrap();
    let two = Contents { workouts: 2, newest_at_ms: Some(7_000) };
    assert_eq!(contents(&full.path).unwrap(), two);
    assert!(contents(dir.file("none.db")).is_err());
}

#[test]
fn a_backup_from_before_there_were_workouts_has_none() {
    let dir = TempDir::new("old-contents");
    let path = dir.file("old.db");
    let mut conn = rusqlite::Connection::open(&path).unwrap();
    let tx = conn.transaction().unwrap();
    (fittin_store::migrations::MIGRATIONS[0].apply)(&tx).unwrap();
    tx.pragma_update(None, "user_version", 1).unwrap();
    tx.commit().unwrap();
    drop(conn);
    assert_eq!(contents(&path).unwrap(), Contents::default());
}

#[test]
fn all_backups_can_be_deleted_and_other_files_stay() {
    let dir = TempDir::new("delete-all");
    let store = Store::open(dir.file("app.db")).unwrap();
    let backups = Backups::new(dir.file("backups"));
    backups.delete_all().unwrap();
    backups.make(&store, 1, Why::Daily).unwrap();
    backups.make(&store, 2, Why::BeforeRestore).unwrap();
    std::fs::write(dir.file("backups").join("notes.txt"), "mine").unwrap();
    backups.delete_all().unwrap();
    assert_eq!(backups.list().unwrap(), []);
    assert_eq!(std::fs::read_dir(backups.dir()).unwrap().count(), 1);
}

#[test]
fn a_store_is_empty_until_there_is_something_of_the_lifter() {
    let mut store = Store::open_in_memory().unwrap();
    store.save_template(&builtin::all().unwrap()[0], true, 1).unwrap();
    store.set_setting("unit", "lbs", 1).unwrap();
    assert!(store.is_empty().unwrap());
    store.save_template(&builtin::all().unwrap()[1], false, 1).unwrap();
    assert!(!store.is_empty().unwrap());
    let mut store = Store::open_in_memory().unwrap();
    store.save_gym("gym:a", &gym("Garage"), 1).unwrap();
    assert!(!store.is_empty().unwrap());
}
