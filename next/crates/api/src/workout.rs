//! Workouts: starting one, changing it, and showing it.

use std::borrow::Cow;
use std::collections::BTreeMap;

use fittin_core::{Equipment, Ratio, Unusual, Weight, WorkingLoad, unusual};
use fittin_engine::run::{self, Correction, DayRef, State, correction};
use fittin_library::Library;
use fittin_plan::program::{Exercise, Load, Program, Role as PlanRole, Then};
use fittin_session::{self as session, Command, On, Record, Start, Workout, from_day};
use fittin_store::workouts::Pushed;

use crate::convert::{
    bad, core_day_place, core_dropped, core_ms, core_observed, core_role, core_weight,
    core_weight_or_none, done, dropped, explained, ms, observed, performed, plate_changes,
    plates_for, reps, role, share, step_at, target, target_of_copy, weight,
};
use crate::exercises::chosen;
use crate::home::{Running, day_of, drop_sets, proposal_view, waits};
use crate::last_time::{Sought, work_of};
use crate::numbers::{set_e1rm, timed, totals};
use crate::place::Place;
use crate::program::lift_named;
use crate::warm_ups::Planner;
use crate::wire::{
    CardLine, Change, DayPlace, Difference, Effect, EntryView, Failure, IgnoredChange, IgnoredWhy,
    PlaceView, PlannedSet, RestView, Role, SetView, Status, Target, UnusualWeight, WorkoutCard,
    WorkoutProgram, WorkoutView,
};
use crate::{Core, Shown};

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
        session::Why::Planned => IgnoredWhy::Planned,
        session::Why::NotDone => IgnoredWhy::NotDone,
    }
}

/// The id of a new set or entry. The app makes it; an empty one is a mistake of the app.
fn new_id(id: &str) -> Result<String, Failure> {
    if id.is_empty() {
        return Err(bad("a new set or exercise needs an id"));
    }
    Ok(id.to_string())
}

pub(crate) fn change(change: &Change, library: &Library) -> Result<session::Change, Failure> {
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
        Change::AddEntry { entry, after, exercise: name } => To::AddEntry {
            entry: new_id(entry)?,
            after: after.clone(),
            exercise: chosen(library, name)?,
        },
        Change::RemoveEntry { entry } => To::RemoveEntry { entry: entry.clone() },
        Change::Move { entry, after } => To::Move { entry: entry.clone(), after: after.clone() },
        Change::Swap { entry, exercise: name, rest } => {
            To::Swap { entry: entry.clone(), exercise: chosen(library, name)?, rest: new_id(rest)? }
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
        Change::Role { set, role } => To::Role { set: set.clone(), role: core_role(*role) },
        Change::Drops { set, done } => To::Drops {
            set: set.clone(),
            done: done.iter().map(core_dropped).collect::<Result<_, _>>()?,
        },
        Change::Observe { set, observed } => {
            To::Observe { set: set.clone(), observed: core_observed(observed) }
        }
        Change::Rest { entry, seconds } => {
            To::Rest { entry: entry.clone(), seconds: rest_seconds(*seconds)? }
        }
    })
}

/// The longest rest an exercise can have.
const MAX_REST: u32 = 3600;

fn rest_seconds(seconds: Option<u32>) -> Result<Option<u32>, Failure> {
    match seconds {
        Some(seconds) if !(1..=MAX_REST).contains(&seconds) => {
            Err(bad(format!("a rest is 1 to {MAX_REST} seconds, not {seconds}")))
        }
        seconds => Ok(seconds),
    }
}

/// The setting with the lifter's own rest for an exercise.
fn rest_setting(exercise: &str) -> String {
    format!("rest:{exercise}")
}

fn rest_view(workout: &Workout) -> Option<RestView> {
    workout.rest().map(|rest| RestView {
        set: rest.set.id.clone(),
        entry: rest.entry.id.clone(),
        since: ms(rest.since),
        planned: rest.planned,
    })
}

