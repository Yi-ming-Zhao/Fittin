//! Cardio as the app sees it: activities, records, the first page and routes.

mod common;

use common::*;
use fittin_api::Core;
use fittin_api::wire::{
    CardioActivityForm, CardioActivityProblem, CardioActivityView, CardioCard, CardioForm,
    CardioHub, CardioIcon, CardioMetric, CardioProblem, CardioRecordView, CardioSource,
    CardioWeekView, ExportFormat, MetricValue, Request, Response, Tempo,
};

use CardioMetric::*;

fn form(activity: &str, metrics: &[(CardioMetric, f64)]) -> CardioForm {
    let metrics =
        metrics.iter().map(|(metric, value)| MetricValue { metric: *metric, value: *value });
    CardioForm {
        activity: activity.into(),
        at: clock(),
        metrics: metrics.collect(),
        elapsed: None,
        note: String::new(),
    }
}

fn recorded(response: Response) -> CardioRecordView {
    match response {
        Response::CardioRecord(view) => view,
        other => panic!("{other:?}"),
    }
}

fn save(core: &mut Core, id: &str, form: CardioForm) -> CardioRecordView {
    recorded(core.answer(Request::SaveCardioRecord { id: id.into(), form }))
}

fn problems(core: &mut Core, form: CardioForm) -> Vec<CardioProblem> {
    match core.answer(Request::SaveCardioRecord { id: "bad".into(), form }) {
        Response::CardioProblems(problems) => problems,
        other => panic!("{other:?}"),
    }
}

fn hub(core: &mut Core) -> CardioHub {
    match core.answer(Request::Cardio { offset_minutes: 0 }) {
        Response::Cardio(hub) => hub,
        other => panic!("{other:?}"),
    }
}

fn records(core: &mut Core, before: Option<f64>, limit: u32) -> Vec<CardioCard> {
    match core.answer(Request::CardioRecords { before, limit }) {
        Response::CardioRecords(cards) => cards,
        other => panic!("{other:?}"),
    }
}

fn activities(core: &mut Core) -> Vec<CardioActivityView> {
    match core.answer(Request::CardioActivities) {
        Response::CardioActivities(all) => all,
        other => panic!("{other:?}"),
    }
}

fn values(view: &CardioRecordView) -> Vec<(CardioMetric, f64)> {
    view.metrics.iter().map(|one| (one.metric, (one.value * 1000.0).round() / 1000.0)).collect()
}

const RUN: [(CardioMetric, f64); 3] = [(Duration, 1665.0), (Distance, 5.1), (HeartRate, 152.0)];

#[test]
fn a_run_typed_in_gets_its_pace() {
    let mut core = core();
    let form = CardioForm {
        elapsed: Some(1800.0),
        note: " windy ".into(),
        ..form("cardio:running", &RUN)
    };
    let run = save(&mut core, "r1", form);
    assert_eq!((run.card.name.as_str(), run.card.icon), ("Running", CardioIcon::Run));
    assert_eq!((run.card.seconds, run.card.km), (1665.0, Some(5.1)));
    assert_eq!((run.card.tempo, run.card.source), (Tempo::PerKm, CardioSource::Manual));
    assert_eq!(
        values(&run),
        [(Duration, 1665.0), (Distance, 5.1), (Pace, 326.471), (HeartRate, 152.0)],
        "the speed says the same as the pace"
    );
    assert!((run.card.speed.unwrap() - 11.027).abs() < 0.001);
    assert_eq!((run.elapsed, run.note.as_str()), (Some(1800.0), "windy"));
    assert_eq!((run.route, run.laps.len(), run.deleted), (false, 0, false));
    // The form has what was typed in, and is saved again without a change.
    assert_eq!(run.form.metrics.len(), 3);
    assert_eq!(save(&mut core, "r1", run.form.clone()), run);
    let asked: Vec<_> = run.fields.iter().map(|field| (field.metric, field.required)).collect();
    assert_eq!(asked[..3], [(Duration, true), (Distance, true), (HeartRate, false)]);
    assert_eq!((run.fields[1].least, run.fields[1].most), (0.0, 1000.0));

    core.answer(Request::SetLanguage { language: "zh".into() });
    assert_eq!(records(&mut core, None, 9)[0].name, "跑步");
}

