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
    /// The exercises to choose from: those of the library, the lifter's own, and what the
    /// lifter did under another name. `query`: words in any order, English or Chinese, that
    /// are in the names or say what it is about ("chest", "哑铃"). First what is called so,
    /// then what has the words in its name; of these, the ones done last come first, then
    /// by name.
    Exercises {
        query: String,
        equipment: Option<EquipmentKind>,
        /// Trained first of all or also.
        muscle: Option<Muscle>,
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
    /// The whole program with this id, for its page, without a run: a program that can be
    /// started, or else the newest saved one with the id.
    Program {
        id: String,
    },
    /// Finished workouts by month, newest first. The core has no time zone: the app says
    /// how far its local time is ahead of UTC (`DateTime.timeZoneOffset` in minutes, from
    /// -1080 to 1080), and every workout is counted in the month it started in at that
    /// offset. A month that crossed a change of summer time is counted at today's offset.
    Months {
        offset_minutes: i32,
    },
    /// How an estimated one-rep max is calculated when a set has no RPE. Answered with
    /// [`Response::Settings`].
    SetFormula {
        formula: Formula,
    },
    /// The name the first screen greets. Trimmed; at most 40 characters; empty for none.
    /// Answered with [`Response::Settings`].
    SetDisplayName {
        name: String,
    },
    /// Fills an empty database with a made-up lifter, for screenshots and previews:
    /// nine weeks of a program up to `now`, with a workout open. Refused when anything was
    /// started before, and in a build without the feature `demo`, as every build of the
    /// app is. `offset_minutes` is as in [`Request::Months`], so that the lifter trains by
    /// day. Answered with [`Response::Home`].
    Demo {
        now: f64,
        offset_minutes: i32,
    },
    /// The days of the first week as [`Request::StartRun`] with these maxes would suggest
    /// them, to look at before the start. Nothing is saved. A set that rests on a max that
    /// is not given asks for a weight. Answered with [`Response::StartPreview`].
    StartPreview {
        program: String,
        maxes: Vec<LiftMax>,
    },
    /// Everything about one exercise. Answered with [`Response::Exercise`].
    Exercise {
        id: String,
    },
    /// Saves an exercise of the lifter: a new one, or over the one with this id. To copy
    /// an exercise, send its form under a new id. The app makes the id: `user-exercise:`
    /// and something unique, as in 1.x. Saving one that was deleted brings it back.
    /// Answered with [`Response::Exercise`], or with [`Response::ExerciseProblems`] and
    /// nothing is saved.
    SaveExercise {
        id: String,
        form: ExerciseForm,
        /// The exercise it is a copy of. Only looked at when the exercise is new.
        copied_from: Option<String>,
    },
    /// Deletes an exercise of the lifter. Workouts and programs that have it keep it and
    /// its name. Answered with [`Response::Exercise`].
    DeleteExercise {
        id: String,
    },
    /// The exercises whose trends the first screen shows. Answered with
    /// [`Response::Milestones`].
    Milestones,
    /// Chooses them, in this order. None: back to the lifts of the program, or the squat,
    /// bench press and deadlift. Answered with [`Response::Milestones`].
    SetMilestones {
        exercises: Vec<String>,
    },

    // ---- Body and cardio ----
    /// How the body goes. `days`: only so many days back from now are in the charts; `None`:
    /// all. `offset_minutes` is as in [`Request::Months`]. Answered with [`Response::Body`].
    Body {
        offset_minutes: i32,
        days: Option<u32>,
    },
    /// The unit of weights on the body page; waists go with it. Until the lifter chooses, that
    /// of the settings. Answered with [`Response::Settings`].
    SetBodyUnit {
        unit: WeightUnit,
    },
    /// Saves a measurement: a new one, or over the one with this id, which the app makes.
    /// Answered with [`Response::Measurement`], or with [`Response::MeasurementProblems`]
    /// and nothing is saved.
    SaveMeasurement {
        id: String,
        form: MeasurementForm,
    },
    /// Deletes a measurement, or takes that back. Answered with [`Response::Measurement`].
    DeleteMeasurement {
        id: String,
        deleted: bool,
    },
    /// The progress photos, newest first. Answered with [`Response::Photos`].
    Photos,
    /// Remembers a photo the app has saved as a file. `weight` is not looked at. Answered with
    /// [`Response::Photos`].
    SavePhoto {
        photo: PhotoCard,
    },
    /// The app deletes the file. Answered with [`Response::Photos`].
    DeletePhoto {
        id: String,
    },
    /// The first page of cardio. `offset_minutes` is as in [`Request::Months`]. Answered with
    /// [`Response::Cardio`].
    Cardio {
        offset_minutes: i32,
    },
    /// The built-in activities and those of the lifter, these first. Answered with
    /// [`Response::CardioActivities`].
    CardioActivities,
    /// Saves an activity of the lifter: a new one, or over the one with this id. The app makes
    /// the id: `user-cardio:` and something unique. Answered with
    /// [`Response::CardioActivity`], or with [`Response::CardioActivityProblems`] and nothing
    /// is saved.
    SaveCardioActivity {
        id: String,
        form: CardioActivityForm,
    },
    /// Deletes an activity of the lifter, or takes that back. Records of it stay. Answered with
    /// [`Response::CardioActivity`].
    DeleteCardioActivity {
        id: String,
        deleted: bool,
    },
    /// Newest first, begun before `before`. Answered with [`Response::CardioRecords`].
    CardioRecords {
        before: Option<f64>,
        limit: u32,
    },
    /// Answered with [`Response::CardioRecord`].
    CardioRecord {
        id: String,
    },
    /// Saves a record: a new one typed in by hand, or over the one with this id. Answered with
    /// [`Response::CardioRecord`], or with [`Response::CardioProblems`] and nothing is saved.
    SaveCardioRecord {
        id: String,
        form: CardioForm,
    },
    /// Deletes a record, or takes that back. Its route is let go the next time the app starts.
    /// Answered with [`Response::CardioRecord`].
    DeleteCardioRecord {
        id: String,
        deleted: bool,
    },
    /// Begins to record an activity. The app makes the id, which the record will have too.
    /// `at` is the time, `ticks` milliseconds of a clock that never runs back
    /// (`Stopwatch`); it may start again with the app. Refused while another one goes on.
    /// Answered with [`Response::Recording`].
    StartRecording {
        id: String,
        activity: String,
        at: f64,
        ticks: f64,
        auto_pause: bool,
    },
    /// What happened in a recording until `at`; nothing: only time went by. The app sends every
    /// position, and asks once a second for what to show. To save the battery, positions are
    /// written every five seconds; `save`: now, because the app is leaving the screen.
    /// Answered with [`Response::Recording`].
    Record {
        id: String,
        at: f64,
        ticks: f64,
        events: Vec<RecordingEvent>,
        save: bool,
    },
    /// A recording as it stands. Answered with [`Response::Recording`].
    Recording {
        id: String,
    },
    /// Lets go of a recording for good. Answered with [`Response::Recording`], as it was.
    DiscardRecording {
        id: String,
    },
    /// Saves a recording that is over. `form`: what the lifter changed. Answered with
    /// [`Response::CardioRecord`], or with [`Response::CardioProblems`] when something the
    /// activity needs was not measured.
    SaveRecording {
        id: String,
        form: Option<CardioForm>,
    },
    /// The route of a record or a recording, to draw. Answered with [`Response::Route`].
    Route {
        id: String,
    },
    /// The route of a record over a picture of a map. `zoom`: `None` for the nearest that shows
    /// all of it. Answered with [`Response::RouteMap`].
    RouteMap {
        id: String,
        zoom: Option<u32>,
    },
    /// The route of a record as a GPX file. Answered with [`Response::RouteFile`].
    ExportRoute {
        id: String,
    },
    /// Deletes the route and the laps of a record for good. The record stays. Answered with
    /// [`Response::CardioRecord`].
    DeleteRoute {
        id: String,
    },
    /// The routes on this device, newest first. Answered with [`Response::Routes`].
    Routes,
    /// A file to import, in `parts` parts of at most 4 MB, from part 0 on: `data` in base64.
    /// The app makes the id. The core keeps one file at a time, in memory only. Answered with
    /// [`Response::ImportPart`], and after the last part with [`Response::Import`] or
    /// [`Response::ImportProblem`].
    ImportFile {
        id: String,
        name: String,
        part: u32,
        parts: u32,
        data: String,
        offset_minutes: i32,
    },
    /// Reads the CSV file again, with the columns the lifter says. Answered with
    /// [`Response::Import`].
    ImportColumns {
        file: String,
        columns: ImportColumns,
    },
    /// Saves these records of the file, by their ids. Answered with [`Response::Imported`].
    ImportRecords {
        file: String,
        records: Vec<String>,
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
    Exercises(Vec<ExerciseCard>),
    Backups(Vec<BackupCard>),
    Preview(Vec<Difference>),
    Program(ProgramView),
    Months(Vec<MonthView>),
    StartPreview(Vec<PlannedDay>),
    Exercise(ExerciseView),
    ExerciseProblems(Vec<ExerciseProblem>),
    Milestones(Milestones),

    // ---- Body and cardio ----
    Body(BodyView),
    Measurement(MeasurementView),
    MeasurementProblems(Vec<MeasurementProblem>),
    Photos(Vec<PhotoCard>),
    Cardio(CardioHub),
    CardioActivities(Vec<CardioActivityView>),
    CardioActivity(CardioActivityView),
    CardioActivityProblems(Vec<CardioActivityProblem>),
    CardioRecords(Vec<CardioCard>),
    CardioRecord(CardioRecordView),
    CardioProblems(Vec<CardioProblem>),
    Recording(RecordingView),
    Route(RouteView),
    RouteMap(RouteMapView),
    RouteFile(RouteFile),
    Routes(Vec<RouteCard>),
    /// This part is there; more are to come.
    ImportPart {
        part: u32,
    },
    Import(ImportView),
    ImportProblem(ImportProblem),
    /// So many records were saved.
    Imported {
        records: u32,
    },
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
    /// For estimated one-rep maxes of sets without an RPE. Epley until the lifter chooses.
    pub formula: Formula,
    /// `None` until the lifter gives one.
    pub display_name: Option<String>,
}

/// The ways to estimate a one-rep max from a set to failure (`fittin_core::e1rm`).
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum Formula {
    Epley,
    Brzycki,
    Landers,
    Lombardi,
    Mayhew,
    Oconner,
    Wathan,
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
    /// The last three finished workouts, newest first.
    pub recent: Vec<WorkoutCard>,
    /// The milestone lifts that have an estimated one-rep max in the last 30 days.
    pub trends: Vec<LiftTrend>,
}

/// How the estimated one-rep max of a milestone lift goes. The milestone lifts are those
/// the lifter chose ([`Request::SetMilestones`]). Without a choice they are the main
/// exercises of the current program's lifts with a max of their own; without such lifts,
/// the squat, the bench press and the deadlift, as in 1.6.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct LiftTrend {
    pub exercise: ExerciseName,
    /// The best estimate of the last 30 days, in the unit of the settings.
    pub e1rm: Weight,
    /// How much more that is than the best of the 30 days before. `None` when those days
    /// have no estimate. Negative when it is less.
    pub change_30d: Option<Weight>,
    /// Workouts of the last 30 days with an estimate for it.
    pub sessions: u32,
    /// When the newest of them started.
    pub last_at: f64,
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
    /// About how long it takes (see [`PlannedDay::minutes`]).
    pub minutes: u32,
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
    /// It comes with the app.
    pub builtin: bool,
    /// It is the program of the current run.
    pub active: bool,
    /// The names of the days of its first week.
    pub day_names: Vec<String>,
    /// How many different exercises it has.
    pub exercises: u32,
}

