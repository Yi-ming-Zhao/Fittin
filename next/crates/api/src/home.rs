//! The run in progress: where it is, what it suggests, and the programs to start.

use std::cell::RefCell;
use std::collections::BTreeSet;
use std::sync::Arc;

use fittin_core::Weight;
use fittin_engine::run::{
    self, Change, Checkpoint, DayRef, Event, NoRack, Proposal, ProposalId, Replay, State, Timed,
    Timeline, max_of, next_day, plan_day,
};
use fittin_plan::program::{AtEnd, Day, Drop, MaxSource, Program, Week};
use fittin_store::runs::Run;

use crate::convert::{bad, core_day_place, day_place, reps, role, target, weight};
use crate::last_time::{Sought, work_of};
use crate::numbers::minutes;
use crate::wire::{
    DayCard, DayPlace, DropSet, Failure, Home, MaxView, PlannedDay, PlannedSet, PlannedSlot,
    ProgramCard, ProposalView, ReleasedDay, RunView,
};
use crate::{Core, Shown};

/// A run with everything that is calculated from it.
pub(crate) struct Running {
    pub(crate) run: Run,
    pub(crate) program: Arc<Program>,
    pub(crate) timeline: Arc<Timeline>,
    pub(crate) replay: Arc<Replay>,
}

/// The last run that was replayed. Nearly every request needs the run as it stands, and it
/// stays the same while the lifter trains.
#[derive(Debug, Default)]
pub(crate) struct Replayed(RefCell<Option<Last>>);

#[derive(Debug)]
struct Last {
    timeline: Arc<Timeline>,
    program: Arc<Program>,
    checkpoint: Checkpoint,
    replay: Arc<Replay>,
}

impl Replayed {
    /// What is kept is only good for the very same timeline: the store gives a new one after
    /// every change.
    fn of(
        &self,
        timeline: &Arc<Timeline>,
        program: &Arc<Program>,
        checkpoint: &Checkpoint,
    ) -> Arc<Replay> {
        if let Some(last) = &*self.0.borrow()
            && Arc::ptr_eq(&last.timeline, timeline)
            && Arc::ptr_eq(&last.program, program)
            && last.checkpoint == *checkpoint
        {
            return Arc::clone(&last.replay);
        }
        let replay = Arc::new(timeline.replay(program, checkpoint));
        *self.0.borrow_mut() = Some(Last {
            timeline: Arc::clone(timeline),
            program: Arc::clone(program),
            checkpoint: checkpoint.clone(),
            replay: Arc::clone(&replay),
        });
        replay
    }
}

impl Running {
    pub(crate) fn state(&self) -> &State {
        &self.replay.state
    }

    /// The days that were given back and can be done again. One of the current week is open
    /// there.
    pub(crate) fn released(&self) -> Vec<DayRef> {
        let mut days = self.timeline.released();
        days.retain(|day| day.week != self.state().week);
        days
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
        let replay = self.replayed.of(&timeline, &program, &run.checkpoint);
        Ok(Some(Running { run, program, timeline, replay }))
    }

