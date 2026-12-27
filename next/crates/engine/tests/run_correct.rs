//! `fittin_engine::run`: the events of a run in the order they count, the place set by
//! hand, and what correcting an old workout would change (design D2 of
//! openspec/changes/fittin-2-0).

mod common;

use std::collections::{BTreeMap, BTreeSet};

use common::*;
use fittin_core::Weight;
use fittin_engine::run::{
    Change, Checkpoint, DayRef, Difference, Effect, Event, Ignored, NoRack, Performed, Place,
    PlannedSet, Proposal, ProposalId, SetDone, SlotDone, State, Timed, Timeline, WeekRef, Workout,
    apply, correction, differences, keep, next_day, plan_day, start, working_weight,
};
use fittin_plan::builtin;
use fittin_plan::program::from_v1::convert;
use fittin_plan::program::{
    AtEnd, MaxChange, MaxKind, MaxSource, Program, Reps, Role, Start, Then, When, check,
};

const DAY: i64 = 86_400_000;

fn at(at: i64, id: &str, event: Event) -> Timed {
    Timed { at, id: id.into(), event }
}

fn ids(timeline: &Timeline) -> Vec<&str> {
    timeline.events().iter().map(|timed| timed.id.as_str()).collect()
}

fn set_working(weight: f64) -> Event {
    Event::Change(Change::SetWorking { track: "squat".into(), weight: kg(weight) })
}

/// Squats on one day a week: 5 kg more after a good session. It repeats.
fn linear() -> Program {
    let rules = vec![rule(When::AllSetsDone, vec![Then::Add(kg(5.0))])];
    let tracks = vec![track("squat", Start::Weight(kg(100.0)), vec![stage("3x5", "3x5 w", rules)])];
    let days = vec![vec![slot("squat", None, Some("squat"), "")]];
    program(vec![], tracks, vec![block(vec![week(days)])], AtEnd::Repeat)
}

/// Three good sets of five at `weight` on the squat day of round `round`.
fn squats(id: &str, round: u32, weight: f64) -> Event {
    let day = DayRef { week: week_at(round, 0, 0), day: 0 };
    workout(id, day, vec![(0, as_planned(3, weight, 5))])
}

fn squat_weight(program: &Program, state: &State) -> Option<Weight> {
    working_weight(program, state, "squat")
}

#[test]
fn a_timeline_is_in_the_order_of_time_then_id() {
    let events = vec![
        at(3_000, "b", set_working(200.0)),
        at(1_000, "w2", squats("w2", 0, 100.0)),
        at(3_000, "a", squats("a", 1, 105.0)),
        at(2_000, "w1", squats("w1", 1, 105.0)),
    ];
    let timeline = Timeline::new(events.clone());
    assert_eq!(ids(&timeline), ["w2", "w1", "a", "b"]);
    let times: Vec<i64> = timeline.events().iter().map(|timed| timed.at).collect();
    assert_eq!(times, [1_000, 2_000, 3_000, 3_000]);
    // Whatever order they come in, they are put in the same order.
    let mut reversed = events;
    reversed.reverse();
    assert_eq!(Timeline::new(reversed), timeline);
    assert_eq!(Timeline::new(vec![]), Timeline::default());
    assert_eq!(Timeline::default().events(), []);
}

#[test]
fn a_workout_and_a_change_with_the_same_time_and_id_are_always_in_one_order() {
    let workout = at(5_000, "x", squats("x", 0, 100.0));
    let change = at(5_000, "x", set_working(200.0));
    let one = Timeline::new(vec![workout.clone(), change.clone()]);
    let other = Timeline::new(vec![change.clone(), workout.clone()]);
    assert_eq!(one, other);
    // The workout first.
    assert_eq!(one.events(), [workout.clone(), change]);
    // Putting in the workout as it was changes nothing.
    let Event::Workout(same) = workout.event else { panic!() };
    assert_eq!(one.with_workout("x", Some((5_000, same))), one);
    let program = linear();
    let state = one.replay(&program, &Checkpoint::default()).state;
    assert_eq!(squat_weight(&program, &state), Some(kg(200.0)));
}

#[test]
fn a_workout_entered_late_counts_at_the_time_it_was_started() {
    let program = linear();
    let timeline = Timeline::new(vec![
        at(1_000, "w1", squats("w1", 0, 100.0)),
        at(3_000, "c1", set_working(200.0)),
        at(4_000, "w3", squats("w3", 2, 200.0)),
    ]);
    let Event::Workout(late) = squats("w2", 1, 105.0) else { unreachable!() };
    let timeline = timeline.with_workout("w2", Some((2_000, late)));
    assert_eq!(ids(&timeline), ["w1", "w2", "c1", "w3"]);

    let run = timeline.replay(&program, &Checkpoint::default());
    // In its place: before the weight was set by hand, and so it moved nothing that lasted.
    assert_eq!(
        run.log[2],
        vec![Effect::Working { track: "squat".into(), from: Some(kg(110.0)), to: kg(200.0) }]
    );
    assert_eq!(squat_weight(&program, &run.state), Some(kg(205.0)));
    assert_eq!(run.state.week, week_at(3, 0, 0));

    // `log[i]` belongs to `events()[i]`.
    assert_eq!(run.log.len(), timeline.events().len());
    let mut state = start(&program, &Checkpoint::default());
    for (timed, effects) in timeline.events().iter().zip(&run.log) {
        assert_eq!(apply(&program, &mut state, &timed.event), *effects, "{}", timed.id);
    }
    assert_eq!(state, run.state);
}

#[test]
fn with_workout_puts_in_replaces_and_takes_out_only_that_workout() {
    let timeline = Timeline::new(vec![
        at(1_000, "w1", squats("w1", 0, 100.0)),
        // A change that happens to have the id of a workout.
        at(1_500, "w2", set_working(150.0)),
        at(2_000, "w2", squats("w2", 1, 105.0)),
        at(3_000, "w3", squats("w3", 2, 110.0)),
    ]);
    let copy = timeline.clone();
    let workout_of = |timeline: &Timeline, id: &str| {
        let found = timeline.events().iter().filter_map(|timed| match &timed.event {
            Event::Workout(workout) if timed.id == id => Some((timed.at, workout.clone())),
            _ => None,
        });
        found.collect::<Vec<_>>()
    };
    let Event::Workout(heavier) = squats("w2", 1, 107.5) else { panic!() };

    // In the place of the one that is there.
    let replaced = timeline.with_workout("w2", Some((2_000, heavier.clone())));
    assert_eq!(workout_of(&replaced, "w2"), [(2_000, heavier.clone())]);
    assert_eq!(ids(&replaced), ["w1", "w2", "w2", "w3"]);
    assert_eq!(replaced.events()[1], timeline.events()[1]);

    // At another time: it moves.
    let moved = timeline.with_workout("w2", Some((500, heavier.clone())));
    assert_eq!(workout_of(&moved, "w2"), [(500, heavier.clone())]);
    assert_eq!(ids(&moved), ["w2", "w1", "w2", "w3"]);
    assert_eq!(moved.events()[2], timeline.events()[1]);

    // A new one is put in at its time.
    let Event::Workout(new) = squats("w4", 1, 105.0) else { panic!() };
    let more = timeline.with_workout("w4", Some((2_500, new.clone())));
    assert_eq!(ids(&more), ["w1", "w2", "w2", "w4", "w3"]);
    assert_eq!(more.events()[3], at(2_500, "w4", Event::Workout(new)));

    // Taken out: the change with the same id stays.
    let out = timeline.with_workout("w2", None);
    assert_eq!(ids(&out), ["w1", "w2", "w3"]);
    assert_eq!(out.events()[1], timeline.events()[1]);
    assert_eq!(workout_of(&out, "w2"), []);
    assert_eq!(timeline.with_workout("w9", None), timeline);

    assert_eq!(timeline, copy, "the timeline itself never changes");
}

