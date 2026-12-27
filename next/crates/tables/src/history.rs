use fittin_core::{Rpe, Weight, WeightUnit};

use crate::columns::{Columns, Field, header_unit, normal, unit};
use crate::date::{DateOrder, LocalTime, read_date, read_time};

/// The most rows of all tables together.
pub const MAX_ROWS: usize = 100_000;
/// The most sets of all tables together.
pub const MAX_SETS: usize = 150_000;
/// The most sets one row can stand for, and the highest number of a set.
const MAX_SETS_OF_ROW: u32 = 100;
const MAX_SET_NUMBER: u32 = 10_000;
const MAX_REPS: u32 = 999;
const MAX_SECONDS: u32 = 3600;
const MAX_LEFT: u32 = 99;
const MAX_KG: f64 = 2000.0;

/// Rows of cells, the first of them the header.
#[derive(Debug, Clone, PartialEq, Eq, Default)]
pub struct Table {
    pub rows: Vec<Vec<String>>,
    /// Its dates that are numbers count from 1904.
    pub from_1904: bool,
}

/// What the lifter says about a table.
#[derive(Debug, Clone, PartialEq, Eq, Default)]
pub struct Options {
    /// In place of the column that the header names.
    pub columns: Vec<(Field, usize)>,
    pub order: DateOrder,
    /// Of weights without a unit.
    pub unit: Option<WeightUnit>,
}

/// A workout from a table. Its rows are those with the same id, or without one the same
/// time and name.
#[derive(Debug, Clone, PartialEq)]
pub struct TableWorkout {
    pub at: LocalTime,
    pub name: String,
    /// In the app that wrote the table; empty when it does not say.
    pub id: String,
    pub exercises: Vec<TableExercise>,
}

#[derive(Debug, Clone, PartialEq)]
pub struct TableExercise {
    /// As written. Unknown names are kept.
    pub name: String,
    /// In the app that wrote the table.
    pub id: String,
    pub sets: Vec<TableSet>,
}

/// How much was done in a set.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Amount {
    Reps(u32),
    Seconds(u32),
}

#[derive(Debug, Clone, PartialEq)]
pub struct TableSet {
    /// Warm-ups and work sets are counted apart.
    pub number: u32,
    /// `None` when the cell is empty: a set without a weight.
    pub weight: Option<Weight>,
    pub amount: Amount,
    pub rpe: Option<Rpe>,
    pub left: Option<u32>,
    pub warm_up: bool,
    pub status: Status,
    pub note: String,
    pub setup: String,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub enum Status {
    #[default]
    Done,
    Skipped,
    Open,
}

/// Something in a table that cannot be read.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Issue {
    /// Counted from 1, with the header as the first.
    pub row: usize,
    pub wrong: Wrong,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Wrong {
    /// No column has this, or more than one could.
    Column(Field),
    /// The value of this column. A date that can be read in two ways is one of them.
    Value(Field),
    /// Neither the header, the row nor the lifter says the unit, or they say two.
    Unit,
    /// The rows of one workout do not have the same time and name.
    OtherWorkout,
    /// The exercise has a set with this number already.
    SameSet,
    TooMany,
}

/// The workouts of a table, in the order of the table. Every issue, and then no workouts.
pub fn read(table: &Table, options: &Options) -> Result<Vec<TableWorkout>, Vec<Issue>> {
    let Some((header, rows)) = table.rows.split_first() else { return Ok(Vec::new()) };
    if rows.len() > MAX_ROWS {
        return Err(vec![Issue { row: 1, wrong: Wrong::TooMany }]);
    }
    let columns = Columns::of(header, &options.columns);
    let missing = columns.missing();
    if !missing.is_empty() {
        let issues = missing.into_iter().map(Wrong::Column);
        return Err(issues.map(|wrong| Issue { row: 1, wrong }).collect());
    }
    let units = Units::of(header, &columns, options);
    let mut reader = Reader { table, options, columns, units, found: Vec::new(), sets: 0 };
    let mut issues = Vec::new();
    for (row, cells) in rows.iter().enumerate() {
        if let Err(wrong) = reader.row(cells) {
            issues.push(Issue { row: row + 2, wrong });
            if wrong_for_all(&issues) {
                break;
            }
        }
    }
    if issues.is_empty() { Ok(reader.workouts()) } else { Err(issues) }
}

/// After too many sets every further row would say so.
fn wrong_for_all(issues: &[Issue]) -> bool {
    issues.last().is_some_and(|issue| issue.wrong == Wrong::TooMany)
}

/// Who says the unit of a weight.
pub(crate) struct Units {
    header: Option<WeightUnit>,
    lifter: Option<WeightUnit>,
}

impl Units {
    pub(crate) fn of(header: &[String], columns: &Columns, options: &Options) -> Self {
        let weight = columns.get(Field::Weight);
        Self { header: weight.and_then(|at| header_unit(&header[at])), lifter: options.unit }
    }

