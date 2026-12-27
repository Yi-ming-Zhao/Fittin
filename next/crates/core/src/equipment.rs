//! The ways a weight is made in a gym, beyond a bar with plates.
//!
//! A suggested load is rounded once to something that exists: a load of the rack, one of
//! the dumbbells, a place of the pin in a weight stack. Whatever makes weights is a
//! [`Loads`]; [`Equipment`] is the three kinds a gym is described with.
//!
//! The weight of a set is the number the lifter reads: one dumbbell of a pair, the plate
//! of the stack the pin is in.

use serde::{Deserialize, Serialize};

use crate::rack::{Loaded, Pick, Rack};
use crate::weight::{Mass, Weight};

pub const MAX_LISTED: usize = 400;
pub const MAX_ROWS: usize = 40;

/// Something that makes weights.
pub trait Loads {
    /// The weight to use for `wanted`. `None` only for `Heavier` above the heaviest weight
    /// there is and `Lighter` at or below the lightest.
    fn load(&self, wanted: Mass, pick: Pick) -> Option<Loaded>;

    /// The closest weight there is. Exactly between two, the lighter one.
    fn nearest(&self, wanted: Mass) -> Loaded {
        self.load(wanted, Pick::Nearest).expect("there is always a nearest weight")
    }
}

impl Loads for Rack {
    fn load(&self, wanted: Mass, pick: Pick) -> Option<Loaded> {
        Rack::load(self, wanted, pick)
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, thiserror::Error)]
pub enum ListedError {
    #[error("a list of weights needs a weight")]
    Empty,
    #[error("a listed weight must weigh something")]
    Weightless,
    #[error("the same weight is listed twice")]
    Duplicate,
    #[error("at most {MAX_LISTED} weights in a list")]
    TooMany,
}

/// Weights that come ready-made: dumbbells, kettlebells, fixed bars, the plates of a
/// weight stack. Each keeps its own unit.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(try_from = "Vec<Weight>", into = "Vec<Weight>")]
pub struct Listed {
    /// Lightest first.
    weights: Vec<Weight>,
}

impl Listed {
    pub fn new(mut weights: Vec<Weight>) -> Result<Self, ListedError> {
        if weights.is_empty() {
            return Err(ListedError::Empty);
        }
        if weights.len() > MAX_LISTED {
            return Err(ListedError::TooMany);
        }
        if weights.iter().any(|weight| weight.is_zero()) {
            return Err(ListedError::Weightless);
        }
        weights.sort_by_key(|weight| weight.mass());
        if weights.windows(2).any(|pair| pair[0].mass() == pair[1].mass()) {
            return Err(ListedError::Duplicate);
        }
        Ok(Self { weights })
    }

    /// `first`, `first + step`, … up to `last`: a row of dumbbells, a stack. Nothing when
    /// the step is zero, `last` is lighter than `first`, or the units differ.
    pub fn range(first: Weight, last: Weight, step: Weight) -> Result<Self, ListedError> {
        let unit = first.unit();
        let mut weights = Vec::new();
        if step.unit() == unit && last.unit() == unit && !step.is_zero() {
            let mut next = first.mass();
            while next <= last.mass() && weights.len() <= MAX_LISTED {
                weights.push(next.to_weight(unit));
                next = next + step.mass();
            }
        }
        Self::new(weights)
    }

    /// The weights of all rows together. A weight that is in two rows is there once.
    pub fn of_rows(rows: &[Row]) -> Result<Self, ListedError> {
        if rows.len() > MAX_ROWS {
            return Err(ListedError::TooMany);
        }
        let mut weights = Vec::new();
        for row in rows {
            weights.extend(Self::range(row.first, row.last, row.step)?.weights);
        }
        weights.sort_by_key(|weight| weight.mass());
        weights.dedup_by_key(|weight| weight.mass());
        Self::new(weights)
    }

    /// Lightest first.
    pub fn weights(&self) -> &[Weight] {
        &self.weights
    }

    /// The weights as few rows, the way a lifter says it: 1 to 10 by 1, then 12.5 to 50 by
    /// 2.5. [`Listed::of_rows`] gives the same weights again.
    pub fn rows(&self) -> Vec<Row> {
        let mut rows: Vec<Row> = Vec::new();
        for &weight in &self.weights {
            if let Some(row) = rows.last_mut()
                && row.last.unit() == weight.unit()
            {
                let step = (weight.mass() - row.last.mass()).to_weight(weight.unit());
                if row.first == row.last || row.step == step {
                    (row.last, row.step) = (weight, step);
                    continue;
                }
            }
            rows.push(Row { first: weight, last: weight, step: weight });
        }
        rows
    }
}

