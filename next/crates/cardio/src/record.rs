//! A finished activity: when, how long and what was measured.

use std::collections::BTreeSet;

use serde::{Deserialize, Serialize};

use crate::activity::Activity;
use crate::metric::{Metric, Metrics, calculated};

pub const MAX_NOTE: usize = 500;

/// Where the numbers come from.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "lowercase")]
pub enum Source {
    /// Typed in.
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

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct Record {
    pub id: String,
    pub activity: String,
    /// What the activity was called then, for when it is no longer known.
    pub name: String,
    /// Milliseconds since 1970.
    pub at: i64,
    /// Only what was measured or typed in. The speed and the pace that follow from the rest
    /// are not kept: see [`Record::shown`].
    pub metrics: Metrics,
    /// The time with the pauses, in seconds.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub elapsed: Option<f64>,
    #[serde(default, skip_serializing_if = "String::is_empty")]
    pub note: String,
    pub source: Source,
    /// The SHA-256 of the file it came from.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub file: Option<String>,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord, thiserror::Error)]
pub enum RecordWrong {
    #[error("{0:?} is missing")]
    Missing(Metric),
    #[error("{0:?} is out of range")]
    Range(Metric),
    #[error("{0:?} is not measured in this activity")]
    Unknown(Metric),
    #[error("the average heart rate is above the highest")]
    HeartRates,
    #[error("the time with pauses is shorter than the time without")]
    Elapsed,
    #[error("a note has at most {MAX_NOTE} characters")]
    Note,
    #[error("the time has not come yet")]
    Future,
}

impl Record {
    /// The record as it is kept, with no spaces around the note, or everything that is wrong
    /// with it. `now`: a clock that is a minute ahead is no mistake of the lifter.
    pub fn check(mut self, activity: &Activity, now: i64) -> Result<Self, BTreeSet<RecordWrong>> {
        self.note = self.note.trim().to_string();
        let mut wrong = BTreeSet::new();
        for metric in &activity.required {
            if !self.metrics.contains_key(metric) {
                wrong.insert(RecordWrong::Missing(*metric));
            }
        }
        for (metric, value) in &self.metrics {
            if !metric.is_calculated() && !activity.allows(*metric) {
                wrong.insert(RecordWrong::Unknown(*metric));
            }
            if !metric.allows(*value) {
                wrong.insert(RecordWrong::Range(*metric));
            }
        }
        let value = |metric| self.metrics.get(&metric).copied();
        if let (Some(average), Some(most)) = (value(Metric::HeartRate), value(Metric::MaxHeartRate))
            && average > most
        {
            wrong.insert(RecordWrong::HeartRates);
        }
        let moving = value(Metric::Duration).unwrap_or(0.0);
        let (_, longest) = Metric::Duration.limits();
        if self.elapsed.is_some_and(|elapsed| !(moving..=longest).contains(&elapsed)) {
            wrong.insert(RecordWrong::Elapsed);
        }
        if self.note.chars().count() > MAX_NOTE {
            wrong.insert(RecordWrong::Note);
        }
        if self.at > now + 60_000 {
            wrong.insert(RecordWrong::Future);
        }
        if wrong.is_empty() { Ok(self) } else { Err(wrong) }
    }

    /// Everything there is to show: what was measured, and the speed and the pace that follow
    /// from it where they were not.
    pub fn shown(&self) -> Metrics {
        let mut metrics = calculated(&self.metrics);
        metrics.extend(self.metrics.iter().map(|(metric, value)| (*metric, *value)));
        metrics
    }

    pub fn seconds(&self) -> f64 {
        self.metrics.get(&Metric::Duration).copied().unwrap_or(0.0)
    }

    pub fn metres(&self) -> Option<f64> {
        self.metrics.get(&Metric::Distance).copied()
    }

    /// Whether both look like the same activity, recorded twice: they began within two
    /// minutes of each other, took the same time to 2 %, and the same way to 1 % when both
    /// know it.
    pub fn looks_like(&self, other: &Self) -> bool {
        let close =
            |a: f64, b: f64, share: f64, least: f64| (a - b).abs() <= least.max(a.max(b) * share);
        self.activity == other.activity
            && (self.at - other.at).abs() <= 120_000
            && close(self.seconds(), other.seconds(), 0.02, 3.0)
            && match (self.metres(), other.metres()) {
                (Some(a), Some(b)) => close(a, b, 0.01, 20.0),
                _ => true,
            }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::activity::built_in;

    const NOW: i64 = 1_797_741_200_000;

    fn activity(id: &str) -> Activity {
        built_in().into_iter().find(|activity| activity.id == id).unwrap()
    }

    fn run(seconds: f64, metres: f64) -> Record {
        Record {
            id: "r".into(),
            activity: "cardio:running".into(),
            name: "Running".into(),
            at: NOW,
            metrics: [(Metric::Duration, seconds), (Metric::Distance, metres)].into(),
            elapsed: None,
            note: String::new(),
            source: Source::Manual,
            file: None,
        }
    }

    fn wrong(record: Record, of: &str) -> Vec<RecordWrong> {
        record.check(&activity(of), NOW).err().unwrap_or_default().into_iter().collect()
    }

    fn with(record: &Record, more: &[(Metric, f64)]) -> Record {
        let mut record = record.clone();
        record.metrics.extend(more.iter().copied());
        record
    }

    #[test]
    fn a_record_needs_what_its_activity_requires() {
        use Metric::*;
        assert_eq!(wrong(run(1500.0, 5000.0), "cardio:running"), []);
        let time = Record { metrics: [(Duration, 1500.0)].into(), ..run(1.0, 1.0) };
        assert_eq!(wrong(time.clone(), "cardio:running"), [RecordWrong::Missing(Distance)]);
        assert_eq!(wrong(time.clone(), "cardio:boxing"), []);
        assert_eq!(
            wrong(time.clone(), "cardio:incline-walking"),
            [RecordWrong::Missing(Speed), RecordWrong::Missing(Incline)]
        );
        let walk = with(&time, &[(Speed, 1.5), (Incline, 12.0)]);
        assert_eq!(wrong(walk, "cardio:incline-walking"), []);
        // Speed and pace may always be there; what the activity does not know may not.
        assert_eq!(wrong(with(&time, &[(Speed, 1.5), (Pace, 400.0)]), "cardio:boxing"), []);
        assert_eq!(
            wrong(with(&time, &[(Incline, 5.0)]), "cardio:boxing"),
            [RecordWrong::Unknown(Incline)]
        );
    }

    #[test]
    fn numbers_nobody_can_have_are_refused() {
        use Metric::*;
        let good = run(1500.0, 5000.0);
        let check = |record| wrong(record, "cardio:running");
        assert_eq!(check(with(&good, &[(Duration, 0.0)])), [RecordWrong::Range(Duration)]);
        assert_eq!(check(with(&good, &[(HeartRate, 20.0)])), [RecordWrong::Range(HeartRate)]);
        let beats = |average, most| with(&good, &[(HeartRate, average), (MaxHeartRate, most)]);
        assert_eq!(check(beats(170.0, 160.0)), [RecordWrong::HeartRates]);
        assert_eq!(check(beats(170.0, 170.0)), []);
        let elapsed = |seconds| Record { elapsed: Some(seconds), ..good.clone() };
        assert_eq!(check(elapsed(1499.0)), [RecordWrong::Elapsed]);
        assert_eq!(check(elapsed(1500.0)), []);
        assert_eq!(check(elapsed(604_800.0)), []);
        assert_eq!(check(elapsed(604_801.0)), [RecordWrong::Elapsed]);
        assert_eq!(check(elapsed(f64::NAN)), [RecordWrong::Elapsed]);
        let note = |length| Record { note: "字".repeat(length) + " ", ..good.clone() };
        assert_eq!(check(note(500)), []);
        assert_eq!(check(note(501)), [RecordWrong::Note]);
        assert_eq!(note(3).check(&activity("cardio:running"), NOW).unwrap().note, "字字字");
        assert_eq!(check(Record { at: NOW + 60_000, ..good.clone() }), []);
        assert_eq!(check(Record { at: NOW + 60_001, ..good.clone() }), [RecordWrong::Future]);
    }

    #[test]
    fn a_measured_pace_wins_over_a_calculated_one() {
        use Metric::*;
        let shown = run(1500.0, 5000.0).shown();
        assert_eq!(shown[&Pace], 300.0);
        assert_eq!(shown.len(), 4);
        // A watch that leaves out the stops knows better.
        let measured = with(&run(1500.0, 5000.0), &[(Pace, 280.0)]).shown();
        assert_eq!(measured[&Pace], 280.0);
    }

    #[test]
    fn the_same_run_twice_is_noticed() {
        let first = run(1500.0, 5000.0);
        let like = |record: &Record| first.looks_like(record) && record.looks_like(&first);
        assert!(like(&first));
        assert!(like(&Record { at: NOW - 120_000, ..run(1530.0, 5050.0) }));
        assert!(!like(&Record { at: NOW + 120_001, ..first.clone() }));
        assert!(!like(&run(1532.0, 5000.0)));
        assert!(!like(&run(1500.0, 5051.0)));
        assert!(!like(&Record { activity: "cardio:cycling".into(), ..first.clone() }));
        let unknown = Record { metrics: [(Metric::Duration, 1500.0)].into(), ..first.clone() };
        assert!(like(&unknown));
        // Of something short, three seconds and twenty metres.
        assert!(run(60.0, 100.0).looks_like(&run(63.0, 120.0)));
        assert!(!run(60.0, 100.0).looks_like(&run(63.1, 120.0)));
        assert!(!run(60.0, 100.0).looks_like(&run(63.0, 120.1)));
    }

    #[test]
    fn what_is_kept_can_be_read_again() {
        let json = serde_json::to_string(&run(1500.0, 5000.0)).unwrap();
        let expected = r#"{"id":"r","activity":"cardio:running","name":"Running","at":1797741200000,"metrics":{"durationSeconds":1500.0,"distanceMeters":5000.0},"source":"manual"}"#;
        assert_eq!(json, expected);
        let full = Record {
            elapsed: Some(1700.0),
            note: "windy".into(),
            source: Source::Fit,
            file: Some("ab12".into()),
            ..run(1500.0, 5000.0)
        };
        let json = serde_json::to_string(&full).unwrap();
        assert_eq!(serde_json::from_str::<Record>(&json).unwrap(), full);
    }
}
