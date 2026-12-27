//! `fittin-cardio`: running, cycling, rowing and the rest.
//!
//! * [`Activity`]: what each is called, what a record of it must say, whether it has a route.
//! * [`Record`]: a finished one, with its [`Metrics`] in metres and seconds.
//! * [`Recorder`]: one that goes on now, from positions and a clock.
//! * [`Route`]: where it went, kept on the device, drawn by [`drawing`] or over a [`map`].
//! * [`account`]: a route on its way to the account of the lifter and back.
//! * [`import`] reads the files of watches and other apps; [`gpx`] writes one.
//!
//! Nothing here is made up: what was not measured is not there.

pub mod account;
mod activity;
mod drawing;
mod export;
pub mod import;
mod map;
mod metric;
mod record;
mod recorder;
mod route;
mod time;

pub use activity::{Activity, ActivityWrong, Icon, MAX_NAME, Names, OTHER, Sport, Tempo, built_in};
pub use drawing::{Drawing, Place, drawing};
pub use export::gpx;
pub use map::{HEIGHT as MAP_HEIGHT, Map, WIDTH as MAP_WIDTH, ZOOMS, map};
pub use metric::{Metric, Metrics, calculated};
pub use record::{MAX_NOTE, Record, RecordWrong, Source};
pub use recorder::{Clocks, Event, Fix, Phase, Recorder, What};
pub use route::{Lap, Packed, Point, Route};
pub use time::text as time_text;
