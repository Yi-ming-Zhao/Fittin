//! The file with everything, read back in: into a new app, into one that has something
//! already, and not at all when it is not whole.

mod common;

use common::*;
use fittin_api::Core;
use fittin_api::wire::{
    BackupCard, BackupWhy, CardioForm, CardioMetric, Change, ExerciseForm, ExportFormat,
    FileContents, FileCount, FileProblem, GymForm, GymView, Home, MeasurementForm, MetricValue,
    Palette, PaletteColor, PalettePart, Request, Response, TakeHow, WeightUnit,
};
use serde_json::Value;

fn file_of(core: &mut Core) -> String {
    match core.answer(Request::Export { format: ExportFormat::Json, offset_minutes: 0 }) {
        Response::Export(file) => file.text,
        other => panic!("{other:?}"),
    }
}

fn look(core: &mut Core, file: &str) -> FileContents {
    match core.answer(Request::FileContents { text: file.into() }) {
        Response::FileContents(contents) => contents,
        other => panic!("{other:?}"),
    }
}

fn problem(core: &mut Core, file: &str) -> FileProblem {
    let looked = core.answer(Request::FileContents { text: file.into() });
    for how in [TakeHow::Add, TakeHow::Replace] {
        let taken = core.answer(Request::TakeFile { text: file.into(), how });
        assert_eq!(taken, looked);
    }
    match looked {
        Response::FileProblem(problem) => problem,
        other => panic!("{other:?}"),
    }
}

fn take(core: &mut Core, file: &str, how: TakeHow) -> Home {
    match core.answer(Request::TakeFile { text: file.into(), how }) {
        Response::Home(home) => home,
        other => panic!("{other:?}"),
    }
}

fn gyms(core: &mut Core) -> Vec<GymView> {
    match core.answer(Request::Gyms) {
        Response::Gyms(gyms) => gyms,
        other => panic!("{other:?}"),
    }
}

fn save_gym(core: &mut Core, id: &str, name: &str) {
    let form = GymForm { name: name.into(), ..gyms(core)[0].form.clone() };
    let saved = core.answer(Request::SaveGym { id: id.into(), form });
    assert!(matches!(saved, Response::Gyms(_)), "{saved:?}");
}

fn whys(core: &mut Core) -> Vec<BackupWhy> {
    match core.answer(Request::Backups) {
        Response::Backups(cards) => cards.iter().map(|card: &BackupCard| card.why).collect(),
        other => panic!("{other:?}"),
    }
}

fn palette() -> Palette {
    use PalettePart::*;
    let colors = [
        (Background, "#10130F"),
        (Surface, "#191E18"),
        (Foreground, "#EEF1EA"),
        (MutedForeground, "#9DA597"),
        (Accent, "#C9A85C"),
        (AccentInk, "#16120A"),
        (Strength, "#E0915F"),
        (Cardio, "#93A6E8"),
        (Success, "#8CC37A"),
        (Warning, "#E2B64E"),
        (Danger, "#E57373"),
    ];
    Palette {
        id: "user-palette:forest".into(),
        name: "Forest Chalk".into(),
        base: "oliveManuscript".into(),
        dark: true,
        colors: colors.map(|(part, color)| PaletteColor { part, color: color.into() }).to_vec(),
    }
}

/// A core with something of every kind: two finished workouts, one put away and one open.
fn filled() -> Core {
    let mut core = core();
    let form = match core.answer(Request::Exercise { id: "squat".into() }) {
        Response::Exercise(view) => view.form,
        other => panic!("{other:?}"),
    };
    let form = ExerciseForm { name_zh: "腰带深蹲".into(), ..form };
    let requests = [
        Request::SetUnit { unit: WeightUnit::Lbs },
        Request::SetLanguage { language: "zh".into() },
        Request::SetDisplayName { name: "{小明".into() },
        Request::SavePalette { palette: palette() },
        Request::SetPalette { id: palette().id },
        Request::SaveExercise { id: "user-exercise:1".into(), form, copied_from: None },
        Request::SetRest { exercise: "squat".into(), seconds: Some(200) },
        Request::CopyProgram { id: GZCLP.into(), new_id: "user-program:1".into() },
        Request::SaveMeasurement {
            id: "m1".into(),
            form: MeasurementForm {
                at: clock(),
                weight: Some(kg(82.5)),
                body_fat: None,
                waist: None,
                note: String::new(),
            },
        },
        Request::SaveCardioRecord {
            id: "c1".into(),
            form: CardioForm {
                activity: "cardio:running".into(),
                at: clock(),
                metrics: vec![MetricValue { metric: CardioMetric::Duration, value: 1800.0 }],
                elapsed: None,
                note: "easy".into(),
            },
        },
    ];
    for request in requests {
        let answer = core.answer(request);
        assert!(!matches!(answer, Response::Failed(_)), "{answer:?}");
    }
    save_gym(&mut core, "gym:1", "Garage");
    core.answer(Request::UseGym { id: "gym:1".into() });
    start_run(&mut core, "r", GZCLP, Some(100.0));
    train(&mut core, "w1", 0);
    train(&mut core, "w2", 1);
    wait(DAY);
    start_workout(&mut core, "w3", Some(2));
    send(&mut core, "w3", "c1", vec![Change::Discard]);
    let open = start_workout(&mut core, "w4", Some(2));
    send(&mut core, "w4", "c1", as_planned(&open)[..2].to_vec());
    core
}

