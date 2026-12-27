//! `fittin_engine::run`: the sets and weights of a day, what two states differ in, and
//! whole programs run from start to end (design D2 to D4 of openspec/changes/fittin-2-0).

mod common;

use std::collections::BTreeMap;

use common::*;
use fittin_core::{Listed, Loads, OneRepMax, Rack, Ratio, TrainingMax, Weight, Why, WorkingLoad};
use fittin_engine::run::{
    Change, Checkpoint, DayRef, Difference, Effect, Event, Gym, Max, Missing, NoRack, Performed,
    Place, PlannedCopy, PlannedSet, ProposalId, Replay, State, Target, TrackAt, apply, differences,
    drop_weights, keep, max_of, next_day, next_weight, plan_day, replay, start, working_weight,
};
use fittin_plan::program::sets::parse;
use fittin_plan::program::{
    AtEnd, Exercise, MaxChange, MaxKind, Program, Reps, Role, Start, Then, When,
};

/// A rack for everything except the exercises named here.
struct Except(Rack, &'static [&'static str]);

impl Gym for Except {
    fn equipment(&self, exercise: &Exercise) -> Option<&dyn Loads> {
        (!self.1.contains(&exercise.id.as_str())).then_some(&self.0 as &dyn Loads)
    }
}

fn lifts() -> Vec<fittin_plan::program::Lift> {
    vec![
        own("squat", MaxKind::TrainingMax),
        own("bench", MaxKind::OneRepMax),
        own("deadlift", MaxKind::OneRepMax),
        of_lift("pause-squat", "squat", 90.0),
        of_lift("pin-squat", "pause-squat", 50.0),
        of_lift("close-grip", "bench", 90.0),
        of_lift("loop-a", "loop-b", 90.0),
        of_lift("loop-b", "loop-a", 90.0),
        of_lift("orphan", "nothing", 90.0),
    ]
}

fn maxes() -> Checkpoint {
    let maxes = [("squat", kg(187.5)), ("bench", kg(137.5))];
    Checkpoint {
        maxes: maxes.into_iter().map(|(lift, max)| (lift.to_string(), max)).collect(),
        ..Checkpoint::default()
    }
}

/// One day with a slot for every way a weight can be found, or not found.
fn every_load() -> Program {
    let press = stage("s1", "3x5 w, 1x5+ 90%w", vec![]);
    let tracks = vec![
        track("rows", Start::Ask, vec![stage("only", "3x10 w", vec![])]),
        track("press", Start::Weight(kg(60.0)), vec![press, stage("s2", "6x2 w", vec![])]),
    ];
    let day = vec![
        slot("squat", Some("squat"), None, "wu 1x5 40%, 1x1 92.5%, 2x3 -10%"),
        slot("bench", Some("bench"), None, "1x1 @8, <=4x3 @9, 3x8-12 @7, 1x5+ @9, 2x30s @8, 3x5"),
        slot("pin-squat", Some("pin-squat"), None, "3x5 80%"),
        slot("deadlift", Some("deadlift"), None, "3x5 80%, 1x3 @8, 1x3 -10%"),
        slot("row", None, Some("rows"), "3x10 w, 2x10 60%w"),
        slot("press", None, Some("press"), ""),
        slot("tempo-squat", Some("squat"), Some("press"), "1x5 @8, 1x30 85%"),
        slot("loop", Some("loop-a"), None, "1x5 80%"),
        slot("unchecked", None, None, "1x5 80%, 1x5 w"),
        slot("ghost", None, Some("ghost"), ""),
        slot("high-reps", Some("bench"), None, "1x30 @6"),
    ];
    program(lifts(), tracks, vec![block(vec![week(vec![day])])], AtEnd::Finish)
}

fn loaded(load: WorkingLoad) -> Target {
    Target::Loaded(load.on(&Rack::standard_kg()))
}

fn targets(sets: &[PlannedSet]) -> Vec<Target> {
    sets.iter().map(|set| set.target.clone()).collect()
}

