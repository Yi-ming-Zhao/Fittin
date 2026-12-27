//! GPX and TCX: points with a time, a place and what a watch measured there.

use roxmltree::{Document, Node};

use super::{Found, ImportError, Note, Read, activity_called};
use crate::metric::{Metric, Metrics};
use crate::route::{Lap, Point, Route};
use crate::time;

/// Longer than this between two tracks of a TCX file is a gap. Each lap has a track of its own,
/// with nothing missing between them.
const GAP_MS: i64 = 15_000;
/// Climbs of less than so many metres are noise.
const CLIMB: f64 = 2.0;

#[derive(Debug, Clone, Copy, PartialEq)]
struct Sample {
    at: i64,
    /// `None` when the watch had no place, as indoors.
    place: Option<(f64, f64)>,
    altitude: Option<f64>,
    /// Metres since the start.
    metres: Option<f64>,
    heart_rate: Option<f64>,
    cadence: Option<f64>,
}

fn document(bytes: &[u8]) -> Result<&str, ImportError> {
    let text = std::str::from_utf8(bytes).map_err(|_| ImportError::Damaged)?;
    Ok(text.trim_start_matches('\u{feff}'))
}

/// Names are compared without their namespace: files disagree about these.
fn named<'a, 'input: 'a>(
    node: Node<'a, 'input>,
    name: &'static str,
) -> impl Iterator<Item = Node<'a, 'input>> {
    node.descendants().filter(move |node| node.is_element() && node.tag_name().name() == name)
}

fn child<'a, 'input: 'a>(node: Node<'a, 'input>, name: &str) -> Option<Node<'a, 'input>> {
    node.children().find(|node| node.is_element() && node.tag_name().name() == name)
}

fn text<'a>(node: Node<'a, '_>, name: &'static str) -> Option<&'a str> {
    named(node, name).filter_map(|node| node.text()).map(str::trim).find(|text| !text.is_empty())
}

fn number(node: Node<'_, '_>, name: &'static str) -> Option<f64> {
    text(node, name)?.parse().ok()
}

/// A number inside the tag, or inside `<Value>` in it.
fn value(node: Node<'_, '_>, name: &str) -> Option<f64> {
    let node = child(node, name)?;
    child(node, "Value").unwrap_or(node).text()?.trim().parse().ok()
}

pub(super) fn gpx(bytes: &[u8], offset_ms: i64) -> Result<Read, ImportError> {
    let file = Document::parse(document(bytes)?).map_err(|_| ImportError::Damaged)?;
    let mut read = Read::default();
    for track in named(file.root(), "trk") {
        let sample = |node: Node<'_, '_>| {
            let degrees = |name| node.attribute(name)?.trim().parse::<f64>().ok();
            Some(Sample {
                at: time::parse(text(node, "time")?, offset_ms)?,
                place: degrees("lat").zip(degrees("lon")),
                altitude: number(node, "ele"),
                metres: None,
                heart_rate: number(node, "hr"),
                cadence: number(node, "cad"),
            })
        };
        let tracks: Vec<_> =
            named(track, "trkseg").map(|part| samples(part, "trkpt", sample)).collect();
        let Some((at, metrics, elapsed)) = measured(&tracks, &mut read.notes) else {
            read.notes.push(Note::Incomplete);
            continue;
        };
        read.found.push(Found {
            activity: activity_called(text(track, "type").unwrap_or_default()).to_string(),
            at,
            metrics,
            elapsed: Some(elapsed),
            route: Route { segments: places(&tracks), laps: Vec::new() },
        });
    }
    Ok(read)
}

