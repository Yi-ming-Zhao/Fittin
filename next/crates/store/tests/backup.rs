//! Backups: a copy is whole, can be read without opening it, and can be put back.

use std::collections::BTreeMap;
use std::fs;
use std::path::{Path, PathBuf};
use std::process::{Child, Command, Stdio};
use std::time::{Duration, Instant};

use fittin_engine::ProgramInstance;
use fittin_plan::builtin;
use fittin_store::backup::{Backup, Backups, Inspection, Why, expired, inspect};
use fittin_store::migrations::{LATEST, MIGRATIONS};
use fittin_store::{Store, StoreError};
use serde_json::json;

const HOUR: i64 = 60 * 60 * 1000;
const DAY: i64 = 24 * HOUR;
/// Noon (UTC) of day 21 000 after 1970. 21 000 is a multiple of 7 and of 30, so a week and
/// a 30-day period (both counted from 1970) begin on that day.
const NOW: i64 = 21_000 * DAY + 12 * HOUR;

/// A folder for one test. It is removed when the test ends, also when it fails: the copies
/// of many runs would fill a small temp folder.
struct TempDir(PathBuf);

impl Drop for TempDir {
    fn drop(&mut self) {
        let _ = fs::remove_dir_all(&self.0);
    }
}

impl std::ops::Deref for TempDir {
    type Target = Path;

    fn deref(&self) -> &Path {
        &self.0
    }
}

fn temp_dir(name: &str) -> TempDir {
    let dir = std::env::temp_dir().join(format!("fittin-backup-{}-{name}", std::process::id()));
    let _ = fs::remove_dir_all(&dir);
    fs::create_dir_all(&dir).unwrap();
    TempDir(dir)
}

fn sample_instance(id: &str) -> ProgramInstance {
    serde_json::from_value(json!({
        "instanceId": id, "templateId": "gzclp-4day-12week", "currentWorkoutIndex": 2,
        "trainingMaxProfile": { "squat": 120.0, "bench": 82.5 },
        "states": [
            { "workoutId": "day2", "exerciseId": "day2-bench", "exerciseName": "Bench",
              "baseWeight": 85.0, "currentStageId": "t1-4x3", "history": ["day2"] },
            { "workoutId": "day1", "exerciseId": "day1-squat", "exerciseName": "Squat",
              "baseWeight": 140.0, "currentStageId": "t1-3x5", "history": [] }
        ]
    }))
    .unwrap()
}

/// Some of every kind of data: the built-in templates, one program with two exercises, two
/// settings.
fn fill(store: &mut Store) {
    for template in builtin::all().unwrap() {
        store.save_template(&template, true, 1).unwrap();
    }
    store.save_instance(&sample_instance("a"), 2).unwrap();
    store.set_setting("unit", "kg", 3).unwrap();
    store.set_setting("theme", "dark", 4).unwrap();
}

/// Changes some of what [`fill`] wrote.
fn change(store: &mut Store) {
    let first = builtin::all().unwrap().remove(0);
    assert!(store.delete_template(&first.id, 10).unwrap());
    store.save_instance(&sample_instance("b"), 11).unwrap();
    store.set_setting("unit", "lbs", 12).unwrap();
}

/// Everything in a database file: its schema version, its schema, the rows of each table.
fn contents(path: &Path) -> BTreeMap<String, Vec<String>> {
    let flags = rusqlite::OpenFlags::SQLITE_OPEN_READ_ONLY;
    let conn = rusqlite::Connection::open_with_flags(path, flags).unwrap();
    let version: i64 = conn.pragma_query_value(None, "user_version", |r| r.get(0)).unwrap();
    let mut schema = conn.prepare("SELECT type, name, sql FROM sqlite_schema").unwrap();
    let schema: Vec<(String, String, Option<String>)> = schema
        .query_map([], |r| Ok((r.get(0)?, r.get(1)?, r.get(2)?)))
        .unwrap()
        .collect::<rusqlite::Result<_>>()
        .unwrap();
    let mut all = BTreeMap::new();
    all.insert("(version)".to_string(), vec![version.to_string()]);
    let mut lines: Vec<String> = schema.iter().map(|entry| format!("{entry:?}")).collect();
    lines.sort();
    all.insert("(schema)".to_string(), lines);
    for (kind, name, _) in &schema {
        if kind != "table" {
            continue;
        }
        let mut select = conn.prepare(&format!("SELECT * FROM \"{name}\"")).unwrap();
        let width = select.column_count();
        let mut rows: Vec<String> = select
            .query_map([], |r| (0..width).map(|i| r.get::<_, rusqlite::types::Value>(i)).collect())
            .unwrap()
            .map(|row: rusqlite::Result<Vec<_>>| format!("{:?}", row.unwrap()))
            .collect();
        rows.sort();
        all.insert(name.clone(), rows);
    }
    all
}

fn counts(pairs: &[(&str, i64)]) -> BTreeMap<String, i64> {
    pairs.iter().map(|&(name, count)| (name.to_string(), count)).collect()
}

/// The names of the files in a folder, sorted.
fn names_in(dir: &Path) -> Vec<String> {
    let mut names: Vec<String> = fs::read_dir(dir)
        .unwrap()
        .map(|entry| entry.unwrap().file_name().into_string().unwrap())
        .collect();
    names.sort();
    names
}

/// A database file as the first app version wrote it, with one template.
fn first_schema_db(path: &Path) {
    let mut conn = rusqlite::Connection::open(path).unwrap();
    let tx = conn.transaction().unwrap();
    (MIGRATIONS[0].apply)(&tx).unwrap();
    tx.pragma_update(None, "user_version", 1).unwrap();
    tx.execute(
        "INSERT INTO plan_templates (id, name, engine_family, doc, updated_at_ms)
         VALUES ('mine', 'Mine', 'linear', '{}', 5)",
        [],
    )
    .unwrap();
    tx.commit().unwrap();
}

/// Adds settings `key 1` ..= `key {n}` of 1000 bytes each, in one transaction.
fn add_settings(path: &Path, n: i64) {
    let conn = rusqlite::Connection::open(path).unwrap();
    conn.execute(
        "INSERT INTO settings (key, value, updated_at_ms)
         WITH RECURSIVE n(i) AS (SELECT 1 UNION ALL SELECT i + 1 FROM n WHERE i < ?1)
         SELECT 'key ' || i, hex(zeroblob(500)), i FROM n",
        [n],
    )
    .unwrap();
}

fn side_file(path: &Path, suffix: &str) -> PathBuf {
    let mut name = path.as_os_str().to_os_string();
    name.push(suffix);
    PathBuf::from(name)
}

fn is_damaged<T>(result: &fittin_store::Result<T>) -> bool {
    matches!(result, Err(StoreError::Damaged(_)))
}

