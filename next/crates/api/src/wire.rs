//! Everything that crosses between the app and the core.
//!
//! The Dart classes in `next/app/packages/fittin_api` are generated from these types
//! (`tests/dart_package.rs`), so a change here is a change there.
//!
//! Only `bool`, `i32`, `u32`, `f64`, text, lists, options, maps, structs and enums are
//! allowed: a browser has no 64-bit integers. Times are `f64` milliseconds since 1970.

use serde::de::DeserializeOwned;
use serde::{Deserialize, Serialize};

/// A message is larger than this only by mistake.
pub const MAX_BYTES: usize = 16 * 1024 * 1024;

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub enum Request {
    About,
    Settings,
    SetUnit {
        unit: WeightUnit,
    },
    /// The nearest weight a standard rack of the weight's unit can load.
    LoadBar {
        wanted: Weight,
    },
    /// The language of the names the core sends: `en` or `zh`.
    SetLanguage {
        language: String,
    },
    /// Everything the first screen shows.
    Home,
    /// The programs that can be started.
    Programs,
    /// What a program asks before it starts.
    Setup {
        program: String,
    },
    /// Starts a run of a program and makes it the current one. The app makes the `id`, so
    /// asking twice starts one run. Answered with [`Response::Home`].
    StartRun {
        id: String,
        program: String,
        maxes: Vec<LiftMax>,
    },
    /// Ends the current run. Its workouts stay. Answered with [`Response::Home`].
    EndRun {
        run: String,
    },
    /// The sets of a day of the current week, as they are suggested now.
    Day {
        day: u32,
    },
    /// Starts a workout from a day of the current week, or an empty one. The app makes
    /// the `id`. Answered with [`Response::Workout`].
    StartWorkout {
        id: String,
        day: Option<u32>,
    },
    Workout {
        id: String,
    },
    /// Changes to a workout that are done together and undone together. The app makes
    /// the `id`, so sending a command twice does it once. Answered with
    /// [`Response::Workout`].
    Command {
        workout: String,
        id: String,
        changes: Vec<Change>,
    },
    /// What these changes to a workout would do to the program, without making them:
    /// for correcting a workout of the past.
    Preview {
        workout: String,
        changes: Vec<Change>,
    },
    /// Like [`Request::Command`], and the program goes on with the loads it has now:
    /// what [`Request::Preview`] shows as different is held on to. Answered with
    /// [`Response::Workout`].
    CommandKeeping {
        workout: String,
        id: String,
        changes: Vec<Change>,
    },
    /// Finished workouts, newest first, started before `before`.
    History {
        before: Option<f64>,
        limit: u32,
    },
    /// Workouts the lifter put away, newest first. Answered with [`Response::History`].
    Discarded,
    /// The lifter's answer to a question about a max. `proposal` is the key the core
    /// gave with the question. Answered with [`Response::Home`].
    Decide {
        id: String,
        proposal: String,
        accept: bool,
    },
    /// Answered with [`Response::Home`].
    SetMax {
        id: String,
        lift: String,
        max: Weight,
    },
    /// The weight to use for an exercise in the lifter's gym: the nearest one that can be
    /// made, or the next heavier or lighter one.
    Load {
        exercise: String,
        wanted: Weight,
        pick: Pick,
    },
    /// Exercises to add or to swap in, by a part of their name.
    Exercises {
        search: String,
    },
    /// The backups on this device, newest first. A browser has none.
    Backups,
    /// Makes a backup now. Answered with [`Response::Backups`].
    MakeBackup,
    /// Puts a backup in the place of the data. What is there now becomes a backup first,
    /// so this can be taken back. Answered with [`Response::Home`].
    RestoreBackup {
        name: String,
    },
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub enum Response {
    About(About),
    Settings(Settings),
    BarLoad(BarLoad),
    Failed(Failure),
    Home(Home),
    Programs(Vec<ProgramCard>),
    Setup(Setup),
    Day(PlannedDay),
    Workout(WorkoutView),
    History(Vec<WorkoutCard>),
    Loaded(Loaded),
    Exercises(Vec<ExerciseName>),
    Backups(Vec<BackupCard>),
    Preview(Vec<Difference>),
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct About {
    pub version: String,
    pub schema: u32,
    pub plans: Vec<PlanName>,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct PlanName {
    pub id: String,
    pub name: String,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct Settings {
    pub unit: WeightUnit,
    /// `en` or `zh`.
    pub language: String,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum WeightUnit {
    Kg,
    Lbs,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq)]
pub struct Weight {
    pub value: f64,
    pub unit: WeightUnit,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct BarLoad {
    pub wanted: Weight,
    pub total: Weight,
    pub bar: Weight,
    /// Heaviest first.
    pub per_side: Vec<PlateCount>,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct PlateCount {
    pub plate: Weight,
    pub count: u32,
}

/// Why a request could not be answered. `detail` is for logs and bug reports, not for
/// showing to the athlete as it is.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub enum Failure {
    /// The app sent something the core cannot accept. Sending it again will not help.
    BadRequest { detail: String },
    /// The database could not be opened, read or written.
    Storage { detail: String },
    /// A fault in the core.
    Bug { detail: String },
}

// ---- The home screen and programs ----

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct Home {
    pub settings: Settings,
    /// The program that is being run, when there is one.
    pub run: Option<RunView>,
    /// Workouts that are started and not finished, newest first.
    pub open: Vec<WorkoutCard>,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct RunView {
    pub id: String,
    /// The name of the program.
    pub program: String,
    /// How often the whole program was done before. From 0, like `block` and `week`.
    pub round: u32,
    pub block: u32,
    pub week: u32,
    pub block_name: String,
    pub week_name: String,
    pub week_kind: WeekKind,
    /// How many blocks the program has, and how many weeks this block.
    pub blocks: u32,
    pub weeks: u32,
    /// The last week is done and the program does not repeat.
    pub finished: bool,
    /// The days of the current week.
    pub days: Vec<DayCard>,
    /// The first day that is not done.
    pub next_day: Option<u32>,
    pub maxes: Vec<MaxView>,
    /// Questions about a max that wait for the lifter's answer.
    pub proposals: Vec<ProposalView>,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum WeekKind {
    Normal,
    Deload,
    Taper,
    Test,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct DayCard {
    pub day: u32,
    pub name: String,
    pub done: bool,
    /// The names of its exercises, in order.
    pub exercises: Vec<String>,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum MaxKind {
    TrainingMax,
    OneRepMax,
    /// The most the lifter can do for five reps.
    FiveRepMax,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct MaxView {
    pub lift: String,
    pub name: String,
    pub kind: MaxKind,
    /// `None` when it was never entered.
    pub max: Option<Weight>,
}

/// "Raise the bench training max by 2.5 kg?"
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct ProposalView {
    /// To send back with the answer.
    pub key: String,
    /// The name of the lift.
    pub lift: String,
    pub kind: MaxKind,
    pub add: Weight,
    pub from: Option<Weight>,
    pub to: Option<Weight>,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct ProgramCard {
    pub id: String,
    pub name: String,
    pub description: String,
    pub blocks: u32,
    /// Of all blocks together.
    pub weeks: u32,
    /// The most days a week has.
    pub days_a_week: u32,
    /// It ends after its last week; otherwise it starts again.
    pub ends: bool,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct Setup {
    pub program: ProgramCard,
    /// The maxes to enter before the first workout.
    pub maxes: Vec<MaxView>,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct LiftMax {
    pub lift: String,
    pub max: Weight,
}

// ---- A planned day ----

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct ExerciseName {
    pub id: String,
    pub name: String,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct PlannedDay {
    pub day: u32,
    pub name: String,
    pub done: bool,
    pub slots: Vec<PlannedSlot>,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct PlannedSlot {
    pub exercise: ExerciseName,
    /// What the program says about it.
    pub hint: String,
    pub sets: Vec<PlannedSet>,
    /// The sets of the last time this exercise was done, and when that was.
    pub last_time: Vec<DoneSet>,
    pub last_time_at: Option<f64>,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct PlannedSet {
    pub role: Role,
    pub reps: Reps,
    pub rpe: Option<f64>,
    /// May be left out: the later sets of "sets until RPE 9".
    pub optional: bool,
    pub target: Target,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum Role {
    Warmup,
    Work,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum Reps {
    Fixed {
        reps: u32,
    },
    Range {
        min: u32,
        max: u32,
    },
    /// As many as possible, at least `min`.
    Amrap {
        min: u32,
        cap: Option<u32>,
    },
    Seconds {
        seconds: u32,
    },
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub enum Target {
    /// The lifter chooses the weight.
    Open,
    /// The program asks for a weight that rests on something not known yet.
    Missing {
        what: Missing,
    },
    Load(Load),
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum Missing {
    Max,
    WorkingWeight,
    TopSet,
}

/// A suggested weight with its explanation: "81% of 142.5 kg training max = 115.4 kg,
/// loaded as 115 kg".
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct Load {
    /// The weight to use.
    pub weight: Weight,
    /// What the program asks for, before rounding to what the gym can make.
    pub exact: Weight,
    pub why: Why,
    /// How to make it, when it is made of plates.
    pub plates: Option<Plates>,
}

/// Shares are fractions: 0.81 for 81%.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub enum Why {
    Fixed,
    PercentOfOneRepMax { share: f64, max: Weight },
    PercentOfTrainingMax { share: f64, max: Weight },
    Rpe { reps: u32, rpe: f64, share: f64, max: Weight },
    PercentOfTopSet { share: f64, top_set: Weight },
    Step { last: Weight, by: Weight, heavier: bool },
    PercentOfWorking { share: f64, working: Weight },
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct Plates {
    /// The bar, or whatever carries the plates.
    pub bar: Weight,
    pub collar_each: Weight,
    /// Plates go on both sides; otherwise there is one place for all of them.
    pub both_sides: bool,
    /// For one side, heaviest first.
    pub per_side: Vec<PlateCount>,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum Pick {
    Nearest,
    Heavier,
    Lighter,
}

/// The answer to [`Request::Load`].
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct Loaded {
    /// `None` when nothing is heavier, or lighter. When the gym does not say how the
    /// exercise is loaded, the wanted weight as it is.
    pub weight: Option<Weight>,
    pub plates: Option<Plates>,
}

// ---- A workout ----

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum Status {
    Open,
    Finished,
    Discarded,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct WorkoutView {
    pub id: String,
    pub status: Status,
    pub started_at: f64,
    pub finished_at: Option<f64>,
    pub discarded_at: Option<f64>,
    /// The name of the day it was started from. Empty for a workout of the lifter's own.
    pub title: String,
    pub entries: Vec<EntryView>,
    pub note: String,
    /// The command an "undo" takes back.
    pub undo: Option<String>,
    /// The changes of the command just sent that did nothing.
    pub ignored: Vec<IgnoredChange>,
    /// For a finished workout: what the program did with it.
    pub effects: Vec<Effect>,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct EntryView {
    pub id: String,
    pub exercise: ExerciseName,
    /// It stands for an exercise of the program, so its sets move the program.
    pub planned: bool,
    /// The exercise that was planned here, when another one is done in its place.
    pub swapped_from: Option<ExerciseName>,
    /// Entries with the same label are done in turns.
    pub superset: Option<String>,
    pub rest_seconds: Option<u32>,
    pub hint: String,
    pub skipped: bool,
    pub note: String,
    pub sets: Vec<SetView>,
    pub last_time: Vec<DoneSet>,
    pub last_time_at: Option<f64>,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct SetView {
    pub id: String,
    pub role: Role,
    /// What was suggested when the workout started.
    pub planned: Option<PlannedSet>,
    /// A back-off: this share of the top set of its exercise.
    pub back_off: Option<f64>,
    /// What the lifter means to do.
    pub aim_weight: Option<Weight>,
    pub aim_reps: Option<u32>,
    /// How to make the aimed weight, when it is made of plates.
    pub plates: Option<Plates>,
    /// Only what the lifter entered.
    pub done: Option<DoneSet>,
    pub done_at: Option<f64>,
    pub note: String,
    /// The sets after this one with the same plan that are not done: "also change the 3
    /// remaining sets like this one?".
    pub same_after: Vec<String>,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq)]
pub struct DoneSet {
    /// `None` without a weight, as for bodyweight work.
    pub weight: Option<Weight>,
    /// Seconds for a timed set.
    pub reps: u32,
    pub rpe: Option<f64>,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub struct IgnoredChange {
    /// The place of the change in its command, from 0.
    pub change: u32,
    pub why: IgnoredWhy,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum IgnoredWhy {
    NoSuchSet,
    NoSuchEntry,
    NoSuchCommand,
    IdTaken,
    TooMany,
    TooLong,
    Discarded,
    NotDiscarded,
    NotFinished,
    AlreadyFinished,
    NothingLeft,
}

/// One thing a finished workout did to the program.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub enum Effect {
    /// The weight to work with next time. `name` is of the exercise.
    Working {
        name: String,
        from: Option<Weight>,
        to: Weight,
    },
    /// Another stage of a ladder: "5 x 3" becomes "6 x 2".
    Stage {
        name: String,
        from: String,
        to: String,
    },
    Max {
        name: String,
        kind: MaxKind,
        from: Option<Weight>,
        to: Weight,
    },
    Asked(ProposalView),
    WeekDone,
    ProgramDone,
}

/// One change of a workout. Ids of new sets and exercises are made by the app.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub enum Change {
    /// The set is done, like this. When it is a top set, the core also moves the aim of
    /// its back-offs.
    Record {
        set: String,
        done: DoneSet,
    },
    /// The set is not done after all.
    Clear {
        set: String,
    },
    Aim {
        set: String,
        weight: Option<Weight>,
        reps: Option<u32>,
    },
    AddSet {
        entry: String,
        set: String,
        /// `None`: first.
        after: Option<String>,
        role: Role,
        weight: Option<Weight>,
        reps: Option<u32>,
    },
    RemoveSet {
        set: String,
    },
    AddEntry {
        entry: String,
        after: Option<String>,
        exercise: ExerciseName,
    },
    RemoveEntry {
        entry: String,
    },
    Move {
        entry: String,
        after: Option<String>,
    },
    /// Another exercise in the place of this one. Sets that are done stay; the others go
    /// to a new entry with the id `rest`.
    Swap {
        entry: String,
        exercise: ExerciseName,
        rest: String,
    },
    Superset {
        entries: Vec<String>,
        label: Option<String>,
    },
    Skip {
        entry: String,
        skipped: bool,
    },
    NoteWorkout {
        text: String,
    },
    NoteEntry {
        entry: String,
        text: String,
    },
    NoteSet {
        set: String,
        text: String,
    },
    StartedAt {
        at: f64,
    },
    Finish,
    Reopen,
    Discard,
    Restore,
    Undo {
        command: String,
    },
}

/// A workout in a list.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct WorkoutCard {
    pub id: String,
    pub status: Status,
    pub started_at: f64,
    pub finished_at: Option<f64>,
    pub discarded_at: Option<f64>,
    pub title: String,
    pub lines: Vec<CardLine>,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct CardLine {
    /// The name of the exercise.
    pub name: String,
    pub sets_done: u32,
    pub sets: u32,
    /// The heaviest work set that was done.
    pub best: Option<DoneSet>,
}

// ---- Correcting the past ----

/// One thing a correction would change in the program as it stands now.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub enum Difference {
    /// The week, its done days, or whether the program is over.
    Place {
        from: PlaceView,
        to: PlaceView,
    },
    /// `name` is of the lift.
    Max {
        name: String,
        kind: MaxKind,
        from: Option<Weight>,
        to: Option<Weight>,
    },
    /// The weight to work with next time. `name` is of the exercise.
    Working {
        name: String,
        from: Option<Weight>,
        to: Option<Weight>,
    },
    Stage {
        name: String,
        from: String,
        to: String,
    },
    /// A question about a max that would be asked.
    Asked(ProposalView),
    /// A question that waits now and would not be asked.
    NotAsked(ProposalView),
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct PlaceView {
    pub round: u32,
    pub block: u32,
    pub week: u32,
    pub done_days: Vec<u32>,
    pub finished: bool,
}

// ---- Backups ----

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct BackupCard {
    /// To send back with [`Request::RestoreBackup`].
    pub name: String,
    /// When it was made.
    pub at: f64,
    pub why: BackupWhy,
    /// The schema of the data in it.
    pub schema: u32,
    pub bytes: f64,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum BackupWhy {
    /// The daily one.
    Daily,
    /// The lifter asked for it.
    Asked,
    /// The app was about to update the database.
    BeforeUpdate,
    /// Another backup was about to be restored.
    BeforeRestore,
}

pub fn encode<T: Serialize>(value: &T) -> Vec<u8> {
    // Fails only for a type with a broken `Serialize`.
    bincode::serialize(value).expect("wire types always encode")
}

/// Decodes exactly one value: bytes left over are an error.
pub fn decode<T: DeserializeOwned>(bytes: &[u8]) -> Result<T, String> {
    use bincode::Options;
    // The library applies no size limit to bytes already in memory, so it is checked here.
    if bytes.len() > MAX_BYTES {
        return Err(format!("{} bytes is more than the limit of {MAX_BYTES}", bytes.len()));
    }
    // The same format as `bincode::serialize`, and it refuses bytes left over.
    bincode::options().with_fixint_encoding().deserialize(bytes).map_err(|error| error.to_string())
}
