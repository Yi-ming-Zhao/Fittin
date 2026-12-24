//! Numbers worked out from workouts: estimated one-rep maxes, how long a day takes, what a
//! workout adds up to, the months of the history and the trends of the milestone lifts
//! (`openspec/changes/fittin-2-0/design.md`, "Numbers for the screens"). A number that
//! cannot be known is left out, never made up.

use std::collections::BTreeMap;

use fittin_core::load::chart;
use fittin_core::{Mass, OneRepMaxFormula, Weight, WeightUnit, estimate_one_rep_max};
use fittin_engine::run::{Performed, PlannedCopy};
use fittin_plan::program::{MaxSource, Program, Reps, Role, Slot, Start};
use fittin_session::{Entry, Set, Workout};

use crate::convert::{bad, done, ms, share, weight, wire_unit};
use crate::home::{Running, exercise_name};
use crate::wire::{self, BestSet, ExerciseName, Failure, LiftTrend, MonthView, Totals};
use crate::{Core, Shown};

/// Seconds to do one set.
const WORK_SECONDS: u64 = 40;
/// The rest after a set whose slot names none.
const REST_AFTER_WORK: u32 = 120;
const REST_AFTER_WARMUP: u32 = 60;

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

/// No estimate is made from more reps than this.
const MAX_E1RM_REPS: u32 = 12;

/// The estimated one-rep max of a set as it was done, in the unit of its weight (design
/// D5): none without a weight or outside 1 to 12 reps; a single is its own max; with an
/// RPE the lifter entered, the RPE chart; otherwise `formula`. None when the chart has no
/// value for the reps at that RPE: the formula would take the set for one to failure.
pub(crate) fn e1rm(done: &Performed, formula: OneRepMaxFormula) -> Option<Weight> {
    let lifted = done.weight.filter(|weight| !weight.is_zero())?;
    if !(1..=MAX_E1RM_REPS).contains(&done.reps) {
        return None;
    }
    if done.reps == 1 {
        return Some(lifted);
    }
    let value = match done.rpe {
        Some(rpe) => lifted.value() / share(chart(done.reps, rpe)?),
        None => estimate_one_rep_max(formula, lifted.value(), i64::from(done.reps))?,
    };
    Weight::new(value, lifted.unit())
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
    if timed || set.role != Role::Work {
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
            if let Some(lifted) = done.weight.filter(|_| !timed) {
                tally.volume += i128::from(lifted.mass().nanograms()) * i128::from(done.reps);
            }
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
        duration: duration.filter(|duration| *duration >= 0).map(ms),
        best: tally.best.map(|(entry, set, e1rm)| BestSet {
            exercise: exercise_name(&entry.exercise, &shown.language),
            done: done(set),
            e1rm: weight(e1rm),
        }),
    }
}

const MINUTE_MS: i64 = 60_000;
const DAY_MS: i64 = 86_400_000;
/// The furthest a time zone is from UTC, in minutes, as far as dates of the app go.
const MAX_OFFSET_MINUTES: u32 = 18 * 60;

/// The offset of a time zone from UTC in milliseconds.
pub(crate) fn offset_ms(minutes: i32) -> Result<i64, Failure> {
    if minutes.unsigned_abs() > MAX_OFFSET_MINUTES {
        return Err(bad(format!("{minutes} minutes is not the offset of a time zone")));
    }
    Ok(i64::from(minutes) * MINUTE_MS)
}

/// The year and the month (from 1) of a day counted from 1970-01-01, in the calendar
/// used today, also before it was. Howard Hinnant's `civil_from_days`, without the day.
fn civil(days: i64) -> (i32, u32) {
    let days = days + 719_468;
    let era = days.div_euclid(146_097);
    let of_era = days.rem_euclid(146_097);
    let year_of_era = (of_era - of_era / 1460 + of_era / 36_524 - of_era / 146_096) / 365;
    let of_year = of_era - (365 * year_of_era + year_of_era / 4 - year_of_era / 100);
    // Months from March.
    let from_march = (5 * of_year + 2) / 153;
    let month = if from_march < 10 { from_march + 3 } else { from_march - 9 };
    let year = year_of_era + era * 400 + i64::from(month <= 2);
    (year as i32, month as u32)
}

/// The exercises the first screen follows when the program names none, as 1.6 did.
const DEFAULT_MILESTONES: [&str; 3] = ["squat", "bench_press", "deadlift"];
/// The lifts 1.x kept a max for. When a program has some of them, only they are
/// milestones: its other lifts with a max of their own are estimates 1.x kept for a
/// single exercise.
const MAIN_LIFTS: [&str; 4] = ["squat", "bench", "deadlift", "overhead_press"];

/// The exercises of the milestone lifts, in the order of the program's lifts.
fn milestones(program: Option<&Program>) -> Vec<String> {
    let found = program.map(main_exercises).unwrap_or_default();
    if found.is_empty() { DEFAULT_MILESTONES.map(str::to_string).to_vec() } else { found }
}

