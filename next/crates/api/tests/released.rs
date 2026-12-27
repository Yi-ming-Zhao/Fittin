//! "Delete and release": the day of a deleted workout can be done again.

mod common;

use common::*;
use fittin_api::Core;
use fittin_api::wire::{
    Change, DayPlace, Difference, DoneSet, ReleasedDay, Request, Response, Status, WorkoutView,
};

fn place(week: u32, day: u32) -> DayPlace {
    DayPlace { round: 0, block: 0, week, day }
}

/// `weeks` whole weeks of GZCLP, workouts `0-0`, `0-1`, ... `1-0`, ...
fn weeks(core: &mut Core, weeks: u32) {
    start_with(core, "r", GZCLP, &[("squat", 100.0), ("bench", 80.0)]);
    for week in 0..weeks {
        for day in 0..4 {
            train(core, &format!("{week}-{day}"), day);
        }
    }
    wait(HOUR);
}

fn release(core: &mut Core, workout: &str, id: &str) -> WorkoutView {
    view(core.answer(Request::ReleaseWorkout { workout: workout.into(), id: id.into() }))
}

fn preview(core: &mut Core, workout: &str) -> Vec<Difference> {
    match core.answer(Request::PreviewRelease { workout: workout.into() }) {
        Response::Preview(found) => found,
        other => panic!("{other:?}"),
    }
}

fn waiting(core: &mut Core) -> Vec<DayPlace> {
    run(core).released.into_iter().map(|day| day.at).collect()
}

/// The weight of the squat's work sets today.
fn squat(core: &mut Core) -> f64 {
    let sets = &day(core, 0).slots[0].sets;
    weight_for(sets.last().unwrap()).value
}

#[test]
fn a_day_of_this_week_is_open_again() {
    let mut core = core();
    weeks(&mut core, 1);
    train(&mut core, "1-0", 0);
    train(&mut core, "1-1", 1);
    let before = squat(&mut core);
    let found = preview(&mut core, "1-0");
    assert!(found.iter().any(|one| matches!(one, Difference::Place { .. })), "{found:?}");
    let view = release(&mut core, "1-0", "c1");
    assert_eq!(view.status, Status::Discarded);
    let now = run(&mut core);
    assert_eq!((now.week, now.next_day), (1, Some(0)));
    assert_eq!(
        now.days.iter().map(|day| day.done).collect::<Vec<_>>(),
        [false, true, false, false]
    );
    assert_eq!(now.released, []);
    // What the squat gained that day is gone with it, until it is lifted again.
    assert_eq!(squat(&mut core), before - 5.0);
    // Sent again nothing more happens.
    release(&mut core, "1-0", "c1");
    assert_eq!(run(&mut core), now);
}

#[test]
fn the_last_workout_of_a_week_takes_the_run_back_to_that_week() {
    let mut core = core();
    weeks(&mut core, 1);
    assert_eq!(run(&mut core).week, 1);
    release(&mut core, "0-3", "c1");
    let now = run(&mut core);
    assert_eq!((now.week, now.next_day, now.released.len()), (0, Some(3), 0));
    train(&mut core, "again", 3);
    assert_eq!(run(&mut core).week, 1);
}