/// The weight of a set: as it was done, or as it is meant.
fn weight_of(set: &session::Set) -> Option<Weight> {
    set.done.map_or(set.aim.weight, |done| done.weight)
}

/// What a back-off should weigh by its top set as it is, not rounded. `None` for a set that
/// weighs what was planned.
fn from_top_set(workout: &Workout, set: &session::Set) -> Option<WorkingLoad> {
    let (share, rpe) = workout.share_of_top_set(&set.id)?;
    let top = weight_of(workout.top_set_of(&set.id)?)?;
    Some(WorkingLoad::percent_of_top_set(top, share, rpe))
}

/// The weight for a load, with what there is here.
fn made(load: WorkingLoad, equipment: Option<&Equipment>) -> Weight {
    match equipment {
        Some(equipment) => load.on(equipment).total(),
        None => load.exact().to_weight(load.unit()),
    }
}

/// The sets a change is about, for finding the back-offs to move with them.
fn touched(change: &session::Change) -> Option<&str> {
    use session::Change as C;
    match change {
        C::Record { set, .. } | C::Clear { set } | C::Aim { set, .. } | C::Observe { set, .. } => {
            Some(set)
        }
        _ => None,
    }
}

/// A back-off follows the top set as it was lifted: the changes that move the aim of the
/// back-offs of every top set this command touches. They go into the same command, so one
/// undo takes all of it back. A back-off that also depends on the rating goes back to its
/// planned weight with it, and is left alone once the lifter gave it another weight.
fn back_off_aims(record: &Record, command: &Command, place: &Place) -> Vec<session::Change> {
    let mut after = record.clone();
    if !after.push(command.clone()) {
        return Vec::new();
    }
    let (before, workout) = (record.workout(), after.workout());
    let mut aims = Vec::new();
    for top in command.changes.iter().filter_map(touched) {
        let Some((entry, _)) = workout.set(top) else { continue };
        let equipment = place.equipment_for(&entry.exercise);
        // What it should weigh, in the workout as it was or is.
        let meant = |workout: &Workout, set: &session::Set| match from_top_set(workout, set) {
            Some(load) => Some(made(load, equipment)),
            None => set.planned.and_then(|planned| planned.weight),
        };
        for back_off in workout.back_offs_of(top) {
            let own = back_off.rated.is_some() && back_off.aim.weight != meant(&before, back_off);
            // Without a weight the top set moves nothing.
            let known = back_off.rated.is_some() || from_top_set(&workout, back_off).is_some();
            if own || !known {
                continue;
            }
            let to = meant(&workout, back_off);
            if back_off.aim.weight != to {
                aims.push(session::Change::Aim {
                    set: back_off.id.clone(),
                    weight: to,
                    reps: back_off.aim.reps,
                });
            }
        }
    }
    aims
}

impl Core {
    pub(crate) fn start_workout(&mut self, id: &str, day: Option<u32>) -> Result<(), Failure> {
        let at = self.now_ms();
        let Some(day) = day else {
            return self.start_from(id, |_| Ok(Start { at, ..Start::default() }));
        };
        self.start_from(id, |core| {
            core.start_of_day(|running| Ok(DayRef { week: running.state().week, day }))
        })
    }

    pub(crate) fn start_released(&mut self, id: &str, at: DayPlace) -> Result<(), Failure> {
        let day = core_day_place(at);
        self.start_from(id, |core| core.start_of_day(|running| waits(running, day).map(|()| day)))
    }

    /// Starts a workout, unless one with this id is there: then it was asked twice.
    pub(crate) fn start_from(
        &mut self,
        id: &str,
        start: impl FnOnce(&Self) -> Result<Start, Failure>,
    ) -> Result<(), Failure> {
        if id.is_empty() {
            return Err(bad("a workout needs an id"));
        }
        if self.store.workout(id)?.is_none() {
            let mut start = start(self)?;
            let shown = self.shown()?;
            for entry in &mut start.entries {
                if let Some(own) = self.own_rest(&shown.known_id(&entry.exercise))? {
                    entry.rest_seconds = Some(own);
                }
            }
            let start = Start { gym: Some(self.active_gym()?.id), ..start };
            self.store.add_workout(&Record::new(id, start))?;
        }
        Ok(())
    }

