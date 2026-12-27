//! Cardio: records, activities, routes and recordings.

mod common;

use common::TempDir;
use fittin_cardio::{
    Activity, Event, Fix, Lap, Metric, Names, Point, Record, Route, Source, What, built_in,
};
use fittin_store::cardio::{RecordingStart, RouteRow};
use fittin_store::{Kept, Store};

fn record(id: &str, at: i64) -> Record {
    Record {
        id: id.into(),
        activity: "cardio:running".into(),
        name: "Running".into(),
        at,
        metrics: [(Metric::Duration, 1500.0), (Metric::Distance, 5000.0)].into(),
        elapsed: None,
        note: String::new(),
        source: Source::Manual,
        file: None,
    }
}

fn route() -> Route {
    let point = |lon, at| Point { lat: 35.0, lon, at, altitude: None };
    Route {
        segments: vec![vec![point(139.0, 1000), point(139.001, 2000)]],
        laps: vec![Lap { metres: 91.0, ms: 1000, automatic: false }],
    }
}

fn own(id: &str, name: &str) -> Activity {
    Activity { id: id.into(), names: Names::new(name, ""), ..built_in()[0].clone() }
}

fn start(id: &str, at: i64) -> RecordingStart {
    RecordingStart { id: id.into(), activity: built_in()[0].clone(), at, auto_pause: true }
}

fn fix(elapsed: i64) -> Event {
    let fix = Fix { lat: 35.0, lon: 139.0, at: elapsed, accuracy: 4.0, altitude: Some(3.5) };
    Event { elapsed, what: What::Fix(fix) }
}

#[test]
fn a_record_is_deleted_and_brought_back() {
    let mut store = Store::open_in_memory().unwrap();
    store.save_cardio_record(&record("a", 10), 1).unwrap();
    store.save_cardio_record(&record("b", 20), 1).unwrap();
    assert!(store.delete_cardio_record("b", true, 2).unwrap());
    let kept = |id, at, deleted| Kept { doc: record(id, at), deleted };
    assert_eq!(store.cardio_records().unwrap(), [kept("b", 20, true), kept("a", 10, false)]);
    assert_eq!(store.cardio_record("b").unwrap(), Some(kept("b", 20, true)));
    assert!(store.delete_cardio_record("b", false, 3).unwrap());
    assert_eq!(store.cardio_record("b").unwrap(), Some(kept("b", 20, false)));
    assert!(!store.delete_cardio_record("c", true, 3).unwrap());
}

#[test]
fn the_lifters_activities_keep_their_place_in_the_list() {
    let mut store = Store::open_in_memory().unwrap();
    store.save_cardio_activity(&own("a", "Rucking"), 1).unwrap();
    store.save_cardio_activity(&own("b", "Padel"), 2).unwrap();
    store.save_cardio_activity(&own("a", "Ruck march"), 3).unwrap();
    let names = |store: &Store| -> Vec<(String, bool)> {
        let all = store.cardio_activities().unwrap();
        all.into_iter().map(|kept| (kept.doc.names.en, kept.deleted)).collect()
    };
    assert_eq!(names(&store), [("Padel".into(), false), ("Ruck march".into(), false)]);
    assert!(store.delete_cardio_activity("b", true, 4).unwrap());
    assert_eq!(names(&store)[0], ("Padel".into(), true), "old records still have its name");
}

#[test]
fn a_file_is_imported_with_its_routes() {
    let mut store = Store::open_in_memory().unwrap();
    let found = [(record("a", 10), route()), (record("b", 20), Route::default())];
    store.import_cardio(&found, 1).unwrap();
    assert_eq!(store.cardio_records().unwrap().len(), 2);
    assert_eq!(store.cardio_route("a").unwrap(), Some(route()));
    assert_eq!(store.cardio_route("b").unwrap(), None, "it has none");
    let rows = store.cardio_routes().unwrap();
    assert!(matches!(&rows[..], [RouteRow { record, bytes }] if record == "a" && *bytes > 50));

    // Laps without a place are worth keeping.
    let laps = Route { segments: vec![], ..route() };
    store.import_cardio(&[(record("c", 30), laps.clone())], 1).unwrap();
    assert_eq!(store.cardio_route("c").unwrap(), Some(laps));

    assert!(store.delete_cardio_route("a").unwrap());
    assert!(!store.delete_cardio_route("a").unwrap());
    assert_eq!(store.cardio_route("a").unwrap(), None);
    assert!(!store.cardio_record("a").unwrap().unwrap().deleted, "the record stays");
}

#[test]
fn the_route_of_a_deleted_record_is_let_go_later() {
    let mut store = Store::open_in_memory().unwrap();
    store.import_cardio(&[(record("a", 10), route()), (record("b", 20), route())], 1).unwrap();
    store.delete_cardio_record("a", true, 2).unwrap();
    assert!(store.cardio_route("a").unwrap().is_some(), "the delete can be taken back");
    assert_eq!(store.forget_routes().unwrap(), 1);
    assert_eq!(store.cardio_route("a").unwrap(), None);
    assert!(store.cardio_route("b").unwrap().is_some());
}

#[test]
fn a_recording_is_there_again_after_the_app_was_closed() {
    let dir = TempDir::new("recording");
    let path = dir.file("app.db");
    let mut store = Store::open(&path).unwrap();
    assert!(store.start_recording(&start("r", 100)).unwrap());
    assert!(!store.start_recording(&start("r", 200)).unwrap());
    store.add_events("r", &[fix(0), fix(1000)]).unwrap();
    store.add_events("r", &[]).unwrap();
    store.add_events("r", &[Event { elapsed: 2000, what: What::Pause }]).unwrap();
    drop(store);

    let mut store = Store::open(&path).unwrap();
    let (began, events) = store.recording("r").unwrap().unwrap();
    assert_eq!(began, start("r", 100));
    assert_eq!(events, [fix(0), fix(1000), Event { elapsed: 2000, what: What::Pause }]);
    assert!(store.start_recording(&start("s", 50)).unwrap());
    assert_eq!(store.recordings().unwrap(), ["r", "s"]);
    assert_eq!(store.recording("s").unwrap().unwrap().1, []);
    assert_eq!(store.recording("t").unwrap(), None);
    assert!(store.add_events("t", &[fix(0)]).is_err(), "there is no such recording");

    // Saved: the record and the route are there, the recording is gone.
    store.finish_recording(&record("r", 100), &route(), 5).unwrap();
    assert_eq!(store.recordings().unwrap(), ["s"]);
    assert_eq!(store.recording("r").unwrap(), None);
    assert_eq!(store.cardio_route("r").unwrap(), Some(route()));
    assert_eq!(store.cardio_record("r").unwrap().unwrap().doc, record("r", 100));

    assert!(store.discard_recording("s").unwrap());
    assert!(!store.discard_recording("s").unwrap());
    // Nothing of either is left behind.
    assert!(store.start_recording(&start("r", 1)).unwrap());
    assert_eq!(store.recording("r").unwrap().unwrap().1, []);
}
