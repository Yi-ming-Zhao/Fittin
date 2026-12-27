//! A workout: started once, changed by commands, undone, and refused when a request is
//! wrong.

mod common;

use common::*;
use fittin_api::Core;
use fittin_api::wire::{
    CardLine, Change, DoneSet, ExerciseName, IgnoredChange, IgnoredWhy, Request, Response, Role,
    Status, Target, WorkoutView,
};

fn done(weight: f64, reps: u32) -> DoneSet {
    DoneSet { weight: Some(kg(weight)), reps, rpe: None }
}

fn name(id: &str, name: &str) -> ExerciseName {
    ExerciseName { id: id.into(), name: name.into() }
}

fn ignored(change: u32, why: IgnoredWhy) -> IgnoredChange {
    IgnoredChange { change, why }
}

/// A core with a GZCLP run and workout `w` started from its first day.
fn squat_day() -> (Core, WorkoutView) {
    let mut core = core();
    start_with(&mut core, "r", GZCLP, &[("squat", 100.0)]);
    let view = start_workout(&mut core, "w", Some(0));
    (core, view)
}

fn ids(view: &WorkoutView) -> Vec<(&str, Vec<&str>)> {
    view.entries
        .iter()
        .map(|entry| (entry.id.as_str(), entry.sets.iter().map(|set| set.id.as_str()).collect()))
        .collect()
}

#[test]
fn a_workout_is_started_once_with_the_sets_of_its_day() {
    let (mut core, view) = squat_day();
    assert_eq!(
        (view.id.as_str(), view.status, view.title.as_str()),
        ("w", Status::Open, "Squat Focus")
    );
    assert_eq!((view.started_at, view.finished_at, view.discarded_at), (START, None, None));
    assert_eq!(
        (view.note.as_str(), view.undo.as_ref(), view.ignored.len(), view.effects.len()),
        ("", None, 0, 0)
    );
    let e1: Vec<&str> = vec!["e1s1", "e1s2", "e1s3", "e1s4", "e1s5", "e1s6"];
    assert_eq!(ids(&view)[0], ("e1", e1));
    assert_eq!(view.entries.len(), 4);
    let squat = &view.entries[0];
    assert_eq!(
        (squat.exercise.clone(), squat.planned, squat.skipped),
        (name("squat", "Squat"), true, false)
    );
    // The sets aim at what was suggested: 85 kg for 5, made of 32.5 kg a side.
    let work = &squat.sets[3];
    assert_eq!((work.role, work.aim_weight, work.aim_reps), (Role::Work, Some(kg(85.0)), Some(5)));
    let plates = work.plates.as_ref().unwrap();
    assert_eq!(plates.bar, kg(20.0));
    // "As many as possible" is for the lifter to say.
    assert_eq!(squat.sets[5].aim_reps, None);
    // A row the lifter chooses the weight of.
    assert_eq!(
        (view.entries[1].sets[3].aim_weight, view.entries[1].sets[3].plates.as_ref()),
        (None, None)
    );

    // Asked again, later: the same workout, and no second one.
    wait(HOUR);
    assert_eq!(start_workout(&mut core, "w", Some(1)), view);
    assert_eq!(start_workout(&mut core, "w", None), view);
    let open = home(&mut core).open;
    assert_eq!(open.iter().map(|card| card.id.as_str()).collect::<Vec<_>>(), ["w"]);
    assert_eq!(workout(&mut core, "w"), view);
}

