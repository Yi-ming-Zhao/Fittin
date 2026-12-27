//! `fittin_engine::run`: what a workout and a manual change do to the state of a run
//! (design D2 and D3 of openspec/changes/fittin-2-0; audit B1, B6, B7).

mod common;

use std::collections::{BTreeMap, BTreeSet};

use common::*;
use fittin_engine::run::{
    Change, Checkpoint, Effect, Event, Ignored, Moved, Performed, PlannedCopy, Proposal,
    ProposalId, SetDone, State, TrackAt, TrackState, apply, next_day, replay, start,
    working_weight,
};
use fittin_plan::program::{
    AtEnd, MaxChange, MaxKind, Program, Reps, Role, Rule, Start, Then, When,
};

/// One track that starts at 100 kg, with one stage that has `rules`; one day, one slot.
fn one_track(rules: Vec<Rule>) -> Program {
    let tracks = vec![track("t", Start::Weight(kg(100.0)), vec![stage("s", "3x5 w", rules)])];
    let days = vec![vec![slot("squat", None, Some("t"), "")]];
    program(vec![], tracks, vec![block(vec![week(days.clone()), week(days)])], AtEnd::Finish)
}

fn weight_of(state: &State, track: &str) -> Option<f64> {
    state.tracks[track].weight.map(|weight| weight.value())
}

/// Whether `when` holds for `sets`: its rule adds 1 kg.
fn holds(when: &When, sets: Vec<SetDone>) -> bool {
    let program = one_track(vec![rule(when.clone(), vec![Then::Add(kg(1.0))])]);
    let mut state = start(&program, &Checkpoint::default());
    apply(&program, &mut state, &workout("w", day_at(0, 0, 0), vec![(0, sets)]));
    match working_weight(&program, &state, "t").map(|weight| weight.value()) {
        Some(101.0) => true,
        Some(100.0) => false,
        other => panic!("the weight became {other:?}"),
    }
}

fn reps_planned(reps: Reps) -> PlannedCopy {
    PlannedCopy { weight: Some(kg(100.0)), reps, rpe: None, optional: false }
}

fn with_rpe(reps: u32, value: Option<f64>) -> SetDone {
    let done = Performed { weight: Some(kg(100.0)), reps, rpe: value.map(rpe) };
    work(Some(planned(100.0, reps)), Some(done))
}

#[test]
fn all_sets_done_needs_every_planned_set_with_its_reps_at_its_weight() {
    let done = &When::AllSetsDone;
    let missed = &When::AnySetMissed;
    let good = as_planned(3, 100.0, 5);
    let one = |set: SetDone| vec![good[0], set, good[2]];
    let cases = [
        ("as planned", good.clone(), true),
        (
            "more reps and more weight",
            one(work(Some(planned(100.0, 5)), Some(did(102.5, 7)))),
            true,
        ),
        ("one rep short", one(work(Some(planned(100.0, 5)), Some(did(100.0, 4)))), false),
        // Audit B6: the reps alone are not enough when the bar was lighter.
        ("lighter", one(work(Some(planned(100.0, 5)), Some(did(99.999, 5)))), false),
        ("a planned set not done", one(work(Some(planned(100.0, 5)), None)), false),
    ];
    for (name, sets, all_done) in cases {
        assert_eq!(holds(done, sets.clone()), all_done, "{name}");
        assert_eq!(holds(missed, sets), !all_done, "{name}");
    }
}

#[test]
fn weights_are_compared_as_masses_whatever_their_units() {
    let pounds = |value: f64| Performed { weight: Some(lbs(value)), reps: 5, rpe: None };
    // 220.462 lb is 99.9999 kg, 220.463 lb is 100.0003 kg.
    let lighter = vec![work(Some(planned(100.0, 5)), Some(pounds(220.462)))];
    let heavier = vec![work(Some(planned(100.0, 5)), Some(pounds(220.463)))];
    assert!(!holds(&When::AllSetsDone, lighter.clone()));
    assert!(holds(&When::AnySetMissed, lighter));
    assert!(holds(&When::AllSetsDone, heavier));
}

#[test]
fn a_set_without_a_planned_weight_is_never_too_light() {
    let open = PlannedCopy { weight: None, reps: Reps::Fixed(5), rpe: None, optional: false };
    let no_weight = Performed { weight: None, reps: 5, rpe: None };
    assert!(holds(&When::AllSetsDone, vec![work(Some(open), Some(did(20.0, 5)))]));
    assert!(holds(&When::AllSetsDone, vec![work(Some(open), Some(no_weight))]));
    assert!(!holds(&When::AllSetsDone, vec![work(Some(open), Some(did(20.0, 4)))]));
    // A planned weight that was done without any weight was not done.
    assert!(!holds(&When::AllSetsDone, vec![work(Some(planned(100.0, 5)), Some(no_weight))]));
    assert!(holds(&When::AnySetMissed, vec![work(Some(planned(100.0, 5)), Some(no_weight))]));
}

#[test]
fn a_set_that_may_be_left_out_counts_only_when_it_was_done() {
    let optional = PlannedCopy { optional: true, ..planned(100.0, 3) };
    let first = work(Some(planned(100.0, 3)), Some(did(100.0, 3)));
    assert!(holds(&When::AllSetsDone, vec![first, work(Some(optional), None)]));
    assert!(!holds(&When::AnySetMissed, vec![first, work(Some(optional), None)]));
    assert!(holds(&When::AllSetsDone, vec![first, work(Some(optional), Some(did(100.0, 3)))]));
    assert!(!holds(&When::AllSetsDone, vec![first, work(Some(optional), Some(did(100.0, 2)))]));
    assert!(holds(&When::AnySetMissed, vec![first, work(Some(optional), Some(did(100.0, 2)))]));
}

#[test]
fn sets_the_lifter_added_are_not_judged_and_cannot_stand_in_for_planned_ones() {
    let added_poor = work(None, Some(did(40.0, 1)));
    let mut sets = as_planned(3, 100.0, 5);
    sets.push(added_poor);
    assert!(holds(&When::AllSetsDone, sets.clone()));
    assert!(!holds(&When::AnySetMissed, sets));
    // Nothing planned: neither done nor missed, and the top of no range.
    for when in [When::AllSetsDone, When::AnySetMissed, When::TopOfRange] {
        assert!(!holds(&when, vec![added_poor]), "{when:?}");
        let left_out = PlannedCopy { optional: true, ..planned(100.0, 5) };
        assert!(!holds(&when, vec![work(Some(left_out), None), added_poor]), "{when:?}");
    }
}

#[test]
fn the_reps_that_count_depend_on_how_they_were_asked_for() {
    // (what was asked, the fewest reps that do it, the reps at the top)
    let cases = [
        (Reps::Fixed(5), 5, 5),
        (Reps::Range { min: 8, max: 12 }, 8, 12),
        (Reps::Amrap { min: 5, cap: Some(10) }, 5, 10),
        (Reps::Amrap { min: 5, cap: None }, 5, 5),
        (Reps::Seconds(30), 30, 30),
    ];
    for (reps, least, most) in cases {
        let set = |done: u32| vec![work(Some(reps_planned(reps)), Some(did(100.0, done)))];
        assert!(holds(&When::AllSetsDone, set(least)), "{reps:?}");
        assert!(!holds(&When::AllSetsDone, set(least - 1)), "{reps:?}");
        assert!(holds(&When::AnySetMissed, set(least - 1)), "{reps:?}");
        assert!(holds(&When::TopOfRange, set(most)), "{reps:?}");
        assert!(!holds(&When::TopOfRange, set(most - 1)), "{reps:?}");
        assert!(holds(&When::TopOfRange, set(most + 1)), "{reps:?}");
    }
    // The top of the range also needs the weight, and every set.
    let range = reps_planned(Reps::Range { min: 8, max: 12 });
    assert!(!holds(&When::TopOfRange, vec![work(Some(range), Some(did(95.0, 12)))]));
    let two =
        vec![work(Some(range), Some(did(100.0, 12))), work(Some(range), Some(did(100.0, 11)))];
    assert!(!holds(&When::TopOfRange, two.clone()));
    assert!(holds(&When::AllSetsDone, two));
}

