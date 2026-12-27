//! Importing the files of watches and other apps. The app sends the file in parts; the core
//! keeps it in memory until another one comes or its records are saved.

use base64::Engine;
use base64::engine::general_purpose::STANDARD;
use fittin_cardio::import::{
    self as files, Columns, Field, Format, Found, ImportError, MAX_FILE, Note, Read, Table, digest,
    format, read,
};
use fittin_cardio::{Record, Source};
use fittin_store::Kept;

use crate::Core;
use crate::cardio::Activities;
use crate::convert::{bad, same_words};
use crate::numbers::offset_ms;
use crate::wire::{
    Failure, FileNote, ImportCard, ImportColumn, ImportColumns, ImportField, ImportFormat,
    ImportProblem, ImportState, ImportTable, ImportView, Response,
};

/// The lines of a table that are shown.
const LINES: usize = 3;

/// The file that is being imported.
#[derive(Debug)]
pub(crate) struct Upload {
    id: String,
    name: String,
    offset: i64,
    parts: u32,
    /// The number of the part that is waited for.
    next: u32,
    bytes: Vec<u8>,
    /// Which column says what, once the lifter said it.
    columns: Option<Columns>,
}

fn source(format: Format) -> Source {
    match format {
        Format::Gpx => Source::Gpx,
        Format::Tcx => Source::Tcx,
        Format::Fit => Source::Fit,
        Format::Csv => Source::Csv,
    }
}

fn note(note: Note) -> FileNote {
    match note {
        Note::Incomplete => FileNote::Incomplete,
        Note::Line(line) => FileNote::Line { line },
        Note::SomeHeartRates => FileNote::SomeHeartRates,
        Note::SomeLaps(metric) => FileNote::SomeLaps { metric: metric.into() },
        Note::NoMovingTime => FileNote::NoMovingTime,
    }
}

fn wire_columns(columns: &Columns) -> ImportColumns {
    let column =
        |(field, at): (&Field, &usize)| ImportColumn { field: (*field).into(), column: *at as u32 };
    ImportColumns { columns: columns.of.iter().map(column).collect(), seconds: columns.seconds }
}

/// The records of a file, with the ids they always get: the same file gives the same ones.
fn records(
    activities: &Activities,
    upload: &Upload,
    format: Format,
    found: &[Found],
) -> Vec<Record> {
    let digest = digest(&upload.bytes);
    let record = |(number, found): (usize, &Found)| Record {
        id: format!("cardio-record:import:{}:{number}", &digest[..20]),
        activity: found.activity.clone(),
        name: activities
            .find(&found.activity)
            .map_or_else(String::new, |kept| activities.name(&kept.doc).to_string()),
        at: found.at,
        metrics: found.metrics.clone(),
        elapsed: found.elapsed,
        note: String::new(),
        source: source(format),
        file: Some(digest.clone()),
    };
    found.iter().enumerate().map(record).collect()
}

fn state(record: &Record, known: &[Kept<Record>]) -> ImportState {
    match known.iter().find(|kept| kept.doc.id == record.id) {
        Some(kept) if kept.deleted => ImportState::Deleted,
        Some(_) => ImportState::Imported,
        None if known.iter().any(|kept| !kept.deleted && kept.doc.looks_like(record)) => {
            ImportState::Similar
        }
        None => ImportState::New,
    }
}

/// What was found in a file, or why nothing.
type InFile = Result<(Format, Read), ImportError>;

impl Core {
    /// One part of a file. `Ok` with a view after the last one.
    pub(crate) fn import_file(
        &mut self,
        (id, name): (String, String),
        (part, parts): (u32, u32),
        data: &str,
        offset_minutes: i32,
    ) -> Result<Response, Failure> {
        let offset = offset_ms(offset_minutes)?;
        let bytes = STANDARD.decode(data).map_err(|error| bad(format!("not base64: {error}")))?;
        if part == 0 {
            let upload =
                Upload { id, name, offset, parts, next: 0, bytes: Vec::new(), columns: None };
            self.upload = Some(upload);
        } else if self.upload.as_ref().is_none_or(|upload| upload.id != id || upload.next != part) {
            return Err(bad(format!("part {part} of {id} is not the next one")));
        }
        let upload = self.upload.as_mut().expect("it is there now");
        upload.bytes.extend(bytes);
        upload.next += 1;
        if upload.bytes.len() > MAX_FILE {
            self.upload = None;
            return Ok(Response::ImportProblem(ImportProblem::TooLarge));
        }
        if upload.next < upload.parts {
            return Ok(Response::ImportPart { part });
        }
        self.import_view()
    }