#[test]
fn every_sport_says_how_fast_in_its_own_way() {
    let mut core = core();
    let kilometre = [(Duration, 300.0), (Distance, 1.0)];
    let mut done = |activity: &str| {
        let view = save(&mut core, activity, form(activity, &kilometre));
        (view.card.tempo, view.card.pace, values(&view)[2])
    };
    assert_eq!(done("cardio:cycling"), (Tempo::KmPerHour, Some(300.0), (Speed, 12.0)));
    assert_eq!(done("cardio:rowing"), (Tempo::Per500m, Some(150.0), (Pace, 150.0)));
    assert_eq!(done("cardio:swimming"), (Tempo::Per100m, Some(30.0), (Pace, 30.0)));
    assert_eq!(done("cardio:hiking"), (Tempo::PerKm, Some(300.0), (Pace, 300.0)));
    // A speed that was measured is shown as it is, whatever the tempo.
    let walk = [(Duration, 1800.0), (Speed, 5.4), (Incline, 12.0)];
    let view = save(&mut core, "walk", form("cardio:incline-walking", &walk));
    assert_eq!(values(&view), walk);
    assert_eq!((view.card.km, view.card.pace), (None, None), "never made up");
    let nowhere = [(Duration, 60.0), (Distance, 0.0)];
    let view = save(&mut core, "nowhere", form("cardio:running", &nowhere));
    assert_eq!((view.card.km, view.card.pace), (None, None));
}

#[test]
fn a_record_needs_what_its_activity_asks_for() {
    let mut core = core();
    let missing = |metric| CardioProblem::Missing { metric };
    let range = |metric| CardioProblem::Range { metric };
    let mut problems = |activity: &str, metrics: &[(CardioMetric, f64)]| {
        problems(&mut core, form(activity, metrics))
    };
    assert_eq!(problems("cardio:running", &[]), [missing(Duration), missing(Distance)]);
    assert_eq!(
        problems("cardio:incline-walking", &[(Duration, 60.0), (Speed, 5.0)]),
        [missing(Incline)]
    );
    assert_eq!(
        problems("cardio:cycling", &[(Duration, 60.0), (Distance, 1000.1), (HeartRate, 10.0)]),
        [range(Distance), range(HeartRate)]
    );
    let beats = [(Duration, 60.0), (HeartRate, 160.0), (MaxHeartRate, 150.0)];
    assert_eq!(problems("cardio:boxing", &beats), [CardioProblem::HeartRates]);
    let late = CardioForm {
        at: clock() + HOUR,
        elapsed: Some(10.0),
        note: "x".repeat(501),
        ..form("cardio:boxing", &[(Duration, 60.0)])
    };
    let expected = [CardioProblem::Elapsed, CardioProblem::Note, CardioProblem::Future];
    assert_eq!(self::problems(&mut core, late), expected);
    assert_eq!(hub(&mut core).records, 0);
    for bad in
        [form("cardio:boxing", &[(Duration, 60.0), (Steps, 5.0)]), form("cardio:chess", &RUN)]
    {
        refused(core.answer(Request::SaveCardioRecord { id: "bad".into(), form: bad }));
    }
    let good = form("cardio:running", &RUN);
    refused(core.answer(Request::SaveCardioRecord { id: " ".into(), form: good }));
    refused(core.answer(Request::CardioRecord { id: "nothing".into() }));
}

#[test]
fn a_record_is_corrected_deleted_and_brought_back() {
    let mut core = core();
    save(&mut core, "r1", form("cardio:running", &RUN));
    // It was on the treadmill after all.
    let other = form("cardio:treadmill-running", &[(Duration, 1665.0), (Incline, 1.0)]);
    let fixed = save(&mut core, "r1", other);
    assert_eq!((fixed.card.name.as_str(), fixed.card.km), ("Treadmill run", None));
    // The name is also in the record, for a device that does not know the activity.
    let everything = Request::Export { format: ExportFormat::Json, offset_minutes: 0 };
    let Response::Export(file) = core.answer(everything) else { panic!() };
    assert!(file.text.contains("Treadmill run"), "{}", file.text);
    assert_eq!(hub(&mut core).records, 1);

    let delete = |deleted| Request::DeleteCardioRecord { id: "r1".into(), deleted };
    assert!(recorded(core.answer(delete(true))).deleted);
    let empty = hub(&mut core);
    assert_eq!((empty.records, empty.recent.len(), empty.week.activities), (0, 0, 0));
    assert_eq!((records(&mut core, None, 9).len(), empty.quick[0].last_at), (0, None));
    assert!(!recorded(core.answer(delete(false))).deleted);
    assert_eq!(hub(&mut core).records, 1);
}

