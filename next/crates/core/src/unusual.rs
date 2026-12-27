//! A typed weight that is probably a slip of the finger: a forgotten decimal point, or
//! pounds typed as kilograms.

use crate::units::WeightUnit;
use crate::weight::{Mass, Weight};

/// Up to this much more than the last sets is a normal step, however light they were.
const LEAST_MORE: Mass = Mass::from_nanograms(10_000_000_000_000);
/// In percent of the heaviest of the last sets.
const USUAL: i64 = 130;
/// How near to the last sets another reading has to be, in percent of them.
const NEAR: i64 = 15;

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Unusual {
    /// How many times the last weight it is, to one decimal place.
    pub times: f64,
    /// What was probably meant.
    pub instead: Option<Weight>,
}

/// `last` is the heaviest of the last sets. `None` for a weight that needs no question.
pub fn unusual(typed: Weight, last: Weight) -> Option<Unusual> {
    let (new, old) = (typed.mass(), last.mass());
    if last.is_zero() || new - old < LEAST_MORE || new * 100 <= old * USUAL {
        return None;
    }
    let times = new.nanograms() as f64 / old.nanograms() as f64;
    let other = match typed.unit() {
        WeightUnit::Kg => WeightUnit::Lbs,
        WeightUnit::Lbs => WeightUnit::Kg,
    };
    let (value, unit) = (typed.value(), typed.unit());
    let readings = [(value / 10.0, unit), (value / 100.0, unit), (value, other)];
    let away = |reading: &Weight| (reading.mass() - old).nanograms().abs();
    let instead = readings
        .into_iter()
        .filter_map(|(value, unit)| Weight::new(value, unit))
        .filter(|reading| away(reading) * 100 <= old.nanograms() * NEAR)
        .min_by_key(away);
    Some(Unusual { times: (times * 10.0).round() / 10.0, instead })
}

#[cfg(test)]
mod tests {
    use super::*;

    fn kg(value: f64) -> Weight {
        Weight::kg(value).unwrap()
    }

    #[test]
    fn a_normal_step_is_no_question() {
        // Not more than 1.3 times, and not 10 kg more.
        for (typed, last) in [(130.0, 100.0), (29.9, 20.0), (60.0, 100.0), (100.0, 100.0)] {
            assert_eq!(unusual(kg(typed), kg(last)), None, "{typed} after {last}");
        }
        assert_eq!(unusual(kg(200.0), kg(0.0)), None);
        assert!(unusual(kg(130.5), kg(100.0)).is_some());
        assert!(unusual(kg(30.0), kg(20.0)).is_some());
    }

    #[test]
    fn a_forgotten_decimal_point_is_put_back() {
        let asked = unusual(kg(1025.0), kg(100.0)).unwrap();
        assert_eq!((asked.times, asked.instead), (10.3, Some(kg(102.5))));
        assert_eq!(unusual(kg(6125.0), kg(60.0)).unwrap().instead, Some(kg(61.25)));
    }

    #[test]
    fn pounds_typed_as_kilograms_are_pounds() {
        let asked = unusual(kg(225.0), kg(100.0)).unwrap();
        assert_eq!((asked.times, asked.instead), (2.3, Weight::lbs(225.0)));
    }

    #[test]
    fn nothing_is_proposed_that_is_not_near_the_last_sets() {
        // 25 kg and 250 lb are as wrong as 250 kg.
        let asked = unusual(kg(250.0), kg(95.0)).unwrap();
        assert_eq!((asked.times, asked.instead), (2.6, None));
        assert_eq!(unusual(kg(1150.0), kg(100.0)).unwrap().instead, Some(kg(115.0)));
        assert_eq!(unusual(kg(1151.0), kg(100.0)).unwrap().instead, None);
    }
}