/// A whole program, for its page. Shares are fractions: 0.85 for 85%.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct ProgramView {
    pub program: ProgramCard,
    pub blocks: Vec<BlockView>,
    /// What moves from session to session: a working weight, and the stage of a ladder.
    pub tracks: Vec<TrackView>,
    /// The maxes it needs: its lifts with a max of their own. With the values of the
    /// current run when it is the program of that run.
    pub maxes: Vec<MaxView>,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct BlockView {
    pub name: String,
    pub weeks: Vec<WeekView>,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct WeekView {
    pub name: String,
    pub kind: WeekKind,
    pub days: Vec<DayView>,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct DayView {
    pub name: String,
    /// About how long it takes at the start of a run (see [`PlannedDay::minutes`]).
    pub minutes: u32,
    pub slots: Vec<SlotView>,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct SlotView {
    pub exercise: ExerciseName,
    /// What it is loaded with, for the drawing: as the program says, or else the library.
    /// `None` when neither knows.
    pub equipment: Option<EquipmentKind>,
    /// Its weights are those in each hand.
    pub per_hand: bool,
    /// What it is for in the program, as a short label: "T1", "Main".
    pub tier: Option<String>,
    pub rest_seconds: Option<u32>,
    /// What the program says about it.
    pub note: String,
    /// Slots of a day with the same label are done in turns.
    pub superset: Option<String>,
    /// The id of its track, in [`ProgramView::tracks`].
    pub track: Option<String>,
    /// The name of the stage of its track that `groups` come from, when the slot writes
    /// no sets of its own: the first one, where a run starts.
    pub stage: Option<String>,
    pub groups: Vec<GroupView>,
    /// Rules of this slot in this week. When there are any, they are checked in place of
    /// the rules of its track's stage.
    pub rules: Vec<RuleView>,
}

/// Equal sets: "4 x 3 at 90% of the top set".
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct GroupView {
    pub role: Role,
    pub sets: u32,
    /// Sets until one reaches `rpe`, at most `sets`.
    pub until_rpe: bool,
    pub reps: Reps,
    pub rpe: Option<f64>,
    pub load: PlanLoad,
}

/// How the weight of a group is found.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub enum PlanLoad {
    /// The lifter chooses; with an RPE and a one-rep max, the chart suggests a weight.
    Open,
    Fixed {
        weight: Weight,
    },
    /// A share of the max of the slot's lift. `kind` is of the max it rests on in the end.
    OfMax {
        share: f64,
        lift: String,
        kind: MaxKind,
    },
    /// A share of the heaviest work set of the slot done before it that day.
    OfTopSet {
        share: f64,
    },
    /// A share of the slot's working weight.
    OfWorking {
        share: f64,
    },
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct TrackView {
    pub id: String,
    /// The name of the first exercise that uses it.
    pub name: String,
    pub start: TrackStart,
    /// At least one; a track without a ladder has one.
    pub stages: Vec<StageView>,
}

/// The first working weight of a track.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub enum TrackStart {
    /// The lifter enters it.
    Ask,
    Weight {
        weight: Weight,
    },
    OfMax {
        share: f64,
        lift: String,
        kind: MaxKind,
    },
    /// A share of another track's working weight; `track` is its name.
    OfTrack {
        share: f64,
        track: String,
    },
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct StageView {
    pub id: String,
    /// The id when it has no name of its own.
    pub name: String,
    /// The sets of a slot on this track that writes none of its own.
    pub groups: Vec<GroupView>,
    /// Checked in order after a session; the first that holds is applied.
    pub rules: Vec<RuleView>,
}

/// "When every set was done: add 2.5 kg". The app writes the words.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct RuleView {
    /// Every one of these holds. Never empty in a program that passed its check.
    pub when: Vec<Condition>,
    /// Nothing: the rules after it are not applied.
    pub then: Vec<Action>,
}

/// A condition on the work sets of a session.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub enum Condition {
    AllSetsDone,
    AnySetMissed,
    TopOfRange,
    LastSetReps {
        at_least: u32,
    },
    RpeAtMost {
        rpe: f64,
    },
    RpeAsPlanned,
    TotalRepsDone,
    /// Every session; as the last rule, "otherwise".
    Always,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub enum Action {
    Add {
        weight: Weight,
    },
    Subtract {
        weight: Weight,
    },
    /// The working weight times this share.
    Scale {
        share: f64,
    },
    /// The working weight becomes this share of the heaviest work set of the session.
    TakeLifted {
        share: f64,
    },
    /// `stage` is its name.
    GoToStage {
        stage: String,
    },
    /// Asks to raise the max of a lift; `lift` is its name.
    RaiseMax {
        lift: String,
        kind: MaxKind,
        by: Weight,
    },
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
    /// About how long it takes: what the program says about the day. Without that, 40
    /// seconds for each set and the rest of its slot after it (2 minutes when it has
    /// none, and after a warm-up never more than 1), no rest after the last set of the
    /// day, rounded up to 5 minutes. The later sets of "sets until an
    /// RPE" count too.
    pub minutes: u32,
    pub slots: Vec<PlannedSlot>,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct PlannedSlot {
    pub exercise: ExerciseName,
    /// As in [`SlotView`].
    pub equipment: Option<EquipmentKind>,
    pub per_hand: bool,
    /// What it is for in the program, as a short label: "T1", "Main".
    pub tier: Option<String>,
    /// What the program says about it.
    pub hint: String,
    pub sets: Vec<PlannedSet>,
    /// The work sets of the last time this work was done, and when that was: of the same
    /// track, or without one of the same day of the week.
    pub last_time: Vec<DoneSet>,
    pub last_time_at: Option<f64>,
    /// This work was not done before, and `last_time` is of another day with the same
    /// exercise, such as the T2 bench for a T1 bench: "Other day: 75 x 10".
    pub last_time_other_day: bool,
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
    pub totals: Totals,
}

/// What a workout adds up to. Exercises that are skipped do not count, and nor do
/// warm-ups.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct Totals {
    /// Weight times reps of the sets done, in the unit of the settings. Sets without a
    /// weight and timed sets add nothing.
    pub volume: Weight,
    /// Work sets done, and work sets there are, done or not.
    pub sets_done: u32,
    pub sets_planned: u32,
    /// From the start to the finish in milliseconds. `None` until it is finished, and
    /// when its start was moved after its finish.
    pub duration: Option<f64>,
    /// The set with the highest estimated one-rep max.
    pub best: Option<BestSet>,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct BestSet {
    pub exercise: ExerciseName,
    pub done: DoneSet,
    /// In the unit of the set.
    pub e1rm: Weight,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct EntryView {
    pub id: String,
    pub exercise: ExerciseName,
    /// As in [`SlotView`], of the exercise that is done.
    pub equipment: Option<EquipmentKind>,
    pub per_hand: bool,
    /// What it is for in the program, as a short label: "T1", "Main".
    pub tier: Option<String>,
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
    /// As in [`PlannedSlot::last_time`]. For an exercise the program did not plan here, the
    /// last time it was done at all.
    pub last_time: Vec<DoneSet>,
    pub last_time_at: Option<f64>,
    pub last_time_other_day: bool,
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
    /// Left out today ([`Change::SkipSet`]): not done, and not open either.
    pub skipped: bool,
    /// The estimated one-rep max of a work set that is done, in the unit of its weight.
    /// `None` without a weight, for a timed set, and outside 1 to 12 reps. A single is
    /// its own max; with an RPE the lifter entered, the RPE chart gives the share of the
    /// max; otherwise the formula of the settings. Nothing when the chart has no value for
    /// the reps and RPE: the formula would treat the set as one to failure.
    pub e1rm: Option<Weight>,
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
    /// A set that is done is not skipped: it is cleared first.
    AlreadyDone,
}

/// One thing a finished workout did to the program.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub enum Effect {
    /// The weight the exercise is done with next time: that of its heaviest work set on
    /// the next day that has it, as it is loaded in the lifter's gym. Once for each
    /// exercise. Not there when the next time has no weight, as in a test. The weight the
    /// program keeps behind it, before rounding, is `Load::exact` of that day.
    Working {
        name: String,
        /// That of today, as it was planned. Where the program left it open, the one
        /// lifted. It can be the same as `to`, when the step is smaller than the plates.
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
    /// One set is left out today (the logger's "skip set"), or not after all. A skipped
    /// set is not done: the program counts it as missed, the same as a set still open at
    /// the finish. It is only no longer open, so the next open set comes up. Recording it
    /// takes the skip back, and so does an undo. A set that is done is not skipped
    /// ([`IgnoredWhy::AlreadyDone`]).
    SkipSet {
        set: String,
        skipped: bool,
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
    pub totals: Totals,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct CardLine {
    /// The name of the exercise.
    pub name: String,
    /// What it is for in the program, as a short label: "T1", "Main".
    pub tier: Option<String>,
    pub sets_done: u32,
    pub sets: u32,
    /// The heaviest work set that was done.
    pub best: Option<DoneSet>,
    /// The estimated one-rep max of `best` (see [`SetView::e1rm`]).
    pub e1rm: Option<Weight>,
}

/// The finished workouts of a month.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct MonthView {
    pub year: i32,
    /// From 1 for January.
    pub month: u32,
    pub sessions: u32,
    /// Of all its workouts (see [`Totals::volume`]).
    pub volume: Weight,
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
    /// The weight the exercise is done with next time, as in [`Effect::Working`]. `None`:
    /// the next time leaves it to the lifter, or there is none. Not there when both are
    /// the same weight in the lifter's gym.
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

// ---- The exercise library ----

/// What an exercise is loaded with.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum EquipmentKind {
    Barbell,
    Dumbbell,
    Kettlebell,
    Cable,
    Machine,
    Bodyweight,
    Band,
    /// One thing or another, or something of its own: a sled.
    Mixed,
}

/// An exercise in a list.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct ExerciseCard {
    pub id: String,
    /// What it is called everywhere else: short enough for a phone.
    pub name: String,
    /// Its name in full. The same for the lifter's own exercises.
    pub full_name: String,
    /// `None` for an exercise that is only known from the lifter's workouts.
    pub equipment: Option<EquipmentKind>,
    pub per_hand: bool,
    /// The muscles it trains first of all.
    pub muscles: Vec<Muscle>,
    pub measurement: Measurement,
    /// Made by the lifter, so it can be changed and deleted.
    pub own: bool,
    /// When the lifter last did it.
    pub last_at: Option<f64>,
}

/// An exercise with everything about it.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct ExerciseView {
    pub card: ExerciseCard,
    /// Its other names.
    pub aliases: Vec<String>,
    pub form: ExerciseForm,
    pub copied_from: Option<ExerciseName>,
    /// The lifter deleted it.
    pub deleted: bool,
}

/// What the lifter fills in about an exercise.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct ExerciseForm {
    /// At least one of the names; the other may be empty.
    pub name_en: String,
    pub name_zh: String,
    pub movement: Movement,
    pub equipment: EquipmentKind,
    pub load: LoadMeaning,
    /// The smallest step its weight can change by, up to 25: that of a machine or a cable.
    /// Bars and dumbbells go by what the gym has.
    pub step: Weight,
    /// Trained first of all; at least one.
    pub primary: Vec<Muscle>,
    /// Trained too.
    pub secondary: Vec<Muscle>,
    pub laterality: Laterality,
    pub grip: Grip,
    pub position: Position,
    pub measurement: Measurement,
    /// At most 6.
    pub techniques: Vec<Technique>,
    pub variation: Option<Variation>,
    /// At most 20, of at most 32 characters.
    pub tags: Vec<String>,
}

/// Why an exercise cannot be saved.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum ExerciseProblem {
    NoName,
    /// A name has more than 80 characters, or more than one line.
    Name,
    /// The step is not more than 0 and at most 25.
    Step,
    /// No muscle that is trained first of all.
    NoMuscle,
    /// A muscle is named twice.
    MuscleTwice,
    /// More than 6 techniques, or one twice.
    Techniques,
    /// More than 20 tags, or a tag of more than 32 characters.
    Tags,
}

/// The exercises whose trends the first screen shows.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct Milestones {
    /// The lifter chose them. Otherwise they come from the program.
    pub chosen: bool,
    pub exercises: Vec<ExerciseCard>,
}

