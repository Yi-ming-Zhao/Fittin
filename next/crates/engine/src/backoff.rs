//! Top-set back-off (`88-90/v1`). Ported from `lib/src/domain/top_set_backoff.dart`.
//!
//! After the first (top) set, back-off sets use 88 % of the top-set load when the athlete
//! rated it RPE 9 or harder, otherwise 90 %, rounded to the exercise's increment.
//!
//! The rule reads the plan snapshot saved in the session (`prescription.workout`), not the
//! live template, so editing a plan mid-workout cannot change the suggestion. Only this
//! named, versioned rule exists; no user expression is evaluated.

use serde_json::Value;

use crate::model::{EffortSource, ExerciseSession, TechnicalStandard, WorkoutSession};

/// The back-off load suggested after set `index` of `exercise`, or `None` when the rule
/// does not apply.
pub fn top_set_backoff(
    workout: &WorkoutSession,
    exercise: &ExerciseSession,
    index: usize,
) -> Option<f64> {
    let day = workout.prescription.as_ref()?.get("workout")?.as_object()?;
    let snapshot_exercises = day.get("exercises")?.as_array()?;
    if index != 0 || exercise.is_substituted {
        return None;
    }
    let set = exercise.sets.get(index)?;
    let rpe = set.completed_rpe?;
    if set.weight <= 0.0
        || set.effort_source != Some(EffortSource::SelfReported)
        || set.outcome.is_some()
        || set.technical_standard == Some(TechnicalStandard::NotMet)
    {
        return None;
    }
    let by_id = |items: &'_ [Value], id: &str| {
        items
            .iter()
            .filter_map(Value::as_object)
            .find(|m| m.get("id").and_then(Value::as_str) == Some(id))
            .cloned()
    };
    let ex = by_id(snapshot_exercises, &exercise.id)?;
    let stage = by_id(ex.get("stages")?.as_array()?, &exercise.stage_id);
    let config = stage.as_ref()?.get("engineConfig")?.as_object()?;
    if config.get("topSetBackoff").and_then(Value::as_str) != Some("88-90/v1") {
        return None;
    }
    let increment = ex.get("roundingIncrement")?.as_f64()?;
    if !increment.is_finite() || increment <= 0.0 {
        return None;
    }
    let fraction = if rpe >= 9.0 { 0.88 } else { 0.90 };
    Some((set.weight * fraction / increment).round() * increment)
}
