//! What is stored of a workout.

use fittin_core::Weight;
use fittin_engine::run::{DayRef, Performed};
use fittin_plan::program::{Exercise, Role};
use serde::{Deserialize, Serialize};

use crate::workout::{Dropped, Entry, Observed, Replay, Workout, replay};

/// A workout as it is stored: its start and every command since.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct Record {
    pub id: String,
    pub start: Start,
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub commands: Vec<Command>,
}

/// The workout before the first command.
#[derive(Debug, Clone, PartialEq, Eq, Default, Serialize, Deserialize)]
pub struct Start {
    /// Milliseconds since 1970. For a workout entered later, the time it took place.
    pub at: i64,
    /// The day of a program it was started from.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub source: Option<Source>,
    /// The gym it was started in, by its id. `None` before gyms were saved.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub gym: Option<String>,
    /// What a workout without a program is called; empty when it has no name.
    #[serde(default, skip_serializing_if = "String::is_empty")]
    pub title: String,
    /// The exercises and sets as they were suggested.
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub entries: Vec<Entry>,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct Source {
    /// The run of the program.
    pub run: String,
    pub day: DayRef,
}

/// Changes that happen together and are taken back together.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct Command {
    pub id: String,
    /// When the lifter did it, in milliseconds since 1970. Shown, never compared.
    pub at: i64,
    pub changes: Vec<Change>,
}

/// What a note is about.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum On {
    Workout,
    Entry(String),
    Set(String),
}

/// One change to a workout. Sets and entries are named by their ids.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum Change {
    /// The set was done like this. For a set that is done already: a correction.
    Record {
        set: String,
        done: Performed,
    },
    /// The set was not done after all.
    Clear {
        set: String,
    },
    /// What the lifter means to do in a set. Only this set changes; "the remaining sets
    /// too" is a command with one of these for each of them. A set that is done keeps what
    /// was done; its aim counts again when it is cleared.
    Aim {
        set: String,
        weight: Option<Weight>,
        reps: Option<u32>,
    },
    /// A new set with the id `set`, after the set `after` or as the first one.
    AddSet {
        entry: String,
        set: String,
        after: Option<String>,
        role: Role,
        weight: Option<Weight>,
        reps: Option<u32>,
    },
    /// The set is gone from the exercise. A planned set still goes to the program engine,
    /// as not done, in its place ([`Entry::removed`]), and its id stays taken. A set the
    /// lifter added, or one that a swap moved, is simply gone.
    RemoveSet {
        set: String,
    },
    /// A new exercise with the id `entry`, after the entry `after` or as the first one.
    AddEntry {
        entry: String,
        after: Option<String>,
        exercise: Exercise,
    },
    RemoveEntry {
        entry: String,
    },
    /// Moves an exercise to after the entry `after`, or to the top. After itself it is
    /// answered with [`Why::NoSuchEntry`](crate::Why::NoSuchEntry).
    Move {
        entry: String,
        after: Option<String>,
    },
    /// Another exercise in place of this one, for the sets that are not done yet. They
    /// keep their reps and lose their weights. When some sets are done already, those
    /// stay with their exercise and the others move to a new entry with the id `rest`.
    /// The planned lift is then left as if it had not been trained today.
    Swap {
        entry: String,
        exercise: Exercise,
        rest: String,
    },
    /// Exercises done in turns. `None` takes the entries out of their superset.
    Superset {
        entries: Vec<String>,
        label: Option<String>,
    },
    /// The exercise is left out today, or not after all.
    Skip {
        entry: String,
        skipped: bool,
    },
    /// One set is left out today, or not after all. A skipped set is not done, so the
    /// program counts it as missed, the same as a set still open at the finish; it is only
    /// no longer open. A set that is done is not skipped ([`Why::AlreadyDone`]): it is
    /// cleared first. Recording a skipped set takes the skip back.
    ///
    /// [`Why::AlreadyDone`]: crate::Why::AlreadyDone
    SkipSet {
        set: String,
        skipped: bool,
    },
    /// A set the lifter added is a warm-up or a work set. One of the program keeps its role
    /// ([`Why::Planned`]): the program counts on it.
    ///
    /// [`Why::Planned`]: crate::Why::Planned
    Role {
        set: String,
        role: Role,
    },
    /// How long the rest after a set of this exercise is meant to be, today. `None`: as
    /// long as it takes.
    Rest {
        entry: String,
        seconds: Option<u32>,
    },
    Note {
        on: On,
        text: String,
    },
    /// What followed a set without a rest, in place of what was said before. Nothing takes
    /// it away. Only a set that is done has something after it.
    Drops {
        set: String,
        done: Vec<Dropped>,
    },
    /// What the lifter saw in a set, in place of what was said before.
    Observe {
        set: String,
        observed: Observed,
    },
    /// Moves the start, for a workout that is entered later.
    StartedAt {
        at: i64,
    },
    Finish,
    /// A finished workout is open again.
    Reopen,
    /// The workout is put away. It stays in the record and can be restored.
    Discard,
    Restore,
    /// Takes back a whole earlier command of this workout, wherever the workout is: also
    /// while it is discarded, and it stays discarded unless the command taken back is the
    /// discard. An undo can be undone.
    Undo {
        command: String,
    },
}

impl Record {
    pub fn new(id: impl Into<String>, start: Start) -> Self {
        Self { id: id.into(), start, commands: Vec::new() }
    }

    /// Adds a command, unless one with its id is there already. Says whether it was added.
    pub fn push(&mut self, command: Command) -> bool {
        let new = self.commands.iter().all(|known| known.id != command.id);
        if new {
            self.commands.push(command);
        }
        new
    }

    /// The workout now, and the changes that did nothing.
    pub fn replay(&self) -> Replay {
        replay(self)
    }

    pub fn workout(&self) -> Workout {
        self.replay().workout
    }
}
