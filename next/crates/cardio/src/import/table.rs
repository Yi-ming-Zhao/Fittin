//! Lists of activities as CSV, one on each line. Every app has headings of its own, so the
//! columns are guessed and the lifter can say otherwise.

use std::collections::BTreeMap;

use super::{Found, ImportError, Note, Read, activity_called};
use crate::metric::{Metric, Metrics};
use crate::route::Route;
use crate::time;

/// What a column can say.
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Field {
    Start,
    /// The time spent moving.
    Duration,
    Distance,
    Activity,
    Pace,
    Speed,
    HeartRate,
    MaxHeartRate,
    Cadence,
    Ascent,
    Calories,
    Incline,
}

impl Field {
    pub const ALL: [Self; 12] = [
        Self::Start,
        Self::Duration,
        Self::Distance,
        Self::Activity,
        Self::Pace,
        Self::Speed,
        Self::HeartRate,
        Self::MaxHeartRate,
        Self::Cadence,
        Self::Ascent,
        Self::Calories,
        Self::Incline,
    ];

    /// The headings it is known by, the clearest first.
    fn headings(self) -> &'static [&'static str] {
        match self {
            Self::Start => &[
                "activitydate",
                "starttime",
                "startedat",
                "datetime",
                "date",
                "开始时间",
                "日期",
                "time",
                "时间",
            ],
            Self::Duration => &[
                "movingtime",
                "duration",
                "运动时间",
                "时长",
                "totaltime",
                "elapsedtime",
                "time",
                "时间",
            ],
            Self::Distance => &["distance", "km", "距离", "公里", "里程"],
            Self::Activity => &["activitytype", "activity", "sport", "type", "运动类型", "项目"],
            Self::Pace => &["averagepace", "avgpace", "pace", "平均配速", "配速"],
            Self::Speed => &["averagespeed", "avgspeed", "speed", "平均速度", "速度"],
            Self::HeartRate => &["averageheartrate", "avghr", "heartrate", "平均心率", "心率"],
            Self::MaxHeartRate => &["maxheartrate", "maxhr", "最大心率", "最高心率"],
            Self::Cadence => &[
                "averagecadence",
                "avgcadence",
                "avgruncadence",
                "cadence",
                "平均步频",
                "步频",
                "踏频",
            ],
            Self::Ascent => &["elevationgain", "totalascent", "ascent", "累计爬升", "爬升"],
            Self::Calories => &["calories", "kcal", "卡路里", "热量"],
            Self::Incline => &["incline", "grade", "坡度"],
        }
    }
}

/// Which column says what. Columns are counted from 0.
#[derive(Debug, Clone, PartialEq, Eq, Default)]
pub struct Columns {
    pub of: BTreeMap<Field, usize>,
    /// A time written as one number is in seconds. Otherwise in minutes.
    pub seconds: bool,
}

/// A table with its headings.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Table {
    pub headings: Vec<String>,
    pub lines: Vec<Vec<String>>,
    /// Numbers have a comma where others have a point, as where `;` divides the columns.
    comma: bool,
}

/// How much of a unit a kilometre is.
fn metres(heading: &str) -> f64 {
    let heading = heading.to_lowercase();
    let metres = ["(m)", "[m]", "meter", "metre", "米"].iter().any(|unit| heading.contains(unit));
    let kilo = ["kilo", "千米"].iter().any(|unit| heading.contains(unit));
    if metres && !kilo {
        1.0
    } else if ["(mi)", "[mi]", "mile", "英里"].iter().any(|unit| heading.contains(unit)) {
        1609.344
    } else {
        1000.0
    }
}

/// A heading without its unit, spaces and marks, in small letters.
fn plain(heading: &str) -> String {
    let without_unit = heading.split(['(', '[', '（']).next().unwrap_or_default();
    without_unit.to_lowercase().chars().filter(|c| c.is_alphanumeric()).collect()
}

