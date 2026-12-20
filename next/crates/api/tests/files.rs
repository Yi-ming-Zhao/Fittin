//! A database in a file: it outlives the core, its backups bring everything back, and a
//! database in memory has none.

mod common;

use common::*;
use fittin_api::Core;
use fittin_api::wire::{
    BackupCard, BackupWhy, Change, DoneSet, Failure, Request, Response, WeightUnit,
};

fn backups(core: &mut Core) -> Vec<BackupCard> {
    match core.answer(Request::Backups) {
        Response::Backups(cards) => cards,
        other => panic!("{other:?}"),
    }
}

fn whys(cards: &[BackupCard]) -> Vec<BackupWhy> {
    cards.iter().map(|card| card.why).collect()
}

fn open(dir: &TempDir) -> Core {
    Core::open(dir.file("fittin.db"), clock).unwrap()
}

#[test]
fn a_core_in_memory_has_no_backups() {
    let mut core = core();
    assert_eq!(backups(&mut core), []);
    let detail = refused(core.answer(Request::MakeBackup));
    assert!(detail.contains("not in a file"), "{detail}");
    refused(core.answer(Request::RestoreBackup { name: "anything.db".into() }));
    assert_eq!(backups(&mut core), []);
}

#[test]
fn a_backup_asked_for_is_listed_newest_first() {
    let dir = TempDir::new("asked");
    set_clock(START);
    let mut core = open(&dir);
    let daily = backups(&mut core);
    assert_eq!(whys(&daily), [BackupWhy::Daily]);
    assert_eq!(daily[0].at, START);
    assert!(daily[0].bytes > 0.0 && daily[0].schema > 0);
    wait(HOUR);
    let Response::Backups(after) = core.answer(Request::MakeBackup) else { panic!() };
    assert_eq!(whys(&after), [BackupWhy::Asked, BackupWhy::Daily]);
    assert_eq!(after[0].at, START + HOUR);
    assert_eq!(after[0].schema, daily[0].schema);
    assert!(
        after[0].name.ends_with("-asked.db") && after[0].name.starts_with("fittin-"),
        "{}",
        after[0].name
    );
    assert_eq!(backups(&mut core), after);
}

/// A run with one day trained and a second day half done.
fn half_a_workout(core: &mut Core) {
    start_with(core, "r", GZCLP, &[("squat", 100.0), ("bench", 90.0)]);
    train(core, "w0", 0);
    wait(DAY);
    start_workout(core, "w1", Some(1));
    let set = |id: &str, weight: f64, reps: u32| Change::Record {
        set: id.into(),
        done: DoneSet { weight: Some(kg(weight)), reps, rpe: Some(8.0) },
    };
    send(
        core,
        "w1",
        "c1",
        vec![set("e1s4", 77.5, 5), Change::NoteWorkout { text: "elbow".into() }],
    );
    send(core, "w1", "c2", vec![set("e1s5", 77.5, 4)]);
}

#[test]
fn everything_is_there_after_the_app_is_opened_again() {
    let dir = TempDir::new("reopen");
    set_clock(START);
    let mut core = open(&dir);
    core.answer(Request::SetLanguage { language: "zh".into() });
    half_a_workout(&mut core);
    let home = home(&mut core);
    let view = workout(&mut core, "w1");
    let history = history(&mut core, None, 10);
    let planned = day(&mut core, 1);
    assert_eq!(home.open.len(), 1);
    drop(core);

    let mut core = open(&dir);
    assert_eq!(common::home(&mut core), home);
    assert_eq!(workout(&mut core, "w1"), view);
    assert_eq!(common::history(&mut core, None, 10), history);
    assert_eq!(day(&mut core, 1), planned);
    // It goes on where it was.
    let done = DoneSet { weight: Some(kg(77.5)), reps: 5, rpe: None };
    let view = send(
        &mut core,
        "w1",
        "c3",
        vec![Change::Record { set: "e1s6".into(), done }, Change::Finish],
    );
    assert_eq!(view.note, "elbow");
    assert_eq!(run(&mut core).next_day, Some(2));
}

