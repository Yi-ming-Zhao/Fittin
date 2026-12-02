//! Read helpers over a template. Ported from the extensions in `training_plan.dart`.

use fittin_core::LoadUnit;

use crate::model::{
    EngineFamily, EquipmentType, Exercise, PlanTemplate, ProgressionRule, ScheduleMode,
    SetDefinition, SetRole, SetType, Stage, Workout,
};

/// Typed reading of a rule's `condition` text.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Condition {
    OnSuccess,
    OnFailure,
}

impl Condition {
    /// Canonical wire strings.
    pub const fn as_wire(self) -> &'static str {
        match self {
            Self::OnSuccess => "on_success",
            Self::OnFailure => "on_failure",
        }
    }
}

impl ProgressionRule {
    /// Whether this rule fires, given whether the exercise failed. Same matching as 1.x
    /// `RuleEngine._conditionMatches`, including the legacy `${failed_sets}` forms.
    pub fn matches(&self, has_failed: bool) -> bool {
        let c = self.condition.as_str();
        (c == "on_failure" && has_failed)
            || (c == "on_success" && !has_failed)
            || (c.contains("${failed_sets} == 0") && !has_failed)
            || (c.contains("${failed_sets} > 0") && has_failed)
    }

    /// The condition as a typed value, or `None` when the text is not a supported form.
    pub fn condition(&self) -> Option<Condition> {
        match self.condition.trim() {
            "on_success" | "${failed_sets} == 0" => Some(Condition::OnSuccess),
            "on_failure" | "${failed_sets} > 0" => Some(Condition::OnFailure),
            _ => None,
        }
    }
}

impl PlanTemplate {
    /// All workouts across phases, in order.
    pub fn workouts(&self) -> impl Iterator<Item = &Workout> {
        self.phases.iter().flat_map(|p| p.workouts.iter())
    }

    pub fn workout_count(&self) -> usize {
        self.phases.iter().map(|p| p.workouts.len()).sum()
    }

    /// Workout at `index`, wrapping around the plan like 1.x `workoutByIndex`.
    pub fn workout_by_index(&self, index: usize) -> Option<&Workout> {
        let n = self.workout_count();
        if n == 0 { None } else { self.workouts().nth(index % n) }
    }

    pub fn find_workout(&self, workout_id: &str) -> Option<&Workout> {
        self.workouts().find(|w| w.id == workout_id)
    }

    pub fn index_of_workout(&self, workout_id: &str) -> Option<usize> {
        self.workouts().position(|w| w.id == workout_id)
    }

    /// First exercise slot with this id in any workout.
    pub fn find_exercise(&self, exercise_slot_id: &str) -> Option<&Exercise> {
        self.workouts().flat_map(|w| w.exercises.iter()).find(|e| e.id == exercise_slot_id)
    }

    /// Workouts in the first phase that has any.
    pub fn workouts_per_cycle_week(&self) -> Option<usize> {
        self.phases.iter().map(|p| p.workouts.len()).find(|&n| n > 0)
    }

    pub fn display_name<'a>(&'a self, locale: &str) -> &'a str {
        self.localized_name.get(locale).map_or(&self.name, String::as_str)
    }

    pub fn display_description<'a>(&'a self, locale: &str) -> &'a str {
        self.localized_description.get(locale).map_or(&self.description, String::as_str)
    }

    /// `legacy` resolves by engine family: periodized_tm → periodized, else linear.
    pub fn resolved_schedule_mode(&self) -> ScheduleMode {
        match &self.schedule_mode {
            ScheduleMode::Legacy => match self.engine_family {
                EngineFamily::PeriodizedTm => ScheduleMode::Periodized,
                _ => ScheduleMode::Linear,
            },
            other => other.clone(),
        }
    }

    pub fn is_periodized(&self) -> bool {
        self.resolved_schedule_mode() == ScheduleMode::Periodized
    }
}

impl Workout {
    pub fn display_name<'a>(&'a self, locale: &str) -> &'a str {
        self.localized_name.get(locale).map_or(&self.name, String::as_str)
    }
    pub fn display_day_label<'a>(&'a self, locale: &str) -> &'a str {
        self.localized_day_label.get(locale).map_or(&self.day_label, String::as_str)
    }
}

impl Exercise {
    pub fn display_name<'a>(&'a self, locale: &str) -> &'a str {
        self.localized_name.get(locale).map_or(&self.name, String::as_str)
    }

    /// Stage by id, falling back to the first stage as 1.x does.
    pub fn stage_by_id(&self, stage_id: &str) -> Option<&Stage> {
        self.stages.iter().find(|s| s.id == stage_id).or_else(|| self.stages.first())
    }

    pub fn stage_index(&self, stage_id: &str) -> Option<usize> {
        self.stages.iter().position(|s| s.id == stage_id)
    }

    /// Physical or special load unit; `None` for unknown legacy values.
    pub fn load_unit(&self) -> Option<LoadUnit> {
        self.load_unit.known()
    }

    pub fn uses_percent_1rm(&self) -> bool {
        self.load_unit() == Some(LoadUnit::Percent1rm)
    }

    /// Unit shown in a session: physical loads in kg, special units as themselves.
    pub fn session_display_unit(&self) -> LoadUnit {
        self.load_unit().map_or(LoadUnit::Kg, LoadUnit::session_display_unit)
    }

    /// Whether to show a plate breakdown. Same heuristic as 1.x `isBarbell`.
    pub fn is_barbell(&self) -> bool {
        match self.equipment_type {
            EquipmentType::Barbell => return true,
            EquipmentType::General => {}
            _ => return false,
        }
        let descriptor =
            format!("{} {}", self.exercise_id.to_lowercase(), self.name.to_lowercase());
        if ["dumbbell", "machine", "cable", "pulldown"].iter().any(|w| descriptor.contains(w)) {
            return false;
        }
        const BARBELL: [&str; 14] = [
            "barbell",
            "bench_press",
            "close_grip_bench_press",
            "pause_bench_press",
            "slingshot_bench_press",
            "overhead_press",
            "push_press",
            "deadlift",
            "squat",
            "front_squat",
            "rdl",
            "romanian_deadlift",
            "good_morning",
            "barbell_row",
        ];
        BARBELL.iter().any(|p| descriptor.contains(p))
    }
}

impl SetDefinition {
    /// The set type, inferring it from `kind` and `isAmrap` when `setType` is empty.
    pub fn resolved_set_type(&self) -> SetType {
        match &self.set_type {
            SetType::Unset => match (&self.kind, self.is_amrap) {
                (SetRole::Warmup, _) => SetType::WarmupSet,
                (_, true) => SetType::AmrapSet,
                _ => SetType::StraightSet,
            },
            other => other.clone(),
        }
    }

    pub fn is_working(&self) -> bool {
        self.kind == SetRole::Working
    }
}
