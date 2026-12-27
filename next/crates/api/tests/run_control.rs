//! Starting with weights of the lifter's own, stopping, going on, and leaving out a day.

mod common;

use common::forms::page;
use common::*;
use fittin_api::Core;
use fittin_api::wire::{
    DayPlace, LiftMax, Missing, Request, Response, RunView, StoppedRun, Target, TrackWeight, Weight,
};

fn ask(core: &mut Core, request: Request) -> RunView {
    match core.answer(request) {
        Response::Home(home) => home.run.expect("a run"),
        other => panic!("{other:?}"),
    }
}

fn stopped(core: &mut Core, program: &str) -> Option<StoppedRun> {
    page(core, program).stopped
}

fn resume(run: &str) -> Request {
    Request::ResumeRun { run: run.into() }
}

fn skip_day(id: &str, day: u32) -> Request {
    Request::SkipDay { id: id.into(), day }
}

#[test]
fn a_stopped_run_goes_on_where_it_was() {
    let mut core = core();
    start_run(&mut core, "r", GZCLP, Some(100.0));
    // A run that never got to a workout is not worth going on with.
    core.answer(Request::EndRun { run: "r".into() });
    assert_eq!(stopped(&mut core, GZCLP), None);
    ask(&mut core, resume("r"));
    for (id, day) in [("w1", 0), ("w2", 1), ("w3", 2), ("w4", 3), ("w5", 0)] {
        train(&mut core, id, day);
    }
    assert_eq!(stopped(&mut core, GZCLP), None, "it is being run");
    let before = run(&mut core);
    assert_eq!((before.week, before.next_day), (1, Some(1)));

    wait(DAY);
    let started_at = START;
    core.answer(Request::EndRun { run: "r".into() });
    let place = DayPlace { round: 0, block: 0, week: 1, day: 1 };
    let expected = StoppedRun {
        run: "r".into(),
        started_at,
        ended_at: clock(),
        workouts: 5,
        place,
        weeks: before.weeks,
    };
    assert_eq!(stopped(&mut core, GZCLP), Some(expected.clone()));
    assert_eq!(stopped(&mut core, JACKED), None);
    // One started by mistake since does not hide it.
    start_run(&mut core, "mistake", GZCLP, None);
    assert_eq!(stopped(&mut core, GZCLP), None);
    core.answer(Request::EndRun { run: "mistake".into() });
    assert_eq!(stopped(&mut core, GZCLP), Some(expected));

    wait(30.0 * DAY);
    assert_eq!(ask(&mut core, resume("r")), before);
    assert_eq!(ask(&mut core, resume("r")), before);
    assert!(refused(core.answer(resume("nope"))).contains("no run nope"));
}

#[test]
fn only_one_run_goes_on_and_the_other_one_can_be_resumed() {
    let mut core = core();
    start_run(&mut core, "r", GZCLP, Some(100.0));
    train(&mut core, "w1", 0);
    wait(DAY);
    // Starting another program ends the run, as its page says.
    start_run(&mut core, "s", JACKED, Some(100.0));
    let ended = clock();
    assert_eq!(stopped(&mut core, GZCLP).map(|run| run.ended_at), Some(ended));
    train(&mut core, "w2", 0);
    wait(DAY);
    assert_eq!(ask(&mut core, resume("r")).id, "r");
    assert_eq!(stopped(&mut core, JACKED).map(|run| run.ended_at), Some(clock()));
    assert_eq!(stopped(&mut core, GZCLP), None);
    // Going on with the run that goes on changes nothing.
    assert_eq!(ask(&mut core, resume("r")).id, "r");
    // A new start of the same program: the old run stays as it is, and the new one counts.
    wait(DAY);
    start_run(&mut core, "again", GZCLP, Some(90.0));
    train(&mut core, "w3", 0);
    core.answer(Request::EndRun { run: "again".into() });
    assert_eq!(stopped(&mut core, GZCLP).map(|run| run.run).as_deref(), Some("again"));
}

#[test]
fn a_program_that_was_done_to_its_end_is_not_resumed() {
    let dir = TempDir::new("finished-run");
    let lift = || vec![slot("squat", "Squat", "squat", "1x5 50%", vec![])];
    let program = program(
        "short",
        vec![block("only", vec![vec![lift()]], &[])],
        fittin_plan::program::AtEnd::Finish,
    );
    let mut core = core_with(&dir, &program, &[("squat", 100.0)]);
    train(&mut core, "w1", 0);
    assert!(run(&mut core).finished);
    core.answer(Request::EndRun { run: "r".into() });
    assert_eq!(stopped(&mut core, "short"), None);
}