#[test]
fn every_kind_of_load_becomes_a_weight_with_its_reason_or_says_what_is_missing() {
    let program = every_load();
    let state = start(&program, &maxes());
    let gym = Except(Rack::standard_kg(), &["pin-squat"]);
    let day = plan_day(&program, &state, day_at(0, 0, 0), &gym).unwrap();
    assert_eq!(day.day, day_at(0, 0, 0));
    assert_eq!(day.slots.len(), 11);
    assert_eq!(
        day.slots.iter().map(|slot| slot.slot).collect::<Vec<_>>(),
        (0..11).collect::<Vec<_>>()
    );

    // Percent of a training max, and back-offs from the top set as it is loaded.
    let squat = TrainingMax::new(kg(187.5));
    let top = loaded(squat.percent(pct(92.5)));
    assert_eq!(top.weight(), Some(kg(172.5)));
    let back_off = loaded(WorkingLoad::percent_of_top_set(kg(172.5), pct(90.0), None));
    assert_eq!(back_off.weight(), Some(kg(155.0)));
    assert_eq!(
        targets(&day.slots[0].sets),
        vec![loaded(squat.percent(pct(40.0))), top, back_off.clone(), back_off]
    );
    let sets = &day.slots[0].sets;
    assert_eq!(
        sets.iter().map(|set| set.role).collect::<Vec<_>>(),
        [Role::Warmup, Role::Work, Role::Work, Role::Work]
    );
    assert_eq!(
        sets.iter().map(|set| set.back_off).collect::<Vec<_>>(),
        [None, None, Some(pct(90.0)), Some(pct(90.0))]
    );
    assert_eq!(sets[3].reps, Reps::Fixed(3));
    assert_eq!(day.slots[0].stage, None);
    let Target::Loaded(suggestion) = &sets[1].target else { panic!() };
    assert_eq!(
        suggestion.to_string(),
        "92.5% of 187.5 kg training max = 173.438 kg, loaded as 172.5 kg"
    );

    // An RPE with a one-rep max: the chart gives the weight, for the fewest reps asked.
    let bench = OneRepMax::new(kg(137.5));
    let at = |reps, value| loaded(bench.at_rpe(reps, rpe(value)).unwrap());
    let sets = &day.slots[1].sets;
    let mut expected = vec![at(1, 8.0)];
    expected.extend(vec![at(3, 9.0); 4]);
    expected.extend(vec![at(8, 7.0); 3]);
    expected.push(at(5, 9.0));
    // Seconds are not on the chart, and without an RPE nothing is asked: the lifter chooses.
    expected.extend(vec![Target::Open; 5]);
    assert_eq!(targets(sets), expected);
    assert_ne!(at(8, 7.0), at(12, 7.0));
    assert_eq!(sets[0].rpe, Some(rpe(8.0)));
    assert_eq!(sets[13].rpe, None);
    // "Sets until RPE 9, at most 4": the first is asked for, the others may be left out.
    let optional: Vec<bool> = sets.iter().map(|set| set.optional).collect();
    assert_eq!(optional[..6], [false, false, true, true, true, false]);
    assert!(optional[6..].iter().all(|optional| !optional));

    // A lift that takes its max from a lift that takes its max: 187.5 x 90% x 50%.
    let pin = TrainingMax::new(kg(84.375)).percent(pct(80.0));
    assert_eq!(targets(&day.slots[2].sets), vec![Target::Exact(pin); 3]);
    assert_eq!(day.slots[2].sets[0].target.weight(), Some(kg(67.5)));
    assert_eq!(pin.why(), Why::PercentOfTrainingMax { share: pct(80.0), max: kg(84.375) });

    // No max entered: the percentage says so, the RPE set is open, the back-off has no top set.
    let mut expected = vec![Target::Missing(Missing::Max); 3];
    expected.extend([Target::Open, Target::Missing(Missing::TopSet)]);
    assert_eq!(targets(&day.slots[3].sets), expected);
    assert_eq!(day.slots[3].sets[4].back_off, Some(pct(90.0)));
    assert_eq!(day.slots[3].sets[4].target.weight(), None);

    // A track that asks and has no weight yet.
    assert_eq!(targets(&day.slots[4].sets), vec![Target::Missing(Missing::WorkingWeight); 5]);
    assert_eq!(day.slots[4].stage.as_deref(), Some("only"));

    // No sets of its own: the sets of the stage its track is in.
    let press = |share| loaded(WorkingLoad::percent_of_working(kg(60.0), pct(share)));
    let sets = &day.slots[5].sets;
    assert_eq!(targets(sets), vec![press(100.0), press(100.0), press(100.0), press(90.0)]);
    assert_eq!(sets[3].target.weight(), Some(kg(55.0)));
    assert_eq!(sets[3].reps, Reps::Amrap { min: 5, cap: None });
    assert_eq!(day.slots[5].stage.as_deref(), Some("s1"));

    // Its own sets win over the stage's. An RPE says nothing about a training max.
    let sets = &day.slots[6].sets;
    assert_eq!(targets(sets), vec![Target::Open, loaded(squat.percent(pct(85.0)))]);
    assert_eq!(day.slots[6].stage.as_deref(), Some("s1"));

    // What a checked program cannot contain is answered, not trusted.
    assert_eq!(targets(&day.slots[7].sets), vec![Target::Missing(Missing::Max)]);
    assert_eq!(
        targets(&day.slots[8].sets),
        vec![Target::Missing(Missing::Max), Target::Missing(Missing::WorkingWeight)]
    );
    assert_eq!((day.slots[9].sets.len(), day.slots[9].stage.clone()), (0, None));
    // 30 reps at RPE 6 is beyond the chart: open, not the nearest row.
    assert_eq!(targets(&day.slots[10].sets), vec![Target::Open]);

    assert_eq!(plan_day(&program, &state, day_at(0, 0, 1), &gym), None);
    assert_eq!(plan_day(&program, &state, day_at(0, 1, 0), &gym), None);
}

#[test]
fn a_planned_set_is_copied_into_the_workout_as_it_was_shown() {
    let program = every_load();
    let state = start(&program, &maxes());
    let day = plan_day(&program, &state, day_at(0, 0, 0), &Rack::standard_kg()).unwrap();
    let copy = |slot: usize, set: usize| day.slots[slot].sets[set].copy();
    assert_eq!(copy(0, 1), planned(172.5, 1));
    assert_eq!(copy(0, 2), planned(155.0, 3));
    assert_eq!(copy(1, 0).rpe, Some(rpe(8.0)));
    assert_eq!(copy(1, 13).rpe, None);
    let range = Reps::Range { min: 8, max: 12 };
    assert_eq!(copy(1, 5).reps, range);
    assert_eq!(copy(1, 2), PlannedCopy { optional: true, ..copy(1, 1) });
    assert!(!copy(1, 1).optional);
    assert_eq!(
        copy(3, 0),
        PlannedCopy { weight: None, reps: Reps::Fixed(5), rpe: None, optional: false }
    );
    // One rack for everything rounds the pin squat too: 67.5 kg is on the bar as it is.
    assert_eq!(copy(2, 0), planned(67.5, 5));
    assert!(matches!(day.slots[2].sets[0].target, Target::Loaded(_)));
}

#[test]
fn the_top_set_is_the_heaviest_work_set_before_that_is_not_a_back_off() {
    let sets =
        "wu 1x1 200kg, 1x1 100kg, 1x1 120kg, 1x1 110kg, 2x3 -10%, 1x3 -20%, 1x1 130kg, 1x3 -10%";
    let day =
        vec![slot("squat", None, None, sets), slot("press", None, None, "1x5 225lb, 1x5 -10%")];
    let program = program(vec![], vec![], vec![block(vec![week(vec![day])])], AtEnd::Finish);
    let state = start(&program, &Checkpoint::default());
    let exact = plan_day(&program, &state, day_at(0, 0, 0), &NoRack).unwrap();
    let weights: Vec<f64> =
        exact.slots[0].sets.iter().map(|set| set.target.weight().unwrap().value()).collect();
    // Not the heavier warm-up, not the set after, and the second back-off is not 80% of the first.
    assert_eq!(weights, [200.0, 100.0, 120.0, 110.0, 108.0, 108.0, 96.0, 130.0, 117.0]);
    let Target::Exact(load) = exact.slots[0].sets[6].target else { panic!() };
    assert_eq!(
        load.why(),
        Why::PercentOfTopSet { share: pct(80.0), top_set: kg(120.0), rpe: None }
    );

    // On a kilogram rack 225 lb is loaded as 102.5 kg, and the back-off follows the bar.
    let on_rack = plan_day(&program, &state, day_at(0, 0, 0), &Rack::standard_kg()).unwrap();
    let Target::Loaded(back_off) = &on_rack.slots[1].sets[1].target else { panic!() };
    assert_eq!(
        back_off.load.why(),
        Why::PercentOfTopSet { share: pct(90.0), top_set: kg(102.5), rpe: None }
    );
    assert_eq!(back_off.total(), kg(92.5));
    // Without a rack it follows the 225 lb, in pounds.
    assert_eq!(exact.slots[1].sets[1].target.weight(), Some(lbs(202.5)));
}

/// A rack for the squat, dumbbells for the press, nothing known for anything else.
struct Mixed {
    rack: Rack,
    dumbbells: Listed,
}

impl Gym for Mixed {
    fn equipment(&self, exercise: &Exercise) -> Option<&dyn Loads> {
        match exercise.id.as_str() {
            "squat" => Some(&self.rack),
            "dumbbell-press" => Some(&self.dumbbells),
            _ => None,
        }
    }
}

