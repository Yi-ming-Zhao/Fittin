//! The workout a record amounts to.

use std::collections::BTreeSet;

use fittin_core::{Ratio, Rpe, Weight};
use fittin_engine::run::{self, Performed, PlannedCopy, SetDone, SlotDone};
use fittin_plan::program::sets::MAX_DROPS;
use fittin_plan::program::{Drop, Exercise, Rated, Role, Text};
use serde::{Deserialize, Serialize};

use crate::record::{Change, Command, On, Record, Source};
use crate::{MAX_ENTRIES, MAX_LABEL, MAX_NOTE, MAX_SETS, MAX_SETUP};

/// A workout as the screen shows it. Calculated from a [`Record`], never stored as the
/// truth.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct Workout {
    pub id: String,
    pub started_at: i64,
    pub finished_at: Option<i64>,
    /// Put away by the lifter; it can be restored.
    pub discarded_at: Option<i64>,
    pub source: Option<Source>,
    /// See [`Start::title`](crate::Start::title).
    pub title: String,
    pub entries: Vec<Entry>,
    pub note: String,
    /// The command an "undo" takes back: the last one that counts, is not itself an undo,
    /// and changed something (at least one of its changes was not ignored).
    pub undo: Option<String>,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Status {
    Open,
    Finished,
    Discarded,
}

/// An exercise of a workout.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct Entry {
    pub id: String,
    pub exercise: Exercise,
    /// The place of the planned slot in its day. `None` for an exercise the lifter added
    /// and after a swap: such an entry moves nothing in the program.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub slot: Option<u32>,
    /// The exercise that was planned here, when another one was done in its place.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub swapped_from: Option<Exercise>,
    /// Entries with the same label are done in turns.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub superset: Option<String>,
    /// What the slot is for in the program: "T1", "Main". It stays with a swap.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub tier: Option<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub rest_seconds: Option<u32>,
    /// What the program says about the slot.
    #[serde(default, skip_serializing_if = "Text::is_empty")]
    pub hint: Text,
    #[serde(default)]
    pub skipped: bool,
    /// The lifter's note.
    #[serde(default, skip_serializing_if = "String::is_empty")]
    pub note: String,
    pub sets: Vec<Set>,
    /// The planned sets the lifter removed, in the order they were removed. They are not
    /// shown, but the program engine gets them as not done, each in its place.
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub removed: Vec<Removed>,
}

/// A planned set the lifter removed.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct Removed {
    pub id: String,
    pub role: Role,
    pub planned: PlannedCopy,
    /// Its place: before this set, which is shown or removed itself; `None` for after the
    /// last one.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub before: Option<String>,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct Set {
    pub id: String,
    pub role: Role,
    /// What was suggested when the workout started; it never changes, except that a set
    /// moved to another exercise by a swap loses it. `None` for a set the lifter added.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub planned: Option<PlannedCopy>,
    /// A back-off: this share of the top set of its exercise.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub back_off: Option<Ratio>,
    /// The share once the top set is rated. Without `back_off` the set weighs what was
    /// planned until then.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub rated: Option<Rated>,
    /// What the program wants to follow the set without a rest.
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub drops: Vec<Drop>,
    /// What the lifter means to do: the suggestion, until it is changed.
    #[serde(default)]
    pub aim: Aim,
    /// Only what the lifter entered. `None` for a set that is not done.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub done: Option<Performed>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub done_at: Option<i64>,
    /// What followed it. Part of this set: the reps and weight of `done` are those before.
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub dropped: Vec<Dropped>,
    #[serde(default, skip_serializing_if = "Observed::is_empty")]
    pub observed: Observed,
    #[serde(default, skip_serializing_if = "String::is_empty")]
    pub note: String,
    /// Left out today: not done, and no longer open ([`Change::SkipSet`]).
    #[serde(default, skip_serializing_if = "std::ops::Not::not")]
    pub skipped: bool,
}

impl Set {
    /// Neither done nor left out today.
    pub fn is_open(&self) -> bool {
        self.done.is_none() && !self.skipped
    }

    /// Whether its weight follows a top set, always or once that is rated.
    pub fn follows_top_set(&self) -> bool {
        self.back_off.is_some() || self.rated.is_some()
    }

