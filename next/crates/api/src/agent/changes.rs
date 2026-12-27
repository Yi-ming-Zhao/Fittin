//! The changes the model proposes: what the lifter sees before they decide, making the
//! change, and taking it back.
//!
//! A proposal is made from the arguments of the call each time it is looked at before the
//! decision. When it does not come out the same any more, the data has changed, and the
//! lifter is not asked to confirm something they did not see.
//!
//! The id of a proposal is also the id of the change it makes, so confirming it twice makes
//! it once.

use fittin_agent::proposal::{Proposal, State};
use fittin_agent::tools::{
    self, Ask, CorrectionArgs, DeleteProgramArgs, DeleteWorkoutArgs, MaxArgs, NewProgramArgs,
    NewWorkoutArgs, PreferenceArgs, ProgramChangeArgs, SkipArgs, WorkingArgs,
};
use fittin_core::Loads;
use fittin_engine::run::{self, correction, working_weight};
use fittin_plan::program::{Exercise, Program};
use fittin_session::{Command, Record, Start};
use serde::{Deserialize, Serialize};
use serde_json::{Value, json};

use super::own::{exercise_id, palette_id};
use super::{MOST_OF_PREFERENCE, No, dates, no};
use crate::Core;
use crate::convert::{self, bad, core_weight, ms, weight};
use crate::home::Running;
use crate::numbers::offset_ms;
use crate::wire::{
    AgentChange, AgentProposal, Change, ChangeLabel, ChangeRow, ChangeValue, Difference, DoneSet,
    EntryView, ExerciseName, Failure, MaxKind, ProgramCopy, ProgramForm, ProposalState, Reps,
    Response, Role, SetView, Status, Weight,
};
use crate::workout::{change as session_change, differences, track_name};

/// The most a max or a working weight may be moved to, in either unit.
const MOST_WEIGHT: f64 = 1_500.0;

/// What is stored of a proposal, next to the call it answers (`tool` and `arguments`) and
/// what takes it back (`undo`). A new field needs a default.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub(super) struct Doc {
    kind: AgentChange,
    #[serde(default)]
    subject: String,
    #[serde(default)]
    why: String,
    rows: Vec<ChangeRow>,
    /// [`Difference`]s. Only needed while the proposal waits.
    #[serde(default)]
    effects: Value,
    /// Where a changed program goes.
    #[serde(default)]
    copy: Option<ProgramCopy>,
}

/// What takes a confirmed change back.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
#[serde(rename_all = "snake_case")]
pub(super) enum Undo {
    /// A change of this run.
    Run {
        run: String,
    },
    /// A command of this workout.
    Command {
        workout: String,
    },
    /// A workout that was added.
    Workout {
        workout: String,
    },
    Preference {
        id: String,
    },
    /// A program that was added.
    NewProgram {
        id: String,
    },
    /// The program as it was before it was changed or deleted.
    Program {
        before: Box<Program>,
    },
    /// An exercise that was added.
    NewExercise {
        id: String,
    },
    /// The exercise as it was before it was changed or deleted.
    Exercise {
        before: Box<fittin_library::Exercise>,
    },
    /// A palette that was added, or as it was before, and the one the app had on.
    Palette {
        id: String,
        #[serde(default)]
        before: Option<Box<fittin_look::Palette>>,
        #[serde(default)]
        worn: Option<String>,
    },
    /// A measurement of the body that was added.
    NewMeasurement {
        id: String,
    },
    /// The measurement as it was before it was changed or deleted.
    Measurement {
        before: Box<fittin_body::Measurement>,
    },
}

/// The proposal as the app shows it. `None` when it was written by another version and
/// cannot be read.
pub(super) fn view(proposal: &Proposal) -> Option<AgentProposal> {
    let doc: Doc = serde_json::from_value(proposal.doc.clone()).ok()?;
    let waits = proposal.state == State::Waiting;
    let effects = if waits { serde_json::from_value(doc.effects).ok()? } else { Vec::new() };
    Some(AgentProposal {
        id: proposal.id.clone(),
        at: ms(proposal.at),
        kind: doc.kind,
        subject: doc.subject,
        why: doc.why,
        rows: doc.rows,
        effects,
        state: match proposal.state {
            State::Waiting => ProposalState::Waiting,
            State::Confirmed => ProposalState::Confirmed,
            State::Rejected => ProposalState::Rejected,
            State::Outdated => ProposalState::Outdated,
            State::Undone => ProposalState::Undone,
        },
        decided_at: proposal.decided_at.map(ms),
        can_undo: proposal.state == State::Confirmed && proposal.doc.get("undo").is_some(),
        copy: doc.copy.filter(|_| waits),
    })
}

