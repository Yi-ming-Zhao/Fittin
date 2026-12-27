//! What the model can ask the app for.
//!
//! A tool reads the lifter's data, draws a chart of it, or proposes a change. A proposal
//! changes nothing: it waits until the lifter confirms it.
//!
//! Each tool has a description for the model, a JSON schema, and a type its arguments are
//! read into. A wrong argument is answered in words the model can act on.

use std::collections::BTreeMap;

use serde::Deserialize;
use serde::de::DeserializeOwned;
use serde_json::{Value, json};

/// A description of a tool, as it goes to the model.
#[derive(Debug, Clone, PartialEq)]
pub struct Tool {
    pub name: &'static str,
    pub what: &'static str,
    pub parameters: Value,
}

impl Tool {
    pub fn definition(&self) -> Value {
        json!({
            "type": "function",
            "function": {
                "name": self.name,
                "description": self.what,
                "parameters": self.parameters,
            },
        })
    }

    pub fn proposes(&self) -> bool {
        self.name.starts_with(PROPOSES)
    }
}

const PROPOSES: &str = "propose_";

/// A call the app can answer.
#[derive(Debug, Clone, PartialEq)]
pub enum Ask {
    Programs,
    Program(ProgramArgs),
    Training,
    History(HistoryArgs),
    Workout(WorkoutArgs),
    Progress(ProgressArgs),
    Exercises(ExercisesArgs),
    Settings,
    Volume(VolumeArgs),
    Body(BodyArgs),
    Chart(ProgressArgs),
    ProposeWorking(WorkingArgs),
    ProposeMax(MaxArgs),
    ProposeSkip(SkipArgs),
    ProposeCorrection(CorrectionArgs),
    ProposeWorkout(NewWorkoutArgs),
    ProposeDeleteWorkout(DeleteWorkoutArgs),
    ProposePreference(PreferenceArgs),
    ProposeNewProgram(NewProgramArgs),
    ProposeProgramChange(ProgramChangeArgs),
    ProposeDeleteProgram(DeleteProgramArgs),
    ProposeExercise(ExerciseArgs),
    ProposeDeleteExercise(DeleteExerciseArgs),
    ProposePalette(PaletteArgs),
    ProposeDeletePalette(DeletePaletteArgs),
    ProposeMeasurement(MeasurementArgs),
    ProposeDeleteMeasurement(DeleteMeasurementArgs),
}

#[derive(Deserialize, Debug, Clone, PartialEq)]
#[serde(deny_unknown_fields)]
struct Nothing {}

#[derive(Deserialize, Debug, Clone, Default, PartialEq)]
#[serde(deny_unknown_fields)]
pub struct ProgramArgs {
    pub program: Option<String>,
    pub week: Option<u32>,
}

#[derive(Deserialize, Debug, Clone, Default, PartialEq)]
#[serde(deny_unknown_fields)]
pub struct HistoryArgs {
    pub exercise: Option<String>,
    pub days: Option<u32>,
    pub limit: Option<u32>,
    pub before: Option<String>,
}

#[derive(Deserialize, Debug, Clone, PartialEq)]
#[serde(deny_unknown_fields)]
pub struct WorkoutArgs {
    pub workout: String,
}

#[derive(Deserialize, Debug, Clone, PartialEq)]
#[serde(deny_unknown_fields)]
pub struct ProgressArgs {
    pub exercise: String,
    pub weeks: Option<u32>,
}

#[derive(Deserialize, Debug, Clone, Default, PartialEq)]
#[serde(deny_unknown_fields)]
pub struct ExercisesArgs {
    pub query: Option<String>,
    pub equipment: Option<String>,
    pub muscle: Option<String>,
    pub limit: Option<u32>,
}

#[derive(Deserialize, Debug, Clone, PartialEq)]
#[serde(deny_unknown_fields)]
pub struct WorkingArgs {
    pub track: String,
    pub weight: f64,
    pub why: String,
}

