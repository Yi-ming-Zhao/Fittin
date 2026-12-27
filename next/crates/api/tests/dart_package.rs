//! Keeps the Dart side of the wire equal to the Rust side.
//!
//! `next/app/packages/fittin_api` holds Dart classes generated from `fittin_api::wire`, and
//! `test/vectors.txt` holds values encoded by Rust that the Dart tests must read and write
//! back byte for byte. This test fails when either is out of date. To update them:
//!
//! ```sh
//! FITTIN_WRITE_DART=1 cargo test -p fittin-api --test dart_package
//! ```

use std::collections::{BTreeMap, BTreeSet};
use std::path::{Path, PathBuf};

use fittin_api::wire::{self, decode, encode};
use fittin_api::{
    About, BarLoad, Failure, PlanName, PlateCount, Request, Response, Settings, Weight, WeightUnit,
};
use serde_generate::{CodeGeneratorConfig, Encoding, SourceInstaller, dart};
use serde_reflection::{
    ContainerFormat, Format, Named, Registry, Tracer, TracerConfig, VariantFormat,
};

#[path = "dart_package/agent.rs"]
mod agent;
#[path = "dart_package/body_cardio.rs"]
mod body_cardio;
#[path = "dart_package/editor.rs"]
mod editor;
#[path = "dart_package/me.rs"]
mod me;
#[path = "dart_package/owned.rs"]
mod owned;
#[path = "dart_package/progress.rs"]
mod progress;
#[path = "dart_package/review.rs"]
mod review;
#[path = "dart_package/start.rs"]
mod start;
#[path = "dart_package/sync.rs"]
mod sync;
#[path = "dart_package/tables.rs"]
mod tables;
#[path = "dart_package/year.rs"]
mod year;

fn registry() -> Registry {
    let mut tracer = Tracer::new(TracerConfig::default());
    // Enums first: the tracer must see every variant before a type that contains them.
    tracer.trace_simple_type::<WeightUnit>().unwrap();
    tracer.trace_simple_type::<wire::Formula>().unwrap();
    tracer.trace_simple_type::<Failure>().unwrap();
    tracer.trace_simple_type::<wire::WeekKind>().unwrap();
    tracer.trace_simple_type::<wire::MaxKind>().unwrap();
    tracer.trace_simple_type::<wire::Role>().unwrap();
    tracer.trace_simple_type::<wire::Reps>().unwrap();
    tracer.trace_simple_type::<wire::Missing>().unwrap();
    tracer.trace_simple_type::<wire::Why>().unwrap();
    tracer.trace_simple_type::<wire::Target>().unwrap();
    tracer.trace_simple_type::<wire::Pick>().unwrap();
    tracer.trace_simple_type::<wire::Status>().unwrap();
    tracer.trace_simple_type::<wire::IgnoredWhy>().unwrap();
    tracer.trace_simple_type::<wire::Outcome>().unwrap();
    tracer.trace_simple_type::<wire::DropLoadForm>().unwrap();
    tracer.trace_simple_type::<wire::Effect>().unwrap();
    tracer.trace_simple_type::<wire::Change>().unwrap();
    tracer.trace_simple_type::<wire::BackupWhy>().unwrap();
    tracer.trace_simple_type::<wire::Difference>().unwrap();
    tracer.trace_simple_type::<wire::PlanLoad>().unwrap();
    tracer.trace_simple_type::<wire::TrackStart>().unwrap();
    tracer.trace_simple_type::<wire::Condition>().unwrap();
    tracer.trace_simple_type::<wire::Action>().unwrap();
    tracer.trace_simple_type::<wire::EquipmentKind>().unwrap();
    tracer.trace_simple_type::<wire::ExerciseProblem>().unwrap();
    tracer.trace_simple_type::<wire::Movement>().unwrap();
    tracer.trace_simple_type::<wire::Muscle>().unwrap();
    tracer.trace_simple_type::<wire::LoadMeaning>().unwrap();
    tracer.trace_simple_type::<wire::Variation>().unwrap();
    tracer.trace_simple_type::<wire::Laterality>().unwrap();
    tracer.trace_simple_type::<wire::Grip>().unwrap();
    tracer.trace_simple_type::<wire::Position>().unwrap();
    tracer.trace_simple_type::<wire::Measurement>().unwrap();
    tracer.trace_simple_type::<wire::Technique>().unwrap();
    owned::trace(&mut tracer);
    start::trace(&mut tracer);
    tables::trace(&mut tracer);
    year::trace(&mut tracer);
    review::trace(&mut tracer);
    tracer.trace_simple_type::<wire::ChoiceGroup>().unwrap();
    me::trace(&mut tracer);
    progress::trace(&mut tracer);
    body_cardio::trace(&mut tracer);
    editor::trace(&mut tracer);
    agent::trace(&mut tracer);
    sync::trace(&mut tracer);
    tracer.trace_simple_type::<Request>().unwrap();
    tracer.trace_simple_type::<Response>().unwrap();
    tracer.registry().unwrap()
}

/// What may cross the bridge. A browser has no 64-bit integers, and the generated Dart code
/// for them throws there.
fn problems_in(format: &Format, at: &str, problems: &mut Vec<String>) {
    match format {
        Format::Bool | Format::I32 | Format::U32 | Format::F64 | Format::Str | Format::Unit => {}
        Format::TypeName(_) => {}
        Format::Option(inner) | Format::Seq(inner) => problems_in(inner, at, problems),
        Format::Map { key, value } => {
            problems_in(key, at, problems);
            problems_in(value, at, problems);
        }
        other => problems.push(format!("{at}: {other:?}")),
    }
}

/// Words Dart keeps for itself: a field with such a name is no Dart.
const RESERVED: [&str; 24] = [
    "assert", "case", "catch", "class", "const", "default", "do", "extends", "final", "finally",
    "is", "new", "null", "rethrow", "switch", "this", "throw", "try", "var", "void", "with",
    "super", "enum", "in",
];

