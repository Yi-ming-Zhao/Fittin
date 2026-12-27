//! The assistant: the service the lifter connected, conversations, and the changes it
//! proposes.
//!
//! The core never talks to the service. It hands out an [`AgentCall`]; the app sends it with
//! the key, and gives the answer back piece by piece ([`super::Request::AgentPiece`],
//! [`super::Request::AgentEnded`]).

use serde::{Deserialize, Serialize};

use super::{
    Difference, DoneSet, EquipmentKind, ExerciseName, Length, MaxKind, Muscle, PalettePart, WeekKind,
    Weight, WeightUnit,
};

/// What the AI tab needs to begin.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct AgentView {
    /// `None` until the lifter connected a service.
    pub setup: Option<AgentSetup>,
    /// The conversation with the newest message.
    pub last_chat: Option<String>,
    /// The assistant is told the preferences, and may propose to keep new ones.
    pub remembers: bool,
    /// The oldest first.
    pub preferences: Vec<AgentPreference>,
    pub most_preferences: u32,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct AgentSetup {
    /// As it was tidied: `https://example.com/v1`.
    pub base_url: String,
    /// Where everything is sent: `example.com`.
    pub host: String,
    pub model: String,
    pub context_tokens: u32,
    /// `None` until this connection was tested.
    pub tested: Option<AgentTested>,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq)]
pub struct AgentTested {
    pub at: f64,
    /// The model can use tools. One that cannot only talks: it does not see the log.
    pub tools: bool,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum AgentSetupProblem {
    NoAddress,
    Address,
    /// `http://` is only for a server at home.
    NotSecure,
    NoModel,
    Model,
    Context,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct AgentPreference {
    pub id: String,
    pub text: String,
    pub at: f64,
}

/// A `POST` the app sends, with `Authorization: Bearer` and the key.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct AgentCall {
    pub id: String,
    pub url: String,
    pub body: String,
    /// How long to wait before: a service that was busy is asked again a little later.
    pub wait_ms: u32,
}

/// How a call ended.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub enum AgentEnd {
    /// All of the answer was handed over.
    Done,
    /// The service answered with a status other than 2xx, and this body.
    Refused {
        status: u32,
        body: String,
    },
    /// There was no answer, or it broke off. In a browser also when the service does not
    /// let web pages ask it.
    Unreachable,
    TimedOut,
    /// The device has no key.
    NoKey,
}

/// The answer to a test of the connection. One of the two is there.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct AgentTest {
    pub call: Option<AgentCall>,
    pub result: Option<AgentTestResult>,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub enum AgentTestResult {
    /// It works, and it can read the log.
    Tools,
    /// It answers, and it cannot use tools.
    ChatOnly,
    Failed(AgentFault),
}