/// The pattern of a movement.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum Movement {
    Squat,
    Hinge,
    HorizontalPress,
    VerticalPress,
    HorizontalPull,
    VerticalPull,
    KneeDominant,
    HipExtension,
    ElbowFlexion,
    ElbowExtension,
    ShoulderAbduction,
    ShoulderExternalRotation,
    Locomotion,
    Core,
    KneeFlexion,
    HipAbduction,
    HipAdduction,
    HipFlexion,
    AnklePlantarFlexion,
    AnkleDorsiflexion,
    WristFlexion,
    WristExtension,
    ShoulderFlexion,
    HorizontalAdduction,
    ScapularElevation,
    OlympicLift,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum Muscle {
    Chest,
    AnteriorDeltoids,
    LateralDeltoids,
    RearDeltoids,
    Triceps,
    Biceps,
    Forearms,
    Lats,
    UpperBack,
    LowerBack,
    Core,
    Glutes,
    Quadriceps,
    Hamstrings,
    Calves,
    Adductors,
    RotatorCuff,
    HipFlexors,
    TibialisAnterior,
}

/// What the number on a set of an exercise means.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum LoadMeaning {
    /// All of the weight, with the bar.
    TotalExternal,
    /// The weight in one hand.
    PerDumbbell,
    CableStack,
    MachineStack,
    Bodyweight,
    /// What is added to the lifter's own weight.
    BodyweightPlusExternal,
    BandResistance,
}

