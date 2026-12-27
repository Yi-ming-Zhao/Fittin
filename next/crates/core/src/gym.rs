//! A gym: what the lifter loads each exercise with there.
//!
//! The plates are owned once and shared by every bar. A serious lifter has several: a
//! power bar, a deadlift bar, a safety bar, each with its own weight and collars. Next to
//! them are the things with ready-made weights, such as dumbbells and weight stacks.
//!
//! Which of these an exercise uses is looked up in two steps: what the lifter chose for
//! the exercise in this gym, then what the gym uses for that kind of exercise. When
//! neither says anything the weight is not rounded: nothing is made up about a machine
//! nobody described.

use std::collections::BTreeMap;

use serde::{Deserialize, Serialize};

use crate::equipment::{Equipment, Listed, Steps};
use crate::rack::{PlateStock, Rack, RackError, Sides};
use crate::units::WeightUnit;
use crate::weight::Weight;

pub const MAX_NAME: usize = 80;
pub const MAX_ID: usize = 64;
pub const MAX_ITEMS: usize = 60;
pub const MAX_EXERCISES: usize = 2000;
/// Characters of a setup: "Rack 14, safeties 6, seat 4".
pub const MAX_SETUP: usize = 80;

/// The id of the bar in a gym made by [`Gym::standard`].
pub const STANDARD_BAR: &str = "bar";

/// How an exercise is loaded, as the exercise catalog knows it.
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Hash, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub enum Kind {
    Barbell,
    Dumbbell,
    Kettlebell,
    Cable,
    Machine,
    Bodyweight,
    Band,
    /// With one thing or another, or with something of its own: a curl with a bar or with
    /// dumbbells, a sled.
    Mixed,
}

/// One thing in the gym that makes weights.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct Item {
    /// As the lifter calls it: "Deadlift bar", "Dumbbells".
    pub name: String,
    #[serde(flatten)]
    pub how: How,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(tag = "kind", rename_all = "camelCase")]
pub enum How {
    /// Loaded with the plates of the gym: a bar, a plate-loaded machine, a dip belt.
    #[serde(rename_all = "camelCase")]
    Plates {
        /// What the bar weighs. May be nothing, for a machine where only the plates count.
        base: Weight,
        /// Its own collars, when they are not those of the gym.
        #[serde(default, skip_serializing_if = "Option::is_none")]
        collar_each: Option<Weight>,
        #[serde(default)]
        sides: Sides,
    },
    /// Ready-made weights: dumbbells, kettlebells, a weight stack.
    Listed { weights: Listed },
    /// Any multiple of a step.
    Steps { step: Steps },
}

/// A gym as it is stored and edited. [`Gym::new`] checks it.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct GymDoc {
    pub name: String,
    /// The plates there are, for every item that is loaded with plates.
    pub plates: Vec<PlateStock>,
    pub collar_each: Weight,
    /// By id.
    pub items: BTreeMap<String, Item>,
    /// The item to use for a kind of exercise.
    #[serde(default)]
    pub kinds: BTreeMap<Kind, String>,
    /// The item to use for an exercise, by the exercise's id in the catalog. `None`: its
    /// weights are not rounded here.
    #[serde(default)]
    pub exercises: BTreeMap<String, Option<String>>,
    /// How the lifter sets a machine or rack up here, by the exercise's id: "Seat 4".
    #[serde(default, skip_serializing_if = "BTreeMap::is_empty")]
    pub setups: BTreeMap<String, String>,
}

#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
pub enum GymError {
    #[error("a gym needs a name of at most {MAX_NAME} characters")]
    Name,
    #[error("at most {MAX_ITEMS} items and {MAX_EXERCISES} exercises")]
    TooMany,
    #[error("`{0}` is not an id: 1 to {MAX_ID} characters")]
    Id(String),
    #[error("item `{0}` needs a name of at most {MAX_NAME} characters")]
    ItemName(String),
    #[error("item `{item}`: {error}")]
    Rack { item: String, error: RackError },
    #[error("the setup of `{0}` needs 1 to {MAX_SETUP} characters")]
    Setup(String),
    #[error("there is no item `{0}`")]
    NoSuchItem(String),
}

/// A checked gym, ready to round loads.
#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(try_from = "GymDoc", into = "GymDoc")]
pub struct Gym {
    doc: GymDoc,
    equipment: BTreeMap<String, Equipment>,
}

impl PartialEq for Gym {
    fn eq(&self, other: &Self) -> bool {
        self.doc == other.doc
    }
}

