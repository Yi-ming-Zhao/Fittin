//! `fittin-tables`: old workouts and plans from tables, as 1.7 reads them
//! (`lib/src/domain/history_table.dart` and `plan_table.dart` at v1.7.1).
//!
//! * [`cells`] takes CSV or tab-separated text apart. A spreadsheet arrives as cells already.
//! * [`Columns`] says which column is what: guessed from the header, or chosen by the lifter.
//! * [`read`] turns the rows into [`TableWorkout`]s, each value checked. Nothing is guessed that
//!   could be wrong without anyone seeing it: a day like 03/04/2025 and a weight without a
//!   unit need the lifter's word. What cannot be read is an [`Issue`] with its row, and a
//!   table with an issue gives no workouts at all.
//!
//! [`read_plan`] reads a table of what is to be trained in the same way.
//!
//! Nothing here reads files or knows what is stored already.

mod columns;
mod date;
mod history;
mod plan;
mod text;

pub use columns::{Columns, Field, header_unit};
pub use date::{DateOrder, LocalTime, NotADate, read_date, read_time};
pub use history::{
    Amount, Issue, MAX_ROWS, MAX_SETS, Options, Status, Table, TableExercise, TableSet,
    TableWorkout, Wrong, read,
};
pub use plan::{MAX_PLAN_ROWS, PlanAmount, PlanDay, PlanRow, read_plan};
pub use text::{Unclosed, cells};
