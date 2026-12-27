//! A route as lines to draw, on paper of any size.

use crate::route::{Point, Route};

/// A place on the drawing.
pub type Place = (f64, f64);

/// A route seen from above, north up. Places are from 0 to `width` and from 0 to `height`,
/// of which the longer one is 1, unless the route is a single spot.
#[derive(Debug, Clone, PartialEq)]
pub struct Drawing {
    pub width: f64,
    pub height: f64,
    /// One for each segment: the gap between two of them is not drawn.
    pub lines: Vec<Vec<Place>>,
    pub start: Place,
    pub finish: Place,
    /// Where each full kilometre was reached. At most 20: of a longer route every fifth, every
    /// tenth, and so on.
    pub kilometres: Vec<(u32, Place)>,
}

/// Points nearer than this to the line are left out: a third of a pixel on a phone.
const DETAIL: f64 = 0.001;
const MOST_MARKS: u32 = 20;

/// `None` when there is nothing to draw.
pub fn drawing(route: &Route) -> Option<Drawing> {
    let first = route.points().next()?;
    let middle = {
        let (low, high) = spread(route.points().map(|point| point.lat));
        ((low + high) / 2.0).to_radians().cos()
    };
    // Small enough to be flat. Longitudes are counted from the first point, so that a route
    // over the date line stays in one piece.
    let flat = |point: &Point| (turn(point.lon - first.lon) * middle, -point.lat);
    let (left, right) = spread(route.points().map(|point| flat(point).0));
    let (top, bottom) = spread(route.points().map(|point| flat(point).1));
    let longer = (right - left).max(bottom - top);
    let scale = if longer > 0.0 { 1.0 / longer } else { 1.0 };
    let place = |point: &Point| {
        let (x, y) = flat(point);
        ((x - left) * scale, (y - top) * scale)
    };
    let segments = route.segments.iter().filter(|segment| !segment.is_empty());
    let lines = segments
        .map(|segment| simpler(&segment.iter().map(place).collect::<Vec<_>>(), DETAIL))
        .collect();
    Some(Drawing {
        width: (right - left) * scale,
        height: (bottom - top) * scale,
        lines,
        start: place(first),
        finish: place(route.points().last()?),
        kilometres: kilometres(route).iter().map(|(km, point)| (*km, place(point))).collect(),
    })
}

/// A longitude the short way round the earth: from -180 to 180.
pub(crate) fn turn(lon: f64) -> f64 {
    lon - 360.0 * (lon / 360.0).round()
}

fn spread(values: impl Iterator<Item = f64>) -> (f64, f64) {
    values.fold((f64::INFINITY, f64::NEG_INFINITY), |(low, high), value| {
        (low.min(value), high.max(value))
    })
}

/// The first point at or after each full kilometre.
fn kilometres(route: &Route) -> Vec<(u32, Point)> {
    let mut marks = Vec::new();
    let mut metres = 0.0;
    for segment in &route.segments {
        for pair in segment.windows(2) {
            metres += pair[0].metres_to(&pair[1]);
            let km = (metres / 1000.0) as u32;
            if km > marks.last().map_or(0, |(before, _)| *before) {
                marks.push((km, pair[1]));
            }
        }
    }
    let all = marks.last().map_or(0, |(km, _)| *km);
    let steps = [1, 5, 10, 50, 100, 500, 1000];
    let step = steps.into_iter().find(|step| all / step <= MOST_MARKS).unwrap_or(5000);
    marks.retain(|(km, _)| km % step == 0);
    marks
}

/// The line with fewer points, none of the others further from it than `detail`: the method
/// of Douglas and Peucker, without recursion.
pub(crate) fn simpler(line: &[Place], detail: f64) -> Vec<Place> {
    let mut keep = vec![false; line.len()];
    let mut stretches = Vec::new();
    if let Some(last) = line.len().checked_sub(1) {
        (keep[0], keep[last]) = (true, true);
        stretches.push((0, last));
    }
    while let Some((from, to)) = stretches.pop() {
        let far = (from..to)
            .skip(1)
            .map(|at| (at, off(line[at], line[from], line[to])))
            .max_by(|a, b| a.1.total_cmp(&b.1));
        if let Some((at, away)) = far
            && away > detail
        {
            keep[at] = true;
            stretches.extend([(from, at), (at, to)]);
        }
    }
    line.iter().zip(keep).filter_map(|(place, keep)| keep.then_some(*place)).collect()
}

