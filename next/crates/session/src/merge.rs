//! One workout, changed on two devices that did not know of each other.
//!
//! The commands of both are put in the one order the server gave them, and replayed
//! ([`Record::replay`](crate::Record::replay)). That is right nearly always: two phones that
//! logged different sets simply add up. Two things could still lose work, so they are kept
//! from doing it here:
//!
//! * **A workout that is put away** while another device goes on with it stays open: that
//!   command is held back ([`held`]).
//! * **A set or a note that does not show** in the result, because the other device wrote
//!   something else there, or took the set or its exercise away, is kept beside it
//!   ([`keep_beside`]), so the lifter sees both.
//!
//! The second is not a list of cases. It compares what each device showed with what the
//! merged workout shows, so whatever the commands were, a set that was recorded is either in
//! the workout or beside it.

use std::collections::BTreeMap;

use fittin_engine::run::Performed;
use fittin_plan::program::{Exercise, Role};
use serde::{Deserialize, Serialize};

use crate::record::{Change, Command, On, Record, Start};

/// A command the server has given its place.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Placed {
    pub command: Command,
    pub seq: u64,
    pub device: String,
    /// How far the device had read when the lifter did this.
    pub base: u64,
}

impl Placed {
    /// Whether whoever did this knew of an earlier command.
    fn saw(&self, earlier: &Self) -> bool {
        earlier.seq <= self.base || (earlier.device == self.device && earlier.seq < self.seq)
    }
}

/// Something the lifter wrote down in a workout.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum Wrote {
    Set {
        entry: String,
        exercise: Exercise,
        role: Role,
        /// Its number among the work sets or the warm-ups of the exercise, from 1.
        number: u32,
        done: Performed,
    },
    Note(String),
}

/// What a device showed and the merged workout does not.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Beside {
    pub on: On,
    pub wrote: Wrote,
    pub device: String,
    /// The last command of that device: who has read it has read this.
    pub seq: u64,
    pub at: i64,
}

/// Whether two devices wrote the same.
fn same(a: &Wrote, b: &Wrote) -> bool {
    match (a, b) {
        (Wrote::Set { exercise: a, done: x, .. }, Wrote::Set { exercise: b, done: y, .. }) => {
            a.id == b.id && x == y
        }
        (Wrote::Note(a), Wrote::Note(b)) => a == b,
        _ => false,
    }
}

/// Which commands do nothing for now: putting the workout away while another device, which
/// did not know, changed it. `commands` in the order of the server.
pub fn held(commands: &[Placed]) -> Vec<bool> {
    let puts_away = |change: &Change| matches!(change, Change::Discard);
    let works = |other: &Placed| !other.command.changes.iter().all(puts_away);
    commands
        .iter()
        .map(|this| {
            this.command.changes.iter().any(puts_away)
                && commands.iter().any(|other| {
                    works(other) && other.seq != this.seq && !this.saw(other) && !other.saw(this)
                })
        })
        .collect()
}

/// By a name for the set or the note.
type Written = BTreeMap<String, (On, Wrote)>;

fn name(on: &On, wrote: &Wrote) -> String {
    let what = if matches!(wrote, Wrote::Note(_)) { "note" } else { "set" };
    match on {
        On::Workout => what.to_string(),
        On::Entry(id) => format!("{what}:entry:{id}"),
        On::Set(id) => format!("{what}:set:{id}"),
    }
}

impl Beside {
    /// The set or the note it is about, unique in the workout.
    pub fn name(&self) -> String {
        name(&self.on, &self.wrote)
    }
}

fn written<'a>(id: &str, start: &Start, commands: impl Iterator<Item = &'a Placed>) -> Written {
    let mut record = Record::new(id, start.clone());
    record.commands = commands.map(|placed| placed.command.clone()).collect();
    let workout = record.workout();
    let mut all = Written::new();
    let mut add = |on: On, wrote: Wrote| all.insert(name(&on, &wrote), (on, wrote));
    let mut note = |on: On, text: &str| {
        if !text.is_empty() {
            add(on, Wrote::Note(text.to_string()));
        }
    };
    note(On::Workout, &workout.note);
    for entry in &workout.entries {
        note(On::Entry(entry.id.clone()), &entry.note);
        for set in &entry.sets {
            note(On::Set(set.id.clone()), &set.note);
        }
    }
    for entry in &workout.entries {
        let (mut work, mut warm_ups) = (0, 0);
        for set in &entry.sets {
            let number = match set.role {
                Role::Work => &mut work,
                Role::Warmup => &mut warm_ups,
            };
            *number += 1;
            let Some(done) = set.done else { continue };
            let wrote = Wrote::Set {
                entry: entry.id.clone(),
                exercise: entry.exercise.clone(),
                role: set.role,
                number: *number,
                done,
            };
            add(On::Set(set.id.clone()), wrote);
        }
    }
    all
}

/// Brings what is kept beside a workout up to date with the last of `commands`, which are in
/// the order of the server and go up to that one.
///
/// Sets and notes that only the author of the last command or only somebody unknown to them
/// showed are added; what the workout shows by now is taken out. The rest stays until the
/// lifter chose, also when somebody who knew of both went on with the workout.
pub fn keep_beside(id: &str, start: &Start, commands: &[Placed], kept: &mut Vec<Beside>) {
    let Some(last) = commands.last() else { return };
    // Of every other device its last command, when it was not known.
    let mut others: Vec<&Placed> = Vec::new();
    for command in commands.iter().filter(|command| command.seq != last.seq && !last.saw(command)) {
        others.retain(|other| other.device != command.device);
        others.push(command);
    }
    if others.is_empty() && kept.is_empty() {
        return;
    }
    // The author goes on from what they wrote themselves, and has read nothing in between: what
    // they show now takes the place of what they showed then.
    kept.retain(|beside| {
        let then = commands.iter().find(|command| command.seq == beside.seq);
        let read = |then: &Placed| {
            let between = |command: &Placed| command.seq > then.base && command.seq <= last.base;
            commands.iter().any(|command| command.device != last.device && between(command))
        };
        beside.device != last.device || then.is_none_or(read)
    });
    let held = held(commands);
    let counts = commands.iter().zip(&held).filter(|(_, held)| !**held).map(|(command, _)| command);
    let merged = written(id, start, counts);
    let shows = |all: &Written, name: &str, wrote: &Wrote| {
        all.get(name).is_some_and(|(_, there)| same(there, wrote))
    };
    let known = |to: &Placed, command: &Placed| command.seq == to.seq || to.saw(command);
    let shown = |to: &Placed| written(id, start, commands.iter().filter(|c| known(to, c)));
    for other in others {
        let both = commands.iter().filter(|c| known(last, c) && known(other, c));
        let before = written(id, start, both);
        for side in [last, other] {
            for (name, (on, wrote)) in shown(side) {
                if shows(&before, &name, &wrote) || shows(&merged, &name, &wrote) {
                    continue;
                }
                kept.retain(|beside| beside.device != side.device || beside.name() != name);
                kept.push(Beside {
                    on,
                    wrote,
                    device: side.device.clone(),
                    seq: side.seq,
                    at: side.command.at,
                });
            }
        }
    }
    kept.retain(|beside| !shows(&merged, &beside.name(), &beside.wrote));
}