    /// How hard the lifter said it was. As in 1.7.1, that of a set that did not go as it
    /// should moves no other set.
    fn rating(&self) -> Option<Rpe> {
        let well = self.observed.outcome.is_none() && self.observed.standard_met != Some(false);
        self.done.and_then(|done| done.rpe).filter(|_| well)
    }
}

/// Reps that followed a set without a rest.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub struct Dropped {
    pub weight: Option<Weight>,
    pub reps: u32,
}

/// What the lifter saw in a set, next to its weight and reps.
#[derive(Debug, Clone, PartialEq, Eq, Default, Serialize, Deserialize)]
pub struct Observed {
    /// How many more reps there would have been.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub left: Option<u32>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub outcome: Option<Outcome>,
    /// Whether it was as the lifter wants it: depth, a pause.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub standard_met: Option<bool>,
    /// The machine, or how it was set up.
    #[serde(default, skip_serializing_if = "String::is_empty")]
    pub setup: String,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum Outcome {
    /// Fewer reps than wanted.
    Missed,
    Failed,
    /// Someone helped.
    Assisted,
    /// Not the whole way.
    Partial,
}

impl Observed {
    pub fn is_empty(&self) -> bool {
        *self == Self::default()
    }

    /// Whether the set says how strong the lifter is, so that it can be compared with others.
    pub fn is_comparable(&self) -> bool {
        matches!(self.outcome, None | Some(Outcome::Missed)) && self.standard_met != Some(false)
    }

    /// Whether the set was what the program asked for, as far as the lifter says. When it
    /// was not, no rule of the program takes it for a success (as in 1.7).
    pub fn counts(&self) -> bool {
        self.outcome.is_none() && self.standard_met != Some(false)
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Default, Serialize, Deserialize)]
pub struct Aim {
    pub weight: Option<Weight>,
    pub reps: Option<u32>,
}

/// The workout, and every change that did nothing.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Replay {
    pub workout: Workout,
    pub ignored: Vec<Ignored>,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Ignored {
    pub command: String,
    /// The place of the change in its command, from 0.
    pub change: usize,
    pub why: Why,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Why {
    NoSuchSet,
    NoSuchEntry,
    /// An undo names a command that is not before it in this workout.
    NoSuchCommand,
    /// A new set or entry has an id that is in use.
    IdTaken,
    TooMany,
    TooLong,
    /// The workout is put away; only restoring it, or an undo, changes it.
    Discarded,
    NotDiscarded,
    NotFinished,
    AlreadyFinished,
    /// A swap of an exercise whose sets are all done.
    NothingLeft,
    /// A skip of a set that is done.
    AlreadyDone,
    /// Another role for a set of the program.
    Planned,
    /// Drops after a set that is not done.
    NotDone,
}

/// A warm-up needs no longer rest than this, whatever its exercise says. In seconds.
pub const REST_AFTER_WARMUP: u32 = 60;

/// The rest since the set done last ([`Workout::rest`]).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Rest<'a> {
    pub entry: &'a Entry,
    pub set: &'a Set,
    /// When the set was done, in milliseconds since 1970.
    pub since: i64,
    /// How long it is meant to be, in seconds.
    pub planned: Option<u32>,
}

impl Workout {
    pub fn status(&self) -> Status {
        match (self.discarded_at, self.finished_at) {
            (Some(_), _) => Status::Discarded,
            (None, Some(_)) => Status::Finished,
            (None, None) => Status::Open,
        }
    }

    pub fn entry(&self, id: &str) -> Option<&Entry> {
        self.entries.iter().find(|entry| entry.id == id)
    }

    /// A set and the entry it is in.
    pub fn set(&self, id: &str) -> Option<(&Entry, &Set)> {
        self.entries
            .iter()
            .find_map(|entry| entry.sets.iter().find(|set| set.id == id).map(|set| (entry, set)))
    }

    /// The sets after `set` in its exercise that are open (neither done nor skipped) and
    /// were suggested like it:
    /// the ones "change the remaining sets too" is about. Whether a set may be left out,
    /// as the later ones of "sets until RPE 9", does not count.
    pub fn same_plan_after(&self, set: &str) -> Vec<&Set> {
        let Some((entry, this)) = self.set(set) else { return Vec::new() };
        let plan = |set: &Set| {
            let planned = set.planned.map(|planned| PlannedCopy { optional: false, ..planned });
            (set.role, planned, set.back_off, set.rated)
        };
        let after = entry.sets.iter().skip_while(|other| other.id != set).skip(1);
        after
            .filter(|other| other.is_open())
            .filter(|other| plan(other) == plan(this) && other.drops == this.drops)
            .collect()
    }

