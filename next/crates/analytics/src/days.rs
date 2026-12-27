//! Days of the calendar. The core has no time zones: the app says how far its local time
//! is ahead of UTC.

/// A day of the lifter's calendar, counted from 1 January 1970.
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub struct Day(pub i64);

/// A day as it is written.
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub struct Date {
    pub year: i32,
    /// From 1 for January.
    pub month: u32,
    pub day: u32,
}

const DAY_MS: i64 = 86_400_000;
/// Days from 1 March of the year 0 to 1 January 1970.
const TO_1970: i64 = 719_468;
/// Days of 400 years.
const ERA: i64 = 146_097;

impl Day {
    /// The day it is `offset_ms` ahead of UTC at a time in milliseconds since 1970.
    pub fn at(ms: i64, offset_ms: i64) -> Self {
        Self((ms + offset_ms).div_euclid(DAY_MS))
    }

    /// In the calendar used today, also before it was. Howard Hinnant's `civil_from_days`.
    pub fn date(self) -> Date {
        let days = self.0 + TO_1970;
        let era = days.div_euclid(ERA);
        let of_era = days.rem_euclid(ERA);
        let year_of_era = (of_era - of_era / 1460 + of_era / 36_524 - of_era / 146_096) / 365;
        let of_year = of_era - (365 * year_of_era + year_of_era / 4 - year_of_era / 100);
        // Months from March.
        let from_march = (5 * of_year + 2) / 153;
        let day = of_year - (153 * from_march + 2) / 5 + 1;
        let month = if from_march < 10 { from_march + 3 } else { from_march - 9 };
        let year = year_of_era + era * 400 + i64::from(month <= 2);
        Date { year: year as i32, month: month as u32, day: day as u32 }
    }

    /// The Monday of its week.
    pub fn monday(self) -> Self {
        // 1 January 1970 was a Thursday.
        Self(self.0 - (self.0 + 3).rem_euclid(7))
    }

    /// The day this many days later, or earlier.
    pub fn plus(self, days: i64) -> Self {
        Self(self.0 + days)
    }

    /// How many days it is after `other`.
    pub fn since(self, other: Self) -> i64 {
        self.0 - other.0
    }
}

impl Date {
    /// The day it is. `None` for a day no month has, such as 30 February.
    pub fn day(self) -> Option<Day> {
        if !(1..=12).contains(&self.month) || !(1..=31).contains(&self.day) {
            return None;
        }
        let year = i64::from(self.year) - i64::from(self.month <= 2);
        let era = year.div_euclid(400);
        let year_of_era = year.rem_euclid(400);
        let from_march = (i64::from(self.month) + 9) % 12;
        let of_year = (153 * from_march + 2) / 5 + i64::from(self.day) - 1;
        let of_era = year_of_era * 365 + year_of_era / 4 - year_of_era / 100 + of_year;
        let day = Day(era * ERA + of_era - TO_1970);
        (day.date() == self).then_some(day)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn is_leap(year: i32) -> bool {
        (year % 4 == 0 && year % 100 != 0) || year % 400 == 0
    }

    fn days_in(year: i32, month: u32) -> u32 {
        match month {
            2 if is_leap(year) => 29,
            2 => 28,
            4 | 6 | 9 | 11 => 30,
            _ => 31,
        }
    }

    /// Day by day from 1 March 1200 to the end of 2799, both sides of 1970, every day has
    /// the date a calendar counted by hand says, and the date is of that day.
    #[test]
    fn every_day_of_sixteen_centuries_has_its_date() {
        // 1 March 1200 is 281,177 days before 1 January 1970, and was a Wednesday.
        let mut date = Date { year: 1200, month: 3, day: 1 };
        let mut weekday = 2;
        for days in -281_177..=303_150 {
            let day = Day(days);
            assert_eq!(day.date(), date, "day {days}");
            assert_eq!(date.day(), Some(day), "{date:?}");
            assert_eq!(day.since(day.monday()), weekday, "{date:?}");
            weekday = (weekday + 1) % 7;
            date.day += 1;
            if date.day > days_in(date.year, date.month) {
                assert_eq!(date.day(), None, "{date:?}");
                date = Date { month: date.month + 1, day: 1, ..date };
                if date.month > 12 {
                    date = Date { year: date.year + 1, month: 1, day: 1 };
                }
            }
        }
        assert_eq!(date, Date { year: 2800, month: 1, day: 1 });
        assert_eq!(Day(0).date(), Date { year: 1970, month: 1, day: 1 });
        // 21 December 2026 is a Monday.
        let monday = Date { year: 2026, month: 12, day: 21 }.day().unwrap();
        assert_eq!((monday.monday(), monday.plus(6).monday()), (monday, monday));
        assert_eq!(monday.plus(-1).monday(), monday.plus(-7));
    }

    #[test]
    fn a_date_that_no_calendar_has_is_no_day() {
        for (month, day) in [(0, 1), (13, 1), (1, 0), (1, 32), (u32::MAX, 1), (1, u32::MAX)] {
            assert_eq!(Date { year: 2026, month, day }.day(), None, "{month} {day}");
        }
    }

    #[test]
    fn a_day_begins_at_midnight_where_the_lifter_is() {
        let hour = 3_600_000;
        assert_eq!(Day::at(0, 0), Day(0));
        assert_eq!(Day::at(DAY_MS - 1, 0), Day(0));
        assert_eq!(Day::at(DAY_MS, 0), Day(1));
        assert_eq!(Day::at(-1, 0), Day(-1));
        // 15:30 UTC is past midnight in Tokyo, and 03:00 UTC is the day before in New York.
        assert_eq!(Day::at(15 * hour + hour / 2, 9 * hour), Day(1));
        assert_eq!(Day::at(3 * hour, -5 * hour), Day(-1));
    }
}