impl Table {
    pub fn read(bytes: &[u8]) -> Result<Self, ImportError> {
        let text = std::str::from_utf8(bytes).map_err(|_| ImportError::Damaged)?;
        let text = text.trim_start_matches('\u{feff}');
        let first = text.lines().find(|line| !line.trim().is_empty()).unwrap_or_default();
        let count = |mark: u8| first.bytes().filter(|byte| *byte == mark).count();
        let mark = (*b",;\t").into_iter().rev().max_by_key(|mark| count(*mark));
        let mark = mark.expect("there are three");
        let mut reader = csv::ReaderBuilder::new()
            .delimiter(mark)
            .has_headers(false)
            .flexible(true)
            .trim(csv::Trim::All)
            .from_reader(text.as_bytes());
        let mut lines = Vec::new();
        for line in reader.records() {
            let line = line.map_err(|_| ImportError::Damaged)?;
            lines.push(line.iter().map(str::to_string).collect::<Vec<_>>());
        }
        if lines.len() < 2 {
            return Err(ImportError::Nothing);
        }
        Ok(Self { headings: lines.remove(0), lines, comma: mark == b';' })
    }

    /// The columns as their headings say. Each is used once.
    pub fn guess(&self) -> Columns {
        let headings: Vec<String> = self.headings.iter().map(|heading| plain(heading)).collect();
        let mut of = BTreeMap::new();
        for field in Field::ALL {
            let free = |at: &usize| !of.values().any(|used| used == at);
            let found = field
                .headings()
                .iter()
                .find_map(|name| headings.iter().position(|heading| heading == name).filter(free));
            if let Some(at) = found {
                of.insert(field, at);
            }
        }
        // Ten hours in minutes are rare, ten minutes in seconds are not.
        let times = of.get(&Field::Duration).into_iter().flat_map(|at| self.column(*at));
        let mut numbers: Vec<f64> = times.filter_map(|text| self.number(text)).collect();
        numbers.sort_by(f64::total_cmp);
        let middle = numbers.get(numbers.len() / 2);
        Columns { of, seconds: middle.is_some_and(|middle| *middle >= 600.0) }
    }

    fn column(&self, at: usize) -> impl Iterator<Item = &str> {
        self.lines.iter().filter_map(move |line| line.get(at)).map(String::as_str)
    }

    pub(super) fn activities(&self, columns: &Columns, offset_ms: i64) -> Read {
        let mut read = Read::default();
        for (number, line) in self.lines.iter().enumerate() {
            match self.activity(line, columns, offset_ms) {
                Some(found) => read.found.push(found),
                None => read.notes.push(Note::Line(number as u32 + 2)),
            }
        }
        read
    }

    fn activity(&self, line: &[String], columns: &Columns, offset_ms: i64) -> Option<Found> {
        let text = |field| {
            let text = line.get(*columns.of.get(&field)?)?;
            (!text.is_empty()).then_some(text.as_str())
        };
        let start = text(Field::Start)?;
        let at = time::parse(start, offset_ms).or_else(|| time::midnight(start, offset_ms))?;
        let each = if columns.seconds { 1.0 } else { 60.0 };
        let duration = self.seconds(text(Field::Duration)?, each)?;
        if !Metric::Duration.allows(duration) {
            return None;
        }
        let mut metrics = Metrics::from([(Metric::Duration, duration)]);
        let heading = columns.of.get(&Field::Distance).and_then(|at| self.headings.get(*at));
        let far = metres(heading.map_or("", String::as_str));
        let number = |field| self.number(text(field)?);
        for (metric, value) in [
            (Metric::Distance, number(Field::Distance).map(|value| value * far)),
            (Metric::Speed, number(Field::Speed).map(|value| value / 3.6)),
            (Metric::Pace, text(Field::Pace).and_then(|pace| self.seconds(pace, 60.0))),
            (Metric::HeartRate, number(Field::HeartRate)),
            (Metric::MaxHeartRate, number(Field::MaxHeartRate)),
            (Metric::Cadence, number(Field::Cadence)),
            (Metric::Ascent, number(Field::Ascent)),
            (Metric::Calories, number(Field::Calories)),
            (Metric::Incline, number(Field::Incline)),
        ] {
            if let Some(value) = value.filter(|value| *value > 0.0) {
                metrics.insert(metric, value);
            }
        }
        let activity = activity_called(text(Field::Activity).unwrap_or_default()).to_string();
        Some(Found { activity, at, metrics, elapsed: None, route: Route::default() })
    }

