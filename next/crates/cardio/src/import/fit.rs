//! FIT, the binary format of Garmin, Wahoo, COROS and others. Only the few messages about
//! an activity are read; the rest is stepped over.

use std::collections::HashMap;

use super::{Found, ImportError, Note, Read};
use crate::activity::OTHER;
use crate::metric::{Metric, Metrics};
use crate::route::{Lap, Point, Route};

const SESSION: u16 = 18;
const LAP: u16 = 19;
const RECORD: u16 = 20;
const EVENT: u16 = 21;
/// The field with the time, in every message.
const TIME: u8 = 253;
/// FIT counts seconds from 1989-12-31.
const EPOCH: i64 = 631_065_600;
/// Longer than this without a position is a gap.
const GAP_MS: i64 = 30_000;

type Damaged<T> = Result<T, ImportError>;

#[derive(Debug, Clone, Copy)]
struct Field {
    number: u8,
    size: usize,
    kind: u8,
}

#[derive(Debug, Clone)]
struct Definition {
    message: u16,
    little: bool,
    fields: Vec<Field>,
    /// The bytes of fields of the maker of the watch, which nobody else understands.
    skip: usize,
}

#[derive(Debug)]
struct Message {
    kind: u16,
    values: HashMap<u8, f64>,
}

impl Message {
    fn number(&self, field: u8) -> Option<f64> {
        self.values.get(&field).copied()
    }

    /// Milliseconds since 1970.
    fn time(&self, field: u8) -> Option<i64> {
        Some((self.number(field)? as i64 + EPOCH) * 1000)
    }
}

/// The bytes that are left.
struct Bytes<'a>(&'a [u8]);

impl<'a> Bytes<'a> {
    fn take(&mut self, count: usize) -> Damaged<&'a [u8]> {
        let (taken, rest) = self.0.split_at_checked(count).ok_or(ImportError::Damaged)?;
        self.0 = rest;
        Ok(taken)
    }

    fn byte(&mut self) -> Damaged<u8> {
        Ok(self.take(1)?[0])
    }
}

/// A whole number of 2, 4 or 8 bytes.
fn whole(bytes: &[u8], little: bool) -> u64 {
    let add = |sum: u64, byte: &u8| sum * 256 + u64::from(*byte);
    if little { bytes.iter().rev().fold(0, add) } else { bytes.iter().fold(0, add) }
}

/// The first value of a field. `None` for text and for the value that stands for "not
/// measured", which every type has.
fn value(bytes: &[u8], kind: u8, little: bool) -> Option<f64> {
    let kind = kind & 0x1f;
    let size = match kind {
        0..=2 | 10 | 13 => 1,
        3 | 4 | 11 => 2,
        5 | 6 | 8 | 12 => 4,
        9 => 8,
        _ => return None,
    };
    let raw = whole(bytes.get(..size)?, little);
    let bits = 8 * size;
    let all = u64::MAX >> (64 - bits);
    let nothing = match kind {
        // Signed: the largest number.
        1 | 3 | 5 => all >> 1,
        // "z": zero.
        10..=12 => 0,
        _ => all,
    };
    if raw == nothing {
        return None;
    }
    let number = match kind {
        1 | 3 | 5 => ((raw << (64 - bits)) as i64 >> (64 - bits)) as f64,
        8 => f64::from(f32::from_bits(raw as u32)),
        9 => f64::from_bits(raw),
        _ => raw as f64,
    };
    number.is_finite().then_some(number)
}

fn messages(file: &[u8]) -> Damaged<Vec<Message>> {
    let mut head = Bytes(file);
    let size = usize::from(head.byte()?);
    let head = head.take(11)?;
    let length = whole(&head[3..7], true) as usize;
    if &head[7..11] != b".FIT" || size < 12 {
        return Err(ImportError::Damaged);
    }
    let end = size.checked_add(length).ok_or(ImportError::Damaged)?;
    let mut bytes = Bytes(file.get(size..end).ok_or(ImportError::Damaged)?);

    let mut definitions: HashMap<u8, Definition> = HashMap::new();
    let mut messages = Vec::new();
    let mut now: Option<u32> = None;
    while !bytes.0.is_empty() {
        let head = bytes.byte()?;
        let short = head & 0x80 != 0;
        if !short && head & 0x40 != 0 {
            definitions.insert(head & 0x0f, definition(&mut bytes, head & 0x20 != 0)?);
            continue;
        }
        let local = if short { head >> 5 & 0x03 } else { head & 0x0f };
        let definition = definitions.get(&local).ok_or(ImportError::Damaged)?;
        let mut values = HashMap::new();
        for field in &definition.fields {
            let raw = bytes.take(field.size)?;
            if let Some(value) = value(raw, field.kind, definition.little) {
                values.insert(field.number, value);
            }
        }
        bytes.take(definition.skip)?;
        if short {
            // Only the last five bits of the time, in the byte before the message.
            let before = now.ok_or(ImportError::Damaged)?;
            let time = before.wrapping_add(u32::from(head & 0x1f).wrapping_sub(before) & 0x1f);
            values.insert(TIME, f64::from(time));
        }
        now = values.get(&TIME).map(|time| *time as u32).or(now);
        if (SESSION..=EVENT).contains(&definition.message) {
            messages.push(Message { kind: definition.message, values });
        }
    }
    Ok(messages)
}