#[test]
fn a_workout_of_the_lifters_own_moves_no_program() {
    let mut core = core();
    // Without any run.
    let free = start_workout(&mut core, "free", None);
    assert_eq!((free.title.as_str(), free.entries.len(), free.status), ("", 0, Status::Open));
    let curl = name("curl", "Curl");
    let changes = vec![
        Change::AddEntry { entry: "x".into(), after: None, exercise: curl.clone() },
        Change::AddSet {
            entry: "x".into(),
            set: "x1".into(),
            after: None,
            role: Role::Work,
            weight: Some(kg(20.0)),
            reps: Some(10),
        },
        Change::AddSet {
            entry: "x".into(),
            set: "x2".into(),
            after: Some("x1".into()),
            role: Role::Work,
            weight: None,
            reps: None,
        },
        Change::Record { set: "x1".into(), done: done(20.0, 10) },
        Change::Finish,
    ];
    let finished = send(&mut core, "free", "c1", changes);
    assert_eq!(
        (finished.status, finished.finished_at, finished.ignored.len()),
        (Status::Finished, Some(START), 0)
    );
    let entry = &finished.entries[0];
    assert_eq!(
        (entry.exercise.clone(), entry.planned, entry.swapped_from.as_ref()),
        (curl.clone(), false, None)
    );
    assert_eq!(ids(&finished), [("x", vec!["x1", "x2"])]);
    assert_eq!(entry.sets[0].planned, None);
    assert_eq!(entry.sets[0].done, Some(done(20.0, 10)));
    assert_eq!(finished.effects, []);
    let cards = history(&mut core, None, 10);
    assert_eq!(cards.len(), 1);
    assert_eq!(cards[0].title, "");
    assert_eq!(
        cards[0].lines,
        [CardLine {
            name: "Curl".into(),
            tier: None,
            sets_done: 1,
            sets: 2,
            best: Some(done(20.0, 10)),
            e1rm: Some(kg(26.667))
        }]
    );

    // With a run: an own workout leaves its place where it is.
    start_run(&mut core, "r", GZCLP, Some(100.0));
    let before = run(&mut core);
    start_workout(&mut core, "own", None);
    let changes = vec![
        Change::AddEntry { entry: "s".into(), after: None, exercise: name("squat", "Squat") },
        Change::AddSet {
            entry: "s".into(),
            set: "s1".into(),
            after: None,
            role: Role::Work,
            weight: Some(kg(150.0)),
            reps: Some(5),
        },
        Change::Record { set: "s1".into(), done: done(150.0, 5) },
        Change::Finish,
    ];
    assert_eq!(send(&mut core, "own", "c1", changes).effects, []);
    assert_eq!(run(&mut core), before);
}

