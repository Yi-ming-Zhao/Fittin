//! Drops after a set, and what the lifter saw in it.

mod common;

use common::*;
use fittin_api::Core;
use fittin_api::wire::{Change, DoneSet, DropSet, Observed, Outcome, Role, SetView, WorkoutView};
use fittin_plan::program::{AtEnd, Rule, Then, When};

fn drop(weight: Option<f64>, reps: u32) -> DropSet {
    DropSet { weight: weight.map(kg), reps }
}

fn done(weight: f64, reps: u32) -> DoneSet {
    DoneSet { weight: Some(kg(weight)), reps, rpe: None }
}

fn seen(outcome: Option<Outcome>, standard_met: Option<bool>) -> Observed {
    Observed { left: None, outcome, standard_met, setup: String::new() }
}

/// A lateral raise with two drops, and a squat whose max goes up when every set was done.
fn core_of(dir: &TempDir) -> Core {
    let raise = slot(
        "dumbbell_lateral_raise",
        "Lateral Raise",
        "bench",
        "1x6 30% > 8 -25% > 12 15kg",
        vec![],
    );
    let up = Then::RaiseMax { lift: "squat".into(), by: plan_kg(5.0) };
    let rules = vec![Rule { when: When::AllSetsDone, then: vec![up] }];
    let squat = slot("squat", "Squat", "squat", "wu 1x1 20%, 2x5 80%", rules);
    let program =
        program("p", vec![block("b", vec![vec![vec![raise, squat]]], &[])], AtEnd::Repeat);
    core_with(dir, &program, &[("squat", 100.0), ("bench", 100.0)])
}

fn set<'v>(view: &'v WorkoutView, id: &str) -> &'v SetView {
    view.entries.iter().flat_map(|entry| &entry.sets).find(|set| set.id == id).unwrap()
}

/// 1.7 has the same example: 30 x 6, 22.5 x 8 and 15 x 12 are 540 kg and one set.
#[test]
fn drops_are_part_of_their_set() {
    let dir = TempDir::new("drops");
    let mut core = core_of(&dir);
    let planned = day(&mut core, 0).slots[0].sets[0].clone();
    assert_eq!(planned.drops, [drop(Some(22.5), 8), drop(Some(15.0), 12)]);
    let view = start_workout(&mut core, "w", Some(0));
    assert_eq!(set(&view, "e1s1").drops, []);
    assert_eq!(set(&view, "e1s1").planned.as_ref().unwrap().drops, planned.drops);
    // They go with the weight the set gets, and then with the one that was lifted.
    let aim = Change::Aim { set: "e1s1".into(), weight: Some(kg(40.0)), reps: Some(6) };
    let view = send(&mut core, "w", "c1", vec![aim]);
    let wanted = |view: &WorkoutView| set(view, "e1s1").planned.as_ref().unwrap().drops[0];
    assert_eq!(wanted(&view), drop(Some(30.0), 8));
    let record = Change::Record { set: "e1s1".into(), done: done(30.0, 6) };
    let view = send(&mut core, "w", "c2", vec![record]);
    assert_eq!(wanted(&view), drop(Some(22.5), 8));

    let drops = Change::Drops { set: "e1s1".into(), done: planned.drops.clone() };
    let view = send(&mut core, "w", "c3", vec![drops, Change::Finish]);
    assert_eq!(view.ignored, []);
    assert_eq!(set(&view, "e1s1").drops, planned.drops);
    assert_eq!((view.totals.volume, view.totals.sets_done), (kg(540.0), 1));
    assert_eq!(set(&view, "e1s1").e1rm, Some(kg(36.0)), "of the reps before the first drop");
    // Without a weight they add nothing.
    let drops = Change::Drops { set: "e1s1".into(), done: vec![drop(None, 20)] };
    assert_eq!(send(&mut core, "w", "c4", vec![drops]).totals.volume, kg(180.0));
    let wrong = DropSet { weight: Some(kg(-1.0)), reps: 5 };
    let wrong = Change::Drops { set: "e1s1".into(), done: vec![wrong] };
    let request =
        fittin_api::Request::Command { workout: "w".into(), id: "c5".into(), changes: vec![wrong] };
    refused(core.answer(request));
}

/// As the app sends a workout that was trained without it: everything in one command.
#[test]
fn drops_in_the_command_of_their_set_are_kept() {
    let dir = TempDir::new("one-command");
    let maxes = [("squat", 100.0), ("bench", 70.0), ("deadlift", 120.0), ("overhead_press", 45.0)];
    let mut core = Core::open(dir.file("fittin.db"), clock).unwrap();
    start_with(&mut core, "r", GZCLP, &maxes);
    let open = start_workout(&mut core, "w", Some(0));
    let sets = &open.entries[0].sets;
    let work: Vec<&str> =
        sets.iter().filter(|set| set.role == Role::Work).map(|set| set.id.as_str()).collect();
    let record = |set: &str, weight| Change::Record { set: set.into(), done: done(weight, 5) };
    let drops = vec![drop(Some(80.0), 8), drop(None, 12)];
    let changes = vec![
        record(&sets[0].id, 20.0),
        record(work[0], 100.0),
        Change::Drops { set: work[0].into(), done: drops.clone() },
        record(work[1], 90.0),
        Change::SkipSet { set: work[2].into(), skipped: true },
        Change::Finish,
    ];
    let view = send(&mut core, "w", "c1", changes);
    assert_eq!(view.ignored, []);
    assert_eq!(set(&view, work[0]).drops, drops);
    // And they are in the file, not only in the answer.
    let mut core = Core::open(dir.file("fittin.db"), clock).unwrap();
    assert_eq!(set(&workout(&mut core, "w"), work[0]).drops, drops);
}

#[test]
fn what_the_lifter_saw_is_kept_and_decides_what_a_set_is_worth() {
    let dir = TempDir::new("observed");
    let mut core = core_of(&dir);
    let view = start_workout(&mut core, "w", Some(0));
    assert_eq!(set(&view, "e2s2").observed, seen(None, None));
    let record = |set: &str| Change::Record { set: set.into(), done: done(80.0, 5) };
    send(&mut core, "w", "c1", vec![record("e2s2"), record("e2s3"), Change::Finish]);
    let asked = |core: &mut Core| run(core).proposals.len();
    assert_eq!(asked(&mut core), 1);

    let observe = |core: &mut Core, id: &str, observed: Observed| {
        let change = Change::Observe { set: "e2s2".into(), observed };
        let view = send(core, "w", id, vec![change]);
        assert_eq!(view.ignored, []);
        set(&view, "e2s2").clone()
    };
    let all = Observed {
        left: Some(2),
        outcome: None,
        standard_met: Some(true),
        setup: "  safeties 5 ".into(),
    };
    let shown = observe(&mut core, "c2", all.clone()).observed;
    assert_eq!(shown, Observed { setup: "safeties 5".into(), ..all });
    assert_eq!(asked(&mut core), 1);
    // Someone helped, or it was too high: no success, and nothing to work a max out from.
    for (id, observed, max) in [
        ("c3", seen(Some(Outcome::Assisted), None), None),
        ("c4", seen(Some(Outcome::Missed), None), Some(kg(93.333))),
        ("c5", seen(None, Some(false)), None),
    ] {
        assert_eq!(observe(&mut core, id, observed).e1rm, max, "{id}");
        assert_eq!(asked(&mut core), 0, "{id}");
    }
    observe(&mut core, "c6", seen(None, None));
    assert_eq!(asked(&mut core), 1);
}