    fn start_of_day(
        &self,
        day: impl FnOnce(&Running) -> Result<DayRef, Failure>,
    ) -> Result<Start, Failure> {
        let Some(running) = self.current()? else {
            return Err(bad("no program is being run"));
        };
        let at = day(&running)?;
        let (place, shown) = (self.place()?, self.shown()?);
        let plan = self.planner(&place, &shown)?.plan(&running.program, running.state(), at);
        let Some(plan) = plan else {
            return Err(bad(format!("this week has no day {}", at.day)));
        };
        Ok(from_day(&running.program, &plan, &running.run.id, self.now_ms()))
    }

    /// The rest the lifter always takes with the exercise, in seconds.
    fn own_rest(&self, exercise: &str) -> Result<Option<u32>, Failure> {
        let setting = self.store.setting(&rest_setting(exercise))?;
        // Empty when the lifter went back to what the program says.
        Ok(setting.and_then(|text| text.parse().ok()))
    }

    pub(crate) fn set_rest(&mut self, exercise: &str, seconds: Option<u32>) -> Result<(), Failure> {
        let seconds = rest_seconds(seconds)?;
        let known = self.shown()?.known_id(&self.written(exercise)?);
        let text = seconds.map_or(String::new(), |seconds| seconds.to_string());
        let now = self.now_ms();
        self.store.set_setting(&rest_setting(&known), &text, now)?;
        Ok(())
    }

    pub(crate) fn save_setup(
        &mut self,
        workout: &str,
        entry: &str,
        text: &str,
    ) -> Result<(), Failure> {
        let Some(record) = self.store.workout(workout)? else {
            return Err(bad(format!("there is no workout {workout}")));
        };
        let workout = record.workout();
        // A finished one shows the gym it was done in.
        if workout.status() != session::Status::Open {
            return Err(bad("the workout is not open"));
        }
        let Some(entry) = workout.entries.iter().find(|known| known.id == entry) else {
            return Err(bad(format!("the workout has no entry {entry}")));
        };
        let exercise = self.shown()?.known_id(&entry.exercise);
        self.note_setup(&exercise, text.trim())
    }

    /// The lifter's own rests for the exercises that come into the workout with these
    /// changes, as changes to go with them.
    fn own_rests(&self, changes: &[session::Change]) -> Result<Vec<session::Change>, Failure> {
        let shown = self.shown()?;
        let mut rests = Vec::new();
        for change in changes {
            if let session::Change::AddEntry { entry, exercise, .. } = change
                && let Some(own) = self.own_rest(&shown.known_id(exercise))?
            {
                rests.push(session::Change::Rest { entry: entry.clone(), seconds: Some(own) });
            }
        }
        Ok(rests)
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
        let library = self.store.library()?;
        let changes = changes.iter().map(|one| change(one, &library));
        let mut changes = changes.collect::<Result<Vec<_>, _>>()?;
        changes.extend(self.own_rests(&changes)?);
        let mut command = Command { id: id.to_string(), at: self.now_ms(), changes };
        let place = self.place()?;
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
        let shown = self.shown()?;
        let Some(record) = self.store.workout(workout)? else {
            return Err(bad(format!("there is no workout {workout}")));
        };
        let command = self.whole_command(&record, "preview", changes)?;
        let Some((running, correction)) = self.correction(&record, &command)? else {
            return Ok(Vec::new());
        };
        Ok(differences(&running, &correction, &self.place()?, &shown))
    }

