//! A program while it is changed, as text and as a code to share.
//!
//! A form has the same parts as the program (`fittin_plan::program`), in the same order,
//! and everything in it can be changed. Percentages are what the lifter types: 85 is 85 %.
//! Lifts, tracks and stages are named by their ids, which the app makes for new ones.

use std::collections::BTreeMap;

use serde::{Deserialize, Serialize};

use super::{Condition, EquipmentKind, MaxKind, ProgramView, Reps, Role, WeekKind, Weight};

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct ProgramForm {
    /// The program it was read from. Empty for a new one.
    pub id: String,
    /// The version it was read from. The app sends it back as it is.
    pub version: u32,
    /// The language its names are in. The app sends it back as it is.
    pub language: String,
    pub name: EditText,
    pub description: EditText,
    /// It starts again after the last week. Otherwise the lifter gets a review.
    pub repeats: bool,
    pub lifts: Vec<LiftForm>,
    pub tracks: Vec<TrackForm>,
    pub blocks: Vec<BlockForm>,
}

/// A text the lifter can change.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct EditText {
    /// What the field shows, and what the lifter makes of it.
    pub text: String,
    /// The text in every language, as the core sent it. The app sends it back as it is, and
    /// leaves it empty for a text of its own. The core keeps the translations of a text that
    /// was not changed.
    pub saved: BTreeMap<String, String>,
}

/// Something with a max: the squat, or a block pull at 90 % of the deadlift.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct LiftForm {
    pub id: String,
    pub name: EditText,
    pub max: LiftMaxForm,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub enum LiftMaxForm {
    /// The lifter enters it before the program starts.
    Own { kind: MaxKind },
    /// A percentage of the max of another lift, by its id.
    OfLift { lift: String, percent: f64 },
}

/// A working weight that goes from session to session, and its stages.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct TrackForm {
    pub id: String,
    pub start: StartForm,
    /// At least one.
    pub stages: Vec<StageForm>,
}

