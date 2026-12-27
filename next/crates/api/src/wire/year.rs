//! The plan of the year: phases of training and days to recover, one after the other.

use serde::{Deserialize, Serialize};

use super::{Date, PlanName};

/// It is a plan of dates only. It never says that something was trained, and it moves no
/// weight.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct YearPlan {
    pub today: Date,
    /// In the order of their days.
    pub phases: Vec<YearPhase>,
    /// There is a plan that this version cannot read, perhaps from a newer one. It is kept
    /// as it is and cannot be changed.
    pub unreadable: bool,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct YearPhase {
    pub id: String,
    pub name: String,
    pub first: Date,
    pub last: Date,
    /// How many days it has, with the first and the last one.
    pub days: u32,
    /// What is trained in it. `None` when the lifter gave none, for days to recover, and
    /// when the program is no longer there.
    pub program: Option<PlanName>,
    pub sessions: Vec<YearSession>,
    /// It has not begun: it can begin on another day or be taken out.
    pub to_come: bool,
    /// It is over: only its name can change.
    pub over: bool,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct YearSession {
    pub date: Date,
    /// The day of the program, as it was called when the phase was made.
    pub name: String,
}

/// The app makes the ids of new phases. Whatever moves a phase moves every later one as
/// much.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub enum YearChange {
    AddPhase {
        id: String,
        name: String,
        first: Date,
        content: PhaseContent,
    },
    /// Days without training, 1 to 90. A phase that is under way then is cut in two and goes
    /// on after them.
    AddRecovery {
        id: String,
        name: String,
        first: Date,
        days: u32,
    },
    MoveStart {
        phase: String,
        to: Date,
    },
    /// The last day, or the day of a test. The sessions of the phase from today on move with
    /// it.
    MoveEnd {
        phase: String,
        to: Date,
    },
    Rename {
        phase: String,
        name: String,
    },
    Remove {
        phase: String,
    },
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub enum PhaseContent {
    /// So many weeks of a program from its first one, 1 to 52; a shorter program begins
    /// again. There is a session every `every_days` days, 1 to 90.
    Program { program: String, weeks: u32, every_days: u32 },
    /// So many days without sessions, 1 to 366.
    Days { days: u32 },
}

/// What a change would do.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct YearPreview {
    pub after: YearPlan,
    /// Every day that moves, phase by phase.
    pub moved: Vec<MovedDay>,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct MovedDay {
    pub what: DayOf,
    /// Of the phase or of the session.
    pub name: String,
    /// `None` for one that is new.
    pub from: Option<Date>,
    /// `None` for one that is gone.
    pub to: Option<Date>,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum DayOf {
    /// The first day of a phase.
    Start,
    /// The last day of a phase.
    End,
    Session,
}

/// Why nothing was changed.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum YearProblem {
    /// A phase needs a name of at most 80 characters.
    Name,
    /// Two phases would have the same day.
    Overlap,
    /// What is past cannot be moved, and nothing can be moved before today.
    Past,
    /// A number is too large or too small, or there are more than 730 sessions.
    Number,
    /// See [`YearPlan::unreadable`].
    Unreadable,
}