fn definition(bytes: &mut Bytes<'_>, with_own: bool) -> Damaged<Definition> {
    let head = bytes.take(5)?;
    let little = head[1] == 0;
    let message = whole(&head[2..4], little) as u16;
    let mut fields = Vec::new();
    for _ in 0..head[4] {
        let field = bytes.take(3)?;
        fields.push(Field { number: field[0], size: usize::from(field[1]), kind: field[2] });
    }
    let mut skip = 0;
    if with_own {
        for _ in 0..bytes.byte()? {
            skip += usize::from(bytes.take(3)?[1]);
        }
    }
    Ok(Definition { message, little, fields, skip })
}

/// The sport and the kind of it, as FIT numbers them.
fn activity(sport: Option<f64>, kind: Option<f64>) -> &'static str {
    match (sport.map(|n| n as u32), kind.map(|n| n as u32)) {
        (Some(1), Some(1 | 45)) => "cardio:treadmill-running",
        (Some(1), Some(3)) => "cardio:trail-running",
        (Some(1), _) => "cardio:running",
        (Some(2), Some(5 | 6)) => "cardio:indoor-cycling",
        (Some(2), _) => "cardio:cycling",
        (Some(5), _) => "cardio:swimming",
        (Some(4), Some(14)) | (Some(15), _) => "cardio:rowing",
        (Some(4), Some(15)) => "cardio:elliptical",
        (Some(4), Some(16)) => "cardio:stairs",
        (Some(11), _) => "cardio:outdoor-walking",
        (Some(12), _) => "cardio:cross-country-skiing",
        (Some(17), _) => "cardio:hiking",
        _ => OTHER,
    }
}

pub(super) fn read(file: &[u8]) -> Damaged<Read> {
    let messages = messages(file)?;
    let mut read = Read::default();
    for session in messages.iter().filter(|message| message.kind == SESSION) {
        let (elapsed, moving) = (session.number(7), session.number(8));
        let start = session.time(2).or(session.time(TIME));
        let (Some(at), Some(time)) = (start, moving.or(elapsed)) else {
            read.notes.push(Note::Incomplete);
            continue;
        };
        if moving.is_none() {
            read.notes.push(Note::NoMovingTime);
        }
        let mut metrics = Metrics::from([(Metric::Duration, time / 1000.0)]);
        for (metric, field, per) in [
            (Metric::Distance, 9, 100.0),
            (Metric::Speed, 14, 1000.0),
            (Metric::Calories, 11, 1.0),
            (Metric::HeartRate, 16, 1.0),
            (Metric::MaxHeartRate, 17, 1.0),
            (Metric::Cadence, 18, 1.0),
            (Metric::Power, 20, 1.0),
            (Metric::Ascent, 22, 1.0),
        ] {
            if let Some(value) = session.number(field) {
                metrics.insert(metric, value / per);
            }
        }
        // The session is written when it is over.
        let end = session.time(TIME).unwrap_or(at + elapsed.unwrap_or(time) as i64);
        let inside = messages
            .iter()
            .filter(|message| message.time(TIME).is_some_and(|time| time >= at && time <= end));
        read.found.push(Found {
            activity: activity(session.number(5), session.number(6)).to_string(),
            at,
            metrics,
            elapsed: elapsed.map(|ms| ms / 1000.0),
            route: route(inside),
        });
    }
    Ok(read)
}

fn route<'a>(messages: impl Iterator<Item = &'a Message>) -> Route {
    let mut route = Route::default();
    let mut gap = true;
    for message in messages {
        match message.kind {
            // The timer was started or stopped.
            EVENT if message.number(0) == Some(0.0) => gap = true,
            LAP => route.laps.extend(lap(message)),
            RECORD => {
                let Some(point) = point(message) else {
                    gap = true;
                    continue;
                };
                let last = route.segments.last().and_then(|segment| segment.last());
                let since = last.map_or(0, |last: &Point| point.at - last.at);
                if gap || since > GAP_MS {
                    route.segments.push(Vec::new());
                } else if since <= 0 {
                    continue;
                }
                gap = false;
                route.segments.last_mut().expect("one was just made").push(point);
            }
            _ => {}
        }
    }
    route
}