#[test]
fn last_set_reps_looks_at_the_last_set_that_was_done() {
    let when = When::LastSetReps { at_least: 8 };
    let first = work(Some(planned(100.0, 5)), Some(did(100.0, 5)));
    let amrap = |weight: f64, reps: u32| work(Some(planned(100.0, 5)), Some(did(weight, reps)));
    assert!(holds(&when, vec![first, amrap(100.0, 8)]));
    assert!(holds(&when, vec![first, amrap(102.5, 9)]));
    assert!(!holds(&when, vec![first, amrap(100.0, 7)]));
    // Many reps on a lighter bar are not the reps that were asked for.
    assert!(!holds(&when, vec![first, amrap(90.0, 12)]));
    // The order matters, not the best set.
    assert!(!holds(&when, vec![amrap(100.0, 12), first]));
    // A set that was not done is not the last one.
    assert!(holds(&when, vec![amrap(100.0, 8), work(Some(planned(100.0, 5)), None)]));
    // An added set has no planned weight to be lighter than.
    assert!(holds(&when, vec![first, work(None, Some(did(60.0, 8)))]));
    assert!(!holds(&when, vec![first, work(None, Some(did(60.0, 7)))]));
}

#[test]
fn rpe_at_most_needs_a_recorded_rpe_and_none_above_the_limit() {
    let when = When::RpeAtMost(rpe(8.0));
    assert!(holds(&when, vec![with_rpe(5, Some(7.0)), with_rpe(5, Some(8.0))]));
    assert!(!holds(&when, vec![with_rpe(5, Some(7.0)), with_rpe(5, Some(8.5))]));
    assert!(!holds(&when, vec![with_rpe(5, Some(9.0)), with_rpe(5, Some(7.0))]));
    assert!(holds(&when, vec![with_rpe(5, None), with_rpe(5, Some(6.5))]));
    // No RPE was entered: nothing is known, so nothing is assumed (design D5).
    assert!(!holds(&when, vec![with_rpe(5, None), with_rpe(5, None)]));
}

#[test]
fn all_needs_every_part_and_at_least_one() {
    let easy = vec![with_rpe(5, Some(7.0)); 3];
    let hard = vec![with_rpe(5, Some(9.5)); 3];
    let both = When::All(vec![When::AllSetsDone, When::RpeAtMost(rpe(8.0))]);
    assert!(holds(&both, easy.clone()));
    assert!(!holds(&both, hard.clone()));
    assert!(!holds(&When::All(vec![When::RpeAtMost(rpe(8.0)), When::AnySetMissed]), easy.clone()));
    assert!(!holds(&When::All(vec![]), easy));
    assert!(holds(&When::All(vec![When::All(vec![When::AllSetsDone])]), hard));
}

#[test]
fn warm_ups_are_not_judged_and_a_session_without_a_work_set_is_no_result() {
    let warm_up = |done: Option<Performed>| SetDone {
        role: Role::Warmup,
        planned: Some(planned(60.0, 5)),
        done,
    };
    let mut sets = as_planned(3, 100.0, 5);
    sets.insert(0, warm_up(None));
    sets.insert(1, warm_up(Some(did(40.0, 1))));
    assert!(holds(&When::AllSetsDone, sets));

    // Audit B7: a skipped exercise is not a failed one. Every work set was left undone,
    // with or without warm-ups before, and no rule fires, not even "a set was missed".
    let undone = vec![work(Some(planned(100.0, 5)), None); 3];
    let mut warmed = undone.clone();
    warmed.insert(0, warm_up(Some(did(60.0, 5))));
    for sets in [vec![], undone, warmed] {
        for when in [When::AnySetMissed, When::AllSetsDone, When::LastSetReps { at_least: 1 }] {
            assert!(!holds(&when, sets.clone()), "{when:?}");
        }
    }
    // One work set done, the others not: that is a session, and sets were missed.
    let stopped = vec![
        work(Some(planned(100.0, 5)), Some(did(100.0, 5))),
        work(Some(planned(100.0, 5)), None),
    ];
    assert!(holds(&When::AnySetMissed, stopped));
}

#[test]
fn the_first_rule_that_holds_is_applied_and_only_that_one() {
    let rules = vec![
        rule(When::AnySetMissed, vec![Then::Subtract(kg(10.0))]),
        rule(When::AllSetsDone, vec![Then::Add(kg(5.0))]),
        rule(When::AllSetsDone, vec![Then::Add(kg(50.0))]),
    ];
    let program = one_track(rules);
    let mut state = start(&program, &Checkpoint::default());
    let good = workout("w1", day_at(0, 0, 0), vec![(0, as_planned(3, 100.0, 5))]);
    let effects = apply(&program, &mut state, &good);
    assert_eq!(
        effects,
        vec![
            Effect::Rule { track: "t".into(), stage: "s".into(), rule: 1 },
            Effect::Working { track: "t".into(), from: Some(kg(100.0)), to: kg(105.0) },
            Effect::DayDone(day_at(0, 0, 0)),
            Effect::Week { from: week_at(0, 0, 0), to: week_at(0, 0, 1) },
        ]
    );
    let bad = vec![work(Some(planned(105.0, 5)), Some(did(105.0, 3)))];
    let effects = apply(&program, &mut state, &workout("w2", day_at(0, 1, 0), vec![(0, bad)]));
    assert_eq!(effects[0], Effect::Rule { track: "t".into(), stage: "s".into(), rule: 0 });
    assert_eq!(weight_of(&state, "t"), Some(95.0));
}

/// A program for the actions: a track in kilograms with two stages, and a squat max.
fn ladder(then: Vec<Then>) -> Program {
    let stages = vec![
        stage("5x3", "5x3 w", vec![rule(When::AllSetsDone, then)]),
        stage("6x2", "6x2 w", vec![]),
    ];
    let tracks = vec![track("t", Start::Weight(kg(100.0)), stages)];
    let days = vec![vec![slot("squat", Some("squat"), Some("t"), "")]];
    let weeks = vec![week(days.clone()), week(days.clone()), week(days)];
    program(vec![own("squat", MaxKind::TrainingMax)], tracks, vec![block(weeks)], AtEnd::Finish)
}

/// The effects of one good session on [`ladder`], without the day and week ones.
fn after_good_session(then: Vec<Then>) -> (State, Vec<Effect>) {
    let program = ladder(then);
    let mut state = start(&program, &Checkpoint::default());
    let event = workout("w1", day_at(0, 0, 0), vec![(0, as_planned(5, 100.0, 3))]);
    let mut effects = apply(&program, &mut state, &event);
    assert_eq!(effects.remove(0), Effect::Rule { track: "t".into(), stage: "5x3".into(), rule: 0 });
    effects.truncate(effects.len() - 2);
    (state, effects)
}

fn working(from: f64, to: Weight) -> Effect {
    Effect::Working { track: "t".into(), from: Some(kg(from)), to }
}

use fittin_core::Weight;