// ---- snapshot_to ----

#[test]
fn a_snapshot_holds_every_row_and_the_database_goes_on() {
    let dir = temp_dir("snapshot");
    let live = dir.join("app.db");
    let mut store = Store::open(&live).unwrap();
    fill(&mut store);
    let before = contents(&live);

    let copy = dir.join("copy.db");
    store.snapshot_to(&copy).unwrap();
    assert_eq!(contents(&copy), before);
    assert_eq!(contents(&live), before, "the database itself is not changed");

    // The app goes on writing; the copy stays as it was.
    store.set_setting("unit", "lbs", 9).unwrap();
    assert_eq!(store.setting("unit").unwrap().as_deref(), Some("lbs"));
    assert_eq!(contents(&copy), before);
}

#[test]
fn a_snapshot_has_the_commits_still_in_the_wal_and_nothing_uncommitted() {
    let dir = temp_dir("snapshot-wal");
    let live = dir.join("app.db");
    let mut store = Store::open(&live).unwrap();
    store.set_setting("unit", "kg", 1).unwrap();
    // The commit is only in the WAL so far: the main file alone does not have it.
    assert!(fs::metadata(side_file(&live, "-wal")).unwrap().len() > 0);
    let main_only = dir.join("main-only.db");
    fs::copy(&live, &main_only).unwrap();
    let in_main = inspect(&main_only).ok().and_then(|found| found.rows.get("settings").copied());
    assert_ne!(in_main, Some(1));

    // Another connection is in the middle of a write.
    let other = rusqlite::Connection::open(&live).unwrap();
    other
        .execute_batch(
            "BEGIN IMMEDIATE;
             INSERT INTO settings (key, value, updated_at_ms) VALUES ('theme', 'dark', 2);",
        )
        .unwrap();

    let copy = dir.join("copy.db");
    store.snapshot_to(&copy).unwrap();
    other.execute_batch("COMMIT").unwrap();
    let settings = &contents(&copy)["settings"];
    assert_eq!(settings.len(), 1, "{settings:?}");
    assert!(settings[0].contains("\"unit\"") && settings[0].contains("\"kg\""), "{settings:?}");
    // The other write was not lost; it is just not in the copy.
    assert_eq!(store.setting("theme").unwrap().as_deref(), Some("dark"));
}

#[test]
fn a_snapshot_never_writes_over_a_file() {
    let dir = temp_dir("snapshot-exists");
    let store = Store::open(dir.join("app.db")).unwrap();
    let there = dir.join("there.db");
    fs::write(&there, b"keep me").unwrap();
    let error = store.snapshot_to(&there).unwrap_err();
    assert!(matches!(error, StoreError::Sqlite(_)), "{error:?}");
    assert_eq!(fs::read(&there).unwrap(), b"keep me");
}

#[cfg(unix)]
#[test]
fn a_snapshot_path_must_be_utf8() {
    use std::os::unix::ffi::OsStrExt;

    let dir = temp_dir("snapshot-utf8");
    let store = Store::open(dir.join("app.db")).unwrap();
    let path = dir.join(std::ffi::OsStr::from_bytes(b"copy-\xff.db"));
    assert!(matches!(store.snapshot_to(&path), Err(StoreError::Path)));
    assert!(!path.exists());
}

// ---- inspect ----

#[test]
fn inspect_reads_the_schema_and_counts_the_rows_of_every_table() {
    let dir = temp_dir("inspect");
    let mut store = Store::open(dir.join("app.db")).unwrap();
    fill(&mut store);
    let copy = dir.join("copy.db");
    store.snapshot_to(&copy).unwrap();
    let templates = builtin::all().unwrap().len() as i64;
    assert_eq!(
        inspect(&copy).unwrap(),
        Inspection {
            schema: LATEST,
            rows: counts(&[
                ("exercise_states", 2),
                ("plan_templates", templates),
                ("program_instances", 1),
                ("settings", 2),
            ]),
        }
    );

    let old = dir.join("old.db");
    first_schema_db(&old);
    assert_eq!(
        inspect(&old).unwrap(),
        Inspection {
            schema: 1,
            rows: counts(&[
                ("exercise_states", 0),
                ("plan_templates", 1),
                ("program_instances", 0)
            ]),
        }
    );

    // Any SQLite file can be read, even one with an odd table name.
    let other = dir.join("other.db");
    let conn = rusqlite::Connection::open(&other).unwrap();
    let odd = r#""my ""odd"" table""#;
    conn.execute_batch(&format!("CREATE TABLE {odd} (x); INSERT INTO {odd} VALUES (1), (2);"))
        .unwrap();
    drop(conn);
    let found = inspect(&other).unwrap();
    assert_eq!(found, Inspection { schema: 0, rows: counts(&[("my \"odd\" table", 2)]) });
    assert!(!found.can_be_opened());
}

#[test]
fn inspect_changes_nothing() {
    let dir = temp_dir("inspect-reads");
    let mut store = Store::open(dir.join("app.db")).unwrap();
    fill(&mut store);
    let backups = Backups::new(dir.join("backups"));
    let backup = backups.make(&store, 1, Why::Daily).unwrap();
    let bytes = fs::read(&backup.path).unwrap();
    let names = names_in(backups.dir());

    inspect(&backup.path).unwrap();
    inspect(&backup.path).unwrap();
    assert_eq!(fs::read(&backup.path).unwrap(), bytes);
    // No -wal, -shm or -journal is left next to it.
    assert_eq!(names_in(backups.dir()), names);

    // A missing file is an error, and inspect does not make it.
    let missing = dir.join("missing.db");
    let error = inspect(&missing).unwrap_err();
    assert!(matches!(error, StoreError::Sqlite(_)), "{error:?}");
    assert!(!missing.exists());
}

