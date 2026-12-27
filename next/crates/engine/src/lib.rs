//! `fittin-engine`: turns a plan and the athlete's progress into today's session, and a
//! finished session into the next progress.
//!
//! Ported from `lib/src/domain/program_engine.dart`, `rule_engine.dart` and
//! `top_set_backoff.dart`. The public entry points are [`ProgramEngine::build_session`] and
//! [`ProgramEngine::conclude`]; everything else is a building block they share.
//!
//! [`run`] is the 2.0 engine, for programs of `fittin_plan::program`: there the state is
//! calculated from the workouts and is not ported from anything.
//!
//! [`year`] is a plan of dates: phases of training and days to recover.

pub mod backoff;
pub mod build;
pub mod engines;
pub mod model;
pub mod rules;
pub mod run;
pub mod token;
pub mod year;

pub use engines::{ConcludeResult, EngineError, ProgramEngine};
pub use model::*;
pub use token::schedule_token;
