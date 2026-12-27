//! Two accounts on one device.

mod common;

use std::path::Path;

use common::{TempDir, done_and_finished, program, started};
use fittin_body::CheckIn;
use fittin_plan::builtin;
use fittin_store::Store;
use fittin_store::aside::{NOBODY, can_be_account, nobody_since};
use fittin_store::backup::{Backups, Why};
use rusqlite::Connection;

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

/// What is put aside: the names, and the ids of the workouts in each.
fn aside(path: &Path) -> Vec<(String, Vec<String>)> {
    let conn = Connection::open(path).unwrap();
    let mut select = conn.prepare("SELECT account, file FROM sync_aside ORDER BY account").unwrap();
    let rows = select.query_map([], |r| Ok((r.get(0)?, r.get::<_, Vec<u8>>(1)?))).unwrap();
    let rows: Vec<(String, Vec<u8>)> = rows.collect::<Result<_, _>>().unwrap();
    let workouts = |file: Vec<u8>| {
        let mut conn = Connection::open_in_memory().unwrap();
        conn.deserialize_read_exact("main", file.as_slice(), file.len(), true).unwrap();
        let mut select = conn.prepare("SELECT id FROM workouts ORDER BY id").unwrap();
        select.query_map([], |r| r.get(0)).unwrap().collect::<Result<_, _>>().unwrap()
    };
    rows.into_iter().map(|(account, file)| (account, workouts(file))).collect()
}

fn state(path: &Path, key: &str, value: &str) {
    let conn = Connection::open(path).unwrap();
    conn.execute("DELETE FROM sync_state WHERE key IN ('account', ?1)", [NOBODY]).unwrap();
    conn.execute("INSERT INTO sync_state (key, value) VALUES (?1, ?2)", [key, value]).unwrap();
}

fn slept(quality: u8) -> CheckIn {
    CheckIn { sleep_quality: Some(quality), ..CheckIn::default() }
}

fn row(name: &str, workouts: &[&str]) -> (String, Vec<String>) {
    (name.into(), workouts.iter().map(|id| id.to_string()).collect())
}

#[test]
fn an_owner_who_has_data_aside_too_keeps_both() {
    let dir = TempDir::new("aside-both");
    let path = dir.file("app.db");
    let mut store = Store::open(&path).unwrap();
    train(&mut store, "older");
    store.save_check_in(1, &slept(1), 1).unwrap();
    store.change_owner("a", "b").unwrap();
    // Data that is said to be of `a` as well.
    for (at, id) in ["newer", "newest"].into_iter().enumerate() {
        train(&mut store, id);
        store.save_check_in(1, &slept(2 + at as u8), 1).unwrap();
        store.change_owner("a", "c").unwrap();
        assert!(store.finished_workouts().unwrap().is_empty());
        assert_eq!(store.check_in(1).unwrap(), None);
    }
    let all = [row("  a", &["newer"]), row(" a", &["older"]), row("a", &["newest"])];
    assert_eq!(aside(&path), all);
    store.change_owner("c", "a").unwrap();
    assert!(store.workout("newest").unwrap().is_some());
    assert_eq!(store.check_in(1).unwrap(), Some(slept(3)));
    let conn = Connection::open(&path).unwrap();
    let sql = "SELECT count(DISTINCT account) FROM check_ins";
    let people: i64 = conn.query_row(sql, [], |r| r.get(0)).unwrap();
    assert_eq!(people, 3, "their check-ins too");
}

#[test]
fn an_id_with_a_space_in_front_is_no_account() {
    assert!(can_be_account("a") && can_be_account("a b"));
    assert!(!can_be_account("") && !can_be_account(" a"));
    assert!(!can_be_account(&nobody_since(5)));
    assert_ne!(nobody_since(5), nobody_since(6));
}

#[test]
fn data_of_nobody_is_put_aside_when_it_is_in_no_backup() {
    for keep in [true, false] {
        let dir = TempDir::new("aside-nobody");
        let path = dir.file("app.db");
        let mut store = Store::open(&path).unwrap();
        train(&mut store, "of b");
        store.change_owner("b", "a").unwrap();
        assert!(store.has_aside("b").unwrap() && !store.has_aside("a").unwrap());
        train(&mut store, "of a");
        state(&path, NOBODY, &nobody_since(5));
        store.bring_back("b", keep).unwrap();
        assert!(store.workout("of b").unwrap().is_some());
        assert_eq!(store.workout("of a").unwrap(), None);
        let kept = if keep { vec![row(" nobody 5", &["of a"])] } else { vec![] };
        assert_eq!(aside(&path), kept);
    }
}