#[derive(Deserialize, Debug, Clone, PartialEq)]
#[serde(deny_unknown_fields)]
pub struct MaxArgs {
    pub lift: String,
    pub weight: f64,
    pub why: String,
}

#[derive(Deserialize, Debug, Clone, PartialEq)]
#[serde(deny_unknown_fields)]
pub struct SkipArgs {
    pub day: u32,
    pub why: String,
}

#[derive(Deserialize, Debug, Clone, PartialEq)]
#[serde(deny_unknown_fields)]
pub struct CorrectionArgs {
    pub workout: String,
    pub sets: Vec<SetArgs>,
    pub why: String,
}

#[derive(Deserialize, Debug, Clone, PartialEq)]
#[serde(deny_unknown_fields)]
pub struct NewProgramArgs {
    pub name: String,
    pub about: Option<String>,
    /// It starts again after its last week.
    #[serde(default)]
    pub repeats: bool,
    #[serde(default)]
    pub maxes: Vec<MaxOfArgs>,
    #[serde(default)]
    pub working: Vec<WorkingOfArgs>,
    pub weeks: Vec<NewWeekArgs>,
    pub why: String,
}

/// A max the lifter enters, and the exercises whose percentages are of it.
#[derive(Deserialize, Debug, Clone, PartialEq)]
#[serde(deny_unknown_fields)]
pub struct MaxOfArgs {
    pub exercises: Vec<String>,
    pub kind: String,
}

/// An exercise whose working weight goes up.
#[derive(Deserialize, Debug, Clone, PartialEq)]
#[serde(deny_unknown_fields)]
pub struct WorkingOfArgs {
    pub exercise: String,
    /// Left out: the lifter enters it.
    pub start: Option<f64>,
    pub add: f64,
}

#[derive(Deserialize, Debug, Clone, PartialEq)]
#[serde(deny_unknown_fields)]
pub struct NewWeekArgs {
    pub name: Option<String>,
    pub kind: Option<WeekKindArg>,
    pub days: Vec<NewDayArgs>,
}

#[derive(Deserialize, Debug, Clone, PartialEq)]
#[serde(deny_unknown_fields)]
pub struct NewDayArgs {
    pub name: String,
    /// An exercise and its sets on each line.
    pub text: String,
}

#[derive(Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
#[serde(rename_all = "snake_case")]
pub enum WeekKindArg {
    Normal,
    Deload,
    Taper,
    Test,
}

#[derive(Deserialize, Debug, Clone, PartialEq)]
#[serde(deny_unknown_fields)]
pub struct ProgramChangeArgs {
    /// Left out: the program that is run.
    pub program: Option<String>,
    pub name: Option<String>,
    #[serde(default)]
    pub edits: Vec<EditArgs>,
    pub why: String,
}

#[derive(Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
#[serde(rename_all = "snake_case")]
pub enum EditKind {
    SetDay,
    AddDay,
    RemoveDay,
    SwapExercise,
    AddWeek,
    RemoveWeek,
}

/// One step of a change. Which fields it needs depends on what it does.
#[derive(Deserialize, Debug, Clone, PartialEq)]
#[serde(deny_unknown_fields)]
pub struct EditArgs {
    #[serde(rename = "do")]
    pub kind: EditKind,
    /// Empty: all of them.
    #[serde(default)]
    pub weeks: Vec<u32>,
    pub day: Option<u32>,
    pub text: Option<String>,
    pub name: Option<String>,
    pub exercise: Option<String>,
    pub with: Option<String>,
    pub after: Option<u32>,
    pub copy_of: Option<u32>,
    pub week_kind: Option<WeekKindArg>,
    pub load_percent: Option<f64>,
    pub most_sets: Option<u32>,
}

#[derive(Deserialize, Debug, Clone, PartialEq)]
#[serde(deny_unknown_fields)]
pub struct DeleteProgramArgs {
    pub program: String,
    pub why: String,
}