#[test]
fn each_exercise_is_rounded_with_what_it_is_loaded_with_in_the_gym() {
    let day = vec![
        slot("squat", None, None, "1x5 101kg, 1x5 -10%"),
        slot("dumbbell-press", None, None, "1x10 23kg, 1x10 -10%"),
        slot("plank", None, None, "1x1 21.3kg"),
    ];
    let program = program(vec![], vec![], vec![block(vec![week(vec![day])])], AtEnd::Finish);
    let state = start(&program, &Checkpoint::default());
    let dumbbells = Listed::range(kg(2.5), kg(50.0), kg(2.5)).unwrap();
    let gym = Mixed { rack: Rack::standard_kg(), dumbbells: dumbbells.clone() };
    let plan = plan_day(&program, &state, day_at(0, 0, 0), &gym).unwrap();

    // The squat: a load of the rack, and the back-off follows the bar.
    let Target::Loaded(squat) = &plan.slots[0].sets[0].target else { panic!() };
    assert_eq!(squat.total(), kg(100.0));
    assert_eq!(squat.loaded.per_side, [(kg(25.0), 1), (kg(15.0), 1)]);
    assert_eq!(squat.to_string(), "101 kg, loaded as 100 kg");
    let Target::Loaded(back_off) = &plan.slots[0].sets[1].target else { panic!() };
    assert_eq!(
        back_off.load.why(),
        Why::PercentOfTopSet { share: pct(90.0), top_set: kg(100.0), rpe: None }
    );
    assert_eq!(back_off.total(), kg(90.0));

    // The press: one of the dumbbells, no plates, and the back-off follows the dumbbell.
    let Target::Loaded(press) = &plan.slots[1].sets[0].target else { panic!() };
    assert_eq!((press.total(), press.loaded.per_side.clone()), (kg(22.5), vec![]));
    assert!(dumbbells.weights().contains(&press.total()));
    assert_eq!(press.to_string(), "23 kg, loaded as 22.5 kg");
    let Target::Loaded(back_off) = &plan.slots[1].sets[1].target else { panic!() };
    assert_eq!(
        back_off.load.why(),
        Why::PercentOfTopSet { share: pct(90.0), top_set: kg(22.5), rpe: None }
    );
    // 90% of 22.5 kg is 20.25 kg: the 20 kg dumbbells.
    assert_eq!(back_off.total(), kg(20.0));
    assert_eq!(back_off.load.on(&dumbbells), back_off.clone());

    // The plank: nothing known, so exactly what the program says.
    let plank = WorkingLoad::fixed(kg(21.3));
    assert_eq!(targets(&plan.slots[2].sets), vec![Target::Exact(plank)]);
    assert_eq!(plan.slots[2].sets[0].target.weight(), Some(kg(21.3)));

    // On one rack for everything the press is a bar load instead: 20 + 2 x 1.25 kg.
    let on_rack = plan_day(&program, &state, day_at(0, 0, 0), &Rack::standard_kg()).unwrap();
    assert_eq!(on_rack.slots[1].sets[0].target.weight(), Some(kg(22.5)));
    assert_eq!(on_rack.slots[1].sets[1].target.weight(), Some(kg(20.0)));
    let Target::Loaded(bar) = &on_rack.slots[1].sets[0].target else { panic!() };
    assert_eq!(bar.loaded.per_side, [(kg(1.25), 1)]);
    assert_eq!(on_rack.slots[2].sets[0].target.weight(), Some(kg(22.5)));
}

#[test]
fn the_working_weight_is_explained_by_the_step_that_led_to_it() {
    let rules = vec![rule(When::AllSetsDone, vec![Then::Add(kg(2.5))])];
    let tracks =
        vec![track("t", Start::Weight(kg(100.0)), vec![stage("s", "2x5 w, 1x5 90%w", rules)])];
    let days = vec![vec![slot("squat", None, Some("t"), "")]];
    let weeks = vec![week(days.clone()), week(days.clone()), week(days)];
    let program = program(vec![], tracks, vec![block(weeks)], AtEnd::Finish);
    let rack = Rack::standard_kg();
    let mut state = start(&program, &Checkpoint::default());
    let whys = |state: &State, week: u32| -> Vec<Why> {
        let day = plan_day(&program, state, day_at(0, week, 0), &rack).unwrap();
        day.slots[0]
            .sets
            .iter()
            .map(|set| match &set.target {
                Target::Loaded(suggestion) => suggestion.load.why(),
                other => panic!("{other:?}"),
            })
            .collect()
    };
    let working = |share: f64, working: f64| Why::PercentOfWorking {
        share: pct(share),
        working: kg(working),
    };
    assert_eq!(
        whys(&state, 0),
        [working(100.0, 100.0), working(100.0, 100.0), working(90.0, 100.0)]
    );

    let plan = plan_day(&program, &state, day_at(0, 0, 0), &rack).unwrap();
    apply(&program, &mut state, &perform("w1", &plan, exactly));
    let step = Why::Step { last: kg(100.0), by: kg(2.5), heavier: true };
    // Only the whole working weight is "last time + 2.5"; a share of it is a share.
    assert_eq!(whys(&state, 1), [step, step, working(90.0, 102.5)]);
    let plan = plan_day(&program, &state, day_at(0, 1, 0), &rack).unwrap();
    let Target::Loaded(first) = &plan.slots[0].sets[0].target else { panic!() };
    assert_eq!(first.to_string(), "100 kg last time + 2.5 kg = 102.5 kg");

    // A session that misses: the weight stays and is simply the working weight.
    let missed = perform("w2", &plan, |_, _, set| {
        Some(Performed { weight: set.target.weight(), reps: 3, rpe: None })
    });
    apply(&program, &mut state, &missed);
    assert_eq!(whys(&state, 2)[0], working(100.0, 102.5));
}