pub(super) fn row(
    label: ChangeLabel,
    before: Option<ChangeValue>,
    after: Option<ChangeValue>,
) -> ChangeRow {
    ChangeRow { label, before, after }
}

/// The reason in the words of the model, on one line.
fn reason(why: &str) -> String {
    let words = why.split_whitespace().collect::<Vec<_>>().join(" ");
    match words.char_indices().nth(400) {
        Some((at, _)) => format!("{}…", &words[..at]),
        None => words,
    }
}

impl Core {
    /// What the lifter is shown. Nothing is changed.
    pub(super) fn propose(&self, id: &str, ask: &Ask, offset_minutes: i32) -> Result<Doc, No> {
        let (kind, subject, why, rows, effects) = match ask {
            Ask::ProposeWorking(args) => self.propose_working(args)?,
            Ask::ProposeMax(args) => self.propose_max(args)?,
            Ask::ProposeSkip(args) => self.propose_skip(args)?,
            Ask::ProposeCorrection(args) => self.propose_correction(args)?,
            Ask::ProposeWorkout(args) => self.propose_workout(id, args, offset_minutes)?,
            Ask::ProposeDeleteWorkout(args) => self.propose_delete_workout(args)?,
            Ask::ProposePreference(args) => self.propose_preference(args)?,
            Ask::ProposeNewProgram(args) => self.propose_new_program(args)?,
            Ask::ProposeProgramChange(args) => self.propose_program_change(args)?,
            Ask::ProposeDeleteProgram(args) => self.propose_delete_program(args)?,
            Ask::ProposeExercise(args) => self.propose_exercise(id, args)?,
            Ask::ProposeDeleteExercise(args) => self.propose_delete_exercise(args)?,
            Ask::ProposePalette(args) => self.propose_palette(id, args)?,
            Ask::ProposeDeletePalette(args) => self.propose_delete_palette(args)?,
            Ask::ProposeMeasurement(args) => self.propose_measurement(args, offset_minutes)?,
            Ask::ProposeDeleteMeasurement(args) => self.propose_delete_measurement(args)?,
            _ => return no("this tool does not propose"),
        };
        let effects = serde_json::to_value(effects).unwrap_or_default();
        let copy = match ask {
            Ask::ProposeProgramChange(args) => self.copy_of(args.program.as_deref())?,
            _ => None,
        };
        Ok(Doc { kind, subject, why: reason(why), rows, effects, copy })
    }

