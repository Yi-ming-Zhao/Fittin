//! Warm-up sets for lifts with a bar, where the program has none.
//!
//! They are part of the plan of a day, like its other sets, and stay with the workout. The
//! first lift of each movement gets them: after squats nobody needs an empty bar for front
//! squats. The lifter can turn them off for an exercise.

use std::collections::BTreeSet;

use fittin_core::{Equipment, warm_ups};
use fittin_engine::run::{DayRef, PlannedDay, PlannedSet, State, Target, plan_day};
use fittin_library::{Found, Movement};
use fittin_plan::program::{Exercise, Program, Reps, Role};

use crate::convert::bad;
use crate::home::day_of;
use crate::place::Place;
use crate::wire::{ExerciseView, Failure};
use crate::{Core, Shown};

/// The setting with the exercises that get none, as a JSON list of ids of the library.
const WITHOUT: &str = "without_warm_ups";

/// What the plan of a day rests on besides the program and the run.
pub(crate) struct Planner<'a> {
    pub(crate) place: &'a Place,
    pub(crate) shown: &'a Shown,
    without: BTreeSet<String>,
}

impl Core {
    pub(crate) fn planner<'a>(
        &self,
        place: &'a Place,
        shown: &'a Shown,
    ) -> Result<Planner<'a>, Failure> {
        Ok(Planner { place, shown, without: self.without_warm_ups()? })
    }

    fn without_warm_ups(&self) -> Result<BTreeSet<String>, Failure> {
        let Some(saved) = self.store.setting(WITHOUT)? else { return Ok(BTreeSet::new()) };
        serde_json::from_str(&saved).map_err(|error| Failure::Storage { detail: error.to_string() })
    }

    /// See `wire::ExerciseView::warm_ups`. `id` is that of the library.
    pub(crate) fn has_warm_ups(&self, id: &str) -> Result<Option<bool>, Failure> {
        let place = self.place()?;
        let made_with = place.equipment_for(&Exercise::named(id, ""));
        let plates = matches!(made_with, Some(Equipment::Plates(_)));
        Ok(if plates { Some(!self.without_warm_ups()?.contains(id)) } else { None })
    }

    pub(crate) fn set_warm_ups(&mut self, id: &str, on: bool) -> Result<ExerciseView, Failure> {
        let view = self.exercise(id)?;
        if view.warm_ups.is_none() {
            return Err(bad(format!("{id} is not loaded with plates")));
        }
        let mut without = self.without_warm_ups()?;
        if on {
            without.remove(&view.card.id);
        } else {
            without.insert(view.card.id);
        }
        let list = serde_json::to_string(&without)
            .map_err(|error| Failure::Bug { detail: error.to_string() })?;
        let now = self.now_ms();
        self.store.set_setting(WITHOUT, &list, now)?;
        self.exercise(id)
    }
}

impl Planner<'_> {
    /// The sets of a day as they are suggested now, with the warm-ups the program leaves out.
    pub(crate) fn plan(&self, program: &Program, state: &State, at: DayRef) -> Option<PlannedDay> {
        let mut plan = plan_day(program, state, at, self.place)?;
        // The movements the lifter is warm for.
        let mut warm: BTreeSet<(Option<Movement>, String)> = BTreeSet::new();
        for (planned, slot) in plan.slots.iter_mut().zip(&day_of(program, at)?.slots) {
            let Some(Equipment::Plates(rack)) = self.place.equipment_for(&slot.exercise) else {
                continue;
            };
            let id = self.shown.known_id(&slot.exercise);
            let known = self.shown.library.find(&slot.exercise.id, slot.exercise.names());
            let movement = known.and_then(Found::exercise).map(|known| known.movement);
            // Of an exercise that nobody knows only the id says whether it is another one.
            let name = if movement.is_some() { String::new() } else { id.clone() };
            let first = warm.insert((movement, name));
            let has_own = planned.sets.iter().any(|set| set.role == Role::Warmup);
            if has_own || !first || self.without.contains(&id) {
                continue;
            }
            let work = planned.sets.iter().find(|set| set.role == Role::Work);
            let work = work.and_then(|set| Some((set.target.weight()?, least_reps(set.reps)?)));
            let Some((work, reps)) = work else { continue };
            let from_floor = movement == Some(Movement::Hinge);
            let sets = warm_ups(rack, work, reps, from_floor).into_iter();
            planned.warm_ups = sets
                .map(|warm_up| PlannedSet {
                    role: Role::Warmup,
                    reps: Reps::Fixed(warm_up.reps),
                    rpe: None,
                    optional: true,
                    back_off: None,
                    rated: None,
                    target: Target::Loaded(warm_up.load),
                    drops: Vec::new(),
                })
                .collect();
        }
        Some(plan)
    }
}

/// `None` for a time.
fn least_reps(reps: Reps) -> Option<u32> {
    match reps {
        Reps::Fixed(reps) | Reps::Range { min: reps, .. } | Reps::Amrap { min: reps, .. } => {
            Some(reps)
        }
        Reps::Seconds(_) => None,
    }
}
