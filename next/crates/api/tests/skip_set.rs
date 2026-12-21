//! One set left out: the logger's "skip set" (`Change::SkipSet`).

mod common;

use common::*;
use fittin_api::Core;
use fittin_api::wire::{
    Change, DoneSet, IgnoredChange, IgnoredWhy, Request, Response, WorkoutCard, WorkoutView,
};

fn done(weight: f64, reps: u32) -> DoneSet {
    DoneSet { weight: Some(kg(weight)), reps, rpe: None }
}

fn skip(set: &str) -> Change {
    Change::SkipSet { set: set.into(), skipped: true }
}

fn record(set: &str, weight: f64, reps: u32) -> Change {
    Change::Record { set: set.into(), done: done(weight, reps) }
}

/// The set the logger shows next: the first that is neither done nor skipped.
fn first_open(view: &WorkoutView) -> Option<&str> {
    let sets = view.entries.iter().filter(|entry| !entry.skipped).flat_map(|entry| &entry.sets);
    sets.filter(|set| set.done.is_none() && !set.skipped).map(|set| set.id.as_str()).next()
}

/// The sets of the squat that are skipped.
fn skipped(view: &WorkoutView) -> Vec<&str> {
    let sets = view.entries[0].sets.iter().filter(|set| set.skipped);
    sets.map(|set| set.id.as_str()).collect()
}

/// A GZCLP run with the squat at 100 kg and its first day started as `w`, the three
/// warm-ups done.
fn warmed_up() -> Core {
    let mut core = core();
    start_with(&mut core, "r", GZCLP, &[("squat", 100.0)]);
    start_workout(&mut core, "w", Some(0));
    let warm_ups = vec![record("e1s1", 50.0, 5), record("e1s2", 60.0, 5), record("e1s3", 72.5, 5)];
    send(&mut core, "w", "warm", warm_ups);
    core
}

#[test]
fn a_skipped_set_is_not_open_and_the_next_one_comes_up() {
    let mut core = warmed_up();
    let view = workout(&mut core, "w");
    assert_eq!((first_open(&view), skipped(&view)), (Some("e1s4"), vec![]));
    let view = send(&mut core, "w", "s", vec![skip("e1s4")]);
    assert_eq!((first_open(&view), skipped(&view)), (Some("e1s5"), vec!["e1s4"]));
    assert_eq!(view.undo.as_deref(), Some("s"));
    let set = &view.entries[0].sets[3];
    assert_eq!((set.done, set.done_at, set.e1rm), (None, None, None));
    // A skipped set is not one of "the remaining sets like this one".
    assert_eq!(view.entries[0].sets[3].same_after, ["e1s5"]);
    let view = send(&mut core, "w", "s2", vec![skip("e1s5")]);
    assert_eq!(view.entries[0].sets[3].same_after, Vec::<String>::new());
    assert_eq!(first_open(&view), Some("e1s6"));
}

#[test]
fn a_skip_is_taken_back_by_doing_the_set_by_undo_or_by_the_lifter() {
    let mut core = warmed_up();
    send(&mut core, "w", "s", vec![skip("e1s4"), skip("e1s5")]);
    // Done after all.
    let view = send(&mut core, "w", "d", vec![record("e1s5", 85.0, 5)]);
    assert_eq!(skipped(&view), ["e1s4"]);
    assert_eq!(view.entries[0].sets[4].done, Some(done(85.0, 5)));
    // An undo of the doing brings back the skip; an undo of the skip takes it away.
    let view = send(&mut core, "w", "u1", vec![Change::Undo { command: "d".into() }]);
    assert_eq!(skipped(&view), ["e1s4", "e1s5"]);
    let view = send(&mut core, "w", "u2", vec![Change::Undo { command: "s".into() }]);
    assert_eq!((skipped(&view), first_open(&view)), (vec![], Some("e1s4")));
    let view = send(&mut core, "w", "s3", vec![skip("e1s6")]);
    assert_eq!(skipped(&view), ["e1s6"]);
    let unskip = Change::SkipSet { set: "e1s6".into(), skipped: false };
    let view = send(&mut core, "w", "n", vec![unskip]);
    assert_eq!(skipped(&view), Vec::<&str>::new());
    // A set that is done is not skipped, and a set that is not there neither.
    let view = send(&mut core, "w", "x", vec![skip("e1s1"), skip("nope")]);
    let why = |change, why| IgnoredChange { change, why };
    assert_eq!(view.ignored, [why(0, IgnoredWhy::AlreadyDone), why(1, IgnoredWhy::NoSuchSet)]);
    assert_eq!(view.entries[0].sets[0].done, Some(done(50.0, 5)));
}

/// What the program, the workout and its card say once the squat day is finished, with
/// the top set done and `changes` before the finish.
fn finished_with(changes: Vec<Change>) -> (Response, Response, WorkoutView, WorkoutCard) {
    let mut core = warmed_up();
    send(&mut core, "w", "top", vec![record("e1s4", 85.0, 5)]);
    send(&mut core, "w", "c", changes);
    let view = send(&mut core, "w", "f", vec![Change::Finish]);
    let card = history(&mut core, None, 1).remove(0);
    (core.answer(Request::Home), core.answer(Request::Day { day: 0 }), view, card)
}

#[test]
fn skipped_sets_count_as_not_done_like_sets_left_open() {
    let (home, day, view, card) = finished_with(vec![skip("e1s5"), skip("e1s6"), skip("e2s4")]);
    let (open_home, open_day, open_view, open_card) = finished_with(vec![]);
    let Response::Home(home) = home else { panic!("{home:?}") };
    let Response::Home(open_home) = open_home else { panic!("{open_home:?}") };
    // The same program answer: missed sets move the squat on to 4 x 3.
    assert_eq!(home.run, open_home.run);
    assert_eq!(day, open_day);
    assert_eq!(view.effects, open_view.effects);
    assert!(!view.effects.is_empty());
    // Not done in the totals, but still planned.
    assert_eq!(view.totals, open_view.totals);
    assert_eq!((view.totals.sets_done, view.totals.sets_planned), (1, 13));
    assert_eq!((card.totals, &card.lines[0]), (open_card.totals.clone(), &open_card.lines[0]));
    assert_eq!((card.lines[0].sets_done, card.lines[0].sets), (1, 3));
}
