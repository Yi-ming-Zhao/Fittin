//! Thousands of random requests, most of them sensible, many of them not. The core never
//! panics, never fails with a bug or a storage failure, every answer survives the wire,
//! and a request it refuses changes nothing.

mod common;

use std::collections::{BTreeMap, BTreeSet};

use base64::Engine;
use base64::engine::general_purpose::STANDARD;
use common::*;
use fittin_api::Core;
use fittin_api::wire::{
    AccountOwner, BarForm, BodyPart, CardioActivityForm, CardioForm, CardioIcon, CardioMetric,
    Change, CheckInForm, ClipNote, ClipPlace, ClipPoint, Date, DateOrder, DayPlace, DoneSet,
    DropSet, EditText, EquipmentKind, ExerciseForm, ExerciseName, ExportFormat, Failure, Formula,
    FreeExercise, Grip, GymForm, HistoryTable, ImportColumn, ImportColumns, ImportField,
    Laterality, Length, LengthUnit, LiftMax, LoadForm, LoadMeaning, LoggingMode, Measurement,
    MeasurementForm, MetricValue, Movement, Muscle, Observed, Outcome, Palette, PaletteColor,
    PalettePart, PatternForm, PhaseContent, PhotoCard, Pick, PlatePairs, Position, PrivateKind,
    ProgramForm, QueueFilter, Reading, ReadingSource, RecordingEvent, Request, Response,
    ReviewedOnly, Role, SetClip, StartForm, Status, StepBackForm, TableContent, TrackWeight,
    VolumeBy, Weight, WeightRow, WeightUnit, WorkoutView, YearChange, decode, encode,
};

/// Small, fast and repeatable; quality does not matter here.
struct Random(u64);

impl Random {
    fn next(&mut self) -> u64 {
        self.0 ^= self.0 << 13;
        self.0 ^= self.0 >> 7;
        self.0 ^= self.0 << 17;
        self.0
    }

    fn below(&mut self, n: usize) -> usize {
        (self.next() % n as u64) as usize
    }

    fn one_in(&mut self, n: usize) -> bool {
        self.below(n) == 0
    }

    fn pick<T: Clone>(&mut self, from: &[T]) -> T {
        from[self.below(from.len())].clone()
    }
}

/// What the test knows of one workout, from the last view of it.
#[derive(Default)]
struct Known {
    sets: Vec<String>,
    /// Those that the lifter added.
    own: Vec<String>,
    entries: Vec<String>,
    commands: Vec<String>,
}

/// What the test knows, to make requests that mostly fit.
#[derive(Default)]
struct World {
    workouts: BTreeMap<String, Known>,
    /// Every workout seen, oldest first.
    order: Vec<String>,
    open: BTreeSet<String>,
    proposals: Vec<String>,
    lifts: Vec<String>,
    /// The last form of a program, the last code of one, and the days given back.
    form: Option<ProgramForm>,
    code: String,
    released: Vec<DayPlace>,
    /// Every run that was started.
    runs: Vec<String>,
    /// The cardio activities of the last file that was looked at, whether they have routes,
    /// and all of them with a route that were saved.
    found: Vec<String>,
    routes: bool,
    imported: Vec<String>,
    /// The recording that was started last.
    recording: Option<String>,
    next: usize,
}

impl World {
    fn fresh(&mut self, prefix: &str) -> String {
        self.next += 1;
        format!("{prefix}{}", self.next)
    }

    fn saw(&mut self, view: &WorkoutView) {
        if !self.workouts.contains_key(&view.id) {
            self.order.push(view.id.clone());
        }
        if view.status == Status::Open {
            self.open.insert(view.id.clone());
        } else {
            self.open.remove(&view.id);
        }
        let known = self.workouts.entry(view.id.clone()).or_default();
        known.entries = view.entries.iter().map(|entry| entry.id.clone()).collect();
        let sets = view.entries.iter().flat_map(|entry| &entry.sets);
        known.sets = sets.clone().map(|set| set.id.clone()).collect();
        known.own = sets.filter(|set| set.planned.is_none()).map(|set| set.id.clone()).collect();
    }

    fn workout(&self, random: &mut Random) -> String {
        if self.workouts.is_empty() || random.one_in(12) {
            return random.pick(&["nope".to_string(), String::new()]);
        }
        let open: Vec<_> = self.open.iter().cloned().collect();
        if open.is_empty() || random.one_in(3) {
            random.pick(&self.order)
        } else {
            random.pick(&open)
        }
    }
}

fn weight(random: &mut Random) -> Weight {
    let values = [0.0, 1.25, 2.5, 17.0, 20.0, 40.0, 57.5, 61.3, 100.0, 142.5, 300.0];
    let value = if random.one_in(15) {
        random.pick(&[f64::NAN, -5.0, f64::INFINITY, 1e9, -0.0])
    } else {
        random.pick(&values)
    };
    let unit = if random.one_in(4) { WeightUnit::Lbs } else { WeightUnit::Kg };
    Weight { value, unit }
}

fn text(random: &mut Random) -> String {
    match random.below(6) {
        0 => String::new(),
        1 => "x".repeat(5_000),
        2 => "膝盖 ok 💪".to_string(),
        3 => "\u{0}\n\t".to_string(),
        _ => "easy".to_string(),
    }
}

fn exercise(random: &mut Random) -> ExerciseName {
    let ids = [
        "squat",
        "bench_press",
        "lat_pulldowns",
        "custom:sled_push",
        "",
        "pull_up",
        "user-exercise:1",
    ];
    let id = random.pick(&ids).to_string();
    let name = if random.one_in(6) { String::new() } else { format!("Name of {id}") };
    ExerciseName { id, name }
}

/// An id from `known`, or now and then one that is not there.
fn one_of(random: &mut Random, known: &[String]) -> String {
    if known.is_empty() || random.one_in(8) {
        random.pick(&["nope".to_string(), String::new(), "e1s1".to_string()])
    } else {
        random.pick(known)
    }
}

fn maybe(random: &mut Random, known: &[String]) -> Option<String> {
    if random.one_in(3) { None } else { Some(one_of(random, known)) }
}

/// A new id, or now and then one that is taken or empty.
fn new_id(random: &mut Random, world: &mut World, taken: &[String]) -> String {
    match random.below(10) {
        0 if !taken.is_empty() => random.pick(taken),
        1 => String::new(),
        _ => world.fresh("n"),
    }
}

fn change(random: &mut Random, world: &mut World, workout: &str) -> Change {
    let own = world.workouts.get(workout).map(|known| known.own.clone()).unwrap_or_default();
    let (sets, entries, commands) = match world.workouts.get(workout) {
        Some(known) => (known.sets.clone(), known.entries.clone(), known.commands.clone()),
        None => Default::default(),
    };
    let reps = |random: &mut Random| {
        if random.one_in(10) { random.pick(&[0, 200, 100_000]) } else { random.pick(&[1, 3, 5, 8]) }
    };
    let rpe = |random: &mut Random| random.pick(&[None, Some(8.0), Some(10.0), Some(11.0)]);
    match random.below(35) {
        31 | 32 => Change::Drops {
            set: one_of(random, &sets),
            done: (0..random.pick(&[0, 1, 2, 2, 30]))
                .map(|_| DropSet {
                    weight: random.one_in(2).then(|| weight(random)),
                    reps: reps(random),
                })
                .collect(),
        },
        33 | 34 => Change::Observe {
            set: one_of(random, &sets),
            observed: Observed {
                left: random.pick(&[None, Some(0), Some(3), Some(u32::MAX)]),
                outcome: random.pick(&[None, Some(Outcome::Failed), Some(Outcome::Missed)]),
                standard_met: random.pick(&[None, Some(true), Some(false)]),
                setup: text(random),
            },
        },
        0..=11 => {
            let weight = if random.one_in(10) { None } else { Some(weight(random)) };
            let done = DoneSet { weight, reps: reps(random), rpe: rpe(random) };
            Change::Record { set: one_of(random, &sets), done }
        }
        12 => Change::Clear { set: one_of(random, &sets) },
        13 => Change::Aim {
            set: one_of(random, &sets),
            weight: random.one_in(2).then(|| weight(random)),
            reps: random.one_in(2).then(|| reps(random)),
        },
        14 => Change::AddSet {
            entry: one_of(random, &entries),
            set: new_id(random, world, &sets),
            after: maybe(random, &sets),
            role: random.pick(&[Role::Warmup, Role::Work]),
            weight: random.one_in(2).then(|| weight(random)),
            reps: random.one_in(2).then(|| reps(random)),
        },
        15 => Change::RemoveSet { set: one_of(random, &sets) },
        16 => Change::AddEntry {
            entry: new_id(random, world, &entries),
            after: maybe(random, &entries),
            exercise: exercise(random),
        },
        17 => Change::RemoveEntry { entry: one_of(random, &entries) },
        18 => Change::Move { entry: one_of(random, &entries), after: maybe(random, &entries) },
        19 => Change::Swap {
            entry: one_of(random, &entries),
            exercise: exercise(random),
            rest: new_id(random, world, &entries),
        },
        20 => {
            let count = random.below(4);
            let entries = (0..count).map(|_| one_of(random, &entries)).collect();
            let long = text(random);
            let label = random.pick(&[None, Some("A".to_string()), Some(long)]);
            Change::Superset { entries, label }
        }
        21 if random.one_in(2) => {
            Change::Skip { entry: one_of(random, &entries), skipped: random.one_in(2) }
        }
        21 => Change::SkipSet { set: one_of(random, &sets), skipped: !random.one_in(3) },
        22 if random.one_in(3) => Change::Role {
            set: one_of(random, &own),
            role: random.pick(&[Role::Warmup, Role::Work]),
        },
        22 if random.one_in(2) => Change::Rest {
            entry: one_of(random, &entries),
            seconds: random.pick(&[None, Some(0), Some(90), Some(3600), Some(3601)]),
        },
        22 => Change::NoteWorkout { text: text(random) },
        23 => Change::NoteEntry { entry: one_of(random, &entries), text: text(random) },
        24 => Change::NoteSet { set: one_of(random, &sets), text: text(random) },
        25 => {
            let at = if random.one_in(5) {
                random.pick(&[f64::NAN, -1.0, 1e20])
            } else {
                clock() - random.below(3) as f64 * HOUR
            };
            Change::StartedAt { at }
        }
        26 => Change::Finish,
        30 => Change::Restore,
        27 => random.pick(&[Change::Reopen, Change::Discard, Change::Restore]),
        _ => Change::Undo { command: one_of(random, &commands) },
    }
}

