//! Where a route lies on a picture of AMap (高德): the app asks for a picture around one
//! point and draws the route over it, so only that point leaves the device.
//!
//! Maps of China are shifted against WGS 84 (GCJ-02). The shift is only used for drawing,
//! never for distances and never kept. Adapted from wandergis/coordtransform, MIT,
//! copyright (c) 2015 记忆的残骸.

use std::f64::consts::{PI, TAU};

use crate::drawing::{Place, simpler, turn};
use crate::route::{Point, Route};

/// The size of the picture in pixels.
pub const WIDTH: f64 = 600.0;
pub const HEIGHT: f64 = 360.0;
/// A map can be shown from far to near.
pub const ZOOMS: std::ops::RangeInclusive<u32> = 3..=17;
/// The route stays so far from the edge, in pixels.
const MARGIN: f64 = 42.0;
/// The size of the whole world at zoom 0. AMap's pictures have 512 pixels, not 256.
const WORLD: f64 = 512.0;

/// The picture to ask for, and the route on it in pixels.
#[derive(Debug, Clone, PartialEq)]
pub struct Map {
    pub lat: f64,
    pub lon: f64,
    pub zoom: u32,
    pub lines: Vec<Vec<Place>>,
    pub start: Place,
    pub finish: Place,
}

/// `zoom`: `None` for the nearest one that shows the whole route.
pub fn map(route: &Route, zoom: Option<u32>) -> Option<Map> {
    let first = route.points().next()?;
    let mut bounds = (first.lat, first.lat, 0.0_f64, 0.0_f64);
    for point in route.points() {
        let east = turn(point.lon - first.lon);
        bounds = (
            bounds.0.min(point.lat),
            bounds.1.max(point.lat),
            bounds.2.min(east),
            bounds.3.max(east),
        );
    }
    let lat = (bounds.0 + bounds.1) / 2.0;
    let lon = turn(first.lon + (bounds.2 + bounds.3) / 2.0);
    let middle = world(lon, lat);
    let place = |point: &Point, zoom: u32| {
        let (x, y) = world(point.lon, point.lat);
        // The short way round the earth.
        let x = turn((x - middle.0) * 360.0) / 360.0;
        let size = WORLD * f64::from(1_u32 << zoom);
        (WIDTH / 2.0 + x * size, HEIGHT / 2.0 + (y - middle.1) * size)
    };
    let inside = |(x, y): Place| {
        let (right, down) = (x - WIDTH / 2.0, y - HEIGHT / 2.0);
        right.abs() <= WIDTH / 2.0 - MARGIN && down.abs() <= HEIGHT / 2.0 - MARGIN
    };
    let shows_all = |zoom: &u32| route.points().all(|point| inside(place(point, *zoom)));
    let zoom = match zoom {
        Some(zoom) => zoom.clamp(*ZOOMS.start(), *ZOOMS.end()),
        None => ZOOMS.rev().find(shows_all).unwrap_or(*ZOOMS.start()),
    };
    let segments = route.segments.iter().filter(|segment| !segment.is_empty());
    let lines = segments.map(|segment| {
        let places: Vec<Place> = segment.iter().map(|point| place(point, zoom)).collect();
        simpler(&places, 0.5)
    });
    Some(Map {
        lat,
        lon,
        zoom,
        lines: lines.collect(),
        start: place(first, zoom),
        finish: place(route.points().last()?, zoom),
    })
}

/// The place on a map of the world that is 1 wide and 1 high (Mercator), from its middle.
fn world(lon: f64, lat: f64) -> Place {
    let (lon, lat) = shifted(lon, lat);
    // The map ends there.
    let sin = lat.clamp(-85.051_128_78, 85.051_128_78).to_radians().sin();
    (lon / 360.0, -sin.atanh() / TAU)
}

/// Longitude and latitude as maps of China have them. Outside of it nothing is shifted.
fn shifted(lon: f64, lat: f64) -> (f64, f64) {
    let in_china = lon > 73.66 && lon < 135.05 && lat > 3.86 && lat < 53.55;
    if !in_china {
        return (lon, lat);
    }
    const AXIS: f64 = 6_378_245.0;
    const FLAT: f64 = 0.006_693_421_622_965_943;
    let (x, y) = (lon - 105.0, lat - 35.0);
    let wave = |times: f64, of: f64| (times * of * PI).sin();
    let both = 20.0 * wave(6.0, x) + 20.0 * wave(2.0, x);
    let north = -100.0
        + 2.0 * x
        + 3.0 * y
        + 0.2 * y * y
        + 0.1 * x * y
        + 0.2 * x.abs().sqrt()
        + (both
            + 20.0 * wave(1.0, y)
            + 40.0 * wave(1.0 / 3.0, y)
            + 160.0 * wave(1.0 / 12.0, y)
            + 320.0 * wave(1.0 / 30.0, y))
            * 2.0
            / 3.0;
    let east = 300.0
        + x
        + 2.0 * y
        + 0.1 * x * x
        + 0.1 * x * y
        + 0.1 * x.abs().sqrt()
        + (both
            + 20.0 * wave(1.0, x)
            + 40.0 * wave(1.0 / 3.0, x)
            + 150.0 * wave(1.0 / 12.0, x)
            + 300.0 * wave(1.0 / 30.0, x))
            * 2.0
            / 3.0;
    let radians = lat.to_radians();
    let magic = 1.0 - FLAT * radians.sin().powi(2);
    let meridian = AXIS * (1.0 - FLAT) / (magic * magic.sqrt());
    let parallel = AXIS / magic.sqrt() * radians.cos();
    (lon + (east / parallel).to_degrees(), lat + (north / meridian).to_degrees())
}

