//! The lists of workouts, putting one away, the exercises to pick from, and the weights a
//! gym can make.

mod common;

use common::*;
use fittin_api::Core;
use fittin_api::wire::{
    CardLine, Change, DoneSet, ExerciseName, Loaded, Pick, PlateCount, Request, Response, Status,
    Weight, WeightUnit, WorkoutCard,
};

fn done(weight: f64, reps: u32) -> DoneSet {
    DoneSet { weight: Some(kg(weight)), reps, rpe: None }
}

fn ids(cards: &[WorkoutCard]) -> Vec<&str> {
    cards.iter().map(|card| card.id.as_str()).collect()
}

/// A GZCLP run with its first three days trained, a day apart: `w0`, `w1`, `w2`.
fn three_days() -> Core {
    let mut core = core();
    start_with(&mut core, "r", GZCLP, &[("squat", 100.0), ("bench", 100.0), ("deadlift", 100.0)]);
    for day in 0..3 {
        train(&mut core, &format!("w{day}"), day);
    }
    core
}

#[test]
fn history_is_newest_first_in_pages() {
    let mut core = three_days();
    let all = history(&mut core, None, 10);
    assert_eq!(ids(&all), ["w2", "w1", "w0"]);
    assert_eq!(
        all.iter().map(|card| card.started_at).collect::<Vec<_>>(),
        [START + 3.0 * DAY, START + 2.0 * DAY, START + DAY]
    );
    assert!(
        all.iter().all(
            |card| card.status == Status::Finished && card.finished_at == Some(card.started_at)
        )
    );
    assert_eq!(
        all.iter().map(|card| card.title.as_str()).collect::<Vec<_>>(),
        ["Deadlift Focus", "Bench Focus", "Squat Focus"]
    );
    assert_eq!(ids(&history(&mut core, None, 2)), ["w2", "w1"]);
    assert_eq!(ids(&history(&mut core, Some(all[1].started_at), 10)), ["w0"]);
    assert_eq!(ids(&history(&mut core, Some(all[1].started_at + 1.0), 1)), ["w1"]);
    assert_eq!(ids(&history(&mut core, Some(START), 10)), Vec::<&str>::new());
    assert_eq!(history(&mut core, None, 0), []);
    assert_eq!(ids(&history(&mut core, None, u32::MAX)), ["w2", "w1", "w0"]);

    // An open workout is on the first screen, not in the history.
    wait(DAY);
    start_workout(&mut core, "open1", None);
    wait(HOUR);
    start_workout(&mut core, "open2", Some(3));
    assert_eq!(history(&mut core, None, 10).len(), 3);
    let open = home(&mut core).open;
    assert_eq!(ids(&open), ["open2", "open1"]);
    assert_eq!(
        (open[0].status, open[0].finished_at, open[0].title.as_str()),
        (Status::Open, None, "Press Focus")
    );
}

#[test]
fn a_card_says_how_many_work_sets_were_done_and_the_best_one() {
    let mut core = core();
    start_with(&mut core, "r", GZCLP, &[("squat", 100.0)]);
    let started = start_workout(&mut core, "w", Some(0));
    let squat: Vec<String> = started.entries[0].sets.iter().map(|set| set.id.clone()).collect();
    let changes = vec![
        // A warm-up heavier than every work set is not the best set.
        Change::Record { set: squat[0].clone(), done: done(100.0, 1) },
        Change::Record { set: squat[3].clone(), done: done(85.0, 5) },
        Change::Record { set: squat[4].clone(), done: done(85.0, 6) },
        Change::Record { set: "e2s4".into(), done: DoneSet { weight: None, reps: 10, rpe: None } },
        Change::Skip { entry: "e4".into(), skipped: true },
        Change::Finish,
    ];
    send(&mut core, "w", "c1", changes);
    let card = &history(&mut core, None, 1)[0];
    let line = |name: &str, tier: &str, sets_done, sets, best, e1rm| CardLine {
        name: name.into(),
        tier: Some(tier.into()),
        sets_done,
        sets,
        best,
        e1rm,
    };
    assert_eq!(
        card.lines,
        [
            // 85 kg for 6 is about 102 kg for 1 (Epley); a set without a weight says nothing.
            line("Squat", "T1", 2, 3, Some(done(85.0, 6)), Some(kg(102.0))),
            line(
                "Barbell Row",
                "T2",
                1,
                3,
                Some(DoneSet { weight: None, reps: 10, rpe: None }),
                None
            ),
            line("Lat Pulldowns", "T2", 0, 3, None, None),
        ]
    );
}

