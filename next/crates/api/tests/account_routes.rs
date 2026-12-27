//! A route in the account: as this app sends it, and as another device takes it.

mod common;

use base64::Engine;
use base64::engine::general_purpose::STANDARD;
use common::*;
use fittin_api::Core;
use fittin_api::wire::{
    CardioForm, CardioMetric, CardioRecordView, CardioSource, MetricValue, Request, Response,
    RouteHere, RouteToSend, RouteView, TakenRoute,
};

const RUN: &str = r#"<gpx><trk><type>running</type><trkseg>
<trkpt lat="51.50" lon="-0.16"><ele>20.5</ele><time>2025-12-01T06:00:00Z</time></trkpt>
<trkpt lat="51.51" lon="-0.16"><time>2025-12-01T06:06:00Z</time></trkpt></trkseg><trkseg>
<trkpt lat="51.51" lon="-0.15"><time>2025-12-01T06:08:00Z</time></trkpt>
<trkpt lat="51.51" lon="-0.14"><time>2025-12-01T06:14:00Z</time></trkpt>
</trkseg></trk></gpx>"#;
/// The server is tested with what this core sends.
const SENT: &str = "../../../backend/internal/app/testdata/core_route.json";

/// The id of the record of the file.
fn import(core: &mut Core) -> String {
    let answer = core.answer(Request::ImportFile {
        id: "file".into(),
        name: "run.gpx".into(),
        part: 0,
        parts: 1,
        data: STANDARD.encode(RUN),
        offset_minutes: 0,
    });
    let Response::Import(view) = answer else { panic!("{answer:?}") };
    let id = view.activities[0].record.id.clone();
    let request = Request::ImportRecords { file: "file".into(), records: vec![id.clone()] };
    assert!(matches!(core.answer(request), Response::Imported { records: 1 }));
    id
}

fn to_send(core: &mut Core, record: &str) -> RouteToSend {
    match core.answer(Request::RouteToSend { record: record.into() }) {
        Response::RouteToSend(Some(route)) => route,
        other => panic!("{other:?}"),
    }
}

/// What the server says about it once it is there.
fn manifest(route: &RouteToSend) -> String {
    let session: serde_json::Value = serde_json::from_str(&route.session).unwrap();
    let chunks: Vec<&String> = route.parts.iter().map(|part| &part.hash).collect();
    serde_json::json!({ "version": 1, "session": session, "chunks": chunks }).to_string()
}

fn take(core: &mut Core, route: &RouteToSend) -> TakenRoute {
    let answer = core.answer(Request::TakeRoute {
        id: route.id.clone(),
        manifest: manifest(route),
        parts: route.parts.iter().map(|part| part.body.clone()).collect(),
    });
    match answer {
        Response::RouteTaken(taken) => taken,
        other => panic!("{other:?}"),
    }
}

fn here(core: &mut Core) -> Vec<RouteHere> {
    match core.answer(Request::RoutesHere) {
        Response::RoutesHere(routes) => routes,
        other => panic!("{other:?}"),
    }
}

fn route(core: &mut Core, id: &str) -> RouteView {
    match core.answer(Request::Route { id: id.into() }) {
        Response::Route(route) => route,
        other => panic!("{other:?}"),
    }
}

fn record(core: &mut Core, request: Request) -> CardioRecordView {
    match core.answer(request) {
        Response::CardioRecord(view) => view,
        other => panic!("{other:?}"),
    }
}

