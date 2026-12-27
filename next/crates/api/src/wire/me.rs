//! What the tab "Me" shows and changes: settings, palettes, gyms, what an exercise was used
//! for, and the lifter's data as a whole.

use serde::{Deserialize, Serialize};

use super::{DoneSet, ExerciseName, Plates, Weight};

/// How the sets of a workout are logged.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum LoggingMode {
    /// One set at a time, on a card that is swiped away.
    Cards,
    /// All sets of an exercise in a list.
    List,
}

// ---- Palettes ----

/// A palette the lifter made.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct Palette {
    /// The app makes it: `user-palette:` and something unique, as in 1.x.
    pub id: String,
    pub name: String,
    /// The palette of the app whose fonts and shapes it has.
    pub base: String,
    pub dark: bool,
    /// One for every [`PalettePart`].
    pub colors: Vec<PaletteColor>,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct PaletteColor {
    pub part: PalettePart,
    /// `#RRGGBB`.
    pub color: String,
}

/// What a colour is for. The app mixes its other colours from these.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum PalettePart {
    Background,
    /// Cards and sheets.
    Surface,
    Foreground,
    MutedForeground,
    Accent,
    /// Text on the accent.
    AccentInk,
    Strength,
    Cardio,
    Success,
    Warning,
    Danger,
}

/// One thing that must be true of a palette, and whether it is.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct PaletteCheck {
    pub rule: PaletteRule,
    /// For [`PaletteRule::Readable`] the contrast, from 1 to 21.
    pub found: f64,
    /// The least that `found` must be.
    pub needed: f64,
    pub passes: bool,
    /// The nearest colour that would pass.
    pub fix: Option<PaletteColor>,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum PaletteRule {
    /// It has a name of at most 48 characters.
    Name,
    /// `text` can be read on `on`.
    Readable { text: PalettePart, on: PalettePart },
    /// Strength and cardio are told apart in charts.
    Apart,
    /// The colour is neither cyan nor teal. Only there when it is.
    Hue { part: PalettePart },
}

// ---- Gyms ----

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct GymView {
    pub id: String,
    /// Weights are rounded to what can be loaded here.
    pub active: bool,
    /// The lifter saved it. Otherwise it is the usual gym of the lifter's unit, which is
    /// there until one is saved.
    pub saved: bool,
    pub form: GymForm,
}

/// What a gym has.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct GymForm {
    pub name: String,
    /// The weight of one collar, or 0 when they are not counted. Its unit is the one the
    /// lifter counts in here.
    pub collar_each: Weight,
    pub bars: Vec<BarForm>,
    /// The id of the bar for every barbell lift that has no other one.
    pub main_bar: Option<String>,
    /// Shared by all bars. Kept heaviest first, and without those there are none of.
    pub plates: Vec<PlatePairs>,
    /// The weight of one dumbbell. None: dumbbell lifts go by the step of the exercise.
    pub dumbbells: Vec<WeightRow>,
    pub kettlebells: Vec<WeightRow>,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct BarForm {
    /// Unique in the gym. The app makes it.
    pub id: String,
    pub name: String,
    pub weight: Weight,
    /// When its collars are not those of the gym.
    pub collar_each: Option<Weight>,
    /// The lifts this bar is taken for. A lift goes with the first bar that names it.
    pub exercises: Vec<ExerciseName>,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq)]
pub struct PlatePairs {
    pub plate: Weight,
    pub pairs: u32,
}

/// `first`, `first + step`, … `last`.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq)]
pub struct WeightRow {
    pub first: Weight,
    pub last: Weight,
    pub step: Weight,
}

/// Why a gym cannot be saved.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum GymProblem {
    /// It has no name, or one of more than 80 characters.
    Name,
    /// The same about a bar.
    BarName,
    /// A plate weighs nothing, or is there twice.
    Plates,
    /// A row does not go up from its first weight in its own unit.
    Dumbbells,
    Kettlebells,
    /// More bars, plates or dumbbells than any gym has.
    TooMany,
}

/// A weight as a gym makes it.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct GymSample {
    pub weight: Weight,
    /// Nothing without a bar.
    pub plates: Option<Plates>,
    /// The next weight up is this much heavier. `None` at the heaviest.
    pub step: Option<Weight>,
    pub heaviest: Weight,
}

/// A weight in the other unit, and what a usual bar of that unit can make of it.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct Converted {
    /// To a tenth.
    pub weight: Weight,
    /// The nearest weight on a bar of 20 kg or 45 lb with the usual plates.
    pub loaded: Weight,
    pub plates: Plates,
    /// `loaded` in the unit that was asked about, to a tenth.
    pub back: Weight,
}

// ---- The use of an exercise ----

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct ExerciseUse {
    /// Finished workouts with a set of it.
    pub workouts: u32,
    pub last: Option<LastUse>,
    /// The programs that have it: the current one first.
    pub programs: Vec<ProgramUse>,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct LastUse {
    /// The id of the workout.
    pub workout: String,
    pub title: String,
    pub at: f64,
    /// The work sets.
    pub sets: Vec<DoneSet>,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct ProgramUse {
    pub id: String,
    pub name: String,
    pub active: bool,
    /// The names of its days with the exercise, each once.
    pub days: Vec<String>,
}

// ---- All data ----

/// How much there is.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq)]
pub struct DataView {
    /// Finished workouts, without those put away.
    pub workouts: u32,
    /// Sets done in them.
    pub sets: u32,
    /// When the oldest of them started.
    pub first_at: Option<f64>,
    /// Exercises the lifter made.
    pub exercises: u32,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq)]
pub struct BackupContents {
    pub workouts: u32,
    /// When the newest of them started.
    pub newest_at: Option<f64>,
    /// Finished workouts of today's data that started after that: they are not in it.
    pub missing: u32,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum ExportFormat {
    /// Everything, as it is stored.
    Json,
    /// A table of every set that was done, for a spreadsheet.
    Csv,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct ExportFile {
    pub name: String,
    /// As UTF-8, without a byte order mark: Dart drops one when it reads a string.
    pub text: String,
}

/// How the data of a file comes in.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum TakeHow {
    /// What is not here yet is added. What is here stays as it is, and so do the settings.
    Add,
    /// It takes the place of everything here.
    Replace,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub struct FileCount {
    pub all: u32,
    /// Those that [`TakeHow::Add`] would add: the others are here, or were deleted here.
    pub added: u32,
}

/// What is in a file with everything.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct FileContents {
    pub exported_at: f64,
    /// Finished workouts, without those put away.
    pub workouts: FileCount,
    /// Sets done in them.
    pub sets: u32,
    /// When the oldest and the newest of them started.
    pub first_at: Option<f64>,
    pub last_at: Option<f64>,
    /// Those the lifter made, of these and the next.
    pub programs: FileCount,
    pub exercises: FileCount,
    pub gyms: FileCount,
    pub palettes: FileCount,
    /// Body weight and the like; without the photos, which are not in the file.
    pub measurements: FileCount,
    pub cardio: FileCount,
    /// Finished workouts of today's data that are not in the file.
    pub missing: u32,
    /// There is nothing here yet that could be lost.
    pub nothing_here: bool,
}

/// Why a file cannot be read back in.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq, Eq)]
pub enum FileProblem {
    /// Something else than a file with everything.
    NotOurs,
    /// A newer app made it.
    Newer,
    /// It is not whole.
    Damaged { detail: String },
}