fn changes(random: &mut Random, world: &mut World, workout: &str) -> Vec<Change> {
    let count = if random.one_in(40) { random.pick(&[0, 300]) } else { 1 + random.below(4) };
    (0..count).map(|_| change(random, world, workout)).collect()
}

/// A command id: mostly new, sometimes one sent before.
fn command_id(random: &mut Random, world: &mut World, workout: &str) -> String {
    let sent = world.workouts.get(workout).map(|known| known.commands.clone()).unwrap_or_default();
    match random.below(12) {
        0 if !sent.is_empty() => random.pick(&sent),
        1 => String::new(),
        _ => world.fresh("c"),
    }
}

fn of_progress(random: &mut Random, world: &World) -> Request {
    let offset_minutes = random.pick(&[0, 0, 540, -300, i32::MIN]);
    let exercise = random.pick(&["squat", "bench_press", "nope"]).to_string();
    match random.below(9) {
        0 => Request::Progress { offset_minutes },
        1 => Request::ExerciseProgress { exercise, offset_minutes },
        2 => Request::MilestoneFeed { offset_minutes },
        3 => Request::MilestonesSeen { offset_minutes },
        4 => Request::Volume {
            by: random.pick(&[VolumeBy::Week, VolumeBy::PlanWeek]),
            offset_minutes,
        },
        5 => Request::MuscleLoad { days: random.pick(&[0, 1, 30, 366, 367]), offset_minutes },
        6 => Request::WorkSets { exercise, workouts: vec![world.workout(random)] },
        7 => Request::TrainingDays { offset_minutes },
        _ => Request::WorkoutsBetween {
            first: Date { year: 2025, month: 12, day: random.pick(&[1, 20, 32]) },
            last: Date { year: 2026, month: random.pick(&[1, 5]), day: 9 },
            offset_minutes,
        },
    }
}

/// A time of the last days, or none at all.
fn lately(random: &mut Random) -> f64 {
    if random.one_in(12) {
        return random.pick(&[f64::NAN, -1.0, 1e20, clock() + 3.0 * DAY]);
    }
    clock() - random.below(100) as f64 * HOUR
}

/// The first most of the time, else one of the others.
fn mostly<T: Clone>(random: &mut Random, good: T, others: &[T]) -> T {
    if random.one_in(6) { random.pick(others) } else { good }
}

fn metrics(random: &mut Random) -> Vec<MetricValue> {
    let mut metrics = vec![
        MetricValue {
            metric: CardioMetric::Duration,
            value: mostly(random, 1800.0, &[60.0, 0.0, f64::NAN, 1e9]),
        },
        MetricValue {
            metric: CardioMetric::Distance,
            value: mostly(random, 5.0, &[0.4, -1.0, f64::INFINITY]),
        },
        MetricValue {
            metric: CardioMetric::HeartRate,
            value: mostly(random, 131.0, &[161.0, 12.0, 400.0]),
        },
        MetricValue { metric: CardioMetric::MaxHeartRate, value: 160.0 },
    ];
    metrics.truncate(mostly(random, 2 + random.0 as usize % 3, &[0, 1]));
    metrics
}

fn cardio_form(random: &mut Random) -> CardioForm {
    let others = ["cardio:cycling", "user-cardio:1", "cardio:nope", ""];
    CardioForm {
        activity: mostly(random, "cardio:running", &others).into(),
        at: lately(random),
        metrics: metrics(random),
        elapsed: mostly(random, None, &[Some(4000.0), Some(1.0), Some(f64::NAN)]),
        note: mostly(random, String::new(), &["x".repeat(5_000), "easy".into()]),
    }
}

/// What the phone tells of a recording: positions a few metres apart, and presses.
fn recording_events(random: &mut Random) -> Vec<RecordingEvent> {
    let count = random.below(12);
    let event = |at: usize, random: &mut Random| match random.below(14) {
        0 => RecordingEvent::Pause,
        1 => RecordingEvent::Resume,
        2 => RecordingEvent::Interrupt,
        3 => RecordingEvent::Lap,
        4 => RecordingEvent::AutoPause { on: random.one_in(2) },
        5 | 6 => RecordingEvent::Finish,
        _ => RecordingEvent::Fix {
            lat: if random.one_in(20) { random.pick(&[f64::NAN, 91.0]) } else { 0.0 },
            lon: at as f64 * 0.0001,
            at: clock() - (count - at) as f64 * 3000.0,
            accuracy: random.pick(&[4.0, 8.0, 80.0, f64::NAN]),
            altitude: random.pick(&[None, Some(12.0), Some(f64::NAN)]),
        },
    };
    (0..count).map(|at| event(at, random)).collect()
}

/// A file of a watch or an app, whole, in two parts or broken.
fn import_file(random: &mut Random) -> Request {
    let minute = random.below(60);
    let gpx = format!(
        "<gpx><trk><type>running</type><trkseg>\
         <trkpt lat='0' lon='0'><time>2025-12-01T06:{minute:02}:00Z</time></trkpt>\
         <trkpt lat='0' lon='0.004'><time>2025-12-01T06:{minute:02}:50Z</time></trkpt>\
         </trkseg></trk></gpx>"
    );
    let csv = format!("start,minutes,km\n2025-12-01 07:{minute:02},30,5\nnothing,,\n");
    let (name, text) = random.pick(&[
        ("run.gpx", gpx.clone()),
        ("run.gpx", gpx),
        ("log.csv", csv.clone()),
        ("log.csv", csv),
        ("run.fit", "not a file of a watch".to_string()),
        ("empty.tcx", String::new()),
    ]);
    let data = if random.one_in(12) { "no base64".into() } else { STANDARD.encode(text) };
    let (part, parts) = mostly(random, (0, 1), &[(0, 2), (1, 2), (3, 2)]);
    Request::ImportFile {
        id: "file".into(),
        name: name.into(),
        part,
        parts,
        data,
        offset_minutes: mostly(random, 0, &[540, i32::MIN]),
    }
}

fn check_in(random: &mut Random) -> CheckInForm {
    let hours = mostly(random, 7.5, &[0.0, 25.0, f64::NAN]);
    let hours = Reading { value: hours, source: ReadingSource::Own };
    CheckInForm {
        sleep_quality: random.pick(&[None, Some(1), Some(5)]),
        energy: mostly(random, Some(3), &[None, Some(u32::MAX)]),
        recovery: None,
        discomfort: random.pick(&[None, Some(0), Some(10)]),
        part: random.pick(&[None, Some(BodyPart::Knee)]),
        trigger: text(random),
        sleep_hours: random.one_in(2).then_some(hours),
        resting_heart_rate: None,
        hrv: None,
    }
}

fn corners(random: &mut Random) -> Vec<ClipPoint> {
    let count = mostly(random, 3, &[0, 1, 2, 4]);
    (0..count)
        .map(|_| ClipPoint {
            x: mostly(random, 0.25, &[0.5, 0.0, 2.0, f64::NAN]),
            y: mostly(random, 0.5, &[0.75, 1.0, -0.1]),
        })
        .collect()
}

/// A request about the videos of sets.
fn of_clips(random: &mut Random, world: &World) -> Request {
    let workout = world.workout(random);
    let id = mostly(random, "clip1", &["clip2", ""]).to_string();
    match random.below(8) {
        5 => Request::ClipAngle { aspect: 0.5625, points: corners(random) },
        6 => Request::ClipHeads { id: mostly(random, None, &[Some(id)]) },
        7 => {
            let own = "{\"id\":\"clip2\",\"workout\":\"w1\",\"set\":\"e1s1\",\"at\":5,\"seconds\":9.5,\"aspect\":0.5,\"part\":null}";
            let head = format!(
                "{{\"mime\":\"video/mp4\",\"notes\":[\"5\\tup\"],\"marks\":[],\"bytes\":7,\"fittin\":{own}}}"
            );
            let into = ClipPlace { workout, set: "e1s1".into() };
            Request::FindClips {
                heads: vec![mostly(random, head, &[String::new(), "{}".into()])],
                into: mostly(random, None, &[Some(into)]),
                id,
            }
        }
        0 => Request::SetClips { workout },
        1 => Request::DeleteSetClip { id },
        2 => Request::LooseClips,
        _ => {
            let sets = world.workouts.get(&workout).map(|known| known.sets.clone());
            Request::SaveSetClip {
                clip: SetClip {
                    id,
                    workout,
                    set: sets
                        .filter(|sets| !sets.is_empty())
                        .map_or(String::new(), |sets| random.pick(&sets)),
                    at: lately(random),
                    file: mostly(random, "clip1.mp4", &["", "../clip.mp4", ".mp4"]).into(),
                    bytes: mostly(random, 4e6, &[0.0, f64::NAN]),
                    seconds: mostly(random, 21.5, &[0.0, f64::NAN, 1e9]),
                    from: mostly(random, None, &[Some(1.0), Some(f64::NAN)]),
                    to: mostly(random, None, &[Some(9.0), Some(0.5)]),
                    aspect: mostly(random, 0.5625, &[0.0, f64::NAN]),
                    notes: vec![ClipNote {
                        at: mostly(random, 3.5, &[f64::NAN, -1.0]),
                        text: mostly(random, "Knees in", &["", "\u{1f3cb}\t\n"]).into(),
                        points: corners(random),
                        angle: None,
                    }],
                },
            }
        }
    }
}

