//! A route as it is kept in the account: the form of the server and the app of 1.x, which
//! both still read and write. It goes in parts of a few hundred positions, each named by
//! its SHA-256, and a manifest that says which parts belong together.

use serde::{Deserialize, Serialize};
use thiserror::Error;

use crate::import::digest;
use crate::time;
use crate::{Lap, Point, Record, Route, Sport};

const KIND: &str = "cardio-record:";
/// The most positions in a part, parts in a route, and bytes in a part. The server refuses
/// more.
const POINTS: usize = 500;
const PARTS: usize = 256;
const PART_BYTES: usize = 256 << 10;
/// More than a day at one position a second. All of them still fit into one message between
/// the app and the core.
const LONGEST: usize = 90_000;
const NAME_BYTES: usize = 320;
/// More laps than this and the manifest could be too large; the route goes without them.
const LAPS: usize = 400;
const LONGEST_MS: i64 = 7 * 24 * 3_600_000;
const FURTHEST_METRES: f64 = 10_000_000.0;

/// What an app that reads it expects between two marked kilometres.
const SPLIT_METRES: f64 = 1000.0;

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Part {
    pub hash: String,
    pub body: String,
}

/// A route ready to be sent.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Parcel {
    /// What the route is called in the account.
    pub id: String,
    /// The JSON the manifest says about the activity.
    pub session: String,
    pub parts: Vec<Part>,
}

/// A route that came, and the activity it is of.
#[derive(Debug, Clone, PartialEq)]
pub struct Arrived {
    pub activity: String,
    pub name: String,
    /// For an activity that is not known here.
    pub sport: Option<Sport>,
    /// Milliseconds since 1970.
    pub at: i64,
    /// In milliseconds, without and with the pauses.
    pub active: i64,
    pub elapsed: i64,
    pub metres: f64,
    pub route: Route,
}

/// It is not what was sent, or not what our server says.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Error)]
#[error("the route from the account is damaged")]
pub struct Damaged;

#[derive(Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
struct Session {
    id: String,
    sport: String,
    started_at: String,
    #[serde(default)]
    activity_type_id: String,
    #[serde(default)]
    activity_name: String,
    phase: String,
    elapsed_milliseconds: i64,
    active_milliseconds: i64,
    distance_meters: f64,
    segment: i64,
    #[serde(default)]
    laps: Vec<SentLap>,
    /// Not known here: only how long all of them were.
    #[serde(default)]
    pauses: Vec<serde_json::Value>,
    #[serde(default)]
    auto_pause_enabled: bool,
    #[serde(default)]
    auto_paused: bool,
    lap_start_meters: f64,
    lap_start_milliseconds: i64,
    next_split_meters: f64,
}

#[derive(Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
struct SentLap {
    distance_meters: f64,
    active_milliseconds: i64,
    end_distance_meters: f64,
    automatic: bool,
}

#[derive(Serialize, Deserialize)]
struct Points {
    points: Vec<SentPoint>,
}

#[derive(Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
struct SentPoint {
    latitude: f64,
    longitude: f64,
    timestamp: String,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    altitude_meters: Option<f64>,
    #[serde(default)]
    segment: i64,
    coordinate_system: String,
}

#[derive(Deserialize)]
struct Manifest {
    #[serde(default)]
    deleted: bool,
    session: Option<Session>,
    #[serde(default)]
    chunks: Vec<String>,
}

fn is_uuid(text: &str) -> bool {
    let hex = |text: &str| text.bytes().all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b));
    let parts: Vec<&str> = text.split('-').collect();
    let long: Vec<usize> = parts.iter().map(|part| part.len()).collect();
    (long == [32] || long == [8, 4, 4, 4, 12]) && parts.iter().all(|part| hex(part))
}

/// What the route of a record is called in the account. The server only takes a UUID; a
/// record from a file has another id, and gets one that is the same on every device.
pub fn route_id(record: &str) -> String {
    match record.strip_prefix(KIND) {
        Some(id) if is_uuid(id) => record.to_string(),
        _ => format!("{KIND}{}", &digest(record.as_bytes())[..32]),
    }
}

fn sport_name(sport: Option<Sport>) -> &'static str {
    match sport {
        Some(Sport::Running) => "running",
        Some(Sport::Walking) => "walking",
        Some(Sport::Cycling) => "cycling",
        Some(Sport::Hiking) => "hiking",
        None => "indoor",
    }
}

/// The laps, as long as they are within the distance: 1.x refuses a route with others.
fn sent_laps(laps: &[Lap], metres: f64) -> Vec<SentLap> {
    let mut end = 0.0;
    let sent: Vec<SentLap> = laps
        .iter()
        .filter(|lap| lap.metres > 0.0 && lap.ms > 0)
        .map(|lap| {
            end += lap.metres;
            SentLap {
                distance_meters: lap.metres,
                active_milliseconds: lap.ms,
                end_distance_meters: end,
                automatic: lap.automatic,
            }
        })
        .collect();
    if end > metres + 0.5 || sent.len() > LAPS { Vec::new() } else { sent }
}

