//! How the lifter slept and feels on a day: a diary that nobody but the lifter reads.

use serde::{Deserialize, Serialize};

/// The most characters of what set a pain off, and of a private entry.
pub const MAX_WORDS: usize = 240;
const SCALE: std::ops::RangeInclusive<u8> = 1..=5;
const MOST_DISCOMFORT: u8 = 10;
/// The limits of 1.x.
const MOST_HOURS: f64 = 24.0;
const MOST_BEATS: f64 = 300.0;
const MOST_HRV: f64 = 3000.0;

/// Where a number comes from.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum Source {
    /// What the lifter says.
    #[serde(rename = "self")]
    Own,
    /// Read off a watch, a ring or a strap.
    #[serde(rename = "device")]
    Device,
}

#[derive(Debug, Clone, Copy, PartialEq, Serialize, Deserialize)]
pub struct Reading {
    pub value: f64,
    pub source: Source,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum BodyPart {
    Shoulder,
    Back,
    Elbow,
    Hip,
    Knee,
    Other,
}

/// Everything is optional.
#[derive(Debug, Clone, Default, PartialEq, Serialize, Deserialize)]
#[serde(default)]
pub struct CheckIn {
    /// From 1 to 5, like the next two.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub sleep_quality: Option<u8>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub energy: Option<u8>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub recovery: Option<u8>,
    /// From 0 to 10.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub discomfort: Option<u8>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub part: Option<BodyPart>,
    /// What set the pain off.
    #[serde(skip_serializing_if = "String::is_empty")]
    pub trigger: String,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub sleep_hours: Option<Reading>,
    /// Beats a minute at rest.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub resting_heart_rate: Option<Reading>,
    /// Heart rate variability in milliseconds.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub hrv: Option<Reading>,
}

/// An entry that asks for an adult's yes and never shows its words in a list.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum PrivateKind {
    Cycle,
    Postpartum,
    Medication,
    Supplements,
}

impl PrivateKind {
    pub const ALL: [Self; 4] = [Self::Cycle, Self::Postpartum, Self::Medication, Self::Supplements];

    /// Its name in the database.
    pub const fn key(self) -> &'static str {
        match self {
            Self::Cycle => "cycle",
            Self::Postpartum => "postpartum",
            Self::Medication => "medication",
            Self::Supplements => "supplements",
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, thiserror::Error)]
pub enum CheckInWrong {
    #[error("sleep, energy and recovery are from 1 to 5")]
    Scale,
    #[error("discomfort is from 0 to {MOST_DISCOMFORT}")]
    Discomfort,
    #[error("words have at most {MAX_WORDS} characters")]
    Words,
    #[error("a night has more than 0 and at most {MOST_HOURS} hours")]
    SleepHours,
    #[error("a heart rate is more than 0 and at most {MOST_BEATS}")]
    HeartRate,
    #[error("a variability is more than 0 and at most {MOST_HRV} ms")]
    Hrv,
}

/// The words as they are kept, or `None` when there are too many.
pub fn words(text: &str) -> Option<&str> {
    let text = text.trim();
    (text.chars().count() <= MAX_WORDS).then_some(text)
}

/// The check-in as it is kept, or everything that is wrong with it. Without discomfort there
/// is no place of it and nothing that set it off.
pub fn check_in(mut form: CheckIn) -> Result<CheckIn, Vec<CheckInWrong>> {
    if form.discomfort.unwrap_or(0) == 0 {
        (form.part, form.trigger) = (None, String::new());
    }
    let mut wrong = Vec::new();
    let mut need = |fine: bool, problem: CheckInWrong| {
        if !fine {
            wrong.push(problem);
        }
    };
    let scales = [form.sleep_quality, form.energy, form.recovery];
    need(scales.into_iter().flatten().all(|value| SCALE.contains(&value)), CheckInWrong::Scale);
    need(form.discomfort.is_none_or(|value| value <= MOST_DISCOMFORT), CheckInWrong::Discomfort);
    need(words(&form.trigger).is_some(), CheckInWrong::Words);
    // A number that is not one is in no range.
    let up_to = |reading: Option<Reading>, most: f64| {
        reading.is_none_or(|reading| reading.value > 0.0 && reading.value <= most)
    };
    need(up_to(form.sleep_hours, MOST_HOURS), CheckInWrong::SleepHours);
    need(up_to(form.resting_heart_rate, MOST_BEATS), CheckInWrong::HeartRate);
    need(up_to(form.hrv, MOST_HRV), CheckInWrong::Hrv);
    if !wrong.is_empty() {
        return Err(wrong);
    }
    form.trigger = form.trigger.trim().to_string();
    Ok(form)
}