/// A special piece of equipment, next to its kind.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum Variation {
    TrapBar,
    SmithMachine,
    EzBar,
    SafetyBar,
    Landmine,
    Rings,
    Suspension,
    MedicineBall,
    Sled,
    ResistanceBand,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum Laterality {
    Bilateral,
    Unilateral,
    Alternating,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum Grip {
    Standard,
    Pronated,
    Supinated,
    Neutral,
    Mixed,
    Hook,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum Position {
    Standing,
    Seated,
    Supine,
    Prone,
    Incline,
    Decline,
    Hanging,
    Kneeling,
}

/// What is counted on an exercise.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum Measurement {
    Repetitions,
    Duration,
    Distance,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum Technique {
    Paused,
    Tempo,
    DropSet,
    TwentyOne,
    Assisted,
    Explosive,
    Isometric,
    Partial,
    Deficit,
    Elevated,
    ConstantTension,
}

// ---- Body and cardio ----

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum LengthUnit {
    Cm,
    Inch,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq)]
pub struct Length {
    pub value: f64,
    pub unit: LengthUnit,
}

/// What the lifter fills in about their body. Each in the unit it was measured in.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct MeasurementForm {
    /// When it was measured. Not later than now.
    pub at: f64,
    /// At least one of the three. From 20 to 500 kg.
    pub weight: Option<Weight>,
    /// From 1 to 75 percent.
    pub body_fat: Option<f64>,
    /// From 30 to 250 cm.
    pub waist: Option<Length>,
    /// At most 500 characters.
    pub note: String,
}

