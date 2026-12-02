//! The two program engines. Ported from `LinearProgramEngine`, `PeriodizedProgramEngine`
//! and `ProgramEngineDispatcher` in `program_engine.dart`.

use fittin_core::round_to_increment;
use fittin_plan::{EngineFamily, Exercise, PlanTemplate, Stage, Workout};

use crate::build::{build_exercise_session, exercise_log, recorded_groups};
use crate::model::{
    ExerciseLog, ProgramInstance, ProgramProgress, TrainingState, WorkoutSession, progress_keys,
};
use crate::rules::{evaluate_next_workout, evaluate_stage};
use crate::token::schedule_token;

/// Inputs that 1.x would have crashed on, reported as values instead.
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
pub enum EngineError {
    /// The instance has no progress state for an exercise slot in the workout.
    #[error("no training state for `{exercise_id}`")]
    MissingState { exercise_id: String },
    /// A session exercise is not in the template.
    #[error("exercise `{exercise_id}` is not in the plan")]
    UnknownExercise { exercise_id: String },
    /// A session workout is not in the template.
    #[error("workout `{workout_id}` is not in the plan")]
    UnknownWorkout { workout_id: String },
    /// The exercise has no stages.
    #[error("exercise `{exercise_id}` has no stages")]
    NoStages { exercise_id: String },
    /// A training-max lift is required but missing from the profile.
    #[error("missing training max for `{lift}`")]
    MissingTrainingMax { lift: String },
    /// The template has no workouts.
    #[error("the plan has no workouts")]
    EmptyTemplate,
    /// A periodized cycle length of zero.
    #[error("cycle length must be at least one week")]
    InvalidCycleLength,
}

/// Result of concluding a session.
#[derive(Debug, Clone, PartialEq)]
pub struct ConcludeResult {
    pub next_workout_index: usize,
    pub updated_states: Vec<TrainingState>,
    /// One log per performed movement (substitutions split an exercise into several).
    pub logs: Vec<ExerciseLog>,
    pub updated_engine_state: ProgramProgress,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum ProgramEngine {
    /// Base weights carry forward and change through progression rules (GZCLP, linear plans).
    Linear,
    /// Each stage is a fixed week computed from the training max (Jacked & Tan, TSA, ...).
    Periodized,
}

impl ProgramEngine {
    /// Same dispatch as 1.x: only `periodized_tm` is periodized; everything else is linear.
    pub fn for_family(family: &EngineFamily) -> Self {
        match family {
            EngineFamily::PeriodizedTm => Self::Periodized,
            _ => Self::Linear,
        }
    }

    pub fn for_template(template: &PlanTemplate) -> Self {
        Self::for_family(&template.engine_family)
    }

    /// Builds the session for `workout` from the instance's current progress.
    pub fn build_session(
        self,
        template: &PlanTemplate,
        instance: &ProgramInstance,
        workout: &Workout,
    ) -> Result<WorkoutSession, EngineError> {
        let states = instance.state_by_exercise_id();
        let retest = match self {
            Self::Linear => scheduled_retest_stage(template, instance, workout),
            Self::Periodized => None,
        };
        let mut exercises = Vec::with_capacity(workout.exercises.len());
        for exercise in &workout.exercises {
            if let Some(stage_id) = retest {
                if !exercise.stages.iter().any(|s| s.id == stage_id) {
                    continue;
                }
            }
            let state = *states
                .get(exercise.id.as_str())
                .ok_or_else(|| EngineError::MissingState { exercise_id: exercise.id.clone() })?;
            let stage_id = retest.unwrap_or(&state.current_stage_id);
            let stage = stage(exercise, stage_id)?;
            let base_weight = match (self, retest) {
                (Self::Linear, Some(_)) => 0.0,
                (Self::Linear, None) => state.base_weight,
                (Self::Periodized, _) => match &exercise.training_max_lift {
                    None => state.base_weight,
                    Some(_) => stage_base_weight(exercise, stage, instance)?,
                },
            };
            exercises.push(build_exercise_session(exercise, stage, base_weight));
        }
        Ok(WorkoutSession {
            instance_id: instance.instance_id.clone(),
            template_id: template.id.clone(),
            workout_id: workout.id.clone(),
            schedule_token: schedule_token(instance),
            workout_name: workout.name.clone(),
            day_label: workout.day_label.clone(),
            estimated_duration_minutes: workout.estimated_duration_minutes,
            exercises,
            started_at: None,
            prescription: None,
            rest_ends_at: None,
            paused_rest_seconds: None,
            auto_rest: true,
            last_resolution: None,
            current_exercise_index: 0,
            extra: Default::default(),
        })
    }