/// A request of the pages "Body" and "Cardio".
fn of_body_and_cardio(random: &mut Random, world: &World) -> Request {
    let offset_minutes = mostly(random, 0, &[540, -300, i32::MIN]);
    let deleted = random.one_in(2);
    let measurement = mostly(random, "m1", &["m2", "m3", ""]).to_string();
    let last = world.recording.as_deref().unwrap_or("rec1");
    let recording = mostly(random, last, &["rec1", "rec2", "rec3", ""]).to_string();
    let own = random.pick(&["user-cardio:1", "user-cardio:1", "cardio:running"]).to_string();
    let record = mostly(random, "r1", &["r2", "rec1", ""]).to_string();
    // What is done with a route needs one, and only a file brings it.
    if world.imported.is_empty() && random.one_in(4) {
        let records = world.found.clone();
        return match world.routes && random.one_in(2) {
            true => Request::ImportRecords { file: "file".into(), records },
            false => import_file(random),
        };
    }
    // Those of a file have a route.
    let imported = match &world.imported[..] {
        [] => String::new(),
        all => random.pick(all),
    };
    let route = mostly(random, imported.clone(), &[recording.clone(), record.clone()]);
    let record = if random.one_in(4) { imported } else { record };
    let day = Date { year: mostly(random, 2020, &[2999, 0]), month: 1, day: random.pick(&[1, 2]) };
    let kind = random.pick(&[PrivateKind::Medication, PrivateKind::Cycle]);
    match random.below(40) {
        0 => Request::Body { offset_minutes, days: random.pick(&[None, Some(0), Some(30)]) },
        1 => Request::SetBodyUnit { unit: random.pick(&[WeightUnit::Kg, WeightUnit::Lbs]) },
        2 => Request::SaveMeasurement {
            id: measurement,
            form: MeasurementForm {
                at: lately(random),
                weight: random.one_in(4).then(|| weight(random)),
                body_fat: mostly(random, Some(14.5), &[None, Some(140.0), Some(f64::NAN)]),
                waist: random.one_in(4).then(|| Length {
                    value: random.pick(&[84.0, 33.0, -1.0, f64::NAN]),
                    unit: random.pick(&[LengthUnit::Cm, LengthUnit::Inch]),
                }),
                note: mostly(random, String::new(), &["x".repeat(5_000), "easy".into()]),
            },
        },
        3 => Request::DeleteMeasurement { id: measurement, deleted },
        4 => Request::Photos,
        5 => Request::SavePhoto {
            photo: PhotoCard {
                id: mostly(random, "p1", &["p2", ""]).into(),
                at: lately(random),
                bytes: mostly(random, 120_000.0, &[0.0, f64::NAN]),
                digest: mostly(random, "ab", &["xy", ""]).repeat(32),
                width: mostly(random, 900, &[0]),
                height: 1200,
                weight: None,
            },
        },
        6 => Request::DeletePhoto { id: random.pick(&["p1", "p2"]).into() },
        7 if random.one_in(2) => Request::CardioWeeks { offset_minutes },
        7 => Request::Cardio { offset_minutes },
        8 => Request::CardioActivities,
        9 => Request::SaveCardioActivity {
            id: own,
            form: CardioActivityForm {
                name_en: random.pick(&["Rucking", "Rucking", ""]).into(),
                name_zh: text(random),
                icon: random.pick(&[CardioIcon::Run, CardioIcon::Generic]),
                gps: random.one_in(2),
                required: random.pick(&[vec![], vec![CardioMetric::Distance]]),
                optional: random.pick(&[vec![], vec![CardioMetric::Distance; 2]]),
            },
        },
        10 => Request::DeleteCardioActivity { id: own, deleted },
        11 => Request::CardioRecords {
            before: random.pick(&[None, Some(clock()), Some(f64::NAN)]),
            limit: random.pick(&[0, 1, 50, u32::MAX]),
        },
        12 => Request::CardioRecord { id: record },
        13 | 14 => Request::SaveCardioRecord { id: record, form: cardio_form(random) },
        15 => Request::DeleteCardioRecord { id: record, deleted },
        16 | 17 => Request::StartRecording {
            id: recording,
            activity: mostly(random, "cardio:running", &["cardio:cycling", "cardio:nope"]).into(),
            at: clock(),
            ticks: clock(),
            auto_pause: random.one_in(2),
        },
        18 | 19 => Request::Record {
            id: recording,
            at: clock(),
            ticks: if random.one_in(15) { f64::NAN } else { clock() },
            events: recording_events(random),
            save: random.one_in(3),
        },
        20 => Request::Recording { id: recording },
        21 => Request::DiscardRecording { id: recording },
        22 | 23 => Request::SaveRecording {
            id: recording,
            form: random.one_in(3).then(|| cardio_form(random)),
        },
        24 => Request::Route { id: route },
        25 => Request::RouteMap { id: route, zoom: random.pick(&[None, Some(3), Some(99)]) },
        26 => Request::ExportRoute { id: route },
        // Mostly one that has no route: the others are needed for a map and a file.
        27 => Request::DeleteRoute { id: if random.one_in(6) { route } else { recording } },
        28 => match random.below(4) {
            0 => Request::RoutesHere,
            1 => Request::RouteToSend { record: route },
            // Never whole by chance; it changes nothing then.
            2 => Request::TakeRoute {
                id: route,
                manifest: random.pick(&["", "{}", "{\"chunks\":[\"a\"]}"]).into(),
                parts: vec![text(random)],
            },
            _ => Request::Routes,
        },
        29..=31 => import_file(random),
        32 => Request::ImportColumns {
            file: mostly(random, "file", &["nope"]).into(),
            columns: ImportColumns {
                columns: [ImportField::Start, ImportField::Duration, ImportField::Distance]
                    .into_iter()
                    .zip([0, 1, mostly(random, 2, &[9])])
                    .map(|(field, column)| ImportColumn { field, column })
                    .collect(),
                seconds: random.one_in(2),
            },
        },
        33 => Request::CheckIn { day: random.pick(&[None, Some(day)]), offset_minutes },
        34 | 35 => Request::SaveCheckIn { day, form: check_in(random), offset_minutes },
        36 => Request::PrivateEntry { day, kind },
        37 => Request::SavePrivateEntry {
            day,
            kind,
            text: mostly(random, "5 mg".to_string(), &[String::new(), "x".repeat(241)]),
            adult: !random.one_in(3),
            offset_minutes,
        },
        38 => Request::ClearCheckIn { day, offset_minutes },
        _ => Request::ImportRecords {
            file: mostly(random, "file", &["nope"]).into(),
            records: if random.one_in(6) { vec!["nope".into()] } else { world.found.clone() },
        },
    }
}

