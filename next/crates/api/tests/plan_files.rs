//! Plans from tables, and programs to print or to put into a calendar.

mod common;

use common::*;
use fittin_api::Core;
use fittin_api::wire::{
    Date, DateOrder, DayPlace, Failure, HistoryTable, LoadForm, PlanTable, Reps, Request, Response,
    Role, SlotForm, TableContent, TableField, TableProblem,
};
use fittin_plan::program::{AtEnd, SetGroup, Slot, Stage, Start, Text, Track, sets};

fn read(core: &mut Core, text: &str) -> PlanTable {
    let table = HistoryTable {
        name: "plan.csv".into(),
        content: TableContent::Text { text: text.into() },
        order: DateOrder::Clear,
        unit: None,
        columns: vec![],
    };
    match core.answer(Request::ReadPlanTable { table }) {
        Response::PlanTable(plan) => plan,
        other => panic!("{other:?}"),
    }
}

fn text(core: &mut Core, request: Request) -> String {
    match core.answer(request) {
        Response::Text(text) => text,
        other => panic!("{other:?}"),
    }
}

/// Role, sets, reps, load and RPE of each group.
fn groups(slot: &SlotForm) -> Vec<(Role, u32, Reps, LoadForm, Option<f64>)> {
    slot.groups.iter().map(|g| (g.role, g.sets, g.reps, g.load.clone(), g.rpe)).collect()
}

#[test]
fn a_table_becomes_the_days_of_a_program() {
    let mut core = core();
    let plan = read(&mut core, "exercise,sets,reps,kg\n");
    assert_eq!((plan.days.len(), plan.check.issue_count), (0, 0), "nothing but a header");

    let plan = read(
        &mut core,
        "workout,exercise,sets,reps,kg,rest,rpe,role,note\n\
         Legs,Squat,2,5,60,180,,warmup,\n\
         Legs,Squat,3,5,100,180,8,,\n\
         Legs,Squat,1,5+,90,,,,slow\n\
         Push,Bench Press,3,8-12,,,,,\n\
         Push,Zercher Hold,1,1,40,60,,,\n\
         Push,Zercher Hold,1,1,40,90,,,\n",
    );
    assert_eq!(plan.unknown, ["Zercher Hold"]);
    let names: Vec<_> = plan.days.iter().map(|day| day.name.text.as_str()).collect();
    assert_eq!(names, ["Legs", "Push"]);

    let legs = &plan.days[0].slots;
    // A note of its own needs a slot of its own.
    assert_eq!(legs.len(), 2);
    assert_eq!((legs[0].exercise.as_str(), legs[0].rest_seconds), ("squat", Some(180)));
    let fixed = |value| LoadForm::Fixed { weight: kg(value) };
    let five = Reps::Fixed { reps: 5 };
    let asked = [
        (Role::Warmup, 2, five, fixed(60.0), None),
        (Role::Work, 3, five, fixed(100.0), Some(8.0)),
    ];
    assert_eq!(groups(&legs[0]), asked);
    assert_eq!(legs[1].note.text, "slow");
    assert_eq!(legs[1].groups[0].reps, Reps::Amrap { min: 5, cap: None });

    let push = &plan.days[1].slots;
    assert_eq!(
        groups(&push[0]),
        [(Role::Work, 3, Reps::Range { min: 8, max: 12 }, LoadForm::Open, None)]
    );
    let sleds: Vec<_> = push[1..].iter().map(|slot| (&*slot.exercise, slot.rest_seconds)).collect();
    assert_eq!(sleds, [("custom:Zercher Hold", Some(60)), ("custom:Zercher Hold", Some(90))]);
}

#[test]
fn a_held_set_of_a_table_counts_seconds() {
    let plan = read(&mut core(), "exercise,sets,seconds,kg\nPlank,3,45,\n");
    assert_eq!(plan.days[0].name.text, "");
    assert_eq!(plan.days[0].slots[0].groups[0].reps, Reps::Seconds { seconds: 45 });
}

#[test]
fn the_days_of_a_table_can_be_saved_as_a_program() {
    let mut core = core();
    let plan = read(&mut core, "workout,exercise,sets,reps,kg\nLegs,Squat,3,5,100\n");
    let Response::ProgramForm(mut form) = core.answer(Request::ProgramForm { id: None }) else {
        panic!("no form")
    };
    form.name.text = "Mine".into();
    form.blocks[0].weeks[0].days = plan.days;
    let new_id = "user-program:1".to_string();
    let saved = core.answer(Request::SaveProgram { form, new_id, as_copy: false });
    assert!(matches!(saved, Response::SavedProgram(_)), "{saved:?}");
    let page = text(&mut core, Request::ProgramPage { id: "user-program:1".into() });
    assert!(page.contains("<h4>Legs</h4><ol><li>Squat: 3x5 100kg</li></ol>"), "{page}");
}

