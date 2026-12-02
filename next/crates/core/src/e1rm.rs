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
    if !weight.is_finite() || weight <= 0.0 || reps <= 0 {
        return None;
    }
    let r = reps as f64;
    let value = match formula {
        OneRepMaxFormula::Epley => weight * (1.0 + r / 30.0),
        OneRepMaxFormula::Brzycki if reps >= 37 => return None,
        OneRepMaxFormula::Brzycki => weight * 36.0 / (37.0 - r),
        OneRepMaxFormula::Landers => weight / (1.013 - 0.0267123 * r),
        OneRepMaxFormula::Lombardi => weight * r.powf(0.1),
        OneRepMaxFormula::Mayhew => weight / (0.522 + 0.419 * (-0.055 * r).exp()),
        OneRepMaxFormula::Oconner => weight * (1.0 + 0.025 * r),
        OneRepMaxFormula::Wathan => weight / (0.488 + 0.538 * (-0.075 * r).exp()),
    };
    (value.is_finite() && value > 0.0).then_some(value)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn known_values() {
        let e = |f, w, r| estimate_one_rep_max(f, w, r).unwrap();
        assert_eq!(e(OneRepMaxFormula::Epley, 100.0, 5), 100.0 * (1.0 + 5.0 / 30.0));
        assert_eq!(e(OneRepMaxFormula::Brzycki, 100.0, 1), 100.0);
        assert!((e(OneRepMaxFormula::Oconner, 100.0, 4) - 110.0).abs() < 1e-9);
        assert!((e(OneRepMaxFormula::Lombardi, 100.0, 1) - 100.0).abs() < 1e-12);
    }

    #[test]
    fn rejects_bad_input() {
        for f in OneRepMaxFormula::ALL {
            assert_eq!(estimate_one_rep_max(f, 0.0, 5), None);
            assert_eq!(estimate_one_rep_max(f, -5.0, 5), None);
            assert_eq!(estimate_one_rep_max(f, f64::NAN, 5), None);
            assert_eq!(estimate_one_rep_max(f, 100.0, 0), None);
        }
        assert_eq!(estimate_one_rep_max(OneRepMaxFormula::Brzycki, 100.0, 37), None);
        // Landers turns negative past ~37 reps.
        assert_eq!(estimate_one_rep_max(OneRepMaxFormula::Landers, 100.0, 40), None);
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
