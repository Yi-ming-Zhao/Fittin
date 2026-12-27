//! Runs: one active at most, the lifter's changes, and the events a run is calculated from.

mod common;

use common::{TempDir, command, done_and_finished, kg, program, started};
use fittin_engine::run::{Change as RunChange, Checkpoint, Event, TrackAt, WeekRef};
use fittin_session::{Change, Record, Start};
use fittin_store::Store;
use fittin_store::runs::Run;

fn store(dir: &TempDir) -> Store {
    let mut store = Store::open(dir.file("app.db")).unwrap();
    assert_eq!(store.save_program(&program("p"), 1).unwrap(), 1);
    store
}

fn new_run(id: &str) -> Run {
    Run {
        id: id.into(),
        program_id: "p".into(),
        program_version: 1,
        checkpoint: Checkpoint::default(),
        started_at_ms: 10,
        ended_at_ms: None,
        active: false,
    }
}

fn working(weight: f64) -> RunChange {
    RunChange::SetWorking { track: "squat".into(), weight: kg(weight) }
}

#[test]
fn a_run_needs_a_saved_program_version_and_is_added_once() {
    let dir = TempDir::new("add-run");
    let mut store = store(&dir);
    let checkpoint = Checkpoint {
        week: WeekRef { round: 1, block: 0, week: 0 },
        done_days: [1].into_iter().collect(),
        maxes: [("squat".to_string(), kg(180.0))].into_iter().collect(),
        tracks: [("squat".to_string(), TrackAt { weight: Some(kg(120.0)), stage: None })]
            .into_iter()
            .collect(),
        finished: false,
    };
    // `active` and `ended_at_ms` are not used: a new run is neither.
    let run = Run { checkpoint, active: true, ended_at_ms: Some(20), ..new_run("r") };
    for (program_id, program_version) in [("p", 2), ("q", 1)] {
        let wrong = Run { program_id: program_id.into(), program_version, ..run.clone() };
        assert!(!store.add_run(&wrong).unwrap(), "{program_id} {program_version}");
        assert_eq!(store.run("r").unwrap(), None);
    }
    assert!(store.add_run(&run).unwrap());
    let saved = Run { active: false, ended_at_ms: None, ..run.clone() };
    assert_eq!(store.run("r").unwrap().as_ref(), Some(&saved));
    assert_eq!(store.active_run_id().unwrap(), None);

    // The id is taken: nothing changes.
    let other = Run { checkpoint: Checkpoint::default(), started_at_ms: 99, ..run.clone() };
    assert!(!store.add_run(&other).unwrap());
    assert_eq!(store.run("r").unwrap().as_ref(), Some(&saved));
    assert_eq!(store.run("nope").unwrap(), None);
    drop(store);
    assert_eq!(Store::open(dir.file("app.db")).unwrap().run("r").unwrap(), Some(saved));
}

#[test]
fn at_most_one_run_is_active_and_an_ended_one_never_is() {
    let dir = TempDir::new("active-run");
    let mut store = store(&dir);
    for id in ["a", "b", "c"] {
        assert!(store.add_run(&new_run(id)).unwrap());
    }
    let active = |store: &Store| -> Vec<String> {
        let runs = ["a", "b", "c"].map(|id| store.run(id).unwrap().unwrap());
        runs.into_iter().filter(|run| run.active).map(|run| run.id).collect()
    };
    store.set_active_run(Some("a")).unwrap();
    assert_eq!(store.active_run_id().unwrap().as_deref(), Some("a"));
    assert_eq!(active(&store), ["a"]);
    // Moving it.
    store.set_active_run(Some("b")).unwrap();
    assert_eq!(store.active_run_id().unwrap().as_deref(), Some("b"));
    assert_eq!(active(&store), ["b"]);
    store.set_active_run(Some("b")).unwrap();
    assert_eq!(active(&store), ["b"]);
    store.set_active_run(None).unwrap();
    assert_eq!(store.active_run_id().unwrap(), None);
    assert_eq!(active(&store), Vec::<String>::new());
    // No such run: none is active.
    store.set_active_run(Some("c")).unwrap();
    store.set_active_run(Some("nope")).unwrap();
    assert_eq!(store.active_run_id().unwrap(), None);

    // Ending the active run: none is active. Ending another leaves the active one.
    store.set_active_run(Some("a")).unwrap();
    assert!(store.end_run("a", 50).unwrap());
    assert_eq!(store.active_run_id().unwrap(), None);
    store.set_active_run(Some("b")).unwrap();
    assert!(store.end_run("c", 60).unwrap());
    assert_eq!(store.active_run_id().unwrap().as_deref(), Some("b"));
    // An ended run does not become active, and none is then.
    store.set_active_run(Some("a")).unwrap();
    assert_eq!(store.active_run_id().unwrap(), None);
    assert_eq!(active(&store), Vec::<String>::new());
}