pub(super) fn tcx(bytes: &[u8], offset_ms: i64) -> Result<Read, ImportError> {
    let file = Document::parse(document(bytes)?).map_err(|_| ImportError::Damaged)?;
    let mut read = Read::default();
    for activity in named(file.root(), "Activity") {
        let sample = |node: Node<'_, '_>| {
            let place = child(node, "Position");
            let degrees = |name| number(place?, name);
            Some(Sample {
                at: time::parse(text(node, "Time")?, offset_ms)?,
                place: degrees("LatitudeDegrees").zip(degrees("LongitudeDegrees")),
                altitude: number(node, "AltitudeMeters"),
                metres: number(node, "DistanceMeters"),
                heart_rate: value(node, "HeartRateBpm"),
                cadence: value(node, "Cadence"),
            })
        };
        let mut tracks: Vec<Vec<Option<Sample>>> = Vec::new();
        for part in named(activity, "Track").map(|part| samples(part, "Trackpoint", sample)) {
            let last = tracks.last().and_then(|track| track.iter().rev().flatten().next());
            let next = part.iter().flatten().next();
            let joins = last.zip(next).is_some_and(|(last, next)| next.at - last.at <= GAP_MS);
            match tracks.last_mut() {
                Some(track) if joins => track.extend(part),
                _ => tracks.push(part),
            }
        }
        let laps: Vec<_> = activity.children().filter(|n| n.tag_name().name() == "Lap").collect();
        let sum = |name| laps.iter().filter_map(|lap| value(*lap, name)).sum::<f64>();
        let from_points = measured(&tracks, &mut Vec::new());
        let written = text(activity, "Id").and_then(|id| time::parse(id, offset_ms));
        let Some(at) = from_points.as_ref().map(|(at, ..)| *at).or(written) else {
            read.notes.push(Note::Incomplete);
            continue;
        };
        let (_, mut metrics, elapsed) = from_points.unwrap_or_default();
        for (metric, name) in [
            (Metric::Duration, "TotalTimeSeconds"),
            (Metric::Distance, "DistanceMeters"),
            (Metric::Calories, "Calories"),
        ] {
            let total = sum(name);
            if total > 0.0 {
                metrics.insert(metric, total);
            }
        }
        // The laps say what was measured over all of the time, the points only what was
        // measured at some moments. The two are never mixed, and some laps are not all.
        for (metric, name) in [
            (Metric::HeartRate, "AverageHeartRateBpm"),
            (Metric::MaxHeartRate, "MaximumHeartRateBpm"),
            (Metric::Cadence, "Cadence"),
        ] {
            let at_points = metrics.remove(&metric).is_some();
            let in_laps = laps.iter().any(|lap| value(*lap, name).is_some());
            match over_laps(&laps, metric, name) {
                Some(value) => drop(metrics.insert(metric, value)),
                None if at_points || in_laps => read.notes.push(Note::SomeLaps(metric)),
                None => {}
            }
        }
        let sport = activity.attribute("Sport").unwrap_or_default();
        read.found.push(Found {
            activity: activity_called(sport).to_string(),
            at,
            metrics,
            elapsed: Some(elapsed),
            route: Route { segments: places(&tracks), laps: laps_of(&laps) },
        });
    }
    Ok(read)
}

fn laps_of(laps: &[Node<'_, '_>]) -> Vec<Lap> {
    let lap = |lap: &Node<'_, '_>| {
        let seconds = value(*lap, "TotalTimeSeconds").filter(|s| Metric::Duration.allows(*s))?;
        let metres = value(*lap, "DistanceMeters").filter(|metres| *metres > 0.0)?;
        Some(Lap { metres, ms: (seconds * 1000.0).round() as i64, automatic: false })
    };
    laps.iter().filter_map(lap).collect()
}

/// The highest of the laps, or their average, each for its time. `None` when a lap does not say.
fn over_laps(laps: &[Node<'_, '_>], metric: Metric, name: &str) -> Option<f64> {
    let (mut sum, mut time, mut most) = (0.0, 0.0, f64::MIN);
    for lap in laps {
        let seconds = value(*lap, "TotalTimeSeconds").filter(|s| Metric::Duration.allows(*s))?;
        let value = value(*lap, name).filter(|value| metric.allows(*value))?;
        sum += value * seconds;
        time += seconds;
        most = most.max(value);
    }
    if laps.is_empty() {
        return None;
    }
    Some(if metric == Metric::MaxHeartRate { most } else { sum / time })
}

