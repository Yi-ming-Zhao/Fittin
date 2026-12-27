//! Every suggested weight comes with its explanation, and the plates make it exactly.

mod common;

use common::*;
use fittin_api::Core;
use fittin_api::wire::{Load, PlannedDay, Request, Target, Weight, WeightUnit, Why};

/// The weight, the exact one and the plates of one side, of a planned set.
fn loaded(target: &Target) -> (Weight, Weight, Why, Vec<(f64, u32)>) {
    let Target::Load(load) = target else { panic!("{target:?}") };
    let per_side = load.plates.as_ref().map_or_else(Vec::new, |plates| {
        plates.per_side.iter().map(|count| (count.plate.value, count.count)).collect()
    });
    (load.weight, load.exact, load.why.clone(), per_side)
}

fn set(day: &PlannedDay, slot: usize, set: usize) -> (Weight, Weight, Why, Vec<(f64, u32)>) {
    loaded(&of_the_program(&day.slots[slot])[set].target)
}

#[test]
fn a_share_of_a_training_max_is_explained_and_loaded() {
    let mut core = core();
    start_with(&mut core, "r", JACKED, &[("squat", 142.5), ("deadlift", 200.0)]);
    let first = day(&mut core, 0);
    let of = |share: f64, max: f64| Why::PercentOfTrainingMax { share, max: kg(max) };
    // 42% of 142.5 kg is 59.85 kg: 60 kg is 20 kg of plates a side on the 20 kg bar.
    assert_eq!(set(&first, 0, 0), (kg(60.0), kg(59.85), of(0.42, 142.5), vec![(20.0, 1)]));
    // 56% is 79.8 kg: 80 kg.
    assert_eq!(
        set(&first, 0, 1),
        (kg(80.0), kg(79.8), of(0.56, 142.5), vec![(20.0, 1), (10.0, 1)])
    );
    // 70% is 99.75 kg: 100 kg, the three work sets alike.
    for index in 2..5 {
        assert_eq!(
            set(&first, 0, index),
            (kg(100.0), kg(99.75), of(0.7, 142.5), vec![(25.0, 1), (15.0, 1)])
        );
    }
    // The block pull rests on 90% of the deadlift: a max of 180 kg. 55% of it is 99 kg.
    assert_eq!(
        set(&first, 1, 2),
        (kg(100.0), kg(99.0), of(0.55, 180.0), vec![(25.0, 1), (15.0, 1)])
    );
    // A lift without a max entered has none to rest on.
    assert_eq!(
        first.slots[3].sets[0].target,
        Target::Missing { what: fittin_api::wire::Missing::Max }
    );
}

#[test]
fn a_share_of_a_one_rep_max_and_an_rpe_are_explained_and_loaded() {
    let mut core = core();
    let maxes = [("squat", 160.0), ("bench", 120.0), ("day1-chest_supported_row", 80.0)];
    start_with(&mut core, "r", TSA, &maxes);
    let first = day(&mut core, 0);
    let of = |share: f64, max: f64| Why::PercentOfOneRepMax { share, max: kg(max) };
    // 80% of 160 kg is 128 kg: 127.5 kg. 69% is 110.4 kg: 110 kg.
    assert_eq!(
        set(&first, 0, 0),
        (kg(127.5), kg(128.0), of(0.8, 160.0), vec![(25.0, 2), (2.5, 1), (1.25, 1)])
    );
    assert_eq!(
        set(&first, 0, 1),
        (kg(110.0), kg(110.4), of(0.69, 160.0), vec![(25.0, 1), (20.0, 1)])
    );
    // Six reps at RPE 7 is 76.2% of a one-rep max by the chart: 91.44 kg of 120 kg, 92.5 kg.
    let rpe =
        |reps: u32, rpe: f64, share: f64, max: f64| Why::Rpe { reps, rpe, share, max: kg(max) };
    assert_eq!(
        set(&first, 2, 0),
        (kg(92.5), kg(91.44), rpe(6, 7.0, 0.762, 120.0), vec![(20.0, 1), (15.0, 1), (1.25, 1)])
    );
    // A supported row is a machine: the nearest step of 2.5 kg, 52.24 kg as 52.5 kg.
    assert_eq!(set(&first, 3, 0), (kg(52.5), kg(52.24), rpe(10, 7.0, 0.653, 80.0), vec![]));
    let Target::Load(row) = &of_the_program(&first.slots[3])[0].target else { panic!() };
    assert_eq!(row.plates, None);
}