fn short(name: &str) -> &str {
    let mut end = name.len().min(NAME_BYTES);
    while !name.is_char_boundary(end) {
        end -= 1;
    }
    &name[..end]
}

fn json(value: &impl Serialize) -> Option<String> {
    serde_json::to_string(value).ok()
}

/// The route of a record in parts. `None` when the account does not take one this long.
/// `name` and `sport` are those of the activity.
pub fn pack(record: &Record, name: &str, sport: Option<Sport>, route: &Route) -> Option<Parcel> {
    let points: Vec<SentPoint> = route
        .segments
        .iter()
        .filter(|segment| !segment.is_empty())
        .zip(0..)
        .flat_map(|(segment, number)| segment.iter().map(move |point| (point, number)))
        .map(|(point, segment)| SentPoint {
            latitude: point.lat,
            longitude: point.lon,
            timestamp: time::text(point.at),
            altitude_meters: point.altitude,
            segment,
            coordinate_system: "WGS84".into(),
        })
        .collect();
    let last = points.last()?.segment;
    let active = (record.seconds() * 1000.0).round() as i64;
    let elapsed = record.elapsed.map_or(active, |seconds| (seconds * 1000.0).round() as i64);
    let elapsed = elapsed.max(active);
    let metres = record.metres().unwrap_or_else(|| route.metres());
    if points.len() > LONGEST || elapsed > LONGEST_MS || metres > FURTHEST_METRES {
        return None;
    }
    let id = route_id(&record.id);
    let session = Session {
        id: id.clone(),
        sport: sport_name(sport).into(),
        started_at: time::text(record.at),
        activity_type_id: record.activity.clone(),
        activity_name: short(name).into(),
        phase: "finished".into(),
        elapsed_milliseconds: elapsed,
        active_milliseconds: active,
        distance_meters: metres,
        segment: last,
        laps: sent_laps(&route.laps, metres),
        pauses: Vec::new(),
        auto_pause_enabled: false,
        auto_paused: false,
        lap_start_meters: 0.0,
        lap_start_milliseconds: 0,
        next_split_meters: SPLIT_METRES,
    };
    let mut points = points.into_iter().peekable();
    let mut parts = Vec::new();
    while points.peek().is_some() {
        let body = json(&Points { points: points.by_ref().take(POINTS).collect() })?;
        parts.push(Part { hash: digest(body.as_bytes()), body });
    }
    Some(Parcel { id, session: json(&session)?, parts })
}

/// The positions of a part, with the number of the segment of each.
fn points_of(body: &str) -> Result<Vec<(i64, Point)>, Damaged> {
    let part: Points = serde_json::from_str(body).map_err(|_| Damaged)?;
    if part.points.is_empty() || part.points.len() > POINTS {
        return Err(Damaged);
    }
    let point = |sent: SentPoint| {
        let at = time::parse(&sent.timestamp, 0).ok_or(Damaged)?;
        let point =
            Point { lat: sent.latitude, lon: sent.longitude, at, altitude: sent.altitude_meters };
        let good = point.is_on_earth() && sent.segment >= 0 && sent.coordinate_system == "WGS84";
        if good { Ok((sent.segment, point)) } else { Err(Damaged) }
    };
    part.points.into_iter().map(point).collect()
}

