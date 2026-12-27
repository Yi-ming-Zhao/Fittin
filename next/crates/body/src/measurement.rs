//! One time on the scale.

use fittin_core::{Mass, Weight, WeightUnit};
use serde::{Deserialize, Serialize};

/// The most characters of a note.
pub const MAX_NOTE: usize = 500;
const CM_PER_INCH: f64 = 2.54;
/// The limits of 1.x.
const KG: (f64, f64) = (20.0, 500.0);
const PERCENT: (f64, f64) = (1.0, 75.0);
const CM: (f64, f64) = (30.0, 250.0);

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum LengthUnit {
    #[serde(rename = "cm")]
    Cm,
    #[serde(rename = "in")]
    Inch,
}

/// A length in the unit it was measured in.
#[derive(Debug, Clone, Copy, PartialEq, Serialize, Deserialize)]
pub struct Length {
    pub value: f64,
    pub unit: LengthUnit,
}

impl Length {
    /// The same unit gives the value as it is.
    pub fn in_unit(self, unit: LengthUnit) -> f64 {
        match (self.unit, unit) {
            (LengthUnit::Inch, LengthUnit::Cm) => self.value * CM_PER_INCH,
            (LengthUnit::Cm, LengthUnit::Inch) => self.value / CM_PER_INCH,
            _ => self.value,
        }
    }
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct Measurement {
    pub id: String,
    /// Milliseconds since 1970.
    pub at: i64,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub weight: Option<Weight>,
    /// In percent.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub body_fat: Option<f64>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub waist: Option<Length>,
    #[serde(default, skip_serializing_if = "String::is_empty")]
    pub note: String,
}

/// What is kept about a progress photo. The picture itself is a file of the app and never
/// leaves the device by itself.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct Photo {
    pub id: String,
    /// When it was taken, in milliseconds since 1970.
    pub at: i64,
    pub bytes: u64,
    /// The SHA-256 of the file in hexadecimal.
    pub digest: String,
    pub width: u32,
    pub height: u32,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, thiserror::Error)]
pub enum Wrong {
    #[error("nothing was measured")]
    Empty,
    #[error("a body weighs from {} to {} kg", KG.0, KG.1)]
    Weight,
    #[error("body fat is from {} to {} percent", PERCENT.0, PERCENT.1)]
    BodyFat,
    #[error("a waist is from {} to {} cm", CM.0, CM.1)]
    Waist,
    #[error("a note has at most {MAX_NOTE} characters")]
    Note,
    #[error("the time has not come yet")]
    Future,
}

fn within(value: f64, (least, most): (f64, f64)) -> bool {
    // A number that is not one is in no range.
    value >= least && value <= most
}

/// The measurement as it is kept, with no spaces around the note. Or everything that is wrong
/// with it. `now`: a clock that is a minute ahead is no mistake of the lifter.
pub fn check(mut measurement: Measurement, now: i64) -> Result<Measurement, Vec<Wrong>> {
    measurement.note = measurement.note.trim().to_string();
    let Measurement { weight, body_fat, waist, .. } = measurement;
    let in_kg = |kg: f64| Mass::from_f64(kg, WeightUnit::Kg).expect("a limit is a weight");
    let limits = (in_kg(KG.0), in_kg(KG.1));

    let mut wrong = Vec::new();
    let mut need = |fine: bool, problem: Wrong| {
        if !fine {
            wrong.push(problem);
        }
    };
    need(weight.is_some() || body_fat.is_some() || waist.is_some(), Wrong::Empty);
    let weighs = |weight: Weight| weight.mass() >= limits.0 && weight.mass() <= limits.1;
    need(weight.is_none_or(weighs), Wrong::Weight);
    need(body_fat.is_none_or(|percent| within(percent, PERCENT)), Wrong::BodyFat);
    need(waist.is_none_or(|waist| within(waist.in_unit(LengthUnit::Cm), CM)), Wrong::Waist);
    need(measurement.note.chars().count() <= MAX_NOTE, Wrong::Note);
    need(measurement.at <= now + 60_000, Wrong::Future);
    if wrong.is_empty() { Ok(measurement) } else { Err(wrong) }
}

#[cfg(test)]
mod tests {
    use super::*;

    const NOW: i64 = 1_797_741_200_000;

    fn weighed(kg: f64) -> Measurement {
        Measurement {
            id: "m".into(),
            at: NOW,
            weight: Weight::kg(kg),
            body_fat: None,
            waist: None,
            note: String::new(),
        }
    }

