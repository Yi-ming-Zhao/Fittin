//! Where someone went: measured positions only. A stretch without positions is a gap, and a
//! gap is never drawn over or counted.

use serde::{Deserialize, Serialize};

/// The mean radius of the earth in metres.
const EARTH: f64 = 6_371_008.8;

/// A position in WGS 84, as a receiver or a file gave it.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Point {
    /// In degrees.
    pub lat: f64,
    pub lon: f64,
    /// Milliseconds since 1970.
    pub at: i64,
    /// In metres above the sea.
    pub altitude: Option<f64>,
}

impl Point {
    pub fn is_on_earth(&self) -> bool {
        self.lat.abs() <= 90.0 && self.lon.abs() <= 180.0
    }

    /// Along the surface, in metres.
    pub fn metres_to(&self, other: &Self) -> f64 {
        let half = |a: f64, b: f64| ((b - a).to_radians() / 2.0).sin().powi(2);
        let across = self.lat.to_radians().cos() * other.lat.to_radians().cos();
        let h = half(self.lat, other.lat) + across * half(self.lon, other.lon);
        2.0 * EARTH * h.min(1.0).sqrt().asin()
    }
}

/// A stretch between two marks: a full kilometre, or one the lifter marked.
#[derive(Debug, Clone, Copy, PartialEq, Serialize, Deserialize)]
pub struct Lap {
    pub metres: f64,
    /// Moving time in milliseconds.
    pub ms: i64,
    /// Marked by the app at a full kilometre.
    pub automatic: bool,
}

/// A route and its laps. Each segment has no gap in it.
#[derive(Debug, Clone, PartialEq, Default)]
pub struct Route {
    pub segments: Vec<Vec<Point>>,
    pub laps: Vec<Lap>,
}

impl Route {
    /// Nothing can be drawn of it.
    pub fn is_empty(&self) -> bool {
        self.segments.iter().all(|segment| segment.is_empty())
    }

    pub fn points(&self) -> impl Iterator<Item = &Point> {
        self.segments.iter().flatten()
    }

    pub fn metres(&self) -> f64 {
        let along = |segment: &Vec<Point>| -> f64 {
            segment.windows(2).map(|pair| pair[0].metres_to(&pair[1])).sum()
        };
        self.segments.iter().map(along).sum()
    }
}

/// How a route is kept: whole numbers, each as the difference from the one before it, which
/// is a third of the size.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct Packed {
    segments: Vec<PackedSegment>,
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    laps: Vec<Lap>,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
struct PackedSegment {
    /// Ten-millionths of a degree: a centimetre.
    lat: Vec<i64>,
    lon: Vec<i64>,
    /// Milliseconds.
    at: Vec<i64>,
    /// Decimetres; `null` where nothing was measured. Not differences. Left out when no point
    /// has an altitude.
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    altitude: Vec<Option<i64>>,
}

const DEGREE: f64 = 1e7;
const METRE: f64 = 10.0;

fn differences(values: impl Iterator<Item = i64>) -> Vec<i64> {
    let mut before = 0;
    values.map(|value| value - std::mem::replace(&mut before, value)).collect()
}

fn sums(differences: &[i64]) -> impl Iterator<Item = i64> {
    differences.iter().scan(0_i64, |sum, difference| {
        *sum = sum.wrapping_add(*difference);
        Some(*sum)
    })
}

impl From<&Route> for Packed {
    fn from(route: &Route) -> Self {
        let pack = |segment: &Vec<Point>| {
            let altitude = segment.iter().map(|p| p.altitude.map(|m| (m * METRE).round() as i64));
            PackedSegment {
                lat: differences(segment.iter().map(|p| (p.lat * DEGREE).round() as i64)),
                lon: differences(segment.iter().map(|p| (p.lon * DEGREE).round() as i64)),
                at: differences(segment.iter().map(|p| p.at)),
                altitude: if segment.iter().any(|p| p.altitude.is_some()) {
                    altitude.collect()
                } else {
                    Vec::new()
                },
            }
        };
        let segments = route.segments.iter().filter(|segment| !segment.is_empty());
        Self { segments: segments.map(pack).collect(), laps: route.laps.clone() }
    }
}