fn request(random: &mut Random, world: &mut World) -> Request {
    // Open workouts are put away now and then, as lifters do.
    if world.open.len() > 3 && random.one_in(3) {
        let workout = world.open.iter().next().cloned().unwrap_or_default();
        let id = world.fresh("c");
        return Request::Command { workout, id, changes: vec![Change::Finish] };
    }
    if random.one_in(10) {
        return of_me(random);
    }
    if random.one_in(14) {
        return of_editor(random, world);
    }
    if random.one_in(20) {
        return of_progress(random, world);
    }
    if random.one_in(7) {
        return of_body_and_cardio(random, world);
    }
    if random.one_in(40) {
        return of_clips(random, world);
    }
    if random.one_in(40) {
        return of_the_account(random);
    }
    // Days given back are rare, so one that waits is often used.
    if !world.released.is_empty() && random.one_in(8) {
        let which = random.pick(&[24, 26]);
        return run_request(random, world, which);
    }
    match random.below(149) {
        at @ 108.. => run_request(random, world, at - 108),
        0..=29 => {
            let workout = world.workout(random);
            let id = command_id(random, world, &workout);
            let changes = changes(random, world, &workout);
            if let Some(known) = world.workouts.get_mut(&workout) {
                known.commands.push(id.clone());
            }
            Request::Command { workout, id, changes }
        }
        30..=35 => {
            let id = if random.one_in(8) { world.workout(random) } else { world.fresh("w") };
            Request::StartWorkout {
                id,
                day: random.pick(&[None, Some(0), Some(1), Some(3), Some(9)]),
            }
        }
        36..=43 => Request::Workout { id: world.workout(random) },
        44..=48 => {
            let workout = world.workout(random);
            Request::Preview { changes: changes(random, world, &workout), workout }
        }
        49..=53 => {
            let workout = world.workout(random);
            let id = command_id(random, world, &workout);
            Request::CommandKeeping { changes: changes(random, world, &workout), workout, id }
        }
        54..=57 => Request::Home,
        58..=61 => Request::Day { day: random.pick(&[0, 1, 2, 3, 4, 7, u32::MAX]) },
        62..=64 => Request::History {
            before: random.pick(&[None, Some(clock()), Some(START), Some(f64::NAN)]),
            limit: random.pick(&[0, 1, 5, 30, 1_000]),
        },
        65 => Request::Discarded,
        66..=69 => {
            let mut keys = world.proposals.clone();
            keys.extend(["{}".to_string(), "nope".to_string()]);
            keys.push(r#"{"review":{"round":0,"block":0,"lift":"squat"}}"#.to_string());
            let id = if random.one_in(10) { "d-same".to_string() } else { world.fresh("d") };
            Request::Decide { id, proposal: random.pick(&keys), accept: random.one_in(2) }
        }
        70..=72 => {
            let mut lifts = world.lifts.clone();
            lifts.push("nope".to_string());
            Request::SetMax { id: world.fresh("m"), lift: random.pick(&lifts), max: weight(random) }
        }
        73..=78 => Request::Load {
            exercise: exercise(random).id,
            wanted: weight(random),
            pick: random.pick(&[Pick::Nearest, Pick::Heavier, Pick::Lighter]),
        },
        79..=80 => Request::Exercises {
            query: random.pick(&["", "squat", "卧推", "zz"]).into(),
            equipment: random.pick(&[None, Some(EquipmentKind::Barbell)]),
            muscle: random.pick(&[None, Some(Muscle::Chest)]),
        },
        81 => Request::LoadBar { wanted: weight(random) },
        82 => Request::SetUnit { unit: random.pick(&[WeightUnit::Kg, WeightUnit::Lbs]) },
        83 => Request::SetLanguage { language: random.pick(&["en", "zh", "fr", ""]).into() },
        84 => Request::Settings,
        85 => Request::About,
        86 => Request::Programs,
        87 => {
            let program = random.pick(&ALL);
            Request::Setup { program: random.pick(&[program, "nope"]).into() }
        }
        88 => {
            let run = random.pick(&["r".to_string(), format!("r{}", world.next), "nope".into()]);
            Request::EndRun { run }
        }
        89 => random.pick(&[
            Request::Backups,
            Request::MakeBackup,
            Request::RestoreBackup { name: "fittin-0000000000000001-v1-asked.db".into() },
        ]),
        90..=93 => Request::Home,
        103 => Request::Exercise { id: exercise(random).id },
        104 => Request::SaveExercise {
            id: random.pick(&["user-exercise:1", "user-exercise:1", "squat"]).into(),
            form: form(random),
            copied_from: random.pick(&[None, Some("squat".to_string()), Some("nope".into())]),
        },
        105 => Request::DeleteExercise {
            id: random.pick(&["user-exercise:1", "user-exercise:1", "squat"]).into(),
        },
        106 if random.one_in(2) => Request::SetRest {
            exercise: exercise(random).id,
            seconds: random.pick(&[None, Some(0), Some(90), Some(4000)]),
        },
        106 if random.one_in(2) => {
            let instead_of = random.one_in(2).then(|| exercise(random).id);
            Request::Choices { instead_of }
        }
        106 => Request::Milestones,
        107 => {
            let count = random.below(4);
            Request::SetMilestones { exercises: (0..count).map(|_| exercise(random).id).collect() }
        }
        94 => Request::Program { id: random.pick(&[ALL[0], ALL[1], ALL[4], "nope", ""]).into() },
        95 => Request::Months { offset_minutes: random.pick(&[0, 540, -300, 1081, i32::MIN]) },
        96 => Request::SetFormula {
            formula: random.pick(&[Formula::Epley, Formula::Brzycki, Formula::Wathan]),
        },
        99 => match start_run(random, world) {
            Request::StartRun { program, maxes, .. } => {
                Request::StartPreview { program, maxes, weights: vec![] }
            }
            other => other,
        },
        98 => Request::Demo { now: clock(), offset_minutes: 0 },
        97 => Request::SetDisplayName {
            name: random.pick(&["", " Sam ", "小明", &"x".repeat(41)]).into(),
        },
        _ => start_run(random, world),
    }
}

/// A request of the tab "Me". Deleting everything is not one of them: what the test knows
/// would be gone.
fn of_me(random: &mut Random) -> Request {
    const GYMS: [&str; 5] = ["gym:kg", "gym:lb", "gym:1", "gym:2", "bar"];
    match random.below(21) {
        0 => Request::SetLogging { mode: random.pick(&[LoggingMode::Cards, LoggingMode::List]) },
        1 => Request::SetRestSignal { sound: random.one_in(2), vibration: random.one_in(2) },
        2 => {
            Request::SetPalette { id: random.pick(&["inkSaffron", "user-palette:1", "no"]).into() }
        }
        3 => Request::SetGlass { opacity: random.pick(&[0.35, 0.72, 1.0, 0.2, f64::NAN]) },
        4 => Request::CheckPalette { palette: palette(random) },
        5 | 6 => Request::SavePalette { palette: palette(random) },
        7 => Request::DeletePalette { id: random.pick(&["user-palette:1", "inkSaffron"]).into() },
        8 => Request::Gyms,
        9 | 10 => Request::SaveGym { id: random.pick(&GYMS).into(), form: gym_form(random) },
        11 => Request::UseGym { id: random.pick(&GYMS).into() },
        12 => Request::DeleteGym { id: random.pick(&GYMS).into() },
        13 => Request::GymSample {
            form: gym_form(random),
            bar: random.pick(&[None, None, Some("bar".to_string())]),
            wanted: weight(random),
            pick: random.pick(&[Pick::Nearest, Pick::Heavier, Pick::Lighter]),
        },
        14 => Request::Convert {
            weight: weight(random),
            to: random.pick(&[WeightUnit::Kg, WeightUnit::Lbs]),
        },
        15 => Request::ExerciseUse { id: exercise(random).id },
        16 => Request::Data,
        18 => Request::FileContents { text: random.pick(&["", "{}", "{\"fittin\":1}"]).into() },
        17 => Request::BackupContents { name: "fittin-0000000000000001-v1-asked.db".into() },
        _ => Request::Export {
            format: random.pick(&[ExportFormat::Json, ExportFormat::Csv]),
            offset_minutes: random.pick(&[0, 540, 1081]),
        },
    }
}

/// A request about the account. Somebody else's data is never put in the place of this: what
/// the test knows would be gone.
fn of_the_account(random: &mut Random) -> Request {
    let account = |id: &str| AccountOwner { id: id.into(), email: "lifter@example.com".into() };
    let (device, device_name) = ("d1".to_string(), text(random));
    match random.below(12) {
        0..=2 => Request::OpenAccount { account: account("u1"), device, device_name },
        3 => {
            let other = random.pick(&["u2", ""]);
            Request::OpenAccount { account: account(other), device, device_name }
        }
        4 => Request::SwitchAccount { account: account("u1"), device, device_name },
        5 if random.one_in(2) => Request::LeaveAccount,
        5 | 6 => Request::Account,
        7 | 8 => Request::SyncCall,
        9 => Request::SyncAnswer {
            status: random.pick(&[200, 404, 500, u32::MAX]),
            body: random.pick(&["", "{}", "[1]", "{\"after\":-1}", "{\"code\":\"no\"}"]).into(),
        },
        10 => Request::Conflicts,
        _ => Request::Settle {
            conflict: "gym:gym:kg".into(),
            keep: "now".into(),
            both: random.one_in(2),
            new_id: "n".into(),
        },
    }
}

fn gym_form(random: &mut Random) -> GymForm {
    let any = weight(random);
    let unit = random.pick(&[WeightUnit::Kg, WeightUnit::Kg, WeightUnit::Lbs]);
    let of = |value| Weight { value, unit };
    let bars = 1 + random.below(2);
    let row = WeightRow { first: of(2.5), last: of(50.0), step: of(2.5) };
    GymForm {
        name: random.pick(&["Iron House", "健身房", "Garage", ""]).into(),
        collar_each: of(random.pick(&[0.0, 2.5])),
        bars: ["bar", "bar:2"][..bars]
            .iter()
            .map(|id| BarForm {
                id: id.to_string(),
                name: "Bar".into(),
                weight: of(random.pick(&[15.0, 20.0, 45.0])),
                collar_each: None,
                exercises: if random.one_in(3) { vec![exercise(random)] } else { vec![] },
            })
            .collect(),
        main_bar: random.pick(&[Some("bar"), Some("bar"), Some("bar"), None]).map(Into::into),
        plates: [25.0, 20.0, 10.0, 5.0, 2.5, 1.25]
            .map(|size| PlatePairs { plate: of(size), pairs: random.pick(&[0, 1, 2, 4]) })
            .into_iter()
            .chain(random.one_in(8).then_some(PlatePairs { plate: any, pairs: 1 }))
            .collect(),
        dumbbells: if random.one_in(3) { vec![] } else { vec![row] },
        kettlebells: vec![],
    }
}

fn palette(random: &mut Random) -> Palette {
    use PalettePart::*;
    let colors = [
        (Background, "#10130F"),
        (Surface, "#191E18"),
        (Foreground, "#EEF1EA"),
        (
            MutedForeground,
            random.pick(&["#9DA597", "#9DA597", "#9DA597", "#9DA597", "#222222", "teal"]),
        ),
        (Accent, "#C9A85C"),
        (AccentInk, "#16120A"),
        (Strength, "#E0915F"),
        (Cardio, "#93A6E8"),
        (Success, random.pick(&["#8CC37A", "#8CC37A", "#3FBFBF"])),
        (Warning, "#E2B64E"),
        (Danger, "#E57373"),
    ];
    Palette {
        id: random.pick(&["user-palette:1", "user-palette:1", "forest"]).into(),
        name: random.pick(&["Forest", "墨绿", "Forest", ""]).into(),
        base: random.pick(&["obsidianBrass", "obsidianBrass", "obsidianBrass", "neon"]).into(),
        dark: true,
        colors: colors.map(|(part, color)| PaletteColor { part, color: color.into() }).to_vec(),
    }
}

/// A request of the plan editor and of training without a plan.
fn of_editor(random: &mut Random, world: &mut World) -> Request {
    let draft = random.pick(&[None, Some("user-program:1".to_string()), Some(GZCLP.to_string())]);
    match random.below(11) {
        0 => Request::FormView { form: program_form(random, world) },
        1 | 2 => Request::KeepDraft { form: program_form(random, world) },
        3 => Request::Draft { id: draft },
        4 => Request::Drafts,
        5 => Request::DropDraft { id: draft },
        which @ (6 | 7) => {
            let form = program_form(random, world);
            let track = form.tracks.first().cloned();
            let weeks = form.blocks.into_iter().flat_map(|block| block.weeks);
            let mut slots = weeks.flat_map(|week| week.days).flat_map(|day| day.slots);
            let Some(slot) = slots.next() else { return Request::Drafts };
            if which == 6 {
                return Request::Pattern { slot, track };
            }
            let add = weight(random);
            let pattern = match random.below(7) {
                0 => PatternForm::Choose,
                1 => PatternForm::OfMax { raise: random.one_in(2).then_some(add) },
                2 => PatternForm::Stay,
                3 => PatternForm::AddWeight {
                    add,
                    back: random.one_in(2).then(|| StepBackForm {
                        misses: random.pick(&[1, 3, 9]),
                        less_percent: random.pick(&[10.0, f64::NAN]),
                    }),
                },
                4 => PatternForm::RepsFirst { add },
                5 => PatternForm::ByRpe { add },
                _ => PatternForm::Steps { add, less_percent: random.pick(&[15.0, 200.0]) },
            };
            Request::ApplyPattern { slot, track, pattern, new_track: "track:new".into() }
        }
        8 => Request::QrCode {
            text: random
                .pick(&["fittin-plan:@gzclp-4day-12week", "膝", "", &"x".repeat(4_000)])
                .into(),
        },
        9 => Request::FreeSuggestions {
            exercises: (0..random.below(4)).map(|_| exercise(random)).collect(),
        },
        _ => {
            let exercises = (0..random.below(3))
                .map(|_| FreeExercise {
                    exercise: exercise(random),
                    sets: random.pick(&[3, 3, 5, 0, u32::MAX]),
                    reps: random.pick(&[12, 12, 30, 0]),
                    weight: random.one_in(2).then(|| weight(random)),
                })
                .collect();
            Request::StartFree { id: world.fresh("w"), exercises }
        }
    }
}

/// Requests about programs of the lifter, the start of a run and days given back.
fn run_request(random: &mut Random, world: &mut World, which: usize) -> Request {
    let ids = ["user-program:1", "user-program:2", GZCLP, SHENSHI, "nope", ""];
    let id = |random: &mut Random| random.pick(&ids).to_string();
    let new_id = |random: &mut Random| random.pick(&ids[..3]).to_string();
    let codes = [
        world.code.clone(),
        "fittin-plan:@gzclp-4day-12week".to_string(),
        "fittin-plan:H4sIAAAA".to_string(),
        "\u{0}膝".to_string(),
    ];
    let texts = ["Squat: 3x5 80%\nDip", "深蹲：1x1 @8, 4x3 -10%", "3x5", "Squat: 9999999x5", ""];
    match which {
        0 | 1 => Request::ProgramForm { id: Some(id(random)).filter(|id| !id.is_empty()) },
        2 => Request::CheckProgram { form: program_form(random, world) },
        3 | 4 => Request::SaveProgram {
            form: program_form(random, world),
            new_id: new_id(random),
            as_copy: random.one_in(3),
        },
        5 => Request::CopyProgram { id: id(random), new_id: new_id(random) },
        6 => Request::RenameProgram { id: id(random), name: text(random) },
        7 => Request::DeleteProgram { id: id(random) },
        8 => {
            let form = program_form(random, world);
            let day = form.blocks.into_iter().flat_map(|block| block.weeks);
            let slots = day.flat_map(|week| week.days).flat_map(|day| day.slots);
            Request::SetsText { groups: slots.flat_map(|slot| slot.groups).take(3).collect() }
        }
        9 => Request::ReadSets {
            text: random.pick(&["3x5", "wu 2x5 50%, 1x1 @8", "3x", ","]).into(),
        },
        10 | 11 => {
            let form = program_form(random, world);
            let days = form.blocks.into_iter().flat_map(|block| block.weeks);
            match days.flat_map(|week| week.days).next() {
                Some(day) if which == 10 => Request::DayText { day },
                Some(day) => Request::ReadDay { text: random.pick(&texts).into(), day },
                None => Request::Programs,
            }
        }
        12 if random.one_in(2) => Request::ProgramPage { id: id(random) },
        12 => Request::ShareProgram { id: id(random) },
        13 => Request::ShareForm { form: program_form(random, world) },
        14 => Request::ReadCode { code: random.pick(&codes) },
        15 => Request::ImportCode { code: random.pick(&codes), new_id: new_id(random) },
        16 => {
            let Request::StartRun { program, maxes, .. } = start_run(random, world) else {
                return Request::Home;
            };
            Request::StartReview { program, maxes, weights: weights(random) }
        }
        17 => Request::FiveRepMax { one_rep_max: weight(random) },
        18 => {
            let known = world.runs.iter().cloned();
            let runs: Vec<String> = known.chain(["nope".into()]).collect();
            Request::ResumeRun { run: random.pick(&runs) }
        }
        19 => Request::SkipDay { id: world.fresh("s"), day: random.pick(&[0, 1, 2, 3, 9]) },
        20 => {
            let TrackWeight { track, weight } = first_weight(random);
            Request::SetWorking { id: world.fresh("m"), track, weight }
        }
        21 | 22 => {
            let workout = world.workout(random);
            let id = command_id(random, world, &workout);
            Request::ReleaseWorkout { workout, id }
        }
        23 if random.one_in(2) => {
            let workout = world.workout(random);
            let sets = world.workouts.get(&workout).map(|known| known.sets.clone());
            let set = one_of(random, &sets.unwrap_or_default());
            Request::CheckWeight { workout, set, typed: weight(random) }
        }
        23 if random.one_in(2) => {
            let workout = world.workout(random);
            let text = random.pick(&["", " Rack 14 ", "seat 4"]).into();
            Request::SaveSetup { workout, entry: random.pick(&["e1", "e2", "e9"]).into(), text }
        }
        23 => Request::PreviewRelease { workout: world.workout(random) },
        25 => Request::SetWarmUps {
            exercise: random.pick(&["squat", "leg_press", "nope"]).into(),
            on: random.one_in(2),
        },
        24 => Request::StartReleased { id: world.fresh("w"), at: released(random, world) },
        26 => Request::SkipReleased { id: world.fresh("s"), at: released(random, world) },
        27 => Request::PreviewHistory {
            tables: vec![table(random)],
            offset_minutes: random.pick(&[0, 540, i32::MAX]),
        },
        28 if random.one_in(2) => Request::ReadPlanTable { table: plan_table(random) },
        29 if random.one_in(2) => {
            let place = |random: &mut Random| random.pick(&[0, 0, 0, 0, 1, 9]);
            let (block, week, day) = (place(random), place(random), place(random));
            let date = Date { year: 2026, month: 2, day: random.pick(&[1, 7, 28, 30]) };
            let at = DayPlace { round: 0, block, week, day };
            Request::DayEvent {
                id: if random.one_in(4) { id(random) } else { GZCLP.into() },
                at,
                date,
            }
        }
        28 | 29 => Request::ImportHistory { tables: vec![table(random)], offset_minutes: 540 },
        30 => Request::YearPlan { offset_minutes: random.pick(&[0, -300, i32::MIN]) },
        31 => Request::PreviewYear { change: year_change(random), offset_minutes: 0 },
        32 => Request::ChangeYear { change: year_change(random), offset_minutes: 0 },
        33 | 34 => review(random),
        35 | 36 => Request::ReviewQueue { show: random.pick(&FILTERS) },
        _ => {
            let keys = random.pick(&[None, Some(vec!["nope".to_string()])]);
            Request::MarkReviewed { keys, show: random.pick(&FILTERS) }
        }
    }
}

/// A table of one to three sets, some of which cannot be read.
fn table(random: &mut Random) -> HistoryTable {
    let mut text = "date,workout,exercise,weight,reps\n".to_string();
    for _ in 0..1 + random.below(3) {
        let day = random.pick(&["2026-01-05", "2026-01-05", "2026-02-11", "5/6/2026"]);
        let exercise = random.pick(&["Squat", "深蹲", "Sled push", ""]);
        let weight = random.pick(&["100", "142.5 lb", "", "heavy"]);
        text += &format!("{day},Legs,{exercise},{weight},{}\n", random.below(9));
    }
    HistoryTable {
        name: "old.csv".into(),
        content: TableContent::Text { text },
        order: random.pick(&[DateOrder::Clear, DateOrder::DayFirst]),
        unit: random.pick(&[None, Some(WeightUnit::Kg)]),
        columns: vec![],
    }
}

/// A plan of one row, which cannot always be read.
fn plan_table(random: &mut Random) -> HistoryTable {
    let exercise = random.pick(&["Squat", "Sled push", ""]);
    let reps = random.pick(&["5", "8-12", "5+", "many"]);
    let text = format!("exercise,sets,reps,weight\n{exercise},3,{reps},100\n");
    HistoryTable { content: TableContent::Text { text }, ..table(random) }
}

const FILTERS: [QueueFilter; 3] = [QueueFilter::All, QueueFilter::Deviations, QueueFilter::Notes];

/// Of the first months, when most workouts are done, or of days that are no period.
fn review(random: &mut Random) -> Request {
    let first = Date { year: 2025, month: 12, day: random.pick(&[1, 20, 32]) };
    let last = Date { year: 2026, month: random.pick(&[1, 5, 12]), day: 9 };
    let setup = random.pick(&[None, Some(String::new())]);
    let only = ReviewedOnly { exercise: random.pick(&["squat", "nope"]).into(), setup };
    let offset_minutes = random.pick(&[0, 540, 9_999]);
    if random.one_in(2) {
        let only = random.one_in(2).then_some(only);
        return Request::ReviewPeriod { first, last, only, offset_minutes };
    }
    let at_least = random.pick(&[80.0, 80.0, 101.0, f64::NAN]);
    Request::RelativeIntensity { first, last, only, max: weight(random), at_least, offset_minutes }
}

/// The clock of this test goes through some years from the end of 2025.
fn year_change(random: &mut Random) -> YearChange {
    let days = [
        Date { year: 2026, month: 3, day: 1 },
        Date { year: 2027, month: 2, day: 29 },
        Date { year: 2030, month: 6, day: 15 },
        Date { year: 2031, month: 1, day: 1 },
    ];
    let day = random.pick(&days);
    let phase = random.pick(&["p1", "p2", "nope"]).to_string();
    let content = random.pick(&[
        PhaseContent::Days { days: 7 },
        PhaseContent::Program { program: GZCLP.into(), weeks: 1, every_days: 2 },
        PhaseContent::Program { program: "nope".into(), weeks: 0, every_days: 0 },
    ]);
    match random.below(8) {
        0..=2 => YearChange::AddPhase { id: phase, name: "Base".into(), first: day, content },
        3 => YearChange::AddRecovery { id: phase, name: text(random), first: day, days: 7 },
        4 => YearChange::MoveStart { phase, to: day },
        5 => YearChange::MoveEnd { phase, to: day },
        6 => YearChange::Rename { phase, name: text(random) },
        _ => YearChange::Remove { phase },
    }
}

fn released(random: &mut Random, world: &World) -> DayPlace {
    let nowhere = DayPlace { round: 0, block: u32::MAX, week: 0, day: 1 };
    let known = world.released.iter().copied();
    random.pick(&known.chain([nowhere]).collect::<Vec<_>>())
}

fn first_weight(random: &mut Random) -> TrackWeight {
    let track = random.pick(&["day1-squat", "day1-squat", "day2-bench", "nope"]).to_string();
    TrackWeight { track, weight: weight(random) }
}

fn weights(random: &mut Random) -> Vec<TrackWeight> {
    if random.one_in(3) { vec![first_weight(random)] } else { vec![] }
}

/// The last form the core sent, as it is or with something changed for the better or worse.
fn program_form(random: &mut Random, world: &World) -> ProgramForm {
    let mut form = world.form.clone().unwrap_or_else(|| ProgramForm {
        id: String::new(),
        version: 0,
        language: "en".into(),
        name: EditText { text: "Mine".into(), saved: BTreeMap::new() },
        description: EditText { text: String::new(), saved: BTreeMap::new() },
        repeats: true,
        lifts: vec![],
        tracks: vec![],
        blocks: vec![],
    });
    let number = random.pick(&[0.0, 50.0, 85.0, 100.0, 8.5, -1.0, f64::NAN, 1e12]);
    let lift = random.pick(&["squat", "bench", "nope", ""]).to_string();
    let name = text(random);
    let load = match random.below(4) {
        0 => LoadForm::OfMax { percent: number },
        1 => LoadForm::BackOff { percent: number },
        2 => LoadForm::Fixed { weight: weight(random) },
        _ => LoadForm::OfWorking { percent: number },
    };
    match random.below(10) {
        0 => form.name.text = name,
        1 => form.version = random.pick(&[0, 1, 2, u32::MAX]),
        2 => form.lifts.truncate(1),
        3 => {
            if let Some(track) = form.tracks.first_mut() {
                track.start = StartForm::OfMax { lift, percent: number };
            }
        }
        4 | 5 => {
            let weeks = form.blocks.iter_mut().flat_map(|block| &mut block.weeks);
            let mut slots = weeks.flat_map(|week| &mut week.days).flat_map(|day| &mut day.slots);
            if let Some(group) = slots.find_map(|slot| slot.groups.first_mut()) {
                group.load = load;
                group.rpe = Some(number);
            }
        }
        6 => {
            let days = form.blocks.iter_mut().flat_map(|block| &mut block.weeks);
            if let Some(day) = days.flat_map(|week| &mut week.days).next() {
                day.slots.reverse();
                day.minutes = Some(random.pick(&[0, 45, 5000]));
            }
        }
        _ => {}
    }
    form
}

/// An exercise that can be saved.
fn good_form() -> ExerciseForm {
    ExerciseForm {
        name_en: "Pit Squat".into(),
        name_zh: String::new(),
        movement: Movement::Squat,
        equipment: EquipmentKind::Machine,
        load: LoadMeaning::TotalExternal,
        step: kg(2.5),
        primary: vec![Muscle::Quadriceps],
        secondary: vec![Muscle::Glutes],
        laterality: Laterality::Bilateral,
        grip: Grip::Standard,
        position: Position::Standing,
        measurement: Measurement::Repetitions,
        techniques: vec![],
        variation: None,
        tags: vec![],
    }
}

fn form(random: &mut Random) -> ExerciseForm {
    let any = weight(random);
    let good = good_form();
    // Without one that can be saved there is never one to delete.
    if random.one_in(2) {
        return good;
    }
    ExerciseForm {
        name_en: random.pick(&["Pit Squat", "Hip Pit Squat", ""]).into(),
        name_zh: random.pick(&["", "腰带深蹲"]).into(),
        movement: Movement::Squat,
        equipment: random.pick(&[EquipmentKind::Machine, EquipmentKind::Barbell]),
        load: LoadMeaning::TotalExternal,
        step: random.pick(&[Weight { value: 2.5, unit: WeightUnit::Kg }, any]),
        primary: if random.one_in(5) { vec![] } else { vec![Muscle::Quadriceps] },
        secondary: random.pick(&[vec![Muscle::Glutes], vec![], vec![Muscle::Quadriceps]]),
        ..good
    }
}

fn start_run(random: &mut Random, world: &mut World) -> Request {
    let program = random.pick(&ALL).to_string();
    let lifts = ["squat", "bench", "deadlift", "overhead_press", "nope"];
    let maxes = (0..random.below(5))
        .map(|_| LiftMax { lift: random.pick(&lifts).into(), max: weight(random) })
        .collect();
    Request::StartRun { id: world.fresh("r"), program, maxes, weights: weights(random) }
}

/// One set of squats, and the end of the workout.
fn squat_done() -> Vec<Change> {
    let (entry, set) = ("squats".to_string(), "squats1".to_string());
    let squat = ExerciseName { id: "squat".into(), name: "Squat".into() };
    vec![
        Change::AddEntry { entry: entry.clone(), after: None, exercise: squat },
        Change::AddSet {
            entry,
            set: set.clone(),
            after: None,
            role: Role::Work,
            weight: Some(kg(100.0)),
            reps: Some(5),
        },
        Change::Record { set, done: DoneSet { weight: Some(kg(100.0)), reps: 5, rpe: None } },
        Change::Finish,
    ]
}

/// How every random run begins: a week and a day of GZCLP, then days of that week given
/// back, one lifted again, one skipped and one left. Random requests hardly ever get there.
fn days_given_back() -> Vec<Request> {
    let start = |lift: &str| LiftMax { lift: lift.into(), max: kg(100.0) };
    let mut requests = vec![Request::StartRun {
        id: "first".into(),
        program: GZCLP.into(),
        maxes: ["squat", "bench", "deadlift", "overhead_press"].map(start).into(),
        weights: vec![],
    }];
    for (at, day) in [0, 1, 2, 3, 0].into_iter().enumerate() {
        let workout = format!("first{at}");
        requests.push(Request::StartWorkout { id: workout.clone(), day: Some(day) });
        // The last one is kept. It has a squat, so there is progress to ask for.
        let changes = if at == 4 { squat_done() } else { vec![Change::Finish] };
        requests.push(Request::Command { workout, id: "done".into(), changes });
    }
    for at in 0..3 {
        // Every id is new, as the app makes them: a run keeps one change of each.
        let (workout, id) = (format!("first{at}"), format!("back{at}"));
        requests.push(Request::ReleaseWorkout { workout, id });
    }
    let place = |day| DayPlace { round: 0, block: 0, week: 0, day };
    requests.push(Request::StartReleased { id: "again".into(), at: place(0) });
    requests.push(Request::SkipReleased { id: "never".into(), at: place(1) });
    // An own exercise there is for sure, and it goes away again.
    let own = "user-exercise:1".to_string();
    requests.push(Request::SaveExercise { id: own.clone(), form: good_form(), copied_from: None });
    requests.push(Request::DeleteExercise { id: own });
    requests.push(Request::Home);
    requests
}

fn name(request: &Request) -> &'static str {
    match request {
        Request::About => "About",
        Request::Settings => "Settings",
        Request::SetUnit { .. } => "SetUnit",
        Request::LoadBar { .. } => "LoadBar",
        Request::SetLanguage { .. } => "SetLanguage",
        Request::Home => "Home",
        Request::Programs => "Programs",
        Request::Setup { .. } => "Setup",
        Request::StartRun { .. } => "StartRun",
        Request::EndRun { .. } => "EndRun",
        Request::Day { .. } => "Day",
        Request::StartWorkout { .. } => "StartWorkout",
        Request::Workout { .. } => "Workout",
        Request::Command { .. } => "Command",
        Request::Preview { .. } => "Preview",
        Request::CommandKeeping { .. } => "CommandKeeping",
        Request::History { .. } => "History",
        Request::Discarded => "Discarded",
        Request::Decide { .. } => "Decide",
        Request::SetMax { .. } => "SetMax",
        Request::Load { .. } => "Load",
        Request::Exercises { .. } => "Exercises",
        Request::Backups => "Backups",
        Request::MakeBackup => "MakeBackup",
        Request::RestoreBackup { .. } => "RestoreBackup",
        Request::Program { .. } => "Program",
        Request::Months { .. } => "Months",
        Request::Demo { .. } => "Demo",
        Request::StartPreview { .. } => "StartPreview",
        Request::SetFormula { .. } => "SetFormula",
        Request::SetDisplayName { .. } => "SetDisplayName",
        Request::Exercise { .. } => "Exercise",
        Request::SaveExercise { .. } => "SaveExercise",
        Request::DeleteExercise { .. } => "DeleteExercise",
        Request::Milestones => "Milestones",
        Request::SetMilestones { .. } => "SetMilestones",
        Request::SetRest { .. } => "SetRest",
        Request::Choices { .. } => "Choices",
        Request::SetLogging { .. } => "SetLogging",
        Request::SetRestSignal { .. } => "SetRestSignal",
        Request::SetPalette { .. } => "SetPalette",
        Request::SetGlass { .. } => "SetGlass",
        Request::CheckPalette { .. } => "CheckPalette",
        Request::SavePalette { .. } => "SavePalette",
        Request::DeletePalette { .. } => "DeletePalette",
        Request::Gyms => "Gyms",
        Request::SaveGym { .. } => "SaveGym",
        Request::UseGym { .. } => "UseGym",
        Request::DeleteGym { .. } => "DeleteGym",
        Request::GymSample { .. } => "GymSample",
        Request::Convert { .. } => "Convert",
        Request::ExerciseUse { .. } => "ExerciseUse",
        Request::Data => "Data",
        Request::BackupContents { .. } => "BackupContents",
        Request::Export { .. } => "Export",
        Request::DeleteEverything => "DeleteEverything",
        Request::FileContents { .. } => "FileContents",
        Request::TakeFile { .. } => "TakeFile",
        Request::ProgramForm { .. } => "ProgramForm",
        Request::CheckProgram { .. } => "CheckProgram",
        Request::SaveProgram { .. } => "SaveProgram",
        Request::CopyProgram { .. } => "CopyProgram",
        Request::RenameProgram { .. } => "RenameProgram",
        Request::DeleteProgram { .. } => "DeleteProgram",
        Request::SetsText { .. } => "SetsText",
        Request::ReadSets { .. } => "ReadSets",
        Request::DayText { .. } => "DayText",
        Request::ReadDay { .. } => "ReadDay",
        Request::ShareProgram { .. } => "ShareProgram",
        Request::ShareForm { .. } => "ShareForm",
        Request::ReadCode { .. } => "ReadCode",
        Request::ImportCode { .. } => "ImportCode",
        Request::StartReview { .. } => "StartReview",
        Request::FiveRepMax { .. } => "FiveRepMax",
        Request::ResumeRun { .. } => "ResumeRun",
        Request::SkipDay { .. } => "SkipDay",
        Request::SetWorking { .. } => "SetWorking",
        Request::ReleaseWorkout { .. } => "ReleaseWorkout",
        Request::PreviewRelease { .. } => "PreviewRelease",
        Request::StartReleased { .. } => "StartReleased",
        Request::SkipReleased { .. } => "SkipReleased",
        Request::SetWarmUps { .. } => "SetWarmUps",
        Request::Progress { .. } => "Progress",
        Request::ExerciseProgress { .. } => "ExerciseProgress",
        Request::MilestoneFeed { .. } => "MilestoneFeed",
        Request::MilestonesSeen { .. } => "MilestonesSeen",
        Request::Volume { .. } => "Volume",
        Request::MuscleLoad { .. } => "MuscleLoad",
        Request::WorkSets { .. } => "WorkSets",
        Request::TrainingDays { .. } => "TrainingDays",
        Request::WorkoutsBetween { .. } => "WorkoutsBetween",
        Request::PreviewHistory { .. } => "PreviewHistory",
        Request::ReadPlanTable { .. } => "ReadPlanTable",
        Request::ProgramPage { .. } => "ProgramPage",
        Request::DayEvent { .. } => "DayEvent",
        Request::ImportHistory { .. } => "ImportHistory",
        Request::YearPlan { .. } => "YearPlan",
        Request::PreviewYear { .. } => "PreviewYear",
        Request::ChangeYear { .. } => "ChangeYear",
        Request::ReviewPeriod { .. } => "ReviewPeriod",
        Request::RelativeIntensity { .. } => "RelativeIntensity",
        Request::ReviewQueue { .. } => "ReviewQueue",
        Request::MarkReviewed { .. } => "MarkReviewed",
        Request::FormView { .. } => "FormView",
        Request::KeepDraft { .. } => "KeepDraft",
        Request::Draft { .. } => "Draft",
        Request::Drafts => "Drafts",
        Request::DropDraft { .. } => "DropDraft",
        Request::Pattern { .. } => "Pattern",
        Request::ApplyPattern { .. } => "ApplyPattern",
        Request::QrCode { .. } => "QrCode",
        Request::FreeSuggestions { .. } => "FreeSuggestions",
        Request::StartFree { .. } => "StartFree",
        Request::Body { .. } => "Body",
        Request::SetBodyUnit { .. } => "SetBodyUnit",
        Request::SaveMeasurement { .. } => "SaveMeasurement",
        Request::DeleteMeasurement { .. } => "DeleteMeasurement",
        Request::Photos => "Photos",
        Request::SavePhoto { .. } => "SavePhoto",
        Request::DeletePhoto { .. } => "DeletePhoto",
        Request::Cardio { .. } => "Cardio",
        Request::CardioWeeks { .. } => "CardioWeeks",
        Request::CardioActivities => "CardioActivities",
        Request::SaveCardioActivity { .. } => "SaveCardioActivity",
        Request::DeleteCardioActivity { .. } => "DeleteCardioActivity",
        Request::CardioRecords { .. } => "CardioRecords",
        Request::CardioRecord { .. } => "CardioRecord",
        Request::SaveCardioRecord { .. } => "SaveCardioRecord",
        Request::DeleteCardioRecord { .. } => "DeleteCardioRecord",
        Request::StartRecording { .. } => "StartRecording",
        Request::Record { .. } => "Record",
        Request::Recording { .. } => "Recording",
        Request::DiscardRecording { .. } => "DiscardRecording",
        Request::SaveRecording { .. } => "SaveRecording",
        Request::Route { .. } => "Route",
        Request::RouteMap { .. } => "RouteMap",
        Request::ExportRoute { .. } => "ExportRoute",
        Request::DeleteRoute { .. } => "DeleteRoute",
        Request::Routes => "Routes",
        Request::ImportFile { .. } => "ImportFile",
        Request::ImportColumns { .. } => "ImportColumns",
        Request::ImportRecords { .. } => "ImportRecords",
        Request::Account => "Account",
        Request::OpenAccount { .. } => "OpenAccount",
        Request::SwitchAccount { .. } => "SwitchAccount",
        Request::LeaveAccount => "LeaveAccount",
        Request::SyncCall => "SyncCall",
        Request::SyncAnswer { .. } => "SyncAnswer",
        Request::Conflicts => "Conflicts",
        Request::Settle { .. } => "Settle",
        Request::CheckWeight { .. } => "CheckWeight",
        Request::SaveSetup { .. } => "SaveSetup",
        Request::CheckIn { .. } => "CheckIn",
        Request::SaveCheckIn { .. } => "SaveCheckIn",
        Request::PrivateEntry { .. } => "PrivateEntry",
        Request::SavePrivateEntry { .. } => "SavePrivateEntry",
        Request::ClearCheckIn { .. } => "ClearCheckIn",
        Request::SetClips { .. } => "SetClips",
        Request::SaveSetClip { .. } => "SaveSetClip",
        Request::DeleteSetClip { .. } => "DeleteSetClip",
        Request::LooseClips => "LooseClips",
        Request::ClipAngle { .. } => "ClipAngle",
        Request::ClipHeads { .. } => "ClipHeads",
        Request::FindClips { .. } => "FindClips",
        Request::RoutesHere => "RoutesHere",
        Request::RouteToSend { .. } => "RouteToSend",
        Request::TakeRoute { .. } => "TakeRoute",
        other => unreachable!("this test does not send {other:?}"),
    }
}