    /// Makes the change the lifter confirmed, and says how it is taken back. `None` when the
    /// data is not what it was when they saw it: then nothing is done.
    pub(super) fn make(
        &mut self,
        proposal: &Proposal,
        offset_minutes: i32,
    ) -> Result<Option<Value>, Failure> {
        let text = |key: &str| proposal.doc.get(key).and_then(Value::as_str).unwrap_or_default();
        let ask = tools::read(text("tool"), text("arguments")).map_err(bad)?;
        let id = proposal.id.as_str();
        if let Some(undo) = self.already_made(id, &ask)? {
            // The app was closed right after the change was saved.
            return Ok(Some(json!(undo)));
        }
        let seen: Option<Doc> = serde_json::from_value(proposal.doc.clone()).ok();
        match self.propose(id, &ask, offset_minutes) {
            Ok(now) if Some(&now) == seen.as_ref() => {}
            Ok(_) | Err(No::Said(_)) => return Ok(None),
            Err(No::Failed(failure)) => return Err(failure),
        }
        let undo = match &ask {
            Ask::ProposeWorking(args) => {
                self.set_working(id, &args.track, core_weight(self.lifters(args.weight)?)?)?;
                self.undo_run()?
            }
            Ask::ProposeMax(args) => {
                self.set_max(id, &args.lift, core_weight(self.lifters(args.weight)?)?)?;
                self.undo_run()?
            }
            Ask::ProposeSkip(args) => {
                self.skip_day(id, args.day.saturating_sub(1))?;
                self.undo_run()?
            }
            Ask::ProposeCorrection(args) => {
                let changes = self.corrections(args).map_err(failure)?.0;
                self.save_command(&args.workout, id, &changes)?;
                Undo::Command { workout: args.workout.clone() }
            }
            Ask::ProposeWorkout(args) => {
                let record = self.new_workout(id, args, offset_minutes).map_err(failure)?;
                self.store.add_workout(&record)?;
                Undo::Workout { workout: record.id }
            }
            Ask::ProposeDeleteWorkout(args) => {
                self.save_command(&args.workout, id, &[Change::Discard])?;
                Undo::Command { workout: args.workout.clone() }
            }
            Ask::ProposePreference(args) => {
                self.save_agent_preference(id, &args.text)?;
                Undo::Preference { id: id.to_string() }
            }
            Ask::ProposeNewProgram(args) => {
                let (form, _) = self.new_program(args).map_err(failure)?;
                self.save_proposed(&form, id)?
            }
            Ask::ProposeProgramChange(args) => {
                let (form, _) = self.changed_program(args).map_err(failure)?;
                self.save_proposed(&form, id)?
            }
            Ask::ProposeDeleteProgram(args) => {
                let before = self.startable_one(&args.program)?;
                let Some((before, _)) = before else { return Ok(None) };
                self.delete_program(&args.program)?;
                Undo::Program { before: Box::new(Program::clone(&before)) }
            }
            Ask::ProposeExercise(args) => self.make_exercise(args, id)?,
            Ask::ProposeDeleteExercise(args) => {
                let undo = self.exercise_before(&args.exercise)?;
                self.delete_exercise(&args.exercise)?;
                undo
            }
            Ask::ProposePalette(args) => self.make_palette(args, id)?,
            Ask::ProposeDeletePalette(args) => self.drop_palette(&args.palette)?,
            Ask::ProposeMeasurement(args) => self.make_measurement(args, id, offset_minutes)?,
            Ask::ProposeDeleteMeasurement(args) => {
                let undo = self.measurement_before(&args.measurement)?;
                self.delete_measurement(&args.measurement, true)?;
                undo
            }
            _ => return Err(bad("this tool does not propose")),
        };
        Ok(Some(json!(undo)))
    }

    /// Whether the change of a proposal is saved already.
    fn already_made(&self, id: &str, ask: &Ask) -> Result<Option<Undo>, Failure> {
        let has_command = |core: &Self, workout: &str| -> Result<Option<Undo>, Failure> {
            let record = core.store.workout(workout)?;
            let made = record.is_some_and(|it| it.commands.iter().any(|one| one.id == id));
            Ok(made.then(|| Undo::Command { workout: workout.to_string() }))
        };
        match ask {
            Ask::ProposeWorking(_) | Ask::ProposeMax(_) | Ask::ProposeSkip(_) => {
                let Some(running) = self.current()? else { return Ok(None) };
                let is_it = |timed: &run::Timed| {
                    matches!(timed.event, run::Event::Change(_)) && timed.id == id
                };
                let made = running.timeline.events().iter().any(is_it);
                Ok(made.then_some(Undo::Run { run: running.run.id }))
            }
            Ask::ProposeCorrection(args) => has_command(self, &args.workout),
            Ask::ProposeDeleteWorkout(args) => has_command(self, &args.workout),
            Ask::ProposeWorkout(_) => {
                let there = self.store.workout(id)?;
                Ok(there.map(|record| Undo::Workout { workout: record.id }))
            }
            Ask::ProposeNewProgram(_) | Ask::ProposeProgramChange(_) => {
                let id = program_id(id);
                let there = self.store.newest_program_version(&id)?;
                Ok(there.map(|_| Undo::NewProgram { id }))
            }
            Ask::ProposeExercise(args) if args.exercise.is_none() => {
                let id = exercise_id(id);
                let made = self.store.library()?.own(&id).is_some();
                Ok(made.then_some(Undo::NewExercise { id }))
            }
            Ask::ProposePalette(args) if args.palette.is_none() => {
                let id = palette_id(id);
                let made = self.store.palettes()?.iter().any(|palette| palette.id == id);
                Ok(made.then_some(Undo::Palette { id, before: None, worn: None }))
            }
            Ask::ProposeMeasurement(args) if args.measurement.is_none() => {
                let made = self.store.measurement(id)?.is_some();
                Ok(made.then(|| Undo::NewMeasurement { id: id.to_string() }))
            }
            _ => Ok(None),
        }
    }

