//! The fold: a state, one event, the next state.

use fittin_core::{Weight, WorkingLoad};
use fittin_plan::program::{AtEnd, MaxSource, Program, Role, Rule, Then};
use serde::{Deserialize, Serialize};

use super::lookup::{self, working_weight};
use super::rules::holds;
use super::state::{
    Change, Checkpoint, DayRef, Effect, Event, Ignored, Moved, Place, Proposal, ProposalId,
    SetDone, State, TrackState, WeekRef, Workout,
};

/// A state together with what each event did: `log[i]` belongs to the event `i`.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct Replay {
    pub state: State,
    pub log: Vec<Vec<Effect>>,
}

/// The state before any event.
///
/// Every track of the program gets its stage: the checkpoint's when the track has it,
/// otherwise the first one.
pub fn start(program: &Program, checkpoint: &Checkpoint) -> State {
    let tracks = program
        .tracks
        .iter()
        .filter_map(|track| {
            let at = checkpoint.tracks.get(&track.id);
            let stage = at
                .and_then(|at| at.stage.as_deref())
                .and_then(|id| lookup::stage(track, id))
                .or(track.stages.first())?;
            let weight = at.and_then(|at| at.weight);
            Some((track.id.clone(), TrackState { weight, stage: stage.id.clone(), moved: None }))
        })
        .collect();
    State {
        week: checkpoint.week,
        done_days: checkpoint.done_days.clone(),
        finished: checkpoint.finished,
        maxes: checkpoint.maxes.clone(),
        tracks,
        proposals: Vec::new(),
    }
}

/// Folds `event` into `state` and says what it did.
pub fn apply(program: &Program, state: &mut State, event: &Event) -> Vec<Effect> {
    let mut run = Run { program, state, effects: Vec::new() };
    match event {
        Event::Workout(workout) => run.workout(workout),
        Event::Change(change) => run.change(change),
    }
    run.effects
}

/// The state after all `events`, in the order given.
pub fn replay(program: &Program, checkpoint: &Checkpoint, events: &[Event]) -> Replay {
    let mut state = start(program, checkpoint);
    let log = events.iter().map(|event| apply(program, &mut state, event)).collect();
    Replay { state, log }
}

/// The work sets that one set of rules looks at.
struct Session<'a> {
    track: Option<&'a str>,
    /// The slot and its rules, when the slot has rules of its own.
    own: Option<(u32, &'a [Rule])>,
    sets: Vec<&'a SetDone>,
}

struct Run<'a> {
    program: &'a Program,
    state: &'a mut State,
    effects: Vec<Effect>,
}

