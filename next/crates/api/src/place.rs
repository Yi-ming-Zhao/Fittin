//! Where the lifter trains, until gyms can be described in the app: one bar with the
//! usual plates for barbell lifts, and plain steps for everything else.

use std::collections::BTreeMap;

use fittin_core::{Equipment, Gym, GymDoc, How, Item, Kind, Loads, Steps, Weight, WeightUnit};
use fittin_engine::run;

use crate::wire::Failure;

const OTHER: &str = "other";

pub(crate) struct Place {
    gym: Gym,
}

impl Place {
    pub(crate) fn standard(unit: WeightUnit) -> Result<Self, Failure> {
        let bug = |detail: String| Failure::Bug { detail };
        let mut doc: GymDoc =
            Gym::standard("Gym", unit).map_err(|error| bug(error.to_string()))?.into();
        // Dumbbells and machines move in small steps; which ones exist is not known yet.
        let step = match unit {
            WeightUnit::Kg => Weight::kg(1.0),
            WeightUnit::Lbs => Weight::lbs(2.5),
        };
        let step = step.and_then(|step| Steps::new(step).ok());
        let step = step.ok_or_else(|| bug("the standard step is not a weight".to_string()))?;
        doc.items.insert(
            OTHER.to_string(),
            Item { name: "Other".to_string(), how: How::Steps { step } },
        );
        let others = [Kind::Dumbbell, Kind::Kettlebell, Kind::Cable, Kind::Machine];
        doc.kinds.extend(others.map(|kind| (kind, OTHER.to_string())));
        doc.exercises = BTreeMap::new();
        Ok(Self { gym: Gym::new(doc).map_err(|error| bug(error.to_string()))? })
    }

    /// What the exercise is loaded with here.
    pub(crate) fn equipment_for(&self, exercise: &str) -> Option<&Equipment> {
        self.gym.equipment_for(exercise, Some(kind_of(exercise)))
    }
}

impl run::Gym for Place {
    fn equipment(&self, exercise: &str) -> Option<&dyn Loads> {
        self.equipment_for(exercise).map(|equipment| equipment as &dyn Loads)
    }
}

/// How an exercise is loaded, guessed from its id as 1.x did, until there is a catalog.
fn kind_of(exercise: &str) -> Kind {
    let id = exercise.to_lowercase();
    let has = |words: &[&str]| words.iter().any(|word| id.contains(word));
    if has(&["dumbbell", "db_"]) {
        Kind::Dumbbell
    } else if has(&["cable", "pulldown", "pushdown", "face_pull"]) {
        Kind::Cable
    } else if has(&["machine", "leg_press", "leg_curl", "leg_extension"]) {
        Kind::Machine
    } else if has(&[
        "barbell",
        "bench",
        "overhead_press",
        "push_press",
        "deadlift",
        "squat",
        "rdl",
        "good_morning",
        "pull",
    ]) && !has(&["pull_up", "pullup", "chin"])
    {
        Kind::Barbell
    } else if has(&["pull_up", "pullup", "chin", "dip", "plank", "push_up", "pushup"]) {
        Kind::Bodyweight
    } else {
        Kind::Machine
    }
}