fn lap(message: &Message) -> Option<Lap> {
    let (metres, ms) = (message.number(9)? / 100.0, message.number(8)?);
    // The trigger: a distance the watch counts by itself.
    let automatic = message.number(24) == Some(2.0);
    (metres > 0.0 && ms > 0.0).then_some(Lap { metres, ms: ms as i64, automatic })
}

fn point(message: &Message) -> Option<Point> {
    let degrees = |field| Some(message.number(field)? * 180.0 / 2_147_483_648.0);
    // The better altitude, when there is one.
    let altitude = message.number(78).or(message.number(2));
    let point = Point {
        lat: degrees(0)?,
        lon: degrees(1)?,
        at: message.time(TIME)?,
        altitude: altitude.map(|raw| raw / 5.0 - 500.0),
    };
    point.is_on_earth().then_some(point)
}

#[cfg(test)]
mod tests {
    use super::super::{Format, read as import};
    use super::*;

    const U32: u8 = 0x86;
    const I32: u8 = 0x85;

    /// A FIT file, written a message at a time.
    #[derive(Default)]
    struct File(Vec<u8>);

    impl File {
        /// Fields: number, size, type.
        fn define(mut self, local: u8, message: u16, fields: &[(u8, u8, u8)]) -> Self {
            self.0.extend([0x40 | local, 0, 0]);
            self.0.extend(message.to_le_bytes());
            self.0.push(fields.len() as u8);
            self.0.extend(fields.iter().flat_map(|(number, size, kind)| [*number, *size, *kind]));
            self
        }

        fn data(mut self, head: u8, bytes: &[&[u8]]) -> Self {
            self.0.push(head);
            self.0.extend(bytes.concat());
            self
        }

        fn bytes(self) -> Vec<u8> {
            let mut file = vec![14, 0x20, 100, 0];
            file.extend((self.0.len() as u32).to_le_bytes());
            file.extend(b".FIT\0\0");
            file.extend(self.0);
            // The checksum, which nobody looks at.
            file.extend([1, 2]);
            file
        }
    }

    fn u32s(values: &[u32]) -> Vec<u8> {
        values.iter().flat_map(|value| value.to_le_bytes()).collect()
    }

    const SESSION_FIELDS: [(u8, u8, u8); 5] =
        [(2, 4, U32), (7, 4, U32), (8, 4, U32), (9, 4, U32), (5, 1, 0)];

    /// A session of 5 km that began at 1000000: elapsed and moving in milliseconds.
    fn session(elapsed: u32, moving: u32) -> File {
        File::default()
            .define(0, 18, &SESSION_FIELDS)
            .data(0, &[&u32s(&[1_000_000, elapsed, moving, 500_000]), &[1]])
    }

    fn run(file: File) -> Read {
        import(Format::Fit, &file.bytes(), 0, None).unwrap()
    }

    const NOTHING: u32 = u32::MAX;

    #[test]
    fn a_session_is_an_activity() {
        let read = run(session(NOTHING, 600_000));
        let run = &read.found[0];
        assert_eq!((run.activity.as_str(), run.at), ("cardio:running", 632_065_600_000));
        assert_eq!(
            run.metrics,
            Metrics::from([(Metric::Duration, 600.0), (Metric::Distance, 5000.0)])
        );
        assert_eq!((run.elapsed, read.notes.len()), (None, 0));
    }

    #[test]
    fn the_time_with_pauses_is_kept_apart() {
        let read = run(session(900_000, 600_000));
        assert_eq!(read.found[0].elapsed, Some(900.0));
        assert_eq!(read.found[0].metrics[&Metric::Duration], 600.0);
        assert_eq!(run(session(500_000, 600_000)).found[0].elapsed, None, "cannot be shorter");
        let read = run(session(900_000, NOTHING));
        assert_eq!(
            (read.found[0].metrics[&Metric::Duration], read.found[0].elapsed),
            (900.0, None)
        );
        assert_eq!(read.notes, [Note::NoMovingTime]);
        for moving in [NOTHING, 0] {
            let none = import(Format::Fit, &session(NOTHING, moving).bytes(), 0, None);
            assert_eq!(none, Err(ImportError::Nothing));
        }
    }