#[test]
fn add_and_subtract_step_the_working_weight_in_its_own_unit() {
    let (state, effects) = after_good_session(vec![Then::Add(kg(2.5))]);
    assert_eq!(effects, vec![working(100.0, kg(102.5))]);
    let moved = Moved { from: kg(100.0), by: kg(2.5), heavier: true };
    let expected = TrackState { weight: Some(kg(102.5)), stage: "5x3".into(), moved: Some(moved) };
    assert_eq!(state.tracks["t"], expected);

    let (state, effects) = after_good_session(vec![Then::Subtract(kg(7.5))]);
    assert_eq!(effects, vec![working(100.0, kg(92.5))]);
    let moved = Moved { from: kg(100.0), by: kg(7.5), heavier: false };
    assert_eq!(state.tracks["t"].moved, Some(moved));

    // A step in pounds on a kilogram track: 5 lb is 2.268 kg, and the track stays in kg.
    let (state, _) = after_good_session(vec![Then::Add(lbs(5.0))]);
    assert_eq!(state.tracks["t"].weight, Some(kg(102.268)));

    // Never below nothing.
    let (state, effects) = after_good_session(vec![Then::Subtract(kg(250.0))]);
    assert_eq!(effects, vec![working(100.0, kg(0.0))]);
    assert_eq!(state.tracks["t"].weight, Some(kg(0.0)));
}

#[test]
fn scale_takes_a_share_and_is_not_a_step() {
    let (state, effects) = after_good_session(vec![Then::Scale(pct(85.0))]);
    assert_eq!(effects, vec![working(100.0, kg(85.0))]);
    let expected = TrackState { weight: Some(kg(85.0)), stage: "5x3".into(), moved: None };
    assert_eq!(state.tracks["t"], expected);
    // After a step, a share forgets the step: the weight is no longer "last time + 5".
    let (state, effects) = after_good_session(vec![Then::Add(kg(5.0)), Then::Scale(pct(90.0))]);
    assert_eq!(effects, vec![working(100.0, kg(105.0)), working(105.0, kg(94.5))]);
    assert_eq!(state.tracks["t"].moved, None);
}

#[test]
fn go_to_stage_changes_the_stage_when_the_track_has_it() {
    let (state, effects) = after_good_session(vec![Then::GoToStage("6x2".into())]);
    assert_eq!(
        effects,
        vec![Effect::Stage { track: "t".into(), from: "5x3".into(), to: "6x2".into() }]
    );
    assert_eq!(state.tracks["t"].stage, "6x2");
    assert_eq!(state.tracks["t"].weight, Some(kg(100.0)));

    let (state, effects) = after_good_session(vec![Then::GoToStage("7x1".into())]);
    assert_eq!(effects, vec![Effect::Ignored(Ignored::NoSuchStage)]);
    assert_eq!(state.tracks["t"].stage, "5x3");
}

#[test]
fn raise_max_only_proposes() {
    let raise = Then::RaiseMax { lift: "squat".into(), by: kg(5.0) };
    let (state, effects) = after_good_session(vec![raise.clone(), raise, Then::Add(kg(2.5))]);
    let id = ProposalId::Rule { workout: "w1".into(), track: "t".into(), lift: "squat".into() };
    let proposal = Proposal { id, lift: "squat".into(), add: kg(5.0) };
    // The same proposal twice is one proposal; what follows it is still done.
    assert_eq!(effects, vec![Effect::Proposed(proposal.clone()), working(100.0, kg(102.5))]);
    assert_eq!(state.proposals, vec![proposal]);
    assert_eq!(state.maxes, BTreeMap::new());
}

#[test]
fn a_session_that_moves_nothing_ends_the_memory_of_the_last_step() {
    let program = ladder(vec![Then::Add(kg(2.5))]);
    let mut state = start(&program, &Checkpoint::default());
    apply(
        &program,
        &mut state,
        &workout("w1", day_at(0, 0, 0), vec![(0, as_planned(5, 100.0, 3))]),
    );
    assert!(state.tracks["t"].moved.is_some());
    // Skipped: no result, the step is still the last thing that happened.
    let skipped = vec![work(Some(planned(102.5, 3)), None); 5];
    apply(&program, &mut state, &workout("w2", day_at(0, 1, 0), vec![(0, skipped)]));
    assert!(state.tracks["t"].moved.is_some());
    // Trained and missed: the weight stays, and it is no longer "last time + 2.5".
    let missed = vec![work(Some(planned(102.5, 3)), Some(did(102.5, 2))); 5];
    let effects = apply(&program, &mut state, &workout("w3", day_at(0, 2, 0), vec![(0, missed)]));
    assert_eq!(state.tracks["t"].moved, None);
    assert_eq!(state.tracks["t"].weight, Some(kg(102.5)));
    assert_eq!(effects, vec![Effect::DayDone(day_at(0, 2, 0)), Effect::Finished]);
}

/// Tracks that start in each of the four ways, and lifts to rest on.
fn starts() -> Program {
    let add =
        |by: f64| vec![stage("s", "3x5 w", vec![rule(When::AllSetsDone, vec![Then::Add(kg(by))])])];
    let tracks = vec![
        track("asked", Start::Ask, add(2.5)),
        track("named", Start::Weight(lbs(135.0)), add(2.5)),
        track("of-max", Start::OfMax { lift: "squat".into(), share: pct(85.0) }, add(5.0)),
        track("of-track", Start::OfTrack { track: "of-max".into(), share: pct(70.0) }, add(2.5)),
        track("of-asked", Start::OfTrack { track: "asked".into(), share: pct(50.0) }, add(2.5)),
    ];
    let slots = vec![
        slot("row", None, Some("asked"), ""),
        slot("press", None, Some("named"), ""),
        slot("squat", Some("squat"), Some("of-max"), ""),
        slot("front-squat", None, Some("of-track"), ""),
        slot("curl", None, Some("of-asked"), ""),
    ];
    let lifts = vec![
        own("squat", MaxKind::TrainingMax),
        own("bench", MaxKind::OneRepMax),
        of_lift("pause-squat", "squat", 90.0),
        of_lift("pin-squat", "pause-squat", 50.0),
    ];
    let weeks = vec![week(vec![slots.clone()]), week(vec![slots.clone()]), week(vec![slots])];
    program(lifts, tracks, vec![block(weeks)], AtEnd::Finish)
}

fn squat_max(max: f64) -> Checkpoint {
    Checkpoint { maxes: BTreeMap::from([("squat".to_string(), kg(max))]), ..Checkpoint::default() }
}

#[test]
fn a_track_that_asks_takes_the_heaviest_work_set_of_its_first_session() {
    let program = starts();
    let mut state = start(&program, &squat_max(200.0));
    assert_eq!(working_weight(&program, &state, "asked"), None);
    let open = PlannedCopy { weight: None, reps: Reps::Fixed(5), rpe: None, optional: false };
    let sets = vec![
        SetDone { role: Role::Warmup, planned: None, done: Some(did(90.0, 5)) },
        work(Some(open), Some(did(60.0, 5))),
        work(Some(open), Some(did(62.5, 5))),
        work(Some(open), Some(Performed { weight: None, reps: 5, rpe: None })),
        work(Some(open), Some(did(60.0, 5))),
    ];
    let effects = apply(&program, &mut state, &workout("w1", day_at(0, 0, 0), vec![(0, sets)]));
    // The weight the lifter chose becomes the working weight, and then the rule adds to it.
    assert_eq!(
        effects[..3],
        [
            Effect::Working { track: "asked".into(), from: None, to: kg(62.5) },
            Effect::Rule { track: "asked".into(), stage: "s".into(), rule: 0 },
            Effect::Working { track: "asked".into(), from: Some(kg(62.5)), to: kg(65.0) },
        ]
    );
    assert_eq!(working_weight(&program, &state, "asked"), Some(kg(65.0)));

    // Without any weight there is nothing to take, and nothing to add to.
    let mut state = start(&program, &squat_max(200.0));
    let bodyweight = work(Some(open), Some(Performed { weight: None, reps: 5, rpe: None }));
    let event = workout("w1", day_at(0, 0, 0), vec![(0, vec![bodyweight; 3])]);
    let effects = apply(&program, &mut state, &event);
    assert_eq!(effects[0], Effect::Rule { track: "asked".into(), stage: "s".into(), rule: 0 });
    assert_eq!(effects.len(), 3, "{effects:?}");
    assert_eq!(state.tracks["asked"].weight, None);
}