fn problems_in_fields(fields: &[Named<Format>], at: &str, problems: &mut Vec<String>) {
    for field in fields {
        problems_in(&field.value, &format!("{at}.{}", field.name), problems);
        if RESERVED.contains(&field.name.as_str()) {
            problems.push(format!("{at}.{}: a word of Dart", field.name));
        }
    }
}

fn problems(registry: &Registry) -> Vec<String> {
    let mut problems = Vec::new();
    for (name, container) in registry {
        match container {
            ContainerFormat::UnitStruct => {}
            ContainerFormat::NewTypeStruct(inner) => problems_in(inner, name, &mut problems),
            ContainerFormat::TupleStruct(_) => problems.push(format!("{name}: tuple struct")),
            ContainerFormat::Struct(fields) => problems_in_fields(fields, name, &mut problems),
            ContainerFormat::Enum(variants) => {
                for variant in variants.values() {
                    let at = format!("{name}::{}", variant.name);
                    match &variant.value {
                        VariantFormat::Unit => {}
                        VariantFormat::NewType(inner) => problems_in(inner, &at, &mut problems),
                        VariantFormat::Struct(fields) => {
                            problems_in_fields(fields, &at, &mut problems);
                        }
                        other => problems.push(format!("{at}: {other:?}")),
                    }
                }
            }
        }
    }
    problems
}

#[test]
fn only_types_a_browser_can_hold_cross_the_bridge() {
    assert_eq!(problems(&registry()), Vec::<String>::new());
}

#[test]
fn the_check_itself_refuses_wide_integers_tuples_and_bytes() {
    #[derive(serde::Serialize, serde::Deserialize)]
    struct Bad {
        fine: Option<Vec<u32>>,
        wide: i64,
        nested: Vec<Option<u64>>,
        pair: (u32, u32),
        mixed: (u32, bool),
        small: u8,
        raw: serde_bytes_like::Bytes,
        new: bool,
    }
    mod serde_bytes_like {
        #[derive(serde::Serialize, serde::Deserialize)]
        pub struct Bytes(pub f32);
    }
    #[derive(serde::Serialize, serde::Deserialize)]
    enum BadEnum {
        Fine,
        Pair(u32, u32),
        Wide { big: u64 },
    }
    let mut tracer = Tracer::new(TracerConfig::default());
    tracer.trace_simple_type::<Bad>().unwrap();
    tracer.trace_simple_type::<BadEnum>().unwrap();
    let found = problems(&tracer.registry().unwrap());
    let expected = [
        "Bad.wide: I64",
        "Bad.nested: U64",
        "Bad.pair: TupleArray { content: U32, size: 2 }",
        "Bad.mixed: Tuple([U32, Bool])",
        "Bad.small: U8",
        "Bad.new: a word of Dart",
        "BadEnum::Pair: Tuple([U32, U32])",
        "BadEnum::Wide.big: U64",
        "Bytes: F32",
    ];
    assert_eq!(found, expected);
}

fn kg(value: f64) -> Weight {
    Weight { value, unit: WeightUnit::Kg }
}

/// One line per value, every variant at least once.
fn lbs(value: f64) -> Weight {
    Weight { value, unit: WeightUnit::Lbs }
}

fn name(id: &str, name: &str) -> wire::ExerciseName {
    wire::ExerciseName { id: id.into(), name: name.into() }
}

/// One change of every kind, in the order of the enum.
fn every_change() -> Vec<wire::Change> {
    use wire::Change;
    let done = wire::DoneSet { weight: Some(kg(100.0)), reps: 5, rpe: Some(8.5) };
    vec![
        Change::Record { set: "e1s1".into(), done },
        Change::Clear { set: "e1s1".into() },
        Change::Aim { set: "e1s2".into(), weight: Some(lbs(225.0)), reps: None },
        Change::AddSet {
            entry: "e1".into(),
            set: "n1".into(),
            after: Some("e1s2".into()),
            role: wire::Role::Warmup,
            weight: None,
            reps: Some(3),
        },
        Change::RemoveSet { set: "n1".into() },
        Change::AddEntry {
            entry: "n2".into(),
            after: None,
            exercise: name("face_pull", "Face Pull"),
        },
        Change::RemoveEntry { entry: "n2".into() },
        Change::Move { entry: "e2".into(), after: Some("e3".into()) },
        Change::Swap {
            entry: "e2".into(),
            exercise: name("custom:dip", "双杠臂屈伸"),
            rest: "n3".into(),
        },
        Change::Superset { entries: vec!["e2".into(), "e3".into()], label: Some("A".into()) },
        Change::Skip { entry: "e3".into(), skipped: true },
        Change::SkipSet { set: "e1s3".into(), skipped: true },
        Change::Rest { entry: "e1".into(), seconds: Some(150) },
        Change::Rest { entry: "e2".into(), seconds: None },
        Change::Role { set: "n2".into(), role: wire::Role::Warmup },
        Change::NoteWorkout { text: "knees ok".into() },
        Change::NoteEntry { entry: "e1".into(), text: String::new() },
        Change::NoteSet { set: "e1s1".into(), text: "fast".into() },
        Change::Drops { set: "e1s1".into(), done: vec![drop(Some(kg(75.0))), drop(None)] },
        Change::Observe { set: "e1s1".into(), observed: observed(Some(wire::Outcome::Failed)) },
        Change::Observe { set: "e1s1".into(), observed: observed(Some(wire::Outcome::Missed)) },
        Change::Observe { set: "e1s1".into(), observed: observed(Some(wire::Outcome::Assisted)) },
        Change::Observe { set: "e1s1".into(), observed: observed(None) },
        Change::StartedAt { at: 1_766_000_000_000.0 },
        Change::Finish,
        Change::Reopen,
        Change::Discard,
        Change::Restore,
        Change::Undo { command: "c1".into() },
    ]
}

fn drop(weight: Option<Weight>) -> wire::DropSet {
    wire::DropSet { weight, reps: 8 }
}

fn observed(outcome: Option<wire::Outcome>) -> wire::Observed {
    wire::Observed {
        left: outcome.map(|_| 2),
        outcome,
        standard_met: outcome.map(|_| false),
        setup: if outcome.is_some() { "seat 4".into() } else { String::new() },
    }
}