/// Everything there is, as another device would see it.
fn whole(core: &mut Core) -> Vec<Response> {
    let mut requests = vec![
        Request::SetLanguage { language: "en".into() },
        Request::Home,
        Request::History { before: None, limit: 200 },
        Request::Discarded,
        Request::Programs,
        Request::Gyms,
        Request::Milestones,
        Request::Data,
        Request::Months { offset_minutes: 0 },
        Request::ExerciseUse { id: "squat".into() },
        Request::Exercises { query: String::new(), equipment: None, muscle: None },
    ];
    if let Response::Home(home) = ask(core, &Request::Home) {
        for card in home.open.iter().chain(&home.recent) {
            requests.push(Request::Workout { id: card.id.clone() });
        }
    }
    requests.iter().map(|request| ask(core, request)).collect()
}

/// After everything the test did, a new phone gets all of it.
fn a_new_device_has_everything(core: &mut Core) {
    let settings =
        match ask(core, &Request::Export { format: ExportFormat::Json, offset_minutes: 0 }) {
            Response::Export(file) => {
                serde_json::from_str::<serde_json::Value>(&file.text).unwrap()
            }
            other => panic!("{other:?}"),
        };
    for row in settings["data"]["settings"].as_array().unwrap() {
        let key = row["key"].as_str().unwrap();
        assert!(fittin_sync::setting_syncs(key).is_some(), "does {key} go to other devices?");
    }
    let open = |core: &mut Core, device: &str| {
        let account = AccountOwner { id: "u1".into(), email: "lifter@example.com".into() };
        let request =
            Request::OpenAccount { account, device: device.into(), device_name: device.into() };
        assert!(matches!(ask(core, &request), Response::Account(_)));
    };
    let mut server = Server::default();
    ask(core, &Request::LeaveAccount);
    open(core, "old");
    server.sync(core);
    let mut new = Core::in_memory(clock).unwrap();
    open(&mut new, "new");
    server.sync(&mut new);
    // How a device logs, signals and looks is its own; the rest is the same.
    for device in [&mut *core, &mut new] {
        ask(device, &Request::SetLogging { mode: LoggingMode::Cards });
        ask(device, &Request::SetRestSignal { sound: true, vibration: true });
        ask(device, &Request::SetGlass { opacity: 0.5 });
    }
    for (here, there) in whole(core).into_iter().zip(whole(&mut new)) {
        assert_eq!(here, there);
    }
}

