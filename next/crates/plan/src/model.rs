//! The template document. Field names, defaults and nesting match 1.x
//! (`PlanTemplate` → `Phase` → `Workout` → `Exercise` → `SetScheme` (stage) → sets and rules).

use std::collections::BTreeMap;

use serde::{Deserialize, Deserializer, Serialize};
use serde_json::{Map, Value};

use crate::config::{ExerciseConfig, StageConfig, TemplateConfig};
use crate::wire_enum;

/// Text per locale code (`en`, `zh`).
pub type Localized = BTreeMap<String, String>;
/// Fields this version does not model, kept for lossless round trips.
pub type Extra = Map<String, Value>;

wire_enum! {
    /// Which program engine runs the plan.
    EngineFamily {
        #[doc = "1.x default; scheduled like `linear` unless `scheduleMode` says otherwise."]
        Legacy = "legacy",
        LinearTm = "linear_tm",
        PeriodizedTm = "periodized_tm",
    }
}

wire_enum! {
    ScheduleMode { Legacy = "legacy", Linear = "linear", Periodized = "periodized" }
}

wire_enum! {
    Tier { T1 = "T1", T2 = "T2", T3 = "T3" }
}

wire_enum! {
    EquipmentType {
        General = "general",
        Barbell = "barbell",
        Dumbbell = "dumbbell",
        Machine = "machine",
        Cable = "cable",
        Bodyweight = "bodyweight",
    }
}

wire_enum! {
    /// `LoadUnits` in 1.x. See [`fittin_core::LoadUnit`] for the physical meaning.
    LoadUnitWire {
        Kg = "kg",
        Lbs = "lbs",
        Bodyweight = "bodyweight",
        CableStack = "cable_stack",
        Percent1rm = "percent_1rm",
    }
}

wire_enum! {
    /// The set `kind` field: whether a set counts as work.
    SetRole { Warmup = "warmup", Working = "working" }
}

wire_enum! {
    /// The set `setType` field. `Unset` is the empty string 1.x writes by default.
    SetType {
        Unset = "",
        StraightSet = "straight_set",
        TopSet = "top_set",
        BackoffSet = "backoff_set",
        AmrapSet = "amrap_set",
        WarmupSet = "warmup_set",
    }
}

wire_enum! {
    /// Progression action types.
    ActionType {
        AddWeight = "ADD_WEIGHT",
        MultiplyWeight = "MULTIPLY_WEIGHT",
        JumpToStage = "JUMP_TO_STAGE",
        StayStage = "STAY_STAGE",
    }
}

impl Default for EngineFamily {
    fn default() -> Self {
        Self::Legacy
    }
}
impl Default for ScheduleMode {
    fn default() -> Self {
        Self::Legacy
    }
}
impl Default for Tier {
    fn default() -> Self {
        Self::T2
    }
}
impl Default for EquipmentType {
    fn default() -> Self {
        Self::General
    }
}
impl Default for LoadUnitWire {
    fn default() -> Self {
        Self::Kg
    }
}
impl Default for SetRole {
    fn default() -> Self {
        Self::Working
    }
}
impl Default for SetType {
    fn default() -> Self {
        Self::Unset
    }
}

