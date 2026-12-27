//! Everything that crosses between the app and the core.
//!
//! The Dart classes in `next/app/packages/fittin_api` are generated from these types
//! (`tests/dart_package.rs`), so a change here is a change there.
//!
//! Only `bool`, `i32`, `u32`, `f64`, text, lists, options, maps, structs and enums are
//! allowed: a browser has no 64-bit integers. Times are `f64` milliseconds since 1970.

mod agent;
mod body;
mod cardio;
mod editor;
mod form;
mod free;
mod me;
mod progress;
mod review;
mod start;
mod sync;
mod tables;
mod year;

pub use agent::*;
pub use body::*;
pub use cardio::*;
pub use editor::*;
pub use form::*;
pub use free::*;
pub use me::*;
pub use progress::*;
pub use review::*;
use serde::de::DeserializeOwned;
use serde::{Deserialize, Serialize};
pub use start::*;
pub use sync::*;
pub use tables::*;
pub use year::*;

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
    ///
    /// `weights` are first working weights the lifter chose in place of those of the program
    /// ([`Request::StartReview`]). A run that is going on ends here and can be resumed.
    StartRun {
        id: String,
        program: String,
        maxes: Vec<LiftMax>,
        weights: Vec<TrackWeight>,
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
        weights: Vec<TrackWeight>,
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

    // Step T2: programs the lifter owns.
    /// The form to change a program with; without an `id` that of a new one. Answered with
    /// [`Response::ProgramForm`].
    ProgramForm {
        id: Option<String>,
    },
    /// Every problem in a form, each at its place; none when it can be saved. Answered with
    /// [`Response::ProgramProblems`].
    CheckProgram {
        form: ProgramForm,
    },
    /// Saves a form. The lifter's own program gets a new version in its place; runs keep
    /// the version they started with. A built-in program, the program of the current run
    /// and a new one are saved as a program of their own under `new_id`, and so is
    /// everything with `as_copy`. The app makes `new_id`: `user-program:` and something
    /// unique. Answered with [`Response::SavedProgram`]; or nothing is saved, with
    /// [`Response::ProgramProblems`], or with [`Response::NewerProgram`] when the program
    /// was saved elsewhere since the form was read.
    SaveProgram {
        form: ProgramForm,
        new_id: String,
        as_copy: bool,
    },
    /// Copies a program as it is. Answered with [`Response::SavedProgram`].
    CopyProgram {
        id: String,
        new_id: String,
    },
    /// Changes only the name of one of the lifter's own programs, also while it is run.
    /// Answered with [`Response::SavedProgram`].
    RenameProgram {
        id: String,
        name: String,
    },
    /// Takes one of the lifter's own programs out of the list. Its runs and workouts stay.
    /// Refused while it is the current program. Answered with [`Response::Programs`].
    DeleteProgram {
        id: String,
    },
    /// Groups of sets as text: `wu 1x5 50%, 1x1 @8, 4x3 -10%`. Answered with
    /// [`Response::Text`].
    SetsText {
        groups: Vec<GroupForm>,
    },
    /// The groups in a text; an empty text has none. Answered with [`Response::Sets`] or
    /// [`Response::TextProblem`].
    ReadSets {
        text: String,
    },
    /// A day as text, with an exercise and its sets on each line. Answered with
    /// [`Response::Text`].
    DayText {
        day: DayForm,
    },
    /// The day with the exercises and sets of a text, in its order. A line with the name of
    /// an exercise of the day changes its sets and leaves the rest of it as it is. Other
    /// names must be in the library. Answered with [`Response::DayForm`] or
    /// [`Response::TextProblem`].
    ReadDay {
        text: String,
        day: DayForm,
    },
    /// A program as a code to share. Answered with [`Response::ProgramCode`], or with
    /// [`Response::CodeProblem`] when it is too large.
    ShareProgram {
        id: String,
    },
    /// The same for a program that is being changed. Also answered with
    /// [`Response::ProgramProblems`].
    ShareForm {
        form: ProgramForm,
    },
    /// The program in a code of 1.6 or 2.0. Nothing is saved. Answered with
    /// [`Response::CodePreview`] or [`Response::CodeProblem`].
    ReadCode {
        code: String,
    },
    /// Saves the program in a code as one of the lifter's own. A code that names a built-in
    /// program saves nothing and is answered with that program, not `copied`. Answered with
    /// [`Response::SavedProgram`] or [`Response::CodeProblem`].
    ImportCode {
        code: String,
        new_id: String,
    },

    // Steps T3 and T4: the run, and days given back.
    /// Every track of a program with its first weight: what the program says or works out
    /// from the maxes, `weights` where the lifter chose one, and otherwise a suggestion from
    /// the lifter's own sets. Nothing is saved. Answered with [`Response::StartReview`].
    StartReview {
        program: String,
        maxes: Vec<LiftMax>,
        weights: Vec<TrackWeight>,
    },
    /// The five-rep max that goes with a one-rep max, by the formula of the settings.
    /// Answered with [`Response::Weight`].
    FiveRepMax {
        one_rep_max: Weight,
    },
    /// Goes on with a run that was stopped, where it was. A run that is going on ends.
    /// Answered with [`Response::Home`].
    ResumeRun {
        run: String,
    },
    /// Leaves out a day of the current week: no workout, and no weight changes. The app
    /// makes the `id`. Answered with [`Response::Home`].
    SkipDay {
        id: String,
        day: u32,
    },
    /// Changes the working weight of a track of the current run. The app makes the `id`.
    /// Answered with [`Response::Home`].
    SetWorking {
        id: String,
        track: String,
        weight: Weight,
    },
    /// Deletes a workout and gives its day back to the program. When later weeks were
    /// trained already, the run stays where it is and the day waits in
    /// [`RunView::released`]; otherwise it is open again in its week. The app makes the
    /// `id`. Answered with [`Response::Workout`].
    ReleaseWorkout {
        workout: String,
        id: String,
    },
    /// What that would change, without doing it. Answered with [`Response::Preview`].
    PreviewRelease {
        workout: String,
    },
    /// Starts a workout from a day in [`RunView::released`]. The app makes the `id`.
    /// Answered with [`Response::Workout`].
    StartReleased {
        id: String,
        at: DayPlace,
    },
    /// Leaves out a day in [`RunView::released`] for good. The app makes the `id`. Answered
    /// with [`Response::Home`].
    SkipReleased {
        id: String,
        at: DayPlace,
    },

    // Session, second round.
    /// The rest the lifter always takes after a set of this exercise, from 1 to 3600
    /// seconds: workouts started from now on have it in place of what the program says.
    /// `None`: as the program says. A workout that is open changes with [`Change::Rest`].
    /// Answered with [`Response::Settings`].
    SetRest {
        exercise: String,
        seconds: Option<u32>,
    },
    /// The exercises to choose from before anything is searched, in groups. `instead_of`:
    /// one of them takes the place of this exercise, so the ones like it come first and
    /// it is not among them itself. Answered with [`Response::Choices`].
    Choices {
        instead_of: Option<String>,
    },

    // Me: settings, palettes, gyms, all data. The types are in `wire/me.rs`.
    /// Answered with [`Response::Settings`].
    SetLogging {
        mode: LoggingMode,
    },
    /// What happens when a rest is over. Answered with [`Response::Settings`].
    SetRestSignal {
        sound: bool,
        vibration: bool,
    },
    /// Chooses a palette of the app or of the lifter. Answered with [`Response::Settings`].
    SetPalette {
        id: String,
    },
    /// How much glass covers what is behind it, from 0.35 to 1. Answered with
    /// [`Response::Settings`].
    SetGlass {
        opacity: f64,
    },
    /// Looks at a palette while it is edited. Answered with [`Response::PaletteChecks`].
    CheckPalette {
        palette: Palette,
    },
    /// Saves a palette over the one with the same id. Answered with
    /// [`Response::Settings`], or with [`Response::PaletteChecks`] when a check does not
    /// pass, and nothing is saved.
    SavePalette {
        palette: Palette,
    },
    /// When it was the chosen one, the app is back to its first palette. Answered with
    /// [`Response::Settings`].
    DeletePalette {
        id: String,
    },
    /// The gyms of the lifter, the active one first. Never empty.
    Gyms,
    /// Saves a gym over the one with the same id. The app makes the id of a new one: `gym:`
    /// and something unique. Answered with [`Response::Gyms`], or with
    /// [`Response::GymProblems`] and nothing is saved.
    SaveGym {
        id: String,
        form: GymForm,
    },
    /// Weights are rounded to what this gym has from now on, also those of the sets of an
    /// open workout that are not done yet. Answered with [`Response::Gyms`].
    UseGym {
        id: String,
    },
    /// Workouts that were done there keep their weights. Answered with [`Response::Gyms`].
    DeleteGym {
        id: String,
    },
    /// What a gym makes of a weight, saved or not. Without `bar` on its main bar. Answered
    /// with [`Response::GymSample`] or [`Response::GymProblems`].
    GymSample {
        form: GymForm,
        bar: Option<String>,
        wanted: Weight,
        pick: Pick,
    },
    /// Answered with [`Response::Converted`].
    Convert {
        weight: Weight,
        to: WeightUnit,
    },
    /// Answered with [`Response::ExerciseUse`].
    ExerciseUse {
        id: String,
    },
    /// How much data there is. Answered with [`Response::Data`].
    Data,
    /// What is in a backup, before it is put back. Answered with
    /// [`Response::BackupContents`].
    BackupContents {
        name: String,
    },
    /// The lifter's data as a file. `offset_minutes` is as in [`Request::Months`]. Answered
    /// with [`Response::Export`].
    Export {
        format: ExportFormat,
        offset_minutes: i32,
    },
    /// Deletes everything the lifter ever entered, and every backup on this device. This
    /// cannot be taken back. Answered with [`Response::Home`].
    DeleteEverything,

    // Step T6: warm-ups.
    /// Whether an exercise gets warm-up sets where the program has none. A workout that is
    /// going on stays as it is. Answered with [`Response::Exercise`].
    SetWarmUps {
        exercise: String,
        on: bool,
    },

    // ---- Progress (wire/progress.rs). `offset_minutes` is as in `Months`. ----
    /// The first page of the progress: the milestone lifts, the other exercises, the newest
    /// milestones and what was done lately.
    Progress {
        offset_minutes: i32,
    },
    /// Everything about how one exercise goes. Refused for one that was never done.
    ExerciseProgress {
        exercise: String,
        offset_minutes: i32,
    },
    /// Every step forward of the milestone lifts, the newest first. Which lifts these are
    /// is asked with [`Request::Milestones`].
    MilestoneFeed {
        offset_minutes: i32,
    },
    /// The lifter has looked at the milestones: none is new any more. Answered with
    /// [`Response::MilestoneFeed`].
    MilestonesSeen {
        offset_minutes: i32,
    },
    /// The work of each week.
    Volume {
        by: VolumeBy,
        offset_minutes: i32,
    },
    /// The hard sets each muscle got in the last `days` days, with today: 1 to 366.
    MuscleLoad {
        days: u32,
        offset_minutes: i32,
    },
    /// The work sets of an exercise in these workouts, the newest first: what a number of
    /// [`Response::Volume`] or [`Response::MuscleLoad`] is made of.
    WorkSets {
        exercise: String,
        workouts: Vec<String>,
    },
    /// On which days the lifter trained.
    TrainingDays {
        offset_minutes: i32,
    },
    /// The finished workouts from one day to another, the newest first. Answered with
    /// [`Response::History`].
    WorkoutsBetween {
        first: Date,
        last: Date,
        offset_minutes: i32,
    },

    // Step X: what 1.7.1 had more.
    /// What an import of these tables would do. Nothing is saved. Answered with
    /// [`Response::HistoryPreview`]. `offset_minutes` is as in [`Request::Months`].
    PreviewHistory {
        tables: Vec<HistoryTable>,
        offset_minutes: i32,
    },
    /// Imports the new workouts of these tables, all of them or none: nothing while a table
    /// has issues. The same tables can be sent again and add nothing. Answered with
    /// [`Response::HistoryPreview`], which says what was done.
    ImportHistory {
        tables: Vec<HistoryTable>,
        offset_minutes: i32,
    },
    /// The plan of the year. Answered with [`Response::YearPlan`].
    YearPlan {
        offset_minutes: i32,
    },
    /// What a change of the plan of the year would do. Nothing is saved. Answered with
    /// [`Response::YearPreview`], or [`Response::YearProblem`] when it cannot be done.
    PreviewYear {
        change: YearChange,
        offset_minutes: i32,
    },
    /// Answered with [`Response::YearPlan`], or [`Response::YearProblem`] when nothing was
    /// changed.
    ChangeYear {
        change: YearChange,
        offset_minutes: i32,
    },
    /// The work sets of some days next to those of as many days before them. At most 366
    /// days. Answered with [`Response::PeriodReview`].
    ReviewPeriod {
        first: Date,
        last: Date,
        only: Option<ReviewedOnly>,
        offset_minutes: i32,
    },
    /// The sets of an exercise against a max the lifter measured. The max is only used for
    /// this answer and changes nothing. `at_least` is in percent, up to 100. Answered with
    /// [`Response::IntensityReview`].
    RelativeIntensity {
        first: Date,
        last: Date,
        only: ReviewedOnly,
        max: Weight,
        at_least: f64,
        offset_minutes: i32,
    },
    /// The sets to look at once more. Answered with [`Response::ReviewQueue`].
    ReviewQueue {
        show: QueueFilter,
    },
    /// Marks sets as reviewed by their keys; without keys, every set that `show` has.
    /// Answered with [`Response::ReviewQueue`].
    MarkReviewed {
        keys: Option<Vec<String>>,
        show: QueueFilter,
    },

    // Me: a file with everything, read back in. The types are in `wire/me.rs`.
    /// What is in a file that [`Request::Export`] made. Nothing changes. Answered with
    /// [`Response::FileContents`], or with [`Response::FileProblem`].
    FileContents {
        text: String,
    },
    /// Takes the data of such a file over. Where there are backups, what is here now becomes
    /// one first. Answered with [`Response::Home`], or with [`Response::FileProblem`] and
    /// nothing has changed.
    TakeFile {
        text: String,
        how: TakeHow,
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

    // The plan editor.
    /// A form as the page of the program will show it, and what is wrong with it. Nothing is
    /// saved. Answered with [`Response::FormView`].
    FormView {
        form: ProgramForm,
    },
    /// Keeps a form that is not saved yet, one for each program and one for a new program,
    /// until it is saved or dropped. Answered with [`Response::Draft`], without the form.
    KeepDraft {
        form: ProgramForm,
    },
    /// The form that was kept for a program; `None` is the new one. Answered with
    /// [`Response::Draft`].
    Draft {
        id: Option<String>,
    },
    /// Every form that is kept, the one changed last first. Answered with
    /// [`Response::Drafts`].
    Drafts,
    /// Answered with [`Response::Drafts`].
    DropDraft {
        id: Option<String>,
    },
    /// How the weight of an exercise moves, when that is one of the patterns. Answered with
    /// [`Response::Pattern`].
    Pattern {
        slot: SlotForm,
        track: Option<TrackForm>,
    },
    /// The exercise and its track with this pattern; its sets stay, and their weights are
    /// written so that they fit it. Nothing is saved. An exercise without a track gets one
    /// with the id `new_track`. Answered with [`Response::Patterned`].
    ApplyPattern {
        slot: SlotForm,
        track: Option<TrackForm>,
        pattern: PatternForm,
        new_track: String,
    },
    /// The squares of the QR code of a text. Answered with [`Response::QrCode`].
    QrCode {
        text: String,
    },
    /// What to start with on each of these exercises, trained without a plan. Answered with
    /// [`Response::FreeSuggestions`].
    FreeSuggestions {
        exercises: Vec<ExerciseName>,
    },
    /// Starts a workout of the lifter's own. No program moves by it. Asked twice with the
    /// same id, it starts one. Answered with [`Response::Workout`].
    StartFree {
        id: String,
        exercises: Vec<FreeExercise>,
    },
    // ---- The assistant (wire/agent.rs). `offset_minutes` is as in `Months`. ----
    /// What the AI tab needs to begin. Answered with [`Response::Agent`].
    Agent,
    /// Connects a service, or changes how. A test of an older connection does not count for
    /// the new one. The key stays with the app. Answered with [`Response::Agent`], or with
    /// [`Response::AgentSetupProblems`] and nothing is saved.
    SaveAgentSetup {
        base_url: String,
        model: String,
        context_tokens: u32,
    },
    /// Takes the connection away. Conversations and changes stay. Answered with
    /// [`Response::Agent`].
    ClearAgentSetup,
    /// Asks the service for one small answer. Answered with [`Response::AgentTest`].
    TestAgent,
    /// The next piece of the answer to a call. A piece of a call that was given up is
    /// answered like one that changes nothing. Answered with [`Response::ChatTurn`], or for a
    /// test with [`Response::AgentTest`].
    AgentPiece {
        call: String,
        text: String,
    },
    /// The call is over. Answered like [`Request::AgentPiece`], often with the next call.
    AgentEnded {
        call: String,
        end: AgentEnd,
    },
    /// Conversations, the one with the newest message first, with a message before `before`.
    /// Answered with [`Response::Chats`].
    Chats {
        before: Option<f64>,
        limit: u32,
    },
    /// The end of a conversation, or the page before `before` ([`ChatView::earlier`]).
    /// Answered with [`Response::Chat`].
    Chat {
        id: String,
        before: Option<u32>,
    },
    /// Changes that were made from it stay, and can still be undone. Answered with
    /// [`Response::Agent`].
    DeleteChat {
        id: String,
    },
    /// Asks something, in a new conversation or one that is there. While the assistant is at
    /// work there, it reads the text before its next step. Proposals that wait are declined.
    /// The app makes both ids. Answered with [`Response::ChatTurn`].
    AskAgent {
        chat: String,
        id: String,
        text: String,
        offset_minutes: i32,
    },
    /// Stops the assistant; what it wrote stays. Answered with [`Response::ChatTurn`].
    StopAgent {
        chat: String,
    },
    /// Goes on after a fault. Answered with [`Response::ChatTurn`].
    ResumeAgent {
        chat: String,
        offset_minutes: i32,
    },
    /// The lifter's answer to a proposal. Confirmed, the change is made, unless the data it
    /// was made from is different by now. Answered with [`Response::ChatTurn`].
    DecideProposal {
        id: String,
        confirm: bool,
        offset_minutes: i32,
    },
    /// Takes back a confirmed change. Answered with [`Response::AgentProposal`].
    UndoProposal {
        id: String,
    },
    /// Every change made with the assistant, the newest first. Answered with
    /// [`Response::AgentChanges`].
    AgentChanges,
    /// Whether the assistant is told the preferences and may propose new ones. Answered
    /// with [`Response::Agent`].
    SetAgentRemembers {
        on: bool,
    },
    /// Saves a preference, or changes the one with this id. The app makes the id. Answered
    /// with [`Response::Agent`].
    SaveAgentPreference {
        id: String,
        text: String,
    },
    /// Deletes a preference, or all of them. Answered with [`Response::Agent`].
    DeleteAgentPreference {
        id: Option<String>,
    },
    /// What happened lately, as JSON for a report of a fault: times, sizes and names of
    /// tools. No words, no numbers of the lifter, no address and no key. Answered with
    /// [`Response::Text`].
    AgentDiagnostics,

    // Account and sync.
    /// Whose data this is, and how far it is in the account. Answered with
    /// [`Response::Account`], like [`Request::LeaveAccount`].
    Account,
    /// The lifter signed in, or the app starts while they are. The data here becomes part of
    /// the account with the next sync. When it belongs to nobody and the account has data of
    /// its own aside here, that comes back instead, and what was here is in a backup.
    /// `device` is a new unique id; it is only used when this data has none. Answered with
    /// [`Response::Account`], or with [`Response::OtherAccount`] when the data here is
    /// somebody else's, and nothing is changed.
    OpenAccount {
        account: AccountOwner,
        device: String,
        device_name: String,
    },
    /// Like [`Request::OpenAccount`], but data of somebody else is put aside until they sign
    /// in again. Answered with [`Response::Account`].
    SwitchAccount {
        account: AccountOwner,
        device: String,
        device_name: String,
    },
    /// All data stays on this device and belongs to nobody. Only for after the account was
    /// deleted: signing out keeps the owner.
    LeaveAccount,
    /// What to send to the server now. Answered with [`Response::ServerCall`].
    SyncCall,
    /// What the server answered to the last [`Request::SyncCall`]. Answered with
    /// [`Response::Synced`], or it fails with [`Failure::BadRequest`] when that was not an
    /// answer of our server; then nothing is changed and the call is made again later.
    SyncAnswer {
        status: u32,
        body: String,
    },
    /// What two devices changed without knowing of each other. Answered with
    /// [`Response::Conflicts`].
    Conflicts,
    /// The lifter chose the version `keep` of a [`Conflict`]. With `both` the version that
    /// counts stays too, and the other one is added under `new_id`, which is new and
    /// unique, without a kind in front. Answered with the [`Response::Conflicts`] that are
    /// left.
    Settle {
        conflict: String,
        keep: String,
        both: bool,
        new_id: String,
    },
    /// The days of a plan in a table, to go on with in the editor. Its `order` is not used.
    /// Answered with [`Response::PlanTable`].
    ReadPlanTable {
        table: HistoryTable,
    },
    /// A program as an HTML page to print or to send, in the language of the app. Answered
    /// with [`Response::Text`].
    ProgramPage {
        id: String,
    },
    /// A day of a program as an iCalendar file (`.ics`): an event for the whole of `date`.
    /// Answered with [`Response::Text`].
    DayEvent {
        id: String,
        at: DayPlace,
        date: Date,
    },
    /// Whether a weight the lifter typed for a set is probably a slip. Never for the weight
    /// the program wants, nor without earlier sets. Answered with [`Response::WeightCheck`].
    CheckWeight {
        workout: String,
        set: String,
        typed: Weight,
    },
    /// How the lifter sets up for the exercise of an entry, at most 80 characters: "Seat 4".
    /// It is kept for the gym they are in now, whatever the workout. An empty `text` takes it
    /// away. Answered with [`Response::Workout`]; the workout has to be open.
    SaveSetup {
        workout: String,
        entry: String,
        text: String,
    },

    // The private check-in.
    /// How the lifter slept and feels on a day; without a day, today. Answered with
    /// [`Response::CheckIn`], like everything here but [`Request::PrivateEntry`].
    CheckIn {
        day: Option<Date>,
        offset_minutes: i32,
    },
    /// Saves the check-in of a day that has come. An empty one is deleted. Answered with
    /// [`Response::CheckInProblems`] when something is wrong, and nothing is saved.
    SaveCheckIn {
        day: Date,
        form: CheckInForm,
        offset_minutes: i32,
    },
    /// The words of a private entry, for the lifter who opens it. Answered with
    /// [`Response::Text`], which is empty when there is none.
    PrivateEntry {
        day: Date,
        kind: PrivateKind,
    },
    /// Saves a private entry, or deletes it when `text` is empty. `adult`: the lifter just
    /// said that they are an adult and want this kept. A new entry is refused without it.
    SavePrivateEntry {
        day: Date,
        kind: PrivateKind,
        text: String,
        adult: bool,
        offset_minutes: i32,
    },
    /// Deletes the check-in of a day with its private entries. It cannot be taken back.
    ClearCheckIn {
        day: Date,
        offset_minutes: i32,
    },

    /// Cardio week by week, as far back as [`Request::Volume`] by week. Answered with
    /// [`Response::CardioWeeks`].
    CardioWeeks {
        offset_minutes: i32,
    },

    // Videos of sets.
    /// The videos of a workout, oldest first. Answered with [`Response::SetClips`].
    SetClips {
        workout: String,
    },
    /// Adds the video of a set, or changes the one with the same id. A set has one at most,
    /// and must be there. The app has written the file before.
    SaveSetClip {
        clip: SetClip,
    },
    /// The app deletes the file after the answer.
    DeleteSetClip {
        id: String,
    },
    /// Forgets the videos of sets and workouts that were deleted for good. Answered with
    /// [`Response::LooseClips`].
    LooseClips,
    /// The angle at the second of three points. Answered with [`Response::ClipAngle`].
    ClipAngle {
        /// Of the picture: its width by its height.
        aspect: f64,
        points: Vec<ClipPoint>,
    },
    /// What a file with videos says about each of them: one, or all. Answered with
    /// [`Response::ClipHeads`].
    ClipHeads {
        id: Option<String>,
    },
    /// What to do with the videos of a file, in its order. Nothing is saved: the app keeps
    /// the new ones with [`Request::SaveSetClip`]. Answered with [`Response::FoundClips`].
    FindClips {
        heads: Vec<String>,
        /// The set that the only video of a file is for. Without it each goes to its own.
        into: Option<ClipPlace>,
        /// An id for a video that has none, or whose own is taken.
        id: String,
    },

    // Routes in the account.
    /// What each route on this device is called in the account. Answered with
    /// [`Response::RoutesHere`].
    RoutesHere,
    /// The route of a record as the account takes it. Nothing is sent by this. Answered with
    /// [`Response::RouteToSend`].
    RouteToSend {
        record: String,
    },
    /// Keeps a route from the account on this device, when it is whole. `manifest` is what
    /// the server said about the route `id`, and `parts` are what it said its parts are, in
    /// the same order. Answered with [`Response::RouteTaken`].
    TakeRoute {
        id: String,
        manifest: String,
        parts: Vec<String>,
    },
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
// An answer is made once, encoded and gone: its size costs nothing.
#[allow(clippy::large_enum_variant)]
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

    // Step T2: programs the lifter owns.
    ProgramForm(ProgramForm),
    ProgramProblems(Vec<ProgramProblem>),
    SavedProgram(SavedProgram),
    /// Not saved: this newer version is there. Read the form again, or save as a copy.
    NewerProgram {
        version: u32,
    },
    Text(String),
    Sets(Vec<GroupForm>),
    TextProblem(TextProblem),
    DayForm(DayForm),
    ProgramCode(ProgramCode),
    CodePreview(CodePreview),
    CodeProblem(CodeProblem),

    // Steps T3 and T4: the run, and days given back.
    StartReview(Vec<FirstWeight>),
    Weight(Weight),

    // Step X: what 1.7.1 had more.
    HistoryPreview(HistoryPreview),
    YearPlan(YearPlan),
    YearPreview(YearPreview),
    YearProblem(YearProblem),
    PeriodReview(PeriodReview),
    IntensityReview(IntensityReview),
    ReviewQueue(ReviewQueue),

    // Session, second round.
    /// In the order of [`ChoiceGroup`]; none of them is empty.
    Choices(Vec<Choices>),

    // Me: settings, palettes, gyms, all data.
    PaletteChecks(Vec<PaletteCheck>),
    Gyms(Vec<GymView>),
    GymProblems(Vec<GymProblem>),
    GymSample(GymSample),
    Converted(Converted),
    ExerciseUse(ExerciseUse),
    Data(DataView),
    BackupContents(BackupContents),
    Export(ExportFile),

    // ---- Progress ----
    Progress(Progress),
    ExerciseProgress(ExerciseProgress),
    MilestoneFeed(Vec<Milestone>),
    Volume(Vec<VolumeWeek>),
    MuscleLoad(MuscleLoad),
    WorkSets(Vec<ExerciseDay>),
    TrainingDays(TrainingDays),

    // Me: a file with everything, read back in.
    FileContents(FileContents),
    FileProblem(FileProblem),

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

    // The plan editor.
    FormView(FormView),
    Draft(Draft),
    Drafts(Vec<DraftCard>),
    /// `None`: the lifter's own rules.
    Pattern(Option<PatternForm>),
    Patterned(Patterned),
    QrCode(QrCode),
    /// In the order they were asked for.
    FreeSuggestions(Vec<FreeSuggestion>),
    // ---- The assistant ----
    Agent(AgentView),
    AgentSetupProblems(Vec<AgentSetupProblem>),
    AgentTest(AgentTest),
    Chats(Vec<ChatCard>),
    Chat(ChatView),
    ChatTurn(ChatTurn),
    AgentProposal(AgentProposal),
    AgentChanges(Vec<AgentProposal>),

    // Account and sync.
    Account(AccountView),
    OtherAccount(OtherAccount),
    ServerCall(ServerCall),
    Synced(Synced),
    Conflicts(Vec<Conflict>),
    PlanTable(PlanTable),

    /// `None`: nothing to ask.
    WeightCheck(Option<UnusualWeight>),

    // The private check-in.
    CheckIn(CheckInView),
    CheckInProblems(Vec<CheckInProblem>),

    /// The oldest first, up to this week. Empty when there was no cardio yet.
    CardioWeeks(Vec<CardioWeekView>),

    // Videos of sets.
    SetClips(Vec<SetClip>),
    /// The files the app can delete now.
    LooseClips(Vec<String>),
    /// In whole degrees. `None` when two of the points are one.
    ClipAngle(Option<f64>),
    ClipHeads(Vec<ClipHead>),
    FoundClips(Vec<FoundClip>),

    // Routes in the account.
    RoutesHere(Vec<RouteHere>),
    /// `None`: it is too long for the account.
    RouteToSend(Option<RouteToSend>),
    RouteTaken(TakenRoute),
}

/// A typed weight that is far above the last sets.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq)]
pub struct UnusualWeight {
    /// The heaviest of the sets of last time and of today.
    pub last: Weight,
    /// How many times `last` it is, to one decimal place.
    pub times: f64,
    /// What was probably meant: with the decimal point at another place, or in the other unit.
    pub instead: Option<Weight>,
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
    /// `None` until the lifter chooses.
    pub logging: Option<LoggingMode>,
    /// A sound when a rest is over.
    pub rest_sound: bool,
    pub rest_vibration: bool,
    /// The id of a palette of the app or of one of `palettes`. `None` until the lifter
    /// chooses.
    pub palette: Option<String>,
    /// From 0.35 to 1. `None` until the lifter chooses.
    pub glass: Option<f64>,
    /// Those the lifter made, in that order.
    pub palettes: Vec<Palette>,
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
    /// How much more that is than the best of the 30 days before, both to the nearest half
    /// kilogram or pound as they are shown. `None` when those days have no estimate.
    /// Negative when it is less.
    pub change_30d: Option<Weight>,
    /// Workouts of the last 30 days with an estimate for it.
    pub sessions: u32,
    /// When the newest of them started.
    pub last_at: f64,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct RunView {
    pub id: String,
    pub program_id: String,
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
    /// Days of earlier weeks that were given back and can be done again, the first one
    /// given back first ([`Request::StartReleased`]).
    pub released: Vec<ReleasedDay>,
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
    /// The program takes weights from it. The others only help to suggest a weight where the
    /// lifter chooses it.
    pub needed: bool,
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
    /// The last run of the program, when it was stopped before its end
    /// ([`Request::ResumeRun`]). `None` while the program is being run.
    pub stopped: Option<StoppedRun>,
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
    /// What the sets weigh once the top set before them is rated. Until then `load` counts.
    pub rated: Option<Rated>,
    /// What follows each set without a rest.
    pub drops: Vec<DropForm>,
}

/// Shares of a top set by how hard the lifter said it was: 0.9, and 0.88 when that was RPE 9
/// or more.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq)]
pub struct Rated {
    pub share: f64,
    pub hard: f64,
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
    /// Its working weight now and the id of the stage it is in, when the program is that of
    /// the current run.
    pub weight: Option<Weight>,
    pub stage: Option<String>,
    /// At least one; a track without a ladder has one.
    pub stages: Vec<StageView>,
    /// How it moves, when that is one of the patterns of the editor; otherwise the rules of
    /// its stages say it.
    pub pattern: Option<PatternForm>,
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
    /// The maxes to enter before the first workout. With those that the last run of this
    /// program ended with, to start from.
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
    /// What the program wants to follow the set without a rest. The weights go with the
    /// weight of the set as it is now.
    pub drops: Vec<DropSet>,
}

/// Reps that follow a set without a rest, with less weight. Part of that set: it counts as
/// one, and its volume has them all.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq)]
pub struct DropSet {
    /// `None`: the lifter chooses, or used none.
    pub weight: Option<Weight>,
    pub reps: u32,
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
    PercentOfOneRepMax {
        share: f64,
        max: Weight,
    },
    PercentOfTrainingMax {
        share: f64,
        max: Weight,
    },
    Rpe {
        reps: u32,
        rpe: f64,
        share: f64,
        max: Weight,
    },
    PercentOfTopSet {
        share: f64,
        top_set: Weight,
        /// How hard the lifter said the top set was, when the share depends on it.
        rpe: Option<f64>,
    },
    Step {
        last: Weight,
        by: Weight,
        heavier: bool,
    },
    PercentOfWorking {
        share: f64,
        working: Weight,
    },
    /// A warm-up that the program does not have ([`Request::SetWarmUps`]): the bar alone.
    EmptyBar,
    /// The same, on the way to `work`, the first work set.
    WarmUp {
        share: f64,
        work: Weight,
    },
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
    /// They are too many for the sleeve of the bar, even as thin steel plates.
    pub over_sleeve: bool,
}

/// Plates to put on one side, or with a count below 0 to take off.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq)]
pub struct PlateChange {
    pub plate: Weight,
    pub count: i32,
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
    /// What the lifter never did before this workout; at most one of each kind for an
    /// exercise. Empty until it is finished.
    pub records: Vec<NewRecord>,
    /// While the workout is open, a set is done and another is left to do.
    pub rest: Option<RestView>,
    /// The program it was started from, as it was then. `None` for a workout of the lifter's
    /// own.
    pub program: Option<WorkoutProgram>,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct WorkoutProgram {
    pub name: String,
    /// Every edit of a program is a new version; the first is 1.
    pub version: u32,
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
    /// The lifter's own rest for this exercise ([`Request::SetRest`]), in seconds.
    pub own_rest: Option<u32>,
    /// The program goes on from this share of what is lifted here, and gives no weight for
    /// today: a new five-rep max with 0.85, a new start with 1.
    pub sets_next: Option<f64>,
    /// How the lifter sets up for it in this gym: "Rack 14, seat 4". Empty: nothing noted.
    /// See [`Request::SaveSetup`].
    pub setup: String,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct SetView {
    pub id: String,
    pub role: Role,
    /// What was suggested when the workout started.
    pub planned: Option<PlannedSet>,
    /// A back-off: this share of the top set of its exercise, by its rating when the share
    /// depends on it.
    pub back_off: Option<f64>,
    /// What the lifter means to do.
    pub aim_weight: Option<Weight>,
    /// How a back-off got its weight from the top set as it is now. `None` for any other set,
    /// and when the lifter chose the weight.
    pub aim_from: Option<Load>,
    pub aim_reps: Option<u32>,
    /// How to make the aimed weight, when it is made of plates.
    pub plates: Option<Plates>,
    /// Only what the lifter entered.
    pub done: Option<DoneSet>,
    pub done_at: Option<f64>,
    /// What followed it ([`Change::Drops`]).
    pub drops: Vec<DropSet>,
    /// What the lifter saw in it ([`Change::Observe`]).
    pub observed: Observed,
    /// Left out today ([`Change::SkipSet`]): not done, and not open either.
    pub skipped: bool,
    /// The estimated one-rep max of a work set that is done, in the unit of its weight.
    /// `None` without a weight, for a timed set, and outside 1 to 12 reps. A single is
    /// its own max; with an RPE the lifter entered, the RPE chart gives the share of the
    /// max; otherwise the formula of the settings. Nothing when the chart has no value for
    /// the reps and RPE: the formula would treat the set as one to failure. Nothing either
    /// for a set that failed, was assisted, partial or below the lifter's standard.
    pub e1rm: Option<Weight>,
    pub note: String,
    /// The sets after this one with the same plan that are not done: "also change the 3
    /// remaining sets like this one?".
    pub same_after: Vec<String>,
    /// How much heavier the next weight the gym has is than the one that was done, or else
    /// the one aimed at. `None` without a weight, and when nothing is heavier.
    pub step: Option<Weight>,
    /// From what was on the bar in the set before to the weight of this one: first what
    /// comes off, then what goes on, heaviest first. `None` for the first set, and when one
    /// of the two weights is not made of plates.
    pub plate_changes: Option<Vec<PlateChange>>,
}

/// What the lifter saw in a set, next to weight and reps. Everything can be left out.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct Observed {
    /// Reps in reserve.
    pub left: Option<u32>,
    /// With one, or below the lifter's standard, the program counts the set as missed.
    pub outcome: Option<Outcome>,
    /// Whether it was as the lifter wants it: depth, a pause.
    pub standard_met: Option<bool>,
    /// The machine, or how it was set up. At most 80 characters.
    pub setup: String,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum Outcome {
    /// Fewer reps than wanted.
    Missed,
    Failed,
    Assisted,
    /// Not the whole way.
    Partial,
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
    /// A set of the program keeps its role.
    Planned,
    /// Drops after a set that is not done.
    NotDone,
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
    // Session, second round.
    /// How long the rest after a set of this exercise is meant to be in this workout, from
    /// 1 to 3600 seconds. `None`: as long as it takes. See [`Request::SetRest`].
    Rest {
        entry: String,
        seconds: Option<u32>,
    },
    /// A set the lifter added is a warm-up, or a work set after all. A set of the program
    /// keeps its role ([`IgnoredWhy::Planned`]).
    Role {
        set: String,
        role: Role,
    },
    /// What followed a set without a rest, in place of what was said before. Nothing takes
    /// it away. The set is recorded first; at most 20.
    Drops {
        set: String,
        done: Vec<DropSet>,
    },
    /// What the lifter saw in a set, in place of what was said before.
    Observe {
        set: String,
        observed: Observed,
    },
}

/// Exercises to choose from ([`Request::Choices`]). Each is in one group only.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct Choices {
    pub group: ChoiceGroup,
    pub exercises: Vec<ExerciseCard>,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum ChoiceGroup {
    /// The same movement for the same muscles, then other movements that train the same
    /// muscle first of all; at most 8, the ones the lifter knows first.
    Similar,
    /// Done lately: at most 8, the newest first.
    Recent,
    /// All the others, by name.
    Others,
}

/// The rest since the set done last. The app counts it up until the next set is done.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct RestView {
    /// The set done last, and its exercise in the workout.
    pub set: String,
    pub entry: String,
    /// When it was done.
    pub since: f64,
    /// How long the rest is meant to be, in seconds: after a warm-up 60 at most. `None`
    /// when the exercise says nothing, and when the lifter goes straight on with the next
    /// exercise of a superset.
    pub planned: Option<u32>,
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
    /// As in [`WorkoutView`].
    pub rest: Option<RestView>,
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
    /// Whether a workout begins it with warm-up sets when the program has none. `None` for an
    /// exercise that is not loaded with plates: it never gets any.
    pub warm_ups: Option<bool>,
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

/// The video of a set, a file of the app that stays on this device.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct SetClip {
    /// New and unique.
    pub id: String,
    pub workout: String,
    pub set: String,
    /// When it was added, in milliseconds since 1970.
    pub at: f64,
    /// The name of the file: letters, digits, `-`, `_` and `.`.
    pub file: String,
    pub bytes: f64,
    pub seconds: f64,
    /// The part to play, in seconds from the start. Both or neither.
    pub from: Option<f64>,
    pub to: Option<f64>,
    /// The width of the picture by its height.
    pub aspect: f64,
    /// In the order of their moments.
    pub notes: Vec<ClipNote>,
}

/// A place in a picture: shares of its width and its height, from the top left.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct ClipPoint {
    pub x: f64,
    pub y: f64,
}

/// What was written or drawn at one moment of a video.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct ClipNote {
    /// In seconds from the start.
    pub at: f64,
    /// Empty when something is only drawn.
    pub text: String,
    /// Two make a line, three an angle at the second. None when something is only written.
    pub points: Vec<ClipPoint>,
    /// In whole degrees. The core says it; it is passed over in a request.
    pub angle: Option<f64>,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct ClipPlace {
    pub workout: String,
    pub set: String,
}

/// The part before a video in a file with videos.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct ClipHead {
    pub file: String,
    pub bytes: f64,
    /// JSON, as it is written into the file.
    pub text: String,
}

/// What became of a video of a file.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum ClipFound {
    /// Its set has no video yet.
    Fresh,
    /// It is here, or its set has another one.
    There,
    /// Its set is not on this device, or the file does not say which it is.
    NoSet,
    Unreadable,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct FoundClip {
    pub found: ClipFound,
    /// What to save when it is new. Files of 1.7 say neither how long the video is nor its
    /// shape: `seconds` and `aspect` are 0 then, and the app looks.
    pub clip: Option<SetClip>,
}