#[test]
fn a_max_is_the_lifters_own_or_a_share_of_another_lifts() {
    let loads = every_load();
    let state = start(&loads, &maxes());
    let max = |lift: &str| max_of(&loads, &state, lift);
    assert_eq!(max("squat"), Some(Max::Training(TrainingMax::new(kg(187.5)))));
    assert_eq!(max("bench"), Some(Max::OneRep(OneRepMax::new(kg(137.5)))));
    // The kind is the kind of the lift it rests on.
    assert_eq!(max("pause-squat"), Some(Max::Training(TrainingMax::new(kg(168.75)))));
    assert_eq!(max("pin-squat"), Some(Max::Training(TrainingMax::new(kg(84.375)))));
    assert_eq!(max("close-grip"), Some(Max::OneRep(OneRepMax::new(kg(123.75)))));
    assert_eq!(max("pin-squat").unwrap().weight(), kg(84.375));
    assert_eq!(max("close-grip").unwrap().weight(), kg(123.75));
    assert_eq!(
        max("close-grip").unwrap().percent(pct(80.0)).why(),
        Why::PercentOfOneRepMax { share: pct(80.0), max: kg(123.75) }
    );
    // Not entered, a circle, a parent that is not there, a lift that is not there.
    for lift in ["deadlift", "loop-a", "loop-b", "orphan", "nothing"] {
        assert_eq!(max(lift), None, "{lift}");
    }

    // A chain as long as the list of lifts is followed to its end.
    let chain =
        vec![of_lift("c", "b", 50.0), of_lift("b", "a", 50.0), own("a", MaxKind::OneRepMax)];
    let chained = program(chain, vec![], vec![], AtEnd::Finish);
    let checkpoint = Checkpoint {
        maxes: BTreeMap::from([("a".to_string(), lbs(400.0))]),
        ..Checkpoint::default()
    };
    let state = start(&chained, &checkpoint);
    assert_eq!(max_of(&chained, &state, "c").unwrap().weight(), lbs(100.0));
}

#[test]
fn a_working_weight_that_cannot_be_found_is_none_and_never_loops() {
    let of = |track: &str| Start::OfTrack { track: track.into(), share: pct(50.0) };
    let only = || vec![stage("s", "1x5 w", vec![])];
    let tracks = vec![
        track("a", of("b"), only()),
        track("b", of("a"), only()),
        track("c", of("d"), only()),
        track("d", of("e"), only()),
        track("e", Start::Weight(kg(80.0)), only()),
        track("f", of("nothing"), only()),
        track("g", Start::OfMax { lift: "nothing".into(), share: pct(50.0) }, only()),
    ];
    let program = program(vec![], tracks, vec![], AtEnd::Finish);
    let mut state = start(&program, &Checkpoint::default());
    let weight = |state: &State, track: &str| working_weight(&program, state, track);
    for track in ["a", "b", "f", "g", "nothing"] {
        assert_eq!(weight(&state, track), None, "{track}");
    }
    assert_eq!(weight(&state, "c"), Some(kg(20.0)));
    assert_eq!(weight(&state, "d"), Some(kg(40.0)));
    // A weight in the state ends the chain, also in the middle of a circle.
    state.tracks.get_mut("d").unwrap().weight = Some(kg(50.0));
    state.tracks.get_mut("b").unwrap().weight = Some(lbs(90.0));
    assert_eq!(weight(&state, "c"), Some(kg(25.0)));
    assert_eq!(weight(&state, "a"), Some(lbs(45.0)));
}

/// A max, a track with two stages that starts from the max, and a track that asks.
fn two_tracks() -> Program {
    let stages = vec![stage("a", "3x5 w", vec![]), stage("b", "6x2 w", vec![])];
    let tracks = vec![
        track("t", Start::OfMax { lift: "squat".into(), share: pct(85.0) }, stages),
        track("u", Start::Ask, vec![stage("s", "3x10 w", vec![])]),
    ];
    let lifts = vec![
        own("squat", MaxKind::TrainingMax),
        of_lift("pause-squat", "squat", 90.0),
        own("bench", MaxKind::OneRepMax),
    ];
    program(lifts, tracks, vec![block(vec![week(vec![vec![]])])], AtEnd::Finish)
}

#[test]
fn differences_name_every_max_weight_and_stage_that_is_not_the_same() {
    let program = two_tracks();
    let squat = |max: f64| Checkpoint {
        maxes: BTreeMap::from([("squat".to_string(), kg(max))]),
        ..Checkpoint::default()
    };
    let from = start(&program, &squat(200.0));
    let mut to = start(&program, &squat(180.0));
    to.tracks.get_mut("t").unwrap().stage = "b".into();
    to.tracks.get_mut("u").unwrap().weight = Some(kg(40.0));

    let found = differences(&program, &from, &to);
    let (t, u) = ("t".to_string(), "u".to_string());
    assert_eq!(
        found,
        vec![
            Difference::Max { lift: "squat".into(), from: Some(kg(200.0)), to: Some(kg(180.0)) },
            // The track has no weight of its own yet, and what it would be has changed.
            Difference::Working { track: t.clone(), from: Some(kg(170.0)), to: Some(kg(153.0)) },
            Difference::Stage { track: t.clone(), from: "a".into(), to: "b".into() },
            Difference::Working { track: u.clone(), from: None, to: Some(kg(40.0)) },
        ]
    );
    assert_eq!(differences(&program, &from, &from), vec![]);
    assert_eq!(differences(&program, &to, &to), vec![]);

    // Keeping the old side: what was there comes back, what was not there cannot.
    let changes = keep(&found);
    assert_eq!(
        changes,
        vec![
            Change::SetMax { lift: "squat".into(), max: kg(200.0) },
            Change::SetWorking { track: t.clone(), weight: kg(170.0) },
            Change::SetStage { track: t.clone(), stage: "a".into() },
        ]
    );
    let mut kept = to.clone();
    for change in changes {
        apply(&program, &mut kept, &Event::Change(change));
    }
    let left = vec![Difference::Working { track: u.clone(), from: None, to: Some(kg(40.0)) }];
    assert_eq!(differences(&program, &from, &kept), left);

    // The other way round everything can be kept.
    let back = differences(&program, &to, &from);
    assert_eq!(back[3], Difference::Working { track: u.clone(), from: Some(kg(40.0)), to: None });
    let mut kept = from.clone();
    for change in keep(&back) {
        apply(&program, &mut kept, &Event::Change(change));
    }
    assert_eq!(differences(&program, &to, &kept), vec![]);

    // A max that only one side has; a track that only one side has is not compared.
    let mut more = from.clone();
    more.maxes.insert("bench".into(), lbs(225.0));
    more.tracks.remove("u");
    let found = differences(&program, &from, &more);
    assert_eq!(
        found,
        vec![Difference::Max { lift: "bench".into(), from: None, to: Some(lbs(225.0)) }]
    );
    assert_eq!(keep(&found), vec![]);
}

/// Squats every session: `add` kilograms after a good one.
fn linear(add: f64) -> Program {
    let rules = vec![rule(When::AllSetsDone, vec![Then::Add(kg(add))])];
    let tracks = vec![track("squat", Start::Weight(kg(100.0)), vec![stage("3x5", "3x5 w", rules)])];
    let day = vec![slot("squat", None, Some("squat"), ""), slot("plank", None, None, "3x60s")];
    program(vec![], tracks, vec![block(vec![week(vec![day])])], AtEnd::Repeat)
}

