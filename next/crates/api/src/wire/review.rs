//! The lifter's own review of the training: some days next to the days before them, how
//! heavy the sets were against a max that was measured, and the sets that went another way
//! than planned.

use serde::{Deserialize, Serialize};

use super::{Date, DoneSet, ExerciseName, Observed, Reps, SetRef, Weight};

/// Which sets a review looks at.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct ReviewedOnly {
    /// The id of the library.
    pub exercise: String,
    /// As in [`Observed::setup`]; `""` for the sets that name none. `None` for all of them.
    pub setup: Option<String>,
}

/// Some days next to as many days just before them.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct PeriodReview {
    pub now: PeriodWork,
    pub before: PeriodWork,
    /// Every exercise of both, to choose from, by name.
    pub exercises: Vec<ReviewedExercise>,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct ReviewedExercise {
    pub exercise: ExerciseName,
    /// The setups its sets were done with; `""` is one of them when a set names none.
    pub setups: Vec<String>,
}

/// The work sets that were done.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct PeriodWork {
    pub first: Date,
    pub last: Date,
    /// Those with one of the sets.
    pub workouts: u32,
    /// How many sets, and how many of them say how hard they were. The others may have been
    /// hard too: nobody knows.
    pub work_sets: u32,
    pub rated_sets: u32,
    /// Rated sets with 2 reps left or fewer: RPE 8 or more.
    pub hard_sets: u32,
    pub volume: Weight,
    /// The newest first. Every number above can be counted from them.
    pub sets: Vec<ReviewedSet>,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct ReviewedSet {
    pub exercise: ExerciseName,
    pub set: SetRef,
    /// Which work set of its exercise it is in the workout, from 1.
    pub number: u32,
    pub observed: Observed,
    /// With what followed it without a rest.
    pub volume: Weight,
    pub rated: bool,
    pub hard: bool,
    /// Its reps are seconds.
    pub timed: bool,
}

/// The sets of an exercise against a max the lifter measured.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct IntensityReview {
    /// Reps with at least the share that was asked for.
    pub reps: u32,
    /// Reps / (100 - percent of the max), added up over the sets that count, to the nearest
    /// hundredth. `None` when no set counts.
    pub inol: Option<f64>,
    /// The newest first.
    pub sets: Vec<IntensitySet>,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct IntensitySet {
    pub set: ReviewedSet,
    /// Of the max. `None` for a set without a weight.
    pub percent: Option<f64>,
    /// Its reps are in [`IntensityReview::reps`].
    pub heavy: bool,
    /// Why it is not in the INOL.
    pub left_out: Option<LeftOut>,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum LeftOut {
    /// It has no weight, or counts seconds.
    NoWeight,
    /// Failed, assisted, partial, or not to the lifter's standard.
    NotComparable,
    /// Other weights followed without a rest.
    Drops,
    /// As heavy as the max or heavier: the sum has no value for it.
    AtMax,
}

/// Which sets of the queue are shown.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum QueueFilter {
    All,
    /// Not as planned, or not as it should be.
    Deviations,
    Notes,
}

/// Work sets of the last 90 days that went another way than planned or have a note, and
/// that the lifter has not marked as reviewed.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct ReviewQueue {
    /// The newest 50.
    pub sets: Vec<QueuedSet>,
    /// How many there are for each filter.
    pub all: u32,
    pub deviations: u32,
    pub notes: u32,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct QueuedSet {
    /// For [`super::Request::MarkReviewed`]. A set that is changed later has another one, and
    /// comes back.
    pub key: String,
    pub workout: String,
    /// When its workout started.
    pub at: f64,
    pub exercise: ExerciseName,
    /// Which work set of its exercise it is, from 1.
    pub number: u32,
    /// What the program suggested. `None` for a set that no program planned.
    pub planned: Option<PlannedAim>,
    /// `None` for a set that was not done.
    pub done: Option<DoneSet>,
    pub observed: Observed,
    pub note: String,
    pub deviates: bool,
    /// The reps of `done` are seconds.
    pub timed: bool,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq)]
pub struct PlannedAim {
    pub weight: Option<Weight>,
    pub reps: Reps,
}
