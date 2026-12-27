//! Two accounts on one device.

mod common;

use common::{TempDir, done_and_finished, program, started};
use fittin_plan::builtin;
use fittin_store::Store;

fn train(store: &mut Store, id: &str) {
    let workout = started(id, &program("p"), "run", 0, 10);
    store.add_workout(&workout).unwrap();
    store.push_command(id, &done_and_finished(&workout, "c", 20, 5)).unwrap();
}

#[test]
fn everybody_finds_their_own_data_again() {
    let dir = TempDir::new("aside");
    let path = dir.file("app.db");
    let mut store = Store::open(&path).unwrap();
    let plan = &builtin::all().unwrap()[0];
    store.save_template(plan, true, 1).unwrap();
    store.set_setting("unit", "lbs", 1).unwrap();
    store.set_setting("language", "zh", 1).unwrap();
    train(&mut store, "of a");
    let of_a = store.everything().unwrap();

    store.change_owner("a", "b").unwrap();
    assert!(store.finished_workouts().unwrap().is_empty());
    assert_eq!(store.setting("unit").unwrap(), None);
    assert_eq!(store.setting("language").unwrap().as_deref(), Some("zh"), "of the device");
    assert_eq!(store.built_in_templates().unwrap().len(), 1);
    train(&mut store, "of b");
    store.set_setting("language", "en", 2).unwrap();

    store.change_owner("b", "a").unwrap();
    assert_eq!(store.workout("of b").unwrap(), None);
    assert_eq!(store.setting("language").unwrap().as_deref(), Some("en"));
    store.set_setting("language", "zh", 1).unwrap();
    assert_eq!(store.everything().unwrap(), of_a);
    drop(store);

    let mut store = Store::open(&path).unwrap();
    assert_eq!(store.everything().unwrap(), of_a, "it is in the file");
    store.change_owner("a", "b").unwrap();
    assert!(store.workout("of b").unwrap().is_some());
    store.change_owner("b", "c").unwrap();
    store.change_owner("c", "a").unwrap();
    store.set_setting("language", "zh", 1).unwrap();
    assert_eq!(store.everything().unwrap(), of_a, "with two others aside");
}