    fn cm(value: f64) -> Option<Length> {
        Some(Length { value, unit: LengthUnit::Cm })
    }

    fn wrong(measurement: Measurement) -> Vec<Wrong> {
        check(measurement, NOW).err().unwrap_or_default()
    }

    #[test]
    fn a_weight_alone_is_enough_and_so_is_every_other_value() {
        assert_eq!(check(weighed(82.4), NOW), Ok(weighed(82.4)));
        let nothing = Measurement { weight: None, note: "ill".into(), ..weighed(1.0) };
        assert_eq!(wrong(nothing.clone()), [Wrong::Empty]);
        assert_eq!(wrong(Measurement { body_fat: Some(17.2), ..nothing.clone() }), []);
        assert_eq!(wrong(Measurement { waist: cm(84.5), ..nothing }), []);
    }

    #[test]
    fn the_limits_are_those_of_1x_in_every_unit() {
        for (kg, fine) in [(19.9, false), (20.0, true), (500.0, true), (500.1, false)] {
            assert_eq!(wrong(weighed(kg)).is_empty(), fine, "{kg}");
        }
        // 44 lb is less than 20 kg, 1102 lb is less than 500 kg.
        for (lb, fine) in [(44.0, false), (44.1, true), (1102.0, true), (1103.0, false)] {
            let measurement = Measurement { weight: Weight::lbs(lb), ..weighed(1.0) };
            assert_eq!(wrong(measurement).is_empty(), fine, "{lb}");
        }
        for (percent, fine) in
            [(0.9, false), (1.0, true), (75.0, true), (75.1, false), (f64::NAN, false)]
        {
            let measurement = Measurement { body_fat: Some(percent), ..weighed(80.0) };
            assert_eq!(wrong(measurement).is_empty(), fine, "{percent}");
        }
        for (value, fine) in [(29.9, false), (30.0, true), (250.0, true), (250.1, false)] {
            assert_eq!(wrong(Measurement { waist: cm(value), ..weighed(80.0) }).is_empty(), fine);
        }
        for (value, fine) in [(11.8, false), (11.9, true), (98.4, true), (98.5, false)] {
            let waist = Some(Length { value, unit: LengthUnit::Inch });
            assert_eq!(wrong(Measurement { waist, ..weighed(80.0) }).is_empty(), fine, "{value}");
        }
    }

    #[test]
    fn everything_that_is_wrong_is_said_at_once() {
        let bad = Measurement {
            at: NOW + 60_001,
            body_fat: Some(80.0),
            waist: cm(5.0),
            note: "x".repeat(MAX_NOTE + 1),
            ..weighed(5.0)
        };
        assert_eq!(
            wrong(bad),
            [Wrong::Weight, Wrong::BodyFat, Wrong::Waist, Wrong::Note, Wrong::Future]
        );
        let long = format!("  {}  ", "字".repeat(MAX_NOTE));
        let kept = check(Measurement { at: NOW + 60_000, note: long, ..weighed(80.0) }, NOW);
        assert_eq!(kept.unwrap().note, "字".repeat(MAX_NOTE));
    }

    #[test]
    fn inches_and_centimetres() {
        let waist = Length { value: 33.0, unit: LengthUnit::Inch };
        assert_eq!(waist.in_unit(LengthUnit::Inch), 33.0);
        assert!((waist.in_unit(LengthUnit::Cm) - 83.82).abs() < 1e-9);
        assert!((cm(83.82).unwrap().in_unit(LengthUnit::Inch) - 33.0).abs() < 1e-9);
        assert_eq!(cm(83.82).unwrap().in_unit(LengthUnit::Cm), 83.82);
    }

    #[test]
    fn what_is_kept_can_be_read_again() {
        let json = serde_json::to_string(&weighed(82.4)).unwrap();
        assert_eq!(json, r#"{"id":"m","at":1797741200000,"weight":{"value":82.4,"unit":"kg"}}"#);
        assert_eq!(serde_json::from_str::<Measurement>(&json).unwrap(), weighed(82.4));
        let full = Measurement {
            body_fat: Some(17.2),
            waist: Some(Length { value: 33.5, unit: LengthUnit::Inch }),
            note: "fasted".into(),
            ..weighed(82.4)
        };
        let json = serde_json::to_string(&full).unwrap();
        assert!(json.contains(r#""unit":"in""#), "{json}");
        assert_eq!(serde_json::from_str::<Measurement>(&json).unwrap(), full);
    }
}
