//! Workouts: starting one, changing it, and showing it.

use std::borrow::Cow;
use std::collections::{BTreeMap, BTreeSet};

use fittin_core::{Loads, Weight};
use fittin_engine::run::{self, Correction, DayRef, State, Timeline, correction, plan_day};
use fittin_plan::program::{Exercise, Program, Role as PlanRole, Text};
use fittin_session::{self as session, Command, On, Record, Start, Workout, from_day};
use fittin_store::Store;
use fittin_store::workouts::Pushed;

use crate::convert::{
    bad, core_ms, core_role, core_weight_or_none, done, ms, performed, plates_for, reps, role,
    share, target, target_of_copy, weight,
};
use crate::home::{Running, day_of, exercise_name, proposal_view};
use crate::numbers::{set_e1rm, timed, totals};
use crate::place::Place;
use crate::program::lift_named;
use crate::wire::{
    CardLine, Change, Difference, DoneSet, Effect, EntryView, ExerciseName, Failure, IgnoredChange,
    IgnoredWhy, PlaceView, PlannedSet, SetView, Status, Target, WorkoutCard, WorkoutView,
};
use crate::{Core, Shown};

/// How many finished workouts are searched for "last time".
const LAST_TIME_REACH: usize = 120;

/// The sets of the last time each of these exercises was done, and when.
type LastTimes<'a> = BTreeMap<&'a str, (Vec<DoneSet>, Option<f64>)>;

/// Looks back from the newest finished workout. `before`: only workouts started before
/// this time.
pub(crate) fn last_times<'a>(
    store: &Store,
    exercises: &[&'a str],
    before: Option<i64>,
) -> Result<LastTimes<'a>, Failure> {
    let mut found = LastTimes::new();
    let wanted: BTreeSet<&str> = exercises.iter().copied().collect();
    let rows = store.finished_workouts()?;
    let rows = rows.iter().rev().filter(|row| before.is_none_or(|at| row.started_at_ms < at));
    for row in rows.take(LAST_TIME_REACH) {
        if found.len() == wanted.len() {
            break;
        }
        let Some(workout) = store.workout_now(&row.id)? else { continue };
        for entry in &workout.entries {
            let Some(&id) = wanted.get(entry.exercise.id.as_str()) else { continue };
            let sets: Vec<DoneSet> = entry
                .sets
                .iter()
                .filter(|set| set.role == PlanRole::Work)
                .filter_map(|set| set.done.map(done))
                .collect();
            if !sets.is_empty() && !found.contains_key(id) {
                found.insert(id, (sets, Some(ms(workout.started_at))));
            }
        }
    }
    Ok(found)
}

fn status(workout: &Workout) -> Status {
    match workout.status() {
        session::Status::Open => Status::Open,
        session::Status::Finished => Status::Finished,
        session::Status::Discarded => Status::Discarded,
    }
}

fn ignored_why(why: session::Why) -> IgnoredWhy {
    match why {
        session::Why::NoSuchSet => IgnoredWhy::NoSuchSet,
        session::Why::NoSuchEntry => IgnoredWhy::NoSuchEntry,
        session::Why::NoSuchCommand => IgnoredWhy::NoSuchCommand,
        session::Why::IdTaken => IgnoredWhy::IdTaken,
        session::Why::TooMany => IgnoredWhy::TooMany,
        session::Why::TooLong => IgnoredWhy::TooLong,
        session::Why::Discarded => IgnoredWhy::Discarded,
        session::Why::NotDiscarded => IgnoredWhy::NotDiscarded,
        session::Why::NotFinished => IgnoredWhy::NotFinished,
        session::Why::AlreadyFinished => IgnoredWhy::AlreadyFinished,
        session::Why::NothingLeft => IgnoredWhy::NothingLeft,
        session::Why::AlreadyDone => IgnoredWhy::AlreadyDone,
    }
}

fn exercise(name: &ExerciseName) -> Result<Exercise, Failure> {
    if name.id.is_empty() || name.name.trim().is_empty() {
        return Err(bad("an exercise needs an id and a name"));
    }
    Ok(Exercise { id: name.id.clone(), name: Text::plain(name.name.clone()) })
}

