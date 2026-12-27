use fittin_core::{Rpe, Weight};

use crate::columns::{Columns, Field};
use crate::history::{Issue, Options, Table, Units, Wrong, rpe, warm_up, weight};

/// The most rows of a plan, as in 1.7.
pub const MAX_PLAN_ROWS: usize = 500;
/// Without these a row plans nothing. The cell of a weight may be empty, but a table without
/// such a column more likely calls it something that is not known.
const REQUIRED: [Field; 4] = [Field::Exercise, Field::Sets, Field::Reps, Field::Weight];
const MAX_SETS: u32 = 99;
const MAX_REPS: u32 = 999;
const MAX_SECONDS: u32 = 3600;

/// A day of a plan: the rows with the same name in the column of the workout, or all of them
/// without such a column.
#[derive(Debug, Clone, PartialEq)]
pub struct PlanDay {
    pub name: String,
    pub rows: Vec<PlanRow>,
}

/// Equal sets of an exercise.
#[derive(Debug, Clone, PartialEq)]
pub struct PlanRow {
    /// As written. Unknown names are kept.
    pub exercise: String,
    pub exercise_id: String,
    pub sets: u32,
    pub amount: PlanAmount,
    /// `None`: the lifter chooses it.
    pub weight: Option<Weight>,
    pub rpe: Option<Rpe>,
    pub warm_up: bool,
    pub rest_seconds: Option<u32>,
    pub note: String,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum PlanAmount {
    /// `5`, or `8-12`.
    Reps {
        min: u32,
        max: u32,
    },
    /// `5+`: as many as possible.
    AtLeast(u32),
    Seconds(u32),
}

/// The days of a plan, in the order of the table. Every issue, and then no days.
pub fn read_plan(table: &Table, options: &Options) -> Result<Vec<PlanDay>, Vec<Issue>> {
    let Some((header, rows)) = table.rows.split_first() else { return Ok(Vec::new()) };
    if rows.len() > MAX_PLAN_ROWS {
        return Err(vec![Issue { row: 1, wrong: Wrong::TooMany }]);
    }
    let columns = Columns::of(header, &options.columns);
    let missing = columns.missing_of(&REQUIRED);
    if !missing.is_empty() {
        let issues = missing.into_iter().map(Wrong::Column);
        return Err(issues.map(|wrong| Issue { row: 1, wrong }).collect());
    }
    let units = Units::of(header, &columns, options);
    let mut days: Vec<PlanDay> = Vec::new();
    let mut issues = Vec::new();
    for (index, cells) in rows.iter().enumerate() {
        let day = columns.cell(cells, Field::Workout);
        match read_row(cells, &columns, &units) {
            Ok(row) => match days.iter_mut().find(|known| known.name == day) {
                Some(known) => known.rows.push(row),
                None => days.push(PlanDay { name: day.to_string(), rows: vec![row] }),
            },
            Err(wrong) => issues.push(Issue { row: index + 2, wrong }),
        }
    }
    if issues.is_empty() { Ok(days) } else { Err(issues) }
}

fn read_row(cells: &[String], columns: &Columns, units: &Units) -> Result<PlanRow, Wrong> {
    let cell = |field: Field| columns.cell(cells, field);
    let exercise = cell(Field::Exercise);
    if exercise.is_empty() {
        return Err(Wrong::Value(Field::Exercise));
    }
    let weight = match cell(Field::Weight) {
        "" => None,
        text => {
            let weight = weight(text, units.of_row(cell(Field::Unit))?);
            Some(weight.ok_or(Wrong::Value(Field::Weight))?)
        }
    };
    let rest_seconds = match cell(Field::Rest) {
        "" => None,
        text => Some(whole(text, 0, MAX_SECONDS).ok_or(Wrong::Value(Field::Rest))?),
    };
    Ok(PlanRow {
        exercise: exercise.to_string(),
        exercise_id: cell(Field::ExerciseId).to_string(),
        sets: whole(cell(Field::Sets), 1, MAX_SETS).ok_or(Wrong::Value(Field::Sets))?,
        amount: amount(cell(Field::Reps), cell(Field::Seconds))?,
        weight,
        rpe: rpe(cell(Field::Rpe)).map_err(|()| Wrong::Value(Field::Rpe))?,
        warm_up: warm_up(cell(Field::Role)).map_err(|()| Wrong::Value(Field::Role))?,
        rest_seconds,
        note: cell(Field::Note).to_string(),
    })
}

fn amount(reps: &str, seconds: &str) -> Result<PlanAmount, Wrong> {
    if reps.is_empty() && !seconds.is_empty() {
        let seconds = whole(seconds, 1, MAX_SECONDS).ok_or(Wrong::Value(Field::Seconds))?;
        return Ok(PlanAmount::Seconds(seconds));
    }
    let count = |text: &str| whole(text, 1, MAX_REPS);
    let amount = if let Some(least) = reps.strip_suffix('+') {
        count(least).map(PlanAmount::AtLeast)
    } else {
        let (min, max) = reps.split_once(['-', '–']).unwrap_or((reps, reps));
        let range = count(min).zip(count(max)).filter(|(min, max)| min <= max);
        range.map(|(min, max)| PlanAmount::Reps { min, max })
    };
    amount.ok_or(Wrong::Value(Field::Reps))
}

fn whole(text: &str, least: u32, most: u32) -> Option<u32> {
    text.trim().parse().ok().filter(|number| (least..=most).contains(number))
}
