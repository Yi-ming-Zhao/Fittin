//! A weight that remembers the unit it was entered in.
//!
//! 1.x kept every load as kilograms in an `f64`, so a 225 lb start weight could become
//! 225 kg (audit B2) and pound loads drifted when converted back and forth (B14). Here a
//! weight is a whole number of thousandths of its own unit and is never converted in
//! storage. Comparing and adding go through [`Mass`], which is exact for both units.

use std::fmt;

use serde::{Deserialize, Serialize};

use crate::units::WeightUnit;

/// Nanograms in one thousandth of a kilogram.
const NG_PER_MILLI_KG: i64 = 1_000_000_000;
/// Nanograms in one thousandth of a pound (1 lb is exactly 0.45359237 kg).
const NG_PER_MILLI_LB: i64 = 453_592_370;
/// Heavier than anything that is lifted, small enough that sums cannot overflow.
const MAX_MILLI: i64 = 10_000_000;

const fn ng_per_milli(unit: WeightUnit) -> i64 {
    match unit {
        WeightUnit::Kg => NG_PER_MILLI_KG,
        WeightUnit::Lbs => NG_PER_MILLI_LB,
    }
}

/// An exact amount of mass, in nanograms. Use it to compare and add weights of any unit.
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Hash, Default)]
pub struct Mass(i64);

impl Mass {
    pub const ZERO: Self = Self(0);

    pub const fn from_nanograms(nanograms: i64) -> Self {
        Self(nanograms)
    }

    pub const fn nanograms(self) -> i64 {
        self.0
    }

    /// For calculations and charts. Not for storage: use [`Mass::to_weight`].
    pub fn in_unit(self, unit: WeightUnit) -> f64 {
        self.0 as f64 / (ng_per_milli(unit) * 1000) as f64
    }

    /// The nearest thousandth of `unit`, halves away from zero. Negative masses become zero,
    /// and nothing is heavier than the heaviest [`Weight`], so the result can always be
    /// stored and read back.
    pub fn to_weight(self, unit: WeightUnit) -> Weight {
        let per = ng_per_milli(unit);
        Weight { milli: (self.0.max(0).saturating_add(per / 2) / per).min(MAX_MILLI), unit }
    }

    /// From a calculated value such as 92.5% of a max. `None` unless finite and in range.
    pub fn from_f64(value: f64, unit: WeightUnit) -> Option<Self> {
        let nanograms = value * (ng_per_milli(unit) * 1000) as f64;
        let limit = (MAX_MILLI * NG_PER_MILLI_KG) as f64;
        (nanograms >= 0.0 && nanograms <= limit).then(|| Self(nanograms.round() as i64))
    }
}

impl std::ops::Add for Mass {
    type Output = Self;
    fn add(self, other: Self) -> Self {
        Self(self.0 + other.0)
    }
}

impl std::ops::Sub for Mass {
    type Output = Self;
    fn sub(self, other: Self) -> Self {
        Self(self.0 - other.0)
    }
}

impl std::ops::Mul<i64> for Mass {
    type Output = Self;
    fn mul(self, times: i64) -> Self {
        Self(self.0 * times)
    }
}

/// A weight as the lifter entered or sees it: 102.5 kg, 225 lb.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, Serialize, Deserialize)]
#[serde(try_from = "WeightDoc", into = "WeightDoc")]
pub struct Weight {
    milli: i64,
    unit: WeightUnit,
}

impl Weight {
    /// `None` unless `value` is finite, not negative and at most 10,000.
    pub fn new(value: f64, unit: WeightUnit) -> Option<Self> {
        let milli = value * 1000.0;
        (milli >= 0.0 && milli <= MAX_MILLI as f64)
            .then(|| Self { milli: milli.round() as i64, unit })
    }

    pub fn kg(value: f64) -> Option<Self> {
        Self::new(value, WeightUnit::Kg)
    }