/// The id of a new set or entry. The app makes it; an empty one is a mistake of the app.
fn new_id(id: &str) -> Result<String, Failure> {
    if id.is_empty() {
        return Err(bad("a new set or exercise needs an id"));
    }
    Ok(id.to_string())
}

fn change(change: &Change) -> Result<session::Change, Failure> {
    use session::Change as To;
    Ok(match change {
        Change::Record { set, done } => To::Record { set: set.clone(), done: performed(*done)? },
        Change::Clear { set } => To::Clear { set: set.clone() },
        Change::Aim { set, weight, reps } => {
            To::Aim { set: set.clone(), weight: core_weight_or_none(*weight)?, reps: *reps }
        }
        Change::AddSet { entry, set, after, role, weight, reps } => To::AddSet {
            entry: entry.clone(),
            set: new_id(set)?,
            after: after.clone(),
            role: core_role(*role),
            weight: core_weight_or_none(*weight)?,
            reps: *reps,
        },
        Change::RemoveSet { set } => To::RemoveSet { set: set.clone() },
        Change::AddEntry { entry, after, exercise: name } => {
            To::AddEntry { entry: new_id(entry)?, after: after.clone(), exercise: exercise(name)? }
        }
        Change::RemoveEntry { entry } => To::RemoveEntry { entry: entry.clone() },
        Change::Move { entry, after } => To::Move { entry: entry.clone(), after: after.clone() },
        Change::Swap { entry, exercise: name, rest } => {
            To::Swap { entry: entry.clone(), exercise: exercise(name)?, rest: new_id(rest)? }
        }
        Change::Superset { entries, label } => {
            To::Superset { entries: entries.clone(), label: label.clone() }
        }
        Change::Skip { entry, skipped } => To::Skip { entry: entry.clone(), skipped: *skipped },
        Change::NoteWorkout { text } => To::Note { on: On::Workout, text: text.clone() },
        Change::NoteEntry { entry, text } => {
            To::Note { on: On::Entry(entry.clone()), text: text.clone() }
        }
        Change::NoteSet { set, text } => To::Note { on: On::Set(set.clone()), text: text.clone() },
        Change::StartedAt { at } => To::StartedAt { at: core_ms(*at)? },
        Change::Finish => To::Finish,
        Change::Reopen => To::Reopen,
        Change::Discard => To::Discard,
        Change::Restore => To::Restore,
        Change::Undo { command } => To::Undo { command: command.clone() },
        Change::SkipSet { set, skipped } => To::SkipSet { set: set.clone(), skipped: *skipped },
    })
}

/// The sets a change is about, for finding the back-offs to move with them.
fn touched(change: &session::Change) -> Option<&str> {
    use session::Change as C;
    match change {
        C::Record { set, .. } | C::Clear { set } | C::Aim { set, .. } => Some(set),
        _ => None,
    }
}

/// A back-off follows the top set as it was lifted: the changes that move the aim of the
/// back-offs of every top set this command touches. They go into the same command, so one
/// undo takes all of it back.
fn back_off_aims(record: &Record, command: &Command, place: &Place) -> Vec<session::Change> {
    let mut after = record.clone();
    if !after.push(command.clone()) {
        return Vec::new();
    }
    let workout = after.workout();
    let mut aims = Vec::new();
    for top in command.changes.iter().filter_map(touched) {
        let Some((entry, _)) = workout.set(top) else { continue };
        for (back_off, of_top) in workout.back_offs_of(top) {
            let Some(top_set) = workout.top_set_of(&back_off.id) else { continue };
            let lifted = top_set.done.map_or(top_set.aim.weight, |done| done.weight);
            let Some(lifted) = lifted else { continue };
            let exact = of_top.of(lifted.mass());
            let to = match place.equipment_for(&entry.exercise.id) {
                Some(equipment) => equipment.nearest(exact).weight(),
                None => exact.to_weight(lifted.unit()),
            };
            if back_off.aim.weight != Some(to) {
                aims.push(session::Change::Aim {
                    set: back_off.id.clone(),
                    weight: Some(to),
                    reps: back_off.aim.reps,
                });
            }
        }
    }
    aims
}

