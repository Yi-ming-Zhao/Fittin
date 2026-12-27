//! Estimated one-rep max. Ported from `lib/src/domain/one_rep_max.dart`.

use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, Default, Serialize, Deserialize)]
#[serde(rename_all = "lowercase")]
pub enum OneRepMaxFormula {
    #[default]
    Epley,
    Brzycki,
    Landers,
    Lombardi,
    Mayhew,
    Oconner,
    Wathan,
}

impl OneRepMaxFormula {
    pub const ALL: [Self; 7] = [
        Self::Epley,
        Self::Brzycki,
        Self::Landers,
        Self::Lombardi,
        Self::Mayhew,
        Self::Oconner,
        Self::Wathan,
    ];

    /// Parses a stored key; unknown or missing keys fall back to Epley, as in 1.x.
    pub fn from_key(key: Option<&str>) -> Self {
        Self::ALL.into_iter().find(|f| Some(f.key()) == key).unwrap_or_default()
    }

    pub const fn key(self) -> &'static str {
        match self {
            Self::Epley => "epley",
            Self::Brzycki => "brzycki",
            Self::Landers => "landers",
            Self::Lombardi => "lombardi",
            Self::Mayhew => "mayhew",
            Self::Oconner => "oconner",
            Self::Wathan => "wathan",
        }
    }
}

/// Estimated 1RM for `reps` at `weight`, or `None` when the input or result is not a
/// positive finite number (for example Brzycki at 37 reps or more).
pub fn estimate_one_rep_max(formula: OneRepMaxFormula, weight: f64, reps: i64) -> Option<f64> {
    // A zero, NaN or infinite weight fails the final check, and so does a formula used past
    // its range (Brzycki at 37 reps divides by zero). A negative weight must stop here:
    // past the range the denominator is negative too, and the signs would cancel.
    if reps <= 0 || weight.is_sign_negative() {
        return None;
    }
    let r = reps as f64;
    let value = match formula {
        OneRepMaxFormula::Epley => weight * (1.0 + r / 30.0),
        OneRepMaxFormula::Brzycki => weight * 36.0 / (37.0 - r),
        OneRepMaxFormula::Landers => weight / (1.013 - 0.0267123 * r),
        OneRepMaxFormula::Lombardi => weight * r.powf(0.1),
        OneRepMaxFormula::Mayhew => weight / (0.522 + 0.419 * (-0.055 * r).exp()),
        OneRepMaxFormula::Oconner => weight * (1.0 + 0.025 * r),
        OneRepMaxFormula::Wathan => weight / (0.488 + 0.538 * (-0.075 * r).exp()),
    };
    (value.is_finite() && value > 0.0).then_some(value)
}

/// The weight for `reps` reps with this one-rep max: [`estimate_one_rep_max`] the other way
/// round. A single is the max itself.
pub fn weight_for_reps(formula: OneRepMaxFormula, one_rep_max: f64, reps: u32) -> Option<f64> {
    let of_one = match reps {
        1 => 1.0,
        _ => estimate_one_rep_max(formula, 1.0, i64::from(reps))?,
    };
    let weight = one_rep_max / of_one;
    (weight.is_finite() && weight > 0.0).then_some(weight)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn known_values() {
        // 100 kg for 8 reps, computed separately (Python) from each published formula.
        let expected = [
            (OneRepMaxFormula::Epley, 126.666_666_666_666_67),
            (OneRepMaxFormula::Brzycki, 124.137_931_034_482_76),
            (OneRepMaxFormula::Landers, 125.109_220_349_365),
            (OneRepMaxFormula::Lombardi, 123.114_441_334_491_63),
            (OneRepMaxFormula::Mayhew, 126.286_343_151_379_73),
            (OneRepMaxFormula::Oconner, 120.0),
            (OneRepMaxFormula::Wathan, 127.671_419_080_453_75),
        ];
        for (formula, value) in expected {
            let e = estimate_one_rep_max(formula, 100.0, 8).unwrap();
            assert!((e - value).abs() < 1e-9, "{formula:?}: {e}");
        }
        assert_eq!(estimate_one_rep_max(OneRepMaxFormula::Brzycki, 100.0, 1), Some(100.0));
    }

    #[test]
    fn rejects_bad_input() {
        for f in OneRepMaxFormula::ALL {
            assert_eq!(estimate_one_rep_max(f, 0.0, 5), None);
            assert_eq!(estimate_one_rep_max(f, -5.0, 5), None);
            assert_eq!(estimate_one_rep_max(f, f64::NAN, 5), None);
            assert_eq!(estimate_one_rep_max(f, 100.0, 0), None);
        }
        for weight in [f64::INFINITY, f64::NEG_INFINITY, -0.0] {
            assert_eq!(estimate_one_rep_max(OneRepMaxFormula::Epley, weight, 5), None);
        }
        assert_eq!(estimate_one_rep_max(OneRepMaxFormula::Epley, 100.0, -1), None);
        // Past their range Brzycki divides by zero and Landers turns negative...
        assert_eq!(estimate_one_rep_max(OneRepMaxFormula::Brzycki, 100.0, 36), Some(3600.0));
        assert_eq!(estimate_one_rep_max(OneRepMaxFormula::Brzycki, 100.0, 37), None);
        assert_eq!(estimate_one_rep_max(OneRepMaxFormula::Brzycki, 100.0, 38), None);
        assert_eq!(estimate_one_rep_max(OneRepMaxFormula::Landers, 100.0, 40), None);
        // ...where a negative weight would make a positive result.
        assert_eq!(estimate_one_rep_max(OneRepMaxFormula::Brzycki, -100.0, 38), None);
        assert_eq!(estimate_one_rep_max(OneRepMaxFormula::Landers, -100.0, 40), None);
    }

    #[test]
    fn the_weight_for_some_reps_gives_the_max_back() {
        for formula in OneRepMaxFormula::ALL {
            for reps in 2..=15 {
                let weight = weight_for_reps(formula, 140.0, reps).unwrap();
                let max = estimate_one_rep_max(formula, weight, i64::from(reps)).unwrap();
                assert!(weight < 140.0 && (max - 140.0).abs() < 1e-9, "{formula:?} x{reps}");
            }
            assert_eq!(weight_for_reps(formula, 140.0, 1), Some(140.0));
            for max in [0.0, -100.0, f64::NAN, f64::INFINITY] {
                assert_eq!(weight_for_reps(formula, max, 5), None, "{max}");
            }
            assert_eq!(weight_for_reps(formula, 140.0, 0), None);
        }
        // 116.67 kg for one rep is 100 kg for five.
        let five = weight_for_reps(OneRepMaxFormula::Epley, 350.0 / 3.0, 5).unwrap();
        assert!((five - 100.0).abs() < 1e-9, "{five}");
        assert_eq!(weight_for_reps(OneRepMaxFormula::Brzycki, 140.0, 37), None);
    }

    #[test]
    fn keys_round_trip_and_default_to_epley() {
        for f in OneRepMaxFormula::ALL {
            assert_eq!(OneRepMaxFormula::from_key(Some(f.key())), f);
        }
        assert_eq!(OneRepMaxFormula::from_key(Some("nope")), OneRepMaxFormula::Epley);
        assert_eq!(OneRepMaxFormula::from_key(None), OneRepMaxFormula::Epley);
    }
}
