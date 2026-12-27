//! What helps the lifter at the bar: a question about a weight that is probably a slip, the
//! plates to change since the set before, and what a test is for.

mod common;

use common::*;
use fittin_api::Core;
use fittin_api::wire::{Change, DoneSet, DropSet, Request, Response, Role, UnusualWeight, Weight};
use fittin_core::Ratio;
use fittin_plan::program::{AtEnd, Rule, SetGroup, Slot, Stage, Start, Then, Track, When, sets};

const MAXES: [(&str, f64); 4] =
    [("squat", 100.0), ("bench", 70.0), ("deadlift", 120.0), ("overhead_press", 45.0)];

/// A squat of 4 x 5 with 80 kg.
fn squats(dir: &TempDir) -> Core {
    let squat = slot("squat", "Squat", "squat", "wu 1x5 40%, 4x5 80%", vec![]);
    let program = program("p", vec![block("b", vec![vec![vec![squat]]], &[])], AtEnd::Repeat);
    core_with(dir, &program, &[("squat", 100.0)])
}

fn check(core: &mut Core, set: &str, typed: Weight) -> Option<UnusualWeight> {
    let request = Request::CheckWeight { workout: "w".into(), set: set.into(), typed };
    match core.answer(request) {
        Response::WeightCheck(found) => found,
        other => panic!("{other:?}"),
    }
}

fn done(weight: f64) -> DoneSet {
    DoneSet { weight: Some(kg(weight)), reps: 5, rpe: None }
}

#[test]
fn a_typed_weight_is_compared_with_the_sets_before() {
    let dir = TempDir::new("check");
    let mut core = squats(&dir);
    start_workout(&mut core, "w", Some(0));
    // Nothing to compare with: neither earlier sets, nor the warm-up.
    let warm_up = Change::Record { set: "e1s1".into(), done: done(40.0) };
    send(&mut core, "w", "c0", vec![warm_up]);
    assert_eq!(check(&mut core, "e1s2", kg(800.0)), None);

    send(&mut core, "w", "c1", vec![Change::Record { set: "e1s2".into(), done: done(80.0) }]);
    let asked = check(&mut core, "e1s3", kg(825.0)).unwrap();
    assert_eq!((asked.last, asked.times, asked.instead), (kg(80.0), 10.3, Some(kg(82.5))));
    assert_eq!(check(&mut core, "e1s3", kg(180.0)).unwrap().instead, Some(lbs(180.0)));
    assert_eq!(check(&mut core, "e1s3", kg(100.0)), None);
    // A set is not compared with itself.
    assert_eq!(check(&mut core, "e1s2", kg(800.0)), None);
    // The heaviest set counts, not the last.
    let lighter = Change::Record { set: "e1s4".into(), done: done(20.0) };
    send(&mut core, "w", "lighter", vec![lighter]);
    assert_eq!(check(&mut core, "e1s3", kg(825.0)).unwrap().last, kg(80.0));

    // What was planned is no slip, however far it is from the set before.
    let aim = Change::Aim { set: "e1s3".into(), weight: Some(kg(140.0)), reps: None };
    send(&mut core, "w", "c2", vec![aim]);
    assert_eq!(check(&mut core, "e1s3", kg(140.0)), None);
    assert!(check(&mut core, "e1s3", kg(142.5)).is_some());

    // The next time the sets of last time count from the first set on.
    send(&mut core, "w", "c3", vec![Change::Finish]);
    wait(DAY);
    start_workout(&mut core, "again", Some(0));
    let request =
        Request::CheckWeight { workout: "again".into(), set: "e1s2".into(), typed: kg(825.0) };
    assert!(matches!(core.answer(request), Response::WeightCheck(Some(_))));
    let request = Request::CheckWeight { workout: "again".into(), set: "no".into(), typed: kg(1.) };
    refused(core.answer(request));
}

