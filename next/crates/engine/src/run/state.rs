//! The values a run is made of. All of them are plain data that can be stored and sent.

use std::collections::{BTreeMap, BTreeSet};

use fittin_core::{Rpe, Weight};
use fittin_plan::program::{Reps, Role};
use serde::{Deserialize, Serialize};

/// A week of the program. All numbers count from 0.
#[derive(
    Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Hash, Default, Serialize, Deserialize,
)]
pub struct WeekRef {
    /// How often the whole program has been repeated before.
    pub round: u32,
    pub block: u32,
    pub week: u32,
}

#[derive(
    Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Hash, Default, Serialize, Deserialize,
)]
pub struct DayRef {
    pub week: WeekRef,
    pub day: u32,
}

/// Where a run is in its program.
#[derive(Debug, Clone, PartialEq, Eq, Default, Serialize, Deserialize)]
pub struct Place {
    pub week: WeekRef,
    /// The days of that week that are done.
    #[serde(default, skip_serializing_if = "BTreeSet::is_empty")]
    pub done_days: BTreeSet<u32>,
    #[serde(default, skip_serializing_if = "std::ops::Not::not")]
    pub finished: bool,
}

/// Where a run starts. A new run starts at the first week with the maxes the lifter
/// entered; a 1.x plan in progress starts from the state it had on the day of the upgrade.
#[derive(Debug, Clone, PartialEq, Eq, Default, Serialize, Deserialize)]
pub struct Checkpoint {
    #[serde(default)]
    pub week: WeekRef,
    /// Days of that week that are already done.
    #[serde(default, skip_serializing_if = "BTreeSet::is_empty")]
    pub done_days: BTreeSet<u32>,
    /// By lift id, for lifts with a max of their own.
    #[serde(default, skip_serializing_if = "BTreeMap::is_empty")]
    pub maxes: BTreeMap<String, Weight>,
    /// By track id. A track that is not here starts as its program says.
    #[serde(default, skip_serializing_if = "BTreeMap::is_empty")]
    pub tracks: BTreeMap<String, TrackAt>,
    /// The program was already over, as for a 1.x plan that ran past its last week.
    #[serde(default, skip_serializing_if = "std::ops::Not::not")]
    pub finished: bool,
}

#[derive(Debug, Clone, PartialEq, Eq, Default, Serialize, Deserialize)]
pub struct TrackAt {
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub weight: Option<Weight>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub stage: Option<String>,
}

/// Everything about a run that changes from session to session.
#[derive(Debug, Clone, PartialEq, Eq, Default, Serialize, Deserialize)]
pub struct State {
    /// The week that is being trained.
    pub week: WeekRef,
    /// Its days that are done. The others can be done in any order.
    pub done_days: BTreeSet<u32>,
    /// The last week of a program that ends is done. Nothing repeats by itself.
    pub finished: bool,
    pub maxes: BTreeMap<String, Weight>,
    pub tracks: BTreeMap<String, TrackState>,
    /// Changes of a max that wait for the lifter's yes or no.
    pub proposals: Vec<Proposal>,
}

