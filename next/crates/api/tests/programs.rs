//! The programs, starting and ending a run, the first screen and the planned days.

mod common;

use common::*;
use fittin_api::wire::{
    LiftMax, MaxKind, MaxView, Missing, ProgramCard, Request, Response, Settings, Target, Why,
};

/// The key of a question at the end of the first block.
const REVIEW: &str = r#"{"review":{"round":0,"block":0,"lift":"squat"}}"#;

fn card(
    id: &str,
    blocks: u32,
    weeks: u32,
    days_a_week: u32,
    ends: bool,
) -> (String, u32, u32, u32, bool) {
    (id.to_string(), blocks, weeks, days_a_week, ends)
}

fn shape(card: &ProgramCard) -> (String, u32, u32, u32, bool) {
    (card.id.clone(), card.blocks, card.weeks, card.days_a_week, card.ends)
}

#[test]
fn there_are_five_programs_with_their_shape() {
    let mut core = core();
    let found: Vec<_> = programs(&mut core).iter().map(shape).collect();
    assert_eq!(
        found,
        [
            card(POWERBUILDING, 1, 12, 4, true),
            card(GZCLP, 2, 13, 4, false),
            card(JACKED, 1, 6, 4, true),
            card(TSA, 1, 8, 4, true),
            card(SHENSHI, 1, 1, 5, false),
        ]
    );
    for program in programs(&mut core) {
        assert!(!program.name.is_empty() && !program.description.is_empty(), "{program:?}");
    }
}

/// The lifts setup asks for, with their kind.
fn asked(core: &mut fittin_api::Core, program: &str) -> Vec<(String, MaxKind)> {
    let setup = setup(core, program);
    assert_eq!(setup.program.id, program);
    assert!(setup.maxes.iter().all(|max| max.max.is_none()), "nothing is entered yet");
    setup.maxes.into_iter().map(|max| (max.lift, max.kind)).collect()
}

fn lifts(kind: MaxKind, ids: &[&str]) -> Vec<(String, MaxKind)> {
    ids.iter().map(|id| (id.to_string(), kind)).collect()
}

#[test]
fn setup_asks_for_exactly_the_lifts_with_a_max_of_their_own() {
    use MaxKind::{FiveRepMax, OneRepMax, TrainingMax};
    let mut core = core();
    let main = ["squat", "bench", "deadlift", "overhead_press"];
    assert_eq!(asked(&mut core, GZCLP), lifts(FiveRepMax, &main));
    // Its other 15 lifts are shares of these four.
    assert_eq!(asked(&mut core, JACKED), lifts(TrainingMax, &main));
    assert_eq!(asked(&mut core, SHENSHI), []);
    let mut powerbuilding = lifts(TrainingMax, &["squat", "bench", "deadlift"]);
    powerbuilding.extend(lifts(
        OneRepMax,
        &[
            "day1-romanian-deadlift",
            "day1-cable-lateral-raise",
            "day1-abdominal-training",
            "day2-chest-supported-row",
            "day2-incline-dumbbell-press",
            "day2-cable-lateral-raise",
            "day2-cable-pressdown",
            "day3-back-extension",
            "day3-abdominal-training",
            "day4-weighted-pull-up",
            "day4-seated-dumbbell-press",
            "day4-cable-lateral-raise",
            "day4-barbell-curl",
        ],
    ));
    assert_eq!(asked(&mut core, POWERBUILDING), powerbuilding);
    let tsa = asked(&mut core, TSA);
    assert_eq!(tsa.len(), 14);
    assert!(tsa.iter().all(|(_, kind)| *kind == OneRepMax));
    assert_eq!(tsa[..3], lifts(OneRepMax, &["squat", "bench", "deadlift"]));

    let detail = refused(core.answer(Request::Setup { program: "nope".into() }));
    assert!(detail.contains("nope"), "{detail}");
}