/// Why a measurement cannot be saved.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum MeasurementProblem {
    Empty,
    Weight,
    BodyFat,
    Waist,
    Note,
    Future,
}

/// The body over time. Weights are in `unit`, waists in `waist_unit`. A value that was measured
/// in another unit is shown to the nearest tenth.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct BodyView {
    pub unit: WeightUnit,
    pub waist_unit: LengthUnit,
    pub weight: BodyValue,
    pub body_fat: BodyValue,
    pub waist: BodyValue,
    /// Everything that was measured, newest first.
    pub log: Vec<MeasurementView>,
    /// Weights a next one may well have, for quick keys: around the last one, lightest
    /// first. Empty before the first.
    pub near: Vec<f64>,
}

/// How one value goes.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct BodyValue {
    /// The last one, and when that was.
    pub latest: Option<f64>,
    pub at: Option<f64>,
    /// Since the one before it, and when that was.
    pub change: Option<f64>,
    pub before_at: Option<f64>,
    /// The average of the seven days up to the last value, when at least two of them have one,
    /// and how many have.
    pub average: Option<f64>,
    pub days: u32,
    /// How much more that is than the average of the seven days before.
    pub week_change: Option<f64>,
    /// For the chart, oldest first: one for each day with a value.
    pub points: Vec<BodyPoint>,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq)]