#[test]
fn inspect_says_damaged_for_every_file_that_is_not_a_whole_database() {
    let dir = temp_dir("inspect-damaged");
    let live = dir.join("app.db");
    let mut store = Store::open(&live).unwrap();
    fill(&mut store);
    add_settings(&live, 300);
    let whole = dir.join("whole.db");
    store.snapshot_to(&whole).unwrap();
    let bytes = fs::read(&whole).unwrap();
    let page = 4096;
    assert!(bytes.len() > 20 * page);
    let middle = bytes.len() / page / 2 * page;
    let mut seed = 0x1234_5678_u64;
    let random: Vec<u8> = (0..20_000).map(|_| Dice::roll(&mut seed) as u8).collect();

    let cases: Vec<(&str, Vec<u8>)> = vec![
        ("empty", Vec::new()),
        ("first 50 bytes", bytes[..50].to_vec()),
        ("header only", bytes[..100].to_vec()),
        ("first page only", bytes[..page].to_vec()),
        ("half", bytes[..middle].to_vec()),
        ("one page short", bytes[..bytes.len() - page].to_vec()),
        ("one byte short", bytes[..bytes.len() - 1].to_vec()),
        ("text", b"this is not a database\n".to_vec()),
        ("random bytes", random),
        ("zeros", vec![0; 8 * page]),
        ("a broken page in the middle", {
            let mut broken = bytes.clone();
            broken[middle..middle + 8].fill(0xff);
            broken
        }),
    ];
    for (name, data) in cases {
        let path = dir.join(format!("{name}.db"));
        fs::write(&path, &data).unwrap();
        let found = inspect(&path);
        assert!(is_damaged(&found), "{name}: {found:?}");
        assert_eq!(fs::read(&path).unwrap(), data, "{name}: the file is not changed");
    }
    assert!(inspect(&whole).is_ok());
}

#[test]
fn only_schemas_this_app_knows_can_be_opened() {
    let with = |schema| Inspection { schema, rows: BTreeMap::new() };
    assert!(!with(-1).can_be_opened());
    assert!(!with(0).can_be_opened());
    assert!(with(1).can_be_opened());
    assert!(with(LATEST).can_be_opened());
    assert!(!with(LATEST + 1).can_be_opened());
}

// ---- expired ----

/// The backups that `expired` keeps.
fn kept(backups: &[(i64, Why)], now: i64) -> Vec<(i64, Why)> {
    let gone = expired(backups, now);
    assert_eq!(gone.len(), backups.len());
    backups.iter().zip(gone).filter(|(_, gone)| !gone).map(|(backup, _)| *backup).collect()
}

/// Daily backups of the given ages (in whole days) before `NOW`.
fn days_old(ages: impl IntoIterator<Item = i64>) -> Vec<(i64, Why)> {
    ages.into_iter().map(|age| (NOW - age * DAY, Why::Daily)).collect()
}

#[test]
fn nothing_to_expire_gives_nothing() {
    assert_eq!(expired(&[], NOW), Vec::<bool>::new());
}

#[test]
fn the_newest_of_each_of_the_last_7_days_stays() {
    let one_a_day = days_old(0..7);
    assert_eq!(kept(&one_a_day, NOW), one_a_day);

    // Two more on each of those days, earlier: they go.
    let mut more = one_a_day.clone();
    for age in 0..7 {
        more.push((NOW - age * DAY - HOUR, Why::Daily));
        more.push((NOW - age * DAY - 2 * HOUR, Why::Asked));
    }
    assert_eq!(kept(&more, NOW), one_a_day);
}

#[test]
fn an_asked_for_backup_counts_like_a_daily_one_and_the_safe_ones_take_no_place() {
    let day = NOW - 2 * DAY;
    let backups = [
        (NOW, Why::Daily),
        (day - HOUR, Why::Daily),
        (day, Why::Asked),
        (day + HOUR, Why::BeforeUpdate),
        (day + 2 * HOUR, Why::BeforeRestore),
    ];
    assert_eq!(
        kept(&backups, NOW),
        [
            (NOW, Why::Daily),
            (day, Why::Asked),
            (day + HOUR, Why::BeforeUpdate),
            (day + 2 * HOUR, Why::BeforeRestore)
        ]
    );
}

#[test]
fn the_ages_of_7_days_8_weeks_and_a_year_are_edges_to_the_millisecond() {
    let newest = (NOW, Why::Daily);
    // Exactly 7 days old is in the weeks; 1 ms younger is still in the days. So the two
    // are in different periods and both stay, but two younger ones share their day.
    let backups = [
        newest,
        (NOW - 7 * DAY, Why::Daily),
        (NOW - 7 * DAY + 1, Why::Daily),
        (NOW - 7 * DAY + 2, Why::Daily),
    ];
    assert_eq!(kept(&backups, NOW), [newest, backups[1], backups[3]]);

    // The same at 8 weeks, between the weeks and the 30-day periods.
    let backups = [
        newest,
        (NOW - 56 * DAY, Why::Daily),
        (NOW - 56 * DAY + 1, Why::Daily),
        (NOW - 56 * DAY + 2, Why::Daily),
    ];
    assert_eq!(kept(&backups, NOW), [newest, backups[1], backups[3]]);

    // A regular backup goes when it is 360 days old.
    let backups = [newest, (NOW - 360 * DAY, Why::Daily), (NOW - 360 * DAY + 1, Why::Asked)];
    assert_eq!(kept(&backups, NOW), [newest, backups[2]]);
}

#[test]
fn the_newest_of_each_week_and_then_of_each_30_days_stays() {
    // One a day for 400 days. NOW is the first day of a week and of a 30-day period, so
    // a backup `a` days old is in the same week as the ones 7k+1 ..= 7k+7 days old, and
    // in the same 30 days as the ones 30k+1 ..= 30k+30 days old.
    let kept_ages: Vec<i64> =
        kept(&days_old(0..400), NOW).iter().map(|&(at, _)| (NOW - at) / DAY).collect();
    let days = [0, 1, 2, 3, 4, 5, 6];
    // 7 is alone in its week among the 7..56 day olds; then 8..=14, 15..=21 and so on.
    let weeks = [7, 8, 15, 22, 29, 36, 43, 50];
    // 56 is the youngest of 31..=60 among the 56..360 day olds; then 61..=90 and so on.
    let periods = [56, 61, 91, 121, 151, 181, 211, 241, 271, 301, 331];
    let mut expected: Vec<i64> = [&days[..], &weeks, &periods].concat();
    expected.sort();
    let mut kept_ages = kept_ages;
    kept_ages.sort();
    assert_eq!(kept_ages, expected);
}

#[test]
fn backups_from_before_an_update_or_a_restore_stay_90_days() {
    let newest = (NOW, Why::Daily);
    for why in [Why::BeforeUpdate, Why::BeforeRestore] {
        let backups =
            [newest, (NOW - 90 * DAY + 1, why), (NOW - 90 * DAY, why), (NOW - 89 * DAY, why)];
        assert_eq!(kept(&backups, NOW), [newest, backups[1], backups[3]], "{why:?}");
        // Several on one day all stay.
        let backups = [newest, (NOW - DAY, why), (NOW - DAY - 1, why)];
        assert_eq!(kept(&backups, NOW), backups, "{why:?}");
    }
}

