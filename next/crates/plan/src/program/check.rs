//! Every way a program can be wrong, found in one pass and reported with its place.
//!
//! Editors, imports, the agent and the server use this same check, so a program one of
//! them accepts is accepted by all.

use std::collections::{BTreeMap, BTreeSet};
use std::fmt;

use super::model::{Day, MaxSource, Program, Rule, Slot, Stage, Start, Then, Track, When};
use super::sets::{GroupProblem, Load, Role, SetGroup, Sets};

pub const MAX_BLOCKS: usize = 50;
pub const MAX_WEEKS: usize = 104;
pub const MAX_DAYS: usize = 14;
pub const MAX_SLOTS: usize = 40;
pub const MAX_GROUPS: usize = 20;
/// The most sets of one slot, or of one stage, all its groups together.
pub const MAX_SLOT_SETS: usize = 100;
pub const MAX_REST_SECONDS: u32 = 3600;
pub const MAX_MINUTES: u32 = 1440;
/// The most characters in the label of a slot.
pub const MAX_TIER: usize = 20;

/// Where in a program, by the position in each list, counted from 0. An editor can go
/// there. Nothing set is the program itself.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub struct Place {
    pub lift: Option<usize>,
    pub track: Option<usize>,
    pub block: Option<usize>,
    pub week: Option<usize>,
    pub day: Option<usize>,
    pub slot: Option<usize>,
    /// Of the track, or of the track of the slot.
    pub stage: Option<usize>,
    /// Of the slot, or of the stage when there is one.
    pub group: Option<usize>,
    /// Of the slot or of the stage.
    pub rule: Option<usize>,
    /// Of the maxes raised after the block.
    pub review: Option<usize>,
}

/// For a person, counted from 1: `block 1, week 2, day 3, slot 4, group 2`.
impl fmt::Display for Place {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        let parts = [
            ("lift", self.lift),
            ("track", self.track),
            ("block", self.block),
            ("week", self.week),
            ("day", self.day),
            ("slot", self.slot),
            ("stage", self.stage),
            ("group", self.group),
            ("rule", self.rule),
            ("review", self.review),
        ];
        let parts: Vec<String> = parts
            .into_iter()
            .filter_map(|(part, index)| Some(format!("{part} {}", index? + 1)))
            .collect();
        f.write_str(if parts.is_empty() { "program" } else { "" })?;
        f.write_str(&parts.join(", "))
    }
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Problem {
    pub at: Place,
    pub what: What,
}

/// The lists of a program that have a limit.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Part {
    Blocks,
    Weeks,
    Days,
    Slots,
    Groups,
    Stages,
    Conditions,
}

impl fmt::Display for Part {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.write_str(match self {
            Self::Blocks => "blocks",
            Self::Weeks => "weeks",
            Self::Days => "days",
            Self::Slots => "exercises",
            Self::Groups => "groups of sets",
            Self::Stages => "stages",
            Self::Conditions => "conditions",
        })
    }
}

impl fmt::Display for Problem {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "{}: {}", self.at, self.what)
    }
}

#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
pub enum What {
    #[error("a name or id is empty")]
    Empty,
    #[error("the id \"{0}\" is used twice")]
    Duplicate(String),
    #[error("there must be from 1 to {1} {0}")]
    Count(Part, usize),
    #[error("the lift \"{0}\" does not exist")]
    NoSuchLift(String),
    #[error("the track \"{0}\" does not exist")]
    NoSuchTrack(String),
    #[error("the stage \"{0}\" does not exist in this track")]
    NoSuchStage(String),
    #[error("this refers back to itself")]
    Circle,
    #[error("a share must be above 0")]
    ZeroShare,
    #[error("the lift \"{0}\" takes its max from another lift, so it cannot be raised itself")]
    NotAnOwnMax(String),
    #[error("a percentage of a max needs a lift on the slot")]
    PercentWithoutLift,
    #[error("a working weight needs a track on the slot")]
    WorkingWithoutTrack,
    #[error("a rule that changes a working weight or a stage needs a track on the slot")]
    RuleWithoutTrack,
    #[error("a back-off needs a work set before it that is not a back-off itself")]
    BackOffWithoutTopSet,
    #[error("a slot without sets needs a track whose stages all have sets")]
    NoSets,
    #[error("rest must be at most {MAX_REST_SECONDS} seconds")]
    Rest,
    #[error("a day takes from 1 to {MAX_MINUTES} minutes")]
    Minutes,
    #[error("the label of a slot has at most {MAX_TIER} characters")]
    LongTier,
    #[error("a slot or a stage has at most {MAX_SLOT_SETS} sets in all")]
    TooManySets,
    #[error("a superset needs at least two slots with the label \"{0}\"")]
    LonelySuperset(String),
    #[error(transparent)]
    Group(#[from] GroupProblem),
}

/// Every problem in `program`. Empty means the program can be run.
pub fn check(program: &Program) -> Vec<Problem> {
    let mut found = Check { problems: Vec::new(), program };
    found.program();
    found.problems
}

impl Place {
    fn of_lift(lift: usize) -> Self {
        Self { lift: Some(lift), ..Self::default() }
    }

