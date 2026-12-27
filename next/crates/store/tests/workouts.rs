//! Workouts: a start and its commands, with summary columns that are always what the
//! commands amount to.

mod common;

use common::{
    TempDir, assert_summary, command, commands, done_and_finished, program, row, started, with,
};
use fittin_session::{Change, Record, Start, Status};
use fittin_store::Store;
use fittin_store::workouts::{Pushed, WorkoutRow};

fn record(id: &str, at: i64) -> Record {
    started(id, &program("p"), "r", 0, at)
}

fn count(path: &std::path::Path, sql: &str) -> i64 {
    let conn = rusqlite::Connection::open(path).unwrap();
    conn.query_row(sql, [], |r| r.get(0)).unwrap()
}

#[test]
fn the_position_of_a_command_is_its_place_in_the_record_from_0() {
    let dir = TempDir::new("positions");
    let path = dir.file("app.db");
    let mut store = Store::open(&path).unwrap();
    let start = record("w", 1_000);
    let sequence = commands(7, &start, 6);
    // Three with the workout, a repeat, then three more one by one.
    let mut given = with(&start, &sequence[..3]);
    given.commands.insert(1, sequence[0].clone());
    assert!(store.add_workout(&given).unwrap());
    for command in &sequence[3..] {
        assert_eq!(store.push_command("w", command).unwrap(), Pushed::Added);
    }
    let conn = rusqlite::Connection::open(&path).unwrap();
    let mut select =
        conn.prepare("SELECT position, id FROM workout_commands ORDER BY position").unwrap();
    let rows = select.query_map([], |r| Ok((r.get::<_, i64>(0)?, r.get::<_, String>(1)?)));
    let rows: Vec<(i64, String)> = rows.unwrap().map(Result::unwrap).collect();
    let expected: Vec<(i64, String)> =
        sequence.iter().enumerate().map(|(at, command)| (at as i64, command.id.clone())).collect();
    assert_eq!(rows, expected);
}

#[test]
fn a_workout_is_added_once_with_its_commands_and_reads_back_as_they_are_read() {
    let dir = TempDir::new("add-workout");
    let path = dir.file("app.db");
    let mut store = Store::open(&path).unwrap();
    let mut given = record("w", 1_000);
    let first = command("k0", 2_000, vec![Change::StartedAt { at: 1_500 }]);
    let again = command("k0", 2_500, vec![Change::Finish]);
    let finish = done_and_finished(&given, "k1", 3_000, 5);
    given.commands = vec![first.clone(), again, finish.clone()];
    // The same command twice is saved as a record reads it: once.
    let read = Record { commands: vec![first, finish], ..given.clone() };
    assert_eq!(with(&given, &given.commands), read);

    assert!(store.add_workout(&given).unwrap());
    assert_eq!(store.workout("w").unwrap().as_ref(), Some(&read));
    assert_summary(&store, &read);
    assert_eq!(read.workout().status(), Status::Finished);

    // The id is taken: nothing changes.
    let other = Record::new("w", Start { at: 9, ..Start::default() });
    assert!(!store.add_workout(&other).unwrap());
    assert_eq!(store.workout("w").unwrap().as_ref(), Some(&read));
    assert_summary(&store, &read);
    assert_eq!(store.workout("nope").unwrap(), None);
    drop(store);

    let store = Store::open(&path).unwrap();
    assert_eq!(store.workout("w").unwrap(), Some(read));
    assert_eq!(count(&path, "SELECT count(*) FROM workout_commands"), 2);
}