#[test]
fn the_newest_of_all_and_any_from_the_future_always_stay() {
    // However old, the newest one stays: there is always something to go back to.
    for why in [Why::Daily, Why::Asked, Why::BeforeUpdate, Why::BeforeRestore] {
        let alone = [(NOW - 5 * 365 * DAY, why)];
        assert_eq!(kept(&alone, NOW), alone, "{why:?}");
        let backups = [(NOW - 400 * DAY, Why::Daily), (NOW - 200 * DAY, why)];
        assert_eq!(kept(&backups, NOW), [backups[1]], "{why:?}");
    }

    // After the clock went back, the backups "from the future" stay, even several a day.
    let future = [
        (NOW + DAY, Why::Daily),
        (NOW + 2 * DAY, Why::Daily),
        (NOW + 2 * DAY - HOUR, Why::Asked),
        (NOW + 400 * DAY, Why::BeforeUpdate),
    ];
    assert_eq!(kept(&future, NOW), future);
    // One later today counts as the newest of today.
    let today = [(NOW, Why::Daily), (NOW + HOUR, Why::Daily)];
    assert_eq!(kept(&today, NOW), [today[1]]);
}

#[test]
fn the_answer_is_per_place_whatever_the_order_and_equal_times_go_together() {
    let backups = [
        (NOW - 2 * DAY - HOUR, Why::Daily),
        (NOW, Why::Daily),
        (NOW - 2 * DAY, Why::Daily),
        (NOW - 2 * DAY - HOUR, Why::Daily),
        (NOW - 2 * DAY, Why::Daily),
    ];
    assert_eq!(expired(&backups, NOW), [true, false, false, true, false]);
    let mut reversed = backups;
    reversed.reverse();
    assert_eq!(expired(&reversed, NOW), [false, true, false, false, true]);
}

/// A small generator with a fixed seed (xorshift), so every run sees the same cases.
struct Dice(u64);

impl Dice {
    fn roll(seed: &mut u64) -> u64 {
        *seed ^= *seed << 13;
        *seed ^= *seed >> 7;
        *seed ^= *seed << 17;
        *seed
    }

    fn below(&mut self, n: u64) -> u64 {
        Self::roll(&mut self.0) % n
    }
}

#[test]
fn expired_keeps_the_newest_does_not_care_about_order_and_a_second_prune_deletes_nothing() {
    let mut dice = Dice(0x5eed);
    let whys = [Why::Daily, Why::Asked, Why::BeforeUpdate, Why::BeforeRestore];
    for _ in 0..2_000 {
        let now = NOW + dice.below(DAY as u64) as i64;
        let mut backups: Vec<(i64, Why)> = Vec::new();
        for _ in 0..dice.below(40) {
            let at = if !backups.is_empty() && dice.below(5) == 0 {
                // The same time as another one.
                backups[dice.below(backups.len() as u64) as usize].0
            } else {
                // From 400 days ago to 3 days ahead.
                now - 400 * DAY + dice.below(403 * DAY as u64) as i64
            };
            backups.push((at, whys[dice.below(4) as usize]));
        }
        let gone = expired(&backups, now);
        assert_eq!(gone.len(), backups.len());

        let newest = backups.iter().map(|&(at, _)| at).max();
        for (&(at, why), &gone) in backups.iter().zip(&gone) {
            let safe = matches!(why, Why::BeforeUpdate | Why::BeforeRestore);
            if Some(at) == newest || at > now || (safe && now - at < 90 * DAY) {
                assert!(!gone, "{at} {why:?} in {backups:?} at {now}");
            }
        }

        // The same backups in another order get the same answer, each in its own place.
        let mut order: Vec<usize> = (0..backups.len()).collect();
        for i in (1..order.len()).rev() {
            order.swap(i, dice.below(i as u64 + 1) as usize);
        }
        let shuffled: Vec<_> = order.iter().map(|&i| backups[i]).collect();
        let gone_shuffled = expired(&shuffled, now);
        for (place, &i) in order.iter().enumerate() {
            assert_eq!(gone_shuffled[place], gone[i], "{backups:?} at {now}");
        }

        // Pruning again at the same time deletes nothing more.
        let left: Vec<_> =
            backups.iter().zip(&gone).filter(|(_, gone)| !**gone).map(|(b, _)| *b).collect();
        assert!(expired(&left, now).iter().all(|gone| !gone), "{backups:?} at {now}");
    }
}

#[test]
fn three_years_of_daily_backups_keep_26_of_them() {
    // Pruned once at the end, 26 stay (see the test above for which ones): 7 for the last
    // 7 days, 8 weeks touched by the ages 7..56 days, 11 periods of 30 days touched by the
    // ages 56..360 days, and none older.
    let three_years = days_old(0..3 * 365);
    assert_eq!(kept(&three_years, NOW).len(), 26);

    // Pruned every day after the backup, also 26 stay: one for each of the last 7 days,
    // the same 8 weeks, and the same 11 periods of 30 days. Each period is longer than a
    // week, so the backup of at least one week is in it.
    // The window of 7 days can touch 8 days, the 49 days of weeks 8 weeks, and the 304 days
    // of 30-day periods 12 of them: never more than 28 are kept.
    let mut left: Vec<(i64, Why)> = Vec::new();
    for age in (0..3 * 365).rev() {
        let now = NOW - age * DAY;
        left.push((now, Why::Daily));
        left = kept(&left, now);
        assert!(left.len() <= 28, "{} on day {age} before the end", left.len());
    }
    assert_eq!(left.len(), 26);
    // And the oldest is still close to a year old: pruning every day does not wear away
    // the old ones.
    let oldest = left.iter().map(|&(at, _)| at).min().unwrap();
    assert_eq!((NOW - oldest) / DAY, 337);
}

// ---- Backups: make, list, due, prune ----

#[test]
fn a_backup_is_named_after_its_time_schema_and_reason() {
    let dir = temp_dir("names");
    let store = Store::open(dir.join("app.db")).unwrap();
    let backups = Backups::new(dir.join("backups"));
    assert_eq!(backups.dir(), dir.join("backups"));

    let made = [
        backups.make(&store, 1_766_212_345_678, Why::Daily).unwrap(),
        backups.make(&store, 5, Why::Asked).unwrap(),
        backups.make(&store, 6, Why::BeforeUpdate).unwrap(),
        backups.make(&store, 7, Why::BeforeRestore).unwrap(),
        // A time before 1970 is taken as 1970.
        backups.make(&store, -3, Why::Daily).unwrap(),
    ];
    let expected = [
        (1_766_212_345_678, Why::Daily, "fittin-0001766212345678-vL-daily.db"),
        (5, Why::Asked, "fittin-0000000000000005-vL-asked.db"),
        (6, Why::BeforeUpdate, "fittin-0000000000000006-vL-update.db"),
        (7, Why::BeforeRestore, "fittin-0000000000000007-vL-restore.db"),
        (0, Why::Daily, "fittin-0000000000000000-vL-daily.db"),
    ];
    for (backup, (at_ms, why, name)) in made.iter().zip(expected) {
        let name = name.replace("vL", &format!("v{LATEST}"));
        assert_eq!(backup.path, backups.dir().join(&name));
        assert_eq!((backup.at_ms, backup.schema, backup.why), (at_ms, LATEST, why));
        assert_eq!(backup.bytes, fs::metadata(&backup.path).unwrap().len());
        assert!(backup.bytes > 0);
        assert_eq!(inspect(&backup.path).unwrap().schema, LATEST);
    }
    // Only the backups are there: no part of a copy is left.
    let mut names: Vec<String> =
        expected.iter().map(|(_, _, name)| name.replace("vL", &format!("v{LATEST}"))).collect();
    names.sort();
    assert_eq!(names_in(backups.dir()), names);

    // `list` reads back what `make` gave, newest first.
    let mut newest_first = made.to_vec();
    newest_first.sort_by_key(|backup| std::cmp::Reverse(backup.at_ms));
    assert_eq!(backups.list().unwrap(), newest_first);
}