/// Trains the next day `sessions` times. `lift` gets the session number first.
fn train(
    program: &Program,
    sessions: usize,
    lift: impl Fn(usize, u32, usize, &PlannedSet) -> Option<Performed>,
) -> (Vec<Event>, State) {
    let rack = Rack::standard_kg();
    let mut state = start(program, &Checkpoint::default());
    let mut events = Vec::new();
    for session in 0..sessions {
        let day = next_day(program, &state).unwrap();
        let plan = plan_day(program, &state, day, &rack).unwrap();
        let event = perform(&format!("w{session}"), &plan, |slot, set, planned| {
            lift(session, slot, set, planned)
        });
        apply(program, &mut state, &event);
        events.push(event);
    }
    (events, state)
}

#[test]
fn lifting_lighter_than_planned_or_skipping_does_not_move_the_plan() {
    let program = linear(5.0);
    // Session 1: all the reps, with 80 kg where 100 kg was planned (audit B6).
    // Session 2: the squat is skipped (audit B7). Session 3: as planned.
    let (events, state) = train(&program, 3, |session, slot, set, planned| match (session, slot) {
        (0, 0) => Some(Performed { weight: Some(kg(80.0)), reps: 5, rpe: None }),
        (1, 0) => None,
        _ => exactly(slot, set, planned),
    });
    let Event::Workout(third) = &events[2] else { panic!() };
    assert_eq!(third.slots[0].sets[0].planned, Some(planned(100.0, 5)));
    assert_eq!(working_weight(&program, &state, "squat"), Some(kg(105.0)));
    assert_eq!(state.week, week_at(3, 0, 0));
}

#[test]
fn correcting_an_old_workout_shows_what_would_change_and_the_lifter_can_keep_the_old_loads() {
    let program = linear(5.0);
    let (mut events, before) =
        train(&program, 4, |_, slot, set, planned| exactly(slot, set, planned));
    assert_eq!(working_weight(&program, &before, "squat"), Some(kg(120.0)));

    // The second session's last set was really 4 reps.
    let Event::Workout(second) = &mut events[1] else { panic!() };
    second.slots[0].sets[2].done.as_mut().unwrap().reps = 4;
    let after = replay(&program, &Checkpoint::default(), &events).state;
    let found = differences(&program, &before, &after);
    let squat = "squat".to_string();
    assert_eq!(
        found,
        vec![Difference::Working { track: squat, from: Some(kg(120.0)), to: Some(kg(115.0)) }]
    );
    // Where the lifter is in the program does not depend on the reps.
    assert_eq!(after.week, before.week);

    // The lifter keeps 120 kg: the changes go after the events, and the state is still
    // nothing but the events replayed.
    events.extend(keep(&found).into_iter().map(Event::Change));
    let kept = replay(&program, &Checkpoint::default(), &events).state;
    assert_eq!(differences(&program, &before, &kept), vec![]);
    let plan = plan_day(&program, &kept, next_day(&program, &kept).unwrap(), &Rack::standard_kg())
        .unwrap();
    assert_eq!(plan.slots[0].sets[0].target.weight(), Some(kg(120.0)));
}

#[test]
fn a_stage_ladder_runs_down_and_starts_again_lighter() {
    let ladder = |next: Vec<Then>| {
        vec![rule(When::AllSetsDone, vec![Then::Add(kg(5.0))]), rule(When::AnySetMissed, next)]
    };
    let stages = vec![
        stage("5x3", "4x3 w, 1x3+ w", ladder(vec![Then::GoToStage("6x2".into())])),
        stage("6x2", "5x2 w, 1x2+ w", ladder(vec![Then::GoToStage("10x1".into())])),
        stage(
            "10x1",
            "9x1 w, 1x1+ w",
            ladder(vec![Then::Scale(pct(85.0)), Then::GoToStage("5x3".into())]),
        ),
    ];
    let tracks = vec![track("t1", Start::Weight(kg(100.0)), stages)];
    let days =
        vec![vec![slot("squat", None, Some("t1"), "")], vec![slot("curl", None, None, "3x10")]];
    let program = program(vec![], tracks, vec![block(vec![week(days)])], AtEnd::Repeat);

    // This lifter can do 3 reps up to 110 kg, 2 up to 120 kg and 1 up to 125 kg.
    let reps_possible = |weight: f64| match weight {
        w if w <= 110.0 => 3,
        w if w <= 120.0 => 2,
        w if w <= 125.0 => 1,
        _ => 0,
    };
    let mut seen = Vec::new();
    let mut state = start(&program, &Checkpoint::default());
    let rack = Rack::standard_kg();
    for session in 0..20 {
        let day = next_day(&program, &state).unwrap();
        assert_eq!(day.day, session % 2);
        let plan = plan_day(&program, &state, day, &rack).unwrap();
        if day.day == 0 {
            let first = &plan.slots[0].sets[0];
            seen.push((
                plan.slots[0].stage.clone().unwrap(),
                first.target.weight().unwrap().value(),
                plan.slots[0].sets.len(),
            ));
        }
        let event = perform(&format!("w{session}"), &plan, |_, _, set| {
            let weight = set.target.weight()?;
            Some(Performed { weight: Some(weight), reps: reps_possible(weight.value()), rpe: None })
        });
        apply(&program, &mut state, &event);
    }
    let expected = [
        ("5x3", 100.0, 5),
        ("5x3", 105.0, 5),
        ("5x3", 110.0, 5),
        ("5x3", 115.0, 5),
        ("6x2", 115.0, 6),
        ("6x2", 120.0, 6),
        ("6x2", 125.0, 6),
        ("10x1", 125.0, 10),
        ("10x1", 130.0, 10),
        // 85% of 130 kg is 110.5 kg, which is loaded as 110 kg.
        ("5x3", 110.0, 5),
    ];
    let seen: Vec<(&str, f64, usize)> =
        seen.iter().map(|(stage, weight, sets)| (stage.as_str(), *weight, *sets)).collect();
    assert_eq!(seen, expected);
    // The bar had 110 kg, the working weight is 110.5 kg, and the next step starts there.
    assert_eq!(state.tracks["t1"].weight, Some(kg(115.5)));
    assert_eq!(state.week, week_at(10, 0, 0));
}

