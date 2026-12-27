//! Shared by the tests of `fittin_api`: a clock the test moves, and short ways to ask.
#![allow(dead_code)]

pub mod forms;

use std::cell::Cell;
use std::path::PathBuf;
use std::sync::atomic::{AtomicUsize, Ordering};

use fittin_api::Core;
use fittin_api::wire::{
    Change, DoneSet, Failure, Formula, Home, LiftMax, PlannedDay, PlannedSet, PlannedSlot,
    ProgramCard, Reps, Request, Response, RunView, ServerCall, Settings, Setup, Target, Weight,
    WeightUnit, Why, WorkoutCard, WorkoutView,
};
use serde_json::{Value, json};

/// 2025-12-17, a Wednesday.
pub const START: f64 = 1_766_000_000_000.0;
pub const HOUR: f64 = 3_600_000.0;
pub const DAY: f64 = 86_400_000.0;

pub const GZCLP: &str = "gzclp-4day-12week";
pub const JACKED: &str = "jacked-and-tan-2-0";
pub const POWERBUILDING: &str = "powerbuilding-4day-12week";
pub const SHENSHI: &str = "shenshi-five-day-split";
pub const TSA: &str = "tsa-intermediate-approach-2-0";
/// In the order the core lists them.
pub const ALL: [&str; 5] = [POWERBUILDING, GZCLP, JACKED, TSA, SHENSHI];

thread_local! {
    // Every test runs on a thread of its own, so each has its own clock.
    static NOW: Cell<f64> = const { Cell::new(START) };
}

pub fn clock() -> f64 {
    NOW.with(Cell::get)
}

pub fn set_clock(at: f64) {
    NOW.with(|now| now.set(at));
}

/// Moves the clock on.
pub fn wait(ms: f64) {
    NOW.with(|now| now.set(now.get() + ms));
}

pub fn kg(value: f64) -> Weight {
    Weight { value, unit: WeightUnit::Kg }
}

pub fn lbs(value: f64) -> Weight {
    Weight { value, unit: WeightUnit::Lbs }
}

/// The settings as they are before the lifter changes more than the unit.
pub fn settings(unit: WeightUnit) -> Settings {
    Settings {
        unit,
        language: "en".into(),
        formula: Formula::Epley,
        display_name: None,
        logging: None,
        rest_sound: true,
        rest_vibration: true,
        palette: None,
        glass: None,
        palettes: vec![],
    }
}

/// A new core in memory, at the start of the clock.
pub fn core() -> Core {
    set_clock(START);
    Core::in_memory(clock).unwrap()
}

/// A folder of one test's own, removed with everything in it when dropped.
#[derive(Debug)]
pub struct TempDir(PathBuf);

