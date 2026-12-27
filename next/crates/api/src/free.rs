//! Training without a plan: the lifter picks exercises, each comes with the sets of last
//! time, and the workout starts with what they make of it. No program moves by it.

use std::cmp::Reverse;

use fittin_core::Loads;
use fittin_engine::run::PlannedCopy;
use fittin_plan::program::{Exercise, Reps, Role, Text};
use fittin_session::{Aim, Entry, MAX_ENTRIES, MAX_SETS, Observed, Set, Start};

use crate::Core;
use crate::convert::{bad, core_weight_or_none, mass, weight};
use crate::exercises::chosen;
use crate::last_time::{LastTime, Sought};
use crate::place::Place;
use crate::wire::{DoneSet, ExerciseName, Failure, FreeExercise, FreeSuggestion};

/// What 1.x gives an exercise that was never done.
const SETS: u32 = 3;
const REPS: u32 = 12;
const SECONDS: u32 = 30;
const REST: u32 = 90;

/// More than anyone does or holds in one set.
const MAX_REPS: u32 = 3600;

/// Equal sets like those of last time: as many, with the weight most of them had (the
/// lighter one when two had as many), and the reps of the first set with it.
fn like_last_time(sets: &[DoneSet]) -> Option<(u32, DoneSet)> {
    let times = |one: &DoneSet| sets.iter().filter(|other| other.weight == one.weight).count();
    let heavy = |one: &DoneSet| one.weight.and_then(|one| mass(one).ok());
    // The last one of the best: the first set of that weight, as they are turned round.
    let set = sets.iter().rev().max_by_key(|one| (times(one), Reverse(heavy(one))))?;
    Some((sets.len().min(MAX_SETS) as u32, *set))
}

fn suggestion(
    exercise: &Exercise,
    name: ExerciseName,
    timed: bool,
    last: LastTime,
    place: &Place,
) -> FreeSuggestion {
    let (sets, reps, last_weight) = match like_last_time(&last.sets) {
        Some((sets, set)) => (sets, set.reps, set.weight),
        None => (SETS, if timed { SECONDS } else { REPS }, None),
    };
    // Last time may have been in another gym.
    let here = last_weight.and_then(|last| {
        let Some(equipment) = place.equipment_for(exercise) else { return Some(last) };
        Some(weight(equipment.nearest(mass(last).ok()?).weight()))
    });
    let loading = place.loading(exercise);
    FreeSuggestion {
        work: FreeExercise { exercise: name, sets, reps, weight: here },
        timed,
        equipment: loading.kind.map(Into::into),
        per_hand: loading.per_hand,
        last_time: last.sets,
        last_time_at: last.at,
    }
}

fn entry(number: usize, exercise: Exercise, work: &FreeExercise, timed: bool, aim: Aim) -> Entry {
    let id = format!("e{}", number + 1);
    let reps = if timed { Reps::Seconds(work.reps) } else { Reps::Fixed(work.reps) };
    let sets = (1..=work.sets).map(|number| Set {
        id: format!("{id}s{number}"),
        role: Role::Work,
        planned: Some(PlannedCopy { weight: aim.weight, reps, rpe: None, optional: false }),
        back_off: None,
        rated: None,
        drops: Vec::new(),
        aim,
        done: None,
        done_at: None,
        dropped: Vec::new(),
        observed: Observed::default(),
        note: String::new(),
        skipped: false,
    });
    Entry {
        sets: sets.collect(),
        id,
        exercise,
        slot: None,
        swapped_from: None,
        superset: None,
        tier: None,
        rest_seconds: Some(REST),
        hint: Text::default(),
        skipped: false,
        note: String::new(),
        removed: Vec::new(),
    }
}

impl Core {
    pub(crate) fn free_suggestions(
        &self,
        names: &[ExerciseName],
    ) -> Result<Vec<FreeSuggestion>, Failure> {
        let shown = self.shown()?;
        let library = self.store.library()?;
        let place = self.place()?;
        let exercises = names.iter().map(|name| chosen(&library, name));
        let exercises = exercises.collect::<Result<Vec<_>, _>>()?;
        let sought = exercises
            .iter()
            .map(|exercise| Sought { exercise: shown.known_id(exercise), work: None });
        let last = self.last_times(&sought.collect::<Vec<_>>(), &shown, None)?;
        let known = exercises.iter().zip(last);
        Ok(known
            .map(|(exercise, last)| {
                let name = shown.exercise_name(exercise);
                suggestion(exercise, name, shown.timed(exercise), last, &place)
            })
            .collect())
    }

    pub(crate) fn start_free(&mut self, id: &str, work: &[FreeExercise]) -> Result<(), Failure> {
        if work.len() > MAX_ENTRIES {
            return Err(bad(format!("a workout has at most {MAX_ENTRIES} exercises")));
        }
        let shown = self.shown()?;
        let library = self.store.library()?;
        let entries = work.iter().enumerate().map(|(number, one)| {
            if !(1..=MAX_SETS as u32).contains(&one.sets) {
                return Err(bad(format!("an exercise has 1 to {MAX_SETS} sets, not {}", one.sets)));
            }
            if !(1..=MAX_REPS).contains(&one.reps) {
                return Err(bad(format!("a set has 1 to {MAX_REPS} reps, not {}", one.reps)));
            }
            let exercise = chosen(&library, &one.exercise)?;
            let weight = core_weight_or_none(one.weight)?;
            let timed = shown.timed(&exercise);
            Ok(entry(number, exercise, one, timed, Aim { weight, reps: Some(one.reps) }))
        });
        let entries = entries.collect::<Result<Vec<_>, Failure>>()?;
        let at = self.now_ms();
        self.start_from(id, |_| Ok(Start { at, entries, ..Start::default() }))
    }
}