#[test]
fn a_workout_put_away_leaves_the_history_and_the_program_and_comes_back() {
    let mut core = three_days();
    let before = run(&mut core);
    assert_eq!(
        before.days.iter().map(|day| day.done).collect::<Vec<_>>(),
        [true, true, true, false]
    );
    assert_eq!(discarded(&mut core), []);

    wait(HOUR);
    let at = clock();
    let view = send(&mut core, "w1", "away", vec![Change::Discard]);
    assert_eq!((view.status, view.discarded_at), (Status::Discarded, Some(at)));
    assert_eq!(ids(&history(&mut core, None, 10)), ["w2", "w0"]);
    let away = discarded(&mut core);
    assert_eq!(ids(&away), ["w1"]);
    assert_eq!(
        (away[0].status, away[0].discarded_at, away[0].title.as_str()),
        (Status::Discarded, Some(at), "Bench Focus")
    );
    // The bench day is to do again.
    let now = run(&mut core);
    assert_eq!(now.days.iter().map(|day| day.done).collect::<Vec<_>>(), [true, false, true, false]);
    assert_eq!(now.next_day, Some(1));
    assert!(!day(&mut core, 1).done);

    send(&mut core, "w0", "away", vec![Change::Discard]);
    send(&mut core, "w2", "away", vec![Change::Discard]);
    assert_eq!(ids(&discarded(&mut core)), ["w2", "w1", "w0"]);
    assert_eq!(history(&mut core, None, 10), []);
    assert_eq!(run(&mut core).next_day, Some(0));

    for id in ["w0", "w1", "w2"] {
        send(&mut core, id, "back", vec![Change::Restore]);
    }
    assert_eq!(discarded(&mut core), []);
    assert_eq!(ids(&history(&mut core, None, 10)), ["w2", "w1", "w0"]);
    assert_eq!(run(&mut core), before);
    // An open workout put away is no longer on the first screen.
    start_workout(&mut core, "open", None);
    send(&mut core, "open", "away", vec![Change::Discard]);
    assert_eq!(home(&mut core).open, []);
    assert_eq!(ids(&discarded(&mut core)), ["open"]);
}

fn exercises(core: &mut Core, search: &str) -> Vec<ExerciseName> {
    match core.answer(Request::Exercises { search: search.into() }) {
        Response::Exercises(found) => found,
        other => panic!("{other:?}"),
    }
}

fn names(found: &[ExerciseName]) -> Vec<&str> {
    found.iter().map(|exercise| exercise.name.as_str()).collect()
}