#[test]
fn with_change_adds_a_change_once_and_never_alters_it() {
    let program = linear();
    let timeline = Timeline::new(vec![
        at(1_000, "w1", squats("w1", 0, 100.0)),
        at(3_000, "w3", squats("w3", 1, 105.0)),
    ]);
    let copy = timeline.clone();

    let added = timeline.with_change("c1", 2_000, Change::SkipDay { day: 0 });
    assert_eq!(ids(&added), ["w1", "c1", "w3"]);
    assert_eq!(added.events()[1], at(2_000, "c1", Event::Change(Change::SkipDay { day: 0 })));

    // The same id again: the change that is there stays, with its time and content.
    let set = Change::SetWorking { track: "squat".into(), weight: kg(60.0) };
    assert_eq!(added.with_change("c1", 9_000, set.clone()), added);
    assert_eq!(added.with_change("c1", 2_000, Change::SkipDay { day: 0 }), added);

    // A workout with that id is not a change.
    let both = timeline.with_change("w1", 4_000, set.clone());
    assert_eq!(ids(&both), ["w1", "w3", "w1"]);
    assert_eq!(both.events()[2], at(4_000, "w1", Event::Change(set)));
    let state = both.replay(&program, &Checkpoint::default()).state;
    assert_eq!(squat_weight(&program, &state), Some(kg(60.0)));

    assert_eq!(timeline, copy, "the timeline itself never changes");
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

/// One set that moves nothing, on a day of round `week.round`.
fn train(program: &Program, state: &mut State, week: WeekRef, day: u32) -> Vec<Effect> {
    let sets = vec![work(None, Some(did(50.0, 5)))];
    let event = workout("w", DayRef { week, day }, vec![(0, sets)]);
    apply(program, state, &event)
}

fn change(program: &Program, state: &mut State, change: Change) -> Vec<Effect> {
    apply(program, state, &Event::Change(change))
}

fn place(week: WeekRef, done_days: &[u32], finished: bool) -> Place {
    Place { week, done_days: done_days.iter().copied().collect(), finished }
}

#[test]
fn a_place_is_taken_exactly_and_the_run_goes_on_from_it() {
    let program = two_blocks(AtEnd::Finish);
    let mut state = start(&program, &Checkpoint::default());
    train(&program, &mut state, week_at(0, 0, 0), 0);
    let was = place(week_at(0, 0, 0), &[0], false);
    assert_eq!(state.place(), was);

    let to = place(week_at(3, 0, 1), &[1], false);
    let effects = change(&program, &mut state, Change::Place(to.clone()));
    assert_eq!(effects, vec![Effect::Placed { from: was, to: to.clone() }]);
    assert_eq!(state.place(), to);
    assert_eq!(
        (state.week, &state.done_days, state.finished),
        (week_at(3, 0, 1), &BTreeSet::from([1]), false)
    );
    assert_eq!(next_day(&program, &state), Some(DayRef { week: week_at(3, 0, 1), day: 0 }));

    // The day that is left ends the week and the block, as training it always does.
    let effects = train(&program, &mut state, week_at(3, 0, 1), 0);
    assert_eq!(
        effects,
        vec![
            Effect::DayDone(DayRef { week: week_at(3, 0, 1), day: 0 }),
            Effect::Proposed(review(3, "squat", kg(5.0))),
            Effect::Proposed(review(3, "bench", lbs(5.0))),
            Effect::Week { from: week_at(3, 0, 1), to: week_at(3, 1, 0) },
        ]
    );
    assert_eq!(state.place(), place(week_at(3, 1, 0), &[], false));

    // The same place again is still said.
    let here = state.place();
    let effects = change(&program, &mut state, Change::Place(here.clone()));
    assert_eq!(effects, vec![Effect::Placed { from: here.clone(), to: here }]);
}

#[test]
fn a_place_that_the_program_does_not_have_is_not_taken() {
    let program = two_blocks(AtEnd::Finish);
    let mut state = start(&program, &Checkpoint::default());
    train(&program, &mut state, week_at(0, 0, 0), 1);
    let before = state.clone();
    for week in [week_at(0, 0, 2), week_at(0, 2, 0), week_at(0, 1, 1), week_at(0, 9, 9)] {
        let effects = change(&program, &mut state, Change::Place(place(week, &[], true)));
        assert_eq!(effects, vec![Effect::Ignored(Ignored::NoSuchWeek)]);
        assert_eq!(state, before);
    }

    // Days that the week does not have are left out; the others are taken.
    let effects =
        change(&program, &mut state, Change::Place(place(week_at(0, 0, 1), &[1, 2, 7], false)));
    let to = place(week_at(0, 0, 1), &[1], false);
    assert_eq!(effects, vec![Effect::Placed { from: before.place(), to: to.clone() }]);
    assert_eq!(state.place(), to);
    let effects =
        change(&program, &mut state, Change::Place(place(week_at(0, 1, 0), &[1, 2], true)));
    assert_eq!(effects, vec![Effect::Placed { from: to, to: place(week_at(0, 1, 0), &[], true) }]);
    assert_eq!(state.place(), place(week_at(0, 1, 0), &[], true));
    // Nothing else of the state is touched.
    assert_eq!(
        state,
        State { week: week_at(0, 1, 0), done_days: BTreeSet::new(), finished: true, ..before }
    );
}

#[test]
fn a_place_says_whether_the_program_is_over() {
    let program = two_blocks(AtEnd::Finish);
    let mut state = start(&program, &Checkpoint::default());

    // Over: days are no longer done, by training or by skipping.
    change(&program, &mut state, Change::Place(place(week_at(0, 0, 0), &[], true)));
    assert_eq!(next_day(&program, &state), None);
    assert_eq!(train(&program, &mut state, week_at(0, 0, 0), 0), vec![]);
    assert_eq!(
        change(&program, &mut state, Change::SkipDay { day: 0 }),
        vec![Effect::Ignored(Ignored::ProgramFinished)]
    );
    assert_eq!(state.place(), place(week_at(0, 0, 0), &[], true));

    // A program that really ended goes on when the place says it is not over.
    let mut state =
        start(&program, &Checkpoint { week: week_at(0, 1, 0), ..Checkpoint::default() });
    let effects = train(&program, &mut state, week_at(0, 1, 0), 0);
    assert_eq!(effects, vec![Effect::DayDone(day_at(1, 0, 0)), Effect::Finished]);
    assert_eq!(state.place(), place(week_at(0, 1, 0), &[0], true));
    change(&program, &mut state, Change::Place(place(week_at(0, 1, 0), &[], false)));
    assert_eq!(next_day(&program, &state), Some(day_at(1, 0, 0)));
    let effects = train(&program, &mut state, week_at(0, 1, 0), 0);
    assert_eq!(effects, vec![Effect::DayDone(day_at(1, 0, 0)), Effect::Finished]);
}

#[test]
fn a_place_is_stored_as_json_with_stable_names() {
    let full = place(week_at(1, 0, 1), &[0, 1], true);
    let bare = place(week_at(0, 1, 0), &[], false);
    let cases = [
        (
            Event::Change(Change::Place(full.clone())),
            r#"{"change":{"place":{"week":{"round":1,"block":0,"week":1},"done_days":[0,1],"finished":true}}}"#,
        ),
        // No done days and not over: both are left out.
        (
            Event::Change(Change::Place(bare.clone())),
            r#"{"change":{"place":{"week":{"round":0,"block":1,"week":0}}}}"#,
        ),
    ];
    for (event, json) in cases {
        assert_eq!(serde_json::to_string(&event).unwrap(), json);
        assert_eq!(serde_json::from_str::<Event>(json).unwrap(), event);
    }
    let written =
        r#"{"place":{"week":{"round":0,"block":1,"week":0},"done_days":[],"finished":false}}"#;
    assert_eq!(serde_json::from_str::<Change>(written).unwrap(), Change::Place(bare.clone()));

    let effect = Effect::Placed { from: full, to: bare };
    let json = r#"{"placed":{"from":{"week":{"round":1,"block":0,"week":1},"done_days":[0,1],"finished":true},"to":{"week":{"round":0,"block":1,"week":0}}}}"#;
    assert_eq!(serde_json::to_string(&effect).unwrap(), json);
    assert_eq!(serde_json::from_str::<Effect>(json).unwrap(), effect);
}

fn squat_max(max: f64) -> Checkpoint {
    Checkpoint { maxes: BTreeMap::from([("squat".to_string(), kg(max))]), ..Checkpoint::default() }
}

#[test]
fn differences_put_the_place_first_and_the_questions_last() {
    let program = two_blocks(AtEnd::Finish);
    let mut from = start(&program, &squat_max(180.0));
    let mut to = from.clone();
    to.done_days.insert(1);
    to.maxes.insert("squat".into(), kg(185.0));
    to.tracks.get_mut("t").unwrap().weight = Some(kg(105.0));
    let (squat, bench) = (review(0, "squat", kg(5.0)), review(0, "bench", lbs(5.0)));
    let rule = Proposal {
        id: ProposalId::Rule { workout: "w1".into(), track: "t".into(), lift: "squat".into() },
        lift: "squat".into(),
        add: kg(2.5),
    };
    from.proposals = vec![squat.clone(), bench.clone()];
    to.proposals = vec![rule.clone(), bench.clone(), review(1, "squat", kg(5.0))];

    let found = differences(&program, &from, &to);
    assert_eq!(
        found,
        vec![
            Difference::Place {
                from: place(week_at(0, 0, 0), &[], false),
                to: place(week_at(0, 0, 0), &[1], false),
            },
            Difference::Max { lift: "squat".into(), from: Some(kg(180.0)), to: Some(kg(185.0)) },
            Difference::Working { track: "t".into(), from: Some(kg(100.0)), to: Some(kg(105.0)) },
            // Waiting in `to` only, in its order; then waiting in `from` only.
            Difference::Asked(rule),
            Difference::Asked(review(1, "squat", kg(5.0))),
            Difference::NotAsked(squat),
        ]
    );
    // A question is not kept or taken back: it is asked by what was lifted.
    assert_eq!(
        keep(&found),
        vec![
            Change::Place(place(week_at(0, 0, 0), &[], false)),
            Change::SetMax { lift: "squat".into(), max: kg(180.0) },
            Change::SetWorking { track: "t".into(), weight: kg(100.0) },
        ]
    );
    assert_eq!(keep(&[]), vec![]);

    // Equal states have no difference, whatever they hold.
    assert_eq!(differences(&program, &to, &to.clone()), vec![]);
    assert_eq!(differences(&program, &from, &from.clone()), vec![]);

    // Each part of the place counts.
    let mut over = from.clone();
    over.finished = true;
    let moved = State { week: week_at(1, 0, 0), ..from.clone() };
    for other in [over, moved] {
        let found = differences(&program, &from, &other);
        assert_eq!(found, vec![Difference::Place { from: from.place(), to: other.place() }]);
        assert_eq!(keep(&found), vec![Change::Place(from.place())]);
    }
}

/// GZCLP as converted from the built-in 1.x plan: a ladder of stages on every main lift.
fn gzclp() -> (Program, Checkpoint) {
    let template = builtin::all().unwrap().remove(0);
    let program = convert(&template).program;
    assert_eq!(program.id, "gzclp-4day-12week");
    assert_eq!(check(&program), vec![]);
    let maxes = [("squat", 140.0), ("bench", 100.0), ("deadlift", 180.0), ("overhead_press", 60.0)];
    let maxes = maxes.into_iter().map(|(lift, max)| (lift.to_string(), kg(max))).collect();
    (program, Checkpoint { maxes, ..Checkpoint::default() })
}

/// Three weeks of squat and bench days at shares of their training maxes, in the manner
/// of 5/3/1. The end of the block proposes more on both; in the last week a single done
/// for three reps or more proposes 2.5 kg at once.
fn waves() -> (Program, Checkpoint) {
    let week_of = |sets: &str, single: bool| {
        let day = |lift: &str| {
            let mut slot = slot(lift, Some(lift), None, sets);
            if single {
                let raise = Then::RaiseMax { lift: lift.into(), by: kg(2.5) };
                slot.rules = vec![rule(When::LastSetReps { at_least: 3 }, vec![raise])];
            }
            vec![slot]
        };
        week(vec![day("squat"), day("bench")])
    };
    let mut cycle = block(vec![
        week_of("1x5 65%, 1x5 75%, 1x5+ 85%", false),
        week_of("1x3 70%, 1x3 80%, 1x3+ 90%", false),
        week_of("1x5 75%, 1x3 85%, 1x1+ 95%", true),
    ]);
    cycle.review = vec![
        MaxChange { lift: "squat".into(), add: kg(5.0) },
        MaxChange { lift: "bench".into(), add: kg(2.5) },
    ];
    let lifts = vec![own("squat", MaxKind::TrainingMax), own("bench", MaxKind::TrainingMax)];
    let program = program(lifts, vec![], vec![cycle], AtEnd::Repeat);
    assert_eq!(check(&program), vec![]);
    let maxes =
        BTreeMap::from([("squat".to_string(), kg(180.0)), ("bench".to_string(), kg(120.0))]);
    (program, Checkpoint { maxes, ..Checkpoint::default() })
}

/// Every set as shown with its fewest reps; 50 kg where the lifter is to choose.
fn as_shown(_slot: u32, _index: usize, set: &PlannedSet) -> Option<Performed> {
    let reps = match set.reps {
        Reps::Fixed(reps) | Reps::Seconds(reps) => reps,
        Reps::Range { min, .. } | Reps::Amrap { min, .. } => min,
    };
    Some(Performed { weight: set.target.weight().or(Some(kg(50.0))), reps, rpe: None })
}

/// The next day of the program, planned and lifted as shown.
fn next_workout(program: &Program, state: &State, id: &str) -> Workout {
    let day = next_day(program, state).unwrap();
    let plan = plan_day(program, state, day, &NoRack).unwrap();
    let Event::Workout(workout) = perform(id, &plan, as_shown) else { unreachable!() };
    workout
}

/// The next days of the program, `count` times, one day apart from day 1 on: `w0`, `w1`...
fn trained(program: &Program, checkpoint: &Checkpoint, count: i64) -> Timeline {
    let mut timeline = Timeline::default();
    for number in 0..count {
        let state = timeline.replay(program, checkpoint).state;
        let id = format!("w{number}");
        let workout = next_workout(program, &state, &id);
        timeline = timeline.with_workout(&id, Some(((number + 1) * DAY, workout)));
    }
    timeline
}

fn workout_in(timeline: &Timeline, id: &str) -> (i64, Workout) {
    let found = timeline.events().iter().find_map(|timed| match &timed.event {
        Event::Workout(workout) if timed.id == id => Some((timed.at, workout.clone())),
        _ => None,
    });
    found.unwrap()
}

/// The changes, one after another after everything else.
fn with_changes(timeline: &Timeline, changes: Vec<Change>) -> Timeline {
    let end = timeline.events().last().map_or(0, |timed| timed.at);
    changes.into_iter().zip(1..).fold(timeline.clone(), |timeline, (change, number)| {
        timeline.with_change(&format!("keep{number}"), end + number, change)
    })
}

fn working(track: &str, from: Option<f64>, to: Option<f64>) -> Difference {
    Difference::Working { track: track.into(), from: from.map(kg), to: to.map(kg) }
}

#[test]
fn a_set_corrected_to_fewer_reps_shows_the_weight_and_stage_it_would_have_given() {
    let (program, checkpoint) = gzclp();
    // Two weeks of four days. The squat starts at 85% of 140 kg and goes up twice.
    let timeline = trained(&program, &checkpoint, 8);
    let before = timeline.replay(&program, &checkpoint).state;
    assert_eq!(working_weight(&program, &before, "day1-squat"), Some(kg(129.0)));
    assert_eq!(before.place(), place(week_at(0, 0, 2), &[], false));

    // The last set of the first squat workout was really 3 reps, not 5: the stage's first
    // rule did not hold, so the next one moved the track on to 4x3 at the same weight.
    let (time, mut first) = workout_in(&timeline, "w0");
    assert_eq!(first.slots[0].sets.len(), 6);
    first.slots[0].sets[5].done.as_mut().unwrap().reps = 3;
    let corrected = timeline.with_workout("w0", Some((time, first)));
    let found = correction(&program, &checkpoint, &timeline, &corrected);
    assert_eq!(found.before, before);
    assert_eq!(found.after, corrected.replay(&program, &checkpoint).state);
    assert_eq!(
        found.differences,
        vec![
            working("day1-squat", Some(129.0), Some(124.0)),
            Difference::Stage {
                track: "day1-squat".into(),
                from: "t1-3x5".into(),
                to: "t1-4x3".into()
            },
        ]
    );
    assert_eq!(
        found.keep(),
        vec![
            Change::SetWorking { track: "day1-squat".into(), weight: kg(129.0) },
            Change::SetStage { track: "day1-squat".into(), stage: "t1-3x5".into() },
        ]
    );

    // Taken: the next squat day is 4x3 at 124 kg. Kept: 3x5 at 129 kg, as before.
    let squat_day = DayRef { week: week_at(0, 0, 2), day: 0 };
    let top = |state: &State| {
        let plan = plan_day(&program, state, squat_day, &NoRack).unwrap();
        let slot = &plan.slots[0];
        (slot.stage.clone().unwrap(), slot.sets[3].target.weight().unwrap(), slot.sets.len())
    };
    assert_eq!(top(&found.after), ("t1-4x3".into(), kg(124.0), 7));
    let kept = with_changes(&corrected, found.keep()).replay(&program, &checkpoint).state;
    assert_eq!(top(&kept), ("t1-3x5".into(), kg(129.0), 6));
    assert_eq!(differences(&program, &before, &kept), vec![]);
}

#[test]
fn a_correction_that_does_not_change_what_comes_next_shows_nothing() {
    let (program, checkpoint) = gzclp();
    let timeline = trained(&program, &checkpoint, 8);
    let (time, first) = workout_in(&timeline, "w0");

    // A warm-up is not judged; more reps on the last set still do what was asked.
    let mut warm_up = first.clone();
    assert_eq!(warm_up.slots[0].sets[0].role, Role::Warmup);
    warm_up.slots[0].sets[0].done = None;
    let mut more = first.clone();
    more.slots[0].sets[5].done.as_mut().unwrap().reps = 9;
    // The same workout, entered again.
    for workout in [warm_up, more, first] {
        let corrected = timeline.with_workout("w0", Some((time, workout)));
        let found = correction(&program, &checkpoint, &timeline, &corrected);
        assert_eq!(found.differences, vec![]);
        assert_eq!(found.keep(), vec![]);
        assert_eq!(found.before, found.after);
    }
}

#[test]
fn a_workout_put_into_the_past_shows_the_day_and_the_weights_it_adds() {
    let (program, checkpoint) = gzclp();
    let mut state = start(&program, &checkpoint);
    // Monday the squat day, Friday the deadlift day; Wednesday's bench day was not entered.
    let mut timeline = Timeline::default();
    for (id, day, time) in [("mon", 0, DAY), ("fri", 2, 5 * DAY)] {
        let plan = plan_day(&program, &state, day_at(0, 0, day), &NoRack).unwrap();
        let event = perform(id, &plan, as_shown);
        apply(&program, &mut state, &event);
        let Event::Workout(workout) = event else { unreachable!() };
        timeline = timeline.with_workout(id, Some((time, workout)));
    }
    assert_eq!(state.place(), place(week_at(0, 0, 0), &[0, 2], false));
    assert_eq!(next_day(&program, &state), Some(day_at(0, 0, 1)));

    let plan = plan_day(&program, &state, day_at(0, 0, 1), &NoRack).unwrap();
    let Event::Workout(wednesday) = perform("wed", &plan, as_shown) else { unreachable!() };
    let corrected = timeline.with_workout("wed", Some((3 * DAY, wednesday)));
    assert_eq!(ids(&corrected), ["mon", "wed", "fri"]);
    let found = correction(&program, &checkpoint, &timeline, &corrected);
    assert_eq!(
        found.differences,
        vec![
            Difference::Place {
                from: place(week_at(0, 0, 0), &[0, 2], false),
                to: place(week_at(0, 0, 0), &[0, 1, 2], false),
            },
            // 85% of 100 kg, and 2.5 kg more after a good session.
            working("day2-bench", Some(85.0), Some(87.5)),
            // The lifter chose 50 kg: one of them went up, one did not reach 18 reps.
            working("day2-incline-db-bench", None, Some(52.5)),
            working("day2-close-grip-bench", None, Some(52.5)),
            working("day2-db-seated-press", None, Some(50.0)),
        ]
    );
    // Taking it: the next day is the last one of the week.
    assert_eq!(next_day(&program, &found.after), Some(day_at(0, 0, 3)));
    // Keeping the old values would make the bench day still to do, at its old weight.
    assert_eq!(
        found.keep(),
        vec![
            Change::Place(place(week_at(0, 0, 0), &[0, 2], false)),
            Change::SetWorking { track: "day2-bench".into(), weight: kg(85.0) },
        ]
    );
}

#[test]
fn a_workout_taken_out_undoes_the_end_of_its_week_and_the_review_after_it() {
    let (program, checkpoint) = waves();
    // The whole block, then the squat raise of the review is accepted and the next round
    // starts with it.
    let timeline = trained(&program, &checkpoint, 6);
    let state = timeline.replay(&program, &checkpoint).state;
    assert_eq!(state.proposals, vec![review(0, "squat", kg(5.0)), review(0, "bench", kg(2.5)),]);
    let accept = Change::Decide { proposal: review(0, "squat", kg(5.0)).id, accept: true };
    let timeline = timeline.with_change("yes", 6 * DAY + 1, accept);
    let state = timeline.replay(&program, &checkpoint).state;
    let next = next_workout(&program, &state, "w6");
    let timeline = timeline.with_workout("w6", Some((7 * DAY, next)));
    let before = timeline.replay(&program, &checkpoint).state;
    assert_eq!(before.place(), place(week_at(1, 0, 0), &[0], false));
    assert_eq!(before.maxes["squat"], kg(185.0));

    // The bench day of the second week is taken out, as if it had never been done.
    let corrected = timeline.with_workout("w3", None);
    let found = correction(&program, &checkpoint, &timeline, &corrected);
    let bench = before.proposals[0].clone();
    assert_eq!(bench.lift, "bench");
    assert_eq!(
        found.differences,
        vec![
            Difference::Place {
                from: place(week_at(1, 0, 0), &[0], false),
                to: place(week_at(0, 0, 1), &[0], false),
            },
            Difference::Max { lift: "squat".into(), from: Some(kg(185.0)), to: Some(kg(180.0)) },
            Difference::NotAsked(bench.clone()),
        ]
    );
    // The workouts after it are of weeks that never came: they mark no day, and there was
    // no review to accept.
    let run = corrected.replay(&program, &checkpoint);
    assert_eq!(ids(&corrected), ["w0", "w1", "w2", "w4", "w5", "yes", "w6"]);
    assert_eq!(
        run.log[3..],
        [vec![], vec![], vec![Effect::Ignored(Ignored::NoSuchProposal)], vec![]]
    );
    assert_eq!(next_day(&program, &found.after), Some(day_at(0, 1, 1)));

    // Kept: the place and the max come back; the open question of the bench does not.
    let changes = found.keep();
    assert_eq!(
        changes,
        vec![
            Change::Place(place(week_at(1, 0, 0), &[0], false)),
            Change::SetMax { lift: "squat".into(), max: kg(185.0) },
        ]
    );
    let kept = with_changes(&corrected, changes).replay(&program, &checkpoint).state;
    assert_eq!(differences(&program, &before, &kept), vec![Difference::NotAsked(bench)]);
    assert_eq!(next_day(&program, &kept), Some(DayRef { week: week_at(1, 0, 0), day: 1 }));
}

#[test]
fn a_single_corrected_to_more_reps_asks_a_new_question() {
    let (program, checkpoint) = waves();
    let timeline = trained(&program, &checkpoint, 5);
    let (time, mut single) = workout_in(&timeline, "w4");
    assert_eq!(single.day, day_at(0, 2, 0));
    single.slots[0].sets[2].done.as_mut().unwrap().reps = 3;
    let corrected = timeline.with_workout("w4", Some((time, single)));
    let found = correction(&program, &checkpoint, &timeline, &corrected);
    let raise = Proposal {
        id: ProposalId::SlotRule { workout: "w4".into(), slot: 0, lift: "squat".into() },
        lift: "squat".into(),
        add: kg(2.5),
    };
    assert_eq!(found.differences, vec![Difference::Asked(raise)]);
    assert_eq!(found.keep(), vec![]);
}

/// Small, fast and repeatable.
struct Random(u64);

impl Random {
    fn below(&mut self, limit: u64) -> u64 {
        self.0 ^= self.0 << 13;
        self.0 ^= self.0 >> 7;
        self.0 ^= self.0 << 17;
        self.0 % limit
    }

    fn up_to(&mut self, limit: usize) -> usize {
        self.below(limit as u64) as usize
    }
}

/// A random day of the program, in the round the run is in.
fn any_day(random: &mut Random, program: &Program, state: &State) -> DayRef {
    let block = random.up_to(program.blocks.len());
    let week = random.up_to(program.blocks[block].weeks.len());
    let days = program.blocks[block].weeks[week].days.len();
    let week = WeekRef { round: state.week.round, block: block as u32, week: week as u32 };
    DayRef { week, day: random.up_to(days) as u32 }
}

/// A planned day as a lifter does it: mostly as shown, now and then more reps, fewer,
/// another weight, or a set not done.
fn any_workout(
    random: &mut Random,
    id: &str,
    plan: &[(u32, Vec<PlannedSet>)],
    day: DayRef,
) -> Workout {
    let slots = plan
        .iter()
        .map(|(slot, sets)| {
            let sets = sets.iter().map(|set| {
                let mut done = as_shown(*slot, 0, set);
                if let Some(done) = done.as_mut() {
                    match random.below(12) {
                        0 => done.reps += 1 + random.below(10) as u32,
                        1 => done.reps = done.reps.saturating_sub(1 + random.below(3) as u32),
                        2 => done.weight = Some(kg(20.0 + random.below(80) as f64 * 2.5)),
                        _ => {}
                    }
                }
                if random.below(15) == 0 {
                    done = None;
                }
                SetDone { role: set.role, planned: Some(set.copy()), done }
            });
            SlotDone { slot: *slot, sets: sets.collect() }
        })
        .collect();
    Workout { id: id.into(), day, slots }
}

fn planned(program: &Program, state: &State, day: DayRef) -> Vec<(u32, Vec<PlannedSet>)> {
    let plan = plan_day(program, state, day, &NoRack).unwrap();
    plan.slots.into_iter().map(|slot| (slot.slot, slot.sets)).collect()
}

/// A change the lifter could make in this program.
fn any_change(random: &mut Random, program: &Program, state: &State) -> Change {
    let own: Vec<&str> = program
        .lifts
        .iter()
        .filter(|lift| matches!(lift.max, MaxSource::Own(_)))
        .map(|lift| lift.id.as_str())
        .collect();
    let track = program.tracks.get(random.up_to(program.tracks.len().max(1)));
    match (random.below(8), track) {
        (0, _) if !own.is_empty() => Change::SetMax {
            lift: own[random.up_to(own.len())].into(),
            max: kg(60.0 + random.below(60) as f64 * 2.5),
        },
        (1, Some(track)) => Change::SetWorking {
            track: track.id.clone(),
            weight: kg(20.0 + random.below(80) as f64 * 2.5),
        },
        (2, Some(track)) => {
            let stage = &track.stages[random.up_to(track.stages.len())];
            Change::SetStage { track: track.id.clone(), stage: stage.id.clone() }
        }
        (3, _) => {
            let day = any_day(random, program, state);
            Change::GoTo { block: day.week.block, week: day.week.week }
        }
        (4, _) => {
            let day = any_day(random, program, state);
            let week = &program.blocks[day.week.block as usize].weeks[day.week.week as usize];
            let done_days = (0..week.days.len() as u32).filter(|_| random.below(2) == 0).collect();
            Change::Place(Place { week: day.week, done_days, finished: random.below(6) == 0 })
        }
        (5 | 6, _) if !state.proposals.is_empty() => {
            let proposal = &state.proposals[random.up_to(state.proposals.len())];
            Change::Decide { proposal: proposal.id.clone(), accept: random.below(3) > 0 }
        }
        _ => Change::SkipDay { day: random.below(5) as u32 },
    }
}

/// A run of a lifter who mostly trains the day that is next.
fn any_run(random: &mut Random, program: &Program, checkpoint: &Checkpoint) -> Timeline {
    let mut state = start(program, checkpoint);
    let mut events = Vec::new();
    for number in 0..5 + random.below(40) as i64 {
        let time = number * DAY;
        let roll = random.below(10);
        let workout = |random: &mut Random, day: DayRef| {
            let id = format!("w{number}");
            let plan = planned(program, &state, day);
            (id.clone(), Event::Workout(any_workout(random, &id, &plan, day)))
        };
        let (id, event) = match next_day(program, &state) {
            Some(day) if roll < 7 => workout(random, day),
            _ if roll < 8 => {
                let day = any_day(random, program, &state);
                workout(random, day)
            }
            _ => (format!("c{number}"), Event::Change(any_change(random, program, &state))),
        };
        apply(program, &mut state, &event);
        events.push(Timed { at: time, id, event });
    }
    Timeline::new(events)
}

/// Corrects, takes out or puts in one workout.
fn any_correction(
    random: &mut Random,
    program: &Program,
    checkpoint: &Checkpoint,
    timeline: &Timeline,
) -> Timeline {
    let workouts: Vec<(i64, Workout)> = timeline
        .events()
        .iter()
        .filter_map(|timed| match &timed.event {
            Event::Workout(workout) => Some((timed.at, workout.clone())),
            Event::Change(_) => None,
        })
        .collect();
    let end = timeline.events().last().map_or(0, |timed| timed.at);
    let any_time = |random: &mut Random| random.below(end as u64 / 1_000 + 2) as i64 * 1_000;
    match random.below(3) {
        0 if !workouts.is_empty() => {
            let (time, mut workout) = workouts[random.up_to(workouts.len())].clone();
            let id = workout.id.clone();
            let sets: Vec<&mut SetDone> =
                workout.slots.iter_mut().flat_map(|slot| &mut slot.sets).collect();
            if let Some(set) = sets.into_iter().nth(random.up_to(10)) {
                let roll = random.below(4);
                match (roll, &mut set.done) {
                    (0, Some(done)) => {
                        done.reps = done.reps.saturating_sub(1 + random.below(4) as u32)
                    }
                    (1, Some(done)) => done.reps += 1 + random.below(10) as u32,
                    (2, done) => *done = None,
                    (_, done) => {
                        *done =
                            Some(did(20.0 + random.below(80) as f64 * 2.5, random.below(12) as u32))
                    }
                }
            }
            let time = if random.below(4) == 0 { any_time(random) } else { time };
            timeline.with_workout(&id, Some((time, workout)))
        }
        1 if !workouts.is_empty() => {
            let id = workouts[random.up_to(workouts.len())].1.id.clone();
            timeline.with_workout(&id, None)
        }
        _ => {
            // Most often the day that is next, as one that was not entered.
            let state = timeline.replay(program, checkpoint).state;
            let day = match next_day(program, &state) {
                Some(day) if random.below(2) == 0 => day,
                _ => any_day(random, program, &state),
            };
            let plan = planned(program, &state, day);
            let id = "late".to_string();
            let workout = any_workout(random, &id, &plan, day);
            timeline.with_workout(&id, Some((any_time(random), workout)))
        }
    }
}

fn kind(difference: &Difference) -> &'static str {
    match difference {
        Difference::Place { .. } => "place",
        Difference::Max { .. } => "max",
        Difference::Working { .. } => "working",
        Difference::Stage { .. } => "stage",
        Difference::Asked(_) => "asked",
        Difference::NotAsked(_) => "not asked",
    }
}

