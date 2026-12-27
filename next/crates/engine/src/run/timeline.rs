//! The events of a run in the order they count.
//!
//! A workout counts at the time it was started, a change at the time it was made, so a
//! workout that is entered late, or one whose start time is corrected, takes its place in
//! the past. Two events of the same time go by id, and a workout goes before a change with
//! the same id, so every device puts them in the same order.

use std::collections::BTreeSet;

use fittin_plan::program::Program;

use super::replay::{Replay, replay};
use super::state::{Change, Checkpoint, DayRef, Event, Workout};

/// One event and where it stands.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Timed {
    /// Milliseconds since 1970.
    pub at: i64,
    /// Of the workout, or of the change.
    pub id: String,
    pub event: Event,
}

impl Timed {
    /// What it is ordered by: the time, the id, and a workout before a change.
    fn order(&self) -> (i64, &str, bool) {
        (self.at, &self.id, matches!(self.event, Event::Change(_)))
    }
}

#[derive(Debug, Clone, PartialEq, Eq, Default)]
pub struct Timeline {
    /// By time, then id; a workout before a change with the same time and id.
    events: Vec<Timed>,
}

impl Timeline {
    /// A workout is in a run once, and so is a change: of two with the same id, the one
    /// that stands first is kept. A change that was taken back is left out.
    pub fn new(mut events: Vec<Timed>) -> Self {
        events.sort_by(|a, b| a.order().cmp(&b.order()));
        let mut known = BTreeSet::new();
        events.retain(|timed| {
            known.insert((matches!(timed.event, Event::Change(_)), timed.id.clone()))
        });
        // What was taken back is gone, wherever it stands: the clocks of two devices differ.
        let taken = |timed: &Timed| match &timed.event {
            Event::Change(Change::TakeBack { change }) => Some(change.clone()),
            _ => None,
        };
        let taken: BTreeSet<String> = events.iter().filter_map(taken).collect();
        events.retain(|timed| match &timed.event {
            Event::Change(Change::TakeBack { .. }) | Event::Workout(_) => true,
            Event::Change(_) => !taken.contains(&timed.id),
        });
        Self { events }
    }

    /// In the order they count.
    pub fn events(&self) -> &[Timed] {
        &self.events
    }

    /// As if the workout `id` were this one, started at this time: put in, or in the place
    /// of the one that is there. `None` takes it out, as for a workout that is discarded
    /// or opened again.
    #[must_use]
    pub fn with_workout(&self, id: &str, workout: Option<(i64, Workout)>) -> Self {
        let is_it = |timed: &Timed| matches!(timed.event, Event::Workout(_)) && timed.id == id;
        let mut events: Vec<_> =
            self.events.iter().filter(|timed| !is_it(timed)).cloned().collect();
        if let Some((at, workout)) = workout {
            events.push(Timed { at, id: id.to_string(), event: Event::Workout(workout) });
        }
        Self::new(events)
    }

    /// With one more change. A change is never altered, so one whose id is there already is
    /// left as it is; [`Change::TakeBack`] takes it back.
    #[must_use]
    pub fn with_change(&self, id: &str, at: i64, change: Change) -> Self {
        let is_it = |timed: &Timed| matches!(timed.event, Event::Change(_)) && timed.id == id;
        let mut events = self.events.clone();
        if !events.iter().any(is_it) {
            events.push(Timed { at, id: id.to_string(), event: Event::Change(change) });
        }
        Self::new(events)
    }

    /// The days of earlier weeks whose workout was deleted and that wait to be done again,
    /// in the order they were given back.
    pub fn released(&self) -> Vec<DayRef> {
        let mut days = Vec::new();
        let mut trained = BTreeSet::new();
        for timed in &self.events {
            match &timed.event {
                Event::Change(Change::Release(day)) => days.push(*day),
                Event::Change(Change::SkipReleased(day)) => days.retain(|waits| waits != day),
                Event::Change(_) => {}
                Event::Workout(workout) => {
                    trained.insert(workout.day);
                }
            }
        }
        // Given back twice it waits once. Trained, before or after: it is done.
        days.retain(|day| trained.insert(*day));
        days
    }

    /// The state after all of it. `log[i]` of the answer belongs to `events()[i]`.
    pub fn replay(&self, program: &Program, checkpoint: &Checkpoint) -> Replay {
        let events: Vec<Event> = self.events.iter().map(|timed| timed.event.clone()).collect();
        replay(program, checkpoint, &events)
    }
}