#[test]
fn a_plan_with_an_issue_gives_no_days() {
    let plan =
        read(&mut core(), "exercise,sets,reps,kg,rest\nSquat,3,5,100,\nSquat,3,5,100,soon\n");
    assert_eq!((plan.days.len(), plan.check.issue_count), (0, 1));
    let issue = &plan.check.issues[0];
    assert_eq!((issue.row, &issue.problem), (3, &TableProblem::Value { field: TableField::Rest }));
}

/// A program with everything that has to be written in another way in a file.
fn odd(core: &mut Core) -> String {
    let plan = read(
        core,
        "exercise,sets,reps,kg,rest,note\nSquat,3,5,100,120,\"<b>, \"\"deep\"\"; & slow\"\n",
    );
    let Response::ProgramForm(mut form) = core.answer(Request::ProgramForm { id: None }) else {
        panic!("no form")
    };
    form.name.text = "A & <B>".into();
    form.blocks[0].weeks[0].days = plan.days;
    form.blocks[0].weeks[0].days[0].name.text =
        "Legs, heavy; \\ 深蹲深蹲深蹲深蹲深蹲深蹲深蹲深蹲深蹲".into();
    let id = "user-program:odd".to_string();
    let saved = core.answer(Request::SaveProgram { form, new_id: id.clone(), as_copy: false });
    assert!(matches!(saved, Response::SavedProgram(_)), "{saved:?}");
    id
}

#[test]
fn a_page_shows_what_was_written_and_runs_nothing() {
    let mut core = core();
    let id = odd(&mut core);
    let page = text(&mut core, Request::ProgramPage { id });
    assert!(page.starts_with("<!doctype html><html lang=\"en\">") && page.ends_with("</html>"));
    assert!(page.contains("default-src 'none'"));
    assert!(page.contains("<title>A &amp; &lt;B&gt;</title><h1>A &amp; &lt;B&gt;</h1>"));
    assert!(page.contains("<h2>Block 1</h2><h3>Week 1</h3>"), "{page}");
    let line = "<li>Squat: 3x5 100kg · rest 120 s\
        <small>&lt;b&gt;, &quot;deep&quot;; &amp; slow</small></li>";
    assert!(page.contains(line), "{page}");
}

#[test]
fn a_page_is_in_the_language_of_the_app_and_says_what_a_week_is_for() {
    let mut core = core();
    let page = |core: &mut Core, id: &str| text(core, Request::ProgramPage { id: id.into() });
    let gzclp = page(&mut core, GZCLP);
    // The sets of its first stage, not only the name.
    assert!(gzclp.contains("<li>Squat: "), "{gzclp}");
    core.answer(Request::SetLanguage { language: "zh".into() });
    let gzclp = page(&mut core, GZCLP);
    assert!(gzclp.contains("lang=\"zh\"") && gzclp.contains("<li>深蹲: "), "{gzclp}");
    assert!(gzclp.contains("休息"));
    let refused = core.answer(Request::ProgramPage { id: "nope".into() });
    assert!(matches!(refused, Response::Failed(Failure::BadRequest { .. })));
}

const FIRST: DayPlace = DayPlace { round: 0, block: 0, week: 0, day: 0 };

#[test]
fn a_day_becomes_an_event_that_lasts_the_whole_day() {
    let mut core = core();
    let id = odd(&mut core);
    let date = Date { year: 2026, month: 12, day: 31 };
    let event = text(&mut core, Request::DayEvent { id, at: FIRST, date });
    // The clock of the test is at 2025-12-17 19:33:20 in UTC.
    let expected = "BEGIN:VCALENDAR\r\nVERSION:2.0\r\nPRODID:-//Fittin//Fittin 2//EN\r\n\
        BEGIN:VEVENT\r\nUID:user-program:odd-0-0-0-0-20261231@fittin\r\n\
        DTSTAMP:20251217T193320Z\r\n\
        DTSTART;VALUE=DATE:20261231\r\nDTEND;VALUE=DATE:20270101\r\n";
    assert!(event.starts_with(expected), "{event}");
    assert!(event.ends_with("DESCRIPTION:Squat: 3x5 100kg\r\nEND:VEVENT\r\nEND:VCALENDAR\r\n"));
    // No line is longer than 75 bytes, and put together again nothing is missing.
    assert!(event.split("\r\n").all(|line| line.len() <= 75), "{event}");
    let whole = event.replace("\r\n ", "");
    let name = "SUMMARY:Legs\\, heavy\\; \\\\ 深蹲深蹲深蹲深蹲深蹲深蹲深蹲深蹲深蹲\r\n";
    assert!(whole.contains(name) && !event.contains(name), "{event}");
    // As full as they can be without cutting a character of 3 bytes.
    let first = event.lines().find(|line| line.starts_with("SUMMARY")).unwrap();
    assert!(first.len() > 72, "{first}");
}