#[test]
fn an_older_day_waits_on_its_own_and_the_run_stays_where_it_is() {
    let mut core = core();
    weeks(&mut core, 2);
    train(&mut core, "2-0", 0);
    let before = run(&mut core);
    assert_eq!((before.week, before.next_day), (2, Some(1)));
    let heavy = squat(&mut core);

    let found = preview(&mut core, "0-0");
    assert_eq!(waiting(&mut core), []);
    // The place does not change, and the squat has one step less.
    assert!(found.iter().all(|one| !matches!(one, Difference::Place { .. })), "{found:?}");
    let squat_goes = |one: &Difference| {
        matches!(one, Difference::Working { name, from: Some(from), to: Some(to) }
            if name == "Squat" && from.value == heavy && to.value == heavy - 5.0)
    };
    assert!(found.iter().any(squat_goes), "{found:?}");

    release(&mut core, "0-0", "c1");
    release(&mut core, "1-2", "c2");
    let now = run(&mut core);
    assert_eq!((now.week, now.next_day), (2, Some(1)));
    assert_eq!(
        now.days.iter().map(|day| day.done).collect::<Vec<_>>(),
        [true, false, false, false]
    );
    assert_eq!(waiting(&mut core), [place(0, 0), place(1, 2)]);
    let ReleasedDay { at, card } = &now.released[0];
    assert_eq!((*at, card.day, card.done), (place(0, 0), 0, false));
    let same = &now.days[0];
    assert_eq!(
        (&card.name, &card.exercises, card.minutes),
        (&same.name, &same.exercises, same.minutes)
    );
    assert_eq!(squat(&mut core), heavy - 5.0);

    // It is done with today's weights, moves them on, and leaves the week as it is.
    wait(DAY);
    let start = Request::StartReleased { id: "again".into(), at: place(0, 0) };
    let started = view(core.answer(start.clone()));
    assert_eq!(started.title, workout(&mut core, "0-0").title);
    assert_eq!(view(core.answer(start)).entries.len(), started.entries.len());
    assert_eq!(waiting(&mut core), [place(0, 0), place(1, 2)], "it is not done yet");
    let mut changes = as_planned(&started);
    changes.push(Change::Finish);
    let done = send(&mut core, "again", "done", changes);
    assert!(!done.effects.is_empty());
    assert_eq!(waiting(&mut core), [place(1, 2)]);
    assert_eq!(squat(&mut core), heavy);
    let now = run(&mut core);
    assert_eq!((now.week, now.next_day), (2, Some(1)));

    // The other one is left out.
    let skip = |id: &str, at| Request::SkipReleased { id: id.into(), at };
    let Response::Home(home) = core.answer(skip("c3", place(1, 2))) else { panic!() };
    assert_eq!(home.run.unwrap().released, []);
    assert!(matches!(core.answer(skip("c3", place(1, 2))), Response::Home(_)), "asked twice");
    for at in [place(1, 2), place(0, 0), place(7, 7)] {
        assert!(refused(core.answer(skip("c4", at))).contains("does not wait"));
        let start = Request::StartReleased { id: "no".into(), at };
        assert!(refused(core.answer(start)).contains("does not wait"));
    }
}

#[test]
fn a_released_workout_that_is_restored_is_done_again() {
    let mut core = core();
    weeks(&mut core, 2);
    let before = (run(&mut core), squat(&mut core));
    release(&mut core, "0-1", "c1");
    assert_eq!(waiting(&mut core), [place(0, 1)]);
    send(&mut core, "0-1", "c2", vec![Change::Restore]);
    assert_eq!((run(&mut core), squat(&mut core)), before);
    // And given back again.
    release(&mut core, "0-1", "c3");
    assert_eq!(waiting(&mut core), [place(0, 1)]);
}

#[test]
fn a_day_left_out_since_counts_as_moving_on() {
    let mut core = core();
    weeks(&mut core, 1);
    core.answer(Request::SkipDay { id: "s1".into(), day: 0 });
    // The new week has a day left out and no workout: going back would leave out the
    // wrong day.
    release(&mut core, "0-0", "c1");
    let now = run(&mut core);
    assert_eq!((now.week, now.next_day), (1, Some(1)));
    assert_eq!(waiting(&mut core), [place(0, 0)]);
}

#[test]
fn a_workout_without_a_program_is_only_deleted() {
    let mut core = core();
    weeks(&mut core, 1);
    start_workout(&mut core, "own", None);
    let done = DoneSet { weight: None, reps: 10, rpe: None };
    let exercise = fittin_api::wire::ExerciseName { id: "dip".into(), name: "Dip".into() };
    let changes = vec![
        Change::AddEntry { entry: "a".into(), after: None, exercise },
        Change::AddSet {
            entry: "a".into(),
            set: "a1".into(),
            after: None,
            role: fittin_api::wire::Role::Work,
            weight: None,
            reps: Some(10),
        },
        Change::Record { set: "a1".into(), done },
        Change::Finish,
    ];
    send(&mut core, "own", "c0", changes);
    let before = run(&mut core);
    assert_eq!(preview(&mut core, "own"), []);
    assert_eq!(release(&mut core, "own", "c1").status, Status::Discarded);
    assert_eq!(run(&mut core), before);
    let nope = Request::ReleaseWorkout { workout: "nope".into(), id: "c2".into() };
    assert!(refused(core.answer(nope)).contains("no workout nope"));
    let nope = Request::PreviewRelease { workout: "nope".into() };
    assert!(refused(core.answer(nope)).contains("no workout nope"));
}
