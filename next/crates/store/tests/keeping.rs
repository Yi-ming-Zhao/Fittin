//! A correction of an old workout, saved with the changes of its run that keep what the
//! lifter chose to keep: all of it or nothing. And the events of a run with their ids.

mod common;

use common::{TempDir, command, done_and_finished, kg, program, started};
use fittin_engine::run::{Change as RunChange, Checkpoint, Event, Timed};
use fittin_session::{Change, Record};
use fittin_store::Store;
use fittin_store::runs::Run;
use fittin_store::workouts::Pushed;

fn working(weight: f64) -> RunChange {
    RunChange::SetWorking { track: "squat".into(), weight: kg(weight) }
}

fn keep(id: &str, at: i64, weight: f64) -> (String, i64, RunChange) {
    (id.to_string(), at, working(weight))
}

/// A store with run `r` and workout `w1` of it, finished.
fn store(dir: &TempDir) -> (Store, Record) {
    let mut store = Store::open(dir.file("app.db")).unwrap();
    let program = program("p");
    assert_eq!(store.save_program(&program, 1).unwrap(), 1);
    let run = Run {
        id: "r".into(),
        program_id: "p".into(),
        program_version: 1,
        checkpoint: Checkpoint::default(),
        started_at_ms: 10,
        ended_at_ms: None,
        active: false,
    };
    assert!(store.add_run(&run).unwrap());
    let mut record = started("w1", &program, "r", 0, 1_000);
    assert!(record.push(done_and_finished(&record, "w1-done", 1_500, 5)));
    assert!(store.add_workout(&record).unwrap());
    (store, record)
}

/// The changes of run `r`: id, time and change.
fn changes(store: &Store, run: &str) -> Vec<(String, i64, RunChange)> {
    let timeline = store.run_timeline(run).unwrap();
    let changes = timeline.events().iter().filter_map(|timed| match &timed.event {
        Event::Change(change) => Some((timed.id.clone(), timed.at, change.clone())),
        Event::Workout(_) => None,
    });
    changes.collect()
}

fn saved(store: &Store, id: &str) -> Record {
    store.workout(id).unwrap().unwrap()
}

#[test]
fn the_command_and_the_changes_that_keep_are_saved_together() {
    let dir = TempDir::new("keeping");
    let (mut store, mut record) = store(&dir);
    let clear = command("k1", 5_000, vec![Change::Clear { set: "e1s1".into() }]);
    let kept = [keep("k1-keep-0", 6_000, 120.0), keep("k1-keep-1", 6_000, 125.0)];
    assert_eq!(store.push_command_keeping("w1", &clear, "r", &kept).unwrap(), Pushed::Added);
    assert!(record.push(clear.clone()));
    assert_eq!(saved(&store, "w1"), record);
    assert_eq!(changes(&store, "r"), kept);
    // What the run is calculated from has the corrected workout in it.
    let done = record.workout().done().unwrap();
    assert_eq!(store.run_events("r").unwrap()[0], Event::Workout(done));

    // The same command again adds nothing, not even changes that are new.
    let more = [keep("k1-keep-2", 7_000, 130.0)];
    assert_eq!(store.push_command_keeping("w1", &clear, "r", &more).unwrap(), Pushed::Known);
    assert_eq!(saved(&store, "w1"), record);
    assert_eq!(changes(&store, "r"), kept);

    // A change whose id is saved already stays as it was; the others are added.
    let again = command("k2", 8_000, vec![Change::Undo { command: "k1".into() }]);
    let mixed = [keep("k1-keep-0", 9_000, 90.0), keep("k2-keep-0", 9_000, 95.0)];
    assert_eq!(store.push_command_keeping("w1", &again, "r", &mixed).unwrap(), Pushed::Added);
    assert!(record.push(again));
    assert_eq!(saved(&store, "w1"), record);
    let mut expected = kept.to_vec();
    expected.push(keep("k2-keep-0", 9_000, 95.0));
    assert_eq!(changes(&store, "r"), expected);

    // Without changes it is a plain command.
    let note = command("k3", 9_500, vec![Change::Clear { set: "e1s2".into() }]);
    assert_eq!(store.push_command_keeping("w1", &note, "r", &[]).unwrap(), Pushed::Added);
    assert!(record.push(note));
    drop(store);
    let store = Store::open(dir.file("app.db")).unwrap();
    assert_eq!(saved(&store, "w1"), record);
    assert_eq!(changes(&store, "r"), expected);
}