#[test]
fn a_track_follows_its_start_until_its_first_session_and_then_stands_alone() {
    let program = starts();
    let mut state = start(&program, &squat_max(200.0));
    let weights = |state: &State| {
        ["named", "of-max", "of-track", "of-asked"].map(|id| working_weight(&program, state, id))
    };
    assert_eq!(weights(&state), [Some(lbs(135.0)), Some(kg(170.0)), Some(kg(119.0)), None]);
    assert!(state.tracks.values().all(|track| track.weight.is_none()));

    // Before the first session, a corrected max is a corrected start.
    let change = Event::Change(Change::SetMax { lift: "squat".into(), max: kg(180.0) });
    apply(&program, &mut state, &change);
    assert_eq!(weights(&state), [Some(lbs(135.0)), Some(kg(153.0)), Some(kg(107.1)), None]);

    // A session on the squat track that misses reps fires no rule, and still gives the
    // track its own weight. No effect says so, because the weight did not change.
    let missed = vec![work(Some(planned(153.0, 5)), Some(did(153.0, 4))); 3];
    let effects = apply(&program, &mut state, &workout("w1", day_at(0, 0, 0), vec![(2, missed)]));
    assert_eq!(effects.len(), 2, "{effects:?}");
    assert_eq!(state.tracks["of-max"].weight, Some(kg(153.0)));
    assert_eq!(state.tracks["of-track"].weight, None);

    // From now on the max no longer moves it; the track that rests on it follows it.
    let change = Event::Change(Change::SetMax { lift: "squat".into(), max: kg(220.0) });
    apply(&program, &mut state, &change);
    assert_eq!(weights(&state), [Some(lbs(135.0)), Some(kg(153.0)), Some(kg(107.1)), None]);

    // A skipped session does not count as a first session.
    let skipped = vec![work(Some(planned(107.0, 5)), None); 3];
    apply(&program, &mut state, &workout("w2", day_at(0, 1, 0), vec![(3, skipped)]));
    assert_eq!(state.tracks["of-track"].weight, None);
    // A good one fixes the derived weight and then adds to it.
    let good = as_planned(3, 107.1, 5);
    let effects = apply(&program, &mut state, &workout("w3", day_at(0, 2, 0), vec![(3, good)]));
    assert_eq!(
        effects[1],
        Effect::Working { track: "of-track".into(), from: Some(kg(107.1)), to: kg(109.6) }
    );

    // A share of a track that asks: known once that track has its weight.
    let set = Change::SetWorking { track: "asked".into(), weight: kg(41.0) };
    apply(&program, &mut state, &Event::Change(set));
    assert_eq!(working_weight(&program, &state, "of-asked"), Some(kg(20.5)));
}

#[test]
fn slots_that_share_a_track_are_judged_together() {
    let tracks = vec![track(
        "t",
        Start::Weight(kg(100.0)),
        vec![stage("s", "3x5 w", vec![rule(When::AllSetsDone, vec![Then::Add(kg(5.0))])])],
    )];
    let day = vec![
        slot("squat", None, Some("t"), ""),
        slot("curl", None, None, "3x10"),
        slot("pause-squat", None, Some("t"), "2x3 w"),
    ];
    let program = program(vec![], tracks, vec![block(vec![week(vec![day])])], AtEnd::Repeat);
    let run = |second: Vec<SetDone>, curls: Vec<SetDone>| {
        let mut state = start(&program, &Checkpoint::default());
        let slots = vec![(0, as_planned(3, 100.0, 5)), (1, curls), (2, second), (7, vec![])];
        let effects = apply(&program, &mut state, &workout("w", day_at(0, 0, 0), slots));
        (weight_of(&state, "t"), effects)
    };
    let failed_curls = vec![work(Some(planned(20.0, 10)), Some(did(20.0, 2)))];
    // A slot that is not in the day is said and skipped; a slot without a track moves nothing.
    let (weight, effects) = run(as_planned(2, 100.0, 3), failed_curls.clone());
    assert_eq!(weight, Some(105.0));
    assert_eq!(effects[0], Effect::Ignored(Ignored::NoSuchSlot));
    assert_eq!(effects.len(), 5, "{effects:?}");
    // One missed set in the second slot, and the track as a whole was not done.
    let short = vec![work(Some(planned(100.0, 3)), Some(did(100.0, 2)))];
    assert_eq!(run(short, failed_curls).0, Some(100.0));
}

/// Two blocks: two weeks of two days with a review, then one week of one day.
fn two_blocks(at_end: AtEnd) -> Program {
    let rules = vec![rule(When::AllSetsDone, vec![Then::Add(kg(5.0))])];
    let tracks = vec![track("t", Start::Weight(kg(100.0)), vec![stage("s", "3x5 w", rules)])];
    let day = || vec![slot("squat", Some("squat"), Some("t"), "")];
    let mut first = block(vec![week(vec![day(), day()]), week(vec![day(), day()])]);
    first.review = vec![
        MaxChange { lift: "squat".into(), add: kg(5.0) },
        MaxChange { lift: "bench".into(), add: lbs(5.0) },
    ];
    let second = block(vec![week(vec![day()])]);
    let lifts = vec![own("squat", MaxKind::TrainingMax), own("bench", MaxKind::OneRepMax)];
    program(lifts, tracks, vec![first, second], at_end)
}

fn review(round: u32, lift: &str, add: Weight) -> Proposal {
    Proposal {
        id: ProposalId::Review { round, block: 0, lift: lift.into() },
        lift: lift.into(),
        add,
    }
}

fn train(
    program: &Program,
    state: &mut State,
    id: &str,
    block: u32,
    week: u32,
    day: u32,
) -> Vec<Effect> {
    let sets = vec![work(None, Some(did(50.0, 5)))];
    apply(program, state, &workout(id, day_at(block, week, day), vec![(0, sets)]))
}

#[test]
fn days_of_a_week_can_be_done_in_any_order_and_the_week_ends_with_its_last_day() {
    let program = two_blocks(AtEnd::Finish);
    let mut state = start(&program, &Checkpoint::default());
    assert_eq!(next_day(&program, &state), Some(day_at(0, 0, 0)));

    // The second day first.
    let effects = train(&program, &mut state, "w1", 0, 0, 1);
    assert_eq!(effects, vec![Effect::DayDone(day_at(0, 0, 1))]);
    assert_eq!(state.done_days, BTreeSet::from([1]));
    assert_eq!(next_day(&program, &state), Some(day_at(0, 0, 0)));

    // The same day again is a workout, and not a second day of the week.
    assert_eq!(train(&program, &mut state, "w2", 0, 0, 1), vec![]);
    assert_eq!(state.week, week_at(0, 0, 0));

    // A day of another week moves nothing either, but its lifting is judged.
    let ahead = workout("w3", day_at(0, 1, 0), vec![(0, as_planned(3, 100.0, 5))]);
    let effects = apply(&program, &mut state, &ahead);
    assert_eq!(effects.len(), 2, "{effects:?}");
    assert_eq!(weight_of(&state, "t"), Some(105.0));
    assert_eq!((state.week, &state.done_days), (week_at(0, 0, 0), &BTreeSet::from([1])));

    let effects = train(&program, &mut state, "w4", 0, 0, 0);
    assert_eq!(
        effects,
        vec![
            Effect::DayDone(day_at(0, 0, 0)),
            Effect::Week { from: week_at(0, 0, 0), to: week_at(0, 0, 1) },
        ]
    );
    assert_eq!((state.week, state.done_days.len()), (week_at(0, 0, 1), 0));
    assert_eq!(next_day(&program, &state), Some(day_at(0, 1, 0)));
}

