//! What the page "Body" shows and saves: bodyweight, body fat, waist and progress photos.

use serde::{Deserialize, Serialize};

use super::{Date, Weight, WeightUnit};

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum LengthUnit {
    Cm,
    Inch,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq)]
pub struct Length {
    pub value: f64,
    pub unit: LengthUnit,
}

/// What the lifter fills in about their body. Each in the unit it was measured in.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct MeasurementForm {
    /// When it was measured. Not later than now.
    pub at: f64,
    /// At least one of the three. From 20 to 500 kg.
    pub weight: Option<Weight>,
    /// From 1 to 75 percent.
    pub body_fat: Option<f64>,
    /// From 30 to 250 cm.
    pub waist: Option<Length>,
    /// At most 500 characters.
    pub note: String,
}

/// Why a measurement cannot be saved.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum MeasurementProblem {
    Empty,
    Weight,
    BodyFat,
    Waist,
    Note,
    Future,
}

/// The body over time. Weights are in `unit`, waists in `waist_unit`. A value that was measured
/// in another unit is shown to the nearest tenth.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct BodyView {
    pub unit: WeightUnit,
    pub waist_unit: LengthUnit,
    pub weight: BodyValue,
    pub body_fat: BodyValue,
    pub waist: BodyValue,
    /// Everything that was measured, newest first.
    pub log: Vec<MeasurementView>,
    /// Weights a next one may well have, for quick keys: around the last one, lightest
    /// first. Empty before the first.
    pub near: Vec<f64>,
}

/// How one value goes.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct BodyValue {
    /// The last one, and when that was.
    pub latest: Option<f64>,
    pub at: Option<f64>,
    /// Since the one before it, and when that was.
    pub change: Option<f64>,
    pub before_at: Option<f64>,
    /// The average of the seven days up to the last value, when at least two of them have one,
    /// and how many have.
    pub average: Option<f64>,
    pub days: u32,
    /// How much more that is than the average of the seven days before.
    pub week_change: Option<f64>,
    /// For the chart, oldest first: one for each day with a value.
    pub points: Vec<BodyPoint>,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq)]
pub struct BodyPoint {
    /// Noon of the day.
    pub at: f64,
    /// The mean of the values of the day.
    pub value: f64,
    /// The mean of the seven days up to it.
    pub average: f64,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct MeasurementView {
    pub id: String,
    pub at: f64,
    pub weight: Option<f64>,
    /// Since the weight before it.
    pub weight_change: Option<f64>,
    pub body_fat: Option<f64>,
    pub waist: Option<f64>,
    pub note: String,
    /// As it was entered, to change it.
    pub form: MeasurementForm,
    pub deleted: bool,
}

/// A progress photo. The picture is a file of the app; the core keeps what is said here.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct PhotoCard {
    pub id: String,
    /// When it was taken.
    pub at: f64,
    pub bytes: f64,
    /// The SHA-256 of the file, 64 hexadecimal digits.
    pub digest: String,
    pub width: u32,
    pub height: u32,
    /// What the lifter weighed then, in the unit of the body page: the measurement nearest to
    /// it, at most three days away.
    pub weight: Option<f64>,
}

/// Where a number of a check-in comes from.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum ReadingSource {
    /// What the lifter says.
    Own,
    /// Read off a watch, a ring or a strap.
    Device,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq)]
pub struct Reading {
    pub value: f64,
    pub source: ReadingSource,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum BodyPart {
    Shoulder,
    Back,
    Elbow,
    Hip,
    Knee,
    Other,
}

/// How the lifter slept and feels on a day. Everything is optional.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct CheckInForm {
    /// From 1 to 5, like the next two.
    pub sleep_quality: Option<u32>,
    pub energy: Option<u32>,
    pub recovery: Option<u32>,
    /// From 0 to 10.
    pub discomfort: Option<u32>,
    /// Where it hurts and what set it off, at most 240 characters. Both are only kept with a
    /// discomfort above 0.
    pub part: Option<BodyPart>,
    pub trigger: String,
    /// More than 0 and at most 24.
    pub sleep_hours: Option<Reading>,
    /// Beats a minute, at most 300.
    pub resting_heart_rate: Option<Reading>,
    /// Heart rate variability in milliseconds, at most 3000.
    pub hrv: Option<Reading>,
}

/// An entry that asks for an adult's yes. Its words are only read when it is opened.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum PrivateKind {
    Cycle,
    Postpartum,
    Medication,
    Supplements,
}

/// The check-in of a day. It is on this device only: not synced, in no backup and no file,
/// and the assistant cannot read it.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct CheckInView {
    pub day: Date,
    pub form: CheckInForm,
    /// Which private entries there are.
    pub private: Vec<PrivateKind>,
    /// The days beside this one. There is no next one after today.
    pub before: Date,
    pub after: Option<Date>,
}

/// Why a check-in cannot be saved.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum CheckInProblem {
    Scale,
    Discomfort,
    Words,
    SleepHours,
    HeartRate,
    Hrv,
}
