//! "Last time": the sets of the past that the sets of today are compared with.
//!
//! A program often has one exercise for more than one purpose: in GZCLP the bench press is
//! heavy on one day (T1) and light on another (T2). 75 kg for 10 reps says nothing about
//! today's 97.5 kg for 3, so like is compared with like: the last time of the same track,
//! or of the same place in the week. Only when there was none, the last time the exercise
//! was done at all is shown, and it says that it is of another day.

use std::collections::BTreeMap;
use std::sync::Arc;

use fittin_engine::run::DayRef;
use fittin_plan::program::{Program, Role};
use fittin_session::Workout;

use crate::convert::{done, ms};
use crate::home::day_of;
use crate::wire::{DoneSet, Failure};
use crate::workout::title;
use crate::{Core, Shown};

/// How many finished workouts are searched.
const REACH: usize = 120;

/// What an exercise is done for in a program. Two that are equal are the same work.
#[derive(Debug, Clone, PartialEq, Eq)]
pub(crate) struct Work {
    program: String,
    part: Part,
}

#[derive(Debug, Clone, PartialEq, Eq)]
enum Part {
    /// What a track moves is the same work on every day that uses it.
    Track(String),
    /// Without a track: the day of the week, and which one it is of the slots of that day
    /// with this exercise.
    Place { day: u32, nth: usize },
}

/// The work of a slot. `None` when the program has no such slot.
pub(crate) fn work_of(program: &Program, day: DayRef, slot: u32) -> Option<Work> {
    let slots = &day_of(program, day)?.slots;
    let this = slots.get(slot as usize)?;
    let part = match &this.track {
        Some(track) => Part::Track(track.clone()),
        None => {
            let before = slots.iter().take(slot as usize);
            let nth = before.filter(|other| other.exercise.id == this.exercise.id).count();
            Part::Place { day: day.day, nth }
        }
    };
    Some(Work { program: program.id.clone(), part })
}

/// An exercise whose last time is looked for.
#[derive(Debug, Clone)]
pub(crate) struct Sought {
    /// By the id under which the library knows it.
    pub(crate) exercise: String,
    /// `None` for an exercise that no program planned: then every last time is alike.
    pub(crate) work: Option<Work>,
}

/// The work sets of the last time. Empty when there was none.
#[derive(Debug, Clone, Default)]
pub(crate) struct LastTime {
    pub(crate) sets: Vec<DoneSet>,
    pub(crate) at: Option<f64>,
    /// Of other work with the same exercise.
    pub(crate) other_day: bool,
}

impl Core {
    /// The program a workout was started from, in the version it was started with.
    pub(crate) fn program_of(&self, workout: &Workout) -> Result<Option<Arc<Program>>, Failure> {
        let Some(source) = &workout.source else { return Ok(None) };
        let Some(run) = self.store.run(&source.run)? else { return Ok(None) };
        Ok(self.store.program(&run.program_id, run.program_version)?)
    }

    /// The name of the day a workout was started from; empty for one of the lifter's own.
    pub(crate) fn title(&self, workout: &Workout, language: &str) -> Result<String, Failure> {
        let program = self.program_of(workout)?;
        Ok(title(workout, program.as_deref(), language))
    }

    /// Looks back from the newest finished workout for each of `sought`, and answers in
    /// their order. `before`: only workouts started before this time.
    pub(crate) fn last_times(
        &self,
        sought: &[Sought],
        shown: &Shown,
        before: Option<i64>,
    ) -> Result<Vec<LastTime>, Failure> {
        let mut alike: Vec<Option<LastTime>> = vec![None; sought.len()];
        let mut other = alike.clone();
        // Most of these workouts are of a few runs.
        let mut programs: BTreeMap<String, Option<Arc<Program>>> = BTreeMap::new();
        let rows = self.store.finished_workouts()?;
        let rows = rows.iter().rev().filter(|row| before.is_none_or(|at| row.started_at_ms < at));
        for row in rows.take(REACH) {
            if alike.iter().all(Option::is_some) {
                break;
            }
            let Some(workout) = self.store.workout_now(&row.id)? else { continue };
            for entry in &workout.entries {
                let id = shown.known_id(&entry.exercise);
                let still = |at: &usize| alike[*at].is_none() && sought[*at].exercise == id;
                let still: Vec<usize> = (0..sought.len()).filter(still).collect();
                if still.is_empty() {
                    continue;
                }
                let work = entry.sets.iter().filter(|set| set.role == Role::Work);
                let sets: Vec<DoneSet> = work.filter_map(|set| set.done.map(done)).collect();
                if sets.is_empty() {
                    continue;
                }
                let mut work = None;
                if let Some((source, slot)) = workout.source.as_ref().zip(entry.slot) {
                    if !programs.contains_key(&source.run) {
                        programs.insert(source.run.clone(), self.program_of(&workout)?);
                    }
                    let program = programs[&source.run].as_deref();
                    work = program.and_then(|program| work_of(program, source.day, slot));
                }
                let at = Some(ms(workout.started_at));
                for index in still {
                    let wanted = &sought[index].work;
                    let other_day = wanted.is_some() && *wanted != work;
                    let found = if other_day { &mut other[index] } else { &mut alike[index] };
                    if found.is_none() {
                        *found = Some(LastTime { sets: sets.clone(), at, other_day });
                    }
                }
            }
        }
        let found = alike.into_iter().zip(other);
        Ok(found.map(|(alike, other)| alike.or(other).unwrap_or_default()).collect())
    }
}
