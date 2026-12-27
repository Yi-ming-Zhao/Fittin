//! Writes the made-up lifter of `Request::Demo` into a database file, for pictures of the
//! app's screens (`next/app/test/shots`):
//!
//! cargo run -p fittin-api --features demo --example demo_db -- FILE [MINUTES EAST OF UTC]

use std::time::{SystemTime, UNIX_EPOCH};

use fittin_api::Core;
use fittin_api::wire::{Request, Response};

fn now() -> f64 {
    SystemTime::now().duration_since(UNIX_EPOCH).unwrap_or_default().as_secs_f64() * 1000.0
}

fn main() {
    let mut args = std::env::args().skip(1);
    let file = args.next().expect("the file to write");
    let offset_minutes = args.next().map_or(540, |text| text.parse().expect("minutes"));
    let mut core = Core::open(&file, now).expect("a new database");
    match core.answer(Request::Demo { now: now().floor(), offset_minutes }) {
        Response::Home(_) => println!("{file}: written"),
        other => panic!("{other:?}"),
    }
}
