//! From a max to the weight on the bar.
//!
//! 1.x passed every load around as a bare number, which let three kinds of mistake through:
//!
//! * A weight that already came from an RPE was taken for a max and reduced by the RPE
//!   again (audit B3). Here a max ([`OneRepMax`], [`TrainingMax`]) and a [`WorkingLoad`]
//!   are different types, and only a one-rep max has [`OneRepMax::at_rpe`].
//! * Loads were rounded at every step (B9). A [`WorkingLoad`] is exact, and
//!   [`WorkingLoad::on`] rounds it once, to a weight the rack can make.
//! * RPE and reps outside the chart were silently moved to its edge (B10).
//!   [`chart`] follows the chart's own rule as far as it reaches and refuses beyond.
//!
//! Every load also carries [`Why`], so the app can show where a number comes from.

use std::fmt;

use serde::{Deserialize, Serialize};

use crate::equipment::Loads;
use crate::rack::Loaded;
use crate::units::WeightUnit;
use crate::weight::{Mass, Weight};

/// A share of something, exact to one millionth. 92.5 % is `Ratio::percent(92.5)`.
///
/// Stored as the percentage: `92.5`.
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Hash, Serialize, Deserialize)]
#[serde(try_from = "f64", into = "f64")]
pub struct Ratio(u32);

impl From<Ratio> for f64 {
    fn from(ratio: Ratio) -> Self {
        ratio.as_percent()
    }
}

impl TryFrom<f64> for Ratio {
    type Error = String;
    fn try_from(percent: f64) -> Result<Self, String> {
        Self::percent(percent)
            .ok_or_else(|| format!("{percent} is not a percentage from 0 to 1000"))
    }
}

impl Ratio {
    pub const ONE: Self = Self(1_000_000);
    const MILLIONTHS_PER_PERCENT: f64 = 10_000.0;
    /// 1000 %: more is a typing mistake.
    const MAX: f64 = 10_000_000.0;

    /// `None` unless `percent` is a number from 0 to 1000.
    pub fn percent(percent: f64) -> Option<Self> {
        let millionths = (percent * Self::MILLIONTHS_PER_PERCENT).round();
        (0.0..=Self::MAX).contains(&millionths).then_some(Self(millionths as u32))
    }

    /// `None` unless `fraction` is a number from 0 to 10. 0.925 is 92.5 %.
    pub fn fraction(fraction: f64) -> Option<Self> {
        Self::percent(fraction * 100.0)
    }

    /// `None` above 1000 %.
    pub const fn from_millionths(millionths: u32) -> Option<Self> {
        if millionths <= Self::MAX as u32 { Some(Self(millionths)) } else { None }
    }

    /// What is missing to the whole: 10 % for 90 %. `None` above 100 %.
    pub const fn rest(self) -> Option<Self> {
        match Self::ONE.0.checked_sub(self.0) {
            Some(rest) => Some(Self(rest)),
            None => None,
        }
    }

    const fn per_mille(per_mille: u16) -> Self {
        Self(per_mille as u32 * 1000)
    }

    pub const fn millionths(self) -> u32 {
        self.0
    }

    pub fn as_percent(self) -> f64 {
        f64::from(self.0) / Self::MILLIONTHS_PER_PERCENT
    }

    /// This share of `mass`, to the nearest nanogram.
    pub fn of(self, mass: Mass) -> Mass {
        let scaled = i128::from(mass.nanograms()) * i128::from(self.0);
        // Halves round away from zero, like the rest of the app.
        let rounded = (scaled + scaled.signum() * 500_000) / 1_000_000;
        Mass::from_nanograms(rounded as i64)
    }
}

/// `92.5%`, `100%`, `33.3333%`: no trailing zeros.
impl fmt::Display for Ratio {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        let (whole, part) = (self.0 / 10_000, self.0 % 10_000);
        if part == 0 {
            return write!(f, "{whole}%");
        }
        let digits = format!("{part:04}");
        write!(f, "{whole}.{}%", digits.trim_end_matches('0'))
    }
}

