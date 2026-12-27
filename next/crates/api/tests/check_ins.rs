//! The private check-in as the app sees it.

mod common;

use common::*;
use fittin_api::Core;
use fittin_api::wire::{
    BodyPart, CheckInForm, CheckInProblem, CheckInView, Date, ExportFormat, PrivateKind, Reading,
    ReadingSource, Request, Response,
};

const TODAY: Date = Date { year: 2026, month: 12, day: 27 };
/// 27 December 2026, 12:00 UTC.
const NOON: f64 = 1_798_372_800_000.0;
const WORDS: &str = "ibuprofen at noon";

fn empty() -> CheckInForm {
    CheckInForm {
        sleep_quality: None,
        energy: None,
        recovery: None,
        discomfort: None,
        part: None,
        trigger: String::new(),
        sleep_hours: None,
        resting_heart_rate: None,
        hrv: None,
    }
}

fn full() -> CheckInForm {
    let read = |value, source| Some(Reading { value, source });
    CheckInForm {
        sleep_quality: Some(4),
        energy: Some(3),
        recovery: Some(5),
        discomfort: Some(2),
        part: Some(BodyPart::Knee),
        trigger: "deep squats".into(),
        sleep_hours: read(7.5, ReadingSource::Own),
        resting_heart_rate: read(52.0, ReadingSource::Device),
        hrv: read(64.0, ReadingSource::Device),
    }
}

fn view(response: Response) -> CheckInView {
    match response {
        Response::CheckIn(view) => view,
        other => panic!("{other:?}"),
    }
}

fn open(core: &mut Core, day: Option<Date>) -> CheckInView {
    view(core.answer(Request::CheckIn { day, offset_minutes: 0 }))
}

fn save(core: &mut Core, day: Date, form: CheckInForm) -> Response {
    core.answer(Request::SaveCheckIn { day, form, offset_minutes: 0 })
}

fn write(core: &mut Core, text: &str, adult: bool) -> Response {
    let (day, text) = (TODAY, text.to_string());
    let kind = PrivateKind::Medication;
    core.answer(Request::SavePrivateEntry { day, kind, text, adult, offset_minutes: 0 })
}

fn read(core: &mut Core) -> String {
    match core.answer(Request::PrivateEntry { day: TODAY, kind: PrivateKind::Medication }) {
        Response::Text(text) => text,
        other => panic!("{other:?}"),
    }
}

#[test]
fn a_day_is_filled_in_and_cleared() {
    set_clock(NOON);
    let mut core = Core::in_memory(clock).unwrap();
    let first = open(&mut core, None);
    let yesterday = Date { day: 26, ..TODAY };
    assert_eq!((first.day, first.before, first.after), (TODAY, yesterday, None));
    assert_eq!((first.form, first.private.len()), (empty(), 0));

    assert_eq!(view(save(&mut core, TODAY, full())).form, full());
    let before = open(&mut core, Some(yesterday));
    assert_eq!((before.form, before.after), (empty(), Some(TODAY)));
    // It is tomorrow already where the lifter is.
    let tomorrow = Date { day: 28, ..TODAY };
    let there = core.answer(Request::CheckIn { day: None, offset_minutes: 13 * 60 });
    assert_eq!(view(there).day, tomorrow);

    write(&mut core, WORDS, true);
    let cleared = core.answer(Request::ClearCheckIn { day: TODAY, offset_minutes: 0 });
    let cleared = view(cleared);
    assert_eq!((cleared.form, cleared.private.len()), (empty(), 0));
    assert_eq!(read(&mut core), "");
}

#[test]
fn what_is_wrong_is_said_and_nothing_is_saved() {
    set_clock(NOON);
    let mut core = Core::in_memory(clock).unwrap();
    let bad = CheckInForm { energy: Some(700), hrv: None, ..full() };
    let wrong = save(&mut core, TODAY, bad);
    assert_eq!(wrong, Response::CheckInProblems(vec![CheckInProblem::Scale]));
    let words = write(&mut core, &"x".repeat(241), true);
    assert_eq!(words, Response::CheckInProblems(vec![CheckInProblem::Words]));
    for day in [Date { day: 28, ..TODAY }, Date { day: 32, ..TODAY }] {
        assert!(matches!(save(&mut core, day, full()), Response::Failed(_)), "{day:?}");
    }
    assert_eq!(open(&mut core, None).form, empty());
}

#[test]
fn a_private_entry_needs_an_adult_and_shows_its_words_only_when_it_is_opened() {
    set_clock(NOON);
    let mut core = Core::in_memory(clock).unwrap();
    assert!(matches!(write(&mut core, WORDS, false), Response::Failed(_)));
    assert!(open(&mut core, None).private.is_empty());

    let kept = view(write(&mut core, WORDS, true));
    assert_eq!(kept.private, [PrivateKind::Medication]);
    assert!(!format!("{kept:?}").contains("ibuprofen"));
    assert_eq!(read(&mut core), WORDS);
    // To change it is no new entry; to delete it asks for nothing.
    view(write(&mut core, "none today", false));
    assert_eq!(read(&mut core), "none today");
    assert!(view(write(&mut core, "  ", false)).private.is_empty());
    // The yes was for that entry only.
    assert!(matches!(write(&mut core, WORDS, false), Response::Failed(_)));
}

#[test]
fn it_is_in_no_file_and_nothing_waits_to_be_sent() {
    set_clock(NOON);
    let mut core = Core::in_memory(clock).unwrap();
    save(&mut core, TODAY, full());
    write(&mut core, WORDS, true);
    let file = core.answer(Request::Export { format: ExportFormat::Json, offset_minutes: 0 });
    let Response::Export(file) = file else { panic!("{file:?}") };
    assert!(!file.text.contains("ibuprofen") && !file.text.contains("check_in"), "{}", file.text);
    let account = fittin_api::wire::AccountOwner { id: "a".into(), email: "a@example.com".into() };
    let (device, device_name) = ("d".to_string(), "Phone".to_string());
    core.answer(Request::OpenAccount { account, device, device_name });
    let Response::ServerCall(call) = core.answer(Request::SyncCall) else { panic!() };
    assert!(!call.body.contains("ibuprofen") && !call.body.contains("deep squats"));
    // The account changed nothing about it here.
    assert_eq!(open(&mut core, None).form, full());
}
