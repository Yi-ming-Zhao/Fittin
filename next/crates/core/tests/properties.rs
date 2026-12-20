//! Property checks as exhaustive sweeps over realistic ranges (deterministic, no extra crates).

use fittin_core::{
    Equipment, Listed, Loads, Mass, OneRepMaxFormula, Pick, PlateStock, Rack, Sides, Steps, Weight,
    WeightUnit, convert_weight, estimate_one_rep_max, plate_breakdown, round_to_increment,
};

fn sweep(from: f64, to: f64, step: f64) -> impl Iterator<Item = f64> {
    let n = ((to - from) / step).round() as i64;
    (0..=n).map(move |i| from + step * i as f64)
}

#[test]
fn every_kg_load_on_a_standard_bar_is_loadable_exactly() {
    for total in sweep(20.0, 400.0, 2.5) {
        let b = plate_breakdown(total, WeightUnit::Kg, 20.0, 0.0);
        assert!(b.exact, "{total} kg");
        assert!((b.mounted_weight() - total).abs() < 1e-9, "{total} kg");
        assert!(b.plates_per_side.windows(2).all(|w| w[0].weight > w[1].weight), "{total}");
        assert!(b.plates_per_side.iter().all(|p| p.count > 0));
    }
}

#[test]
fn every_lb_load_on_a_standard_bar_is_loadable_exactly() {
    for total in sweep(45.0, 900.0, 5.0) {
        let b = plate_breakdown(total, WeightUnit::Lbs, 45.0, 0.0);
        assert!(b.exact, "{total} lb");
        assert!((b.mounted_weight() - total).abs() < 1e-9, "{total} lb");
    }
}

#[test]
fn inexact_loads_report_what_is_left_over() {
    for total in sweep(20.1, 300.1, 2.5) {
        let b = plate_breakdown(total, WeightUnit::Kg, 20.0, 0.0);
        assert!(!b.exact, "{total} kg");
        let leftover = total - b.mounted_weight();
        assert!((leftover - b.unresolved_weight).abs() < 1e-9, "{total} kg");
    }
}

#[test]
fn rounding_is_nearest_and_idempotent() {
    for increment in [0.5, 1.0, 1.25, 2.5, 5.0] {
        for value in sweep(0.0, 300.0, 0.37) {
            let r = round_to_increment(value, increment);
            assert!((r - value).abs() <= increment / 2.0 + 1e-9, "{value} by {increment}");
            assert!((round_to_increment(r, increment) - r).abs() < 1e-9, "{value} by {increment}");
        }
    }
}

#[test]
fn unit_conversion_round_trips() {
    for kg in sweep(0.0, 500.0, 0.25) {
        let back = convert_weight(
            convert_weight(kg, WeightUnit::Kg, WeightUnit::Lbs),
            WeightUnit::Lbs,
            WeightUnit::Kg,
        );
        assert!((back - kg).abs() < 1e-9, "{kg}");
    }
}

#[test]
fn e1rm_is_at_least_the_load_rises_with_reps_and_scales_with_load() {
    for formula in OneRepMaxFormula::ALL {
        for weight in sweep(20.0, 300.0, 7.5) {
            let mut previous = 0.0;
            for reps in 1..=20 {
                let e = estimate_one_rep_max(formula, weight, reps).unwrap();
                assert!(e >= weight - 1e-9, "{formula:?} {weight}x{reps}");
                assert!(e > previous, "{formula:?} {weight}x{reps}");
                let doubled = estimate_one_rep_max(formula, weight * 2.0, reps).unwrap();
                assert!((doubled - 2.0 * e).abs() < 1e-6, "{formula:?} {weight}x{reps}");
                previous = e;
            }
        }
    }
}

/// A small generator with a fixed seed, so failures repeat.
struct Random(u64);

impl Random {
    fn below(&mut self, limit: u64) -> u64 {
        self.0 =
            self.0.wrapping_mul(6_364_136_223_846_793_005).wrapping_add(1_442_695_040_888_963_407);
        (self.0 >> 33) % limit
    }

    fn weight(&mut self, kg_steps: &[f64], lb_steps: &[f64]) -> Weight {
        if self.below(3) == 0 {
            Weight::lbs(lb_steps[self.below(lb_steps.len() as u64) as usize]).unwrap()
        } else {
            Weight::kg(kg_steps[self.below(kg_steps.len() as u64) as usize]).unwrap()
        }
    }
}

