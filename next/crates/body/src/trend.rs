//! How a value goes over time.
//!
//! The average at a day is that of the seven days up to it. Someone who weighs in twice
//! on one day does not make that day count twice: a day is the mean of its values.

const DAY_MS: i64 = 86_400_000;
/// The days an average is taken over.
const WEEK: i64 = 7;
/// One value is not an average.
const LEAST: u32 = 2;

/// The day a moment is in, counted from 1970-01-01, where the clocks are `offset_ms` ahead
/// of UTC.
pub fn local_day(at: i64, offset_ms: i64) -> i64 {
    (at + offset_ms).div_euclid(DAY_MS)
}

/// A day with at least one value.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Day {
    /// Counted from 1970-01-01.
    pub day: i64,
    /// The mean of its values.
    pub value: f64,
    /// The mean of the days with a value among the seven up to this one.
    pub average: f64,
}

/// The days of these values, oldest first. `values`: the day and the value, in any order.
pub fn by_day(values: impl IntoIterator<Item = (i64, f64)>) -> Vec<Day> {
    let mut values: Vec<(i64, f64)> = values.into_iter().collect();
    values.sort_by_key(|(day, _)| *day);
    let mut days: Vec<Day> = Vec::new();
    for same in values.chunk_by(|a, b| a.0 == b.0) {
        let value = same.iter().map(|(_, value)| value).sum::<f64>() / same.len() as f64;
        days.push(Day { day: same[0].0, value, average: value });
    }
    for at in 0..days.len() {
        let (sum, count) = window(&days[..=at], days[at].day);
        days[at].average = sum / f64::from(count);
    }
    days
}

/// The sum and the number of the days with a value among the seven up to `day`. `days`:
/// oldest first.
fn window(days: &[Day], day: i64) -> (f64, u32) {
    let up_to = days.iter().rev().skip_while(|each| each.day > day);
    let inside = up_to.take_while(|each| each.day > day - WEEK);
    inside.fold((0.0, 0), |(sum, count), each| (sum + each.value, count + 1))
}

/// The week up to the last value, next to the week before it.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Week {
    /// The mean of the days that were measured.
    pub average: f64,
    pub days: u32,
    /// The average of the seven days before. `None` when fewer than two of them were
    /// measured.
    pub before: Option<f64>,
}

/// `None` when only one day of the last seven was measured: a single value is no trend.
pub fn week(days: &[Day]) -> Option<Week> {
    let last = days.last()?.day;
    let mean = |day| {
        let (sum, count) = window(days, day);
        (count >= LEAST).then(|| (sum / f64::from(count), count))
    };
    let (average, count) = mean(last)?;
    Some(Week { average, days: count, before: mean(last - WEEK).map(|(average, _)| average) })
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_day_begins_at_midnight_where_the_lifter_is() {
        let tokyo = 9 * 3_600_000;
        // 14:59 and 15:00 UTC are before and after midnight in Tokyo.
        assert_eq!(local_day(DAY_MS - 9 * 3_600_000 - 1, tokyo), 0);
        assert_eq!(local_day(DAY_MS - 9 * 3_600_000, tokyo), 1);
        assert_eq!(local_day(-1, 0), -1);
    }

    #[test]
    fn a_day_with_two_values_counts_once() {
        let days = by_day([(12, 80.0), (10, 82.0), (10, 84.0)]);
        let expected = [
            Day { day: 10, value: 83.0, average: 83.0 },
            Day { day: 12, value: 80.0, average: 81.5 },
        ];
        assert_eq!(days, expected);
        assert_eq!(by_day([]), []);
    }

    #[test]
    fn the_average_is_of_seven_days_and_no_more() {
        let days = by_day([(1, 90.0), (7, 80.0), (8, 82.0)]);
        // On day 7 the first is the seventh day back; on day 8 it is out.
        assert_eq!(days[1].average, 85.0);
        assert_eq!(days[2].average, 81.0);
    }

    #[test]
    fn a_week_is_next_to_the_week_before() {
        let values = [(1, 84.0), (7, 83.0), (8, 82.0), (10, 81.0), (14, 80.0)];
        let days = by_day(values);
        assert_eq!(week(&days), Some(Week { average: 81.0, days: 3, before: Some(83.5) }));
        // One day of the week before is not enough to compare with.
        assert_eq!(week(&days[1..]), Some(Week { average: 81.0, days: 3, before: None }));
    }

    #[test]
    fn one_day_is_no_trend() {
        assert_eq!(week(&[]), None);
        assert_eq!(week(&by_day([(3, 80.0)])), None);
        assert_eq!(week(&by_day([(3, 80.0), (10, 79.0)])), None);
        assert!(week(&by_day([(4, 80.0), (10, 79.0)])).is_some());
    }
}