    /// Takes a confirmed change back.
    pub(super) fn unmake(&mut self, proposal: &Proposal) -> Result<(), Failure> {
        let undo = proposal.doc.get("undo").cloned().unwrap_or_default();
        let undo: Undo = match (proposal.state, serde_json::from_value(undo)) {
            (State::Confirmed, Ok(undo)) => undo,
            _ => return Err(bad(format!("{} cannot be taken back", proposal.id))),
        };
        let id = proposal.id.as_str();
        let back = format!("{id}-undo");
        match undo {
            Undo::Run { run } => {
                let change = run::Change::TakeBack { change: id.to_string() };
                let now = self.now_ms();
                self.store.push_run_change(&run, &back, now, &change)?;
            }
            Undo::Command { workout } => {
                self.save_command(&workout, &back, &[Change::Undo { command: id.to_string() }])?;
            }
            Undo::Workout { workout } => {
                self.save_command(&workout, &back, &[Change::Discard])?;
            }
            Undo::Preference { id } => self.store.delete_agent_preferences(Some(&id))?,
            Undo::NewProgram { id } => self.delete_program(&id)?,
            Undo::Program { before } => {
                let now = self.now_ms();
                self.store.save_program(&before, now)?;
            }
            Undo::NewExercise { id } => {
                self.delete_exercise(&id)?;
            }
            Undo::Exercise { before } => {
                let now = self.now_ms();
                self.store.save_exercise(&before, now)?;
            }
            Undo::Palette { id, before, worn } => {
                self.palette_back(&id, before.as_deref(), worn.as_deref())?;
            }
            Undo::NewMeasurement { id } => {
                self.delete_measurement(&id, true)?;
            }
            Undo::Measurement { before } => {
                let now = self.now_ms();
                self.store.save_measurement(&before, now)?;
            }
        }
        Ok(())
    }

    fn undo_run(&self) -> Result<Undo, Failure> {
        let run = self.store.active_run_id()?;
        run.map(|run| Undo::Run { run }).ok_or_else(|| bad("no program is being run"))
    }

    /// A number of the model in the unit of the lifter.
    fn lifters(&self, value: f64) -> Result<Weight, Failure> {
        Ok(Weight { value, unit: self.settings()?.unit })
    }

    fn running_now(&self) -> Result<Running, No> {
        self.current()?.ok_or_else(|| No::Said("no program is being run".to_string()))
    }

    /// What a change would do to the run, in the words of a correction.
    fn effects_of(&self, running: &Running, change: run::Change) -> Result<Vec<Difference>, No> {
        let timeline = running.timeline.with_change("proposal", self.after_all(running), change);
        let (program, checkpoint) = (&running.program, &running.run.checkpoint);
        let correction = correction(program, checkpoint, &running.timeline, &timeline);
        Ok(differences(running, &correction, &self.place()?, &self.shown()?))
    }