/// Everything a screen could show.
fn all_of(core: &mut Core) -> Vec<Response> {
    let mut requests = vec![
        Request::Home,
        Request::Programs,
        Request::Program { id: "user-program:1".into() },
        Request::History { before: None, limit: 100 },
        Request::Discarded,
        Request::Months { offset_minutes: 0 },
        Request::Gyms,
        Request::Data,
        Request::Exercises { query: String::new(), equipment: None, muscle: None },
        Request::Exercise { id: "user-exercise:1".into() },
        Request::Exercise { id: "squat".into() },
        Request::ExerciseUse { id: "squat".into() },
        Request::Body { offset_minutes: 0, days: None },
        Request::Cardio { offset_minutes: 0 },
        Request::CardioRecord { id: "c1".into() },
    ];
    requests.extend((0..4).map(|day| Request::Day { day }));
    requests.extend(["w1", "w2", "w3", "w4"].map(|id| Request::Workout { id: id.into() }));
    requests.into_iter().map(|request| core.answer(request)).collect()
}

/// The rows of a file, without the note of when the plans of the app were written.
fn rows(file: &str) -> Value {
    let mut file: Value = serde_json::from_str(file).unwrap();
    let settings = file["data"]["settings"].as_array_mut().unwrap();
    settings.retain(|row| row["key"] != "built_in_plans");
    file["data"].take()
}

#[test]
fn a_new_app_shows_the_same_as_the_old_one() {
    let mut old = filled();
    let file = file_of(&mut old);
    let shown = all_of(&mut old);
    assert!(shown.iter().all(|answer| !matches!(answer, Response::Failed(_))), "{shown:?}");

    let mut new = Core::in_memory(clock).unwrap();
    let new_one = |all| FileCount { all, added: all };
    let contents = look(&mut new, &file);
    let sets = contents.sets;
    let expected = FileContents {
        exported_at: clock(),
        workouts: new_one(2),
        sets,
        first_at: Some(START + DAY),
        last_at: Some(START + 2.0 * DAY),
        programs: new_one(1),
        exercises: new_one(1),
        gyms: new_one(1),
        palettes: new_one(1),
        measurements: new_one(1),
        cardio: new_one(1),
        missing: 0,
        nothing_here: true,
    };
    assert_eq!(contents, expected);
    assert!(sets > 10);
    // Looking changes nothing.
    assert!(home(&mut new).recent.is_empty());

    take(&mut new, &file, TakeHow::Replace);
    assert_eq!(all_of(&mut new), shown);
    assert_eq!(rows(&file_of(&mut new)), rows(&file));
    // It goes on where the old one was.
    let changes = vec![Change::Finish];
    assert_eq!(send(&mut new, "w4", "c9", changes.clone()), send(&mut old, "w4", "c9", changes));
    assert_eq!(home(&mut new), home(&mut old));
}

#[test]
fn a_file_may_have_been_saved_by_another_program() {
    let mut old = filled();
    let file = file_of(&mut old);
    let pretty: Value = serde_json::from_str(&file).unwrap();
    let pretty = format!("\u{feff}{}\r\n", serde_json::to_string_pretty(&pretty).unwrap());
    let mut new = core();
    take(&mut new, &pretty, TakeHow::Replace);
    assert_eq!(rows(&file_of(&mut new)), rows(&file));
}

#[test]
fn adding_keeps_what_is_here_and_counts_what_is_new() {
    let file = file_of(&mut filled());
    let mut here = core();
    save_gym(&mut here, "gym:1", "My garage");
    save_gym(&mut here, "gym:2", "Iron House");
    start_run(&mut here, "mine", JACKED, Some(100.0));
    let mine = train(&mut here, "w1", 0);
    train(&mut here, "w9", 1);

    let contents = look(&mut here, &file);
    assert_eq!(contents.workouts, FileCount { all: 2, added: 1 });
    assert_eq!(contents.gyms, FileCount { all: 1, added: 0 });
    assert_eq!(contents.programs, FileCount { all: 1, added: 1 });
    assert_eq!((contents.missing, contents.nothing_here), (1, false));

    let before = home(&mut here);
    let gyms_before = gyms(&mut here);
    let after = take(&mut here, &file, TakeHow::Add);
    assert_eq!(after.settings.unit, WeightUnit::Kg);
    assert_eq!(after.settings.palette, None);
    assert_eq!(after.settings.palettes, [palette()]);
    assert_eq!(after.run, before.run);
    assert_eq!(workout(&mut here, "w1"), mine);
    assert_eq!(gyms(&mut here), gyms_before);
    let ids: Vec<String> = history(&mut here, None, 100).into_iter().map(|card| card.id).collect();
    assert_eq!(ids.len(), 3, "{ids:?}");
    assert!(ids.contains(&"w2".to_string()));

    // Now all of it is here.
    let again = look(&mut here, &file);
    let counts = [again.workouts, again.programs, again.exercises, again.gyms, again.palettes];
    assert!(counts.iter().all(|count| count.added == 0), "{again:?}");
    let all = all_of(&mut here);
    take(&mut here, &file, TakeHow::Add);
    assert_eq!(all_of(&mut here), all);
}

