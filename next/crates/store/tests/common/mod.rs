//! Shared by the tests of `fittin_store`.
#![allow(dead_code)]

use std::path::PathBuf;
use std::sync::atomic::{AtomicUsize, Ordering};

use fittin_core::Weight;
use fittin_engine::run::{self, Checkpoint, DayRef, NoRack, Performed, WeekRef, plan_day};
use fittin_plan::program::sets::parse;
use fittin_plan::program::{
    AtEnd, Block, Day, Exercise, Program, Role, Rule, Slot, Stage, Start as TrackStart, Text, Then,
    Track, Week, WeekKind, When,
};
use fittin_session::{Change, Command, On, Record, Status, from_day};
use fittin_store::Store;
use fittin_store::workouts::WorkoutRow;

/// A directory of one test's own, removed with everything in it when dropped.
#[derive(Debug)]
pub struct TempDir(PathBuf);

impl TempDir {
    pub fn new(name: &str) -> Self {
        static NEXT: AtomicUsize = AtomicUsize::new(0);
        let number = NEXT.fetch_add(1, Ordering::Relaxed);
        let dir = format!("fittin-store-{}-{name}-{number}", std::process::id());
        let path = std::env::temp_dir().join(dir);
        let _ = std::fs::remove_dir_all(&path);
        std::fs::create_dir_all(&path).unwrap();
        Self(path)
    }

    pub fn file(&self, name: &str) -> PathBuf {
        self.0.join(name)
    }
}

impl Drop for TempDir {
    fn drop(&mut self) {
        let _ = std::fs::remove_dir_all(&self.0);
    }
}

pub fn kg(value: f64) -> Weight {
    Weight::kg(value).unwrap()
}

pub fn exercise(id: &str) -> Exercise {
    Exercise { id: id.into(), name: Text::plain(id) }
}

fn slot(exercise: &str, track: Option<&str>, sets: &str) -> Slot {
    Slot {
        exercise: self::exercise(exercise),
        lift: None,
        track: track.map(Into::into),
        sets: if sets.is_empty() { vec![] } else { parse(sets).unwrap() },
        rest_seconds: None,
        note: Text::default(),
        rules: vec![],
        superset: None,
        tier: None,
    }
}

/// Two days a week: squat on a track that adds 5 kg when every set is done, then bench;
/// deadlift on the second day.
pub fn program(id: &str) -> Program {
    let rules = vec![Rule { when: When::AllSetsDone, then: vec![Then::Add(kg(5.0))] }];
    let stage = Stage {
        id: "5x5".into(),
        name: String::new(),
        translations: Default::default(),
        groups: parse("5x5 w").unwrap(),
        rules,
    };
    let start = TrackStart::Weight(kg(100.0));
    let track = Track { id: "squat".into(), start, stages: vec![stage] };
    let days = [
        vec![slot("squat", Some("squat"), ""), slot("bench", None, "3x5 80kg")],
        vec![slot("deadlift", None, "1x5 140kg")],
    ];
    let days = days.into_iter().enumerate();
    let days = days.map(|(at, slots)| Day {
        name: Text::plain(format!("day {}", at + 1)),
        minutes: None,
        slots,
    });
    let week = Week { name: Text::default(), kind: WeekKind::Normal, days: days.collect() };
    let block = Block { name: Text::plain("block"), weeks: vec![week], review: vec![] };
    Program {
        id: id.into(),
        name: Text::plain(id),
        description: Text::default(),
        lifts: vec![],
        tracks: vec![track],
        blocks: vec![block],
        at_end: AtEnd::Repeat,
    }
}

pub fn day(day: u32) -> DayRef {
    DayRef { week: WeekRef::default(), day }
}

/// Workout `id`, started at `at` from day `day` of `program` in run `run`.
pub fn started(id: &str, program: &Program, run: &str, day: u32, at: i64) -> Record {
    let state = run::start(program, &Checkpoint::default());
    let plan = plan_day(program, &state, self::day(day), &NoRack).unwrap();
    Record::new(id, from_day(program, &plan, run, at))
}

pub fn command(id: &str, at: i64, changes: Vec<Change>) -> Command {
    Command { id: id.into(), at, changes }
}

/// One command that does every set of `record` as aimed, with `reps` reps, and finishes.
pub fn done_and_finished(record: &Record, id: &str, at: i64, reps: u32) -> Command {
    let workout = record.workout();
    let sets = workout.entries.iter().flat_map(|entry| &entry.sets);
    let done = |weight: Option<Weight>| Performed { weight, reps, rpe: None };
    let changes =
        sets.map(|set| Change::Record { set: set.id.clone(), done: done(set.aim.weight) });
    command(id, at, changes.chain([Change::Finish]).collect())
}

