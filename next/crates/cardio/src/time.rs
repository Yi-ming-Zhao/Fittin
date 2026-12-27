//! Times as text, the way files write them. Everything else counts milliseconds.

const DAY: i64 = 86_400;

/// Days since 1970-01-01 in the calendar used today. Howard Hinnant's `days_from_civil`.
fn days(year: i64, month: i64, day: i64) -> i64 {
    let year = if month <= 2 { year - 1 } else { year };
    let era = year.div_euclid(400);
    let of_era = year.rem_euclid(400);
    let of_year = (153 * ((month + 9) % 12) + 2) / 5 + day - 1;
    era * 146_097 + of_era * 365 + of_era / 4 - of_era / 100 + of_year - 719_468
}

/// The year, month and day of a day since 1970-01-01: `days` the other way round.
fn civil(days: i64) -> (i64, i64, i64) {
    let days = days + 719_468;
    let era = days.div_euclid(146_097);
    let of_era = days.rem_euclid(146_097);
    let year = (of_era - of_era / 1460 + of_era / 36_524 - of_era / 146_096) / 365;
    let of_year = of_era - (365 * year + year / 4 - year / 100);
    let month = (5 * of_year + 2) / 153;
    let day = of_year - (153 * month + 2) / 5 + 1;
    let month = if month < 10 { month + 3 } else { month - 9 };
    (era * 400 + year + i64::from(month <= 2), month, day)
}

/// `2026-12-20T04:33:20.500Z`; the thousandths only when there are any.
pub fn text(ms: i64) -> String {
    let seconds = ms.div_euclid(1000);
    let (year, month, day) = civil(seconds.div_euclid(DAY));
    let of_day = seconds.rem_euclid(DAY);
    let (hour, minute, second) = (of_day / 3600, of_day / 60 % 60, of_day % 60);
    let thousandths = match ms.rem_euclid(1000) {
        0 => String::new(),
        some => format!(".{some:03}"),
    };
    format!("{year:04}-{month:02}-{day:02}T{hour:02}:{minute:02}:{second:02}{thousandths}Z")
}

const MONTHS: [&str; 12] =
    ["jan", "feb", "mar", "apr", "may", "jun", "jul", "aug", "sep", "oct", "nov", "dec"];

/// Milliseconds since 1970 of a time written as `2026-12-20T13:33:20+09:00`,
/// `2026/12/20 13:33` or `Dec 20, 2026, 1:33:20 PM`. A time that does not say its zone is
/// `offset_ms` ahead of UTC. `None` for anything else, and for a date without a time, which
/// does not say when it was.
pub(crate) fn parse(text: &str, offset_ms: i64) -> Option<i64> {
    let text = text.trim();
    let named = MONTHS
        .iter()
        .position(|month| text.get(..3).is_some_and(|start| start.eq_ignore_ascii_case(month)));
    let (year, month, day, rest) = if let Some(month) = named {
        // Dec 20, 2026, 1:33:20 PM
        let (_, rest) = text.split_once(' ')?;
        let (day, rest) = rest.split_once(',')?;
        let (year, rest) = rest.trim_start().split_once([',', ' '])?;
        (year.parse().ok()?, month as i64 + 1, day.trim().parse().ok()?, rest)
    } else {
        let (date, rest) = text.split_once(['T', 't', ' '])?;
        let mut parts = date.split(['-', '/', '.']).map(|part| part.parse::<i64>().ok());
        let (year, month, day) = (parts.next()??, parts.next()??, parts.next()??);
        // 20/12/2026 or 12/20/2026: nobody knows which.
        if parts.next().is_some() || year < 1000 {
            return None;
        }
        (year, month, day, rest)
    };
    let midnight = days(year, month, day);
    if civil(midnight) != (year, month, day) {
        return None;
    }
    let (clock, zone) = zone(rest.trim())?;
    let ms = midnight * DAY * 1000 + time_of_day(clock)?;
    Some(ms - zone.unwrap_or(offset_ms))
}

/// The beginning of a day written as `2026-12-20` or `2026/12/20`, for a list that does not say
/// when on that day.
pub(crate) fn midnight(text: &str, offset_ms: i64) -> Option<i64> {
    let date = text.trim();
    (!date.contains(' ')).then(|| parse(&format!("{date} 00:00"), offset_ms))?
}

/// The time without its zone, and how far the zone is ahead of UTC in milliseconds.
fn zone(text: &str) -> Option<(&str, Option<i64>)> {
    if let Some(clock) = text.strip_suffix(['Z', 'z']) {
        return Some((clock, Some(0)));
    }
    let Some(at) = text.rfind(['+', '-']) else { return Some((text, None)) };
    let digits: String = text[at + 1..].chars().filter(|c| *c != ':').collect();
    let number: i64 = digits.parse().ok()?;
    let minutes = match digits.len() {
        2 => number * 60,
        4 => number / 100 * 60 + number % 100,
        _ => return None,
    };
    let sign = if text[at..].starts_with('-') { -1 } else { 1 };
    Some((text[..at].trim_end(), Some(sign * minutes * 60_000)))
}

