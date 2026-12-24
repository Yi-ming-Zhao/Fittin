//! The run in progress: where it is, what it suggests, and the programs to start.

use std::collections::BTreeSet;
use std::sync::Arc;

use fittin_engine::run::{
    self, Change, Checkpoint, DayRef, NoRack, Proposal, ProposalId, Replay, State, Timeline,
    max_of, next_day, plan_day,
};
use fittin_plan::builtin;
use fittin_plan::program::from_v1::convert;
use fittin_plan::program::{AtEnd, Day, MaxSource, Program, Week};
use fittin_store::runs::Run;

use crate::Core;
use crate::convert::{bad, core_weight, max_kind, reps, role, target, week_kind, weight};
use crate::last_time::{Sought, work_of};
use crate::numbers::minutes;
use crate::place::Place;
use crate::wire::{
    DayCard, ExerciseName, Failure, Home, LiftMax, MaxView, PlannedDay, PlannedSet, PlannedSlot,
    ProgramCard, ProposalView, RunView, Setup,
};

/// A run with everything that is calculated from it.
pub(crate) struct Running {
    pub(crate) run: Run,
    pub(crate) program: Arc<Program>,
    pub(crate) timeline: Timeline,
    pub(crate) replay: Replay,
}

impl Running {
    pub(crate) fn state(&self) -> &State {
        &self.replay.state
    }

    pub(crate) fn week(&self) -> Option<&Week> {
        week_of(&self.program, self.state().week)
    }
}

pub(crate) fn week_of(program: &Program, at: run::WeekRef) -> Option<&Week> {
    program.blocks.get(at.block as usize)?.weeks.get(at.week as usize)
}

pub(crate) fn day_of(program: &Program, at: DayRef) -> Option<&Day> {
    week_of(program, at.week)?.days.get(at.day as usize)
}

impl Core {
    /// The run with this id, replayed.
    pub(crate) fn running(&self, id: &str) -> Result<Option<Running>, Failure> {
        let Some(run) = self.store.run(id)? else { return Ok(None) };
        let Some(program) = self.store.program(&run.program_id, run.program_version)? else {
            return Err(Failure::Storage {
                detail: format!("run {id} has no program {}", run.program_id),
            });
        };
        let timeline = self.store.run_timeline(id)?;
        let replay = timeline.replay(&program, &run.checkpoint);
        Ok(Some(Running { run, program, timeline, replay }))
    }

    /// The run that is being trained now.
    pub(crate) fn current(&self) -> Result<Option<Running>, Failure> {
        match self.store.active_run_id()? {
            Some(id) => self.running(&id),
            None => Ok(None),
        }
    }

    /// Every stored plan as a program that can be started.
    pub(crate) fn programs_full(&self) -> Result<Vec<Program>, Failure> {
        self.startable()
    }

    fn startable(&self) -> Result<Vec<Program>, Failure> {
        let mut programs = Vec::new();
        for (id, _) in self.store.template_names()? {
            if let Some(template) = self.store.template(&id)? {
                programs.push(convert(&builtin::complete(template)).program);
            }
        }
        Ok(programs)
    }

    pub(crate) fn startable_one(&self, id: &str) -> Result<Option<Program>, Failure> {
        Ok(self.startable()?.into_iter().find(|program| program.id == id))
    }

    /// The id of the program of the current run.
    pub(crate) fn active_program(&self) -> Result<Option<String>, Failure> {
        let Some(id) = self.store.active_run_id()? else { return Ok(None) };
        Ok(self.store.run(&id)?.map(|run| run.program_id))
    }

    /// The card of a program, with what the store knows about it.
    pub(crate) fn card(&self, program: &Program, language: &str) -> Result<ProgramCard, Failure> {
        let built_in = self.store.built_in_templates()?;
        let active = self.active_program()?;
        Ok(card(program, language, &built_in, active.as_deref()))
    }

