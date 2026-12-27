//! Training without a plan: what each exercise starts with, and that no program moves.

mod common;

use common::*;
use fittin_api::Core;
use fittin_api::wire::{
    Change, DoneSet, ExerciseName, FreeExercise, FreeSuggestion, Reps, Request, Response, Weight,
    WorkoutView,
};

fn name(id: &str) -> ExerciseName {
    ExerciseName { id: id.into(), name: id.into() }
}

fn suggested(core: &mut Core, ids: &[&str]) -> Vec<FreeSuggestion> {
    let exercises = ids.iter().map(|id| name(id)).collect();
    match core.answer(Request::FreeSuggestions { exercises }) {
        Response::FreeSuggestions(found) => found,
        other => panic!("{other:?}"),
    }
}

fn work(id: &str, sets: u32, reps: u32, weight: Option<Weight>) -> FreeExercise {
    FreeExercise { exercise: name(id), sets, reps, weight }
}

fn start(core: &mut Core, id: &str, exercises: Vec<FreeExercise>) -> WorkoutView {
    match core.answer(Request::StartFree { id: id.into(), exercises }) {
        Response::Workout(view) => view,
        other => panic!("{other:?}"),
    }
}

fn change(core: &mut Core, workout: &str, id: &str, changes: Vec<Change>) -> WorkoutView {
    let request = Request::Command { workout: workout.into(), id: id.into(), changes };
    match core.answer(request) {
        Response::Workout(view) => view,
        other => panic!("{other:?}"),
    }
}

/// A finished workout with these sets of one exercise.
fn trained(core: &mut Core, id: &str, exercise: &str, sets: &[(f64, u32)]) {
    let view = start(core, id, vec![work(exercise, sets.len() as u32, 5, None)]);
    let done = view.entries[0].sets.iter().zip(sets);
    let mut changes: Vec<_> = done
        .map(|(set, &(weight, reps))| Change::Record {
            set: set.id.clone(),
            done: DoneSet { weight: Some(kg(weight)), reps, rpe: None },
        })
        .collect();
    changes.push(Change::Finish);
    change(core, id, "done", changes);
    wait(DAY);
}

#[test]
fn an_exercise_that_was_never_done_starts_with_three_sets_of_twelve_and_no_weight() {
    let mut core = core();
    let found = suggested(&mut core, &["bench_press", "plank"]);
    assert_eq!((found[0].work.sets, found[0].work.reps, found[0].work.weight), (3, 12, None));
    assert_eq!((found[0].timed, found[0].last_time.len(), found[0].last_time_at), (false, 0, None));
    assert_eq!(found[0].work.exercise.name, "Bench Press");
    // A plank is held.
    assert_eq!((found[1].timed, found[1].work.sets, found[1].work.reps), (true, 3, 30));
}

#[test]
fn an_exercise_starts_like_last_time() {
    let mut core = core();
    trained(&mut core, "old", "squat", &[(50.0, 5); 5]);
    trained(&mut core, "new", "squat", &[(100.0, 3), (80.0, 8), (80.0, 7)]);
    trained(&mut core, "rising", "bench_press", &[(60.0, 8), (65.0, 7), (70.0, 6)]);
    let found = suggested(&mut core, &["squat", "bench_press"]);
    // As many sets, with the weight most of them had.
    assert_eq!(
        found[0].work,
        FreeExercise {
            exercise: found[0].work.exercise.clone(),
            ..work("squat", 3, 8, Some(kg(80.0)))
        }
    );
    assert_eq!(found[0].last_time.len(), 3);
    assert_eq!(found[0].last_time_at, Some(START + DAY));
    // Every weight once: the lightest.
    assert_eq!((found[1].work.reps, found[1].work.weight), (8, Some(kg(60.0))));
}

#[test]
fn a_free_workout_has_the_sets_that_were_chosen_and_moves_no_program() {
    let mut core = core();
    let before = start_run(&mut core, "run", GZCLP, Some(100.0));
    let view = start(
        &mut core,
        "free",
        vec![work("bench_press", 4, 6, Some(kg(62.5))), work("plank", 2, 45, None)],
    );
    assert_eq!(view.title, "");
    let bench = &view.entries[0];
    assert_eq!((bench.sets.len(), bench.planned, bench.rest_seconds), (4, false, Some(90)));
    assert!(bench.sets.iter().all(|set| {
        set.aim_weight == Some(kg(62.5)) && set.aim_reps == Some(6) && set.plates.is_some()
    }));
    let held = view.entries[1].sets[0].planned.as_ref().unwrap();
    assert_eq!(held.reps, Reps::Seconds { seconds: 45 });
    let set = bench.sets[0].id.clone();
    let done = DoneSet { weight: Some(kg(62.5)), reps: 6, rpe: None };
    change(&mut core, "free", "c", vec![Change::Record { set, done }, Change::Finish]);
    assert_eq!(run(&mut core), before);
}

#[test]
fn asked_twice_it_starts_one_workout() {
    let mut core = core();
    let first = start(&mut core, "free", vec![work("squat", 2, 5, None)]);
    let again = start(&mut core, "free", vec![work("deadlift", 1, 5, None)]);
    assert_eq!(first, again);
    assert_eq!(home(&mut core).open.len(), 1);
}

#[test]
fn numbers_no_workout_has_are_refused() {
    let mut core = core();
    let mut ask = |one: FreeExercise| {
        refused(core.answer(Request::StartFree { id: "w".into(), exercises: vec![one] }))
    };
    assert!(ask(work("squat", 0, 5, None)).contains("sets"));
    assert!(ask(work("squat", 5000, 5, None)).contains("sets"));
    assert!(ask(work("squat", 3, 0, None)).contains("reps"));
    assert!(ask(work("squat", 3, 3601, None)).contains("reps"));
    ask(work("squat", 3, 5, Some(kg(-1.0))));
    assert!(home(&mut core).open.is_empty());
}

#[test]
fn a_workout_has_at_most_100_exercises() {
    let mut core = core();
    let many = |count: usize| vec![work("squat", 1, 5, None); count];
    for count in [101, 102] {
        let request = Request::StartFree { id: "w".into(), exercises: many(count) };
        assert!(refused(core.answer(request)).contains("at most 100 exercises"));
    }
    assert_eq!(start(&mut core, "w", many(100)).entries.len(), 100);
}