impl Run<'_> {
    fn ignore(&mut self, why: Ignored) {
        self.effects.push(Effect::Ignored(why));
    }

    fn workout(&mut self, workout: &Workout) {
        let Some(day) = lookup::day(self.program, workout.day) else {
            return self.ignore(Ignored::NoSuchDay);
        };
        // What is judged together, in the order it first comes up: a slot with rules of
        // its own by itself, the other slots of a track as one.
        let mut sessions: Vec<Session> = Vec::new();
        for done in &workout.slots {
            let Some(slot) = day.slots.get(done.slot as usize) else {
                self.ignore(Ignored::NoSuchSlot);
                continue;
            };
            let track = slot.track.as_deref();
            let work = done.sets.iter().filter(|set| set.role == Role::Work);
            if !slot.rules.is_empty() {
                let own = Some((done.slot, slot.rules.as_slice()));
                sessions.push(Session { track, own, sets: work.collect() });
            } else if track.is_some() {
                match sessions.iter_mut().find(|s| s.own.is_none() && s.track == track) {
                    Some(session) => session.sets.extend(work),
                    None => sessions.push(Session { track, own: None, sets: work.collect() }),
                }
            }
        }
        for session in &sessions {
            self.judge(&workout.id, session);
        }
        if !self.state.finished && workout.day.week == self.state.week {
            self.day_done(workout.day.day);
        }
    }

    /// Lets the rules look at one session. A session without a performed work set is no
    /// result: nothing moves (audit B7).
    fn judge(&mut self, workout: &str, session: &Session) {
        let sets = session.sets.as_slice();
        if sets.iter().all(|set| set.done.is_none()) {
            return;
        }
        let lifted = sets.iter().filter_map(|set| set.done?.weight).max_by_key(|w| w.mass());
        let mut stage = None;
        if let Some(id) = session.track {
            let derived = working_weight(self.program, self.state, id);
            let Some(at) = self.state.tracks.get_mut(id) else { return };
            // From its first session on, a track has a weight of its own: the one the
            // program gave it, or for a track that asks, the heaviest work set the lifter
            // chose.
            if at.weight.is_none() {
                at.weight = derived.or(lifted);
                if let (None, Some(to)) = (derived, lifted) {
                    self.effects.push(Effect::Working { track: id.to_string(), from: None, to });
                }
            }
            at.moved = None;
            stage =
                lookup::track(self.program, id).and_then(|track| lookup::stage(track, &at.stage));
        }
        let rules = match session.own {
            Some((_, rules)) => rules,
            None => stage.map_or(&[][..], |stage| stage.rules.as_slice()),
        };
        let Some(rule) = rules.iter().position(|rule| holds(&rule.when, sets)) else { return };
        self.effects.push(match (session.own, session.track, stage) {
            (Some((slot, _)), _, _) => Effect::SlotRule { slot, rule: rule as u32 },
            (None, Some(track), Some(stage)) => Effect::Rule {
                track: track.to_string(),
                stage: stage.id.clone(),
                rule: rule as u32,
            },
            // Without rules of its own a session has a track and a stage, or no rule held.
            (None, _, _) => return,
        });
        for then in &rules[rule].then {
            if let Then::RaiseMax { lift, by } = then {
                let (workout, lift_id) = (workout.to_string(), lift.clone());
                let id = match (session.own, session.track) {
                    (Some((slot, _)), _) => ProposalId::SlotRule { workout, slot, lift: lift_id },
                    (None, track) => ProposalId::Rule {
                        workout,
                        track: track.unwrap_or_default().to_string(),
                        lift: lift_id,
                    },
                };
                self.propose(id, lift, *by);
                continue;
            }
            // Everything else acts on the track.
            let Some(track) = session.track else {
                self.ignore(Ignored::NoSuchTrack);
                continue;
            };
            match then {
                Then::Add(by) => self.step(track, *by, true),
                Then::Subtract(by) => self.step(track, *by, false),
                Then::Scale(share) => {
                    if let Some(from) = self.weight(track) {
                        let to = share.of(from.mass()).to_weight(from.unit());
                        self.set_working(track, to, None);
                    }
                }
                Then::TakeLifted(share) => {
                    if let Some(lifted) = lifted {
                        let to = share.of(lifted.mass()).to_weight(lifted.unit());
                        self.set_working(track, to, None);
                    }
                }
                Then::GoToStage(stage) => self.set_stage(track, stage),
                Then::RaiseMax { .. } => {}
            }
        }
    }

    fn weight(&self, track: &str) -> Option<Weight> {
        self.state.tracks.get(track)?.weight
    }

    fn step(&mut self, track: &str, by: Weight, heavier: bool) {
        if let Some(from) = self.weight(track) {
            let to = WorkingLoad::step(from, by, heavier).exact().to_weight(from.unit());
            self.set_working(track, to, Some(Moved { from, by, heavier }));
        }
    }

    fn set_working(&mut self, track: &str, to: Weight, moved: Option<Moved>) {
        let Some(at) = self.state.tracks.get_mut(track) else {
            return self.ignore(Ignored::NoSuchTrack);
        };
        let from = at.weight.replace(to);
        at.moved = moved;
        self.effects.push(Effect::Working { track: track.to_string(), from, to });
    }

    fn set_stage(&mut self, track: &str, stage: &str) {
        let known = lookup::track(self.program, track);
        let Some((at, _)) = self.state.tracks.get_mut(track).zip(known) else {
            return self.ignore(Ignored::NoSuchTrack);
        };
        if known.and_then(|known| lookup::stage(known, stage)).is_none() {
            return self.ignore(Ignored::NoSuchStage);
        }
        let from = std::mem::replace(&mut at.stage, stage.to_string());
        self.effects.push(Effect::Stage { track: track.to_string(), from, to: stage.to_string() });
    }

    fn propose(&mut self, id: ProposalId, lift: &str, add: Weight) {
        if self.state.proposals.iter().any(|waiting| waiting.id == id) {
            return;
        }
        let proposal = Proposal { id, lift: lift.to_string(), add };
        self.state.proposals.push(proposal.clone());
        self.effects.push(Effect::Proposed(proposal));
    }

    /// Marks a day of the current week as done, and moves on when it was the last one.
    /// `false` when the day does not exist or was done before.
    fn day_done(&mut self, day: u32) -> bool {
        let at = self.state.week;
        let Some(week) = lookup::week(self.program, at) else { return false };
        if day as usize >= week.days.len() || !self.state.done_days.insert(day) {
            return false;
        }
        self.effects.push(Effect::DayDone(DayRef { week: at, day }));
        if (0..week.days.len() as u32).all(|day| self.state.done_days.contains(&day)) {
            self.week_done();
        }
        true
    }

    fn week_done(&mut self) {
        let from = self.state.week;
        let Some(block) = self.program.blocks.get(from.block as usize) else { return };
        let mut to = WeekRef { week: from.week + 1, ..from };
        if to.week as usize >= block.weeks.len() {
            // The block is complete: its review proposes, the lifter decides.
            for change in &block.review {
                let id = ProposalId::Review {
                    round: from.round,
                    block: from.block,
                    lift: change.lift.clone(),
                };
                self.propose(id, &change.lift, change.add);
            }
            to = WeekRef { round: from.round, block: from.block + 1, week: 0 };
            if to.block as usize >= self.program.blocks.len() {
                match self.program.at_end {
                    // The place stays on the last week, so nothing claims to be "week 1"
                    // while it is not (audit B1).
                    AtEnd::Finish => {
                        self.state.finished = true;
                        return self.effects.push(Effect::Finished);
                    }
                    AtEnd::Repeat => to = WeekRef { round: from.round + 1, block: 0, week: 0 },
                }
            }
        }
        self.state.done_days.clear();
        self.state.week = to;
        self.effects.push(Effect::Week { from, to });
    }

    fn change(&mut self, change: &Change) {
        match change {
            Change::SetMax { lift, max } => {
                match self.program.lifts.iter().find(|known| known.id == *lift).map(|l| &l.max) {
                    None => self.ignore(Ignored::NoSuchLift),
                    Some(MaxSource::OfLift { .. }) => self.ignore(Ignored::NotAnOwnMax),
                    Some(MaxSource::Own(_)) => self.set_max(lift, *max),
                }
            }
            Change::SetWorking { track, weight } => self.set_working(track, *weight, None),
            Change::SetStage { track, stage } => self.set_stage(track, stage),
            Change::GoTo { block, week } => {
                let from = self.state.week;
                let to = WeekRef { round: from.round, block: *block, week: *week };
                if lookup::week(self.program, to).is_none() {
                    return self.ignore(Ignored::NoSuchWeek);
                }
                self.state.week = to;
                self.state.done_days.clear();
                self.state.finished = false;
                self.effects.push(Effect::Week { from, to });
            }
            Change::SkipDay { day } => {
                if self.state.finished {
                    self.ignore(Ignored::ProgramFinished);
                } else if self.state.done_days.contains(day) {
                    self.ignore(Ignored::DayAlreadyDone);
                } else if !self.day_done(*day) {
                    self.ignore(Ignored::NoSuchDay);
                }
            }
            Change::Place(place) => {
                let Some(week) = lookup::week(self.program, place.week) else {
                    return self.ignore(Ignored::NoSuchWeek);
                };
                let from = self.state.place();
                let days = week.days.len() as u32;
                let done_days = place.done_days.iter().copied().filter(|day| *day < days);
                let to = Place { done_days: done_days.collect(), ..place.clone() };
                self.state.week = to.week;
                self.state.done_days.clone_from(&to.done_days);
                self.state.finished = to.finished;
                let complete = (0..days).all(|day| to.done_days.contains(&day));
                self.effects.push(Effect::Placed { from, to });
                // A week with every day done is over: a run is never left where no day
                // can be trained.
                if complete && !self.state.finished {
                    self.week_done();
                }
            }
            Change::Decide { proposal, accept } => {
                let waiting = &mut self.state.proposals;
                let Some(index) = waiting.iter().position(|waiting| waiting.id == *proposal) else {
                    return self.ignore(Ignored::NoSuchProposal);
                };
                let proposal = waiting.remove(index);
                if !accept {
                    return self.effects.push(Effect::Declined(proposal.id));
                }
                match self.state.maxes.get(&proposal.lift) {
                    None => self.ignore(Ignored::NoMax),
                    Some(max) => {
                        let to = (max.mass() + proposal.add.mass()).to_weight(max.unit());
                        self.set_max(&proposal.lift, to);
                    }
                }
            }
        }
    }

    fn set_max(&mut self, lift: &str, to: Weight) {
        let from = self.state.maxes.insert(lift.to_string(), to);
        self.effects.push(Effect::Max { lift: lift.to_string(), from, to });
    }
}
