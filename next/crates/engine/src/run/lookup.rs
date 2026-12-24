//! Finding things in a program, and the two values that are derived on demand.

use fittin_core::{OneRepMax, Ratio, TrainingMax, Weight, WorkingLoad};
use fittin_plan::program::{AtEnd, Day, MaxKind, MaxSource, Program, Stage, Start, Track, Week};

use super::state::{DayRef, State, WeekRef};

pub(super) fn week(program: &Program, at: WeekRef) -> Option<&Week> {
    program.blocks.get(at.block as usize)?.weeks.get(at.week as usize)
}

/// The week that follows `at` in the program. `None` after the last week of a program that
/// ends, and for a block that is not there.
pub(super) fn week_after(program: &Program, at: WeekRef) -> Option<WeekRef> {
    let block = program.blocks.get(at.block as usize)?;
    if (at.week as usize) + 1 < block.weeks.len() {
        return Some(WeekRef { week: at.week + 1, ..at });
    }
    if (at.block as usize) + 1 < program.blocks.len() {
        return Some(WeekRef { block: at.block + 1, week: 0, ..at });
    }
    match program.at_end {
        AtEnd::Finish => None,
        AtEnd::Repeat => Some(WeekRef { round: at.round + 1, block: 0, week: 0 }),
    }
}

pub(super) fn day(program: &Program, at: DayRef) -> Option<&Day> {
    week(program, at.week)?.days.get(at.day as usize)
}

pub(super) fn track<'p>(program: &'p Program, id: &str) -> Option<&'p Track> {
    program.tracks.iter().find(|track| track.id == id)
}

pub(super) fn stage<'p>(track: &'p Track, id: &str) -> Option<&'p Stage> {
    track.stages.iter().find(|stage| stage.id == id)
}

/// The max of a lift, of the kind its program says.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Max {
    Training(TrainingMax),
    OneRep(OneRepMax),
}

impl Max {
    pub fn weight(self) -> Weight {
        match self {
            Self::Training(max) => max.weight(),
            Self::OneRep(max) => max.weight(),
        }
    }

    pub fn percent(self, share: Ratio) -> WorkingLoad {
        match self {
            Self::Training(max) => max.percent(share),
            Self::OneRep(max) => max.percent(share),
        }
    }
}

/// `weight` times every share, to the thousandth of its unit.
fn shared(weight: Weight, shares: &[Ratio]) -> Weight {
    shares.iter().fold(weight.mass(), |mass, share| share.of(mass)).to_weight(weight.unit())
}

/// The max of `lift` today: its own, or the share of another lift's max that the program
/// names. `None` while the max it rests on has not been entered.
pub fn max_of(program: &Program, state: &State, lift: &str) -> Option<Max> {
    let mut id = lift;
    let mut shares = Vec::new();
    // A lift can rest on a lift that rests on another; a circle ends when every lift has
    // been visited once.
    for _ in 0..program.lifts.len() {
        match &program.lifts.iter().find(|known| known.id == id)?.max {
            MaxSource::Own(kind) => {
                let weight = shared(*state.maxes.get(id)?, &shares);
                return Some(match kind {
                    // A share of a five-rep max is a plain share of it, like a share of
                    // a training max; the chart of reps and effort is for a one-rep max.
                    MaxKind::TrainingMax | MaxKind::FiveRepMax => {
                        Max::Training(TrainingMax::new(weight))
                    }
                    MaxKind::OneRepMax => Max::OneRep(OneRepMax::new(weight)),
                });
            }
            MaxSource::OfLift { lift: parent, share } => {
                shares.push(*share);
                id = parent;
            }
        }
    }
    None
}

/// The working weight of `track` today.
///
/// Once the track has been used or set, that is the weight in the state. Before, it is
/// what the program's start gives now: a weight, a share of a max, or a share of another
/// track's working weight. `None` when the lifter is to choose it and has not yet.
pub fn working_weight(program: &Program, state: &State, track: &str) -> Option<Weight> {
    let mut id = track;
    let mut shares = Vec::new();
    for _ in 0..program.tracks.len() {
        if let Some(weight) = state.tracks.get(id).and_then(|track| track.weight) {
            return Some(shared(weight, &shares));
        }
        match &self::track(program, id)?.start {
            Start::Ask => return None,
            Start::Weight(weight) => return Some(shared(*weight, &shares)),
            Start::OfMax { lift, share } => {
                shares.push(*share);
                return Some(shared(max_of(program, state, lift)?.weight(), &shares));
            }
            Start::OfTrack { track: other, share } => {
                shares.push(*share);
                id = other;
            }
        }
    }
    None
}

/// The day to suggest: the first one of the current week that is not done. `None` when
/// the program is finished.
pub fn next_day(program: &Program, state: &State) -> Option<DayRef> {
    if state.finished {
        return None;
    }
    let days = week(program, state.week)?.days.len() as u32;
    let day = (0..days).find(|day| !state.done_days.contains(day))?;
    Some(DayRef { week: state.week, day })
}
