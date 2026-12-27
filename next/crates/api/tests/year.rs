//! The plan of the year: dates of phases, sessions and days to recover.

mod common;

use common::*;
use fittin_api::Core;
use fittin_api::wire::{
    Date, DayOf, MovedDay, PhaseContent, Request, Response, YearChange, YearPlan, YearPreview,
    YearProblem,
};

/// The clock of the tests stands on 17 December 2025, in the evening in UTC.
fn date(month: u32, day: u32) -> Date {
    Date { year: if month == 12 { 2025 } else { 2026 }, month, day }
}

fn plan(core: &mut Core) -> YearPlan {
    match core.answer(Request::YearPlan { offset_minutes: 0 }) {
        Response::YearPlan(plan) => plan,
        other => panic!("{other:?}"),
    }
}

fn preview(core: &mut Core, change: YearChange) -> YearPreview {
    match core.answer(Request::PreviewYear { change, offset_minutes: 0 }) {
        Response::YearPreview(preview) => preview,
        other => panic!("{other:?}"),
    }
}

fn change(core: &mut Core, change: YearChange) -> YearPlan {
    match core.answer(Request::ChangeYear { change, offset_minutes: 0 }) {
        Response::YearPlan(plan) => plan,
        other => panic!("{other:?}"),
    }
}

/// The same from a preview and from the change itself.
fn problem(core: &mut Core, change: YearChange) -> YearProblem {
    let before = plan(core);
    let asked = core.answer(Request::PreviewYear { change: change.clone(), offset_minutes: 0 });
    assert_eq!(core.answer(Request::ChangeYear { change, offset_minutes: 0 }), asked);
    assert_eq!(plan(core), before);
    match asked {
        Response::YearProblem(problem) => problem,
        other => panic!("{other:?}"),
    }
}

fn add(id: &str, first: Date, content: PhaseContent) -> YearChange {
    YearChange::AddPhase { id: id.into(), name: format!(" Phase {id} "), first, content }
}

fn gzclp(weeks: u32, every_days: u32) -> PhaseContent {
    PhaseContent::Program { program: GZCLP.into(), weeks, every_days }
}

fn spans(plan: &YearPlan) -> Vec<(&str, Date, Date, u32)> {
    let phases = plan.phases.iter();
    phases.map(|phase| (phase.name.as_str(), phase.first, phase.last, phase.days)).collect()
}

#[test]
fn a_phase_has_the_days_of_its_program_on_dates() {
    let mut core = core();
    assert_eq!(
        plan(&mut core),
        YearPlan { today: date(12, 17), phases: vec![], unreadable: false }
    );
    let change_it = add("p1", date(12, 18), gzclp(2, 2));
    let shown = preview(&mut core, change_it.clone());
    assert_eq!(plan(&mut core).phases, [], "a preview saves nothing");
    let saved = change(&mut core, change_it);
    assert_eq!(saved, shown.after);
    assert_eq!(saved, plan(&mut core));

    let phase = &saved.phases[0];
    // Two weeks of four days, one every other day.
    assert_eq!(spans(&saved), [("Phase p1", date(12, 18), date(1, 1), 15)]);
    assert_eq!(phase.sessions.len(), 8);
    let days: Vec<String> = core_days(&mut core);
    let names: Vec<&str> = phase.sessions.iter().map(|session| session.name.as_str()).collect();
    assert_eq!(names[..4], days);
    assert_eq!(names[4..], days);
    assert_eq!(phase.sessions[1].date, date(12, 20));
    assert_eq!(phase.program.as_ref().unwrap().id, GZCLP);
    assert!(phase.to_come && !phase.over);
    // All of it is new: the first day, eight sessions and the last day.
    assert_eq!(shown.moved.len(), 10);
    let start = MovedDay {
        what: DayOf::Start,
        name: "Phase p1".into(),
        from: None,
        to: Some(date(12, 18)),
    };
    assert_eq!(shown.moved[0], start);
    // More weeks than the program has: it begins again.
    let long = preview(&mut core, add("p2", date(2, 1), gzclp(13, 1)));
    let sessions = &long.after.phases[1].sessions;
    assert_eq!((sessions.len(), &sessions[48].name), (52, &sessions[0].name));
}

/// The names of the days of the first week.
fn core_days(core: &mut Core) -> Vec<String> {
    let request = Request::StartPreview { program: GZCLP.into(), maxes: vec![], weights: vec![] };
    let Response::StartPreview(days) = core.answer(request) else { panic!() };
    days.into_iter().map(|day| day.name).collect()
}