/// Weights with the same step between them: `first`, `first + step`, … `last`.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Row {
    pub first: Weight,
    pub last: Weight,
    /// Of a single weight it says nothing.
    pub step: Weight,
}

impl Loads for Listed {
    fn load(&self, wanted: Mass, pick: Pick) -> Option<Loaded> {
        // The first weight that is heavier than wanted (Lighter: not lighter).
        let split = self.weights.partition_point(|weight| match pick {
            Pick::Lighter => weight.mass() < wanted,
            Pick::Nearest | Pick::Heavier => weight.mass() <= wanted,
        });
        let below = split.checked_sub(1).filter(|_| pick != Pick::Heavier);
        let above = Some(split).filter(|&at| at < self.weights.len() && pick != Pick::Lighter);
        // Closest first, then the lighter one.
        let chosen = [below, above]
            .into_iter()
            .flatten()
            .map(|at| self.weights[at])
            .min_by_key(|weight| ((weight.mass() - wanted).nanograms().abs(), weight.mass()))?;
        Some(Loaded { total: chosen.mass(), unit: chosen.unit(), per_side: Vec::new() })
    }
}

impl From<Listed> for Vec<Weight> {
    fn from(listed: Listed) -> Self {
        listed.weights
    }
}

impl TryFrom<Vec<Weight>> for Listed {
    type Error = ListedError;
    fn try_from(weights: Vec<Weight>) -> Result<Self, ListedError> {
        Self::new(weights)
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, thiserror::Error)]
#[error("a step must weigh something")]
pub struct NoStep;

/// Every multiple of a step, from nothing: for a machine the lifter has not described.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(try_from = "Weight", into = "Weight")]
pub struct Steps {
    step: Weight,
}

impl Steps {
    pub fn new(step: Weight) -> Result<Self, NoStep> {
        if step.is_zero() { Err(NoStep) } else { Ok(Self { step }) }
    }

    pub fn step(self) -> Weight {
        self.step
    }
}

impl Loads for Steps {
    fn load(&self, wanted: Mass, pick: Pick) -> Option<Loaded> {
        let unit = self.step.unit();
        let step = self.step.mass().nanograms();
        // The heaviest weight there is, in steps.
        let top = Mass::from_nanograms(i64::MAX).to_weight(unit).mass().nanograms() / step;
        // Whole steps below `wanted`, rounded down also when it is negative, and the rest.
        let wanted = wanted.nanograms();
        let (whole, rest) = (wanted.div_euclid(step), wanted.rem_euclid(step));
        let steps = match pick {
            // Exactly between two, the lighter one.
            Pick::Nearest => (whole + i64::from(2 * rest > step)).clamp(0, top),
            // Zero is a weight here, and it is heavier than a negative mass.
            Pick::Heavier => (whole + 1).max(0),
            Pick::Lighter => (whole - i64::from(rest == 0)).min(top),
        };
        let total = Mass::from_nanograms(steps * step);
        (0..=top).contains(&steps).then(|| Loaded { total, unit, per_side: Vec::new() })
    }
}

impl From<Steps> for Weight {
    fn from(steps: Steps) -> Self {
        steps.step
    }
}

impl TryFrom<Weight> for Steps {
    type Error = NoStep;
    fn try_from(step: Weight) -> Result<Self, NoStep> {
        Self::new(step)
    }
}

/// One way to make a weight in a gym.
#[derive(Debug, Clone, PartialEq)]
pub enum Equipment {
    /// Plates on a bar, a machine, a belt.
    Plates(Rack),
    Listed(Listed),
    Steps(Steps),
}

impl Loads for Equipment {
    fn load(&self, wanted: Mass, pick: Pick) -> Option<Loaded> {
        match self {
            Self::Plates(rack) => Loads::load(rack, wanted, pick),
            Self::Listed(listed) => listed.load(wanted, pick),
            Self::Steps(steps) => steps.load(wanted, pick),
        }
    }

    fn nearest(&self, wanted: Mass) -> Loaded {
        match self {
            Self::Plates(rack) => Loads::nearest(rack, wanted),
            Self::Listed(listed) => listed.nearest(wanted),
            Self::Steps(steps) => steps.nearest(wanted),
        }
    }
}
