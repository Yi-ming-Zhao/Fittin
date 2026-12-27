//! What can be measured about cardio, in the units it is kept in: metres, seconds, metres
//! per second. The keys and the limits are those of 1.x.

use std::collections::BTreeMap;

use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Hash, Serialize, Deserialize)]
pub enum Metric {
    /// The time spent moving, in seconds. Pauses do not count.
    #[serde(rename = "durationSeconds")]
    Duration,
    /// In metres.
    #[serde(rename = "distanceMeters")]
    Distance,
    /// In metres per second.
    #[serde(rename = "averageSpeedMps")]
    Speed,
    /// In seconds per kilometre.
    #[serde(rename = "paceSecondsPerKm")]
    Pace,
    /// In percent.
    #[serde(rename = "inclinePercent")]
    Incline,
    /// In beats per minute.
    #[serde(rename = "averageHeartRateBpm")]
    HeartRate,
    #[serde(rename = "maxHeartRateBpm")]
    MaxHeartRate,
    /// Per minute.
    #[serde(rename = "cadencePerMinute")]
    Cadence,
    /// In metres.
    #[serde(rename = "elevationGainMeters")]
    Ascent,
    /// In kilocalories.
    #[serde(rename = "caloriesKcal")]
    Calories,
    #[serde(rename = "steps")]
    Steps,
    /// Per minute.
    #[serde(rename = "strokesPerMinute")]
    Strokes,
    /// In metres.
    #[serde(rename = "poolLengthMeters")]
    PoolLength,
    /// The level the machine is set to.
    #[serde(rename = "resistanceLevel")]
    Resistance,
    /// In watts.
    #[serde(rename = "averagePowerWatts")]
    Power,
}

pub type Metrics = BTreeMap<Metric, f64>;

impl Metric {
    /// In the order they are asked for and shown.
    pub const ALL: [Self; 15] = [
        Self::Duration,
        Self::Distance,
        Self::Speed,
        Self::Pace,
        Self::Incline,
        Self::HeartRate,
        Self::MaxHeartRate,
        Self::Cadence,
        Self::Ascent,
        Self::Calories,
        Self::Steps,
        Self::Strokes,
        Self::PoolLength,
        Self::Resistance,
        Self::Power,
    ];

    /// The least and the most it can be. A heart that does not beat was not measured, and a
    /// rider can go downhill faster than a kilometre a minute.
    pub const fn limits(self) -> (f64, f64) {
        match self {
            Self::Duration => (0.001, 604_800.0),
            Self::Distance => (0.0, 1_000_000.0),
            Self::Speed => (0.0, 50.0),
            Self::Pace => (10.0, 7200.0),
            Self::Incline => (0.0, 40.0),
            Self::HeartRate | Self::MaxHeartRate => (30.0, 260.0),
            Self::Cadence => (0.0, 400.0),
            Self::Ascent => (0.0, 20_000.0),
            Self::Calories => (0.0, 30_000.0),
            Self::Steps => (0.0, 1_000_000.0),
            Self::Strokes => (0.0, 200.0),
            Self::PoolLength => (10.0, 100.0),
            Self::Resistance => (0.0, 100.0),
            Self::Power => (0.0, 3000.0),
        }
    }

    /// `false` for what is not a number, too.
    pub fn allows(self, value: f64) -> bool {
        let (least, most) = self.limits();
        value >= least && value <= most
    }

    /// It follows from the time and the distance, so nobody is asked for it when both are
    /// there.
    pub const fn is_calculated(self) -> bool {
        matches!(self, Self::Speed | Self::Pace)
    }
}

/// The speed and the pace that follow from the time and the distance. Nothing without both,
/// and nothing for a distance of 0: a pace is never made up.
pub fn calculated(metrics: &Metrics) -> Metrics {
    let time = metrics.get(&Metric::Duration).copied().unwrap_or(0.0);
    let distance = metrics.get(&Metric::Distance).copied().unwrap_or(0.0);
    let mut found = Metrics::new();
    if distance > 0.0 {
        found.insert(Metric::Speed, distance / time);
        found.insert(Metric::Pace, time * 1000.0 / distance);
        // A few steps in an hour have no pace worth the name, and no time has none at all.
        found.retain(|metric, value| metric.allows(*value));
    }
    found
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn without_a_time_or_a_distance_nothing_follows() {
        let of = |time, distance| {
            calculated(&Metrics::from([(Metric::Duration, time), (Metric::Distance, distance)]))
        };
        assert_eq!(of(100.0, 400.0), [(Metric::Speed, 4.0), (Metric::Pace, 250.0)].into());
        for (time, distance) in [(0.0, 400.0), (100.0, 0.0), (0.0, 0.0)] {
            assert_eq!(of(time, distance), Metrics::new());
        }
    }

    #[test]
    fn the_limits_are_inside() {
        for metric in Metric::ALL {
            let (least, most) = metric.limits();
            assert!(metric.allows(least) && metric.allows(most), "{metric:?}");
            assert!(!metric.allows(least - 0.001) && !metric.allows(most + 0.001), "{metric:?}");
            assert!(!metric.allows(f64::NAN) && !metric.allows(f64::INFINITY));
        }
        assert!(!Metric::Duration.allows(0.0));
        assert!(!Metric::HeartRate.allows(0.0), "not measured");
    }

    #[test]
    fn speed_and_pace_follow_from_time_and_distance() {
        let run = Metrics::from([(Metric::Duration, 1500.0), (Metric::Distance, 5000.0)]);
        let found = calculated(&run);
        assert_eq!(found[&Metric::Pace], 300.0);
        assert!((found[&Metric::Speed] - 10.0 / 3.0).abs() < 1e-12);
        for (time, distance) in [(1500.0, 0.0), (0.0, 5000.0)] {
            let nothing = Metrics::from([(Metric::Duration, time), (Metric::Distance, distance)]);
            assert!(calculated(&nothing).is_empty());
        }
        assert!(calculated(&Metrics::from([(Metric::Duration, 60.0)])).is_empty());
        // One metre in ten seconds: a speed, and a pace nobody has.
        let slow = Metrics::from([(Metric::Duration, 10.0), (Metric::Distance, 1.0)]);
        assert_eq!(calculated(&slow).keys().copied().collect::<Vec<_>>(), [Metric::Speed]);
        let calculated: Vec<_> = Metric::ALL.into_iter().filter(|m| m.is_calculated()).collect();
        assert_eq!(calculated, [Metric::Speed, Metric::Pace]);
    }

    #[test]
    fn the_keys_are_those_of_1x() {
        let keys: Vec<String> =
            Metric::ALL.iter().map(|metric| serde_json::to_string(metric).unwrap()).collect();
        assert_eq!(keys[0], r#""durationSeconds""#);
        assert_eq!(keys[7], r#""cadencePerMinute""#);
        assert_eq!(keys[14], r#""averagePowerWatts""#);
    }
}