#[test]
fn a_command_is_saved_once_and_only_for_a_workout_that_is_there() {
    let dir = TempDir::new("push-command");
    let path = dir.file("app.db");
    let mut store = Store::open(&path).unwrap();
    let mut memory = record("w", 1_000);
    assert!(store.add_workout(&memory).unwrap());
    let note =
        |text: &str| vec![Change::Note { on: fittin_session::On::Workout, text: text.into() }];
    for (id, text) in [("k0", "a"), ("k1", "b"), ("k2", "c")] {
        let command = command(id, 2_000, note(text));
        assert_eq!(store.push_command("w", &command).unwrap(), Pushed::Added);
        assert!(memory.push(command));
    }
    // Known, whatever the repeat says.
    let repeat = command("k1", 9_000, vec![Change::Finish]);
    assert_eq!(store.push_command("w", &repeat).unwrap(), Pushed::Known);
    assert_eq!(store.workout("w").unwrap().as_ref(), Some(&memory));
    assert_summary(&store, &memory);
    assert_eq!(memory.workout().note, "c");

    let lost = command("k9", 2_000, note("x"));
    assert_eq!(store.push_command("nope", &lost).unwrap(), Pushed::NoSuchWorkout);
    assert_eq!(store.workout("nope").unwrap(), None);
    assert_eq!(count(&path, "SELECT count(*) FROM workout_commands WHERE id = 'k9'"), 0);
    assert_eq!(count(&path, "SELECT count(*) FROM workouts"), 1);
    drop(store);
    assert_eq!(Store::open(&path).unwrap().workout("w").unwrap(), Some(memory));
}

#[test]
fn the_summary_columns_are_what_the_record_replays_to_after_every_command() {
    let dir = TempDir::new("summary");
    let mut store = Store::open(dir.file("app.db")).unwrap();
    let mut seen = Vec::new();
    for seed in 1..=8 {
        let start = record(&format!("w{seed}"), 1_000 * seed as i64);
        let commands = commands(seed, &start, 50);
        assert!(store.add_workout(&start).unwrap());
        for (at, command) in commands.iter().enumerate() {
            assert_eq!(store.push_command(&start.id, command).unwrap(), Pushed::Added);
            let memory = with(&start, &commands[..=at]);
            assert_eq!(store.workout(&start.id).unwrap().as_ref(), Some(&memory));
            assert_summary(&store, &memory);
            let workout = memory.workout();
            seen.push((workout.status(), workout.started_at != start.start.at));
        }
        // Added with all its commands at once, it has the same summary.
        let all = Record { id: format!("all{seed}"), ..with(&start, &commands) };
        assert!(store.add_workout(&all).unwrap());
        assert_summary(&store, &all);
    }
    for status in [Status::Open, Status::Finished, Status::Discarded] {
        assert!(seen.iter().any(|(seen, _)| *seen == status), "{status:?}");
    }
    assert!(seen.iter().any(|(_, moved)| *moved), "a moved start");
}

fn line(id: &str, started_at_ms: i64, finished: Option<i64>, discarded: Option<i64>) -> WorkoutRow {
    WorkoutRow {
        id: id.into(),
        run: Some("r".into()),
        started_at_ms,
        finished_at_ms: finished,
        discarded_at_ms: discarded,
    }
}

fn ids(rows: Vec<WorkoutRow>) -> Vec<String> {
    rows.into_iter().map(|row| row.id).collect()
}

#[test]
fn the_lists_hold_open_finished_and_discarded_workouts_oldest_first() {
    let dir = TempDir::new("lists");
    let mut store = Store::open(dir.file("app.db")).unwrap();
    let finish = |id: &str| command(id, 5_000, vec![Change::Finish]);
    let discard = |id: &str| command(id, 6_000, vec![Change::Discard]);
    let workouts = [
        ("a", 3_000, vec![]),
        ("b", 1_000, vec![]),
        ("c", 2_000, vec![finish("k0")]),
        ("d", 500, vec![finish("k0"), discard("k1")]),
        ("e", 4_000, vec![discard("k0")]),
        ("f", 1_000, vec![]),
    ];
    for (id, at, commands) in workouts {
        let start = record(id, at);
        assert!(store.add_workout(&with(&start, &commands)).unwrap());
    }
    assert_eq!(
        store.open_workouts().unwrap(),
        [line("b", 1_000, None, None), line("f", 1_000, None, None), line("a", 3_000, None, None)]
    );
    assert_eq!(store.finished_workouts().unwrap(), [line("c", 2_000, Some(5_000), None)]);
    assert_eq!(
        store.discarded_workouts().unwrap(),
        [line("d", 500, Some(5_000), Some(6_000)), line("e", 4_000, None, Some(6_000))]
    );

    // A new start, a finish, a restore: the lists follow.
    let moved = command("k0", 7_000, vec![Change::StartedAt { at: 0 }]);
    assert_eq!(store.push_command("a", &moved).unwrap(), Pushed::Added);
    assert_eq!(store.push_command("f", &finish("k0")).unwrap(), Pushed::Added);
    let restore = command("k2", 8_000, vec![Change::Restore]);
    assert_eq!(store.push_command("d", &restore).unwrap(), Pushed::Added);
    assert_eq!(ids(store.open_workouts().unwrap()), ["a", "b"]);
    assert_eq!(ids(store.finished_workouts().unwrap()), ["d", "f", "c"]);
    assert_eq!(ids(store.discarded_workouts().unwrap()), ["e"]);
    assert_eq!(row(&store, "a").unwrap().1.started_at_ms, 0);
}