#[test]
fn a_restart_begins_with_the_maxes_the_last_run_ended_with() {
    let mut core = core();
    let maxes = |core: &mut Core| -> Vec<Option<Weight>> {
        setup(core, GZCLP).maxes.into_iter().map(|max| max.max).collect()
    };
    assert_eq!(maxes(&mut core), [None; 4]);
    start_with(&mut core, "r", GZCLP, &[("squat", 100.0), ("bench", 80.0)]);
    let set = Request::SetMax { id: "c1".into(), lift: "squat".into(), max: kg(110.0) };
    ask(&mut core, set);
    assert_eq!(maxes(&mut core), [Some(kg(110.0)), Some(kg(80.0)), None, None]);
    core.answer(Request::EndRun { run: "r".into() });
    assert_eq!(maxes(&mut core), [Some(kg(110.0)), Some(kg(80.0)), None, None]);
    // Another program is asked for its own.
    assert!(setup(&mut core, JACKED).maxes.iter().all(|max| max.max.is_none()));
}

#[test]
fn a_five_rep_max_is_worked_out_from_a_single() {
    let mut core = core();
    let five = |core: &mut Core, max: Weight| core.answer(Request::FiveRepMax { one_rep_max: max });
    // Epley: 140 / (1 + 5 / 30).
    assert_eq!(five(&mut core, kg(140.0)), Response::Weight(kg(120.0)));
    assert_eq!(five(&mut core, lbs(350.0)), Response::Weight(lbs(300.0)));
    core.answer(Request::SetFormula { formula: fittin_api::wire::Formula::Brzycki });
    assert_eq!(five(&mut core, kg(90.0)), Response::Weight(kg(80.0)));
    for wrong in [kg(0.0), kg(-5.0), kg(f64::NAN)] {
        refused(five(&mut core, wrong));
    }
}

#[test]
fn a_day_is_left_out_without_a_record_and_without_a_change_of_weights() {
    let mut core = core();
    start_run(&mut core, "r", GZCLP, Some(100.0));
    let weights = |core: &mut Core| -> Vec<Option<Weight>> {
        page(core, GZCLP).tracks.into_iter().map(|track| track.weight).collect()
    };
    let before = weights(&mut core);
    let now = ask(&mut core, skip_day("c1", 0));
    assert_eq!((now.week, now.next_day, now.days[0].done), (0, Some(1), true));
    // Asked twice it is one day.
    assert_eq!(ask(&mut core, skip_day("c1", 0)).next_day, Some(1));
    assert_eq!(history(&mut core, None, 5), []);
    assert_eq!(weights(&mut core), before);
    for (id, day) in [("c2", 0), ("c3", 4), ("", 1)] {
        refused(core.answer(skip_day(id, day)));
    }
    // The last day that is left out ends the week.
    train(&mut core, "w1", 3);
    ask(&mut core, skip_day("c4", 1));
    let next = ask(&mut core, skip_day("c5", 2));
    assert_eq!((next.week, next.next_day), (1, Some(0)));
    core.answer(Request::EndRun { run: "r".into() });
    assert!(refused(core.answer(skip_day("c6", 0))).contains("no program is being run"));
}

#[test]
fn a_program_that_is_over_has_no_day_to_leave_out() {
    let dir = TempDir::new("skip-finished");
    let lift = || vec![slot("squat", "Squat", "squat", "1x5 50%", vec![])];
    let blocks = vec![block("only", vec![vec![lift(), lift()]], &[])];
    let program = program("short", blocks, fittin_plan::program::AtEnd::Finish);
    let mut core = core_with(&dir, &program, &[("squat", 100.0)]);
    ask(&mut core, skip_day("c1", 1));
    assert!(ask(&mut core, skip_day("c2", 0)).finished);
    for day in [0, 1] {
        refused(core.answer(skip_day("c3", day)));
    }
}

