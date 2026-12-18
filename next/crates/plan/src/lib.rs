//! `fittin-plan`: training plan templates.
//!
//! * **Decoding is lenient.** Any 1.x template decodes; unknown fields are kept in `extra`
//!   maps and unknown enum strings are kept as `Unknown(..)`, so encoding returns every
//!   field the input had (see `tests/builtin_round_trip.rs`).
//! * **Validation is strict.** [`validate`] reports every problem with its workout, exercise
//!   and stage, so editors, imports, the agent and the server reject bad plans the same way.
//! * Ported from `lib/src/domain/models/training_plan.dart` and
//!   `lib/src/domain/template_validation.dart`.

pub mod builtin;
pub mod config;
pub mod lookup;
pub mod model;
pub mod program;
pub mod validate;
pub mod wire;

pub use config::{CompletionMetric, ExerciseConfig, StageConfig, TemplateConfig};
pub use model::*;
pub use validate::{ValidationIssue, validate};

/// Decodes a template from 1.x JSON text.
pub fn decode(json: &str) -> Result<PlanTemplate, DecodeError> {
    serde_json::from_str(json).map_err(DecodeError)
}

/// Encodes a template as JSON text in the 1.x wire format.
pub fn encode(template: &PlanTemplate) -> String {
    serde_json::to_string(template).expect("plan templates always serialize")
}

#[derive(Debug, thiserror::Error)]
#[error("plan template is not valid JSON for this format: {0}")]
pub struct DecodeError(#[source] serde_json::Error);
