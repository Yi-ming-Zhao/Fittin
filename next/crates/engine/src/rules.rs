//! Progression rules. Ported from `lib/src/domain/rule_engine.dart`.

use fittin_core::round_to_increment;
use fittin_plan::{ActionType, CompletionMetric, ProgressionRule, RuleAction, SetRole, Stage};

use crate::model::{ExerciseLog, TrainingState};

/// Evaluates a finished exercise against its stage and returns the next state.
///
/// Stages with a `completionMetric` judge the whole exercise (total or last-set reps);
/// other stages fall back to the classic per-set rule ([`evaluate_next_workout`]).
pub fn evaluate_stage(
    state: &TrainingState,
    log: &ExerciseLog,
    stage: &Stage,
    rounding_increment: f64,
) -> TrainingState {
    let Some(metric) = stage.engine_config.completion_metric() else {
        return evaluate_next_workout(state, log, &stage.rules);
    };
    let sets: Vec<_> = log.sets.iter().filter(|s| s.role == SetRole::Working).collect();
    let done: Vec<_> = sets.iter().filter(|s| s.is_completed && !s.is_skipped).collect();
    let Some(last_done) = done.last() else { return state.clone() };
    let prescribed: Vec<_> = stage.sets.iter().filter(|s| s.kind == SetRole::Working).collect();
    let threshold = match metric {
        CompletionMetric::LastWorkReps { threshold: Some(t) } if t > 0 => Some(t),
        CompletionMetric::LastWorkReps { .. } => return state.clone(),
        CompletionMetric::TotalWorkReps => None,
    };
    if prescribed.is_empty() {
        return state.clone();
    }
    let entered_load = stage.engine_config.requires_entered_load();
    let load = last_done.weight;
    if !load.is_finite() || load < 0.0 || (entered_load && load == 0.0) {
        return state.clone();
    }
    let proper = sets.iter().all(|s| s.quality_ok());
    let achieved = proper
        && match threshold {
            None => {
                done.iter().map(|s| s.completed_reps).sum::<i64>()
                    >= prescribed.iter().map(|s| s.target_reps).sum::<i64>()
            }
            Some(t) => {
                let last = sets.last().expect("done is non-empty, so sets is too");
                sets.len() == prescribed.len()
                    && last.is_completed
                    && !last.is_skipped
                    && last.completed_reps >= t
            }
        };
    if !achieved && entered_load && stage.rules.iter().all(|r| r.condition != "on_failure") {
        return state.clone();
    }
    let base = TrainingState { base_weight: load, ..state.clone() };
    match stage.rules.iter().find(|r| r.matches(!achieved)) {
        Some(rule) => {
            let next = apply_actions(&base, &rule.actions);
            TrainingState {
                base_weight: round_to_increment(next.base_weight, rounding_increment),
                ..next
            }
        }
        None => base,
    }
}

/// Classic rule: the exercise failed if any working set was not completed, was skipped,
/// failed the quality check, came up short on reps, or was harder than the target RPE.
pub fn evaluate_next_workout(
    state: &TrainingState,
    log: &ExerciseLog,
    rules: &[ProgressionRule],
) -> TrainingState {
    let has_failed = log.sets.iter().filter(|s| s.role == SetRole::Working).any(|s| {
        !s.is_completed
            || s.is_skipped
            || !s.quality_ok()
            || s.completed_reps < s.target_reps
            || matches!((s.completed_rpe, s.target_rpe), (Some(done), Some(target)) if done > target)
    });
    match rules.iter().find(|r| r.matches(has_failed)) {
        Some(rule) => apply_actions(state, &rule.actions),
        None => state.clone(),
    }
}

/// Applies actions in order. Unknown actions do nothing (validation reports them).
pub fn apply_actions(state: &TrainingState, actions: &[RuleAction]) -> TrainingState {
    let mut weight = state.base_weight;
    let mut stage = state.current_stage_id.clone();
    for action in actions {
        match action.action_type {
            ActionType::AddWeight => weight += action.amount.unwrap_or(0.0),
            ActionType::MultiplyWeight => weight *= action.multiplier.unwrap_or(1.0),
            ActionType::JumpToStage => {
                if let Some(target) = &action.target_stage_id {
                    stage.clone_from(target);
                }
            }
            ActionType::StayStage | ActionType::Unknown(_) => {}
        }
    }
    TrainingState { base_weight: weight, current_stage_id: stage, ..state.clone() }
}
