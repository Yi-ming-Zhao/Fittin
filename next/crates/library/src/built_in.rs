//! The exercises that come with the app, embedded at build time.

use std::sync::LazyLock;

use fittin_core::{Kind, Weight};
use serde::Deserialize;

use crate::exercise::{Execution, Exercise, Family, Muscles, Names, Origin, RatioPrior};
use crate::short_names::short_names;
use crate::words::{
    Grip, Laterality, LoadMeaning, Measurement, Movement, Position, Technique, Variation,
};

/// (At the switch this file moves into this crate.)
const FILE: &str = include_str!(concat!(
    env!("CARGO_MANIFEST_DIR"),
    "/../../../assets/exercises/exercise_library.v1.json"
));

/// A place in a program where the lifter chooses the exercise: "Squat Assistance (Choose
/// One)". It is not an exercise, so it has names and nothing else.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Choice {
    pub id: String,
    pub names: Names,
    /// Shorter names, where the name in full is long.
    pub short: Names,
    pub aliases: Vec<String>,
    pub legacy_ids: Vec<String>,
    /// What every exercise one could choose here is loaded with.
    pub equipment: Option<Kind>,
}

static SEEDS: LazyLock<(Vec<Exercise>, Vec<Choice>)> =
    LazyLock::new(|| read(FILE).expect("the tests read the same file"));

/// The exercises that come with the app, in the order of the file.
pub fn built_in() -> &'static [Exercise] {
    &SEEDS.0
}

pub fn choices() -> &'static [Choice] {
    &SEEDS.1
}

/// The file as 1.x wrote it. Its sources and licenses are for people who read the file.
#[derive(Deserialize)]
struct File {
    definitions: Vec<Seed>,
}

#[derive(Deserialize)]
#[serde(tag = "kind", rename_all = "camelCase")]
enum Seed {
    Exercise(Box<ExerciseSeed>),
    SelectionSlot(ChoiceSeed),
}

#[derive(Deserialize)]
#[serde(rename_all = "camelCase")]
struct ChoiceSeed {
    id: String,
    names: NamesSeed,
    aliases: Vec<String>,
    legacy_ids: Vec<String>,
}

#[derive(Deserialize)]
#[serde(rename_all = "camelCase")]
struct ExerciseSeed {
    id: String,
    names: NamesSeed,
    aliases: Vec<String>,
    legacy_ids: Vec<String>,
    movement: Movement,
    equipment: Kind,
    load_semantics: LoadMeaning,
    muscles: Muscles,
    strength_family: FamilySeed,
    is_competition_lift: bool,
    rounding_increment_kg: f64,
    ratio_prior: RatioSeed,
    execution: ExecutionSeed,
}

#[derive(Deserialize)]
#[serde(rename_all = "camelCase")]
struct NamesSeed {
    en: String,
    zh_cn: String,
}

#[derive(Clone, Copy, Deserialize)]
#[serde(rename_all = "camelCase")]
enum FamilySeed {
    Squat,
    Bench,
    Deadlift,
    None,
}

#[derive(Deserialize)]
struct RatioSeed {
    anchor: FamilySeed,
    lower: Option<f64>,
    center: Option<f64>,
    upper: Option<f64>,
}

#[derive(Deserialize)]
#[serde(rename_all = "camelCase")]
struct ExecutionSeed {
    laterality: Laterality,
    grip: Grip,
    position: Position,
    measurement: Measurement,
    techniques: Vec<Technique>,
    /// Empty for none.
    equipment_variant: String,
}

impl From<NamesSeed> for Names {
    fn from(names: NamesSeed) -> Self {
        Self { en: names.en, zh: names.zh_cn }
    }
}

impl From<FamilySeed> for Option<Family> {
    fn from(family: FamilySeed) -> Self {
        match family {
            FamilySeed::Squat => Some(Family::Squat),
            FamilySeed::Bench => Some(Family::Bench),
            FamilySeed::Deadlift => Some(Family::Deadlift),
            FamilySeed::None => None,
        }
    }
}

