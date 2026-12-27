//! Importing files of watches and other apps: a look first, then only what the lifter wants.

mod common;

use base64::Engine;
use base64::engine::general_purpose::STANDARD;
use common::*;
use fittin_api::Core;
use fittin_api::wire::{
    CardioForm, CardioMetric, CardioRecordView, CardioSource, FileNote, ImportColumn,
    ImportColumns, ImportField, ImportFormat, ImportProblem, ImportState, ImportView, MetricValue,
    Request, Response,
};

const GPX: &str = r#"<gpx><trk><type>running</type><trkseg>
<trkpt lat="0" lon="0"><time>2025-12-01T06:00:00Z</time></trkpt>
<trkpt lat="0" lon="0.01"><time>2025-12-01T06:05:00Z</time></trkpt>
</trkseg></trk><trk><type>cycling</type><trkseg>
<trkpt lat="0" lon="0"><time>2025-12-02T06:00:00Z</time></trkpt>
<trkpt lat="0" lon="0.05"><time>2025-12-02T06:10:00Z</time></trkpt>
</trkseg></trk><trk/></gpx>"#;

fn part(core: &mut Core, name: &str, (part, parts): (u32, u32), bytes: &[u8]) -> Response {
    core.answer(Request::ImportFile {
        id: "file".into(),
        name: name.into(),
        part,
        parts,
        data: STANDARD.encode(bytes),
        offset_minutes: 60,
    })
}

fn view(response: Response) -> ImportView {
    match response {
        Response::Import(view) => view,
        other => panic!("{other:?}"),
    }
}

fn look(core: &mut Core, name: &str, text: &str) -> ImportView {
    view(part(core, name, (0, 1), text.as_bytes()))
}

fn states(view: &ImportView) -> Vec<ImportState> {
    view.activities.iter().map(|card| card.state).collect()
}

