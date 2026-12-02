//! Building session exercises and sets from template stages. Ported from
//! `_buildExerciseSession`, `_buildSessionSet`, `resolveSetIntensity` and
//! `_exerciseLogFromSession` in `program_engine.dart`.

use fittin_core::{round_to_increment, rpe_load_fraction};
use fittin_plan::{Exercise, SetDefinition, Stage};

use crate::model::{ExerciseLog, ExerciseSession, SessionSet, SetLog, TrainingState};

/// Fraction of the base weight for a set. A target RPE with intensity 1.0 or ~0 means
/// "load from the RPE table"; otherwise `intensity` is used directly.
pub fn resolve_set_intensity(set: &SetDefinition) -> f64 {
    match set.target_rpe {
        Some(rpe) if set.intensity <= 0.001 || set.intensity == 1.0 => {
            rpe_load_fraction(set.target_reps, rpe)
        }
        _ => set.intensity,
    }
}

/// The stage the state points at, falling back to the first stage like 1.x.
pub fn stage_for<'a>(exercise: &'a Exercise, state: &TrainingState) -> Option<&'a Stage> {
    exercise.stage_by_id(&state.current_stage_id)
}

pub fn build_exercise_session(
    exercise: &Exercise,
    stage: &Stage,
    base_weight: f64,
) -> ExerciseSession {
    let fixed_base = stage.engine_config.uses_fixed_base();
    ExerciseSession {
        id: exercise.id.clone(),
        exercise_id: exercise.exercise_id.clone(),
        exercise_name: exercise.name.clone(),
        tier: exercise.tier.as_wire().to_owned(),
        rest_seconds: exercise.rest_seconds,
        stage_id: stage.id.clone(),
        display_load_unit: exercise.session_display_unit().as_str().to_owned(),
        shows_plate_breakdown: exercise.is_barbell(),
        is_substituted: false,
        original_exercise_id: None,
        current_set_index: 0,
        sets: stage
            .sets
            .iter()
            .enumerate()
            .map(|(i, def)| {
                let fraction = if fixed_base { def.intensity } else { resolve_set_intensity(def) };
                let target =
                    round_to_increment(base_weight * fraction, exercise.rounding_increment);
                SessionSet {
                    id: format!("{}-{i}", exercise.id),
                    role: def.kind.clone(),
                    target_reps: def.target_reps,
                    completed_reps: def.target_reps,
                    target_weight: target,
                    weight: target,
                    target_rpe: def.target_rpe,
                    completed_rpe: None,
                    drop_targets: def.drop_targets.clone(),
                    drop_actuals: Vec::new(),
                    effort_source: None,
                    outcome: None,
                    reps_in_reserve: None,
                    technical_standard: None,
                    note: None,
                    recorded_at: None,
                    equipment_context: String::new(),
                    performed_exercise_id: None,
                    performed_exercise_name: None,
                    performed_unit: None,
                    is_amrap: def.is_amrap,
                    is_completed: false,
                    is_skipped: false,
                    extra: Default::default(),
                }
            })
            .collect(),
        extra: Default::default(),
    }
}

/// The log for an exercise (or a group of its sets) under `stage_id`.
pub fn exercise_log(stage_id: &str, session: &ExerciseSession, sets: &[SessionSet]) -> ExerciseLog {
    ExerciseLog {
        exercise_id: session.id.clone(),
        exercise_definition_id: session.exercise_id.clone(),
        exercise_name: session.exercise_name.clone(),
        stage_id: stage_id.to_owned(),
        display_load_unit: session.display_load_unit.clone(),
        sets: sets
            .iter()
            .map(|s| SetLog {
                id: Some(s.id.clone()),
                role: s.role.clone(),
                target_reps: s.target_reps,
                completed_reps: s.completed_reps,
                target_weight: s.target_weight,
                weight: s.weight,
                target_rpe: s.target_rpe,
                completed_rpe: s.completed_rpe,
                drop_targets: s.drop_targets.clone(),
                drop_actuals: s.drop_actuals.clone(),
                effort_source: s.effort_source.clone(),
                outcome: s.outcome.clone(),
                reps_in_reserve: s.reps_in_reserve,
                technical_standard: s.technical_standard.clone(),
                note: s.note.clone(),
                recorded_at: s.recorded_at.clone(),
                equipment_context: s.equipment_context.clone(),
                is_amrap: s.is_amrap,
                is_completed: s.is_completed,
                is_skipped: s.is_skipped,
                extra: Default::default(),
            })
            .collect(),
        extra: Default::default(),
    }
}

/// Splits an exercise into runs of sets performed as the same movement and unit
/// (in-session substitutions), like 1.x `recordedGroups`.
pub fn recorded_groups(session: &ExerciseSession) -> Vec<ExerciseSession> {
    let identity = |s: &SessionSet| {
        (
            s.performed_exercise_id.clone().unwrap_or_else(|| session.exercise_id.clone()),
            s.performed_exercise_id
                .as_ref()
                .and(s.performed_unit.clone())
                .unwrap_or_else(|| session.display_load_unit.clone()),
        )
    };
    let mut groups: Vec<ExerciseSession> = Vec::new();
    let mut start = 0;
    while start < session.sets.len() {
        let key = identity(&session.sets[start]);
        let mut end = start + 1;
        while end < session.sets.len() && identity(&session.sets[end]) == key {
            end += 1;
        }
        let first = &session.sets[start];
        let mut group = session.clone();
        if let Some(performed) = &first.performed_exercise_id {
            group.exercise_id.clone_from(performed);
            if let Some(name) = &first.performed_exercise_name {
                group.exercise_name.clone_from(name);
            }
            if let Some(unit) = &first.performed_unit {
                group.display_load_unit.clone_from(unit);
            }
        }
        group.sets = session.sets[start..end].to_vec();
        group.current_set_index = 0;
        groups.push(group);
        start = end;
    }
    groups
}