#[test]
fn the_end_of_a_block_proposes_its_review_and_the_end_of_the_program_finishes_it() {
    let program = two_blocks(AtEnd::Finish);
    let checkpoint = Checkpoint { week: week_at(0, 0, 1), ..squat_max(180.0) };
    let mut state = start(&program, &checkpoint);
    train(&program, &mut state, "w1", 0, 1, 0);
    assert_eq!(state.proposals, vec![]);
    let effects = train(&program, &mut state, "w2", 0, 1, 1);
    let proposals = vec![review(0, "squat", kg(5.0)), review(0, "bench", lbs(5.0))];
    assert_eq!(
        effects,
        vec![
            Effect::DayDone(day_at(0, 1, 1)),
            Effect::Proposed(proposals[0].clone()),
            Effect::Proposed(proposals[1].clone()),
            Effect::Week { from: week_at(0, 0, 1), to: week_at(0, 1, 0) },
        ]
    );
    assert_eq!(state.proposals, proposals);
    assert_eq!(state.maxes["squat"], kg(180.0), "a proposal changes nothing by itself");
    assert!(!state.finished);

    // The last day of the last block. Audit B1: the program is over and says so; it does
    // not show "week 1" again while handing out the loads of the last week.
    let effects = train(&program, &mut state, "w3", 1, 0, 0);
    assert_eq!(effects, vec![Effect::DayDone(day_at(1, 0, 0)), Effect::Finished]);
    assert!(state.finished);
    assert_eq!(state.week, week_at(0, 1, 0));
    assert_eq!(next_day(&program, &state), None);
    assert_eq!(state.proposals.len(), 2, "the last block has no review");

    // More lifting after the end is still judged, and is no day of the program.
    let more = workout("w4", day_at(1, 0, 0), vec![(0, as_planned(3, 100.0, 5))]);
    let effects = apply(&program, &mut state, &more);
    assert_eq!(effects.len(), 2, "{effects:?}");
    assert_eq!(weight_of(&state, "t"), Some(105.0));
    assert!(state.finished);
}

#[test]
fn a_program_that_repeats_starts_a_new_round_with_everything_it_has_reached() {
    let program = two_blocks(AtEnd::Repeat);
    let checkpoint = Checkpoint { week: week_at(3, 1, 0), ..squat_max(180.0) };
    let mut state = start(&program, &checkpoint);
    let last = workout(
        "w1",
        DayRef { week: week_at(3, 1, 0), day: 0 },
        vec![(0, as_planned(3, 100.0, 5))],
    );
    let effects = apply(&program, &mut state, &last);
    assert_eq!(effects[3], Effect::Week { from: week_at(3, 1, 0), to: week_at(4, 0, 0) });
    assert_eq!((state.week, state.finished), (week_at(4, 0, 0), false));
    assert_eq!(weight_of(&state, "t"), Some(105.0));
    assert_eq!(next_day(&program, &state), Some(DayRef { week: week_at(4, 0, 0), day: 0 }));

    // A workout of the round before is no day of this round.
    let old = workout("w2", DayRef { week: week_at(3, 0, 0), day: 0 }, vec![]);
    assert_eq!(apply(&program, &mut state, &old), vec![]);

    // The review of each round has its own name, so one answer is not taken for the next.
    for (day, week) in [(0, 0), (1, 0), (0, 1), (1, 1)] {
        let at = DayRef { week: week_at(4, 0, week), day };
        apply(&program, &mut state, &workout("w", at, vec![]));
    }
    assert_eq!(state.proposals, vec![review(4, "squat", kg(5.0)), review(4, "bench", lbs(5.0))]);
    assert_eq!(state.week, week_at(4, 1, 0));
}

use fittin_engine::run::DayRef;

#[test]
fn a_workout_for_a_day_the_program_does_not_have_does_nothing() {
    let program = two_blocks(AtEnd::Finish);
    let mut state = start(&program, &Checkpoint::default());
    let before = state.clone();
    for (block, week, day) in [(0, 0, 2), (0, 2, 0), (2, 0, 0), (1, 1, 0)] {
        let event = workout("w", day_at(block, week, day), vec![(0, as_planned(3, 100.0, 5))]);
        assert_eq!(apply(&program, &mut state, &event), vec![Effect::Ignored(Ignored::NoSuchDay)]);
    }
    assert_eq!(state, before);
}

#[test]
fn days_marked_done_in_a_checkpoint_count_and_unknown_ones_do_not() {
    let program = two_blocks(AtEnd::Finish);
    // A 1.x plan imported in the middle of a week, with a day number that is not there.
    let checkpoint = Checkpoint { done_days: BTreeSet::from([0, 9]), ..Checkpoint::default() };
    let mut state = start(&program, &checkpoint);
    assert_eq!(next_day(&program, &state), Some(day_at(0, 0, 1)));
    let effects = train(&program, &mut state, "w1", 0, 0, 1);
    assert_eq!(effects[1], Effect::Week { from: week_at(0, 0, 0), to: week_at(0, 0, 1) });

    // Only the unknown day is "done": the week still has both of its days to do.
    let checkpoint = Checkpoint { done_days: BTreeSet::from([9, 10]), ..Checkpoint::default() };
    let mut state = start(&program, &checkpoint);
    assert_eq!(train(&program, &mut state, "w1", 0, 0, 0), vec![Effect::DayDone(day_at(0, 0, 0))]);
    assert_eq!(state.week, week_at(0, 0, 0));

    // A place that is not in the program has no next day.
    let nowhere = Checkpoint { week: week_at(0, 5, 0), ..Checkpoint::default() };
    assert_eq!(next_day(&program, &start(&program, &nowhere)), None);
}

#[test]
fn start_gives_every_track_a_stage_and_takes_the_rest_from_the_checkpoint() {
    let mut program = ladder(vec![]);
    program.tracks.push(track("empty", Start::Ask, vec![]));
    let state = start(&program, &Checkpoint::default());
    let first = TrackState { weight: None, stage: "5x3".into(), moved: None };
    assert_eq!(state.tracks, BTreeMap::from([("t".to_string(), first)]));
    assert_eq!(
        (
            state.week,
            state.finished,
            state.done_days.len(),
            state.maxes.len(),
            state.proposals.len()
        ),
        (week_at(0, 0, 0), false, 0, 0, 0)
    );

    let at = |weight: Option<Weight>, stage: Option<&str>| Checkpoint {
        week: week_at(2, 0, 1),
        done_days: BTreeSet::from([0]),
        maxes: BTreeMap::from([("squat".to_string(), lbs(405.0))]),
        tracks: BTreeMap::from([(
            "t".to_string(),
            TrackAt { weight, stage: stage.map(Into::into) },
        )]),
        finished: false,
    };
    let state = start(&program, &at(Some(kg(142.5)), Some("6x2")));
    let expected = TrackState { weight: Some(kg(142.5)), stage: "6x2".into(), moved: None };
    assert_eq!(state.tracks["t"], expected);
    assert_eq!(state.week, week_at(2, 0, 1));
    assert_eq!(state.done_days, BTreeSet::from([0]));
    assert_eq!(state.maxes["squat"], lbs(405.0));
    // A stage the track does not have falls back to the first one; the weight stays.
    let state = start(&program, &at(Some(kg(142.5)), Some("9x9")));
    assert_eq!(state.tracks["t"], TrackState { stage: "5x3".into(), ..expected });
    assert_eq!(start(&program, &at(None, None)).tracks["t"].weight, None);
}

fn change(program: &Program, state: &mut State, change: Change) -> Vec<Effect> {
    apply(program, state, &Event::Change(change))
}