#[test]
fn what_was_here_is_a_backup_before_a_file_comes_in() {
    let file = file_of(&mut filled());
    let dir = TempDir::new("taken");
    set_clock(START);
    let mut core = Core::open(dir.file("fittin.db"), clock).unwrap();
    start_run(&mut core, "r2", GZCLP, Some(100.0));
    train(&mut core, "w9", 0);
    look(&mut core, &file);
    assert_eq!(whys(&mut core), [BackupWhy::Daily]);
    assert_eq!(look(&mut core, &file).missing, 1);
    wait(HOUR);
    take(&mut core, &file, TakeHow::Replace);
    assert_eq!(history(&mut core, None, 100).len(), 2);
    let Response::Backups(cards) = core.answer(Request::Backups) else { panic!() };
    assert_eq!(cards[0].why, BackupWhy::BeforeRestore);
    // The data outlives the core, and the backup brings back what was here.
    drop(core);
    let mut core = Core::open(dir.file("fittin.db"), clock).unwrap();
    assert_eq!(history(&mut core, None, 100).len(), 2);
    // Two backups of the same moment and reason would have the same name.
    wait(HOUR);
    let restored = core.answer(Request::RestoreBackup { name: cards[0].name.clone() });
    assert!(matches!(restored, Response::Home(_)), "{restored:?}");
    let ids: Vec<String> = history(&mut core, None, 100).into_iter().map(|card| card.id).collect();
    assert_eq!(ids, ["w9"]);
}

#[test]
fn what_is_not_a_whole_file_of_the_app_changes_nothing() {
    let file = file_of(&mut filled());
    let mut core = core();
    save_gym(&mut core, "gym:2", "Iron House");
    let before = all_of(&mut core);
    let mut table = String::new();
    if let Response::Export(csv) =
        core.answer(Request::Export { format: ExportFormat::Csv, offset_minutes: 0 })
    {
        table = csv.text;
    }
    for other in ["", "hello", "[]", "{}", "{\"fittin\":\"x\"}", "{\"app\":1}", &table] {
        assert_eq!(problem(&mut core, other), FileProblem::NotOurs, "{other}");
    }
    let changed = |change: &dyn Fn(&mut Value)| {
        let mut file: Value = serde_json::from_str(&file).unwrap();
        change(&mut file);
        file.to_string()
    };
    let newer = [
        changed(&|file| file["fittin"] = 2.into()),
        changed(&|file| file["schema"] = 1_000.into()),
    ];
    for newer in &newer {
        assert_eq!(problem(&mut core, newer), FileProblem::Newer);
    }
    let half: String = file.chars().take(file.chars().count() / 2).collect();
    let broken = [
        half,
        changed(&|file| file["schema"] = "five".into()),
        changed(&|file| file["exported_at_ms"] = Value::Null),
        changed(&|file| file["data"] = Value::Null),
        // Rows of the right form with something in them that no screen could show.
        changed(&|file| file["data"]["workouts"][0]["start"] = "?".into()),
        changed(&|file| file["data"]["workout_commands"][0]["changes"] = "?".into()),
        changed(&|file| file["data"]["programs"][0]["doc"] = "?".into()),
        changed(&|file| file["data"]["runs"][0]["checkpoint"] = "?".into()),
        changed(&|file| file["data"]["gyms"][0]["doc"] = "?".into()),
        changed(&|file| file["data"]["palettes"][0]["doc"] = "?".into()),
        changed(&|file| file["data"]["exercises"][0]["doc"] = "?".into()),
        changed(&|file| {
            let settings = file["data"]["settings"].as_array_mut().unwrap();
            settings.iter_mut().find(|row| row["key"] == "unit").unwrap()["value"] = "st".into();
        }),
    ];
    for (at, broken) in broken.iter().enumerate() {
        let found = problem(&mut core, broken);
        assert!(matches!(found, FileProblem::Damaged { .. }), "{at}: {found:?}");
    }
    assert_eq!(all_of(&mut core), before);
}
