/// How a date is written that does not begin with the year.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub enum DateOrder {
    /// Only dates that can be read in one way: with the year first, or a day above 12.
    #[default]
    YearFirst,
    /// 31/12/2025
    DayFirst,
    /// 12/31/2025
    MonthFirst,
}

/// A time as the clock on the wall said it.
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub struct LocalTime {
    /// Days since 1970-01-01.
    pub day: i64,
    /// Milliseconds since midnight. `None`: only the day is known.
    pub time: Option<i64>,
    /// Minutes east of UTC, when the table says it.
    pub offset: Option<i32>,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct NotADate;

const DAY_MS: f64 = 86_400_000.0;

/// Reads the date of a cell. A spreadsheet has dates as numbers, counted from 1900 or, in
/// old files of a Mac (`from_1904`), from 1904.
pub fn read_date(text: &str, order: DateOrder, from_1904: bool) -> Result<LocalTime, NotADate> {
    let text = text.trim();
    if let Ok(number) = text.parse::<f64>() {
        return of_number(number, from_1904).ok_or(NotADate);
    }
    let (date, time) = match text.find(|c: char| c == 'T' || c.is_whitespace()) {
        Some(at) => (&text[..at], text[at + 1..].trim()),
        // 2025年3月1日18:00
        None => match text.find('日') {
            Some(at) => text.split_at(at + '日'.len_utf8()),
            None => (text, ""),
        },
    };
    let day = of_date(date, order).ok_or(NotADate)?;
    if time.is_empty() {
        return Ok(LocalTime { day, time: None, offset: None });
    }
    let (time, offset) = of_time(time).ok_or(NotADate)?;
    Ok(LocalTime { day, time: Some(time), offset })
}

/// The time of day in a cell of its own, in milliseconds since midnight. A spreadsheet has
/// it as a part of a day.
pub fn read_time(text: &str) -> Result<i64, NotADate> {
    let text = text.trim();
    if let Ok(part) = text.parse::<f64>() {
        let time = (part * DAY_MS).round() as i64;
        return (0.0..1.0).contains(&part).then_some(time).ok_or(NotADate);
    }
    match of_time(text) {
        Some((time, None)) => Ok(time),
        _ => Err(NotADate),
    }
}

fn of_number(number: f64, from_1904: bool) -> Option<LocalTime> {
    if !(1.0..100_000.0).contains(&number) {
        return None;
    }
    let whole = number.floor() as i64;
    // Day 1 is 1900-01-01, and day 60 is the 29th of February 1900, which never was.
    let first = if from_1904 { days(1904, 1, 1)? } else { days(1899, 12, 30)? };
    let day = match whole {
        60 if !from_1904 => return None,
        1..60 if !from_1904 => first + 1 + whole,
        _ => first + whole,
    };
    let time = ((number - number.floor()) * DAY_MS).round() as i64;
    Some(LocalTime { day, time: (time > 0).then_some(time), offset: None })
}

fn of_date(text: &str, order: DateOrder) -> Option<i64> {
    let text = text.strip_suffix('日').unwrap_or(text);
    let parts: Vec<&str> = text.split(['-', '/', '.', '年', '月']).collect();
    let [first, second, third] = parts[..] else { return None };
    let number = |text: &str, most: usize| -> Option<i64> {
        let digits = text.bytes().all(|b| b.is_ascii_digit());
        (digits && (1..=most).contains(&text.len())).then(|| text.parse().ok()).flatten()
    };
    let (year, month, day) = if first.len() == 4 {
        (number(first, 4)?, number(second, 2)?, number(third, 2)?)
    } else {
        let (first, second) = (number(first, 2)?, number(second, 2)?);
        if third.len() != 4 {
            return None;
        }
        let year = number(third, 4)?;
        match order {
            DateOrder::DayFirst => (year, second, first),
            DateOrder::MonthFirst => (year, first, second),
            DateOrder::YearFirst if first > 12 => (year, second, first),
            DateOrder::YearFirst if second > 12 => (year, first, second),
            DateOrder::YearFirst => return None,
        }
    };
    (1900..=2200).contains(&year).then(|| days(year, month, day)).flatten()
}

/// `18:30`, `18:30:05.250`, with `Z` or `+09:00` after it. Milliseconds since midnight.
fn of_time(text: &str) -> Option<(i64, Option<i32>)> {
    let (clock, offset) = match text.find(['Z', '+', '-']) {
        Some(at) => (&text[..at], Some(of_offset(&text[at..])?)),
        None => (text, None),
    };
    let parts: Vec<&str> = clock.trim().split(':').collect();
    let two = |text: &str| -> Option<i64> {
        let digits = text.bytes().all(|b| b.is_ascii_digit());
        (digits && (1..=2).contains(&text.len())).then(|| text.parse().ok()).flatten()
    };
    let (hours, minutes, seconds) = match parts[..] {
        [hours, minutes] => (two(hours)?, two(minutes)?, 0),
        [hours, minutes, seconds] => {
            let (whole, part) = seconds.split_once('.').unwrap_or((seconds, "0"));
            let part: String = part.chars().chain("000".chars()).take(3).collect();
            let part: i64 = part.parse().ok().filter(|part| *part >= 0)?;
            let whole = two(whole).filter(|seconds| *seconds < 60)?;
            (two(hours)?, two(minutes)?, whole * 1000 + part)
        }
        _ => return None,
    };
    let fits = hours < 24 && minutes < 60;
    fits.then_some(((hours * 60 + minutes) * 60_000 + seconds, offset))
}

fn of_offset(text: &str) -> Option<i32> {
    if text == "Z" {
        return Some(0);
    }
    let digits: String = text[1..].chars().filter(|c| *c != ':').collect();
    if digits.len() != 4 || !digits.bytes().all(|b| b.is_ascii_digit()) {
        return None;
    }
    let number: i32 = digits.parse().ok()?;
    let minutes = number / 100 * 60 + number % 100;
    Some(if text.starts_with('-') { -minutes } else { minutes })
}

/// Days since 1970-01-01, as Howard Hinnant's `days_from_civil`. `None` for a day the
/// calendar does not have.
fn days(year: i64, month: i64, day: i64) -> Option<i64> {
    let leap = year % 4 == 0 && (year % 100 != 0 || year % 400 == 0);
    let last = match month {
        2 if leap => 29,
        2 => 28,
        4 | 6 | 9 | 11 => 30,
        1..=12 => 31,
        _ => return None,
    };
    if !(1..=last).contains(&day) {
        return None;
    }
    let year = if month <= 2 { year - 1 } else { year };
    let era = year.div_euclid(400);
    let of_era = year.rem_euclid(400);
    let from_march = (month + 9) % 12;
    let of_year = (153 * from_march + 2) / 5 + day - 1;
    Some(era * 146_097 + of_era * 365 + of_era / 4 - of_era / 100 + of_year - 719_468)
}