#[test]
fn keeping_the_old_values_after_any_correction_trains_on_from_where_the_run_was() {
    let mut random = Random(0x2545_F491_4F6C_DD1D);
    let programs = [gzclp(), waves(), {
        let program = two_blocks(AtEnd::Finish);
        assert_eq!(check(&program), vec![]);
        (program, squat_max(180.0))
    }];
    // How many corrections had a difference of each kind, or none.
    let mut seen: BTreeMap<&str, usize> = BTreeMap::new();
    for round in 0..300 {
        let (program, checkpoint) = &programs[round % programs.len()];
        let timeline = any_run(&mut random, program, checkpoint);
        for _ in 0..4 {
            let corrected = any_correction(&mut random, program, checkpoint, &timeline);
            let found = correction(program, checkpoint, &timeline, &corrected);
            assert_eq!(found.before, timeline.replay(program, checkpoint).state);
            assert_eq!(found.after, corrected.replay(program, checkpoint).state);
            assert_eq!(found.differences, differences(program, &found.before, &found.after));

            let changes = found.keep();
            let kept = with_changes(&corrected, changes.clone()).replay(program, checkpoint).state;
            let before = &found.before;
            assert_eq!(kept.place(), before.place());
            for (lift, max) in &before.maxes {
                let own = program
                    .lifts
                    .iter()
                    .any(|known| known.id == *lift && matches!(known.max, MaxSource::Own(_)));
                if own {
                    assert_eq!(kept.maxes.get(lift), Some(max), "{lift}");
                }
            }
            for track in &program.tracks {
                let weight = working_weight(program, before, &track.id);
                if weight.is_some() {
                    assert_eq!(working_weight(program, &kept, &track.id), weight, "{}", track.id);
                }
                assert_eq!(kept.tracks[&track.id].stage, before.tracks[&track.id].stage);
            }
            // Left: only values that were not there before, and questions.
            for left in differences(program, before, &kept) {
                match left {
                    Difference::Max { from: None, .. }
                    | Difference::Working { from: None, .. }
                    | Difference::Asked(_)
                    | Difference::NotAsked(_) => {}
                    other => panic!("{other:?} after {:?}", found.differences),
                }
            }

            if found.differences.is_empty() {
                // Nothing to keep, and keeping it changes nothing.
                assert_eq!(changes, vec![]);
                assert_eq!(kept, found.after);
                *seen.entry("nothing").or_default() += 1;
            }
            let kinds: BTreeSet<&str> = found.differences.iter().map(kind).collect();
            for kind in kinds {
                *seen.entry(kind).or_default() += 1;
            }
        }
    }
    let at_least = [
        ("nothing", 450),
        ("place", 130),
        ("max", 15),
        ("working", 250),
        ("stage", 120),
        ("asked", 6),
        ("not asked", 75),
    ];
    for (kind, count) in at_least {
        assert!(seen.get(kind).copied().unwrap_or_default() > count, "{seen:?}");
    }
}

