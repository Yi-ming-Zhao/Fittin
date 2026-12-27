//! The plan editor: a form as its page will show it, what is kept of it until it is saved,
//! and how the weight of an exercise moves, chosen from a short list.

use serde::{Deserialize, Serialize};

use super::{ProgramForm, ProgramProblem, ProgramView, SlotForm, TrackForm, Weight};

/// A form as the page of the program will show it, and everything that is wrong with it.
/// With problems, the view is what can be said of the rest.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct FormView {
    pub program: ProgramView,
    pub problems: Vec<ProgramProblem>,
}

/// Changes to a program that are not saved yet.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct DraftCard {
    /// The program that is changed; empty for a new one.
    pub id: String,
    pub name: String,
    /// When something was last changed.
    pub changed_at: f64,
}

/// How the weight of an exercise moves from session to session.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub enum PatternForm {
    /// The lifter chooses the weight every time, or the program says it.
    Choose,
    /// A share of a max. With `raise`, a session with every set done asks to raise it.
    OfMax { raise: Option<Weight> },
    /// The working weight stays until the lifter changes it.
    Stay,
    /// More weight after a session with every set done.
    AddWeight { add: Weight, back: Option<StepBackForm> },
    /// First more reps; more weight when every set is at the top of its range.
    RepsFirst { add: Weight },
    /// More weight when every set was done and none was harder than planned.
    ByRpe { add: Weight },
    /// More weight while every set is done; after a missed set the same weight with fewer
    /// reps, and after the last step back to the first with this much taken off.
    Steps { add: Weight, less_percent: f64 },
}

/// Less weight after so many sessions in a row with a missed set, from 1 to 5.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct StepBackForm {
    pub misses: u32,
    pub less_percent: f64,
}

/// An exercise with its track, after its pattern was changed.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct Patterned {
    pub slot: SlotForm,
    /// `None`: it has no working weight any more.
    pub track: Option<TrackForm>,
}

/// A form that was kept, when there is one.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct Draft {
    pub form: Option<ProgramForm>,
    pub changed_at: Option<f64>,
}

/// A QR code: `size` squares each way, row by row, dark or not. The empty margin of four
/// squares around it is not in it.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct QrCode {
    pub size: u32,
    pub dark: Vec<bool>,
}