impl TempDir {
    pub fn new(name: &str) -> Self {
        static NEXT: AtomicUsize = AtomicUsize::new(0);
        let number = NEXT.fetch_add(1, Ordering::Relaxed);
        let dir = format!("fittin-api-{}-{name}-{number}", std::process::id());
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

/// The detail of a refusal; panics on any other answer.
pub fn refused(response: Response) -> String {
    match response {
        Response::Failed(Failure::BadRequest { detail }) => detail,
        other => panic!("not refused: {other:?}"),
    }
}

pub fn programs(core: &mut Core) -> Vec<ProgramCard> {
    match core.answer(Request::Programs) {
        Response::Programs(programs) => programs,
        other => panic!("{other:?}"),
    }
}

pub fn setup(core: &mut Core, program: &str) -> Setup {
    match core.answer(Request::Setup { program: program.into() }) {
        Response::Setup(setup) => setup,
        other => panic!("{other:?}"),
    }
}

pub fn home(core: &mut Core) -> Home {
    match core.answer(Request::Home) {
        Response::Home(home) => home,
        other => panic!("{other:?}"),
    }
}

pub fn run(core: &mut Core) -> RunView {
    home(core).run.expect("a run")
}

/// Starts run `id` of `program` with every max of its own at `max` kilograms, or with no
/// max when it is `None`.
pub fn start_run(core: &mut Core, id: &str, program: &str, max: Option<f64>) -> RunView {
    let maxes = match max {
        Some(max) => setup(core, program)
            .maxes
            .iter()
            .map(|lift| LiftMax { lift: lift.lift.clone(), max: kg(max) })
            .collect(),
        None => Vec::new(),
    };
    let request =
        Request::StartRun { id: id.into(), program: program.into(), maxes, weights: vec![] };
    match core.answer(request) {
        Response::Home(home) => home.run.expect("a run"),
        other => panic!("{other:?}"),
    }
}

/// Starts run `id` of `program` with these maxes in kilograms.
pub fn start_with(core: &mut Core, id: &str, program: &str, maxes: &[(&str, f64)]) -> RunView {
    let maxes =
        maxes.iter().map(|(lift, max)| LiftMax { lift: lift.to_string(), max: kg(*max) }).collect();
    let request =
        Request::StartRun { id: id.into(), program: program.into(), maxes, weights: vec![] };
    match core.answer(request) {
        Response::Home(home) => home.run.expect("a run"),
        other => panic!("{other:?}"),
    }
}

pub fn day(core: &mut Core, day: u32) -> PlannedDay {
    match core.answer(Request::Day { day }) {
        Response::Day(planned) => planned,
        other => panic!("{other:?}"),
    }
}

pub fn view(response: Response) -> WorkoutView {
    match response {
        Response::Workout(view) => view,
        other => panic!("{other:?}"),
    }
}

pub fn start_workout(core: &mut Core, id: &str, day: Option<u32>) -> WorkoutView {
    view(core.answer(Request::StartWorkout { id: id.into(), day }))
}

pub fn workout(core: &mut Core, id: &str) -> WorkoutView {
    view(core.answer(Request::Workout { id: id.into() }))
}

pub fn send(core: &mut Core, workout: &str, id: &str, changes: Vec<Change>) -> WorkoutView {
    view(core.answer(Request::Command { workout: workout.into(), id: id.into(), changes }))
}

pub fn history(core: &mut Core, before: Option<f64>, limit: u32) -> Vec<WorkoutCard> {
    match core.answer(Request::History { before, limit }) {
        Response::History(cards) => cards,
        other => panic!("{other:?}"),
    }
}

pub fn discarded(core: &mut Core) -> Vec<WorkoutCard> {
    match core.answer(Request::Discarded) {
        Response::History(cards) => cards,
        other => panic!("{other:?}"),
    }
}

/// The reps that do what a set asks: all of a fixed number, the top of a range, two more
/// than the least of "as many as possible".
pub fn reps_for(reps: Reps) -> u32 {
    match reps {
        Reps::Fixed { reps } => reps,
        Reps::Range { max, .. } => max,
        Reps::Amrap { min, .. } => min + 2,
        Reps::Seconds { seconds } => seconds,
    }
}

/// The weight a set is planned with; 40 kg where the lifter chooses.
pub fn weight_for(planned: &PlannedSet) -> Weight {
    match &planned.target {
        Target::Load(load) => load.weight,
        _ => kg(40.0),
    }
}

/// Every set of the workout done as planned.
pub fn as_planned(view: &WorkoutView) -> Vec<Change> {
    let sets = view.entries.iter().flat_map(|entry| &entry.sets);
    let done = |planned: &PlannedSet| DoneSet {
        weight: Some(weight_for(planned)),
        reps: reps_for(planned.reps),
        rpe: None,
    };
    sets.filter_map(|set| Some((set, set.planned.as_ref()?)))
        .map(|(set, planned)| Change::Record { set: set.id.clone(), done: done(planned) })
        .collect()
}

/// A day later, starts workout `id` from `day`, does every set as planned and finishes
/// it. Workouts that start at the same time count in the order of their ids.
pub fn train(core: &mut Core, id: &str, day: u32) -> WorkoutView {
    wait(DAY);
    let started = start_workout(core, id, Some(day));
    let mut changes = as_planned(&started);
    changes.push(Change::Finish);
    send(core, id, &format!("{id}-done"), changes)
}

/// A day later, starts workout `id` from `day` and finishes it without a set done.
pub fn skip(core: &mut Core, id: &str, day: u32) -> WorkoutView {
    wait(DAY);
    start_workout(core, id, Some(day));
    send(core, id, &format!("{id}-done"), vec![Change::Finish])
}

/// The sets the program has, without the warm-ups that are put before them.
pub fn of_the_program(slot: &PlannedSlot) -> Vec<&PlannedSet> {
    let added = |set: &&PlannedSet| {
        matches!(&set.target, Target::Load(load)
            if matches!(load.why, Why::EmptyBar | Why::WarmUp { .. }))
    };
    slot.sets.iter().filter(|set| !added(set)).collect()
}

/// Every planned set of a day, slot by slot.
pub fn targets(day: &PlannedDay) -> Vec<Vec<Target>> {
    let of_slot = |slot| of_the_program(slot).iter().map(|set| set.target.clone()).collect();
    day.slots.iter().map(of_slot).collect()
}

// ---- Programs that are not built in ----

use fittin_engine::run::Checkpoint;
use fittin_plan::program::{
    AtEnd, Block, Day, Exercise, Lift, MaxChange, MaxKind, MaxSource, Program, Rule, Slot, Text,
    Week, WeekKind,
};
use fittin_store::Store;
use fittin_store::runs::Run;

pub fn plan_kg(value: f64) -> fittin_core::Weight {
    fittin_core::Weight::kg(value).unwrap()
}

/// A slot of `exercise` on its lift, with sets in the text form and rules of its own.
pub fn slot(exercise: &str, name: &str, lift: &str, sets: &str, rules: Vec<Rule>) -> Slot {
    Slot {
        exercise: Exercise::named(exercise, name),
        lift: Some(lift.into()),
        track: None,
        sets: fittin_plan::program::sets::parse(sets).unwrap(),
        rest_seconds: None,
        note: Text::default(),
        rules,
        superset: None,
        tier: None,
    }
}

/// A block of weeks, a week being its days, a day being its slots.
pub fn block(name: &str, weeks: Vec<Vec<Vec<Slot>>>, review: &[(&str, f64)]) -> Block {
    let weeks = weeks.into_iter().map(|days| {
        let days = days.into_iter().enumerate();
        let days = days.map(|(at, slots)| Day {
            name: Text::plain(format!("day {}", at + 1)),
            minutes: None,
            slots,
        });
        Week { name: Text::default(), kind: WeekKind::Normal, days: days.collect() }
    });
    let review =
        review.iter().map(|(lift, add)| MaxChange { lift: lift.to_string(), add: plan_kg(*add) });
    Block { name: Text::plain(name), weeks: weeks.collect(), review: review.collect() }
}

/// A program on the training maxes of a squat and a bench.
pub fn program(id: &str, blocks: Vec<Block>, at_end: AtEnd) -> Program {
    let lift = |id: &str, name: &str| Lift {
        id: id.into(),
        name: Text::plain(name),
        max: MaxSource::Own(MaxKind::TrainingMax),
    };
    let program = Program {
        id: id.into(),
        name: Text::plain(id),
        description: Text::default(),
        lifts: vec![lift("squat", "Squat"), lift("bench", "Bench")],
        tracks: vec![],
        blocks,
        at_end,
    };
    assert_eq!(fittin_plan::program::check(&program), vec![]);
    program
}

/// A core on a file in `dir` whose current run `r` is of `program`, which is not a built-in
/// one, with these maxes in kilograms.
pub fn core_with(dir: &TempDir, program: &Program, maxes: &[(&str, f64)]) -> Core {
    set_clock(START);
    let path = dir.file("fittin.db");
    drop(Core::open(&path, clock).unwrap());
    let mut store = Store::open(&path).unwrap();
    let version = store.save_program(program, START as i64).unwrap();
    let maxes = maxes.iter().map(|(lift, max)| (lift.to_string(), plan_kg(*max))).collect();
    let run = Run {
        id: "r".into(),
        program_id: program.id.clone(),
        program_version: version,
        checkpoint: Checkpoint { maxes, ..Checkpoint::default() },
        started_at_ms: START as i64,
        ended_at_ms: None,
        active: false,
    };
    assert!(store.add_run(&run).unwrap());
    store.set_active_run(Some("r")).unwrap();
    drop(store);
    Core::open(&path, clock).unwrap()
}

/// The list of events of one account. As little as a server can do.
#[derive(Default)]
pub struct Server {
    pub events: Vec<Value>,
}

impl Server {
    pub fn answer(&mut self, call: &ServerCall) -> String {
        assert_eq!(call.path, "/v2/sync");
        let push: Value = serde_json::from_str(&call.body).unwrap();
        let mut own = Vec::new();
        for event in push["events"].as_array().unwrap() {
            own.push(event["id"].clone());
            if self.events.iter().all(|known| known["id"] != event["id"]) {
                let mut event = event.clone();
                event["seq"] = json!(self.events.len() + 1);
                self.events.push(event);
            }
        }
        let after = push["after"].as_u64().unwrap() as usize;
        let news = self.events[after..].iter().map(|event| match own.contains(&event["id"]) {
            true => json!({ "seq": event["seq"], "id": event["id"] }),
            false => event.clone(),
        });
        let news: Vec<Value> = news.collect();
        let device = &push["device"];
        json!({
            "after": after, "events": news, "upto": self.events.len(), "more": false,
            "devices": [
                { "id": device["id"], "name": device["name"], "seen_at": clock() as i64 },
                { "id": "a", "name": "Phone a", "seen_at": START as i64 },
            ],
        })
        .to_string()
    }

    /// Syncs until there is nothing more to say.
    pub fn sync(&mut self, core: &mut Core) {
        loop {
            let Response::ServerCall(call) = core.answer(Request::SyncCall) else { panic!() };
            let body = self.answer(&call);
            match core.answer(Request::SyncAnswer { status: 200, body }) {
                Response::Synced(step) if step.more => {}
                Response::Synced(_) => return,
                other => panic!("{other:?}"),
            }
        }
    }
}
