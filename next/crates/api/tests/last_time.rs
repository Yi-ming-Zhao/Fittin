//! "Last time" compares like with like: the heavy day of a lift with its heavy day.

mod common;

use common::*;
use fittin_api::Core;
use fittin_api::wire::{Change, DoneSet, ExerciseName, PlannedDay, Role, WorkoutView};
use fittin_plan::program::AtEnd;

const MAXES: [(&str, f64); 4] =
    [("squat", 100.0), ("bench", 70.0), ("deadlift", 120.0), ("overhead_press", 45.0)];

/// Weight of the first set, its reps, how many sets, and whether they are of another day.
type Last = (f64, u32, usize, bool);

fn last(sets: &[DoneSet], other_day: bool) -> Option<Last> {
    let first = sets.first()?;
    Some((first.weight.unwrap().value, first.reps, sets.len(), other_day))
}

fn on_day(day: &PlannedDay, exercise: &str) -> Vec<(Option<String>, Option<Last>)> {
    let slots = day.slots.iter().filter(|slot| slot.exercise.id == exercise);
    slots.map(|s| (s.tier.clone(), last(&s.last_time, s.last_time_other_day))).collect()
}

fn in_workout(view: &WorkoutView, exercise: &str) -> Vec<Option<Last>> {
    let entries = view.entries.iter().filter(|entry| entry.exercise.id == exercise);
    entries.map(|entry| last(&entry.last_time, entry.last_time_other_day)).collect()
}

/// A day later: the work sets of `exercise` done with this weight and reps, and nothing else.
fn lift(core: &mut Core, id: &str, day: u32, exercise: &str, weight: f64, reps: u32) {
    wait(DAY);
    let view = start_workout(core, id, Some(day));
    let sets = view.entries.iter().filter(|entry| entry.exercise.id == exercise);
    let work = sets.flat_map(|entry| &entry.sets).filter(|set| set.role == Role::Work);
    let done = DoneSet { weight: Some(kg(weight)), reps, rpe: None };
    let mut changes: Vec<_> =
        work.map(|set| Change::Record { set: set.id.clone(), done }).collect();
    changes.push(Change::Finish);
    send(core, id, "done", changes);
}

/// Every main lift of GZCLP is heavy on one day (T1); the bench is light on another (T2).
#[test]
fn the_heavy_bench_is_compared_with_the_heavy_bench() {
    let mut core = core();
    start_with(&mut core, "r", GZCLP, &MAXES);
    let bench = |core: &mut Core, at: u32| on_day(&day(core, at), "bench_press").remove(0);
    let (heavy, light) = (Some("T1".to_string()), Some("T2".to_string()));
    assert_eq!(bench(&mut core, 1), (heavy.clone(), None));

    // Only the light day was done: it is shown on the heavy day, as another day.
    lift(&mut core, "light", 3, "bench_press", 45.0, 10);
    assert_eq!(bench(&mut core, 1), (heavy.clone(), Some((45.0, 10, 3, true))));
    // The deadlift was never done, whatever else was.
    assert_eq!(on_day(&day(&mut core, 2), "deadlift")[0].1, None);
    wait(DAY);
    let open = start_workout(&mut core, "heavy", Some(1));
    assert_eq!(in_workout(&open, "bench_press"), [Some((45.0, 10, 3, true))]);
    send(&mut core, "heavy", "away", vec![Change::Discard]);

    // From then on each day has its own, also when the other one is newer.
    lift(&mut core, "heavy-1", 1, "bench_press", 60.0, 3);
    assert_eq!(bench(&mut core, 1), (heavy.clone(), Some((60.0, 3, 3, false))));
    assert_eq!(bench(&mut core, 3), (light, Some((45.0, 10, 3, false))));
    lift(&mut core, "light-2", 3, "bench_press", 47.5, 10);
    assert_eq!(bench(&mut core, 1), (heavy, Some((60.0, 3, 3, false))));
    wait(DAY);
    let open = start_workout(&mut core, "heavy-2", Some(1));
    assert_eq!(in_workout(&open, "bench_press"), [Some((60.0, 3, 3, false))]);

    // The same program started again goes on with the same work.
    start_with(&mut core, "again", GZCLP, &MAXES);
    assert_eq!(bench(&mut core, 1).1, Some((60.0, 3, 3, false)));
    // Another program with the exercise: what was done here is of another day.
    start_run(&mut core, "tsa", TSA, Some(100.0));
    assert_eq!(bench(&mut core, 3).1, Some((47.5, 10, 3, true)));
}

#[test]
fn an_exercise_of_the_lifters_own_is_compared_with_the_last_time_of_all() {
    let mut core = core();
    start_with(&mut core, "r", GZCLP, &MAXES);
    lift(&mut core, "heavy", 1, "bench_press", 60.0, 3);
    lift(&mut core, "light", 3, "bench_press", 45.0, 10);
    wait(DAY);
    start_workout(&mut core, "free", None);
    let bench = ExerciseName { id: "bench_press".into(), name: "Bench Press".into() };
    let add = Change::AddEntry { entry: "a".into(), after: None, exercise: bench };
    let free = send(&mut core, "free", "add", vec![add]);
    assert_eq!(in_workout(&free, "bench_press"), [Some((45.0, 10, 3, false))]);
}

/// A program without tracks, with the squat twice on the first day and once on the second.
#[test]
fn without_a_track_the_same_place_in_the_week_is_the_same_work() {
    let squat = |sets: &str| slot("squat", "Squat", "squat", sets, vec![]);
    let bench = slot("bench_press", "Bench", "bench", "2x5 80%", vec![]);
    let days =
        || vec![vec![squat("1x1 90%"), squat("3x5 70%"), bench.clone()], vec![squat("2x8 60%")]];
    let program = program("p", vec![block("b", vec![days(), days()], &[])], AtEnd::Finish);
    let dir = TempDir::new("last-time");
    let mut core = core_with(&dir, &program, &[("squat", 100.0), ("bench", 80.0)]);

    train(&mut core, "w1", 0);
    let squats = |core: &mut Core, at: u32| -> Vec<Option<Last>> {
        on_day(&day(core, at), "squat").into_iter().map(|(_, last)| last).collect()
    };
    assert_eq!(squats(&mut core, 1), [Some((90.0, 1, 1, true))]);
    train(&mut core, "w2", 1);
    // The second week: each of the three has its own.
    assert_eq!(squats(&mut core, 0), [Some((90.0, 1, 1, false)), Some((70.0, 5, 3, false))]);
    assert_eq!(squats(&mut core, 1), [Some((60.0, 8, 2, false))]);
}