    fn propose_working<'a>(&self, args: &'a WorkingArgs) -> Result<Proposed<'a>, No> {
        let running = self.running_now()?;
        let program = &running.program;
        if !program.tracks.iter().any(|track| track.id == args.track) {
            return no(format!("there is no track {}; see get_training", args.track));
        }
        let wanted = self.lifters(args.weight)?;
        let to = core_weight(wanted)?;
        if args.weight <= 0.0 || args.weight > MOST_WEIGHT {
            return no(format!("{} is not a working weight", args.weight));
        }
        // A weight nobody can load is a mistake of the model.
        if let Some(exercise) = exercise_of(program, &args.track)
            && let Some(equipment) = self.place()?.equipment_for(exercise)
        {
            let nearest = equipment.nearest(to.mass()).weight();
            if nearest.mass() != to.mass() {
                let nearest = weight(nearest);
                return no(format!("this cannot be loaded; the nearest is {}", nearest.value));
            }
        }
        let names = self.shown()?;
        let name = track_name(program, &args.track, &names);
        let from = working_weight(program, running.state(), &args.track);
        if from.is_some_and(|from| from.mass() == to.mass()) {
            return no("this is the working weight already");
        }
        let change = run::Change::SetWorking { track: args.track.clone(), weight: to };
        let mut effects = self.effects_of(&running, change)?;
        // The row says it already.
        effects.retain(|one| !matches!(one, Difference::Working { name: of, .. } if *of == name));
        let rows = vec![row(
            ChangeLabel::WorkingWeight,
            from.map(|from| ChangeValue::Weight(weight(from))),
            Some(ChangeValue::Weight(wanted)),
        )];
        Ok((AgentChange::WorkingWeight, name, &args.why, rows, effects))
    }

    fn propose_max<'a>(&self, args: &'a MaxArgs) -> Result<Proposed<'a>, No> {
        let running = self.running_now()?;
        crate::home::own_max(&running.program, &args.lift)?;
        let wanted = self.lifters(args.weight)?;
        let to = core_weight(wanted)?;
        if args.weight <= 0.0 || args.weight > MOST_WEIGHT {
            return no(format!("{} is not a max", args.weight));
        }
        let language = self.language()?;
        let maxes = crate::home::maxes(&running.program, running.state(), &language);
        let known = maxes.into_iter().find(|max| max.lift == args.lift);
        let (name, kind, from) = known
            .map_or((args.lift.clone(), MaxKind::OneRepMax, None), |it| (it.name, it.kind, it.max));
        if from == Some(wanted) {
            return no("this is the max already");
        }
        let change = run::Change::SetMax { lift: args.lift.clone(), max: to };
        let mut effects = self.effects_of(&running, change)?;
        effects.retain(|one| !matches!(one, Difference::Max { name: of, .. } if *of == name));
        let rows = vec![row(
            ChangeLabel::Max { kind },
            from.map(ChangeValue::Weight),
            Some(ChangeValue::Weight(wanted)),
        )];
        Ok((AgentChange::Max, name, &args.why, rows, effects))
    }

    fn propose_skip<'a>(&self, args: &'a SkipArgs) -> Result<Proposed<'a>, No> {
        let running = self.running_now()?;
        let state = running.state();
        let day = args.day.saturating_sub(1);
        let days = running.week().map_or(&[][..], |week| week.days.as_slice());
        let Some(planned) = days.get(day as usize).filter(|_| args.day > 0 && !state.finished)
        else {
            return no(format!("this week has no day {}", args.day));
        };
        if state.done_days.contains(&day) {
            return no(format!("day {} is done already", args.day));
        }
        let name = planned.name.in_language(&self.language()?).to_string();
        let effects = self.effects_of(&running, run::Change::SkipDay { day })?;
        // That the day counts as done is the change itself; only a new week is news.
        let moves = |one: &Difference| match one {
            Difference::Place { from, to } => {
                (from.round, from.block, from.week, from.finished)
                    != (to.round, to.block, to.week, to.finished)
            }
            _ => true,
        };
        let effects = effects.into_iter().filter(moves).collect();
        let label = ChangeLabel::Day { number: args.day, name: name.clone() };
        let rows = vec![row(label, None, Some(ChangeValue::LeftOut))];
        Ok((AgentChange::SkipDay, name, &args.why, rows, effects))
    }

    /// The changes to a workout and how they are shown.
    fn corrections(
        &self,
        args: &CorrectionArgs,
    ) -> Result<(Vec<Change>, Vec<ChangeRow>, String), No> {
        if self.store.workout(&args.workout)?.is_none() {
            return no(format!("there is no workout {}; see get_history", args.workout));
        }
        let view = self.workout_view(&args.workout, None)?;
        if view.status != Status::Finished {
            return no("only a finished workout is corrected here");
        }
        if args.sets.is_empty() || args.sets.len() > tools::MOST_SETS {
            return no(format!("1 to {} sets", tools::MOST_SETS));
        }
        let (mut changes, mut rows) = (Vec::new(), Vec::new());
        let mut exercises: Vec<&str> = Vec::new();
        for wanted in &args.sets {
            let found = view.entries.iter().find_map(|entry| {
                let set = entry.sets.iter().find(|set| set.id == wanted.set)?;
                Some((entry, set))
            });
            let Some((entry, set)) = found else {
                return no(format!("there is no set {} in this workout", wanted.set));
            };
            let unit = self.settings()?.unit;
            let after = if wanted.not_done {
                None
            } else {
                let logged = set.done;
                let weight = match wanted.weight {
                    Some(value) => Some(Weight { value, unit }),
                    None => logged.map_or(set.aim_weight, |done| done.weight),
                };
                let reps = wanted.reps.or(logged.map(|done| done.reps)).or(set.aim_reps);
                let Some(reps) = reps else {
                    return no(format!("set {} needs reps", wanted.set));
                };
                let rpe = wanted.rpe.or(logged.and_then(|done| done.rpe));
                let done = DoneSet { weight, reps, rpe };
                convert::performed(done)?;
                Some(done)
            };
            if after == set.done {
                return no(format!("set {} is logged like this already", wanted.set));
            }
            changes.push(match after {
                Some(done) => Change::Record { set: set.id.clone(), done },
                None => Change::Clear { set: set.id.clone() },
            });
            let timed = is_timed(entry);
            let value = |done: Option<DoneSet>| {
                Some(done.map_or(ChangeValue::NotDone, |done| ChangeValue::Set { done, timed }))
            };
            rows.push(row(set_label(entry, set), value(set.done), value(after)));
            if !exercises.contains(&entry.exercise.name.as_str()) {
                exercises.push(&entry.exercise.name);
            }
        }
        let subject = if view.title.is_empty() { exercises.join(", ") } else { view.title.clone() };
        Ok((changes, rows, subject))
    }

    fn propose_correction<'a>(&self, args: &'a CorrectionArgs) -> Result<Proposed<'a>, No> {
        let (changes, rows, subject) = self.corrections(args)?;
        let effects = self.preview(&args.workout, &changes)?;
        Ok((AgentChange::Correction, subject, &args.why, rows, effects))
    }

    /// A workout that was done and not logged, as it is stored: it starts and ends when it
    /// was done, and belongs to no program.
    fn new_workout(
        &self,
        id: &str,
        args: &NewWorkoutArgs,
        offset_minutes: i32,
    ) -> Result<Record, No> {
        let offset = offset_ms(offset_minutes)?;
        let at = dates::at(&args.date, args.time.as_deref(), offset)?;
        let now = self.now_ms();
        if dates::day(at, offset) > dates::day(now, offset) {
            return no("a workout of the future cannot be logged");
        }
        if args.exercises.is_empty() || args.exercises.len() > tools::MOST_ENTRIES {
            return no(format!("1 to {} exercises", tools::MOST_ENTRIES));
        }
        let names = self.shown()?;
        let library = self.store.library()?;
        let unit = self.settings()?.unit;
        let mut changes = Vec::new();
        let mut last: Option<String> = None;
        for (entry, number) in args.exercises.iter().zip(1..) {
            let exercise: ExerciseName = self.meant_exercise(&entry.exercise, &names)?;
            if entry.sets.is_empty() || entry.sets.len() > tools::MOST_SETS {
                return no(format!("1 to {} sets for {}", tools::MOST_SETS, exercise.name));
            }
            let entry_id = format!("a{number}");
            let after = last.replace(entry_id.clone());
            changes.push(Change::AddEntry { entry: entry_id.clone(), after, exercise });
            let mut before: Option<String> = None;
            for (set, number) in entry.sets.iter().zip(1..) {
                let set_id = format!("{entry_id}s{number}");
                let weight = set.weight.map(|value| Weight { value, unit });
                changes.push(Change::AddSet {
                    entry: entry_id.clone(),
                    set: set_id.clone(),
                    after: before.replace(set_id.clone()),
                    role: if set.warm_up { Role::Warmup } else { Role::Work },
                    weight,
                    reps: Some(set.reps),
                });
                let done = DoneSet { weight, reps: set.reps, rpe: set.rpe };
                changes.push(Change::Record { set: set_id, done });
            }
        }
        if let Some(note) = args.note.as_deref().filter(|note| !note.trim().is_empty()) {
            changes.push(Change::NoteWorkout { text: note.trim().to_string() });
        }
        changes.push(Change::Finish);
        // Without a length there is none: it ends just before it starts, as after a start
        // time that was corrected.
        let end = args.minutes.map_or(at - 1, |minutes| at + i64::from(minutes) * 60_000);
        let changes = changes.iter().map(|one| session_change(one, &library));
        let changes = changes.collect::<Result<Vec<_>, _>>()?;
        let mut record = Record::new(id, Start { at, ..Start::default() });
        record.push(Command { id: format!("{id}-done"), at: end, changes });
        if !record.replay().ignored.is_empty() {
            return no("this workout has more exercises or sets than fit");
        }
        Ok(record)
    }

    fn propose_workout<'a>(
        &self,
        id: &str,
        args: &'a NewWorkoutArgs,
        offset_minutes: i32,
    ) -> Result<Proposed<'a>, No> {
        let record = self.new_workout(id, args, offset_minutes)?;
        let workout = record.workout();
        let names = self.shown()?;
        let mut rows = vec![row(
            ChangeLabel::Date,
            None,
            Some(ChangeValue::Time { at: ms(workout.started_at) }),
        )];
        rows.extend(workout.entries.iter().map(|entry| {
            let done = entry.sets.iter().filter_map(|set| set.done.map(convert::done));
            row(
                ChangeLabel::Exercise { name: names.title(&entry.exercise) },
                None,
                Some(ChangeValue::Sets { done: done.collect() }),
            )
        }));
        if !workout.note.is_empty() {
            rows.push(row(ChangeLabel::Note, None, Some(ChangeValue::Text(workout.note))));
        }
        Ok((AgentChange::NewWorkout, String::new(), &args.why, rows, Vec::new()))
    }

    fn propose_delete_workout<'a>(&self, args: &'a DeleteWorkoutArgs) -> Result<Proposed<'a>, No> {
        let names = self.shown()?;
        let Some(card) = self.workout_card(&args.workout, &names)? else {
            return no(format!("there is no workout {}; see get_history", args.workout));
        };
        if card.status == Status::Discarded {
            return no("this workout is deleted already");
        }
        let mut rows = vec![row(
            ChangeLabel::Workout { name: card.title.clone() },
            Some(ChangeValue::Time { at: card.started_at }),
            None,
        )];
        rows.extend(card.lines.iter().filter_map(|line| {
            let best = ChangeValue::Sets { done: vec![line.best?] };
            Some(row(ChangeLabel::Exercise { name: line.name.clone() }, Some(best), None))
        }));
        let effects = self.preview(&args.workout, &[Change::Discard])?;
        Ok((AgentChange::DeleteWorkout, card.title, &args.why, rows, effects))
    }

    /// A changed program is saved as a new one when the lifter cannot change it in place.
    fn copy_of(&self, program: Option<&str>) -> Result<Option<ProgramCopy>, Failure> {
        let current = self.active_program()?;
        let Some(id) = program.map(str::to_string).or_else(|| current.clone()) else {
            return Ok(None);
        };
        Ok(if current.as_deref() == Some(id.as_str()) {
            Some(ProgramCopy::OfCurrent)
        } else if self.store.built_in_templates()?.contains(&id) {
            Some(ProgramCopy::OfBuiltin)
        } else {
            None
        })
    }

    /// Saves a program the lifter confirmed: a new one, or over the one it comes from.
    fn save_proposed(&mut self, form: &ProgramForm, id: &str) -> Result<Undo, Failure> {
        let before = self.startable_one(&form.id)?.map(|(program, _)| program);
        match self.save_form(form, &program_id(id), false)? {
            Response::SavedProgram(saved) if saved.copied => Ok(Undo::NewProgram { id: saved.id }),
            Response::SavedProgram(_) => before
                .map(|before| Undo::Program { before: Box::new(Program::clone(&before)) })
                .ok_or_else(|| bad("there was no program before")),
            other => Err(bad(format!("the program was not saved: {other:?}"))),
        }
    }

    fn propose_new_program<'a>(&self, args: &'a NewProgramArgs) -> Result<Proposed<'a>, No> {
        let (form, rows) = self.new_program(args)?;
        Ok((AgentChange::NewProgram, form.name.text, &args.why, rows, Vec::new()))
    }

    fn propose_program_change<'a>(&self, args: &'a ProgramChangeArgs) -> Result<Proposed<'a>, No> {
        let (form, rows) = self.changed_program(args)?;
        Ok((AgentChange::ProgramChange, form.name.text, &args.why, rows, Vec::new()))
    }

    fn propose_delete_program<'a>(&self, args: &'a DeleteProgramArgs) -> Result<Proposed<'a>, No> {
        let id = args.program.as_str();
        let Some((program, _)) = self.startable_one(id)? else {
            return no(format!("there is no program {id}; see list_programs"));
        };
        if self.store.built_in_templates()?.contains(id) {
            return no("a program that comes with the app cannot be deleted");
        }
        if self.active_program()?.as_deref() == Some(id) {
            return no("this program is being run; the lifter can end it under Plans");
        }
        let name = program.name.in_language(&self.language()?).to_string();
        let rows = vec![row(ChangeLabel::ProgramName, Some(ChangeValue::Text(name.clone())), None)];
        Ok((AgentChange::DeleteProgram, name, &args.why, rows, Vec::new()))
    }

    fn propose_preference<'a>(&self, args: &'a PreferenceArgs) -> Result<Proposed<'a>, No> {
        if !self.agent_remembers()? {
            return no("the lifter does not want anything remembered");
        }
        let text = reason(&args.text);
        if text.is_empty() || text.chars().count() > MOST_OF_PREFERENCE {
            return no(format!("1 to {MOST_OF_PREFERENCE} characters"));
        }
        let kept = self.store.agent_preferences()?;
        if kept.iter().any(|one| one.text == text) {
            return no("this is remembered already");
        }
        if kept.len() >= super::MOST_PREFERENCES {
            return no("no more can be remembered; the lifter can delete some in the settings");
        }
        let rows = vec![row(ChangeLabel::Preference, None, Some(ChangeValue::Text(text)))];
        Ok((AgentChange::Preference, String::new(), "", rows, Vec::new()))
    }
}