    pub(crate) fn command_keeping(
        &mut self,
        workout: &str,
        id: &str,
        changes: &[Change],
    ) -> Result<WorkoutView, Failure> {
        let record = self.record(workout)?;
        let command = self.whole_command(&record, id, changes)?;
        let Some((running, correction)) = self.correction(&record, &command)? else {
            return self.command(workout, id, changes);
        };
        self.push_with(&command, &record, &running, correction.keep())?;
        self.workout_view(workout, Some(id))
    }

    /// Saves a command together with changes of the run it belongs to.
    fn push_with(
        &mut self,
        command: &Command,
        record: &Record,
        running: &Running,
        changes: Vec<run::Change>,
    ) -> Result<(), Failure> {
        let at = self.after_all(running);
        let id = &command.id;
        let changes = changes.into_iter().zip(0..);
        let changes: Vec<_> =
            changes.map(|(change, index)| (format!("{id}-keep-{index}"), at, change)).collect();
        self.store.push_command_keeping(&record.id, command, &running.run.id, &changes)?;
        Ok(())
    }

    /// After everything that happened, whatever the clock of this device says.
    pub(crate) fn after_all(&self, running: &Running) -> i64 {
        let last = running.timeline.events().last().map_or(0, |timed| timed.at);
        self.now_ms().max(last.saturating_add(1))
    }

    fn record(&self, workout: &str) -> Result<Record, Failure> {
        let record = self.store.workout(workout)?;
        record.ok_or_else(|| bad(format!("there is no workout {workout}")))
    }

    /// Puts a workout away and gives its day back to the program.
    pub(crate) fn release_workout(
        &mut self,
        workout: &str,
        id: &str,
    ) -> Result<WorkoutView, Failure> {
        let record = self.record(workout)?;
        let command = self.whole_command(&record, id, &[Change::Discard])?;
        let done_already = record.commands.iter().any(|known| known.id == id);
        match self.source_of(&record.workout())? {
            Some(running) if !done_already => {
                let changes = release_changes(&running, workout);
                self.push_with(&command, &record, &running, changes)?;
                self.workout_view(workout, Some(id))
            }
            _ => self.command(workout, id, &[Change::Discard]),
        }
    }

    /// The typed weight against the sets of last time and of today. What the program asks for,
    /// or less, is never a slip.
    pub(crate) fn check_weight(
        &self,
        workout: &str,
        set: &str,
        typed: crate::wire::Weight,
    ) -> Result<Option<UnusualWeight>, Failure> {
        let typed = core_weight(typed)?;
        let view = self.workout_view(workout, None)?;
        let entry = view.entries.iter().find(|entry| entry.sets.iter().any(|its| its.id == set));
        let entry = entry.ok_or_else(|| bad(format!("there is no set {set}")))?;
        let wanted = entry.sets.iter().filter(|its| its.id == set).filter_map(|its| its.aim_weight);
        for wanted in wanted {
            if typed.mass() <= core_weight(wanted)?.mass() {
                return Ok(None);
            }
        }
        let today = entry.sets.iter().filter(|its| its.role != Role::Warmup && its.id != set);
        let done = entry.last_time.iter().chain(today.filter_map(|its| its.done.as_ref()));
        let mut last: Option<Weight> = None;
        for done in done.filter_map(|done| done.weight) {
            let done = core_weight(done)?;
            if last.is_none_or(|last| done.mass() > last.mass()) {
                last = Some(done);
            }
        }
        Ok(last.and_then(|last| {
            let Unusual { times, instead } = unusual(typed, last)?;
            Some(UnusualWeight { last: weight(last), times, instead: instead.map(weight) })
        }))
    }

