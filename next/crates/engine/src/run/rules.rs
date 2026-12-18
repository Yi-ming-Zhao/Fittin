//! Whether a rule's condition holds for what was lifted (audit B6, B7).
//!
//! The conditions compare each set with the copy of what was suggested for it, which the
//! workout carries. So a session is judged by what the lifter was asked to do that day.

use fittin_core::Weight;
use fittin_plan::program::{Reps, When};

use super::state::{Performed, PlannedCopy, SetDone};

/// `sets` are the work sets of one track in one workout, in the order they were done.
pub(super) fn holds(when: &When, sets: &[&SetDone]) -> bool {
    match when {
        When::AllSetsDone => all_met(sets, least) == Some(true),
        When::AnySetMissed => all_met(sets, least) == Some(false),
        When::TopOfRange => all_met(sets, most) == Some(true),
        When::LastSetReps { at_least } => {
            sets.iter().rev().find_map(|set| set.done.map(|done| (set.planned, done))).is_some_and(
                |(planned, done)| {
                    done.reps >= *at_least
                        && planned.is_none_or(|planned| heavy_enough(planned.weight, done.weight))
                },
            )
        }
        When::RpeAtMost(limit) => {
            let mut recorded = sets.iter().filter_map(|set| set.done?.rpe).peekable();
            recorded.peek().is_some() && recorded.all(|rpe| rpe <= *limit)
        }
        When::RpeAsPlanned => sets.iter().all(|set| {
            let recorded = set.done.and_then(|done| done.rpe);
            let target = set.planned.and_then(|planned| planned.rpe);
            !matches!((recorded, target), (Some(recorded), Some(target)) if recorded > target)
        }),
        When::TotalRepsDone => {
            let planned = sets
                .iter()
                .filter_map(|set| set.planned)
                .filter(|planned| !planned.optional)
                .map(|planned| u64::from(least(planned.reps)));
            // Only planned sets count: an extra set with any weight makes up for nothing.
            let done = sets
                .iter()
                .filter_map(|set| Some((set.planned?, set.done?)))
                .filter(|(planned, done)| heavy_enough(planned.weight, done.weight))
                .map(|(_, done)| u64::from(done.reps));
            let needed: u64 = planned.sum();
            needed > 0 && done.sum::<u64>() >= needed
        }
        When::Always => true,
        When::All(parts) => !parts.is_empty() && parts.iter().all(|part| holds(part, sets)),
    }
}

/// Whether every planned set reached `needed(its reps)` at no less than its weight.
/// A set that may be left out counts only when it was done. `None` when no planned set
/// is left to judge.
fn all_met(sets: &[&SetDone], needed: fn(Reps) -> u32) -> Option<bool> {
    let mut judged = sets
        .iter()
        .filter_map(|set| Some((set.planned?, set.done)))
        .filter(|(planned, done)| !(planned.optional && done.is_none()))
        .peekable();
    judged.peek()?;
    Some(judged.all(|(planned, done)| done.is_some_and(|done| met(planned, done, needed))))
}

fn met(planned: PlannedCopy, done: Performed, needed: fn(Reps) -> u32) -> bool {
    done.reps >= needed(planned.reps) && heavy_enough(planned.weight, done.weight)
}

/// A set without a planned weight is never too light.
fn heavy_enough(planned: Option<Weight>, done: Option<Weight>) -> bool {
    match (planned, done) {
        (None, _) => true,
        (Some(planned), Some(done)) => done.mass() >= planned.mass(),
        (Some(_), None) => false,
    }
}

/// The fewest reps that do what was asked.
fn least(reps: Reps) -> u32 {
    match reps {
        Reps::Fixed(reps) | Reps::Seconds(reps) => reps,
        Reps::Range { min, .. } | Reps::Amrap { min, .. } => min,
    }
}

/// The reps at which there is nothing more to reach.
fn most(reps: Reps) -> u32 {
    match reps {
        Reps::Fixed(reps) | Reps::Seconds(reps) => reps,
        Reps::Range { max, .. } => max,
        Reps::Amrap { min, cap } => cap.unwrap_or(min),
    }
}