impl From<Packed> for Route {
    fn from(packed: Packed) -> Self {
        let unpack = |segment: PackedSegment| {
            let places = sums(&segment.lat).zip(sums(&segment.lon)).zip(sums(&segment.at));
            let points = places.enumerate().map(|(number, ((lat, lon), at))| Point {
                lat: lat as f64 / DEGREE,
                lon: lon as f64 / DEGREE,
                at,
                altitude: segment
                    .altitude
                    .get(number)
                    .copied()
                    .flatten()
                    .map(|decimetres| decimetres as f64 / METRE),
            });
            points.collect()
        };
        Self { segments: packed.segments.into_iter().map(unpack).collect(), laps: packed.laps }
    }
}

#[cfg(test)]
pub(crate) mod tests {
    use super::*;

    /// A point on the equator, so many metres to the east.
    pub(crate) fn east(metres: f64, at: i64) -> Point {
        Point { lat: 0.0, lon: (metres / EARTH).to_degrees(), at, altitude: None }
    }

    #[test]
    fn distances_are_along_the_surface() {
        assert!((east(0.0, 0).metres_to(&east(1000.0, 0)) - 1000.0).abs() < 1e-6);
        // Paris to London.
        let paris = Point { lat: 48.8566, lon: 2.3522, at: 0, altitude: None };
        let london = Point { lat: 51.5074, lon: -0.1278, at: 0, altitude: None };
        assert!((paris.metres_to(&london) - 343_556.0).abs() < 100.0);
        // Across the date line, and to the other side of the earth.
        let west = Point { lat: 0.0, lon: 179.999, at: 0, altitude: None };
        let far = Point { lat: 0.0, lon: -179.999, at: 0, altitude: None };
        assert!((west.metres_to(&far) - 222.39).abs() < 0.1);
        let (north, south) = (Point { lat: 90.0, ..far }, Point { lat: -90.0, ..far });
        assert!((north.metres_to(&south) - EARTH * std::f64::consts::PI).abs() < 1.0);
    }

    #[test]
    fn only_places_on_earth_are_places() {
        let at = |lat, lon| Point { lat, lon, at: 0, altitude: None }.is_on_earth();
        assert!(at(90.0, 180.0) && at(-90.0, -180.0));
        assert!(!at(90.1, 0.0) && !at(0.0, 180.1) && !at(f64::NAN, 0.0) && !at(0.0, f64::NAN));
    }

    #[test]
    fn a_gap_adds_nothing_to_the_distance() {
        let route = Route {
            segments: vec![
                vec![east(0.0, 0), east(100.0, 1), east(150.0, 2)],
                vec![],
                vec![east(5000.0, 3), east(5050.0, 4)],
            ],
            laps: vec![],
        };
        assert!((route.metres() - 200.0).abs() < 1e-6);
        assert_eq!(route.points().count(), 5);
        assert!(!route.is_empty());
        assert!(Route::default().is_empty());
        assert!(Route { segments: vec![vec![]], laps: vec![] }.is_empty());
    }

    #[test]
    fn what_is_kept_is_the_route() {
        let point = |lat, lon, at, altitude| Point { lat, lon, at, altitude };
        let start = 1_797_741_200_000;
        let route = Route {
            segments: vec![
                vec![
                    point(35.681_236, 139.767_125, start, Some(3.2)),
                    point(35.681_336, 139.767_025, start + 1000, None),
                    point(35.681_436, 139.767_225, start + 2000, Some(-1.5)),
                ],
                vec![point(-35.0, -139.0, start + 60_000, None)],
            ],
            laps: vec![Lap { metres: 1000.0, ms: 300_000, automatic: true }],
        };
        let json = serde_json::to_string(&Packed::from(&route)).unwrap();
        assert!(json.contains(r#""lat":[356812360,1000,1000]"#), "{json}");
        assert!(json.contains(r#""at":[1797741200000,1000,1000],"altitude":[32,null,-15]"#));
        assert_eq!(json.matches("altitude").count(), 1, "the second has none: {json}");
        let back = Route::from(serde_json::from_str::<Packed>(&json).unwrap());
        assert_eq!(back, route);
        let gone = Route { segments: vec![vec![]], ..Route::default() };
        assert_eq!(Route::from(Packed::from(&gone)), Route::default());
    }
}