/// The points of a track in the order of their times. `None`: a point without a time, where the
/// track is broken.
fn samples<'a, 'input: 'a>(
    track: Node<'a, 'input>,
    name: &'static str,
    sample: impl Fn(Node<'a, 'input>) -> Option<Sample>,
) -> Vec<Option<Sample>> {
    let mut samples: Vec<Option<Sample>> = Vec::new();
    let mut last = i64::MIN;
    for found in named(track, name).map(sample) {
        // A point from before the last one is a mistake.
        if found.is_none_or(|sample| sample.at > last) {
            samples.push(found);
        }
        last = found.map_or(last, |sample| last.max(sample.at));
    }
    samples
}

fn place(sample: &Sample) -> Option<Point> {
    let (lat, lon) = sample.place?;
    let point = Point { lat, lon, at: sample.at, altitude: sample.altitude };
    point.is_on_earth().then_some(point)
}

/// The places of the tracks, broken where one is missing.
fn places(tracks: &[Vec<Option<Sample>>]) -> Vec<Vec<Point>> {
    let mut segments = Vec::new();
    for track in tracks {
        let points: Vec<Option<Point>> =
            track.iter().map(|sample| sample.as_ref().and_then(place)).collect();
        let parts = points.split(|point| point.is_none());
        segments.extend(parts.map(|part| part.iter().flatten().copied().collect::<Vec<_>>()));
    }
    segments.retain(|segment: &Vec<Point>| !segment.is_empty());
    segments
}

/// The start, what can be measured from the points, and the seconds from the first to the last.
/// The time spent moving is that within the tracks. `None` for fewer than two points.
fn measured(tracks: &[Vec<Option<Sample>>], notes: &mut Vec<Note>) -> Option<(i64, Metrics, f64)> {
    let all = || tracks.iter().flatten().flatten();
    let (first, last) = (all().next()?, all().last()?);
    if last.at <= first.at {
        return None;
    }
    let seconds = |track: &Vec<Option<Sample>>| {
        let mut times = track.iter().flatten().map(|sample| sample.at);
        let first = times.next()?;
        Some((times.next_back()? - first) as f64 / 1000.0)
    };
    let mut metrics = Metrics::new();
    metrics.insert(Metric::Duration, tracks.iter().filter_map(seconds).sum());
    let counted = last.metres.zip(first.metres).map(|(last, first)| last - first);
    let route = Route { segments: places(tracks), laps: Vec::new() };
    let metres = counted.filter(|metres| *metres > 0.0).unwrap_or_else(|| route.metres());
    if metres > 0.0 {
        metrics.insert(Metric::Distance, metres);
    }
    let climbed: f64 = tracks.iter().map(|track| climb(track.iter().flatten())).sum();
    if climbed > 0.0 {
        metrics.insert(Metric::Ascent, climbed);
    }
    let beats: Vec<f64> = all()
        .filter_map(|sample| sample.heart_rate)
        .filter(|beats| Metric::HeartRate.allows(*beats))
        .collect();
    if !beats.is_empty() {
        metrics.insert(Metric::HeartRate, beats.iter().sum::<f64>() / beats.len() as f64);
        metrics.insert(Metric::MaxHeartRate, beats.iter().copied().fold(0.0, f64::max));
        if beats.len() < all().count() {
            notes.push(Note::SomeHeartRates);
        }
    }
    let steps: Vec<f64> = all().filter_map(|sample| sample.cadence).collect();
    if !steps.is_empty() {
        metrics.insert(Metric::Cadence, steps.iter().sum::<f64>() / steps.len() as f64);
    }
    Some((first.at, metrics, (last.at - first.at) as f64 / 1000.0))
}