#[test]
fn a_timeline_keeps_one_workout_and_one_change_of_an_id_the_first_in_order() {
    let timeline = Timeline::new(vec![
        at(2_000, "w1", squats("w1", 1, 105.0)),
        at(3_000, "c", set_working(150.0)),
        at(1_000, "w1", squats("w1", 0, 100.0)),
        at(500, "c", set_working(120.0)),
        // A change may have the id of a workout: both stay.
        at(1_000, "w1", set_working(130.0)),
    ]);
    assert_eq!(
        timeline.events(),
        [
            at(500, "c", set_working(120.0)),
            at(1_000, "w1", squats("w1", 0, 100.0)),
            at(1_000, "w1", set_working(130.0)),
        ]
    );
    // At the same time as well, the one that comes first is kept.
    let same = |weight| at(1_000, "c", set_working(weight));
    assert_eq!(Timeline::new(vec![same(120.0), same(130.0)]).events(), [same(120.0)]);
    assert_eq!(Timeline::new(vec![same(130.0), same(120.0)]).events(), [same(130.0)]);
    // What replays is what is kept.
    let program = linear();
    let state = timeline.replay(&program, &Checkpoint::default()).state;
    assert_eq!(squat_weight(&program, &state), Some(kg(130.0)));
}

#[test]
fn a_place_with_every_day_done_moves_on_to_the_next_week() {
    let program = two_blocks(AtEnd::Finish);
    let mut state = start(&program, &Checkpoint::default());
    let full = place(week_at(0, 0, 0), &[0, 1], false);
    let effects = change(&program, &mut state, Change::Place(full.clone()));
    let from = place(week_at(0, 0, 0), &[], false);
    let week = Effect::Week { from: week_at(0, 0, 0), to: week_at(0, 0, 1) };
    assert_eq!(effects, vec![Effect::Placed { from, to: full }, week]);
    assert_eq!(state.place(), place(week_at(0, 0, 1), &[], false));
    assert_eq!(next_day(&program, &state), Some(day_at(0, 1, 0)));

    // At the end of a block, its review asks its questions.
    let last = place(week_at(0, 0, 1), &[0, 1], false);
    let effects = change(&program, &mut state, Change::Place(last.clone()));
    assert_eq!(
        effects,
        vec![
            Effect::Placed { from: state_place(week_at(0, 0, 1)), to: last },
            Effect::Proposed(review(0, "squat", kg(5.0))),
            Effect::Proposed(review(0, "bench", lbs(5.0))),
            Effect::Week { from: week_at(0, 0, 1), to: week_at(0, 1, 0) },
        ]
    );
    assert_eq!(state.place(), place(week_at(0, 1, 0), &[], false));
    assert_eq!(state.proposals, vec![review(0, "squat", kg(5.0)), review(0, "bench", lbs(5.0))]);

    // At the end of the program, it is over, on its last week.
    let end = place(week_at(0, 1, 0), &[0], false);
    let effects = change(&program, &mut state, Change::Place(end.clone()));
    let from = place(week_at(0, 1, 0), &[], false);
    assert_eq!(effects, vec![Effect::Placed { from, to: end.clone() }, Effect::Finished]);
    assert_eq!(state.place(), place(week_at(0, 1, 0), &[0], true));
    assert_eq!(next_day(&program, &state), None);

    // A program that repeats starts its next round.
    let program = two_blocks(AtEnd::Repeat);
    let mut state = start(&program, &Checkpoint::default());
    change(&program, &mut state, Change::Place(end));
    assert_eq!(state.place(), place(week_at(1, 0, 0), &[], false));
}