#[test]
fn parts_of_copies_that_were_cut_off_are_cleaned_up() {
    let dir = temp_dir("parts");
    let store = Store::open(dir.join("app.db")).unwrap();
    let backups = Backups::new(dir.join("backups"));
    fs::create_dir_all(backups.dir()).unwrap();
    let same = format!("fittin-0000000000000010-v{LATEST}-daily.part");
    let older = format!("fittin-0000000000000003-v{LATEST}-asked.part");
    // SQLite keeps a journal next to a copy while it writes it.
    let journal = format!("fittin-0000000000000003-v{LATEST}-asked.part-journal");
    for name in [&same, &older, &journal, "notes.part", "notes.part-journal"] {
        fs::write(backups.dir().join(name), b"half a copy").unwrap();
    }

    let backup = backups.make(&store, 10, Why::Daily).unwrap();
    assert_eq!(inspect(&backup.path).unwrap().schema, LATEST);
    // The parts of backups are gone; files that are not ours are left alone.
    let name = format!("fittin-0000000000000010-v{LATEST}-daily.db");
    assert_eq!(names_in(backups.dir()), [name.as_str(), "notes.part", "notes.part-journal"]);
}

#[test]
fn a_backup_never_takes_the_place_of_another() {
    let dir = temp_dir("same-name");
    let mut store = Store::open(dir.join("app.db")).unwrap();
    store.set_setting("unit", "kg", 1).unwrap();
    let backups = Backups::new(dir.join("backups"));
    let first = backups.make(&store, 10, Why::Daily).unwrap();
    let bytes = fs::read(&first.path).unwrap();

    store.set_setting("unit", "lbs", 2).unwrap();
    match backups.make(&store, 10, Why::Daily) {
        Err(StoreError::Io(error)) => assert_eq!(error.kind(), std::io::ErrorKind::AlreadyExists),
        other => panic!("expected AlreadyExists, got {other:?}"),
    }
    assert_eq!(fs::read(&first.path).unwrap(), bytes);
    assert_eq!(backups.list().unwrap(), std::slice::from_ref(&first));
    // Another reason or another time is another name.
    backups.make(&store, 10, Why::Asked).unwrap();
    backups.make(&store, 11, Why::Daily).unwrap();
    assert_eq!(backups.list().unwrap().len(), 3);
}

#[test]
fn list_is_newest_first_and_passes_over_other_files() {
    let dir = temp_dir("list");
    let store = Store::open(dir.join("app.db")).unwrap();
    let backups = Backups::new(dir.join("backups"));
    let made = [
        backups.make(&store, 20, Why::Daily).unwrap(),
        backups.make(&store, 20, Why::Asked).unwrap(),
        backups.make(&store, 10, Why::BeforeUpdate).unwrap(),
        backups.make(&store, 30, Why::BeforeRestore).unwrap(),
    ];

    // None of these is a backup. Their times are later than the real ones, so one that
    // was taken for a backup would come first.
    let not_backups = [
        "fittin-0000000000000040-v2-daily.txt",    // another ending
        "backup-0000000000000040-v2-daily.db",     // another beginning
        "Fittin-0000000000000041-v2-daily.db",     // a capital letter
        "fittin-0000000000000040-v2.db",           // no reason
        "fittin-0000000000000040.db",              // no schema and no reason
        "fittin-.db",                              // nothing
        "fittin-0000000000000040-v2-daily-1.db",   // one part too many
        "fittin-0000000000000040-v2-weekly.db",    // a reason we do not know
        "fittin-0000000000000042-v2-Daily.db",     // a reason in capitals
        "fittin-00000000000000x0-v2-daily.db",     // a time that is not a number
        "fittin--000000000000040-v2-daily.db",     // a time below zero
        "fittin-0000000000000040-2-daily.db",      // a schema without its v
        "fittin-0000000000000040-vx-daily.db",     // a schema that is not a number
        "fittin-0000000000000040-v2-daily.part",   // the part of a copy
        "fittin-0000000000000040-v2-daily.db-wal", // side files
        "fittin-0000000000000040-v2-daily.db-shm",
        "notes.txt",
    ];
    for name in not_backups {
        fs::write(backups.dir().join(name), b"").unwrap();
    }
    fs::create_dir(backups.dir().join("a folder")).unwrap();

    // Newest first; at the same time, by name from the end.
    let listed = backups.list().unwrap();
    assert_eq!(listed, [made[3].clone(), made[0].clone(), made[1].clone(), made[2].clone()]);
}

#[test]
fn a_missing_folder_has_no_backups_and_one_is_due() {
    let dir = temp_dir("missing-folder");
    let backups = Backups::new(dir.join("not yet"));
    assert_eq!(backups.list().unwrap(), []);
    assert!(backups.due(NOW).unwrap());
    assert_eq!(backups.prune(NOW).unwrap(), []);
    assert!(!backups.dir().exists(), "reading does not make the folder");
}

#[test]
fn a_folder_that_is_a_file_is_an_error() {
    let dir = temp_dir("file-folder");
    let file = dir.join("backups");
    fs::write(&file, b"not a folder").unwrap();
    let backups = Backups::new(&file);
    assert!(matches!(backups.list(), Err(StoreError::Io(_))));
    assert!(backups.due(NOW).is_err());
    assert!(backups.prune(NOW).is_err());
}