#[test]
fn a_set_says_which_plates_change_since_the_set_before() {
    let dir = TempDir::new("changes");
    let mut core = squats(&dir);
    let view = start_workout(&mut core, "w", Some(0));
    let changes = |view: &fittin_api::wire::WorkoutView, at: usize| {
        let found = view.entries[0].sets[at].plate_changes.clone();
        let counts = |found: Vec<fittin_api::wire::PlateChange>| {
            found.iter().map(|change| (change.plate.value, change.count)).collect::<Vec<_>>()
        };
        found.map(counts)
    };
    assert_eq!(view.entries[0].sets[0].role, Role::Warmup);
    // 40 kg is a 10 on each side, 80 kg a 25 and a 5.
    assert_eq!(changes(&view, 0), None);
    assert_eq!(changes(&view, 1), Some(vec![(10.0, -1), (25.0, 1), (5.0, 1)]));
    assert_eq!(changes(&view, 2), Some(vec![]));
    // A set that is left out was never on the bar, and drops leave their last weight on it.
    let view = send(
        &mut core,
        "w",
        "c1",
        vec![
            Change::SkipSet { set: "e1s2".into(), skipped: true },
            Change::Record { set: "e1s3".into(), done: done(80.0) },
            Change::Drops {
                set: "e1s3".into(),
                done: vec![DropSet { weight: Some(kg(40.0)), reps: 8 }],
            },
        ],
    );
    assert_eq!(changes(&view, 2), Some(vec![(10.0, -1), (25.0, 1), (5.0, 1)]));
    assert_eq!(changes(&view, 3), Some(vec![(10.0, -1), (25.0, 1), (5.0, 1)]));
    // 81.3 kg cannot be made of plates.
    let aim = Change::Aim { set: "e1s4".into(), weight: Some(kg(81.3)), reps: None };
    let view = send(&mut core, "w", "c2", vec![aim]);
    assert_eq!((changes(&view, 3), changes(&view, 4)), (None, None));
}

/// GZCLP asks for a new five-rep max after three missed stages, and says what it is for.
#[test]
fn a_test_says_which_share_of_it_the_program_goes_on_with() {
    let mut core = core();
    start_with(&mut core, "r", GZCLP, &MAXES);
    let squat = |core: &mut Core, id: &str| {
        wait(DAY);
        start_workout(core, id, Some(0)).entries.remove(0)
    };
    for (id, stage) in [("a", 3), ("b", 4), ("c", 5)] {
        let entry = squat(&mut core, id);
        assert_eq!(entry.sets_next, None);
        let work: Vec<_> = entry.sets.iter().filter(|set| set.role == Role::Work).collect();
        assert_eq!(work.len(), stage);
        let missed = work.iter().map(|set| {
            let done = DoneSet { weight: set.aim_weight, reps: 1, rpe: None };
            Change::Record { set: set.id.clone(), done }
        });
        let changes = missed.chain([Change::Finish]).collect();
        send(&mut core, id, "done", changes);
    }
    let entry = squat(&mut core, "test");
    assert_eq!((entry.sets_next, entry.sets.last().unwrap().aim_weight), (Some(0.85), None));
}

#[test]
fn a_set_is_a_test_only_when_the_program_gives_no_weight_for_the_work() {
    let share = Ratio::percent(85.0).unwrap();
    let parse = |groups: &str| sets::parse(groups).unwrap();
    let ladder = |id: &str, groups: &str| Track {
        id: id.into(),
        start: Start::Ask,
        stages: vec![Stage {
            id: "only".into(),
            name: String::new(),
            translations: Default::default(),
            groups: parse(groups),
            rules: vec![Rule { when: When::Always, then: vec![Then::TakeLifted(share)] }],
        }],
    };
    let on = |track: &str, own: Vec<SetGroup>| Slot {
        track: Some(track.into()),
        sets: own,
        ..slot("squat", "Squat", "squat", "1x1", vec![])
    };
    let day = vec![slot("squat", "Squat", "squat", "1x1", vec![])];
    let mut program = program("p", vec![block("b", vec![vec![day]], &[])], AtEnd::Repeat);
    // The warm-up before a test has a weight.
    program.tracks = vec![ladder("test", "wu 1x5 40%, 1x5"), ladder("work", "3x5 80%")];
    program.blocks[0].weeks[0].days[0].slots = vec![
        on("test", vec![]),
        on("work", vec![]),
        on("work", parse("1x5")),
        on("test", parse("3x5 80%")),
    ];
    assert_eq!(fittin_plan::program::check(&program), vec![]);
    let dir = TempDir::new("test");
    let mut core = core_with(&dir, &program, &[("squat", 100.0)]);
    let entries = start_workout(&mut core, "w", Some(0)).entries;
    let next: Vec<_> = entries.iter().map(|entry| entry.sets_next).collect();
    assert_eq!(next, [Some(0.85), None, Some(0.85), None]);
}
