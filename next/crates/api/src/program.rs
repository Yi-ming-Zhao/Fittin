//! A whole program for its page, without a run (`Request::Program`).

use std::collections::BTreeSet;

use fittin_core::Rpe;
use fittin_engine::run::{State, working_weight};
use fittin_plan::program::{
    Day, Load, MaxSource, Pattern, Program, Rule, SetGroup, Sets, Slot, Stage, Start, Then, Track,
    When,
};

use crate::convert::{bad, reps, role, share, weight};
use crate::editor::pattern_form;
use crate::form::drop_form;
use crate::home::{card, maxes};
use crate::numbers::minutes;
use crate::place::Place;
use crate::wire::{
    Action, BlockView, Condition, DayView, Failure, GroupView, MaxKind, PlanLoad, ProgramCard,
    ProgramView, Rated, RuleView, SlotView, StageView, TrackStart, TrackView, WeekView,
};
use crate::workout::{stage_name, track_name};
use crate::{Core, Shown};

impl Core {
    pub(crate) fn program_view(&self, id: &str) -> Result<ProgramView, Failure> {
        let Some((program, _)) = self.startable_one(id)? else {
            return Err(bad(format!("there is no program {id}")));
        };
        let card = self.card(&program, &self.language()?)?;
        let running = self.current()?.filter(|running| running.run.program_id == id);
        let Some(running) = running else {
            let stopped = self.stopped_run(id)?;
            return Ok(ProgramView { stopped, ..self.view(&program, card, &State::default())? });
        };
        let state = running.state();
        let mut view = self.view(&program, card, state)?;
        // The program may have been changed since the run started: what the run does not
        // have has no weight yet.
        for track in &mut view.tracks {
            track.weight = working_weight(&running.program, state, &track.id).map(weight);
            track.stage = state.tracks.get(&track.id).map(|track| track.stage.clone());
        }
        Ok(view)
    }

    /// The page of a program that is not saved yet.
    pub(crate) fn view_of_new(&self, program: &Program) -> Result<ProgramView, Failure> {
        let card = card(program, &self.language()?, &BTreeSet::new(), None);
        self.view(program, card, &State::default())
    }

    fn view(
        &self,
        program: &Program,
        card: ProgramCard,
        state: &State,
    ) -> Result<ProgramView, Failure> {
        let shown = self.shown()?;
        let place = self.place()?;
        let lang = shown.language.as_str();
        Ok(ProgramView {
            program: card,
            blocks: program
                .blocks
                .iter()
                .map(|block| BlockView {
                    name: block.name.in_language(lang).to_string(),
                    weeks: block
                        .weeks
                        .iter()
                        .map(|week| WeekView {
                            name: week.name.in_language(lang).to_string(),
                            kind: week.kind.into(),
                            days: week
                                .days
                                .iter()
                                .map(|day| day_view(program, day, &shown, &place))
                                .collect(),
                        })
                        .collect(),
                })
                .collect(),
            tracks: program.tracks.iter().map(|track| track_view(program, track, &shown)).collect(),
            maxes: maxes(program, state, lang),
            stopped: None,
        })
    }
}

/// The groups of a slot at the start of a run: its own, or those of the first stage of
/// its track, with that stage.
pub(crate) fn groups_of<'p>(
    program: &'p Program,
    slot: &'p Slot,
) -> (&'p [SetGroup], Option<&'p Stage>) {
    if !slot.sets.is_empty() {
        return (&slot.sets, None);
    }
    let track = slot.track.as_deref().and_then(|id| track_of(program, id));
    let stage = track.and_then(|track| track.stages.first());
    (stage.map_or(&[][..], |stage| stage.groups.as_slice()), stage)
}

fn track_of<'p>(program: &'p Program, id: &str) -> Option<&'p Track> {
    program.tracks.iter().find(|track| track.id == id)
}

fn count(group: &SetGroup) -> u32 {
    match group.sets {
        Sets::Count(sets) | Sets::UpTo(sets) => sets,
    }
}

fn day_view(program: &Program, day: &Day, shown: &Shown, place: &Place) -> DayView {
    let sets = day.slots.iter().flat_map(|slot| {
        let (groups, _) = groups_of(program, slot);
        groups.iter().flat_map(move |group| {
            std::iter::repeat_n((group.role, slot.rest_seconds), count(group) as usize)
        })
    });
    DayView {
        name: day.name.in_language(&shown.language).to_string(),
        minutes: day.minutes.unwrap_or_else(|| minutes(sets)),
        slots: day.slots.iter().map(|slot| slot_view(program, slot, shown, place)).collect(),
    }
}

fn slot_view(program: &Program, slot: &Slot, shown: &Shown, place: &Place) -> SlotView {
    let language = shown.language.as_str();
    let loading = place.loading(&slot.exercise);
    let (groups, stage) = groups_of(program, slot);
    let lift = slot.lift.as_deref();
    let track = slot.track.as_deref();
    SlotView {
        exercise: shown.exercise_name(&slot.exercise),
        equipment: loading.kind.map(Into::into),
        per_hand: loading.per_hand,
        rest_seconds: slot.rest_seconds,
        note: slot.note.in_language(language).to_string(),
        superset: slot.superset.clone(),
        tier: slot.tier.clone(),
        track: slot.track.clone(),
        stage: stage.map(|stage| stage.title(language)),
        groups: groups.iter().map(|group| group_view(program, lift, group, language)).collect(),
        rules: slot.rules.iter().map(|rule| rule_view(program, track, rule, language)).collect(),
    }
}

