//! Back-off sets follow the top set as it was lifted. No built-in program has them (the
//! 1.x plans are converted to shares of a max), so this one is made here.

mod common;

use common::*;
use fittin_api::Core;
use fittin_api::wire::{Change, DoneSet, Target, Weight, Why, WorkoutView};
use fittin_plan::program::AtEnd;

/// A warm-up, a top triple at 90% and three back-offs of five at 10% less than it.
fn top_and_back_offs(dir: &TempDir) -> Core {
    let squat = slot("squat", "Squat", "squat", "wu 1x5 50%, 1x3 90%, 3x5 -10%", vec![]);
    let bench = slot("bench_press", "Bench Press", "bench", "3x5 75%", vec![]);
    let program = program(
        "back-offs",
        vec![block("one", vec![vec![vec![squat, bench]]], &[])],
        AtEnd::Repeat,
    );
    core_with(dir, &program, &[("squat", 150.0), ("bench", 100.0)])
}

fn done(weight: f64, reps: u32) -> DoneSet {
    DoneSet { weight: Some(kg(weight)), reps, rpe: None }
}

/// The aims of the squat sets.
fn aims(view: &WorkoutView) -> Vec<Option<Weight>> {
    view.entries[0].sets.iter().map(|set| set.aim_weight).collect()
}

#[test]
fn a_back_off_is_planned_as_a_share_of_the_top_set() {
    let dir = TempDir::new("back-off-plan");
    let mut core = top_and_back_offs(&dir);
    let planned = day(&mut core, 0);
    let squat = &planned.slots[0];
    let Target::Load(top) = &squat.sets[1].target else { panic!() };
    assert_eq!((top.weight, top.exact), (kg(135.0), kg(135.0)));
    for set in &squat.sets[2..] {
        let Target::Load(load) = &set.target else { panic!() };
        // 90% of 135 kg is 121.5 kg: 122.5 kg on the bar.
        assert_eq!((load.weight, load.exact), (kg(122.5), kg(121.5)));
        assert_eq!(load.why, Why::PercentOfTopSet { share: 0.9, top_set: kg(135.0) });
    }
    let view = start_workout(&mut core, "w", Some(0));
    let backs: Vec<_> = view.entries[0].sets.iter().map(|set| set.back_off).collect();
    assert_eq!(backs, [None, None, Some(0.9), Some(0.9), Some(0.9)]);
    assert_eq!(
        aims(&view),
        [Some(kg(75.0)), Some(kg(135.0)), Some(kg(122.5)), Some(kg(122.5)), Some(kg(122.5))]
    );
}

#[test]
fn the_back_offs_follow_the_top_set_as_it_was_lifted_in_the_same_command() {
    let dir = TempDir::new("back-off-follow");
    let mut core = top_and_back_offs(&dir);
    let start = start_workout(&mut core, "w", Some(0));

    // Heavier: 90% of 140 kg is 126 kg, 125 kg on the bar.
    let view = send(
        &mut core,
        "w",
        "c1",
        vec![Change::Record { set: "e1s2".into(), done: done(140.0, 3) }],
    );
    assert_eq!(aims(&view)[2..], [Some(kg(125.0)); 3]);
    assert_eq!(view.ignored, []);
    // One undo takes back the set and the back-offs.
    assert_eq!(view.undo.as_deref(), Some("c1"));
    let view = send(&mut core, "w", "u1", vec![Change::Undo { command: "c1".into() }]);
    assert_eq!(aims(&view), aims(&start));
    assert_eq!(view.entries[0].sets[1].done, None);

    // Lighter: 90% of 130 kg is 117 kg, 117.5 kg.
    let view = send(
        &mut core,
        "w",
        "c2",
        vec![Change::Record { set: "e1s2".into(), done: done(130.0, 3) }],
    );
    assert_eq!(aims(&view)[2..], [Some(kg(117.5)); 3]);
    // A back-off that is done stays as it is; the others follow a correction of the top.
    send(&mut core, "w", "c3", vec![Change::Record { set: "e1s3".into(), done: done(117.5, 5) }]);
    let view = send(
        &mut core,
        "w",
        "c4",
        vec![Change::Record { set: "e1s2".into(), done: done(145.0, 3) }],
    );
    // 90% of 145 kg is 130.5 kg: 130 kg.
    assert_eq!(aims(&view)[2..], [Some(kg(117.5)), Some(kg(130.0)), Some(kg(130.0))]);
    assert_eq!(view.entries[0].sets[2].done, Some(done(117.5, 5)));
    // Cleared, the top counts with its aim again: back to 122.5 kg.
    let view = send(&mut core, "w", "c5", vec![Change::Clear { set: "e1s2".into() }]);
    assert_eq!(aims(&view)[2..], [Some(kg(117.5)), Some(kg(122.5)), Some(kg(122.5))]);
    // A new aim of the top moves them too: 90% of 150 kg is 135 kg.
    let aim = Change::Aim { set: "e1s2".into(), weight: Some(kg(150.0)), reps: Some(3) };
    let view = send(&mut core, "w", "c6", vec![aim]);
    assert_eq!(
        aims(&view)[1..],
        [Some(kg(150.0)), Some(kg(117.5)), Some(kg(135.0)), Some(kg(135.0))]
    );
    // A bench set has no back-offs: nothing else moves.
    let view = send(
        &mut core,
        "w",
        "c7",
        vec![Change::Record { set: "e2s1".into(), done: done(80.0, 5) }],
    );
    assert_eq!(
        aims(&view)[1..],
        [Some(kg(150.0)), Some(kg(117.5)), Some(kg(135.0)), Some(kg(135.0))]
    );
}

#[test]
fn a_back_off_moved_by_hand_is_moved_again_by_the_top_set() {
    let dir = TempDir::new("back-off-hand");
    let mut core = top_and_back_offs(&dir);
    start_workout(&mut core, "w", Some(0));
    let aim = Change::Aim { set: "e1s4".into(), weight: Some(kg(100.0)), reps: Some(8) };
    let view = send(&mut core, "w", "c1", vec![aim]);
    assert_eq!(aims(&view)[2..], [Some(kg(122.5)), Some(kg(100.0)), Some(kg(122.5))]);
    let view = send(
        &mut core,
        "w",
        "c2",
        vec![Change::Record { set: "e1s2".into(), done: done(140.0, 3) }],
    );
    assert_eq!(aims(&view)[2..], [Some(kg(125.0)); 3]);
    // Its reps stay as the lifter set them.
    assert_eq!(view.entries[0].sets[3].aim_reps, Some(8));
    // Without a weight the top set moves nothing.
    let bodyweight = DoneSet { weight: None, reps: 3, rpe: None };
    let view =
        send(&mut core, "w", "c3", vec![Change::Record { set: "e1s2".into(), done: bodyweight }]);
    assert_eq!(aims(&view)[2..], [Some(kg(125.0)); 3]);
    // An open workout does not count for the program yet: a preview shows nothing, and
    // changes nothing.
    let preview = core.answer(fittin_api::wire::Request::Preview {
        workout: "w".into(),
        changes: vec![Change::Record { set: "e1s2".into(), done: done(160.0, 3) }],
    });
    assert_eq!(preview, fittin_api::wire::Response::Preview(vec![]));
    assert_eq!(aims(&workout(&mut core, "w"))[2..], [Some(kg(125.0)); 3]);
}