fn change_name(change: &Change) -> &'static str {
    match change {
        Change::Record { .. } => "Record",
        Change::Clear { .. } => "Clear",
        Change::Aim { .. } => "Aim",
        Change::AddSet { .. } => "AddSet",
        Change::RemoveSet { .. } => "RemoveSet",
        Change::AddEntry { .. } => "AddEntry",
        Change::RemoveEntry { .. } => "RemoveEntry",
        Change::Move { .. } => "Move",
        Change::Swap { .. } => "Swap",
        Change::Superset { .. } => "Superset",
        Change::Skip { .. } => "Skip",
        Change::NoteWorkout { .. } => "NoteWorkout",
        Change::NoteEntry { .. } => "NoteEntry",
        Change::NoteSet { .. } => "NoteSet",
        Change::StartedAt { .. } => "StartedAt",
        Change::Finish => "Finish",
        Change::Reopen => "Reopen",
        Change::Discard => "Discard",
        Change::Restore => "Restore",
        Change::Undo { .. } => "Undo",
        Change::SkipSet { .. } => "SkipSet",
        Change::Drops { .. } => "Drops",
        Change::Observe { .. } => "Observe",
        Change::Rest { .. } => "Rest",
        Change::Role { .. } => "Role",
    }
}

/// Asks through the bytes the app sends, and checks the answer on the way back.
fn ask(core: &mut Core, request: &Request) -> Response {
    let bytes = core.handle(&encode(request));
    let response: Response = decode(&bytes).unwrap();
    assert_eq!(encode(&response), bytes, "{response:?} does not survive the wire");
    match &response {
        Response::Failed(failure @ (Failure::Bug { .. } | Failure::Storage { .. })) => {
            panic!("{request:?}: {failure:?}")
        }
        // A refusal may name the number it refuses.
        Response::Failed(Failure::BadRequest { .. }) => {}
        // The letters of a code are any letters, also "NaN".
        Response::ProgramCode(_) => {}
        _ => {
            let shown = format!("{response:?}");
            assert!(!shown.contains("NaN") && !shown.contains(": inf"), "{request:?}: {shown}");
        }
    }
    response
}