#[test]
fn a_max_can_be_set_for_a_lift_that_has_its_own() {
    let program = starts();
    let mut state = start(&program, &Checkpoint::default());
    let set = |lift: &str, max: Weight| Change::SetMax { lift: lift.into(), max };
    assert_eq!(
        change(&program, &mut state, set("squat", kg(200.0))),
        vec![Effect::Max { lift: "squat".into(), from: None, to: kg(200.0) }]
    );
    assert_eq!(
        change(&program, &mut state, set("squat", lbs(455.0))),
        vec![Effect::Max { lift: "squat".into(), from: Some(kg(200.0)), to: lbs(455.0) }]
    );
    assert_eq!(state.maxes, BTreeMap::from([("squat".to_string(), lbs(455.0))]));
    let ignored = |why| vec![Effect::Ignored(why)];
    assert_eq!(
        change(&program, &mut state, set("pause-squat", kg(1.0))),
        ignored(Ignored::NotAnOwnMax)
    );
    assert_eq!(
        change(&program, &mut state, set("deadlift", kg(1.0))),
        ignored(Ignored::NoSuchLift)
    );
    assert_eq!(state.maxes.len(), 1);
}

#[test]
fn a_working_weight_and_a_stage_can_be_set_by_hand() {
    let program = ladder(vec![Then::Add(kg(2.5))]);
    let mut state = start(&program, &Checkpoint::default());
    apply(
        &program,
        &mut state,
        &workout("w1", day_at(0, 0, 0), vec![(0, as_planned(5, 100.0, 3))]),
    );
    let weight = |track: &str, weight: Weight| Change::SetWorking { track: track.into(), weight };
    let stage =
        |track: &str, stage: &str| Change::SetStage { track: track.into(), stage: stage.into() };
    let ignored = |why| vec![Effect::Ignored(why)];

    assert_eq!(
        change(&program, &mut state, weight("t", lbs(225.0))),
        vec![working(102.5, lbs(225.0))]
    );
    // Set by hand, so no longer explained by the last step.
    let expected = TrackState { weight: Some(lbs(225.0)), stage: "5x3".into(), moved: None };
    assert_eq!(state.tracks["t"], expected);
    assert_eq!(change(&program, &mut state, weight("x", kg(1.0))), ignored(Ignored::NoSuchTrack));

    assert_eq!(
        change(&program, &mut state, stage("t", "6x2")),
        vec![Effect::Stage { track: "t".into(), from: "5x3".into(), to: "6x2".into() }]
    );
    assert_eq!(state.tracks["t"].stage, "6x2");
    assert_eq!(change(&program, &mut state, stage("t", "1x1")), ignored(Ignored::NoSuchStage));
    assert_eq!(change(&program, &mut state, stage("x", "6x2")), ignored(Ignored::NoSuchTrack));
    assert_eq!(state.tracks["t"].stage, "6x2");
    assert_eq!(state.tracks.len(), 1);

    // A track in the state that the program does not have is not a track either.
    state.tracks.insert("ghost".into(), expected);
    assert_eq!(change(&program, &mut state, stage("ghost", "6x2")), ignored(Ignored::NoSuchTrack));
}

#[test]
fn go_to_moves_to_a_week_of_this_round_and_starts_it_fresh() {
    let program = two_blocks(AtEnd::Finish);
    let checkpoint = Checkpoint { week: week_at(2, 1, 0), ..Checkpoint::default() };
    let mut state = start(&program, &checkpoint);
    train(&program, &mut state, "w1", 0, 0, 0);
    let last = workout("w1", DayRef { week: week_at(2, 1, 0), day: 0 }, vec![]);
    apply(&program, &mut state, &last);
    assert!(state.finished);
    assert_eq!(state.done_days.len(), 1);

    let go = |block, week| Change::GoTo { block, week };
    for (block, week) in [(0, 2), (2, 0), (1, 1)] {
        let effects = change(&program, &mut state, go(block, week));
        assert_eq!(effects, vec![Effect::Ignored(Ignored::NoSuchWeek)]);
        assert!(state.finished);
    }
    let effects = change(&program, &mut state, go(0, 1));
    assert_eq!(effects, vec![Effect::Week { from: week_at(2, 1, 0), to: week_at(2, 0, 1) }]);
    assert_eq!((state.week, state.finished, state.done_days.len()), (week_at(2, 0, 1), false, 0));
    assert_eq!(next_day(&program, &state), Some(DayRef { week: week_at(2, 0, 1), day: 0 }));
}

#[test]
fn a_skipped_day_is_done_without_a_result() {
    let program = two_blocks(AtEnd::Finish);
    let mut state =
        start(&program, &Checkpoint { week: week_at(0, 0, 1), ..Checkpoint::default() });
    let skip = |day| Change::SkipDay { day };
    let ignored = |why| vec![Effect::Ignored(why)];
    assert_eq!(change(&program, &mut state, skip(2)), ignored(Ignored::NoSuchDay));
    assert_eq!(state.done_days.len(), 0);
    assert_eq!(change(&program, &mut state, skip(1)), vec![Effect::DayDone(day_at(0, 1, 1))]);
    assert_eq!(change(&program, &mut state, skip(1)), ignored(Ignored::DayAlreadyDone));
    assert_eq!(weight_of(&state, "t"), None, "skipping judges nothing");
    // Skipping the last day ends the week and the block like training it would.
    let effects = change(&program, &mut state, skip(0));
    assert_eq!(effects.len(), 4, "{effects:?}");
    assert_eq!(effects[3], Effect::Week { from: week_at(0, 0, 1), to: week_at(0, 1, 0) });
    assert_eq!(state.proposals.len(), 2);
    assert_eq!(
        change(&program, &mut state, skip(0)),
        vec![Effect::DayDone(day_at(1, 0, 0)), Effect::Finished]
    );
    assert_eq!(change(&program, &mut state, skip(0)), ignored(Ignored::ProgramFinished));
}

#[test]
fn a_proposal_changes_the_max_only_when_it_is_accepted() {
    let program = two_blocks(AtEnd::Finish);
    let reviewed = || {
        let mut state = start(&program, &Checkpoint { week: week_at(0, 0, 1), ..squat_max(180.0) });
        change(&program, &mut state, Change::SkipDay { day: 0 });
        change(&program, &mut state, Change::SkipDay { day: 1 });
        state
    };
    let decide =
        |lift: &str, accept| Change::Decide { proposal: review(0, lift, kg(0.0)).id, accept };

    let mut state = reviewed();
    assert_eq!(
        change(&program, &mut state, decide("squat", true)),
        vec![Effect::Max { lift: "squat".into(), from: Some(kg(180.0)), to: kg(185.0) }]
    );
    assert_eq!(state.maxes["squat"], kg(185.0));
    assert_eq!(state.proposals, vec![review(0, "bench", lbs(5.0))]);
    // Answered once: the same answer again finds nothing to answer.
    let again = change(&program, &mut state, decide("squat", true));
    assert_eq!(again, vec![Effect::Ignored(Ignored::NoSuchProposal)]);
    assert_eq!(state.maxes["squat"], kg(185.0));

    // A raise for a lift whose max was never entered has nothing to add to.
    assert_eq!(
        change(&program, &mut state, decide("bench", true)),
        vec![Effect::Ignored(Ignored::NoMax)]
    );
    assert_eq!((state.proposals.len(), state.maxes.len()), (0, 1));

    let mut state = reviewed();
    let declined = change(&program, &mut state, decide("squat", false));
    assert_eq!(declined, vec![Effect::Declined(review(0, "squat", kg(0.0)).id)]);
    assert_eq!(state.maxes["squat"], kg(180.0));
    assert_eq!(state.proposals, vec![review(0, "bench", lbs(5.0))]);

    // The raise is added in the unit of the max: 5 lb on a kilogram bench max.
    let mut state = reviewed();
    change(&program, &mut state, Change::SetMax { lift: "bench".into(), max: kg(120.0) });
    change(&program, &mut state, decide("bench", true));
    assert_eq!(state.maxes["bench"], kg(122.268));
}

