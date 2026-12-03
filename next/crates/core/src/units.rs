//! Units of load. Ported from `lib/src/domain/weight_tools.dart` and `LoadUnits` in
//! `lib/src/domain/models/training_plan.dart`.

use serde::{Deserialize, Serialize};

/// Exact definition of the international avoirdupois pound.
pub const KILOGRAMS_PER_POUND: f64 = 0.45359237;

/// A unit a weight can be measured in.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, Serialize, Deserialize)]
pub enum WeightUnit {
    #[serde(rename = "kg")]
    Kg,
    #[serde(rename = "lbs")]
    Lbs,
}

/// How an exercise's load is expressed. Only `Kg` and `Lbs` are physical weights.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, Default, Serialize, Deserialize)]
pub enum LoadUnit {
    #[default]
    #[serde(rename = "kg")]
    Kg,
    #[serde(rename = "lbs")]
    Lbs,
    #[serde(rename = "bodyweight")]
    Bodyweight,
    /// Pin position on a cable stack; not convertible to kg.
    #[serde(rename = "cable_stack")]
    CableStack,
    /// Fraction of the lift's one-rep max.
    #[serde(rename = "percent_1rm")]
    Percent1rm,
}

impl LoadUnit {
    /// The wire string used by 1.x documents.
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::Kg => "kg",
            Self::Lbs => "lbs",
            Self::Bodyweight => "bodyweight",
            Self::CableStack => "cable_stack",
            Self::Percent1rm => "percent_1rm",
        }
    }

    pub const fn weight_unit(self) -> Option<WeightUnit> {
        match self {
            Self::Kg => Some(WeightUnit::Kg),
            Self::Lbs => Some(WeightUnit::Lbs),
            _ => None,
        }
    }

    /// The unit a session shows for this exercise. Physical loads are always shown in kg in
    /// 1.x sessions; the other units are shown as themselves (`_buildExerciseSession`).
    pub const fn session_display_unit(self) -> LoadUnit {
        match self {
            Self::Bodyweight | Self::CableStack | Self::Percent1rm => self,
            Self::Kg | Self::Lbs => Self::Kg,
        }
    }
}

/// Converts between kg and lbs. Same unit returns the value unchanged.
pub fn convert_weight(value: f64, from: WeightUnit, to: WeightUnit) -> f64 {
    match (from, to) {
        (WeightUnit::Lbs, WeightUnit::Kg) => value * KILOGRAMS_PER_POUND,
        (WeightUnit::Kg, WeightUnit::Lbs) => value / KILOGRAMS_PER_POUND,
        _ => value,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn converts_both_ways() {
        assert_eq!(convert_weight(100.0, WeightUnit::Lbs, WeightUnit::Kg), 45.359237);
        let kg = 102.5;
        let back = convert_weight(
            convert_weight(kg, WeightUnit::Kg, WeightUnit::Lbs),
            WeightUnit::Lbs,
            WeightUnit::Kg,
        );
        assert!((back - kg).abs() < 1e-12);
        assert_eq!(convert_weight(80.0, WeightUnit::Kg, WeightUnit::Kg), 80.0);
    }

    #[test]
    fn only_kg_and_lbs_are_weights() {
        assert_eq!(LoadUnit::Kg.weight_unit(), Some(WeightUnit::Kg));
        assert_eq!(LoadUnit::Lbs.weight_unit(), Some(WeightUnit::Lbs));
        for unit in [LoadUnit::Bodyweight, LoadUnit::CableStack, LoadUnit::Percent1rm] {
            assert_eq!(unit.weight_unit(), None, "{unit:?}");
        }
    }

    #[test]
    fn load_unit_wire_names_match_1x() {
        for (unit, wire) in [
            (LoadUnit::Kg, "\"kg\""),
            (LoadUnit::Lbs, "\"lbs\""),
            (LoadUnit::Bodyweight, "\"bodyweight\""),
            (LoadUnit::CableStack, "\"cable_stack\""),
            (LoadUnit::Percent1rm, "\"percent_1rm\""),
        ] {
            assert_eq!(serde_json::to_string(&unit).unwrap(), wire);
            assert_eq!(format!("\"{}\"", unit.as_str()), wire);
        }
    }
}
