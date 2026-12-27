//! Importing old workouts from tables.
//!
//! The same table can be imported again and again: a workout gets its id from what the table
//! says about it, so it is found the next time. What is there already is never written over,
//! and neither is what the lifter deleted.

use std::collections::BTreeSet;

use fittin_engine::run::{Performed, PlannedCopy};
use fittin_library::Library;
use fittin_plan::program::{Reps, Role};
use fittin_session::{Aim, Change, Command, Entry, Observed, Record, Set, Start, added};
use fittin_tables::{
    self as tables, Amount, Columns, Issue, LocalTime, Options, Status, Table, TableExercise,
    TableSet, TableWorkout, Wrong, cells,
};

use crate::Core;
use crate::exercises::chosen;
use crate::numbers::offset_ms;
use crate::wire::{
    DateOrder, ExerciseName, Failure, HistoryPreview, HistoryTable, TableCheck, TableColumn,
    TableContent, TableIssue, TableProblem,
};
use crate::workout::card_of;

/// How many issues of a table are shown.
const SHOWN_ISSUES: usize = 20;
const HOUR_MS: i64 = 3_600_000;
/// When only the day is known. Noon stays on that day also when the clocks change.
const NOON: i64 = 12 * HOUR_MS;

/// Where an imported workout stands next to what is there.
struct Sorted {
    new: Vec<Record>,
    same: u32,
    kept: Vec<Record>,
}

impl Core {
    pub(crate) fn preview_history(
        &self,
        tables: &[HistoryTable],
        offset_minutes: i32,
    ) -> Result<HistoryPreview, Failure> {
        Ok(self.sorted_history(tables, offset_minutes)?.0)
    }

    /// Saves the new workouts, all or none, and answers with what was done.
    pub(crate) fn import_history(
        &mut self,
        tables: &[HistoryTable],
        offset_minutes: i32,
    ) -> Result<HistoryPreview, Failure> {
        let (preview, sorted) = self.sorted_history(tables, offset_minutes)?;
        self.store.add_workouts(&sorted.new)?;
        Ok(preview)
    }

    fn sorted_history(
        &self,
        sent: &[HistoryTable],
        offset_minutes: i32,
    ) -> Result<(HistoryPreview, Sorted), Failure> {
        let offset = offset_ms(offset_minutes)?;
        let shown = self.shown()?;
        let mut checks = Vec::new();
        let mut workouts = Vec::new();
        for table in sent {
            let (check, found) = read(table, tables::read);
            checks.push(check);
            workouts.extend(found);
        }
        // Of those that are there now, not of those in the tables.
        let rows = self.store.finished_workouts()?;
        let minutes: BTreeSet<i64> = rows.iter().map(|row| minute(row.started_at_ms)).collect();
        let mut unknown = BTreeSet::new();
        let mut sorted = Sorted { new: Vec::new(), same: 0, kept: Vec::new() };
        // Never half of what was sent.
        if checks.iter().any(|check| check.issue_count > 0) {
            workouts.clear();
        }
        for workout in &workouts {
            for exercise in &workout.exercises {
                if shown.library.find(&exercise.id, [exercise.name.as_str()].into_iter()).is_none()
                {
                    unknown.insert(exercise.name.clone());
                }
            }
            let record = record(workout, &shown.library, offset)?;
            self.sort(record, workout, &minutes, &mut sorted)?;
        }
        sorted.new.sort_by(|a, b| (a.start.at, &a.id).cmp(&(b.start.at, &b.id)));
        let cards = |records: &[Record]| -> Vec<_> {
            records.iter().map(|record| card_of(&record.workout(), None, &shown)).collect()
        };
        let preview = HistoryPreview {
            tables: checks,
            added: cards(&sorted.new),
            same: sorted.same,
            kept: cards(&sorted.kept),
            unknown: unknown.into_iter().collect(),
        };
        Ok((preview, sorted))
    }

    fn sort(
        &self,
        record: Record,
        workout: &TableWorkout,
        minutes: &BTreeSet<i64>,
        sorted: &mut Sorted,
    ) -> Result<(), Failure> {
        let there = match sorted.new.iter().find(|known| known.id == record.id) {
            Some(twice) => Some(twice.clone()),
            None => self.store.workout(&record.id)?,
        };
        let same =
            |there: Record| there.start == record.start && there.workout().discarded_at.is_none();
        if there.is_some_and(same) {
            sorted.same += 1;
        } else if self.store.has_workout_id(&record.id)?
            || sorted.new.iter().any(|known| known.id == record.id)
            // The table came from this app: the workout is there itself.
            || !workout.id.is_empty() && self.store.has_workout_id(&workout.id)?
            || workout.at.time.is_some() && minutes.contains(&minute(record.start.at))
        {
            sorted.kept.push(record);
        } else {
            sorted.new.push(record);
        }
        Ok(())
    }
}

