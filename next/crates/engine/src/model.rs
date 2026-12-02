//! Engine inputs and outputs. JSON field names match 1.x (`TrainingState`,
//! `StoredTrainingInstance`, `WorkoutSessionState`, `ExerciseLog`, `SetLog`) so 1.x drafts,
//! instances and logs decode unchanged. Timestamps stay as the ISO text 1.x wrote; the store
//! converts them at its boundary.

use std::collections::BTreeMap;

use fittin_plan::model::decode_drop_segments;
use fittin_plan::{DropSegment, Extra, SetRole, wire_enum};
use serde::{Deserialize, Serialize};
use serde_json::{Map, Value};

wire_enum! {
    /// How a set ended, when the athlete says it did not simply go as planned.
    SetOutcome {
        Completed = "completed",
        Failed = "failed",
        Missed = "missed",
        Partial = "partial",
        Assisted = "assisted",
    }
}

wire_enum! {
    /// Whether the rep met the competition standard (depth, pause, lockout).
    TechnicalStandard { Met = "met", NotMet = "not-met" }
}

wire_enum! {
    /// Where a recorded RPE came from.
    EffortSource { SelfReported = "self", Auto = "auto" }
}

/// Progress of one exercise slot through its stages.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct TrainingState {
    pub workout_id: String,
    /// The exercise *slot* id in the template (not the movement id).
    pub exercise_id: String,
    pub exercise_name: String,
    pub base_weight: f64,
    pub current_stage_id: String,
    #[serde(default)]
    pub history: Vec<String>,
}

/// Training max per canonical lift (`squat`, `bench`, `deadlift`, `overhead_press`, ...).
pub type TrainingMaxProfile = BTreeMap<String, f64>;

/// Program-wide progress (`engineState` in 1.x). Stored as the original JSON object so keys
/// owned by other features (`lifecycle`, `personalAnnualCalendar`, `planStartLoadReviewV1`,
/// ...) round-trip; read through the typed accessors.
#[derive(Debug, Clone, Default, PartialEq, Serialize, Deserialize)]
#[serde(transparent)]
pub struct ProgramProgress(pub Map<String, Value>);

pub mod progress_keys {
    pub const CURRENT_WEEK_INDEX: &str = "currentWeekIndex";
    pub const CURRENT_BLOCK_INDEX: &str = "currentBlockIndex";
    pub const CYCLE_LENGTH_WEEKS: &str = "cycleLengthWeeks";
    pub const MICROCYCLE_ORDER: &str = "microcycleOrder";
    pub const MICROCYCLE_GENERATION: &str = "microcycleGeneration";
    pub const WORKBOOK_SCHEDULE_VERSION: &str = "workbookScheduleVersion";
    pub const RELEASED_WORKOUT_QUEUE: &str = "releasedWorkoutQueue";
    pub const PLAN_START_LOAD_REVIEW: &str = "planStartLoadReviewV1";
    /// Keys excluded from the schedule token (they do not change what today's session is).
    pub const NOT_IN_TOKEN: [&str; 4] =
        [PLAN_START_LOAD_REVIEW, "lifecycle", "restartedAs", "personalAnnualCalendar"];
}

impl ProgramProgress {
    /// Dart `(x as num?)?.toInt()`: any JSON number, truncated toward zero.
    fn number(&self, key: &str) -> Option<i64> {
        self.0.get(key).and_then(Value::as_f64).map(|v| v.trunc() as i64)
    }
    pub fn current_week_index(&self) -> Option<i64> {
        self.number(progress_keys::CURRENT_WEEK_INDEX)
    }
    pub fn cycle_length_weeks(&self) -> Option<i64> {
        self.number(progress_keys::CYCLE_LENGTH_WEEKS)
    }
    pub fn microcycle_generation(&self) -> i64 {
        self.number(progress_keys::MICROCYCLE_GENERATION).unwrap_or(0)
    }
    /// The GZCLP workbook schedule (version 1) is active. Dart `== 1` also accepts `1.0`.
    pub fn uses_workbook_schedule_v1(&self) -> bool {
        self.0.get(progress_keys::WORKBOOK_SCHEDULE_VERSION).and_then(Value::as_f64) == Some(1.0)
    }
    pub fn set(&mut self, key: &str, value: impl Into<Value>) {
        self.0.insert(key.to_owned(), value.into());
    }
}

/// An athlete's running copy of a plan (`StoredTrainingInstance` without storage metadata).
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct ProgramInstance {
    pub instance_id: String,
    pub template_id: String,
    pub current_workout_index: usize,
    #[serde(default)]
    pub training_max_profile: TrainingMaxProfile,
    #[serde(default)]
    pub engine_state: ProgramProgress,
    pub states: Vec<TrainingState>,
}

