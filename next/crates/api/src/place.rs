//! Where the lifter trains, until gyms can be described in the app: one bar with the
//! usual plates for barbell lifts, a full row of dumbbells, and plain steps for everything
//! else.

use std::collections::BTreeMap;

use fittin_core::{
    Equipment, Gym, GymDoc, How, Item, Kind, Listed, Loads, Steps, Weight, WeightUnit,
};
use fittin_engine::run;

use crate::wire::Failure;

const OTHER: &str = "other";
const DUMBBELLS: &str = "dumbbells";

/// The dumbbells of a well-equipped gym: 1 to 10 kg by 1 and on to 100 kg by 2.5, or 2.5 to
/// 25 lb by 2.5 and on to 200 lb by 5.
fn dumbbells(unit: WeightUnit) -> Option<Listed> {
    let row = |first: f64, step: f64, last: f64| {
        let count = ((last - first) / step) as u32;
        (0..=count).map(move |at| Weight::new(first + step * f64::from(at), unit))
    };
    let rows = match unit {
        WeightUnit::Kg => row(1.0, 1.0, 10.0).chain(row(12.5, 2.5, 100.0)),
        WeightUnit::Lbs => row(2.5, 2.5, 25.0).chain(row(30.0, 5.0, 200.0)),
    };
    Listed::new(rows.collect::<Option<_>>()?).ok()
}

pub(crate) struct Place {
    gym: Gym,
}

impl Place {
    pub(crate) fn standard(unit: WeightUnit) -> Result<Self, Failure> {
        let bug = |detail: String| Failure::Bug { detail };
        let mut doc: GymDoc =
            Gym::standard("Gym", unit).map_err(|error| bug(error.to_string()))?.into();
        // Cables and machines move in small steps; which ones exist is not known yet.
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
        let row = dumbbells(unit).ok_or_else(|| bug("no dumbbells".to_string()))?;
        doc.items.insert(
            DUMBBELLS.to_string(),
            Item { name: "Dumbbells".to_string(), how: How::Listed { weights: row } },
        );
        doc.kinds.insert(Kind::Dumbbell, DUMBBELLS.to_string());
        let others = [Kind::Kettlebell, Kind::Cable, Kind::Machine];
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

/// How an exercise is loaded, guessed from its id much as 1.x did, until there is a
/// catalog. The tests list what it guesses for every exercise of the built-in programs.
fn kind_of(exercise: &str) -> Kind {
    let id = exercise.to_lowercase();
    let has = |words: &[&str]| words.iter().any(|word| id.contains(word));
    // A Bulgarian split squat is done with dumbbells in the programs that have it.
    if has(&["dumbbell", "db_", "split_squat"]) {
        Kind::Dumbbell
    } else if has(&["cable", "pulldown", "pushdown", "face_pull"]) {
        Kind::Cable
    } else if has(&["lateral_raise", "bicep_curl"]) && !has(&["machine"]) {
        Kind::Dumbbell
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
        "pendlay",
        "pull",
    ]) && !has(&["pull_up", "pullup", "chin", "dip", "pull_apart"])
    {
        Kind::Barbell
    } else if has(&["band"]) {
        Kind::Band
    } else if has(&["pull_up", "pullup", "chin", "dip", "plank", "push_up", "pushup"]) {
        Kind::Bodyweight
    } else {
        Kind::Machine
    }
}

#[cfg(test)]
mod tests {
    use std::collections::BTreeSet;

    use fittin_core::Kind::{self, Band, Barbell, Bodyweight, Cable, Dumbbell, Machine};
    use fittin_core::{Loads, Weight, WeightUnit};
    use fittin_plan::builtin;
    use fittin_plan::program::from_v1::convert;

    use super::{Place, kind_of};

