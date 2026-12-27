//! The 2.0 program model (`openspec/changes/fittin-2-0`, design D3).
//!
//! The 1.x model in [`crate::model`] stays for reading old plans; they are converted into
//! this one.

pub mod check;
pub mod day_text;
mod exercise_names;
pub mod from_v1;
pub mod model;
mod needs;
pub mod pattern;
pub mod sets;
pub mod share;

pub use check::{Part, Place, Problem, What, check};
pub use model::{
    AtEnd, Block, Day, Exercise, Lift, MaxChange, MaxKind, MaxSource, Program, Rule, Slot, Stage,
    Start, Text, Then, Track, Week, WeekKind, When,
};
pub use pattern::{Pattern, StepBack};
pub use sets::{
    Drop, DropLoad, GroupProblem, Load, Rated, Reps, Role, SetGroup, Sets, TextError, TextProblem,
};
