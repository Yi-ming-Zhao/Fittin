//! Built-in plan catalog, embedded at build time from `assets/plans/`.
//! (At the switch these JSON files move into this crate.)

use crate::{DecodeError, EquipmentType, PlanTemplate, decode};

macro_rules! plan_file {
    ($file:literal) => {
        include_str!(concat!(env!("CARGO_MANIFEST_DIR"), "/../../../assets/plans/", $file))
    };
}

/// `(file name, JSON text)` for every built-in plan.
pub const BUILT_IN: [(&str, &str); 5] = [
    ("gzclp_4day_12week.json", plan_file!("gzclp_4day_12week.json")),
    ("jacked_and_tan_2_0.json", plan_file!("jacked_and_tan_2_0.json")),
    ("powerbuilding_4day_12week.json", plan_file!("powerbuilding_4day_12week.json")),
    ("shenshi_five_day_split.json", plan_file!("shenshi_five_day_split.json")),
    ("tsa_intermediate_approach_2_0.json", plan_file!("tsa_intermediate_approach_2_0.json")),
];

/// Decodes all built-in plans, completed the way the app loads them (see [`complete`]).
pub fn all() -> Result<Vec<PlanTemplate>, DecodeError> {
    BUILT_IN.iter().map(|(_, json)| decode(json).map(complete)).collect()
}

/// Fills in what the bundled files leave implicit, as 1.x does when it seeds them
/// (`_normalizeSeedTemplate` in `lib/src/data/seeds/seed_utils.dart`):
///
/// * a lift that looks like a barbell lift is marked `equipmentType: barbell`;
/// * a variation of a main lift (close-grip bench, Romanian deadlift, ...) follows that
///   lift's training max, unless the plan is based on 5-rep maxes.
pub fn complete(mut template: PlanTemplate) -> PlanTemplate {
    let five_rep_max = template.engine_config.uses_five_rep_max();
    let exercises = template
        .phases
        .iter_mut()
        .flat_map(|phase| &mut phase.workouts)
        .flat_map(|workout| &mut workout.exercises);
    for exercise in exercises {
        if exercise.is_barbell() {
            exercise.equipment_type = EquipmentType::Barbell;
        }
        if exercise.training_max_lift.is_none() && !five_rep_max {
            exercise.training_max_lift =
                inferred_training_max_lift(&exercise.exercise_id).map(str::to_owned);
        }
    }
    template
}

/// Whether the exercise is a variation of a main lift, by its catalog id.
pub(crate) fn is_variation(exercise_id: &str) -> bool {
    inferred_training_max_lift(exercise_id).is_some()
}

/// The main lift whose training max a variation follows (1.x `_inferTrainingMaxLift`).
fn inferred_training_max_lift(exercise_id: &str) -> Option<&'static str> {
    const BENCH_VARIATIONS: [&str; 5] = [
        "close_grip_bench_press",
        "pause_bench_press",
        "slingshot_bench_press",
        "incline_bench_press",
        "narrow_bench_press",
    ];
    let id = exercise_id.to_lowercase();
    if BENCH_VARIATIONS.contains(&id.as_str()) {
        Some("bench")
    } else if id.contains("front_squat") || id.contains("pause_squat") {
        Some("squat")
    } else if id.contains("romanian_deadlift") || id.contains("deficit_deadlift") {
        Some("deadlift")
    } else if id.contains("push_press") {
        Some("overhead_press")
    } else {
        None
    }
}
