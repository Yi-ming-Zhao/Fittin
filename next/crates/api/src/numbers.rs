//! Numbers worked out from workouts: estimated one-rep maxes, how long a day takes, what a
//! workout adds up to, the months of the history and which lifts are the milestone lifts
//! (`openspec/changes/fittin-2-0/design.md`, "Numbers for the screens"). A number that
//! cannot be known is left out, never made up.

use std::collections::BTreeMap;

use fittin_analytics::{Day, estimate};
use fittin_core::{OneRepMaxFormula, Weight, WeightUnit};
use fittin_engine::run::{Performed, PlannedCopy};
use fittin_plan::program::{MaxSource, Program, Reps, Role, Slot, Start};
use fittin_session::{Entry, REST_AFTER_WARMUP, Set, Workout};

use crate::convert::{bad, done, ms, weight, wire_unit};
use crate::wire::{self, BestSet, Failure, MonthView, Totals};
use crate::{Core, Shown};

/// Seconds to do one set.
const WORK_SECONDS: u64 = 40;
/// The rest after a set whose slot names none.
const REST_AFTER_WORK: u32 = 120;

/// About how long these sets take, each with its role and the rest of its slot: 40
/// seconds for a set and the rest after it, except after the last one, in minutes rounded
/// up to 5. A warm-up needs no more than a minute of rest, whatever the slot says.
pub(crate) fn minutes(sets: impl IntoIterator<Item = (Role, Option<u32>)>) -> u32 {
    let (mut seconds, mut last_rest) = (0, 0);
    for (role, rest) in sets {
        let rest = match role {
            Role::Warmup => rest.unwrap_or(REST_AFTER_WARMUP).min(REST_AFTER_WARMUP),
            Role::Work => rest.unwrap_or(REST_AFTER_WORK),
        };
        seconds += WORK_SECONDS + u64::from(rest);
        last_rest = u64::from(rest);
    }
    let seconds = seconds - last_rest;
    (seconds.div_ceil(300) * 5) as u32
}

/// The estimated one-rep max of a set as it was done, in the unit of its weight.
pub(crate) fn e1rm(done: &Performed, formula: OneRepMaxFormula) -> Option<Weight> {
    estimate(done.weight, done.reps, done.rpe, formula).map(|estimate| estimate.weight)
}

/// Whether the sets of an exercise count seconds: one of them is planned so. A set the
/// lifter added then counts seconds too.
pub(crate) fn timed(entry: &Entry) -> bool {
    let seconds =
        |set: &Set| matches!(set.planned, Some(PlannedCopy { reps: Reps::Seconds(_), .. }));
    entry.sets.iter().any(seconds)
}

/// The estimated one-rep max of a set of an exercise that counts seconds or not: only a
/// work set that is done has one.
pub(crate) fn set_e1rm(timed: bool, set: &Set, formula: OneRepMaxFormula) -> Option<Weight> {
    if timed || set.role != Role::Work || !set.observed.is_comparable() {
        return None;
    }
    e1rm(&set.done?, formula)
}

/// Nanograms in a thousandth of a unit.
fn nanograms_per_milli(unit: WeightUnit) -> i128 {
    match unit {
        WeightUnit::Kg => 1_000_000_000,
        WeightUnit::Lbs => 453_592_370,
    }
}

/// A sum of nanograms that is not negative, as a weight of `unit` to the nearest
/// thousandth, halves up. It may be heavier than any one weight.
pub(crate) fn total(nanograms: i128, unit: WeightUnit) -> wire::Weight {
    let per = nanograms_per_milli(unit);
    let milli = (nanograms + per / 2) / per;
    wire::Weight { value: milli as f64 / 1000.0, unit: wire_unit(unit) }
}