#[test]
fn exercises_are_found_by_a_part_of_their_name_once_each() {
    let mut core = core();
    let all = exercises(&mut core, "");
    let mut ids: Vec<&str> = all.iter().map(|exercise| exercise.id.as_str()).collect();
    let count = ids.len();
    ids.sort();
    ids.dedup();
    assert_eq!(ids.len(), count, "no exercise twice");
    assert!(count > 60, "{count}");
    let lower: Vec<String> = all.iter().map(|exercise| exercise.name.to_lowercase()).collect();
    assert!(lower.windows(2).all(|two| two[0] <= two[1]), "by name");

    let squats = exercises(&mut core, "  SQUAT ");
    assert!(
        names(&squats).contains(&"Competition Squat") && names(&squats).contains(&"High-Bar Squat"),
        "{squats:?}"
    );
    assert!(
        squats.iter().all(|exercise| exercise.name.to_lowercase().contains("squat")
            || exercise.id.contains("squat"))
    );
    // By a part of the id too.
    let by_id = exercises(&mut core, "db_");
    assert!(by_id.iter().any(|exercise| exercise.id == "incline_db_bench"), "{by_id:?}");
    assert_eq!(exercises(&mut core, "no such thing"), []);

    core.answer(Request::SetLanguage { language: "zh".into() });
    let chinese = exercises(&mut core, "深蹲");
    assert!(
        names(&chinese).contains(&"深蹲") && names(&chinese).contains(&"比赛深蹲"),
        "{chinese:?}"
    );
    assert!(
        chinese
            .iter()
            .all(|exercise| exercise.name.contains("深蹲") || exercise.id.contains("深蹲"))
    );
    core.answer(Request::SetLanguage { language: "en".into() });

    // An exercise the lifter added counts once its workout is finished.
    let carry = ExerciseName { id: "zercher_carry".into(), name: "Zercher Carry".into() };
    start_workout(&mut core, "w", None);
    let add = Change::AddEntry { entry: "x".into(), after: None, exercise: carry.clone() };
    send(&mut core, "w", "c1", vec![add]);
    assert_eq!(exercises(&mut core, "zercher"), []);
    send(&mut core, "w", "c2", vec![Change::Finish]);
    assert_eq!(exercises(&mut core, "zercher"), std::slice::from_ref(&carry));
    assert_eq!(exercises(&mut core, "carry"), [carry]);
    // A name the lifter gave an exercise of a program does not make it twice.
    start_workout(&mut core, "w2", None);
    let own = ExerciseName { id: "squat".into(), name: "My Squat".into() };
    let add = Change::AddEntry { entry: "x".into(), after: None, exercise: own };
    send(&mut core, "w2", "c1", vec![add, Change::Finish]);
    let squat: Vec<_> =
        exercises(&mut core, "").into_iter().filter(|exercise| exercise.id == "squat").collect();
    assert_eq!(squat.len(), 1);
}

fn load(core: &mut Core, exercise: &str, wanted: Weight, pick: Pick) -> Loaded {
    match core.answer(Request::Load { exercise: exercise.into(), wanted, pick }) {
        Response::Loaded(loaded) => loaded,
        other => panic!("{other:?}"),
    }
}

fn per_side(loaded: &Loaded) -> Vec<(f64, u32)> {
    let plates = loaded.plates.as_ref().unwrap();
    plates.per_side.iter().map(|PlateCount { plate, count }| (plate.value, *count)).collect()
}

