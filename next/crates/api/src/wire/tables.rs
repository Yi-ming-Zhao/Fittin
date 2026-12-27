//! Old workouts and plans from tables: CSV, tab-separated text or the cells of a spreadsheet.

use serde::{Deserialize, Serialize};

use super::{DayForm, WeightUnit, WorkoutCard};

/// A table with the names of its columns in the first row, and what the lifter says about
/// it.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct HistoryTable {
    /// The file, and the sheet when it has more than one. Comes back with the answer.
    pub name: String,
    pub content: TableContent,
    /// How its dates are written.
    pub order: DateOrder,
    /// Of weights without a unit.
    pub unit: Option<WeightUnit>,
    /// Columns the lifter chose in place of the ones the core finds.
    pub columns: Vec<TableColumn>,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub enum TableContent {
    /// The text of a CSV or TSV file, or what was copied from a spreadsheet.
    Text { text: String },
    /// The cells of a sheet, each as its raw text: a date is a number there. `from_1904` is
    /// the setting `date1904` of the workbook.
    Cells { rows: Vec<Vec<String>>, from_1904: bool },
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum DateOrder {
    /// Only dates that can be read in one way: 2025-12-31, 31/12/2025.
    Clear,
    DayFirst,
    MonthFirst,
}

/// What a column holds. The place counts from 0.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq)]
pub struct TableColumn {
    pub field: TableField,
    pub column: u32,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum TableField {
    /// With or without the time of day.
    Date,
    Time,
    Workout,
    WorkoutId,
    Exercise,
    ExerciseId,
    Weight,
    Unit,
    Reps,
    /// In place of reps, for a set that is held.
    Seconds,
    Sets,
    Set,
    Rpe,
    Left,
    Note,
    Status,
    Role,
    Setup,
    /// The seconds between the sets, for a plan.
    Rest,
}

/// A plan from a table. The columns of an exercise, sets, reps and a weight are needed; the
/// cells of the weight can be empty. Nothing is saved: the app puts the days into the form of
/// a program, or their exercises into a day of it.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct PlanTable {
    pub check: TableCheck,
    /// One for each name in the column of the workout, or a single one. Empty while the
    /// table has an issue.
    pub days: Vec<DayForm>,
    /// Exercises the library does not know. They keep their names.
    pub unknown: Vec<String>,
}

/// What some tables have. After an import: what was done with it.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct HistoryPreview {
    /// The tables in the order they were sent. While one has issues, nothing is imported.
    pub tables: Vec<TableCheck>,
    /// The workouts that are not there yet, oldest first.
    pub added: Vec<WorkoutCard>,
    /// How many are there already, exactly like this.
    pub same: u32,
    /// Those that are there already and are not the same, or were deleted, or began in the
    /// same minute as another workout. What is there is left as it is.
    pub kept: Vec<WorkoutCard>,
    /// Exercises the library does not know. They keep their names.
    pub unknown: Vec<String>,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct TableCheck {
    pub name: String,
    /// The names of its columns.
    pub header: Vec<String>,
    /// What each column was taken for. The rest is not read.
    pub columns: Vec<TableColumn>,
    /// The first 20, and how many there are.
    pub issues: Vec<TableIssue>,
    pub issue_count: u32,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct TableIssue {
    /// Counted from 1, the row with the names of the columns.
    pub row: u32,
    /// The cells of that row.
    pub cells: Vec<String>,
    pub problem: TableProblem,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub enum TableProblem {
    /// No column has this, or more than one could: the lifter chooses.
    Column { field: TableField },
    /// The value cannot be read. A date that can be read in two ways is one of them.
    Value { field: TableField },
    /// The unit of the weight is not known, or two are given.
    Unit,
    /// The rows of one workout have different times or names.
    OtherWorkout,
    /// The exercise has a set with this number already.
    SameSet,
    /// More than 100,000 rows or 150,000 sets, or 500 rows of a plan: import it in parts.
    TooMany,
    /// A quotation mark is never closed.
    Unclosed,
}