#[test]
fn the_first_page_has_what_was_done_lately_and_this_week() {
    // A Wednesday. The week began two days ago.
    let mut core = core();
    let ids = |hub: &CardioHub| hub.quick.iter().map(|one| one.id.clone()).collect::<Vec<_>>();
    let common =
        ["cardio:incline-walking", "cardio:indoor-cycling", "cardio:running", "cardio:rowing"];
    let first = hub(&mut core);
    assert_eq!(ids(&first), common);
    assert_eq!((first.week.activities, first.week.seconds, first.week.km), (0, 0.0, None));

    let midnight = clock() - clock() % DAY;
    let monday = midnight - 2.0 * DAY;
    let minutes = [(Duration, 600.0)];
    for (id, at, form) in [
        ("sunday", monday - 1.0, form("cardio:hiking", &RUN)),
        ("monday", monday, form("cardio:rowing", &[(Duration, 600.0), (Distance, 2.0)])),
        ("later", monday + HOUR, form("cardio:boxing", &minutes)),
        (
            "again",
            monday + 2.0 * HOUR,
            form("cardio:rowing", &[(Duration, 600.0), (Distance, 1.5)]),
        ),
    ] {
        save(&mut core, id, CardioForm { at, ..form });
    }
    let page = hub(&mut core);
    assert_eq!(
        ids(&page),
        ["cardio:rowing", "cardio:boxing", "cardio:hiking", "cardio:incline-walking"]
    );
    assert_eq!(page.quick[0].last_at, Some(monday + 2.0 * HOUR));
    assert_eq!((page.week.activities, page.week.seconds, page.week.km), (3, 1800.0, Some(3.5)));
    let recent: Vec<_> = page.recent.iter().map(|card| card.id.as_str()).collect();
    assert_eq!(recent, ["again", "later", "monday", "sunday"]);
    for number in 0..3 {
        save(&mut core, &format!("more{number}"), form("cardio:boxing", &minutes));
    }
    let page = hub(&mut core);
    assert_eq!((page.recent.len(), page.records), (5, 7));
    // Where the clocks are ten hours behind, Monday has not begun at midnight UTC.
    let Response::Cardio(west) = core.answer(Request::Cardio { offset_minutes: -600 }) else {
        panic!()
    };
    assert_eq!(west.week.activities, 3);
}

#[test]
fn a_new_week_begins_at_midnight_where_the_lifter_is() {
    let mut core = core();
    // Sunday 20:00 in London is Monday 05:00 in Tokyo.
    set_clock(clock() - clock() % DAY + 4.0 * DAY + 20.0 * HOUR);
    let run = form("cardio:running", &RUN);
    save(&mut core, "sunday", CardioForm { at: clock() - 8.0 * HOUR, ..run.clone() });
    save(&mut core, "now", run);
    let mut done = |offset_minutes| match core.answer(Request::Cardio { offset_minutes }) {
        Response::Cardio(hub) => hub.week.activities,
        other => panic!("{other:?}"),
    };
    assert_eq!((done(0), done(540)), (2, 1));
}