    #[test]
    fn the_head_of_a_file_has_twelve_bytes_or_more() {
        // Without the checksum of the head, which older watches leave out.
        let with = |size: u8| {
            let mut file = session(NOTHING, 600_000).bytes();
            file[0] = size;
            file.drain(12..14);
            import(Format::Fit, &file, 0, None)
        };
        assert_eq!(with(12).unwrap().found.len(), 1);
        for size in [0, 11] {
            assert_eq!(with(size), Err(ImportError::Damaged));
        }
    }

    #[test]
    fn a_route_comes_with_short_times_and_fields_of_the_maker() {
        let degrees = |value: f64| ((value * 2_147_483_648.0 / 180.0).round() as i32).to_le_bytes();
        let mut file = File::default();
        // Records with two bytes of the maker behind them.
        file.0.extend([
            0x60, 0, 0, 20, 0, 4, 253, 4, U32, 0, 4, I32, 1, 4, I32, 2, 2, 0x84, 1, 0, 2, 0,
        ]);
        let file = file
            .data(
                0,
                &[&u32s(&[1_000_001]), &degrees(30.0), &degrees(-120.0), &[0xff, 0xff], &[7, 8]],
            )
            .define(2, 20, &[(0, 4, I32), (1, 4, I32), (78, 4, U32)])
            // A second later, and 32 seconds after that: only five bits are written.
            .data(
                0xC0 | (1_000_002_u32 & 31) as u8,
                &[&degrees(30.0001), &degrees(-120.0), &u32s(&[2560])],
            )
            .data(
                0xC0 | (1_000_002_u32 & 31) as u8,
                &[&degrees(30.0002), &degrees(-120.0), &u32s(&[2560])],
            )
            .data(
                0xC0 | (1_000_001_u32 & 31) as u8,
                &[&degrees(30.0003), &degrees(-120.0), &u32s(&[2560])],
            )
            .define(1, 19, &[(253, 4, U32), (8, 4, U32), (9, 4, U32), (24, 1, 0)])
            .data(1, &[&u32s(&[1_000_600, 600_000, 500_000]), &[2]])
            .data(1, &[&u32s(&[1_000_600, 600_000, 0]), &[2]])
            .data(1, &[&u32s(&[1_000_600, 0, 500_000]), &[2]])
            .define(0, 18, &[(253, 4, U32), (2, 4, U32), (8, 4, U32), (9, 4, U32), (5, 1, 0)])
            .data(0, &[&u32s(&[1_000_600, 1_000_000, 600_000, 500_000]), &[2]]);
        let read = run(file);
        let ride = &read.found[0];
        assert_eq!(ride.activity, "cardio:cycling");
        assert_eq!(ride.route.laps, [Lap { metres: 5000.0, ms: 600_000, automatic: true }]);
        // The same five bits are the same second: that point is left out. The one after it is
        // 31 seconds later, after a gap.
        let points = &ride.route.segments;
        assert_eq!(points.iter().map(Vec::len).collect::<Vec<_>>(), [2, 1]);
        let (first, second) = (points[0][0], points[0][1]);
        assert!((first.lat - 30.0).abs() < 1e-6 && (first.lon + 120.0).abs() < 1e-6);
        assert_eq!((second.at - first.at, points[1][0].at - second.at), (1000, 31_000));
        assert_eq!((first.altitude, second.altitude), (None, Some(12.0)));
    }

    #[test]
    fn the_timer_and_a_lost_position_break_the_line() {
        let mut file = File::default()
            .define(0, 20, &[(253, 4, U32), (0, 4, I32), (1, 4, I32)])
            .define(1, 21, &[(253, 4, U32), (0, 1, 0)]);
        let place = |at: u32, lat: u32| u32s(&[at, lat, 5]);
        for (at, lat) in [(1, 10), (2, 20), (2, 25), (3, 0x7fff_ffff), (4, 40), (5, 50)] {
            file = file.data(0, &[&place(1_000_000 + at, lat)]);
        }
        file = file.data(1, &[&u32s(&[1_000_005]), &[4]]).data(0, &[&place(1_000_006, 60)]);
        file = file.data(1, &[&u32s(&[1_000_006]), &[0]]).data(0, &[&place(1_000_007, 70)]);
        // Before it began, at the last second of it, and after it.
        for at in [999_999, 1_000_037, 1_000_038] {
            file = file.data(0, &[&place(at, 80)]);
        }
        let rest = session(37_000, 30_000);
        file.0.extend(rest.0);
        let read = run(file);
        let sizes: Vec<_> = read.found[0].route.segments.iter().map(Vec::len).collect();
        assert_eq!(sizes, [2, 3, 2]);
    }