#[test]
fn a_run_is_ended_once() {
    let dir = TempDir::new("end-run");
    let mut store = store(&dir);
    assert!(store.add_run(&new_run("r")).unwrap());
    assert!(!store.end_run("nope", 5).unwrap());
    assert!(store.end_run("r", 50).unwrap());
    assert!(!store.end_run("r", 70).unwrap());
    let ended = store.run("r").unwrap().unwrap();
    assert_eq!((ended.ended_at_ms, ended.active), (Some(50), false));
    assert_eq!(ended, Run { ended_at_ms: Some(50), ..new_run("r") });
}

#[test]
fn a_change_with_an_id_that_is_saved_already_is_not_saved_again() {
    let dir = TempDir::new("run-changes");
    let mut store = store(&dir);
    assert!(store.add_run(&new_run("r")).unwrap());
    assert!(store.add_run(&new_run("q")).unwrap());
    assert!(store.push_run_change("r", "c", 5, &working(120.0)).unwrap());
    assert!(!store.push_run_change("r", "c", 5, &working(120.0)).unwrap());
    // The first one stays, whatever the second says.
    assert!(!store.push_run_change("r", "c", 1, &working(90.0)).unwrap());
    assert_eq!(store.run_events("r").unwrap(), [Event::Change(working(120.0))]);
    // The ids are the run's own.
    assert!(store.push_run_change("q", "c", 7, &working(80.0)).unwrap());
    assert_eq!(store.run_events("q").unwrap(), [Event::Change(working(80.0))]);
    assert!(!store.push_run_change("nope", "d", 5, &working(120.0)).unwrap());
    assert_eq!(store.run_events("nope").unwrap(), []);
    drop(store);
    let store = Store::open(dir.file("app.db")).unwrap();
    assert_eq!(store.run_events("r").unwrap(), [Event::Change(working(120.0))]);
}

fn workout(record: &Record) -> Event {
    Event::Workout(record.workout().done().unwrap())
}

fn change(weight: f64) -> Event {
    Event::Change(working(weight))
}

/// Saves `command` in the store and in `record`.
fn push(store: &mut Store, record: &mut Record, id: &str, changes: Vec<Change>) {
    let command = command(id, 90_000, changes);
    assert_eq!(
        store.push_command(&record.id, &command).unwrap(),
        fittin_store::workouts::Pushed::Added
    );
    assert!(record.push(command));
}

#[test]
fn the_events_of_a_run_are_its_finished_workouts_and_its_changes_by_time_then_id() {
    let dir = TempDir::new("run-events");
    let mut store = store(&dir);
    let program = program("p");
    for id in ["r", "q", "empty"] {
        assert!(store.add_run(&new_run(id)).unwrap());
    }
    assert_eq!(store.run_events("empty").unwrap(), []);

    let finished = |id: &str, run: &str, day: u32, at: i64| {
        let mut record = started(id, &program, run, day, at);
        let done = done_and_finished(&record, &format!("{id}-done"), at + 500, 5);
        assert!(record.push(done));
        record
    };
    let mut w1 = finished("w1", "r", 0, 1_000);
    let mut w2 = finished("w2", "r", 1, 3_000);
    assert!(w2.push(command("w2-discard", 3_900, vec![Change::Discard])));
    let mut w3 = started("w3", &program, "r", 1, 2_000);
    let w4 = finished("w4", "q", 0, 2_500);
    // Started freely, with the sets of a day of the program: not in any run.
    let free = Start { source: None, ..w1.start.clone() };
    let mut w5 = Record::new("w5", free);
    assert!(w5.push(done_and_finished(&w5, "w5-done", 2_300, 5)));
    let mut w6 = finished("w6", "r", 1, 4_000);
    for record in [&w1, &w2, &w3, &w4, &w5, &w6] {
        assert!(store.add_workout(record).unwrap());
    }
    // The time decides, then the id, whatever the kind of event.
    for (id, at, weight) in [("c1", 500, 101.0), ("c0", 1_000, 102.0), ("c2", 4_000, 103.0)] {
        assert!(store.push_run_change("r", id, at, &working(weight)).unwrap());
    }
    assert!(store.push_run_change("r", "z", 4_000, &working(104.0)).unwrap());
    assert!(store.push_run_change("q", "c", 0, &working(90.0)).unwrap());

    let events = |store: &Store| store.run_events("r").unwrap();
    assert_eq!(
        events(&store),
        [change(101.0), change(102.0), workout(&w1), change(103.0), workout(&w6), change(104.0)]
    );
    assert_eq!(store.run_events("q").unwrap(), [change(90.0), workout(&w4)]);

    // An edit of an old workout changes what the run is calculated from.
    push(&mut store, &mut w1, "w1-clear", vec![Change::Clear { set: "e1s1".into() }]);
    let cleared = workout(&w1);
    let Event::Workout(done) = &cleared else { unreachable!() };
    assert_eq!(done.slots[0].sets[0].done, None);
    assert_eq!(
        events(&store),
        [change(101.0), change(102.0), cleared.clone(), change(103.0), workout(&w6), change(104.0)]
    );
    // Moved to a later start, it stands there.
    push(&mut store, &mut w1, "w1-later", vec![Change::StartedAt { at: 4_500 }]);
    assert_eq!(
        events(&store),
        [change(101.0), change(102.0), change(103.0), workout(&w6), change(104.0), workout(&w1)]
    );
    // Reopened, it is not there; finished again, it is.
    push(&mut store, &mut w6, "w6-reopen", vec![Change::Reopen]);
    assert_eq!(
        events(&store),
        [change(101.0), change(102.0), change(103.0), change(104.0), workout(&w1)]
    );
    push(&mut store, &mut w6, "w6-undo", vec![Change::Undo { command: "w6-reopen".into() }]);
    // Restored, the discarded one is; the open one when it is finished.
    push(&mut store, &mut w2, "w2-restore", vec![Change::Restore]);
    let done = done_and_finished(&w3, "w3-done", 2_800, 5);
    assert_eq!(store.push_command("w3", &done).unwrap(), fittin_store::workouts::Pushed::Added);
    assert!(w3.push(done));
    assert_eq!(
        events(&store),
        [
            change(101.0),
            change(102.0),
            workout(&w3),
            workout(&w2),
            change(103.0),
            workout(&w6),
            change(104.0),
            workout(&w1),
        ]
    );
    // Discarded, it is gone again.
    let restored = workout(&w2);
    push(&mut store, &mut w2, "w2-discard-again", vec![Change::Discard]);
    assert_eq!(w2.workout().done(), None);
    assert!(!events(&store).contains(&restored));
    assert_eq!(store.run_events("q").unwrap(), [change(90.0), workout(&w4)]);
    drop(store);

    let store = Store::open(dir.file("app.db")).unwrap();
    assert_eq!(
        events(&store),
        [
            change(101.0),
            change(102.0),
            workout(&w3),
            change(103.0),
            workout(&w6),
            change(104.0),
            workout(&w1),
        ]
    );
}

