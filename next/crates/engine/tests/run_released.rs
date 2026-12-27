//! Days whose workout was deleted and that wait to be done again.

use std::collections::BTreeMap;

use fittin_engine::run::{
    Change, Checkpoint, DayRef, Event, Timed, Timeline, WeekRef, Workout, apply, start,
};
use fittin_plan::program::from_v1::convert;

fn day(week: u32, day: u32) -> DayRef {
    DayRef { week: WeekRef { round: 0, block: 0, week }, day }
}

fn change(at: i64, change: Change) -> Timed {
    Timed { at, id: format!("c{at}"), event: Event::Change(change) }
}

fn workout(at: i64, day: DayRef) -> Timed {
    let id = format!("w{at}");
    Timed { at, id: id.clone(), event: Event::Workout(Workout { id, day, slots: vec![] }) }
}

#[test]
fn a_released_day_waits_until_it_is_trained_or_left_out() {
    let (a, b, c) = (day(0, 1), day(0, 3), day(1, 0));
    let release = |at, day| change(at, Change::Release(day));
    let skip = |at, day| change(at, Change::SkipReleased(day));
    let waiting = |events: Vec<Timed>| Timeline::new(events).released();
    assert_eq!(waiting(vec![]), []);
    // In the order they were given back; twice is once.
    assert_eq!(waiting(vec![release(1, b), release(2, a), release(3, b)]), [b, a]);
    assert_eq!(waiting(vec![release(1, a), release(2, b), skip(3, a)]), [b]);
    // Left out and then given back again, as when the workout comes back and goes again.
    assert_eq!(waiting(vec![release(1, a), skip(2, a), release(3, a)]), [a]);
    assert_eq!(waiting(vec![skip(1, a)]), []);
    // A workout of that day: done again, or the deleted one restored in the past.
    assert_eq!(waiting(vec![release(2, a), release(3, c), workout(4, a)]), [c]);
    assert_eq!(waiting(vec![workout(1, a), release(2, a), release(3, c)]), [c]);
    assert_eq!(waiting(vec![release(2, a), workout(4, day(1, 1))]), [a]);
}

#[test]
fn giving_a_day_back_moves_nothing_by_itself() {
    let template = fittin_plan::builtin::all().unwrap().remove(0);
    let program = convert(&template).program;
    let checkpoint = Checkpoint { maxes: BTreeMap::new(), ..Checkpoint::default() };
    let before = start(&program, &checkpoint);
    for change in [Change::Release(day(0, 1)), Change::SkipReleased(day(0, 1))] {
        let mut state = before.clone();
        assert_eq!(apply(&program, &mut state, &Event::Change(change)), []);
        assert_eq!(state, before);
    }
}
