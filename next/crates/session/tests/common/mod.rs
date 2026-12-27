//! Builders shared by the tests of `fittin_session`.
#![allow(dead_code)]

use fittin_core::{Ratio, Rpe, Weight};
use fittin_engine::run::{DayRef, Performed, PlannedCopy, WeekRef};
use fittin_plan::program::sets::parse;
use fittin_plan::program::{
    AtEnd, Block, Day, Exercise, Program, Reps, Role, Rule, Slot, Stage, Start as TrackStart, Text,
    Track, Week, WeekKind, When,
};
use fittin_session::{
    Aim, Change, Command, Entry, Observed, Record, Replay, Set, Source, Start, Why, Workout,
};

pub fn kg(value: f64) -> Weight {
    Weight::kg(value).unwrap()
}

pub fn pct(percent: f64) -> Ratio {
    Ratio::percent(percent).unwrap()
}

pub fn rpe(value: f64) -> Rpe {
    Rpe::new(value).unwrap()
}

pub fn exercise(id: &str) -> Exercise {
    Exercise::named(id, id)
}

// The program model, as in the tests of `fittin_engine::run`.

pub fn slot(exercise: &str, lift: Option<&str>, track: Option<&str>, sets: &str) -> Slot {
    Slot {
        exercise: self::exercise(exercise),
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

pub fn rule(when: When, then: Vec<fittin_plan::program::Then>) -> Rule {
    Rule { when, then }
}

pub fn track(id: &str, start: TrackStart, stages: Vec<Stage>) -> Track {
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

pub fn program(
    lifts: Vec<fittin_plan::program::Lift>,
    tracks: Vec<Track>,
    blocks: Vec<Block>,
    at_end: AtEnd,
) -> Program {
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

pub fn day_at(block: u32, week: u32, day: u32) -> DayRef {
    DayRef { week: WeekRef { round: 0, block, week }, day }
}

// Workouts.

/// A planned set of `reps` at `weight` kilograms.
pub fn planned(weight: f64, reps: u32) -> PlannedCopy {
    PlannedCopy { weight: Some(kg(weight)), reps: Reps::Fixed(reps), rpe: None, optional: false }
}

pub fn did(weight: f64, reps: u32) -> Performed {
    Performed { weight: Some(kg(weight)), reps, rpe: None }
}

/// A set as a start has it: suggested as `plan`, aimed at what was suggested.
pub fn set(id: &str, role: Role, plan: PlannedCopy, back_off: Option<Ratio>) -> Set {
    let reps = match plan.reps {
        Reps::Fixed(reps) | Reps::Seconds(reps) => Some(reps),
        Reps::Range { .. } | Reps::Amrap { .. } => None,
    };
    Set {
        id: id.into(),
        role,
        planned: Some(plan),
        back_off,
        rated: None,
        drops: Vec::new(),
        aim: Aim { weight: plan.weight, reps },
        done: None,
        done_at: None,
        dropped: Vec::new(),
        observed: Observed::default(),
        note: String::new(),
        skipped: false,
    }
}

pub fn entry(id: &str, exercise: &str, slot: Option<u32>, sets: Vec<Set>) -> Entry {
    Entry {
        id: id.into(),
        exercise: self::exercise(exercise),
        slot,
        swapped_from: None,
        superset: None,
        tier: None,
        rest_seconds: None,
        hint: Text::default(),
        skipped: false,
        note: String::new(),
        sets,
        removed: vec![],
    }
}

/// Three exercises of day 1 of run `r`:
///
/// * `e1` squat: a warm-up `e1s1` (60 kg x 5), then `e1s2` to `e1s4` (100 kg x 5);
/// * `e2` bench: a top set `e2s1` (80 kg x 1), then back-offs `e2s2` and `e2s3` (90 %,
///   72.5 kg x 3), with a hint, 180 s rest and in superset `A`;
/// * `e3` curl: `e3s1` and `e3s2`, 10 reps, the lifter chooses the weight.
pub fn three() -> Start {
    let open = PlannedCopy { weight: None, reps: Reps::Fixed(10), rpe: None, optional: false };
    let mut bench = entry(
        "e2",
        "bench",
        Some(1),
        vec![
            set("e2s1", Role::Work, planned(80.0, 1), None),
            set("e2s2", Role::Work, planned(72.5, 3), Some(pct(90.0))),
            set("e2s3", Role::Work, planned(72.5, 3), Some(pct(90.0))),
        ],
    );
    bench.superset = Some("A".into());
    bench.tier = Some("T2".into());
    bench.rest_seconds = Some(180);
    bench.hint = Text::plain("pause on the chest");
    Start {
        at: 1_000,
        source: Some(Source { run: "r".into(), day: day_at(0, 0, 0) }),
        gym: None,
        title: String::new(),
        entries: vec![
            entry(
                "e1",
                "squat",
                Some(0),
                vec![
                    set("e1s1", Role::Warmup, planned(60.0, 5), None),
                    set("e1s2", Role::Work, planned(100.0, 5), None),
                    set("e1s3", Role::Work, planned(100.0, 5), None),
                    set("e1s4", Role::Work, planned(100.0, 5), None),
                ],
            ),
            bench,
            entry(
                "e3",
                "curl",
                Some(2),
                vec![set("e3s1", Role::Work, open, None), set("e3s2", Role::Work, open, None)],
            ),
        ],
    }
}

/// A command at `at` milliseconds.
pub fn command(id: &str, at: i64, changes: Vec<Change>) -> Command {
    Command { id: id.into(), at, changes }
}

/// A record of `start` with one command for each list of changes: `c0` at 10 s, `c1`
/// at 20 s and so on.
pub fn record_of(start: &Start, commands: Vec<Vec<Change>>) -> Record {
    let mut record = Record::new("w", start.clone());
    for (number, changes) in commands.into_iter().enumerate() {
        let at = 10_000 * (number as i64 + 1);
        assert!(record.push(command(&format!("c{number}"), at, changes)));
    }
    record
}

pub fn play(start: &Start, commands: Vec<Vec<Change>>) -> Replay {
    record_of(start, commands).replay()
}

/// Every change of a record in a command of its own.
pub fn each(start: &Start, changes: Vec<Change>) -> Replay {
    play(start, changes.into_iter().map(|change| vec![change]).collect())
}

/// Why each change that did nothing did nothing, in order.
pub fn whys(replay: &Replay) -> Vec<Why> {
    replay.ignored.iter().map(|ignored| ignored.why).collect()
}

pub fn entry_ids(workout: &Workout) -> Vec<&str> {
    workout.entries.iter().map(|entry| entry.id.as_str()).collect()
}

pub fn set_ids<'a>(workout: &'a Workout, entry: &str) -> Vec<&'a str> {
    workout.entry(entry).unwrap().sets.iter().map(|set| set.id.as_str()).collect()
}

/// The workout a record of `start` shows before any command.
pub fn untouched(start: &Start) -> Workout {
    Record::new("w", start.clone()).workout()
}

pub fn complete(set: &str, done: Performed) -> Change {
    Change::Record { set: set.into(), done }
}

pub fn undo(command: &str) -> Change {
    Change::Undo { command: command.into() }
}