#[test]
fn a_working_weight_and_its_step_are_explained_and_loaded() {
    let mut core = core();
    start_with(&mut core, "r", GZCLP, &[("squat", 140.0)]);
    let first = day(&mut core, 0);
    let of = |share: f64, working: f64| Why::PercentOfWorking { share, working: kg(working) };
    // The squat starts at 85% of 140 kg: 119 kg. Warm-ups are shares of it.
    assert_eq!(set(&first, 0, 0), (kg(72.5), kg(71.4), of(0.6, 119.0), vec![(25.0, 1), (1.25, 1)]));
    assert_eq!(
        set(&first, 0, 1),
        (kg(82.5), kg(83.3), of(0.7, 119.0), vec![(20.0, 1), (10.0, 1), (1.25, 1)])
    );
    assert_eq!(
        set(&first, 0, 2),
        (kg(100.0), kg(101.15), of(0.85, 119.0), vec![(25.0, 1), (15.0, 1)])
    );
    for index in 3..6 {
        assert_eq!(set(&first, 0, index), (kg(120.0), kg(119.0), of(1.0, 119.0), vec![(25.0, 2)]));
    }
    // A whole week done as planned: next week the squat is 5 kg more, said as a step.
    for day in 0..4 {
        train(&mut core, &format!("w{day}"), day);
    }
    assert_eq!(run(&mut core).week, 1);
    let next = day(&mut core, 0);
    let step = Why::Step { last: kg(119.0), by: kg(5.0), heavier: true };
    for index in 3..6 {
        assert_eq!(
            set(&next, 0, index),
            (kg(125.0), kg(124.0), step.clone(), vec![(25.0, 2), (2.5, 1)])
        );
    }
    assert_eq!(set(&next, 0, 0), (kg(75.0), kg(74.4), of(0.6, 124.0), vec![(25.0, 1), (2.5, 1)]));
}

/// What the explanation says the exact weight is.
fn explained(why: &Why, unit: WeightUnit) -> Option<Weight> {
    let bar = match unit {
        WeightUnit::Kg => kg(20.0),
        WeightUnit::Lbs => lbs(45.0),
    };
    let times = |share: f64, of: &Weight| Weight { value: share * of.value, unit: of.unit };
    Some(match why {
        Why::Fixed => return None,
        Why::PercentOfOneRepMax { share, max }
        | Why::PercentOfTrainingMax { share, max }
        | Why::Rpe { share, max, .. } => times(*share, max),
        Why::PercentOfTopSet { share, top_set } => times(*share, top_set),
        Why::PercentOfWorking { share, working } => times(*share, working),
        Why::EmptyBar => bar,
        Why::WarmUp { share, work } => times(*share, work),
        Why::Step { last, by, heavier } => {
            assert_eq!(last.unit, by.unit);
            let sign = if *heavier { 1.0 } else { -1.0 };
            Weight { value: last.value + sign * by.value, unit: last.unit }
        }
    })
}