impl State {
    pub fn place(&self) -> Place {
        Place { week: self.week, done_days: self.done_days.clone(), finished: self.finished }
    }
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct TrackState {
    /// `None` until the track is first used or set: until then its weight is what the
    /// program's start says today (see [`working_weight`](super::working_weight)).
    pub weight: Option<Weight>,
    pub stage: String,
    /// The step that led to `weight`, when the last session on this track made one.
    pub moved: Option<Moved>,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub struct Moved {
    pub from: Weight,
    pub by: Weight,
    pub heavier: bool,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct Proposal {
    pub id: ProposalId,
    pub lift: String,
    pub add: Weight,
}

/// Names a proposal by what caused it, so the same events always give the same name.
#[derive(Debug, Clone, PartialEq, Eq, PartialOrd, Ord, Hash, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum ProposalId {
    /// A rule of `track` asked for it after `workout`.
    Rule { workout: String, track: String, lift: String },
    /// A rule of the slot itself asked for it after `workout`.
    SlotRule { workout: String, slot: u32, lift: String },
    /// The review at the end of a block.
    Review { round: u32, block: u32, lift: String },
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum Event {
    Workout(Workout),
    Change(Change),
}

/// A completed workout as the engine sees it: only the slots that still stand for a slot
/// of the program. A swapped or added exercise is not here, so it moves nothing.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct Workout {
    pub id: String,
    /// The day of the program it was started from.
    pub day: DayRef,
    pub slots: Vec<SlotDone>,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct SlotDone {
    /// The place of the slot in its day, from 0.
    pub slot: u32,
    pub sets: Vec<SetDone>,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub struct SetDone {
    pub role: Role,
    /// What was suggested when the workout started. `None` for a set the lifter added.
    pub planned: Option<PlannedCopy>,
    /// `None` for a set that was not done.
    pub done: Option<Performed>,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub struct PlannedCopy {
    /// `None` when the lifter was to choose.
    pub weight: Option<Weight>,
    pub reps: Reps,
    /// How hard it was meant to be.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub rpe: Option<Rpe>,
    /// A set that may be left out, such as the later ones of "sets until RPE 9".
    pub optional: bool,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub struct Performed {
    /// `None` without a weight, as for bodyweight work.
    pub weight: Option<Weight>,
    /// Seconds for a timed set.
    pub reps: u32,
    /// Only what the lifter entered, never the target.
    pub rpe: Option<Rpe>,
}

/// What the lifter decides by hand. It takes effect where it stands among the events.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum Change {
    SetMax {
        lift: String,
        max: Weight,
    },
    SetWorking {
        track: String,
        weight: Weight,
    },
    SetStage {
        track: String,
        stage: String,
    },
    /// Train this week next, in the current round. Its days start as not done.
    GoTo {
        block: u32,
        week: u32,
    },
    /// Leave out a day of the current week.
    SkipDay {
        day: u32,
    },
    /// Be exactly here. For holding on to a place that a correction of the past would
    /// move; the lifter moves on with `GoTo` and `SkipDay`.
    Place(Place),
    Decide {
        proposal: ProposalId,
        accept: bool,
    },
    /// The workout of this day was deleted after later weeks were trained. The run stays
    /// where it is, and the day can be done again
    /// ([`Timeline::released`](super::Timeline::released)).
    Release(DayRef),
    /// Leave out a released day for good.
    SkipReleased(DayRef),
    /// The change with this id counts as if it had never been made. Everything after it is
    /// worked out again. What stays is that both happened: rows are only added.
    TakeBack {
        change: String,
    },
}

/// One thing an event did, for "why is my squat at 102.5 kg".
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum Effect {
    /// This rule of the track's stage held; what it did follows.
    Rule {
        track: String,
        stage: String,
        rule: u32,
    },
    /// This rule of the slot itself held; what it did follows.
    SlotRule {
        slot: u32,
        rule: u32,
    },
    Working {
        track: String,
        from: Option<Weight>,
        to: Weight,
    },
    Stage {
        track: String,
        from: String,
        to: String,
    },
    Max {
        lift: String,
        from: Option<Weight>,
        to: Weight,
    },
    Proposed(Proposal),
    Declined(ProposalId),
    DayDone(DayRef),
    Week {
        from: WeekRef,
        to: WeekRef,
    },
    /// The place was set by hand.
    Placed {
        from: Place,
        to: Place,
    },
    Finished,
    Ignored(Ignored),
}

/// Why an event, or a part of it, did nothing.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum Ignored {
    NoSuchDay,
    NoSuchSlot,
    NoSuchWeek,
    NoSuchLift,
    /// The lift takes its max from another lift.
    NotAnOwnMax,
    /// A raise was accepted for a lift whose max was never entered.
    NoMax,
    NoSuchTrack,
    NoSuchStage,
    NoSuchProposal,
    DayAlreadyDone,
    ProgramFinished,
}