#[test]
fn purging_removes_only_workouts_discarded_before_the_time_with_all_their_commands() {
    let dir = TempDir::new("purge");
    let path = dir.file("app.db");
    let mut store = Store::open(&path).unwrap();
    let discard = |at: i64| command("k1", at, vec![Change::Discard]);
    let note =
        command("k0", 50, vec![Change::Note { on: fittin_session::On::Workout, text: "n".into() }]);
    let finish = command("k1", 60, vec![Change::Finish]);
    let restore = command("k2", 70, vec![Change::Restore]);
    let workouts = [
        ("w1", vec![note.clone(), discard(100)]),
        ("w2", vec![note.clone(), discard(200)]),
        ("w3", vec![note.clone(), discard(300)]),
        ("restored", vec![note.clone(), discard(50), restore]),
        ("open", vec![note.clone()]),
        ("finished", vec![note.clone(), finish]),
    ];
    let mut kept = Vec::new();
    for (id, commands) in workouts {
        let record = with(&record(id, 10), &commands);
        assert!(store.add_workout(&record).unwrap());
        kept.push(record);
    }
    let commands_of = |id: &str| {
        count(&path, &format!("SELECT count(*) FROM workout_commands WHERE workout_id = '{id}'"))
    };

    assert_eq!(store.purge_discarded(100).unwrap(), 0, "not before 100");
    assert_eq!(store.purge_discarded(200).unwrap(), 1);
    assert_eq!(store.workout("w1").unwrap(), None);
    assert_eq!(commands_of("w1"), 0);
    assert_eq!(ids(store.discarded_workouts().unwrap()), ["w2", "w3"]);
    assert_eq!(store.purge_discarded(200).unwrap(), 0);
    for record in &kept[1..] {
        assert_eq!(store.workout(&record.id).unwrap().as_ref(), Some(record));
        assert_summary(&store, record);
    }

    assert_eq!(store.purge_discarded(i64::MAX).unwrap(), 2);
    for id in ["w1", "w2", "w3"] {
        assert_eq!(store.workout(id).unwrap(), None, "{id}");
        assert_eq!(row(&store, id), None, "{id}");
        assert_eq!(commands_of(id), 0, "{id}");
        // As now: the row stays as a marker, so the id cannot be used again.
        let next = command("k9", 400, vec![Change::Restore]);
        assert_eq!(store.push_command(id, &next).unwrap(), Pushed::NoSuchWorkout, "{id}");
        assert!(!store.add_workout(&record(id, 10)).unwrap(), "{id}");
    }
    for record in &kept[3..] {
        assert_eq!(store.workout(&record.id).unwrap().as_ref(), Some(record));
        assert_summary(&store, record);
        assert_eq!(commands_of(&record.id), record.commands.len() as i64);
    }
    assert_eq!(count(&path, "SELECT count(*) FROM workouts WHERE deleted = 1"), 3);
    let marker = "SELECT count(*) FROM workouts WHERE deleted = 1 AND run_id IS NULL
                  AND start = '{\"at\":0}'";
    assert_eq!(count(&path, marker), 3);
}