impl Core {
    pub(crate) fn start_workout(&mut self, id: &str, day: Option<u32>) -> Result<(), Failure> {
        if id.is_empty() {
            return Err(bad("a workout needs an id"));
        }
        if self.store.workout(id)?.is_some() {
            // Asked twice: it is started already.
            return Ok(());
        }
        let now = self.now_ms();
        let start = match day {
            None => Start { at: now, source: None, entries: Vec::new() },
            Some(day) => {
                let Some(running) = self.current()? else {
                    return Err(bad("no program is being run"));
                };
                let place = Place::standard(self.unit()?)?;
                let at = DayRef { week: running.state().week, day };
                let Some(plan) = plan_day(&running.program, running.state(), at, &place) else {
                    return Err(bad(format!("this week has no day {day}")));
                };
                from_day(&running.program, &plan, &running.run.id, now)
            }
        };
        self.store.add_workout(&Record::new(id, start))?;
        Ok(())
    }

    pub(crate) fn command(
        &mut self,
        workout: &str,
        id: &str,
        changes: &[Change],
    ) -> Result<WorkoutView, Failure> {
        self.save_command(workout, id, changes)?;
        self.workout_view(workout, Some(id))
    }

    /// [`Core::command`] without the answer.
    pub(crate) fn save_command(
        &mut self,
        workout: &str,
        id: &str,
        changes: &[Change],
    ) -> Result<(), Failure> {
        let Some(record) = self.store.workout(workout)? else {
            return Err(bad(format!("there is no workout {workout}")));
        };
        let command = self.whole_command(&record, id, changes)?;
        if self.store.push_command(workout, &command)? == Pushed::NoSuchWorkout {
            return Err(bad(format!("there is no workout {workout}")));
        }
        Ok(())
    }

    /// The command as it is saved: the changes of the app, and the aims of the back-offs
    /// that move with them.
    fn whole_command(
        &self,
        record: &Record,
        id: &str,
        changes: &[Change],
    ) -> Result<Command, Failure> {
        if id.is_empty() {
            return Err(bad("a command needs an id"));
        }
        let changes = changes.iter().map(change).collect::<Result<Vec<_>, _>>()?;
        let mut command = Command { id: id.to_string(), at: self.now_ms(), changes };
        let place = Place::standard(self.unit()?)?;
        let aims = back_off_aims(record, &command, &place);
        command.changes.extend(aims);
        Ok(command)
    }

    /// What a command would do to the program the workout belongs to. Nothing for a
    /// workout of the lifter's own.
    fn correction(
        &self,
        record: &Record,
        command: &Command,
    ) -> Result<Option<(Running, Correction)>, Failure> {
        let mut after = record.clone();
        after.push(command.clone());
        let after = after.workout();
        let Some(running) = self.source_of(&after)? else { return Ok(None) };
        let counted = after.done().map(|done| (after.started_at, done));
        let timeline = running.timeline.with_workout(&after.id, counted);
        let correction =
            correction(&running.program, &running.run.checkpoint, &running.timeline, &timeline);
        Ok(Some((running, correction)))
    }

    pub(crate) fn preview(
        &self,
        workout: &str,
        changes: &[Change],
    ) -> Result<Vec<Difference>, Failure> {
        let language = self.language()?;
        let Some(record) = self.store.workout(workout)? else {
            return Err(bad(format!("there is no workout {workout}")));
        };
        let command = self.whole_command(&record, "preview", changes)?;
        let Some((running, correction)) = self.correction(&record, &command)? else {
            return Ok(Vec::new());
        };
        Ok(differences(&running, &correction, &Place::standard(self.unit()?)?, &language))
    }

