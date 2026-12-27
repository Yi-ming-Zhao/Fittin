//! Activities from the files of watches and other apps. Everything is read on the device, and
//! nothing is made up: what a file does not say is left out, and what had to be left out is
//! said in a [`Note`].

mod fit;
mod table;
mod tracks;

use sha2::{Digest, Sha256};

use crate::activity::{Activity, OTHER, built_in};
use crate::metric::{Metric, Metrics, calculated};
use crate::route::Route;

pub use table::{Columns, Field, Table};

/// The largest file, in bytes: 20 MB.
pub const MAX_FILE: usize = 20_971_520;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Format {
    Gpx,
    Tcx,
    Fit,
    Csv,
}

/// An activity of a file.
#[derive(Debug, Clone, PartialEq)]
pub struct Found {
    /// The id of a built-in activity.
    pub activity: String,
    /// Milliseconds since 1970.
    pub at: i64,
    pub metrics: Metrics,
    /// The seconds with the pauses, when the file says so and it is more than the time without.
    pub elapsed: Option<f64>,
    pub route: Route,
}

/// What the lifter should know about a file.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Note {
    /// An activity without a start, a time or enough positions was left out.
    Incomplete,
    /// This line of a table was left out: no start, or no time. Counted from 1, with the
    /// headings.
    Line(u32),
    /// Only some of the positions have a heart rate. The average is of these.
    SomeHeartRates,
    /// Not every lap says this, so there is none for the whole activity.
    SomeLaps(Metric),
    /// The file has no time without the pauses: this is the time with them.
    NoMovingTime,
}

#[derive(Debug, Clone, PartialEq, Default)]
pub struct Read {
    pub found: Vec<Found>,
    pub notes: Vec<Note>,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, thiserror::Error)]
pub enum ImportError {
    #[error("the file is empty")]
    Empty,
    #[error("the file has more than {MAX_FILE} bytes")]
    TooLarge,
    #[error("not a GPX, TCX, FIT or CSV file")]
    Unknown,
    /// It breaks off, or is not what it says it is.
    #[error("the file is damaged")]
    Damaged,
    #[error("no activity in the file")]
    Nothing,
}

/// The SHA-256 of a file in hexadecimal: the same file twice is noticed by it.
pub fn digest(bytes: &[u8]) -> String {
    Sha256::digest(bytes).iter().map(|byte| format!("{byte:02x}")).collect()
}

/// What a file is, first by what is in it and then by its name.
pub fn format(name: &str, bytes: &[u8]) -> Result<Format, ImportError> {
    match bytes.len() {
        0 => return Err(ImportError::Empty),
        size if size > MAX_FILE => return Err(ImportError::TooLarge),
        _ => {}
    }
    if bytes.get(8..12) == Some(b".FIT") {
        return Ok(Format::Fit);
    }
    let start = String::from_utf8_lossy(&bytes[..bytes.len().min(2048)]).into_owned();
    let name = name.to_ascii_lowercase();
    if start.contains("<gpx") {
        Ok(Format::Gpx)
    } else if start.contains("<TrainingCenterDatabase") {
        Ok(Format::Tcx)
    } else if name.ends_with(".csv") || name.ends_with(".tsv") {
        Ok(Format::Csv)
    } else if [".gpx", ".tcx", ".fit"].iter().any(|end| name.ends_with(end)) {
        Err(ImportError::Damaged)
    } else {
        Err(ImportError::Unknown)
    }
}

/// The activities of a file. `offset_ms`: how far the lifter's clock is ahead of UTC, for
/// times that do not say their zone. `columns`: of a table; `None` for a guess.
pub fn read(
    format: Format,
    bytes: &[u8],
    offset_ms: i64,
    columns: Option<&Columns>,
) -> Result<Read, ImportError> {
    let mut read = match format {
        Format::Gpx => tracks::gpx(bytes, offset_ms)?,
        Format::Tcx => tracks::tcx(bytes, offset_ms)?,
        Format::Fit => fit::read(bytes)?,
        Format::Csv => {
            let table = Table::read(bytes)?;
            let guess;
            let columns = match columns {
                Some(columns) => columns,
                None => {
                    guess = table.guess();
                    &guess
                }
            };
            table.activities(columns, offset_ms)
        }
    };
    let known = built_in();
    let before = read.found.len();
    read.found = read.found.into_iter().filter_map(|found| settled(found, &known)).collect();
    read.notes.extend((read.found.len()..before).map(|_| Note::Incomplete));
    if read.found.is_empty() { Err(ImportError::Nothing) } else { Ok(read) }
}

/// The activity with only what can be true and what its kind knows. One without a time is
/// none. A kind that needs more than the file says becomes "other cardio".
fn settled(mut found: Found, known: &[Activity]) -> Option<Found> {
    found.metrics.retain(|metric, value| metric.allows(*value));
    let time = *found.metrics.get(&Metric::Duration)?;
    found.elapsed = found.elapsed.filter(|elapsed| *elapsed > time);
    // What follows from the rest is not kept twice.
    for (metric, value) in calculated(&found.metrics) {
        if found.metrics.get(&metric).is_some_and(|given| (given - value).abs() <= value * 0.02) {
            found.metrics.remove(&metric);
        }
    }
    let kind = |id: &str| known.iter().find(|activity| activity.id == id);
    let has_all = |activity: &&Activity| {
        activity.required.iter().all(|metric| found.metrics.contains_key(metric))
    };
    let activity = kind(&found.activity).filter(has_all).or_else(|| kind(OTHER))?;
    found.metrics.retain(|metric, _| metric.is_calculated() || activity.allows(*metric));
    found.activity = activity.id.clone();
    Some(found)
}