#[test]
fn a_training_max_goes_up_at_the_end_of_a_block_once_the_lifter_agrees() {
    // Three weeks in the manner of 5/3/1, which 1.x could not run (audit B8).
    let day = |sets: &str| vec![vec![slot("squat", Some("squat"), None, sets)]];
    let mut cycle = block(vec![
        week(day("1x5 65%, 1x5 75%, 1x5+ 85%")),
        week(day("1x3 70%, 1x3 80%, 1x3+ 90%")),
        week(day("1x5 75%, 1x3 85%, 1x1+ 95%")),
    ]);
    cycle.review = vec![MaxChange { lift: "squat".into(), add: kg(5.0) }];
    let program =
        program(vec![own("squat", MaxKind::TrainingMax)], vec![], vec![cycle], AtEnd::Repeat);
    let rack = Rack::standard_kg();
    let checkpoint = Checkpoint {
        maxes: BTreeMap::from([("squat".to_string(), kg(180.0))]),
        ..Checkpoint::default()
    };
    let mut state = start(&program, &checkpoint);
    let mut tops = Vec::new();
    for session in 0..3 {
        let plan = plan_day(&program, &state, next_day(&program, &state).unwrap(), &rack).unwrap();
        tops.push(plan.slots[0].sets[2].target.weight().unwrap().value());
        apply(&program, &mut state, &perform(&format!("w{session}"), &plan, exactly));
    }
    assert_eq!(tops, [152.5, 162.5, 170.0]);
    assert_eq!(state.week, week_at(1, 0, 0));
    assert_eq!(state.proposals.len(), 1);

    let first_set = |state: &State| {
        let plan = plan_day(&program, state, next_day(&program, state).unwrap(), &rack).unwrap();
        let Target::Loaded(suggestion) = &plan.slots[0].sets[0].target else { panic!() };
        suggestion.to_string()
    };
    // Until the lifter answers, the new round uses the old max.
    assert_eq!(first_set(&state), "65% of 180 kg training max = 117 kg, loaded as 117.5 kg");
    let proposal = ProposalId::Review { round: 0, block: 0, lift: "squat".into() };
    let effects =
        apply(&program, &mut state, &Event::Change(Change::Decide { proposal, accept: true }));
    assert_eq!(
        effects,
        vec![Effect::Max { lift: "squat".into(), from: Some(kg(180.0)), to: kg(185.0) }]
    );
    assert_eq!(first_set(&state), "65% of 185 kg training max = 120.25 kg, loaded as 120 kg");
}

#[test]
fn everything_about_a_run_is_stored_as_json_and_read_back_the_same() {
    let program = linear(5.0);
    let (mut events, _) = train(&program, 2, |_, slot, set, planned| {
        exactly(slot, set, planned).map(|done| Performed { rpe: Some(rpe(8.5)), ..done })
    });
    events.push(Event::Change(Change::SetWorking { track: "squat".into(), weight: lbs(245.0) }));
    events.push(Event::Change(Change::SkipDay { day: 3 }));
    let checkpoint = Checkpoint {
        week: week_at(1, 0, 0),
        done_days: [4].into(),
        maxes: BTreeMap::from([("squat".to_string(), kg(200.0))]),
        tracks: BTreeMap::from([(
            "squat".to_string(),
            TrackAt { weight: Some(kg(100.0)), stage: None },
        )]),
        finished: true,
    };
    let run = replay(&program, &Checkpoint::default(), &events);

    let json = serde_json::to_string(&events).unwrap();
    assert_eq!(serde_json::from_str::<Vec<Event>>(&json).unwrap(), events);
    let json = serde_json::to_string(&run).unwrap();
    assert_eq!(serde_json::from_str::<Replay>(&json).unwrap(), run);
    let json = serde_json::to_string(&checkpoint).unwrap();
    assert_eq!(serde_json::from_str::<Checkpoint>(&json).unwrap(), checkpoint);

    // The stored form of the parts that are kept for good. Changing it needs a migration.
    assert_eq!(
        json,
        r#"{"week":{"round":1,"block":0,"week":0},"done_days":[4],"maxes":{"squat":{"value":200.0,"unit":"kg"}},"tracks":{"squat":{"weight":{"value":100.0,"unit":"kg"}}},"finished":true}"#
    );
    assert_eq!(serde_json::from_str::<Checkpoint>("{}").unwrap(), Checkpoint::default());
    assert_eq!(
        serde_json::to_string(&Checkpoint::default()).unwrap(),
        r#"{"week":{"round":0,"block":0,"week":0}}"#
    );
    let Event::Workout(first) = &events[0] else { panic!() };
    assert_eq!(
        serde_json::to_string(&first.slots[0].sets[0]).unwrap(),
        r#"{"role":"work","planned":{"weight":{"value":100.0,"unit":"kg"},"reps":{"fixed":5},"optional":false},"done":{"weight":{"value":100.0,"unit":"kg"},"reps":5,"rpe":8.5}}"#
    );
    assert_eq!(
        serde_json::to_string(&events[2..]).unwrap(),
        r#"[{"change":{"set_working":{"track":"squat","weight":{"value":245.0,"unit":"lbs"}}}},{"change":{"skip_day":{"day":3}}}]"#
    );
    let decide = Change::Decide {
        proposal: ProposalId::Rule {
            workout: "w1".into(),
            track: "t".into(),
            lift: "squat".into(),
        },
        accept: false,
    };
    assert_eq!(
        serde_json::to_string(&decide).unwrap(),
        r#"{"decide":{"proposal":{"rule":{"workout":"w1","track":"t","lift":"squat"}},"accept":false}}"#
    );
    assert_eq!(
        serde_json::to_string(&run.log[0]).unwrap(),
        r#"[{"rule":{"track":"squat","stage":"3x5","rule":0}},{"working":{"track":"squat","from":{"value":100.0,"unit":"kg"},"to":{"value":105.0,"unit":"kg"}}},{"day_done":{"week":{"round":0,"block":0,"week":0},"day":0}},{"week":{"from":{"round":0,"block":0,"week":0},"to":{"round":1,"block":0,"week":0}}}]"#
    );
    assert_eq!(serde_json::to_string(&run.log[3]).unwrap(), r#"[{"ignored":"no_such_day"}]"#);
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

    fn pick<'a>(&mut self, from: &[&'a str]) -> &'a str {
        from[self.below(from.len() as u64) as usize]
    }

    fn weight(&mut self) -> Weight {
        let value = self.below(4_000) as f64 * 2.5;
        if self.below(3) == 0 { lbs(value) } else { kg(value) }
    }

    fn share(&mut self) -> Ratio {
        Ratio::percent(self.below(1_001) as f64).unwrap()
    }
}

const LIFTS: [&str; 4] = ["l0", "l1", "l2", "missing"];
const TRACKS: [&str; 4] = ["t0", "t1", "t2", "missing"];
const STAGES: [&str; 3] = ["s0", "s1", "missing"];
const SETS: [&str; 8] = [
    "3x5 w",
    "1x1 @8, 4x3 -10%",
    "wu 1x5 50%, 3x5 85%",
    "<=5x3 @9",
    "3x8-12 60%w",
    "1x5+ 100kg",
    "2x30s",
    "1x3 -10%",
];