    /// What the row says goes before the lifter's word for the table.
    pub(crate) fn of_row(&self, cell: &str) -> Result<WeightUnit, Wrong> {
        let said = if cell.is_empty() { None } else { Some(unit(cell).ok_or(Wrong::Unit)?) };
        match (self.header, said) {
            (Some(header), Some(said)) if header != said => Err(Wrong::Unit),
            (header, said) => said.or(header).or(self.lifter).ok_or(Wrong::Unit),
        }
    }
}

struct Reader<'t> {
    table: &'t Table,
    options: &'t Options,
    columns: Columns,
    units: Units,
    found: Vec<TableWorkout>,
    sets: usize,
}

impl Reader<'_> {
    fn row(&mut self, cells: &[String]) -> Result<(), Wrong> {
        let cell = |field: Field| self.columns.cell(cells, field);
        let value = |field: Field| move |()| Wrong::Value(field);
        let mut at = read_date(cell(Field::Date), self.options.order, self.table.from_1904)
            .map_err(|_| Wrong::Value(Field::Date))?;
        if at.time.is_none() && !cell(Field::Time).is_empty() {
            let time = read_time(cell(Field::Time)).map_err(|_| Wrong::Value(Field::Time))?;
            at.time = Some(time);
        }
        let name = cell(Field::Exercise);
        if name.is_empty() {
            return Err(Wrong::Value(Field::Exercise));
        }
        let weight = match cell(Field::Weight) {
            "" => None,
            text => {
                let weight = weight(text, self.units.of_row(cell(Field::Unit))?);
                Some(weight.ok_or(Wrong::Value(Field::Weight))?)
            }
        };
        let whole = |field: Field, least: u32, most: u32| -> Result<Option<u32>, Wrong> {
            let text = cell(field);
            if text.is_empty() {
                return Ok(None);
            }
            let number = text.parse().ok().filter(|number| (least..=most).contains(number));
            number.map(Some).ok_or(Wrong::Value(field))
        };
        let reps = whole(Field::Reps, 0, MAX_REPS)?.map(Amount::Reps);
        let seconds = whole(Field::Seconds, 0, MAX_SECONDS)?.map(Amount::Seconds);
        let amount = reps.or(seconds).ok_or(Wrong::Value(Field::Reps))?;
        let count = whole(Field::Sets, 1, MAX_SETS_OF_ROW)?.unwrap_or(1);
        let first = whole(Field::Set, 1, MAX_SET_NUMBER)?;
        let set = TableSet {
            number: 0,
            weight,
            amount,
            rpe: rpe(cell(Field::Rpe)).map_err(value(Field::Rpe))?,
            left: whole(Field::Left, 0, MAX_LEFT)?,
            warm_up: warm_up(cell(Field::Role)).map_err(value(Field::Role))?,
            status: status(cell(Field::Status)).map_err(value(Field::Status))?,
            note: cell(Field::Note).to_string(),
            setup: cell(Field::Setup).to_string(),
        };
        self.sets += count as usize;
        if self.sets > MAX_SETS {
            return Err(Wrong::TooMany);
        }
        let workout = (at, cell(Field::Workout).to_string(), cell(Field::WorkoutId).to_string());
        let exercise = (name.to_string(), cell(Field::ExerciseId).to_string());
        self.add(workout, exercise, set, first, count)
    }

    fn add(
        &mut self,
        (at, name, id): (LocalTime, String, String),
        (exercise, exercise_id): (String, String),
        set: TableSet,
        first: Option<u32>,
        count: u32,
    ) -> Result<(), Wrong> {
        let known = self.found.iter().rposition(|workout| {
            workout.id == id && (!id.is_empty() || (workout.at, &workout.name) == (at, &name))
        });
        let workout = match known {
            Some(index) => &mut self.found[index],
            None => {
                self.found.push(TableWorkout { at, name: name.clone(), id, exercises: Vec::new() });
                self.found.last_mut().expect("just added")
            }
        };
        if (workout.at, &workout.name) != (at, &name) {
            return Err(Wrong::OtherWorkout);
        }
        // Machines with the same name and another id or unit are not one exercise.
        let unit = |set: &TableSet| set.weight.map(Weight::unit);
        let same = |known: &TableExercise| {
            let other = known.sets.iter().find_map(unit);
            let one_unit = unit(&set).zip(other).is_none_or(|(one, other)| one == other);
            known.name == exercise && known.id == exercise_id && one_unit
        };
        let index = workout.exercises.iter().position(same).unwrap_or_else(|| {
            let sets = Vec::new();
            workout.exercises.push(TableExercise { name: exercise, id: exercise_id, sets });
            workout.exercises.len() - 1
        });
        let sets = &mut workout.exercises[index].sets;
        let alike = |other: &&TableSet| other.warm_up == set.warm_up;
        let next = sets.iter().filter(alike).map(|set| set.number).max().unwrap_or(0) + 1;
        let first = first.unwrap_or(next);
        for number in first..first + count {
            if sets.iter().filter(alike).any(|set| set.number == number) {
                return Err(Wrong::SameSet);
            }
            sets.push(TableSet { number, ..set.clone() });
        }
        Ok(())
    }

    fn workouts(mut self) -> Vec<TableWorkout> {
        for exercise in self.found.iter_mut().flat_map(|workout| &mut workout.exercises) {
            exercise.sets.sort_by_key(|set| (!set.warm_up, set.number));
        }
        self.found
    }
}

