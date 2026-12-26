//! The rest between sets: counted from the set done last, as long as the program or the
//! lifter says (`RestView`, `Change::Rest`, `Request::SetRest`), and the step of a weight.

mod common;

use common::*;
use fittin_api::Core;
use fittin_api::wire::{Change, DoneSet, ExerciseName, Request, Response, RestView, WorkoutView};

fn record(set: &str, weight: f64, reps: u32) -> Change {
    let done = DoneSet { weight: Some(kg(weight)), reps, rpe: None };
    Change::Record { set: set.into(), done }
}

fn rest(entry: &str, seconds: Option<u32>) -> Change {
    Change::Rest { entry: entry.into(), seconds }
}

fn set_rest(core: &mut Core, exercise: &str, seconds: Option<u32>) -> Response {
    core.answer(Request::SetRest { exercise: exercise.into(), seconds })
}

fn gzclp(workout: &str) -> (Core, WorkoutView) {
    let mut core = core();
    start_with(&mut core, "r", GZCLP, &[("squat", 100.0)]);
    let view = start_workout(&mut core, workout, Some(0));
    (core, view)
}

#[test]
fn the_rest_is_counted_from_the_set_done_last_on_the_workout_and_the_first_screen() {
    let (mut core, view) = gzclp("w");
    let planned = view.entries[0].rest_seconds;
    assert!(planned.is_some_and(|seconds| seconds > 60), "{planned:?}");
    assert_eq!(view.rest, None);
    assert_eq!(home(&mut core).open[0].rest, None);

    wait(60_000.0);
    let since = clock();
    let view = send(&mut core, "w", "c", vec![record("e1s4", 85.0, 5)]);
    let expected = RestView { set: "e1s4".into(), entry: "e1".into(), since, planned };
    assert_eq!(view.rest, Some(expected.clone()));
    // However much later it is asked for.
    wait(HOUR);
    assert_eq!(workout(&mut core, "w").rest, Some(expected.clone()));
    assert_eq!(home(&mut core).open[0].rest, Some(expected));
    let view = send(&mut core, "w", "f", vec![Change::Finish]);
    assert_eq!(view.rest, None);
    assert_eq!(home(&mut core).recent[0].rest, None);
}

#[test]
fn the_lifter_changes_the_rest_of_an_exercise_for_this_workout() {
    let (mut core, before) = gzclp("w");
    send(&mut core, "w", "c", vec![record("e1s4", 85.0, 5)]);
    let view = send(&mut core, "w", "r", vec![rest("e1", Some(240))]);
    assert_eq!(view.rest.as_ref().and_then(|rest| rest.planned), Some(240));
    assert_eq!((view.entries[0].rest_seconds, view.entries[0].own_rest), (Some(240), None));
    assert_eq!(view.entries[1].rest_seconds, before.entries[1].rest_seconds);
    for wrong in [0, 3601] {
        let changes = vec![rest("e1", Some(wrong))];
        let request = Request::Command { workout: "w".into(), id: "x".into(), changes };
        assert!(refused(core.answer(request)).contains("1 to 3600"));
    }
    let view = send(&mut core, "w", "hour", vec![rest("e1", Some(3600))]);
    assert_eq!(view.entries[0].rest_seconds, Some(3600));
    // The next workout is as the program says.
    send(&mut core, "w", "f", vec![Change::Finish]);
    let next = start_workout(&mut core, "w2", Some(0));
    assert_eq!(next.entries[0].rest_seconds, before.entries[0].rest_seconds);
}

#[test]
fn a_rest_for_good_is_in_every_workout_started_after_it() {
    let (mut core, before) = gzclp("w");
    let squat = before.entries[0].exercise.id.clone();
    let program = before.entries[0].rest_seconds;
    assert_eq!(set_rest(&mut core, &squat, Some(270)), Response::Settings(settings(kg(1.0).unit)));
    // The open one says so, and changes only when it is told to.
    let view = workout(&mut core, "w");
    assert_eq!((view.entries[0].rest_seconds, view.entries[0].own_rest), (program, Some(270)));
    assert_eq!(view.entries[1].own_rest, None);
    send(&mut core, "w", "f", vec![Change::Finish]);
    let next = start_workout(&mut core, "w2", Some(0));
    assert_eq!((next.entries[0].rest_seconds, next.entries[0].own_rest), (Some(270), Some(270)));
    assert_eq!(next.entries[1].rest_seconds, before.entries[1].rest_seconds);

    // An exercise the lifter adds has it too, in the same command.
    start_workout(&mut core, "own", None);
    let add = |entry: &str, id: &str| Change::AddEntry {
        entry: entry.into(),
        after: None,
        exercise: ExerciseName { id: id.into(), name: id.into() },
    };
    let view = send(&mut core, "own", "a", vec![add("n1", &squat), add("n2", "leg_curl")]);
    let rests = view.entries.iter().map(|entry| (entry.id.as_str(), entry.rest_seconds));
    assert_eq!(rests.collect::<Vec<_>>(), [("n2", None), ("n1", Some(270))]);

    // Back to what the program says.
    set_rest(&mut core, &squat, None);
    let last = start_workout(&mut core, "w3", Some(0));
    assert_eq!((last.entries[0].rest_seconds, last.entries[0].own_rest), (program, None));
    assert!(refused(set_rest(&mut core, &squat, Some(0))).contains("1 to 3600"));
}

#[test]
fn a_set_says_how_far_the_next_heavier_weight_is() {
    let (mut core, view) = gzclp("w");
    let step = |view: &WorkoutView, set: usize| view.entries[0].sets[set].step;
    assert_eq!(step(&view, 3), Some(kg(2.5)));
    // Of the weight that was done; also between two loads, where no weight is, and in the
    // unit of the gym.
    let view = send(&mut core, "w", "c", vec![record("e1s4", 101.0, 5)]);
    assert_eq!(step(&view, 3), Some(kg(2.5)));
    let aim = |weight| Change::Aim { set: "e1s5".into(), weight, reps: Some(5) };
    let view = send(&mut core, "w", "lb", vec![aim(Some(lbs(225.0)))]);
    assert_eq!(step(&view, 4), Some(kg(2.5)));
    let view = send(&mut core, "w", "none", vec![aim(None)]);
    assert_eq!(step(&view, 4), None);

    // The dumbbells go by 1 up to 10 kg, then by 2.5, and end at 100.
    start_workout(&mut core, "own", None);
    let exercise = ExerciseName { id: "db_seated_press".into(), name: "Press".into() };
    let mut changes = vec![Change::AddEntry { entry: "n".into(), after: None, exercise }];
    for (set, weight) in [("a", 8.0), ("b", 12.5), ("c", 100.0)] {
        changes.push(Change::AddSet {
            entry: "n".into(),
            set: set.into(),
            after: None,
            role: fittin_api::wire::Role::Work,
            weight: Some(kg(weight)),
            reps: Some(8),
        });
    }
    let view = send(&mut core, "own", "add", changes);
    let steps: Vec<_> = view.entries[0].sets.iter().map(|set| set.step).collect();
    assert_eq!(steps, [None, Some(kg(2.5)), Some(kg(1.0))]);
}