#[test]
fn a_barbell_is_loaded_with_plates_and_the_rest_in_steps() {
    let mut core = core();
    let nearest = load(&mut core, "squat", kg(101.3), Pick::Nearest);
    assert_eq!(nearest.weight, Some(kg(102.5)));
    assert_eq!(per_side(&nearest), [(25.0, 1), (15.0, 1), (1.25, 1)]);
    let plates = nearest.plates.as_ref().unwrap();
    assert_eq!((plates.bar, plates.collar_each, plates.both_sides), (kg(20.0), kg(0.0), true));
    assert_eq!(load(&mut core, "squat", kg(101.3), Pick::Heavier).weight, Some(kg(102.5)));
    let lighter = load(&mut core, "squat", kg(101.3), Pick::Lighter);
    assert_eq!((lighter.weight, per_side(&lighter)), (Some(kg(100.0)), vec![(25.0, 1), (15.0, 1)]));
    // From a weight the rack makes: the next step either way.
    assert_eq!(load(&mut core, "bench_press", kg(100.0), Pick::Heavier).weight, Some(kg(102.5)));
    assert_eq!(load(&mut core, "bench_press", kg(100.0), Pick::Lighter).weight, Some(kg(97.5)));
    assert_eq!(load(&mut core, "bench_press", kg(100.0), Pick::Nearest).weight, Some(kg(100.0)));
    // Nothing is lighter than the empty bar, and nothing heavier than every plate on it.
    assert_eq!(
        load(&mut core, "deadlift", kg(20.0), Pick::Lighter),
        Loaded { weight: None, plates: None }
    );
    assert_eq!(load(&mut core, "deadlift", kg(10.0), Pick::Nearest).weight, Some(kg(20.0)));
    assert_eq!(per_side(&load(&mut core, "deadlift", kg(10.0), Pick::Nearest)), []);
    assert_eq!(
        load(&mut core, "deadlift", kg(700.0), Pick::Heavier),
        Loaded { weight: None, plates: None }
    );
    assert_eq!(load(&mut core, "deadlift", kg(700.0), Pick::Nearest).weight, Some(kg(627.5)));

    // A machine: whole kilograms, no plates.
    let raise =
        |core: &mut Core, wanted: f64, pick: Pick| load(core, "leg_press", kg(wanted), pick);
    assert_eq!(
        raise(&mut core, 10.4, Pick::Nearest),
        Loaded { weight: Some(kg(10.0)), plates: None }
    );
    assert_eq!(
        raise(&mut core, 10.4, Pick::Heavier),
        Loaded { weight: Some(kg(11.0)), plates: None }
    );
    assert_eq!(
        raise(&mut core, 10.4, Pick::Lighter),
        Loaded { weight: Some(kg(10.0)), plates: None }
    );
    assert_eq!(
        raise(&mut core, 10.0, Pick::Lighter),
        Loaded { weight: Some(kg(9.0)), plates: None }
    );
    assert_eq!(raise(&mut core, 0.0, Pick::Lighter), Loaded { weight: None, plates: None });
    // Dumbbells: the ones there are, up to the heaviest.
    let dumbbell = |core: &mut Core, wanted: f64, pick: Pick| {
        load(core, "incline_db_bench", kg(wanted), pick).weight
    };
    assert_eq!(dumbbell(&mut core, 23.6, Pick::Nearest), Some(kg(22.5)));
    assert_eq!(dumbbell(&mut core, 22.5, Pick::Heavier), Some(kg(25.0)));
    assert_eq!(dumbbell(&mut core, 10.0, Pick::Lighter), Some(kg(9.0)));
    assert_eq!(dumbbell(&mut core, 100.0, Pick::Heavier), None);
    // Bodyweight work is not rounded at all.
    assert_eq!(
        load(&mut core, "pull_up", kg(7.3), Pick::Heavier),
        Loaded { weight: Some(kg(7.3)), plates: None }
    );

    // In a pound gym: a 45 lb bar, and 2.5 lb steps.
    core.answer(Request::SetUnit { unit: WeightUnit::Lbs });
    let bar = load(&mut core, "squat", lbs(224.0), Pick::Nearest);
    assert_eq!((bar.weight, per_side(&bar)), (Some(lbs(225.0)), vec![(45.0, 2)]));
    assert_eq!(bar.plates.as_ref().unwrap().bar, lbs(45.0));
    // A weight in kilograms is made with pound plates: 100 kg is 220.5 lb, 220 lb.
    assert_eq!(load(&mut core, "squat", kg(100.0), Pick::Nearest).weight, Some(lbs(220.0)));
    assert_eq!(load(&mut core, "lateral_raises", lbs(12.0), Pick::Nearest).weight, Some(lbs(12.5)));
    assert_eq!(load(&mut core, "lateral_raises", lbs(12.0), Pick::Lighter).weight, Some(lbs(10.0)));

    for wanted in [kg(f64::NAN), kg(-1.0), kg(1e9), lbs(f64::INFINITY)] {
        refused(core.answer(Request::Load {
            exercise: "squat".into(),
            wanted,
            pick: Pick::Nearest,
        }));
        refused(core.answer(Request::Load {
            exercise: "lateral_raises".into(),
            wanted,
            pick: Pick::Nearest,
        }));
        // Also where nothing is rounded: a number that is not a weight is not sent back.
        refused(core.answer(Request::Load {
            exercise: "pull_up".into(),
            wanted,
            pick: Pick::Nearest,
        }));
    }
}
