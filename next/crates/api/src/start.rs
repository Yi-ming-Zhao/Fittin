//! Before a run and at its two ends: what a program asks for, starting, stopping and going
//! on.

use std::collections::BTreeMap;
use std::sync::Arc;

use fittin_core::{Weight, weight_for_reps};
use fittin_engine::run::{Checkpoint, Event, State, Timeline, TrackAt, next_day};
use fittin_plan::program::Program;
use fittin_store::runs::Run;

use crate::Core;
use crate::convert::{bad, core_weight, day_place, ms, weight};
use crate::home::{has_track, maxes, own_max, week_of};
use crate::wire::{self, Failure, LiftMax, PlannedDay, Setup, StoppedRun, TrackWeight};

impl Core {
    pub(crate) fn setup(&self, program: &str) -> Result<Setup, Failure> {
        let language = self.language()?;
        let Some((program, _)) = self.startable_one(program)? else {
            return Err(bad(format!("there is no program {program}")));
        };
        let state = State { maxes: self.last_maxes(&program)?, ..State::default() };
        let maxes = maxes(&program, &state, &language);
        Ok(Setup { program: self.card(&program, &language)?, maxes })
    }

    /// The maxes that the last run of a program ended with, of the lifts that still have a
    /// max of the same kind.
    fn last_maxes(&self, program: &Program) -> Result<BTreeMap<String, Weight>, Failure> {
        let Some(last) = self.store.runs_of(&program.id)?.into_iter().next() else {
            return Ok(BTreeMap::new());
        };
        let Some(running) = self.running(&last)? else { return Ok(BTreeMap::new()) };
        let kind = |program: &Program, lift: &str| {
            program.lifts.iter().find(|known| known.id == lift).map(|lift| lift.max.clone())
        };
        let mut maxes = running.state().maxes.clone();
        maxes.retain(|lift, _| kind(&running.program, lift) == kind(program, lift));
        Ok(maxes)
    }

    pub(crate) fn start_run(
        &mut self,
        id: &str,
        program: &str,
        entered: &[LiftMax],
        weights: &[TrackWeight],
    ) -> Result<(), Failure> {
        if id.is_empty() {
            return Err(bad("a run needs an id"));
        }
        if self.store.run(id)?.is_some() {
            // Asked twice: it is started already.
            return Ok(());
        }
        let (program, checkpoint) = self.beginning(program, entered, weights)?;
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
        self.make_current(id)
    }

    /// The run that was current ends: it can be resumed, and never goes on unseen.
    fn make_current(&mut self, id: &str) -> Result<(), Failure> {
        if let Some(before) = self.store.active_run_id()?.filter(|before| before != id) {
            let now = self.now_ms();
            self.store.end_run(&before, now)?;
        }
        self.store.set_active_run(Some(id))?;
        Ok(())
    }

    pub(crate) fn resume_run(&mut self, id: &str) -> Result<(), Failure> {
        if self.store.run(id)?.is_none() {
            return Err(bad(format!("there is no run {id}")));
        }
        self.store.resume_run(id)?;
        self.make_current(id)
    }

    /// The last run of a program that got as far as a workout, when it was stopped before
    /// the end of the program.
    pub(crate) fn stopped_run(&self, program: &str) -> Result<Option<StoppedRun>, Failure> {
        for id in self.store.runs_of(program)? {
            let Some(running) = self.running(&id)? else { continue };
            let events = running.timeline.events().iter();
            let workouts = events.filter(|timed| matches!(timed.event, Event::Workout(_))).count();
            if workouts == 0 && !running.run.active {
                continue;
            }
            let state = running.state();
            let Some(ended_at) = running.run.ended_at_ms.filter(|_| !state.finished) else {
                return Ok(None);
            };
            let block = running.program.blocks.get(state.week.block as usize);
            let day = next_day(&running.program, state).unwrap_or_default();
            return Ok(Some(StoppedRun {
                run: id,
                started_at: ms(running.run.started_at_ms),
                ended_at: ms(ended_at),
                workouts: workouts as u32,
                place: day_place(day),
                weeks: block.map_or(0, |block| block.weeks.len() as u32),
            }));
        }
        Ok(None)
    }

    /// What a run of a program starts from, with these maxes and first weights.
    pub(crate) fn beginning(
        &self,
        program: &str,
        entered: &[LiftMax],
        weights: &[TrackWeight],
    ) -> Result<(Arc<Program>, Checkpoint), Failure> {
        let Some((program, _)) = self.startable_one(program)? else {
            return Err(bad(format!("there is no program {program}")));
        };
        let mut checkpoint = Checkpoint::default();
        for LiftMax { lift, max } in entered {
            own_max(&program, lift)?;
            checkpoint.maxes.insert(lift.clone(), core_weight(*max)?);
        }
        for TrackWeight { track, weight } in weights {
            has_track(&program, track)?;
            let at = TrackAt { weight: Some(core_weight(*weight)?), stage: None };
            checkpoint.tracks.insert(track.clone(), at);
        }
        Ok((program, checkpoint))
    }

    /// The days of the first week as a run started now would suggest them.
    pub(crate) fn start_preview(
        &self,
        program: &str,
        entered: &[LiftMax],
        weights: &[TrackWeight],
    ) -> Result<Vec<PlannedDay>, Failure> {
        let (program, checkpoint) = self.beginning(program, entered, weights)?;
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

    /// The five-rep max that goes with a one-rep max.
    pub(crate) fn five_rep_max(&self, one: wire::Weight) -> Result<wire::Weight, Failure> {
        let one = core_weight(one)?;
        let five = weight_for_reps(self.shown()?.formula, one.value(), 5);
        let five = five.and_then(|five| Weight::new(five, one.unit()));
        five.map(weight).ok_or_else(|| bad("a max is more than nothing"))
    }
}