#[test]
fn the_daily_backup_is_due_20_hours_after_the_last_regular_one() {
    let dir = temp_dir("due");
    let store = Store::open(dir.join("app.db")).unwrap();
    let folder = |name: &str| Backups::new(dir.join(name));

    let backups = folder("regular");
    assert!(backups.due(NOW).unwrap(), "none yet");
    backups.make(&store, NOW - 21 * HOUR, Why::Daily).unwrap();
    assert!(backups.due(NOW).unwrap(), "21 hours old");
    backups.make(&store, NOW - 20 * HOUR, Why::Daily).unwrap();
    assert!(backups.due(NOW).unwrap(), "exactly 20 hours old");
    assert!(!backups.due(NOW - 1).unwrap(), "1 ms less than 20 hours old");
    backups.make(&store, NOW - 19 * HOUR, Why::Daily).unwrap();
    assert!(!backups.due(NOW).unwrap(), "19 hours old");

    let backups = folder("asked");
    backups.make(&store, NOW - HOUR, Why::Asked).unwrap();
    assert!(!backups.due(NOW).unwrap(), "one the lifter asked for counts");

    let backups = folder("safe");
    backups.make(&store, NOW - HOUR, Why::BeforeUpdate).unwrap();
    backups.make(&store, NOW - HOUR, Why::BeforeRestore).unwrap();
    assert!(backups.due(NOW).unwrap(), "the ones before an update or a restore do not count");

    // After the clock went back, a backup "from the future" does not count: a new one is
    // made, and from then on that one counts.
    let backups = folder("future");
    backups.make(&store, NOW + HOUR, Why::Daily).unwrap();
    assert!(backups.due(NOW).unwrap(), "one from the future");
    backups.make(&store, NOW, Why::Daily).unwrap();
    assert!(!backups.due(NOW + 1).unwrap());
}

#[test]
fn prune_deletes_what_expired_names_and_gives_them_back() {
    let dir = temp_dir("prune");
    let store = Store::open(dir.join("app.db")).unwrap();
    let backups = Backups::new(dir.join("backups"));
    let times = [
        (NOW, Why::Daily),
        (NOW - HOUR, Why::Asked), // goes: same day as a newer one
        (NOW - 2 * DAY, Why::Daily),
        (NOW - 2 * DAY - HOUR, Why::Daily), // goes
        (NOW - 10 * DAY, Why::BeforeRestore),
        (NOW - 100 * DAY, Why::BeforeUpdate), // goes: older than 90 days
        (NOW - 400 * DAY, Why::Daily),        // goes: older than a year
    ];
    for (at, why) in times {
        backups.make(&store, at, why).unwrap();
    }
    let all = backups.list().unwrap();
    let pairs: Vec<_> = all.iter().map(|backup| (backup.at_ms, backup.why)).collect();
    assert_eq!(pairs, times, "list is newest first");
    let gone = expired(&pairs, NOW);
    assert_eq!(gone, [false, true, false, true, false, true, true]);

    let deleted = backups.prune(NOW).unwrap();
    let pick = |wanted: bool| -> Vec<Backup> {
        all.iter().zip(&gone).filter(|(_, gone)| **gone == wanted).map(|(b, _)| b.clone()).collect()
    };
    let (expected_gone, expected_left) = (pick(true), pick(false));
    assert_eq!(deleted, expected_gone);
    assert!(deleted.iter().all(|backup| !backup.path.exists()));
    assert_eq!(backups.list().unwrap(), expected_left);
    assert_eq!(backups.prune(NOW).unwrap(), [], "a second prune deletes nothing");
}

// ---- restore ----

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
}

#[test]
fn every_row_comes_back_from_a_backup_inside_or_outside_the_folder() {
    let dir = temp_dir("restore-rows");
    let live = dir.join("app.db");
    let backups = Backups::new(dir.join("backups"));
    let mut store = Store::open(&live).unwrap();
    fill(&mut store);
    let saved = contents(&live);
    let inside = backups.make(&store, 1_000, Why::Daily).unwrap();
    fs::create_dir_all(dir.join("usb")).unwrap();
    let outside = dir.join("usb").join("copy.db");
    store.snapshot_to(&outside).unwrap();
    let (inside_bytes, outside_bytes) =
        (fs::read(&inside.path).unwrap(), fs::read(&outside).unwrap());

    change(&mut store);
    let changed = contents(&live);
    assert_ne!(changed, saved);
    let mut store = backups.restore(store, &live, &inside.path, 2_000).unwrap();
    assert_eq!(contents(&live), saved);
    assert_eq!(store.setting("unit").unwrap().as_deref(), Some("kg"));
    let before = &backups.list().unwrap()[0];
    assert_eq!((before.at_ms, before.why), (2_000, Why::BeforeRestore));
    assert_eq!(contents(&before.path), changed);

    change(&mut store);
    let store = backups.restore(store, &live, &outside, 3_000).unwrap();
    assert_eq!(contents(&live), saved);
    assert_eq!(store.instance("b").unwrap(), None);
    // The backups themselves are not changed by a restore.
    assert_eq!(fs::read(&inside.path).unwrap(), inside_bytes);
    assert_eq!(fs::read(&outside).unwrap(), outside_bytes);
    drop(store);
    assert_eq!(contents(&live), saved, "the restored data is in the file");
}

#[test]
fn the_same_backup_can_be_restored_twice_in_a_row() {
    let dir = temp_dir("restore-twice");
    let live = dir.join("app.db");
    let backups = Backups::new(dir.join("backups"));
    let mut store = Store::open(&live).unwrap();
    fill(&mut store);
    let saved = contents(&live);
    let backup = backups.make(&store, 1_000, Why::Daily).unwrap();
    change(&mut store);
    let changed = contents(&live);

    let store = backups.restore(store, &live, &backup.path, 2_000).unwrap();
    let store = backups.restore(store, &live, &backup.path, 3_000).unwrap();
    assert_eq!(contents(&live), saved);
    let all = backups.list().unwrap();
    assert_eq!(
        all.iter().map(|b| (b.at_ms, b.why)).collect::<Vec<_>>(),
        [(3_000, Why::BeforeRestore), (2_000, Why::BeforeRestore), (1_000, Why::Daily)]
    );
    assert_eq!(contents(&all[0].path), saved);
    assert_eq!(contents(&all[1].path), changed);
    drop(store);
}

#[test]
fn a_second_restore_at_the_same_time_keeps_the_copy_of_the_first() {
    let dir = temp_dir("restore-same-time");
    let live = dir.join("app.db");
    let backups = Backups::new(dir.join("backups"));
    let mut store = Store::open(&live).unwrap();
    fill(&mut store);
    let backup = backups.make(&store, 1_000, Why::Daily).unwrap();
    change(&mut store);
    let changed = contents(&live);

    let store = backups.restore(store, &live, &backup.path, 2_000).unwrap();
    let before = backups.list().unwrap()[0].clone();
    assert_eq!(contents(&before.path), changed);
    // Undo at the same millisecond: the copy of the changed data must not be overwritten
    // by the data now in place, so the restore is refused.
    let error = backups.restore(store, &live, &before.path, 2_000).unwrap_err();
    assert!(matches!(&error, StoreError::Io(e) if e.kind() == std::io::ErrorKind::AlreadyExists));
    assert_eq!(contents(&before.path), changed);
    // A moment later it works.
    let store = Store::open(&live).unwrap();
    let store = backups.restore(store, &live, &before.path, 2_001).unwrap();
    assert_eq!(contents(&live), changed);
    drop(store);
}

