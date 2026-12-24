//! The exercises the lifter made.

mod common;

use common::TempDir;
use fittin_library::{Exercise, Found, Origin};
use fittin_store::Store;

fn belt_squat() -> Exercise {
    serde_json::from_str(
        r#"{"id":"user-exercise:1","names":{"en":"Belt Squat"},"movement":"squat",
            "equipment":"machine","load":"totalExternal","step":{"value":2.5,"unit":"kg"},
            "muscles":{"primary":["quadriceps"]}}"#,
    )
    .unwrap()
}

fn name(store: &Store) -> Option<String> {
    let library = store.library().unwrap();
    let found = library.find("user-exercise:1", std::iter::empty())?;
    Some(found.names().en.clone())
}

#[test]
fn an_exercise_is_saved_changed_deleted_and_brought_back() {
    let mut store = Store::open_in_memory().unwrap();
    assert_eq!(name(&store), None);
    let mut exercise = belt_squat();
    store.save_exercise(&exercise, 1).unwrap();
    assert_eq!(store.own_exercises().unwrap(), [exercise.clone()]);
    assert_eq!(name(&store).as_deref(), Some("Belt Squat"));

    exercise.names.en = "Hip Belt Squat".to_string();
    store.save_exercise(&exercise, 2).unwrap();
    assert_eq!(name(&store).as_deref(), Some("Hip Belt Squat"));

    // A deleted exercise can still be named.
    assert!(store.delete_exercise("user-exercise:1", 3).unwrap());
    assert!(!store.delete_exercise("user-exercise:1", 4).unwrap());
    assert!(!store.delete_exercise("squat", 4).unwrap());
    let library = store.library().unwrap();
    let found = library.find("user-exercise:1", std::iter::empty()).and_then(Found::exercise);
    let found = found.unwrap();
    assert_eq!((found.names.en.as_str(), found.origin), ("Hip Belt Squat", Origin::Deleted));

    store.save_exercise(&exercise, 5).unwrap();
    assert_eq!(store.own_exercises().unwrap()[0].origin, Origin::Own);
}

#[test]
fn an_exercise_that_another_connection_saved_is_seen() {
    let dir = TempDir::new("exercises");
    let path = dir.file("app.db");
    let store = Store::open(&path).unwrap();
    assert_eq!(name(&store), None);
    let mut other = Store::open(&path).unwrap();
    other.save_exercise(&belt_squat(), 1).unwrap();
    assert_eq!(name(&store).as_deref(), Some("Belt Squat"));
}
