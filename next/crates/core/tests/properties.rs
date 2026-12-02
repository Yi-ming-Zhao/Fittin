//! Property checks as exhaustive sweeps over realistic ranges (deterministic, no extra crates).

use fittin_core::{
    OneRepMaxFormula, WeightUnit, convert_weight, estimate_one_rep_max, plate_breakdown,
    round_to_increment,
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
