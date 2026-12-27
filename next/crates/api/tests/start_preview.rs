//! The first week of a program before it is started (`Request::StartPreview`).

mod common;

use common::*;
use fittin_api::Core;
use fittin_api::wire::{LiftMax, Missing, PlannedDay, Request, Response, Target};

fn maxes(of: &[(&str, f64)]) -> Vec<LiftMax> {
    of.iter().map(|(lift, max)| LiftMax { lift: lift.to_string(), max: kg(*max) }).collect()
}

fn preview(core: &mut Core, program: &str, maxes: Vec<LiftMax>) -> Vec<PlannedDay> {
    match core.answer(Request::StartPreview { program: program.into(), maxes, weights: vec![] }) {
        Response::StartPreview(days) => days,
        other => panic!("{other:?}"),
    }
}

/// The days of the current week as the run suggests them.
fn week(core: &mut Core) -> Vec<PlannedDay> {
    let days = run(core).days.len() as u32;
    (0..days).map(|at| day(core, at)).collect()
}

#[test]
fn the_preview_is_the_first_week_of_the_run_that_is_then_started() {
    for program in ALL {
        let mut core = core();
        // Something lifted before, for "last time".
        start_run(&mut core, "old", program, Some(80.0));
        train(&mut core, "w", 0);
        wait(DAY);
        let asked = setup(&mut core, program).maxes;
        let given: Vec<LiftMax> = asked
            .iter()
            .enumerate()
            .map(|(at, max)| LiftMax { lift: max.lift.clone(), max: kg(100.0 + 7.5 * at as f64) })
            .collect();
        for (id, maxes) in [("all", given.clone()), ("one", given[..given.len().min(1)].to_vec())] {
            let before = (core.answer(Request::Home), history(&mut core, None, 9));
            let shown = preview(&mut core, program, maxes.clone());
            // Nothing is saved: the old run is still the current one, with its day done.
            assert_eq!((core.answer(Request::Home), history(&mut core, None, 9)), before);
            let request = Request::StartRun {
                id: id.into(),
                program: program.into(),
                maxes,
                weights: vec![],
            };
            assert!(matches!(core.answer(request), Response::Home(_)));
            assert_eq!(shown, week(&mut core), "{program} {id}");
            assert!(shown.len() >= 4 && shown.iter().all(|day| !day.done));
        }
    }
}

#[test]
fn a_preview_writes_nothing_to_the_database() {
    let dir = TempDir::new("preview");
    set_clock(START);
    let path = dir.file("fittin.db");
    let mut core = Core::open(&path, clock).unwrap();
    // What other connections see changes with every write.
    let watch = fittin_store::Store::open(&path).unwrap();
    preview(&mut core, GZCLP, maxes(&[("squat", 100.0)]));
    assert_eq!(watch.newest_program_version(GZCLP).unwrap(), None);
    assert_eq!(watch.active_run_id().unwrap(), None);
    start_with(&mut core, "r", GZCLP, &[]);
    assert_eq!(watch.newest_program_version(GZCLP).unwrap(), Some(1));
}

#[test]
fn a_missing_max_asks_for_a_weight_and_a_wrong_one_is_refused_as_at_a_start() {
    let mut core = core();
    let work = |day: &PlannedDay| day.slots[0].sets[3].target.clone();
    let days = preview(&mut core, GZCLP, maxes(&[("squat", 100.0)]));
    let Target::Load(load) = work(&days[0]) else { panic!("{days:?}") };
    assert_eq!(load.weight, kg(85.0));
    assert!(matches!(
        work(&days[1]),
        Target::Missing { what: Missing::Max | Missing::WorkingWeight }
    ));

    for (program, maxes) in [
        ("nope", vec![]),
        (GZCLP, maxes(&[("nope", 100.0)])),
        (GZCLP, vec![LiftMax { lift: "squat".into(), max: kg(-1.0) }]),
    ] {
        let start = Request::StartRun {
            id: "r".into(),
            program: program.into(),
            maxes: maxes.clone(),
            weights: vec![],
        };
        let start = refused(core.answer(start));
        let shown =
            core.answer(Request::StartPreview { program: program.into(), maxes, weights: vec![] });
        assert_eq!(refused(shown), start);
    }
}