fn plates() -> wire::Plates {
    wire::Plates {
        bar: kg(20.0),
        collar_each: kg(0.0),
        both_sides: true,
        per_side: vec![
            PlateCount { plate: kg(20.0), count: 2 },
            PlateCount { plate: kg(1.25), count: 1 },
        ],
        over_sleeve: false,
    }
}

fn proposal() -> wire::ProposalView {
    wire::ProposalView {
        key: r#"{"review":{"round":0,"block":0,"lift":"squat"}}"#.into(),
        lift: "squat".into(),
        kind: wire::MaxKind::TrainingMax,
        add: kg(5.0),
        from: Some(kg(150.0)),
        to: None,
    }
}

fn run_view(week_kind: wire::WeekKind) -> wire::RunView {
    use wire::MaxKind::{FiveRepMax, OneRepMax, TrainingMax};
    let max = |lift: &str, kind, max| wire::MaxView {
        lift: lift.into(),
        name: lift.to_uppercase(),
        needed: kind != TrainingMax,
        kind,
        max,
    };
    wire::RunView {
        id: "r1".into(),
        program_id: "gzclp".into(),
        program: "GZCLP".into(),
        round: 1,
        block: 0,
        week: 3,
        block_name: "Block 1".into(),
        week_name: "第四周".into(),
        week_kind,
        blocks: 2,
        weeks: 12,
        finished: false,
        days: vec![wire::DayCard {
            day: 0,
            name: "Squat Focus".into(),
            done: true,
            exercises: vec!["Squat".into(), "Barbell Row".into()],
            minutes: 65,
        }],
        next_day: Some(1),
        maxes: vec![
            max("squat", FiveRepMax, Some(kg(100.0))),
            max("bench", TrainingMax, None),
            max("deadlift", OneRepMax, Some(lbs(405.0))),
        ],
        proposals: vec![proposal()],
        released: vec![start::released()],
    }
}

/// What a workout adds up to, or nothing at all.
fn totals(some: bool) -> wire::Totals {
    if !some {
        return wire::Totals {
            volume: kg(0.0),
            sets_done: 0,
            sets_planned: 0,
            duration: None,
            best: None,
        };
    }
    wire::Totals {
        volume: lbs(18_520.5),
        sets_done: 17,
        sets_planned: 18,
        duration: Some(4_320_000.0),
        best: Some(wire::BestSet {
            exercise: name("squat", "深蹲"),
            done: wire::DoneSet { weight: Some(kg(120.0)), reps: 5, rpe: Some(8.0) },
            e1rm: kg(147.965),
        }),
    }
}

fn card(
    status: wire::Status,
    finished_at: Option<f64>,
    discarded_at: Option<f64>,
) -> wire::WorkoutCard {
    wire::WorkoutCard {
        id: "w1".into(),
        status,
        started_at: 1_766_000_000_000.0,
        finished_at,
        discarded_at,
        title: "Squat Focus".into(),
        lines: vec![
            wire::CardLine {
                name: "Squat".into(),
                tier: Some("T1".into()),
                sets_done: 3,
                sets: 5,
                best: Some(wire::DoneSet { weight: Some(kg(100.0)), reps: 5, rpe: None }),
                e1rm: Some(kg(116.667)),
            },
            wire::CardLine {
                name: "Plank".into(),
                tier: None,
                sets_done: 0,
                sets: 1,
                best: None,
                e1rm: None,
            },
        ],
        totals: totals(finished_at.is_some()),
        rest: (status == wire::Status::Open).then(rest_view),
    }
}

/// A rest of an exercise that plans none.
fn rest_view() -> wire::RestView {
    wire::RestView {
        set: "e1s2".into(),
        entry: "e1".into(),
        since: 1_766_000_400_000.0,
        planned: None,
    }
}

/// A planned day with every kind of reps, target and explanation.
fn planned_day() -> wire::PlannedDay {
    use wire::{Missing, Reps, Role, Target, Why};
    let set = |role, reps, rpe, target| wire::PlannedSet {
        role,
        reps,
        rpe,
        optional: false,
        target,
        drops: vec![drop(Some(kg(75.0)))],
    };
    let load = |weight: f64, why, plates| {
        Target::Load(wire::Load { weight: kg(weight), exact: kg(weight - 0.4), why, plates })
    };
    let whys = [
        Why::Fixed,
        Why::PercentOfOneRepMax { share: 0.8, max: kg(150.0) },
        Why::PercentOfTrainingMax { share: 0.85, max: kg(140.0) },
        Why::Rpe { reps: 3, rpe: 8.0, share: 0.86, max: kg(160.0) },
        Why::PercentOfTopSet { share: 0.9, top_set: kg(150.0), rpe: Some(8.5) },
        Why::Step { last: kg(80.0), by: kg(2.5), heavier: true },
        Why::PercentOfWorking { share: 0.5, working: lbs(185.0) },
        Why::EmptyBar,
        Why::WarmUp { share: 0.6, work: kg(140.0) },
    ];
    let mut sets = vec![
        set(Role::Warmup, Reps::Fixed { reps: 5 }, None, Target::Open),
        set(
            Role::Work,
            Reps::Range { min: 8, max: 12 },
            Some(8.0),
            Target::Missing { what: Missing::Max },
        ),
        set(
            Role::Work,
            Reps::Amrap { min: 5, cap: Some(10) },
            None,
            Target::Missing { what: Missing::WorkingWeight },
        ),
        set(
            Role::Work,
            Reps::Amrap { min: 1, cap: None },
            None,
            Target::Missing { what: Missing::TopSet },
        ),
        set(Role::Work, Reps::Seconds { seconds: 60 }, None, Target::Open),
    ];
    for (at, why) in whys.into_iter().enumerate() {
        let plates = if at % 2 == 0 { Some(plates()) } else { None };
        sets.push(set(
            Role::Work,
            Reps::Fixed { reps: 3 },
            None,
            load(100.0 + at as f64, why, plates),
        ));
    }
    sets[1].optional = true;
    wire::PlannedDay {
        day: 2,
        name: "Deadlift Focus".into(),
        done: false,
        minutes: 0,
        slots: vec![wire::PlannedSlot {
            exercise: name("deadlift", "Deadlift"),
            equipment: Some(wire::EquipmentKind::Barbell),
            per_hand: false,
            tier: Some("T1".into()),
            hint: "Rest 3 min".into(),
            sets,
            last_time: vec![wire::DoneSet { weight: None, reps: 12, rpe: Some(7.0) }],
            last_time_at: Some(1_765_000_000_000.0),
            last_time_other_day: true,
        }],
    }
}