#[test]
fn a_speed_that_is_no_longer_asked_for_holds_while_time_and_distance_do() {
    let mut core = core();
    let asks = |optional| CardioActivityForm { required: vec![], optional, ..own("Skating") };
    saved(&mut core, "user-cardio:1", asks(vec![Speed]));
    let skated = form("user-cardio:1", &[(Duration, 3600.0), (Speed, 10.0)]);
    assert_eq!(save(&mut core, "r1", skated).metrics[1].value, 10.0, "as it was typed in");
    // With a distance to ask for, the speed is not in the form any more.
    saved(&mut core, "user-cardio:1", asks(vec![Distance, Speed]));
    let record = recorded(core.answer(Request::CardioRecord { id: "r1".into() }));
    assert_eq!(record.form.metrics.len(), 1);
    let noted = CardioForm { note: "windy".into(), ..record.form.clone() };
    assert_eq!(values(&save(&mut core, "r1", noted)), [(Duration, 3600.0), (Speed, 10.0)]);
    // Another activity does not get it, although the time is the same.
    let boxing = CardioForm { activity: "cardio:boxing".into(), ..record.form.clone() };
    assert_eq!(values(&save(&mut core, "r1", boxing)), [(Duration, 3600.0)]);
    let again = form("user-cardio:1", &[(Duration, 3600.0), (Speed, 10.0)]);
    let again = save(&mut core, "r2", again);
    let mut shorter = again.form;
    shorter.metrics[0].value = 1800.0;
    assert_eq!(values(&save(&mut core, "r2", shorter)), [(Duration, 1800.0)]);
}

#[test]
fn the_weeks_of_cardio_go_from_monday_to_sunday_where_the_lifter_is() {
    let mut core = core();
    let weeks = |core: &mut Core, offset_minutes| match core
        .answer(Request::CardioWeeks { offset_minutes })
    {
        Response::CardioWeeks(weeks) => weeks,
        other => panic!("{other:?}"),
    };
    assert_eq!(weeks(&mut core, 0), []);

    // A Wednesday. The week began two days ago.
    let monday = clock() - clock() % DAY - 2.0 * DAY;
    for (id, at, metrics) in [
        ("long ago", monday - 40.0 * 7.0 * DAY, vec![(Duration, 60.0)]),
        ("two weeks ago", monday - 10.0 * DAY, vec![(Duration, 900.0)]),
        ("sunday", monday - HOUR, vec![(Duration, 600.0), (Distance, 2.0)]),
        ("monday", monday, vec![(Duration, 300.0), (Distance, 1.25)]),
        ("later", monday + HOUR, vec![(Duration, 60.0)]),
        ("deleted", monday + HOUR, vec![(Duration, 60.0)]),
    ] {
        save(&mut core, id, CardioForm { at, ..form("cardio:rowing", &metrics) });
    }
    core.answer(Request::DeleteCardioRecord { id: "deleted".into(), deleted: true });

    let all = weeks(&mut core, 0);
    // As many as the volume page shows, the empty ones too.
    assert_eq!(all.len(), 12);
    assert_eq!(all.iter().filter(|week| week.current).count(), 1);
    let ids =
        |week: &CardioWeekView| week.cards.iter().map(|card| card.id.clone()).collect::<Vec<_>>();
    let sums = |week: &CardioWeekView| (week.total.activities, week.total.seconds, week.total.km);
    let last = &all[11];
    assert!(last.current);
    assert_eq!(
        (ids(last), sums(last)),
        (vec!["later".into(), "monday".into()], (2, 360.0, Some(1.25)))
    );
    assert_eq!((ids(&all[10]), sums(&all[10])), (vec!["sunday".into()], (1, 600.0, Some(2.0))));
    // Without a distance there is none, not zero.
    assert_eq!(sums(&all[9]), (1, 900.0, None));
    assert_eq!(sums(&all[8]), (0, 0.0, None));

    // An hour east, the last hour of Sunday is Monday already.
    let east = weeks(&mut core, 60);
    assert_eq!(sums(&east[11]), (3, 960.0, Some(3.25)));
    assert_eq!((east[11].first, east[11].last), (last.first, last.last));
    assert_eq!(
        core.answer(Request::CardioWeeks { offset_minutes: 99_999 }),
        core.answer(Request::Cardio { offset_minutes: 99_999 })
    );
}

#[test]
fn records_come_in_pages() {
    let mut core = core();
    for number in 0..5 {
        save(&mut core, &format!("r{number}"), form("cardio:boxing", &[(Duration, 60.0)]));
        wait(HOUR);
    }
    let first = records(&mut core, None, 2);
    assert_eq!(first.iter().map(|card| card.id.as_str()).collect::<Vec<_>>(), ["r4", "r3"]);
    let next = records(&mut core, Some(first[1].at), 9);
    assert_eq!(next.iter().map(|card| card.id.as_str()).collect::<Vec<_>>(), ["r2", "r1", "r0"]);
}

