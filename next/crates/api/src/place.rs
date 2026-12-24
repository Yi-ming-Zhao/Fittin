//! Where the lifter trains, until gyms can be described in the app: one bar with the
//! usual plates for barbell lifts, a full row of dumbbells, and for everything else the
//! steps of the exercise itself.

use std::sync::Arc;

use fittin_core::{
    Equipment, Gym, GymDoc, How, Item, Kind, Listed, Loads, Steps, Weight, WeightUnit,
};
use fittin_engine::run;
use fittin_library::{Found, Library, Loading, built_in};
use fittin_plan::program::Exercise;

use crate::Core;
use crate::wire::Failure;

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
    library: Arc<Library>,
    unit: WeightUnit,
    /// Every step that some exercise has.
    steps: Vec<(Weight, Equipment)>,
}

impl Place {
    pub(crate) fn standard(unit: WeightUnit, library: Arc<Library>) -> Result<Self, Failure> {
        let bug = |detail: String| Failure::Bug { detail };
        let mut doc: GymDoc =
            Gym::standard("Gym", unit).map_err(|error| bug(error.to_string()))?.into();
        let row = dumbbells(unit).ok_or_else(|| bug("no dumbbells".to_string()))?;
        doc.items.insert(
            DUMBBELLS.to_string(),
            Item { name: "Dumbbells".to_string(), how: How::Listed { weights: row } },
        );
        doc.kinds.insert(Kind::Dumbbell, DUMBBELLS.to_string());
        let gym = Gym::new(doc).map_err(|error| bug(error.to_string()))?;

        let known = built_in().iter().chain(library.all_own());
        let known = known.filter_map(|exercise| Loading::of(None, Some(exercise), unit).step);
        let mut steps: Vec<(Weight, Equipment)> = Vec::new();
        for step in known.chain(Loading::of(None, None, unit).step) {
            if !steps.iter().any(|(known, _)| *known == step)
                && let Ok(made) = Steps::new(step)
            {
                steps.push((step, Equipment::Steps(made)));
            }
        }
        Ok(Self { gym, library, unit, steps })
    }

    /// How the exercise is loaded: as the program says, and then as the library does.
    pub(crate) fn loading(&self, exercise: &Exercise) -> Loading {
        match self.library.find(&exercise.id, exercise.names()) {
            Some(Found::Exercise(known)) => Loading::of(exercise.equipment, Some(known), self.unit),
            Some(Found::Choice(choice)) => {
                Loading::of(exercise.equipment.or(choice.equipment), None, self.unit)
            }
            None => Loading::of(exercise.equipment, None, self.unit),
        }
    }

    /// What the exercise is loaded with here. `None`: its weights are not rounded.
    pub(crate) fn equipment_for(&self, exercise: &Exercise) -> Option<&Equipment> {
        let loading = self.loading(exercise);
        let kind = loading.kind.filter(|_| !loading.special);
        self.gym.equipment_for(&exercise.id, kind).or_else(|| {
            let step = loading.step?;
            self.steps.iter().find(|(known, _)| *known == step).map(|(_, made)| made)
        })
    }
}

impl run::Gym for Place {
    fn equipment(&self, exercise: &Exercise) -> Option<&dyn Loads> {
        self.equipment_for(exercise).map(|equipment| equipment as &dyn Loads)
    }
}

impl Core {
    pub(crate) fn place(&self) -> Result<Place, Failure> {
        Place::standard(self.unit()?, self.store.library()?)
    }
}

#[cfg(test)]
mod tests {
    use std::collections::BTreeSet;

    use fittin_core::Kind::{self, Band, Barbell, Bodyweight, Cable, Dumbbell, Machine, Mixed};
    use fittin_core::Pick;
    use fittin_library::Origin;
    use fittin_plan::builtin;
    use fittin_plan::program::from_v1::convert;

    use super::*;

    fn place(unit: WeightUnit) -> Place {
        Place::standard(unit, Arc::default()).unwrap()
    }

