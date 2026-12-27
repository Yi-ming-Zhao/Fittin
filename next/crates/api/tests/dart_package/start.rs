//! Values of the requests and answers about the start of a run, days that were given back
//! and records (steps T3 and T4).

use fittin_api::wire::{
    DayCard, DayPlace, DoneSet, EquipmentKind, FirstWeight, FirstWeightSource, LiftMax, NewRecord,
    NoSuggestion, RecordKind, ReleasedDay, Reps, Request, Response, StoppedRun, Suggestion,
    SuggestionBasis, Sureness, TrackWeight,
};
use serde_reflection::Tracer;

use super::{kg, lbs, name};

/// Enums first, as in `registry`.
pub fn trace(tracer: &mut Tracer) {
    tracer.trace_simple_type::<NoSuggestion>().unwrap();
    tracer.trace_simple_type::<Sureness>().unwrap();
    tracer.trace_simple_type::<SuggestionBasis>().unwrap();
    tracer.trace_simple_type::<FirstWeightSource>().unwrap();
    tracer.trace_simple_type::<RecordKind>().unwrap();
}

fn place() -> DayPlace {
    DayPlace { round: 1, block: 0, week: 2, day: 3 }
}

pub fn stopped() -> StoppedRun {
    StoppedRun {
        run: "r0".into(),
        started_at: 1_765_000_000_000.0,
        ended_at: 1_766_000_000_000.0,
        workouts: 11,
        place: place(),
        weeks: 12,
    }
}

pub fn released() -> ReleasedDay {
    let card = DayCard {
        day: 3,
        name: "Deadlift Focus".into(),
        done: false,
        exercises: vec!["Deadlift".into()],
        minutes: 60,
    };
    ReleasedDay { at: place(), card }
}

pub fn records() -> Vec<NewRecord> {
    let record = |kind| NewRecord {
        exercise: name("squat", "Squat"),
        set: "e1s3".into(),
        done: DoneSet { weight: Some(kg(140.0)), reps: 5, rpe: Some(9.0) },
        kind,
    };
    vec![
        record(RecordKind::EstimatedMax { e1rm: kg(168.2), before: kg(165.0) }),
        record(RecordKind::Weight { before: kg(137.5) }),
    ]
}

pub fn requests() -> Vec<(&'static str, Request)> {
    let program = || "gzclp".to_string();
    let maxes = || vec![LiftMax { lift: "squat".into(), max: kg(100.0) }];
    let weights = || vec![TrackWeight { track: "day1-row".into(), weight: lbs(95.0) }];
    let id = || "c7".to_string();
    vec![
        (
            "start-run-weights",
            Request::StartRun {
                id: "r2".into(),
                program: program(),
                maxes: maxes(),
                weights: weights(),
            },
        ),
        (
            "start-preview-weights",
            Request::StartPreview { program: program(), maxes: maxes(), weights: weights() },
        ),
        (
            "start-review",
            Request::StartReview { program: program(), maxes: maxes(), weights: weights() },
        ),
        ("five-rep-max", Request::FiveRepMax { one_rep_max: kg(140.0) }),
        ("resume-run", Request::ResumeRun { run: "r0".into() }),
        ("skip-day", Request::SkipDay { id: id(), day: 2 }),
        (
            "set-working",
            Request::SetWorking { id: id(), track: "day1-row".into(), weight: kg(60.0) },
        ),
        ("release-workout", Request::ReleaseWorkout { workout: "w1".into(), id: id() }),
        ("preview-release", Request::PreviewRelease { workout: "w1".into() }),
        ("start-released", Request::StartReleased { id: "w9".into(), at: place() }),
        ("set-warm-ups", Request::SetWarmUps { exercise: "squat".into(), on: false }),
        ("skip-released", Request::SkipReleased { id: id(), at: place() }),
    ]
}

pub fn responses() -> Vec<(&'static str, Response)> {
    let suggested = |basis, sure, max| {
        FirstWeightSource::Suggested(Suggestion {
            basis,
            sure,
            less_percent: 10.0,
            done: DoneSet { weight: Some(kg(100.0)), reps: 5, rpe: None },
            done_at: 1_765_000_000_000.0,
            max,
        })
    };
    let main_lift = SuggestionBasis::MainLift { lift: name("squat", "Squat"), percent: 85.0 };
    let unknown = [
        NoSuggestion::NothingDone,
        NoSuggestion::Machine,
        NoSuggestion::NoWeight,
        NoSuggestion::Choice,
        NoSuggestion::TooManyReps,
        NoSuggestion::TooLight,
    ];
    let mut sources = vec![
        FirstWeightSource::Entered,
        FirstWeightSource::Program,
        FirstWeightSource::OfMax { lift: "Squat".into(), percent: 85.0, max: Some(kg(100.0)) },
        FirstWeightSource::OfMax { lift: "Bench".into(), percent: 85.0, max: None },
        FirstWeightSource::OfTrack { track: "Squat".into(), percent: 70.0 },
        suggested(SuggestionBasis::SameReps, Sureness::High, None),
        suggested(SuggestionBasis::ActualMax, Sureness::Medium, Some(kg(120.0))),
        suggested(SuggestionBasis::EstimatedMax, Sureness::Low, Some(kg(116.667))),
        suggested(main_lift, Sureness::Low, Some(kg(140.0))),
    ];
    sources.extend(unknown.map(|why| FirstWeightSource::Unknown { why }));
    let review = sources.into_iter().map(|source| {
        let known = !matches!(source, FirstWeightSource::Unknown { .. });
        FirstWeight {
            track: "day1-row".into(),
            exercise: name("barbell_row", "Barbell Row"),
            equipment: known.then_some(EquipmentKind::Barbell),
            per_hand: !known,
            tier: known.then(|| "T3".to_string()),
            reps: known.then_some(Reps::Amrap { min: 15, cap: None }),
            weight: known.then(|| kg(60.0)),
            source,
        }
    });
    vec![
        ("start-review", Response::StartReview(review.collect())),
        ("weight", Response::Weight(kg(99.429))),
    ]
}