fn exercise_form() -> wire::ExerciseForm {
    wire::ExerciseForm {
        name_en: "Belt Squat".into(),
        name_zh: "腰带深蹲".into(),
        movement: wire::Movement::Squat,
        equipment: wire::EquipmentKind::Machine,
        load: wire::LoadMeaning::BodyweightPlusExternal,
        step: lbs(5.0),
        primary: vec![wire::Muscle::Quadriceps, wire::Muscle::Glutes],
        secondary: vec![wire::Muscle::Core],
        laterality: wire::Laterality::Unilateral,
        grip: wire::Grip::Hook,
        position: wire::Position::Hanging,
        measurement: wire::Measurement::Distance,
        techniques: vec![wire::Technique::ConstantTension],
        variation: Some(wire::Variation::Landmine),
        tags: vec!["home".into()],
    }
}

/// A form with the word number `at` of every kind, going round.
fn described(at: usize) -> wire::ExerciseForm {
    fn word<T: Copy, W: From<T>>(all: &[T], at: usize) -> W {
        all[at % all.len()].into()
    }
    use fittin_core::Kind::*;
    let kinds = [Barbell, Dumbbell, Kettlebell, Cable, Machine, Bodyweight, Band, Mixed];
    wire::ExerciseForm {
        equipment: word(&kinds, at),
        load: word(fittin_library::LoadMeaning::ALL, at),
        primary: vec![word(fittin_library::Muscle::ALL, at)],
        laterality: word(fittin_library::Laterality::ALL, at),
        grip: word(fittin_library::Grip::ALL, at),
        position: word(fittin_library::Position::ALL, at),
        measurement: word(fittin_library::Measurement::ALL, at),
        techniques: vec![word(fittin_library::Technique::ALL, at)],
        variation: Some(word(fittin_library::Variation::ALL, at)),
        ..exercise_form()
    }
}

/// An exercise that only the lifter's workouts know.
fn exercise_card() -> wire::ExerciseCard {
    wire::ExerciseCard {
        id: "custom:sled".into(),
        name: "Sled".into(),
        full_name: "Sled".into(),
        equipment: None,
        per_hand: false,
        muscles: vec![],
        measurement: wire::Measurement::Repetitions,
        own: false,
        last_at: Some(1_765_000_000_000.0),
    }
}

fn exercise_view() -> wire::ExerciseView {
    wire::ExerciseView {
        card: wire::ExerciseCard {
            id: "user-exercise:1".into(),
            name: "Belt Squat".into(),
            full_name: "Hip Belt Squat".into(),
            equipment: Some(wire::EquipmentKind::Machine),
            per_hand: true,
            muscles: vec![wire::Muscle::Quadriceps],
            measurement: wire::Measurement::Duration,
            own: true,
            last_at: None,
        },
        aliases: vec!["Hip Belt Squat".into()],
        form: exercise_form(),
        copied_from: Some(name("squat", "Squat")),
        deleted: true,
        warm_ups: Some(false),
    }
}

/// A workout with every reason to pass over a change, and every effect.
fn workout_view() -> wire::WorkoutView {
    use wire::IgnoredWhy::*;
    use wire::{Effect, Reps, Role, Target};
    let why = [
        NoSuchSet,
        NoSuchEntry,
        NoSuchCommand,
        IdTaken,
        TooMany,
        TooLong,
        Discarded,
        NotDiscarded,
        NotFinished,
        AlreadyFinished,
        NothingLeft,
        AlreadyDone,
        Planned,
        NotDone,
    ];
    let ignored = why.into_iter().enumerate();
    let ignored = ignored.map(|(change, why)| wire::IgnoredChange { change: change as u32, why });
    let planned = wire::PlannedSet {
        role: Role::Work,
        reps: Reps::Fixed { reps: 5 },
        rpe: None,
        optional: false,
        target: Target::Open,
        drops: vec![],
    };
    let set = wire::SetView {
        id: "e1s1".into(),
        role: Role::Work,
        planned: Some(planned),
        back_off: Some(0.9),
        aim_weight: Some(kg(102.5)),
        aim_from: Some(wire::Load {
            weight: kg(102.5),
            exact: kg(103.4),
            why: wire::Why::PercentOfTopSet { share: 0.88, top_set: kg(117.5), rpe: Some(9.0) },
            plates: Some(plates()),
        }),
        aim_reps: Some(5),
        plates: Some(plates()),
        done: Some(wire::DoneSet { weight: Some(kg(102.5)), reps: 5, rpe: Some(9.0) }),
        done_at: Some(1_766_000_100_000.0),
        drops: vec![drop(Some(kg(75.0)))],
        observed: observed(Some(wire::Outcome::Partial)),
        skipped: false,
        e1rm: Some(kg(126.167)),
        note: "fast".into(),
        same_after: vec!["e1s2".into(), "e1s3".into()],
        step: Some(kg(2.5)),
        plate_changes: Some(vec![
            wire::PlateChange { plate: kg(15.0), count: -1 },
            wire::PlateChange { plate: kg(20.0), count: 2 },
        ]),
    };
    let bare = wire::SetView {
        id: "n1".into(),
        role: Role::Warmup,
        planned: None,
        back_off: None,
        aim_weight: None,
        aim_from: None,
        aim_reps: None,
        plates: None,
        done: None,
        done_at: None,
        drops: vec![],
        observed: observed(None),
        skipped: true,
        e1rm: None,
        note: String::new(),
        same_after: vec![],
        step: None,
        plate_changes: None,
    };
    let entry = wire::EntryView {
        id: "e1".into(),
        exercise: name("squat", "Squat"),
        equipment: Some(wire::EquipmentKind::Dumbbell),
        per_hand: true,
        planned: true,
        swapped_from: Some(name("front_squat", "Front Squat")),
        superset: Some("A".into()),
        tier: Some("T1".into()),
        rest_seconds: Some(180),
        hint: "T1".into(),
        skipped: false,
        note: "belt".into(),
        sets: vec![set, bare],
        last_time: vec![],
        last_time_at: None,
        last_time_other_day: false,
        own_rest: Some(150),
        sets_next: Some(0.85),
        setup: "Rack 14, seat 4".into(),
    };
    wire::WorkoutView {
        id: "w1".into(),
        status: wire::Status::Open,
        started_at: 1_766_000_000_000.0,
        finished_at: None,
        discarded_at: None,
        title: "Squat Focus".into(),
        entries: vec![entry],
        note: "knees ok".into(),
        undo: Some("c1".into()),
        ignored: ignored.collect(),
        effects: vec![
            Effect::Working { name: "Squat".into(), from: Some(kg(100.0)), to: kg(105.0) },
            Effect::Stage { name: "Bench".into(), from: "5x3".into(), to: "6x2".into() },
            Effect::Max {
                name: "Squat".into(),
                kind: wire::MaxKind::FiveRepMax,
                from: None,
                to: kg(110.0),
            },
            Effect::Asked(proposal()),
            Effect::WeekDone,
            Effect::ProgramDone,
        ],
        totals: totals(true),
        records: start::records(),
        rest: Some(wire::RestView { planned: Some(180), ..rest_view() }),
        program: Some(wire::WorkoutProgram { name: "GZCLP".into(), version: 2 }),
    }
}

