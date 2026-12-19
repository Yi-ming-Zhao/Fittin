//! A 1.x plan in progress as the start of a 2.0 run (design D7).
//!
//! The template becomes a program (`fittin_plan::program::from_v1`), and where the lifter
//! stood becomes the [`Checkpoint`] of the run. Old workouts are not replayed: 1.x kept
//! the outcome of each one in its state, and that state is what is read here.
//!
//! | 1.x | 2.0 |
//! |---|---|
//! | training-max profile | the max of each main lift |
//! | base weight of a slot whose weights came from the RPE table | the max of its own lift |
//! | base weight and stage of any other slot | the weight and stage of its track |
//! | `currentWeekIndex` (periodized) | the week; past the last one, the program is finished |
//! | `microcycleGeneration` (linear) | the round, and the week or the retest week in it |
//! | `currentWorkoutIndex`, `microcycleOrder` | the days of the week that are done |

use std::collections::BTreeSet;

use fittin_core::Weight;
use fittin_plan::program::from_v1::{Converted, Note, becomes_day, convert};
use fittin_plan::program::{MaxSource, Program, Slot};
use fittin_plan::{EngineFamily, Exercise, LoadUnitWire, PlanTemplate};
use serde_json::Value;

use super::state::{Checkpoint, TrackAt, WeekRef};
use crate::model::{ProgramInstance, progress_keys};

#[derive(Debug, Clone, PartialEq)]
pub struct Imported {
    pub program: Program,
    pub checkpoint: Checkpoint,
    /// What the program does not have of the 1.x plan, or has in another way.
    pub notes: Vec<Note>,
}

pub fn import(template: &PlanTemplate, instance: &ProgramInstance) -> Imported {
    let Converted { program, notes } = convert(template);
    let mut checkpoint = Checkpoint::default();
    place(template, &program, instance, &mut checkpoint);
    weights(template, &program, instance, &mut checkpoint);
    Imported { program, checkpoint, notes }
}

/// A 1.x number as a weight in the unit of its exercise. Zero stood for "not known".
fn weight(exercise: Option<&Exercise>, value: f64) -> Option<Weight> {
    let weight = match exercise.map(|exercise| &exercise.load_unit) {
        Some(LoadUnitWire::Lbs) => Weight::lbs(value),
        _ => Weight::kg(value),
    };
    weight.filter(|weight| !weight.is_zero())
}

fn count(value: i64) -> u32 {
    u32::try_from(value.max(0)).unwrap_or(u32::MAX)
}

/// The week, the days that are done, and whether the program is over.
fn place(
    template: &PlanTemplate,
    program: &Program,
    instance: &ProgramInstance,
    checkpoint: &mut Checkpoint,
) {
    let days = template.workout_count();
    let kept = template.workouts().filter(|workout| becomes_day(workout)).count() as u32;
    let Some(first) = program.blocks.first().filter(|block| kept > 0 && !block.weeks.is_empty())
    else {
        return;
    };
    let weeks = first.weeks.len() as i64;
    let progress = &instance.engine_state;
    let generation = progress.microcycle_generation().max(0);
    let done = instance.current_workout_index % days;

    if template.engine_family == EngineFamily::PeriodizedTm {
        let week = progress.current_week_index().unwrap_or(0).max(0);
        if week >= weeks {
            // 1.x went on with the loads of the last week for ever (audit B1).
            checkpoint.week = WeekRef { round: 0, block: 0, week: count(weeks - 1) };
            checkpoint.done_days = (0..kept).collect();
            checkpoint.finished = true;
            return;
        }
        checkpoint.week = WeekRef { round: 0, block: 0, week: count(week) };
    } else if program.blocks.len() > 1 {
        // `weeks` rounds of the workouts, then the retest round.
        let (round, at) = (generation / (weeks + 1), generation % (weeks + 1));
        let (block, week) = if at < weeks { (0, at) } else { (1, 0) };
        checkpoint.week = WeekRef { round: count(round), block, week: count(week) };
    } else {
        checkpoint.week = WeekRef { round: count(generation), block: 0, week: 0 };
    }
    checkpoint.done_days = done_days(template, instance, generation, done);
}

