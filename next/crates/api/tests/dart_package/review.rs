//! Values of the requests and answers about the lifter's own review (step X).

use fittin_api::wire::{
    Date, DoneSet, ExerciseName, IntensityReview, IntensitySet, LeftOut, Observed, PeriodReview,
    PeriodWork, PlannedAim, QueueFilter, QueuedSet, Reps, Request, Response, ReviewQueue,
    ReviewedExercise, ReviewedOnly, ReviewedSet, SetRef, Weight, WeightUnit,
};
use serde_reflection::Tracer;

/// Enums first, as in `registry`.
pub fn trace(tracer: &mut Tracer) {
    tracer.trace_simple_type::<LeftOut>().unwrap();
    tracer.trace_simple_type::<QueueFilter>().unwrap();
}

const AT: f64 = 1_766_000_000_000.0;

fn date(day: u32) -> Date {
    Date { year: 2026, month: 12, day }
}

fn kg(value: f64) -> Weight {
    Weight { value, unit: WeightUnit::Kg }
}

fn squat() -> ExerciseName {
    ExerciseName { id: "squat".into(), name: "深蹲".into() }
}

fn observed() -> Observed {
    Observed { left: Some(2), outcome: None, standard_met: Some(true), setup: "SSB".into() }
}

fn done() -> DoneSet {
    DoneSet { weight: Some(kg(160.0)), reps: 5, rpe: Some(8.0) }
}

fn reviewed() -> ReviewedSet {
    ReviewedSet {
        exercise: squat(),
        set: SetRef { workout: "w1".into(), set: "e1s1".into(), at: AT, done: done() },
        number: 1,
        observed: observed(),
        volume: kg(800.0),
        rated: true,
        hard: true,
        timed: false,
    }
}

pub fn requests() -> Vec<(&'static str, Request)> {
    let only = |setup: Option<&str>| ReviewedOnly {
        exercise: "squat".into(),
        setup: setup.map(str::to_string),
    };
    let period =
        |only| Request::ReviewPeriod { first: date(1), last: date(28), only, offset_minutes: 540 };
    let mark = |keys, show| Request::MarkReviewed { keys, show };
    vec![
        ("review-period", period(None)),
        ("review-period-only", period(Some(only(Some("SSB"))))),
        (
            "relative-intensity",
            Request::RelativeIntensity {
                first: date(1),
                last: date(28),
                only: only(None),
                max: kg(200.0),
                at_least: 80.0,
                offset_minutes: -300,
            },
        ),
        ("review-queue", Request::ReviewQueue { show: QueueFilter::All }),
        ("mark-reviewed", mark(Some(vec!["w1/e1s1/00ff".into()]), QueueFilter::Deviations)),
        ("mark-all-reviewed", mark(None, QueueFilter::Notes)),
    ]
}

pub fn responses() -> Vec<(&'static str, Response)> {
    let work = |first, last, sets: Vec<ReviewedSet>| PeriodWork {
        first: date(first),
        last: date(last),
        workouts: sets.len() as u32,
        work_sets: sets.len() as u32,
        rated_sets: 1,
        hard_sets: 1,
        volume: kg(800.0),
        sets,
    };
    let exercise =
        ReviewedExercise { exercise: squat(), setups: vec![String::new(), "SSB".into()] };
    let review = PeriodReview {
        now: work(15, 28, vec![reviewed()]),
        before: work(1, 14, vec![]),
        exercises: vec![exercise],
    };
    let of_max = |percent, left_out: Option<LeftOut>| IntensitySet {
        set: reviewed(),
        percent,
        heavy: left_out.is_none(),
        left_out,
    };
    let intensity = IntensityReview {
        reps: 5,
        inol: Some(0.25),
        sets: vec![
            of_max(Some(80.0), None),
            of_max(None, Some(LeftOut::NoWeight)),
            of_max(Some(80.0), Some(LeftOut::NotComparable)),
            of_max(Some(80.0), Some(LeftOut::Drops)),
            of_max(Some(100.0), Some(LeftOut::AtMax)),
        ],
    };
    let queued = QueuedSet {
        key: "w1/e1s1/00ff".into(),
        workout: "w1".into(),
        at: AT,
        exercise: squat(),
        number: 1,
        planned: Some(PlannedAim { weight: Some(kg(165.0)), reps: Reps::Fixed { reps: 5 } }),
        done: Some(done()),
        observed: observed(),
        note: "慢".into(),
        deviates: true,
        timed: true,
    };
    let bare = QueuedSet { planned: None, done: None, note: String::new(), ..queued.clone() };
    let queue = ReviewQueue { sets: vec![queued, bare], all: 2, deviations: 2, notes: 1 };
    vec![
        ("period-review", Response::PeriodReview(review)),
        ("intensity-review", Response::IntensityReview(intensity)),
        (
            "intensity-review-empty",
            Response::IntensityReview(IntensityReview { reps: 0, inol: None, sets: vec![] }),
        ),
        ("review-queue", Response::ReviewQueue(queue)),
    ]
}