    #[test]
    fn values_that_were_not_measured_are_nothing() {
        for (bytes, kind, expected) in [
            (&[0xff][..], 0x00, None),
            (&[0xff], 0x02, None),
            (&[200], 0x02, Some(200.0)),
            (&[0x7f], 0x01, None),
            (&[0xff], 0x01, Some(-1.0)),
            (&[0], 0x0a, None),
            (&[0xff], 0x0a, Some(255.0)),
            (&[0xff], 0x0d, None),
            (&[0xff, 0x7f], 0x83, None),
            (&[0xfe, 0xff], 0x83, Some(-2.0)),
            (&[0xff, 0xff], 0x84, None),
            (&[1, 2], 0x84, Some(513.0)),
            (&[0, 0], 0x8b, None),
            (&[0xff, 0xff, 0xff, 0x7f], 0x85, None),
            (&[0xff, 0xff, 0xff, 0xff], 0x85, Some(-1.0)),
            (&[0xff, 0xff, 0xff, 0xff], 0x86, None),
            (&[0, 0, 0, 0], 0x8c, None),
            (&[0, 0, 0xc0, 0x3f], 0x88, Some(1.5)),
            (&[0, 0, 0xc0, 0x7f], 0x88, None),
            (&[0, 0, 0, 0, 0, 0, 0xf8, 0x3f], 0x89, Some(1.5)),
            // Text, a value that is cut off, and the first of several.
            (b"abc", 0x07, None),
            (&[1], 0x84, None),
            (&[5, 0, 6, 0], 0x84, Some(5.0)),
        ] {
            assert_eq!(value(bytes, kind, true), expected, "{bytes:?} {kind:#x}");
        }
        assert_eq!(value(&[1, 2], 0x84, false), Some(258.0));
    }

    #[test]
    fn sports_are_known_by_their_numbers() {
        for (sport, kind, id) in [
            (1, 0, "running"),
            (1, 1, "treadmill-running"),
            (1, 3, "trail-running"),
            (2, 0, "cycling"),
            (2, 6, "indoor-cycling"),
            (5, 17, "swimming"),
            (4, 14, "rowing"),
            (15, 0, "rowing"),
            (4, 15, "elliptical"),
            (4, 16, "stairs"),
            (4, 0, "generic"),
            (11, 0, "outdoor-walking"),
            (12, 0, "cross-country-skiing"),
            (17, 0, "hiking"),
            (10, 20, "generic"),
        ] {
            let found = activity(Some(f64::from(sport)), Some(f64::from(kind)));
            assert_eq!(found, format!("cardio:{id}"), "{sport} {kind}");
        }
        assert_eq!((activity(None, None), activity(Some(1.0), None)), (OTHER, "cardio:running"));
    }

    #[test]
    fn a_file_that_breaks_off_is_damaged_wherever_it_does() {
        let whole = session(900_000, 600_000).bytes();
        for end in 0..whole.len() - 2 {
            assert_eq!(super::read(&whole[..end]).unwrap_err(), ImportError::Damaged, "{end}");
        }
        assert!(super::read(&whole[..whole.len() - 2]).is_ok());
        // Data without a definition, and a short time with none before it.
        let damaged = |file: File| super::read(&file.bytes()).unwrap_err();
        assert_eq!(damaged(File::default().data(3, &[])), ImportError::Damaged);
        let short = File::default().define(0, 20, &[(3, 1, 2)]).data(0x80, &[&[60]]);
        assert_eq!(damaged(short), ImportError::Damaged);
        // A message whose fields are cut off by the end that the head gives.
        let mut file = session(1, 1);
        file.0.truncate(file.0.len() - 1);
        assert_eq!(damaged(file), ImportError::Damaged);
        let mut wrong = whole.clone();
        wrong[0] = 11;
        assert_eq!(super::read(&wrong).unwrap_err(), ImportError::Damaged);
        wrong[0] = 14;
        wrong[8] = b'x';
        assert_eq!(super::read(&wrong).unwrap_err(), ImportError::Damaged);
    }

    #[test]
    fn a_big_endian_file_is_read_too() {
        let mut file = File::default();
        file.0.extend([0x40, 0, 1, 0, 18, 3, 2, 4, U32, 8, 4, U32, 5, 1, 0]);
        let big = |value: u32| value.to_be_bytes();
        let read = run(file.data(0, &[&big(1_000_000), &big(600_000), &[4]]));
        assert_eq!(read.found[0].at, 632_065_600_000);
        assert_eq!(read.found[0].metrics[&Metric::Duration], 600.0);
    }
}