#[test]
fn a_run_with_a_wrong_part_starts_nothing() {
    let mut core = core();
    let good = || LiftMax { lift: "squat".into(), max: kg(100.0) };
    let wrong = [
        ("r", "nope", vec![good()]),
        ("r", GZCLP, vec![good(), LiftMax { lift: "curl".into(), max: kg(20.0) }]),
        // A share of the deadlift, not a max of its own.
        ("r", JACKED, vec![LiftMax { lift: "jat-day1-block-pull".into(), max: kg(150.0) }]),
        ("r", GZCLP, vec![good(), LiftMax { lift: "bench".into(), max: kg(f64::NAN) }]),
        ("r", GZCLP, vec![LiftMax { lift: "squat".into(), max: kg(-5.0) }]),
        ("r", GZCLP, vec![LiftMax { lift: "squat".into(), max: kg(1e9) }]),
        ("r", GZCLP, vec![LiftMax { lift: "squat".into(), max: lbs(f64::INFINITY) }]),
        ("", GZCLP, vec![good()]),
    ];
    for (id, program, maxes) in wrong {
        let request =
            Request::StartRun { id: id.into(), program: program.into(), maxes, weights: vec![] };
        let detail = refused(core.answer(request.clone()));
        assert!(!detail.is_empty(), "{request:?}");
        assert_eq!(home(&mut core).run, None, "{request:?}");
    }
    // The id was not used up: it starts the run now.
    let run = start_with(&mut core, "r", GZCLP, &[("squat", 100.0)]);
    assert_eq!((run.id.as_str(), run.program.as_str()), ("r", "GZCLP 4-Day 12-Week"));
    let squat = &run.maxes[0];
    assert_eq!(
        squat,
        &MaxView {
            lift: "squat".into(),
            name: squat.name.clone(),
            kind: MaxKind::FiveRepMax,
            max: Some(kg(100.0)),
            needed: true,
        }
    );
    assert!(run.maxes[1..].iter().all(|max| max.max.is_none()), "{:?}", run.maxes);
}

#[test]
fn the_same_run_asked_twice_is_one_run_and_a_new_one_takes_its_place() {
    let mut core = core();
    let first = start_run(&mut core, "r1", GZCLP, Some(100.0));
    assert_eq!(
        (first.round, first.block, first.week, first.next_day, first.finished),
        (0, 0, 0, Some(0), false)
    );
    assert_eq!((first.blocks, first.weeks, first.days.len()), (2, 12, 4));
    train(&mut core, "w1", 0);
    let after = run(&mut core);
    // Asked again, even with other maxes: nothing changes.
    assert_eq!(start_run(&mut core, "r1", GZCLP, Some(50.0)), after);
    assert_eq!(start_run(&mut core, "r1", JACKED, Some(50.0)), after);

    let second = start_run(&mut core, "r2", JACKED, Some(100.0));
    assert_eq!(second.id, "r2");
    assert_eq!(second.program, "Jacked & Tan 2.0 (TM Periodized)");
    assert_eq!(second.days.iter().map(|day| day.done).collect::<Vec<_>>(), [false; 4]);
    assert_eq!(day(&mut core, 0).name, "Squat & Pull");
    // The workout of the first run stays, with the name of its day.
    let cards = history(&mut core, None, 10);
    assert_eq!(
        cards.iter().map(|card| (&card.id[..], &card.title[..])).collect::<Vec<_>>(),
        [("w1", "Squat Focus")]
    );
    // The first run is not current again by asking for it.
    assert_eq!(start_run(&mut core, "r1", GZCLP, Some(100.0)).id, "r2");
}

#[test]
fn an_ended_run_keeps_its_workouts_and_nothing_is_planned_after_it() {
    let mut core = core();
    start_run(&mut core, "r1", GZCLP, Some(100.0));
    train(&mut core, "w1", 0);
    // Ending a run that is not the current one, or not there, changes nothing.
    let before = home(&mut core);
    assert_eq!(core.answer(Request::EndRun { run: "nope".into() }), Response::Home(before.clone()));
    let Response::Home(ended) = core.answer(Request::EndRun { run: "r1".into() }) else { panic!() };
    assert_eq!(ended.run, None);
    assert_eq!(history(&mut core, None, 10).len(), 1);
    assert_eq!(workout(&mut core, "w1").title, "Squat Focus");
    refused(core.answer(Request::Day { day: 0 }));
    // Ended twice: still no run.
    assert_eq!(core.answer(Request::EndRun { run: "r1".into() }), Response::Home(ended));

    start_run(&mut core, "r2", TSA, Some(100.0));
    let Response::Home(home) = core.answer(Request::EndRun { run: "r1".into() }) else { panic!() };
    assert_eq!(home.run.unwrap().id, "r2", "ending another run leaves the current one");
}

