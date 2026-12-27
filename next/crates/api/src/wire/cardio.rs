//! What the page "Cardio" shows and saves: activities, records, recordings, routes, files.

use serde::{Deserialize, Serialize};

use super::Date;

/// The drawing that stands for an activity.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum CardioIcon {
    Run,
    Incline,
    Bike,
    Row,
    Stairs,
    Swim,
    Elliptical,
    Generic,
}

/// What can be measured, with the unit it crosses in.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum CardioMetric {
    /// Seconds, without the pauses.
    Duration,
    /// Kilometres.
    Distance,
    /// Kilometres an hour.
    Speed,
    /// Seconds for a kilometre.
    Pace,
    /// Percent.
    Incline,
    /// Beats a minute.
    HeartRate,
    MaxHeartRate,
    /// A minute.
    Cadence,
    /// Metres.
    Ascent,
    /// Kilocalories.
    Calories,
    Steps,
    /// A minute.
    Strokes,
    /// Metres.
    PoolLength,
    /// The level of the machine.
    Resistance,
    /// Watts.
    Power,
}

/// How it is said how fast an activity is.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum Tempo {
    /// As a speed: cycling.
    KmPerHour,
    /// As the time for a kilometre: running.
    PerKm,
    /// For 500 metres: rowing.
    Per500m,
    /// For 100 metres: swimming.
    Per100m,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq)]
pub struct MetricValue {
    pub metric: CardioMetric,
    pub value: f64,
}

/// What a form asks for.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq)]
pub struct MetricField {
    pub metric: CardioMetric,
    pub required: bool,
    /// The least and the most it can be.
    pub least: f64,
    pub most: f64,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct CardioActivityView {
    pub id: String,
    pub name: String,
    pub icon: CardioIcon,
    /// It has a route, so it is recorded with positions. The others with a clock.
    pub gps: bool,
    pub tempo: Tempo,
    /// Made by the lifter, so it can be changed and deleted.
    pub own: bool,
    pub deleted: bool,
    /// What a form asks for, in this order. The speed and the pace are not asked for when they
    /// follow from the distance.
    pub fields: Vec<MetricField>,
    pub form: CardioActivityForm,
    /// When the lifter last did it.
    pub last_at: Option<f64>,
}

/// What the lifter fills in about an activity of their own.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct CardioActivityForm {
    /// At least one of the names; the other may be empty.
    pub name_en: String,
    pub name_zh: String,
    pub icon: CardioIcon,
    pub gps: bool,
    /// The duration is always required.
    pub required: Vec<CardioMetric>,
    pub optional: Vec<CardioMetric>,
}

/// Why an activity cannot be saved.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum CardioActivityProblem {
    NoName,
    /// A name has more than 80 characters, or more than one line.
    Name,
}

/// Where a record comes from.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum CardioSource {
    Manual,
    /// Recorded with positions.
    Device,
    /// Recorded with a clock.
    Timer,
    Gpx,
    Tcx,
    Fit,
    Csv,
}

/// A record in a list.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct CardioCard {
    pub id: String,
    /// The id, the name and the drawing of its activity.
    pub activity: String,
    pub name: String,
    pub icon: CardioIcon,
    pub tempo: Tempo,
    pub at: f64,
    /// The time spent moving.
    pub seconds: f64,
    pub km: Option<f64>,
    /// Seconds for the distance of the tempo; for a kilometre when that is a speed.
    pub pace: Option<f64>,
    /// Kilometres an hour.
    pub speed: Option<f64>,
    pub source: CardioSource,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct CardioRecordView {
    pub card: CardioCard,
    /// The seconds with the pauses.
    pub elapsed: Option<f64>,
    /// All there is, in the usual order. Of the speed and the pace that follow from the rest
    /// only the one the tempo is said with; the pace here is for the distance of the tempo.
    pub metrics: Vec<MetricValue>,
    pub note: String,
    pub laps: Vec<LapView>,
    /// It has a route on this device.
    pub route: bool,
    /// What its form asks for.
    pub fields: Vec<MetricField>,
    /// Its form as it is now.
    pub form: CardioForm,
    pub deleted: bool,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq)]