    pub fn lbs(value: f64) -> Option<Self> {
        Self::new(value, WeightUnit::Lbs)
    }

    pub const fn unit(self) -> WeightUnit {
        self.unit
    }

    pub fn value(self) -> f64 {
        self.milli as f64 / 1000.0
    }

    pub const fn mass(self) -> Mass {
        Mass(self.milli * ng_per_milli(self.unit))
    }

    pub const fn is_zero(self) -> bool {
        self.milli == 0
    }
}

/// `102.5 kg`, `225 lb`, `0.25 kg`: no trailing zeros.
impl fmt::Display for Weight {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        let unit = match self.unit {
            WeightUnit::Kg => "kg",
            WeightUnit::Lbs => "lb",
        };
        let (whole, part) = (self.milli / 1000, self.milli % 1000);
        if part == 0 {
            return write!(f, "{whole} {unit}");
        }
        let digits = format!("{part:03}");
        write!(f, "{whole}.{} {unit}", digits.trim_end_matches('0'))
    }
}

#[derive(Serialize, Deserialize)]
struct WeightDoc {
    value: f64,
    unit: WeightUnit,
}

impl From<Weight> for WeightDoc {
    fn from(weight: Weight) -> Self {
        Self { value: weight.value(), unit: weight.unit }
    }
}