/// What is kept in memory is what a store that has just been opened reads.
#[test]
fn a_workout_as_it_stands_is_never_an_old_one() {
    let dir = TempDir::new("workout-now");
    let path = dir.file("app.db");
    let mut store = Store::open(&path).unwrap();
    let now = |store: &Store, id: &str| store.workout_now(id).unwrap().map(|w| (*w).clone());
    let fresh = |id: &str| now(&Store::open(&path).unwrap(), id);

    assert_eq!(now(&store, "w"), None);
    let start = record("w", 1_000);
    store.add_workout(&start).unwrap();
    assert_eq!(now(&store, "w"), Some(start.workout()));
    // Read twice: the same copy, not read again.
    let (one, two) = (store.workout_now("w").unwrap(), store.workout_now("w").unwrap());
    assert!(std::sync::Arc::ptr_eq(&one.unwrap(), &two.unwrap()));

    let finish = done_and_finished(&start, "c", 2_000, 5);
    store.push_command("w", &finish).unwrap();
    assert_eq!(now(&store, "w").unwrap().status(), Status::Finished);
    assert_eq!(now(&store, "w"), fresh("w"));

    // Another store writes to the same file.
    let mut other = Store::open(&path).unwrap();
    other.push_command("w", &command("d", 3_000, vec![Change::Discard])).unwrap();
    assert_eq!(now(&store, "w").unwrap().status(), Status::Discarded);
    drop(other);

    assert_eq!(store.purge_discarded(4_000).unwrap(), 1);
    assert_eq!(now(&store, "w"), None);
}

#[test]
fn a_restore_forgets_what_was_read_before() {
    use fittin_store::backup::{Backups, Why};
    let dir = TempDir::new("known-restore");
    let mut store = Store::open(dir.file("app.db")).unwrap();
    let start = record("w", 1_000);
    store.add_workout(&start).unwrap();
    store.save_program(&program("p"), 1).unwrap();
    let backups = Backups::new(dir.file("backups"));
    let backup = backups.make(&store, 1_000, Why::Daily).unwrap();

    store.push_command("w", &done_and_finished(&start, "c", 2_000, 5)).unwrap();
    let mut second = program("p");
    second.description = fittin_plan::program::Text::plain("changed");
    store.save_program(&second, 2).unwrap();
    assert_eq!(store.workout_now("w").unwrap().unwrap().status(), Status::Finished);
    assert!(store.program("p", 2).unwrap().is_some());

    backups.restore(&mut store, &backup.path, 3_000).unwrap();
    assert_eq!(store.workout_now("w").unwrap().unwrap().status(), Status::Open);
    assert_eq!(store.program("p", 2).unwrap(), None);
    assert_eq!(store.program("p", 1).unwrap().as_deref(), Some(&program("p")));
}

#[test]
fn an_id_of_a_workout_stays_taken_when_the_workout_is_gone() {
    let mut store = Store::open_in_memory().unwrap();
    let start = record("w", 1_000);
    assert!(!store.has_workout_id("w").unwrap());
    store.add_workout(&start).unwrap();
    assert!(store.has_workout_id("w").unwrap() && !store.has_workout_id("v").unwrap());
    store.push_command("w", &command("c", 2_000, vec![Change::Discard])).unwrap();
    store.purge_discarded(3_000).unwrap();
    assert!(store.workout("w").unwrap().is_none());
    assert!(store.has_workout_id("w").unwrap());
}

#[test]
fn a_set_that_is_logged_does_not_read_the_whole_run_again() {
    let mut store = Store::open_in_memory().unwrap();
    let (old, open) = (record("old", 1_000), record("open", 5_000));
    store.add_workout(&with(&old, &[done_and_finished(&old, "c", 2_000, 5)])).unwrap();
    store.add_workout(&open).unwrap();
    let before = store.run_timeline("r").unwrap();
    let set = open.workout().entries[0].sets[0].id.clone();
    store.push_command("open", &command("s", 6_000, vec![Change::Clear { set }])).unwrap();
    assert!(std::sync::Arc::ptr_eq(&before, &store.run_timeline("r").unwrap()));
    // A workout that counts is read again.
    store.push_command("old", &command("d", 7_000, vec![Change::Discard])).unwrap();
    assert!(store.run_timeline("r").unwrap().events().is_empty());
}