/// Rate of perceived exertion: 10 is nothing left, 9 is one more rep possible. Whole and
/// half steps only.
///
/// Stored as the number: `8.5`.
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Hash, Serialize, Deserialize)]
#[serde(try_from = "f64", into = "f64")]
pub struct Rpe(u8);

impl From<Rpe> for f64 {
    fn from(rpe: Rpe) -> Self {
        rpe.value()
    }
}

impl TryFrom<f64> for Rpe {
    type Error = String;
    fn try_from(value: f64) -> Result<Self, String> {
        Self::new(value).ok_or_else(|| format!("{value} is not an RPE (1 to 10 in half steps)"))
    }
}

impl Rpe {
    pub const MAX: Self = Self(20);

    /// `None` unless `value` is a whole or half number from 1 to 10. A value in between,
    /// such as 8.2, is refused, not moved to a neighbour.
    pub fn new(value: f64) -> Option<Self> {
        let halves = value * 2.0;
        ((2.0..=20.0).contains(&halves) && halves.fract() == 0.0).then_some(Self(halves as u8))
    }

    pub fn value(self) -> f64 {
        f64::from(self.0) / 2.0
    }

    /// How many half reps were left: 0 at RPE 10, 3 at RPE 8.5.
    const fn half_reps_left(self) -> u32 {
        (Self::MAX.0 - self.0) as u32
    }
}

/// `8`, `8.5`.
impl fmt::Display for Rpe {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "{}", self.0 / 2)?;
        if self.0 % 2 == 1 {
            f.write_str(".5")?;
        }
        Ok(())
    }
}

/// Per mille of the one-rep max for a set to failure, by half reps after the first:
/// 1 rep, "1.5" reps, 2 reps, and so on up to "15.5" reps.
///
/// This is the chart 1.x used (reps 1 to 12, RPE 6.5 to 10), written as the one row it is
/// made of: every row of that chart is the row above moved by half a rep.
const TO_FAILURE: [u16; 30] = [
    1000, 978, 955, 939, 922, 907, 892, 878, 863, 850, 837, 824, 811, 799, 786, 774, 762, 751, 739,
    723, 707, 694, 680, 667, 653, 640, 626, 613, 599, 586,
];

/// The share of the one-rep max to use for `reps` at `rpe`.
///
/// A set of `n` reps at RPE `r` is as heavy as a set of `n + (10 - r)` reps to failure.
/// That covers more than the printed chart (5 reps at RPE 6, or 14 reps at RPE 10), and
/// ends at 15.5 reps to failure. Beyond that, and for 0 reps, there is no answer.
pub fn chart(reps: u32, rpe: Rpe) -> Option<Ratio> {
    let after_first = reps.checked_sub(1)?.checked_mul(2)?.checked_add(rpe.half_reps_left())?;
    TO_FAILURE.get(after_first as usize).map(|&per_mille| Ratio::per_mille(per_mille))
}

/// The chart has no value for this set.
#[derive(Debug, Clone, Copy, PartialEq, Eq, thiserror::Error)]
#[error("the RPE chart does not cover {reps} reps at RPE {rpe}")]
pub struct OutsideChart {
    pub reps: u32,
    pub rpe: Rpe,
}

/// The most the athlete can lift once, tested or estimated.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub struct OneRepMax(Weight);

/// A number to plan from, usually a little under the one-rep max. Only percentages apply
/// to it: it is not a weight anyone lifted, so an RPE says nothing about it.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub struct TrainingMax(Weight);

impl OneRepMax {
    pub const fn new(weight: Weight) -> Self {
        Self(weight)
    }

    pub const fn weight(self) -> Weight {
        self.0
    }

    pub fn percent(self, share: Ratio) -> WorkingLoad {
        WorkingLoad::share_of(self.0, share, Why::PercentOfOneRepMax { share, max: self.0 })
    }

