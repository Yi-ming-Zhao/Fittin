//! The estimated one-rep max of a set.

use fittin_core::load::chart;
use fittin_core::{Mass, OneRepMaxFormula, Ratio, Rpe, Weight, WeightUnit, estimate_one_rep_max};

/// No estimate is made from more reps than this.
pub const MAX_REPS: u32 = 12;

/// How an estimate was found.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum How {
    /// The weight was lifted once: it is its own max, whatever the RPE.
    Single,
    /// The RPE chart says that these reps at this RPE are a share of the max.
    Chart { reps: u32, rpe: Rpe, share: Ratio },
    /// Without an RPE the set counts as one to failure.
    Formula { formula: OneRepMaxFormula, reps: u32 },
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Estimate {
    /// In the unit of the set.
    pub weight: Weight,
    pub how: How,
}

/// The estimated one-rep max of a work set as it was done: none without a weight or
/// outside 1 to 12 reps; a single is its own max; with an RPE the lifter entered, the RPE
/// chart; otherwise `formula`. None when the chart has no value for the reps at that RPE:
/// the formula would take the set for one to failure.
pub fn estimate(
    weight: Option<Weight>,
    reps: u32,
    rpe: Option<Rpe>,
    formula: OneRepMaxFormula,
) -> Option<Estimate> {
    let lifted = weight.filter(|weight| !weight.is_zero())?;
    if !(1..=MAX_REPS).contains(&reps) {
        return None;
    }
    if reps == 1 {
        return Some(Estimate { weight: lifted, how: How::Single });
    }
    let (value, how) = match rpe {
        Some(rpe) => {
            let share = chart(reps, rpe)?;
            let part = f64::from(share.millionths()) / 1_000_000.0;
            (lifted.value() / part, How::Chart { reps, rpe, share })
        }
        None => {
            let value = estimate_one_rep_max(formula, lifted.value(), i64::from(reps))?;
            (value, How::Formula { formula, reps })
        }
    };
    Some(Estimate { weight: Weight::new(value, lifted.unit())?, how })
}

/// What a lifter with this one-rep max can lift for `reps` reps to failure: the formula
/// the other way round. Every formula is a factor on the weight, so it can be undone.
/// `None` for 0 reps and where the formula has no answer.
pub fn rep_max(one: Mass, reps: u32, formula: OneRepMaxFormula) -> Option<Mass> {
    if reps == 1 {
        return Some(one);
    }
    let factor = estimate_one_rep_max(formula, 1.0, i64::from(reps))?;
    Some(Mass::from_nanograms((one.nanograms() as f64 / factor).round() as i64))
}

/// An estimate as it is shown: to the nearest half kilogram or pound, halves up, because
/// it is not better than that.
pub fn shown(estimate: Mass, unit: WeightUnit) -> Weight {
    let steps_in_one = match unit {
        WeightUnit::Kg => 2.0,
        WeightUnit::Lbs => 1.0,
    };
    let exact = estimate.to_weight(unit);
    Weight::new((exact.value() * steps_in_one).round() / steps_in_one, unit).unwrap_or(exact)
}

#[cfg(test)]
mod tests {
    use super::*;
    use OneRepMaxFormula::{Brzycki, Epley};

    fn kg(value: f64) -> Option<Weight> {
        Weight::kg(value)
    }

    fn rpe(value: f64) -> Rpe {
        Rpe::new(value).unwrap()
    }

    #[test]
    fn an_estimate_says_how_it_was_found() {
        let found = |weight, reps, rpe| estimate(weight, reps, rpe, Epley);
        let formula = found(kg(100.0), 5, None).unwrap();
        assert_eq!(formula.weight, kg(116.667).unwrap());
        assert_eq!(formula.how, How::Formula { formula: Epley, reps: 5 });
        // 5 reps at RPE 8 are 81.1% of the max.
        let chart = found(kg(100.0), 5, Some(rpe(8.0))).unwrap();
        assert_eq!(chart.weight, kg(123.305).unwrap());
        let share = Ratio::percent(81.1).unwrap();
        assert_eq!(chart.how, How::Chart { reps: 5, rpe: rpe(8.0), share });
        // A single is its own max, also one that was easy.
        let single = Estimate { weight: kg(100.0).unwrap(), how: How::Single };
        assert_eq!(found(kg(100.0), 1, None), Some(single));
        assert_eq!(found(kg(100.0), 1, Some(rpe(6.0))), Some(single));
        // The unit of the set stays.
        let pounds = estimate(Weight::lbs(225.0), 5, None, Brzycki).unwrap();
        assert_eq!(pounds.weight, Weight::lbs(253.125).unwrap());
    }

    #[test]
    fn a_set_that_says_nothing_has_no_estimate() {
        let found = |weight, reps, rpe| estimate(weight, reps, rpe, Epley);
        assert!(found(kg(100.0), 12, None).is_some());
        assert_eq!(found(kg(100.0), 13, None), None);
        assert_eq!(found(kg(100.0), 0, None), None);
        assert_eq!(found(kg(0.0), 5, None), None);
        assert_eq!(found(None, 5, None), None);
        // 12 reps at RPE 6 are not on the chart.
        assert_eq!(found(kg(100.0), 12, Some(rpe(6.0))), None);
    }

    #[test]
    fn a_rep_max_is_the_estimate_the_other_way_round() {
        for formula in OneRepMaxFormula::ALL {
            for reps in 2..=MAX_REPS {
                let one = estimate(kg(100.0), reps, None, formula).unwrap().weight.mass();
                let back = rep_max(one, reps, formula).unwrap().to_weight(WeightUnit::Kg);
                assert!((back.value() - 100.0).abs() < 0.0015, "{formula:?} {reps}: {back}");
            }
        }
        let max = kg(150.0).unwrap().mass();
        assert_eq!(rep_max(max, 1, Epley), Some(max));
        assert_eq!(rep_max(max, 0, Epley), None);
        let five = rep_max(max, 5, Epley).unwrap().to_weight(WeightUnit::Kg);
        assert_eq!(five, kg(128.571).unwrap());
    }

    #[test]
    fn an_estimate_is_shown_to_the_nearest_half_kilogram_or_pound() {
        let seen = |value: f64, unit| shown(Weight::new(value, unit).unwrap().mass(), unit).value();
        for (exact, half) in [(173.812, 174.0), (173.749, 173.5), (173.75, 174.0), (0.2, 0.0)] {
            assert_eq!(seen(exact, WeightUnit::Kg), half, "{exact}");
        }
        for (exact, whole) in [(383.4, 383.0), (383.5, 384.0)] {
            assert_eq!(seen(exact, WeightUnit::Lbs), whole, "{exact}");
        }
        // From one unit to the other: 100 kg are 220.462 lb.
        assert_eq!(shown(kg(100.0).unwrap().mass(), WeightUnit::Lbs), Weight::lbs(220.0).unwrap());
    }
}