#[derive(Deserialize, Debug, Clone, PartialEq)]
#[serde(deny_unknown_fields)]
pub struct ExerciseArgs {
    /// One of the lifter's own to change. Left out: a new one.
    pub exercise: Option<String>,
    /// The one a new one is made from.
    pub like: Option<String>,
    pub name: Option<String>,
    pub name_zh: Option<String>,
    pub primary: Option<Vec<String>>,
    pub secondary: Option<Vec<String>>,
    pub why: String,
}

#[derive(Deserialize, Debug, Clone, PartialEq)]
#[serde(deny_unknown_fields)]
pub struct DeleteExerciseArgs {
    pub exercise: String,
    pub why: String,
}

#[derive(Deserialize, Debug, Clone, PartialEq)]
#[serde(deny_unknown_fields)]
pub struct PaletteArgs {
    /// One of the lifter's own to change. Left out: a new one.
    pub palette: Option<String>,
    pub name: Option<String>,
    pub dark: Option<bool>,
    /// The palette of the app whose fonts and shapes it has.
    pub like: Option<String>,
    /// The part and its colour.
    #[serde(default)]
    pub colors: BTreeMap<String, String>,
    pub why: String,
}

#[derive(Deserialize, Debug, Clone, PartialEq)]
#[serde(deny_unknown_fields)]
pub struct DeletePaletteArgs {
    pub palette: String,
    pub why: String,
}

#[derive(Deserialize, Debug, Clone, Default, PartialEq)]
#[serde(deny_unknown_fields)]
pub struct VolumeArgs {
    pub weeks: Option<u32>,
}

#[derive(Deserialize, Debug, Clone, Default, PartialEq)]
#[serde(deny_unknown_fields)]
pub struct BodyArgs {
    pub days: Option<u32>,
}

/// What was measured. What is not given to one that is changed stays as it is.
#[derive(Deserialize, Debug, Clone, PartialEq)]
#[serde(deny_unknown_fields)]
pub struct MeasurementArgs {
    /// The one to change. Left out: a new one.
    pub measurement: Option<String>,
    pub date: Option<String>,
    pub time: Option<String>,
    pub weight: Option<f64>,
    pub body_fat: Option<f64>,
    pub waist: Option<f64>,
    pub note: Option<String>,
    pub why: String,
}

#[derive(Deserialize, Debug, Clone, PartialEq)]
#[serde(deny_unknown_fields)]
pub struct DeleteMeasurementArgs {
    pub measurement: String,
    pub why: String,
}

/// A set as it was really done. What is not given stays as it is logged.
#[derive(Deserialize, Debug, Clone, PartialEq)]
#[serde(deny_unknown_fields)]
pub struct SetArgs {
    pub set: String,
    pub weight: Option<f64>,
    pub reps: Option<u32>,
    pub rpe: Option<f64>,
    #[serde(default)]
    pub not_done: bool,
}

#[derive(Deserialize, Debug, Clone, PartialEq)]
#[serde(deny_unknown_fields)]
pub struct NewWorkoutArgs {
    pub date: String,
    pub time: Option<String>,
    pub minutes: Option<u32>,
    pub note: Option<String>,
    pub exercises: Vec<NewEntryArgs>,
    pub why: String,
}

#[derive(Deserialize, Debug, Clone, PartialEq)]
#[serde(deny_unknown_fields)]
pub struct NewEntryArgs {
    pub exercise: String,
    pub sets: Vec<NewSetArgs>,
}

#[derive(Deserialize, Debug, Clone, PartialEq)]
#[serde(deny_unknown_fields)]
pub struct NewSetArgs {
    pub weight: Option<f64>,
    pub reps: u32,
    pub rpe: Option<f64>,
    #[serde(default)]
    pub warm_up: bool,
}

#[derive(Deserialize, Debug, Clone, PartialEq)]
#[serde(deny_unknown_fields)]
pub struct DeleteWorkoutArgs {
    pub workout: String,
    pub why: String,
}

#[derive(Deserialize, Debug, Clone, PartialEq)]
#[serde(deny_unknown_fields)]
pub struct PreferenceArgs {
    pub text: String,
}