/// The first `done` workouts of the round, in the order the lifter gave the round if it
/// was changed (1.x `resolveMicrocycleSchedule`), as days of the program.
fn done_days(
    template: &PlanTemplate,
    instance: &ProgramInstance,
    generation: i64,
    done: usize,
) -> BTreeSet<u32> {
    let canonical: Vec<&str> = template.workouts().map(|workout| workout.id.as_str()).collect();
    let stored = instance.engine_state.0.get(progress_keys::MICROCYCLE_ORDER);
    let order: Option<Vec<&str>> = stored
        .filter(|order| order.get("cycleGeneration").and_then(Value::as_i64) == Some(generation))
        .and_then(|order| order.get("orderedWorkoutIds")?.as_array())
        .map(|ids| ids.iter().filter_map(Value::as_str).collect());
    // Only an order that names every workout once is used.
    let complete = |order: &Vec<&str>| {
        order.len() == canonical.len() && canonical.iter().all(|id| order.contains(id))
    };
    let order = order.filter(complete).unwrap_or_else(|| canonical.clone());
    // A workout without exercises is no day; the days are the others, in the plan's order.
    let days: Vec<&str> = template
        .workouts()
        .filter(|workout| becomes_day(workout))
        .map(|workout| workout.id.as_str())
        .collect();
    order
        .into_iter()
        .take(done)
        .filter_map(|id| days.iter().position(|day| *day == id))
        .map(|day| day as u32)
        .collect()
}

/// Each slot of the plan next to the slot it became. Slots without stages were left out.
fn pairs<'a>(template: &'a PlanTemplate, program: &'a Program) -> Vec<(&'a Exercise, &'a Slot)> {
    let Some(week) = program.blocks.first().and_then(|block| block.weeks.first()) else {
        return Vec::new();
    };
    template
        .workouts()
        .filter(|workout| becomes_day(workout))
        .zip(&week.days)
        .flat_map(|(workout, day)| {
            workout.exercises.iter().filter(|exercise| !exercise.stages.is_empty()).zip(&day.slots)
        })
        .collect()
}

/// The maxes and the working weights.
fn weights(
    template: &PlanTemplate,
    program: &Program,
    instance: &ProgramInstance,
    checkpoint: &mut Checkpoint,
) {
    let profile = &instance.training_max_profile;
    let states = instance.state_by_exercise_id();
    let own = |lift: &str| {
        program.lifts.iter().any(|known| known.id == lift && matches!(known.max, MaxSource::Own(_)))
    };

    // Main lifts. Their numbers are in the unit of the exercises that use them.
    for (lift, max) in profile.iter().filter(|(lift, _)| own(lift)) {
        let user = template
            .workouts()
            .flat_map(|workout| &workout.exercises)
            .find(|exercise| exercise.training_max_lift.as_ref() == Some(lift));
        if let Some(max) = weight(user, *max) {
            checkpoint.maxes.insert(lift.clone(), max);
        }
    }

    for (exercise, slot) in pairs(template, program) {
        let state = states.get(exercise.id.as_str());
        if let Some(lift) = slot.lift.as_ref().filter(|lift| own(lift))
            && exercise.training_max_lift.as_ref() != Some(lift)
            && !checkpoint.maxes.contains_key(lift)
        {
            let max = match &exercise.training_max_lift {
                // It followed a main lift in 1.x and has a max of its own now.
                Some(main) => profile.get(main).map(|max| max * exercise.training_max_multiplier),
                // The RPE table was applied to its base weight.
                None => state.map(|state| state.base_weight),
            };
            if let Some(max) = max.and_then(|max| weight(Some(exercise), max)) {
                checkpoint.maxes.insert(lift.clone(), max);
            }
        }
        if let (Some(id), Some(state)) = (&slot.track, state)
            && !checkpoint.tracks.contains_key(id)
        {
            let stage = program
                .tracks
                .iter()
                .find(|track| track.id == *id)
                .and_then(|track| track.stages.iter().find(|s| s.id == state.current_stage_id))
                .map(|stage| stage.id.clone());
            let at = TrackAt { weight: weight(Some(exercise), state.base_weight), stage };
            checkpoint.tracks.insert(id.clone(), at);
        }
    }
}