/// The kind, what it is about, why, the rows, and what else changes.
pub(super) type Proposed<'a> = (AgentChange, String, &'a str, Vec<ChangeRow>, Vec<Difference>);

pub(super) fn failure(no: No) -> Failure {
    match no {
        No::Said(words) => bad(words),
        No::Failed(failure) => failure,
    }
}

/// The first exercise on a track.
fn exercise_of<'p>(program: &'p Program, track: &str) -> Option<&'p Exercise> {
    let weeks = program.blocks.iter().flat_map(|block| &block.weeks);
    let mut slots = weeks.flat_map(|week| &week.days).flat_map(|day| &day.slots);
    slots.find(|slot| slot.track.as_deref() == Some(track)).map(|slot| &slot.exercise)
}

/// The id of a program made from a proposal.
fn program_id(proposal: &str) -> String {
    format!("user-program:{proposal}")
}

fn is_timed(entry: &EntryView) -> bool {
    let seconds = |set: &SetView| {
        matches!(set.planned.as_ref().map(|planned| planned.reps), Some(Reps::Seconds { .. }))
    };
    entry.sets.iter().any(seconds)
}

fn set_label(entry: &EntryView, set: &SetView) -> ChangeLabel {
    let same = entry.sets.iter().filter(|other| other.role == set.role);
    let number = same.take_while(|other| other.id != set.id).count() as u32 + 1;
    ChangeLabel::Set {
        exercise: entry.exercise.name.clone(),
        number,
        warm_up: set.role == Role::Warmup,
    }
}
