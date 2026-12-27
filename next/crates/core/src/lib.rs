//! `fittin-core`: the training maths every other crate builds on.
//!
//! Everything here is a pure function over plain values: no IO, no async, no allocation
//! on the hot paths. Modules ported from 1.x name their Dart file and behave like it.
//! [`weight`], [`rack`], [`equipment`] and [`gym`] are new in 2.0 (`openspec/changes/fittin-2-0`, design D4).

pub mod e1rm;
pub mod equipment;
pub mod gym;
pub mod load;
pub mod plates;
pub mod rack;
pub mod rounding;
pub mod rpe;
pub mod sleeve;
pub mod units;
pub mod unusual;
pub mod warmup;
pub mod weight;

pub use e1rm::{OneRepMaxFormula, estimate_one_rep_max, weight_for_reps};
pub use equipment::{Equipment, Listed, ListedError, Loads, NoStep, Row, Steps};
pub use gym::{Gym, GymDoc, GymError, How, Item, Kind};
pub use load::{OneRepMax, OutsideChart, Ratio, Rpe, Suggestion, TrainingMax, Why, WorkingLoad};
pub use plates::{PlateBreakdown, PlateCount, per_side_plate_changes, plate_breakdown};
pub use rack::{Loaded, Pick, PlateStock, Rack, RackError, Sides};
pub use rounding::round_to_increment;
pub use rpe::rpe_load_fraction;
pub use units::{KILOGRAMS_PER_POUND, LoadUnit, WeightUnit, convert_weight};
pub use unusual::{Unusual, unusual};
pub use warmup::{WarmUp, warm_ups};
pub use weight::{Mass, Weight};