/// The place of a week with no day done, not over.
fn state_place(week: WeekRef) -> Place {
    place(week, &[], false)
}

#[test]
fn a_place_with_every_day_done_that_is_over_stays() {
    let program = two_blocks(AtEnd::Repeat);
    let mut state = start(&program, &Checkpoint::default());
    let over = place(week_at(0, 0, 1), &[0, 1], true);
    let effects = change(&program, &mut state, Change::Place(over.clone()));
    assert_eq!(effects, vec![Effect::Placed { from: state_place(week_at(0, 0, 0)), to: over }]);
    assert_eq!(state.place(), place(week_at(0, 0, 1), &[0, 1], true));
    assert_eq!(state.proposals, vec![]);
    // Some days done is a place to stay as well.
    let some = place(week_at(0, 0, 1), &[1], false);
    change(&program, &mut state, Change::Place(some.clone()));
    assert_eq!(state.place(), some);
}

/// Squats at shares of the training max, and rows that add 2.5 kg after a good session, on
/// the first day; on the second, pause squats whose weight is a share of the max until
/// they are done. The block of one week has a review.
fn follower() -> (Program, Checkpoint) {
    let more = vec![rule(When::AllSetsDone, vec![Then::Add(kg(2.5))])];
    let row = track("row", Start::Weight(kg(60.0)), vec![stage("3x5", "3x5 w", more.clone())]);
    let of_max = Start::OfMax { lift: "squat".into(), share: pct(80.0) };
    let pause = track("pause", of_max, vec![stage("3x3", "3x3 w", more)]);
    let days = vec![
        vec![slot("squat", Some("squat"), None, "3x5 75%"), slot("row", None, Some("row"), "")],
        vec![slot("pause_squat", Some("squat"), Some("pause"), "")],
    ];
    let mut cycle = block(vec![week(days)]);
    cycle.review = vec![MaxChange { lift: "squat".into(), add: kg(5.0) }];
    let lifts = vec![own("squat", MaxKind::TrainingMax)];
    let program = program(lifts, vec![row, pause], vec![cycle], AtEnd::Repeat);
    assert_eq!(check(&program), vec![]);
    let maxes = BTreeMap::from([("squat".to_string(), kg(180.0))]);
    (program, Checkpoint { maxes, ..Checkpoint::default() })
}