impl RatioSeed {
    fn prior(&self) -> Option<RatioPrior> {
        let anchor = Option::from(self.anchor)?;
        Some(RatioPrior { anchor, lower: self.lower?, center: self.center?, upper: self.upper? })
    }
}

/// The kind of equipment, and the special piece of it. 1.x has a kettlebell as a special
/// piece of mixed equipment; here it is a kind.
fn equipment(kind: Kind, variant: &str) -> Result<(Kind, Option<Variation>), serde_json::Error> {
    match variant {
        "" => Ok((kind, None)),
        "kettlebell" => Ok((Kind::Kettlebell, None)),
        _ => Ok((kind, Some(serde_json::from_value(variant.into())?))),
    }
}

impl TryFrom<ExerciseSeed> for Exercise {
    type Error = serde_json::Error;

    fn try_from(seed: ExerciseSeed) -> Result<Self, Self::Error> {
        let done = seed.execution;
        let (equipment, variation) = equipment(seed.equipment, &done.equipment_variant)?;
        let step = Weight::kg(seed.rounding_increment_kg)
            .ok_or_else(|| serde::de::Error::custom("the step is not a weight"))?;
        Ok(Self {
            short: short_names(&seed.id),
            id: seed.id,
            names: seed.names.into(),
            aliases: seed.aliases,
            legacy_ids: seed.legacy_ids,
            movement: seed.movement,
            equipment,
            load: seed.load_semantics,
            step,
            muscles: seed.muscles,
            execution: Execution {
                laterality: done.laterality,
                grip: done.grip,
                position: done.position,
                measurement: done.measurement,
                techniques: done.techniques,
                variation,
            },
            tags: Vec::new(),
            family: seed.strength_family.into(),
            competition: seed.is_competition_lift,
            ratio: seed.ratio_prior.prior(),
            copied_from: None,
            origin: Origin::BuiltIn,
        })
    }
}

fn read(json: &str) -> Result<(Vec<Exercise>, Vec<Choice>), serde_json::Error> {
    let (mut exercises, mut choices) = (Vec::new(), Vec::new());
    for seed in serde_json::from_str::<File>(json)?.definitions {
        match seed {
            Seed::Exercise(seed) => exercises.push(Exercise::try_from(*seed)?),
            Seed::SelectionSlot(seed) => choices.push(Choice {
                equipment: match seed.id.as_str() {
                    "auxiliary_squat_slot" | "secondary_bench_press_slot" => Some(Kind::Barbell),
                    _ => None,
                },
                short: short_names(&seed.id),
                id: seed.id,
                names: seed.names.into(),
                aliases: seed.aliases,
                legacy_ids: seed.legacy_ids,
            }),
        }
    }
    Ok((exercises, choices))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_kettlebell_is_a_kind_and_a_special_bar_is_a_variation() {
        assert_eq!(equipment(Kind::Mixed, "kettlebell").unwrap(), (Kind::Kettlebell, None));
        assert_eq!(equipment(Kind::Mixed, "").unwrap(), (Kind::Mixed, None));
        let ez = (Kind::Barbell, Some(Variation::EzBar));
        assert_eq!(equipment(Kind::Barbell, "ezBar").unwrap(), ez);
        assert!(equipment(Kind::Barbell, "axle").is_err());
    }

    #[test]
    fn a_short_name_is_of_an_exercise_that_exists_and_is_there_once() {
        let known = |id: &str| {
            built_in().iter().any(|one| one.id == id) || choices().iter().any(|one| one.id == id)
        };
        let mut ids: Vec<&str> = crate::short_names::ids().collect();
        assert!(ids.iter().all(|id| known(id)), "{ids:?}");
        ids.sort_unstable();
        assert!(ids.windows(2).all(|pair| pair[0] != pair[1]), "{ids:?}");
    }

    #[test]
    fn a_file_with_a_step_that_is_no_weight_is_refused() {
        let text = FILE.replace("\"roundingIncrementKg\": 5,", "\"roundingIncrementKg\": -5,");
        assert_ne!(text, FILE);
        assert!(read(FILE).is_ok());
        assert!(read(&text).is_err());
    }
}
