//! `fittin-body`: what the lifter measures of their body.
//!
//! * [`Measurement`] is one time on the scale, with body fat and waist when they were
//!   measured too. Units are kept as they were entered.
//! * [`check`] says what is wrong with one.
//! * [`by_day`] and [`week`] are the trend: a body weighs a kilogram more or less from one
//!   day to the next, so a lifter goes by the average of seven days.
//! * [`CheckIn`] is how they slept and feel, and [`check_in`] says what is wrong with it.

mod check_in;
mod measurement;
mod trend;

pub use check_in::{
    BodyPart, CheckIn, CheckInWrong, MAX_WORDS, PrivateKind, Reading, Source, check_in, words,
};
pub use measurement::{Length, LengthUnit, MAX_NOTE, Measurement, Photo, Wrong, check};
pub use trend::{Day, Week, by_day, local_day, week};
