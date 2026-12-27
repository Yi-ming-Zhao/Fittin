//! `fittin-library`: what is known about an exercise.
//!
//! * [`built_in`]: the exercises that come with the app, from 1.x
//!   (`assets/exercises/exercise_library.v1.json`), and the places in a program where the
//!   lifter chooses the exercise.
//! * [`Exercise`] is one exercise: its names in both languages, in full and short, what moves it, what it is
//!   loaded with and what the number on it means, the muscles, how it is done.
//! * [`check`] says what is wrong with an exercise the lifter made.
//! * [`Library`] is both together. It finds an exercise by the ids and names that programs
//!   and old workouts have for it, and searches.
//!
//! Nothing here reads or writes anything: the lifter's own exercises are given to it.

mod built_in;
mod check;
mod exercise;
mod library;
mod loading;
mod short_names;
mod words;

pub use built_in::{Choice, built_in, choices};
pub use check::{MAX_ALIASES, MAX_NAME, MAX_STEP, MAX_TAG, MAX_TAGS, MAX_TECHNIQUES, Wrong, check};
pub use exercise::{Execution, Exercise, Family, Muscles, Names, Origin, RatioPrior};
pub use library::{Filter, Fit, Found, Library, key};
pub use loading::Loading;
pub use words::{
    Grip, Laterality, LoadMeaning, Measurement, Movement, Muscle, Position, Technique, Variation,
    kind_labels,
};