#[test]
fn keeping_puts_back_the_max_first_and_a_weight_that_follows_it_goes_on_following() {
    let (program, checkpoint) = follower();
    let first_day = |id: &str, round: u32| {
        let day = DayRef { week: week_at(round, 0, 0), day: 0 };
        let squats = as_planned(3, 135.0, 5);
        workout(id, day, vec![(0, squats), (1, as_planned(3, 60.0, 5))])
    };
    let Event::Workout(w0) = first_day("w0", 0) else { unreachable!() };
    let Event::Workout(w1) = first_day("w1", 1) else { unreachable!() };
    // The first day, the second skipped, the review's raise taken, the next first day.
    let accept = Change::Decide { proposal: review(0, "squat", kg(5.0)).id, accept: true };
    let timeline = Timeline::default()
        .with_workout("w0", Some((DAY, w0)))
        .with_change("skip", 2 * DAY, Change::SkipDay { day: 1 })
        .with_change("yes", 3 * DAY, accept)
        .with_workout("w1", Some((4 * DAY, w1)));
    let before = timeline.replay(&program, &checkpoint).state;
    assert_eq!(before.maxes["squat"], kg(185.0));
    assert_eq!(working_weight(&program, &before, "pause"), Some(kg(148.0)));
    assert_eq!(working_weight(&program, &before, "row"), Some(kg(65.0)));

    // The first workout taken out: no week was done, so there was no raise to take, and
    // the next first day is of a week that never came.
    let corrected = timeline.with_workout("w0", None);
    let found = correction(&program, &checkpoint, &timeline, &corrected);
    assert_eq!(
        found.differences,
        vec![
            Difference::Place {
                from: place(week_at(1, 0, 0), &[0], false),
                to: place(week_at(0, 0, 0), &[1], false),
            },
            Difference::Max { lift: "squat".into(), from: Some(kg(185.0)), to: Some(kg(180.0)) },
            // The rows of the second round still count: they were lifted.
            working("row", Some(65.0), Some(62.5)),
            working("pause", Some(148.0), Some(144.0)),
        ]
    );
    // Keeping each difference as it is would pin the pause squats at 148 kg.
    let pin = Change::SetWorking { track: "pause".into(), weight: kg(148.0) };
    assert!(keep(&found.differences).contains(&pin));
    // The max put back brings the pause squats back with it; the rows are still apart.
    let changes = found.keep();
    assert_eq!(
        changes,
        vec![
            Change::Place(place(week_at(1, 0, 0), &[0], false)),
            Change::SetMax { lift: "squat".into(), max: kg(185.0) },
            Change::SetWorking { track: "row".into(), weight: kg(65.0) },
        ]
    );
    let kept = with_changes(&corrected, changes);
    let mut state = kept.replay(&program, &checkpoint).state;
    assert_eq!(differences(&program, &before, &state), vec![]);
    // A higher max later still moves them.
    change(&program, &mut state, Change::SetMax { lift: "squat".into(), max: kg(200.0) });
    assert_eq!(working_weight(&program, &state, "pause"), Some(kg(160.0)));
    assert_eq!(working_weight(&program, &state, "row"), Some(kg(65.0)));
}