#[test]
fn every_change_does_what_it_says() {
    let (mut core, _) = squat_day();
    let mut number = 0;
    let mut one = |core: &mut Core, change: Change| {
        number += 1;
        wait(1_000.0);
        let view = send(core, "w", &format!("c{number}"), vec![change]);
        assert_eq!(view.ignored, [], "c{number}");
        assert_eq!(view.undo, Some(format!("c{number}")));
        view
    };
    let view = one(&mut core, Change::Record { set: "e1s4".into(), done: done(85.0, 5) });
    let set = &view.entries[0].sets[3];
    assert_eq!((set.done, set.done_at), (Some(done(85.0, 5)), Some(START + 1_000.0)));
    // A correction keeps the time the set was done.
    let view = one(&mut core, Change::Record { set: "e1s4".into(), done: done(85.0, 4) });
    assert_eq!(view.entries[0].sets[3].done_at, Some(START + 1_000.0));
    let view = one(&mut core, Change::Clear { set: "e1s4".into() });
    assert_eq!((view.entries[0].sets[3].done, view.entries[0].sets[3].done_at), (None, None));

    let view =
        one(&mut core, Change::Aim { set: "e1s5".into(), weight: Some(kg(90.0)), reps: Some(4) });
    let set = &view.entries[0].sets[4];
    assert_eq!((set.aim_weight, set.aim_reps), (Some(kg(90.0)), Some(4)));
    let per_side: Vec<_> = set
        .plates
        .as_ref()
        .unwrap()
        .per_side
        .iter()
        .map(|count| (count.plate, count.count))
        .collect();
    assert_eq!(per_side, [(kg(25.0), 1), (kg(10.0), 1)]);
    // What a rack cannot make has no plates.
    let view =
        one(&mut core, Change::Aim { set: "e1s5".into(), weight: Some(kg(91.0)), reps: None });
    assert_eq!(
        (view.entries[0].sets[4].aim_weight, view.entries[0].sets[4].plates.as_ref()),
        (Some(kg(91.0)), None)
    );
    // The plan stays as it was suggested.
    let Some(Target::Load(load)) =
        view.entries[0].sets[4].planned.as_ref().map(|planned| &planned.target)
    else {
        panic!()
    };
    assert_eq!(load.weight, kg(85.0));

    let add = Change::AddSet {
        entry: "e1".into(),
        set: "a1".into(),
        after: Some("e1s6".into()),
        role: Role::Warmup,
        weight: Some(kg(60.0)),
        reps: Some(8),
    };
    let view = one(&mut core, add);
    let added = view.entries[0].sets.last().unwrap();
    assert_eq!(
        (added.id.as_str(), added.role, added.planned.as_ref(), added.aim_weight, added.aim_reps),
        ("a1", Role::Warmup, None, Some(kg(60.0)), Some(8))
    );
    let view = one(
        &mut core,
        Change::AddSet {
            entry: "e1".into(),
            set: "a0".into(),
            after: None,
            role: Role::Work,
            weight: None,
            reps: None,
        },
    );
    assert_eq!(view.entries[0].sets[0].id, "a0");
    let view = one(&mut core, Change::RemoveSet { set: "e1s1".into() });
    assert_eq!(ids(&view)[0], ("e1", vec!["a0", "e1s2", "e1s3", "e1s4", "e1s5", "e1s6", "a1"]));

    let face_pull = name("face_pull", "Face Pull");
    let view = one(
        &mut core,
        Change::AddEntry {
            entry: "x".into(),
            after: Some("e1".into()),
            exercise: face_pull.clone(),
        },
    );
    assert_eq!(view.entries[1].id, "x");
    assert_eq!(
        (view.entries[1].exercise.clone(), view.entries[1].planned, view.entries[1].sets.len()),
        (face_pull, false, 0)
    );
    let view = one(&mut core, Change::RemoveEntry { entry: "x".into() });
    assert_eq!(
        view.entries.iter().map(|entry| entry.id.as_str()).collect::<Vec<_>>(),
        ["e1", "e2", "e3", "e4"]
    );
    let view = one(&mut core, Change::Move { entry: "e4".into(), after: None });
    assert_eq!(
        view.entries.iter().map(|entry| entry.id.as_str()).collect::<Vec<_>>(),
        ["e4", "e1", "e2", "e3"]
    );
    let view = one(&mut core, Change::Move { entry: "e4".into(), after: Some("e3".into()) });
    assert_eq!(
        view.entries.iter().map(|entry| entry.id.as_str()).collect::<Vec<_>>(),
        ["e1", "e2", "e3", "e4"]
    );

    // A swap before anything is done: the same entry, another exercise, no weights.
    let pendlay = name("pendlay_row", "Pendlay Row");
    let view = one(
        &mut core,
        Change::Swap { entry: "e2".into(), exercise: pendlay.clone(), rest: "e2b".into() },
    );
    let row = &view.entries[1];
    assert_eq!(
        (row.id.as_str(), row.exercise.clone(), row.planned),
        ("e2", pendlay.clone(), false)
    );
    assert_eq!(row.swapped_from, Some(name("barbell_row", "Barbell Row")));
    assert!(row.sets.iter().all(|set| set.planned.is_none() && set.aim_weight.is_none()));
    assert_eq!(
        row.sets.iter().map(|set| set.aim_reps).collect::<Vec<_>>(),
        [Some(5), Some(5), Some(5), Some(10), Some(10), Some(10)]
    );
    // After a set is done: the done one stays, the rest goes to a new entry.
    one(&mut core, Change::Record { set: "e1s4".into(), done: done(85.0, 5) });
    let view = one(
        &mut core,
        Change::Swap {
            entry: "e1".into(),
            exercise: name("front_squat", "Front Squat"),
            rest: "e1b".into(),
        },
    );
    assert_eq!(
        ids(&view)[..2],
        [("e1", vec!["e1s4"]), ("e1b", vec!["a0", "e1s2", "e1s3", "e1s5", "e1s6", "a1"])]
    );
    assert_eq!((view.entries[0].exercise.id.as_str(), view.entries[0].planned), ("squat", false));
    assert_eq!(view.entries[1].swapped_from, Some(name("squat", "Squat")));

    let view = one(
        &mut core,
        Change::Superset { entries: vec!["e3".into(), "e4".into()], label: Some("A".into()) },
    );
    let labels: Vec<_> = view.entries.iter().map(|entry| entry.superset.as_deref()).collect();
    assert_eq!(labels, [None, None, None, Some("A"), Some("A")]);
    let view = one(&mut core, Change::Superset { entries: vec!["e3".into()], label: None });
    assert_eq!(view.entries[3].superset, None);
    let view = one(&mut core, Change::Skip { entry: "e3".into(), skipped: true });
    assert!(view.entries[3].skipped);
    let view = one(&mut core, Change::NoteWorkout { text: "knees ok".into() });
    assert_eq!(view.note, "knees ok");
    let view = one(&mut core, Change::NoteEntry { entry: "e2".into(), text: "strict".into() });
    assert_eq!(view.entries[2].note, "strict");
    let view = one(&mut core, Change::NoteSet { set: "e1s4".into(), text: "fast".into() });
    assert_eq!(view.entries[0].sets[0].note, "fast");
    // The furthest times a date of the app holds, a part of a millisecond dropped.
    let view = one(&mut core, Change::StartedAt { at: 8.64e15 });
    assert_eq!(view.started_at, 8.64e15);
    let view = one(&mut core, Change::StartedAt { at: -8.64e15 });
    assert_eq!(view.started_at, -8.64e15);
    let view = one(&mut core, Change::StartedAt { at: START - DAY + 0.75 });
    assert_eq!(view.started_at, START - DAY);

    let at = clock() + 1_000.0;
    let view = one(&mut core, Change::Finish);
    assert_eq!((view.status, view.finished_at), (Status::Finished, Some(at)));
    let view = one(&mut core, Change::Reopen);
    assert_eq!((view.status, view.finished_at), (Status::Open, None));
    let at = clock() + 1_000.0;
    let view = one(&mut core, Change::Discard);
    assert_eq!((view.status, view.discarded_at), (Status::Discarded, Some(at)));
    let view = one(&mut core, Change::Restore);
    assert_eq!((view.status, view.discarded_at), (Status::Open, None));

    // An undo takes back one command; the one before is next.
    let undo = view.undo.clone().unwrap();
    let view = send(&mut core, "w", "u1", vec![Change::Undo { command: undo }]);
    assert_eq!((view.status, view.discarded_at), (Status::Discarded, Some(at)));
    assert_eq!(view.undo, Some(format!("c{}", number - 1)));
}

