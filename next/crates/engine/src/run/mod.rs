//! Running a 2.0 program: its state is calculated, never stored as the truth
//! (`openspec/changes/fittin-2-0`, design D2).
//!
//! ```text
//! state = checkpoint  +  events in order (completed workouts and the lifter's changes)
//! ```
//!
//! * [`start`] turns a [`Checkpoint`] into the first [`State`]; [`apply`] folds one
//!   [`Event`] into it; [`replay`] does both for a whole run and keeps what each event did.
//! * [`plan_day`] turns a state and a day of the program into the sets and weights to
//!   suggest, each with its explanation.
//! * [`import`] makes the program and checkpoint of a 1.x plan that is in progress.
//! * [`differences`] compares two states, for "this is what correcting that old set would
//!   change", and [`keep`] gives the changes that hold on to the old values.
//!
//! Nothing here fails or panics, whatever the program and events are: a workout for a day
//! that does not exist, a change to a lift that is not there, or a program that was never
//! checked are answered with [`Effect::Ignored`] or with nothing.
//!
//! The 1.x engine in the rest of this crate stays for comparing with 1.x and for
//! converting plans that are in progress.

mod day;
mod diff;
mod import;
mod lookup;
mod replay;
mod rules;
mod state;

pub use day::{Gym, Missing, NoRack, PlannedDay, PlannedSet, PlannedSlot, Target, plan_day};
pub use diff::{Difference, differences, keep};
pub use import::{Imported, import};
pub use lookup::{Max, max_of, next_day, working_weight};
pub use replay::{Replay, apply, replay, start};
pub use state::{
    Change, Checkpoint, DayRef, Effect, Event, Ignored, Moved, Performed, PlannedCopy, Proposal,
    ProposalId, SetDone, SlotDone, State, TrackAt, TrackState, WeekRef, Workout,
};
