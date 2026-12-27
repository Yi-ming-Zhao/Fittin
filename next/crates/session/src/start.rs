//! A workout from a day of a program.

use fittin_engine::run::{PlannedDay, PlannedSet, PlannedSlot};
use fittin_plan::program::{Program, Reps, Slot};

use crate::record::{Source, Start};
use crate::workout::{Aim, Entry, Observed, Set};

/// The start of a workout for a planned day: every slot with its sets as they were
/// suggested. From here on the workout does not need the program.
///
/// Entries are named `e1`, `e2`, ... and their sets `e1s1`, `e1s2`, ...; what the lifter
/// adds later gets ids from the commands.
pub fn from_day(program: &Program, plan: &PlannedDay, run: &str, at: i64) -> Start {
    let week = plan.day.week;
    let day = program
        .blocks
        .get(week.block as usize)
        .and_then(|block| block.weeks.get(week.week as usize))
        .and_then(|week| week.days.get(plan.day.day as usize));
    let entries = plan
        .slots
        .iter()
        .filter_map(|planned| Some((planned, day?.slots.get(planned.slot as usize)?)))
        .map(|(planned, slot)| entry(planned, slot))
        .collect();
    let source = Some(Source { run: run.to_string(), day: plan.day });
    Start { at, source, entries, ..Start::default() }
}

fn entry(planned: &PlannedSlot, slot: &Slot) -> Entry {
    let id = format!("e{}", planned.slot + 1);
    // The sets of the program keep their ids, with and without a warm-up before them.
    let warm_ups = planned.warm_ups.iter().enumerate().map(|(index, set)| ('w', index, set));
    let sets = planned.sets.iter().enumerate().map(|(index, set)| ('s', index, set));
    let sets = warm_ups.chain(sets).map(|(kind, index, set)| Set {
        id: format!("{id}{kind}{}", index + 1),
        role: set.role,
        planned: Some(set.copy()),
        back_off: set.back_off,
        rated: set.rated,
        drops: set.drops.clone(),
        aim: aim(set),
        done: None,
        done_at: None,
        dropped: Vec::new(),
        observed: Observed::default(),
        note: String::new(),
        skipped: false,
    });
    Entry {
        sets: sets.collect(),
        exercise: slot.exercise.clone(),
        slot: Some(planned.slot),
        swapped_from: None,
        superset: slot.superset.clone(),
        tier: slot.tier.clone(),
        rest_seconds: slot.rest_seconds,
        hint: slot.note.clone(),
        skipped: false,
        note: String::new(),
        removed: Vec::new(),
        id,
    }
}

/// The suggestion as the first aim. Reps are filled in only when there is one number to
/// do; for a range or "as many as possible" the lifter says how many it was.
fn aim(set: &PlannedSet) -> Aim {
    let reps = match set.reps {
        Reps::Fixed(reps) | Reps::Seconds(reps) => Some(reps),
        Reps::Range { .. } | Reps::Amrap { .. } => None,
    };
    Aim { weight: set.target.weight(), reps }
}
