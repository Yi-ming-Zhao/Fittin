//! Body and cardio: one value of every kind that crosses.

use fittin_api::wire::*;
use serde_reflection::Tracer;

/// Enums first: the tracer must see every variant before a type that contains them.
pub fn trace(tracer: &mut Tracer) {
    tracer.trace_simple_type::<LengthUnit>().unwrap();
    tracer.trace_simple_type::<ClipFound>().unwrap();
    tracer.trace_simple_type::<MeasurementProblem>().unwrap();
    tracer.trace_simple_type::<CardioIcon>().unwrap();
    tracer.trace_simple_type::<Tempo>().unwrap();
    tracer.trace_simple_type::<CardioMetric>().unwrap();
    tracer.trace_simple_type::<CardioActivityProblem>().unwrap();
    tracer.trace_simple_type::<CardioSource>().unwrap();
    tracer.trace_simple_type::<CardioProblem>().unwrap();
    tracer.trace_simple_type::<RecordingPhase>().unwrap();
    tracer.trace_simple_type::<RecordingEvent>().unwrap();
    tracer.trace_simple_type::<ImportFormat>().unwrap();
    tracer.trace_simple_type::<ImportField>().unwrap();
    tracer.trace_simple_type::<ImportState>().unwrap();
    tracer.trace_simple_type::<FileNote>().unwrap();
    tracer.trace_simple_type::<ImportProblem>().unwrap();
    tracer.trace_simple_type::<ReadingSource>().unwrap();
    tracer.trace_simple_type::<BodyPart>().unwrap();
    tracer.trace_simple_type::<PrivateKind>().unwrap();
    tracer.trace_simple_type::<CheckInProblem>().unwrap();
}

const AT: f64 = 1_766_000_000_000.0;

const ICONS: [CardioIcon; 8] = [
    CardioIcon::Run,
    CardioIcon::Incline,
    CardioIcon::Bike,
    CardioIcon::Row,
    CardioIcon::Stairs,
    CardioIcon::Swim,
    CardioIcon::Elliptical,
    CardioIcon::Generic,
];
const TEMPOS: [Tempo; 4] = [Tempo::KmPerHour, Tempo::PerKm, Tempo::Per500m, Tempo::Per100m];
const SOURCES: [CardioSource; 7] = [
    CardioSource::Manual,
    CardioSource::Device,
    CardioSource::Timer,
    CardioSource::Gpx,
    CardioSource::Tcx,
    CardioSource::Fit,
    CardioSource::Csv,
];
const METRICS: [CardioMetric; 15] = [
    CardioMetric::Duration,
    CardioMetric::Distance,
    CardioMetric::Speed,
    CardioMetric::Pace,
    CardioMetric::Incline,
    CardioMetric::HeartRate,
    CardioMetric::MaxHeartRate,
    CardioMetric::Cadence,
    CardioMetric::Ascent,
    CardioMetric::Calories,
    CardioMetric::Steps,
    CardioMetric::Strokes,
    CardioMetric::PoolLength,
    CardioMetric::Resistance,
    CardioMetric::Power,
];

const DAY: Date = Date { year: 2026, month: 12, day: 27 };

fn check_in(full: bool) -> CheckInForm {
    let reading = |value, source| full.then_some(Reading { value, source });
    CheckInForm {
        sleep_quality: full.then_some(4),
        energy: full.then_some(3),
        recovery: full.then_some(5),
        discomfort: full.then_some(2),
        part: full.then_some(BodyPart::Knee),
        trigger: if full { "深蹲".into() } else { String::new() },
        sleep_hours: reading(7.5, ReadingSource::Own),
        resting_heart_rate: reading(52.0, ReadingSource::Device),
        hrv: reading(64.0, ReadingSource::Device),
    }
}

fn hurts(part: BodyPart) -> Request {
    let form = CheckInForm { part: Some(part), ..check_in(true) };
    Request::SaveCheckIn { day: DAY, form, offset_minutes: 540 }
}

const PRIVATE: [PrivateKind; 4] = [
    PrivateKind::Cycle,
    PrivateKind::Postpartum,
    PrivateKind::Medication,
    PrivateKind::Supplements,
];

fn measurement_form(full: bool) -> MeasurementForm {
    MeasurementForm {
        at: AT,
        weight: Some(Weight { value: 81.4, unit: WeightUnit::Kg }),
        body_fat: full.then_some(17.2),
        waist: full.then_some(Length { value: 33.5, unit: LengthUnit::Inch }),
        note: if full { "晨起空腹".into() } else { String::new() },
    }
}