#[test]
fn ignored_changes_are_said_for_the_command_just_sent_only() {
    let (mut core, _) = squat_day();
    let view = send(
        &mut core,
        "w",
        "c1",
        vec![
            Change::Record { set: "nope".into(), done: done(85.0, 5) },
            Change::Record { set: "e1s4".into(), done: done(85.0, 5) },
            Change::Skip { entry: "nope".into(), skipped: true },
            Change::Undo { command: "nope".into() },
            Change::AddEntry { entry: "e1".into(), after: None, exercise: name("curl", "Curl") },
            Change::NoteWorkout { text: "x".repeat(4001) },
            Change::Restore,
            Change::Reopen,
            Change::Undo { command: "c1".into() },
        ],
    );
    assert_eq!(
        view.ignored,
        [
            ignored(0, IgnoredWhy::NoSuchSet),
            ignored(2, IgnoredWhy::NoSuchEntry),
            ignored(3, IgnoredWhy::NoSuchCommand),
            ignored(4, IgnoredWhy::IdTaken),
            ignored(5, IgnoredWhy::TooLong),
            ignored(6, IgnoredWhy::NotDiscarded),
            ignored(7, IgnoredWhy::NotFinished),
            // A command cannot take back itself.
            ignored(8, IgnoredWhy::NoSuchCommand),
        ]
    );
    assert_eq!(view.entries[0].sets[3].done, Some(done(85.0, 5)));
    // The next command has its own, and a plain look has none.
    let view = send(&mut core, "w", "c2", vec![Change::NoteWorkout { text: "ok".into() }]);
    assert_eq!(view.ignored, []);
    assert_eq!(workout(&mut core, "w").ignored, []);

    let mut sets =
        vec![Change::AddEntry { entry: "x".into(), after: None, exercise: name("curl", "Curl") }];
    sets.extend((0..101).map(|n| Change::AddSet {
        entry: "x".into(),
        set: format!("x{n}"),
        after: None,
        role: Role::Work,
        weight: None,
        reps: None,
    }));
    let view = send(&mut core, "w", "c3", sets);
    assert_eq!(view.ignored, [ignored(101, IgnoredWhy::TooMany)]);
    assert_eq!(view.entries[0].sets.len(), 100);

    let all_done: Vec<Change> = view.entries[0]
        .sets
        .iter()
        .map(|set| Change::Record { set: set.id.clone(), done: done(10.0, 10) })
        .collect();
    send(&mut core, "w", "c4", all_done);
    let view = send(
        &mut core,
        "w",
        "c5",
        vec![Change::Swap { entry: "x".into(), exercise: name("row", "Row"), rest: "y".into() }],
    );
    assert_eq!(view.ignored, [ignored(0, IgnoredWhy::NothingLeft)]);

    let view = send(&mut core, "w", "c6", vec![Change::Finish]);
    assert_eq!((view.status, view.ignored.len()), (Status::Finished, 0));
    let view = send(&mut core, "w", "c7", vec![Change::Finish]);
    assert_eq!(view.ignored, [ignored(0, IgnoredWhy::AlreadyFinished)]);
    assert_eq!(view.undo.as_deref(), Some("c6"), "a command that did nothing is not undone");
    let view = send(
        &mut core,
        "w",
        "c8",
        vec![Change::Discard, Change::NoteWorkout { text: "late".into() }],
    );
    assert_eq!(view.ignored, [ignored(1, IgnoredWhy::Discarded)]);
    assert_eq!(view.note, "ok");
}