    pub(crate) fn preview_release(&self, workout: &str) -> Result<Vec<Difference>, Failure> {
        let record = self.record(workout)?;
        let Some(running) = self.source_of(&record.workout())? else { return Ok(Vec::new()) };
        let mut timeline = running.timeline.with_workout(workout, None);
        for (index, change) in release_changes(&running, workout).into_iter().enumerate() {
            let id = format!("preview-{index}");
            timeline = timeline.with_change(&id, self.after_all(&running), change);
        }
        let (program, checkpoint) = (&running.program, &running.run.checkpoint);
        let correction = correction(program, checkpoint, &running.timeline, &timeline);
        Ok(differences(&running, &correction, &self.place()?, &self.shown()?))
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
        // The suggestions were made in the gym it was started in. An open workout goes on
        // where the lifter is now.
        let started_in = self.place_of(record.start.gym.as_deref())?;
        let (suggested, stages) =
            suggested(workout, running.as_ref(), &self.planner(&started_in, &shown)?);
        let open = workout.status() == session::Status::Open;
        let place = if open { self.place()? } else { started_in };
        let from = running.as_ref().zip(workout.source.as_ref());
        let sought = workout.entries.iter().map(|entry| Sought {
            exercise: shown.known_id(&entry.exercise),
            work: from
                .zip(entry.slot)
                .and_then(|((running, source), slot)| work_of(&running.program, source.day, slot)),
        });
        let sought: Vec<Sought> = sought.collect();
        let last = self.last_times(&sought, &shown, Some(workout.started_at))?;

        let own_rests = workout.entries.iter().zip(&sought);
        let own_rests = own_rests.map(|(_, sought)| self.own_rest(&sought.exercise));
        let own_rests = own_rests.collect::<Result<Vec<_>, _>>()?;
        let known = workout.entries.iter().zip(last).zip(own_rests);
        let entries = known.map(|((entry, last), own_rest)| {
            let equipment = place.equipment_for(&entry.exercise);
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
                    drops: drop_sets(weight_of(set), &set.drops, equipment),
                }),
                back_off: workout.share_of_top_set(&set.id).map(|(of, _)| share(of)),
                aim_weight: set.aim.weight.map(weight),
                aim_from: from_top_set(workout, set)
                    .map(|load| explained(equipment, load))
                    .filter(|load| set.aim.weight.map(weight) == Some(load.weight)),
                aim_reps: set.aim.reps,
                plates: set.aim.weight.and_then(|aim| plates_for(equipment, aim)),
                done: set.done.map(done),
                done_at: set.done_at.map(ms),
                drops: set.dropped.iter().map(dropped).collect(),
                observed: observed(&set.observed),
                skipped: set.skipped,
                e1rm: set_e1rm(timed, set, shown.formula).map(weight),
                note: set.note.clone(),
                same_after: workout
                    .same_plan_after(&set.id)
                    .into_iter()
                    .map(|other| other.id.clone())
                    .collect(),
                step: set
                    .done
                    .map_or(set.aim.weight, |done| done.weight)
                    .and_then(|shown| step_at(equipment, shown)),
                plate_changes: before_it(entry, set).and_then(|before| {
                    plate_changes(equipment, on_the_bar(before)?, weight_of(set)?)
                }),
            });
            let loading = place.loading(&entry.exercise);
            EntryView {
                id: entry.id.clone(),
                exercise: shown.exercise_name(&entry.exercise),
                equipment: loading.kind.map(Into::into),
                per_hand: loading.per_hand,
                planned: entry.slot.is_some(),
                swapped_from: entry
                    .swapped_from
                    .as_ref()
                    .map(|planned| shown.exercise_name(planned)),
                superset: entry.superset.clone(),
                tier: entry.tier.clone(),
                rest_seconds: entry.rest_seconds,
                hint: entry.hint.in_language(language).to_string(),
                skipped: entry.skipped,
                note: entry.note.clone(),
                sets: sets.collect(),
                last_time: last.sets,
                last_time_at: last.at,
                last_time_other_day: last.other_day,
                own_rest,
                sets_next: from
                    .zip(entry.slot)
                    .and_then(|((running, source), slot)| {
                        sets_next(&running.program, source.day, slot, stages.get(&slot)?.as_deref())
                    })
                    .map(share),
                setup: place
                    .setup(&shown.known_id(&entry.exercise))
                    .unwrap_or_default()
                    .to_string(),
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
                .map_or_else(Vec::new, |running| effects(running, &workout.id, &place, &shown)),
            totals: totals(workout, &shown),
            records: self.records(workout, &shown)?,
            rest: rest_view(workout),
            program: self.program_then(workout, language)?,
        })
    }

    /// The program of the run with the version it was started with.
    fn program_then(
        &self,
        workout: &Workout,
        language: &str,
    ) -> Result<Option<WorkoutProgram>, Failure> {
        let Some(source) = &workout.source else { return Ok(None) };
        let Some(run) = self.store.run(&source.run)? else { return Ok(None) };
        let program = self.store.program(&run.program_id, run.program_version)?;
        Ok(program.map(|program| WorkoutProgram {
            name: program.name.in_language(language).to_string(),
            version: run.program_version as u32,
        }))
    }

    /// The workout as one line of a list. Nothing when it is not there.
    pub(crate) fn workout_card(
        &self,
        id: &str,
        shown: &Shown,
    ) -> Result<Option<WorkoutCard>, Failure> {
        let Some(workout) = self.store.workout_now(id)? else { return Ok(None) };
        let program = self.program_of(&workout)?;
        Ok(Some(card_of(&workout, program.as_deref(), shown)))
    }

    /// What a workout is called: the name of its day.
    pub(crate) fn title_of(&self, workout: &Workout, shown: &Shown) -> Result<String, Failure> {
        let program = self.program_of(workout)?;
        Ok(title(workout, program.as_deref(), &shown.language))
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

    /// The exercise the app means by its id alone: as the open workouts or the current
    /// program have it, because they may say what it is loaded with.
    pub(crate) fn written(&self, id: &str) -> Result<Exercise, Failure> {
        for row in self.store.open_workouts()? {
            let Some(workout) = self.store.workout_now(&row.id)? else { continue };
            if let Some(entry) = workout.entries.iter().find(|entry| entry.exercise.id == id) {
                return Ok(entry.exercise.clone());
            }
        }
        if let Some(running) = self.current()? {
            let weeks = running.program.blocks.iter().flat_map(|block| &block.weeks);
            let mut slots = weeks.flat_map(|week| &week.days).flat_map(|day| &day.slots);
            if let Some(slot) = slots.find(|slot| slot.exercise.id == id) {
                return Ok(slot.exercise.clone());
            }
        }
        Ok(Exercise::named(id, ""))
    }
}