    /// What makes the weights: for a stack, its step.
    fn made(equipment: Option<&Equipment>) -> String {
        match equipment {
            None => "not rounded".to_string(),
            Some(Equipment::Plates(_)) => "plates".to_string(),
            Some(Equipment::Listed(_)) => "dumbbells".to_string(),
            Some(Equipment::Steps(steps)) => {
                let little = Weight::kg(0.1).unwrap().mass();
                steps.load(little, Pick::Heavier).unwrap().weight().to_string()
            }
        }
    }

    /// Every exercise of the built-in programs. No kind: the lifter chooses the exercise.
    const LOADED: [(&str, Option<Kind>, &str); 67] = [
        ("abdominal_training", None, "0.5 kg"),
        ("athlete_movement_of_choice", None, "0.5 kg"),
        ("auxiliary_squat", Some(Barbell), "plates"),
        ("back_extension_45", Some(Bodyweight), "0.5 kg"),
        ("band_pull_aparts", Some(Band), "not rounded"),
        ("barbell_curl", Some(Barbell), "plates"),
        ("barbell_row", Some(Barbell), "plates"),
        ("bench_press", Some(Barbell), "plates"),
        ("bicep_curls", Some(Mixed), "0.5 kg"),
        ("block_pull", Some(Barbell), "plates"),
        ("cable_lateral_raise", Some(Cable), "0.5 kg"),
        ("cable_pressdown", Some(Cable), "0.5 kg"),
        ("chest_supported_row", Some(Machine), "2.5 kg"),
        ("close_grip_bench_press", Some(Barbell), "plates"),
        ("close_grip_lat_pulldown", Some(Cable), "2.5 kg"),
        ("close_grip_pulldown", Some(Cable), "2.5 kg"),
        ("competition_squat", Some(Barbell), "plates"),
        ("conventional_deadlift", Some(Barbell), "plates"),
        ("custom:bulgarian_split_squat", Some(Dumbbell), "dumbbells"),
        ("custom:cable_chest_fly", Some(Cable), "2.5 kg"),
        ("custom:cable_triceps_extension", Some(Cable), "0.5 kg"),
        ("custom:close_grip_push_up", Some(Bodyweight), "not rounded"),
        ("custom:hammer_curl", Some(Dumbbell), "dumbbells"),
        ("custom:leg_extension", Some(Machine), "2.5 kg"),
        ("custom:machine_shoulder_press", Some(Machine), "2.5 kg"),
        ("custom:one_arm_dumbbell_row", Some(Dumbbell), "dumbbells"),
        ("custom:parallel_bar_dip", Some(Bodyweight), "not rounded"),
        ("custom:preacher_curl", Some(Barbell), "2.5 kg"),
        ("custom:reverse_fly", Some(Dumbbell), "dumbbells"),
        ("custom:seated_barbell_press", Some(Barbell), "plates"),
        ("custom:seated_leg_curl", Some(Machine), "2.5 kg"),
        ("custom:seated_row", Some(Machine), "0.5 kg"),
        ("custom:straight_arm_pulldown", Some(Cable), "2.5 kg"),
        ("custom:weighted_bench_dip", Some(Bodyweight), "0.5 kg"),
        ("db_seated_press", Some(Dumbbell), "dumbbells"),
        ("deadlift", Some(Barbell), "plates"),
        ("dumbbell_lateral_raise", Some(Dumbbell), "dumbbells"),
        ("face_pull", Some(Cable), "0.5 kg"),
        ("feet_up_bench_press", Some(Barbell), "plates"),
        ("high_bar_pin_squat", Some(Barbell), "plates"),
        ("high_bar_squat", Some(Barbell), "plates"),
        ("incline_db_bench", Some(Dumbbell), "dumbbells"),
        ("incline_dumbbell_press", Some(Dumbbell), "dumbbells"),
        ("lat_pulldowns", Some(Cable), "2.5 kg"),
        ("lateral_raises", Some(Dumbbell), "dumbbells"),
        ("leg_curl", Some(Machine), "2.5 kg"),
        ("leg_press", Some(Machine), "5 kg"),
        ("leg_press_or_hack_squat", None, "0.5 kg"),
        ("legless_bench_press", Some(Barbell), "plates"),
        ("neutral_underhand_lat_pulldown", Some(Cable), "2.5 kg"),
        ("overhead_press", Some(Barbell), "plates"),
        ("paused_bench_press", Some(Barbell), "plates"),
        ("paused_deadlift", Some(Barbell), "plates"),
        ("pendlay_row", Some(Barbell), "plates"),
        ("pull_up", Some(Bodyweight), "not rounded"),
        ("pull_ups", Some(Bodyweight), "not rounded"),
        ("romanian_deadlift", Some(Barbell), "plates"),
        ("seated_dumbbell_press", Some(Dumbbell), "dumbbells"),
        ("secondary_bench_press", Some(Barbell), "plates"),
        ("select_assistance_press", None, "0.5 kg"),
        ("slingshot_bench", Some(Barbell), "plates"),
        ("squat", Some(Barbell), "plates"),
        ("standing_barbell_press", Some(Barbell), "plates"),
        ("walking_lunge", Some(Mixed), "0.5 kg"),
        ("weighted_back_extension", Some(Bodyweight), "0.5 kg"),
        ("weighted_pull_up", Some(Bodyweight), "0.5 kg"),
        ("wide_grip_lat_pulldown", Some(Cable), "2.5 kg"),
    ];