impl LoadUnitWire {
    pub fn known(&self) -> Option<fittin_core::LoadUnit> {
        use fittin_core::LoadUnit as L;
        Some(match self {
            Self::Kg => L::Kg,
            Self::Lbs => L::Lbs,
            Self::Bodyweight => L::Bodyweight,
            Self::CableStack => L::CableStack,
            Self::Percent1rm => L::Percent1rm,
            Self::Unknown(_) => return None,
        })
    }
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct PlanTemplate {
    pub id: String,
    pub name: String,
    pub description: String,
    #[serde(default)]
    pub localized_name: Localized,
    #[serde(default)]
    pub localized_description: Localized,
    #[serde(default)]
    pub engine_family: EngineFamily,
    #[serde(default)]
    pub schedule_mode: ScheduleMode,
    #[serde(default)]
    pub required_training_max_keys: Vec<String>,
    #[serde(default)]
    pub engine_config: TemplateConfig,
    pub phases: Vec<Phase>,
    #[serde(flatten)]
    pub extra: Extra,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct Phase {
    pub id: String,
    pub name: String,
    pub workouts: Vec<Workout>,
    #[serde(flatten)]
    pub extra: Extra,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct Workout {
    pub id: String,
    pub name: String,
    #[serde(default)]
    pub localized_name: Localized,
    #[serde(default)]
    pub day_label: String,
    #[serde(default)]
    pub localized_day_label: Localized,
    #[serde(default = "default_duration")]
    pub estimated_duration_minutes: i64,
    pub exercises: Vec<Exercise>,
    #[serde(flatten)]
    pub extra: Extra,
}

/// An exercise slot in a workout. `id` is the slot; `exercise_id` is the movement
/// (`squat`, `bench_press`, ...) shared across plans.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct Exercise {
    pub id: String,
    pub exercise_id: String,
    pub name: String,
    #[serde(default)]
    pub localized_name: Localized,
    #[serde(default)]
    pub initial_base_weight: f64,
    #[serde(default)]
    pub tier: Tier,
    #[serde(default = "default_rest")]
    pub rest_seconds: i64,
    #[serde(default)]
    pub training_max_lift: Option<String>,
    #[serde(default = "one")]
    pub training_max_multiplier: f64,
    #[serde(default = "default_increment")]
    pub rounding_increment: f64,
    #[serde(default)]
    pub load_unit: LoadUnitWire,
    #[serde(default)]
    pub equipment_type: EquipmentType,
    #[serde(default)]
    pub engine_config: ExerciseConfig,
    pub stages: Vec<Stage>,
    #[serde(flatten)]
    pub extra: Extra,
}

/// A progression stage (`SetScheme` in 1.x), e.g. GZCLP T1 "5x3".
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct Stage {
    pub id: String,
    pub name: String,
    #[serde(default = "one")]
    pub base_percent: f64,
    #[serde(default)]
    pub order: i64,
    #[serde(default)]
    pub engine_config: StageConfig,
    pub sets: Vec<SetDefinition>,
    pub rules: Vec<ProgressionRule>,
    #[serde(flatten)]
    pub extra: Extra,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct SetDefinition {
    pub target_reps: i64,
    /// Multiplier of the stage base weight (or training max), e.g. 0.85.
    pub intensity: f64,
    #[serde(default)]
    pub target_rpe: Option<f64>,
    #[serde(default, deserialize_with = "decode_drop_segments")]
    pub drop_targets: Vec<DropSegment>,
    #[serde(default)]
    pub is_amrap: bool,
    #[serde(default)]
    pub kind: SetRole,
    #[serde(default)]
    pub set_type: SetType,
    #[serde(flatten)]
    pub extra: Extra,
}

/// One segment of a drop set. Validated on decode, as in 1.x (`DropSegment` throws).
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct DropSegment {
    pub id: String,
    pub kg: f64,
    pub reps: i64,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct ProgressionRule {
    /// `on_success`, `on_failure`, or a legacy `${failed_sets} == 0` / `> 0` expression.
    /// See [`crate::lookup::Condition`] for the typed reading.
    pub condition: String,
    pub actions: Vec<RuleAction>,
    #[serde(flatten)]
    pub extra: Extra,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct RuleAction {
    #[serde(rename = "type")]
    pub action_type: ActionType,
    #[serde(default)]
    pub amount: Option<f64>,
    #[serde(default)]
    pub multiplier: Option<f64>,
    #[serde(default)]
    pub target_stage_id: Option<String>,
    #[serde(flatten)]
    pub extra: Extra,
}

fn default_duration() -> i64 {
    45
}
fn default_rest() -> i64 {
    120
}
fn default_increment() -> f64 {
    2.5
}
fn one() -> f64 {
    1.0
}

/// Decodes and validates drop-set segments exactly as 1.x `decodeDropSegments` does.
pub fn decode_drop_segments<'de, D: Deserializer<'de>>(d: D) -> Result<Vec<DropSegment>, D::Error> {
    use serde::de::Error;
    let items: Option<Vec<DropSegment>> = Option::deserialize(d)?;
    let items = items.unwrap_or_default();
    if items.len() > 20 {
        return Err(D::Error::custom("too many drop-set segments (max 20)"));
    }
    let mut ids = std::collections::HashSet::new();
    for s in &items {
        let valid = !s.id.is_empty()
            && s.id.encode_utf16().count() <= 128
            && s.kg.is_finite()
            && s.kg > 0.0
            && s.kg <= 2000.0
            && (1..=999).contains(&s.reps);
        if !valid {
            return Err(D::Error::custom(format!("invalid drop-set segment `{}`", s.id)));
        }
        if !ids.insert(s.id.as_str()) {
            return Err(D::Error::custom(format!("duplicate drop-set segment `{}`", s.id)));
        }
    }
    Ok(items)
}