/// The set before this one that was, or will be, done.
fn before_it<'e>(entry: &'e session::Entry, set: &session::Set) -> Option<&'e session::Set> {
    let before = entry.sets.iter().take_while(|other| other.id != set.id);
    before.filter(|other| !other.skipped).last()
}

/// What a set leaves on the bar: the last of its drops, or else its own weight.
fn on_the_bar(set: &session::Set) -> Option<Weight> {
    match set.dropped.last() {
        Some(last) => last.weight,
        None => weight_of(set),
    }
}

/// The differences of a correction, with the names the lifter knows.
pub(crate) fn differences(
    running: &Running,
    correction: &Correction,
    gym: &Place,
    shown: &Shown,
) -> Vec<Difference> {
    let language = shown.language.as_str();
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
                Difference::Working { name: track_name(program, track, shown), from, to }
            }
            run::Difference::Stage { track, from, to } => Difference::Stage {
                name: track_name(program, track, shown),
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
pub(crate) fn track_name(program: &Program, track: &str, shown: &Shown) -> String {
    let weeks = program.blocks.iter().flat_map(|block| &block.weeks);
    let mut slots = weeks.flat_map(|week| &week.days).flat_map(|day| &day.slots);
    let slot = slots.find(|slot| slot.track.as_deref() == Some(track));
    slot.map_or(track.to_string(), |slot| shown.title(&slot.exercise))
}

pub(crate) fn stage_name(program: &Program, track: &str, stage: &str, language: &str) -> String {
    let known = program.tracks.iter().find(|known| known.id == track);
    let stage_of = known.and_then(|known| known.stages.iter().find(|s| s.id == stage));
    stage_of.map_or(stage.to_string(), |stage| stage.title(language))
}

pub(crate) fn card_of(workout: &Workout, program: Option<&Program>, shown: &Shown) -> WorkoutCard {
    let lines = workout.entries.iter().filter(|entry| !entry.skipped).map(|entry| {
        let work = entry.sets.iter().filter(|set| set.role == PlanRole::Work);
        let best = work
            .clone()
            .filter(|set| set.done.is_some())
            .max_by_key(|set| set.done.map(|done| (done.weight.map(|w| w.mass()), done.reps)));
        CardLine {
            name: shown.title(&entry.exercise),
            tier: entry.tier.clone(),
            sets_done: work.clone().filter(|set| set.done.is_some()).count() as u32,
            sets: work.count() as u32,
            best: best.and_then(|set| set.done).map(done),
            e1rm: best.and_then(|set| set_e1rm(timed(entry), set, shown.formula)).map(weight),
        }
    });
    WorkoutCard {
        id: workout.id.clone(),
        status: status(workout),
        started_at: ms(workout.started_at),
        finished_at: workout.finished_at.map(ms),
        discarded_at: workout.discarded_at.map(ms),
        title: title(workout, program, &shown.language),
        lines: lines.collect(),
        totals: totals(workout, shown),
        rest: rest_view(workout),
    }
}

pub(crate) fn title(workout: &Workout, program: Option<&Program>, language: &str) -> String {
    let day = workout
        .source
        .as_ref()
        .zip(program)
        .and_then(|(source, program)| day_of(program, source.day));
    day.map_or_else(|| workout.title.clone(), |day| day.name.in_language(language).to_string())
}

/// The state of the run just before this workout: after every event that stands before it.
/// For a workout that is not finished, that is every event.
fn state_before<'r>(running: &'r Running, workout: &str) -> Cow<'r, State> {
    let events = running.timeline.events();
    let is_it =
        |timed: &run::Timed| matches!(timed.event, run::Event::Workout(_)) && timed.id == workout;
    let until = events.iter().position(is_it).unwrap_or(events.len());
    state_after(running, until)
}