    /// Every exercise of the built-in programs. Machine is also the guess for what is not
    /// known; it is loaded like cables, in plain steps.
    const KINDS: [(&str, Kind); 67] = [
        ("abdominal_training", Machine),
        ("athlete_movement_of_choice", Machine),
        ("auxiliary_squat", Barbell),
        ("back_extension_45", Machine),
        ("band_pull_aparts", Band),
        ("barbell_curl", Barbell),
        ("barbell_row", Barbell),
        ("bench_press", Barbell),
        ("bicep_curls", Dumbbell),
        ("block_pull", Barbell),
        ("cable_lateral_raise", Cable),
        ("cable_pressdown", Cable),
        ("chest_supported_row", Machine),
        ("close_grip_bench_press", Barbell),
        ("close_grip_lat_pulldown", Cable),
        ("close_grip_pulldown", Cable),
        ("competition_squat", Barbell),
        ("conventional_deadlift", Barbell),
        ("custom:bulgarian_split_squat", Dumbbell),
        ("custom:cable_chest_fly", Cable),
        ("custom:cable_triceps_extension", Cable),
        ("custom:close_grip_push_up", Bodyweight),
        ("custom:hammer_curl", Machine),
        ("custom:leg_extension", Machine),
        ("custom:machine_shoulder_press", Machine),
        ("custom:one_arm_dumbbell_row", Dumbbell),
        ("custom:parallel_bar_dip", Bodyweight),
        ("custom:preacher_curl", Machine),
        ("custom:reverse_fly", Machine),
        ("custom:seated_barbell_press", Barbell),
        ("custom:seated_leg_curl", Machine),
        ("custom:seated_row", Machine),
        ("custom:straight_arm_pulldown", Cable),
        ("custom:weighted_bench_dip", Bodyweight),
        ("db_seated_press", Dumbbell),
        ("deadlift", Barbell),
        ("dumbbell_lateral_raise", Dumbbell),
        ("face_pull", Cable),
        ("feet_up_bench_press", Barbell),
        ("high_bar_pin_squat", Barbell),
        ("high_bar_squat", Barbell),
        ("incline_db_bench", Dumbbell),
        ("incline_dumbbell_press", Dumbbell),
        ("lat_pulldowns", Cable),
        ("lateral_raises", Dumbbell),
        ("leg_curl", Machine),
        ("leg_press", Machine),
        ("leg_press_or_hack_squat", Machine),
        ("legless_bench_press", Barbell),
        ("neutral_underhand_lat_pulldown", Cable),
        ("overhead_press", Barbell),
        ("paused_bench_press", Barbell),
        ("paused_deadlift", Barbell),
        ("pendlay_row", Barbell),
        ("pull_up", Bodyweight),
        ("pull_ups", Bodyweight),
        ("romanian_deadlift", Barbell),
        ("seated_dumbbell_press", Dumbbell),
        ("secondary_bench_press", Barbell),
        ("select_assistance_press", Machine),
        ("slingshot_bench", Barbell),
        ("squat", Barbell),
        ("standing_barbell_press", Barbell),
        ("walking_lunge", Machine),
        ("weighted_back_extension", Machine),
        ("weighted_pull_up", Bodyweight),
        ("wide_grip_lat_pulldown", Cable),
    ];

    #[test]
    fn every_exercise_of_the_built_in_programs_has_the_kind_it_is_loaded_with() {
        for (id, kind) in KINDS {
            assert_eq!(kind_of(id), kind, "{id}");
        }
        let mut ids = BTreeSet::new();
        for template in builtin::all().unwrap() {
            let program = convert(&template).program;
            let days =
                program.blocks.iter().flat_map(|block| &block.weeks).flat_map(|week| &week.days);
            ids.extend(days.flat_map(|day| &day.slots).map(|slot| slot.exercise.id.clone()));
        }
        let listed: BTreeSet<String> = KINDS.iter().map(|(id, _)| id.to_string()).collect();
        assert_eq!(ids, listed);
    }

    #[test]
    fn a_dumbbell_lift_is_rounded_to_the_dumbbells_there_are() {
        let near = |unit, wanted: f64| {
            let place = Place::standard(unit).unwrap();
            let wanted = Weight::new(wanted, unit).unwrap();
            let loaded = place.equipment_for("db_seated_press").unwrap().nearest(wanted.mass());
            assert!(loaded.per_side.is_empty());
            loaded.weight().value()
        };
        let kilos = [0.2, 3.4, 9.6, 11.0, 11.5, 33.0, 36.0, 39.0, 99.0, 140.0];
        let loaded = kilos.map(|wanted| near(WeightUnit::Kg, wanted));
        assert_eq!(loaded, [1.0, 3.0, 10.0, 10.0, 12.5, 32.5, 35.0, 40.0, 100.0, 100.0]);
        let pounds = [1.0, 11.0, 24.0, 27.0, 28.0, 52.0, 240.0];
        let loaded = pounds.map(|wanted| near(WeightUnit::Lbs, wanted));
        assert_eq!(loaded, [2.5, 10.0, 25.0, 25.0, 30.0, 50.0, 200.0]);
    }

    #[test]
    fn the_guess_does_not_care_about_capitals_and_passes_over_bars_that_are_not_loaded() {
        let guesses = [
            ("Barbell_Squat", Barbell),
            ("DB_ROW", Dumbbell),
            ("cable_lateral_raise", Cable),
            ("machine_lateral_raise", Machine),
            ("chin_up", Bodyweight),
            ("pullup", Bodyweight),
            ("push_press", Barbell),
            ("good_morning", Barbell),
            ("rdl", Barbell),
            ("tricep_pushdown", Cable),
            ("plank", Bodyweight),
            ("banded_squat", Barbell),
            ("pushup", Bodyweight),
            ("", Machine),
        ];
        for (id, kind) in guesses {
            assert_eq!(kind_of(id), kind, "{id}");
        }
    }
}