/// The working weight of a track, and the weight of the first work set of a slot that uses
/// it today.
fn working(core: &mut Core, track: &str, at: (u32, usize)) -> (Option<Weight>, Option<Weight>) {
    let view = page(core, GZCLP).tracks.into_iter().find(|one| one.id == track).unwrap();
    let sets = day(core, at.0).slots[at.1].sets.clone();
    let work = sets.into_iter().find(|set| set.role == fittin_api::wire::Role::Work).unwrap();
    let today = match work.target {
        Target::Load(load) => Some(load.weight),
        Target::Missing { what: Missing::WorkingWeight } => None,
        other => panic!("{other:?}"),
    };
    (view.weight, today)
}

#[test]
fn the_lifter_chooses_the_first_weights_and_changes_one_later() {
    let mut core = core();
    let weights = vec![
        TrackWeight { track: "day1-squat".into(), weight: kg(90.0) },
        TrackWeight { track: "day1-barbell-row".into(), weight: kg(52.5) },
    ];
    let maxes = vec![LiftMax { lift: "squat".into(), max: kg(100.0) }];
    let preview = Request::StartPreview {
        program: GZCLP.into(),
        maxes: maxes.clone(),
        weights: weights.clone(),
    };
    let start = Request::StartRun {
        id: "r".into(),
        program: GZCLP.into(),
        maxes,
        weights: weights.clone(),
    };
    let Response::StartPreview(preview) = core.answer(preview) else { panic!() };
    ask(&mut core, start);
    assert_eq!(preview[0], day(&mut core, 0));
    // In place of 85 % of the max, and where the program only asks.
    assert_eq!(working(&mut core, "day1-squat", (0, 0)), (Some(kg(90.0)), Some(kg(90.0))));
    let row = working(&mut core, "day1-barbell-row", (0, 1));
    assert_eq!(row, (Some(kg(52.5)), Some(kg(52.5))));
    assert_eq!(working(&mut core, "day2-bench", (1, 0)), (None, None));
    let track = page(&mut core, GZCLP).tracks.remove(0);
    assert_eq!((track.id.as_str(), track.stage.as_deref()), ("day1-squat", Some("t1-3x5")));

    let set = |id: &str, track: &str, weight: Weight| Request::SetWorking {
        id: id.into(),
        track: track.into(),
        weight,
    };
    ask(&mut core, set("c1", "day2-bench", kg(70.0)));
    assert_eq!(working(&mut core, "day2-bench", (1, 0)), (Some(kg(70.0)), Some(kg(70.0))));
    assert!(refused(core.answer(set("c2", "nope", kg(70.0)))).contains("no track nope"));
    refused(core.answer(set("c3", "day2-bench", kg(-1.0))));

    // Nothing starts with a wrong weight.
    for wrong in [
        TrackWeight { track: "nope".into(), weight: kg(60.0) },
        TrackWeight { track: "day1-squat".into(), weight: kg(f64::NAN) },
    ] {
        let request = Request::StartRun {
            id: "s".into(),
            program: GZCLP.into(),
            maxes: vec![],
            weights: vec![wrong],
        };
        refused(core.answer(request));
    }
    assert_eq!(run(&mut core).id, "r");
    // A program that is not being run has no weights yet.
    assert!(page(&mut core, JACKED).tracks.iter().all(|track| track.weight.is_none()));
    assert!(page(&mut core, JACKED).tracks.iter().all(|track| track.stage.is_none()));
}

#[test]
fn the_max_of_a_lift_that_is_not_there_is_refused() {
    let mut core = core();
    start_run(&mut core, "r", GZCLP, Some(100.0));
    let set =
        |id: &str, lift: &str| Request::SetMax { id: id.into(), lift: lift.into(), max: kg(120.0) };
    let detail = refused(core.answer(set("c1", "curl")));
    assert!(detail.contains("curl has no max of its own"), "{detail}");
    let run = ask(&mut core, set("c2", "bench"));
    let bench = run.maxes.iter().find(|max| max.lift == "bench").unwrap();
    assert_eq!(bench.max, Some(kg(120.0)));
    // Sent again after something else was chosen since: it is done already.
    let later = Request::SetMax { id: "c3".into(), lift: "bench".into(), max: kg(125.0) };
    ask(&mut core, later);
    let run = ask(&mut core, set("c2", "bench"));
    let bench = run.maxes.iter().find(|max| max.lift == "bench").unwrap();
    assert_eq!(bench.max, Some(kg(125.0)));
}