#[test]
fn nothing_is_saved_for_a_workout_that_is_not_there() {
    let dir = TempDir::new("keeping-no-workout");
    let (mut store, _) = store(&dir);
    let clear = command("k1", 5_000, vec![Change::Clear { set: "e1s1".into() }]);
    let kept = [keep("k1-keep-0", 6_000, 120.0)];
    let pushed = store.push_command_keeping("nope", &clear, "r", &kept).unwrap();
    assert_eq!(pushed, Pushed::NoSuchWorkout);
    assert_eq!(changes(&store, "r"), []);
    assert_eq!(store.workout("nope").unwrap(), None);
}

#[test]
fn for_a_run_that_is_not_there_the_command_is_saved_and_the_changes_are_not() {
    let dir = TempDir::new("keeping-no-run");
    let (mut store, mut record) = store(&dir);
    let clear = command("k1", 5_000, vec![Change::Clear { set: "e1s1".into() }]);
    let kept = [keep("k1-keep-0", 6_000, 120.0)];
    assert_eq!(store.push_command_keeping("w1", &clear, "gone", &kept).unwrap(), Pushed::Added);
    assert!(record.push(clear));
    assert_eq!(saved(&store, "w1"), record);
    assert_eq!(changes(&store, "gone"), []);
    assert_eq!(changes(&store, "r"), []);
}

#[test]
fn a_change_that_cannot_be_saved_takes_the_command_and_the_other_changes_with_it() {
    let dir = TempDir::new("keeping-fails");
    let (mut store, record) = store(&dir);
    // The second change cannot be saved: the database refuses it.
    let other = rusqlite::Connection::open(dir.file("app.db")).unwrap();
    other
        .execute_batch(
            "CREATE TRIGGER refuse BEFORE INSERT ON run_changes WHEN NEW.id = 'k1-keep-1'
             BEGIN SELECT RAISE(ABORT, 'refused'); END;",
        )
        .unwrap();
    let clear = command("k1", 5_000, vec![Change::Clear { set: "e1s1".into() }]);
    let kept = [keep("k1-keep-0", 6_000, 120.0), keep("k1-keep-1", 6_000, 125.0)];
    // What is kept in memory is not touched by it either, read before or not.
    let now = |store: &Store| (*store.workout_now("w1").unwrap().unwrap()).clone();
    assert_eq!(now(&store), record.workout());
    let error = store.push_command_keeping("w1", &clear, "r", &kept).unwrap_err();
    assert_eq!(now(&store), record.workout());
    assert!(error.to_string().contains("refused"), "{error}");
    assert_eq!(saved(&store, "w1"), record);
    assert_eq!(changes(&store, "r"), []);
    let rows = store.finished_workouts().unwrap();
    assert_eq!(rows.iter().map(|row| row.id.as_str()).collect::<Vec<_>>(), ["w1"]);

    // Once the database takes it, the same command is saved whole.
    other.execute_batch("DROP TRIGGER refuse;").unwrap();
    assert_eq!(store.push_command_keeping("w1", &clear, "r", &kept).unwrap(), Pushed::Added);
    assert_eq!(saved(&store, "w1").commands.len(), record.commands.len() + 1);
    assert_eq!(now(&store), saved(&store, "w1").workout());
    assert_ne!(now(&store), record.workout());
    assert_eq!(changes(&store, "r"), kept);
}