/// A route from the account, when every part of it is what the manifest says. The parts are
/// in the order of the manifest.
pub fn unpack(id: &str, manifest: &str, parts: &[String]) -> Result<Arrived, Damaged> {
    let manifest: Manifest = serde_json::from_str(manifest).map_err(|_| Damaged)?;
    let session = manifest.session.filter(|_| !manifest.deleted).ok_or(Damaged)?;
    let hashes = &manifest.chunks;
    if hashes.is_empty() || hashes.len() > PARTS || hashes.len() != parts.len() {
        return Err(Damaged);
    }
    let mut segments: Vec<Vec<Point>> = Vec::new();
    let mut current = None;
    for (hash, body) in hashes.iter().zip(parts) {
        if body.len() > PART_BYTES || digest(body.as_bytes()) != *hash {
            return Err(Damaged);
        }
        for (number, point) in points_of(body)? {
            if current != Some(number) {
                current = Some(number);
                segments.push(Vec::new());
            }
            segments.last_mut().ok_or(Damaged)?.push(point);
        }
    }
    let (active, elapsed) = (session.active_milliseconds, session.elapsed_milliseconds);
    let metres = session.distance_meters;
    let good = session.id == id
        && session.phase == "finished"
        && 0 < active
        && active <= elapsed
        && elapsed <= LONGEST_MS
        && (0.0..=FURTHEST_METRES).contains(&metres)
        && session.laps.iter().all(|lap| lap.distance_meters > 0.0 && lap.active_milliseconds > 0);
    if !good {
        return Err(Damaged);
    }
    let sport = match session.sport.as_str() {
        "running" => Some(Sport::Running),
        "walking" => Some(Sport::Walking),
        "cycling" => Some(Sport::Cycling),
        "hiking" => Some(Sport::Hiking),
        _ => None,
    };
    let laps = session.laps.iter().map(|lap| Lap {
        metres: lap.distance_meters,
        ms: lap.active_milliseconds,
        automatic: lap.automatic,
    });
    Ok(Arrived {
        activity: session.activity_type_id,
        name: session.activity_name,
        sport,
        at: time::parse(&session.started_at, 0).ok_or(Damaged)?,
        active,
        elapsed,
        metres,
        route: Route { segments, laps: laps.collect() },
    })
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::{Metric, Metrics, Source};

    const START: i64 = 1_797_741_200_000;

    fn record(id: &str) -> Record {
        Record {
            id: id.into(),
            activity: "cardio:running".into(),
            name: "Running".into(),
            at: START,
            metrics: Metrics::from([(Metric::Duration, 1800.0), (Metric::Distance, 5000.0)]),
            elapsed: Some(1900.5),
            note: "not for the server".into(),
            source: Source::Device,
            file: None,
        }
    }

    /// Two segments, so many positions together.
    fn route(points: usize) -> Route {
        let point = |i: usize| Point {
            lat: 51.5 + i as f64 * 1e-5,
            lon: -0.16,
            at: START + i as i64 * 1000 + 250,
            altitude: i.is_multiple_of(2).then_some(12.5),
        };
        let first = points / 3;
        Route {
            segments: vec![
                (0..first).map(point).collect(),
                Vec::new(),
                (first..points).map(point).collect(),
            ],
            laps: vec![
                Lap { metres: 1000.0, ms: 360_000, automatic: true },
                Lap { metres: 400.0, ms: 150_000, automatic: false },
            ],
        }
    }

    fn sent(route: &Route) -> Parcel {
        pack(&record("cardio-record:x"), "Running", Some(Sport::Running), route).unwrap()
    }

    fn manifest(parcel: &Parcel) -> serde_json::Value {
        let hashes: Vec<&String> = parcel.parts.iter().map(|part| &part.hash).collect();
        let session: serde_json::Value = serde_json::from_str(&parcel.session).unwrap();
        serde_json::json!({ "version": 1, "session": session, "chunks": hashes })
    }

    fn bodies(parcel: &Parcel) -> Vec<String> {
        parcel.parts.iter().map(|part| part.body.clone()).collect()
    }

    #[test]
    fn a_route_comes_back_as_it_went() {
        for points in [3, 500, 501, 1501] {
            let route = route(points);
            let parcel = sent(&route);
            assert_eq!(parcel.parts.len(), points.div_ceil(500));
            assert!(!parcel.session.contains("not for the server"));
            let back =
                unpack(&parcel.id, &manifest(&parcel).to_string(), &bodies(&parcel)).unwrap();
            let there: Vec<_> = route.segments.iter().filter(|s| !s.is_empty()).cloned().collect();
            assert_eq!(back.route.segments, there);
            assert_eq!(back.route.laps, route.laps);
            assert_eq!((back.at, back.active, back.elapsed), (START, 1_800_000, 1_900_500));
            assert_eq!((back.metres, back.sport), (5000.0, Some(Sport::Running)));
            assert_eq!((&*back.activity, &*back.name), ("cardio:running", "Running"));
        }
    }

    #[test]
    fn every_record_has_one_id_the_server_takes() {
        for id in ["0123456789abcdef0123456789abcdef", "11111111-1111-4111-8111-111111111111"] {
            assert_eq!(route_id(&format!("{KIND}{id}")), format!("{KIND}{id}"));
        }
        let file = route_id("cardio-record:import:0123456789abcdef0123:0");
        assert!(is_uuid(file.strip_prefix(KIND).unwrap()), "{file}");
        assert_eq!(file, route_id("cardio-record:import:0123456789abcdef0123:0"));
        assert_ne!(file, route_id("cardio-record:import:0123456789abcdef0123:1"));
        for id in ["0123456789ABCDEF0123456789ABCDEF", "0123456789abcdef", "../../etc/passwd"] {
            assert_ne!(route_id(&format!("{KIND}{id}")), format!("{KIND}{id}"));
        }
    }

    #[test]
    fn what_is_too_long_is_not_sent() {
        assert!(pack(&record("r"), "Run", None, &route(LONGEST)).is_some());
        assert!(pack(&record("r"), "Run", None, &route(LONGEST + 1)).is_none());
        let slow = Record { elapsed: Some(8.0 * 86_400.0), ..record("r") };
        assert!(pack(&slow, "Run", None, &route(9)).is_none());
        assert!(pack(&record("r"), "Run", None, &Route::default()).is_none());
    }

    #[test]
    fn laps_longer_than_the_distance_stay_here() {
        let mut short = record("r");
        short.metrics.insert(Metric::Distance, 1000.0);
        let parcel = pack(&short, &"跑".repeat(200), None, &route(9)).unwrap();
        let back = unpack(&parcel.id, &manifest(&parcel).to_string(), &bodies(&parcel)).unwrap();
        assert!(back.route.laps.is_empty());
        assert_eq!(back.name, "跑".repeat(106));
    }

    #[test]
    fn a_damaged_route_is_refused() {
        let parcel = sent(&route(700));
        let (good, parts) = (manifest(&parcel), bodies(&parcel));
        let taken = |manifest: &serde_json::Value, parts: &[String]| {
            unpack(&parcel.id, &manifest.to_string(), parts).is_ok()
        };
        assert!(taken(&good, &parts));
        assert!(!taken(&good, &parts[..1]));
        assert!(!taken(&good, &[parts[1].clone(), parts[0].clone()]));
        assert!(!taken(&good, &[parts[0].replacen("51.5", "51.6", 1), parts[1].clone()]));
        assert!(unpack("cardio-record:other", &good.to_string(), &parts).is_err());
        assert!(unpack(&parcel.id, "<html>", &parts).is_err());
        for (key, value) in [
            ("phase", serde_json::json!("recording")),
            ("startedAt", serde_json::json!("yesterday")),
            ("activeMilliseconds", serde_json::json!(0)),
            ("activeMilliseconds", serde_json::json!(1_900_501)),
            ("elapsedMilliseconds", serde_json::json!(LONGEST_MS + 1)),
            ("distanceMeters", serde_json::json!(-1)),
            (
                "laps",
                serde_json::json!([{"distanceMeters": 0, "activeMilliseconds": 1,
                "endDistanceMeters": 0, "automatic": true}]),
            ),
        ] {
            let mut bad = good.clone();
            bad["session"][key] = value;
            assert!(!taken(&bad, &parts), "{key}");
        }
        let mut deleted = good.clone();
        deleted["deleted"] = true.into();
        assert!(!taken(&deleted, &parts));
    }

    #[test]
    fn a_part_must_be_right_even_when_its_name_is() {
        let parcel = sent(&route(3));
        let body = &parcel.parts[0].body;
        for bad in [
            r#"{"points":[]}"#.to_string(),
            body.replacen("51.5,", "91.5,", 1),
            body.replacen("WGS84", "GCJ02", 1),
            body.replacen(r#""segment":0"#, r#""segment":-1"#, 1),
            body.replacen("2026", "26", 1),
        ] {
            assert_ne!(&bad, body);
            let mut manifest = manifest(&parcel);
            manifest["chunks"] = serde_json::json!([digest(bad.as_bytes())]);
            assert!(unpack(&parcel.id, &manifest.to_string(), &[bad]).is_err());
        }
    }

    #[test]
    fn what_1_x_wrote_is_read() {
        let body = r#"{"points":[{"latitude":30.0,"longitude":120.0,"timestamp":"2026-10-21T01:00:00.123456Z","accuracyMeters":4.5,"altitudeMeters":null,"segment":2,"coordinateSystem":"WGS84"}]}"#;
        let id = "cardio-record:11111111-1111-4111-8111-111111111111";
        let manifest = serde_json::json!({"version": 3, "chunks": [digest(body.as_bytes())],
            "session": {"id": id, "sport": "indoor", "startedAt": "2026-10-21T01:00:00.000Z",
            "activityTypeId": "", "activityName": "", "phase": "finished",
            "elapsedMilliseconds": 90000, "activeMilliseconds": 60000, "distanceMeters": 100,
            "segment": 2, "laps": [], "pauses": [{"start": 1, "end": 30001, "reason": "manual"}],
            "autoPauseEnabled": true, "autoPaused": false, "lapStartMeters": 0,
            "lapStartMilliseconds": 0, "nextSplitMeters": 1000}});
        let back = unpack(id, &manifest.to_string(), &[body.into()]).unwrap();
        assert_eq!(back.route.segments.len(), 1);
        assert_eq!(back.route.segments[0][0].altitude, None);
        assert_eq!((back.sport, back.metres), (None, 100.0));
    }
}
