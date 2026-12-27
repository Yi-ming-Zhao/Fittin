//! The tab "Me": what the lifter sets, the palettes they make, the use of an exercise, and
//! all data at once.

mod common;

use common::forms::save_sled;
use common::*;
use fittin_api::Core;
use fittin_api::wire::{
    BackupCard, BackupContents, BackupWhy, Change, DataView, DoneSet, ExerciseUse, ExportFile,
    ExportFormat, LoggingMode, Palette, PaletteCheck, PaletteColor, PalettePart, PaletteRule,
    Request, Response, Settings, WeightUnit,
};

fn set(core: &mut Core, request: Request) -> Settings {
    match core.answer(request) {
        Response::Settings(settings) => settings,
        other => panic!("{other:?}"),
    }
}

fn now(core: &mut Core) -> Settings {
    set(core, Request::Settings)
}

// ---- Settings ----

#[test]
fn a_new_lifter_has_chosen_nothing_and_hears_and_feels_the_end_of_a_rest() {
    assert_eq!(now(&mut core()), settings(WeightUnit::Kg));
}

#[test]
fn every_choice_is_kept_after_reopening_and_comes_back_with_a_backup() {
    let dir = TempDir::new("choices");
    set_clock(START);
    let path = dir.file("fittin.db");
    let mut core = Core::open(&path, clock).unwrap();
    set(&mut core, Request::SetLogging { mode: LoggingMode::List });
    set(&mut core, Request::SetRestSignal { sound: false, vibration: true });
    set(&mut core, Request::SetGlass { opacity: 0.5 });
    set(&mut core, Request::SavePalette { palette: forest() });
    let chosen = set(&mut core, Request::SetPalette { id: forest().id });
    let wanted = Settings {
        logging: Some(LoggingMode::List),
        rest_sound: false,
        rest_vibration: true,
        palette: Some(forest().id),
        glass: Some(0.5),
        palettes: vec![forest()],
        ..settings(WeightUnit::Kg)
    };
    assert_eq!(chosen, wanted);
    drop(core);
    let mut core = Core::open(&path, clock).unwrap();
    assert_eq!(now(&mut core), wanted);
    // The first screen has them too.
    assert_eq!(home(&mut core).settings, wanted);

    wait(HOUR);
    let Response::Backups(backups) = core.answer(Request::MakeBackup) else { panic!() };
    set(&mut core, Request::SetLogging { mode: LoggingMode::Cards });
    set(&mut core, Request::SetRestSignal { sound: true, vibration: false });
    let changed = set(&mut core, Request::DeletePalette { id: forest().id });
    assert_eq!(changed.logging, Some(LoggingMode::Cards));
    assert_eq!((changed.rest_sound, changed.rest_vibration), (true, false));
    core.answer(Request::RestoreBackup { name: backups[0].name.clone() });
    assert_eq!(now(&mut core), wanted);
}

#[test]
fn glass_covers_from_35_percent_to_everything() {
    let mut core = core();
    for fine in [0.35, 0.72, 1.0] {
        assert_eq!(set(&mut core, Request::SetGlass { opacity: fine }).glass, Some(fine));
    }
    for wrong in [0.34, 1.01, f64::NAN, -1.0] {
        refused(core.answer(Request::SetGlass { opacity: wrong }));
    }
    assert_eq!(now(&mut core).glass, Some(1.0));
}

// ---- Palettes ----

