//! `fittin-analytics`: what the finished workouts say about the lifter.
//!
//! Every function takes the workouts as a slice of [`Session`]s, the oldest first, and
//! gives numbers that still know the sets they come from. Nothing here reads a clock, a
//! file or a setting: "today" and the formula are given.
//!
//! * [`estimate`]: the estimated one-rep max of a set, and how it was found.
//! * [`points`], [`current`], [`bests`]: how the estimate of an exercise goes.
//! * [`rep_records`], [`new_records`]: weights really lifted, for each number of reps.
//! * [`stall`]: an exercise that no longer gets better, with the reason.
//! * [`period`]: tonnage and hard sets of some workouts.
//! * [`muscles`]: hard sets for each muscle.
//! * [`Day`]: days of the lifter's calendar.

mod days;
mod estimate;
mod muscles;
mod records;
mod stall;
mod strength;
mod volume;

use fittin_core::{Rpe, Weight};
use fittin_library::Exercise;

pub use days::{Date, Day};
pub use estimate::{Estimate, How, MAX_REPS, estimate, rep_max, shown};
pub use muscles::{MuscleLoad, MusclePart, Muscles, muscles};
pub use records::{
    Lifted, MAX_RECORD_REPS, NewRecord, RepRecord, heaviest, new_records, rep_records, singles,
};
pub use stall::{AWAY_DAYS, STALL_DAYS, STALL_SESSIONS, Stall, stall};
pub use strength::{Current, Point, WINDOW_DAYS, bests, current, points};
pub use volume::{Amount, Group, Part, Period, period};

/// A finished workout: its work sets that were done, without exercises that were skipped.
#[derive(Debug, Clone, PartialEq)]
pub struct Session<'a> {
    pub id: &'a str,
    /// When it started, in milliseconds since 1970.
    pub at: i64,
    /// The day of the lifter's calendar it started on.
    pub day: Day,
    /// In the order of the workout. An exercise can be there twice.
    pub lifts: Vec<Lift<'a>>,
}

/// An exercise of a workout.
#[derive(Debug, Clone, PartialEq)]
pub struct Lift<'a> {
    /// The id under which the library knows it, so that one exercise has one id.
    pub exercise: String,
    /// What the library says about it.
    pub known: Option<&'a Exercise>,
    pub sets: Vec<Done<'a>>,
}

/// A work set as it was done.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Done<'a> {
    pub id: &'a str,
    /// `None` without a weight, as for bodyweight work.
    pub weight: Option<Weight>,
    /// Seconds for a timed set.
    pub reps: u32,
    /// Only what the lifter entered.
    pub rpe: Option<Rpe>,
    pub timed: bool,
    /// How many more reps there would have been, when the lifter said so.
    pub left: Option<u32>,
    /// Whether it says how strong the lifter is. One that failed, had help or was not done
    /// as it should be adds to the work, and is no record and no estimate.
    pub comparable: bool,
    /// Weight times reps of what followed it without a rest, in nanograms.
    pub drops: i128,
}

impl Done<'_> {
    /// The weight, when it is one that was lifted for reps.
    fn load(&self) -> Option<Weight> {
        self.weight.filter(|weight| !self.timed && !weight.is_zero() && self.reps > 0)
    }

    /// The weight, when it says how strong the lifter is.
    fn proof(&self) -> Option<Weight> {
        self.load().filter(|_| self.comparable)
    }
}

impl Session<'_> {
    /// The sets of an exercise in this workout.
    fn sets_of<'s>(&'s self, exercise: &'s str) -> impl Iterator<Item = &'s Done<'s>> {
        let lifts = self.lifts.iter().filter(move |lift| lift.exercise == exercise);
        lifts.flat_map(|lift| &lift.sets)
    }
}
