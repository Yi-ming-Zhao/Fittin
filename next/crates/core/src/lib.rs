//! `fittin-core`: the training maths every other crate builds on.
//!
//! Everything here is a pure function over plain values: no IO, no async, no allocation
//! on the hot paths. Behaviour matches the 1.x Dart code it replaces; each module names
//! the Dart file it was ported from so differences can be traced.

pub mod e1rm;
pub mod plates;
pub mod rounding;
pub mod rpe;
pub mod units;

pub use e1rm::{OneRepMaxFormula, estimate_one_rep_max};
pub use plates::{PlateBreakdown, PlateCount, per_side_plate_changes, plate_breakdown};
pub use rounding::round_to_increment;
pub use rpe::rpe_load_fraction;
pub use units::{KILOGRAMS_PER_POUND, LoadUnit, WeightUnit, convert_weight};
