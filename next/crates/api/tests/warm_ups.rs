//! Warm-up sets for lifts with a bar, where the program has none.

mod common;

use common::*;
use fittin_api::Core;
use fittin_api::wire::{
    Change, ExerciseView, PlannedSlot, Reps, Request, Response, Role, Target, Why, WorkoutView,
};
use fittin_plan::program::{AtEnd, Program, Slot};

/// One day of these exercises at 80 % of a training max.
fn program_of(exercises: &[(&str, &str)]) -> Program {
    let slots: Vec<Slot> =
        exercises.iter().map(|(id, sets)| slot(id, id, "squat", sets, vec![])).collect();
    program("p", vec![block("b", vec![vec![slots]], &[])], AtEnd::Repeat)
}

fn warm_ups(slot: &PlannedSlot) -> Vec<(f64, u32)> {
    let sets = slot.sets.iter().filter(|set| set.role == Role::Warmup);
    sets.map(|set| {
        let Reps::Fixed { reps } = set.reps else { panic!("{set:?}") };
        (weight_for(set).value, reps)
    })
    .collect()
}

fn today(core: &mut Core) -> Vec<Vec<(f64, u32)>> {
    day(core, 0).slots.iter().map(warm_ups).collect()
}

const FOR_80: [(f64, u32); 4] = [(20.0, 10), (32.5, 5), (47.5, 3), (65.0, 2)];

#[test]
fn a_lift_with_a_bar_gets_them_and_the_program_goes_before() {
    let dir = TempDir::new("warm-ups");
    let program = program_of(&[
        ("squat", "3x5 80%"),
        ("bench_press", "wu 1x5 50%, 3x5 80%"),
        ("deadlift", "3x5 80%"),
        ("seated_dumbbell_press", "3x5 40%"),
        ("barbell_row", "3x5"),
        ("barbell_curl", "3x30s 30%"),
    ]);
    let mut core = core_with(&dir, &program, &[("squat", 100.0)]);
    let found = today(&mut core);
    assert_eq!(found[0], FOR_80);
    // Its own warm-up stays the only one. A bar with a hinge starts with plates on it.
    assert_eq!(found[1].len(), 1);
    assert_eq!(found[2], FOR_80[1..]);
    // Dumbbells, a weight the lifter chooses, and a time.
    assert_eq!(found[3..], [vec![], vec![], vec![]]);
    let first = &day(&mut core, 0).slots[0];
    // Optional: a day without them is a whole day.
    let optional: Vec<bool> = first.sets.iter().map(|set| set.optional).collect();
    assert_eq!(optional, [true, true, true, true, false, false, false]);
    let Target::Load(bar) = &first.sets[0].target else { panic!() };
    assert_eq!((&bar.why, bar.plates.as_ref().unwrap().per_side.len()), (&Why::EmptyBar, 0));
    let Target::Load(step) = &first.sets[1].target else { panic!() };
    assert_eq!(step.why, Why::WarmUp { share: 0.4, work: kg(80.0) });
    // They take no time of the plan: the card of the day says the same.
    assert_eq!(run(&mut core).days[0].minutes, day(&mut core, 0).minutes);
}

#[test]
fn a_second_lift_of_the_same_movement_needs_none() {
    let dir = TempDir::new("warm-ups-second");
    let program = program_of(&[
        ("goblet_squat", "3x5 80%"),
        ("squat", "1x1 100%"),
        ("front_squat", "3x5 60%"),
        ("squat", "3x5 60%"),
        ("somebodys_lift", "3x5 60%"),
        ("bench_press", "wu 1x5 40%, 1x5 60%"),
        ("close_grip_bench_press", "3x5 60%"),
    ]);
    let mut program = program;
    let slots = &mut program.blocks[0].weeks[0].days[0].slots;
    slots[4].exercise.equipment = Some(fittin_core::Kind::Barbell);
    let mut core = core_with(&dir, &program, &[("squat", 100.0)]);
    let found = today(&mut core);
    // Dumbbells do not count. A heavy single has one step more.
    let single = [(20.0, 10), (40.0, 5), (60.0, 3), (80.0, 2), (90.0, 1)];
    assert_eq!(found[0], []);
    assert_eq!(found[1], single);
    assert_eq!((found[2].len(), found[3].len()), (0, 0));
    assert!(!found[4].is_empty(), "nobody knows how it moves");
    // The program had a warm-up for the movement.
    assert_eq!((found[5].len(), found[6].len()), (1, 0));
}

fn ids(view: &WorkoutView) -> Vec<String> {
    view.entries[0].sets.iter().map(|set| set.id.clone()).collect()
}

#[test]
fn they_are_sets_of_the_workout_that_the_program_does_not_count() {
    let dir = TempDir::new("warm-ups-workout");
    let program = program_of(&[("squat", "3x5 80%")]);
    let mut core = core_with(&dir, &program, &[("squat", 100.0)]);
    let view = start_workout(&mut core, "w", Some(0));
    assert_eq!(ids(&view), ["e1w1", "e1w2", "e1w3", "e1w4", "e1s1", "e1s2", "e1s3"]);
    assert_eq!(view.entries[0].sets[2].aim_weight, Some(kg(47.5)));
    let why = |view: &WorkoutView, set: usize| {
        let planned = view.entries[0].sets[set].planned.clone().unwrap();
        let Target::Load(load) = planned.target else { panic!() };
        load.why
    };
    assert_eq!(why(&view, 2), Why::WarmUp { share: 0.6, work: kg(80.0) });
    assert_eq!(why(&view, 4), Why::PercentOfTrainingMax { share: 0.8, max: kg(100.0) });
    // Only the work sets are done.
    let work = as_planned(&view).split_off(4);
    let done = send(&mut core, "w", "c", [work, vec![Change::Finish]].concat());
    assert_eq!((done.totals.sets_done, done.totals.sets_planned), (3, 3));
    assert_eq!(why(&done, 2), Why::WarmUp { share: 0.6, work: kg(80.0) });
}

fn exercise(core: &mut Core, id: &str) -> ExerciseView {
    match core.answer(Request::Exercise { id: id.into() }) {
        Response::Exercise(view) => view,
        other => panic!("{other:?}"),
    }
}

#[test]
fn the_lifter_turns_them_off_for_an_exercise() {
    let dir = TempDir::new("warm-ups-off");
    let program = program_of(&[("competition_squat", "3x5 80%"), ("front_squat", "3x5 60%")]);
    let mut core = core_with(&dir, &program, &[("squat", 100.0)]);
    let set = |exercise: &str, on: bool| Request::SetWarmUps { exercise: exercise.into(), on };
    assert_eq!(exercise(&mut core, "squat").warm_ups, Some(true));
    let open = start_workout(&mut core, "w", Some(0));
    let Response::Exercise(view) = core.answer(set("squat", false)) else { panic!() };
    assert_eq!(view.warm_ups, Some(false));
    // The program has it under an older id. The front squat still comes after squats.
    assert_eq!(today(&mut core), [vec![], vec![]]);
    // The workout that goes on keeps what it has.
    assert_eq!(ids(&workout(&mut core, "w")), ids(&open));
    core.answer(set("competition_squat", true));
    assert_eq!(exercise(&mut core, "squat").warm_ups, Some(true));
    assert_eq!(today(&mut core)[0], FOR_80);

    assert_eq!(exercise(&mut core, "leg_press").warm_ups, None);
    assert!(refused(core.answer(set("leg_press", true))).contains("not loaded with plates"));
    assert!(refused(core.answer(set("nope", true))).contains("no exercise nope"));
}