/// Why the assistant stopped.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct AgentFault {
    pub kind: AgentFaultKind,
    /// What the service said, in its own words.
    pub said: Option<String>,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum AgentFaultKind {
    /// No service is connected.
    NoSetup,
    NoKey,
    /// The service does not accept the key.
    Key,
    /// Nothing answers at this address, or it does not know the model.
    NotFound,
    /// Too many requests, or no credit left.
    Limit,
    /// The service has a fault of its own.
    Service,
    /// The service refused the request for another reason.
    Refused,
    Unreachable,
    TimedOut,
    /// Something answered that is not such a service.
    NotAnAnswer,
    /// The answer broke off.
    Cut,
    /// The question does not fit into what the model can read.
    TooLong,
    /// It asked for more and more without an answer.
    TooManySteps,
    /// The app was closed while the assistant was at work.
    Interrupted,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct ChatCard {
    pub id: String,
    /// The start of its first question.
    pub title: String,
    /// When its last message was written.
    pub updated_at: f64,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct ChatView {
    pub card: ChatCard,
    /// The oldest first.
    pub items: Vec<ChatItem>,
    /// To ask for the page before with, when there is one.
    pub earlier: Option<u32>,
    pub phase: ChatPhase,
}

/// The state of a question that is being answered.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct ChatTurn {
    pub chat: String,
    /// The question and everything since. They take the place of those on screen from the
    /// one with the id of the first.
    pub items: Vec<ChatItem>,
    pub phase: ChatPhase,
    /// To send now.
    pub call: Option<AgentCall>,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub enum ChatPhase {
    /// Nothing is going on.
    Idle,
    Connecting,
    /// The model thinks before it writes.
    Thinking,
    Writing,
    /// It asks the app for something.
    Reading {
        tool: AgentTool,
    },
    /// Proposals wait for the lifter.
    Waiting,
    /// It can go on with [`super::Request::ResumeAgent`].
    Failed(AgentFault),
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub enum ChatItem {
    Question {
        id: String,
        at: f64,
        text: String,
        /// Written while the assistant was at work: it reads it before its next step.
        steered: bool,
    },
    Answer {
        id: String,
        blocks: Vec<TextBlock>,
        /// The words alone, to copy.
        plain: String,
        end: AnswerEnd,
        /// What the service counted for the question, read and written, on its last answer.
        /// Not every service tells.
        tokens: Option<u32>,
    },
    Read(ToolLine),
    Chart(ChatChart),
    Proposal(AgentProposal),
    /// From here on the model does not see everything above any more: it was too much.
    Shortened {
        id: String,
    },
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum AnswerEnd {
    /// It is still being written.
    Open,
    Done,
    /// The lifter stopped it.
    Stopped,
    /// The model may not write more.
    Length,
    /// The connection broke off.
    Cut,
}

/// Something the assistant read, as one line.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct ToolLine {
    pub id: String,
    pub tool: AgentTool,
    /// What it was about, such as the name of an exercise. May be empty.
    pub subject: String,
    /// How many of what the tool gives: workouts, exercises, weeks.
    pub count: Option<u32>,
    /// It asked for something that is not there, and was told so.
    pub failed: bool,
}

/// The data the assistant can read. Everything that proposes is `Proposal`.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum AgentTool {
    Training,
    Programs,
    Program,
    History,
    Workout,
    Progress,
    Exercises,
    Settings,
    Chart,
    Proposal,
    /// The model asked for a tool there is not.
    Unknown,
    /// Hard sets a week and for each muscle, over `count` weeks.
    Volume,
    Body,
}

/// The text of an answer.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct TextBlock {
    pub kind: TextKind,
    /// Inside a quote.
    pub quoted: bool,
    pub spans: Vec<ChatSpan>,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub enum TextKind {
    Paragraph,
    /// From 1, the largest, to 3.
    Heading {
        level: u32,
    },
    /// An entry of a list, `depth` lists deep from 0, with its number in a numbered one.
    Item {
        depth: u32,
        number: Option<u32>,
    },
    /// More of the list entry before it.
    More {
        depth: u32,
    },
    Code,
    Rule,
    /// The first row is the head. A row may have fewer cells.
    Table {
        rows: Vec<TextRow>,
    },
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct TextRow {
    pub cells: Vec<TextCell>,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct TextCell {
    pub spans: Vec<ChatSpan>,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct ChatSpan {
    pub text: String,
    pub bold: bool,
    pub italic: bool,
    pub struck: bool,
    pub code: bool,
    /// The address of a web page or of an e-mail.
    pub link: Option<String>,
}

/// The estimated one-rep max of an exercise over time. The core draws it from the log: the
/// model only says which one.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct ChatChart {
    pub id: String,
    pub exercise: ExerciseName,
    /// How far back it goes.
    pub weeks: u32,
    pub unit: WeightUnit,
    /// One for each workout with an estimate, the oldest first. At least two.
    pub points: Vec<ChartPoint>,
    /// The lines across, the lowest first: at least two, evenly spaced, around all points.
    pub lines: Vec<f64>,
    /// The newest estimate, and how much more that is than the first.
    pub now: Weight,
    pub change: Weight,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq)]
pub struct ChartPoint {
    pub at: f64,
    /// In the unit of the chart, rounded as estimates are shown.
    pub value: f64,
    /// The set it comes from.
    pub done: DoneSet,
}

/// A change the assistant proposes. Nothing is changed until the lifter confirms it.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct AgentProposal {
    pub id: String,
    pub at: f64,
    pub kind: AgentChange,
    /// What it is about: the name of an exercise, a day or a program. May be empty.
    pub subject: String,
    /// Why, in the words of the model.
    pub why: String,
    pub rows: Vec<ChangeRow>,
    /// What else the program would do differently, as for a correction. Only while it waits.
    pub effects: Vec<Difference>,
    pub state: ProposalState,
    /// When the lifter decided or took it back.
    pub decided_at: Option<f64>,
    /// It was confirmed and can be taken back.
    pub can_undo: bool,
    /// Where a changed program goes, while the proposal waits.
    pub copy: Option<ProgramCopy>,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum AgentChange {
    WorkingWeight,
    Max,
    SkipDay,
    Correction,
    NewWorkout,
    DeleteWorkout,
    Preference,
    NewProgram,
    ProgramChange,
    DeleteProgram,
    NewExercise,
    ExerciseChange,
    DeleteExercise,
    /// The app has it on as soon as it is confirmed.
    NewPalette,
    PaletteChange,
    DeletePalette,
    /// Body weight, body fat or waist.
    NewMeasurement,
    MeasurementChange,
    DeleteMeasurement,
}

/// A changed program that is saved as a new one of the lifter's own.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum ProgramCopy {
    /// The one it comes from belongs to the app and stays as it is.
    OfBuiltin,
    /// The lifter is in the middle of the one it comes from, and goes on with that.
    OfCurrent,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum ProposalState {
    Waiting,
    Confirmed,
    Rejected,
    /// The data it was made from is different now, so nothing was done.
    Outdated,
    Undone,
}

/// One thing that is different before and after. Kept with the proposal, so a new field
/// needs a default. Without `before` it is new, without `after` it goes.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct ChangeRow {
    pub label: ChangeLabel,
    pub before: Option<ChangeValue>,
    pub after: Option<ChangeValue>,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub enum ChangeLabel {
    WorkingWeight,
    Max {
        kind: MaxKind,
    },
    /// A day of the current week, from 1.
    Day {
        number: u32,
        name: String,
    },
    /// A set of an exercise, counted from 1 among the sets of its kind.
    Set {
        exercise: String,
        number: u32,
        warm_up: bool,
    },
    Exercise {
        name: String,
    },
    Date,
    Workout {
        name: String,
    },
    Note,
    Preference,
    ProgramName,
    /// A whole day of a program: its exercises and sets as text, one on each line.
    PlanDay {
        /// Counted from 1 over the whole program.
        weeks: Vec<u32>,
        number: u32,
        name: String,
        kind: WeekKind,
    },
    /// An exercise of a day of a program, with its sets as text. Empty sets are those its
    /// progression says.
    PlanSlot {
        weeks: Vec<u32>,
        day: u32,
        exercise: String,
    },
    /// What an exercise or a palette is called.
    Name,
    /// The Chinese name of an exercise.
    NameZh,
    Equipment,
    Muscles,
    /// The muscles an exercise trains too.
    MoreMuscles,
    /// Whether a palette is a dark one.
    Brightness,
    Color {
        part: PalettePart,
    },
    BodyWeight,
    BodyFat,
    Waist,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub enum ChangeValue {
    Weight(Weight),
    /// `timed`: its reps are seconds.
    Set {
        done: DoneSet,
        timed: bool,
    },
    /// Sets of an exercise in a new workout.
    Sets {
        done: Vec<DoneSet>,
    },
    /// The set or the day is not done.
    NotDone,
    /// The day is left out.
    LeftOut,
    Time {
        at: f64,
    },
    Text(String),
    Equipment(EquipmentKind),
    Muscles(Vec<Muscle>),
    Dark(bool),
    /// `#RRGGBB`.
    Color(String),
    Percent(f64),
    Length(Length),
}
