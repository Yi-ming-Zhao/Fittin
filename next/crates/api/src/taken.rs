//! The file with everything, read back in. It is read as a whole and looked through before
//! anything here changes: what the app could not show afterwards is never taken over.

use std::collections::BTreeSet;

use fittin_library::Origin;
use fittin_store::taken::Kind;
use fittin_store::{Store, StoreError};
use serde_json::{Map, Value};

use crate::all_data::FILE_VERSION;
use crate::convert::ms;
use crate::wire::{Failure, FileContents, FileCount, FileProblem, Response, TakeHow};
use crate::{Clock, Core};

/// What a file has, in a core of its own.
struct TakenFile {
    exported_at_ms: i64,
    core: Core,
}

fn damaged(what: impl ToString) -> FileProblem {
    FileProblem::Damaged { detail: what.to_string() }
}

fn whole(error: Failure) -> FileProblem {
    match error {
        Failure::BadRequest { detail } | Failure::Storage { detail } | Failure::Bug { detail } => {
            damaged(detail)
        }
    }
}

/// Reads the text of a file, however it was saved: some programs put a mark in front of it.
fn read(text: &str, now: Clock) -> Result<TakenFile, FileProblem> {
    let text = text.trim_start_matches('\u{feff}').trim();
    let file: Map<String, Value> = match serde_json::from_str(text) {
        Ok(file) => file,
        // One of ours that was cut off, or something else.
        Err(error) if text.starts_with(r#"{"fittin":"#) => return Err(damaged(error)),
        Err(_) => return Err(FileProblem::NotOurs),
    };
    let number = |key: &str| file.get(key).and_then(Value::as_i64);
    match number("fittin") {
        None => return Err(FileProblem::NotOurs),
        Some(version) if version > i64::from(FILE_VERSION) => return Err(FileProblem::Newer),
        Some(_) => {}
    }
    let schema = number("schema").ok_or_else(|| damaged("no schema"))?;
    let exported_at_ms = number("exported_at_ms").ok_or_else(|| damaged("no time"))?;
    let data = file.get("data").and_then(Value::as_object).ok_or_else(|| damaged("no data"))?;
    let store = Store::of_everything(schema, data).map_err(|error| match error {
        StoreError::NewerSchema { .. } => FileProblem::Newer,
        error => damaged(error),
    })?;
    let mut core = Core::start(store, now).map_err(whole)?;
    // They are not in the file, and its settings say that they were written.
    core.add_built_in_plans().map_err(whole)?;
    core.read_everything().map_err(whole)?;
    Ok(TakenFile { exported_at_ms, core })
}

impl Core {
    /// Reads all there is once, as the screens do.
    fn read_everything(&self) -> Result<(), Failure> {
        for id in self.store.ids(Kind::Workouts)? {
            self.store.workout_now(&id)?;
        }
        for id in self.store.ids(Kind::Runs)? {
            if let Some(run) = self.store.run(&id)? {
                let program = self.store.program(&run.program_id, run.program_version)?;
                if program.is_none() {
                    return Err(Failure::Storage { detail: format!("run {id} has no program") });
                }
                self.store.run_timeline(&id)?;
            }
        }
        self.home()?;
        self.programs()?;
        self.gyms()?;
        self.data()?;
        self.store.measurements()?;
        self.store.cardio_activities()?;
        for record in self.store.cardio_records()? {
            self.store.cardio_route(&record.doc.id)?;
        }
        self.store.agent_changes()?;
        self.store.agent_preferences()?;
        for conversation in self.store.agent_conversations(None, u32::MAX)? {
            self.store.agent_messages(&conversation.id)?;
        }
        Ok(())
    }

    /// The ids of what is shown of a kind, without what was deleted.
    fn shown_ids(&self, of: Kind) -> Result<BTreeSet<String>, Failure> {
        Ok(match of {
            Kind::Workouts => {
                self.store.finished_workouts()?.into_iter().map(|workout| workout.id).collect()
            }
            Kind::Runs => self.store.ids(Kind::Runs)?,
            Kind::Programs => {
                let own = self.programs()?.into_iter().filter(|program| !program.builtin);
                own.map(|program| program.id).collect()
            }
            Kind::Exercises => {
                let library = self.store.library()?;
                let own = library.all_own().iter().filter(|own| own.origin == Origin::Own);
                own.map(|exercise| exercise.id.clone()).collect()
            }
            Kind::Gyms => {
                let gyms = self.store.gyms()?;
                gyms.iter().filter(|gym| !gym.deleted).map(|gym| gym.id.clone()).collect()
            }
            Kind::Palettes => {
                self.store.palettes()?.into_iter().map(|palette| palette.id).collect()
            }
            Kind::Measurements => {
                self.store.measurements()?.into_iter().map(|measured| measured.id).collect()
            }
            Kind::Cardio => {
                let records = self.store.cardio_records()?;
                records.into_iter().filter(|kept| !kept.deleted).map(|kept| kept.doc.id).collect()
            }
        })
    }

    fn compared(&self, file: &TakenFile) -> Result<FileContents, Failure> {
        let count = |kind| -> Result<FileCount, Failure> {
            let known = self.store.ids(kind)?;
            let shown = file.core.shown_ids(kind)?;
            let added = shown.iter().filter(|id| !known.contains(*id)).count();
            Ok(FileCount { all: shown.len() as u32, added: added as u32 })
        };
        let in_file = file.core.store.ids(Kind::Workouts)?;
        let here = self.shown_ids(Kind::Workouts)?;
        let rows = file.core.store.finished_workouts()?;
        Ok(FileContents {
            exported_at: ms(file.exported_at_ms),
            workouts: count(Kind::Workouts)?,
            sets: file.core.data()?.sets,
            first_at: rows.first().map(|row| ms(row.started_at_ms)),
            last_at: rows.last().map(|row| ms(row.started_at_ms)),
            programs: count(Kind::Programs)?,
            exercises: count(Kind::Exercises)?,
            gyms: count(Kind::Gyms)?,
            palettes: count(Kind::Palettes)?,
            measurements: count(Kind::Measurements)?,
            cardio: count(Kind::Cardio)?,
            missing: here.iter().filter(|id| !in_file.contains(*id)).count() as u32,
            nothing_here: self.store.is_empty()?,
        })
    }

    pub(crate) fn file_contents(&self, text: &str) -> Result<Response, Failure> {
        Ok(match read(text, self.now) {
            Ok(file) => Response::FileContents(self.compared(&file)?),
            Err(problem) => Response::FileProblem(problem),
        })
    }

    pub(crate) fn take_file(&mut self, text: &str, how: TakeHow) -> Result<Response, Failure> {
        let file = match read(text, self.now) {
            Ok(file) => file,
            Err(problem) => return Ok(Response::FileProblem(problem)),
        };
        // Whatever comes in: what is here now can be had back.
        self.backup_before_taking()?;
        match how {
            TakeHow::Add => self.store.add_from(&file.core.store)?,
            TakeHow::Replace => {
                self.store.replace_with(&file.core.store)?;
                fittin_sync::replaced(&mut self.store)?;
            }
        }
        Ok(Response::Home(self.home()?))
    }
}