pub struct LapView {
    /// From 1.
    pub number: u32,
    /// `None` when only the time is known.
    pub km: Option<f64>,
    pub seconds: f64,
    pub pace: Option<f64>,
    pub speed: Option<f64>,
    /// A full kilometre, counted by the app or the watch. Otherwise marked by hand, or the rest.
    pub automatic: bool,
    /// For a bar, from 0 to 1: its speed as a share of the fastest lap, or its time as a
    /// share of the longest when there is no distance.
    pub share: f64,
}

/// What the lifter fills in about a record.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct CardioForm {
    pub activity: String,
    /// When it began.
    pub at: f64,
    /// Only those the activity asks for.
    pub metrics: Vec<MetricValue>,
    /// The seconds with the pauses.
    pub elapsed: Option<f64>,
    /// At most 500 characters.
    pub note: String,
}

/// Why a record cannot be saved.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum CardioProblem {
    Missing {
        metric: CardioMetric,
    },
    /// See [`MetricField`] for what it can be.
    Range {
        metric: CardioMetric,
    },
    /// The average heart rate is above the highest.
    HeartRates,
    /// The time with the pauses is shorter than the one without.
    Elapsed,
    Note,
    Future,
}

/// The first page of cardio.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct CardioHub {
    /// What is not saved yet, newest first. At most one of them still goes on.
    pub open: Vec<RecordingCard>,
    /// Four activities to start with one tap: the ones done last, then the most common.
    pub quick: Vec<CardioActivityView>,
    pub week: CardioWeek,
    /// The last five.
    pub recent: Vec<CardioCard>,
    /// How many records there are.
    pub records: u32,
}

/// What the records of a week add up to.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq)]
pub struct CardioWeek {
    pub activities: u32,
    pub seconds: f64,
    /// Of those with a distance.
    pub km: Option<f64>,
}

/// A week of cardio and what it is made of.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct CardioWeekView {
    /// Monday and Sunday.
    pub first: Date,
    pub last: Date,
    /// It is this week.
    pub current: bool,
    pub total: CardioWeek,
    /// Its records, the newest first.
    pub cards: Vec<CardioCard>,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum RecordingPhase {
    Recording,
    /// Standing still, with auto-pause on: the clock goes on by itself with the next step.
    AutoPaused,
    Paused,
    /// The app was closed while it recorded. It goes on after a resume; what lies between is
    /// not made up.
    Interrupted,
    /// Over, and not saved yet.
    Finished,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct RecordingCard {
    pub id: String,
    pub activity: String,
    pub name: String,
    pub icon: CardioIcon,
    pub phase: RecordingPhase,
    pub started_at: f64,
    /// The time spent moving. Of a clock that goes on, until now.
    pub seconds: f64,
    pub km: Option<f64>,
}

/// An activity as it is recorded.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct RecordingView {
    pub card: RecordingCard,
    pub gps: bool,
    pub tempo: Tempo,
    pub auto_pause: bool,
    /// The seconds since the start, with the pauses.
    pub elapsed: f64,
    /// The averages of the time spent moving.
    pub pace: Option<f64>,
    pub speed: Option<f64>,
    /// Those of the last ten seconds. `None` when nothing was measured in them.
    pub pace_now: Option<f64>,
    pub speed_now: Option<f64>,
    /// How many metres the position may be off. `None` without a usable one for 15 seconds.
    pub accuracy: Option<f64>,
    pub laps: Vec<LapView>,
    /// Since the last lap.
    pub lap: LapView,
    /// When it is over: the record it makes, for a look before it is saved.
    pub record: Option<Box<CardioRecordView>>,
}

/// Something that happens while an activity is recorded.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub enum RecordingEvent {
    /// A position of the receiver, in degrees.
    Fix {
        lat: f64,
        lon: f64,
        /// When it was measured, by the receiver.
        at: f64,
        /// It may be so many metres off.
        accuracy: f64,
        /// Metres above the sea, when the receiver knows.
        altitude: Option<f64>,
    },
    Pause,
    Resume,
    /// The positions stopped for good: permission was taken away, or location turned off.
    Interrupt,
    Lap,
    AutoPause {
        on: bool,
    },
    Finish,
}