/// A program that may well be wrong: names that do not exist, circles, empty parts.
fn any_program(random: &mut Random) -> Program {
    let lifts = LIFTS[..3]
        .iter()
        .map(|id| match random.below(3) {
            0 => own(id, MaxKind::TrainingMax),
            1 => own(id, MaxKind::OneRepMax),
            _ => of_lift(id, random.pick(&LIFTS), 90.0),
        })
        .collect();
    let then = |random: &mut Random| match random.below(6) {
        5 => Then::TakeLifted(random.share()),
        0 => Then::Add(random.weight()),
        1 => Then::Subtract(random.weight()),
        2 => Then::Scale(random.share()),
        3 => Then::GoToStage(random.pick(&STAGES).into()),
        _ => Then::RaiseMax { lift: random.pick(&LIFTS).into(), by: random.weight() },
    };
    let when = |random: &mut Random| match random.below(9) {
        6 => When::RpeAsPlanned,
        7 => When::TotalRepsDone,
        8 => When::Always,
        0 => When::AllSetsDone,
        1 => When::AnySetMissed,
        2 => When::TopOfRange,
        3 => When::LastSetReps { at_least: random.below(12) as u32 },
        4 => When::RpeAtMost(rpe(6.0 + random.below(9) as f64 / 2.0)),
        _ => When::All(vec![When::AllSetsDone; random.below(3) as usize]),
    };
    let tracks = TRACKS[..3]
        .iter()
        .map(|id| {
            let start = match random.below(4) {
                0 => Start::Ask,
                1 => Start::Weight(random.weight()),
                2 => Start::OfMax { lift: random.pick(&LIFTS).into(), share: random.share() },
                _ => Start::OfTrack { track: random.pick(&TRACKS).into(), share: random.share() },
            };
            let stages = STAGES[..(random.below(8) as usize).min(2)]
                .iter()
                .map(|id| {
                    let rules = (0..random.below(3))
                        .map(|_| {
                            rule(when(random), (0..random.below(3)).map(|_| then(random)).collect())
                        })
                        .collect();
                    stage(id, if random.below(4) == 0 { "" } else { random.pick(&SETS) }, rules)
                })
                .collect();
            track(id, start, stages)
        })
        .collect();
    let blocks = (0..random.below(6).clamp(1, 2))
        .map(|_| {
            let weeks = (0..random.below(6).clamp(1, 2)).map(|_| {
                week(
                    (0..random.below(6).clamp(1, 2))
                        .map(|_| {
                            (0..random.below(4))
                                .map(|_| {
                                    let lift = (random.below(2) == 0).then(|| random.pick(&LIFTS));
                                    let track =
                                        (random.below(2) == 0).then(|| random.pick(&TRACKS));
                                    let sets =
                                        if random.below(3) == 0 { "" } else { random.pick(&SETS) };
                                    let mut slot = slot("x", lift, track, sets);
                                    if random.below(4) == 0 {
                                        slot.rules = vec![rule(when(random), vec![then(random)])];
                                    }
                                    slot
                                })
                                .collect()
                        })
                        .collect(),
                )
            });
            let mut block = block(weeks.collect());
            if random.below(2) == 0 {
                block.review =
                    vec![MaxChange { lift: random.pick(&LIFTS).into(), add: random.weight() }];
            }
            block
        })
        .collect();
    let at_end = if random.below(2) == 0 { AtEnd::Finish } else { AtEnd::Repeat };
    program(lifts, tracks, blocks, at_end)
}

fn any_event(random: &mut Random, number: usize, proposals: &[ProposalId]) -> Event {
    let place = |random: &mut Random| (random.below(8) as u32).min(2);
    if random.below(3) > 0 {
        let day = DayRef {
            week: week_at(place(random) / 2, place(random) / 2, place(random) / 2),
            day: place(random),
        };
        let mut slots = Vec::new();
        for _ in 0..random.below(4) {
            let mut sets = Vec::new();
            for _ in 0..random.below(5) {
                let role = if random.below(5) == 0 { Role::Warmup } else { Role::Work };
                let planned = (random.below(4) > 0).then(|| PlannedCopy {
                    weight: (random.below(4) > 0).then(|| random.weight()),
                    reps: Reps::Fixed(random.below(8) as u32),
                    rpe: (random.below(2) == 0).then(|| rpe(6.0 + random.below(9) as f64 / 2.0)),
                    optional: random.below(5) == 0,
                });
                let done = (random.below(5) > 0).then(|| Performed {
                    weight: (random.below(5) > 0).then(|| random.weight()),
                    reps: random.below(10) as u32,
                    rpe: (random.below(2) == 0).then(|| rpe(6.0 + random.below(9) as f64 / 2.0)),
                });
                sets.push(fittin_engine::run::SetDone { role, planned, done });
            }
            slots.push((random.below(5) as u32, sets));
        }
        return workout(&format!("w{number}"), day, slots);
    }
    Event::Change(match random.below(6) {
        0 => Change::SetMax { lift: random.pick(&LIFTS).into(), max: random.weight() },
        1 => Change::SetWorking { track: random.pick(&TRACKS).into(), weight: random.weight() },
        2 => Change::SetStage {
            track: random.pick(&TRACKS).into(),
            stage: random.pick(&STAGES).into(),
        },
        3 => Change::GoTo { block: place(random), week: place(random) },
        4 => Change::SkipDay { day: place(random) },
        _ => match proposals.first() {
            Some(proposal) => {
                Change::Decide { proposal: proposal.clone(), accept: random.below(2) == 0 }
            }
            None => Change::SkipDay { day: 0 },
        },
    })
}

