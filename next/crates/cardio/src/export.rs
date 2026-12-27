//! A route as a GPX file. It has the name, the places and their times, and nothing about the
//! body: no heart rate, no account.

use std::fmt::Write;

use crate::route::Route;
use crate::time;

/// `None` when there is no route. `sport`: a word other apps know, such as `running`.
pub fn gpx(route: &Route, name: &str, sport: &str) -> Option<String> {
    if route.is_empty() {
        return None;
    }
    let mut file = String::from(
        "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n\
         <gpx version=\"1.1\" creator=\"Fittin\" xmlns=\"http://www.topografix.com/GPX/1/1\">\n",
    );
    // Writing to a text cannot fail.
    let _ = writeln!(file, "<trk><name>{}</name><type>{}</type>", escaped(name), escaped(sport));
    for segment in route.segments.iter().filter(|segment| !segment.is_empty()) {
        file.push_str("<trkseg>\n");
        for point in segment {
            let _ = write!(file, "<trkpt lat=\"{:.7}\" lon=\"{:.7}\">", point.lat, point.lon);
            if let Some(altitude) = point.altitude {
                let _ = write!(file, "<ele>{altitude}</ele>");
            }
            let _ = writeln!(file, "<time>{}</time></trkpt>", time::text(point.at));
        }
        file.push_str("</trkseg>\n");
    }
    file.push_str("</trk></gpx>\n");
    Some(file)
}

/// Text that is safe between tags. XML has no way to write most control characters.
fn escaped(text: &str) -> String {
    let mut safe = String::with_capacity(text.len());
    for c in text.chars().filter(|c| !c.is_control()) {
        match c {
            '&' => safe.push_str("&amp;"),
            '<' => safe.push_str("&lt;"),
            '>' => safe.push_str("&gt;"),
            _ => safe.push(c),
        }
    }
    safe
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::route::Point;

    #[test]
    fn a_route_is_written_with_its_gaps() {
        let point = |lat, at, altitude| Point { lat, lon: -0.5, at, altitude };
        let route = Route {
            segments: vec![
                vec![
                    point(51.5, 1_797_741_200_000, Some(12.5)),
                    point(51.5001, 1_797_741_201_000, None),
                ],
                vec![],
                vec![point(51.6, 1_797_741_300_000, None)],
            ],
            laps: vec![],
        };
        let expected = "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n\
<gpx version=\"1.1\" creator=\"Fittin\" xmlns=\"http://www.topografix.com/GPX/1/1\">\n\
<trk><name>Run &amp; &lt;walk&gt;</name><type>running</type>\n\
<trkseg>\n\
<trkpt lat=\"51.5000000\" lon=\"-0.5000000\"><ele>12.5</ele><time>2026-12-20T04:33:20Z</time></trkpt>\n\
<trkpt lat=\"51.5001000\" lon=\"-0.5000000\"><time>2026-12-20T04:33:21Z</time></trkpt>\n\
</trkseg>\n\
<trkseg>\n\
<trkpt lat=\"51.6000000\" lon=\"-0.5000000\"><time>2026-12-20T04:35:00Z</time></trkpt>\n\
</trkseg>\n\
</trk></gpx>\n";
        assert_eq!(gpx(&route, "Run & <walk>\u{7}", "running").unwrap(), expected);
        assert_eq!(gpx(&Route::default(), "Run", "running"), None);
    }
}