#[test]
fn a_backup_with_an_older_schema_is_updated_when_it_is_restored() {
    let dir = temp_dir("restore-older");
    let live = dir.join("app.db");
    let backups = Backups::new(dir.join("backups"));
    let old = dir.join("old.db");
    first_schema_db(&old);
    let old_bytes = fs::read(&old).unwrap();

    let mut store = Store::open(&live).unwrap();
    store.set_setting("unit", "kg", 1).unwrap();
    let store = backups.restore(store, &live, &old, 1_000).unwrap();
    assert_eq!(store.schema_version().unwrap(), LATEST);
    assert_eq!(store.template_names().unwrap(), [("mine".to_string(), "Mine".to_string())]);
    assert_eq!(store.setting("unit").unwrap(), None, "the data from before is not mixed in");
    assert_eq!(fs::read(&old).unwrap(), old_bytes, "the backup itself keeps its schema");
    let before = &backups.list().unwrap()[0];
    assert_eq!(
        (before.why, inspect(&before.path).unwrap().rows["settings"]),
        (Why::BeforeRestore, 1)
    );
}

#[test]
fn a_backup_from_a_newer_app_is_refused_and_the_live_data_is_untouched() {
    let dir = temp_dir("restore-newer");
    let live = dir.join("app.db");
    let backups = Backups::new(dir.join("backups"));
    let mut store = Store::open(&live).unwrap();
    fill(&mut store);
    let newer = dir.join("newer.db");
    store.snapshot_to(&newer).unwrap();
    let conn = rusqlite::Connection::open(&newer).unwrap();
    conn.pragma_update(None, "user_version", LATEST + 1).unwrap();
    drop(conn);
    let before = contents(&live);

    match backups.restore(store, &live, &newer, 1_000) {
        Err(StoreError::NewerSchema { found, supported }) => {
            assert_eq!((found, supported), (LATEST + 1, LATEST));
        }
        other => panic!("expected NewerSchema, got {:?}", other.map(|_| ())),
    }
    assert_eq!(backups.list().unwrap(), [], "nothing was copied");
    let store = Store::open(&live).unwrap();
    assert_eq!(contents(&live), before);
    assert_eq!(store.setting("unit").unwrap().as_deref(), Some("kg"));
}

#[test]
fn a_damaged_or_foreign_backup_is_refused_and_the_live_data_is_untouched() {
    let dir = temp_dir("restore-damaged");
    let live = dir.join("app.db");
    let backups = Backups::new(dir.join("backups"));
    let mut store = Store::open(&live).unwrap();
    fill(&mut store);
    let before = contents(&live);
    drop(store);

    let random = dir.join("random.db");
    let mut seed = 99;
    fs::write(&random, (0..10_000).map(|_| Dice::roll(&mut seed) as u8).collect::<Vec<_>>())
        .unwrap();
    let empty = dir.join("empty.db");
    fs::write(&empty, b"").unwrap();
    let cut = dir.join("cut.db");
    let whole = dir.join("whole.db");
    Store::open(&live).unwrap().snapshot_to(&whole).unwrap();
    let bytes = fs::read(&whole).unwrap();
    fs::write(&cut, &bytes[..bytes.len() - 1]).unwrap();
    // Another program's database: SQLite, but no Fittin schema.
    let foreign = dir.join("foreign.db");
    rusqlite::Connection::open(&foreign)
        .unwrap()
        .execute_batch("CREATE TABLE notes (text);")
        .unwrap();

    for path in [&random, &empty, &cut, &foreign] {
        let store = Store::open(&live).unwrap();
        let result = backups.restore(store, &live, path, 1_000).map(|_| ());
        assert!(is_damaged(&result), "{}", path.display());
        let store = Store::open(&live).unwrap();
        assert_eq!(contents(&live), before, "{}", path.display());
        drop(store);
        assert_eq!(backups.list().unwrap(), [], "nothing was copied");
    }
    let store = Store::open(&live).unwrap();
    let result = backups.restore(store, &live, dir.join("missing.db"), 1_000);
    assert!(matches!(result, Err(StoreError::Sqlite(_))));
}

/// Another connection keeps the old -wal and -shm files open, so closing the store does not
/// remove them. They must not be read together with the restored file.
#[cfg(unix)]
#[test]
fn side_files_of_the_old_data_do_not_meet_the_restored_data() {
    let dir = temp_dir("restore-side-files");
    let live = dir.join("app.db");
    let backups = Backups::new(dir.join("backups"));
    let mut store = Store::open(&live).unwrap();
    fill(&mut store);
    let saved = contents(&live);
    let backup = backups.make(&store, 1_000, Why::Daily).unwrap();

    let holder = rusqlite::Connection::open(&live).unwrap();
    holder.pragma_update(None, "wal_autocheckpoint", 0).unwrap();
    holder
        .execute_batch(
            "INSERT INTO settings (key, value, updated_at_ms)
             WITH RECURSIVE n(i) AS (SELECT 1 UNION ALL SELECT i + 1 FROM n WHERE i < 200)
             SELECT 'old ' || i, 'old', 1 FROM n;",
        )
        .unwrap();
    store.set_setting("unit", "lbs", 2).unwrap();

    let store = backups.restore(store, &live, &backup.path, 2_000).unwrap();
    assert_eq!(contents(&live), saved);
    assert_eq!(store.setting("old 0").unwrap(), None);
    // The data from before has the rows of the other connection too.
    let before = &backups.list().unwrap()[0];
    assert_eq!(inspect(&before.path).unwrap().rows["settings"], 202);

    // Close the new store first: the holder removes the side files by name when it closes.
    drop(store);
    drop(holder);
    let store = Store::open(&live).unwrap();
    assert_eq!(contents(&live), saved);
    assert_eq!(store.setting("unit").unwrap().as_deref(), Some("kg"));
}

// ---- open_keeping_a_copy ----

