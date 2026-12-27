//! Back-off sets follow the top set as it was lifted. No built-in program has them (the
//! 1.x plans are converted to shares of a max), so this one is made here.

mod common;

use common::*;
use fittin_api::Core;
use fittin_api::wire::{Change, DoneSet, Observed, Outcome, Target, Weight, Why, WorkoutView};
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
        assert_eq!(load.why, Why::PercentOfTopSet { share: 0.9, top_set: kg(135.0), rpe: None });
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

/// A top triple at 90% and three sets of five after it, on a squat of 200 kg.
fn after_a_top_set(dir: &TempDir, back_offs: &str) -> Core {
    let squat = slot("squat", "Squat", "squat", &format!("1x3 90%, 3x5 {back_offs}"), vec![]);
    let weeks = vec![vec![vec![squat]]];
    let program = program("rated", vec![block("one", weeks, &[])], AtEnd::Repeat);
    let mut core = core_with(dir, &program, &[("squat", 200.0)]);
    let view = start_workout(&mut core, "w", Some(0));
    let ids: Vec<_> = view.entries[0].sets.iter().map(|set| set.id.as_str()).collect();
    // The gym plans warm-ups of its own before a program without any.
    assert_eq!(&ids[ids.len() - 4..], ["e1s1", "e1s2", "e1s3", "e1s4"]);
    core
}

fn rated(weight: f64, rpe: Option<f64>) -> Change {
    Change::Record { set: "e1s1".into(), done: DoneSet { weight: Some(kg(weight)), reps: 3, rpe } }
}

/// The aims of the three sets after the top set.
fn after(view: &WorkoutView) -> Vec<f64> {
    let aims = aims(view);
    aims[aims.len() - 3..].iter().map(|aim| aim.unwrap().value).collect()
}

#[test]
fn back_offs_are_lighter_after_a_hard_top_set() {
    let dir = TempDir::new("back-off-rated");
    let mut core = after_a_top_set(&dir, "-10%/-12%");
    let start = workout(&mut core, "w");
    // 90% of 180 kg is 162 kg.
    assert_eq!(after(&start), [162.5; 3]);

    // Not rated and rated 8: 90%. Rated 9: 88%, 158.4 kg.
    let mut go = |id: &str, change: Change| send(&mut core, "w", id, vec![change]);
    assert_eq!(after(&go("c1", rated(180.0, None))), [162.5; 3]);
    assert_eq!(after(&go("c2", rated(180.0, Some(8.5)))), [162.5; 3]);
    let hard = go("c3", rated(180.0, Some(9.0)));
    assert_eq!(after(&hard), [157.5; 3]);
    let set = hard.entries[0].sets.last().unwrap();
    assert_eq!(set.back_off, Some(0.88));
    let from = set.aim_from.as_ref().unwrap();
    assert_eq!((from.weight, from.exact), (kg(157.5), kg(158.4)));
    assert_eq!(from.why, Why::PercentOfTopSet { share: 0.88, top_set: kg(180.0), rpe: Some(9.0) });
    assert_eq!(from.plates, set.plates);
    assert!(hard.entries[0].sets.iter().rev().skip(3).all(|set| set.aim_from.is_none()));

    // Undone, corrected to 8, and rated again.
    assert_eq!(after(&go("u1", Change::Undo { command: "c3".into() })), [162.5; 3]);
    assert_eq!(after(&go("c4", rated(180.0, Some(9.5)))), [157.5; 3]);
    assert_eq!(after(&go("c5", rated(180.0, Some(8.0)))), [162.5; 3]);

    // One that is done never moves, and is not explained by a top set it was not made from.
    let done = DoneSet { weight: Some(kg(162.5)), reps: 5, rpe: None };
    go("c6", Change::Record { set: "e1s2".into(), done });
    let view = go("c7", rated(180.0, Some(10.0)));
    assert_eq!(after(&view), [162.5, 157.5, 157.5]);
    let sets = &view.entries[0].sets;
    let explained: Vec<_> = sets.iter().map(|set| set.aim_from.is_some()).collect();
    assert_eq!(explained[explained.len() - 3..], [false, true, true]);
}

#[test]
fn a_weight_the_lifter_chose_is_not_moved_by_a_rating() {
    for (at, back_offs) in ["-10%/-12%", "75% r-10%/-12%"].into_iter().enumerate() {
        let dir = TempDir::new(&format!("back-off-own-{at}"));
        let mut core = after_a_top_set(&dir, back_offs);
        let mut go = |id: &str, change: Change| send(&mut core, "w", id, vec![change]);
        let own = |weight| Change::Aim { set: "e1s3".into(), weight: Some(kg(weight)), reps: None };
        let view = go("c1", own(140.0));
        assert!(view.entries[0].sets.iter().all(|set| set.id != "e1s3" || set.aim_from.is_none()));
        assert_eq!(after(&go("c2", rated(180.0, Some(9.0)))), [157.5, 140.0, 157.5]);
        // Chosen after the rating it stays as well.
        go("c3", own(145.0));
        assert_eq!(after(&go("c4", rated(180.0, Some(8.0)))), [162.5, 145.0, 162.5]);
    }
}

#[test]
fn sets_with_a_load_of_their_own_keep_it_until_the_top_set_is_rated() {
    let dir = TempDir::new("back-off-loads");
    let mut core = after_a_top_set(&dir, "75% r-10%/-12%");
    let start = workout(&mut core, "w");
    assert_eq!(after(&start), [150.0; 3]);
    let set = start.entries[0].sets.last().unwrap();
    assert_eq!((set.back_off, &set.aim_from), (None, &None));

    let mut go = |id: &str, change: Change| send(&mut core, "w", id, vec![change]);
    // As in 1.7.1: without a rating the plan counts, whatever was lifted.
    assert_eq!(after(&go("c1", rated(190.0, None))), [150.0; 3]);
    // 88% of 190 kg is 167.2 kg, 90% is 171 kg.
    assert_eq!(after(&go("c2", rated(190.0, Some(9.0)))), [167.5; 3]);
    assert_eq!(after(&go("c3", rated(190.0, Some(8.0)))), [170.0; 3]);
    // The rating of a set that failed moves nothing, also when that is said later.
    let seen = |outcome, standard_met| Change::Observe {
        set: "e1s1".into(),
        observed: Observed { left: None, outcome, standard_met, setup: String::new() },
    };
    assert_eq!(after(&go("c4", seen(Some(Outcome::Failed), None))), [150.0; 3]);
    assert_eq!(after(&go("c5", seen(None, Some(true)))), [170.0; 3]);
    assert_eq!(after(&go("c6", seen(None, Some(false)))), [150.0; 3]);
    assert_eq!(after(&go("c7", seen(None, None))), [170.0; 3]);
    // Without the rating, or the set, the plan counts again.
    assert_eq!(after(&go("c8", rated(190.0, None))), [150.0; 3]);
    go("c9", rated(190.0, Some(9.0)));
    assert_eq!(after(&go("c10", Change::Clear { set: "e1s1".into() })), [150.0; 3]);
}
