//! The account of the lifter: how far this device and the account are the same, what to send,
//! and what two devices changed without knowing of each other.
//!
//! The core never talks to a server. It says what to send ([`ServerCall`]), the app sends it
//! and brings back the answer. Passwords and tokens never come here.

use serde::{Deserialize, Serialize};

use super::{CardioCard, DoneSet, LengthUnit, WeightUnit};

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct AccountView {
    /// Whose data is on this device. `None` when nobody ever signed in. It stays after
    /// signing out: the data is still theirs.
    pub owner: Option<AccountOwner>,
    /// When everything was sent and read last.
    pub synced_at: Option<f64>,
    /// Workouts with something that is not in the account yet, and other things.
    pub waiting_workouts: u32,
    pub waiting_changes: u32,
    /// Changes the server does not take. They stay on this device.
    pub refused: u32,
    /// Things of other devices that cannot be read here. They are safe in the account.
    pub unread: u32,
    /// This app is too old to read on. What is done here is still sent.
    pub needs_update: bool,
    /// How many [`Conflict`]s there are.
    pub conflicts: u32,
    /// The devices of the account, the one that synced last first.
    pub devices: Vec<AccountDevice>,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq, Eq)]
pub struct AccountOwner {
    pub id: String,
    pub email: String,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct AccountDevice {
    pub id: String,
    pub name: String,
    pub synced_at: f64,
    pub this_device: bool,
}

/// The data on this device is somebody else's. [`Request::SwitchAccount`] puts it aside.
///
/// [`Request::SwitchAccount`]: super::Request::SwitchAccount
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq, Eq)]
pub struct OtherAccount {
    pub email: String,
    /// Finished workouts of theirs on this device.
    pub workouts: u32,
    /// Not in their account yet.
    pub waiting_workouts: u32,
    pub waiting_changes: u32,
}

/// A POST of `body` to `path` of the server.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq, Eq)]
pub struct ServerCall {
    pub path: String,
    pub body: String,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub struct Synced {
    /// There is more to send or to read: ask for the next call.
    pub more: bool,
    /// The lifter's data is not what it was: read again what is on the screen.
    pub changed: bool,
}

/// Something two devices changed without knowing of each other. Nothing is lost: the lifter
/// chooses.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct Conflict {
    /// For [`Request::Settle`](super::Request::Settle).
    pub id: String,
    pub about: ConflictAbout,
    /// The one that counts for now is first. At least two.
    pub versions: Vec<ConflictVersion>,
    /// More than one can be kept.
    pub both: bool,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub enum ConflictAbout {
    Set {
        workout: ConflictWorkout,
        exercise: String,
        /// Among the work sets or the warm-ups of the exercise, from 1.
        number: u32,
        warm_up: bool,
    },
    Note {
        workout: ConflictWorkout,
        /// `None` for the note of the whole workout.
        exercise: Option<String>,
    },
    /// Which program is trained now.
    ActiveProgram,
    Program {
        name: String,
    },
    Exercise {
        name: String,
    },
    Gym {
        name: String,
    },
    Palette {
        name: String,
    },
    Measurement {
        at: f64,
    },
    Cardio {
        name: String,
        at: f64,
    },
    /// An activity of the lifter.
    Activity {
        name: String,
    },
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct ConflictWorkout {
    pub id: String,
    /// The day of the program, or empty.
    pub title: String,
    pub started_at: f64,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct ConflictVersion {
    /// For [`Request::Settle`](super::Request::Settle).
    pub id: String,
    /// The device it is from, by its name. `None` when that is not known.
    pub device: Option<String>,
    pub this_device: bool,
    /// By the clock of that device.
    pub at: Option<f64>,
    pub shows: ConflictShows,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub enum ConflictShows {
    /// It is not there: a set that is not done, a gym that is deleted, no program.
    Nothing,
    Set {
        done: DoneSet,
        /// `reps` are seconds.
        timed: bool,
    },
    Note {
        text: String,
    },
    ActiveProgram {
        name: String,
    },
    Program {
        name: String,
        weeks: u32,
        days: u32,
    },
    Exercise {
        name: String,
    },
    /// `bars`: their names.
    Gym {
        name: String,
        bars: Vec<String>,
    },
    /// `colors`: `#RRGGBB`, the background first.
    Palette {
        name: String,
        colors: Vec<String>,
    },
    /// In the units of the body page.
    Measurement {
        at: f64,
        weight: Option<f64>,
        weight_unit: WeightUnit,
        /// In percent.
        body_fat: Option<f64>,
        waist: Option<f64>,
        waist_unit: LengthUnit,
        note: String,
    },
    Cardio {
        card: CardioCard,
        note: String,
    },
    Activity {
        name: String,
    },
}

/// A route on this device, by its record and by what it is called in the account.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq, Eq)]
pub struct RouteHere {
    pub record: String,
    pub id: String,
}

/// A route the way the account keeps it. First every part goes to the server, and then what
/// `session` says about the activity, with the hashes of the parts in this order.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq, Eq)]
pub struct RouteToSend {
    pub id: String,
    /// JSON.
    pub session: String,
    pub parts: Vec<RoutePart>,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq, Eq)]
pub struct RoutePart {
    /// SHA-256 of `body`, in hexadecimal.
    pub hash: String,
    /// JSON.
    pub body: String,
}

/// What became of a route from the account.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq, Eq)]
pub enum TakenRoute {
    /// Its record was here without a route, and has it now.
    Added { record: String },
    /// There was no record of it; now there is one.
    Made { record: String },
    /// The record has a route already. Nothing was changed.
    Here { record: String },
    /// It is not whole, or not a route. Nothing was changed.
    Damaged,
}