/// Milliseconds since midnight of `13:33`, `13:33:20.5` or `1:33:20 PM`.
fn time_of_day(text: &str) -> Option<i64> {
    let lower = text.to_ascii_lowercase();
    let (clock, half) = match lower.strip_suffix("am").or_else(|| lower.strip_suffix("pm")) {
        Some(clock) => (clock.trim_end(), Some(lower.ends_with("pm"))),
        None => (lower.as_str(), None),
    };
    let mut parts = clock.split(':');
    let hour: i64 = parts.next()?.parse().ok()?;
    let minute: i64 = parts.next()?.parse().ok()?;
    let second: f64 = parts.next().map_or(Some(0.0), |part| part.parse().ok())?;
    let hour = match half {
        // Twelve comes before one.
        Some(afternoon) if (1..=12).contains(&hour) => hour % 12 + i64::from(afternoon) * 12,
        Some(_) => return None,
        None => hour,
    };
    let fits = (0..24).contains(&hour) && (0..60).contains(&minute);
    // A leap second is written as 60.
    let fits = fits && (0.0..61.0).contains(&second) && parts.next().is_none();
    fits.then(|| (hour * 3600 + minute * 60) * 1000 + (second * 1000.0).round() as i64)
}

#[cfg(test)]
mod tests {
    use super::*;

    const TOKYO: i64 = 9 * 3_600_000;
    /// 2026-12-20 04:33:20 UTC.
    const THEN: i64 = 1_797_741_200_000;

    #[test]
    fn times_are_read_the_way_files_write_them() {
        for written in [
            "2026-12-20T04:33:20Z",
            "2026-12-20T04:33:20.000z",
            " 2026-12-20T13:33:20+09:00 ",
            "2026-12-20T13:33:20+0900",
            "2026-12-20 13:33:20 +09",
            "2026-12-19T23:03:20-05:30",
            // Without a zone it is the lifter's own.
            "2026-12-20 13:33:20",
            "2026/12/20 13:33:20",
            "2026.12.20 13:33:20",
            "Dec 20, 2026, 1:33:20 PM",
            "dec 20, 2026 1:33:20 pm",
        ] {
            assert_eq!(parse(written, TOKYO), Some(THEN), "{written}");
        }
        assert_eq!(parse("2026-12-20T04:33", 0), Some(THEN - 20_000));
        assert_eq!(parse("2026-12-20T04:33:20.25Z", 0), Some(THEN + 250));
        assert_eq!(parse("Jan 1, 1970, 12:05 AM", 0), Some(300_000));
        assert_eq!(parse("Jan 1, 1970, 12:05 PM", 0), Some(43_500_000));
        assert_eq!(parse("2026-12-20T04:33:60Z", 0), Some(THEN + 40_000));
        assert_eq!(parse("1000-01-01 00:00", 0).map(text).unwrap(), "1000-01-01T00:00:00Z");
    }

    #[test]
    fn what_is_no_time_is_none() {
        for written in [
            "",
            "bad",
            "2026-12-20",
            "20/12/2026 04:33",
            "20/12/05 04:33",
            "2026-13-20 04:33",
            "2026-02-29 04:33",
            "2026-12-20 24:00",
            "2026-12-20 04:60",
            "2026-12-20 04:33:61",
            "2026-12-20 04",
            "2026-12-20 04:33:20:10",
            "2026-12-20-01 04:33",
            "2026-12-20 04:33+9",
            "Dec 20 2026",
            "Dec 20, 2026, 13:33 PM",
            "Dec 20, 2026, 0:33 AM",
            "2026-12-20 é:33",
            "日期",
        ] {
            assert_eq!(parse(written, 0), None, "{written}");
        }
    }

    #[test]
    fn a_day_begins_at_midnight() {
        let tokyo = THEN - (13 * 3600 + 33 * 60 + 20) * 1000;
        assert_eq!(midnight(" 2026-12-20 ", TOKYO), Some(tokyo));
        assert_eq!(midnight("2026/12/20", TOKYO), Some(tokyo));
        assert_eq!(midnight("2026-12-20 13:33", TOKYO), None);
        assert_eq!(midnight("20/12/2026", TOKYO), None);
    }

    #[test]
    fn a_time_is_written_so_that_it_is_read_again() {
        assert_eq!(text(THEN), "2026-12-20T04:33:20Z");
        assert_eq!(text(THEN + 50), "2026-12-20T04:33:20.050Z");
        assert_eq!(text(-1), "1969-12-31T23:59:59.999Z");
        assert_eq!(text(951_782_400_000), "2000-02-29T00:00:00Z");
        // Every day of 400 years and a bit.
        for day in -1000..147_000 {
            let ms = day * DAY * 1000 + 45_296_000;
            assert_eq!(parse(&text(ms), 1), Some(ms));
        }
    }
}