    /// The number a text begins with: "152 bpm", "1,234.5", "5,25 km".
    fn number(&self, text: &str) -> Option<f64> {
        let end = text.find(|c: char| !c.is_ascii_digit() && !matches!(c, '.' | ',' | '-' | ' '));
        let digits: String = text[..end.unwrap_or(text.len())].split(' ').collect();
        let plain = match digits.rsplit_once(',') {
            None => digits,
            // Both: the comma divides the thousands.
            Some(_) if digits.contains('.') => digits.replace(',', ""),
            Some((_, after)) if after.len() == 3 && !self.comma => digits.replace(',', ""),
            Some(_) => digits.replace(',', "."),
        };
        plain.parse().ok()
    }

    /// `1:02:03`, `25:00`, or one number of which each is so many seconds.
    fn seconds(&self, text: &str, each: f64) -> Option<f64> {
        if !text.contains(':') {
            return Some(self.number(text)? * each);
        }
        let mut parts = text.split(':').map(|part| self.number(part.trim()));
        let (first, second, third) = (parts.next()??, parts.next()??, parts.next());
        if parts.next().is_some() || first < 0.0 || second < 0.0 {
            return None;
        }
        Some(match third {
            Some(third) => first * 3600.0 + second * 60.0 + third?,
            None => first * 60.0 + second,
        })
    }
}

#[cfg(test)]
mod tests {
    use super::super::{Format, read};
    use super::*;

    fn table(text: &str) -> Table {
        Table::read(text.as_bytes()).unwrap()
    }

    fn csv(text: &str) -> Read {
        read(Format::Csv, text.as_bytes(), 0, None).unwrap()
    }

    #[test]
    fn a_chinese_list_is_read_and_a_bad_line_is_named() {
        let read = csv("\u{feff}开始时间,运动类型,时长,距离,平均心率\n\
                        2026-09-04 07:30:00,跑步,30:00,5.0,152\n\
                        bad,跑步,30:00,5.0,152\n\
                        2026-09-04 07:30:00,跑步,wrong,5.0,152\n");
        assert_eq!(read.found.len(), 1);
        let run = &read.found[0];
        assert_eq!((run.activity.as_str(), run.at), ("cardio:running", 1_788_507_000_000));
        let expected =
            [(Metric::Duration, 1800.0), (Metric::Distance, 5000.0), (Metric::HeartRate, 152.0)];
        assert_eq!(run.metrics, Metrics::from(expected));
        assert_eq!(read.notes, [Note::Line(3), Note::Line(4)]);
    }

    #[test]
    fn headings_nobody_knows_are_for_the_lifter_to_explain() {
        let text = "When,How long,Route length,Kind\n2026-09-04 07:30,42:15,8.2,ride\n";
        let unknown = table(text);
        assert_eq!(unknown.headings, ["When", "How long", "Route length", "Kind"]);
        assert_eq!(unknown.guess(), Columns::default());
        assert_eq!(read(Format::Csv, text.as_bytes(), 0, None), Err(ImportError::Nothing));
        let columns = Columns {
            of: BTreeMap::from([
                (Field::Start, 0),
                (Field::Duration, 1),
                (Field::Distance, 2),
                (Field::Activity, 3),
                // A column that is not there says nothing.
                (Field::Calories, 9),
            ]),
            seconds: false,
        };
        let read = read(Format::Csv, text.as_bytes(), 3_600_000, Some(&columns)).unwrap();
        let ride = &read.found[0];
        assert_eq!((ride.activity.as_str(), ride.at), ("cardio:cycling", 1_788_503_400_000));
        assert_eq!(ride.metrics, [(Metric::Duration, 2535.0), (Metric::Distance, 8200.0)].into());
    }

    #[test]
    fn a_list_of_strava_counts_in_seconds() {
        let read = csv(
            "Activity ID,Activity Date,Activity Name,Activity Type,Elapsed Time,Distance,Max Heart Rate,Moving Time,Elevation Gain\n\
             1,\"Sep 4, 2026, 7:30:00 AM\",\"Morning, easy\nand slow\",Ride,4000,\"1,020.5\",180,3600,250.4\n",
        );
        let ride = &read.found[0];
        assert_eq!((ride.activity.as_str(), ride.at), ("cardio:cycling", 1_788_507_000_000));
        assert_eq!(ride.metrics[&Metric::Duration], 3600.0);
        assert_eq!(ride.metrics.get(&Metric::Distance), None, "1020 km in a day");
        assert_eq!(ride.metrics[&Metric::Ascent], 250.4);
    }

