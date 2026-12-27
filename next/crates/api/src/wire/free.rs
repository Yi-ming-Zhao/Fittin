//! Training without a plan.

use serde::{Deserialize, Serialize};

use super::{DoneSet, EquipmentKind, ExerciseName, Weight};

/// An exercise of a workout without a plan: this many equal sets.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct FreeExercise {
    pub exercise: ExerciseName,
    pub sets: u32,
    /// Seconds for an exercise that is held.
    pub reps: u32,
    /// `None`: the lifter chooses while training.
    pub weight: Option<Weight>,
}

/// What to start with on an exercise: the sets of last time, or 3 sets of 12.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct FreeSuggestion {
    pub work: FreeExercise,
    /// `reps` are seconds.
    pub timed: bool,
    pub equipment: Option<EquipmentKind>,
    pub per_hand: bool,
    /// The work sets of the last time. Empty when there was none.
    pub last_time: Vec<DoneSet>,
    pub last_time_at: Option<f64>,
}