#[test]
fn it_goes_to_its_record_or_becomes_one() {
    let (mut phone, mut tablet) = (core(), core());
    let id = import(&mut phone);
    let sent = to_send(&mut phone, &id);
    assert_eq!(here(&mut phone), [RouteHere { record: id.clone(), id: sent.id.clone() }]);
    assert_eq!(take(&mut phone, &sent), TakenRoute::Here { record: id.clone() });

    // There is no record of it on the tablet.
    let made = sent.id.clone();
    assert_eq!(take(&mut tablet, &sent), TakenRoute::Made { record: made.clone() });
    assert_eq!(take(&mut tablet, &sent), TakenRoute::Here { record: made.clone() });
    let view = record(&mut tablet, Request::CardioRecord { id: made.clone() });
    let original = record(&mut phone, Request::CardioRecord { id: id.clone() });
    assert_eq!((view.card.seconds, view.card.at), (original.card.seconds, original.card.at));
    assert_eq!((view.card.km, view.elapsed), (original.card.km, original.elapsed));
    assert_eq!((view.card.name.as_str(), view.card.source), ("Running", CardioSource::Device));
    assert_eq!(route(&mut tablet, &made), route(&mut phone, &id));

    // The record is there and its route is not.
    record(&mut phone, Request::DeleteRoute { id: id.clone() });
    assert_eq!(here(&mut phone), []);
    let before = record(&mut phone, Request::CardioRecord { id: id.clone() });
    assert_eq!(take(&mut phone, &sent), TakenRoute::Added { record: id.clone() });
    let after = record(&mut phone, Request::CardioRecord { id: id.clone() });
    assert_eq!(after, CardioRecordView { route: true, laps: after.laps.clone(), ..before });
    assert_eq!(route(&mut phone, &id), route(&mut tablet, &made));

    // A deleted one comes back with it.
    record(&mut phone, Request::DeleteCardioRecord { id: id.clone(), deleted: true });
    assert_eq!(here(&mut phone), []);
    assert_eq!(take(&mut phone, &sent), TakenRoute::Here { record: id.clone() });
    assert!(!record(&mut phone, Request::CardioRecord { id }).deleted);
}

#[test]
fn a_damaged_one_changes_nothing() {
    let (mut phone, mut tablet) = (core(), core());
    let id = import(&mut phone);
    let good = to_send(&mut phone, &id);
    let mut cut = good.clone();
    cut.parts[0].body.pop();
    let mut other = good.clone();
    other.id = "cardio-record:11111111-1111-4111-8111-111111111111".into();
    // The clock of whoever wrote it was years ahead.
    let mut future = good.clone();
    future.session = good.session.replacen("2025", "2925", 1);
    assert_ne!(future, good);
    let mut short = good.clone();
    short.parts.clear();
    for bad in [cut, other, future, short] {
        assert_eq!(take(&mut tablet, &bad), TakenRoute::Damaged);
    }
    assert_eq!(here(&mut tablet), []);
    assert!(matches!(
        tablet.answer(Request::CardioRecords { before: None, limit: 9 }),
        Response::CardioRecords(records) if records.is_empty()
    ));
}

#[test]
fn an_activity_that_is_not_known_here_is_one_of_its_sport() {
    let (mut phone, mut tablet) = (core(), core());
    let id = import(&mut phone);
    let mut sent = to_send(&mut phone, &id);
    sent.session = sent.session.replacen("cardio:running", "user-cardio:park", 1);
    take(&mut tablet, &sent);
    let view = record(&mut tablet, Request::CardioRecord { id: sent.id });
    assert_eq!(view.form.activity, "cardio:running");
}

#[test]
fn only_a_record_with_a_route_can_be_sent() {
    let mut core = core();
    let form = CardioForm {
        activity: "cardio:boxing".into(),
        at: clock(),
        metrics: vec![MetricValue { metric: CardioMetric::Duration, value: 600.0 }],
        elapsed: None,
        note: String::new(),
    };
    record(&mut core, Request::SaveCardioRecord { id: "r".into(), form });
    for id in ["r", "nope"] {
        assert!(matches!(
            core.answer(Request::RouteToSend { record: id.into() }),
            Response::Failed(_)
        ));
    }
}

/// `FITTIN_WRITE_ROUTE=1 cargo test -p fittin-api --test account_routes` writes it anew.
#[test]
fn the_server_is_tested_with_what_is_sent_now() {
    let mut core = core();
    let id = import(&mut core);
    let sent = to_send(&mut core, &id);
    let text = serde_json::to_string_pretty(&sent).unwrap() + "\n";
    if std::env::var_os("FITTIN_WRITE_ROUTE").is_some() {
        std::fs::create_dir_all(std::path::Path::new(SENT).parent().unwrap()).unwrap();
        std::fs::write(SENT, &text).unwrap();
    }
    assert_eq!(std::fs::read_to_string(SENT).unwrap(), text);
}