/// All the climbs of at least [`CLIMB`] metres: an altitude that trembles is no hill.
fn climb<'a>(samples: impl Iterator<Item = &'a Sample>) -> f64 {
    let mut climbed = 0.0;
    let mut low: Option<f64> = None;
    for altitude in samples.filter_map(|sample| sample.altitude).filter(|a| a.is_finite()) {
        let from = *low.get_or_insert(altitude);
        if altitude - from >= CLIMB {
            climbed += altitude - from;
            low = Some(altitude);
        } else {
            low = Some(from.min(altitude));
        }
    }
    climbed
}

#[cfg(test)]
mod tests {
    use super::super::{Format, read};
    use super::*;

    fn gpx(text: &str) -> Read {
        read(Format::Gpx, text.as_bytes(), 0, None).unwrap()
    }

    fn tcx(text: &str) -> Read {
        read(Format::Tcx, text.as_bytes(), 0, None).unwrap()
    }

    fn close(value: f64, expected: f64) {
        assert!((value - expected).abs() < 0.01, "{value} is not {expected}");
    }

    const LAPS: &str = r#"<TrainingCenterDatabase xmlns="http://www.garmin.com/xmlschemas/TrainingCenterDatabase/v2"><Activities><Activity Sport="Running">
<Id>2026-09-04T01:00:00Z</Id>
<Lap StartTime="2026-09-04T01:00:00Z"><TotalTimeSeconds>60</TotalTimeSeconds><DistanceMeters>200</DistanceMeters><Calories>20</Calories>
<AverageHeartRateBpm><Value>120</Value></AverageHeartRateBpm><MaximumHeartRateBpm><Value>145</Value></MaximumHeartRateBpm><Cadence>80</Cadence>
<Track><Trackpoint><Time>2026-09-04T01:00:05Z</Time><HeartRateBpm><Value>200</Value></HeartRateBpm><Cadence>200</Cadence></Trackpoint>
<Trackpoint><Time>2026-09-04T01:00:10Z</Time><HeartRateBpm><Value>200</Value></HeartRateBpm></Trackpoint></Track></Lap>
<Lap StartTime="2026-09-04T01:01:00Z"><TotalTimeSeconds>600</TotalTimeSeconds><DistanceMeters>2000</DistanceMeters><Calories>100</Calories>
SECOND<Track><Trackpoint><Time>2026-09-04T01:12:00Z</Time></Trackpoint></Track></Lap>
</Activity></Activities></TrainingCenterDatabase>"#;

