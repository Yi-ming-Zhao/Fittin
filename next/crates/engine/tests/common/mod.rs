//! Builders shared by the tests of `fittin_engine::run`.
#![allow(dead_code)]

use fittin_core::{Ratio, Rpe, Weight};
use fittin_engine::run::{
    DayRef, Event, Performed, PlannedCopy, PlannedDay, PlannedSet, SetDone, SlotDone, WeekRef,
    Workout,
};
use fittin_plan::program::sets::parse;
use fittin_plan::program::{
    AtEnd, Block, Day, Exercise, Lift, MaxKind, MaxSource, Program, Reps, Role, Rule, Slot, Stage,
    Start, Text, Then, Track, Week, WeekKind, When,
};

pub fn kg(value: f64) -> Weight {
    Weight::kg(value).unwrap()
}

pub fn lbs(value: f64) -> Weight {
    Weight::lbs(value).unwrap()
}

pub fn pct(percent: f64) -> Ratio {
    Ratio::percent(percent).unwrap()
}

pub fn rpe(value: f64) -> Rpe {
    Rpe::new(value).unwrap()
}

pub fn own(id: &str, kind: MaxKind) -> Lift {
    Lift { id: id.into(), name: Text::plain(id), max: MaxSource::Own(kind) }
}

pub fn of_lift(id: &str, parent: &str, share: f64) -> Lift {
    let max = MaxSource::OfLift { lift: parent.into(), share: pct(share) };
    Lift { id: id.into(), name: Text::plain(id), max }
}

pub fn slot(exercise: &str, lift: Option<&str>, track: Option<&str>, sets: &str) -> Slot {
    Slot {
        exercise: Exercise { id: exercise.into(), name: Text::plain(exercise) },
        lift: lift.map(Into::into),
        track: track.map(Into::into),
        sets: if sets.is_empty() { vec![] } else { parse(sets).unwrap() },
        rest_seconds: None,
        note: Text::default(),
        rules: vec![],
        superset: None,
        tier: None,
    }
}

pub fn stage(id: &str, groups: &str, rules: Vec<Rule>) -> Stage {
    let groups = if groups.is_empty() { vec![] } else { parse(groups).unwrap() };
    Stage { id: id.into(), name: String::new(), translations: Default::default(), groups, rules }
}

pub fn rule(when: When, then: Vec<Then>) -> Rule {
    Rule { when, then }
}

pub fn track(id: &str, start: Start, stages: Vec<Stage>) -> Track {
    Track { id: id.into(), start, stages }
}

/// A week from its days, a day being its slots.
pub fn week(days: Vec<Vec<Slot>>) -> Week {
    let days = days
        .into_iter()
        .enumerate()
        .map(|(index, slots)| Day {
            name: Text::plain(format!("day {}", index + 1)),
            minutes: None,
            slots,
        })
        .collect();
    Week { name: Text::default(), kind: WeekKind::Normal, days }
}

pub fn block(weeks: Vec<Week>) -> Block {
    Block { name: Text::plain("block"), weeks, review: vec![] }
}

pub fn program(lifts: Vec<Lift>, tracks: Vec<Track>, blocks: Vec<Block>, at_end: AtEnd) -> Program {
    Program {
        id: "test".into(),
        name: Text::plain("Test"),
        description: Text::default(),
        lifts,
        tracks,
        blocks,
        at_end,
    }
}

pub fn week_at(round: u32, block: u32, week: u32) -> WeekRef {
    WeekRef { round, block, week }
}

pub fn day_at(block: u32, week: u32, day: u32) -> DayRef {
    DayRef { week: week_at(0, block, week), day }
}

/// A planned set of `reps` at `weight` kilograms.
pub fn planned(weight: f64, reps: u32) -> PlannedCopy {
    PlannedCopy { weight: Some(kg(weight)), reps: Reps::Fixed(reps), rpe: None, optional: false }
}

pub fn did(weight: f64, reps: u32) -> Performed {
    Performed { weight: Some(kg(weight)), reps, rpe: None }
}

pub fn work(planned: Option<PlannedCopy>, done: Option<Performed>) -> SetDone {
    SetDone { role: Role::Work, planned, done }
}

/// `count` work sets, each planned and done as `reps` at `weight` kilograms.
pub fn as_planned(count: usize, weight: f64, reps: u32) -> Vec<SetDone> {
    vec![work(Some(planned(weight, reps)), Some(did(weight, reps))); count]
}

pub fn workout(id: &str, day: DayRef, slots: Vec<(u32, Vec<SetDone>)>) -> Event {
    let slots = slots.into_iter().map(|(slot, sets)| SlotDone { slot, sets }).collect();
    Event::Workout(Workout { id: id.into(), day, slots })
}

/// The workout a lifter makes of a planned day. `lift` says what happened to each set,
/// given its slot, its place in the slot and what was planned; `None` is a set not done.
pub fn perform(
    id: &str,
    plan: &PlannedDay,
    lift: impl Fn(u32, usize, &PlannedSet) -> Option<Performed>,
) -> Event {
    let slots = plan
        .slots
        .iter()
        .map(|slot| {
            let sets = slot.sets.iter().enumerate().map(|(index, set)| SetDone {
                role: set.role,
                planned: Some(set.copy()),
                done: lift(slot.slot, index, set),
            });
            SlotDone { slot: slot.slot, sets: sets.collect() }
        })
        .collect();
    Event::Workout(Workout { id: id.into(), day: plan.day, slots })
}

/// Every set with the planned weight and the fewest reps that do what was asked.
pub fn exactly(_slot: u32, _index: usize, set: &PlannedSet) -> Option<Performed> {
    let reps = match set.reps {
        Reps::Fixed(reps) | Reps::Seconds(reps) => reps,
        Reps::Range { min, .. } | Reps::Amrap { min, .. } => min,
    };
    Some(Performed { weight: set.target.weight(), reps, rpe: None })
}