fn measurement(deleted: bool) -> MeasurementView {
    MeasurementView {
        id: "m1".into(),
        at: AT,
        weight: Some(81.4),
        weight_change: Some(-0.3),
        body_fat: Some(17.2),
        waist: None,
        note: "fasted".into(),
        form: measurement_form(true),
        deleted,
    }
}

fn body_value(some: bool) -> BodyValue {
    if !some {
        return BodyValue {
            latest: None,
            at: None,
            change: None,
            before_at: None,
            average: None,
            days: 0,
            week_change: None,
            points: vec![],
        };
    }
    BodyValue {
        latest: Some(81.4),
        at: Some(AT),
        change: Some(-0.3),
        before_at: Some(AT - 86_400_000.0),
        average: Some(81.6),
        days: 5,
        week_change: Some(-0.2),
        points: vec![BodyPoint { at: AT, value: 81.4, average: 81.6 }],
    }
}

fn clip() -> SetClip {
    SetClip {
        id: "c1".into(),
        workout: "w1".into(),
        set: "e1s4".into(),
        at: AT,
        file: "c1.mp4".into(),
        bytes: 4_210_000.0,
        seconds: 21.5,
        from: Some(2.0),
        to: Some(17.25),
        aspect: 0.5625,
        notes: vec![ClipNote {
            at: 3.034,
            text: "Knees in".into(),
            points: [(0.5, 0.75), (0.625, 0.5), (0.25, 0.5)]
                .map(|(x, y)| ClipPoint { x, y })
                .to_vec(),
            angle: Some(56.0),
        }],
    }
}

fn photo() -> PhotoCard {
    PhotoCard {
        id: "p1".into(),
        at: AT,
        bytes: 181_024.0,
        digest: "ab".repeat(32),
        width: 1200,
        height: 1600,
        weight: Some(81.4),
    }
}

fn card(at: usize) -> CardioCard {
    CardioCard {
        id: format!("cardio-record:{at}"),
        activity: "cardio:running".into(),
        name: "跑步".into(),
        icon: ICONS[at % ICONS.len()],
        tempo: TEMPOS[at % TEMPOS.len()],
        at: AT,
        seconds: 1665.0,
        km: Some(5.1),
        pace: Some(326.5),
        speed: None,
        source: SOURCES[at % SOURCES.len()],
    }
}

fn activity_form() -> CardioActivityForm {
    CardioActivityForm {
        name_en: "Rucking".into(),
        name_zh: String::new(),
        icon: CardioIcon::Incline,
        gps: true,
        required: vec![CardioMetric::Duration],
        optional: vec![CardioMetric::Distance],
    }
}

fn field(metric: CardioMetric) -> MetricField {
    MetricField { metric, required: metric == CardioMetric::Duration, least: 0.0, most: 40.5 }
}

fn activity() -> CardioActivityView {
    CardioActivityView {
        id: "user-cardio:1".into(),
        name: "Rucking".into(),
        icon: CardioIcon::Incline,
        gps: true,
        tempo: Tempo::PerKm,
        own: true,
        deleted: false,
        fields: METRICS.map(field).to_vec(),
        form: activity_form(),
        last_at: Some(AT),
    }
}

fn form() -> CardioForm {
    CardioForm {
        activity: "cardio:running".into(),
        at: AT,
        metrics: vec![MetricValue { metric: CardioMetric::Distance, value: 5.1 }],
        elapsed: Some(1800.0),
        note: "windy".into(),
    }
}

fn lap(number: u32) -> LapView {
    LapView {
        number,
        km: Some(1.0),
        seconds: 326.0,
        pace: Some(326.0),
        speed: Some(11.04),
        automatic: number == 1,
        share: 0.96,
    }
}

fn record() -> CardioRecordView {
    let value = |metric| MetricValue { metric, value: 12.5 };
    CardioRecordView {
        card: card(1),
        elapsed: Some(1800.0),
        metrics: METRICS.map(value).to_vec(),
        note: String::new(),
        laps: vec![lap(1), lap(2)],
        route: true,
        fields: vec![field(CardioMetric::Duration)],
        form: form(),
        deleted: false,
    }
}

fn recording(phase: RecordingPhase) -> RecordingCard {
    RecordingCard {
        id: "r1".into(),
        activity: "cardio:running".into(),
        name: "Running".into(),
        icon: CardioIcon::Run,
        phase,
        started_at: AT,
        seconds: 75.0,
        km: None,
    }
}