/// A difference of nanograms as a weight of `unit`, rounded like [`total`] by its size:
/// negative when it is less than nothing, and never `-0`.
pub(crate) fn difference(nanograms: i128, unit: WeightUnit) -> wire::Weight {
    let size = total(nanograms.abs(), unit);
    let value = if nanograms < 0 { -size.value } else { size.value };
    wire::Weight { value, ..size }
}

/// Weight times reps, in nanograms, so that kilograms and pounds add up exactly.
fn times(weight: Option<Weight>, reps: u32) -> i128 {
    weight.map_or(0, |weight| i128::from(weight.mass().nanograms())) * i128::from(reps)
}

/// What followed a set without a rest. A set that counts seconds has no volume.
pub(crate) fn drops_volume(timed: bool, set: &Set) -> i128 {
    let drops = set.dropped.iter().filter(|_| !timed);
    drops.map(|drop| times(drop.weight, drop.reps)).sum()
}

/// The volume of a set as it was done, with its drops.
pub(crate) fn set_volume(timed: bool, set: &Set) -> i128 {
    let own = set.done.filter(|_| !timed).map_or(0, |done| times(done.weight, done.reps));
    own + drops_volume(timed, set)
}

/// What a workout adds up to, before it is shown.
struct Tally<'w> {
    volume: i128,
    sets_done: u32,
    sets_planned: u32,
    /// The entry, the set as done, and its estimate.
    best: Option<(&'w Entry, Performed, Weight)>,
}

/// Work sets of the exercises that are not skipped.
fn tally(workout: &Workout, formula: OneRepMaxFormula) -> Tally<'_> {
    let mut tally = Tally { volume: 0, sets_done: 0, sets_planned: 0, best: None };
    for entry in workout.entries.iter().filter(|entry| !entry.skipped) {
        let timed = timed(entry);
        for set in entry.sets.iter().filter(|set| set.role == Role::Work) {
            tally.sets_planned += 1;
            let Some(done) = set.done else { continue };
            tally.sets_done += 1;
            tally.volume += set_volume(timed, set);
            let Some(estimate) = set_e1rm(timed, set, formula) else { continue };
            // Of equal ones, the first counts.
            if tally.best.is_none_or(|(_, _, best)| estimate.mass() > best.mass()) {
                tally.best = Some((entry, done, estimate));
            }
        }
    }
    tally
}

pub(crate) fn totals(workout: &Workout, shown: &Shown) -> Totals {
    let tally = tally(workout, shown.formula);
    let duration = workout.finished_at.map(|finished| finished - workout.started_at);
    Totals {
        volume: total(tally.volume, shown.unit),
        sets_done: tally.sets_done,
        sets_planned: tally.sets_planned,
        duration: duration.filter(|duration| *duration > 0).map(ms),
        best: tally.best.map(|(entry, set, e1rm)| BestSet {
            exercise: shown.exercise_name(&entry.exercise),
            done: done(set),
            e1rm: weight(e1rm),
        }),
    }
}

const MINUTE_MS: i64 = 60_000;
/// The furthest a time zone is from UTC, in minutes, as far as dates of the app go.
const MAX_OFFSET_MINUTES: u32 = 18 * 60;

/// The offset of a time zone from UTC in milliseconds.
pub(crate) fn offset_ms(minutes: i32) -> Result<i64, Failure> {
    if minutes.unsigned_abs() > MAX_OFFSET_MINUTES {
        return Err(bad(format!("{minutes} minutes is not the offset of a time zone")));
    }
    Ok(i64::from(minutes) * MINUTE_MS)
}

/// The lifts 1.x kept a max for. When a program has some of them, only they are
/// milestones: its other lifts with a max of their own are estimates 1.x kept for a
/// single exercise.
const MAIN_LIFTS: [&str; 4] = ["squat", "bench", "deadlift", "overhead_press"];