    /// The set a back-off takes its weight from, as the program engine plans it: the
    /// heaviest work set before it in its exercise that is not a back-off itself. A set
    /// weighs what was done when it is done, otherwise what is aimed at; a set without a
    /// weight is passed over, and of equal ones the later counts.
    pub fn top_set_of(&self, back_off: &str) -> Option<&Set> {
        let (entry, this) = self.set(back_off)?;
        // Only a back-off has a top set.
        if !this.follows_top_set() {
            return None;
        }
        let weight = |set: &Set| match set.done {
            Some(done) => done.weight,
            None => set.aim.weight,
        };
        let before = entry.sets.iter().take_while(|other| other.id != back_off);
        before
            .filter(|other| other.role == Role::Work && !other.follows_top_set())
            .filter_map(|other| Some((other, weight(other)?)))
            .max_by_key(|(_, weight)| weight.mass())
            .map(|(top, _)| top)
    }

    /// The back-offs that are not done and take their weight from `set` (see
    /// [`Workout::top_set_of`]).
    pub fn back_offs_of(&self, set: &str) -> Vec<&Set> {
        let Some((entry, _)) = self.set(set) else { return Vec::new() };
        let of_this = |other: &Set| self.top_set_of(&other.id).is_some_and(|top| top.id == set);
        entry.sets.iter().filter(|other| other.done.is_none() && of_this(other)).collect()
    }

    /// The share a back-off takes of its top set now, and the rating when that decided it.
    /// `None` for a set that weighs what was planned.
    pub fn share_of_top_set(&self, back_off: &str) -> Option<(Ratio, Option<Rpe>)> {
        let (_, this) = self.set(back_off)?;
        let rating = self.top_set_of(back_off)?.rating();
        match this.rated.zip(rating) {
            Some((rated, rpe)) => Some((rated.after(rpe), Some(rpe))),
            None => Some((this.back_off?, None)),
        }
    }

    /// The rest since the set done last, as long as there is a set left to do. It is meant
    /// to be as long as the exercise of that set says, but not after a warm-up, which needs
    /// a minute at most, nor in a superset with an exercise after this one that has a set
    /// left: the lifter goes straight on with it.
    pub fn rest(&self) -> Option<Rest<'_>> {
        let open = |entry: &Entry| !entry.skipped && entry.sets.iter().any(Set::is_open);
        if self.status() != Status::Open || !self.entries.iter().any(open) {
            return None;
        }
        let sets =
            self.entries.iter().flat_map(|entry| entry.sets.iter().map(move |set| (entry, set)));
        let done = sets.filter_map(|(entry, set)| Some((entry, set, set.done_at?)));
        // Of sets that were recorded together, the later one.
        let (entry, set, since) = done.max_by_key(|(_, _, at)| *at)?;
        let after = self.entries.iter().skip_while(|other| other.id != entry.id).skip(1);
        let straight_on = entry.superset.is_some()
            && after.filter(|other| other.superset == entry.superset).any(open);
        let planned = entry.rest_seconds.filter(|_| !straight_on).map(|seconds| match set.role {
            Role::Warmup => seconds.min(REST_AFTER_WARMUP),
            Role::Work => seconds,
        });
        Some(Rest { entry, set, since, planned })
    }

    /// The finished workout for the program engine, when it was started from a program.
    ///
    /// Only the planned exercises are in it, each with all its sets, done or not; a
    /// planned set the lifter removed is there as not done, in its place. An exercise
    /// that was skipped or swapped is left out: the engine then has no result for it.
    pub fn done(&self) -> Option<run::Workout> {
        if self.status() != Status::Finished {
            return None;
        }
        let source = self.source.as_ref()?;
        let slots = self
            .entries
            .iter()
            .filter(|entry| !entry.skipped)
            .filter_map(|entry| Some(SlotDone { slot: entry.slot?, sets: sets_done(entry) }))
            .collect();
        Some(run::Workout { id: self.id.clone(), day: source.day, slots })
    }

    fn set_mut(&mut self, id: &str) -> Option<&mut Set> {
        self.entries.iter_mut().find_map(|entry| entry.sets.iter_mut().find(|set| set.id == id))
    }

    fn entry_mut(&mut self, id: &str) -> Option<&mut Entry> {
        self.entries.iter_mut().find(|entry| entry.id == id)
    }