const PLACES: [RoutePlace; 2] = [RoutePlace { x: 0.0, y: 0.25 }, RoutePlace { x: 1.0, y: 0.0 }];

fn columns() -> ImportColumns {
    let fields = [
        ImportField::Start,
        ImportField::Duration,
        ImportField::Distance,
        ImportField::Activity,
        ImportField::Pace,
        ImportField::Speed,
        ImportField::HeartRate,
        ImportField::MaxHeartRate,
        ImportField::Cadence,
        ImportField::Ascent,
        ImportField::Calories,
        ImportField::Incline,
    ];
    let column = |(column, field)| ImportColumn { field, column: column as u32 };
    ImportColumns { columns: fields.into_iter().enumerate().map(column).collect(), seconds: true }
}

pub fn requests() -> Vec<(&'static str, Request)> {
    let id = || "r1".to_string();
    let fix = |altitude| RecordingEvent::Fix {
        lat: 35.681_236,
        lon: 139.767_125,
        at: AT,
        accuracy: 4.5,
        altitude,
    };
    let events = vec![
        fix(Some(3.5)),
        fix(None),
        RecordingEvent::Pause,
        RecordingEvent::Resume,
        RecordingEvent::Interrupt,
        RecordingEvent::Lap,
        RecordingEvent::AutoPause { on: true },
        RecordingEvent::Finish,
    ];
    vec![
        ("body", Request::Body { offset_minutes: 540, days: Some(90) }),
        ("body-all", Request::Body { offset_minutes: -300, days: None }),
        ("set-body-unit", Request::SetBodyUnit { unit: WeightUnit::Lbs }),
        (
            "save-measurement",
            Request::SaveMeasurement { id: "m1".into(), form: measurement_form(true) },
        ),
        ("weigh-in", Request::SaveMeasurement { id: "m2".into(), form: measurement_form(false) }),
        ("delete-measurement", Request::DeleteMeasurement { id: "m1".into(), deleted: true }),
        ("check-in-today", Request::CheckIn { day: None, offset_minutes: 540 }),
        ("check-in", Request::CheckIn { day: Some(DAY), offset_minutes: 0 }),
        (
            "save-check-in",
            Request::SaveCheckIn { day: DAY, form: check_in(true), offset_minutes: 540 },
        ),
        ("save-check-in-shoulder", hurts(BodyPart::Shoulder)),
        ("save-check-in-back", hurts(BodyPart::Back)),
        ("save-check-in-elbow", hurts(BodyPart::Elbow)),
        ("save-check-in-hip", hurts(BodyPart::Hip)),
        ("save-check-in-other", hurts(BodyPart::Other)),
        ("private-entry", Request::PrivateEntry { day: DAY, kind: PrivateKind::Cycle }),
        (
            "save-private-entry",
            Request::SavePrivateEntry {
                day: DAY,
                kind: PrivateKind::Medication,
                text: "None".into(),
                adult: true,
                offset_minutes: 540,
            },
        ),
        ("clear-check-in", Request::ClearCheckIn { day: DAY, offset_minutes: 540 }),
        ("photos", Request::Photos),
        ("set-clips", Request::SetClips { workout: "w1".into() }),
        ("save-set-clip", Request::SaveSetClip { clip: clip() }),
        ("delete-set-clip", Request::DeleteSetClip { id: "c1".into() }),
        ("loose-clips", Request::LooseClips),
        (
            "clip-angle",
            Request::ClipAngle { aspect: 0.5625, points: clip().notes.remove(0).points },
        ),
        ("clip-heads", Request::ClipHeads { id: None }),
        (
            "find-clips",
            Request::FindClips {
                heads: vec!["{}".into()],
                into: Some(ClipPlace { workout: "w1".into(), set: "e1s4".into() }),
                id: "c2".into(),
            },
        ),
        ("save-photo", Request::SavePhoto { photo: photo() }),
        ("delete-photo", Request::DeletePhoto { id: "p1".into() }),
        ("cardio", Request::Cardio { offset_minutes: 540 }),
        ("cardio-activities", Request::CardioActivities),
        (
            "save-cardio-activity",
            Request::SaveCardioActivity { id: "user-cardio:1".into(), form: activity_form() },
        ),
        (
            "delete-cardio-activity",
            Request::DeleteCardioActivity { id: "user-cardio:1".into(), deleted: false },
        ),
        ("cardio-records", Request::CardioRecords { before: Some(AT), limit: 30 }),
        ("cardio-weeks", Request::CardioWeeks { offset_minutes: 540 }),
        ("cardio-record", Request::CardioRecord { id: id() }),
        ("save-cardio-record", Request::SaveCardioRecord { id: id(), form: form() }),
        ("delete-cardio-record", Request::DeleteCardioRecord { id: id(), deleted: true }),
        (
            "start-recording",
            Request::StartRecording {
                id: id(),
                activity: "cardio:running".into(),
                at: AT,
                ticks: 12.5,
                auto_pause: true,
            },
        ),
        ("record", Request::Record { id: id(), at: AT, ticks: 99.0, events, save: false }),
        ("recording", Request::Recording { id: id() }),
        ("discard-recording", Request::DiscardRecording { id: id() }),
        ("save-recording", Request::SaveRecording { id: id(), form: None }),
        ("save-recording-with", Request::SaveRecording { id: id(), form: Some(form()) }),
        ("route", Request::Route { id: id() }),
        ("route-map", Request::RouteMap { id: id(), zoom: Some(14) }),
        ("export-route", Request::ExportRoute { id: id() }),
        ("delete-route", Request::DeleteRoute { id: id() }),
        ("routes", Request::Routes),
        (
            "import-file",
            Request::ImportFile {
                id: "f1".into(),
                name: "run.gpx".into(),
                part: 0,
                parts: 2,
                data: "PGdweC8+".into(),
                offset_minutes: 540,
            },
        ),
        ("import-columns", Request::ImportColumns { file: "f1".into(), columns: columns() }),
        ("import-records", Request::ImportRecords { file: "f1".into(), records: vec![id()] }),
    ]
}