#[test]
fn undo_after_undo_goes_back_to_the_start() {
    let (mut core, start) = squat_day();
    send(&mut core, "w", "c1", vec![Change::Record { set: "e1s4".into(), done: done(85.0, 5) }]);
    send(
        &mut core,
        "w",
        "c2",
        vec![
            Change::Aim { set: "e1s5".into(), weight: Some(kg(80.0)), reps: Some(5) },
            Change::NoteWorkout { text: "tired".into() },
        ],
    );
    let mut view =
        send(&mut core, "w", "c3", vec![Change::Skip { entry: "e4".into(), skipped: true }]);
    let mut taken = Vec::new();
    let mut number = 0;
    while let Some(undo) = view.undo.clone() {
        number += 1;
        taken.push(undo.clone());
        view = send(&mut core, "w", &format!("u{number}"), vec![Change::Undo { command: undo }]);
        assert!(number < 10, "it ends");
    }
    assert_eq!(taken, ["c3", "c2", "c1"]);
    assert_eq!(view, WorkoutView { undo: None, ..start.clone() });
    // An undo can be undone: the last command comes back.
    let view = send(&mut core, "w", "again", vec![Change::Undo { command: "u1".into() }]);
    assert!(view.entries[3].skipped);
    assert_eq!(view.entries[0].sets[3].done, None);
}

#[test]
fn a_command_sent_twice_is_done_once() {
    let (mut core, _) = squat_day();
    let first = send(
        &mut core,
        "w",
        "c1",
        vec![
            Change::Record { set: "e1s4".into(), done: done(85.0, 5) },
            Change::Record { set: "nope".into(), done: done(1.0, 1) },
        ],
    );
    wait(HOUR);
    // The same id with other changes: nothing new, and the same answer.
    let again =
        send(&mut core, "w", "c1", vec![Change::Finish, Change::NoteWorkout { text: "x".into() }]);
    assert_eq!(again, first);
    assert_eq!(again.ignored, [ignored(1, IgnoredWhy::NoSuchSet)]);
    assert_eq!(workout(&mut core, "w").status, Status::Open);
}

