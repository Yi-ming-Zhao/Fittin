//! Values of the requests and answers of the tab "Me": settings, palettes, gyms and all data.

use fittin_api::wire::{
    BackupContents, BarForm, Converted, DataView, DoneSet, ExerciseUse, ExportFile, ExportFormat,
    FileContents, FileCount, FileProblem, GymForm, GymProblem, GymSample, GymView, LastUse,
    LoggingMode, Palette, PaletteCheck, PaletteColor, PalettePart, PaletteRule, Pick, PlatePairs,
    ProgramUse, Request, Response, Settings, TakeHow, WeightRow, WeightUnit,
};
use serde_reflection::Tracer;

use super::{kg, lbs, name, plates};

const PARTS: [PalettePart; 11] = [
    PalettePart::Background,
    PalettePart::Surface,
    PalettePart::Foreground,
    PalettePart::MutedForeground,
    PalettePart::Accent,
    PalettePart::AccentInk,
    PalettePart::Strength,
    PalettePart::Cardio,
    PalettePart::Success,
    PalettePart::Warning,
    PalettePart::Danger,
];

/// Enums first, as in `registry`.
pub fn trace(tracer: &mut Tracer) {
    tracer.trace_simple_type::<LoggingMode>().unwrap();
    tracer.trace_simple_type::<PalettePart>().unwrap();
    tracer.trace_simple_type::<PaletteRule>().unwrap();
    tracer.trace_simple_type::<FileProblem>().unwrap();
    tracer.trace_simple_type::<TakeHow>().unwrap();
    tracer.trace_simple_type::<GymProblem>().unwrap();
    tracer.trace_simple_type::<ExportFormat>().unwrap();
}

fn color(part: PalettePart) -> PaletteColor {
    PaletteColor { part, color: "#C9A85C".into() }
}

fn palette() -> Palette {
    Palette {
        id: "user-palette:1".into(),
        name: "墨绿 Forest".into(),
        base: "oliveManuscript".into(),
        dark: true,
        colors: PARTS.map(color).to_vec(),
    }
}

/// The settings of a lifter who changed everything.
pub fn settings(settings: Settings) -> Settings {
    Settings {
        logging: Some(LoggingMode::List),
        rest_sound: false,
        rest_vibration: true,
        palette: Some("user-palette:1".into()),
        glass: Some(0.5),
        palettes: vec![palette()],
        ..settings
    }
}

fn gym() -> GymForm {
    let row = |first, last, step| WeightRow { first: kg(first), last: kg(last), step: kg(step) };
    GymForm {
        name: "Iron House".into(),
        collar_each: kg(2.5),
        bars: vec![
            BarForm {
                id: "bar".into(),
                name: "Power bar".into(),
                weight: kg(20.0),
                collar_each: None,
                exercises: vec![],
            },
            BarForm {
                id: "bar:2".into(),
                name: "Deadlift bar".into(),
                weight: lbs(45.0),
                collar_each: Some(kg(0.0)),
                exercises: vec![name("deadlift", "Deadlift")],
            },
        ],
        main_bar: Some("bar".into()),
        plates: vec![
            PlatePairs { plate: kg(25.0), pairs: 6 },
            PlatePairs { plate: lbs(2.5), pairs: 0 },
        ],
        dumbbells: vec![row(1.0, 10.0, 1.0), row(12.5, 50.0, 2.5)],
        kettlebells: vec![],
    }
}