    pub(crate) fn command_keeping(
        &mut self,
        workout: &str,
        id: &str,
        changes: &[Change],
    ) -> Result<WorkoutView, Failure> {
        let Some(record) = self.store.workout(workout)? else {
            return Err(bad(format!("there is no workout {workout}")));
        };
        let command = self.whole_command(&record, id, changes)?;
        let Some((running, correction)) = self.correction(&record, &command)? else {
            return self.command(workout, id, changes);
        };
        // After everything that happened, whatever the clock of this device says.
        let last = running.timeline.events().last().map_or(0, |timed| timed.at);
        let at = self.now_ms().max(last.saturating_add(1));
        let keep: Vec<_> = correction
            .keep()
            .into_iter()
            .enumerate()
            .map(|(index, change)| (format!("{id}-keep-{index}"), at, change))
            .collect();
        self.store.push_command_keeping(workout, &command, &running.run.id, &keep)?;
        self.workout_view(workout, Some(id))
    }

    /// The program a workout was started from, replayed.
    fn source_of(&self, workout: &Workout) -> Result<Option<Running>, Failure> {
        match &workout.source {
            Some(source) => self.running(&source.run),
            None => Ok(None),
        }
    }

    pub(crate) fn workout_view(
        &self,
        id: &str,
        command: Option<&str>,
    ) -> Result<WorkoutView, Failure> {
        let shown = self.shown()?;
        let language = &shown.language;
        let Some(record) = self.store.workout(id)? else {
            return Err(bad(format!("there is no workout {id}")));
        };
        let replay = record.replay();
        let workout = &replay.workout;
        let running = self.source_of(workout)?;
        let place = Place::standard(self.unit()?)?;
        let suggested = suggested(workout, running.as_ref(), &place);
        let ids: Vec<&str> =
            workout.entries.iter().map(|entry| entry.exercise.id.as_str()).collect();
        let mut last = last_times(&self.store, &ids, Some(workout.started_at))?;

        let entries = workout.entries.iter().map(|entry| {
            let equipment = place.equipment_for(&entry.exercise.id);
            let (last_time, last_time_at) =
                last.remove(entry.exercise.id.as_str()).unwrap_or_default();
            let timed = timed(entry);
            let sets = entry.sets.iter().map(|set| SetView {
                id: set.id.clone(),
                role: role(set.role),
                planned: set.planned.map(|planned| PlannedSet {
                    role: role(set.role),
                    reps: reps(planned.reps),
                    rpe: planned.rpe.map(fittin_core::Rpe::value),
                    optional: planned.optional,
                    target: match suggested.get(set.id.as_str()) {
                        Some(target) => target.clone(),
                        None => target_of_copy(equipment, &planned),
                    },
                }),
                back_off: set.back_off.map(share),
                aim_weight: set.aim.weight.map(weight),
                aim_reps: set.aim.reps,
                plates: set.aim.weight.and_then(|aim| plates_for(equipment, aim)),
                done: set.done.map(done),
                done_at: set.done_at.map(ms),
                skipped: set.skipped,
                e1rm: set_e1rm(timed, set, shown.formula).map(weight),
                note: set.note.clone(),
                same_after: workout
                    .same_plan_after(&set.id)
                    .into_iter()
                    .map(|other| other.id.clone())
                    .collect(),
            });
            EntryView {
                id: entry.id.clone(),
                exercise: exercise_name(&entry.exercise, language),
                planned: entry.slot.is_some(),
                swapped_from: entry
                    .swapped_from
                    .as_ref()
                    .map(|planned| exercise_name(planned, language)),
                superset: entry.superset.clone(),
                tier: entry.tier.clone(),
                rest_seconds: entry.rest_seconds,
                hint: entry.hint.in_language(language).to_string(),
                skipped: entry.skipped,
                note: entry.note.clone(),
                sets: sets.collect(),
                last_time,
                last_time_at,
            }
        });
        let ignored =
            replay.ignored.iter().filter(|ignored| Some(ignored.command.as_str()) == command);
        Ok(WorkoutView {
            id: workout.id.clone(),
            status: status(workout),
            started_at: ms(workout.started_at),
            finished_at: workout.finished_at.map(ms),
            discarded_at: workout.discarded_at.map(ms),
            title: title(
                workout,
                running.as_ref().map(|running| running.program.as_ref()),
                language,
            ),
            entries: entries.collect(),
            note: workout.note.clone(),
            undo: workout.undo.clone(),
            ignored: ignored
                .map(|ignored| IgnoredChange {
                    change: ignored.change as u32,
                    why: ignored_why(ignored.why),
                })
                .collect(),
            effects: running
                .as_ref()
                .map_or_else(Vec::new, |running| effects(running, &workout.id, &place, language)),
            totals: totals(workout, &shown),
        })
    }