#[test]
fn a_wrong_request_about_a_workout_is_refused_and_saves_nothing() {
    let (mut core, start) = squat_day();
    let record = |done: DoneSet| vec![Change::Record { set: "e1s4".into(), done }];
    let rpe = |rpe: f64| DoneSet { rpe: Some(rpe), ..done(85.0, 5) };
    let wrong: Vec<(&str, Vec<Change>)> = vec![
        ("c", record(rpe(11.0))),
        ("c", record(rpe(0.0))),
        ("c", record(rpe(8.2))),
        ("c", record(rpe(f64::NAN))),
        ("c", record(done(f64::NAN, 5))),
        ("c", record(done(-1.0, 5))),
        (
            "c",
            vec![Change::Aim { set: "e1s4".into(), weight: Some(kg(f64::INFINITY)), reps: None }],
        ),
        (
            "c",
            vec![Change::AddSet {
                entry: "e1".into(),
                set: "a".into(),
                after: None,
                role: Role::Work,
                weight: Some(kg(1e12)),
                reps: None,
            }],
        ),
        (
            "c",
            vec![Change::AddEntry { entry: "x".into(), after: None, exercise: name("curl", " ") }],
        ),
        (
            "c",
            vec![Change::AddEntry { entry: "x".into(), after: None, exercise: name("", "Curl") }],
        ),
        (
            "c",
            vec![Change::Swap { entry: "e1".into(), exercise: name("curl", ""), rest: "x".into() }],
        ),
        (
            "c",
            vec![Change::AddEntry {
                entry: String::new(),
                after: None,
                exercise: name("curl", "Curl"),
            }],
        ),
        (
            "c",
            vec![Change::AddSet {
                entry: "e1".into(),
                set: String::new(),
                after: None,
                role: Role::Work,
                weight: None,
                reps: None,
            }],
        ),
        (
            "c",
            vec![Change::Swap {
                entry: "e1".into(),
                exercise: name("curl", "Curl"),
                rest: String::new(),
            }],
        ),
        // A good change does not carry a wrong one in the same command.
        (
            "c",
            vec![
                Change::NoteWorkout { text: "fine".into() },
                Change::Record { set: "e1s4".into(), done: rpe(12.0) },
            ],
        ),
        ("", vec![Change::NoteWorkout { text: "fine".into() }]),
        // Times no date of the app can hold.
        ("c", vec![Change::StartedAt { at: f64::NAN }]),
        ("c", vec![Change::StartedAt { at: 8.7e15 }]),
        ("c", vec![Change::StartedAt { at: -8.7e15 }]),
        ("c", vec![Change::StartedAt { at: f64::INFINITY }]),
    ];
    for (id, changes) in wrong {
        let request = Request::Command { workout: "w".into(), id: id.into(), changes };
        let detail = refused(core.answer(request.clone()));
        assert!(!detail.is_empty());
        assert_eq!(workout(&mut core, "w"), start, "{request:?}");
    }
    // The command id was not used up.
    let view =
        send(&mut core, "w", "c", vec![Change::Record { set: "e1s4".into(), done: rpe(10.0) }]);
    assert_eq!(view.entries[0].sets[3].done, Some(rpe(10.0)));

    // A workout that is not there, and a workout without an id.
    let nothing = vec![Change::Finish];
    for request in [
        Request::Workout { id: "nope".into() },
        Request::Command { workout: "nope".into(), id: "c9".into(), changes: nothing.clone() },
        Request::Preview { workout: "nope".into(), changes: nothing.clone() },
        Request::CommandKeeping {
            workout: "nope".into(),
            id: "c9".into(),
            changes: nothing.clone(),
        },
        Request::StartWorkout { id: String::new(), day: None },
    ] {
        let detail = refused(core.answer(request.clone()));
        assert!(!detail.is_empty(), "{request:?}");
    }
    assert_eq!(home(&mut core).open.len(), 1);
}