#[cfg(test)]
mod tests {
    use super::*;

    fn read(value: f64) -> Option<Reading> {
        Some(Reading { value, source: Source::Device })
    }

    #[test]
    fn the_names_in_the_database_never_change() {
        let keys = PrivateKind::ALL.map(PrivateKind::key);
        assert_eq!(keys, ["cycle", "postpartum", "medication", "supplements"]);
    }

    #[test]
    fn nothing_has_to_be_filled_in() {
        assert_eq!(check_in(CheckIn::default()), Ok(CheckIn::default()));
        assert_eq!(serde_json::to_string(&CheckIn::default()).unwrap(), "{}");
        assert_eq!(serde_json::from_str::<CheckIn>("{}").unwrap(), CheckIn::default());
    }

    #[test]
    fn the_limits_are_those_of_1x() {
        let fine = |form: CheckIn| check_in(form).is_ok();
        for (value, good) in [(0, false), (1, true), (5, true), (6, false)] {
            assert_eq!(fine(CheckIn { sleep_quality: Some(value), ..Default::default() }), good);
            assert_eq!(fine(CheckIn { energy: Some(value), ..Default::default() }), good);
            assert_eq!(fine(CheckIn { recovery: Some(value), ..Default::default() }), good);
        }
        for (value, good) in [(0, true), (10, true), (11, false)] {
            assert_eq!(fine(CheckIn { discomfort: Some(value), ..Default::default() }), good);
        }
        for (value, hours, beats, hrv) in [
            (0.0, false, false, false),
            (f64::NAN, false, false, false),
            (0.5, true, true, true),
            (24.0, true, true, true),
            (24.1, false, true, true),
            (300.0, false, true, true),
            (300.5, false, false, true),
            (3000.0, false, false, true),
            (3000.5, false, false, false),
        ] {
            let form = CheckIn { sleep_hours: read(value), ..Default::default() };
            assert_eq!(fine(form), hours, "{value} hours");
            let form = CheckIn { resting_heart_rate: read(value), ..Default::default() };
            assert_eq!(fine(form), beats, "{value} beats");
            assert_eq!(fine(CheckIn { hrv: read(value), ..Default::default() }), hrv, "{value} ms");
        }
    }

    #[test]
    fn everything_that_is_wrong_is_said_at_once() {
        let bad = CheckIn {
            sleep_quality: Some(9),
            discomfort: Some(12),
            trigger: "字".repeat(MAX_WORDS + 1),
            sleep_hours: read(30.0),
            resting_heart_rate: read(-1.0),
            hrv: read(9000.0),
            ..Default::default()
        };
        assert_eq!(
            check_in(bad),
            Err(vec![
                CheckInWrong::Scale,
                CheckInWrong::Discomfort,
                CheckInWrong::Words,
                CheckInWrong::SleepHours,
                CheckInWrong::HeartRate,
                CheckInWrong::Hrv,
            ])
        );
    }

    #[test]
    fn the_place_and_the_cause_go_with_the_discomfort() {
        let hurts = CheckIn {
            discomfort: Some(3),
            part: Some(BodyPart::Knee),
            trigger: " deep squats ".into(),
            ..Default::default()
        };
        let kept = check_in(hurts.clone()).unwrap();
        assert_eq!((kept.part, kept.trigger.as_str()), (Some(BodyPart::Knee), "deep squats"));
        for discomfort in [None, Some(0)] {
            let kept = check_in(CheckIn { discomfort, ..hurts.clone() }).unwrap();
            assert_eq!(kept, CheckIn { discomfort, ..Default::default() });
        }
    }

    #[test]
    fn what_is_kept_can_be_read_again() {
        let form = CheckIn {
            sleep_quality: Some(4),
            discomfort: Some(2),
            part: Some(BodyPart::Back),
            hrv: read(62.0),
            ..Default::default()
        };
        let json = serde_json::to_string(&form).unwrap();
        let hrv = r#"{"value":62.0,"source":"device"}"#;
        assert_eq!(
            json,
            format!(r#"{{"sleep_quality":4,"discomfort":2,"part":"back","hrv":{hrv}}}"#)
        );
        assert_eq!(serde_json::from_str::<CheckIn>(&json).unwrap(), form);
    }
}