    fn of_track(track: usize) -> Self {
        Self { track: Some(track), ..Self::default() }
    }
}

struct Check<'p> {
    problems: Vec<Problem>,
    program: &'p Program,
}

impl Check<'_> {
    fn add(&mut self, at: Place, what: impl Into<What>) {
        self.problems.push(Problem { at, what: what.into() });
    }

    fn count(&mut self, at: Place, part: Part, len: usize, most: usize) {
        if !(1..=most).contains(&len) {
            self.add(at, What::Count(part, most));
        }
    }

    /// Reports empty and repeated ids. `at` gives the place of each.
    fn ids<'a>(&mut self, ids: impl Iterator<Item = &'a String>, at: impl Fn(usize) -> Place) {
        let mut seen = BTreeSet::new();
        for (index, id) in ids.enumerate() {
            if id.is_empty() {
                self.add(at(index), What::Empty);
            } else if !seen.insert(id) {
                self.add(at(index), What::Duplicate(id.clone()));
            }
        }
    }

    fn lift_exists(&mut self, at: Place, lift: &str) -> bool {
        let exists = self.program.lifts.iter().any(|known| known.id == lift);
        if !exists {
            self.add(at, What::NoSuchLift(lift.to_string()));
        }
        exists
    }

    fn track(&self, id: &str) -> Option<&Track> {
        self.program.tracks.iter().find(|track| track.id == id)
    }

    fn program(&mut self) {
        let program = self.program;
        if program.id.is_empty() || program.name.text.is_empty() {
            self.add(Place::default(), What::Empty);
        }
        self.ids(program.lifts.iter().map(|lift| &lift.id), Place::of_lift);
        self.ids(program.tracks.iter().map(|track| &track.id), Place::of_track);
        self.lifts();
        self.tracks();
        self.count(Place::default(), Part::Blocks, program.blocks.len(), MAX_BLOCKS);
        for (b, block) in program.blocks.iter().enumerate() {
            let at = Place { block: Some(b), ..Place::default() };
            self.count(at, Part::Weeks, block.weeks.len(), MAX_WEEKS);
            for (r, change) in block.review.iter().enumerate() {
                self.own_max(Place { review: Some(r), ..at }, &change.lift);
            }
            for (w, week) in block.weeks.iter().enumerate() {
                let at = Place { week: Some(w), ..at };
                self.count(at, Part::Days, week.days.len(), MAX_DAYS);
                for (d, day) in week.days.iter().enumerate() {
                    self.day(Place { day: Some(d), ..at }, day);
                }
            }
        }
    }

    fn day(&mut self, at: Place, day: &Day) {
        // Every list of days shows them by name.
        if day.name.text.is_empty() {
            self.add(at, What::Empty);
        }
        self.count(at, Part::Slots, day.slots.len(), MAX_SLOTS);
        if day.minutes.is_some_and(|minutes| !(1..=MAX_MINUTES).contains(&minutes)) {
            self.add(at, What::Minutes);
        }
        self.supersets(at, &day.slots);
        for (s, slot) in day.slots.iter().enumerate() {
            self.slot(Place { slot: Some(s), ..at }, slot);
        }
    }

    fn lifts(&mut self) {
        let program = self.program;
        let parent: BTreeMap<&str, &str> = program
            .lifts
            .iter()
            .filter_map(|lift| match &lift.max {
                MaxSource::OfLift { lift: parent, .. } => Some((lift.id.as_str(), parent.as_str())),
                MaxSource::Own(_) => None,
            })
            .collect();
        for (l, lift) in program.lifts.iter().enumerate() {
            let at = Place::of_lift(l);
            if lift.name.text.is_empty() {
                self.add(at, What::Empty);
            }
            if let MaxSource::OfLift { lift: parent_id, share } = &lift.max {
                if share.millionths() == 0 {
                    self.add(at, What::ZeroShare);
                }
                if self.lift_exists(at, parent_id) && circles(&parent, &lift.id) {
                    self.add(at, What::Circle);
                }
            }
        }
    }

    /// `lift` must exist and have a max of its own.
    fn own_max(&mut self, at: Place, lift: &str) {
        if !self.lift_exists(at, lift) {
            return;
        }
        let own = self
            .program
            .lifts
            .iter()
            .any(|known| known.id == lift && matches!(known.max, MaxSource::Own(_)));
        if !own {
            self.add(at, What::NotAnOwnMax(lift.to_string()));
        }
    }

    fn tracks(&mut self) {
        let program = self.program;
        let before: BTreeMap<&str, &str> = program
            .tracks
            .iter()
            .filter_map(|track| match &track.start {
                Start::OfTrack { track: other, .. } => Some((track.id.as_str(), other.as_str())),
                _ => None,
            })
            .collect();
        for (t, track) in program.tracks.iter().enumerate() {
            let at = Place::of_track(t);
            match &track.start {
                Start::Ask | Start::Weight(_) => {}
                Start::OfMax { lift, share } => {
                    if share.millionths() == 0 {
                        self.add(at, What::ZeroShare);
                    }
                    self.lift_exists(at, lift);
                }
                Start::OfTrack { track: other, share } => {
                    if share.millionths() == 0 {
                        self.add(at, What::ZeroShare);
                    }
                    if self.track(other).is_none() {
                        self.add(at, What::NoSuchTrack(other.clone()));
                    } else if circles(&before, &track.id) {
                        self.add(at, What::Circle);
                    }
                }
            }
            self.count(at, Part::Stages, track.stages.len(), MAX_GROUPS);
            let stage_at = |s: usize| Place { stage: Some(s), ..at };
            self.ids(track.stages.iter().map(|stage| &stage.id), stage_at);
            for (s, stage) in track.stages.iter().enumerate() {
                let at = stage_at(s);
                if stage.groups.len() > MAX_GROUPS {
                    self.add(at, What::Count(Part::Groups, MAX_GROUPS));
                }
                if set_count(&stage.groups) > MAX_SLOT_SETS {
                    self.add(at, What::TooManySets);
                }
                self.rules(at, &stage.rules, Some(&track.stages));
            }
        }
    }

    /// `stages` are those of the track the rules act on; `None` when there is no track.
    fn rules(&mut self, at: Place, rules: &[Rule], stages: Option<&[Stage]>) {
        for (r, rule) in rules.iter().enumerate() {
            let at = Place { rule: Some(r), ..at };
            self.when(at, &rule.when);
            for then in &rule.then {
                match then {
                    Then::RaiseMax { lift, .. } => self.own_max(at, lift),
                    _ if stages.is_none() => self.add(at, What::RuleWithoutTrack),
                    Then::Add(_) | Then::Subtract(_) => {}
                    Then::Scale(share) | Then::TakeLifted(share) => {
                        if share.millionths() == 0 {
                            self.add(at, What::ZeroShare);
                        }
                    }
                    Then::GoToStage(target) => {
                        if !stages.is_some_and(|stages| stages.iter().any(|s| &s.id == target)) {
                            self.add(at, What::NoSuchStage(target.clone()));
                        }
                    }
                }
            }
        }
    }

    fn when(&mut self, at: Place, when: &When) {
        match when {
            When::LastSetReps { at_least: 0 } => self.add(at, GroupProblem::Reps),
            When::All(parts) => {
                if parts.is_empty() {
                    self.add(at, What::Count(Part::Conditions, MAX_GROUPS));
                }
                for part in parts {
                    self.when(at, part);
                }
            }
            _ => {}
        }
    }

    fn supersets(&mut self, at: Place, slots: &[Slot]) {
        let mut labels: BTreeMap<&str, usize> = BTreeMap::new();
        for label in slots.iter().filter_map(|slot| slot.superset.as_deref()) {
            *labels.entry(label).or_default() += 1;
        }
        for (label, count) in labels {
            if label.is_empty() {
                self.add(at, What::Empty);
            } else if count < 2 {
                self.add(at, What::LonelySuperset(label.to_string()));
            }
        }
    }

    fn slot(&mut self, at: Place, slot: &Slot) {
        if slot.exercise.id.is_empty() || slot.exercise.name.text.is_empty() {
            self.add(at, What::Empty);
        }
        if slot.rest_seconds.is_some_and(|seconds| seconds > MAX_REST_SECONDS) {
            self.add(at, What::Rest);
        }
        if let Some(tier) = &slot.tier {
            if tier.trim().is_empty() {
                self.add(at, What::Empty);
            } else if tier.chars().count() > MAX_TIER {
                self.add(at, What::LongTier);
            }
        }
        // A lift or track that is named but missing is reported once, here, and the
        // groups are then checked as if it were there.
        if let Some(lift) = &slot.lift {
            self.lift_exists(at, lift);
        }
        let track = slot.track.as_ref().and_then(|id| self.track(id).cloned());
        if let (Some(id), None) = (&slot.track, &track) {
            self.add(at, What::NoSuchTrack(id.clone()));
        }
        // The rules of a slot whose track is named but missing were reported with the track.
        match (&slot.track, &track) {
            (Some(_), None) => {}
            (_, track) => self.rules(at, &slot.rules, track.as_ref().map(|t| t.stages.as_slice())),
        }
        let (has_lift, has_track) = (slot.lift.is_some(), slot.track.is_some());
        if slot.sets.len() > MAX_GROUPS {
            self.add(at, What::Count(Part::Groups, MAX_GROUPS));
        }
        if set_count(&slot.sets) > MAX_SLOT_SETS {
            self.add(at, What::TooManySets);
        }
        if !slot.sets.is_empty() {
            self.groups(at, &slot.sets, has_lift, has_track);
            return;
        }
        match track {
            Some(track) if track.stages.iter().all(|stage| !stage.groups.is_empty()) => {
                for (s, stage) in track.stages.iter().enumerate() {
                    let at = Place { stage: Some(s), ..at };
                    self.groups(at, &stage.groups, has_lift, has_track);
                }
            }
            Some(_) => self.add(at, What::NoSets),
            None if !has_track => self.add(at, What::NoSets),
            None => {}
        }
    }

    fn groups(&mut self, at: Place, groups: &[SetGroup], has_lift: bool, has_track: bool) {
        let mut top_set_seen = false;
        for (g, group) in groups.iter().enumerate() {
            let at = Place { group: Some(g), ..at };
            if let Some(problem) = group.problem() {
                self.add(at, problem);
            }
            match group.load {
                Load::OfMax(_) if !has_lift => self.add(at, What::PercentWithoutLift),
                Load::OfWorking(_) if !has_track => self.add(at, What::WorkingWithoutTrack),
                _ if group.follows_top_set() && !top_set_seen => {
                    self.add(at, What::BackOffWithoutTopSet);
                }
                _ => {}
            }
            if group.role == Role::Work && !group.follows_top_set() {
                top_set_seen = true;
            }
        }
    }
}

/// The sets of `groups` together, counting "up to" groups at their most.
fn set_count(groups: &[SetGroup]) -> usize {
    let count = |group: &SetGroup| {
        let (Sets::Count(sets) | Sets::UpTo(sets)) = group.sets;
        sets as usize
    };
    groups.iter().map(count).sum()
}

/// Whether following `next` from `start` comes back to `start`.
fn circles(next: &BTreeMap<&str, &str>, start: &str) -> bool {
    let mut at = start;
    for _ in 0..=next.len() {
        match next.get(at) {
            Some(&following) if following == start => return true,
            Some(&following) => at = following,
            None => return false,
        }
    }
    // A circle that does not contain `start` is reported at its own members.
    false
}