/// What is found in a table, and what is said about it. With an issue nothing is found.
pub(crate) fn read<T>(
    sent: &HistoryTable,
    reader: impl Fn(&Table, &Options) -> Result<Vec<T>, Vec<Issue>>,
) -> (TableCheck, Vec<T>) {
    let mut check = TableCheck {
        name: sent.name.clone(),
        header: Vec::new(),
        columns: Vec::new(),
        issues: Vec::new(),
        issue_count: 0,
    };
    let table = match &sent.content {
        TableContent::Cells { rows, from_1904 } => {
            Table { rows: rows.clone(), from_1904: *from_1904 }
        }
        TableContent::Text { text } => match cells(text) {
            Ok(rows) => Table { rows, from_1904: false },
            Err(tables::Unclosed) => {
                let problem = TableProblem::Unclosed;
                check.issues = vec![TableIssue { row: 1, cells: Vec::new(), problem }];
                check.issue_count = 1;
                return (check, Vec::new());
            }
        },
    };
    let chosen = sent.columns.iter().map(|one| (one.field.into(), one.column as usize)).collect();
    let options = Options {
        columns: chosen,
        order: match sent.order {
            DateOrder::Clear => tables::DateOrder::YearFirst,
            DateOrder::DayFirst => tables::DateOrder::DayFirst,
            DateOrder::MonthFirst => tables::DateOrder::MonthFirst,
        },
        unit: sent.unit.map(crate::convert::core_unit),
    };
    check.header = table.rows.first().cloned().unwrap_or_default();
    check.columns = Columns::of(&check.header, &options.columns)
        .iter()
        .map(|(field, column)| TableColumn { field: field.into(), column: column as u32 })
        .collect();
    match reader(&table, &options) {
        Ok(found) => (check, found),
        Err(issues) => {
            check.issue_count = issues.len() as u32;
            let issues = issues.into_iter().take(SHOWN_ISSUES);
            check.issues = issues.map(|issue| table_issue(issue, &table)).collect();
            (check, Vec::new())
        }
    }
}

fn table_issue(issue: Issue, table: &Table) -> TableIssue {
    TableIssue {
        row: issue.row as u32,
        cells: table.rows.get(issue.row - 1).cloned().unwrap_or_default(),
        problem: match issue.wrong {
            Wrong::Column(field) => TableProblem::Column { field: field.into() },
            Wrong::Value(field) => TableProblem::Value { field: field.into() },
            Wrong::Unit => TableProblem::Unit,
            Wrong::OtherWorkout => TableProblem::OtherWorkout,
            Wrong::SameSet => TableProblem::SameSet,
            Wrong::TooMany => TableProblem::TooMany,
        },
    }
}

/// Tables have no seconds.
fn minute(at: i64) -> i64 {
    at.div_euclid(60_000)
}

/// The time in milliseconds since 1970. What the table says about the time zone goes before
/// the one of the lifter.
fn time(at: LocalTime, offset: i64) -> i64 {
    let offset = at.offset.map_or(offset, |minutes| i64::from(minutes) * 60_000);
    at.day * 24 * HOUR_MS + at.time.unwrap_or(NOON) - offset
}

/// The same for the same rows of a table, so that a workout is imported once.
fn id_of(workout: &TableWorkout) -> String {
    if !workout.id.is_empty() {
        return format!("history:id:{}", workout.id);
    }
    let LocalTime { day, time, offset } = workout.at;
    let time = time.map_or(String::new(), |time| time.to_string());
    let offset = offset.map_or(String::new(), |offset| offset.to_string());
    format!("history:{day}:{time}:{offset}:{}", workout.name)
}

fn record(workout: &TableWorkout, library: &Library, offset: i64) -> Result<Record, Failure> {
    let at = time(workout.at, offset);
    let entries = workout.exercises.iter().zip(1..);
    let entries = entries.map(|(exercise, number)| entry(exercise, number, at, library));
    let start = Start {
        at,
        title: workout.name.clone(),
        entries: entries.collect::<Result<_, _>>()?,
        ..Start::default()
    };
    let finish = Command { id: "import".to_string(), at, changes: vec![Change::Finish] };
    Ok(Record { commands: vec![finish], ..Record::new(id_of(workout), start) })
}

/// An exercise of a table as the library knows it. An unknown one is the same exercise
/// everywhere it is called so.
pub(crate) fn named(library: &Library, id: &str, name: &str) -> ExerciseName {
    let known = library.find(id, [name].into_iter());
    ExerciseName {
        id: known.map_or_else(|| format!("custom:{name}"), |known| known.id().into()),
        name: name.to_string(),
    }
}

fn entry(
    exercise: &TableExercise,
    number: u32,
    at: i64,
    library: &Library,
) -> Result<Entry, Failure> {
    let name = named(library, &exercise.id, &exercise.name);
    let id = format!("e{number}");
    let sets = exercise.sets.iter().map(|set| set_of(set, &id, at));
    Ok(Entry { sets: sets.collect(), ..added(&id, chosen(library, &name)?) })
}

fn set_of(set: &TableSet, entry: &str, at: i64) -> Set {
    let weight = set.weight;
    let (reps, planned) = match set.amount {
        Amount::Reps(reps) => (reps, None),
        // Only a plan says that a set counts seconds.
        Amount::Seconds(seconds) => {
            let reps = Reps::Seconds(seconds);
            (seconds, Some(PlannedCopy { weight, reps, rpe: None, optional: false }))
        }
    };
    let done = Performed { weight, reps, rpe: set.rpe };
    let done = (set.status == Status::Done).then_some(done);
    let (kind, role) = if set.warm_up { ('w', Role::Warmup) } else { ('s', Role::Work) };
    Set {
        id: format!("{entry}{kind}{}", set.number),
        role,
        planned,
        back_off: None,
        rated: None,
        drops: Vec::new(),
        aim: Aim { weight, reps: Some(reps) },
        done,
        done_at: done.map(|_| at),
        dropped: Vec::new(),
        observed: Observed { left: set.left, setup: set.setup.clone(), ..Observed::default() },
        note: set.note.clone(),
        skipped: set.status == Status::Skipped,
    }
}