#[test]
fn an_event_needs_a_day_that_is_there_and_a_date_of_the_calendar() {
    let mut core = core();
    let date = Date { year: 2026, month: 2, day: 28 };
    let mut ask = |at, date| core.answer(Request::DayEvent { id: GZCLP.into(), at, date });
    let Response::Text(event) = ask(DayPlace { day: 1, ..FIRST }, date) else { panic!() };
    assert_eq!(event.matches("\\n").count(), 3, "four exercises, each on a line: {event}");
    for at in [
        DayPlace { day: 9, ..FIRST },
        DayPlace { week: 99, ..FIRST },
        DayPlace { block: 9, ..FIRST },
    ] {
        assert!(matches!(ask(at, date), Response::Failed(Failure::BadRequest { .. })), "{at:?}");
    }
    let refused = ask(FIRST, Date { day: 30, ..date });
    assert!(matches!(refused, Response::Failed(Failure::BadRequest { .. })));
}

#[test]
fn the_next_sets_of_an_exercise_do_not_have_to_say_its_note_again() {
    let plan = read(
        &mut core(),
        "exercise,sets,reps,kg,note\nSquat,1,5,100,slow\nSquat,3,5,80,\nSquat,1,5,60,slow\n",
    );
    let slots = &plan.days[0].slots;
    assert_eq!((slots.len(), slots[0].groups.len()), (1, 3));
}

#[test]
fn a_page_has_the_sets_of_a_slot_or_those_its_track_starts_with() {
    let stage = |groups: &str| Stage {
        id: "only".into(),
        name: String::new(),
        translations: Default::default(),
        groups: sets::parse(groups).unwrap(),
        rules: vec![],
    };
    let track = |id: &str, stages| Track { id: id.into(), start: Start::Ask, stages };
    let on = |track: &str, name: &str, own: Vec<SetGroup>| Slot {
        track: Some(track.into()),
        sets: own,
        ..slot(track, name, "squat", "1x1", vec![])
    };
    let mut program = program(
        "p",
        vec![block("", vec![vec![vec![slot("squat", "Squat", "squat", "1x1", vec![])]]], &[])],
        AtEnd::Finish,
    );
    program.tracks = vec![
        track("squat", vec![stage("3x5 w"), stage("6x2 w")]),
        track("bench_press", vec![stage("4x8 w")]),
    ];
    let day = &mut program.blocks[0].weeks[0].days[0];
    day.name = Text::default();
    day.slots = vec![
        on("squat", "Squat", vec![]),
        on("bench_press", "Bench Press", vec![]),
        on("squat", "Squat", sets::parse("2x10 w").unwrap()),
    ];
    let dir = TempDir::new("page");
    let mut core = core_with(&dir, &program, &[]);
    let lines = |page: &str| {
        let lines = page.split("<li>").skip(1).map(|line| line.split("</li>").next().unwrap());
        lines.map(str::to_string).collect::<Vec<_>>()
    };
    let page = text(&mut core, Request::ProgramPage { id: "p".into() });
    assert_eq!(lines(&page), ["Squat: 3x5 w", "Bench Press: 4x8 w", "Squat: 2x10 w"]);
    assert!(page.contains("<h2>Block 1</h2><h3>Week 1</h3><h4>Day 1</h4>"), "{page}");
    // What has no name is numbered in the language of the app.
    core.answer(Request::SetLanguage { language: "zh".into() });
    let page = text(&mut core, Request::ProgramPage { id: "p".into() });
    assert!(page.contains("<h2>第 1 阶段</h2><h3>第 1 周</h3><h4>第 1 天</h4>"), "{page}");
}

#[test]
fn a_line_of_the_calendar_is_as_long_as_it_can_be() {
    let mut core = core();
    let id = "user-program:long".to_string();
    let Response::ProgramForm(mut form) = core.answer(Request::ProgramForm { id: None }) else {
        panic!("no form")
    };
    form.name.text = "Long".into();
    form.blocks[0].weeks[0].days = read(&mut core, "exercise,sets,reps,kg\nSquat,3,5,100\n").days;
    form.blocks[0].weeks[0].days[0].name.text = "x".repeat(80);
    let saved = core.answer(Request::SaveProgram { form, new_id: id.clone(), as_copy: false });
    assert!(matches!(saved, Response::SavedProgram(_)), "{saved:?}");
    let date = Date { year: 2026, month: 12, day: 31 };
    let event = text(&mut core, Request::DayEvent { id, at: FIRST, date });
    let name = event.lines().find(|line| line.starts_with("SUMMARY")).unwrap();
    assert_eq!(name.len(), 75, "{event}");
}