    fn entry_at(&self, id: &str) -> Option<usize> {
        self.entries.iter().position(|entry| entry.id == id)
    }

    /// Where something goes that is to come after `after`: first when there is no
    /// `after`.
    fn place_after(&self, after: Option<&str>) -> Result<usize, Why> {
        match after {
            None => Ok(0),
            Some(id) => self.entry_at(id).map(|at| at + 1).ok_or(Why::NoSuchEntry),
        }
    }

    /// Whether a set with this id is shown or was a removed planned set.
    fn set_id_taken(&self, id: &str) -> bool {
        self.set(id).is_some()
            || self.entries.iter().any(|entry| entry.removed.iter().any(|gone| gone.id == id))
    }

    /// `earlier` says whether a command with this id is before the one being applied.
    fn apply(
        &mut self,
        at: i64,
        change: &Change,
        earlier: &dyn Fn(&str) -> bool,
    ) -> Result<(), Why> {
        if self.discarded_at.is_some() && !matches!(change, Change::Restore | Change::Undo { .. }) {
            return Err(Why::Discarded);
        }
        match change {
            Change::Record { set, done } => {
                let set = self.set_mut(set).ok_or(Why::NoSuchSet)?;
                set.done = Some(*done);
                set.skipped = false;
                // A correction keeps the time the set was done.
                set.done_at.get_or_insert(at);
            }
            Change::Clear { set } => {
                let set = self.set_mut(set).ok_or(Why::NoSuchSet)?;
                (set.done, set.done_at) = (None, None);
                set.dropped.clear();
            }
            Change::Aim { set, weight, reps } => {
                let set = self.set_mut(set).ok_or(Why::NoSuchSet)?;
                set.aim = Aim { weight: *weight, reps: *reps };
            }
            Change::AddSet { entry, set, after, role, weight, reps } => {
                if self.set_id_taken(set) {
                    return Err(Why::IdTaken);
                }
                let entry = self.entry_mut(entry).ok_or(Why::NoSuchEntry)?;
                if entry.sets.len() >= MAX_SETS {
                    return Err(Why::TooMany);
                }
                let place = match after {
                    None => 0,
                    Some(after) => {
                        let found = entry.sets.iter().position(|set| set.id == *after);
                        found.ok_or(Why::NoSuchSet)? + 1
                    }
                };
                let new = Set {
                    id: set.clone(),
                    role: *role,
                    planned: None,
                    back_off: None,
                    rated: None,
                    drops: Vec::new(),
                    aim: Aim { weight: *weight, reps: *reps },
                    done: None,
                    done_at: None,
                    dropped: Vec::new(),
                    observed: Observed::default(),
                    note: String::new(),
                    skipped: false,
                };
                entry.sets.insert(place, new);
            }
            Change::RemoveSet { set } => {
                let (entry, at) = self
                    .entries
                    .iter_mut()
                    .find_map(|entry| {
                        let at = entry.sets.iter().position(|known| known.id == *set)?;
                        Some((entry, at))
                    })
                    .ok_or(Why::NoSuchSet)?;
                let gone = entry.sets.remove(at);
                let next = entry.sets.get(at).map(|next| next.id.clone());
                match gone.planned {
                    Some(planned) => {
                        let removed =
                            Removed { id: gone.id, role: gone.role, planned, before: next };
                        entry.removed.push(removed);
                    }
                    // What was removed before this set is now before the one after it.
                    None => {
                        for removed in &mut entry.removed {
                            if removed.before.as_deref() == Some(gone.id.as_str()) {
                                removed.before.clone_from(&next);
                            }
                        }
                    }
                }
            }
            Change::AddEntry { entry, after, exercise } => {
                if self.entry(entry).is_some() {
                    return Err(Why::IdTaken);
                }
                if self.entries.len() >= MAX_ENTRIES {
                    return Err(Why::TooMany);
                }
                let place = self.place_after(after.as_deref())?;
                self.entries.insert(place, added(entry, exercise.clone()));
            }
            Change::RemoveEntry { entry } => {
                let at = self.entry_at(entry).ok_or(Why::NoSuchEntry)?;
                self.entries.remove(at);
            }
            Change::Move { entry, after } => {
                let from = self.entry_at(entry).ok_or(Why::NoSuchEntry)?;
                if after.as_ref() == Some(entry) {
                    return Err(Why::NoSuchEntry);
                }
                // Looked up before anything moves, so a missing `after` changes nothing.
                self.place_after(after.as_deref())?;
                let moved = self.entries.remove(from);
                let to = self.place_after(after.as_deref())?;
                self.entries.insert(to, moved);
            }
            Change::Swap { entry, exercise, rest } => self.swap(entry, exercise, rest)?,
            Change::Superset { entries, label } => {
                if label.as_ref().is_some_and(|label| label.chars().count() > MAX_LABEL) {
                    return Err(Why::TooLong);
                }
                if entries.iter().any(|id| self.entry(id).is_none()) {
                    return Err(Why::NoSuchEntry);
                }
                for entry in self.entries.iter_mut().filter(|entry| entries.contains(&entry.id)) {
                    entry.superset.clone_from(label);
                }
            }
            Change::Skip { entry, skipped } => {
                self.entry_mut(entry).ok_or(Why::NoSuchEntry)?.skipped = *skipped;
            }
            Change::SkipSet { set, skipped } => {
                let set = self.set_mut(set).ok_or(Why::NoSuchSet)?;
                if *skipped && set.done.is_some() {
                    return Err(Why::AlreadyDone);
                }
                set.skipped = *skipped;
            }
            Change::Role { set, role } => {
                let set = self.set_mut(set).ok_or(Why::NoSuchSet)?;
                if set.planned.is_some() {
                    return Err(Why::Planned);
                }
                set.role = *role;
            }
            Change::Rest { entry, seconds } => {
                self.entry_mut(entry).ok_or(Why::NoSuchEntry)?.rest_seconds = *seconds;
            }
            Change::Note { on, text } => {
                if text.chars().count() > MAX_NOTE {
                    return Err(Why::TooLong);
                }
                let note = match on {
                    On::Workout => &mut self.note,
                    On::Entry(id) => &mut self.entry_mut(id).ok_or(Why::NoSuchEntry)?.note,
                    On::Set(id) => &mut self.set_mut(id).ok_or(Why::NoSuchSet)?.note,
                };
                note.clone_from(text);
            }
            Change::Drops { set, done } => {
                let set = self.set_mut(set).ok_or(Why::NoSuchSet)?;
                if set.done.is_none() {
                    return Err(Why::NotDone);
                }
                if done.len() > MAX_DROPS {
                    return Err(Why::TooMany);
                }
                set.dropped.clone_from(done);
            }
            Change::Observe { set, observed } => {
                let set = self.set_mut(set).ok_or(Why::NoSuchSet)?;
                if observed.setup.chars().count() > MAX_SETUP {
                    return Err(Why::TooLong);
                }
                set.observed.clone_from(observed);
            }
            // A finished workout is moved as a whole: it took as long as it took.
            Change::StartedAt { at } => {
                let moved = at.saturating_sub(self.started_at);
                self.finished_at = self.finished_at.map(|end| end.saturating_add(moved));
                self.started_at = *at;
            }
            Change::Finish => {
                if self.finished_at.is_some() {
                    return Err(Why::AlreadyFinished);
                }
                self.finished_at = Some(at);
            }
            Change::Reopen => {
                self.finished_at.take().ok_or(Why::NotFinished)?;
            }
            Change::Discard => self.discarded_at = Some(at),
            Change::Restore => {
                self.discarded_at.take().ok_or(Why::NotDiscarded)?;
            }
            // Which commands count is decided before any is applied; here an undo only
            // says whether it named an earlier command.
            Change::Undo { command } => {
                if !earlier(command) {
                    return Err(Why::NoSuchCommand);
                }
            }
        }
        Ok(())
    }