#[test]
fn a_fresh_or_current_database_is_opened_without_a_copy() {
    let dir = temp_dir("keep-fresh");
    let live = dir.join("app.db");
    let backups = Backups::new(dir.join("backups"));
    let mut store = Store::open_keeping_a_copy(&live, &backups, 1_000).unwrap();
    assert_eq!(store.schema_version().unwrap(), LATEST);
    store.set_setting("unit", "kg", 1).unwrap();
    drop(store);
    let store = Store::open_keeping_a_copy(&live, &backups, 2_000).unwrap();
    assert_eq!(store.setting("unit").unwrap().as_deref(), Some("kg"));
    assert_eq!(backups.list().unwrap(), []);
}

#[test]
fn an_old_database_is_copied_before_its_schema_is_updated() {
    let dir = temp_dir("keep-old");
    let live = dir.join("app.db");
    first_schema_db(&live);
    let old = contents(&live);
    let backups = Backups::new(dir.join("backups"));

    let store = Store::open_keeping_a_copy(&live, &backups, 5_000).unwrap();
    assert_eq!(store.schema_version().unwrap(), LATEST);
    assert_eq!(store.template_names().unwrap(), [("mine".to_string(), "Mine".to_string())]);
    let all = backups.list().unwrap();
    assert_eq!(all.len(), 1);
    assert_eq!((all[0].at_ms, all[0].schema, all[0].why), (5_000, 1, Why::BeforeUpdate));
    assert_eq!(contents(&all[0].path), old, "the copy has the old schema and the old rows");
    drop(store);

    // Once updated, it is not copied again.
    drop(Store::open_keeping_a_copy(&live, &backups, 6_000).unwrap());
    assert_eq!(backups.list().unwrap(), all);
}

#[test]
fn a_database_from_a_newer_app_is_refused_and_no_copy_is_made() {
    let dir = temp_dir("keep-newer");
    let live = dir.join("app.db");
    drop(Store::open(&live).unwrap());
    let conn = rusqlite::Connection::open(&live).unwrap();
    conn.pragma_update(None, "user_version", LATEST + 1).unwrap();
    drop(conn);
    let backups = Backups::new(dir.join("backups"));
    match Store::open_keeping_a_copy(&live, &backups, 1_000) {
        Err(StoreError::NewerSchema { found, supported }) => {
            assert_eq!((found, supported), (LATEST + 1, LATEST));
        }
        other => panic!("expected NewerSchema, got {:?}", other.map(|_| ())),
    }
    assert_eq!(backups.list().unwrap(), []);
}

// ---- a backup that is cut off ----

const HELPER_DIR: &str = "FITTIN_BACKUP_HELPER_DIR";
const HELPER_TIME: &str = "FITTIN_BACKUP_HELPER_TIME";

/// Not a test on its own. The test below starts this test binary again with `HELPER_DIR`
/// set, and then this makes backups until it is killed.
#[test]
fn helper_makes_backups_until_it_is_killed() {
    let Some(dir) = std::env::var_os(HELPER_DIR) else { return };
    let dir = PathBuf::from(dir);
    let first: i64 = std::env::var(HELPER_TIME).unwrap().parse().unwrap();
    let store = Store::open(dir.join("app.db")).unwrap();
    let backups = Backups::new(dir.join("backups"));
    // Stop by itself in case the test that started it is gone.
    let stop = Instant::now() + Duration::from_secs(30);
    let mut now = first;
    while Instant::now() < stop {
        backups.make(&store, now, Why::Daily).unwrap();
        // Keep the newest two, so the disk does not fill up. This does not use `list`, so
        // that a broken `list` cannot fill it either. The names sort by time.
        let mut made: Vec<PathBuf> = fs::read_dir(backups.dir())
            .unwrap()
            .map(|entry| entry.unwrap().path())
            .filter(|path| path.extension().is_some_and(|end| end == "db"))
            .collect();
        made.sort();
        for old in made.iter().rev().skip(2) {
            fs::remove_file(old).unwrap();
        }
        now += 1;
    }
}

/// The helper process, killed when the test ends, also when it fails.
struct Helper(Child);

impl Drop for Helper {
    fn drop(&mut self) {
        let _ = self.0.kill();
        let _ = self.0.wait();
    }
}

#[test]
fn a_backup_cut_off_at_any_moment_leaves_only_whole_backups() {
    let dir = temp_dir("killed");
    let live = dir.join("app.db");
    drop(Store::open(&live).unwrap());
    // About 3 MB.
    add_settings(&live, 3000);
    let expected = inspect(&live).unwrap();
    assert_eq!(expected.rows["settings"], 3000);
    let backups = Backups::new(dir.join("backups"));

    let mut dice = Dice(42);
    let mut cut_parts = 0;
    for round in 0..30 {
        let first = round * 1_000_000;
        let mut helper = Helper(
            Command::new(std::env::current_exe().unwrap())
                .args(["helper_makes_backups_until_it_is_killed", "--exact", "--nocapture"])
                .env(HELPER_DIR, dir.as_os_str())
                .env(HELPER_TIME, first.to_string())
                .stdout(Stdio::null())
                .stderr(Stdio::null())
                .spawn()
                .unwrap(),
        );
        // Wait for its first backup, then let it go on for a moment.
        let give_up = Instant::now() + Duration::from_secs(20);
        // `list` can fail while the helper deletes a file.
        let made = |all: Vec<Backup>| all.first().is_some_and(|newest| newest.at_ms >= first);
        while !backups.list().is_ok_and(made) {
            assert!(helper.0.try_wait().unwrap().is_none(), "the helper stopped by itself");
            assert!(Instant::now() < give_up, "the helper made no backup");
            std::thread::sleep(Duration::from_millis(1));
        }
        std::thread::sleep(Duration::from_millis(dice.below(40)));
        helper.0.kill().unwrap();
        helper.0.wait().unwrap();

        // Every file with the name of a backup is a whole one.
        let all = backups.list().unwrap();
        assert!(!all.is_empty());
        for backup in &all {
            let found = inspect(&backup.path).unwrap();
            assert_eq!(found, expected, "round {round}: {}", backup.path.display());
        }
        // Next to them is at most what one cut-off copy left: its part and its journal. The
        // next backup removes them.
        let names = names_in(backups.dir());
        let mut stems: Vec<&str> = names
            .iter()
            .filter(|name| !all.iter().any(|backup| backup.path.ends_with(name.as_str())))
            .map(|name| {
                let stem = name.trim_end_matches("-journal").strip_suffix(".part");
                stem.unwrap_or_else(|| panic!("round {round}: {name} in {names:?}"))
            })
            .collect();
        stems.dedup();
        assert!(stems.len() <= 1, "round {round}: {names:?}");
        cut_parts += stems.len();
        // The database the helper had open is fine too.
        let store = Store::open(&live).unwrap();
        assert_eq!(store.setting("key 3000").unwrap().map(|value| value.len()), Some(1000));
    }
    // Some of the kills did cut a copy off.
    assert!(cut_parts > 0);
}
