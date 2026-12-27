//! A workout is its own record (`openspec/changes/fittin-2-0`, design D1).
//!
//! ```text
//! workout = what was started  +  every command since, in order
//! ```
//!
//! * A [`Record`] is what is stored: the [`Start`] (the exercises and sets as they were
//!   suggested, or nothing for a free workout) and a list of [`Command`]s that only grows.
//!   Saving a command is one insert, so a kill between two taps loses nothing.
//! * [`Record::workout`] folds the commands into the [`Workout`] the screen shows.
//! * A command has an id. A command that arrives twice is kept once
//!   ([`Record::push`]), so a double tap does nothing extra.
//! * A command is a batch of [`Change`]s that belong together, such as "complete the top
//!   set and move the back-off sets". Its changes are applied one by one, in order: one
//!   that does not fit is left out and the others still apply. A command is not all or
//!   nothing.
//! * [`Change::Undo`] takes a whole command back, and an undo can be undone. It does so
//!   wherever the workout is: also while it is discarded, and it stays discarded unless
//!   the command taken back is the discard.
//! * The plan is not needed after the start, and nothing here reads it: whatever happens
//!   to the plan, the workout stays as it is.
//! * Nothing fails or panics. A change that names a set that is not there, or that does
//!   not fit the state of the workout, does nothing and is listed in [`Replay::ignored`].
//!
//! [`Workout::done`] gives the finished workout to the program engine. An exercise that
//! was swapped or added is not part of it, so it moves nothing in the program. A planned
//! set the lifter removed is part of it, as not done, in its place.

pub mod merge;
mod record;
mod start;
mod workout;

pub use record::{Change, Command, On, Record, Source, Start};
pub use start::from_day;
pub use workout::{
    Aim, Dropped, Entry, Ignored, Observed, Outcome, REST_AFTER_WARMUP, Removed, Replay, Rest, Set,
    Status, Why, Workout, added,
};

/// The most exercises in a workout.
pub const MAX_ENTRIES: usize = 100;
/// The most sets in an exercise: as many as a slot of a checked program can have.
pub const MAX_SETS: usize = fittin_plan::program::check::MAX_SLOT_SETS;
/// The most characters in a note.
pub const MAX_NOTE: usize = 4000;
/// The most characters in the label of a superset.
pub const MAX_LABEL: usize = 40;
/// The most characters about the machine or setup of a set.
pub const MAX_SETUP: usize = 80;
