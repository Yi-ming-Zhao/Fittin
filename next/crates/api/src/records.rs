//! What a finished workout has that the lifter never did before.
//!
//! Each exercise is compared with every workout before it (design D5). A first time sets no
//! record: there is nothing to compare it with.

use std::collections::{BTreeMap, BTreeSet};

use fittin_core::Weight;
use fittin_engine::run::Performed;
use fittin_plan::program::Role;
use fittin_session::{Entry, Set, Workout};

use crate::convert::{done, weight};
use crate::numbers::{e1rm, timed};
use crate::wire::{Failure, NewRecord, RecordKind};
use crate::{Core, Shown};

/// The work sets of an exercise that were done with a weight.
fn lifted(entry: &Entry) -> impl Iterator<Item = (&Set, Performed, Weight)> {
    let work = entry.sets.iter().filter(|set| set.role == Role::Work && !timed(entry));
    work.filter_map(|set| {
        let done = set.done.filter(|done| done.reps > 0)?;
        Some((set, done, done.weight.filter(|weight| !weight.is_zero())?))
    })
}

impl Core {
    /// The records of a finished workout, in the order of its exercises.
    pub(crate) fn records(
        &self,
        workout: &Workout,
        shown: &Shown,
    ) -> Result<Vec<NewRecord>, Failure> {
        if workout.finished_at.is_none() || workout.discarded_at.is_some() {
            return Ok(Vec::new());
        }
        let ids: Vec<String> =
            workout.entries.iter().map(|entry| shown.known_id(&entry.exercise)).collect();
        let mut before: BTreeMap<&str, Vec<(Performed, Weight)>> = BTreeMap::new();
        for row in self.store.finished_workouts()? {
            if (row.started_at_ms, row.id.as_str()) >= (workout.started_at, workout.id.as_str()) {
                continue;
            }
            let Some(earlier) = self.store.workout_now(&row.id)? else { continue };
            for entry in &earlier.entries {
                let id = shown.known_id(&entry.exercise);
                if let Some(id) = ids.iter().find(|known| **known == id) {
                    let sets = lifted(entry).map(|(_, done, weight)| (done, weight));
                    before.entry(id).or_default().extend(sets);
                }
            }
        }

        let mut records = Vec::new();
        let mut told = BTreeSet::new();
        for (entry, id) in workout.entries.iter().zip(&ids) {
            let Some(before) = before.get(id.as_str()).filter(|_| told.insert(id)) else {
                continue;
            };
            // The same exercise may come twice in a workout.
            let same = workout.entries.iter().zip(&ids).filter(|(_, other)| *other == id);
            let sets: Vec<_> = same.flat_map(|(entry, _)| lifted(entry)).collect();
            let mut add = |set: &Set, performed: Performed, kind: RecordKind| {
                records.push(NewRecord {
                    exercise: shown.exercise_name(&entry.exercise),
                    set: set.id.clone(),
                    done: done(performed),
                    kind,
                });
            };
            let estimate = |done: &Performed| e1rm(done, shown.formula);
            let highest = before.iter().filter_map(|(done, _)| estimate(done));
            let today = sets.iter().filter_map(|(set, done, _)| Some((estimate(done)?, set, done)));
            if let Some(highest) = highest.max_by_key(|max| max.mass())
                && let Some((max, set, done)) = first_highest(today, |(max, _, _)| *max)
                && max.mass() > highest.mass()
            {
                let kind = RecordKind::EstimatedMax { e1rm: weight(max), before: weight(highest) };
                add(set, *done, kind);
            }
            let heavier = sets.iter().filter_map(|(set, done, lifted)| {
                let as_many = before.iter().filter(|(earlier, _)| earlier.reps >= done.reps);
                let heaviest = as_many.map(|(_, weight)| *weight).max_by_key(|w| w.mass())?;
                (lifted.mass() > heaviest.mass()).then_some((*lifted, set, done, heaviest))
            });
            if let Some((_, set, done, heaviest)) = first_highest(heavier, |(weight, ..)| *weight) {
                add(set, *done, RecordKind::Weight { before: weight(heaviest) });
            }
        }
        Ok(records)
    }
}

/// The one with the highest weight, and of equal ones the first.
fn first_highest<T>(items: impl Iterator<Item = T>, by: impl Fn(&T) -> Weight) -> Option<T> {
    items.reduce(|best, item| if by(&item).mass() > by(&best).mass() { item } else { best })
}
