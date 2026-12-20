//! Backups: a copy is whole, can be read without opening it, and can be put back.

use fittin_store::Store;
use fittin_store::backup::{Backups, Why, inspect};
use fittin_store::migrations::LATEST;

fn temp_dir(name: &str) -> std::path::PathBuf {
    let dir = std::env::temp_dir().join(format!("fittin-backup-{}-{name}", std::process::id()));
    let _ = std::fs::remove_dir_all(&dir);
    std::fs::create_dir_all(&dir).unwrap();
    dir
}

#[test]
fn a_backup_is_put_back_and_the_data_from_before_is_kept_too() {
    let dir = temp_dir("restore");
    let live = dir.join("app.db");
    let backups = Backups::new(dir.join("backups"));

    let mut store = Store::open(&live).unwrap();
    store.set_setting("unit", "kg", 1).unwrap();
    let first = backups.make(&store, 1_000, Why::Daily).unwrap();
    assert_eq!(inspect(&first.path).unwrap().schema, LATEST);
    assert_eq!(inspect(&first.path).unwrap().rows["settings"], 1);

    store.set_setting("unit", "lbs", 2).unwrap();
    let store = backups.restore(store, &live, &first.path, 2_000).unwrap();
    assert_eq!(store.setting("unit").unwrap().as_deref(), Some("kg"));

    // The data from before the restore is a backup now, and can be put back as well.
    let all = backups.list().unwrap();
    assert_eq!(
        all.iter().map(|b| (b.at_ms, b.why)).collect::<Vec<_>>(),
        [(2_000, Why::BeforeRestore), (1_000, Why::Daily)]
    );
    let store = backups.restore(store, &live, &all[0].path, 3_000).unwrap();
    assert_eq!(store.setting("unit").unwrap().as_deref(), Some("lbs"));

    // Put back in the same millisecond, the backup has the name of the copy made before
    // the restore. The data of the backup still comes back, and what was there is kept.
    let newest = backups.list().unwrap()[0].clone();
    assert_eq!((newest.at_ms, newest.why), (3_000, Why::BeforeRestore));
    let store = backups.restore(store, &live, &newest.path, 3_000).unwrap();
    assert_eq!(store.setting("unit").unwrap().as_deref(), Some("kg"));
    let store = backups.restore(store, &live, &newest.path, 4_000).unwrap();
    assert_eq!(store.setting("unit").unwrap().as_deref(), Some("lbs"));
}
