//! Days as the lifter and the model write them. The core has no time zone: the app says how
//! far its local time is ahead of UTC.

use super::{No, no};

const MINUTE: i64 = 60_000;
const DAY: i64 = 86_400_000;
const WEEKDAYS: [&str; 7] = ["Thu", "Fri", "Sat", "Sun", "Mon", "Tue", "Wed"];

/// The year, month and day of a day counted from 1970-01-01 (Howard Hinnant's
/// `civil_from_days`).
fn civil(days: i64) -> (i64, i64, i64) {
    let days = days + 719_468;
    let era = days.div_euclid(146_097);
    let of_era = days.rem_euclid(146_097);
    let year_of_era = (of_era - of_era / 1460 + of_era / 36_524 - of_era / 146_096) / 365;
    let of_year = of_era - (365 * year_of_era + year_of_era / 4 - year_of_era / 100);
    // Months from March.
    let from_march = (5 * of_year + 2) / 153;
    let day = of_year - (153 * from_march + 2) / 5 + 1;
    let month = if from_march < 10 { from_march + 3 } else { from_march - 9 };
    (year_of_era + era * 400 + i64::from(month <= 2), month, day)
}

/// The day counted from 1970-01-01 (Howard Hinnant's `days_from_civil`).
fn days(year: i64, month: i64, day: i64) -> i64 {
    let year = year - i64::from(month <= 2);
    let era = year.div_euclid(400);
    let of_era = year.rem_euclid(400);
    let from_march = if month > 2 { month - 3 } else { month + 9 };
    let of_year = (153 * from_march + 2) / 5 + day - 1;
    era * 146_097 + of_era * 365 + of_era / 4 - of_era / 100 + of_year - 719_468
}

/// The local day a time is in, counted from 1970-01-01.
pub(super) fn day(at: i64, offset_ms: i64) -> i64 {
    (at + offset_ms).div_euclid(DAY)
}

/// The Monday of the week of a day.
pub(super) fn monday(day: i64) -> i64 {
    // 1970-01-01 was a Thursday.
    day - (day + 3).rem_euclid(7)
}

/// `2026-12-31`.
pub(super) fn iso(day: i64) -> String {
    let (year, month, day) = civil(day);
    format!("{year:04}-{month:02}-{day:02}")
}

/// `2026-12-31 Thu`.
pub(super) fn named(day: i64) -> String {
    format!("{} {}", iso(day), WEEKDAYS[day.rem_euclid(7) as usize])
}

/// `18:30`.
pub(super) fn clock(at: i64, offset_ms: i64) -> String {
    let minutes = (at + offset_ms).rem_euclid(DAY) / MINUTE;
    format!("{:02}:{:02}", minutes / 60, minutes % 60)
}

/// `2026-12-31T18:30:05Z`.
pub(super) fn utc(at: i64) -> String {
    let seconds = at.rem_euclid(DAY) / 1000 % 60;
    format!("{}T{}:{seconds:02}Z", iso(day(at, 0)), clock(at, 0))
}

/// The time of `2026-12-31` and `18:30` where the lifter is.
pub(super) fn at(date: &str, time: Option<&str>, offset_ms: i64) -> Result<i64, No> {
    let numbers = |text: &str, sign: char| -> Option<Vec<i64>> {
        // As small numbers: no date is so far away that counting its days overflows.
        text.trim().split(sign).map(|part| part.parse::<i16>().ok().map(i64::from)).collect()
    };
    let day = match numbers(date, '-').as_deref() {
        // The day exists when it can be written back: there is no month 13 and no 30 February.
        Some(&[year, month, day]) => {
            Some(days(year, month, day)).filter(|days| civil(*days) == (year, month, day))
        }
        _ => None,
    };
    let Some(day) = day else {
        return no(format!("{date:?} is not a day such as 2026-12-31"));
    };
    let minutes = match time.map(|time| numbers(time, ':')) {
        None => 12 * 60,
        Some(Some(time)) => match time[..] {
            [hour @ 0..24, minute @ 0..60] => hour * 60 + minute,
            _ => return no("a time is written like 18:30"),
        },
        Some(None) => return no("a time is written like 18:30"),
    };
    Ok(day * DAY + minutes * MINUTE - offset_ms)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn days_go_there_and_back() {
        for (day, text) in [
            (0, "1970-01-01 Thu"),
            (-1, "1969-12-31 Wed"),
            (59, "1970-03-01 Sun"),
            (11_016, "2000-02-29 Tue"),
            (20_454, "2026-01-01 Thu"),
            (20_818, "2026-12-31 Thu"),
        ] {
            assert_eq!(named(day), text);
            assert_eq!(at(&text[..10], Some("00:00"), 0), Ok(day * DAY));
        }
        for day in -150_000..150_000 {
            let (year, month, of_month) = civil(day);
            assert_eq!(days(year, month, of_month), day);
        }
    }

    #[test]
    fn a_time_is_local() {
        let tokyo = 9 * 60 * MINUTE;
        // 2026-12-27 01:30 in Tokyo is still the 26th in UTC.
        let time = at("2026-12-27", Some("01:30"), tokyo).unwrap();
        assert_eq!(utc(time), "2026-12-26T16:30:00Z");
        assert_eq!(
            (iso(day(time, tokyo)), clock(time, tokyo)),
            ("2026-12-27".into(), "01:30".into())
        );
        assert_eq!(utc(time + 5_999), "2026-12-26T16:30:05Z");
        assert_eq!(at("2026-12-27", None, 0).map(|at| clock(at, 0)), Ok("12:00".into()));
    }

    #[test]
    fn a_week_starts_on_monday() {
        let week: Vec<String> = (0..8).map(|day| named(monday(20_814 + day))).collect();
        assert_eq!(named(20_814), "2026-12-27 Sun");
        assert_eq!(week[0], "2026-12-21 Mon");
        assert!(week[1..].iter().all(|monday| monday == "2026-12-28 Mon"), "{week:?}");
    }

    #[test]
    fn what_is_no_day_or_time_is_refused() {
        for date in [
            "",
            "2026-02-30",
            "2026-13-01",
            "2026-00-10",
            "27 Dec",
            "2026-12",
            "2026-1-0",
            "9000000000000000000-1-1",
            "2026-9000000000000000000-1",
        ] {
            assert!(at(date, None, 0).is_err(), "{date}");
        }
        for time in ["", "24:00", "12:60", "noon", "12", "-1:00", "12:00:00"] {
            assert!(at("2026-12-27", Some(time), 0).is_err(), "{time}");
        }
    }
}