/// Requests this core cannot answer: it is in memory, and has no demo.
// Nothing is an answer of a server by chance.
const NEVER: [&str; 5] = ["MakeBackup", "RestoreBackup", "BackupContents", "Demo", "SyncAnswer"];

type Counts = BTreeMap<&'static str, (u32, u32)>;

/// Nothing can be deleted or shared before it was saved: one is asked for as long as the
/// other was not answered.
const NEEDED: [(&str, &str); 19] = [
    ("ImportFile", "ExportRoute"),
    ("ImportFile", "RouteToSend"),
    ("ImportRecords", "ExportRoute"),
    ("ImportRecords", "RouteToSend"),
    ("ImportFile", "Route"),
    ("ImportRecords", "Route"),
    ("ImportFile", "RouteMap"),
    ("ImportRecords", "RouteMap"),
    ("SaveMeasurement", "DeleteMeasurement"),
    ("SavePhoto", "DeletePhoto"),
    ("StartRecording", "Recording"),
    ("StartRecording", "DiscardRecording"),
    ("StartRecording", "SaveRecording"),
    ("SaveSetClip", "DeleteSetClip"),
    ("SaveCardioActivity", "DeleteCardioActivity"),
    ("SaveCardioRecord", "DeleteCardioRecord"),
    ("SavePalette", "DeletePalette"),
    ("SaveGym", "DeleteGym"),
    ("SaveExercise", "DeleteExercise"),
];