    /// The run that is being trained now.
    pub(crate) fn current(&self) -> Result<Option<Running>, Failure> {
        match self.store.active_run_id()? {
            Some(id) => self.running(&id),
            None => Ok(None),
        }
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

    /// Saves something the lifter decided about the current run. `fits` says why it cannot
    /// be done as things are: a change that does nothing would be lost without a word.
    pub(crate) fn change_run(
        &mut self,
        id: &str,
        change: &Change,
        fits: impl FnOnce(&Running) -> Result<(), Failure>,
    ) -> Result<(), Failure> {
        let Some(running) = self.current()? else {
            return Err(bad("no program is being run"));
        };
        if id.is_empty() {
            return Err(bad("a change needs an id"));
        }
        let is_it = |timed: &Timed| matches!(timed.event, Event::Change(_)) && timed.id == id;
        if running.timeline.events().iter().any(is_it) {
            // Asked twice: it is done already.
            return Ok(());
        }
        fits(&running)?;
        let now = self.now_ms();
        self.store.push_run_change(&running.run.id, id, now, change)?;
        Ok(())
    }

    pub(crate) fn set_max(&mut self, id: &str, lift: &str, max: Weight) -> Result<(), Failure> {
        let change = Change::SetMax { lift: lift.to_string(), max };
        self.change_run(id, &change, |running| own_max(&running.program, lift))
    }

    pub(crate) fn set_working(
        &mut self,
        id: &str,
        track: &str,
        weight: Weight,
    ) -> Result<(), Failure> {
        let change = Change::SetWorking { track: track.to_string(), weight };
        self.change_run(id, &change, |running| has_track(&running.program, track))
    }

    pub(crate) fn skip_day(&mut self, id: &str, day: u32) -> Result<(), Failure> {
        self.change_run(id, &Change::SkipDay { day }, |running| {
            let days = running.week().map_or(0, |week| week.days.len() as u32);
            let state = running.state();
            if state.finished || day >= days || state.done_days.contains(&day) {
                return Err(bad(format!("day {day} is not open in this week")));
            }
            Ok(())
        })
    }

    pub(crate) fn skip_released(&mut self, id: &str, at: DayPlace) -> Result<(), Failure> {
        let day = core_day_place(at);
        self.change_run(id, &Change::SkipReleased(day), |running| waits(running, day))
    }

    pub(crate) fn decide(&mut self, id: &str, key: &str, accept: bool) -> Result<(), Failure> {
        let proposal: ProposalId = serde_json::from_str(key)
            .map_err(|error| bad(format!("not the key of a question: {error}")))?;
        self.change_run(id, &Change::Decide { proposal, accept }, |_| Ok(()))
    }

    pub(crate) fn home(&self) -> Result<Home, Failure> {
        let shown = self.shown()?;
        let running = self.current()?;
        let run = match &running {
            Some(running) => Some(RunView {
                program: self.name_now(&running.program, &shown.language)?,
                ..run_view(running, &shown)
            }),
            None => None,
        };
        let mut open = Vec::new();
        for row in self.store.open_workouts()?.into_iter().rev() {
            open.extend(self.workout_card(&row.id, &shown)?);
        }
        let recent = self.history_shown(None, RECENT, &shown)?;
        let program = running.as_ref().map(|running| running.program.as_ref());
        let trends = self.trends(&self.milestone_ids(program, &shown)?, &shown)?;
        Ok(Home { settings: self.settings()?, run, open, recent, trends })
    }

    /// What the lifter calls a program now. A run keeps the version it started with, and a
    /// new name makes a new version.
    fn name_now(&self, program: &Program, language: &str) -> Result<String, Failure> {
        let newest = match self.store.newest_program_version(&program.id)? {
            Some(version) => self.store.program(&program.id, version)?,
            None => None,
        };
        let name = newest.as_deref().unwrap_or(program).name.in_language(language);
        Ok(name.to_string())
    }

    pub(crate) fn day(&self, day: u32) -> Result<PlannedDay, Failure> {
        let Some(running) = self.current()? else {
            return Err(bad("no program is being run"));
        };
        self.planned_day(&running.program, running.state(), day)
    }

    /// A day of the week `state` is in.
    pub(crate) fn planned_day(
        &self,
        program: &Program,
        state: &State,
        day: u32,
    ) -> Result<PlannedDay, Failure> {
        let shown = self.shown()?;
        let language = &shown.language;
        let place = self.place()?;
        let at = DayRef { week: state.week, day };
        let planned = self.planner(&place, &shown)?.plan(program, state, at);
        let (Some(planned), Some(of_program)) = (planned, day_of(program, at)) else {
            return Err(bad(format!("this week has no day {day}")));
        };
        let sought = of_program.slots.iter().zip(0..).map(|(slot, index)| Sought {
            exercise: shown.known_id(&slot.exercise),
            work: work_of(program, at, index),
        });
        let last = self.last_times(&sought.collect::<Vec<_>>(), &shown, None)?;
        let slots = planned.slots.iter().zip(&of_program.slots).zip(last);
        let slots = slots.map(|((planned, slot), last)| {
            let equipment = place.equipment_for(&slot.exercise);
            let loading = place.loading(&slot.exercise);
            PlannedSlot {
                exercise: shown.exercise_name(&slot.exercise),
                equipment: loading.kind.map(Into::into),
                per_hand: loading.per_hand,
                tier: slot.tier.clone(),
                hint: slot.note.in_language(language).to_string(),
                sets: planned
                    .warm_ups
                    .iter()
                    .chain(&planned.sets)
                    .map(|set| planned_set(equipment, set))
                    .collect(),
                last_time: last.sets,
                last_time_at: last.at,
                last_time_other_day: last.other_day,
            }
        });
        Ok(PlannedDay {
            day,
            name: of_program.name.in_language(language).to_string(),
            // The same answer as the day's card on the first screen.
            done: state.done_days.contains(&day),
            minutes: day_minutes(&planned, of_program),
            slots: slots.collect(),
        })
    }
}

pub(crate) fn own_max(program: &Program, lift: &str) -> Result<(), Failure> {
    let known = program.lifts.iter().find(|known| known.id == lift);
    match known.map(|known| &known.max) {
        Some(MaxSource::Own(_)) => Ok(()),
        _ => Err(bad(format!("{lift} has no max of its own in this program"))),
    }
}

pub(crate) fn has_track(program: &Program, track: &str) -> Result<(), Failure> {
    if program.tracks.iter().any(|known| known.id == track) {
        return Ok(());
    }
    Err(bad(format!("there is no track {track} in this program")))
}

pub(crate) fn waits(running: &Running, day: DayRef) -> Result<(), Failure> {
    if running.released().contains(&day) {
        return Ok(());
    }
    Err(bad("this day does not wait to be done again"))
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
        drops: drop_sets(set.target.weight(), &set.drops, equipment),
    }
}