pub fn responses() -> Vec<(&'static str, Response)> {
    let phases = [
        RecordingPhase::Recording,
        RecordingPhase::AutoPaused,
        RecordingPhase::Paused,
        RecordingPhase::Interrupted,
        RecordingPhase::Finished,
    ];
    let states =
        [ImportState::New, ImportState::Imported, ImportState::Deleted, ImportState::Similar];
    let formats = [ImportFormat::Gpx, ImportFormat::Tcx, ImportFormat::Fit, ImportFormat::Csv];
    let import = |format| ImportView {
        file: "f1".into(),
        name: "run.csv".into(),
        format,
        table: Some(ImportTable {
            headings: vec!["日期".into(), "Time".into()],
            lines: vec![vec!["2026-12-20".into(), "25:00".into()]],
            columns: columns(),
        }),
        activities: states
            .iter()
            .map(|state| ImportCard { record: card(0), route: true, laps: 5, state: *state })
            .collect(),
        notes: vec![
            FileNote::Incomplete,
            FileNote::Line { line: 3 },
            FileNote::SomeHeartRates,
            FileNote::SomeLaps { metric: CardioMetric::Cadence },
            FileNote::NoMovingTime,
        ],
    };
    let mut responses = vec![
        (
            "body",
            Response::Body(BodyView {
                unit: WeightUnit::Kg,
                waist_unit: LengthUnit::Cm,
                weight: body_value(true),
                body_fat: body_value(false),
                waist: body_value(false),
                log: vec![measurement(false)],
                near: vec![81.2, 81.4, 81.6],
            }),
        ),
        ("measurement", Response::Measurement(measurement(true))),
        (
            "measurement-problems",
            Response::MeasurementProblems(vec![
                MeasurementProblem::Empty,
                MeasurementProblem::Weight,
                MeasurementProblem::BodyFat,
                MeasurementProblem::Waist,
                MeasurementProblem::Note,
                MeasurementProblem::Future,
            ]),
        ),
        (
            "check-in",
            Response::CheckIn(CheckInView {
                day: DAY,
                form: check_in(true),
                private: PRIVATE.to_vec(),
                before: Date { day: 26, ..DAY },
                after: Some(Date { day: 28, ..DAY }),
            }),
        ),
        (
            "check-in-empty",
            Response::CheckIn(CheckInView {
                day: DAY,
                form: check_in(false),
                private: vec![],
                before: Date { day: 26, ..DAY },
                after: None,
            }),
        ),
        (
            "check-in-problems",
            Response::CheckInProblems(vec![
                CheckInProblem::Scale,
                CheckInProblem::Discomfort,
                CheckInProblem::Words,
                CheckInProblem::SleepHours,
                CheckInProblem::HeartRate,
                CheckInProblem::Hrv,
            ]),
        ),
        ("photos", Response::Photos(vec![photo()])),
        ("set-clips", Response::SetClips(vec![clip()])),
        ("loose-clips", Response::LooseClips(vec!["c1.mp4".into()])),
        ("clip-angle", Response::ClipAngle(Some(56.0))),
        (
            "clip-heads",
            Response::ClipHeads(vec![ClipHead {
                file: "c1.mp4".into(),
                bytes: 4_210_000.0,
                text: "{}".into(),
            }]),
        ),
        (
            "found-clips",
            Response::FoundClips(vec![
                FoundClip { found: ClipFound::Fresh, clip: Some(clip()) },
                FoundClip { found: ClipFound::There, clip: None },
                FoundClip { found: ClipFound::NoSet, clip: None },
                FoundClip { found: ClipFound::Unreadable, clip: None },
            ]),
        ),
        (
            "cardio",
            Response::Cardio(CardioHub {
                open: phases.map(recording).to_vec(),
                quick: vec![activity()],
                week: CardioWeek { activities: 2, seconds: 3600.0, km: Some(8.4) },
                recent: (0..8).map(card).collect(),
                records: 12,
            }),
        ),
        ("cardio-activities", Response::CardioActivities(vec![activity()])),
        ("cardio-activity", Response::CardioActivity(activity())),
        (
            "cardio-activity-problems",
            Response::CardioActivityProblems(vec![
                CardioActivityProblem::NoName,
                CardioActivityProblem::Name,
            ]),
        ),
        ("cardio-records", Response::CardioRecords(vec![card(3)])),
        (
            "cardio-weeks",
            Response::CardioWeeks(vec![CardioWeekView {
                first: Date { year: 2026, month: 12, day: 21 },
                last: Date { year: 2026, month: 12, day: 27 },
                current: true,
                total: CardioWeek { activities: 1, seconds: 1665.0, km: Some(5.1) },
                cards: vec![card(3)],
            }]),
        ),
        ("cardio-record", Response::CardioRecord(record())),
        (
            "cardio-problems",
            Response::CardioProblems(vec![
                CardioProblem::Missing { metric: CardioMetric::Duration },
                CardioProblem::Range { metric: CardioMetric::Power },
                CardioProblem::HeartRates,
                CardioProblem::Elapsed,
                CardioProblem::Note,
                CardioProblem::Future,
            ]),
        ),
        (
            "recording",
            Response::Recording(RecordingView {
                card: recording(RecordingPhase::Finished),
                gps: true,
                tempo: Tempo::PerKm,
                auto_pause: false,
                elapsed: 80.0,
                pace: Some(301.0),
                speed: Some(11.9),
                pace_now: None,
                speed_now: None,
                accuracy: Some(4.5),
                laps: vec![lap(1)],
                lap: lap(2),
                record: Some(Box::new(record())),
            }),
        ),
        (
            "route",
            Response::Route(RouteView {
                width: 1.0,
                height: 0.25,
                lines: vec![PLACES.to_vec(), vec![]],
                start: PLACES[0],
                finish: PLACES[1],
                kilometres: vec![RouteMark { km: 1, place: PLACES[1] }],
            }),
        ),
        (
            "route-map",
            Response::RouteMap(RouteMapView {
                lat: 35.68,
                lon: 139.76,
                zoom: 15,
                least_zoom: 3,
                most_zoom: 17,
                width: 600.0,
                height: 360.0,
                lines: vec![PLACES.to_vec()],
                start: PLACES[0],
                finish: PLACES[1],
            }),
        ),
        (
            "route-file",
            Response::RouteFile(RouteFile { name: "run.gpx".into(), text: "<gpx/>".into() }),
        ),
        ("routes", Response::Routes(vec![RouteCard { record: card(0), bytes: 65_000.0 }])),
        ("import-part", Response::ImportPart { part: 1 }),
        ("imported", Response::Imported { records: 2 }),
    ];
    for (name, problem) in [
        ("import-empty", ImportProblem::Empty),
        ("import-too-large", ImportProblem::TooLarge),
        ("import-unknown", ImportProblem::Unknown),
        ("import-damaged", ImportProblem::Damaged),
        ("import-nothing", ImportProblem::Nothing),
    ] {
        responses.push((name, Response::ImportProblem(problem)));
    }
    for (name, format) in
        ["import-gpx", "import-tcx", "import-fit", "import-csv"].into_iter().zip(formats)
    {
        responses.push((name, Response::Import(import(format))));
    }
    responses
}