    pub(crate) fn programs(&self) -> Result<Vec<ProgramCard>, Failure> {
        let language = self.language()?;
        let built_in = self.store.built_in_templates()?;
        let active = self.active_program()?;
        let programs = self.startable()?;
        Ok(programs
            .iter()
            .map(|program| card(program, &language, &built_in, active.as_deref()))
            .collect())
    }

    pub(crate) fn setup(&self, program: &str) -> Result<Setup, Failure> {
        let language = self.language()?;
        let Some(program) = self.startable_one(program)? else {
            return Err(bad(format!("there is no program {program}")));
        };
        let maxes = maxes(&program, &State::default(), &language);
        Ok(Setup { program: self.card(&program, &language)?, maxes })
    }

    pub(crate) fn start_run(
        &mut self,
        id: &str,
        program: &str,
        entered: &[LiftMax],
    ) -> Result<(), Failure> {
        if id.is_empty() {
            return Err(bad("a run needs an id"));
        }
        if self.store.run(id)?.is_some() {
            // Asked twice: it is started already.
            return Ok(());
        }
        let (program, checkpoint) = self.beginning(program, entered)?;
        let now = self.now_ms();
        let version = self.store.save_program(&program, now)?;
        self.store.add_run(&Run {
            id: id.to_string(),
            program_id: program.id.clone(),
            program_version: version,
            checkpoint,
            started_at_ms: now,
            ended_at_ms: None,
            active: false,
        })?;
        self.store.set_active_run(Some(id))?;
        Ok(())
    }

    /// What a run of a program starts from, with these maxes.
    fn beginning(
        &self,
        program: &str,
        entered: &[LiftMax],
    ) -> Result<(Program, Checkpoint), Failure> {
        let Some(program) = self.startable_one(program)? else {
            return Err(bad(format!("there is no program {program}")));
        };
        let mut checkpoint = Checkpoint::default();
        for LiftMax { lift, max } in entered {
            let own = program
                .lifts
                .iter()
                .any(|known| known.id == *lift && matches!(known.max, MaxSource::Own(_)));
            if !own {
                return Err(bad(format!("{lift} has no max of its own in this program")));
            }
            checkpoint.maxes.insert(lift.clone(), core_weight(*max)?);
        }
        Ok((program, checkpoint))
    }

    /// The days of the first week as a run started now would suggest them.
    pub(crate) fn start_preview(
        &self,
        program: &str,
        entered: &[LiftMax],
    ) -> Result<Vec<PlannedDay>, Failure> {
        let (program, checkpoint) = self.beginning(program, entered)?;
        let state = Timeline::default().replay(&program, &checkpoint).state;
        let days = week_of(&program, state.week).map_or(0, |week| week.days.len() as u32);
        (0..days).map(|day| self.planned_day(&program, &state, day)).collect()
    }

    pub(crate) fn end_run(&mut self, run: &str) -> Result<(), Failure> {
        let now = self.now_ms();
        self.store.end_run(run, now)?;
        if self.store.active_run_id()?.as_deref() == Some(run) {
            self.store.set_active_run(None)?;
        }
        Ok(())
    }

    /// Saves something the lifter decided about the current run.
    pub(crate) fn change_run(&mut self, id: &str, change: &Change) -> Result<(), Failure> {
        let Some(run) = self.store.active_run_id()? else {
            return Err(bad("no program is being run"));
        };
        if id.is_empty() {
            return Err(bad("a change needs an id"));
        }
        let now = self.now_ms();
        self.store.push_run_change(&run, id, now, change)?;
        Ok(())
    }

    pub(crate) fn decide(&mut self, id: &str, key: &str, accept: bool) -> Result<(), Failure> {
        let proposal: ProposalId = serde_json::from_str(key)
            .map_err(|error| bad(format!("not the key of a question: {error}")))?;
        self.change_run(id, &Change::Decide { proposal, accept })
    }