#[test]
fn replay_is_the_fold_of_apply_and_keeps_what_each_event_did() {
    let program = two_blocks(AtEnd::Repeat);
    let checkpoint = squat_max(180.0);
    let events = vec![
        workout("w1", day_at(0, 0, 0), vec![(0, as_planned(3, 100.0, 5))]),
        Event::Change(Change::SetMax { lift: "bench".into(), max: lbs(225.0) }),
        workout("w2", day_at(0, 0, 1), vec![(0, as_planned(3, 105.0, 5))]),
        Event::Change(Change::SkipDay { day: 7 }),
        workout("w3", day_at(0, 1, 1), vec![(0, vec![work(Some(planned(110.0, 5)), None)])]),
        Event::Change(Change::SkipDay { day: 0 }),
        Event::Change(Change::Decide { proposal: review(0, "bench", lbs(5.0)).id, accept: true }),
    ];
    let whole = replay(&program, &checkpoint, &events);
    assert_eq!(whole.log.len(), events.len());
    assert_eq!(whole.log[3], vec![Effect::Ignored(Ignored::NoSuchDay)]);
    assert_eq!(whole.state.maxes["bench"], lbs(230.0));
    assert_eq!(whole.state.week, week_at(0, 1, 0));
    assert_eq!(weight_of(&whole.state, "t"), Some(110.0));

    // The same events give the same state, and every prefix is the state at that time.
    assert_eq!(replay(&program, &checkpoint, &events), whole);
    let mut state = start(&program, &checkpoint);
    for (index, event) in events.iter().enumerate() {
        assert_eq!(replay(&program, &checkpoint, &events[..index]).state, state);
        assert_eq!(apply(&program, &mut state, event), whole.log[index]);
    }
    assert_eq!(state, whole.state);
    assert_eq!(replay(&program, &checkpoint, &[]).state, start(&program, &checkpoint));
}

#[test]
fn total_reps_done_lets_a_planned_set_make_up_for_another() {
    let when = When::TotalRepsDone;
    let sets = |reps: [Option<(f64, u32)>; 3]| -> Vec<SetDone> {
        let done = |(weight, reps)| did(weight, reps);
        reps.into_iter().map(|set| work(Some(planned(100.0, 5)), set.map(done))).collect()
    };
    let at = |reps: u32| Some((100.0, reps));
    assert!(holds(&when, sets([at(5), at(5), at(5)])));
    // 15 reps were planned: 5 + 4 + 6 are 15, 5 + 4 + 5 are not.
    assert!(holds(&when, sets([at(5), at(4), at(6)])));
    assert!(!holds(&when, sets([at(5), at(4), at(5)])));
    assert!(!holds(&when, sets([at(5), at(5), None])));
    assert!(holds(&when, sets([at(8), at(7), None])));
    // Reps on a lighter bar are not the reps that were planned.
    assert!(!holds(&when, sets([at(5), at(5), Some((95.0, 12))])));
    assert!(holds(&when, sets([at(5), at(5), Some((102.5, 5))])));

    // A set the lifter added makes up for nothing, and nothing planned is never done.
    let mut with_extra = sets([at(5), at(4), at(5)]);
    with_extra.push(work(None, Some(did(100.0, 5))));
    assert!(!holds(&when, with_extra));
    assert!(!holds(&when, vec![work(None, Some(did(100.0, 50)))]));

    // A set that may be left out is not needed, and counts when it is done.
    let optional = PlannedCopy { optional: true, ..planned(100.0, 5) };
    let two = |last: Option<Performed>| {
        vec![work(Some(planned(100.0, 5)), Some(did(100.0, 4))), work(Some(optional), last)]
    };
    assert!(!holds(&when, two(None)));
    assert!(holds(&when, two(Some(did(100.0, 1)))));
    // The fewest reps that do what was asked are what is planned: 8 for 8 to 12.
    let range = reps_planned(Reps::Range { min: 8, max: 12 });
    assert!(holds(&when, vec![work(Some(range), Some(did(100.0, 8)))]));
    assert!(!holds(&when, vec![work(Some(range), Some(did(100.0, 7)))]));
}

#[test]
fn rpe_as_planned_compares_each_set_with_its_own_target() {
    let when = When::RpeAsPlanned;
    let set = |target: Option<f64>, recorded: Option<f64>| {
        let planned = PlannedCopy { rpe: target.map(rpe), ..planned(100.0, 5) };
        let done = Performed { rpe: recorded.map(rpe), ..did(100.0, 5) };
        work(Some(planned), Some(done))
    };
    assert!(holds(&when, vec![set(Some(8.0), Some(8.0)), set(Some(7.0), Some(6.5))]));
    assert!(!holds(&when, vec![set(Some(8.0), Some(8.0)), set(Some(7.0), Some(7.5))]));
    assert!(!holds(&when, vec![set(Some(8.0), Some(8.5)), set(Some(9.0), Some(8.5))]));
    // Nothing recorded, or nothing aimed for, says nothing against it.
    assert!(holds(&when, vec![set(Some(8.0), None), set(None, Some(10.0))]));
    assert!(holds(
        &when,
        vec![work(None, Some(Performed { rpe: Some(rpe(10.0)), ..did(1.0, 1) }))]
    ));
    // It says nothing about the reps: that is for another condition to ask.
    let short = work(
        Some(PlannedCopy { rpe: Some(rpe(8.0)), ..planned(100.0, 5) }),
        Some(Performed { rpe: Some(rpe(8.0)), ..did(100.0, 2) }),
    );
    assert!(holds(&when, vec![short]));
    assert!(!holds(&When::All(vec![When::AllSetsDone, When::RpeAsPlanned]), vec![short]));
}

#[test]
fn always_holds_for_every_session_and_for_no_skipped_one() {
    let poor = vec![work(Some(planned(100.0, 5)), Some(did(20.0, 1)))];
    assert!(holds(&When::Always, poor));
    assert!(holds(&When::Always, vec![work(None, Some(did(20.0, 1)))]));
    assert!(!holds(&When::Always, vec![work(Some(planned(100.0, 5)), None)]));
    assert!(!holds(&When::Always, vec![]));
}

#[test]
fn take_lifted_makes_a_share_of_the_heaviest_work_set_the_working_weight() {
    let warm_up = SetDone { role: Role::Warmup, planned: None, done: Some(did(140.0, 1)) };
    let test = |weight: Option<Weight>| {
        work(
            Some(PlannedCopy { weight: None, ..planned(0.0, 5) }),
            Some(Performed { weight, reps: 5, rpe: None }),
        )
    };
    let run = |sets: Vec<SetDone>| {
        let then = vec![Then::TakeLifted(pct(85.0)), Then::GoToStage("6x2".into())];
        let program = ladder(then);
        let mut state = start(&program, &Checkpoint::default());
        apply(&program, &mut state, &workout("w1", day_at(0, 0, 0), vec![(0, sets)]));
        let effects = apply(&program, &mut state, &Event::Change(Change::SkipDay { day: 9 }));
        assert_eq!(effects, vec![Effect::Ignored(Ignored::NoSuchDay)]);
        state.tracks["t"].clone()
    };
    // Not the warm-up, not the lighter set: 85% of 110 kg.
    let after =
        run(vec![warm_up, test(Some(kg(100.0))), test(Some(kg(110.0))), test(Some(kg(105.0)))]);
    assert_eq!(after, TrackState { weight: Some(kg(93.5)), stage: "6x2".into(), moved: None });
    // In the unit that was lifted.
    assert_eq!(run(vec![test(Some(lbs(225.0)))]).weight, Some(lbs(191.25)));
    // Nothing with a weight was lifted: the weight stays, the rest of the rule is done.
    let after = run(vec![test(None)]);
    assert_eq!(after, TrackState { weight: Some(kg(100.0)), stage: "6x2".into(), moved: None });

    let program = ladder(vec![Then::Add(kg(5.0)), Then::TakeLifted(pct(100.0))]);
    let mut state = start(&program, &Checkpoint::default());
    let sets = vec![work(Some(planned(100.0, 3)), Some(did(120.0, 3))); 5];
    let effects = apply(&program, &mut state, &workout("w1", day_at(0, 0, 0), vec![(0, sets)]));
    assert_eq!(effects[1..3], [working(100.0, kg(105.0)), working(105.0, kg(120.0))]);
    assert_eq!(state.tracks["t"].moved, None, "what was lifted is not a step");
}

