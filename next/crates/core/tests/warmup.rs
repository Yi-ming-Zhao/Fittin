//! Warm-up sets for a lift with a bar.

use fittin_core::{PlateStock, Rack, Weight, WeightUnit, warm_ups};

fn kg(value: f64) -> Weight {
    Weight::kg(value).unwrap()
}

/// The warm-ups as text: `20 kg x10, 40 kg x5`.
fn steps(rack: &Rack, work: Weight, reps: u32, from_floor: bool) -> String {
    let found = warm_ups(rack, work, reps, from_floor);
    let steps = found.iter().map(|step| format!("{} x{}", step.load.total(), step.reps));
    steps.collect::<Vec<_>>().join(", ")
}

#[test]
fn the_steps_go_from_the_bar_to_the_work_set() {
    let rack = Rack::standard_kg();
    let squat = |work: f64, reps| steps(&rack, kg(work), reps, false);
    assert_eq!(squat(100.0, 5), "20 kg x10, 40 kg x5, 60 kg x3, 80 kg x2");
    // 56, 84 and 112 kg are made as the plates allow.
    assert_eq!(squat(140.0, 4), "20 kg x10, 55 kg x5, 85 kg x3, 112.5 kg x2");
    // A single close to a heavy set.
    assert_eq!(squat(140.0, 3), "20 kg x10, 55 kg x5, 85 kg x3, 112.5 kg x2, 125 kg x1");
    let pounds = Rack::standard_lb();
    let work = Weight::new(225.0, WeightUnit::Lbs).unwrap();
    assert_eq!(steps(&pounds, work, 5, false), "45 lb x10, 90 lb x5, 135 lb x3, 180 lb x2");
}

#[test]
fn a_light_day_has_a_short_warm_up() {
    let rack = Rack::standard_kg();
    let press = |work: f64, reps| steps(&rack, kg(work), reps, false);
    // 24 kg is hardly more than the bar.
    assert_eq!(press(60.0, 5), "20 kg x10, 35 kg x3, 47.5 kg x2");
    // 54 kg is hardly less than the work set.
    assert_eq!(press(60.0, 1), "20 kg x10, 35 kg x3, 47.5 kg x2");
    assert_eq!(press(40.0, 5), "20 kg x10, 32.5 kg x2");
    assert_eq!(press(25.0, 5), "20 kg x10");
    assert_eq!(press(22.5, 5), "");
    assert_eq!(press(20.0, 5), "");
    assert_eq!(press(0.0, 5), "");
}

#[test]
fn a_bar_is_not_lifted_off_the_floor_without_plates() {
    let rack = Rack::standard_kg();
    let deadlift = |work: f64, reps| steps(&rack, kg(work), reps, true);
    assert_eq!(deadlift(100.0, 5), "40 kg x5, 60 kg x3, 80 kg x2");
    // 40 % of 50 kg is the empty bar.
    assert_eq!(deadlift(50.0, 5), "30 kg x3, 40 kg x2");
}

#[test]
fn only_plates_that_are_there_are_used() {
    let plates = [(20.0, 2), (10.0, 1)];
    let plates = plates.map(|(plate, pairs)| PlateStock { plate: kg(plate), pairs });
    let rack = Rack::new(kg(15.0), kg(2.5), plates.to_vec()).unwrap();
    // The collars are always on.
    assert_eq!(steps(&rack, kg(100.0), 5, false), "20 kg x10, 40 kg x5, 60 kg x3, 80 kg x2");
    assert_eq!(steps(&rack, kg(90.0), 5, false), "20 kg x10, 40 kg x5, 60 kg x3, 80 kg x2");
    assert_eq!(steps(&rack, kg(80.0), 5, false), "20 kg x10, 40 kg x5, 60 kg x2");
}

#[test]
fn every_step_says_why() {
    let found = warm_ups(&Rack::standard_kg(), kg(140.0), 5, false);
    let said: Vec<String> = found.iter().map(|step| step.load.to_string()).collect();
    assert_eq!(
        said,
        [
            "the empty bar, 20 kg",
            "40% of the 140 kg work set, to warm up = 56 kg, loaded as 55 kg",
            "60% of the 140 kg work set, to warm up = 84 kg, loaded as 85 kg",
            "80% of the 140 kg work set, to warm up = 112 kg, loaded as 112.5 kg",
        ]
    );
}