pub struct BodyPoint {
    /// Noon of the day.
    pub at: f64,
    /// The mean of the values of the day.
    pub value: f64,
    /// The mean of the seven days up to it.
    pub average: f64,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct MeasurementView {
    pub id: String,
    pub at: f64,
    pub weight: Option<f64>,
    /// Since the weight before it.
    pub weight_change: Option<f64>,
    pub body_fat: Option<f64>,
    pub waist: Option<f64>,
    pub note: String,
    /// As it was entered, to change it.
    pub form: MeasurementForm,
    pub deleted: bool,
}

/// A progress photo. The picture is a file of the app; the core keeps what is said here.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct PhotoCard {
    pub id: String,
    /// When it was taken.
    pub at: f64,
    pub bytes: f64,
    /// The SHA-256 of the file, 64 hexadecimal digits.
    pub digest: String,
    pub width: u32,
    pub height: u32,
    /// What the lifter weighed then, in the unit of the body page: the measurement nearest to
    /// it, at most three days away.
    pub weight: Option<f64>,
}

/// The drawing that stands for an activity.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum CardioIcon {
    Run,
    Incline,
    Bike,
    Row,
    Stairs,
    Swim,
    Elliptical,
    Generic,
}

/// What can be measured, with the unit it crosses in.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum CardioMetric {
    /// Seconds, without the pauses.
    Duration,
    /// Kilometres.
    Distance,
    /// Kilometres an hour.
    Speed,
    /// Seconds for a kilometre.
    Pace,
    /// Percent.
    Incline,
    /// Beats a minute.
    HeartRate,
    MaxHeartRate,
    /// A minute.
    Cadence,
    /// Metres.
    Ascent,
    /// Kilocalories.
    Calories,
    Steps,
    /// A minute.
    Strokes,
    /// Metres.
    PoolLength,
    /// The level of the machine.
    Resistance,
    /// Watts.
    Power,
}

/// How it is said how fast an activity is.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum Tempo {
    /// As a speed: cycling.
    KmPerHour,
    /// As the time for a kilometre: running.
    PerKm,
    /// For 500 metres: rowing.
    Per500m,
    /// For 100 metres: swimming.
    Per100m,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq)]
pub struct MetricValue {
    pub metric: CardioMetric,
    pub value: f64,
}