#[test]
fn the_remaining_sets_with_the_same_plan_are_named() {
    let mut core = core();
    start_with(&mut core, "r", TSA, &[("bench", 100.0)]);
    // The second day: five sets of four bench presses at 72%.
    let view = start_workout(&mut core, "w", Some(1));
    let bench = &view.entries[1];
    assert_eq!(bench.exercise.id, "bench_press");
    // Four warm-ups go before them.
    assert_eq!(bench.sets.len(), 9);
    let after = |view: &WorkoutView, set: usize| view.entries[1].sets[4 + set].same_after.clone();
    assert_eq!(after(&view, 0), ["e2s2", "e2s3", "e2s4", "e2s5"]);
    let view = send(
        &mut core,
        "w",
        "c1",
        vec![Change::Aim { set: "e2s1".into(), weight: Some(kg(75.0)), reps: Some(4) }],
    );
    assert_eq!(after(&view, 0), ["e2s2", "e2s3", "e2s4", "e2s5"]);
    let view = send(
        &mut core,
        "w",
        "c2",
        vec![Change::Record { set: "e2s3".into(), done: done(72.5, 4) }],
    );
    assert_eq!(after(&view, 0), ["e2s2", "e2s4", "e2s5"]);
    assert_eq!(after(&view, 3), ["e2s5"]);
    assert_eq!(after(&view, 4), Vec::<String>::new());
    // The deadlift before it is planned otherwise.
    assert_eq!(view.entries[0].sets[0].same_after, ["e1s2", "e1s3", "e1s4"]);
    assert_eq!(bench.sets[1].same_after, Vec::<String>::new(), "each warm-up is another weight");
}

/// The planned targets of the sets of a workout, entry by entry.
fn planned(view: &WorkoutView) -> Vec<Vec<Target>> {
    view.entries
        .iter()
        .map(|entry| {
            entry.sets.iter().map(|set| set.planned.as_ref().unwrap().target.clone()).collect()
        })
        .collect()
}

#[test]
fn a_workout_keeps_the_explanations_it_was_started_with() {
    let mut core = core();
    start_with(&mut core, "r", GZCLP, &[("squat", 140.0), ("bench", 100.0)]);
    let first = day(&mut core, 0);
    let started = start_workout(&mut core, "w0", Some(0));
    assert_eq!(planned(&started), targets(&first));
    let mut changes = as_planned(&started);
    changes.push(Change::Finish);
    send(&mut core, "w0", "done", changes);
    assert_eq!(planned(&workout(&mut core, "w0")), targets(&first));

    // The run moves on: the rest of the week, and the squat day of the next one.
    for day in 1..4 {
        train(&mut core, &format!("w{day}"), day);
    }
    let next = day(&mut core, 0);
    assert_ne!(targets(&next), targets(&first));
    train(&mut core, "w4", 0);
    assert_eq!(planned(&workout(&mut core, "w0")), targets(&first));
    assert_eq!(planned(&workout(&mut core, "w4")), targets(&next));
    let Target::Load(load) = &planned(&workout(&mut core, "w4"))[0][3] else { panic!() };
    assert_eq!(
        load.why,
        fittin_api::wire::Why::Step { last: kg(119.0), by: kg(5.0), heavier: true }
    );
}

#[test]
fn a_workout_names_its_program_and_the_version_it_was_started_with() {
    let mut core = core();
    start_with(&mut core, "r", GZCLP, &[("squat", 140.0)]);
    let started = start_workout(&mut core, "w0", Some(0));
    let program = started.program.expect("it was started from a program");
    assert_eq!((program.name.as_str(), program.version), ("GZCLP 4-Day 12-Week", 1));
}

#[test]
fn an_open_workout_whose_suggestion_moved_shows_the_weight_it_kept() {
    let mut core = core();
    start_with(&mut core, "r", TSA, &[("squat", 100.0)]);
    let started = start_workout(&mut core, "w", Some(0));
    // Four warm-ups go before the sets of the program.
    let Target::Load(before) = &planned(&started)[0][4] else { panic!() };
    assert_eq!(
        before.why,
        fittin_api::wire::Why::PercentOfOneRepMax { share: 0.8, max: kg(100.0) }
    );
    let request = Request::SetMax { id: "m1".into(), lift: "squat".into(), max: kg(120.0) };
    assert!(matches!(core.answer(request), Response::Home(_)));
    // The plan now says 96 kg; the workout still shows the 80 kg it was given.
    let Target::Load(after) = &planned(&workout(&mut core, "w"))[0][4] else { panic!() };
    assert_eq!(
        (after.weight, after.exact, &after.why),
        (kg(80.0), kg(80.0), &fittin_api::wire::Why::Fixed)
    );
    assert_eq!(after.plates, before.plates);
}