/// The suggestions the workout was started from, with their explanations, by set id.
///
/// They are calculated again from the run as it was before the workout. A set whose
/// suggestion no longer has the weight the workout kept is left out: the workout shows
/// what the lifter was really given. With them the stage each slot was in.
fn suggested<'a>(
    workout: &'a Workout,
    running: Option<&Running>,
    planner: &Planner,
) -> (BTreeMap<&'a str, Target>, BTreeMap<u32, Option<String>>) {
    let (mut found, mut stages) = Default::default();
    let Some((running, source)) = running.zip(workout.source.as_ref()) else {
        return (found, stages);
    };
    let state = state_before(running, &workout.id);
    let Some(plan) = planner.plan(&running.program, &state, source.day) else {
        return (found, stages);
    };
    stages.extend(plan.slots.iter().map(|slot| (slot.slot, slot.stage.clone())));
    for entry in &workout.entries {
        let Some(slot) = entry.slot.and_then(|slot| plan.slots.get(slot as usize)) else {
            continue;
        };
        let equipment = planner.place.equipment_for(&entry.exercise);
        // `from_day` names the sets of a slot `e<slot>s<place>`, from 1, and warm-ups with a w.
        let warm_ups = slot.warm_ups.iter().zip(1..).map(|(set, at)| (('w', at), set));
        let sets = slot.sets.iter().zip(1..).map(|(set, at)| (('s', at), set));
        let planned: BTreeMap<String, &run::PlannedSet> = warm_ups
            .chain(sets)
            .map(|((kind, at), set)| (format!("e{}{kind}{at}", slot.slot + 1), set))
            .collect();
        for set in &entry.sets {
            let planned = planned.get(&set.id);
            if let (Some(planned), Some(kept)) = (planned, set.planned)
                && planned.target.weight() == kept.weight
            {
                found.insert(set.id.as_str(), target(equipment, &planned.target));
            }
        }
    }
    (found, stages)
}

