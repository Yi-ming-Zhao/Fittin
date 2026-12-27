use std::collections::BTreeMap;

use fittin_core::{Kind, Weight, WeightUnit};
use serde::{Deserialize, Serialize};

use crate::words::{
    Grip, Laterality, LoadMeaning, Measurement, Movement, Muscle, Position, Technique, Variation,
};

/// A name in both languages. One of the two may be empty.
#[derive(Debug, Clone, PartialEq, Eq, Default, Serialize, Deserialize)]
pub struct Names {
    #[serde(default)]
    pub en: String,
    #[serde(default)]
    pub zh: String,
}

impl Names {
    /// The name in `language`, or the one there is.
    pub fn in_language(&self, language: &str) -> &str {
        let (wanted, other) =
            if language == "zh" { (&self.zh, &self.en) } else { (&self.en, &self.zh) };
        if wanted.is_empty() { other } else { wanted }
    }

    /// The short name in `language` when there is one, and otherwise the name in full.
    /// `self` is the full one.
    pub(crate) fn or_short<'a>(&'a self, short: &'a Self, language: &str) -> &'a str {
        let short = if language == "zh" { &short.zh } else { &short.en };
        if short.is_empty() { self.in_language(language) } else { short }
    }

    /// The names there are.
    pub fn all(&self) -> impl Iterator<Item = &str> {
        [self.en.as_str(), self.zh.as_str()].into_iter().filter(|name| !name.is_empty())
    }
}

/// What an exercise trains.
#[derive(Debug, Clone, PartialEq, Default, Serialize, Deserialize)]
pub struct Muscles {
    pub primary: Vec<Muscle>,
    #[serde(default)]
    pub secondary: Vec<Muscle>,
    /// How the work is shared between them; adds up to 1. Empty when nobody said.
    #[serde(default, skip_serializing_if = "BTreeMap::is_empty")]
    pub weights: BTreeMap<Muscle, f64>,
}

impl Muscles {
    pub fn all(&self) -> impl Iterator<Item = Muscle> {
        self.primary.iter().chain(&self.secondary).copied()
    }
}

/// How the exercise is done.
#[derive(Debug, Clone, PartialEq, Eq, Default, Serialize, Deserialize)]
#[serde(rename_all = "camelCase", default)]
pub struct Execution {
    pub laterality: Laterality,
    pub grip: Grip,
    pub position: Position,
    pub measurement: Measurement,
    pub techniques: Vec<Technique>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub variation: Option<Variation>,
}

/// The competition lift an exercise makes stronger.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub enum Family {
    Squat,
    Bench,
    Deadlift,
}

/// What lifters usually do on this exercise, as a share of a competition lift. The exact
/// share differs from lifter to lifter, so there are a low and a high end.
#[derive(Debug, Clone, Copy, PartialEq, Serialize, Deserialize)]
pub struct RatioPrior {
    pub anchor: Family,
    pub lower: f64,
    pub center: f64,
    pub upper: f64,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub enum Origin {
    BuiltIn,
    /// Made by the lifter.
    #[default]
    Own,
    /// Made by the lifter and deleted. Kept so that old workouts can still be read.
    Deleted,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct Exercise {
    pub id: String,
    pub names: Names,
    /// Shorter names, for a phone in the gym. Only built-in exercises have them, and only
    /// where the name in full is long.
    #[serde(skip)]
    pub short: Names,
    /// Other names it is found by. A name the lifter changed stays here.
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub aliases: Vec<String>,
    /// Ids that older programs have for it.
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub legacy_ids: Vec<String>,
    pub movement: Movement,
    pub equipment: Kind,
    pub load: LoadMeaning,
    /// The smallest step its weight can change by, when the gym does not say.
    pub step: Weight,
    pub muscles: Muscles,
    #[serde(default)]
    pub execution: Execution,
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub tags: Vec<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub family: Option<Family>,
    /// It is the squat, bench press or deadlift of a meet.
    #[serde(default, skip_serializing_if = "std::ops::Not::not")]
    pub competition: bool,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub ratio: Option<RatioPrior>,
    /// The exercise it was copied from.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub copied_from: Option<String>,
    #[serde(skip)]
    pub origin: Origin,
}

impl Exercise {
    /// Every name it goes by.
    pub fn all_names(&self) -> impl Iterator<Item = &str> {
        self.names.all().chain(self.short.all()).chain(self.aliases.iter().map(String::as_str))
    }

    /// What to call it while training and in lists.
    pub fn short_name(&self, language: &str) -> &str {
        self.names.or_short(&self.short, language)
    }

    /// Its step for a lifter who trains in `unit`. The step of the lifter's own exercise is
    /// that of the real thing and stays as it is. The step of a built-in exercise is a
    /// usual one: pounds get the usual one there, and what moves in single kilograms has
    /// the small step, because programs add 2.5 kg at a time.
    pub fn step_in(&self, unit: WeightUnit) -> Weight {
        if self.origin != Origin::BuiltIn {
            return self.step;
        }
        let usual = match (unit, self.step.value()) {
            (_, step) if step < 2.5 => return small_step(unit),
            (WeightUnit::Kg, _) => return self.step,
            (WeightUnit::Lbs, step) => Weight::lbs(step * 2.0),
        };
        usual.unwrap_or(self.step)
    }
}

/// The smallest pin or add-on weight a machine or cable usually has. A step of 1 kg would
/// turn the 12.5 kg of a program into 12.
pub(crate) fn small_step(unit: WeightUnit) -> Weight {
    let step = match unit {
        WeightUnit::Kg => Weight::kg(0.5),
        WeightUnit::Lbs => Weight::lbs(2.5),
    };
    step.expect("a weight")
}