    /// The workout as one line of a list. Nothing when it is not there.
    pub(crate) fn workout_card(
        &self,
        id: &str,
        shown: &Shown,
    ) -> Result<Option<WorkoutCard>, Failure> {
        let language = shown.language.as_str();
        let Some(workout) = self.store.workout_now(id)? else { return Ok(None) };
        let program = match &workout.source {
            Some(source) => match self.store.run(&source.run)? {
                Some(run) => self.store.program(&run.program_id, run.program_version)?,
                None => None,
            },
            None => None,
        };
        let lines = workout.entries.iter().filter(|entry| !entry.skipped).map(|entry| {
            let work = entry.sets.iter().filter(|set| set.role == PlanRole::Work);
            let best = work
                .clone()
                .filter(|set| set.done.is_some())
                .max_by_key(|set| set.done.map(|done| (done.weight.map(|w| w.mass()), done.reps)));
            CardLine {
                name: entry.exercise.name.in_language(language).to_string(),
                tier: entry.tier.clone(),
                sets_done: work.clone().filter(|set| set.done.is_some()).count() as u32,
                sets: work.count() as u32,
                best: best.and_then(|set| set.done).map(done),
                e1rm: best.and_then(|set| set_e1rm(timed(entry), set, shown.formula)).map(weight),
            }
        });
        Ok(Some(WorkoutCard {
            id: workout.id.clone(),
            status: status(&workout),
            started_at: ms(workout.started_at),
            finished_at: workout.finished_at.map(ms),
            discarded_at: workout.discarded_at.map(ms),
            title: title(&workout, program.as_deref(), language),
            lines: lines.collect(),
            totals: totals(&workout, shown),
        }))
    }

    pub(crate) fn history(
        &self,
        before: Option<f64>,
        limit: u32,
    ) -> Result<Vec<WorkoutCard>, Failure> {
        self.history_shown(before, limit, &self.shown()?)
    }

    pub(crate) fn history_shown(
        &self,
        before: Option<f64>,
        limit: u32,
        shown: &Shown,
    ) -> Result<Vec<WorkoutCard>, Failure> {
        let rows = self.store.finished_workouts()?;
        let rows =
            rows.iter().rev().filter(|row| before.is_none_or(|at| ms(row.started_at_ms) < at));
        let mut cards = Vec::new();
        for row in rows.take(limit.min(200) as usize) {
            cards.extend(self.workout_card(&row.id, shown)?);
        }
        Ok(cards)
    }

    pub(crate) fn discarded(&self) -> Result<Vec<WorkoutCard>, Failure> {
        let shown = self.shown()?;
        let mut cards = Vec::new();
        for row in self.store.discarded_workouts()?.iter().rev() {
            cards.extend(self.workout_card(&row.id, &shown)?);
        }
        Ok(cards)
    }

    /// Exercises by a part of their name: those of the stored programs, then those of
    /// the lifter's own workouts.
    pub(crate) fn exercises(&self, search: &str) -> Result<Vec<ExerciseName>, Failure> {
        let language = self.language()?;
        let search = search.trim().to_lowercase();
        let mut found: BTreeMap<String, ExerciseName> = BTreeMap::new();
        let mut add = |exercise: &Exercise| {
            let name = exercise_name(exercise, &language);
            if name.name.to_lowercase().contains(&search) || name.id.contains(&search) {
                found.entry(name.id.clone()).or_insert(name);
            }
        };
        for card in self.programs_full()? {
            let weeks = card.blocks.iter().flat_map(|block| &block.weeks);
            let slots = weeks.flat_map(|week| &week.days).flat_map(|day| &day.slots);
            slots.for_each(|slot| add(&slot.exercise));
        }
        for row in self.store.finished_workouts()?.iter().rev().take(LAST_TIME_REACH) {
            if let Some(workout) = self.store.workout_now(&row.id)? {
                workout.entries.iter().for_each(|entry| add(&entry.exercise));
            }
        }
        let mut found: Vec<_> = found.into_values().collect();
        found.sort_by_key(|a| a.name.to_lowercase());
        Ok(found)
    }
}