#[test]
fn what_is_moved_moves_everything_after_it() {
    let mut core = core();
    change(&mut core, add("p1", date(12, 17), gzclp(1, 2)));
    change(&mut core, add("p2", date(1, 5), PhaseContent::Days { days: 14 }));
    let to = date(12, 25);
    let ended = preview(&mut core, YearChange::MoveEnd { phase: "p1".into(), to });
    assert_eq!(
        spans(&ended.after),
        [("Phase p1", date(12, 17), to, 9), ("Phase p2", date(1, 7), date(1, 20), 14)]
    );
    let end = MovedDay {
        what: DayOf::End,
        name: "Phase p1".into(),
        from: Some(date(12, 23)),
        to: Some(to),
    };
    assert!(ended.moved.contains(&end), "{:?}", ended.moved);

    let moved = change(&mut core, YearChange::MoveStart { phase: "p2".into(), to: date(1, 1) });
    assert_eq!(spans(&moved)[1], ("Phase p2", date(1, 1), date(1, 14), 14));
    // A week to recover in the middle of the first phase.
    let recovery = YearChange::AddRecovery {
        id: "r".into(),
        name: "Easy".into(),
        first: date(12, 20),
        days: 7,
    };
    let rested = change(&mut core, recovery);
    assert_eq!(
        spans(&rested),
        [
            ("Phase p1", date(12, 17), date(12, 19), 3),
            ("Easy", date(12, 20), date(12, 26), 7),
            ("Phase p1", date(12, 27), date(12, 30), 4),
            ("Phase p2", date(1, 8), date(1, 21), 14),
        ]
    );
    assert_eq!((&rested.phases[1].program, rested.phases[1].sessions.len()), (&None, 0));
    let named = change(&mut core, YearChange::Rename { phase: "r".into(), name: "Rest".into() });
    assert_eq!(named.phases[1].name, "Rest");
    let fewer = change(&mut core, YearChange::Remove { phase: "p2".into() });
    assert_eq!(fewer.phases.len(), 3);

    // Time goes on: what began cannot begin another day, what is over stays.
    wait(4.0 * DAY);
    let later = plan(&mut core);
    let states: Vec<_> = later.phases.iter().map(|phase| (phase.to_come, phase.over)).collect();
    assert_eq!(states, [(false, true), (false, false), (true, false)]);
}

#[test]
fn a_change_that_cannot_be_made_says_why() {
    let mut core = core();
    change(&mut core, add("p1", date(12, 20), gzclp(1, 2)));
    let days = |days| PhaseContent::Days { days };
    for (first, content, expected) in [
        (date(12, 26), days(7), YearProblem::Overlap),
        (date(12, 16), days(1), YearProblem::Past),
        (date(3, 1), days(0), YearProblem::Number),
        (date(3, 1), days(367), YearProblem::Number),
        (date(3, 1), gzclp(0, 2), YearProblem::Number),
        (date(3, 1), gzclp(53, 2), YearProblem::Number),
        (date(3, 1), gzclp(1, 0), YearProblem::Number),
        (date(3, 1), gzclp(1, 91), YearProblem::Number),
        (Date { year: 2300, month: 1, day: 1 }, days(1), YearProblem::Number),
        (Date { year: i32::MAX, month: 1, day: 1 }, days(1), YearProblem::Number),
    ] {
        assert_eq!(problem(&mut core, add("p2", first, content.clone())), expected, "{content:?}");
    }
    for fits in [days(1), days(366), gzclp(52, 1), gzclp(1, 90)] {
        preview(&mut core, add("p2", date(3, 1), fits));
    }
    let nameless = YearChange::Rename { phase: "p1".into(), name: " ".into() };
    assert_eq!(problem(&mut core, nameless), YearProblem::Name);

    // What no lifter can ask for.
    let no_day = Date { year: 2026, month: 2, day: 30 };
    for wrong in [
        add("p1", date(3, 1), days(1)),
        add("p2", no_day, days(1)),
        YearChange::Remove { phase: "nope".into() },
        add(
            "p2",
            date(3, 1),
            PhaseContent::Program { program: "nope".into(), weeks: 1, every_days: 1 },
        ),
    ] {
        refused(core.answer(Request::ChangeYear { change: wrong, offset_minutes: 0 }));
    }
}

#[test]
fn a_plan_that_cannot_be_read_is_kept() {
    let dir = TempDir::new("year");
    let path = dir.file("fittin.db");
    let mut core = Core::open(&path, clock).unwrap();
    change(&mut core, add("p1", date(12, 20), gzclp(1, 2)));
    drop(core);
    let stored = |path: &std::path::Path| {
        let store = fittin_store::Store::open(path).unwrap();
        store.setting("year_plan").unwrap().unwrap()
    };
    let good = stored(path.as_ref());
    let newer = good.replace("\"version\":1", "\"version\":2");
    assert_ne!(newer, good);
    for unknown in [newer.as_str(), "{}", "nonsense"] {
        let mut store = fittin_store::Store::open(&path).unwrap();
        store.set_setting("year_plan", unknown, START as i64).unwrap();
        drop(store);
        let mut core = Core::open(&path, clock).unwrap();
        let shown = plan(&mut core);
        assert!(shown.unreadable && shown.phases.is_empty());
        let change = add("p2", date(3, 1), PhaseContent::Days { days: 1 });
        assert_eq!(problem(&mut core, change), YearProblem::Unreadable);
        drop(core);
        assert_eq!(stored(path.as_ref()), unknown);
    }
}

#[test]
fn today_is_the_day_it_is_for_the_lifter() {
    let mut core = core();
    let today = |core: &mut Core, offset_minutes| {
        let Response::YearPlan(plan) = core.answer(Request::YearPlan { offset_minutes }) else {
            panic!()
        };
        plan.today
    };
    // Late in the evening in UTC it is tomorrow in Tokyo.
    set_clock(START + 4.0 * HOUR);
    assert_eq!(today(&mut core, 540), date(12, 18));
    assert_eq!(today(&mut core, -300), date(12, 17));
    refused(core.answer(Request::YearPlan { offset_minutes: 10_000 }));
}

#[test]
fn a_phase_is_over_the_day_after_its_last_one() {
    let mut core = core();
    let phase = add("p", date(12, 17), PhaseContent::Days { days: 1 });
    assert_eq!(spans(&change(&mut core, phase)), [("Phase p", date(12, 17), date(12, 17), 1)]);
    assert!(!plan(&mut core).phases[0].over);
    set_clock(START + DAY);
    assert!(plan(&mut core).phases[0].over);
}
