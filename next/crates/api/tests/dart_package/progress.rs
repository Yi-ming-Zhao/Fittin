//! Values of the requests and answers about the progress (step P).

use fittin_api::wire::{
    CurrentEstimate, Date, DoneSet, EstimatedBy, ExerciseDay, ExerciseProgress, ExerciseWork,
    Formula, FormulaEstimate, Improved, LiftGroup, LiftProgress, Milestone, MonthView, Muscle,
    MuscleExercise, MuscleLoad, MuscleSets, Overview, PlanWeek, Progress, RecordKind, RepMax,
    RepRecord, Request, Response, SetRef, Stall, StrengthPoint, TopMuscle, Total, TrainedDay,
    TrainedWeek, TrainingDays, VolumeBy, VolumeWeek, WeekKind, Work, WorkSet,
};
use serde_reflection::Tracer;

use super::{kg, lbs, name};

/// Enums first, as in `registry`.
pub fn trace(tracer: &mut Tracer) {
    tracer.trace_simple_type::<EstimatedBy>().unwrap();
    tracer.trace_simple_type::<Stall>().unwrap();
    tracer.trace_simple_type::<VolumeBy>().unwrap();
    tracer.trace_simple_type::<LiftGroup>().unwrap();
}

const AT: f64 = 1_766_000_000_000.0;

fn date(month: u32, day: u32) -> Date {
    Date { year: 2026, month, day }
}

fn set(weight: f64, reps: u32) -> SetRef {
    let done = DoneSet { weight: Some(kg(weight)), reps, rpe: Some(8.5) };
    SetRef { workout: "w1".into(), set: "e1s3".into(), at: AT, done }
}

fn point(by: EstimatedBy) -> StrengthPoint {
    StrengthPoint { set: set(150.0, 3), by, e1rm: kg(170.8), three: kg(155.2), five: kg(146.4) }
}

fn lift(some: bool) -> LiftProgress {
    let chart = EstimatedBy::Chart { reps: 3, rpe: 8.5, share: 0.878 };
    let formula = EstimatedBy::Formula { formula: Formula::Wathan, reps: 5 };
    let estimate = CurrentEstimate {
        best: point(chart),
        before: some.then(|| point(EstimatedBy::Single)),
        change_30d: some.then(|| kg(-2.5)),
        sessions: 6,
        recent: some,
    };
    let stuck = Stall::Stuck { best: point(formula), since: point(chart), sessions: 5, days: 24 };
    LiftProgress {
        exercise: name("squat", "Squat"),
        sessions: 31,
        last_at: some.then_some(AT),
        estimate: some.then_some(estimate),
        single: some.then(|| set(162.5, 1)),
        heaviest: some.then(|| set(162.5, 1)),
        stall: Some(if some { stuck } else { Stall::Away { last_at: AT, days: 45 } }),
        points: vec![point(chart), point(formula)],
        singles: vec![set(155.0, 1)],
    }
}

fn milestones() -> Vec<Milestone> {
    let milestone = |kind, unread| Milestone {
        exercise: name("squat", "Squat"),
        set: set(150.0, 3),
        kind,
        gain: kg(2.5),
        days_ago: 2,
        unread,
    };
    vec![
        milestone(RecordKind::EstimatedMax { e1rm: kg(170.8), before: kg(168.0) }, true),
        milestone(RecordKind::Weight { before: lbs(325.0) }, false),
    ]
}

fn day() -> ExerciseDay {
    let sets = [(true, false), (false, true)].map(|(timed, hard)| WorkSet {
        set: "e1s3".into(),
        done: DoneSet { weight: None, reps: 45, rpe: None },
        timed,
        hard,
    });
    ExerciseDay {
        workout: "w1".into(),
        title: "Squat Focus".into(),
        at: AT,
        sets: sets.into(),
        e1rm: Some(kg(170.8)),
        volume: kg(2250.0),
        milestone: true,
    }
}

fn weeks() -> Vec<VolumeWeek> {
    let work = |volume, hard_sets| Work { volume: kg(volume), hard_sets };
    let exercise = |group| ExerciseWork {
        exercise: name("squat", "Squat"),
        group,
        work: work(4200.0, 9),
        workouts: 2,
    };
    let week = |plan, current| VolumeWeek {
        first: date(12, 21),
        last: date(12, 27),
        plan,
        current,
        workouts: vec!["w1".into(), "w2".into()],
        all: work(12_000.5, 48),
        squat: work(4200.0, 9),
        bench: work(3000.0, 12),
        deadlift: work(3600.0, 6),
        other: work(1200.5, 21),
        exercises: [LiftGroup::Squat, LiftGroup::Bench, LiftGroup::Deadlift, LiftGroup::Other]
            .map(exercise)
            .into(),
    };
    vec![
        week(None, false),
        week(Some(PlanWeek { number: 9, round: 1, kind: WeekKind::Deload }), true),
    ]
}