/// A place on a drawing.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq)]
pub struct RoutePlace {
    pub x: f64,
    pub y: f64,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq)]
pub struct RouteMark {
    pub km: u32,
    pub place: RoutePlace,
}

/// A route as lines to draw, north up. Places are from 0 to `width` and `height`; the longer of
/// these is 1, and both are 0 for a single spot.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct RouteView {
    pub width: f64,
    pub height: f64,
    /// Between two lines there was no position: that is not drawn.
    pub lines: Vec<Vec<RoutePlace>>,
    pub start: RoutePlace,
    pub finish: RoutePlace,
    /// Where full kilometres were reached: at most twenty.
    pub kilometres: Vec<RouteMark>,
}

/// The picture of a map to ask for, and where the route lies on it in pixels.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct RouteMapView {
    /// The middle of the picture: the only place that leaves the device.
    pub lat: f64,
    pub lon: f64,
    pub zoom: u32,
    pub least_zoom: u32,
    pub most_zoom: u32,
    pub width: f64,
    pub height: f64,
    pub lines: Vec<Vec<RoutePlace>>,
    pub start: RoutePlace,
    pub finish: RoutePlace,
}

/// A file to give away.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct RouteFile {
    pub name: String,
    pub text: String,
}

/// A route on this device.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct RouteCard {
    pub record: CardioCard,
    pub bytes: f64,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum ImportFormat {
    Gpx,
    Tcx,
    Fit,
    Csv,
}

/// What is in a file. Nothing is saved yet.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct ImportView {
    pub file: String,
    /// The name of the file.
    pub name: String,
    pub format: ImportFormat,
    /// Of a CSV file: its columns, for the lifter to say what they are.
    pub table: Option<ImportTable>,
    /// None when no column says when an activity was and how long it took.
    pub activities: Vec<ImportCard>,
    pub notes: Vec<FileNote>,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct ImportTable {
    pub headings: Vec<String>,
    /// The first lines, at most three.
    pub lines: Vec<Vec<String>>,
    pub columns: ImportColumns,
}

/// Which column says what.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct ImportColumns {
    pub columns: Vec<ImportColumn>,
    /// A time written as one number is in seconds. Otherwise in minutes.
    pub seconds: bool,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub struct ImportColumn {
    pub field: ImportField,
    /// From 0.
    pub column: u32,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum ImportField {
    Start,
    Duration,
    Distance,
    Activity,
    Pace,
    Speed,
    HeartRate,
    MaxHeartRate,
    Cadence,
    Ascent,
    Calories,
    Incline,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct ImportCard {
    /// Its id is the one it is saved with.
    pub record: CardioCard,
    pub route: bool,
    pub laps: u32,
    pub state: ImportState,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum ImportState {
    New,
    /// It is there already, from the same file. It cannot be imported again.
    Imported,
    /// It came from the same file and was deleted. Importing it brings it back.
    Deleted,
    /// There is another record of the same activity at the same time.
    Similar,
}

/// What the lifter should know about a file.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum FileNote {
    /// An activity without a start, a time or enough positions was left out.
    Incomplete,
    /// This line was left out: no start, or no time. The headings are line 1.
    Line { line: u32 },
    /// Only some of the positions have a heart rate. The average is of these.
    SomeHeartRates,
    /// Not every lap says this, so there is none for the whole activity.
    SomeLaps { metric: CardioMetric },
    /// The file does not know the time without the pauses: this is the time with them.
    NoMovingTime,
}

/// Why nothing can be read from a file.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum ImportProblem {
    Empty,
    /// More than 20 MB.
    TooLarge,
    /// Not a GPX, TCX, FIT or CSV file.
    Unknown,
    /// It breaks off, or is not what it says it is.
    Damaged,
    /// No activity in it.
    Nothing,
}