#[test]
fn last_time_shows_the_work_sets_of_the_newest_finished_workout() {
    let mut core = core();
    start_with(&mut core, "r", GZCLP, &[("squat", 100.0)]);
    // Pulldowns are on Monday and on Wednesday, each day with a track of its own.
    let lat = |day: &fittin_api::wire::PlannedDay| {
        let slot = day.slots.iter().find(|slot| slot.exercise.id == "lat_pulldowns").unwrap();
        (slot.last_time.clone(), slot.last_time_at, slot.last_time_other_day)
    };
    assert_eq!(lat(&day(&mut core, 2)), (vec![], None, false));

    // Monday: the warm-ups and two of the three sets of lat pulldowns.
    let w1 = start_workout(&mut core, "w1", Some(0));
    let pulldowns = &w1.entries[2];
    assert_eq!(
        (pulldowns.exercise.id.as_str(), pulldowns.last_time.len(), pulldowns.last_time_at),
        ("lat_pulldowns", 0, None)
    );
    let mut changes: Vec<Change> =
        (1..=3).map(|n| Change::Record { set: format!("e3s{n}"), done: done(20.0, 5) }).collect();
    changes.push(Change::Record { set: "e3s4".into(), done: done(40.0, 10) });
    changes.push(Change::Record {
        set: "e3s5".into(),
        done: DoneSet { weight: Some(kg(42.5)), reps: 9, rpe: Some(9.5) },
    });
    changes.push(Change::Finish);
    send(&mut core, "w1", "c1", changes);
    let monday = vec![done(40.0, 10), DoneSet { weight: Some(kg(42.5)), reps: 9, rpe: Some(9.5) }];
    assert_eq!(lat(&day(&mut core, 0)), (monday.clone(), Some(START), false));
    assert_eq!(lat(&day(&mut core, 2)), (monday.clone(), Some(START), true));

    // Wednesday was never done: the workout shows Monday, as another day.
    wait(2.0 * DAY);
    let w2 = start_workout(&mut core, "w2", Some(2));
    let entry = w2.entries.iter().find(|entry| entry.exercise.id == "lat_pulldowns").unwrap();
    assert_eq!((entry.last_time.clone(), entry.last_time_at), (monday.clone(), Some(START)));
    assert!(entry.last_time_other_day);
    let at = entry.id.clone();
    let mut changes: Vec<Change> =
        (4..=6).map(|n| Change::Record { set: format!("{at}s{n}"), done: done(50.0, 8) }).collect();
    changes.push(Change::Finish);
    send(&mut core, "w2", "c1", changes);
    let wednesday = (vec![done(50.0, 8); 3], Some(START + 2.0 * DAY), false);
    assert_eq!(lat(&day(&mut core, 2)), wednesday);
    // The newer one of the other day does not take the place of Monday's own.
    assert_eq!(lat(&day(&mut core, 0)), (monday.clone(), Some(START), false));
    // An older workout looks back from its own start.
    assert_eq!(workout(&mut core, "w1").entries[2].last_time, []);

    // Put away, it no longer counts; restored, it does again.
    send(&mut core, "w2", "c2", vec![Change::Discard]);
    assert_eq!(lat(&day(&mut core, 2)), (monday, Some(START), true));
    send(&mut core, "w2", "c3", vec![Change::Restore]);
    assert_eq!(lat(&day(&mut core, 2)), wednesday);
    // A correction of the newest one is what last time shows.
    send(&mut core, "w2", "c4", vec![Change::Clear { set: format!("{at}s6") }]);
    assert_eq!(lat(&day(&mut core, 2)).0, vec![done(50.0, 8); 2]);
}
