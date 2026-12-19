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
//!   set and move the back-off sets". [`Change::Undo`] takes a whole command back, and an
//!   undo can be undone.
//! * The plan is not needed after the start, and nothing here reads it: whatever happens
//!   to the plan, the workout stays as it is.
//! * Nothing fails or panics. A change that names a set that is not there, or that does
//!   not fit the state of the workout, does nothing and is listed in [`Replay::ignored`].
//!
//! [`Workout::done`] gives the finished workout to the program engine. An exercise that
//! was swapped or added is not part of it, so it moves nothing in the program.

mod record;
mod start;
mod workout;

pub use record::{Change, Command, On, Record, Source, Start};
pub use start::from_day;
pub use workout::{Aim, Entry, Ignored, Replay, Set, Status, Why, Workout};

/// The most exercises in a workout, and sets in an exercise.
pub const MAX_ENTRIES: usize = 100;
pub const MAX_SETS: usize = 100;
/// The most characters in a note.
pub const MAX_NOTE: usize = 4000;