/// The share of what is lifted in this slot that its rules go on with, when the program
/// itself gives no weight for its work sets.
fn sets_next(program: &Program, day: DayRef, slot: u32, stage: Option<&str>) -> Option<Ratio> {
    let slot = day_of(program, day)?.slots.get(slot as usize)?;
    let track = program.tracks.iter().find(|track| Some(&track.id) == slot.track.as_ref())?;
    let stage = track.stages.iter().find(|its| Some(its.id.as_str()) == stage)?;
    let own = |own: bool| own.then_some(());
    let groups = own(!slot.sets.is_empty()).map_or(&stage.groups, |()| &slot.sets);
    let rules = own(!slot.rules.is_empty()).map_or(&stage.rules, |()| &slot.rules);
    let mut work = groups.iter().filter(|group| group.role == PlanRole::Work);
    if !work.all(|group| group.load == Load::Open) {
        return None;
    }
    rules.iter().flat_map(|rule| &rule.then).find_map(|then| match then {
        Then::TakeLifted(share) => Some(*share),
        _ => None,
    })
}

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

/// What else happens to the run when the day of a workout is given back.
///
/// Without the workout its week is not done, so the run would go back there. That is right
/// while nothing was done since. After that it would take the later weeks away: the run then
/// stays where it is, and the day waits on its own.
fn release_changes(running: &Running, workout: &str) -> Vec<run::Change> {
    let events = running.timeline.events();
    let index = events
        .iter()
        .position(|timed| matches!(timed.event, run::Event::Workout(_)) && timed.id == workout);
    let Some(index) = index else { return Vec::new() };
    let run::Event::Workout(done) = &events[index].event else { return Vec::new() };
    let day = done.day;
    let moved_on = |event: &run::Event| match event {
        run::Event::Workout(later) => later.day.week > day.week,
        run::Event::Change(change) => matches!(
            change,
            run::Change::SkipDay { .. } | run::Change::GoTo { .. } | run::Change::Place(_)
        ),
    };
    let later = events[index..].iter().any(|timed| moved_on(&timed.event));
    if running.state().week == day.week || !later {
        return Vec::new();
    }
    vec![run::Change::Place(running.state().place()), run::Change::Release(day)]
}

/// The state of the run after so many of its events.
fn state_after(running: &Running, count: usize) -> Cow<'_, State> {
    let events = running.timeline.events();
    if events.len() == count {
        return Cow::Borrowed(running.state());
    }
    let mut state = run::start(&running.program, &running.run.checkpoint);
    for timed in &events[..count] {
        run::apply(&running.program, &mut state, &timed.event);
    }
    Cow::Owned(state)
}

/// What the program did with a finished workout.
fn effects(running: &Running, workout: &str, place: &Place, shown: &Shown) -> Vec<Effect> {
    let language = shown.language.as_str();
    let events = running.timeline.events();
    let is_it =
        |timed: &run::Timed| matches!(timed.event, run::Event::Workout(_)) && timed.id == workout;
    let Some(index) = events.iter().position(is_it) else { return Vec::new() };
    let program = &running.program;
    let log = running.replay.log.get(index).map_or(&[][..], Vec::as_slice);
    let state = state_after(running, index + 1);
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
                let name = track_name(program, track, shown);
                Some(Effect::Working { name, from: from.map(weight), to: weight(to) })
            }
            run::Effect::Stage { track, from, to } => Some(Effect::Stage {
                name: track_name(program, track, shown),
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