    pub(crate) fn import_columns(
        &mut self,
        file: &str,
        columns: ImportColumns,
    ) -> Result<Response, Failure> {
        let upload = self.upload.as_mut().filter(|upload| upload.id == file);
        let upload = upload.ok_or_else(|| bad(format!("{file} is not here")))?;
        let of = columns.columns.iter().map(|one| (one.field.into(), one.column as usize));
        upload.columns = Some(Columns { of: of.collect(), seconds: columns.seconds });
        self.import_view()
    }

    /// Reads the file that is here.
    fn read_upload(&self) -> Result<(&Upload, InFile), Failure> {
        let upload = self.upload.as_ref().filter(|upload| upload.next == upload.parts);
        let upload = upload.ok_or_else(|| bad("there is no file"))?;
        let found = format(&upload.name, &upload.bytes).and_then(|format| {
            let found = read(format, &upload.bytes, upload.offset, upload.columns.as_ref());
            match found {
                // The lifter can say what the columns are.
                Err(ImportError::Nothing) if format == Format::Csv => {
                    Table::read(&upload.bytes).map(|_| (format, Read::default()))
                }
                found => Ok((format, found?)),
            }
        });
        Ok((upload, found))
    }

    fn import_view(&self) -> Result<Response, Failure> {
        let (upload, found) = self.read_upload()?;
        let (format, read) = match found {
            Ok(found) => found,
            Err(error) => return Ok(Response::ImportProblem(error.into())),
        };
        let activities = self.activities()?;
        let known = self.store.cardio_records()?;
        let records = records(&activities, upload, format, &read.found);
        let cards = records.iter().zip(&read.found).map(|(record, found)| ImportCard {
            record: activities.card(record),
            route: !found.route.is_empty(),
            laps: found.route.laps.len() as u32,
            state: state(record, &known),
        });
        let table = (format == Format::Csv).then(|| Table::read(&upload.bytes).ok()).flatten();
        let table = table.map(|table| {
            let columns = upload.columns.clone().unwrap_or_else(|| table.guess());
            ImportTable {
                columns: wire_columns(&columns),
                headings: table.headings,
                lines: table.lines.into_iter().take(LINES).collect(),
            }
        });
        Ok(Response::Import(ImportView {
            file: upload.id.clone(),
            name: upload.name.clone(),
            format: format.into(),
            table,
            activities: cards.collect(),
            notes: read.notes.into_iter().map(note).collect(),
        }))
    }

    pub(crate) fn import_records(&mut self, file: &str, ids: &[String]) -> Result<u32, Failure> {
        let (upload, found) = self.read_upload()?;
        if upload.id != file {
            return Err(bad(format!("{file} is not here")));
        }
        let (format, read) = found.map_err(|error| bad(error.to_string()))?;
        let known = self.store.cardio_records()?;
        let records = records(&self.activities()?, upload, format, &read.found);
        let chosen: Vec<_> = records
            .into_iter()
            .zip(read.found.into_iter().map(|found| found.route))
            .filter(|(record, _)| ids.contains(&record.id))
            // What is there already may have been changed since. It is not written over.
            .filter(|(record, _)| state(record, &known) != ImportState::Imported)
            .collect();
        let now = self.now_ms();
        self.store.import_cardio(&chosen, now)?;
        Ok(chosen.len() as u32)
    }
}

same_words! {
    files::Field => ImportField { Start, Duration, Distance, Activity, Pace, Speed, HeartRate, MaxHeartRate, Cadence, Ascent, Calories, Incline }
    files::Format => ImportFormat { Gpx, Tcx, Fit, Csv }
    files::ImportError => ImportProblem { Empty, TooLarge, Unknown, Damaged, Nothing }
}
