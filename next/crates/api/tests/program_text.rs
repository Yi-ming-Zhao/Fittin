//! Sets and days typed as text.

mod common;

use common::forms::*;
use common::*;
use fittin_api::Core;
use fittin_api::wire::{
    Condition, DayForm, GroupForm, LoadForm, ProgramFault, ProgramPlace, Request, Response, Role,
    RuleForm, SlotForm, TextFault, TextProblem,
};

fn slots_of(answer: Response) -> Vec<SlotForm> {
    match answer {
        Response::DayForm(day) => day.slots,
        other => panic!("{other:?}"),
    }
}

fn text(answer: Response) -> String {
    match answer {
        Response::Text(text) => text,
        other => panic!("{other:?}"),
    }
}

fn at(line: u32, column: u32, fault: TextFault) -> Response {
    Response::TextProblem(TextProblem { line, column, fault })
}

#[test]
fn sets_are_typed_and_read() {
    let mut core = core();
    let read = |core: &mut Core, text: &str| core.answer(Request::ReadSets { text: text.into() });
    let Response::Sets(groups) = read(&mut core, "wu 1x5 50%, 1x1 @8, 4x3 -10%") else { panic!() };
    assert_eq!(groups[0].role, Role::Warmup);
    assert_eq!(groups[1].rpe, Some(8.0));
    assert_eq!(groups[2].load, LoadForm::BackOff { percent: 10.0 });
    let printed = text(core.answer(Request::SetsText { groups: groups.clone() }));
    assert_eq!(printed, "wu 1x5 50%, 1x1 @8, 4x3 -10%");
    assert_eq!(read(&mut core, "  "), Response::Sets(vec![]));
    assert_eq!(text(core.answer(Request::SetsText { groups: vec![] })), "");

    let word = |word: &str| word.to_string();
    let cases = [
        ("3x5,", 5, TextFault::Empty),
        ("5 reps", 1, TextFault::NotSetsByReps { word: word("5") }),
        ("3xfive", 3, TextFault::NotReps { word: word("five") }),
        ("3x5 85", 5, TextFault::NotALoad { word: word("85") }),
        ("3x5 @x", 5, TextFault::NotAnRpe { word: word("@x") }),
        ("3x5 w w", 7, TextFault::OneTooMany { word: word("w") }),
        ("3x12-8", 3, TextFault::Group { problem: ProgramFault::RepRange }),
    ];
    for (typed, column, fault) in cases {
        assert_eq!(read(&mut core, typed), at(1, column, fault), "{typed}");
    }
    // Groups that the app made are checked as well.
    let wrong = vec![working(), GroupForm { sets: 0, rpe: Some(8.3), ..working() }];
    let place = ProgramPlace { group: Some(1), ..ProgramPlace::default() };
    assert_eq!(
        problems(core.answer(Request::SetsText { groups: wrong })),
        [(place, ProgramFault::Rpe), (place, ProgramFault::Sets { most: 99 })]
    );
}

/// Two slots of GZCLP, and one with more than a text says.
fn day(core: &mut Core) -> DayForm {
    let mut day = form(core, Some(GZCLP)).blocks[0].weeks[0].days[0].clone();
    day.slots.truncate(2);
    day.slots.push(SlotForm {
        rest_seconds: Some(75),
        note: typed("Slow"),
        rules: vec![RuleForm { when: vec![Condition::Always], then: vec![] }],
        ..new_slot("barbell_curl", "Barbell Curl (21s)")
    });
    day
}

#[test]
fn a_day_is_typed_and_what_the_text_does_not_say_stays() {
    let mut core = core();
    let day = day(&mut core);
    let printed = text(core.answer(Request::DayText { day: day.clone() }));
    let second = day.slots[1].name.text.clone();
    let lines: Vec<&str> = printed.lines().collect();
    assert_eq!(lines, ["Squat", &second, "Barbell Curl (21s): 3x5"]);
    let read = |core: &mut Core, text: &str| {
        core.answer(Request::ReadDay { text: text.into(), day: day.clone() })
    };
    assert_eq!(read(&mut core, &printed), Response::DayForm(day.clone()));

    // In another order, with other sets, one less and three new ones.
    let typed_day = "barbell curl 21s: 2x7 20kg\nOHP: 5x5\nsquat\n\n引体向上: 3x5+\nSquat: 1x20";
    let slots = slots_of(read(&mut core, typed_day));
    let shown: Vec<_> =
        slots.iter().map(|slot| (slot.exercise.as_str(), slot.name.text.as_str())).collect();
    assert_eq!(
        shown,
        [
            ("barbell_curl", "Barbell Curl (21s)"),
            ("overhead_press", "Overhead Press"),
            (day.slots[0].exercise.as_str(), "Squat"),
            ("pull_up", "Pull-Up"),
            // The day has one squat only, so this is a new one.
            ("squat", "Squat"),
        ]
    );
    assert_eq!(slots[0], SlotForm { groups: slots[0].groups.clone(), ..day.slots[2].clone() });
    assert_eq!((slots[0].groups.len(), slots[0].groups[0].sets), (1, 2));
    assert_eq!(slots[2], day.slots[0]);
    assert_eq!(slots[4].track, None);
    let empty = DayForm { slots: vec![], ..day.clone() };
    assert_eq!(read(&mut core, ""), Response::DayForm(empty));

    for (text, line, column, fault) in [
        ("Squat\n  Squad: 3x5", 2, 3, TextFault::UnknownExercise { name: "Squad".into() }),
        ("Squat\n\nDip: 3x5 9", 3, 10, TextFault::NotALoad { word: "9".into() }),
        ("3x5", 1, 1, TextFault::NoExercise),
    ] {
        assert_eq!(read(&mut core, text), at(line, column, fault), "{text}");
    }
    let mut broken = day.clone();
    broken.slots[2].groups[0].sets = 100;
    let place = ProgramPlace { slot: Some(2), group: Some(0), ..ProgramPlace::default() };
    assert_eq!(
        problems(core.answer(Request::DayText { day: broken })),
        [(place, ProgramFault::Sets { most: 99 })]
    );
}

#[test]
fn a_typed_name_can_be_an_exercise_of_the_lifter() {
    let mut core = core();
    let id = "user-exercise:sled";
    save_sled(&mut core, id);
    let day = DayForm { name: typed("A"), minutes: None, slots: vec![] };
    let read = |core: &mut Core| {
        core.answer(Request::ReadDay { text: "sled row: 3x8".into(), day: day.clone() })
    };
    assert_eq!(slots_of(read(&mut core))[0].exercise, id);
    core.answer(Request::DeleteExercise { id: id.into() });
    let unknown = TextFault::UnknownExercise { name: "sled row".into() };
    assert_eq!(read(&mut core), at(1, 1, unknown));
}