#[test]
fn a_change_that_was_taken_back_counts_as_never_made() {
    let program = linear();
    let set = || at(2_000, "set", set_working(80.0));
    let back = |at_ms, id: &str, of: &str| {
        at(at_ms, id, Event::Change(Change::TakeBack { change: of.into() }))
    };
    let done = [at(1_000, "w1", squats("w1", 0, 100.0)), at(3_000, "w2", squats("w2", 1, 80.0))];
    let weight = |events: Vec<Timed>| {
        let state = Timeline::new(events).replay(&program, &Checkpoint::default()).state;
        squat_weight(&program, &state)
    };
    let with = |more: Vec<Timed>| done.iter().cloned().chain(more).collect::<Vec<_>>();
    let never = weight(with(vec![]));
    assert_eq!(never, Some(kg(110.0)));
    assert_eq!(weight(with(vec![set()])), Some(kg(85.0)));
    assert_eq!(weight(with(vec![set(), back(4_000, "b", "set")])), never);
    // Also from a device whose clock is behind.
    assert_eq!(weight(with(vec![set(), back(500, "b", "set")])), never);
    // Taking back what is not there, or a workout, does nothing.
    assert_eq!(weight(with(vec![set(), back(4_000, "b", "other")])), Some(kg(85.0)));
    assert_eq!(weight(with(vec![set(), back(4_000, "b", "w2")])), Some(kg(85.0)));

    // The record that it was taken back stays, and can be read again.
    let timeline = Timeline::new(with(vec![set(), back(4_000, "b", "set")]));
    assert_eq!(ids(&timeline), ["w1", "w2", "b"]);
    let doc = serde_json::to_string(&timeline.events()[2].event).unwrap();
    assert!(doc.contains(r#""take_back":{"change":"set"}"#), "{doc}");
}