    /// The load for `reps` at `rpe`.
    ///
    /// The result is a working load, which has no `at_rpe`, so an RPE cannot be applied a
    /// second time:
    ///
    /// ```compile_fail
    /// use fittin_core::load::{OneRepMax, Rpe};
    /// use fittin_core::Weight;
    /// let max = OneRepMax::new(Weight::kg(200.0).unwrap());
    /// let rpe = Rpe::new(8.0).unwrap();
    /// max.at_rpe(5, rpe).unwrap().at_rpe(5, rpe);
    /// ```
    ///
    /// The same lines without the second `at_rpe` compile:
    ///
    /// ```
    /// use fittin_core::load::{OneRepMax, Rpe};
    /// use fittin_core::Weight;
    /// let max = OneRepMax::new(Weight::kg(200.0).unwrap());
    /// let rpe = Rpe::new(8.0).unwrap();
    /// max.at_rpe(5, rpe).unwrap();
    /// ```
    pub fn at_rpe(self, reps: u32, rpe: Rpe) -> Result<WorkingLoad, OutsideChart> {
        let share = chart(reps, rpe).ok_or(OutsideChart { reps, rpe })?;
        Ok(WorkingLoad::share_of(self.0, share, Why::Rpe { reps, rpe, share, max: self.0 }))
    }

    /// A training max as a share of this max, to the thousandth of its unit.
    pub fn training_max(self, share: Ratio) -> TrainingMax {
        TrainingMax(share.of(self.0.mass()).to_weight(self.0.unit()))
    }
}

impl TrainingMax {
    pub const fn new(weight: Weight) -> Self {
        Self(weight)
    }

    pub const fn weight(self) -> Weight {
        self.0
    }

    /// A training max takes percentages only:
    ///
    /// ```compile_fail
    /// use fittin_core::load::{Rpe, TrainingMax};
    /// use fittin_core::Weight;
    /// let max = TrainingMax::new(Weight::kg(180.0).unwrap());
    /// max.at_rpe(5, Rpe::new(8.0).unwrap());
    /// ```
    ///
    /// ```
    /// use fittin_core::load::{Ratio, TrainingMax};
    /// use fittin_core::Weight;
    /// let max = TrainingMax::new(Weight::kg(180.0).unwrap());
    /// max.percent(Ratio::percent(85.0).unwrap());
    /// ```
    pub fn percent(self, share: Ratio) -> WorkingLoad {
        WorkingLoad::share_of(self.0, share, Why::PercentOfTrainingMax { share, max: self.0 })
    }
}

/// Where a load comes from, with every number that went into it.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub enum Why {
    /// The plan names the weight.
    Fixed,
    PercentOfOneRepMax {
        share: Ratio,
        max: Weight,
    },
    PercentOfTrainingMax {
        share: Ratio,
        max: Weight,
    },
    /// `share` is what the chart gives for `reps` at `rpe`.
    Rpe {
        reps: u32,
        rpe: Rpe,
        share: Ratio,
        max: Weight,
    },
    /// A back-off from the top set lifted today. `rpe` is how hard that was, when the share
    /// depends on it.
    PercentOfTopSet {
        share: Ratio,
        top_set: Weight,
        rpe: Option<Rpe>,
    },
    /// The last weight for this lift, moved by one step.
    Step {
        last: Weight,
        by: Weight,
        heavier: bool,
    },
    /// A share of the working weight that the program's rules move.
    PercentOfWorking {
        share: Ratio,
        working: Weight,
    },
    /// The bar without plates, to warm up.
    EmptyBar,
    /// A share of the first work set, to warm up.
    WarmUp {
        share: Ratio,
        work: Weight,
    },
}

/// A weight to lift, before it is rounded to what a rack can make.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub struct WorkingLoad {
    exact: Mass,
    unit: WeightUnit,
    why: Why,
}

impl WorkingLoad {
    fn share_of(whole: Weight, share: Ratio, why: Why) -> Self {
        Self { exact: share.of(whole.mass()), unit: whole.unit(), why }
    }

    pub const fn fixed(weight: Weight) -> Self {
        Self { exact: weight.mass(), unit: weight.unit(), why: Why::Fixed }
    }

    pub fn percent_of_top_set(top_set: Weight, share: Ratio, rpe: Option<Rpe>) -> Self {
        Self::share_of(top_set, share, Why::PercentOfTopSet { share, top_set, rpe })
    }

