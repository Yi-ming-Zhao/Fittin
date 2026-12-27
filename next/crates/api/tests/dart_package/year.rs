//! Values of the requests and answers about the plan of the year (step X).

use fittin_api::wire::{
    Date, DayOf, MovedDay, PhaseContent, PlanName, Request, Response, YearChange, YearPhase,
    YearPlan, YearPreview, YearProblem, YearSession,
};
use serde_reflection::Tracer;

/// Enums first, as in `registry`.
pub fn trace(tracer: &mut Tracer) {
    tracer.trace_simple_type::<PhaseContent>().unwrap();
    tracer.trace_simple_type::<YearChange>().unwrap();
    tracer.trace_simple_type::<DayOf>().unwrap();
    tracer.trace_simple_type::<YearProblem>().unwrap();
}

fn date(month: u32, day: u32) -> Date {
    Date { year: 2027, month, day }
}

pub fn requests() -> Vec<(&'static str, Request)> {
    let phase = || "p1".to_string();
    let preview = |change| Request::PreviewYear { change, offset_minutes: 540 };
    let add = |content| {
        preview(YearChange::AddPhase {
            id: phase(),
            name: "增肌期".into(),
            first: date(1, 4),
            content,
        })
    };
    let program = PhaseContent::Program { program: "gzclp".into(), weeks: 4, every_days: 2 };
    let recovery = YearChange::AddRecovery {
        id: "p2".into(),
        name: "Deload".into(),
        first: date(2, 1),
        days: 7,
    };
    let end = YearChange::MoveEnd { phase: phase(), to: date(1, 30) };
    vec![
        ("year-plan", Request::YearPlan { offset_minutes: -300 }),
        ("year-add-program", add(program)),
        ("year-add-days", add(PhaseContent::Days { days: 28 })),
        ("year-recovery", preview(recovery)),
        ("year-start", preview(YearChange::MoveStart { phase: phase(), to: date(1, 11) })),
        ("year-end", Request::ChangeYear { change: end, offset_minutes: 0 }),
        ("year-rename", preview(YearChange::Rename { phase: phase(), name: "Base".into() })),
        ("year-remove", preview(YearChange::Remove { phase: phase() })),
    ]
}

pub fn responses() -> Vec<(&'static str, Response)> {
    let sessions = vec![
        YearSession { date: date(1, 4), name: "Squat Focus".into() },
        YearSession { date: date(1, 6), name: "Bench Focus".into() },
    ];
    let phase = |id: &str, program: Option<PlanName>, sessions| YearPhase {
        id: id.into(),
        name: "Base".into(),
        first: date(1, 4),
        last: date(1, 30),
        days: 27,
        program,
        sessions,
        to_come: true,
        over: false,
    };
    let gzclp = PlanName { id: "gzclp".into(), name: "GZCLP".into() };
    let plan = YearPlan {
        today: date(1, 1),
        phases: vec![phase("p1", Some(gzclp), sessions), phase("p2", None, vec![])],
        unreadable: false,
    };
    let moved = |what, from, to| MovedDay { what, name: "Base".into(), from, to };
    let preview = YearPreview {
        after: plan.clone(),
        moved: vec![
            moved(DayOf::Start, None, Some(date(1, 4))),
            moved(DayOf::Session, Some(date(1, 4)), Some(date(1, 6))),
            moved(DayOf::End, Some(date(1, 30)), None),
        ],
    };
    let mut responses = vec![
        ("year-plan", Response::YearPlan(plan)),
        (
            "year-plan-unreadable",
            Response::YearPlan(YearPlan { today: date(1, 1), phases: vec![], unreadable: true }),
        ),
        ("year-preview", Response::YearPreview(preview)),
    ];
    let problems = [
        ("year-problem-name", YearProblem::Name),
        ("year-problem-overlap", YearProblem::Overlap),
        ("year-problem-past", YearProblem::Past),
        ("year-problem-number", YearProblem::Number),
        ("year-problem-unreadable", YearProblem::Unreadable),
    ];
    responses.extend(problems.map(|(name, problem)| (name, Response::YearProblem(problem))));
    responses
}