/// The built-in activity a word of another app stands for. Nothing said is a run, as in 1.x.
fn activity_called(word: &str) -> &'static str {
    let word = word.to_lowercase();
    let has = |parts: &[&str]| parts.iter().any(|part| word.contains(part));
    let indoors = has(&["indoor", "treadmill", "室内", "跑步机", "spin", "动感"]);
    if word.trim().is_empty() {
        "cardio:running"
    } else if has(&["trail", "越野跑"]) {
        "cardio:trail-running"
    } else if has(&["run", "jog", "跑"]) || has(&["treadmill"]) {
        if indoors { "cardio:treadmill-running" } else { "cardio:running" }
    } else if has(&["cycl", "bik", "ride", "spin", "骑", "单车"]) {
        if indoors { "cardio:indoor-cycling" } else { "cardio:cycling" }
    } else if has(&["swim", "游"]) {
        "cardio:swimming"
    } else if has(&["rowing", "row", "划"]) {
        "cardio:rowing"
    } else if has(&["hik", "徒步", "登山"]) {
        "cardio:hiking"
    } else if has(&["incline", "爬坡"]) {
        "cardio:incline-walking"
    } else if has(&["walk", "步行", "走"]) {
        "cardio:outdoor-walking"
    } else if has(&["ellip", "椭圆"]) {
        "cardio:elliptical"
    } else if has(&["stair", "楼", "登阶"]) {
        "cardio:stairs"
    } else {
        OTHER
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn found(activity: &str, metrics: &[(Metric, f64)]) -> Found {
        Found {
            activity: activity.into(),
            at: 0,
            metrics: metrics.iter().copied().collect(),
            elapsed: None,
            route: Route::default(),
        }
    }

    fn settle(found: Found) -> Option<Found> {
        settled(found, &built_in())
    }

    #[test]
    fn a_file_is_known_by_what_is_in_it() {
        let gpx = b"<?xml version=\"1.0\"?><gpx></gpx>";
        assert_eq!(format("run.xml", gpx), Ok(Format::Gpx));
        assert_eq!(format("a", b"<TrainingCenterDatabase/>"), Ok(Format::Tcx));
        assert_eq!(format("a", b"\x0e\x10\x00\x00\x00\x00\x00\x00.FIT"), Ok(Format::Fit));
        assert_eq!(format("My.CSV", b"date,time"), Ok(Format::Csv));
        assert_eq!(format("my.tsv", b"date\ttime"), Ok(Format::Csv));
        assert_eq!(format("run.gpx", b"<html>"), Err(ImportError::Damaged));
        assert_eq!(format("run.json", b"{}"), Err(ImportError::Unknown));
        assert_eq!(format("run.gpx", b""), Err(ImportError::Empty));
        let large = vec![b' '; MAX_FILE + 1];
        assert_eq!(format("run.csv", &large), Err(ImportError::TooLarge));
        assert_eq!(format("run.csv", &large[1..]), Ok(Format::Csv));
        assert_eq!(read(Format::Gpx, gpx, 0, None), Err(ImportError::Nothing));
    }

    #[test]
    fn the_digest_is_the_sha_256() {
        let expected = "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad";
        assert_eq!(digest(b"abc"), expected);
    }

    #[test]
    fn words_of_other_apps_are_understood() {
        for (word, id) in [
            ("", "running"),
            ("Running", "running"),
            ("跑步", "running"),
            ("trail_running", "trail-running"),
            ("Treadmill Running", "treadmill-running"),
            ("Treadmill", "treadmill-running"),
            ("室内跑步", "treadmill-running"),
            ("Biking", "cycling"),
            ("VirtualRide", "cycling"),
            ("公路骑行", "cycling"),
            ("Indoor Cycling", "indoor-cycling"),
            ("Spinning", "indoor-cycling"),
            ("Pool Swim", "swimming"),
            ("Rowing", "rowing"),
            ("hiking", "hiking"),
            ("Walk", "outdoor-walking"),
            ("Incline walk", "incline-walking"),
            ("Elliptical", "elliptical"),
            ("Stair Stepper", "stairs"),
            ("Yoga", "generic"),
        ] {
            assert_eq!(activity_called(word), format!("cardio:{id}"), "{word}");
        }
    }

    #[test]
    fn what_cannot_be_true_is_left_out() {
        use Metric::*;
        let run = [(Duration, 1500.0), (Distance, 5000.0), (HeartRate, 0.0), (Incline, 2.0)];
        let kept = settle(found("cardio:running", &run)).unwrap();
        assert_eq!(kept.metrics, Metrics::from([(Duration, 1500.0), (Distance, 5000.0)]));
        assert_eq!(settle(found("cardio:running", &[(Distance, 5000.0)])), None);
        assert_eq!(settle(found("cardio:running", &[(Duration, 0.0)])), None);
        // A run without a distance is no run; the kind keeps what it knows.
        let kept = settle(found("cardio:running", &[(Duration, 60.0), (Incline, 2.0)])).unwrap();
        assert_eq!((kept.activity.as_str(), kept.metrics.len()), ("cardio:generic", 2));
        for (elapsed, kept) in [(1500.0, None), (1501.0, Some(1501.0))] {
            let found = Found { elapsed: Some(elapsed), ..found("cardio:running", &run) };
            assert_eq!(settle(found).unwrap().elapsed, kept);
        }
    }

    #[test]
    fn a_pace_that_says_nothing_new_is_not_kept() {
        use Metric::*;
        let with = |pace| {
            let metrics = [(Duration, 1500.0), (Distance, 5000.0), (Pace, pace)];
            settle(found("cardio:running", &metrics)).unwrap().metrics.get(&Pace).copied()
        };
        assert_eq!((with(300.0), with(306.0), with(294.0)), (None, None, None));
        assert_eq!((with(280.0), with(307.0)), (Some(280.0), Some(307.0)));
    }
}
