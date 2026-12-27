//! Values of the requests and answers about old workouts and plans from tables (step X).

use fittin_api::wire::{
    Date, DateOrder, DayForm, DayPlace, EditText, HistoryPreview, HistoryTable, PlanTable, Request,
    Response, TableCheck, TableColumn, TableContent, TableField, TableIssue, TableProblem,
    WeightUnit, WorkoutCard,
};
use serde_reflection::Tracer;

const FIELDS: [TableField; 19] = [
    TableField::Date,
    TableField::Time,
    TableField::Workout,
    TableField::WorkoutId,
    TableField::Exercise,
    TableField::ExerciseId,
    TableField::Weight,
    TableField::Unit,
    TableField::Reps,
    TableField::Seconds,
    TableField::Sets,
    TableField::Set,
    TableField::Rpe,
    TableField::Left,
    TableField::Note,
    TableField::Status,
    TableField::Role,
    TableField::Setup,
    TableField::Rest,
];

/// Enums first, as in `registry`.
pub fn trace(tracer: &mut Tracer) {
    tracer.trace_simple_type::<TableField>().unwrap();
    tracer.trace_simple_type::<DateOrder>().unwrap();
    tracer.trace_simple_type::<TableContent>().unwrap();
    tracer.trace_simple_type::<TableProblem>().unwrap();
}

fn row(cells: &[&str]) -> Vec<String> {
    cells.iter().map(|cell| cell.to_string()).collect()
}

fn columns() -> Vec<TableColumn> {
    let columns = FIELDS.into_iter().zip(0..);
    columns.map(|(field, column)| TableColumn { field, column }).collect()
}

pub fn requests() -> Vec<(&'static str, Request)> {
    let text = |order| HistoryTable {
        name: "old.csv".into(),
        content: TableContent::Text {
            text: "日期,exercise,kg,reps\n2025-12-31,Squat,100,5".into(),
        },
        order,
        unit: None,
        columns: vec![],
    };
    let cells = HistoryTable {
        name: "old.xlsx · 2024".into(),
        content: TableContent::Cells {
            rows: vec![
                row(&["Date", "Lift", "Load", "Reps"]),
                row(&["45292", "Squat", "225", "5"]),
            ],
            from_1904: false,
        },
        order: DateOrder::MonthFirst,
        unit: Some(WeightUnit::Lbs),
        columns: vec![TableColumn { field: TableField::Exercise, column: 1 }],
    };
    let tables = vec![text(DateOrder::Clear), text(DateOrder::DayFirst), cells];
    vec![
        (
            "preview-history",
            Request::PreviewHistory { tables: tables.clone(), offset_minutes: 540 },
        ),
        ("read-plan-table", Request::ReadPlanTable { table: tables[2].clone() }),
        ("import-history", Request::ImportHistory { tables, offset_minutes: -480 }),
        ("program-page", Request::ProgramPage { id: "user-program:1".into() }),
        (
            "day-event",
            Request::DayEvent {
                id: "user-program:1".into(),
                at: DayPlace { round: 1, block: 0, week: 3, day: 2 },
                date: Date { year: 2026, month: 12, day: 31 },
            },
        ),
    ]
}

pub fn responses(card: WorkoutCard) -> Vec<(&'static str, Response)> {
    let fields = FIELDS.into_iter();
    let mut problems: Vec<TableProblem> =
        fields.clone().map(|field| TableProblem::Value { field }).collect();
    problems.extend([
        TableProblem::Column { field: TableField::Reps },
        TableProblem::Unit,
        TableProblem::OtherWorkout,
        TableProblem::SameSet,
        TableProblem::TooMany,
        TableProblem::Unclosed,
    ]);
    let issues = problems.into_iter().zip(2..);
    let issues =
        issues.map(|(problem, at)| TableIssue { row: at, cells: row(&["x", ""]), problem });
    let check = TableCheck {
        name: "old.csv".into(),
        header: row(&["日期", "exercise", "kg", "reps"]),
        columns: columns(),
        issues: issues.collect(),
        issue_count: 31,
    };
    let found = HistoryPreview {
        tables: vec![TableCheck { issues: vec![], issue_count: 0, ..check.clone() }],
        added: vec![card.clone()],
        same: 12,
        kept: vec![card],
        unknown: vec!["Zercher Hold".into()],
    };
    let name = |text: &str| EditText { text: text.into(), saved: Default::default() };
    let plan = PlanTable {
        check: check.clone(),
        days: vec![DayForm { name: name("Legs"), minutes: None, slots: vec![] }],
        unknown: vec!["Sled push".into()],
    };
    let refused = HistoryPreview {
        tables: vec![check],
        added: vec![],
        same: 0,
        kept: vec![],
        unknown: vec![],
    };
    vec![
        ("history-preview", Response::HistoryPreview(found)),
        ("history-preview-issues", Response::HistoryPreview(refused)),
        ("plan-table", Response::PlanTable(plan)),
    ]
}
