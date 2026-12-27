//! `fittin-sync-protocol`: what devices and the server say to each other, and the rules by
//! which every device ends with the same data. No IO, no clock.
//!
//! ```text
//! an account = a list of events that only grows, numbered by the server
//! a device   = what the first `cursor` events amount to  +  its own events not yet in them
//! ```
//!
//! * The server gives every event the next number of the account ([`Placed::seq`]). That
//!   number is the only order there is. Clocks are shown to the lifter, never compared.
//! * An event says how much of the list its author had read ([`Event::base`]). So everybody
//!   can tell "changed after I saw it" from "changed without seeing it" ([`Event::saw`]).
//! * An event has an id made by its device. Sending it again, because the answer was lost,
//!   adds nothing.
//! * Every device reads the same list in the same order and applies the same rules, so the
//!   order in which devices sync does not matter ([`docs`]; workouts: `fittin_session::merge`).
//! * What two devices changed without knowing of each other is kept side by side until the
//!   lifter chose. Nothing is overwritten in silence.
//! * An event has the version of its content ([`FORMAT`]). A device stops reading at the first
//!   event that is newer than it knows, says so, and goes on sending its own.

pub mod docs;

use serde::de::Error;
use serde::{Deserialize, Deserializer, Serialize};
use serde_json::Value;

/// The version of the talk itself: [`Push`] and [`Answer`].
pub const PROTOCOL: u32 = 1;
/// The version of what events contain. It grows when an older app could not read them.
pub const FORMAT: u32 = 1;
/// Where a [`Push`] is sent, after the address of the server.
pub const PATH: &str = "/v2/sync";
/// The most events in one push, and the most bytes of them (a program with many weeks has a
/// few hundred thousand). The server takes twice that.
pub const PUSH_EVENTS: usize = 500;
pub const PUSH_BYTES: usize = 1_000_000;

/// What an event is about.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Hash)]
#[serde(rename_all = "snake_case")]
pub enum Kind {
    /// One setting. The key is its name.
    Setting,
    /// Which run the lifter trains with now. There is one, with an empty key.
    ActiveRun,
    /// A program. The key is its id. Every version that was ever sent is kept.
    Program,
    /// A run through a program.
    Run,
    /// Something the lifter decided by hand in a run: the key is the run, the item the change.
    RunChange,
    /// The start of a workout.
    Workout,
    /// A command of a workout: the key is the workout, the item the command.
    Command,
    Exercise,
    Gym,
    Palette,
    Measurement,
    /// Nobody sends these yet: the picture itself has no way into the account.
    Photo,
    CardioRecord,
    CardioActivity,
    /// The lifter looked at two versions of something and chose. The key is the conflict.
    Settled,
}

impl Kind {
    /// The word for it in an event and in the database.
    pub fn word(self) -> &'static str {
        match self {
            Self::Setting => "setting",
            Self::ActiveRun => "active_run",
            Self::Program => "program",
            Self::Run => "run",
            Self::RunChange => "run_change",
            Self::Workout => "workout",
            Self::Command => "command",
            Self::Exercise => "exercise",
            Self::Gym => "gym",
            Self::Palette => "palette",
            Self::Measurement => "measurement",
            Self::Photo => "photo",
            Self::CardioRecord => "cardio_record",
            Self::CardioActivity => "cardio_activity",
            Self::Settled => "settled",
        }
    }

    pub fn from_word(word: &str) -> Option<Self> {
        serde_json::from_value(Value::String(word.to_string())).ok()
    }

    /// Whether events of this kind are added one by one and never change: the same item twice
    /// is one. The others are documents, of which the last version counts.
    pub fn only_added(self) -> bool {
        matches!(self, Self::RunChange | Self::Workout | Self::Command)
    }

    /// Whether the lifter is asked when two devices changed the same document. A setting is
    /// one tap to change back, and a run only learns when it ended.
    pub fn asks(self) -> bool {
        !matches!(self, Self::Setting | Self::Run | Self::Settled)
    }
}

/// Something that happened on a device.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct Event {
    /// Unique in the account.
    pub id: String,
    pub kind: Kind,
    pub key: String,
    #[serde(default, skip_serializing_if = "String::is_empty")]
    pub item: String,
    /// The number of the last event of the account that its device had read.
    pub base: u64,
    pub device: String,
    /// When it happened by the clock of the device, in milliseconds since 1970. Shown only.
    pub at: i64,
    pub format: u32,
    pub body: Value,
}

/// An event with its place in the account.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct Placed {
    pub seq: u64,
    #[serde(flatten)]
    pub event: Event,
}

/// Whether the author of an event of `device`, who had read up to `base`, knew of the event
/// `seq` of the device `of`. A device knows what it did itself.
pub fn saw(device: &str, base: u64, of: &str, seq: u64) -> bool {
    seq <= base || device == of
}

impl Event {
    /// Whether the author knew of an earlier event of the account.
    pub fn saw(&self, device: &str, seq: u64) -> bool {
        saw(&self.device, self.base, device, seq)
    }
}

/// The device that asks, by a name the lifter knows it by.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq, Eq)]
pub struct Device {
    pub id: String,
    pub name: String,
}

/// A device sends what it has and asks what is new, in one go.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct Push {
    pub protocol: u32,
    pub device: Device,
    /// The number of the last event it has read.
    pub after: u64,
    pub events: Vec<Event>,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq, Default)]
pub struct Answer {
    /// `after` of the push. An answer to an older push is not used.
    pub after: u64,
    /// The events after it in order, as many as fit.
    pub events: Vec<News>,
    /// The number up to which the account is read with this answer.
    pub upto: u64,
    /// There are more events after that.
    pub more: bool,
    /// Events the server does not take. All others of the push are safe there.
    #[serde(default)]
    pub refused: Vec<Refused>,
    #[serde(default)]
    pub devices: Vec<SeenDevice>,
}

/// An event in an answer.
#[derive(Serialize, Debug, Clone, PartialEq)]
#[serde(untagged)]
pub enum News {
    Event(Placed),
    /// One that was in the push: the device has the rest.
    Own {
        seq: u64,
        id: String,
    },
    /// One this app cannot read: it was made by a newer one.
    Newer {
        seq: u64,
        format: u32,
    },
}

impl<'de> Deserialize<'de> for News {
    fn deserialize<D: Deserializer<'de>>(from: D) -> Result<Self, D::Error> {
        #[derive(Deserialize)]
        struct Head {
            seq: u64,
            #[serde(default)]
            id: String,
            format: Option<u32>,
        }
        let value = Value::deserialize(from)?;
        let head = Head::deserialize(&value).map_err(D::Error::custom)?;
        Ok(match head.format {
            None => Self::Own { seq: head.seq, id: head.id },
            Some(format) if format > FORMAT => Self::Newer { seq: head.seq, format },
            Some(_) => Self::Event(Placed::deserialize(value).map_err(D::Error::custom)?),
        })
    }
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq, Eq)]
pub struct Refused {
    pub id: String,
    pub why: String,
}

/// A device of the account.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq, Eq)]
pub struct SeenDevice {
    pub id: String,
    pub name: String,
    /// When it synced last by the clock of the server, in milliseconds since 1970.
    pub seen_at: i64,
}

/// What the server says about the push as a whole, when it does not answer it.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq, Eq)]
pub struct Trouble {
    pub code: String,
}

/// The server knows fewer events than the device has read: it was set back to an older copy.
/// The device sends everything again.
pub const BEHIND: &str = "server_behind";
/// The app is too old to talk to this server.
pub const TOO_OLD: &str = "app_too_old";