#[cfg(test)]
mod tests {
    use super::*;

    fn point(lat: f64, lon: f64) -> Point {
        Point { lat, lon, at: 0, altitude: None }
    }

    fn route(points: &[(f64, f64)]) -> Route {
        let segment = points.iter().map(|(lat, lon)| point(*lat, *lon)).collect();
        Route { segments: vec![segment], laps: vec![] }
    }

    fn near(a: Place, b: Place, by: f64) {
        assert!((a.0 - b.0).abs() < by && (a.1 - b.1).abs() < by, "{a:?} is not {b:?}");
    }

    #[test]
    fn maps_of_china_are_shifted_and_others_are_not() {
        // The example of coordtransform: https://github.com/wandergis/coordtransform
        near(shifted(116.404, 39.915), (116.410_244_499_169_38, 39.916_404_281_501_64), 1e-9);
        near(shifted(121.4737, 31.2304), (121.478_233, 31.228_459), 2e-4);
        for elsewhere in
            [(139.767, 35.681), (2.35, 48.86), (116.0, 3.0), (116.0, 54.0), (73.0, 35.0)]
        {
            assert_eq!(shifted(elsewhere.0, elsewhere.1), elsewhere);
        }
        // The shift begins inside of the four edges, not on them.
        for (lon, lat, inward) in [
            (73.66, 35.0, (0.01, 0.0)),
            (135.05, 35.0, (-0.01, 0.0)),
            (105.0, 3.86, (0.0, 0.01)),
            (105.0, 53.55, (0.0, -0.01)),
        ] {
            assert_eq!(shifted(lon, lat), (lon, lat));
            let inside = (lon + inward.0, lat + inward.1);
            assert_ne!(shifted(inside.0, inside.1), inside);
        }
    }

    #[test]
    fn the_whole_route_is_on_the_picture_and_as_large_as_it_can_be() {
        let around = route(&[(35.68, 139.76), (35.70, 139.78), (35.69, 139.80)]);
        let near_map = map(&around, None).unwrap();
        near((near_map.lat, near_map.lon), (35.69, 139.78), 1e-9);
        let places = || near_map.lines.iter().flatten();
        assert!(places().all(|(x, y)| (42.0..=558.0).contains(x) && (42.0..=318.0).contains(y)));
        // One step nearer and it is over the edge.
        let nearer = map(&around, Some(near_map.zoom + 1)).unwrap();
        let mut places = nearer.lines.iter().flatten();
        assert!(places.any(|(x, y)| *x < 42.0 || *x > 558.0 || *y < 42.0 || *y > 318.0));
        // North is up, east is right.
        assert!(near_map.start.1 > near_map.lines[0][1].1 && near_map.finish.0 > near_map.start.0);
    }

    #[test]
    fn a_route_of_any_size_is_shown_as_near_as_the_margin_allows() {
        let edge = |map: &Map| {
            let far = |(x, y): &Place| (x - 300.0).abs().max((y - 180.0).abs() + 120.0);
            map.lines.iter().flatten().map(far).fold(0.0, f64::max)
        };
        for step in 0..60 {
            let half = 0.001 * 1.1_f64.powi(step);
            for ends in [[(0.0, -half), (0.0, half)], [(-half, 0.0), (half, 0.0)]] {
                let shown = map(&route(&ends), None).unwrap();
                assert!(edge(&shown) <= 258.0, "{ends:?}");
                if shown.zoom < 17 {
                    let nearer = map(&route(&ends), Some(shown.zoom + 1)).unwrap();
                    assert!(edge(&nearer) > 258.0, "{ends:?}");
                }
            }
        }
    }

    #[test]
    fn the_scale_is_that_of_the_pictures() {
        // At zoom 15 the world is 512 * 2^15 pixels around: 0.01 degrees are 466 of them.
        let two = map(&route(&[(0.0, 0.0), (0.0, 0.01)]), Some(15)).unwrap();
        near(two.start, (300.0 - 233.017, 180.0), 0.01);
        near(two.finish, (300.0 + 233.017, 180.0), 0.01);
        // As much from south to north: on the equator the map stretches nothing.
        let up = map(&route(&[(0.0, 0.0), (0.01, 0.0)]), Some(15)).unwrap();
        near(up.start, (300.0, 180.0 + 233.017), 0.01);
        near(up.finish, (300.0, 180.0 - 233.017), 0.01);
        let spot = map(&route(&[(10.0, 10.0)]), None).unwrap();
        assert_eq!((spot.zoom, spot.start), (17, (300.0, 180.0)));
        let zoom = |zoom| map(&route(&[(10.0, 10.0)]), Some(zoom)).unwrap().zoom;
        assert_eq!((zoom(0), zoom(3), zoom(17), zoom(40)), (3, 3, 17, 17));
        assert_eq!(map(&Route::default(), None), None);
        // Too large for any picture: the farthest one.
        assert_eq!(map(&route(&[(60.0, -150.0), (-60.0, 20.0)]), None).unwrap().zoom, 3);
    }

    #[test]
    fn a_route_over_the_date_line_is_not_drawn_around_the_world() {
        let over = map(&route(&[(0.0, 179.99), (0.0, -179.99)]), None).unwrap();
        assert!((over.lon.abs() - 180.0).abs() < 1e-9);
        assert!(over.zoom >= 13, "{over:?}");
        assert!(over.finish.0 > over.start.0);
    }

    #[test]
    fn a_gap_stays_open() {
        let mut two = route(&[(0.0, 0.0), (0.0, 0.01)]);
        two.segments.extend([vec![], vec![point(0.0, 0.02), point(0.0, 0.03)]]);
        assert_eq!(map(&two, None).unwrap().lines.len(), 2);
    }
}