    /// Another exercise for an entry. The sets that are done stay with the exercise they
    /// were done with; the others go on with the new one, in a new entry `rest` when both
    /// kinds are there. Neither entry is the planned slot any more.
    fn swap(&mut self, entry: &str, exercise: &Exercise, rest: &str) -> Result<(), Why> {
        let at = self.entry_at(entry).ok_or(Why::NoSuchEntry)?;
        let sets = &self.entries[at].sets;
        let any_done = sets.iter().any(|set| set.done.is_some());
        let any_open = sets.iter().any(|set| set.done.is_none());
        if any_done && !any_open {
            return Err(Why::NothingLeft);
        }
        let split = any_done;
        if split && self.entry(rest).is_some() {
            return Err(Why::IdTaken);
        }
        if split && self.entries.len() >= MAX_ENTRIES {
            return Err(Why::TooMany);
        }
        let old = &mut self.entries[at];
        old.slot = None;
        let planned = old.swapped_from.clone().unwrap_or_else(|| old.exercise.clone());
        let unplanned = |mut set: Set| {
            // The reps still make sense for another exercise; the weights do not.
            (set.planned, set.back_off, set.aim.weight) = (None, None, None);
            set.rated = None;
            set.drops.clear();
            set
        };
        if !split {
            old.sets = std::mem::take(&mut old.sets).into_iter().map(unplanned).collect();
            old.exercise = exercise.clone();
            old.swapped_from = Some(planned);
            return Ok(());
        }
        let (done, open): (Vec<Set>, Vec<Set>) =
            std::mem::take(&mut old.sets).into_iter().partition(|set| set.done.is_some());
        old.sets = done;
        let new = Entry {
            sets: open.into_iter().map(unplanned).collect(),
            swapped_from: Some(planned),
            superset: old.superset.clone(),
            tier: old.tier.clone(),
            rest_seconds: old.rest_seconds,
            ..added(rest, exercise.clone())
        };
        self.entries.insert(at + 1, new);
        Ok(())
    }
}