    /// Evaluates a finished session and returns the next program progress.
    pub fn conclude(
        self,
        template: &PlanTemplate,
        instance: &ProgramInstance,
        session: &WorkoutSession,
    ) -> Result<ConcludeResult, EngineError> {
        let workout_count = template.workout_count();
        if workout_count == 0 {
            return Err(EngineError::EmptyTemplate);
        }
        let states = instance.state_by_exercise_id();
        let mut updated = instance.states.clone();
        let mut logs = Vec::new();
        let retest = match self {
            Self::Linear => {
                let workout = template.find_workout(&session.workout_id).ok_or_else(|| {
                    EngineError::UnknownWorkout { workout_id: session.workout_id.clone() }
                })?;
                scheduled_retest_stage(template, instance, workout)
            }
            Self::Periodized => None,
        };

        for ex_session in &session.exercises {
            let current = *states
                .get(ex_session.id.as_str())
                .ok_or_else(|| EngineError::MissingState { exercise_id: ex_session.id.clone() })?;
            let exercise = template.find_exercise(&ex_session.id).ok_or_else(|| {
                EngineError::UnknownExercise { exercise_id: ex_session.id.clone() }
            })?;

            let next = match self {
                Self::Linear => {
                    let scheduled = match retest {
                        None => current.clone(),
                        Some(id) => TrainingState {
                            current_stage_id: id.to_owned(),
                            base_weight: 0.0,
                            ..current.clone()
                        },
                    };
                    let stage = stage(exercise, &scheduled.current_stage_id)?;
                    let log =
                        exercise_log(&scheduled.current_stage_id, ex_session, &ex_session.sets);
                    push_group_logs(&mut logs, &log.stage_id, ex_session);
                    if ex_session.is_substituted {
                        current.clone()
                    } else if stage.rules.is_empty() {
                        scheduled
                    } else {
                        evaluate_stage(&scheduled, &log, stage, exercise.rounding_increment)
                    }
                }
                Self::Periodized => {
                    let current_stage = stage(exercise, &current.current_stage_id)?;
                    // Dart `indexOf` compares stages by value.
                    let index = exercise
                        .stages
                        .iter()
                        .position(|s| s == current_stage)
                        .expect("stage comes from this exercise");
                    let next_stage = &exercise.stages[(index + 1).min(exercise.stages.len() - 1)];
                    let log = exercise_log(&current.current_stage_id, ex_session, &ex_session.sets);
                    push_group_logs(&mut logs, &log.stage_id, ex_session);
                    let progressed = if current_stage.rules.is_empty() || ex_session.is_substituted
                    {
                        current.clone()
                    } else {
                        evaluate_next_workout(current, &log, &current_stage.rules)
                    };
                    let base_weight = match &exercise.training_max_lift {
                        None => progressed.base_weight,
                        Some(_) => stage_base_weight(exercise, next_stage, instance)?,
                    };
                    TrainingState {
                        base_weight,
                        current_stage_id: next_stage.id.clone(),
                        ..current.clone()
                    }
                }
            };

            let mut history = current.history.clone();
            history.push(session.workout_id.clone());
            if let Some(slot) = updated.iter_mut().find(|s| s.exercise_id == current.exercise_id) {
                *slot = TrainingState { history, ..next };
            }
        }

        let mut progress = instance.engine_state.clone();
        if self == Self::Periodized {
            let raw_week = progress.current_week_index().unwrap_or(0);
            let completed_week = instance.current_workout_index + 1 == workout_count;
            let next_week = if completed_week { raw_week + 1 } else { raw_week };
            let cycle = match progress.cycle_length_weeks() {
                Some(weeks) => weeks,
                None => template
                    .workout_by_index(0)
                    .and_then(|w| w.exercises.first())
                    .map(|e| e.stages.len() as i64)
                    .ok_or(EngineError::EmptyTemplate)?,
            };
            if cycle == 0 {
                return Err(EngineError::InvalidCycleLength);
            }
            progress.set(progress_keys::CURRENT_WEEK_INDEX, next_week);
            // Dart `~/` truncates toward zero, like Rust `/` on integers.
            progress.set(progress_keys::CURRENT_BLOCK_INDEX, next_week / cycle);
            progress.set(progress_keys::CYCLE_LENGTH_WEEKS, cycle);
        }

        Ok(ConcludeResult {
            next_workout_index: (instance.current_workout_index + 1) % workout_count,
            updated_states: updated,
            logs,
            updated_engine_state: progress,
        })
    }
}

fn push_group_logs(logs: &mut Vec<ExerciseLog>, stage_id: &str, session: &crate::ExerciseSession) {
    logs.extend(recorded_groups(session).iter().map(|g| exercise_log(stage_id, g, &g.sets)));
}

fn stage<'a>(exercise: &'a Exercise, stage_id: &str) -> Result<&'a Stage, EngineError> {
    exercise
        .stage_by_id(stage_id)
        .ok_or_else(|| EngineError::NoStages { exercise_id: exercise.id.clone() })
}

/// Base weight for a stage from the training max, or the exercise's starting weight when
/// the plan has no training maxes yet.
fn stage_base_weight(
    exercise: &Exercise,
    stage: &Stage,
    instance: &ProgramInstance,
) -> Result<f64, EngineError> {
    let Some(lift) = &exercise.training_max_lift else { return Ok(exercise.initial_base_weight) };
    if instance.training_max_profile.is_empty() {
        return Ok(exercise.initial_base_weight);
    }
    let tm = instance
        .training_max_profile
        .get(lift)
        .ok_or_else(|| EngineError::MissingTrainingMax { lift: lift.clone() })?;
    Ok(round_to_increment(
        tm * exercise.training_max_multiplier * stage.base_percent,
        exercise.rounding_increment,
    ))
}

/// GZCLP retest week: on the last microcycle of each cycle (workbook schedule v1), the
/// workout runs only exercises that have the retest stage, starting from a zero load.
pub fn scheduled_retest_stage<'t>(
    template: &'t PlanTemplate,
    instance: &ProgramInstance,
    workout: &Workout,
) -> Option<&'t str> {
    let id = template.engine_config.retest_week_stage()?;
    let weeks = template.engine_config.cycle_length_weeks()?;
    if !instance.engine_state.uses_workbook_schedule_v1()
        || weeks < 1
        || !workout.exercises.iter().any(|e| e.stages.iter().any(|s| s.id == id))
    {
        return None;
    }
    let rotation = instance.engine_state.microcycle_generation();
    (rotation.rem_euclid(weeks + 1) == weeks).then_some(id)
}