/// The first working weight of a track.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub enum StartForm {
    /// The lifter enters it.
    Ask,
    Weight {
        weight: Weight,
    },
    OfMax {
        lift: String,
        percent: f64,
    },
    OfTrack {
        track: String,
        percent: f64,
    },
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct StageForm {
    pub id: String,
    pub name: EditText,
    /// The sets of an exercise on this track that has none of its own.
    pub groups: Vec<GroupForm>,
    /// Checked in order after a session; the first that holds is applied.
    pub rules: Vec<RuleForm>,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct RuleForm {
    /// Every one of these holds; at least one.
    pub when: Vec<Condition>,
    /// Nothing: the rules after it are not applied.
    pub then: Vec<ActionForm>,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub enum ActionForm {
    Add {
        weight: Weight,
    },
    Subtract {
        weight: Weight,
    },
    /// The working weight becomes this percentage of itself.
    Scale {
        percent: f64,
    },
    /// The working weight becomes this percentage of the heaviest work set of the session.
    TakeLifted {
        percent: f64,
    },
    /// By the id of the stage.
    GoToStage {
        stage: String,
    },
    /// Asks to raise the max of a lift, by its id.
    RaiseMax {
        lift: String,
        by: Weight,
    },
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct BlockForm {
    pub name: EditText,
    pub weeks: Vec<WeekForm>,
    /// The maxes to raise after the block, when the lifter agrees.
    pub review: Vec<ReviewForm>,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct ReviewForm {
    pub lift: String,
    pub add: Weight,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct WeekForm {
    pub name: EditText,
    pub kind: WeekKind,
    pub days: Vec<DayForm>,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct DayForm {
    pub name: EditText,
    /// How long the day takes. `None`: the core estimates it from the sets.
    pub minutes: Option<u32>,
    pub slots: Vec<SlotForm>,
}

/// An exercise of a day.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct SlotForm {
    /// The id of the exercise in the library.
    pub exercise: String,
    pub name: EditText,
    /// Only when the program says something else than the library.
    pub equipment: Option<EquipmentKind>,
    /// The lift whose max percentages refer to, by its id.
    pub lift: Option<String>,
    /// The track of its working weight, by its id.
    pub track: Option<String>,
    /// Empty: those of the stage of its track.
    pub groups: Vec<GroupForm>,
    /// The planned rest after a set.
    pub rest_seconds: Option<u32>,
    pub note: EditText,
    /// In place of the rules of the stage, for this slot in this week only.
    pub rules: Vec<RuleForm>,
    /// Exercises of a day with the same label are done in turns.
    pub superset: Option<String>,
    /// A short label such as "T1".
    pub tier: Option<String>,
}

/// Equal sets: `4x3 -10%`.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct GroupForm {
    pub role: Role,
    pub sets: u32,
    /// Sets are done until one reaches the RPE, and at most `sets`.
    pub until_rpe: bool,
    pub reps: Reps,
    /// From 1 to 10, in halves.
    pub rpe: Option<f64>,
    pub load: LoadForm,
    /// What the sets weigh once the top set before them is rated. Until then `load` counts.
    #[serde(default)]
    pub rated: Option<RatedForm>,
    /// What follows each set without a rest; at most 20. Drafts kept before 2.0 had drops
    /// do not have it.
    #[serde(default)]
    pub drops: Vec<DropForm>,
}

/// This much less than the top set, and so much less when that was RPE 9 or more: 10 and 12
/// for `-10%/-12%`.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq)]
pub struct RatedForm {
    pub percent: f64,
    pub hard: f64,
}

/// `> 8 -25%`
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct DropForm {
    pub reps: u32,
    pub load: DropLoadForm,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq)]
pub enum DropLoadForm {
    /// This much less than the weight just before it.
    Less {
        percent: f64,
    },
    Fixed {
        weight: Weight,
    },
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub enum LoadForm {
    /// The lifter chooses; with an RPE and a one-rep max, the chart suggests a weight.
    Open,
    Fixed {
        weight: Weight,
    },
    /// Of the max of the slot's lift.
    OfMax {
        percent: f64,
    },
    /// This much less than the top set lifted today: 10 for `-10%`.
    BackOff {
        percent: f64,
    },
    /// Of the working weight of the slot's track.
    OfWorking {
        percent: f64,
    },
}

/// What is wrong in a form, and where.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct ProgramProblem {
    pub place: ProgramPlace,
    pub problem: ProgramFault,
}

/// A place in a form: positions in its lists, counted from 0. Nothing given is the program
/// itself. With a `slot`, `stage` is one of the track of the slot.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, Default, PartialEq)]
pub struct ProgramPlace {
    pub lift: Option<u32>,
    pub track: Option<u32>,
    pub block: Option<u32>,
    pub week: Option<u32>,
    pub day: Option<u32>,
    pub slot: Option<u32>,
    pub stage: Option<u32>,
    pub group: Option<u32>,
    pub rule: Option<u32>,
    pub review: Option<u32>,
}

/// The lists of a program that have a limit.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum ProgramPart {
    Blocks,
    Weeks,
    Days,
    Exercises,
    Groups,
    Stages,
    Conditions,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub enum ProgramFault {
    /// A name or an id is missing.
    NoName,
    SameId {
        id: String,
    },
    /// There are none of these, or more than `most`.
    Count {
        part: ProgramPart,
        most: u32,
    },
    NoSuchLift {
        lift: String,
    },
    NoSuchTrack {
        track: String,
    },
    NoSuchStage {
        stage: String,
    },
    /// It takes its weight from something that takes its weight from it.
    Circle,
    /// The max of this lift comes from another one, so it cannot be raised itself.
    NotAnOwnMax {
        lift: String,
    },
    PercentNeedsLift,
    WorkingWeightNeedsTrack,
    RuleNeedsTrack,
    BackOffNeedsTopSet,
    NoSets,
    Rest {
        most: u32,
    },
    Minutes {
        most: u32,
    },
    LongTier {
        most: u32,
    },
    TooManySets {
        most: u32,
    },
    /// Only one exercise of the day has this label.
    LonelySuperset {
        label: String,
    },
    Sets {
        most: u32,
    },
    Reps {
        most: u32,
    },
    Seconds {
        most: u32,
    },
    /// The lower number of reps is not below the upper one.
    RepRange,
    BackOffNotLighter,
    UntilNeedsRpe,
    Drops {
        most: u32,
    },
    DropNotLighter,
    /// Not a percentage above 0, up to 1000.
    Percent,
    /// Not a weight from 0 to 10,000.
    Weight,
    /// Not an RPE from 1 to 10, in halves.
    Rpe,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct SavedProgram {
    pub id: String,
    pub version: u32,
    /// The name it was saved with. A copy gets a number when the name is taken:
    /// "GZCLP (2)".
    pub name: String,
    /// It is a new program, and the one the form was read from is as it was.
    pub copied: bool,
}

/// Why a text cannot be read, and where. In characters, both counted from 1.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct TextProblem {
    pub line: u32,
    pub column: u32,
    pub fault: TextFault,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub enum TextFault {
    /// Something is missing here, such as the sets after a comma.
    Empty,
    /// The name of the exercise goes before the sets, with a colon after it.
    NoExercise,
    /// The library has no exercise with this name.
    UnknownExercise { name: String },
    /// Not sets x reps, like 3x5.
    NotSetsByReps { word: String },
    /// Not 5, 8-12, 5+, 5-10+ or 30s.
    NotReps { word: String },
    /// Not 85%, -10%, w, 60%w, 100kg or 225lb.
    NotALoad { word: String },
    /// Not @8 or @8.5.
    NotAnRpe { word: String },
    /// A group has one load and one RPE.
    OneTooMany { word: String },
    /// Not the reps and then -25% or 15kg, after a >.
    NotADrop { word: String },
    /// It can be read, and it is not allowed.
    Group { problem: ProgramFault },
}

/// Both start with `fittin-plan:`, and [`Request::ReadCode`](super::Request::ReadCode) and
/// [`Request::ImportCode`](super::Request::ImportCode) take either.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct ProgramCode {
    /// The whole program, to copy and send. The app of 1.6 reads those of the built-in
    /// programs.
    pub text: String,
    /// What goes into a QR code: of a built-in program only its id, otherwise `text`.
    pub qr: String,
    /// `qr` is short enough for a QR code.
    pub fits_qr: bool,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct CodePreview {
    /// When its card says `builtin`, the code only names a program that comes with the app:
    /// there is nothing to import, and the app opens that program.
    pub program: ProgramView,
    /// What the 1.6 plan in the code had that 2.0 has in another way or not at all. Each
    /// is told once.
    pub notes: Vec<ImportNote>,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord)]
pub enum ImportNote {
    /// An exercise without sets or a workout without exercises was left out.
    EmptyParts,
    /// A target RPE, reps, a weight or a share out of range was moved into it or left open.
    NumbersMoved,
    CableStackInKilograms,
    /// A progression rule is not known to 2.0 and was left out or shortened.
    RulesLeftOut,
    /// A variation with a rule of its own has a max of its own now.
    OwnMax,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum CodeProblem {
    NotACode,
    TooLarge,
    /// It was made with a newer version of the app, or names a built-in program that this
    /// version does not have.
    Newer,
    /// It is a code, and the program in it is not complete.
    BadProgram,
}