/// The most sets of a correction, exercises of a new workout, and sets of one of them.
pub const MOST_SETS: usize = 40;
pub const MOST_ENTRIES: usize = 20;
/// Changes to a program in one proposal, and weeks of a new program.
pub const MOST_EDITS: usize = 40;
pub const MOST_NEW_WEEKS: usize = 24;

const DAY_TEXT: &str = "Every exercise on a line of its own with its sets: `Squat: wu 1x5 50%, \
    4x3 85%`. Sets x reps; reps can be 5, 8-12, 5+ (as many as possible, at least 5) or 30s. \
    After it the load: 85% of the lift's max, w the working weight, 60%w a share of it, -10% \
    less than today's top set, -10%/-12% the same but 12% after a top set of RPE 9 or more, \
    100kg, or nothing when the lifter chooses. @8 is an RPE, wu a \
    warm-up. Only exercises from find_exercises. A line without sets keeps the ones of its \
    progression.";
/// The most weeks a trend goes back.
pub const MOST_WEEKS: u32 = 104;

/// Reads a call. The answer to a wrong one says what is wrong with it.
pub fn read(tool: &str, arguments: &str) -> Result<Ask, String> {
    fn args<T: DeserializeOwned>(arguments: &str) -> Result<T, String> {
        // Without arguments some models write nothing at all.
        let arguments = if arguments.trim().is_empty() { "{}" } else { arguments };
        serde_json::from_str(arguments).map_err(|error| format!("wrong arguments: {error}"))
    }
    Ok(match tool {
        "list_programs" => args::<Nothing>(arguments).map(|_| Ask::Programs)?,
        "get_program" => Ask::Program(args(arguments)?),
        "get_training" => args::<Nothing>(arguments).map(|_| Ask::Training)?,
        "get_history" => Ask::History(args(arguments)?),
        "get_workout" => Ask::Workout(args(arguments)?),
        "get_progress" => Ask::Progress(args(arguments)?),
        "find_exercises" => Ask::Exercises(args(arguments)?),
        "get_settings" => args::<Nothing>(arguments).map(|_| Ask::Settings)?,
        "show_chart" => Ask::Chart(args(arguments)?),
        "propose_working_weight" => Ask::ProposeWorking(args(arguments)?),
        "propose_max" => Ask::ProposeMax(args(arguments)?),
        "propose_skip_day" => Ask::ProposeSkip(args(arguments)?),
        "propose_correction" => Ask::ProposeCorrection(args(arguments)?),
        "propose_workout" => Ask::ProposeWorkout(args(arguments)?),
        "propose_delete_workout" => Ask::ProposeDeleteWorkout(args(arguments)?),
        "propose_preference" => Ask::ProposePreference(args(arguments)?),
        "propose_new_program" => Ask::ProposeNewProgram(args(arguments)?),
        "propose_program_change" => Ask::ProposeProgramChange(args(arguments)?),
        "propose_delete_program" => Ask::ProposeDeleteProgram(args(arguments)?),
        "propose_exercise" => Ask::ProposeExercise(args(arguments)?),
        "propose_delete_exercise" => Ask::ProposeDeleteExercise(args(arguments)?),
        "propose_palette" => Ask::ProposePalette(args(arguments)?),
        "propose_delete_palette" => Ask::ProposeDeletePalette(args(arguments)?),
        "get_volume" => Ask::Volume(args(arguments)?),
        "get_body" => Ask::Body(args(arguments)?),
        "propose_measurement" => Ask::ProposeMeasurement(args(arguments)?),
        "propose_delete_measurement" => Ask::ProposeDeleteMeasurement(args(arguments)?),
        _ => return Err(format!("there is no tool {tool}")),
    })
}

fn week_kinds() -> Value {
    json!({ "type": "string", "enum": ["normal", "deload", "taper", "test"] })
}

fn muscle() -> Value {
    json!({
        "type": "string",
        "enum": ["chest", "anterior_deltoids", "lateral_deltoids", "rear_deltoids", "triceps",
                 "biceps", "forearms", "lats", "upper_back", "lower_back", "core", "glutes",
                 "quadriceps", "hamstrings", "calves", "adductors", "rotator_cuff",
                 "hip_flexors", "tibialis_anterior"],
    })
}

