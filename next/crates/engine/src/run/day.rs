//! From a state and a day of the program to the sets to suggest (design D4).

use fittin_core::{Loads, Rack, Ratio, Rpe, Suggestion, Weight, WorkingLoad};
use fittin_plan::program::{
    Drop, DropLoad, Exercise, Load, Program, Rated, Reps, Role, SetGroup, Sets, Slot,
};

use super::lookup::{self, Max, max_of, working_weight};
use super::state::{DayRef, PlannedCopy, State};

/// Where the lifter trains: what an exercise is loaded with there.
pub trait Gym {
    /// A rack, a row of dumbbells, a weight stack. `None` for an exercise whose weights
    /// are not rounded.
    fn equipment(&self, exercise: &Exercise) -> Option<&dyn Loads>;
}

/// One rack for every exercise.
impl Gym for Rack {
    fn equipment(&self, _exercise: &Exercise) -> Option<&dyn Loads> {
        Some(self)
    }
}

/// Nothing is rounded.
#[derive(Debug, Clone, Copy, Default)]
pub struct NoRack;

impl Gym for NoRack {
    fn equipment(&self, _exercise: &Exercise) -> Option<&dyn Loads> {
        None
    }
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct PlannedDay {
    pub day: DayRef,
    pub slots: Vec<PlannedSlot>,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct PlannedSlot {
    /// The place of the slot in its day, from 0.
    pub slot: u32,
    /// The stage its track is in, when it has a track.
    pub stage: Option<String>,
    /// Sets before those of the program. Always empty here: whoever knows the lifter's gym
    /// adds them ([`fittin_core::warm_ups`]).
    pub warm_ups: Vec<PlannedSet>,
    pub sets: Vec<PlannedSet>,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct PlannedSet {
    pub role: Role,
    pub reps: Reps,
    pub rpe: Option<Rpe>,
    /// May be left out: the later sets of "sets until RPE 9".
    pub optional: bool,
    /// A back-off: this share of the top set. `target` then rests on the planned top set
    /// and is to be calculated again from the one that was lifted.
    pub back_off: Option<Ratio>,
    /// The share of the top set once that is rated; until then `target` is what to lift.
    pub rated: Option<Rated>,
    pub target: Target,
    /// What follows the set without a rest ([`drop_weights`]).
    pub drops: Vec<Drop>,
}

impl PlannedSet {
    /// What a workout keeps of this set, for the rules to judge it by later.
    pub fn copy(&self) -> PlannedCopy {
        PlannedCopy {
            weight: self.target.weight(),
            reps: self.reps,
            rpe: self.rpe,
            optional: self.optional,
        }
    }
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Target {
    /// The lifter chooses the weight.
    Open,
    /// The program asks for a weight, and something it rests on is not known yet.
    Missing(Missing),
    /// A weight for an exercise that nothing is known to make here, not rounded.
    Exact(WorkingLoad),
    /// A weight and the way to load it.
    Loaded(Suggestion),
}

impl Target {
    /// The weight to show: what is on the bar, or the exact one.
    pub fn weight(&self) -> Option<Weight> {
        match self {
            Self::Open | Self::Missing(_) => None,
            Self::Exact(load) => Some(load.exact().to_weight(load.unit())),
            Self::Loaded(suggestion) => Some(suggestion.total()),
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub enum Missing {
    /// The max of the slot's lift.
    Max,
    /// The working weight of the slot's track.
    WorkingWeight,
    /// A top set with a weight before this back-off.
    TopSet,
}

/// The sets of `day` as they would be suggested in `state`. `None` when the program has
/// no such day.
pub fn plan_day(
    program: &Program,
    state: &State,
    day: DayRef,
    gym: &dyn Gym,
) -> Option<PlannedDay> {
    let slots = lookup::day(program, day)?
        .slots
        .iter()
        .enumerate()
        .map(|(index, slot)| plan_slot(program, state, index as u32, slot, gym))
        .collect();
    Some(PlannedDay { day, slots })
}

/// The weight `track` is trained with next: the heaviest one of its work sets on the first
/// day to come that uses it, as [`plan_day`] suggests it then. `None` when no day uses it
/// any more, and when that day leaves the weight to the lifter.
pub fn next_weight(program: &Program, state: &State, track: &str, gym: &dyn Gym) -> Option<Weight> {
    if state.finished {
        return None;
    }
    let weeks: usize = program.blocks.iter().map(|block| block.weeks.len()).sum();
    // Every week once, and the current one again for its days that are done.
    let to_come = std::iter::successors(Some(state.week), |at| lookup::week_after(program, *at));
    to_come.take(weeks + 1).enumerate().find_map(|(ahead, week)| {
        let days = &lookup::week(program, week)?.days;
        let open = |day: &usize| ahead > 0 || !state.done_days.contains(&(*day as u32));
        let uses = |slot: &Slot| slot.track.as_deref() == Some(track);
        let day = (0..days.len()).filter(open).find(|day| days[*day].slots.iter().any(uses))?;
        let slots = days[day].slots.iter().enumerate().filter(|(_, slot)| uses(slot));
        let sets =
            slots.flat_map(|(at, slot)| plan_slot(program, state, at as u32, slot, gym).sets);
        let work = sets.filter(|set| set.role == Role::Work);
        Some(work.filter_map(|set| set.target.weight()).max_by_key(|weight| weight.mass()))
    })?
}

fn plan_slot(
    program: &Program,
    state: &State,
    index: u32,
    slot: &Slot,
    gym: &dyn Gym,
) -> PlannedSlot {
    let track = slot.track.as_deref();
    let stage = track.and_then(|id| state.tracks.get(id)).map(|at| at.stage.as_str());
    // A slot without sets of its own takes them from the stage its track is in.
    let from_stage = || {
        let stage = lookup::stage(lookup::track(program, track?)?, stage?)?;
        Some(stage.groups.as_slice())
    };
    let groups =
        if slot.sets.is_empty() { from_stage().unwrap_or_default() } else { slot.sets.as_slice() };

    let mut sets: Vec<PlannedSet> = Vec::new();
    for group in groups {
        let target = match load(program, state, slot, group, &sets) {
            Ok(None) => Target::Open,
            Err(missing) => Target::Missing(missing),
            Ok(Some(load)) => match gym.equipment(&slot.exercise) {
                Some(equipment) => Target::Loaded(load.on(equipment)),
                None => Target::Exact(load),
            },
        };
        let (count, until_rpe) = match group.sets {
            Sets::Count(count) => (count, false),
            Sets::UpTo(count) => (count, true),
        };
        for set in 0..count {
            sets.push(PlannedSet {
                role: group.role,
                reps: group.reps,
                rpe: group.rpe,
                optional: until_rpe && set > 0,
                back_off: match group.load {
                    Load::OfTopSet(share) => Some(share),
                    _ => None,
                },
                rated: group.rated,
                target: target.clone(),
                drops: group.drops.clone(),
            });
        }
    }
    PlannedSlot { slot: index, stage: stage.map(str::to_string), warm_ups: Vec::new(), sets }
}

/// The weight of each drop after a set with the weight `set`. A drop that is a share needs
/// the weight before it; without one the lifter chooses.
pub fn drop_weights(
    set: Option<Weight>,
    drops: &[Drop],
    equipment: Option<&dyn Loads>,
) -> Vec<Option<Weight>> {
    let made = |weight: Weight| match equipment {
        Some(equipment) => equipment.nearest(weight.mass()).weight(),
        None => weight,
    };
    let weights = drops.iter().scan(set, |before, drop| {
        *before = match drop.load {
            DropLoad::Fixed(weight) => Some(made(weight)),
            DropLoad::OfBefore(share) => {
                before.map(|before| made(share.of(before.mass()).to_weight(before.unit())))
            }
        };
        Some(*before)
    });
    weights.collect()
}

/// The load of `group` before rounding. `Ok(None)` when the lifter chooses.
fn load(
    program: &Program,
    state: &State,
    slot: &Slot,
    group: &SetGroup,
    before: &[PlannedSet],
) -> Result<Option<WorkingLoad>, Missing> {
    let max = || max_of(program, state, slot.lift.as_deref()?);
    match group.load {
        Load::Open => {
            // With a target RPE and a one-rep max the chart gives a weight. A training
            // max is not a weight anyone lifted, so no RPE is applied to it.
            let reps = match group.reps {
                Reps::Fixed(reps) => Some(reps),
                Reps::Range { min, .. } | Reps::Amrap { min, .. } => Some(min),
                Reps::Seconds(_) => None,
            };
            Ok(match (group.rpe, reps, max()) {
                (Some(rpe), Some(reps), Some(Max::OneRep(max))) => max.at_rpe(reps, rpe).ok(),
                _ => None,
            })
        }
        Load::Fixed(weight) => Ok(Some(WorkingLoad::fixed(weight))),
        Load::OfMax(share) => max().map(|max| Some(max.percent(share))).ok_or(Missing::Max),
        Load::OfTopSet(share) => before
            .iter()
            .filter(|set| set.role == Role::Work && set.back_off.is_none() && set.rated.is_none())
            .filter_map(|set| set.target.weight())
            .max_by_key(|weight| weight.mass())
            .map(|top| Some(WorkingLoad::percent_of_top_set(top, share, None)))
            .ok_or(Missing::TopSet),
        Load::OfWorking(share) => {
            let track = slot.track.as_deref().ok_or(Missing::WorkingWeight)?;
            let working = working_weight(program, state, track).ok_or(Missing::WorkingWeight)?;
            // The whole working weight right after a step is explained by that step.
            let step = state.tracks.get(track).and_then(|at| at.moved);
            Ok(Some(match step {
                Some(step) if share == Ratio::ONE => {
                    WorkingLoad::step(step.from, step.by, step.heavier)
                }
                _ => WorkingLoad::percent_of_working(working, share),
            }))
        }
    }
}