    #[test]
    fn every_exercise_of_the_built_in_programs_is_loaded_with_the_right_thing() {
        let place = place(WeightUnit::Kg);
        let mut found = BTreeSet::new();
        for template in builtin::all().unwrap() {
            let program = convert(&template).program;
            let weeks = program.blocks.iter().flat_map(|block| &block.weeks);
            for slot in weeks.flat_map(|week| &week.days).flat_map(|day| &day.slots) {
                let kind = place.loading(&slot.exercise).kind;
                let made = made(place.equipment_for(&slot.exercise));
                found.insert((slot.exercise.id.clone(), kind, made));
            }
        }
        let listed = LOADED.map(|(id, kind, made)| (id.to_string(), kind, made.to_string()));
        assert_eq!(found, listed.into_iter().collect());
    }

    #[test]
    fn a_dumbbell_lift_is_rounded_to_the_dumbbells_there_are() {
        let near = |unit, wanted: f64| {
            let place = place(unit);
            let wanted = Weight::new(wanted, unit).unwrap();
            let press = Exercise::named("db_seated_press", "");
            let loaded = place.equipment_for(&press).unwrap().nearest(wanted.mass());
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
    fn a_choice_an_unknown_exercise_and_an_exercise_of_the_lifter_have_their_steps() {
        let mut stack = built_in().iter().find(|one| one.id == "leg_curl").unwrap().clone();
        stack.id = "user-exercise:1".to_string();
        stack.origin = Origin::Own;
        stack.step = Weight::lbs(7.0).unwrap();
        let place = Place::standard(WeightUnit::Lbs, Arc::new(Library::new(vec![stack]))).unwrap();
        let made = |id: &str| made(place.equipment_for(&Exercise::named(id, "")));
        assert_eq!(made("user-exercise:1"), "7 lb");
        assert_eq!(made("leg_curl"), "5 lb");
        assert_eq!(made("nobody_knows"), "2.5 lb");
        // A choice between barbell lifts, and one between anything.
        assert_eq!(made("auxiliary_squat"), "plates");
        assert_eq!(made("abdominal_training"), "2.5 lb");
        // The program knows it better.
        let mut curl = Exercise::named("bicep_curls", "");
        curl.equipment = Some(Dumbbell);
        assert!(matches!(place.equipment_for(&curl), Some(Equipment::Listed(_))));
        assert!(place.loading(&curl).per_hand);
    }
}