fn group_view(
    program: &Program,
    lift: Option<&str>,
    group: &SetGroup,
    language: &str,
) -> GroupView {
    GroupView {
        role: role(group.role),
        sets: count(group),
        until_rpe: matches!(group.sets, Sets::UpTo(_)),
        reps: reps(group.reps),
        rpe: group.rpe.map(Rpe::value),
        load: match group.load {
            Load::Open => PlanLoad::Open,
            Load::Fixed(fixed) => PlanLoad::Fixed { weight: weight(fixed) },
            Load::OfMax(of) => {
                let (lift, kind) = lift_named(program, lift, language);
                PlanLoad::OfMax { share: share(of), lift, kind }
            }
            Load::OfTopSet(of) => PlanLoad::OfTopSet { share: share(of) },
            Load::OfWorking(of) => PlanLoad::OfWorking { share: share(of) },
        },
        rated: group.rated.map(|of| Rated { share: share(of.share), hard: share(of.hard) }),
        drops: group.drops.iter().map(drop_form).collect(),
    }
}

/// The name of a lift, and the kind of the max it rests on in the end: its own, or that
/// of the lift whose max it takes a share of. Of an unknown lift the id, and a training max.
pub(crate) fn lift_named(
    program: &Program,
    lift: Option<&str>,
    language: &str,
) -> (String, MaxKind) {
    let known = |id: &str| program.lifts.iter().find(|known| known.id == id);
    let Some(named) = lift.and_then(known) else {
        return (lift.unwrap_or_default().to_string(), MaxKind::TrainingMax);
    };
    let mut at = named;
    // A circle of lifts ends when every lift has been visited once.
    for _ in 0..program.lifts.len() {
        match &at.max {
            MaxSource::Own(kind) => {
                return (named.name.in_language(language).into(), (*kind).into());
            }
            MaxSource::OfLift { lift, .. } => match known(lift) {
                Some(next) => at = next,
                None => break,
            },
        }
    }
    (named.name.in_language(language).to_string(), MaxKind::TrainingMax)
}

fn track_view(program: &Program, track: &Track, shown: &Shown) -> TrackView {
    let language = shown.language.as_str();
    // Shares of a max in a stage are of the lift of the slot on the track.
    let weeks = program.blocks.iter().flat_map(|block| &block.weeks);
    let mut slots = weeks.flat_map(|week| &week.days).flat_map(|day| &day.slots);
    let on_it = slots.find(|slot| slot.track.as_deref() == Some(track.id.as_str()));
    let lift = on_it.and_then(|slot| slot.lift.as_deref());
    let id = Some(track.id.as_str());
    let own_sets = on_it.is_some_and(|slot| !slot.sets.is_empty());
    TrackView {
        pattern: Pattern::of_track(track, own_sets).map(pattern_form),
        id: track.id.clone(),
        name: track_name(program, &track.id, shown),
        start: match &track.start {
            Start::Ask => TrackStart::Ask,
            Start::Weight(start) => TrackStart::Weight { weight: weight(*start) },
            Start::OfMax { lift, share: of } => {
                let (lift, kind) = lift_named(program, Some(lift), language);
                TrackStart::OfMax { share: share(*of), lift, kind }
            }
            Start::OfTrack { track, share: of } => {
                TrackStart::OfTrack { share: share(*of), track: track_name(program, track, shown) }
            }
        },
        weight: None,
        stage: None,
        stages: track
            .stages
            .iter()
            .map(|stage| StageView {
                id: stage.id.clone(),
                name: stage.title(language),
                groups: stage
                    .groups
                    .iter()
                    .map(|group| group_view(program, lift, group, language))
                    .collect(),
                rules: stage
                    .rules
                    .iter()
                    .map(|rule| rule_view(program, id, rule, language))
                    .collect(),
            })
            .collect(),
    }
}

fn rule_view(program: &Program, track: Option<&str>, rule: &Rule, language: &str) -> RuleView {
    let mut when = Vec::new();
    conditions(&rule.when, &mut when);
    let then = rule.then.iter().map(|then| match then {
        Then::Add(by) => Action::Add { weight: weight(*by) },
        Then::Subtract(by) => Action::Subtract { weight: weight(*by) },
        Then::Scale(of) => Action::Scale { share: share(*of) },
        Then::TakeLifted(of) => Action::TakeLifted { share: share(*of) },
        Then::GoToStage(stage) => Action::GoToStage {
            stage: track.map_or(stage.clone(), |track| stage_name(program, track, stage, language)),
        },
        Then::RaiseMax { lift, by } => {
            let (lift, kind) = lift_named(program, Some(lift), language);
            Action::RaiseMax { lift, kind, by: weight(*by) }
        }
    });
    RuleView { when, then: then.collect() }
}

/// The conditions that must all hold, with "all of these" taken apart.
pub(crate) fn conditions(when: &When, into: &mut Vec<Condition>) {
    into.push(match when {
        When::AllSetsDone => Condition::AllSetsDone,
        When::AnySetMissed => Condition::AnySetMissed,
        When::TopOfRange => Condition::TopOfRange,
        When::LastSetReps { at_least } => Condition::LastSetReps { at_least: *at_least },
        When::RpeAtMost(rpe) => Condition::RpeAtMost { rpe: rpe.value() },
        When::RpeAsPlanned => Condition::RpeAsPlanned,
        When::TotalRepsDone => Condition::TotalRepsDone,
        When::Always => Condition::Always,
        When::All(parts) => {
            parts.iter().for_each(|part| conditions(part, into));
            return;
        }
    });
}