pub fn requests() -> Vec<(&'static str, Request)> {
    let offset_minutes = 540;
    vec![
        ("progress", Request::Progress { offset_minutes }),
        (
            "exercise-progress",
            Request::ExerciseProgress { exercise: "squat".into(), offset_minutes: -300 },
        ),
        ("milestone-feed", Request::MilestoneFeed { offset_minutes }),
        ("milestones-seen", Request::MilestonesSeen { offset_minutes }),
        ("volume", Request::Volume { by: VolumeBy::Week, offset_minutes }),
        ("volume-plan", Request::Volume { by: VolumeBy::PlanWeek, offset_minutes }),
        ("muscle-load", Request::MuscleLoad { days: 28, offset_minutes }),
        (
            "work-sets",
            Request::WorkSets {
                exercise: "squat".into(),
                workouts: vec!["w1".into(), "w2".into()],
            },
        ),
        ("training-days", Request::TrainingDays { offset_minutes }),
        (
            "workouts-between",
            Request::WorkoutsBetween { first: date(12, 21), last: date(12, 27), offset_minutes },
        ),
    ]
}

pub fn responses() -> Vec<(&'static str, Response)> {
    let total = |change_30d| Total { total: kg(508.0), change_30d };
    let overview = |some: bool| Overview {
        workouts: 34,
        workouts_30d: 15,
        trained_days_30d: 14,
        volume_30d: kg(96_000.5),
        workouts_week: 3,
        hard_sets_week: 41,
        volume_week: kg(18_000.0),
        most_improved: some
            .then(|| Improved { exercise: name("squat", "Squat"), change_30d: kg(10.0) }),
        top_muscle: some.then_some(TopMuscle { muscle: Muscle::Quadriceps, sets: 14.5 }),
    };
    let formulas = [Formula::Epley, Formula::Brzycki]
        .map(|formula| FormulaEstimate { formula, e1rm: kg(170.0) });
    let week = TrainedWeek { first: date(12, 21), trained_days: 3, workouts: 4 };
    vec![
        (
            "progress",
            Response::Progress(Progress {
                lifts: vec![lift(true)],
                others: vec![lift(false)],
                estimated_total: Some(total(Some(kg(23.5)))),
                lifted_total: Some(total(None)),
                milestones: milestones(),
                unread: 2,
                overview: overview(true),
            }),
        ),
        (
            "progress-empty",
            Response::Progress(Progress {
                lifts: vec![],
                others: vec![],
                estimated_total: None,
                lifted_total: None,
                milestones: vec![],
                unread: 0,
                overview: overview(false),
            }),
        ),
        (
            "exercise-progress",
            Response::ExerciseProgress(ExerciseProgress {
                lift: lift(true),
                best: Some(point(EstimatedBy::Single)),
                records: vec![RepRecord { reps: 3, set: set(150.0, 3), covered: true }],
                rep_maxes: vec![RepMax { reps: 5, weight: kg(146.4) }],
                formulas: formulas.into(),
                milestones: milestones(),
                history: vec![day()],
            }),
        ),
        ("milestone-feed", Response::MilestoneFeed(milestones())),
        ("volume", Response::Volume(weeks())),
        (
            "muscle-load",
            Response::MuscleLoad(MuscleLoad {
                first: date(12, 21),
                last: date(12, 27),
                hard_sets: 48,
                unknown: 3,
                workouts: vec!["w1".into()],
                muscles: vec![MuscleSets {
                    muscle: Muscle::Chest,
                    sets: 12.5,
                    sets_a_week: 12.5,
                    share: 1.0,
                    exercises: vec![MuscleExercise {
                        exercise: name("bench_press", "Bench Press"),
                        main: true,
                        hard_sets: 9,
                        sets: 9.0,
                    }],
                }],
            }),
        ),
        ("work-sets", Response::WorkSets(vec![day()])),
        (
            "training-days",
            Response::TrainingDays(TrainingDays {
                today: date(12, 27),
                days: vec![TrainedDay {
                    date: date(12, 26),
                    workouts: 1,
                    volume: kg(6000.0),
                    shade: 0.75,
                }],
                weeks: vec![week],
                plan_weeks: vec![week],
                months: vec![MonthView {
                    year: 2026,
                    month: 12,
                    sessions: 12,
                    volume: kg(96_000.5),
                }],
            }),
        ),
    ]
}