impl ProgramInstance {
    /// Slot id → state, later entries winning like the 1.x map literal.
    pub fn state_by_exercise_id(&self) -> BTreeMap<&str, &TrainingState> {
        self.states.iter().map(|s| (s.exercise_id.as_str(), s)).collect()
    }
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct SessionSet {
    pub id: String,
    pub role: SetRole,
    pub target_reps: i64,
    pub completed_reps: i64,
    pub target_weight: f64,
    pub weight: f64,
    #[serde(default)]
    pub target_rpe: Option<f64>,
    #[serde(default)]
    pub completed_rpe: Option<f64>,
    #[serde(default, deserialize_with = "decode_drop_segments")]
    pub drop_targets: Vec<DropSegment>,
    #[serde(default, deserialize_with = "decode_drop_segments")]
    pub drop_actuals: Vec<DropSegment>,
    #[serde(default)]
    pub effort_source: Option<EffortSource>,
    #[serde(default)]
    pub outcome: Option<SetOutcome>,
    #[serde(default)]
    pub reps_in_reserve: Option<i64>,
    #[serde(default)]
    pub technical_standard: Option<TechnicalStandard>,
    #[serde(default)]
    pub note: Option<String>,
    #[serde(default)]
    pub recorded_at: Option<String>,
    #[serde(default)]
    pub equipment_context: String,
    #[serde(default)]
    pub performed_exercise_id: Option<String>,
    #[serde(default)]
    pub performed_exercise_name: Option<String>,
    #[serde(default)]
    pub performed_unit: Option<String>,
    #[serde(default)]
    pub is_amrap: bool,
    #[serde(default)]
    pub is_completed: bool,
    #[serde(default)]
    pub is_skipped: bool,
    #[serde(flatten)]
    pub extra: Extra,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct ExerciseSession {
    /// Template exercise slot id.
    pub id: String,
    /// Movement id (`squat`).
    pub exercise_id: String,
    pub exercise_name: String,
    pub tier: String,
    pub rest_seconds: i64,
    pub stage_id: String,
    #[serde(default = "kg")]
    pub display_load_unit: String,
    #[serde(default)]
    pub shows_plate_breakdown: bool,
    #[serde(default)]
    pub is_substituted: bool,
    #[serde(default)]
    pub original_exercise_id: Option<String>,
    #[serde(default)]
    pub current_set_index: i64,
    pub sets: Vec<SessionSet>,
    #[serde(flatten)]
    pub extra: Extra,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct WorkoutSession {
    pub instance_id: String,
    pub template_id: String,
    pub workout_id: String,
    #[serde(default)]
    pub schedule_token: String,
    pub workout_name: String,
    pub day_label: String,
    pub estimated_duration_minutes: i64,
    pub exercises: Vec<ExerciseSession>,
    #[serde(default)]
    pub started_at: Option<String>,
    #[serde(default)]
    pub prescription: Option<Map<String, Value>>,
    #[serde(default)]
    pub rest_ends_at: Option<String>,
    #[serde(default)]
    pub paused_rest_seconds: Option<i64>,
    #[serde(default = "yes")]
    pub auto_rest: bool,
    #[serde(default)]
    pub last_resolution: Option<Map<String, Value>>,
    #[serde(default)]
    pub current_exercise_index: i64,
    #[serde(flatten)]
    pub extra: Extra,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct SetLog {
    #[serde(default)]
    pub id: Option<String>,
    pub role: SetRole,
    pub target_reps: i64,
    pub completed_reps: i64,
    pub target_weight: f64,
    pub weight: f64,
    #[serde(default)]
    pub target_rpe: Option<f64>,
    #[serde(default)]
    pub completed_rpe: Option<f64>,
    #[serde(default, deserialize_with = "decode_drop_segments")]
    pub drop_targets: Vec<DropSegment>,
    #[serde(default, deserialize_with = "decode_drop_segments")]
    pub drop_actuals: Vec<DropSegment>,
    #[serde(default)]
    pub effort_source: Option<EffortSource>,
    #[serde(default)]
    pub outcome: Option<SetOutcome>,
    #[serde(default)]
    pub reps_in_reserve: Option<i64>,
    #[serde(default)]
    pub technical_standard: Option<TechnicalStandard>,
    #[serde(default)]
    pub note: Option<String>,
    #[serde(default)]
    pub recorded_at: Option<String>,
    #[serde(default)]
    pub equipment_context: String,
    #[serde(default)]
    pub is_amrap: bool,
    #[serde(default)]
    pub is_completed: bool,
    #[serde(default)]
    pub is_skipped: bool,
    #[serde(flatten)]
    pub extra: Extra,
}

impl SetLog {
    /// Quality check used by progression: no failure outcome and the standard was not missed.
    pub fn quality_ok(&self) -> bool {
        !matches!(
            self.outcome,
            Some(
                SetOutcome::Failed
                    | SetOutcome::Missed
                    | SetOutcome::Partial
                    | SetOutcome::Assisted
            )
        ) && self.technical_standard != Some(TechnicalStandard::NotMet)
    }
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct ExerciseLog {
    /// Template exercise slot id.
    pub exercise_id: String,
    /// Movement id actually performed.
    #[serde(default)]
    pub exercise_definition_id: String,
    pub exercise_name: String,
    pub stage_id: String,
    #[serde(default = "kg")]
    pub display_load_unit: String,
    pub sets: Vec<SetLog>,
    #[serde(flatten)]
    pub extra: Extra,
}

fn kg() -> String {
    "kg".to_owned()
}
fn yes() -> bool {
    true
}