/// What follows a set with this weight, as the program wants it.
pub(crate) fn drop_sets(
    set: Option<Weight>,
    drops: &[Drop],
    equipment: Option<&fittin_core::Equipment>,
) -> Vec<DropSet> {
    let equipment = equipment.map(|equipment| equipment as &dyn fittin_core::Loads);
    let weights = run::drop_weights(set, drops, equipment);
    let sets = weights.into_iter().zip(drops);
    sets.map(|(made, drop)| DropSet { weight: made.map(weight), reps: drop.reps }).collect()
}

pub(crate) fn card(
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
    let needed = program.needed_lifts();
    own.map(|(lift, kind)| MaxView {
        lift: lift.id.clone(),
        name: lift.name.in_language(language).to_string(),
        kind: kind.into(),
        max: max_of(program, state, &lift.id).map(|max| weight(max.weight())),
        needed: needed.contains(lift.id.as_str()),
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
            Some(MaxSource::Own(kind)) => (*kind).into(),
            _ => crate::wire::MaxKind::TrainingMax,
        },
        add: weight(proposal.add),
        from: from.map(weight),
        to: to.map(weight),
    }
}

fn run_view(running: &Running, shown: &Shown) -> RunView {
    let language = shown.language.as_str();
    let (program, state) = (&running.program, running.state());
    let at = state.week;
    let block = program.blocks.get(at.block as usize);
    let week = running.week();
    let text = |text: Option<&fittin_plan::program::Text>| {
        text.map_or(String::new(), |text| text.in_language(language).to_string())
    };
    let days = week.map_or(&[][..], |week| week.days.as_slice());
    let days = days.iter().zip(0..).map(|(day, index)| DayCard {
        done: state.done_days.contains(&index),
        ..day_card(running, DayRef { week: at, day: index }, day, shown)
    });
    let released = running.released().into_iter().filter_map(|at| {
        let card = day_card(running, at, day_of(program, at)?, shown);
        Some(ReleasedDay { at: day_place(at), card })
    });
    RunView {
        id: running.run.id.clone(),
        program_id: running.run.program_id.clone(),
        program: program.name.in_language(language).to_string(),
        round: at.round,
        block: at.block,
        week: at.week,
        block_name: text(block.map(|block| &block.name)),
        week_name: text(week.map(|week| &week.name)),
        week_kind: week.map(|week| week.kind).unwrap_or_default().into(),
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
        released: released.collect(),
    }
}

fn day_card(running: &Running, at: DayRef, day: &Day, shown: &Shown) -> DayCard {
    DayCard {
        day: at.day,
        name: day.name.in_language(&shown.language).to_string(),
        done: false,
        exercises: day.slots.iter().map(|slot| shown.title(&slot.exercise)).collect(),
        // The sets do not depend on where the weights are made.
        minutes: plan_day(&running.program, running.state(), at, &NoRack)
            .map_or(0, |planned| day_minutes(&planned, day)),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_run_is_replayed_again_only_when_something_of_it_changed() {
        let core = Core::in_memory(|| 1_766_000_000_000.0).unwrap();
        let (program, _) = core.startable_one("gzclp-4day-12week").unwrap().unwrap();
        let timeline = Arc::new(Timeline::default());
        let start = Checkpoint::default();
        let replayed = Replayed::default();
        let first = replayed.of(&timeline, &program, &start);
        assert!(Arc::ptr_eq(&first, &replayed.of(&timeline, &program, &start)));
        let further = Checkpoint { done_days: BTreeSet::from([0]), ..start };
        let second = replayed.of(&timeline, &program, &further);
        assert!(!Arc::ptr_eq(&first, &second));
        assert_eq!(*second, timeline.replay(&program, &further));
    }
}