/// The differences of a correction, with the names the lifter knows.
fn differences(
    running: &Running,
    correction: &Correction,
    gym: &Place,
    language: &str,
) -> Vec<Difference> {
    let program = &running.program;
    let place = |place: &run::Place| PlaceView {
        round: place.week.round,
        block: place.week.block,
        week: place.week.week,
        done_days: place.done_days.iter().copied().collect(),
        finished: place.finished,
    };
    let found = correction.differences.iter().filter_map(|difference| {
        Some(match difference {
            run::Difference::Place { from, to } => {
                Difference::Place { from: place(from), to: place(to) }
            }
            run::Difference::Max { lift, from, to } => {
                let (name, kind) = lift_named(program, Some(lift), language);
                Difference::Max { name, kind, from: from.map(weight), to: to.map(weight) }
            }
            run::Difference::Working { track, .. } => {
                // As on the summary: what the next workout asks for.
                let next = |state| run::next_weight(program, state, track, gym).map(weight);
                let (from, to) = (next(&correction.before), next(&correction.after));
                if from == to {
                    return None;
                }
                Difference::Working { name: track_name(program, track, language), from, to }
            }
            run::Difference::Stage { track, from, to } => Difference::Stage {
                name: track_name(program, track, language),
                from: stage_name(program, track, from, language),
                to: stage_name(program, track, to, language),
            },
            run::Difference::Asked(proposal) => {
                Difference::Asked(proposal_view(program, &correction.after, proposal, language))
            }
            run::Difference::NotAsked(proposal) => {
                Difference::NotAsked(proposal_view(program, &correction.before, proposal, language))
            }
        })
    });
    found.collect()
}

/// A track is shown by the name of the first exercise that uses it.
pub(crate) fn track_name(program: &Program, track: &str, language: &str) -> String {
    let weeks = program.blocks.iter().flat_map(|block| &block.weeks);
    let mut slots = weeks.flat_map(|week| &week.days).flat_map(|day| &day.slots);
    let slot = slots.find(|slot| slot.track.as_deref() == Some(track));
    slot.map_or(track.to_string(), |slot| slot.exercise.name.in_language(language).to_string())
}

pub(crate) fn stage_name(program: &Program, track: &str, stage: &str, language: &str) -> String {
    let known = program.tracks.iter().find(|known| known.id == track);
    let stage_of = known.and_then(|known| known.stages.iter().find(|s| s.id == stage));
    stage_of.map_or(stage, |stage| stage.title(language)).to_string()
}

fn title(workout: &Workout, program: Option<&Program>, language: &str) -> String {
    let day = workout
        .source
        .as_ref()
        .zip(program)
        .and_then(|(source, program)| day_of(program, source.day));
    day.map_or(String::new(), |day| day.name.in_language(language).to_string())
}

/// The run as it was just before this workout: every event that stands before it. For a
/// workout that is not finished, that is every event.
fn before(running: &Running, workout: &str) -> Timeline {
    let events = running.timeline.events();
    let is_it =
        |timed: &run::Timed| matches!(timed.event, run::Event::Workout(_)) && timed.id == workout;
    let until = events.iter().position(is_it).unwrap_or(events.len());
    Timeline::new(events[..until].to_vec())
}