    pub(crate) fn home(&self) -> Result<Home, Failure> {
        let shown = self.shown()?;
        let running = self.current()?;
        let run = running.as_ref().map(|running| run_view(running, &shown.language));
        let mut open = Vec::new();
        for row in self.store.open_workouts()?.into_iter().rev() {
            open.extend(self.workout_card(&row.id, &shown)?);
        }
        let recent = self.history_shown(None, RECENT, &shown)?;
        let trends = self.trends(running.as_ref(), &shown)?;
        Ok(Home { settings: self.settings()?, run, open, recent, trends })
    }

    pub(crate) fn day(&self, day: u32) -> Result<PlannedDay, Failure> {
        let Some(running) = self.current()? else {
            return Err(bad("no program is being run"));
        };
        self.planned_day(&running.program, running.state(), day)
    }

    /// A day of the week `state` is in.
    fn planned_day(
        &self,
        program: &Program,
        state: &State,
        day: u32,
    ) -> Result<PlannedDay, Failure> {
        let language = self.language()?;
        let place = Place::standard(self.unit()?)?;
        let at = DayRef { week: state.week, day };
        let planned = plan_day(program, state, at, &place);
        let (Some(planned), Some(of_program)) = (planned, day_of(program, at)) else {
            return Err(bad(format!("this week has no day {day}")));
        };
        let sought = of_program.slots.iter().zip(0..).map(|(slot, index)| Sought {
            exercise: &slot.exercise.id,
            work: work_of(program, at, index),
        });
        let last = self.last_times(&sought.collect::<Vec<_>>(), None)?;
        let slots = planned.slots.iter().zip(&of_program.slots).zip(last);
        let slots = slots.map(|((planned, slot), last)| {
            let equipment = place.equipment_for(&slot.exercise.id);
            PlannedSlot {
                exercise: exercise_name(&slot.exercise, &language),
                tier: slot.tier.clone(),
                hint: slot.note.in_language(&language).to_string(),
                sets: planned.sets.iter().map(|set| planned_set(equipment, set)).collect(),
                last_time: last.sets,
                last_time_at: last.at,
                last_time_other_day: last.other_day,
            }
        });
        Ok(PlannedDay {
            day,
            name: of_program.name.in_language(&language).to_string(),
            // The same answer as the day's card on the first screen.
            done: state.done_days.contains(&day),
            minutes: day_minutes(&planned, of_program),
            slots: slots.collect(),
        })
    }
}

/// How many finished workouts the first screen shows.
const RECENT: u32 = 3;

/// About how long a planned day takes (see `wire::PlannedDay::minutes`).
fn day_minutes(planned: &run::PlannedDay, day: &Day) -> u32 {
    if let Some(minutes) = day.minutes {
        return minutes;
    }
    let slots = planned.slots.iter().zip(&day.slots);
    minutes(
        slots.flat_map(|(planned, slot)| {
            planned.sets.iter().map(|set| (set.role, slot.rest_seconds))
        }),
    )
}

pub(crate) fn planned_set(
    equipment: Option<&fittin_core::Equipment>,
    set: &run::PlannedSet,
) -> PlannedSet {
    PlannedSet {
        role: role(set.role),
        reps: reps(set.reps),
        rpe: set.rpe.map(fittin_core::Rpe::value),
        optional: set.optional,
        target: target(equipment, &set.target),
    }
}

pub(crate) fn exercise_name(
    exercise: &fittin_plan::program::Exercise,
    language: &str,
) -> ExerciseName {
    ExerciseName { id: exercise.id.clone(), name: exercise.name.in_language(language).to_string() }
}