pub fn requests() -> Vec<(&'static str, Request)> {
    vec![
        ("set-logging", Request::SetLogging { mode: LoggingMode::Cards }),
        ("set-logging-list", Request::SetLogging { mode: LoggingMode::List }),
        ("set-rest-signal", Request::SetRestSignal { sound: true, vibration: false }),
        ("set-palette", Request::SetPalette { id: "inkSaffron".into() }),
        ("set-glass", Request::SetGlass { opacity: 0.72 }),
        ("check-palette", Request::CheckPalette { palette: palette() }),
        ("save-palette", Request::SavePalette { palette: palette() }),
        ("delete-palette", Request::DeletePalette { id: "user-palette:1".into() }),
        ("gyms", Request::Gyms),
        ("save-gym", Request::SaveGym { id: "gym:1".into(), form: gym() }),
        ("use-gym", Request::UseGym { id: "gym:1".into() }),
        ("delete-gym", Request::DeleteGym { id: "gym:1".into() }),
        (
            "gym-sample",
            Request::GymSample {
                form: gym(),
                bar: Some("bar:2".into()),
                wanted: kg(142.5),
                pick: Pick::Heavier,
            },
        ),
        ("convert", Request::Convert { weight: kg(100.0), to: WeightUnit::Lbs }),
        ("exercise-use", Request::ExerciseUse { id: "squat".into() }),
        ("data", Request::Data),
        ("backup-contents", Request::BackupContents { name: "fittin-1-v5-daily.db".into() }),
        ("export-json", Request::Export { format: ExportFormat::Json, offset_minutes: 540 }),
        ("export-csv", Request::Export { format: ExportFormat::Csv, offset_minutes: -300 }),
        ("delete-everything", Request::DeleteEverything),
        ("file-contents", Request::FileContents { text: r#"{"fittin":1}"#.into() }),
        ("take-file-add", Request::TakeFile { text: "{}".into(), how: TakeHow::Add }),
        ("take-file-replace", Request::TakeFile { text: "深蹲".into(), how: TakeHow::Replace }),
    ]
}

pub fn responses() -> Vec<(&'static str, Response)> {
    let check = |rule, passes, fix| PaletteCheck { rule, found: 7.25, needed: 4.5, passes, fix };
    let (text, on) = (PalettePart::Foreground, PalettePart::Surface);
    vec![
        (
            "palette-checks",
            Response::PaletteChecks(vec![
                check(PaletteRule::Name, true, None),
                check(PaletteRule::Readable { text, on }, false, Some(color(text))),
                check(PaletteRule::Apart, true, None),
                check(PaletteRule::Hue { part: PalettePart::Success }, false, None),
            ]),
        ),
        (
            "gyms",
            Response::Gyms(vec![
                GymView { id: "gym:1".into(), active: true, saved: true, form: gym() },
                GymView { id: "gym:lb".into(), active: false, saved: false, form: gym() },
            ]),
        ),
        (
            "gym-problems",
            Response::GymProblems(vec![
                GymProblem::Name,
                GymProblem::BarName,
                GymProblem::Plates,
                GymProblem::Dumbbells,
                GymProblem::Kettlebells,
                GymProblem::TooMany,
            ]),
        ),
        (
            "gym-sample",
            Response::GymSample(GymSample {
                weight: kg(142.5),
                plates: Some(plates()),
                step: Some(kg(2.5)),
                heaviest: kg(627.5),
            }),
        ),
        (
            "gym-sample-without-a-bar",
            Response::GymSample(GymSample {
                weight: kg(142.5),
                plates: None,
                step: None,
                heaviest: kg(142.5),
            }),
        ),
        (
            "converted",
            Response::Converted(Converted {
                weight: lbs(220.5),
                loaded: lbs(220.0),
                plates: plates(),
                back: kg(99.8),
            }),
        ),
        (
            "exercise-use",
            Response::ExerciseUse(ExerciseUse {
                workouts: 12,
                last: Some(LastUse {
                    workout: "w1".into(),
                    title: "Squat Focus".into(),
                    at: 1_766_000_000_000.0,
                    sets: vec![DoneSet { weight: Some(kg(120.0)), reps: 5, rpe: Some(8.0) }],
                }),
                programs: vec![ProgramUse {
                    id: "gzclp".into(),
                    name: "GZCLP".into(),
                    active: true,
                    days: vec!["深蹲日".into()],
                }],
            }),
        ),
        (
            "exercise-use-none",
            Response::ExerciseUse(ExerciseUse { workouts: 0, last: None, programs: vec![] }),
        ),
        (
            "data",
            Response::Data(DataView {
                workouts: 37,
                sets: 512,
                first_at: Some(1_766_000_000_000.0),
                exercises: 2,
            }),
        ),
        (
            "backup-contents",
            Response::BackupContents(BackupContents { workouts: 35, newest_at: None, missing: 2 }),
        ),
        (
            "export",
            Response::Export(ExportFile {
                name: "fittin-sets-2026-12-27.csv".into(),
                text: "date\r\n".into(),
            }),
        ),
        (
            "file-contents",
            Response::FileContents(FileContents {
                exported_at: 1_766_000_000_000.0,
                workouts: FileCount { all: 37, added: 12 },
                sets: 512,
                first_at: Some(1_700_000_000_000.0),
                last_at: None,
                programs: FileCount { all: 3, added: 0 },
                exercises: FileCount { all: 2, added: 1 },
                gyms: FileCount { all: 1, added: 1 },
                palettes: FileCount { all: 0, added: 0 },
                measurements: FileCount { all: 90, added: 2 },
                cardio: FileCount { all: 8, added: 0 },
                missing: 4,
                nothing_here: false,
            }),
        ),
        ("file-not-ours", Response::FileProblem(FileProblem::NotOurs)),
        ("file-newer", Response::FileProblem(FileProblem::Newer)),
        (
            "file-damaged",
            Response::FileProblem(FileProblem::Damaged { detail: "gyms is no list".into() }),
        ),
    ]
}