/// A number with a point or a comma before its decimals.
fn decimal(text: &str) -> Option<f64> {
    let text = text.replace(',', ".");
    let digits = text.bytes().all(|b| b.is_ascii_digit() || b == b'.');
    digits.then(|| text.parse().ok()).flatten()
}

pub(crate) fn weight(text: &str, unit: WeightUnit) -> Option<Weight> {
    let weight = Weight::new(decimal(text)?, unit)?;
    (weight.mass().in_unit(WeightUnit::Kg) <= MAX_KG).then_some(weight)
}

/// Some apps write 0 for a set without an RPE. One that is not a whole or half number is
/// not moved to a neighbour.
pub(crate) fn rpe(text: &str) -> Result<Option<Rpe>, ()> {
    match decimal(text) {
        Some(0.0) => Ok(None),
        Some(value) => Rpe::new(value).map(Some).ok_or(()),
        None if text.is_empty() => Ok(None),
        None => Err(()),
    }
}

fn status(text: &str) -> Result<Status, ()> {
    match normal(text).as_str() {
        "" | "done" | "completed" | "完成" => Ok(Status::Done),
        "skipped" | "跳过" => Ok(Status::Skipped),
        "pending" | "待做" => Ok(Status::Open),
        _ => Err(()),
    }
}

pub(crate) fn warm_up(text: &str) -> Result<bool, ()> {
    match normal(text).as_str() {
        "warmup" | "warm-up" | "warm up" | "热身" => Ok(true),
        "" | "working" | "work" | "straight" | "top" | "backoff" | "back-off" | "amrap"
        | "正式" | "正式组" => Ok(false),
        _ => Err(()),
    }
}