/// The suggestions the workout was started from, with their explanations, by set id.
///
/// They are calculated again from the run as it was before the workout. A set whose
/// suggestion no longer has the weight the workout kept is left out: the workout shows
/// what the lifter was really given.
fn suggested<'a>(
    workout: &'a Workout,
    running: Option<&Running>,
    place: &Place,
) -> BTreeMap<&'a str, Target> {
    let mut found = BTreeMap::new();
    let Some((running, source)) = running.zip(workout.source.as_ref()) else { return found };
    let state =
        before(running, &workout.id).replay(&running.program, &running.run.checkpoint).state;
    let Some(plan) = plan_day(&running.program, &state, source.day, place) else { return found };
    for entry in &workout.entries {
        let Some(slot) = entry.slot.and_then(|slot| plan.slots.get(slot as usize)) else {
            continue;
        };
        let equipment = place.equipment_for(&entry.exercise.id);
        for set in &entry.sets {
            // `from_day` names the sets of a slot `e<slot>s<place>`, from 1.
            let prefix = format!("e{}s", slot.slot + 1);
            let index = set.id.strip_prefix(&prefix).and_then(|n| n.parse::<usize>().ok());
            let planned = index.and_then(|n| slot.sets.get(n.checked_sub(1)?));
            if let (Some(planned), Some(kept)) = (planned, set.planned)
                && planned.target.weight() == kept.weight
            {
                found.insert(set.id.as_str(), target(equipment, &planned.target));
            }
        }
    }
    found
}

/// What the program did with a finished workout.
/// The weight of the heaviest work set of `track` in a finished workout: as planned, or as
/// lifted where the program left it open.
fn weight_today(program: &Program, workout: &run::Workout, track: &str) -> Option<Weight> {
    let day = day_of(program, workout.day)?;
    let uses = |slot: &u32| {
        day.slots.get(*slot as usize).is_some_and(|slot| slot.track.as_deref() == Some(track))
    };
    let slots = workout.slots.iter().filter(|slot| uses(&slot.slot));
    let work = slots.flat_map(|slot| &slot.sets).filter(|set| set.role == PlanRole::Work);
    let heaviest = |weights: &mut dyn Iterator<Item = Weight>| weights.max_by_key(|w| w.mass());
    heaviest(&mut work.clone().filter_map(|set| set.planned?.weight))
        .or_else(|| heaviest(&mut work.filter_map(|set| set.done?.weight)))
}

/// The state of the run right after the event `index`.
fn state_after(running: &Running, index: usize) -> Cow<'_, State> {
    let events = running.timeline.events();
    if index + 1 == events.len() {
        return Cow::Borrowed(running.state());
    }
    let mut state = run::start(&running.program, &running.run.checkpoint);
    for timed in &events[..=index] {
        run::apply(&running.program, &mut state, &timed.event);
    }
    Cow::Owned(state)
}

fn effects(running: &Running, workout: &str, place: &Place, language: &str) -> Vec<Effect> {
    let events = running.timeline.events();
    let is_it =
        |timed: &run::Timed| matches!(timed.event, run::Event::Workout(_)) && timed.id == workout;
    let Some(index) = events.iter().position(is_it) else { return Vec::new() };
    let program = &running.program;
    let log = running.replay.log.get(index).map_or(&[][..], Vec::as_slice);
    let state = state_after(running, index);
    let run::Event::Workout(today) = &events[index].event else { return Vec::new() };
    let moves = |effect: &run::Effect, of: &str| matches!(effect, run::Effect::Working { track, .. } if track == of);
    log.iter()
        .enumerate()
        .filter_map(|(at, effect)| match effect {
            run::Effect::Working { track, .. } => {
                // A weight the lifter chose is first taken over and then moved by the
                // rules; only where it ends counts.
                if log[at + 1..].iter().any(|later| moves(later, track)) {
                    return None;
                }
                let to = run::next_weight(program, &state, track, place)?;
                let from = weight_today(program, today, track);
                let name = track_name(program, track, language);
                Some(Effect::Working { name, from: from.map(weight), to: weight(to) })
            }
            run::Effect::Stage { track, from, to } => Some(Effect::Stage {
                name: track_name(program, track, language),
                from: stage_name(program, track, from, language),
                to: stage_name(program, track, to, language),
            }),
            run::Effect::Max { lift, from, to } => {
                let (name, kind) = lift_named(program, Some(lift), language);
                Some(Effect::Max { name, kind, from: from.map(weight), to: weight(*to) })
            }
            run::Effect::Proposed(proposal) => {
                Some(Effect::Asked(proposal_view(program, running.state(), proposal, language)))
            }
            run::Effect::Week { .. } => Some(Effect::WeekDone),
            run::Effect::Finished => Some(Effect::ProgramDone),
            _ => None,
        })
        .collect()
}