#[test]
fn the_events_replay_to_the_state_of_the_run() {
    let dir = TempDir::new("run-replay");
    let mut store = store(&dir);
    let program = program("p");
    assert!(store.add_run(&new_run("r")).unwrap());
    let mut first = started("w1", &program, "r", 0, 1_000);
    assert!(first.push(done_and_finished(&first, "k", 1_500, 5)));
    assert!(store.add_workout(&first).unwrap());
    assert!(store.push_run_change("r", "c", 2_000, &working(150.0)).unwrap());
    let mut second = started("w2", &program, "r", 0, 3_000);
    assert!(second.push(done_and_finished(&second, "k", 3_500, 5)));
    assert!(store.add_workout(&second).unwrap());

    let run = store.run("r").unwrap().unwrap();
    let saved = store.program(&run.program_id, run.program_version).unwrap().unwrap();
    let events = store.run_events("r").unwrap();
    let state = fittin_engine::run::replay(&saved, &run.checkpoint, &events).state;
    // 100 kg, +5 for the first workout, set to 150, +5 for the second.
    let weight = state.tracks["squat"].weight.map(|weight| weight.value());
    assert_eq!(weight, Some(155.0));
}

#[test]
fn a_run_that_was_ended_goes_on_where_it_was() {
    let dir = TempDir::new("resume-run");
    let mut store = store(&dir);
    store.save_program(&program("q"), 1).unwrap();
    for (id, program_id, at) in [("a", "p", 10), ("b", "p", 30), ("c", "p", 30), ("d", "q", 40)] {
        let run = Run { program_id: program_id.into(), started_at_ms: at, ..new_run(id) };
        assert!(store.add_run(&run).unwrap());
    }
    // The one started last comes first.
    assert_eq!(store.runs_of("p").unwrap(), ["c", "b", "a"]);
    assert_eq!(store.runs_of("nothing").unwrap(), Vec::<String>::new());

    assert!(!store.resume_run("a").unwrap(), "it was not ended");
    store.push_run_change("a", "c1", 15, &working(100.0)).unwrap();
    store.end_run("a", 20).unwrap();
    assert!(store.resume_run("a").unwrap());
    assert!(!store.resume_run("nothing").unwrap());
    let run = store.run("a").unwrap().unwrap();
    assert_eq!((run.ended_at_ms, run.active), (None, false));
    assert_eq!(store.run_timeline("a").unwrap().events().len(), 1);
    store.set_active_run(Some("a")).unwrap();
    assert_eq!(store.active_run_id().unwrap().as_deref(), Some("a"));
}