/// "Forest Chalk" of the 1.6 pictures.
fn forest() -> Palette {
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

fn with(part: PalettePart, color: &str) -> Palette {
    let mut palette = forest();
    for one in &mut palette.colors {
        if one.part == part {
            one.color = color.into();
        }
    }
    palette
}

fn checks(response: Response) -> Vec<PaletteCheck> {
    match response {
        Response::PaletteChecks(checks) => checks,
        other => panic!("{other:?}"),
    }
}

#[test]
fn a_palette_is_looked_at_while_it_is_edited_and_nothing_is_saved() {
    let mut core = core();
    let found = checks(core.answer(Request::CheckPalette { palette: forest() }));
    assert_eq!(found.len(), 11);
    assert!(found.iter().all(|check| check.passes && check.fix.is_none()));
    let (text, on) = (PalettePart::MutedForeground, PalettePart::Background);
    let palette = with(text, "#3A403A");
    let found = checks(core.answer(Request::CheckPalette { palette }));
    let wrong: Vec<&PaletteCheck> = found.iter().filter(|check| !check.passes).collect();
    assert_eq!(wrong.len(), 1);
    assert_eq!((wrong[0].rule, wrong[0].needed), (PaletteRule::Readable { text, on }, 3.0));
    assert!(wrong[0].found < 3.0);
    let fix = wrong[0].fix.clone().unwrap();
    assert_eq!(fix.part, text);
    // What the fix says is what helps.
    let fixed = checks(core.answer(Request::CheckPalette { palette: with(text, &fix.color) }));
    assert!(fixed.iter().all(|check| check.passes));
    assert_eq!(now(&mut core).palettes, []);
}

#[test]
fn a_palette_that_cannot_be_read_is_not_saved() {
    let mut core = core();
    let teal = with(PalettePart::Success, "#3FBFBF");
    let found = checks(core.answer(Request::SavePalette { palette: teal }));
    let part = PalettePart::Success;
    assert!(found.iter().any(|check| check.rule == PaletteRule::Hue { part } && !check.passes));
    let alike = with(PalettePart::Cardio, "#E0915F");
    let found = checks(core.answer(Request::SavePalette { palette: alike }));
    assert!(found.iter().any(|check| check.rule == PaletteRule::Apart && !check.passes));
    let nameless = Palette { name: "  ".into(), ..forest() };
    let found = checks(core.answer(Request::SavePalette { palette: nameless }));
    assert!(found.iter().any(|check| check.rule == PaletteRule::Name && !check.passes));
    // These are mistakes of the app, not of the lifter.
    let mut without = forest();
    without.colors.pop();
    refused(core.answer(Request::SavePalette { palette: without }));
    refused(core.answer(Request::SavePalette { palette: with(part, "green") }));
    refused(core.answer(Request::SavePalette { palette: Palette { id: "x".into(), ..forest() } }));
    assert_eq!(now(&mut core).palettes, []);
}

#[test]
fn a_light_palette_is_light_and_a_name_is_kept_without_the_spaces_around_it() {
    let mut core = core();
    use PalettePart::*;
    let light = [
        (Background, "#FFFFFF"),
        (Surface, "#F4F0E8"),
        (Foreground, "#111111"),
        (MutedForeground, "#666666"),
        (Accent, "#9C2F2A"),
        (AccentInk, "#FFFFFF"),
        (Strength, "#9C4A1A"),
        (Cardio, "#2A4A9C"),
        (Success, "#2F6B2A"),
        (Warning, "#8A5A00"),
        (Danger, "#A02020"),
    ];
    let colors = light.map(|(part, color)| PaletteColor { part, color: color.into() }).to_vec();
    let palette = Palette { dark: false, name: " Paper ".into(), colors, ..forest() };
    let saved = set(&mut core, Request::SavePalette { palette: palette.clone() });
    assert_eq!(saved.palettes, [Palette { name: "Paper".into(), ..palette }]);
}

#[test]
fn a_palette_is_chosen_changed_and_deleted() {
    let mut core = core();
    let brass = set(&mut core, Request::SetPalette { id: "inkSaffron".into() });
    assert_eq!(brass.palette.as_deref(), Some("inkSaffron"));
    refused(core.answer(Request::SetPalette { id: forest().id }));
    refused(core.answer(Request::SetPalette { id: "neon".into() }));

    set(&mut core, Request::SavePalette { palette: forest() });
    set(&mut core, Request::SetPalette { id: forest().id });
    let renamed = Palette { name: "Chalk".into(), ..forest() };
    let saved = set(&mut core, Request::SavePalette { palette: renamed.clone() });
    assert_eq!((saved.palettes, saved.palette), (vec![renamed], Some(forest().id)));

    // Without it the app is back to its first palette, whatever was chosen before.
    let without = set(&mut core, Request::DeletePalette { id: forest().id });
    assert_eq!((without.palettes, without.palette), (vec![], None));
    refused(core.answer(Request::DeletePalette { id: forest().id }));
    refused(core.answer(Request::DeletePalette { id: "inkSaffron".into() }));
}

// ---- The use of an exercise ----

fn used(core: &mut Core, id: &str) -> ExerciseUse {
    match core.answer(Request::ExerciseUse { id: id.into() }) {
        Response::ExerciseUse(used) => used,
        other => panic!("{other:?}"),
    }
}

#[test]
fn an_exercise_says_when_it_was_done_last_and_which_programs_have_it() {
    let mut core = core();
    let fresh = used(&mut core, "deadlift");
    assert_eq!((fresh.workouts, &fresh.last), (0, &None));
    assert!(fresh.programs.len() >= 2, "{fresh:?}");
    assert!(fresh.programs.iter().all(|program| !program.active && !program.days.is_empty()));

    start_run(&mut core, "r", GZCLP, Some(100.0));
    // Day 0 has the squat, day 2 does not.
    train(&mut core, "w1", 0);
    train(&mut core, "w2", 2);
    skip(&mut core, "w3", 1);
    let squat = used(&mut core, "squat");
    assert_eq!(squat.workouts, 1);
    let program = &squat.programs[0];
    assert!(program.active && program.id == GZCLP, "{squat:?}");
    assert!(program.days.contains(&"Squat Focus".to_string()), "{program:?}");
    let days: std::collections::BTreeSet<_> = program.days.iter().collect();
    assert_eq!(days.len(), program.days.len(), "each day once");
    assert!(squat.programs[1..].iter().all(|program| !program.active));

    let view = workout(&mut core, "w1");
    let last = squat.last.clone().unwrap();
    let with_squat = ["w2", "w1"].into_iter().find(|id| {
        workout(&mut core, id).entries.iter().any(|entry| entry.exercise.id.contains("squat"))
    });
    assert_eq!(Some(last.workout.as_str()), with_squat);
    assert_eq!(used(&mut core, "competition_squat"), squat, "1.x called it so");

    // Another workout of the lifter's own, with a warm-up, which is not shown.
    wait(DAY);
    start_workout(&mut core, "w4", None);
    let exercise = view.entries[0].exercise.clone();
    let done = |reps| DoneSet { weight: Some(kg(60.0)), reps, rpe: None };
    let add = |set: &str, role| Change::AddSet {
        entry: "e".into(),
        set: set.into(),
        after: None,
        role,
        weight: None,
        reps: None,
    };
    send(
        &mut core,
        "w4",
        "c",
        vec![
            Change::AddEntry { entry: "e".into(), after: None, exercise },
            add("s1", fittin_api::wire::Role::Work),
            add("s2", fittin_api::wire::Role::Warmup),
            Change::Record { set: "s1".into(), done: done(5) },
            Change::Record { set: "s2".into(), done: done(8) },
            Change::Finish,
        ],
    );
    let after = used(&mut core, "squat");
    assert_eq!(after.workouts, squat.workouts + 1);
    let last = after.last.unwrap();
    assert_eq!((last.workout.as_str(), last.sets), ("w4", vec![done(5)]));
    assert_eq!(last.at, clock());
    refused(core.answer(Request::ExerciseUse { id: "nobody_knows".into() }));
    save_sled(&mut core, "user-exercise:sled");
    assert_eq!(used(&mut core, "user-exercise:sled").programs, [], "no program has it");
}

// ---- All data ----

fn data(core: &mut Core) -> DataView {
    match core.answer(Request::Data) {
        Response::Data(data) => data,
        other => panic!("{other:?}"),
    }
}

fn export(core: &mut Core, format: ExportFormat, offset_minutes: i32) -> ExportFile {
    match core.answer(Request::Export { format, offset_minutes }) {
        Response::Export(file) => file,
        other => panic!("{other:?}"),
    }
}

/// Two finished workouts and one that is open, in a program.
fn trained(core: &mut Core) {
    start_run(core, "r", GZCLP, Some(100.0));
    train(core, "w1", 0);
    train(core, "w2", 1);
    wait(DAY);
    start_workout(core, "w3", Some(2));
}

#[test]
fn the_data_is_counted_without_what_is_open() {
    let mut core = core();
    assert_eq!(data(&mut core), DataView { workouts: 0, sets: 0, first_at: None, exercises: 0 });
    trained(&mut core);
    let sets = |core: &mut Core, id: &str| -> usize {
        workout(core, id).entries.iter().map(|entry| entry.sets.len()).sum()
    };
    let all = sets(&mut core, "w1") + sets(&mut core, "w2");
    let found = data(&mut core);
    assert_eq!((found.workouts, found.sets), (2, all as u32));
    assert_eq!(found.first_at, Some(START + DAY));
    assert_eq!(found.exercises, 0);
    save_sled(&mut core, "user-exercise:sled");
    assert_eq!(data(&mut core).exercises, 1);
    core.answer(Request::DeleteExercise { id: "user-exercise:sled".into() });
    assert_eq!(data(&mut core).exercises, 0);
}

#[test]
fn the_table_has_a_line_for_every_set_that_was_done_in_local_time() {
    let mut core = core();
    trained(&mut core);
    let note = Change::NoteSet { set: "e1s1".into(), text: "easy, \"fast\"".into() };
    let clear = Change::Clear { set: "e1s2".into() };
    send(&mut core, "w1", "c2", vec![note, clear]);
    let file = export(&mut core, ExportFormat::Csv, 540);
    // 2025-12-17 19:33 UTC and three days later, in Tokyo.
    assert_eq!(file.name, "fittin-sets-2025-12-21.csv");
    let text = file.text.as_str();
    let lines: Vec<&str> = text.split_terminator("\r\n").collect();
    assert_eq!(
        lines[0],
        "date,time,workout,exercise,set,kind,weight,unit,reps,seconds,rpe,e1rm,e1rm unit,note"
    );
    assert_eq!(lines.len() as u32, 1 + data(&mut core).sets);
    assert_eq!(
        lines[1],
        "2025-12-19,04:33,Squat Focus,Squat,1,warm-up,50,kg,5,,,,,\"easy, \"\"fast\"\"\""
    );
    // The second warm-up was not done. Work sets are counted on their own.
    assert!(lines[2].contains(",Squat,3,warm-up,"), "{}", lines[2]);
    let work = lines.iter().find(|line| line.contains(",work,")).unwrap();
    assert!(work.starts_with("2025-12-19,04:33,Squat Focus,Squat,1,work,"), "{work}");
    assert!(work.ends_with(",kg,"), "{work} has an estimate and no note");
    let utc = export(&mut core, ExportFormat::Csv, 0);
    assert_eq!(utc.name, "fittin-sets-2025-12-20.csv");
    assert!(utc.text.contains("\r\n2025-12-18,19:33,"), "{}", &utc.text[..300]);
    refused(core.answer(Request::Export { format: ExportFormat::Csv, offset_minutes: 1081 }));
}

#[test]
fn the_file_with_everything_has_the_workouts_as_they_are_stored() {
    let mut core = core();
    trained(&mut core);
    set(&mut core, Request::SetDisplayName { name: "小明".into() });
    let file = export(&mut core, ExportFormat::Json, 0);
    assert_eq!(file.name, "fittin-everything-2025-12-20.json");
    let all: serde_json::Value = serde_json::from_str(&file.text).unwrap();
    assert_eq!((&all["fittin"], &all["exported_at_ms"]), (&1.into(), &(clock() as i64).into()));
    assert!(all["schema"].as_i64().unwrap() >= 5 && all["app"].is_string());
    assert_eq!(all["data"]["workouts"].as_array().unwrap().len(), 3);
    assert_eq!(all["data"]["workouts"][0]["start"]["gym"], "gym:kg");
    assert_eq!(all["data"]["plan_templates"], serde_json::json!([]));
    assert!(file.text.contains("小明"));
}

fn backups(core: &mut Core) -> Vec<BackupCard> {
    match core.answer(Request::Backups) {
        Response::Backups(cards) => cards,
        other => panic!("{other:?}"),
    }
}

fn contents(core: &mut Core, name: &str) -> BackupContents {
    match core.answer(Request::BackupContents { name: name.into() }) {
        Response::BackupContents(contents) => contents,
        other => panic!("{other:?}"),
    }
}

#[test]
fn a_backup_says_which_workouts_it_does_not_have() {
    let dir = TempDir::new("contents");
    set_clock(START);
    let mut core = Core::open(dir.file("fittin.db"), clock).unwrap();
    let empty = backups(&mut core)[0].name.clone();
    start_run(&mut core, "r", GZCLP, Some(100.0));
    train(&mut core, "w1", 0);
    core.answer(Request::MakeBackup);
    let one = backups(&mut core)[0].name.clone();
    train(&mut core, "w2", 1);
    train(&mut core, "w3", 2);
    let nothing = BackupContents { workouts: 0, newest_at: None, missing: 3 };
    assert_eq!(contents(&mut core, &empty), nothing);
    let with_one = BackupContents { workouts: 1, newest_at: Some(START + DAY), missing: 2 };
    assert_eq!(contents(&mut core, &one), with_one);
    refused(core.answer(Request::BackupContents { name: "other.db".into() }));
}

#[test]
fn everything_can_be_deleted_with_the_backups_and_the_app_starts_as_new() {
    let dir = TempDir::new("delete");
    set_clock(START);
    let path = dir.file("fittin.db");
    let mut core = Core::open(&path, clock).unwrap();
    trained(&mut core);
    set(&mut core, Request::SavePalette { palette: forest() });
    set(&mut core, Request::SetUnit { unit: WeightUnit::Lbs });
    core.answer(Request::MakeBackup);
    assert_eq!(backups(&mut core).len(), 2);
    let plans = programs(&mut core);

    let Response::Home(empty) = core.answer(Request::DeleteEverything) else { panic!() };
    assert_eq!(empty.settings, settings(WeightUnit::Kg));
    assert!(empty.run.is_none() && empty.open.is_empty() && empty.recent.is_empty());
    assert_eq!(backups(&mut core), []);
    assert_eq!(data(&mut core).workouts, 0);
    // The programs of the app are not the lifter's data.
    let after = programs(&mut core);
    assert_eq!(after.len(), plans.len());
    assert!(after.iter().all(|program| !program.active));
    start_run(&mut core, "r", GZCLP, Some(80.0));
    train(&mut core, "w1", 0);
    assert_eq!(data(&mut core).workouts, 1);

    // A core on a file makes its daily backup again when it is opened.
    drop(core);
    let mut core = Core::open(&path, clock).unwrap();
    assert_eq!(data(&mut core).workouts, 1);
    let whys: Vec<BackupWhy> = backups(&mut core).iter().map(|backup| backup.why).collect();
    assert_eq!(whys, [BackupWhy::Daily]);
}

#[test]
fn a_core_in_memory_can_be_emptied_too() {
    let mut core = core();
    trained(&mut core);
    assert!(matches!(core.answer(Request::DeleteEverything), Response::Home(_)));
    assert_eq!(data(&mut core), DataView { workouts: 0, sets: 0, first_at: None, exercises: 0 });
}