/// A bar, a belt, a row of dumbbells or a machine, made up at random.
fn any_equipment(random: &mut Random) -> Equipment {
    let plate_kg = [25.0, 20.0, 15.0, 10.0, 5.0, 2.5, 1.25, 0.5];
    let plate_lb = [45.0, 35.0, 25.0, 10.0, 5.0, 2.5];
    match random.below(3) {
        0 => {
            let mut plates: Vec<PlateStock> = Vec::new();
            for _ in 0..random.below(6) {
                let plate = random.weight(&plate_kg, &plate_lb);
                if plates.iter().all(|stock| stock.plate.mass() != plate.mass()) {
                    plates.push(PlateStock { plate, pairs: 1 + random.below(3) as u32 });
                }
            }
            let bar = random.weight(&[20.0, 15.0, 0.0], &[45.0, 0.0]);
            let collar = random.weight(&[0.0, 2.5], &[0.0, 0.5]);
            let sides = if random.below(2) == 0 { Sides::Both } else { Sides::One };
            Equipment::Plates(Rack::with_sides(sides, bar, collar, plates).unwrap())
        }
        1 => {
            let mut weights: Vec<Weight> = Vec::new();
            for _ in 0..1 + random.below(15) {
                let weight = random.weight(
                    &[1.0, 2.0, 2.5, 4.0, 5.0, 7.5, 10.0, 12.5, 20.0, 32.0],
                    &[5.0, 10.0, 15.0, 25.0, 35.0, 50.0],
                );
                if weights.iter().all(|known| known.mass() != weight.mass()) {
                    weights.push(weight);
                }
            }
            Equipment::Listed(Listed::new(weights).unwrap())
        }
        _ => {
            let step = random.weight(&[1.0, 2.5, 3.0, 4.5, 5.0], &[2.5, 5.0, 7.0, 10.0]);
            Equipment::Steps(Steps::new(step).unwrap())
        }
    }
}

/// Every weight the equipment can make, lightest first, found the slow way.
fn every_weight(equipment: &Equipment) -> Vec<Mass> {
    let mut weights = match equipment {
        Equipment::Plates(rack) => {
            let (places, collars) = match rack.sides() {
                Sides::Both => (2, 2),
                Sides::One => (1, 1),
            };
            let mut loads = vec![rack.bar().mass() + rack.collar_each().mass() * collars];
            for stock in rack.plates() {
                let before = loads.clone();
                // Each place takes its share of the plates owned.
                for used in 1..=i64::from(stock.pairs) * 2 / places {
                    let added = stock.plate.mass() * (places * used);
                    loads.extend(before.iter().map(|&total| total + added));
                }
            }
            loads
        }
        Equipment::Listed(listed) => listed.weights().iter().map(|weight| weight.mass()).collect(),
        Equipment::Steps(steps) => {
            let heaviest = Weight::new(10_000.0, steps.step().unit()).unwrap().mass();
            let multiples = (0..).map(|count| steps.step().mass() * count);
            multiples.take_while(|&total| total <= heaviest).collect()
        }
    };
    weights.sort();
    weights.dedup();
    weights
}

#[test]
fn every_equipment_picks_a_weight_it_can_make_and_none_is_closer() {
    let mut random = Random(20261220);
    let (mut checked, mut ends) = (0, 0);
    for _ in 0..300 {
        let equipment = any_equipment(&mut random);
        let weights = every_weight(&equipment);
        let can_make = |mass: Mass| weights.binary_search(&mass).is_ok();
        let heaviest = weights.last().unwrap().nanograms();
        for _ in 0..60 {
            // Anything from a little below nothing to a little above the heaviest weight;
            // a third of the time a weight that can be made, to hit the ties and the ends.
            let wanted = if random.below(3) == 0 {
                weights[random.below(weights.len() as u64) as usize]
            } else {
                let span = heaviest.min(400_000_000_000_000) + 10_000_000_000_000;
                let milli = random.below((span / 1_000_000_000) as u64) as i64;
                Mass::from_nanograms(milli * 1_000_000_000 - 5_000_000_000_000)
            };
            let off = |mass: Mass| (mass - wanted).nanograms().abs();

            let nearest = equipment.nearest(wanted);
            assert!(can_make(nearest.total), "{equipment:?} {wanted:?}");
            for &other in &weights {
                // Nothing closer, and of two as close the lighter one.
                assert!((off(nearest.total), nearest.total) <= (off(other), other), "{other:?}");
            }

            match equipment.load(wanted, Pick::Heavier) {
                Some(heavier) => {
                    assert!(can_make(heavier.total) && heavier.total > wanted);
                    assert!(!weights.iter().any(|&w| w > wanted && w < heavier.total));
                }
                None => {
                    assert!(weights.iter().all(|&w| w <= wanted));
                    ends += 1;
                }
            }
            match equipment.load(wanted, Pick::Lighter) {
                Some(lighter) => {
                    assert!(can_make(lighter.total) && lighter.total < wanted);
                    assert!(!weights.iter().any(|&w| w < wanted && w > lighter.total));
                }
                None => {
                    assert!(weights.iter().all(|&w| w >= wanted));
                    ends += 1;
                }
            }
            checked += 1;
        }
    }
    assert_eq!(checked, 18_000);
    // Both ends were reached: nothing heavier, or nothing lighter.
    assert!(ends > 1_000, "{ends}");
}