#[test]
fn what_needs_a_run_is_refused_without_one() {
    let mut core = core();
    let requests = [
        Request::Day { day: 0 },
        Request::StartWorkout { id: "w".into(), day: Some(0) },
        Request::Decide { id: "d".into(), proposal: REVIEW.into(), accept: true },
        Request::SetMax { id: "m".into(), lift: "squat".into(), max: kg(100.0) },
    ];
    for request in requests {
        let detail = refused(core.answer(request.clone()));
        assert!(detail.contains("no program"), "{request:?}: {detail}");
    }
    // Nothing was started.
    refused(core.answer(Request::Workout { id: "w".into() }));
    assert_eq!(home(&mut core).open, []);

    // With a run: a day the week does not have.
    start_run(&mut core, "r", GZCLP, Some(100.0));
    for day in [4, 99, u32::MAX] {
        let detail = refused(core.answer(Request::Day { day }));
        assert!(detail.contains("no day"), "{detail}");
        refused(core.answer(Request::StartWorkout { id: "w".into(), day: Some(day) }));
    }
    refused(core.answer(Request::Workout { id: "w".into() }));
    // A max change needs an id.
    let request = Request::SetMax { id: String::new(), lift: "squat".into(), max: kg(100.0) };
    refused(core.answer(request));
    let request = Request::SetMax { id: "m".into(), lift: "squat".into(), max: kg(f64::NAN) };
    refused(core.answer(request));
    assert_eq!(run(&mut core).maxes[0].max, Some(kg(100.0)));
}

#[test]
fn names_come_in_the_language_of_the_settings() {
    let mut core = core();
    start_run(&mut core, "r", GZCLP, Some(100.0));
    let english = (home(&mut core), day(&mut core, 0), programs(&mut core));
    assert_eq!(
        english.0.settings,
        Settings { language: "en".into(), ..settings(fittin_api::WeightUnit::Kg) }
    );
    assert_eq!(english.1.name, "Squat Focus");
    assert_eq!(english.1.slots[0].exercise.name, "Squat");
    assert_eq!(english.0.run.as_ref().unwrap().days[0].exercises[0], "Squat");

    let zh = Settings { language: "zh".into(), ..settings(fittin_api::WeightUnit::Kg) };
    assert_eq!(
        core.answer(Request::SetLanguage { language: "zh".into() }),
        Response::Settings(zh.clone())
    );
    let chinese = (home(&mut core), day(&mut core, 0), programs(&mut core));
    assert_eq!(chinese.0.settings, zh);
    assert_eq!(chinese.1.name, "深蹲主项日");
    assert_eq!(chinese.1.slots[0].exercise.name, "深蹲");
    assert_eq!(chinese.0.run.as_ref().unwrap().days[0].name, "深蹲主项日");
    assert_eq!(chinese.0.run.as_ref().unwrap().days[0].exercises[0], "深蹲");
    // The ids stay; the names of a program differ.
    assert_eq!(chinese.1.slots[0].exercise.id, english.1.slots[0].exercise.id);
    let names =
        |cards: &[ProgramCard]| cards.iter().map(|card| card.name.clone()).collect::<Vec<_>>();
    assert_ne!(names(&chinese.2), names(&english.2));

    for wrong in ["fr", "", "EN", "zh-CN"] {
        refused(core.answer(Request::SetLanguage { language: wrong.into() }));
    }
    assert_eq!(core.answer(Request::Settings), Response::Settings(zh));
    let en = Request::SetLanguage { language: "en".into() };
    assert!(matches!(core.answer(en), Response::Settings(_)));
    assert_eq!(day(&mut core, 0).name, "Squat Focus");
}

/// Every day of the first week of every program plans. Without maxes, no weight rests on
/// a max: what needs one is `Missing`, and what the lifter chooses is `Open`.
#[test]
fn every_day_of_every_program_plans_with_and_without_maxes() {
    for program in ALL {
        let mut with = core();
        let run = start_run(&mut with, "r", program, Some(100.0));
        let mut without = core();
        let bare = start_run(&mut without, "r", program, None);
        assert_eq!(run.days.len(), bare.days.len());
        assert!(bare.maxes.iter().all(|max| max.max.is_none()));
        for card in &run.days {
            let full = day(&mut with, card.day);
            let empty = day(&mut without, card.day);
            assert_eq!((full.day, &full.name, full.done), (card.day, &card.name, false));
            assert_eq!(full.slots.len(), card.exercises.len(), "{program} {}", card.day);
            assert!(!full.slots.is_empty());
            for (with_max, without_max) in
                targets(&full).iter().flatten().zip(targets(&empty).iter().flatten())
            {
                match (with_max, without_max) {
                    (Target::Load(load), Target::Missing { what: Missing::Max }) => assert!(
                        matches!(
                            load.why,
                            Why::PercentOfTrainingMax { .. } | Why::PercentOfOneRepMax { .. }
                        ),
                        "{program}: {load:?}"
                    ),
                    // An RPE alone gives no weight without a one-rep max.
                    (Target::Load(load), Target::Open) => {
                        assert!(matches!(load.why, Why::Rpe { .. }), "{program}: {load:?}")
                    }
                    // A track that starts at a share of a max has no weight yet.
                    (Target::Load(load), Target::Missing { what: Missing::WorkingWeight }) => {
                        assert!(
                            matches!(load.why, Why::PercentOfWorking { .. }),
                            "{program}: {load:?}"
                        )
                    }
                    (with_max, without_max) => assert_eq!(with_max, without_max, "{program}"),
                }
                assert!(
                    !matches!(without_max, Target::Load(load) if load.why != Why::Fixed),
                    "{program}"
                );
            }
        }
    }
}