#[test]
fn a_restore_brings_back_the_run_and_the_workouts_and_can_be_taken_back() {
    let dir = TempDir::new("restore");
    set_clock(START);
    let mut core = open(&dir);
    half_a_workout(&mut core);
    wait(HOUR);
    let Response::Backups(made) = core.answer(Request::MakeBackup) else { panic!() };
    let asked = made[0].name.clone();
    let then = (home(&mut core), workout(&mut core, "w1"), history(&mut core, None, 10));

    // After the backup: the workout is finished, another run is started, pounds.
    wait(HOUR);
    send(&mut core, "w1", "c3", vec![Change::Finish]);
    start_run(&mut core, "r2", TSA, Some(100.0));
    core.answer(Request::SetUnit { unit: WeightUnit::Lbs });
    let now = (home(&mut core), workout(&mut core, "w1"), history(&mut core, None, 10));
    assert_ne!(now, then);

    wait(HOUR);
    let Response::Home(restored) = core.answer(Request::RestoreBackup { name: asked }) else {
        panic!()
    };
    assert_eq!(restored, then.0);
    assert_eq!((home(&mut core), workout(&mut core, "w1"), history(&mut core, None, 10)), then);
    let listed = backups(&mut core);
    assert_eq!(whys(&listed), [BackupWhy::BeforeRestore, BackupWhy::Asked, BackupWhy::Daily]);
    // And back again: the data from before the restore. In the same millisecond the copy
    // made before this restore would have the name of the one put back, so it fails, and
    // nothing is lost.
    let undo = listed[0].name.clone();
    match core.answer(Request::RestoreBackup { name: undo.clone() }) {
        Response::Failed(Failure::Storage { detail }) => assert!(!detail.is_empty()),
        other => panic!("{other:?}"),
    }
    assert_eq!((home(&mut core), workout(&mut core, "w1"), history(&mut core, None, 10)), then);
    assert_eq!(backups(&mut core), listed);
    wait(1.0);
    assert!(matches!(core.answer(Request::RestoreBackup { name: undo }), Response::Home(_)));
    assert_eq!((home(&mut core), workout(&mut core, "w1"), history(&mut core, None, 10)), now);
    let whys_now = whys(&backups(&mut core));
    assert_eq!(whys_now[..2], [BackupWhy::BeforeRestore, BackupWhy::BeforeRestore]);
    // A restored database is the one in the file.
    drop(core);
    let mut core = open(&dir);
    assert_eq!(home(&mut core), now.0);
}

#[test]
fn a_restore_that_fails_leaves_the_data_as_it_was() {
    let dir = TempDir::new("restore-fails");
    set_clock(START);
    let mut core = open(&dir);
    half_a_workout(&mut core);
    let before = (home(&mut core), workout(&mut core, "w1"));
    let listed = backups(&mut core);

    let detail = refused(core.answer(Request::RestoreBackup { name: "fittin-nothing.db".into() }));
    assert!(detail.contains("fittin-nothing.db"), "{detail}");
    refused(core.answer(Request::RestoreBackup { name: String::new() }));
    // A file with the name of a backup that is not a database.
    let damaged = "fittin-0000000000000001-v3-asked.db";
    std::fs::write(dir.file("backups").join(damaged), b"not a database at all").unwrap();
    match core.answer(Request::RestoreBackup { name: damaged.into() }) {
        Response::Failed(Failure::Storage { detail }) => assert!(!detail.is_empty()),
        other => panic!("{other:?}"),
    }
    assert_eq!((home(&mut core), workout(&mut core, "w1")), before);
    // Still usable: a set is saved, and nothing was copied for a restore that did not
    // happen.
    let done = DoneSet { weight: Some(kg(77.5)), reps: 5, rpe: None };
    let view = send(&mut core, "w1", "c3", vec![Change::Record { set: "e1s6".into(), done }]);
    assert_eq!(view.entries[0].sets[5].done, Some(done));
    let names =
        |cards: &[BackupCard]| cards.iter().map(|card| card.name.clone()).collect::<Vec<_>>();
    let mut expected = names(&listed);
    expected.push(damaged.to_string());
    assert_eq!(names(&backups(&mut core)), expected);
    drop(core);
    assert_eq!(open(&dir).answer(Request::Workout { id: "w1".into() }), Response::Workout(view));
}