impl TryFrom<WeightDoc> for Weight {
    type Error = String;
    fn try_from(doc: WeightDoc) -> Result<Self, String> {
        Self::new(doc.value, doc.unit).ok_or_else(|| format!("{} is not a weight", doc.value))
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use WeightUnit::{Kg, Lbs};

    #[test]
    fn a_pound_weight_stays_in_pounds() {
        let start = Weight::lbs(225.0).unwrap();
        assert_eq!((start.value(), start.unit()), (225.0, Lbs));
        assert_eq!(start.to_string(), "225 lb");
        // 225 lb is 102.058 kg, not 225 kg (audit B2).
        assert_eq!(start.mass().to_weight(Kg), Weight::kg(102.058).unwrap());
        assert!(start.mass() < Weight::kg(225.0).unwrap().mass());
    }

    #[test]
    fn mass_is_exact_for_both_units() {
        assert_eq!(Weight::kg(1.0).unwrap().mass().nanograms(), 1_000_000_000_000);
        assert_eq!(Weight::lbs(1.0).unwrap().mass().nanograms(), 453_592_370_000);
        assert_eq!(Weight::kg(0.001).unwrap().mass().nanograms(), 1_000_000_000);
        // 20 kg bar + 2 x 45 lb: no rounding until it is shown.
        let total = Weight::kg(20.0).unwrap().mass() + Weight::lbs(45.0).unwrap().mass() * 2;
        assert_eq!(total.nanograms(), 60_823_313_300_000);
        assert_eq!(total.to_weight(Kg).to_string(), "60.823 kg");
        assert_eq!(total.to_weight(Lbs).to_string(), "134.092 lb");
        assert_eq!((total - total, Mass::default()), (Mass::ZERO, Mass::ZERO));
    }

    #[test]
    fn the_same_unit_round_trips_for_every_thousandth() {
        for unit in [Kg, Lbs] {
            for milli in (0..=2_000_000).step_by(7).chain([MAX_MILLI - 1, MAX_MILLI]) {
                let weight = Weight { milli, unit };
                assert_eq!(weight.mass().to_weight(unit), weight);
                assert_eq!(Weight::new(weight.value(), unit), Some(weight));
                assert_eq!(Mass::from_f64(weight.value(), unit).unwrap().to_weight(unit), weight);
                assert!((weight.mass().in_unit(unit) - weight.value()).abs() < 1e-9);
            }
        }
    }

    #[test]
    fn to_weight_rounds_to_the_nearest_thousandth() {
        let half = NG_PER_MILLI_KG / 2;
        assert_eq!(Mass::from_nanograms(half - 1).to_weight(Kg).value(), 0.0);
        assert_eq!(Mass::from_nanograms(half).to_weight(Kg).value(), 0.001);
        assert_eq!(
            Mass::from_nanograms(NG_PER_MILLI_LB + NG_PER_MILLI_LB / 2).to_weight(Lbs).value(),
            0.002
        );
        assert_eq!(Mass::from_nanograms(-5 * NG_PER_MILLI_KG).to_weight(Kg).value(), 0.0);
    }

    #[test]
    fn to_weight_stops_at_the_heaviest_weight() {
        for unit in [Kg, Lbs] {
            let most = Weight::new(10_000.0, unit).unwrap();
            assert_eq!(most.mass().to_weight(unit), most);
            assert_eq!(
                (most.mass() + Weight::new(0.001, unit).unwrap().mass()).to_weight(unit),
                most
            );
            assert_eq!((most.mass() * 50).to_weight(unit), most);
            assert_eq!(Mass::from_nanograms(i64::MAX).to_weight(unit), most);
            // Whatever comes out can be written and read again.
            let json = serde_json::to_string(&(most.mass() * 50).to_weight(unit)).unwrap();
            assert_eq!(serde_json::from_str::<Weight>(&json).unwrap(), most);
        }
        let below = Weight::kg(9_999.999).unwrap();
        assert_eq!(below.mass().to_weight(Kg), below);
    }

    #[test]
    fn values_that_are_not_weights_are_refused() {
        for bad in [-0.001, f64::NAN, f64::INFINITY, f64::NEG_INFINITY, 10_000.001] {
            assert_eq!(Weight::kg(bad), None, "{bad}");
            assert_eq!(Mass::from_f64(bad, Kg), None, "{bad}");
        }
        assert_eq!(Weight::kg(10_000.0).unwrap().value(), 10_000.0);
        assert!(Weight::kg(0.0).unwrap().is_zero());
        assert!(!Weight::kg(0.001).unwrap().is_zero());
        // The limit is a mass, so more pounds fit than kilograms.
        assert!(Mass::from_f64(22_000.0, Lbs).is_some());
        assert!(Mass::from_f64(22_100.0, Lbs).is_none());
        assert_eq!(Mass::from_f64(0.0, Lbs), Some(Mass::ZERO));
        assert_eq!(Mass::from_f64(10_000.0, Kg), Some(Weight::kg(10_000.0).unwrap().mass()));
    }

    #[test]
    fn calculated_loads_keep_full_precision() {
        // 92.5% of 187.5 kg is 173.4375 kg. Nothing is rounded before the rack decides.
        let exact = Mass::from_f64(187.5 * 0.925, Kg).unwrap();
        assert_eq!(exact.nanograms(), 173_437_500_000_000);
        assert_eq!(exact.in_unit(Kg), 173.4375);
        assert!((exact.in_unit(Lbs) - 382.364236).abs() < 1e-6);
    }

    #[test]
    fn prints_without_trailing_zeros() {
        for (value, text) in
            [(102.5, "102.5 kg"), (0.25, "0.25 kg"), (1.005, "1.005 kg"), (60.0, "60 kg")]
        {
            assert_eq!(Weight::kg(value).unwrap().to_string(), text);
        }
        assert_eq!(Weight::lbs(2.5).unwrap().to_string(), "2.5 lb");
    }

    #[test]
    fn json_keeps_value_and_unit() {
        let weight = Weight::lbs(227.5).unwrap();
        let json = serde_json::to_string(&weight).unwrap();
        assert_eq!(json, r#"{"value":227.5,"unit":"lbs"}"#);
        assert_eq!(serde_json::from_str::<Weight>(&json).unwrap(), weight);
        let error = serde_json::from_str::<Weight>(r#"{"value":-1,"unit":"kg"}"#).unwrap_err();
        assert!(error.to_string().contains("-1 is not a weight"), "{error}");
    }
}