/// A program with every kind of load, start, condition and action.
fn program_view(program: wire::ProgramCard) -> wire::ProgramView {
    use wire::MaxKind::{FiveRepMax, OneRepMax, TrainingMax};
    use wire::{Action, Condition, GroupView, PlanLoad, Reps, Role, RuleView, TrackStart};
    let group = |role, sets, until_rpe, reps, rpe, load| GroupView {
        role,
        sets,
        until_rpe,
        reps,
        rpe,
        load,
        rated: (sets > 1).then_some(wire::Rated { share: 0.9, hard: 0.88 }),
        drops: vec![wire::DropForm { reps: 8, load: wire::DropLoadForm::Less { percent: 25.0 } }],
    };
    let groups = vec![
        group(Role::Warmup, 2, false, Reps::Fixed { reps: 5 }, None, PlanLoad::Open),
        group(
            Role::Work,
            1,
            false,
            Reps::Amrap { min: 5, cap: None },
            Some(8.5),
            PlanLoad::Fixed { weight: lbs(225.0) },
        ),
        group(
            Role::Work,
            3,
            false,
            Reps::Range { min: 8, max: 12 },
            None,
            PlanLoad::OfMax { share: 0.85, lift: "Squat".into(), kind: TrainingMax },
        ),
        group(
            Role::Work,
            6,
            true,
            Reps::Fixed { reps: 3 },
            Some(9.0),
            PlanLoad::OfTopSet { share: 0.9 },
        ),
        group(
            Role::Work,
            3,
            false,
            Reps::Seconds { seconds: 30 },
            None,
            PlanLoad::OfWorking { share: 1.0 },
        ),
    ];
    let rules = vec![
        RuleView {
            when: vec![
                Condition::AllSetsDone,
                Condition::TopOfRange,
                Condition::LastSetReps { at_least: 8 },
                Condition::RpeAtMost { rpe: 8.5 },
                Condition::RpeAsPlanned,
                Condition::TotalRepsDone,
            ],
            then: vec![
                Action::Add { weight: kg(2.5) },
                Action::Scale { share: 0.9 },
                Action::TakeLifted { share: 0.85 },
                Action::GoToStage { stage: "5x3".into() },
                Action::RaiseMax { lift: "Bench press".into(), kind: OneRepMax, by: lbs(5.0) },
            ],
        },
        RuleView { when: vec![Condition::AnySetMissed], then: vec![] },
        RuleView {
            when: vec![Condition::Always],
            then: vec![Action::Subtract { weight: kg(5.0) }],
        },
    ];
    let slot = wire::SlotView {
        exercise: name("squat", "Squat"),
        equipment: Some(wire::EquipmentKind::Mixed),
        per_hand: true,
        rest_seconds: Some(180),
        note: "Brace".into(),
        superset: Some("A".into()),
        tier: Some("T1".into()),
        track: Some("t1".into()),
        stage: Some("3x5".into()),
        groups: groups.clone(),
        rules: rules.clone(),
    };
    let bare = wire::SlotView {
        exercise: name("plank", "Plank"),
        equipment: None,
        per_hand: false,
        rest_seconds: None,
        note: String::new(),
        superset: None,
        tier: None,
        track: None,
        stage: None,
        groups: vec![],
        rules: vec![],
    };
    let day = wire::DayView { name: "Squat Focus".into(), minutes: 65, slots: vec![slot, bare] };
    let week = |kind| wire::WeekView { name: "Week 1".into(), kind, days: vec![day.clone()] };
    let track = |id: &str, start| wire::TrackView {
        id: id.into(),
        name: "Squat".into(),
        start,
        weight: Some(kg(102.5)),
        stage: Some("t1-3x5".into()),
        pattern: Some(wire::PatternForm::Stay),
        stages: vec![wire::StageView {
            id: "t1-3x5".into(),
            name: "3x5".into(),
            groups: groups.clone(),
            rules: rules.clone(),
        }],
    };
    wire::ProgramView {
        program,
        blocks: vec![wire::BlockView {
            name: "Block 1".into(),
            weeks: vec![week(wire::WeekKind::Normal), week(wire::WeekKind::Test)],
        }],
        tracks: vec![
            track("t1", TrackStart::Ask),
            track("t2", TrackStart::Weight { weight: kg(60.0) }),
            track("t3", TrackStart::OfMax { share: 0.85, lift: "Squat".into(), kind: FiveRepMax }),
            track("t4", TrackStart::OfTrack { share: 0.595, track: "Bench".into() }),
        ],
        maxes: run_view(wire::WeekKind::Normal).maxes,
        stopped: Some(start::stopped()),
    }
}