/// A day whose slots are judged in three ways: two share the track's stage rules, one
/// has rules of its own on the same track, one has rules and no track.
fn slot_rules() -> Program {
    let stage_rules = vec![rule(When::AllSetsDone, vec![Then::Add(kg(5.0))])];
    let tracks = vec![track("t", Start::Weight(kg(100.0)), vec![stage("s", "3x5 w", stage_rules)])];
    let mut paused = slot("pause-squat", None, Some("t"), "2x3 w");
    paused.rules = vec![
        rule(When::AnySetMissed, vec![Then::Subtract(kg(10.0))]),
        rule(When::Always, vec![Then::Add(kg(1.0))]),
    ];
    let mut loose = slot("lunge", Some("squat"), None, "3x10 @8");
    loose.rules = vec![rule(
        When::AllSetsDone,
        vec![
            Then::RaiseMax { lift: "squat".into(), by: kg(2.5) },
            Then::Add(kg(1.0)),
            Then::GoToStage("s".into()),
        ],
    )];
    let day = vec![
        slot("squat", None, Some("t"), ""),
        paused,
        loose,
        slot("front-squat", None, Some("t"), ""),
    ];
    let weeks = vec![week(vec![day.clone()]), week(vec![day])];
    program(vec![own("squat", MaxKind::OneRepMax)], tracks, vec![block(weeks)], AtEnd::Finish)
}

#[test]
fn a_slot_with_rules_of_its_own_is_judged_by_them_and_by_itself() {
    let program = slot_rules();
    let good = || as_planned(3, 100.0, 5);
    let lunges = vec![work(Some(planned(40.0, 10)), Some(did(40.0, 10))); 3];
    let mut state = start(&program, &Checkpoint::default());
    let slots = vec![(0, good()), (1, as_planned(2, 100.0, 3)), (2, lunges.clone()), (3, good())];
    let effects = apply(&program, &mut state, &workout("w1", day_at(0, 0, 0), slots));
    let proposal = Proposal {
        id: ProposalId::SlotRule { workout: "w1".into(), slot: 2, lift: "squat".into() },
        lift: "squat".into(),
        add: kg(2.5),
    };
    assert_eq!(
        effects[..8],
        [
            // The two slots without rules of their own, as one session of the track.
            Effect::Rule { track: "t".into(), stage: "s".into(), rule: 0 },
            working(100.0, kg(105.0)),
            // The slot with its own rules: its second rule, on the same track.
            Effect::SlotRule { slot: 1, rule: 1 },
            working(105.0, kg(106.0)),
            // The slot without a track: it can propose, and has nothing else to act on.
            Effect::SlotRule { slot: 2, rule: 0 },
            Effect::Proposed(proposal.clone()),
            Effect::Ignored(Ignored::NoSuchTrack),
            Effect::Ignored(Ignored::NoSuchTrack),
        ]
    );
    assert_eq!(state.proposals, vec![proposal]);
    assert_eq!(
        state.tracks["t"].moved,
        Some(Moved { from: kg(105.0), by: kg(1.0), heavier: true })
    );

    // A missed set in the last slot fails the stage's rule for both slots that share it;
    // a missed set in the slot with its own rules is that slot's matter alone.
    let short = vec![work(Some(planned(106.0, 5)), Some(did(106.0, 4)))];
    let missed = vec![work(Some(planned(106.0, 3)), Some(did(106.0, 2)))];
    let undone = vec![work(Some(planned(40.0, 10)), None)];
    let slots = vec![(0, as_planned(3, 106.0, 5)), (1, missed), (2, undone), (3, short)];
    let effects = apply(&program, &mut state, &workout("w2", day_at(0, 1, 0), slots));
    assert_eq!(effects[..2], [Effect::SlotRule { slot: 1, rule: 0 }, working(106.0, kg(96.0))]);
    // The skipped lunges are no result, so their rules were not asked.
    assert_eq!(effects.len(), 4, "{effects:?}");
    assert_eq!(state.proposals.len(), 1);
}

#[test]
fn a_checkpoint_can_start_a_run_that_is_already_over() {
    let program = two_blocks(AtEnd::Finish);
    let over = Checkpoint { week: week_at(0, 1, 0), finished: true, ..Checkpoint::default() };
    let mut state = start(&program, &over);
    assert!(state.finished);
    assert_eq!(next_day(&program, &state), None);
    // Lifting is still judged; the day is no day of the program.
    let more = workout("w1", day_at(1, 0, 0), vec![(0, as_planned(3, 100.0, 5))]);
    assert_eq!(apply(&program, &mut state, &more).len(), 2);
    assert_eq!(state.done_days.len(), 0);
    change(&program, &mut state, Change::GoTo { block: 0, week: 0 });
    assert_eq!(next_day(&program, &state), Some(day_at(0, 0, 0)));
    assert!(!start(&program, &Checkpoint::default()).finished);
}

#[test]
fn each_track_is_judged_by_its_own_sets() {
    let add = || vec![stage("s", "3x5 w", vec![rule(When::AllSetsDone, vec![Then::Add(kg(5.0))])])];
    let tracks = vec![
        track("a", Start::Weight(kg(100.0)), add()),
        track("b", Start::Weight(kg(60.0)), add()),
    ];
    let mut own = slot("pause-bench", None, Some("b"), "2x3 w");
    own.rules = vec![rule(When::AllSetsDone, vec![Then::Add(kg(1.0))])];
    let day = vec![slot("squat", None, Some("a"), ""), own, slot("bench", None, Some("b"), "")];
    let program = program(vec![], tracks, vec![block(vec![week(vec![day])])], AtEnd::Repeat);
    let mut state = start(&program, &Checkpoint::default());
    // The squat is done, the bench is missed, the paused bench with its own rule is done.
    let missed = vec![work(Some(planned(60.0, 5)), Some(did(60.0, 3)))];
    let slots = vec![(0, as_planned(3, 100.0, 5)), (1, as_planned(2, 60.0, 3)), (2, missed)];
    apply(&program, &mut state, &workout("w1", day_at(0, 0, 0), slots));
    assert_eq!(weight_of(&state, "a"), Some(105.0));
    assert_eq!(weight_of(&state, "b"), Some(61.0));
}

#[test]
fn a_weight_that_did_not_go_up_is_not_taken_as_lifted() {
    let program = one_track(vec![rule(When::Always, vec![Then::TakeLifted(pct(100.0))])]);
    let after = |sets: Vec<SetDone>| {
        let mut state = start(&program, &Checkpoint::default());
        apply(&program, &mut state, &workout("w", day_at(0, 0, 0), vec![(0, sets)]));
        weight_of(&state, "t")
    };
    let set = |weight: f64, reps: u32| work(Some(planned(100.0, 5)), Some(did(weight, reps)));
    assert_eq!(after(vec![set(110.0, 5), set(120.0, 1), set(130.0, 0)]), Some(120.0));
    // Nothing went up: the weight stays.
    assert_eq!(after(vec![set(130.0, 0)]), Some(100.0));
}