/// How far a place is from the stretch between two others.
fn off(place: Place, from: Place, to: Place) -> f64 {
    let (x, y) = (to.0 - from.0, to.1 - from.1);
    let square = x * x + y * y;
    let along = if square > 0.0 {
        (((place.0 - from.0) * x + (place.1 - from.1) * y) / square).clamp(0.0, 1.0)
    } else {
        0.0
    };
    (place.0 - from.0 - along * x).hypot(place.1 - from.1 - along * y)
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::route::tests::east;

    fn point(lat: f64, lon: f64) -> Point {
        Point { lat, lon, at: 0, altitude: None }
    }

    fn route(segments: Vec<Vec<Point>>) -> Route {
        Route { segments, laps: vec![] }
    }

    fn near(a: Place, b: Place) {
        assert!((a.0 - b.0).abs() < 1e-6 && (a.1 - b.1).abs() < 1e-6, "{a:?} is not {b:?}");
    }

    #[test]
    fn north_is_up_and_the_longer_side_is_one() {
        // At 60 degrees north a degree east is half as long as a degree north.
        let square = [(59.5, 10.0), (60.5, 10.0), (60.5, 11.0), (59.5, 11.0)];
        let drawing =
            drawing(&route(vec![square.map(|(lat, lon)| point(lat, lon)).to_vec()])).unwrap();
        assert!((drawing.height - 1.0).abs() < 1e-9 && (drawing.width - 0.5).abs() < 1e-3);
        near(drawing.start, (0.0, 1.0));
        near(drawing.lines[0][1], (0.0, 0.0));
        near(drawing.finish, (drawing.width, 1.0));
        assert_eq!(drawing.lines[0].len(), 4);
    }

    #[test]
    fn a_route_that_begins_in_its_middle_fills_the_drawing() {
        // Half a degree to all sides at the most, wherever on the earth it is.
        for lon in [0.0, 90.0, -90.0, 120.0] {
            // A short run is drawn as large as a long ride.
            for size in [1.0, 0.1] {
                let places = [(0.0, 0.0), (0.25, 0.1), (-0.25, 0.5), (0.0, -0.5)];
                let points = places.map(|(lat, east)| point(lat * size, lon + east * size));
                let drawing = drawing(&route(vec![points.to_vec()])).unwrap();
                near((drawing.width, drawing.height), (1.0, 0.5));
                near(drawing.start, (0.5, 0.25));
                near(drawing.lines[0][1], (0.6, 0.0));
                near(drawing.lines[0][2], (1.0, 0.5));
                near(drawing.finish, (0.0, 0.25));
            }
        }
    }

    #[test]
    fn a_gap_stays_open_and_a_single_spot_is_a_spot() {
        assert_eq!(drawing(&Route::default()), None);
        assert_eq!(drawing(&route(vec![vec![]])), None);
        let spot = drawing(&route(vec![vec![point(10.0, 10.0)]])).unwrap();
        assert_eq!((spot.width, spot.height, spot.start), (0.0, 0.0, (0.0, 0.0)));
        assert_eq!(spot.lines, [vec![(0.0, 0.0)]]);
        let two = drawing(&route(vec![
            vec![east(0.0, 0), east(10.0, 1)],
            vec![],
            vec![east(90.0, 2), east(100.0, 3)],
        ]))
        .unwrap();
        assert_eq!(two.lines.len(), 2);
        near(two.lines[0][1], (0.1, 0.0));
        near(two.lines[1][0], (0.9, 0.0));
        near(two.finish, (1.0, 0.0));
    }

    #[test]
    fn a_route_over_the_date_line_stays_in_one_piece() {
        let drawing =
            drawing(&route(vec![vec![point(0.0, 179.9), point(0.0, -179.9), point(0.1, 180.0)]]))
                .unwrap();
        near(drawing.lines[0][0], (0.0, 0.5));
        near(drawing.lines[0][1], (1.0, 0.5));
        near(drawing.finish, (0.5, 0.0));
    }

    #[test]
    fn kilometres_are_marked_where_they_were_reached() {
        let line = |km: i64| (0..=km * 10).map(|step| east(step as f64 * 100.1, step)).collect();
        let marks = |km| -> Vec<u32> {
            kilometres(&route(vec![line(km)])).iter().map(|(km, _)| *km).collect()
        };
        assert!(marks(0).is_empty());
        assert_eq!(marks(3), [1, 2, 3]);
        assert_eq!(marks(20).len(), 20);
        assert_eq!(marks(21), [5, 10, 15, 20]);
        let all = kilometres(&route(vec![line(2)]));
        assert_eq!(all[1].1, east(20.0 * 100.1, 20));
        // Over a gap nothing is added.
        let two = route(vec![line(1)[..6].to_vec(), line(9)[60..66].to_vec()]);
        assert_eq!(kilometres(&two).iter().map(|(km, _)| *km).collect::<Vec<_>>(), [1]);
        // Two kilometres between two positions are one mark.
        let far = route(vec![vec![east(0.0, 0), east(2500.0, 1)]]);
        assert_eq!(kilometres(&far).iter().map(|(km, _)| *km).collect::<Vec<_>>(), [2]);
    }

    #[test]
    fn a_simpler_line_goes_the_same_way() {
        let line = [(0.0, 0.0), (0.2, 0.0005), (0.5, 0.0), (0.5, 0.4), (0.5, 1.0)];
        assert_eq!(simpler(&line, 0.001), [(0.0, 0.0), (0.5, 0.0), (0.5, 1.0)]);
        assert_eq!(simpler(&line, 0.0004).len(), 4);
        // Back to where it began.
        let loops = [(0.0, 0.0), (1.0, 0.0), (0.0, 0.0)];
        assert_eq!(simpler(&loops, 0.001), loops);
        // Past the end counts as away from the end, not from the line through it.
        let spike = [(0.0, 0.0), (1.5, 0.0), (1.0, 0.0)];
        assert_eq!(simpler(&spike, 0.001), spike);
        assert_eq!(simpler(&[], 0.001), []);
        assert_eq!(simpler(&[(0.3, 0.3)], 0.001), [(0.3, 0.3)]);
        assert_eq!(off((1.0, 2.0), (0.0, 0.0), (4.0, 0.0)), 2.0);
        // Beside a slope, and past both of its ends.
        let slope = |place| (off(place, (1.0, 2.0), (4.0, 6.0)) * 1000.0).round() / 1000.0;
        assert_eq!(slope((-1.5, 7.0)), 5.0);
        assert_eq!((slope((1.0, 1.0)), slope((7.0, 10.0))), (1.0, 5.0));
        // What lies on the line is left out, however fine the detail.
        assert_eq!(simpler(&[(0.0, 0.0), (1.0, 0.0), (2.0, 0.0)], 0.0).len(), 2);
    }
}