/// What a form asks for.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq)]
pub struct MetricField {
    pub metric: CardioMetric,
    pub required: bool,
    /// The least and the most it can be.
    pub least: f64,
    pub most: f64,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct CardioActivityView {
    pub id: String,
    pub name: String,
    pub icon: CardioIcon,
    /// It has a route, so it is recorded with positions. The others with a clock.
    pub gps: bool,
    pub tempo: Tempo,
    /// Made by the lifter, so it can be changed and deleted.
    pub own: bool,
    pub deleted: bool,
    /// What a form asks for, in this order. The speed and the pace are not asked for when they
    /// follow from the distance.
    pub fields: Vec<MetricField>,
    pub form: CardioActivityForm,
    /// When the lifter last did it.
    pub last_at: Option<f64>,
}

/// What the lifter fills in about an activity of their own.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct CardioActivityForm {
    /// At least one of the names; the other may be empty.
    pub name_en: String,
    pub name_zh: String,
    pub icon: CardioIcon,
    pub gps: bool,
    /// The duration is always required.
    pub required: Vec<CardioMetric>,
    pub optional: Vec<CardioMetric>,
}

/// Why an activity cannot be saved.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum CardioActivityProblem {
    NoName,
    /// A name has more than 80 characters, or more than one line.
    Name,
}

/// Where a record comes from.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum CardioSource {
    Manual,
    /// Recorded with positions.
    Device,
    /// Recorded with a clock.
    Timer,
    Gpx,
    Tcx,
    Fit,
    Csv,
}

/// A record in a list.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct CardioCard {
    pub id: String,
    /// The id, the name and the drawing of its activity.
    pub activity: String,
    pub name: String,
    pub icon: CardioIcon,
    pub tempo: Tempo,
    pub at: f64,
    /// The time spent moving.
    pub seconds: f64,
    pub km: Option<f64>,
    /// Seconds for the distance of the tempo; for a kilometre when that is a speed.
    pub pace: Option<f64>,
    /// Kilometres an hour.
    pub speed: Option<f64>,
    pub source: CardioSource,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct CardioRecordView {
    pub card: CardioCard,
    /// The seconds with the pauses.
    pub elapsed: Option<f64>,
    /// All there is, in the usual order. Of the speed and the pace that follow from the rest
    /// only the one the tempo is said with; the pace here is for the distance of the tempo.
    pub metrics: Vec<MetricValue>,
    pub note: String,
    pub laps: Vec<LapView>,
    /// It has a route on this device.
    pub route: bool,
    /// What its form asks for.
    pub fields: Vec<MetricField>,
    /// Its form as it is now.
    pub form: CardioForm,
    pub deleted: bool,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq)]
pub struct LapView {
    /// From 1.
    pub number: u32,
    /// `None` when only the time is known.
    pub km: Option<f64>,
    pub seconds: f64,
    pub pace: Option<f64>,
    pub speed: Option<f64>,
    /// A full kilometre, counted by the app or the watch. Otherwise marked by hand, or the rest.
    pub automatic: bool,
    /// For a bar, from 0 to 1: its speed as a share of the fastest lap, or its time as a
    /// share of the longest when there is no distance.
    pub share: f64,
}

/// What the lifter fills in about a record.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct CardioForm {
    pub activity: String,
    /// When it began.
    pub at: f64,
    /// Only those the activity asks for.
    pub metrics: Vec<MetricValue>,
    /// The seconds with the pauses.
    pub elapsed: Option<f64>,
    /// At most 500 characters.
    pub note: String,
}

/// Why a record cannot be saved.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum CardioProblem {
    Missing {
        metric: CardioMetric,
    },
    /// See [`MetricField`] for what it can be.
    Range {
        metric: CardioMetric,
    },
    /// The average heart rate is above the highest.
    HeartRates,
    /// The time with the pauses is shorter than the one without.
    Elapsed,
    Note,
    Future,
}

/// The first page of cardio.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct CardioHub {
    /// What is not saved yet, newest first. At most one of them still goes on.
    pub open: Vec<RecordingCard>,
    /// Four activities to start with one tap: the ones done last, then the most common.
    pub quick: Vec<CardioActivityView>,
    pub week: CardioWeek,
    /// The last five.
    pub recent: Vec<CardioCard>,
    /// How many records there are.
    pub records: u32,
}