fn object(properties: Value, required: &[&str]) -> Value {
    json!({
        "type": "object",
        "properties": properties,
        "required": required,
        "additionalProperties": false,
    })
}

fn text(what: &str) -> Value {
    json!({ "type": "string", "description": what })
}

fn whole_number(least: u32, most: u32, what: &str) -> Value {
    json!({ "type": "integer", "minimum": least, "maximum": most, "description": what })
}

fn number(what: &str) -> Value {
    json!({ "type": "number", "minimum": 0, "description": what })
}

fn why() -> Value {
    text(
        "One short sentence for the lifter, in their language: why this change. Name the \
          numbers it rests on.",
    )
}

fn rpe() -> Value {
    json!({
        "type": "number", "minimum": 1, "maximum": 10,
        "description": "In halves. Only when the lifter said it.",
    })
}

fn tool(name: &'static str, what: &'static str, parameters: Value) -> Tool {
    Tool { name, what, parameters }
}

/// Which tools are offered besides those that always are.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Offered {
    /// The lifter lets the assistant keep preferences.
    pub preferences: bool,
    /// Making and changing programs, exercises and palettes. Their descriptions are long.
    pub own: bool,
}

impl Offered {
    pub const ALL: Self = Self { preferences: true, own: true };
}

/// How much a model has to read at once to be offered [`Offered::own`].
pub const OWN_NEEDS: u32 = 16_384;