#[test]
fn check_ins_of_nobody_come_back_with_their_backup() {
    let dir = TempDir::new("aside-check-ins");
    let path = dir.file("app.db");
    let backups = Backups::new(dir.file("backups"));
    let mut store = Store::open(&path).unwrap();
    store.save_check_in(1, &slept(4), 1).unwrap();
    store.change_owner("b", "a").unwrap();
    train(&mut store, "of a");
    store.save_check_in(1, &slept(2), 1).unwrap();
    state(&path, NOBODY, &nobody_since(5));
    let backup = backups.make(&store, 10, Why::Asked).unwrap();
    store.bring_back("b", false).unwrap();
    state(&path, "account", "b");
    assert_eq!(store.check_in(1).unwrap(), Some(slept(4)));

    backups.restore(&mut store, &backup.path, 20).unwrap();
    assert!(store.workout("of a").unwrap().is_some());
    assert_eq!(store.check_in(1).unwrap(), Some(slept(2)));
    store.bring_back("b", false).unwrap();
    assert_eq!(store.check_in(1).unwrap(), Some(slept(4)));
}

#[test]
fn a_restore_leaves_the_data_of_others_as_it_is() {
    let dir = TempDir::new("aside-restore");
    let path = dir.file("app.db");
    let backups = Backups::new(dir.file("backups"));
    let mut store = Store::open(&path).unwrap();
    train(&mut store, "b1");
    store.change_owner("b", "a").unwrap();
    state(&path, "account", "a");
    train(&mut store, "a1");
    let backup = backups.make(&store, 10, Why::Asked).unwrap();
    train(&mut store, "a2");

    // What `b` did since is there after `a` restores theirs.
    store.change_owner("a", "b").unwrap();
    train(&mut store, "b2");
    store.change_owner("b", "a").unwrap();
    backups.restore(&mut store, &backup.path, 20).unwrap();
    assert_eq!(store.workout("a2").unwrap(), None);
    assert_eq!(aside(&path), [row("b", &["b1", "b2"])]);

    // And when it is `b` who does it.
    store.change_owner("a", "b").unwrap();
    state(&path, "account", "b");
    train(&mut store, "b3");
    backups.restore(&mut store, &backup.path, 30).unwrap();
    assert!(store.workout("a1").unwrap().is_some());
    assert_eq!(aside(&path), [row("b", &["b1", "b2", "b3"])]);
}

#[test]
fn a_restore_around_a_new_account_is_of_one_person() {
    let dir = TempDir::new("aside-one");
    let path = dir.file("app.db");
    let backups = Backups::new(dir.file("backups"));
    let mut store = Store::open(&path).unwrap();
    store.save_check_in(1, &slept(3), 1).unwrap();
    state(&path, "account", "old");
    let of_old = backups.make(&store, 10, Why::Asked).unwrap();
    state(&path, NOBODY, &nobody_since(5));
    let of_nobody = backups.make(&store, 20, Why::Asked).unwrap();
    // The account was deleted, and then a new one was made.
    backups.restore(&mut store, &of_old.path, 30).unwrap();
    assert_eq!(store.check_in(1).unwrap(), Some(slept(3)));
    state(&path, "account", "new");
    backups.restore(&mut store, &of_nobody.path, 40).unwrap();
    assert_eq!(store.check_in(1).unwrap(), Some(slept(3)));
    assert_eq!(aside(&path), [], "or the new account would take its place at once");
}

#[test]
fn a_deleted_account_and_the_one_that_was_beside_it_are_two_people() {
    let dir = TempDir::new("aside-two");
    let path = dir.file("app.db");
    let backups = Backups::new(dir.file("backups"));
    let mut store = Store::open(&path).unwrap();
    store.save_check_in(1, &slept(4), 1).unwrap();
    state(&path, "account", "b");
    let of_b = backups.make(&store, 10, Why::Asked).unwrap();
    store.change_owner("b", "a").unwrap();
    store.save_check_in(1, &slept(2), 1).unwrap();
    state(&path, NOBODY, &nobody_since(5));
    backups.restore(&mut store, &of_b.path, 20).unwrap();
    assert_eq!(store.check_in(1).unwrap(), Some(slept(4)));
}