#[test]
fn a_program_without_maxes_shows_what_is_missing_set_by_set() {
    let mut core = core();
    start_run(&mut core, "r", JACKED, None);
    let first = day(&mut core, 0);
    // Competition squat and block pull rest on maxes not entered.
    assert!(
        targets(&first)[0]
            .iter()
            .chain(&targets(&first)[1])
            .all(|target| *target == Target::Missing { what: Missing::Max })
    );
    let mut core = common::core();
    start_run(&mut core, "r", GZCLP, None);
    let squat = &targets(&day(&mut core, 0))[0];
    assert_eq!(squat, &vec![Target::Missing { what: Missing::WorkingWeight }; 6]);
    let mut core = common::core();
    start_run(&mut core, "r", TSA, None);
    let first = targets(&day(&mut core, 0));
    assert_eq!(first[0], vec![Target::Missing { what: Missing::Max }; 4]);
    assert_eq!(first[2], vec![Target::Open; 3], "close-grip bench at RPE 7");
}

#[test]
fn a_kilogram_program_in_a_pound_gym_is_loaded_with_pound_plates() {
    let mut core = core();
    core.answer(Request::SetUnit { unit: fittin_api::WeightUnit::Lbs });
    start_with(&mut core, "r", TSA, &[("squat", 100.0)]);
    let squat = &day(&mut core, 0).slots[0];
    let sets = of_the_program(squat);
    let loads: Vec<_> = sets
        .iter()
        .map(|set| match &set.target {
            Target::Load(load) => (load.weight, load.exact),
            other => panic!("{other:?}"),
        })
        .collect();
    // 80% of 100 kg is 80 kg, 176.4 lb: 175 lb on the bar. 69 kg is 152.1 lb: 150 lb.
    assert_eq!(
        loads,
        [
            (lbs(175.0), kg(80.0)),
            (lbs(150.0), kg(69.0)),
            (lbs(150.0), kg(69.0)),
            (lbs(150.0), kg(69.0))
        ]
    );
    let Target::Load(top) = &sets[0].target else { panic!() };
    let plates = top.plates.as_ref().unwrap();
    assert_eq!((plates.bar, plates.collar_each, plates.both_sides), (lbs(45.0), lbs(0.0), true));
    let per_side: Vec<_> = plates.per_side.iter().map(|count| (count.plate, count.count)).collect();
    assert_eq!(per_side, [(lbs(35.0), 1), (lbs(25.0), 1), (lbs(5.0), 1)]);
    assert_eq!(top.why, Why::PercentOfOneRepMax { share: 0.8, max: kg(100.0) });
}

#[test]
fn a_day_trained_this_week_is_done_and_the_others_are_not() {
    let mut core = core();
    start_with(&mut core, "r", GZCLP, &[("squat", 100.0)]);
    train(&mut core, "w0", 0);
    train(&mut core, "w2", 2);
    let done: Vec<bool> = (0..4).map(|number| day(&mut core, number).done).collect();
    assert_eq!(done, [true, false, true, false]);
    let cards: Vec<bool> = run(&mut core).days.iter().map(|card| card.done).collect();
    assert_eq!(cards, done);
}

#[test]
fn the_main_lifts_have_a_name_in_each_language() {
    let mut core = core();
    let names = |core: &mut fittin_api::Core| {
        setup(core, GZCLP).maxes.into_iter().map(|max| max.name).collect::<Vec<_>>()
    };
    assert_eq!(names(&mut core), ["Squat", "Bench press", "Deadlift", "Overhead press"]);
    core.answer(Request::SetLanguage { language: "zh".into() });
    assert_eq!(names(&mut core), ["深蹲", "卧推", "硬拉", "推举"]);
}
