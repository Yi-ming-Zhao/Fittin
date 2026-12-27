//! Private check-ins: on this device, and nowhere else.

mod common;

use std::path::Path;

use common::TempDir;
use fittin_body::{CheckIn, PrivateKind};
use fittin_store::Store;
use fittin_store::backup::{Backups, Why, inspect};

const DAY: i64 = 20_814;
const WORDS: &str = "ibuprofen at noon";

fn slept(quality: u8) -> CheckIn {
    CheckIn { sleep_quality: Some(quality), ..Default::default() }
}

fn has_words(path: &Path) -> bool {
    let bytes = std::fs::read(path).unwrap_or_default();
    bytes.windows(WORDS.len()).any(|part| part == WORDS.as_bytes())
}

fn signed_in(path: &Path, account: &str) {
    let conn = rusqlite::Connection::open(path).unwrap();
    let sql = "INSERT OR REPLACE INTO sync_state (key, value) VALUES ('account', ?1)";
    conn.execute(sql, [account]).unwrap();
}

#[test]
fn a_day_is_saved_changed_and_cleared() {
    let mut store = Store::open_in_memory().unwrap();
    assert_eq!(store.check_in(DAY).unwrap(), None);
    store.save_check_in(DAY, &slept(4), 1).unwrap();
    store.save_check_in(DAY - 1, &slept(2), 1).unwrap();
    store.save_check_in(DAY, &slept(5), 2).unwrap();
    store.save_private(DAY, PrivateKind::Supplements, "creatine", 3).unwrap();
    store.save_private(DAY, PrivateKind::Medication, WORDS, 3).unwrap();
    assert_eq!(store.check_in(DAY).unwrap(), Some(slept(5)));
    let kinds = [PrivateKind::Medication, PrivateKind::Supplements];
    assert_eq!(store.private_kinds(DAY).unwrap(), kinds);
    assert_eq!(store.private(DAY, PrivateKind::Medication).unwrap().as_deref(), Some(WORDS));
    assert_eq!(store.private(DAY - 1, PrivateKind::Medication).unwrap(), None);

    // Nothing in it: no row.
    store.save_private(DAY, PrivateKind::Medication, "", 4).unwrap();
    assert_eq!(store.private_kinds(DAY).unwrap(), [PrivateKind::Supplements]);
    store.save_check_in(DAY, &CheckIn::default(), 4).unwrap();
    assert_eq!(store.check_in(DAY).unwrap(), None);

    assert!(store.clear_check_in(DAY).unwrap());
    assert!(!store.clear_check_in(DAY).unwrap());
    assert!(store.private_kinds(DAY).unwrap().is_empty());
    assert_eq!(store.check_in(DAY - 1).unwrap(), Some(slept(2)));
}

#[test]
fn what_is_deleted_is_not_in_the_file_any_more() {
    let dir = TempDir::new("check-in-gone");
    let path = dir.file("app.db");
    let mut store = Store::open(&path).unwrap();
    let written = || has_words(&path) || has_words(&dir.file("app.db-wal"));
    store.save_private(DAY, PrivateKind::Medication, WORDS, 1).unwrap();
    assert!(written());
    store.save_private(DAY, PrivateKind::Medication, "", 2).unwrap();
    assert!(!written(), "deleted alone");
    store.save_private(DAY, PrivateKind::Medication, WORDS, 3).unwrap();
    store.save_private(DAY, PrivateKind::Medication, "none", 4).unwrap();
    assert!(!written(), "written over");
    store.save_private(DAY, PrivateKind::Medication, WORDS, 5).unwrap();
    store.clear_check_in(DAY).unwrap();
    assert!(!written(), "the day was cleared");
}

#[test]
fn they_are_in_no_backup_and_a_restore_leaves_them_as_they_are() {
    let dir = TempDir::new("check-in-backup");
    let mut store = Store::open(dir.file("app.db")).unwrap();
    let backups = Backups::new(dir.file("backups"));
    store.set_setting("unit", "kg", 1).unwrap();
    store.save_private(DAY, PrivateKind::Medication, WORDS, 1).unwrap();
    let backup = backups.make(&store, 1_000, Why::Asked).unwrap();
    assert_eq!(inspect(&backup.path).unwrap().rows["check_ins"], 0);
    assert!(!has_words(&backup.path));

    store.save_check_in(DAY, &slept(3), 2).unwrap();
    store.set_setting("unit", "lbs", 2).unwrap();
    backups.restore(&mut store, &backup.path, 2_000).unwrap();
    assert_eq!(store.setting("unit").unwrap().as_deref(), Some("kg"));
    assert_eq!(store.check_in(DAY).unwrap(), Some(slept(3)));
    assert_eq!(store.private(DAY, PrivateKind::Medication).unwrap().as_deref(), Some(WORDS));
    // Also not in the one that the restore made.
    for backup in backups.list().unwrap() {
        assert!(!has_words(&backup.path), "{:?}", backup.why);
    }
}

#[test]
fn they_are_not_part_of_everything() {
    let mut store = Store::open_in_memory().unwrap();
    store.save_private(DAY, PrivateKind::Medication, WORDS, 1).unwrap();
    assert!(store.is_empty().unwrap());
    let all = store.everything().unwrap();
    assert!(!all.contains_key("check_ins"));
    assert!(!serde_json::to_string(&all).unwrap().contains(WORDS));
    store.erase().unwrap();
    assert!(store.private_kinds(DAY).unwrap().is_empty());
}

#[test]
fn two_people_on_one_device_never_see_each_others() {
    let dir = TempDir::new("check-in-aside");
    let path = dir.file("app.db");
    let mut store = Store::open(&path).unwrap();
    let backups = Backups::new(dir.file("backups"));
    signed_in(&path, "a");
    let of_a = backups.make(&store, 1_000, Why::Asked).unwrap();
    store.save_check_in(DAY, &slept(1), 1).unwrap();
    store.save_private(DAY, PrivateKind::Medication, WORDS, 1).unwrap();

    store.change_owner("a", "b").unwrap();
    signed_in(&path, "b");
    assert_eq!(store.check_in(DAY).unwrap(), None);
    assert!(store.private_kinds(DAY).unwrap().is_empty());
    store.save_check_in(DAY, &slept(5), 2).unwrap();
    // What was put aside is in a backup, but not this.
    let of_b = backups.make(&store, 2_000, Why::Asked).unwrap();
    assert!(!has_words(&of_b.path));

    // A backup from when the other one was here.
    backups.restore(&mut store, &of_a.path, 3_000).unwrap();
    assert_eq!(store.check_in(DAY).unwrap(), Some(slept(1)));
    store.change_owner("a", "b").unwrap();
    signed_in(&path, "b");
    assert_eq!(store.check_in(DAY).unwrap(), Some(slept(5)));
    store.change_owner("b", "a").unwrap();
    assert_eq!(store.check_in(DAY).unwrap(), Some(slept(1)));
    assert_eq!(store.private(DAY, PrivateKind::Medication).unwrap().as_deref(), Some(WORDS));
}
