//! The open-ended `engineConfig` objects at template, exercise and stage level.
//!
//! They are stored as the original JSON object (so nothing is lost) and read only through
//! the typed accessors below. Accessors follow 1.x semantics exactly, including its type
//! checks (for example `cycleLengthWeeks` counts only when it is a JSON integer).

use serde::{Deserialize, Serialize};
use serde_json::{Map, Value};

use crate::model::Localized;

macro_rules! config_object {
    ($(#[$meta:meta])* $name:ident) => {
        $(#[$meta])*
        #[derive(Debug, Clone, Default, PartialEq, Serialize, Deserialize)]
        #[serde(transparent)]
        pub struct $name(pub Map<String, Value>);

        impl $name {
            /// Raw access for keys that have no typed accessor yet.
            pub fn raw(&self, key: &str) -> Option<&Value> {
                self.0.get(key)
            }
            #[allow(dead_code)]
            fn int(&self, key: &str) -> Option<i64> {
                // Dart `is int`: integral JSON numbers only.
                self.0.get(key).and_then(Value::as_i64)
            }
            #[allow(dead_code)]
            fn text(&self, key: &str) -> Option<&str> {
                self.0.get(key).and_then(Value::as_str)
            }
            #[allow(dead_code)]
            fn flag(&self, key: &str) -> bool {
                self.0.get(key) == Some(&Value::Bool(true))
            }
        }
    };
}

config_object!(
    /// Template-level `engineConfig`.
    TemplateConfig
);
config_object!(
    /// Exercise-level `engineConfig` (mostly descriptive notes).
    ExerciseConfig
);
config_object!(
    /// Stage-level `engineConfig` (how a stage's outcome is judged).
    StageConfig
);

impl TemplateConfig {
    /// Starting loads are entered as 5-rep maxes instead of training maxes.
    pub fn uses_five_rep_max(&self) -> bool {
        self.text("strengthBasis") == Some("fiveRepMax")
    }
    pub fn cycle_length_weeks(&self) -> Option<i64> {
        self.int("cycleLengthWeeks")
    }
    /// Stage id used for the retest week at the end of each GZCLP cycle.
    pub fn retest_week_stage(&self) -> Option<&str> {
        self.text("retestWeekStage")
    }
}

impl ExerciseConfig {
    pub fn notes(&self) -> Option<&str> {
        self.text("notes")
    }
    pub fn localized_notes(&self) -> Localized {
        self.0
            .get("localizedNotes")
            .and_then(Value::as_object)
            .map(|m| {
                m.iter().filter_map(|(k, v)| Some((k.clone(), v.as_str()?.to_owned()))).collect()
            })
            .unwrap_or_default()
    }
    /// Human-readable progression note shown in the plan detail.
    pub fn progression_note(&self) -> Option<&str> {
        self.text("progression")
    }
}

/// How a stage decides success when it does not use per-set judgement.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum CompletionMetric {
    /// Success when total completed work reps reach the prescribed total.
    TotalWorkReps,
    /// Success when the last work set reaches `threshold` reps.
    LastWorkReps { threshold: Option<i64> },
}

impl StageConfig {
    /// `None` means the classic per-set rule (`RuleEngine.evaluateNextWorkout`).
    pub fn completion_metric(&self) -> Option<CompletionMetric> {
        match self.text("completionMetric")? {
            "totalWorkReps" => Some(CompletionMetric::TotalWorkReps),
            "lastWorkReps" => {
                Some(CompletionMetric::LastWorkReps { threshold: self.int("lastWorkReps") })
            }
            _ => None,
        }
    }
    /// The athlete must enter the load; a zero load does not progress.
    pub fn requires_entered_load(&self) -> bool {
        self.flag("requiresEnteredLoad")
    }
    /// Set targets use `intensity` as-is instead of the RPE table.
    pub fn uses_fixed_base(&self) -> bool {
        self.text("loadSource") == Some("fixedBase")
    }
    /// The 88/90 % top-set back-off rule (`topSetBackoff == "88-90/v1"`).
    pub fn uses_top_set_backoff(&self) -> bool {
        self.text("topSetBackoff") == Some("88-90/v1")
    }
}