/// A random request, of a kind that was not answered yet or with a change that was not
/// done yet when one of 100 is. So every kind gets its turn, and the test can be short.
fn new_kind(random: &mut Random, world: &mut World, requests: &Counts, done: &Counts) -> Request {
    let never = |counts: &Counts, name| counts.get(name).is_none_or(|count| count.0 == 0);
    for _ in 0..100 {
        let request = request(random, world);
        let is_new = match &request {
            Request::Command { changes, .. } => {
                changes.iter().any(|change| never(done, change_name(change)))
            }
            other => {
                let name = name(other);
                let needed =
                    NEEDED.iter().any(|(save, delete)| *save == name && never(requests, delete));
                !requests.contains_key(name)
                    || !NEVER.contains(&name) && (never(requests, name) || needed)
            }
        };
        if is_new {
            return request;
        }
    }
    request(random, world)
}

/// Whether something was to be saved and the answer only says what is wrong with it.
fn not_saved(request: &Request, response: &Response) -> bool {
    let problems = matches!(
        response,
        Response::ExerciseProblems(_)
            | Response::ProgramProblems(_)
            | Response::GymProblems(_)
            | Response::MeasurementProblems(_)
            | Response::CardioActivityProblems(_)
            | Response::CardioProblems(_)
            | Response::AgentSetupProblems(_)
    );
    problems && (name(request).starts_with("Save") || name(request).starts_with("Set"))
}

/// What a refused request must leave as it was.
fn snapshot(core: &mut Core, workout: Option<&str>) -> Vec<Response> {
    let mut requests = vec![
        Request::Home,
        Request::Body { offset_minutes: 0, days: None },
        Request::Cardio { offset_minutes: 0 },
        Request::CardioWeeks { offset_minutes: 0 },
        Request::Photos,
        Request::Routes,
        Request::CheckIn { day: Some(Date { year: 2020, month: 1, day: 1 }), offset_minutes: 0 },
    ];
    requests.extend(workout.map(|id| Request::Workout { id: id.into() }));
    requests.iter().map(|request| ask(core, request)).collect()
}

/// How many kinds of requests and of changes a random run sends.
const REQUESTS: usize = 165;
const CHANGES: usize = 25;

/// Whether every request that this core can answer was answered, and every change was done.
fn all_seen(requests: &Counts, changes: &Counts) -> bool {
    requests.len() == REQUESTS
        && changes.len() == CHANGES
        && requests.iter().all(|(name, (answered, _))| *answered > 0 || NEVER.contains(name))
        && changes.values().all(|(done, _)| *done > 0)
}

#[test]
fn random_requests_never_break_the_core() {
    let mut core = core();
    let mut random = Random(0x2545_F491_4F6C_DD1D);
    let mut world = World::default();
    // Answered, refused.
    let mut requests: Counts = BTreeMap::new();
    // Done, ignored.
    let mut changes: Counts = BTreeMap::new();
    let mut finished = BTreeSet::new();
    let mut checked = 0;
    let mut first = days_given_back().into_iter();
    // The steps are fixed, but which of them hit is luck, and it changes with every new kind
    // of request. So the run goes on until everything has happened once.
    for step in 0..3_200 {
        if step >= 1_600 && finished.len() >= 20 && all_seen(&requests, &changes) {
            break;
        }
        wait(random.pick(&[0.0, 1.0, 60_000.0, HOUR, DAY]));
        let request = if let Some(request) = first.next() {
            request
        } else if step % 200 == 199 {
            // A new run now and then keeps the runs short and the test fast.
            start_run(&mut random, &mut world)
        } else if step % 2 == 0 {
            new_kind(&mut random, &mut world, &requests, &changes)
        } else {
            request(&mut random, &mut world)
        };
        let touched = match &request {
            Request::Command { workout, .. }
            | Request::CommandKeeping { workout, .. }
            | Request::ReleaseWorkout { workout, .. } => Some(workout.clone()),
            _ => None,
        };
        let changes_by = matches!(
            request,
            Request::Command { .. }
                | Request::CommandKeeping { .. }
                | Request::StartRun { .. }
                | Request::StartWorkout { .. }
                | Request::Decide { .. }
                | Request::SetMax { .. }
                | Request::SetUnit { .. }
                | Request::SetLanguage { .. }
                | Request::SetFormula { .. }
                | Request::SetDisplayName { .. }
                | Request::EndRun { .. }
                | Request::SaveExercise { .. }
                | Request::DeleteExercise { .. }
                | Request::SetMilestones { .. }
                | Request::SetRest { .. }
                | Request::SaveSetup { .. }
                | Request::SetPalette { .. }
                | Request::SetGlass { .. }
                | Request::SavePalette { .. }
                | Request::DeletePalette { .. }
                | Request::SaveGym { .. }
                | Request::UseGym { .. }
                | Request::DeleteGym { .. }
                | Request::SaveProgram { .. }
                | Request::CopyProgram { .. }
                | Request::RenameProgram { .. }
                | Request::DeleteProgram { .. }
                | Request::ImportCode { .. }
                | Request::ResumeRun { .. }
                | Request::SkipDay { .. }
                | Request::SetWorking { .. }
                | Request::ReleaseWorkout { .. }
                | Request::StartReleased { .. }
                | Request::SkipReleased { .. }
                | Request::SetWarmUps { .. }
                | Request::ImportHistory { .. }
                | Request::ChangeYear { .. }
                | Request::MarkReviewed { .. }
                | Request::MilestonesSeen { .. }
                | Request::KeepDraft { .. }
                | Request::StartFree { .. }
                | Request::SetBodyUnit { .. }
                | Request::SaveMeasurement { .. }
                | Request::DeleteMeasurement { .. }
                | Request::SavePhoto { .. }
                | Request::DeletePhoto { .. }
                | Request::SaveCardioActivity { .. }
                | Request::DeleteCardioActivity { .. }
                | Request::SaveCardioRecord { .. }
                | Request::DeleteCardioRecord { .. }
                | Request::StartRecording { .. }
                | Request::Record { .. }
                | Request::DiscardRecording { .. }
                | Request::SaveRecording { .. }
                | Request::DeleteRoute { .. }
                | Request::ImportRecords { .. }
                | Request::SaveCheckIn { .. }
                | Request::SavePrivateEntry { .. }
                | Request::ClearCheckIn { .. }
                | Request::SaveSetClip { .. }
                | Request::DeleteSetClip { .. }
        );
        let before =
            (changes_by && random.one_in(4)).then(|| snapshot(&mut core, touched.as_deref()));
        let response = ask(&mut core, &request);
        let count = requests.entry(name(&request)).or_default();
        match &response {
            Response::Failed(_) => count.1 += 1,
            // What was not saved is not there to be changed or deleted: it is tried again.
            _ if not_saved(&request, &response) => count.1 += 1,
            _ => count.0 += 1,
        }
        if let (Request::DeleteRoute { id }, Response::CardioRecord(_)) = (&request, &response) {
            world.imported.retain(|known| known != id);
        }
        if let (Some(before), Response::Failed(_)) = (before, &response) {
            assert_eq!(snapshot(&mut core, touched.as_deref()), before, "{request:?}");
            checked += 1;
        }
        match &response {
            Response::Workout(view) => {
                world.saw(view);
                if view.finished_at.is_some() {
                    finished.insert(view.id.clone());
                }
                if let Request::Command { changes: sent, .. } = &request {
                    let ignored: BTreeSet<_> =
                        view.ignored.iter().map(|i| i.change as usize).collect();
                    for (at, change) in sent.iter().enumerate() {
                        let count = changes.entry(change_name(change)).or_default();
                        if ignored.contains(&at) { count.1 += 1 } else { count.0 += 1 }
                    }
                }
            }
            Response::Home(home) => {
                if let Request::StartRun { id, .. } = &request {
                    world.runs.push(id.clone());
                }
                let run = home.run.as_ref();
                world.proposals = run
                    .map(|run| run.proposals.iter().map(|p| p.key.clone()).collect())
                    .unwrap_or_default();
                world.lifts = run
                    .map(|run| run.maxes.iter().map(|max| max.lift.clone()).collect())
                    .unwrap_or_default();
                world.released = run
                    .map(|run| run.released.iter().map(|day| day.at).collect())
                    .unwrap_or_default();
            }
            Response::Recording(_) => {
                if let Request::StartRecording { id, .. } = &request {
                    world.recording = Some(id.clone());
                }
            }
            // It has no route any more.
            Response::CardioRecord(_) => {
                if let Request::DeleteRoute { id } = &request {
                    world.imported.retain(|imported| imported != id);
                }
            }
            Response::ProgramForm(form) => world.form = Some(form.clone()),
            Response::ProgramCode(code) => world.code = code.text.clone(),
            Response::Import(view) => {
                world.found = view.activities.iter().map(|card| card.record.id.clone()).collect();
                world.routes = view.activities.iter().any(|card| card.route);
            }
            Response::Imported { records } if *records > 0 && world.routes => {
                world.imported.extend(world.found.clone());
            }
            _ => {}
        }
    }
    println!("requests (answered, refused): {requests:?}");
    println!("changes (done, ignored): {changes:?}");
    println!("finished workouts: {}, refusals checked: {checked}", finished.len());

    // Every request was answered at least once; a core in memory makes no backups, and
    // this build has no demo.
    for (name, (answered, refused)) in &requests {
        let wanted = if NEVER.contains(name) { *answered == 0 } else { *answered > 0 };
        assert!(wanted && answered + refused > 0, "{name}: {answered} answered, {refused} refused");
    }
    assert_eq!(requests.len(), REQUESTS, "{requests:?}");
    // Every change was done at least once, and most kinds were also ignored.
    assert_eq!(changes.len(), CHANGES, "{changes:?}");
    for (name, (done, _)) in &changes {
        assert!(*done > 0, "{name} was never done");
    }
    let ignored = changes.values().filter(|(_, ignored)| *ignored > 0).count();
    assert!(ignored >= 12, "{changes:?}");
    assert!(
        finished.len() >= 20 && checked >= 30,
        "{} finished, {checked} checked",
        finished.len()
    );
    a_new_device_has_everything(&mut core);
}