fn own(name: &str) -> CardioActivityForm {
    CardioActivityForm {
        name_en: name.into(),
        name_zh: String::new(),
        icon: CardioIcon::Incline,
        gps: true,
        required: vec![Distance],
        optional: vec![Power, Calories],
    }
}

fn saved(core: &mut Core, id: &str, form: CardioActivityForm) -> CardioActivityView {
    match core.answer(Request::SaveCardioActivity { id: id.into(), form }) {
        Response::CardioActivity(view) => view,
        other => panic!("{other:?}"),
    }
}

#[test]
fn an_activity_of_the_lifters_own_is_used_like_any_other() {
    let mut core = core();
    assert_eq!(activities(&mut core).len(), 26);
    let ruck = saved(&mut core, "user-cardio:1", own(" Rucking "));
    assert_eq!((ruck.name.as_str(), ruck.own, ruck.gps), ("Rucking", true, true));
    assert_eq!(ruck.form.required, [Duration, Distance]);
    let all = activities(&mut core);
    assert_eq!((all.len(), all[0].id.as_str(), all[1].own), (27, "user-cardio:1", false));

    let metrics = [(Duration, 3600.0), (Distance, 5.0), (Power, 90.0)];
    save(&mut core, "r1", form("user-cardio:1", &metrics));
    assert_eq!(hub(&mut core).quick[0].id, "user-cardio:1");
    // It no longer asks for the power, and what was measured stays.
    let less = CardioActivityForm { optional: vec![], ..own("Rucking") };
    saved(&mut core, "user-cardio:1", less);
    let record = recorded(core.answer(Request::CardioRecord { id: "r1".into() }));
    assert!(values(&record).contains(&(Power, 90.0)));
    assert_eq!(save(&mut core, "r1", record.form.clone()).metrics, record.metrics);

    // Deleted: it cannot be done again, and its records keep its name.
    let delete = |deleted| Request::DeleteCardioActivity { id: "user-cardio:1".into(), deleted };
    let Response::CardioActivity(gone) = core.answer(delete(true)) else { panic!() };
    assert!(gone.deleted);
    assert_eq!(activities(&mut core).len(), 26);
    assert_ne!(hub(&mut core).quick[0].id, "user-cardio:1");
    assert_eq!(records(&mut core, None, 9)[0].name, "Rucking");
    assert_eq!(save(&mut core, "r1", record.form.clone()).card.name, "Rucking");
    refused(core.answer(Request::SaveCardioRecord { id: "r2".into(), form: record.form }));
    core.answer(delete(false));
    assert_eq!(activities(&mut core).len(), 27);
}

#[test]
fn an_activity_needs_a_name_and_an_id_of_the_lifter() {
    let mut core = core();
    let id = "user-cardio:1";
    let mut problems = |form| match core.answer(Request::SaveCardioActivity { id: id.into(), form })
    {
        Response::CardioActivityProblems(problems) => problems,
        other => panic!("{other:?}"),
    };
    assert_eq!(problems(own(" ")), [CardioActivityProblem::NoName]);
    assert_eq!(problems(own(&"x".repeat(81))), [CardioActivityProblem::Name]);
    for id in ["cardio:running", "user-cardio:", "", "1"] {
        refused(core.answer(Request::SaveCardioActivity { id: id.into(), form: own("Ruck") }));
    }
    for id in ["cardio:running", "user-cardio:9"] {
        refused(core.answer(Request::DeleteCardioActivity { id: id.into(), deleted: true }));
    }
}

#[test]
fn a_record_without_a_route_says_so() {
    let mut core = core();
    save(&mut core, "r1", form("cardio:running", &RUN));
    refused(core.answer(Request::Route { id: "r1".into() }));
    refused(core.answer(Request::RouteMap { id: "r1".into(), zoom: None }));
    refused(core.answer(Request::ExportRoute { id: "r1".into() }));
    refused(core.answer(Request::DeleteRoute { id: "r2".into() }));
    let Response::Routes(routes) = core.answer(Request::Routes) else { panic!() };
    assert_eq!(routes, []);
}