    pub fn percent_of_working(working: Weight, share: Ratio) -> Self {
        Self::share_of(working, share, Why::PercentOfWorking { share, working })
    }

    pub fn warm_up(work: Weight, share: Ratio) -> Self {
        Self::share_of(work, share, Why::WarmUp { share, work })
    }

    pub const fn empty_bar(bar: Weight) -> Self {
        Self { exact: bar.mass(), unit: bar.unit(), why: Why::EmptyBar }
    }

    /// `last` moved by `by`, in the unit of `last`. A step down ends at zero.
    pub fn step(last: Weight, by: Weight, heavier: bool) -> Self {
        let exact = if heavier { last.mass() + by.mass() } else { last.mass() - by.mass() };
        Self {
            exact: exact.max(Mass::ZERO),
            unit: last.unit(),
            why: Why::Step { last, by, heavier },
        }
    }

    /// The load before rounding.
    pub const fn exact(self) -> Mass {
        self.exact
    }

    /// The unit the load is thought in: the unit of the max or weight it comes from.
    pub const fn unit(self) -> WeightUnit {
        self.unit
    }

    pub const fn why(self) -> Why {
        self.why
    }

    /// Rounds once, to the nearest weight that can be made with `equipment`: a rack, a
    /// row of dumbbells, a weight stack.
    pub fn on<L: Loads + ?Sized>(self, equipment: &L) -> Suggestion {
        Suggestion { load: self, loaded: equipment.nearest(self.exact) }
    }
}

/// A working load and the way to put it on the bar.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Suggestion {
    pub load: WorkingLoad,
    pub loaded: Loaded,
}

impl Suggestion {
    /// What is on the bar, in the unit of the rack's bar.
    pub fn total(&self) -> Weight {
        self.loaded.weight()
    }

    /// How much heavier the bar is than the exact load. Negative when it is lighter.
    pub fn rounding(&self) -> Mass {
        self.loaded.total - self.load.exact
    }
}

/// English, for logs and tests. The app builds its own sentence from [`Why`].
///
/// `92.5% of 200 kg training max = 185 kg`, and when the rack cannot make the exact load,
/// `85% of 137.5 kg one-rep max = 116.875 kg, loaded as 117.5 kg`.
impl fmt::Display for Suggestion {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        let exact = self.load.exact.to_weight(self.load.unit);
        match self.load.why {
            Why::Fixed => write!(f, "{exact}")?,
            Why::PercentOfOneRepMax { share, max } => {
                write!(f, "{share} of {max} one-rep max = {exact}")?;
            }
            Why::PercentOfTrainingMax { share, max } => {
                write!(f, "{share} of {max} training max = {exact}")?;
            }
            Why::Rpe { reps, rpe, share, max } => {
                write!(f, "{reps} reps at RPE {rpe} is {share} of {max} one-rep max = {exact}")?;
            }
            Why::PercentOfTopSet { share, top_set, rpe } => {
                write!(f, "{share} of the {top_set} top set")?;
                if let Some(rpe) = rpe {
                    write!(f, " at RPE {rpe}")?;
                }
                write!(f, " = {exact}")?;
            }
            Why::Step { last, by, heavier } => {
                let sign = if heavier { '+' } else { '-' };
                write!(f, "{last} last time {sign} {by} = {exact}")?;
            }
            Why::PercentOfWorking { share, working } if share == Ratio::ONE => {
                write!(f, "{working} working weight")?;
            }
            Why::PercentOfWorking { share, working } => {
                write!(f, "{share} of the {working} working weight = {exact}")?;
            }
            Why::EmptyBar => write!(f, "the empty bar, {exact}")?,
            Why::WarmUp { share, work } => {
                write!(f, "{share} of the {work} work set, to warm up = {exact}")?;
            }
        }
        if self.rounding() != Mass::ZERO || self.loaded.unit != self.load.unit {
            write!(f, ", loaded as {}", self.total())?;
        }
        Ok(())
    }
}