fn card(
    program: &Program,
    language: &str,
    built_in: &BTreeSet<String>,
    active: Option<&str>,
) -> ProgramCard {
    let weeks = program.blocks.iter().flat_map(|block| &block.weeks);
    let slots = weeks.clone().flat_map(|week| &week.days).flat_map(|day| &day.slots);
    let exercises: BTreeSet<&str> = slots.map(|slot| slot.exercise.id.as_str()).collect();
    let first = program.blocks.first().and_then(|block| block.weeks.first());
    let days = first.map_or(&[][..], |week| week.days.as_slice());
    ProgramCard {
        id: program.id.clone(),
        name: program.name.in_language(language).to_string(),
        description: program.description.in_language(language).to_string(),
        blocks: program.blocks.len() as u32,
        weeks: weeks.clone().count() as u32,
        days_a_week: weeks.map(|week| week.days.len() as u32).max().unwrap_or(0),
        ends: program.at_end == AtEnd::Finish,
        builtin: built_in.contains(&program.id),
        active: active == Some(program.id.as_str()),
        day_names: days.iter().map(|day| day.name.in_language(language).to_string()).collect(),
        exercises: exercises.len() as u32,
    }
}

/// The lifts with a max of their own, in the order of the program.
pub(crate) fn maxes(program: &Program, state: &State, language: &str) -> Vec<MaxView> {
    let own = program.lifts.iter().filter_map(|lift| match lift.max {
        MaxSource::Own(kind) => Some((lift, kind)),
        MaxSource::OfLift { .. } => None,
    });
    own.map(|(lift, kind)| MaxView {
        lift: lift.id.clone(),
        name: lift.name.in_language(language).to_string(),
        kind: max_kind(kind),
        max: max_of(program, state, &lift.id).map(|max| weight(max.weight())),
    })
    .collect()
}

pub(crate) fn proposal_view(
    program: &Program,
    state: &State,
    proposal: &Proposal,
    language: &str,
) -> ProposalView {
    let lift = program.lifts.iter().find(|lift| lift.id == proposal.lift);
    let from = state.maxes.get(&proposal.lift).copied();
    let to = from.map(|from| (from.mass() + proposal.add.mass()).to_weight(from.unit()));
    ProposalView {
        // An id always turns into text.
        key: serde_json::to_string(&proposal.id).unwrap_or_default(),
        lift: lift
            .map_or(proposal.lift.as_str(), |lift| lift.name.in_language(language))
            .to_string(),
        kind: match lift.map(|lift| &lift.max) {
            Some(MaxSource::Own(kind)) => max_kind(*kind),
            _ => crate::wire::MaxKind::TrainingMax,
        },
        add: weight(proposal.add),
        from: from.map(weight),
        to: to.map(weight),
    }
}

fn run_view(running: &Running, language: &str) -> RunView {
    let (program, state) = (&running.program, running.state());
    let at = state.week;
    let block = program.blocks.get(at.block as usize);
    let week = running.week();
    let text = |text: Option<&fittin_plan::program::Text>| {
        text.map_or(String::new(), |text| text.in_language(language).to_string())
    };
    let days = week.map_or(&[][..], |week| week.days.as_slice());
    let days = days.iter().enumerate().map(|(index, day)| DayCard {
        day: index as u32,
        name: day.name.in_language(language).to_string(),
        done: state.done_days.contains(&(index as u32)),
        exercises: day
            .slots
            .iter()
            .map(|slot| slot.exercise.name.in_language(language).to_string())
            .collect(),
        // The sets do not depend on where the weights are made.
        minutes: plan_day(program, state, DayRef { week: at, day: index as u32 }, &NoRack)
            .map_or(0, |planned| day_minutes(&planned, day)),
    });
    RunView {
        id: running.run.id.clone(),
        program: program.name.in_language(language).to_string(),
        round: at.round,
        block: at.block,
        week: at.week,
        block_name: text(block.map(|block| &block.name)),
        week_name: text(week.map(|week| &week.name)),
        week_kind: week_kind(week.map(|week| week.kind).unwrap_or_default()),
        blocks: program.blocks.len() as u32,
        weeks: block.map_or(0, |block| block.weeks.len() as u32),
        finished: state.finished,
        days: days.collect(),
        next_day: next_day(program, state).map(|day| day.day),
        maxes: maxes(program, state, language),
        proposals: state
            .proposals
            .iter()
            .map(|proposal| proposal_view(program, state, proposal, language))
            .collect(),
    }
}