pub fn all(offered: Offered) -> Vec<Tool> {
    let nothing = || object(json!({}), &[]);
    let mut tools = vec![
        tool(
            "get_training",
            "The program the lifter runs now: the week, its days with every planned set and \
             weight, the working weights (with the track ids to change them), the maxes (with \
             the lift ids), and open questions. Start here for questions about the plan or the \
             next workout.",
            nothing(),
        ),
        tool("list_programs", "All programs, the lifter's own and the built-in ones.", nothing()),
        tool(
            "get_program",
            "One week of a program as it is written, and how its weights move.",
            object(
                json!({
                    "program": text("An id from list_programs. Left out: the current program."),
                    "week": whole_number(1, 520, "Counted over the whole program, from 1. Left \
                        out: the current week, or the first."),
                }),
                &[],
            ),
        ),
        tool(
            "get_history",
            "Finished workouts, the newest first: date, sets, volume, estimated one-rep maxes.",
            object(
                json!({
                    "exercise": text("Only workouts with this exercise: an id or a name."),
                    "days": whole_number(1, 3650, "Only the last days, with today."),
                    "limit": whole_number(1, 30, "How many. Left out: 10."),
                    "before": text("The `next` of the page before, for older ones."),
                }),
                &[],
            ),
        ),
        tool(
            "get_workout",
            "One workout set by set, with the ids needed to correct it.",
            object(json!({ "workout": text("An id from get_history.") }), &["workout"]),
        ),
        tool(
            "get_progress",
            "How an exercise goes: the best estimated one-rep max of each week, the change over \
             the time asked for, and the heaviest set for each number of reps.",
            object(
                json!({
                    "exercise": text("An id or a name."),
                    "weeks": whole_number(2, MOST_WEEKS, "How far back. Left out: 12."),
                }),
                &["exercise"],
            ),
        ),
        tool(
            "get_volume",
            "The hard sets and the volume of each week, by lift, and the hard sets a week of \
             each muscle. For how much is done, and whether it is even.",
            object(json!({ "weeks": whole_number(1, 12, "Left out: 4.") }), &[]),
        ),
        tool(
            "get_body",
            "Body weight, body fat and waist: the newest, the trend, and each measurement.",
            object(json!({ "days": whole_number(1, 3650, "Left out: 90.") }), &[]),
        ),
        tool(
            "show_chart",
            "Draws the estimated one-rep max of an exercise over time in the conversation, from \
             the lifter's log. Use it when a trend is asked for. Say in a sentence what it \
             shows; do not list its numbers again.",
            object(
                json!({
                    "exercise": text("An id or a name."),
                    "weeks": whole_number(2, MOST_WEEKS, "How far back. Left out: 12."),
                }),
                &["exercise"],
            ),
        ),
        tool(
            "find_exercises",
            "The exercise library with the lifter's own exercises.",
            object(
                json!({
                    "query": text("Words in the name, English or Chinese."),
                    "equipment": json!({
                        "type": "string",
                        "enum": ["barbell", "dumbbell", "kettlebell", "cable", "machine",
                                 "bodyweight", "band", "mixed"],
                    }),
                    "muscle": muscle(),
                    "limit": whole_number(1, 40, "How many. Left out: 15."),
                }),
                &[],
            ),
        ),
        tool(
            "get_settings",
            "The unit, the formula for estimates, the language, the bars and plates of the gym, \
             and the colours of the app.",
            nothing(),
        ),
        tool(
            "propose_working_weight",
            "Proposes another working weight for a track of the current program. The program \
             goes on from it.",
            object(
                json!({
                    "track": text("The track id from get_training."),
                    "weight": number("In the lifter's unit."),
                    "why": why(),
                }),
                &["track", "weight", "why"],
            ),
        ),
        tool(
            "propose_max",
            "Proposes another max for a lift of the current program. Every weight that is a \
             share of it moves.",
            object(
                json!({
                    "lift": text("The lift id from get_training."),
                    "weight": number("In the lifter's unit. The kind of max is the one \
                                      get_training names."),
                    "why": why(),
                }),
                &["lift", "weight", "why"],
            ),
        ),
        tool(
            "propose_skip_day",
            "Proposes to leave out a day of the current week. No weight changes.",
            object(
                json!({
                    "day": whole_number(1, 14, "The number of the day from get_training."),
                    "why": why(),
                }),
                &["day", "why"],
            ),
        ),
        tool(
            "propose_correction",
            "Proposes to correct sets of a workout that were logged wrong. Only what the lifter \
             says was wrong.",
            object(
                json!({
                    "workout": text("An id from get_history."),
                    "sets": {
                        "type": "array", "minItems": 1, "maxItems": MOST_SETS,
                        "items": object(
                            json!({
                                "set": text("The set id from get_workout."),
                                "weight": number("In the lifter's unit."),
                                "reps": whole_number(0, 1000, "Seconds for a timed set."),
                                "rpe": rpe(),
                                "not_done": { "type": "boolean",
                                    "description": "The set was not done after all." },
                            }),
                            &["set"],
                        ),
                    },
                    "why": why(),
                }),
                &["workout", "sets", "why"],
            ),
        ),
        tool(
            "propose_workout",
            "Proposes to add a workout the lifter did and did not log. It moves no program.",
            object(
                json!({
                    "date": text("The day, as 2026-12-31."),
                    "time": text("When it started, as 18:30. Left out: noon."),
                    "minutes": whole_number(1, 600, "How long it took, if the lifter said it."),
                    "note": text("A note of the lifter."),
                    "exercises": {
                        "type": "array", "minItems": 1, "maxItems": MOST_ENTRIES,
                        "items": object(
                            json!({
                                "exercise": text("An id or a name from find_exercises."),
                                "sets": {
                                    "type": "array", "minItems": 1, "maxItems": MOST_SETS,
                                    "items": object(
                                        json!({
                                            "weight": number("In the lifter's unit. Left out: \
                                                              bodyweight."),
                                            "reps": whole_number(1, 1000, "Reps done."),
                                            "rpe": rpe(),
                                            "warm_up": { "type": "boolean" },
                                        }),
                                        &["reps"],
                                    ),
                                },
                            }),
                            &["exercise", "sets"],
                        ),
                    },
                    "why": why(),
                }),
                &["date", "exercises", "why"],
            ),
        ),
        tool(
            "propose_delete_workout",
            "Proposes to delete a workout. It can be brought back for 30 days.",
            object(
                json!({ "workout": text("An id from get_history."), "why": why() }),
                &["workout", "why"],
            ),
        ),
        tool(
            "propose_measurement",
            "Proposes to write down a body weight, body fat or waist the lifter told, or to \
             correct one. Only their own numbers.",
            object(
                json!({
                    "measurement": text("An id from get_body, to correct it. Left out: a new \
                                         one, which needs a date."),
                    "date": text("The day, as 2026-12-31."),
                    "time": text("As 07:30. Left out: noon."),
                    "weight": number("In the unit of get_body."),
                    "body_fat": number("In percent."),
                    "waist": number("In the unit of get_body."),
                    "note": text("A note of the lifter."),
                    "why": why(),
                }),
                &["why"],
            ),
        ),
        tool(
            "propose_delete_measurement",
            "Proposes to delete a measurement of the body.",
            object(
                json!({ "measurement": text("An id from get_body."), "why": why() }),
                &["measurement", "why"],
            ),
        ),
        tool(
            "propose_program_change",
            "Proposes changes to a program: its days as text, whole weeks, an exercise for \
             another. The program that is run now, and a built-in one, stay as they are and the \
             change is saved as a new program of the lifter. Read the weeks with get_program \
             first. For a deload week: add_week with week_kind deload, load_percent 85 to 90 and \
             most_sets 2 or 3.",
            object(
                json!({
                    "program": text("An id from list_programs. Left out: the current program."),
                    "name": text("Another name for it."),
                    "edits": {
                        "type": "array", "maxItems": MOST_EDITS,
                        "description": "Done in this order. Weeks are counted over the whole \
                                        program, from 1, as they are at that step.",
                        "items": object(
                            json!({
                                "do": { "type": "string",
                                    "enum": ["set_day", "add_day", "remove_day", "swap_exercise",
                                             "add_week", "remove_week"] },
                                "weeks": { "type": "array", "items": { "type": "integer" },
                                    "description": "In which weeks. Left out: in all." },
                                "day": whole_number(1, 14, "Which day of the week."),
                                "text": text(DAY_TEXT),
                                "name": text("The name of the day or the week."),
                                "exercise": text("swap_exercise: this one, an id or a name."),
                                "with": text("swap_exercise: becomes this one."),
                                "after": whole_number(0, 520, "add_week: after this week."),
                                "copy_of": whole_number(1, 520, "add_week: like this week."),
                                "week_kind": week_kinds(),
                                "load_percent": number("add_week: this share of the weights of \
                                                        the week it is like, 100 for the same."),
                                "most_sets": whole_number(1, 20, "add_week: no more sets than \
                                                                  this in a group."),
                            }),
                            &["do"],
                        ),
                    },
                    "why": why(),
                }),
                &["why"],
            ),
        ),
        tool(
            "propose_new_program",
            "Proposes a program made for the lifter. Look at list_programs first: a built-in one \
             with a change is often better. It is saved, not started.",
            object(
                json!({
                    "name": text("Short."),
                    "about": text("What it is for, in one or two sentences."),
                    "repeats": { "type": "boolean",
                        "description": "It starts again after its last week. Otherwise it ends." },
                    "maxes": {
                        "type": "array",
                        "description": "For sets with a percentage: which max it is of. The \
                                        lifter enters it when the program starts.",
                        "items": object(
                            json!({
                                "exercises": { "type": "array", "minItems": 1,
                                    "items": { "type": "string" },
                                    "description": "The lift itself first, then others whose \
                                                    percentages are of its max." },
                                "kind": { "type": "string",
                                    "enum": ["one_rep_max", "training_max"] },
                            }),
                            &["exercises", "kind"],
                        ),
                    },
                    "working": {
                        "type": "array",
                        "description": "For sets with w: an exercise whose working weight goes \
                                        up after every session with all sets done.",
                        "items": object(
                            json!({
                                "exercise": text("An id or a name."),
                                "start": number("Left out: the lifter enters it."),
                                "add": number("In the lifter's unit."),
                            }),
                            &["exercise", "add"],
                        ),
                    },
                    "weeks": {
                        "type": "array", "minItems": 1, "maxItems": MOST_NEW_WEEKS,
                        "items": object(
                            json!({
                                "name": text("May be left out."),
                                "kind": week_kinds(),
                                "days": {
                                    "type": "array", "minItems": 1, "maxItems": 7,
                                    "items": object(
                                        json!({ "name": text("Short."), "text": text(DAY_TEXT) }),
                                        &["name", "text"],
                                    ),
                                },
                            }),
                            &["days"],
                        ),
                    },
                    "why": why(),
                }),
                &["name", "weeks", "why"],
            ),
        ),
        tool(
            "propose_delete_program",
            "Proposes to delete one of the lifter's own programs that is not run now. Workouts \
             done with it stay.",
            object(
                json!({ "program": text("An id from list_programs."), "why": why() }),
                &["program", "why"],
            ),
        ),
        tool(
            "propose_exercise",
            "Proposes an exercise of the lifter's own, or a change to one. Look with \
             find_exercises first: most are there.",
            object(
                json!({
                    "exercise": text("The id of one of the lifter's own, to change it. Left \
                                      out: a new one."),
                    "like": text("For a new one: the id of the nearest exercise with the same \
                                  equipment. What is not given here is as there."),
                    "name": text("Its name, in English when there is one."),
                    "name_zh": text("Its name in Chinese."),
                    "primary": { "type": "array", "items": muscle(),
                        "description": "What it trains first of all." },
                    "secondary": { "type": "array", "items": muscle(),
                        "description": "What it trains too." },
                    "why": why(),
                }),
                &["why"],
            ),
        ),
        tool(
            "propose_delete_exercise",
            "Proposes to delete one of the lifter's own exercises. Workouts and programs keep it.",
            object(
                json!({ "exercise": text("The id of one of the lifter's own."), "why": why() }),
                &["exercise", "why"],
            ),
        ),
        tool(
            "propose_palette",
            "Proposes colours for the app, or a change to a palette of the lifter's own. When it \
             is confirmed the app has them on. Text needs a contrast of 4.5, the other colours \
             one of 3 on the surface; no cyan and no teal.",
            object(
                json!({
                    "palette": text("The id of one of the lifter's own from get_settings, to \
                                     change it. Left out: a new one, which needs a name and \
                                     every colour."),
                    "name": text("Short."),
                    "dark": { "type": "boolean", "description": "Light text on dark ground." },
                    "like": text("The palette of the app whose fonts and shapes it has. Left \
                                  out: obsidianBrass."),
                    "colors": object(
                        json!({
                            "background": text("As #1A2B3C, like all of them."),
                            "surface": text("Cards, a little lighter than the background."),
                            "foreground": text("Text."),
                            "muted_foreground": text("Less important text."),
                            "accent": text("Buttons and what is chosen."),
                            "accent_ink": text("Text on the accent."),
                            "strength": text("Lifting in charts."),
                            "cardio": text("Cardio in charts, far from strength."),
                            "success": text("Done."),
                            "warning": text("Look here."),
                            "danger": text("Wrong, or deletes something."),
                        }),
                        &[],
                    ),
                    "why": why(),
                }),
                &["why"],
            ),
        ),
        tool(
            "propose_delete_palette",
            "Proposes to delete one of the lifter's own palettes.",
            object(
                json!({ "palette": text("An id from get_settings."), "why": why() }),
                &["palette", "why"],
            ),
        ),
    ];
    if !offered.own {
        let own = ["program", "exercise", "palette"];
        tools.retain(|tool| !(tool.proposes() && own.iter().any(|it| tool.name.contains(it))));
    }
    if offered.preferences {
        tools.push(tool(
            "propose_preference",
            "Proposes to remember something the lifter said about how they want to train: days, \
             time, equipment, exercises they like or avoid. Never health, body or feelings.",
            object(
                json!({ "text": text("One short sentence in the lifter's own words.") }),
                &["text"],
            ),
        ));
    }
    tools
}