impl Gym {
    pub fn new(doc: GymDoc) -> Result<Self, GymError> {
        if !is_name(&doc.name) {
            return Err(GymError::Name);
        }
        if doc.items.len() > MAX_ITEMS
            || doc.exercises.len() > MAX_EXERCISES
            || doc.setups.len() > MAX_EXERCISES
        {
            return Err(GymError::TooMany);
        }
        let mut equipment = BTreeMap::new();
        for (id, item) in &doc.items {
            if !is_id(id) {
                return Err(GymError::Id(id.clone()));
            }
            if !is_name(&item.name) {
                return Err(GymError::ItemName(id.clone()));
            }
            let made = match &item.how {
                &How::Plates { base, collar_each, sides } => {
                    let collar_each = collar_each.unwrap_or(doc.collar_each);
                    Rack::with_sides(sides, base, collar_each, doc.plates.clone())
                        .map(Equipment::Plates)
                        .map_err(|error| GymError::Rack { item: id.clone(), error })?
                }
                How::Listed { weights } => Equipment::Listed(weights.clone()),
                How::Steps { step } => Equipment::Steps(*step),
            };
            equipment.insert(id.clone(), made);
        }
        if let Some(exercise) = doc.exercises.keys().chain(doc.setups.keys()).find(|id| !is_id(id))
        {
            return Err(GymError::Id(exercise.clone()));
        }
        let is_setup = |text: &str| !text.trim().is_empty() && text.chars().count() <= MAX_SETUP;
        if let Some((exercise, _)) = doc.setups.iter().find(|(_, text)| !is_setup(text)) {
            return Err(GymError::Setup(exercise.clone()));
        }
        let used = doc.kinds.values().chain(doc.exercises.values().flatten());
        if let Some(missing) = used.into_iter().find(|id| !doc.items.contains_key(*id)) {
            return Err(GymError::NoSuchItem(missing.clone()));
        }
        Ok(Self { doc, equipment })
    }

    /// One bar and the usual plates, for barbell exercises: 20 kg and 2.5 kg steps, or
    /// 45 lb and 5 lb steps. Nothing else is rounded until the lifter describes it.
    pub fn standard(name: &str, unit: WeightUnit) -> Result<Self, GymError> {
        let rack = match unit {
            WeightUnit::Kg => Rack::standard_kg(),
            WeightUnit::Lbs => Rack::standard_lb(),
        };
        let how = How::Plates { base: rack.bar(), collar_each: None, sides: Sides::Both };
        let bar = Item { name: "Bar".to_string(), how };
        Self::new(GymDoc {
            name: name.to_string(),
            plates: rack.plates().to_vec(),
            collar_each: rack.collar_each(),
            items: BTreeMap::from([(STANDARD_BAR.to_string(), bar)]),
            kinds: BTreeMap::from([(Kind::Barbell, STANDARD_BAR.to_string())]),
            exercises: BTreeMap::new(),
            setups: BTreeMap::new(),
        })
    }

    pub fn doc(&self) -> &GymDoc {
        &self.doc
    }

    pub fn name(&self) -> &str {
        &self.doc.name
    }

    /// The unit the lifter counts in here: that of the collars, which also a gym without a
    /// bar has. A bar or a plate may be of the other one.
    pub fn unit(&self) -> WeightUnit {
        self.doc.collar_each.unit()
    }

    /// The item with this id, ready to round loads.
    pub fn item(&self, id: &str) -> Option<&Equipment> {
        self.equipment.get(id)
    }

    /// The id of the item `exercise` is loaded with here: the lifter's choice for the
    /// exercise, or else the item for its kind. `None` when its weights are not rounded.
    pub fn item_for(&self, exercise: &str, kind: Option<Kind>) -> Option<&str> {
        match self.doc.exercises.get(exercise) {
            Some(chosen) => chosen.as_deref(),
            None => self.doc.kinds.get(&kind?).map(String::as_str),
        }
    }

    /// How the lifter sets up for `exercise` here.
    pub fn setup(&self, exercise: &str) -> Option<&str> {
        self.doc.setups.get(exercise).map(String::as_str)
    }

    /// What `exercise` is loaded with here. See [`Gym::item_for`].
    pub fn equipment_for(&self, exercise: &str, kind: Option<Kind>) -> Option<&Equipment> {
        self.item(self.item_for(exercise, kind)?)
    }
}

impl From<Gym> for GymDoc {
    fn from(gym: Gym) -> Self {
        gym.doc
    }
}

impl TryFrom<GymDoc> for Gym {
    type Error = GymError;
    fn try_from(doc: GymDoc) -> Result<Self, GymError> {
        Self::new(doc)
    }
}

fn is_name(name: &str) -> bool {
    !name.trim().is_empty() && name.chars().count() <= MAX_NAME
}

fn is_id(id: &str) -> bool {
    !id.is_empty() && id.len() <= MAX_ID
}