fn import(core: &mut Core, ids: &[&str]) -> u32 {
    let records = ids.iter().map(|id| id.to_string()).collect();
    match core.answer(Request::ImportRecords { file: "file".into(), records }) {
        Response::Imported { records } => records,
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
fn a_file_is_looked_at_and_only_then_saved() {
    let mut core = core();
    let found = look(&mut core, "watch.gpx", GPX);
    assert_eq!((found.name.as_str(), found.format), ("watch.gpx", ImportFormat::Gpx));
    assert_eq!((found.table.is_none(), &found.notes[..]), (true, &[FileNote::Incomplete][..]));
    let (run, ride) = (&found.activities[0], &found.activities[1]);
    assert_eq!((run.record.name.as_str(), run.record.seconds), ("Running", 300.0));
    assert!((run.record.km.unwrap() - 1.112).abs() < 0.001);
    assert_eq!((run.route, run.laps, run.record.source), (true, 0, CardioSource::Gpx));
    assert_eq!(ride.record.name, "Cycling");
    assert_eq!(states(&found), [ImportState::New, ImportState::New]);
    let id = run.record.id.clone();
    assert!(id.starts_with("cardio-record:import:") && id.ends_with(":0"), "{id}");
    refused(core.answer(Request::CardioRecord { id: id.clone() }));

    assert_eq!(import(&mut core, &[&id, "something else"]), 1);
    let saved = record(&mut core, Request::CardioRecord { id: id.clone() });
    assert_eq!((saved.route, saved.card.at), (true, run.record.at));
    let again = look(&mut core, "renamed.gpx", GPX);
    assert_eq!(states(&again), [ImportState::Imported, ImportState::New]);

    // What was corrected since is not written over.
    let mut form = saved.form;
    form.note = "with a dog".into();
    record(&mut core, Request::SaveCardioRecord { id: id.clone(), form });
    assert_eq!(import(&mut core, &[&id]), 0);
    let kept = record(&mut core, Request::CardioRecord { id: id.clone() });
    assert_eq!((kept.note.as_str(), kept.card.source), ("with a dog", CardioSource::Gpx));

    // A deleted one can come back from its file.
    record(&mut core, Request::DeleteCardioRecord { id: id.clone(), deleted: true });
    assert_eq!(states(&look(&mut core, "watch.gpx", GPX))[0], ImportState::Deleted);
    assert_eq!(import(&mut core, &[&id]), 1);
    assert!(!record(&mut core, Request::CardioRecord { id }).deleted);
}

#[test]
fn the_same_activity_from_somewhere_else_is_noticed() {
    let mut core = core();
    let seconds = MetricValue { metric: CardioMetric::Duration, value: 302.0 };
    let km = MetricValue { metric: CardioMetric::Distance, value: 1.12 };
    let form = CardioForm {
        activity: "cardio:running".into(),
        at: 1_764_568_860_000.0,
        metrics: vec![seconds, km],
        elapsed: None,
        note: String::new(),
    };
    record(&mut core, Request::SaveCardioRecord { id: "typed".into(), form });
    let found = look(&mut core, "watch.gpx", GPX);
    assert_eq!(states(&found), [ImportState::Similar, ImportState::New]);
    // The lifter may want both.
    let ids: Vec<&str> = found.activities.iter().map(|card| card.record.id.as_str()).collect();
    assert_eq!(import(&mut core, &ids), 2);
    record(&mut core, Request::DeleteCardioRecord { id: "typed".into(), deleted: true });
    let other = GPX.replace("06:05:00", "06:05:01");
    assert_eq!(states(&look(&mut core, "x.gpx", &other))[0], ImportState::Similar);
}

#[test]
fn a_file_comes_in_parts() {
    let mut core = core();
    let (first, rest) = GPX.as_bytes().split_at(100);
    assert_eq!(part(&mut core, "a.gpx", (0, 3), first), Response::ImportPart { part: 0 });
    refused(core.answer(Request::ImportRecords { file: "file".into(), records: vec![] }));
    refused(part(&mut core, "a.gpx", (2, 3), rest));
    assert_eq!(part(&mut core, "a.gpx", (1, 3), &rest[..50]), Response::ImportPart { part: 1 });
    assert_eq!(view(part(&mut core, "a.gpx", (2, 3), &rest[50..])).activities.len(), 2);
    // It begins again with part 0.
    assert_eq!(look(&mut core, "a.gpx", GPX).activities.len(), 2);
    refused(core.answer(Request::ImportRecords { file: "other".into(), records: vec![] }));
    let bad = Request::ImportFile {
        id: "file".into(),
        name: "a.gpx".into(),
        part: 0,
        parts: 1,
        data: "?".into(),
        offset_minutes: 0,
    };
    refused(core.answer(bad));
}

#[test]
fn a_file_that_cannot_be_read_says_why() {
    let mut core = core();
    let mut problem = |name: &str, bytes: &[u8]| match part(&mut core, name, (0, 1), bytes) {
        Response::ImportProblem(problem) => problem,
        other => panic!("{other:?}"),
    };
    assert_eq!(problem("a.gpx", b""), ImportProblem::Empty);
    assert_eq!(problem("a.pdf", b"%PDF"), ImportProblem::Unknown);
    assert_eq!(problem("a.gpx", b"<gpx><trk>"), ImportProblem::Damaged);
    assert_eq!(problem("a.gpx", b"<gpx/>"), ImportProblem::Nothing);
    // Only the lines of a table are shown to be sorted out by hand.
    assert_eq!(problem("a.gpx", b"<gpx>\n<name>A</name>\n</gpx>"), ImportProblem::Nothing);
    assert_eq!(problem("a.csv", b"Date,Duration"), ImportProblem::Nothing);
    refused(core.answer(Request::ImportRecords { file: "file".into(), records: vec![] }));
    // Parts that add up to more than 20 MB.
    let four = vec![b' '; 4 * 1024 * 1024];
    for number in 0..5 {
        let answer = part(&mut core, "a.csv", (number, 6), &four);
        assert_eq!(answer, Response::ImportPart { part: number });
    }
    let answer = part(&mut core, "a.csv", (5, 6), b" ");
    assert_eq!(answer, Response::ImportProblem(ImportProblem::TooLarge));
}

#[test]
fn the_lifter_says_what_the_columns_are() {
    let mut core = core();
    let text =
        "When,How long,Km,Kind\n2025-12-01 07:00,1800,5.5,ride\nsoon,1,2,x\na,b,c,d\ne,f,g,h\n";
    let found = look(&mut core, "log.csv", text);
    assert_eq!((found.format, found.activities.len()), (ImportFormat::Csv, 0));
    let table = found.table.expect("the lifter can say more");
    assert_eq!(table.headings, ["When", "How long", "Km", "Kind"]);
    assert_eq!(table.lines.len(), 3);
    let distance = ImportColumn { field: ImportField::Distance, column: 2 };
    assert_eq!(table.columns, ImportColumns { columns: vec![distance], seconds: false });

    let column = |field, column| ImportColumn { field, column };
    let columns = ImportColumns {
        columns: vec![
            column(ImportField::Start, 0),
            column(ImportField::Duration, 1),
            distance,
            column(ImportField::Activity, 3),
        ],
        seconds: true,
    };
    let request =
        |file: &str| Request::ImportColumns { file: file.into(), columns: columns.clone() };
    refused(core.answer(request("other")));
    let found = view(core.answer(request("file")));
    assert_eq!(found.table.as_ref().unwrap().columns.columns.len(), 4);
    let ride = &found.activities[0].record;
    assert_eq!((ride.name.as_str(), ride.seconds, ride.km), ("Cycling", 1800.0, Some(5.5)));
    // 07:00 where the clocks are an hour ahead.
    assert_eq!(ride.at, 1_764_568_800_000.0);
    let lines = [3, 4, 5].map(|line| FileNote::Line { line });
    assert_eq!(found.notes, lines);
    let id = ride.id.clone();
    assert_eq!(import(&mut core, &[&id]), 1);
}