/// The plates of a load make its weight, and its exact weight is what its explanation
/// says. Gives how many loads had plates.
fn check(load: &Load, at: &str) -> usize {
    if let Some(exact) = explained(&load.why, load.exact.unit) {
        assert_eq!(exact.unit, load.exact.unit, "{at}");
        assert!((exact.value - load.exact.value).abs() < 0.000_51, "{at}: {load:?}");
    }
    let Some(plates) = &load.plates else { return 0 };
    let sides = if plates.both_sides { 2.0 } else { 1.0 };
    let per_side: f64 =
        plates.per_side.iter().map(|count| count.plate.value * f64::from(count.count)).sum();
    let total = plates.bar.value + sides * (plates.collar_each.value + per_side);
    assert_eq!(load.weight.unit, plates.bar.unit, "{at}");
    assert!(
        plates.per_side.iter().all(|count| count.plate.unit == plates.bar.unit && count.count > 0),
        "{at}"
    );
    // Heaviest first.
    assert!(plates.per_side.windows(2).all(|two| two[0].plate.value > two[1].plate.value), "{at}");
    assert!((total - load.weight.value).abs() < 1e-9, "{at}: {load:?}");
    // The rack makes every 2.5 kg or 5 lb: never more than half of it away.
    let half = match load.weight.unit {
        WeightUnit::Kg => 1.25,
        WeightUnit::Lbs => 2.5,
    };
    let exact = match (load.exact.unit, load.weight.unit) {
        (WeightUnit::Kg, WeightUnit::Lbs) => load.exact.value / 0.453_592_37,
        _ => load.exact.value,
    };
    if exact >= plates.bar.value {
        assert!((exact - load.weight.value).abs() <= half + 1e-6, "{at}: {load:?}");
    }
    1
}

/// Every planned set of every day of the first `weeks` weeks of `program`: how many had
/// a weight, and how many plates. Each week is done by finishing its days with nothing
/// lifted, so nothing moves.
fn every_week(program: &str, unit: fittin_api::WeightUnit, weeks: u32) -> (usize, usize) {
    let mut core: Core = core();
    core.answer(Request::SetUnit { unit });
    start_run(&mut core, "r", program, Some(100.0));
    let (mut loads, mut with_plates) = (0, 0);
    let mut number = 0;
    for week in 0..weeks {
        let now = run(&mut core);
        assert_eq!((now.round, now.finished), (0, false), "{program} week {week}");
        for card in &now.days {
            let planned = day(&mut core, card.day);
            let sets =
                planned.slots.iter().flat_map(|slot| slot.sets.iter().map(move |set| (slot, set)));
            for (slot, set) in sets {
                if let Target::Load(load) = &set.target {
                    let at = format!("{program} week {week} day {} {}", card.day, slot.exercise.id);
                    let plates = check(load, &at);
                    // Those of the program: a warm-up that is added is checked, not counted.
                    if !matches!(load.why, Why::EmptyBar | Why::WarmUp { .. }) {
                        loads += 1;
                        with_plates += plates;
                    }
                }
            }
        }
        if week + 1 < weeks {
            for card in &now.days {
                skip(&mut core, &format!("w{number}"), card.day);
                number += 1;
            }
        }
    }
    (loads, with_plates)
}

#[test]
fn the_plates_make_every_planned_weight_of_a_first_week_exactly_in_kg_and_lb() {
    for unit in [fittin_api::WeightUnit::Kg, fittin_api::WeightUnit::Lbs] {
        let counts: Vec<_> = ALL.iter().map(|program| every_week(program, unit, 1)).collect();
        // In the order of `ALL`; the five-day split leaves every weight to the lifter.
        let loads: Vec<usize> = counts.iter().map(|(loads, _)| *loads).collect();
        assert_eq!(loads, [58, 30, 92, 64, 0], "{unit:?}");
        assert!(counts[..4].iter().all(|(_, plates)| *plates >= 20), "{counts:?}");
    }
}

/// Every week of a program to its end, in kilograms.
fn whole(program: &str) {
    let weeks = programs(&mut core()).iter().find(|card| card.id == program).unwrap().weeks;
    let (loads, with_plates) = every_week(program, fittin_api::WeightUnit::Kg, weeks);
    assert!(loads > 300 && with_plates > 150, "{program}: {loads} {with_plates}");
}

#[test]
fn every_weight_of_gzclp_is_explained_and_made_exactly() {
    whole(GZCLP);
}

#[test]
fn every_weight_of_powerbuilding_is_explained_and_made_exactly() {
    whole(POWERBUILDING);
}

#[test]
fn every_weight_of_jacked_and_tan_is_explained_and_made_exactly() {
    whole(JACKED);
}

#[test]
fn every_weight_of_tsa_is_explained_and_made_exactly() {
    whole(TSA);
}
