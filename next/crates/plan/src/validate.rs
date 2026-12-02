//! Template validation. A port of `lib/src/domain/template_validation.dart` (same checks and
//! the same messages) plus one addition: unknown rule conditions are reported instead of
//! silently never matching.

use std::collections::HashSet;

use crate::model::{ActionType, PlanTemplate, SetRole, SetType};

/// One problem, located as precisely as the check allows.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ValidationIssue {
    pub message: String,
    pub workout_id: Option<String>,
    pub exercise_id: Option<String>,
    pub stage_id: Option<String>,
}

fn label<'a>(name: &'a str, id: &'a str) -> &'a str {
    if name.trim().is_empty() { id } else { name }
}

/// Returns every problem found; an empty list means the template is valid.
pub fn validate(template: &PlanTemplate) -> Vec<ValidationIssue> {
    let mut issues = Vec::new();
    let mut at: (Option<&str>, Option<&str>, Option<&str>) = (None, None, None);
    let mut add = |at: (Option<&str>, Option<&str>, Option<&str>), message: String| {
        issues.push(ValidationIssue {
            message,
            workout_id: at.0.map(str::to_owned),
            exercise_id: at.1.map(str::to_owned),
            stage_id: at.2.map(str::to_owned),
        });
    };

    if template.name.trim().is_empty() {
        add(at, "Template name is required.".into());
    }
    if !template.schedule_mode.is_known() {
        add(at, "Template schedule mode is invalid.".into());
    }
    if template.phases.is_empty() || template.workout_count() == 0 {
        add(at, "At least one workout is required.".into());
        return issues;
    }

    for workout in template.workouts() {
        at = (Some(&workout.id), None, None);
        let w = label(&workout.name, &workout.id);
        if workout.name.trim().is_empty() {
            add(at, format!("Workout \"{w}\" must have a name."));
        }
        if workout.exercises.is_empty() {
            add(at, format!("Workout \"{w}\" must contain at least one exercise."));
        }

        for exercise in &workout.exercises {
            at = (Some(&workout.id), Some(&exercise.id), None);
            let e = label(&exercise.name, &exercise.id);
            if exercise.name.trim().is_empty() {
                add(at, format!("Exercise \"{e}\" must have a name."));
            }
            if !exercise.load_unit.is_known() {
                add(at, format!("Exercise \"{e}\" uses an unsupported load unit."));
            }
            if exercise.stages.is_empty() {
                add(at, format!("Exercise \"{e}\" must contain at least one stage."));
                continue;
            }

            let stage_ids: HashSet<&str> = exercise.stages.iter().map(|s| s.id.as_str()).collect();
            for stage in &exercise.stages {
                at = (Some(&workout.id), Some(&exercise.id), Some(&stage.id));
                let s = label(&stage.name, &stage.id);
                let here = format!("Stage \"{s}\" in exercise \"{e}\"");
                if stage.name.trim().is_empty() {
                    add(at, format!("{here} must have a name."));
                }
                if stage.sets.is_empty() {
                    add(at, format!("{here} must contain sets."));
                    continue;
                }
                if !stage.sets.iter().any(|set| set.kind == SetRole::Working) {
                    add(at, format!("{here} must contain at least one working set."));
                }
                for set in &stage.sets {
                    let resolved = set.resolved_set_type();
                    if set.target_reps <= 0 {
                        add(at, format!("{here} has a set with invalid reps."));
                    }
                    if set.intensity <= 0.0 {
                        add(at, format!("{here} has a set with invalid intensity."));
                    }
                    if !set.kind.is_known() {
                        add(at, format!("{here} has a set with invalid role."));
                    }
                    if !resolved.is_known() {
                        add(at, format!("{here} has a set with invalid type."));
                    }
                    if set.kind == SetRole::Warmup && resolved != SetType::WarmupSet {
                        add(at, format!("{here} has a warmup set with an invalid set type."));
                    }
                    if set.kind == SetRole::Working && resolved == SetType::WarmupSet {
                        add(at, format!("{here} has a working set marked as warmup."));
                    }
                }
                for rule in &stage.rules {
                    if rule.condition().is_none() {
                        add(
                            at,
                            format!("{here} uses unsupported condition \"{}\".", rule.condition),
                        );
                    }
                    for action in &rule.actions {
                        if !action.action_type.is_known() {
                            add(
                                at,
                                format!(
                                    "{here} uses unsupported action \"{}\".",
                                    action.action_type.as_wire()
                                ),
                            );
                        }
                        if action.action_type == ActionType::JumpToStage
                            && !action
                                .target_stage_id
                                .as_deref()
                                .is_some_and(|id| stage_ids.contains(id))
                        {
                            add(at, format!("{here} jumps to an unknown stage."));
                        }
                    }
                }
            }
        }
    }
    issues
}