/// The main exercise of each lift with a max of its own (of the main lifts, when the
/// program has any): the first slot that rests on its max, through its lift or the start
/// of its track.
fn main_exercises(program: &Program) -> Vec<String> {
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
        if let Some(slot) = slots.iter().find(rests_on)
            && !exercises.contains(&slot.exercise.id)
        {
            exercises.push(slot.exercise.id.clone());
        }
    }
    exercises
}

/// What is found about a milestone lift, newest workout first.
struct Found {
    name: ExerciseName,
    last_at: i64,
    sessions: u32,
    recent: Option<Mass>,
    before: Option<Mass>,
}

/// A trend looks this far back, twice: the last 30 days and the 30 days before.
const WINDOW_MS: i64 = 30 * DAY_MS;

impl Core {
    pub(crate) fn months(&self, offset_minutes: i32) -> Result<Vec<MonthView>, Failure> {
        let offset = offset_ms(offset_minutes)?;
        let shown = self.shown()?;
        let mut months: BTreeMap<(i32, u32), (u32, i128)> = BTreeMap::new();
        for row in self.store.finished_workouts()? {
            let Some(record) = self.store.workout(&row.id)? else { continue };
            let workout = record.workout();
            let local = workout.started_at + offset;
            let month = months.entry(civil(local.div_euclid(DAY_MS))).or_default();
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

    /// The trends of the milestone lifts of `running`'s program that have an estimate in
    /// the last 30 days.
    pub(crate) fn trends(
        &self,
        running: Option<&Running>,
        shown: &Shown,
    ) -> Result<Vec<LiftTrend>, Failure> {
        let wanted = milestones(running.map(|running| &running.program));
        let now = self.now_ms();
        let mut found: BTreeMap<String, Found> = BTreeMap::new();
        let rows = self.store.finished_workouts()?;
        let rows = rows.iter().rev().take_while(|row| row.started_at_ms >= now - 2 * WINDOW_MS);
        for row in rows {
            let Some(record) = self.store.workout(&row.id)? else { continue };
            let workout = record.workout();
            // The best estimate of each milestone in this workout.
            let mut best: BTreeMap<&str, (&Entry, Mass)> = BTreeMap::new();
            for entry in workout.entries.iter().filter(|entry| !entry.skipped) {
                if !wanted.contains(&entry.exercise.id) {
                    continue;
                }
                let timed = timed(entry);
                let estimates =
                    entry.sets.iter().filter_map(|set| set_e1rm(timed, set, shown.formula));
                let Some(top) = estimates.map(Weight::mass).max() else { continue };
                let at = best.entry(&entry.exercise.id).or_insert((entry, top));
                at.1 = at.1.max(top);
            }
            let recent = workout.started_at >= now - WINDOW_MS;
            for (id, (entry, top)) in best {
                let trend = found.entry(id.to_string()).or_insert_with(|| Found {
                    name: exercise_name(&entry.exercise, &shown.language),
                    last_at: workout.started_at,
                    sessions: 0,
                    recent: None,
                    before: None,
                });
                let window = if recent { &mut trend.recent } else { &mut trend.before };
                *window = Some(window.map_or(top, |known| known.max(top)));
                trend.sessions += u32::from(recent);
            }
        }
        let trends = wanted.iter().filter_map(|id| {
            let found = found.remove(id)?;
            let recent = found.recent?;
            let change = |before: Mass| {
                let change = i128::from(recent.nanograms()) - i128::from(before.nanograms());
                difference(change, shown.unit)
            };
            Some(LiftTrend {
                exercise: found.name,
                e1rm: weight(recent.to_weight(shown.unit)),
                change_30d: found.before.map(change),
                sessions: found.sessions,
                last_at: ms(found.last_at),
            })
        });
        Ok(trends.collect())
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn is_leap(year: i64) -> bool {
        (year % 4 == 0 && year % 100 != 0) || year % 400 == 0
    }

    fn days_in(year: i64, month: u32) -> u32 {
        match month {
            2 if is_leap(year) => 29,
            2 => 28,
            4 | 6 | 9 | 11 => 30,
            _ => 31,
        }
    }

    /// Day by day from 1 March 1200 to the end of 2799, both sides of 1970, every day is
    /// in the month a calendar counted by hand says.
    #[test]
    fn every_day_of_sixteen_centuries_is_in_its_month() {
        // 1 March 1200 is 281,177 days before 1 January 1970.
        let (mut year, mut month, mut day) = (1200_i64, 3_u32, 1_u32);
        for days in -281_177..=303_150 {
            assert_eq!(civil(days), (year as i32, month), "day {days}");
            day += 1;
            if day > days_in(year, month) {
                day = 1;
                month += 1;
                if month > 12 {
                    month = 1;
                    year += 1;
                }
            }
        }
        assert_eq!((year, month, day), (2800, 1, 1));
        assert_eq!(civil(0), (1970, 1));
        assert_eq!(civil(-1), (1969, 12));
    }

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