/// An exercise that no program planned, without sets.
pub fn added(id: &str, exercise: Exercise) -> Entry {
    Entry {
        id: id.to_string(),
        exercise,
        slot: None,
        swapped_from: None,
        superset: None,
        tier: None,
        rest_seconds: None,
        hint: Text::default(),
        skipped: false,
        note: String::new(),
        sets: Vec::new(),
        removed: Vec::new(),
    }
}

/// The sets of a planned exercise for the engine: the ones shown, and the planned ones
/// that were removed, as not done, each back in its place.
fn sets_done(entry: &Entry) -> Vec<SetDone> {
    // A set that did not go as it should has no reps for the program.
    let reps = |set: &Set, done: Performed| if set.observed.counts() { done.reps } else { 0 };
    let done = |set: &Set| set.done.map(|done| Performed { reps: reps(set, done), ..done });
    let shown = |set: &Set| SetDone { role: set.role, planned: set.planned, done: done(set) };
    let mut sets: Vec<(&str, SetDone)> =
        entry.sets.iter().map(|set| (set.id.as_str(), shown(set))).collect();
    // The last one removed first: the set it was before is then back already.
    for removed in entry.removed.iter().rev() {
        let before = removed.before.as_deref();
        let at = before.and_then(|before| sets.iter().position(|(id, _)| *id == before));
        let set = SetDone { role: removed.role, planned: Some(removed.planned), done: None };
        sets.insert(at.unwrap_or(sets.len()), (&removed.id, set));
    }
    sets.into_iter().map(|(_, set)| set).collect()
}

fn undone_by(command: &Command) -> impl Iterator<Item = &str> {
    command.changes.iter().filter_map(|change| match change {
        Change::Undo { command } => Some(command.as_str()),
        _ => None,
    })
}

pub(crate) fn replay(record: &Record) -> Replay {
    let commands = &record.commands;
    let earlier = |index: usize, id: &str| commands[..index].iter().any(|known| known.id == id);
    // From the last command back: a command counts unless a later one that counts takes
    // it back. So undoing an undo brings the first command back.
    let mut taken_back: BTreeSet<&str> = BTreeSet::new();
    let mut counts = vec![false; commands.len()];
    for (index, command) in commands.iter().enumerate().rev() {
        if taken_back.contains(command.id.as_str()) {
            continue;
        }
        counts[index] = true;
        taken_back.extend(undone_by(command).filter(|id| earlier(index, id)));
    }

    let mut workout = Workout {
        id: record.id.clone(),
        started_at: record.start.at,
        finished_at: None,
        discarded_at: None,
        source: record.start.source.clone(),
        title: record.start.title.clone(),
        entries: record.start.entries.clone(),
        note: String::new(),
        undo: None,
    };
    let mut ignored = Vec::new();
    for (index, command) in commands.iter().enumerate().filter(|(index, _)| counts[*index]) {
        let mut changed = false;
        for (place, change) in command.changes.iter().enumerate() {
            match workout.apply(command.at, change, &|id| earlier(index, id)) {
                Ok(()) => changed = true,
                Err(why) => {
                    ignored.push(Ignored { command: command.id.clone(), change: place, why });
                }
            }
        }
        if changed && undone_by(command).next().is_none() {
            workout.undo = Some(command.id.clone());
        }
    }
    Replay { workout, ignored }
}