#[test]
fn any_program_and_any_events_give_a_state_that_can_be_stored_and_planned_from() {
    let mut random = Random(0x9E37_79B9_7F4A_7C15);
    let (mut moved, mut ignored, mut proposed, mut planned) = (0, 0, 0, 0);
    let mut places = (0, 0, 0, 0);
    for _ in 0..400 {
        let program = any_program(&mut random);
        let mut checkpoint = Checkpoint {
            week: week_at(0, random.below(5) as u32 / 3, random.below(5) as u32 / 3),
            done_days: (0..random.below(3)).map(|_| random.below(4) as u32).collect(),
            ..Checkpoint::default()
        };
        for lift in LIFTS {
            if random.below(3) > 0 {
                checkpoint.maxes.insert(lift.to_string(), random.weight());
            }
        }
        for track in TRACKS {
            if random.below(3) == 0 {
                let stage = (random.below(2) == 0).then(|| random.pick(&STAGES).to_string());
                let at = TrackAt { weight: Some(random.weight()), stage };
                checkpoint.tracks.insert(track.to_string(), at);
            }
        }
        let first = start(&program, &checkpoint);
        let mut state = first.clone();
        let mut events = Vec::new();
        for number in 0..30 {
            let waiting: Vec<ProposalId> =
                state.proposals.iter().map(|waiting| waiting.id.clone()).collect();
            let event = any_event(&mut random, number, &waiting);
            for effect in apply(&program, &mut state, &event) {
                match effect {
                    Effect::Working { .. } => moved += 1,
                    Effect::Ignored(_) => ignored += 1,
                    Effect::Proposed(_) => proposed += 1,
                    _ => {}
                }
            }
            events.push(event);

            // Whatever happened, the state can be written and read, so every weight in it
            // is a weight; and it can be planned from.
            let json = serde_json::to_string(&state).unwrap();
            assert_eq!(serde_json::from_str::<State>(&json).unwrap(), state);
            for (id, track) in &state.tracks {
                let known = program.tracks.iter().find(|track| track.id == *id).unwrap();
                assert!(known.stages.iter().any(|stage| stage.id == track.stage), "{id}");
            }
            if let Some(day) = next_day(&program, &state) {
                assert!(!state.finished && !state.done_days.contains(&day.day));
                let plan = plan_day(&program, &state, day, &Rack::standard_kg()).unwrap();
                planned += plan.slots.iter().map(|slot| slot.sets.len()).sum::<usize>();
            }
        }
        let whole = replay(&program, &checkpoint, &events);
        assert_eq!(whole.state, state);
        // Keeping the old side of every difference leaves no difference that had an old side.
        let found = differences(&program, &first, &state);
        for change in keep(&found) {
            apply(&program, &mut state, &Event::Change(change));
        }
        // The checkpoint was not checked: its week may not be in the program, its done days
        // may not be in its week, or every day of the week is done while the week is not
        // over. Such a place cannot be taken again; from the last one the run moves on.
        let days = program
            .blocks
            .get(first.week.block as usize)
            .and_then(|block| block.weeks.get(first.week.week as usize))
            .map(|week| week.days.len() as u32);
        let impossible = |days: u32| first.done_days.iter().any(|day| *day >= days);
        let complete =
            |days: u32| !first.finished && (0..days).all(|day| first.done_days.contains(&day));
        let moved_away = found.iter().any(|found| matches!(found, Difference::Place { .. }));
        match (moved_away, days) {
            (false, _) => assert_eq!(state.place(), first.place()),
            (true, Some(days)) if complete(days) => {
                assert_ne!(state.place(), first.place());
                places.3 += 1;
            }
            (true, Some(days)) => {
                let done_days = first.done_days.iter().copied().filter(|day| *day < days);
                let place = Place { done_days: done_days.collect(), ..first.place() };
                assert_eq!(state.place(), place);
                if impossible(days) {
                    places.0 += 1;
                } else {
                    places.1 += 1;
                }
            }
            (true, None) => places.2 += 1,
        }
        for left in differences(&program, &first, &state) {
            match left {
                Difference::Max { from, .. } | Difference::Working { from, .. } => {
                    assert_eq!(from, None)
                }
                Difference::Place { from, .. } => {
                    assert_eq!(from, first.place());
                    assert!(days.is_none_or(|days| impossible(days) || complete(days)), "{from:?}");
                }
                Difference::Stage { .. } => panic!("{left:?}"),
                // A question is asked by what was lifted, and cannot be kept or taken back.
                Difference::Asked(_) | Difference::NotAsked(_) => {}
            }
        }
    }
    // The run did reach the parts it is meant to shake.
    assert!(
        moved > 300 && ignored > 500 && proposed > 50 && planned > 5_000,
        "{moved} {ignored} {proposed} {planned}"
    );
    // (with impossible days, possible, in no week of the program, a week that is complete)
    assert!(places.0 > 40 && places.1 > 60 && places.2 > 2 && places.3 > 2, "{places:?}");
}

#[test]
fn the_next_weight_of_a_track_is_that_of_the_next_day_that_uses_it() {
    let tracks = vec![track("t", Start::Weight(kg(101.0)), vec![stage("only", "3x5 w", vec![])])];
    let on = |sets: &str| slot("squat", None, Some("t"), sets);
    let other = || slot("bench", None, None, "3x5 60kg");
    let blocks = vec![
        block(vec![
            week(vec![vec![on("wu 1x5 110%w, 1x1 50%w, 3x3 80%w"), on("1x1 90%w")], vec![other()]]),
            week(vec![vec![other()], vec![on("3x5")]]),
        ]),
        block(vec![week(vec![vec![on("")]])]),
    ];
    let rack = Rack::standard_kg();
    for (at_end, wraps) in [(AtEnd::Finish, None), (AtEnd::Repeat, Some(kg(90.0)))] {
        let program = program(vec![], tracks.clone(), blocks.clone(), at_end);
        let mut state = start(&program, &Checkpoint::default());
        let next = |state: &State| next_weight(&program, state, "t", &rack);
        // The heaviest work set of the whole day, on the bar: 90% of 101 kg.
        assert_eq!(next(&state), Some(kg(90.0)));
        assert_eq!(next_weight(&program, &state, "t", &NoRack), Some(kg(90.9)));
        assert_eq!(next_weight(&program, &state, "nothing", &rack), None);
        // That day is done: the next one leaves the weight to the lifter.
        state.done_days.insert(0);
        assert_eq!(next(&state), None);
        // The last week: the sets of the stage.
        state.done_days.clear();
        state.week = week_at(0, 1, 0);
        assert_eq!(next(&state), Some(kg(100.0)));
        // After it the program begins again, or there is no next time.
        state.done_days.insert(0);
        assert_eq!(next(&state), wraps);
        state.finished = true;
        assert_eq!(next(&state), None);
    }
    // One week that repeats: its days that are done come again.
    let one = vec![block(vec![week(vec![vec![on("")], vec![other()]])])];
    let program = program(vec![], tracks, one, AtEnd::Repeat);
    let mut state = start(&program, &Checkpoint::default());
    state.done_days.insert(0);
    assert_eq!(next_weight(&program, &state, "t", &rack), Some(kg(100.0)));
}

#[test]
fn a_drop_goes_by_the_weight_before_it_as_the_gym_can_make_it() {
    let groups = parse("3x8 w > 8 -25% > 12 -25% > 15 21kg > 20 -50%").unwrap();
    let drops = groups[0].drops.as_slice();
    let kilos = |set: Option<f64>, equipment: Option<&dyn Loads>| -> Vec<Option<f64>> {
        let weights = drop_weights(set.map(kg), drops, equipment);
        weights.into_iter().map(|weight| weight.map(Weight::value)).collect()
    };
    let rack = Rack::standard_kg();
    // 75, and 56.25 of that: between 55 and 57.5 the lighter one. 21 kg is the empty bar, and
    // so is half of it.
    let made = [Some(75.0), Some(55.0), Some(20.0), Some(20.0)];
    assert_eq!(kilos(Some(100.0), Some(&rack)), made);
    assert_eq!(kilos(Some(100.0), None), [Some(75.0), Some(56.25), Some(21.0), Some(10.5)]);
    // Without a weight for the set, only what the program names itself.
    assert_eq!(kilos(None, None), [None, None, Some(21.0), Some(10.5)]);
}