    #[test]
    fn a_list_of_garmin_has_its_time_in_time() {
        let read =
            csv("Activity Type,Date,Distance,Calories,Time,Avg HR,Max HR,Avg Pace,Total Ascent\n\
             Running,2026-09-04 07:30:00,8.02,512,00:41:10,151,168,5:08,--\n");
        let run = &read.found[0];
        assert_eq!(run.metrics[&Metric::Duration], 2470.0);
        assert_eq!(run.metrics[&Metric::MaxHeartRate], 168.0);
        assert_eq!(run.metrics.get(&Metric::Pace), None, "it follows from the rest");
        assert_eq!(run.metrics.len(), 5);
    }

    #[test]
    fn a_speed_is_in_kilometres_an_hour_and_nothing_measured_is_nothing() {
        let read = csv("Date,Sport,Duration,Speed,Ascent\n2026-09-04 07:30:00,ride,30:00,36,0\n");
        let expected = [(Metric::Duration, 1800.0), (Metric::Speed, 10.0)];
        assert_eq!(read.found[0].metrics, Metrics::from(expected));
    }

    #[test]
    fn columns_are_divided_by_what_the_headings_are_divided_by() {
        let read = csv("Date;Duration;Distance (m);Speed\n2026/09/04;25,5;5250;12,5\n");
        assert_eq!(read.found[0].at, 1_788_480_000_000);
        assert_eq!(read.found[0].metrics[&Metric::Duration], 1530.0);
        assert_eq!(read.found[0].metrics[&Metric::Distance], 5250.0);
        assert_eq!(
            csv("Date\tDuration\n2026-09-04\t25\n").found[0].metrics[&Metric::Duration],
            1500.0
        );
        // As many of one as of the other: the comma.
        assert_eq!(table("Date;x,Duration\n2026-09-04,25\n").headings, ["Date;x", "Duration"]);
        for nothing in ["", "Date,Duration", "\n\n"] {
            assert_eq!(Table::read(nothing.as_bytes()), Err(ImportError::Nothing));
        }
        assert_eq!(Table::read(b"Date,\xff\n1,2"), Err(ImportError::Damaged));
    }

    #[test]
    fn one_number_is_minutes_until_most_are_too_many() {
        let seconds = |lines: &str| table(&format!("Date,Duration\n{lines}")).guess().seconds;
        assert!(!seconds("d,30\nd,45\nd,599"));
        assert!(seconds("d,600\nd,1800\nd,45"));
        assert!(!seconds("d,30:00\nd,1:45:00"));
        assert!(seconds("d,\nd,\nd,900"), "an empty place says nothing");
        assert!(!table("Date,x\n1,2").guess().seconds);
    }

    #[test]
    fn numbers_are_read_as_people_write_them() {
        let (point, comma) = (table("a,b\n1,2"), table("a;b\n1;2"));
        for (text, value) in [
            ("5", Some(5.0)),
            ("152 bpm", Some(152.0)),
            ("8.25km", Some(8.25)),
            ("1,234", Some(1234.0)),
            ("1,234.5", Some(1234.5)),
            ("5,25", Some(5.25)),
            ("1 234", Some(1234.0)),
            ("-3", Some(-3.0)),
            ("--", None),
            ("", None),
            ("fast", None),
        ] {
            assert_eq!(point.number(text), value, "{text}");
        }
        assert_eq!(comma.number("5,250"), Some(5.25));
        for (text, value) in [
            ("5:30", Some(330.0)),
            ("5:30 /km", Some(330.0)),
            ("1:02:03.5", Some(3723.5)),
            ("5.5", Some(330.0)),
            ("1:2:3:4", None),
            ("-1:30", None),
            ("1:-30", None),
            ("1:x", None),
            ("1:02:x", None),
        ] {
            assert_eq!(point.seconds(text, 60.0), value, "{text}");
        }
    }

    #[test]
    fn a_distance_has_the_unit_of_its_heading() {
        for (heading, expected) in [
            ("Distance", 1000.0),
            ("distance (km)", 1000.0),
            ("Kilometers", 1000.0),
            ("距离（千米）", 1000.0),
            ("Distance (m)", 1.0),
            ("Meters", 1.0),
            ("距离(米)", 1.0),
            ("Distance (mi)", 1609.344),
            ("Miles", 1609.344),
        ] {
            assert_eq!(metres(heading), expected, "{heading}");
        }
        assert_eq!(plain(" Avg. Heart-Rate (bpm)"), "avgheartrate");
    }
}