/// The line of a workout in the lists, and the list it is in. It is in one at most.
pub fn row(store: &Store, id: &str) -> Option<(Status, WorkoutRow)> {
    let lists = [
        (Status::Open, store.open_workouts().unwrap()),
        (Status::Finished, store.finished_workouts().unwrap()),
        (Status::Discarded, store.discarded_workouts().unwrap()),
    ];
    let mut found = lists.into_iter().flat_map(|(status, rows)| {
        rows.into_iter().filter(|row| row.id == id).map(move |row| (status, row))
    });
    let first = found.next();
    assert_eq!(found.next(), None, "{id} is in two lists");
    first
}

/// The summary columns of the workout are what `record` replays to.
pub fn assert_summary(store: &Store, record: &Record) {
    let workout = record.workout();
    let expected = WorkoutRow {
        id: record.id.clone(),
        run: workout.source.as_ref().map(|source| source.run.clone()),
        started_at_ms: workout.started_at,
        finished_at_ms: workout.finished_at,
        discarded_at_ms: workout.discarded_at,
    };
    assert_eq!(row(store, &record.id), Some((workout.status(), expected)), "{}", record.id);
}

/// Pseudo-random numbers that are the same on every run (xorshift).
#[derive(Debug)]
pub struct Random(pub u64);

impl Random {
    pub fn next(&mut self) -> u64 {
        let mut x = self.0;
        x ^= x << 13;
        x ^= x >> 7;
        x ^= x << 17;
        self.0 = x;
        x
    }

    pub fn below(&mut self, n: usize) -> usize {
        (self.next() % n as u64) as usize
    }

    pub fn one_in(&mut self, n: usize) -> bool {
        self.below(n) == 0
    }

    pub fn pick<'a>(&mut self, from: &'a [String]) -> &'a str {
        &from[self.below(from.len())]
    }
}

/// `count` commands for `record`, the same for the same seed. Most changes fit, some do
/// not; they finish, reopen, discard, restore, move the start and undo now and then.
pub fn commands(seed: u64, record: &Record, count: usize) -> Vec<Command> {
    let mut random = Random(seed);
    let entries = record.start.entries.iter();
    let mut sets: Vec<String> = entries.flat_map(|e| &e.sets).map(|set| set.id.clone()).collect();
    sets.push("nope".into());
    let mut entries: Vec<String> = record.start.entries.iter().map(|e| e.id.clone()).collect();
    let mut commands: Vec<Command> = Vec::new();
    for number in 0..count {
        let mut changes = Vec::new();
        for _ in 0..=random.below(3) {
            let weight = Some(kg(20.0 + 2.5 * random.below(60) as f64));
            let reps = 1 + random.below(12) as u32;
            let set = random.pick(&sets).to_owned();
            let entry = random.pick(&entries).to_owned();
            changes.push(match random.below(16) {
                0..=3 => Change::Record { set, done: Performed { weight, reps, rpe: None } },
                4 => Change::Clear { set },
                5 => Change::Aim { set, weight, reps: Some(reps) },
                6 => {
                    let after = random.one_in(2).then_some(set);
                    let set = format!("a{number}x{}", changes.len());
                    sets.push(set.clone());
                    Change::AddSet { entry, set, after, role: Role::Work, weight, reps: Some(reps) }
                }
                7 => Change::RemoveSet { set },
                8 => {
                    let entry = format!("x{number}x{}", changes.len());
                    entries.push(entry.clone());
                    Change::AddEntry { entry, after: None, exercise: exercise("curl") }
                }
                9 => Change::Skip { entry, skipped: random.one_in(2) },
                10 => Change::Note { on: On::Workout, text: format!("note {number}") },
                11 => Change::StartedAt { at: record.start.at + random.below(200_000) as i64 },
                12 => Change::Finish,
                13 => Change::Reopen,
                14 if random.one_in(2) => Change::Discard,
                14 => Change::Restore,
                _ => match commands.len() {
                    0 => Change::Undo { command: "nope".into() },
                    known => Change::Undo { command: commands[random.below(known)].id.clone() },
                },
            });
        }
        let at = record.start.at + 1_000 * (number as i64 + 1);
        commands.push(command(&format!("k{number}"), at, changes));
    }
    commands
}

/// `record` with `commands` pushed one by one.
pub fn with(record: &Record, commands: &[Command]) -> Record {
    let mut record = Record::new(record.id.clone(), record.start.clone());
    for command in commands {
        record.push(command.clone());
    }
    record
}