/// The main exercise of each lift with a max of its own (of the main lifts, when the
/// program has any): the first slot that rests on its max, through its lift or the start
/// of its track. By the id under which the library knows it.
pub(crate) fn main_exercises(program: &Program, shown: &Shown) -> Vec<String> {
    let own: Vec<&str> = program
        .lifts
        .iter()
        .filter(|lift| matches!(lift.max, MaxSource::Own(_)))
        .map(|lift| lift.id.as_str())
        .collect();
    let main: Vec<&str> = own.iter().copied().filter(|id| MAIN_LIFTS.contains(id)).collect();
    let lifts = if main.is_empty() { own } else { main };
    let weeks = program.blocks.iter().flat_map(|block| &block.weeks);
    let slots: Vec<&Slot> = weeks.flat_map(|week| &week.days).flat_map(|day| &day.slots).collect();
    let starts_from = |track: &str, lift: &str| {
        let track = program.tracks.iter().find(|known| known.id == track);
        track.is_some_and(
            |track| matches!(&track.start, Start::OfMax { lift: of, .. } if of == lift),
        )
    };
    let mut exercises: Vec<String> = Vec::new();
    for lift in lifts {
        let rests_on = |slot: &&&Slot| {
            slot.lift.as_deref() == Some(lift)
                || slot.track.as_deref().is_some_and(|track| starts_from(track, lift))
        };
        let Some(slot) = slots.iter().find(rests_on) else { continue };
        let id = shown.known_id(&slot.exercise);
        if !exercises.contains(&id) {
            exercises.push(id);
        }
    }
    exercises
}

impl Core {
    pub(crate) fn months(&self, offset_minutes: i32) -> Result<Vec<MonthView>, Failure> {
        let offset = offset_ms(offset_minutes)?;
        let shown = self.shown()?;
        let mut months: BTreeMap<(i32, u32), (u32, i128)> = BTreeMap::new();
        for row in self.store.finished_workouts()? {
            let Some(workout) = self.store.workout_now(&row.id)? else { continue };
            let day = Day::at(workout.started_at, offset).date();
            let month = months.entry((day.year, day.month)).or_default();
            month.0 += 1;
            month.1 += tally(&workout, shown.formula).volume;
        }
        let months = months.into_iter().rev();
        Ok(months
            .map(|((year, month), (sessions, volume))| MonthView {
                year,
                month,
                sessions,
                volume: total(volume, shown.unit),
            })
            .collect())
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_day_with_no_sets_takes_no_time_and_the_rest_after_the_last_set_does_not_count() {
        assert_eq!(minutes([]), 0);
        // 40 seconds: up to 5 minutes.
        assert_eq!(minutes([(Role::Work, Some(600))]), 5);
        // 40 + 220 + 40 is 300 seconds: exactly 5 minutes, and one second more is 10.
        assert_eq!(minutes([(Role::Work, Some(220)), (Role::Warmup, None)]), 5);
        assert_eq!(minutes([(Role::Work, Some(221)), (Role::Warmup, None)]), 10);
        // Without a rest of the slot: a minute after a warm-up, two after a work set.
        // 3 x 40 + 60 + 60 is 240 seconds, and 3 x 40 + 120 + 120 is 360.
        let warm_ups = [(Role::Warmup, None), (Role::Warmup, None), (Role::Work, Some(0))];
        assert_eq!(minutes(warm_ups), 5);
        let work = [(Role::Work, None), (Role::Work, None), (Role::Warmup, Some(0))];
        assert_eq!(minutes(work), 10);
        // The long rest of a slot is for its work sets: 3 x 40 + 60 + 60 again.
        let slot = Some(600);
        assert_eq!(minutes([(Role::Warmup, slot), (Role::Warmup, slot), (Role::Work, slot)]), 5);
        // A shorter one is for all of them: 3 x 40 + 2 x 90 is 300, 3 x 40 + 2 x 60 less.
        assert_eq!(minutes([(Role::Warmup, Some(30)); 5]), 10);
        assert_eq!(minutes([(Role::Warmup, Some(25)); 5]), 5);
    }
}