/// Values with the names the Dart test knows them by.
type Vectors<T> = Vec<(&'static str, T)>;

fn vectors_and_values() -> (Vectors<Request>, Vectors<Response>) {
    use wire::{
        BackupCard, BackupWhy, Difference, Home, Loaded, PlaceView, ProgramCard, Setup, Status,
        WeekKind,
    };
    let mut requests = vec![
        ("about", Request::About),
        ("settings", Request::Settings),
        ("set-unit", Request::SetUnit { unit: WeightUnit::Lbs }),
        ("load-bar", Request::LoadBar { wanted: kg(101.3) }),
        ("set-language", Request::SetLanguage { language: "zh".into() }),
        ("home", Request::Home),
        ("programs", Request::Programs),
        ("setup", Request::Setup { program: "gzclp".into() }),
        (
            "start-run",
            Request::StartRun {
                id: "r1".into(),
                program: "gzclp".into(),
                maxes: vec![
                    wire::LiftMax { lift: "squat".into(), max: kg(100.0) },
                    wire::LiftMax { lift: "bench".into(), max: lbs(225.0) },
                ],
                weights: vec![],
            },
        ),
        ("end-run", Request::EndRun { run: "r1".into() }),
        ("day", Request::Day { day: 3 }),
        ("start-workout", Request::StartWorkout { id: "w1".into(), day: Some(2) }),
        ("start-workout-free", Request::StartWorkout { id: "w2".into(), day: None }),
        ("workout", Request::Workout { id: "w1".into() }),
        (
            "command",
            Request::Command { workout: "w1".into(), id: "c1".into(), changes: every_change() },
        ),
        ("preview", Request::Preview { workout: "w1".into(), changes: vec![wire::Change::Finish] }),
        (
            "command-keeping",
            Request::CommandKeeping {
                workout: "w1".into(),
                id: "c2".into(),
                changes: vec![wire::Change::Clear { set: "e1s1".into() }],
            },
        ),
        ("history", Request::History { before: Some(1_766_000_000_000.0), limit: 30 }),
        ("history-all", Request::History { before: None, limit: 0 }),
        ("discarded", Request::Discarded),
        ("decide", Request::Decide { id: "d1".into(), proposal: proposal().key, accept: true }),
        ("set-max", Request::SetMax { id: "m1".into(), lift: "squat".into(), max: kg(102.5) }),
        (
            "load-nearest",
            Request::Load {
                exercise: "squat".into(),
                wanted: kg(101.3),
                pick: wire::Pick::Nearest,
            },
        ),
        (
            "load-heavier",
            Request::Load {
                exercise: "lat_pulldowns".into(),
                wanted: lbs(101.3),
                pick: wire::Pick::Heavier,
            },
        ),
        (
            "load-lighter",
            Request::Load {
                exercise: "pull_up".into(),
                wanted: kg(0.0),
                pick: wire::Pick::Lighter,
            },
        ),
        ("exercises", Request::Exercises { query: "卧推".into(), equipment: None, muscle: None }),
        (
            "exercises-filtered",
            Request::Exercises {
                query: String::new(),
                equipment: Some(wire::EquipmentKind::Kettlebell),
                muscle: Some(wire::Muscle::TibialisAnterior),
            },
        ),
        ("exercise", Request::Exercise { id: "squat".into() }),
        (
            "save-exercise",
            Request::SaveExercise {
                id: "user-exercise:1".into(),
                form: exercise_form(),
                copied_from: Some("squat".into()),
            },
        ),
        ("delete-exercise", Request::DeleteExercise { id: "user-exercise:1".into() }),
        ("milestones", Request::Milestones),
        ("set-milestones", Request::SetMilestones { exercises: vec!["squat".into()] }),
        ("set-rest", Request::SetRest { exercise: "squat".into(), seconds: Some(240) }),
        ("choices", Request::Choices { instead_of: Some("squat".into()) }),
        ("set-rest-none", Request::SetRest { exercise: "squat".into(), seconds: None }),
        ("program", Request::Program { id: "gzclp".into() }),
        ("months", Request::Months { offset_minutes: -300 }),
        ("months-utc", Request::Months { offset_minutes: 0 }),
        ("set-formula", Request::SetFormula { formula: wire::Formula::Brzycki }),
        ("set-display-name", Request::SetDisplayName { name: " 小明 ".into() }),
        ("set-display-name-none", Request::SetDisplayName { name: String::new() }),
        (
            "start-preview",
            Request::StartPreview {
                program: "gzclp".into(),
                maxes: vec![wire::LiftMax { lift: "squat".into(), max: kg(100.0) }],
                weights: vec![],
            },
        ),
        ("demo", Request::Demo { now: 1_766_000_000_000.0, offset_minutes: 540 }),
        ("backups", Request::Backups),
        ("make-backup", Request::MakeBackup),
        (
            "restore-backup",
            Request::RestoreBackup { name: "fittin-0001766000000000-v3-asked.db".into() },
        ),
    ];
    // Every word an exercise is described with is in one of these.
    for (at, movement) in fittin_library::Movement::ALL.iter().enumerate() {
        requests.push((
            format!("save-exercise-{at}").leak(),
            Request::SaveExercise {
                id: format!("user-exercise:{at}"),
                form: wire::ExerciseForm { movement: (*movement).into(), ..described(at) },
                copied_from: None,
            },
        ));
    }
    requests.extend(me::requests());
    requests.extend(sync::requests());
    let settings = Settings {
        unit: WeightUnit::Kg,
        language: "zh".to_string(),
        formula: wire::Formula::Epley,
        display_name: Some("小明".into()),
        logging: None,
        rest_sound: true,
        rest_vibration: true,
        palette: None,
        glass: None,
        palettes: vec![],
    };
    let plain = settings.clone();
    let trend = |change_30d| wire::LiftTrend {
        exercise: name("squat", "Squat"),
        e1rm: kg(152.5),
        change_30d,
        sessions: 4,
        last_at: 1_766_000_000_000.0,
    };
    let home = |week_kind| Home {
        settings: settings.clone(),
        run: Some(run_view(week_kind)),
        open: vec![card(Status::Open, None, None)],
        recent: vec![card(Status::Finished, Some(1_766_003_600_000.0), None)],
        trends: vec![trend(Some(kg(-2.5))), trend(None)],
    };
    let program_card = ProgramCard {
        id: "gzclp".into(),
        name: "GZCLP".into(),
        description: "Linear progression".into(),
        blocks: 2,
        weeks: 12,
        days_a_week: 4,
        ends: true,
        builtin: true,
        active: false,
        day_names: vec!["Squat Focus".into(), "卧推日".into()],
        exercises: 13,
    };
    let backup = |why, at: f64| BackupCard {
        name: format!("fittin-{at}-v3.db"),
        at,
        why,
        schema: 3,
        bytes: 65_536.0,
    };
    let place =
        |week, done_days, finished| PlaceView { round: 0, block: 1, week, done_days, finished };
    let formula = |formula, display_name| {
        Response::Settings(Settings {
            unit: WeightUnit::Lbs,
            language: "en".to_string(),
            formula,
            display_name,
            ..plain.clone()
        })
    };
    requests.extend(owned::requests());
    requests.extend(start::requests());
    requests.extend(progress::requests());
    requests.extend(tables::requests());
    requests.extend(year::requests());
    requests.extend(review::requests());
    requests.extend(editor::requests());
    requests.extend(agent::requests());
    let mut responses = vec![
        (
            "about",
            Response::About(About {
                version: "2.0.0".into(),
                schema: 2,
                plans: vec![
                    PlanName { id: "gzclp".into(), name: "GZCLP".into() },
                    PlanName { id: "mine".into(), name: "深蹲日 Squat day 💪".into() },
                ],
            }),
        ),
        (
            "about-empty",
            Response::About(About { version: String::new(), schema: 0, plans: vec![] }),
        ),
        ("settings", formula(wire::Formula::Epley, None)),
        ("settings-changed", Response::Settings(me::settings(settings.clone()))),
        ("settings-brzycki", formula(wire::Formula::Brzycki, Some("Sam".into()))),
        ("settings-landers", formula(wire::Formula::Landers, None)),
        ("settings-lombardi", formula(wire::Formula::Lombardi, None)),
        ("settings-mayhew", formula(wire::Formula::Mayhew, None)),
        ("settings-oconner", formula(wire::Formula::Oconner, None)),
        ("settings-wathan", formula(wire::Formula::Wathan, None)),
        (
            "bar-load",
            Response::BarLoad(BarLoad {
                wanted: kg(101.3),
                total: kg(102.5),
                bar: kg(20.0),
                per_side: vec![
                    PlateCount { plate: kg(25.0), count: 1 },
                    PlateCount {
                        plate: Weight { value: 2.5, unit: WeightUnit::Lbs },
                        count: 4_000_000_000,
                    },
                ],
            }),
        ),
        ("bad-request", Response::Failed(Failure::BadRequest { detail: "not a weight".into() })),
        ("storage", Response::Failed(Failure::Storage { detail: "disk full".into() })),
        ("bug", Response::Failed(Failure::Bug { detail: String::new() })),
        ("home", Response::Home(home(WeekKind::Normal))),
        ("home-deload", Response::Home(home(WeekKind::Deload))),
        ("home-taper", Response::Home(home(WeekKind::Taper))),
        ("home-test", Response::Home(home(WeekKind::Test))),
        (
            "home-empty",
            Response::Home(Home {
                settings,
                run: None,
                open: vec![],
                recent: vec![],
                trends: vec![],
            }),
        ),
        ("programs", Response::Programs(vec![program_card.clone()])),
        ("program", Response::Program(program_view(program_card.clone()))),
        (
            "months",
            Response::Months(vec![
                wire::MonthView { year: 2026, month: 12, sessions: 12, volume: kg(96_000.5) },
                wire::MonthView { year: -1, month: 1, sessions: 0, volume: lbs(0.0) },
            ]),
        ),
        (
            "setup",
            Response::Setup(Setup {
                program: program_card.clone(),
                maxes: run_view(WeekKind::Normal).maxes,
            }),
        ),
        ("day", Response::Day(planned_day())),
        ("start-preview", Response::StartPreview(vec![planned_day()])),
        ("workout", Response::Workout(workout_view())),
        (
            "history",
            Response::History(vec![
                card(Status::Finished, Some(1_766_003_600_000.0), None),
                card(Status::Discarded, None, Some(1_766_003_600_000.0)),
            ]),
        ),
        ("loaded", Response::Loaded(Loaded { weight: Some(kg(102.5)), plates: Some(plates()) })),
        ("loaded-nothing", Response::Loaded(Loaded { weight: None, plates: None })),
        ("exercises", Response::Exercises(vec![exercise_card(), exercise_view().card])),
        ("exercise", Response::Exercise(exercise_view())),
        (
            "exercise-problems",
            Response::ExerciseProblems(vec![
                wire::ExerciseProblem::NoName,
                wire::ExerciseProblem::Name,
                wire::ExerciseProblem::Step,
                wire::ExerciseProblem::NoMuscle,
                wire::ExerciseProblem::MuscleTwice,
                wire::ExerciseProblem::Techniques,
                wire::ExerciseProblem::Tags,
            ]),
        ),
        (
            "choices",
            Response::Choices(vec![
                wire::Choices {
                    group: wire::ChoiceGroup::Similar,
                    exercises: vec![exercise_card()],
                },
                wire::Choices { group: wire::ChoiceGroup::Recent, exercises: vec![] },
                wire::Choices { group: wire::ChoiceGroup::Others, exercises: vec![] },
            ]),
        ),
        (
            "milestones",
            Response::Milestones(wire::Milestones {
                chosen: true,
                exercises: vec![exercise_card()],
            }),
        ),
        (
            "backups",
            Response::Backups(vec![
                backup(BackupWhy::BeforeRestore, 4.0),
                backup(BackupWhy::BeforeUpdate, 3.0),
                backup(BackupWhy::Asked, 2.0),
                backup(BackupWhy::Daily, 1.0),
            ]),
        ),
        (
            "preview",
            Response::Preview(vec![
                Difference::Place {
                    from: place(2, vec![0, 1, 2, 3], false),
                    to: place(3, vec![], true),
                },
                Difference::Max {
                    name: "Squat".into(),
                    kind: wire::MaxKind::OneRepMax,
                    from: Some(kg(150.0)),
                    to: None,
                },
                Difference::Working { name: "Squat".into(), from: None, to: Some(kg(100.0)) },
                Difference::Stage { name: "Bench".into(), from: "6x2".into(), to: "5x3".into() },
                Difference::Asked(proposal()),
                Difference::NotAsked(proposal()),
            ]),
        ),
    ];
    responses.extend(owned::responses(program_view(program_card.clone())));
    responses.extend(start::responses());
    responses.extend(tables::responses(card(wire::Status::Finished, Some(1.0), None)));
    responses.extend(year::responses());
    responses.extend(review::responses());
    responses.extend(me::responses());
    responses.extend(progress::responses());
    requests.extend(body_cardio::requests());
    responses.extend(body_cardio::responses());
    responses.extend(editor::responses(program_view(program_card)));
    responses.extend(agent::responses());
    responses.extend(sync::responses());
    (requests, responses)
}

fn vectors() -> String {
    let (requests, responses) = vectors_and_values();
    let hex = |bytes: Vec<u8>| bytes.iter().map(|byte| format!("{byte:02x}")).collect::<String>();
    let mut lines = String::new();
    for (name, request) in &requests {
        assert_eq!(decode::<Request>(&encode(request)).as_ref(), Ok(request));
        lines += &format!("request {name} {}\n", hex(encode(request)));
    }
    for (name, response) in &responses {
        assert_eq!(decode::<Response>(&encode(response)).as_ref(), Ok(response));
        lines += &format!("response {name} {}\n", hex(encode(response)));
    }
    lines
}

/// The kinds of every enum of the wire, by the name of the enum.
fn kinds(registry: &Registry) -> BTreeMap<String, Vec<String>> {
    let enums = registry.iter().filter_map(|(name, format)| match format {
        ContainerFormat::Enum(variants) => {
            Some((name.clone(), variants.values().map(|variant| variant.name.clone()).collect()))
        }
        _ => None,
    });
    enums.collect()
}

#[test]
fn the_vectors_hold_every_kind_of_every_enum_of_the_wire() {
    let (requests, responses) = vectors_and_values();
    let mut tracer = Tracer::new(TracerConfig::default());
    let mut samples = serde_reflection::Samples::new();
    for (_, request) in &requests {
        tracer.trace_value(&mut samples, request).unwrap();
    }
    for (_, response) in &responses {
        tracer.trace_value(&mut samples, response).unwrap();
    }
    let seen = kinds(&tracer.registry_unchecked());
    let all = kinds(&registry());
    assert!(all.len() >= 18, "{all:?}");
    assert_eq!(seen, all);
    // Names are what the Dart test looks values up by.
    let names: BTreeSet<_> = requests.iter().map(|(name, _)| format!("request {name}")).collect();
    assert_eq!(names.len(), requests.len());
    let names: BTreeSet<_> = responses.iter().map(|(name, _)| format!("response {name}")).collect();
    assert_eq!(names.len(), responses.len());
}

fn files_under(root: &Path) -> BTreeMap<PathBuf, String> {
    fn visit(root: &Path, dir: &Path, files: &mut BTreeMap<PathBuf, String>) {
        for entry in std::fs::read_dir(dir).unwrap() {
            let path = entry.unwrap().path();
            if path.is_dir() {
                visit(root, &path, files);
            } else {
                let text = std::fs::read_to_string(&path).unwrap().replace("\r\n", "\n");
                files.insert(path.strip_prefix(root).unwrap().to_path_buf(), text);
            }
        }
    }
    let mut files = BTreeMap::new();
    visit(root, root, &mut files);
    files
}

#[test]
fn the_dart_package_matches_the_rust_types() {
    let fresh = std::env::temp_dir().join(format!("fittin-api-dart-{}", std::process::id()));
    let _ = std::fs::remove_dir_all(&fresh);
    let config =
        CodeGeneratorConfig::new("fittin_api".to_string()).with_encodings(vec![Encoding::Bincode]);
    let installer = dart::Installer::new(fresh.clone());
    installer.install_module(&config, &registry()).unwrap();
    installer.install_serde_runtime().unwrap();
    installer.install_bincode_runtime().unwrap();
    std::fs::create_dir_all(fresh.join("test")).unwrap();
    std::fs::write(fresh.join("test/vectors.txt"), vectors()).unwrap();

    let package = Path::new(env!("CARGO_MANIFEST_DIR")).join("../../app/packages/fittin_api");
    let generated = files_under(&fresh);
    std::fs::remove_dir_all(&fresh).unwrap();
    assert!(generated.len() > 15, "{:?}", generated.keys());

    if std::env::var_os("FITTIN_WRITE_DART").is_some() {
        // Generated folders are replaced whole, so a removed type leaves no file behind.
        let _ = std::fs::remove_dir_all(package.join("lib"));
        for (file, text) in &generated {
            std::fs::create_dir_all(package.join(file).parent().unwrap()).unwrap();
            std::fs::write(package.join(file), text).unwrap();
        }
    }

    let how = "run: FITTIN_WRITE_DART=1 cargo test -p fittin-api --test dart_package";
    let committed = files_under(&package);
    for (file, text) in &generated {
        assert!(committed.get(file) == Some(text), "{} is out of date; {how}", file.display());
    }
    for file in committed.keys().filter(|file| file.starts_with("lib")) {
        assert!(generated.contains_key(file), "{} is no longer generated; {how}", file.display());
    }
}
