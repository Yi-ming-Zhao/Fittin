//! Starting a run with weights the lifter agrees with, days that were given back, and
//! records.

use serde::{Deserialize, Serialize};

use super::{DayCard, DoneSet, EquipmentKind, ExerciseName, Reps, Weight};

/// The first working weight of a track, chosen by the lifter.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct TrackWeight {
    /// The id of the track.
    pub track: String,
    pub weight: Weight,
}

/// A track before the start: what the lifter will use first, and where the weight is from.
/// Tracks come in the order they are trained.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct FirstWeight {
    /// The id of the track, for [`TrackWeight`].
    pub track: String,
    /// The first exercise on it.
    pub exercise: ExerciseName,
    pub equipment: Option<EquipmentKind>,
    pub per_hand: bool,
    pub tier: Option<String>,
    /// The reps of its first work set.
    pub reps: Option<Reps>,
    /// The working weight, as the gym can make it. `None`: the lifter enters one, or
    /// chooses in the first workout.
    pub weight: Option<Weight>,
    pub source: FirstWeightSource,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub enum FirstWeightSource {
    /// The lifter entered it on this screen.
    Entered,
    /// The program says it.
    Program,
    /// A share of a max. `lift` is its name; without `max` the lifter did not enter one.
    OfMax { lift: String, percent: f64, max: Option<Weight> },
    /// A share of the working weight of another track; `track` is its name.
    OfTrack { track: String, percent: f64 },
    /// From the lifter's own sets.
    Suggested(Suggestion),
    /// No number to give.
    Unknown { why: NoSuggestion },
}

/// A weight worked out from what the lifter did before, and made lighter to be safe.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct Suggestion {
    pub basis: SuggestionBasis,
    pub sure: Sureness,
    /// How much lighter it was made for that: 5, 10 or 15 %.
    pub less_percent: f64,
    /// The set it rests on, and when it was done.
    pub done: DoneSet,
    pub done_at: f64,
    /// The one-rep max of that set, when the weight was worked out from it.
    pub max: Option<Weight>,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub enum SuggestionBasis {
    /// The heaviest set of the exercise with as many reps as the program wants and the ones
    /// it wants to have left, counting those the lifter had left.
    SameReps,
    /// The best one-rep max of the exercise is a single that was done.
    ActualMax,
    /// The best one-rep max of the exercise is an estimate.
    EstimatedMax,
    /// What lifters usually do on it, as a percentage of a main lift the lifter has done.
    MainLift { lift: ExerciseName, percent: f64 },
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum Sureness {
    High,
    Medium,
    Low,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum NoSuggestion {
    /// The lifter never did the exercise, nor the main lift it goes with.
    NothingDone,
    /// The number on a machine or cable differs from gym to gym.
    Machine,
    /// Done with the lifter's own weight, with a band, or for a time.
    NoWeight,
    /// The program leaves the exercise to the lifter.
    Choice,
    /// More reps than an estimate is good for.
    TooManyReps,
    /// It would be less than the gym has.
    TooLight,
}

/// A best of an exercise, compared with every earlier workout. The first time an exercise
/// is done there is nothing to compare with, so it sets no record.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct NewRecord {
    pub exercise: ExerciseName,
    /// The id of the set.
    pub set: String,
    pub done: DoneSet,
    pub kind: RecordKind,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub enum RecordKind {
    /// The highest estimated one-rep max. An estimate, and to be called one. It is better by
    /// at least half a kilogram than `before`, the last one that was so much better: less is
    /// what every set differs by anyway.
    EstimatedMax { e1rm: Weight, before: Weight },
    /// The heaviest weight for as many reps as this set had, or more. For a single: the
    /// heaviest weight ever lifted. `before` is the heaviest until then.
    Weight { before: Weight },
}

/// A run that was stopped before its end and can go on.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct StoppedRun {
    pub run: String,
    pub started_at: f64,
    pub ended_at: f64,
    /// Its finished workouts.
    pub workouts: u32,
    /// Where it would go on, counted from 0.
    pub place: DayPlace,
    /// The weeks of that block.
    pub weeks: u32,
}

/// A day of a run. All numbers count from 0.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub struct DayPlace {
    pub round: u32,
    pub block: u32,
    pub week: u32,
    pub day: u32,
}

/// A day of an earlier week whose workout was deleted, so that it can be done again.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct ReleasedDay {
    pub at: DayPlace,
    pub card: DayCard,
}