    #[test]
    fn a_gpx_run_has_its_time_its_way_and_its_climb() {
        let read = gpx(r#"<?xml version="1.0"?>
<gpx><trk><trkseg>
<trkpt lat="31.2304" lon="121.4737"><ele>3</ele><time>2026-09-04T00:00:00Z</time></trkpt>
<trkpt lat="31.2314" lon="121.4737"><ele>8</ele><time>2026-09-04T00:05:00Z</time></trkpt>
</trkseg></trk></gpx>"#);
        let run = &read.found[0];
        assert_eq!(run.activity, "cardio:running");
        assert_eq!(run.at, 1_788_480_000_000);
        close(run.metrics[&Metric::Distance], 111.19);
        assert_eq!(run.metrics[&Metric::Duration], 300.0);
        assert_eq!(run.metrics[&Metric::Ascent], 5.0);
        assert_eq!(run.metrics.len(), 3);
        assert_eq!((run.elapsed, run.route.points().count()), (None, 2));
        assert_eq!(read.notes, []);
    }

    #[test]
    fn who_stands_still_goes_no_distance_and_climbs_nothing() {
        let read = gpx(r#"<gpx><trk><trkseg>
<trkpt lat="30" lon="120"><ele>3</ele><time>2026-10-20T00:00:00Z</time><hr>90</hr></trkpt>
<trkpt lat="30" lon="120"><ele>3</ele><time>2026-10-20T00:01:00Z</time><hr>110</hr></trkpt>
</trkseg></trk></gpx>"#);
        let expected =
            [(Metric::Duration, 60.0), (Metric::HeartRate, 100.0), (Metric::MaxHeartRate, 110.0)];
        assert_eq!(read.found[0].metrics, Metrics::from(expected));
        assert_eq!(read.notes, [], "every point has a heart rate");
    }

    #[test]
    fn gaps_and_tracks_stay_apart() {
        let read = gpx(r#"<gpx><trk><trkseg>
<trkpt lat="30" lon="120"><time>2026-10-20T00:00:00Z</time></trkpt>
<trkpt lat="30.001" lon="120"><time>2026-10-20T00:01:00Z</time></trkpt>
</trkseg><trkseg>
<trkpt lat="31" lon="121"><time>2026-10-20T01:00:00Z</time></trkpt>
<trkpt lat="31.001" lon="121"><time>2026-10-20T01:01:30Z</time></trkpt>
</trkseg></trk><trk><type>cycling</type><trkseg>
<trkpt lat="30" lon="120"><time>2026-10-21T00:00:00Z</time></trkpt>
<trkpt lat="30.001" lon="120"><time>2026-10-21T00:01:00Z</time></trkpt>
</trkseg></trk><trk><trkseg><trkpt lat="30" lon="120"><time>2026-10-21T00:00:00Z</time></trkpt></trkseg></trk></gpx>"#);
        assert_eq!(read.found.len(), 2);
        assert_eq!(read.notes, [Note::Incomplete]);
        let run = &read.found[0];
        close(run.metrics[&Metric::Distance], 222.39);
        assert_eq!(run.route.segments.len(), 2);
        // The hour between the two was a pause.
        assert_eq!((run.metrics[&Metric::Duration], run.elapsed), (150.0, Some(3690.0)));
        assert_eq!(read.found[1].activity, "cardio:cycling");
    }

    #[test]
    fn a_broken_point_breaks_the_line() {
        let read = gpx(r#"<gpx><trk><trkseg>
<trkpt lat="0" lon="0"><time>2026-10-20T00:00:00Z</time><extensions><hr>100</hr><cad>80</cad></extensions></trkpt>
<trkpt lat="0" lon="0.001"><time>2026-10-20T00:00:10Z</time><extensions><hr>140</hr><cad>90</cad></extensions></trkpt>
<trkpt lat="0" lon="0.002"><time>no time</time></trkpt>
<trkpt lat="0" lon="0.003"><time>2026-10-20T00:00:30Z</time></trkpt>
<trkpt lat="0" lon="0.004"><time>2026-10-20T00:00:40Z</time><hr>0</hr></trkpt>
<trkpt lat="0" lon="9"><time>2026-10-20T00:00:40Z</time></trkpt>
<trkpt lat="0" lon="200"><time>2026-10-20T00:00:50Z</time></trkpt>
<trkpt lat="0" lon="0.006"><time>2026-10-20T00:01:00Z</time></trkpt>
</trkseg></trk></gpx>"#);
        let run = &read.found[0];
        let sizes: Vec<usize> = run.route.segments.iter().map(Vec::len).collect();
        assert_eq!(sizes, [2, 2, 1]);
        close(run.metrics[&Metric::Distance], 222.39);
        assert_eq!(run.metrics[&Metric::Duration], 60.0);
        assert_eq!(run.metrics[&Metric::HeartRate], 120.0);
        assert_eq!(run.metrics[&Metric::MaxHeartRate], 140.0);
        assert_eq!(run.metrics[&Metric::Cadence], 85.0);
        assert_eq!(read.notes, [Note::SomeHeartRates]);
    }

    #[test]
    fn small_ups_and_downs_are_no_climb() {
        let climbed = |altitudes: &[f64]| {
            let sample = |altitude: &f64| Sample {
                at: 0,
                place: None,
                altitude: Some(*altitude),
                metres: None,
                heart_rate: None,
                cadence: None,
            };
            climb(altitudes.iter().map(sample).collect::<Vec<_>>().iter())
        };
        assert_eq!(climbed(&[10.0, 11.0, 10.0, 11.5, 10.0]), 0.0);
        assert_eq!(climbed(&[10.0, 11.0, 12.0, 13.0, 14.5]), 4.5);
        assert_eq!(climbed(&[10.0, 15.0, 5.0, 8.0]), 8.0);
        assert_eq!(climbed(&[10.0, f64::NAN, 12.0]), 2.0);
    }

    #[test]
    fn a_tcx_file_says_what_its_laps_add_up_to() {
        let second = "<AverageHeartRateBpm><Value>180</Value></AverageHeartRateBpm><MaximumHeartRateBpm><Value>195</Value></MaximumHeartRateBpm><Cadence>100</Cadence>";
        let read = tcx(&LAPS.replace("SECOND", second));
        let run = &read.found[0];
        assert_eq!(run.activity, "cardio:running");
        assert_eq!(run.metrics[&Metric::Duration], 660.0);
        assert_eq!(run.metrics[&Metric::Distance], 2200.0);
        assert_eq!(run.metrics[&Metric::Calories], 120.0);
        close(run.metrics[&Metric::HeartRate], 174.545);
        assert_eq!(run.metrics[&Metric::MaxHeartRate], 195.0);
        close(run.metrics[&Metric::Cadence], 98.18);
        assert_eq!(run.elapsed, Some(715.0), "from the first point to the last");
        assert_eq!(run.route.laps.len(), 2);
        assert_eq!(run.route.laps[1], Lap { metres: 2000.0, ms: 600_000, automatic: false });
        assert_eq!(read.notes, []);
        assert_eq!(run.at, 1_788_483_605_000, "of the first point");
    }

    #[test]
    fn some_laps_are_not_the_whole_activity() {
        let read = tcx(&LAPS.replace("SECOND", ""));
        let run = &read.found[0];
        for metric in [Metric::HeartRate, Metric::MaxHeartRate, Metric::Cadence] {
            assert_eq!(run.metrics.get(&metric), None);
            assert!(read.notes.contains(&Note::SomeLaps(metric)));
        }
        assert_eq!((read.notes.len(), run.metrics[&Metric::Duration]), (3, 660.0));
        // A heart that does not beat spoils only its own average.
        let second = "<AverageHeartRateBpm><Value>0</Value></AverageHeartRateBpm><MaximumHeartRateBpm><Value>195</Value></MaximumHeartRateBpm><Cadence>0</Cadence>";
        let read = tcx(&LAPS.replace("SECOND", second));
        assert_eq!(read.notes, [Note::SomeLaps(Metric::HeartRate)]);
        assert_eq!(read.found[0].metrics[&Metric::MaxHeartRate], 195.0);
        close(read.found[0].metrics[&Metric::Cadence], 80.0 * 60.0 / 660.0);
    }

    #[test]
    fn what_only_the_points_or_nobody_measured_is_left_out() {
        let average = "<AverageHeartRateBpm><Value>120</Value></AverageHeartRateBpm>";
        let far = "<DistanceMeters>200</DistanceMeters>";
        let text = LAPS
            .replace("SECOND", "")
            .replace(average, "")
            .replace(far, "<DistanceMeters>0</DistanceMeters>");
        let read = tcx(&text);
        assert!(read.notes.contains(&Note::SomeLaps(Metric::HeartRate)));
        assert_eq!(read.found[0].metrics.get(&Metric::HeartRate), None);
        let laps = &read.found[0].route.laps;
        assert_eq!(laps[..], [Lap { metres: 2000.0, ms: 600_000, automatic: false }]);
        // A watch that counted no metres leaves them to the places.
        let point = |second: u32, lon: &str| {
            format!(
                "<Trackpoint><Time>2026-09-04T02:00:{second}Z</Time><Position><LatitudeDegrees>0</LatitudeDegrees><LongitudeDegrees>{lon}</LongitudeDegrees></Position><DistanceMeters>0</DistanceMeters></Trackpoint>"
            )
        };
        let read = tcx(&format!(
            "<A><Activity><Lap><Track>{}{}</Track></Lap></Activity></A>",
            point(10, "0"),
            point(20, "0.001"),
        ));
        close(read.found[0].metrics[&Metric::Distance], 111.19);
    }

    #[test]
    fn a_tcx_file_may_have_only_laps_or_only_points() {
        let read = tcx(r#"<TrainingCenterDatabase><Activities><Activity Sport="Other">
<Id>2026-09-04T01:00:00Z</Id><Lap><TotalTimeSeconds>600</TotalTimeSeconds></Lap></Activity>
<Activity Sport="Biking"><Lap><Track>
<Trackpoint><Time>2026-09-04T02:00:00Z</Time><Position><LatitudeDegrees>0</LatitudeDegrees><LongitudeDegrees>0</LongitudeDegrees></Position><DistanceMeters>10</DistanceMeters></Trackpoint>
<Trackpoint><Time>2026-09-04T02:00:20Z</Time><Position><LatitudeDegrees>0</LatitudeDegrees><LongitudeDegrees>0.001</LongitudeDegrees></Position><DistanceMeters>130</DistanceMeters></Trackpoint>
</Track></Lap><Lap><Track>
<Trackpoint><Time>2026-09-04T02:00:35Z</Time><Position><LatitudeDegrees>0</LatitudeDegrees><LongitudeDegrees>0.002</LongitudeDegrees></Position><DistanceMeters>250</DistanceMeters></Trackpoint>
</Track></Lap><Lap><Track>
<Trackpoint><Time>2026-09-04T02:01:00Z</Time><Position><LatitudeDegrees>0</LatitudeDegrees><LongitudeDegrees>0.003</LongitudeDegrees></Position><DistanceMeters>370</DistanceMeters></Trackpoint>
</Track></Lap></Activity>
<Activity Sport="Running"><Lap/></Activity></Activities></TrainingCenterDatabase>"#);
        assert_eq!(read.found.len(), 2);
        assert_eq!(read.found[0].activity, "cardio:generic");
        assert_eq!(read.found[0].at, 1_788_483_600_000);
        let ride = &read.found[1];
        assert_eq!(ride.activity, "cardio:cycling");
        // What the watch counted, not what lies between the points.
        assert_eq!(ride.metrics[&Metric::Distance], 360.0);
        // Two laps with 15 seconds between them are one stretch; 25 are a gap.
        assert_eq!(ride.route.segments.iter().map(Vec::len).collect::<Vec<_>>(), [3, 1]);
        assert_eq!((ride.metrics[&Metric::Duration], ride.elapsed), (35.0, Some(60.0)));
        assert_eq!(read.notes, [Note::Incomplete]);
    }

    #[test]
    fn a_file_that_breaks_off_is_damaged() {
        for text in ["<gpx><trk>", "<gpx>\u{0}</gpx>"] {
            assert_eq!(read(Format::Gpx, text.as_bytes(), 0, None), Err(ImportError::Damaged));
            assert_eq!(read(Format::Tcx, text.as_bytes(), 0, None), Err(ImportError::Damaged));
        }
        assert_eq!(read(Format::Gpx, b"<gpx>\xff</gpx>", 0, None), Err(ImportError::Damaged));
        assert_eq!(
            read(Format::Gpx, "\u{feff}<gpx/>".as_bytes(), 0, None),
            Err(ImportError::Nothing)
        );
    }
}