#[test]
fn the_timeline_has_the_id_and_time_of_every_event_in_the_order_they_count() {
    let dir = TempDir::new("timeline");
    let (mut store, w1) = store(&dir);
    let program = program("p");
    let mut w0 = started("a", &program, "r", 1, 1_000);
    assert!(w0.push(done_and_finished(&w0, "a-done", 1_200, 5)));
    assert!(store.add_workout(&w0).unwrap());
    // A change with the id of a workout, at the same time: the workout goes first.
    for (id, at, weight) in [("w1", 1_000, 101.0), ("b", 1_000, 102.0), ("z", 999, 103.0)] {
        assert!(store.push_run_change("r", id, at, &working(weight)).unwrap());
    }
    let workout = |record: &Record| Event::Workout(record.workout().done().unwrap());
    let timed = |id: &str, at: i64, event: Event| Timed { at, id: id.into(), event };
    assert_eq!(
        store.run_timeline("r").unwrap().events(),
        [
            timed("z", 999, Event::Change(working(103.0))),
            timed("a", 1_000, workout(&w0)),
            timed("b", 1_000, Event::Change(working(102.0))),
            timed("w1", 1_000, workout(&w1)),
            timed("w1", 1_000, Event::Change(working(101.0))),
        ]
    );
    assert_eq!(store.run_timeline("nope").unwrap().events(), []);
}

/// The timeline is kept in memory between requests. After every kind of write it is the one
/// that a store that has just been opened reads.
#[test]
fn the_timeline_that_is_kept_follows_every_write() {
    let dir = TempDir::new("kept-timeline");
    let (mut store, record) = store(&dir);
    let mut seen = Vec::new();
    let mut follows = |store: &Store, what: &str, changed: bool| {
        let fresh = Store::open(dir.file("app.db")).unwrap().run_timeline("r").unwrap();
        let kept = store.run_timeline("r").unwrap();
        assert_eq!(kept, fresh, "{what}");
        assert_eq!(seen.last() != Some(&fresh), changed, "{what}");
        seen.push(fresh);
    };
    follows(&store, "at first", true);

    let push = |store: &mut Store, workout: &str, id: &str, at: i64, changes: Vec<Change>| {
        let pushed = store.push_command(workout, &command(id, at, changes)).unwrap();
        assert_eq!(pushed, Pushed::Added, "{id}");
    };
    // What is not finished counts for nothing.
    let next = started("w2", &program("p"), "r", 0, 2_000);
    assert!(store.add_workout(&next).unwrap());
    follows(&store, "started", false);
    let done = done_and_finished(&next, "w2-done", 2_500, 5);
    let (finish, sets) = done.changes.split_last().unwrap();
    assert_eq!(finish, &Change::Finish);
    push(&mut store, "w2", "sets", 2_400, sets.to_vec());
    follows(&store, "a set", false);
    push(&mut store, "w2", "finish", 2_500, vec![Change::Finish]);
    follows(&store, "finished", true);

    push(&mut store, "w1", "clear", 3_000, vec![Change::Clear { set: "e1s1".into() }]);
    follows(&store, "corrected", true);
    push(&mut store, "w1", "reopen", 3_100, vec![Change::Reopen]);
    follows(&store, "opened again", true);
    push(&mut store, "w1", "again", 3_200, vec![Change::Finish]);
    follows(&store, "finished again", true);
    push(&mut store, "w1", "away", 3_300, vec![Change::Discard]);
    follows(&store, "put away", true);
    push(&mut store, "w1", "back", 3_400, vec![Change::Restore]);
    follows(&store, "taken back", true);

    assert!(store.push_run_change("r", "c1", 4_000, &working(100.0)).unwrap());
    follows(&store, "a change", true);
    // Kept with a command of a workout that is open.
    let open = started("w3", &program("p"), "r", 0, 5_000);
    assert!(store.add_workout(&open).unwrap());
    let note = command("note", 5_100, vec![Change::Clear { set: "e1s1".into() }]);
    store.push_command_keeping("w3", &note, "r", &[keep("k", 5_100, 90.0)]).unwrap();
    follows(&store, "a change with a command", true);
    // One that comes finished, as from a table.
    let whole = Record { id: "w4".into(), ..record };
    assert!(store.add_workout(&whole).unwrap());
    follows(&store, "added", true);
}