/// The week from Monday until now.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq)]
pub struct CardioWeek {
    pub activities: u32,
    pub seconds: f64,
    /// Of those with a distance.
    pub km: Option<f64>,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum RecordingPhase {
    Recording,
    /// Standing still, with auto-pause on: the clock goes on by itself with the next step.
    AutoPaused,
    Paused,
    /// The app was closed while it recorded. It goes on after a resume; what lies between is
    /// not made up.
    Interrupted,
    /// Over, and not saved yet.
    Finished,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct RecordingCard {
    pub id: String,
    pub activity: String,
    pub name: String,
    pub icon: CardioIcon,
    pub phase: RecordingPhase,
    pub started_at: f64,
    /// The time spent moving. Of a clock that goes on, until now.
    pub seconds: f64,
    pub km: Option<f64>,
}

/// An activity as it is recorded.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct RecordingView {
    pub card: RecordingCard,
    pub gps: bool,
    pub tempo: Tempo,
    pub auto_pause: bool,
    /// The seconds since the start, with the pauses.
    pub elapsed: f64,
    /// The averages of the time spent moving.
    pub pace: Option<f64>,
    pub speed: Option<f64>,
    /// Those of the last ten seconds. `None` when nothing was measured in them.
    pub pace_now: Option<f64>,
    pub speed_now: Option<f64>,
    /// How many metres the position may be off. `None` without a usable one for 15 seconds.
    pub accuracy: Option<f64>,
    pub laps: Vec<LapView>,
    /// Since the last lap.
    pub lap: LapView,
    /// When it is over: the record it makes, for a look before it is saved.
    pub record: Option<CardioRecordView>,
}

/// Something that happens while an activity is recorded.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub enum RecordingEvent {
    /// A position of the receiver, in degrees.
    Fix {
        lat: f64,
        lon: f64,
        /// When it was measured, by the receiver.
        at: f64,
        /// It may be so many metres off.
        accuracy: f64,
        /// Metres above the sea, when the receiver knows.
        altitude: Option<f64>,
    },
    Pause,
    Resume,
    /// The positions stopped for good: permission was taken away, or location turned off.
    Interrupt,
    Lap,
    AutoPause {
        on: bool,
    },
    Finish,
}

/// A place on a drawing.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq)]
pub struct RoutePlace {
    pub x: f64,
    pub y: f64,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq)]
pub struct RouteMark {
    pub km: u32,
    pub place: RoutePlace,
}

/// A route as lines to draw, north up. Places are from 0 to `width` and `height`; the longer of
/// these is 1, and both are 0 for a single spot.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct RouteView {
    pub width: f64,
    pub height: f64,
    /// Between two lines there was no position: that is not drawn.
    pub lines: Vec<Vec<RoutePlace>>,
    pub start: RoutePlace,
    pub finish: RoutePlace,
    /// Where full kilometres were reached: at most twenty.
    pub kilometres: Vec<RouteMark>,
}

/// The picture of a map to ask for, and where the route lies on it in pixels.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct RouteMapView {
    /// The middle of the picture: the only place that leaves the device.
    pub lat: f64,
    pub lon: f64,
    pub zoom: u32,
    pub least_zoom: u32,
    pub most_zoom: u32,
    pub width: f64,
    pub height: f64,
    pub lines: Vec<Vec<RoutePlace>>,
    pub start: RoutePlace,
    pub finish: RoutePlace,
}

/// A file to give away.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct RouteFile {
    pub name: String,
    pub text: String,
}

/// A route on this device.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct RouteCard {
    pub record: CardioCard,
    pub bytes: f64,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum ImportFormat {
    Gpx,
    Tcx,
    Fit,
    Csv,
}

/// What is in a file. Nothing is saved yet.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct ImportView {
    pub file: String,
    /// The name of the file.
    pub name: String,
    pub format: ImportFormat,
    /// Of a CSV file: its columns, for the lifter to say what they are.
    pub table: Option<ImportTable>,
    /// None when no column says when an activity was and how long it took.
    pub activities: Vec<ImportCard>,
    pub notes: Vec<ImportNote>,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct ImportTable {
    pub headings: Vec<String>,
    /// The first lines, at most three.
    pub lines: Vec<Vec<String>>,
    pub columns: ImportColumns,
}

/// Which column says what.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct ImportColumns {
    pub columns: Vec<ImportColumn>,
    /// A time written as one number is in seconds. Otherwise in minutes.
    pub seconds: bool,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub struct ImportColumn {
    pub field: ImportField,
    /// From 0.
    pub column: u32,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum ImportField {
    Start,
    Duration,
    Distance,
    Activity,
    Pace,
    Speed,
    HeartRate,
    MaxHeartRate,
    Cadence,
    Ascent,
    Calories,
    Incline,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct ImportCard {
    /// Its id is the one it is saved with.
    pub record: CardioCard,
    pub route: bool,
    pub laps: u32,
    pub state: ImportState,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum ImportState {
    New,
    /// It is there already, from the same file. It cannot be imported again.
    Imported,
    /// It came from the same file and was deleted. Importing it brings it back.
    Deleted,
    /// There is another record of the same activity at the same time.
    Similar,
}

/// What the lifter should know about a file.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum ImportNote {
    /// An activity without a start, a time or enough positions was left out.
    Incomplete,
    /// This line was left out: no start, or no time. The headings are line 1.
    Line { line: u32 },
    /// Only some of the positions have a heart rate. The average is of these.
    SomeHeartRates,
    /// Not every lap says this, so there is none for the whole activity.
    SomeLaps { metric: CardioMetric },
    /// The file does not know the time without the pauses: this is the time with them.
    NoMovingTime,
}

/// Why nothing can be read from a file.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum ImportProblem {
    Empty,
    /// More than 20 MB.
    TooLarge,
    /// Not a GPX, TCX, FIT or CSV file.
    Unknown,
    /// It breaks off, or is not what it says it is.
    Damaged,
    /// No activity in it.
    Nothing,
}
