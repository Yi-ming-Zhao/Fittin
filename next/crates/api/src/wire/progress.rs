//! Progress: maxes and records, milestones, volume, muscles and the calendar. Every number
//! says which sets or workouts it comes from.

use serde::{Deserialize, Serialize};

use super::{DoneSet, ExerciseName, Formula, MonthView, Muscle, RecordKind, WeekKind, Weight};

/// A day of the lifter's calendar.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub struct Date {
    pub year: i32,
    /// From 1 for January.
    pub month: u32,
    pub day: u32,
}

/// A set that was done, and where it is.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct SetRef {
    pub workout: String,
    pub set: String,
    /// When its workout started.
    pub at: f64,
    pub done: DoneSet,
}

/// How an estimated one-rep max was found.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq)]
pub enum EstimatedBy {
    /// The weight was lifted once: it is its own max.
    Single,
    /// The RPE chart: these reps at this RPE are this share of the max.
    Chart { reps: u32, rpe: f64, share: f64 },
    /// The set has no RPE, so it counts as one to failure.
    Formula { formula: Formula, reps: u32 },
}

/// The best estimate of one workout, and what the lifter could do for 3 and 5 reps with it,
/// by the formula of the settings. In the unit of the settings.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct StrengthPoint {
    pub set: SetRef,
    pub by: EstimatedBy,
    pub e1rm: Weight,
    pub three: Weight,
    pub five: Weight,
}

/// What the lifter can lift now, as far as the sets say.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct CurrentEstimate {
    /// The best of the last 30 days; when `recent` is false, of the 30 days up to the last
    /// workout with an estimate.
    pub best: StrengthPoint,
    /// The best of the 30 days before.
    pub before: Option<StrengthPoint>,
    /// `best` less `before`, both to the nearest half kilogram or pound as they are shown.
    pub change_30d: Option<Weight>,
    /// Workouts with an estimate in these days.
    pub sessions: u32,
    pub recent: bool,
}

/// Why an exercise does not get better.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
#[allow(clippy::large_enum_variant)]
pub enum Stall {
    /// At least 4 workouts since the best estimate, over at least 21 days, and none was
    /// better by half a kilogram.
    Stuck { best: StrengthPoint, since: StrengthPoint, sessions: u32, days: u32 },
    /// Not done for at least 42 days.
    Away { last_at: f64, days: u32 },
}

/// How an exercise goes.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct LiftProgress {
    pub exercise: ExerciseName,
    /// Workouts with a work set of it that was done, and when the last one started. A
    /// milestone lift can have none.
    pub sessions: u32,
    pub last_at: Option<f64>,
    pub estimate: Option<CurrentEstimate>,
    /// The heaviest single: the only one-rep max that was really lifted.
    pub single: Option<SetRef>,
    /// The heaviest weight for any number of reps.
    pub heaviest: Option<SetRef>,
    pub stall: Option<Stall>,
    /// The best estimate of each workout, the oldest first: of the last workouts, or of all
    /// in [`ExerciseProgress`].
    pub points: Vec<StrengthPoint>,
    /// The heaviest single of each workout that has one, the oldest first.
    pub singles: Vec<SetRef>,
}

/// Squat, bench press and deadlift together.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq)]
pub struct Total {
    /// The sum of the three as they are shown.
    pub total: Weight,
    /// The sum of their changes; for lifted singles, against the best ones 30 days ago.
    /// `None` when one of the three has nothing to compare with.
    pub change_30d: Option<Weight>,
}

/// The answer to [`super::Request::Progress`].
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct Progress {
    /// The milestone lifts (see [`super::LiftTrend`]), in their order.
    pub lifts: Vec<LiftProgress>,
    /// The other exercises that were done, the one done last first.
    pub others: Vec<LiftProgress>,
    /// From the best estimates now. `None` unless there is one for each of the three.
    pub estimated_total: Option<Total>,
    /// From the heaviest singles.
    pub lifted_total: Option<Total>,
    /// The newest three.
    pub milestones: Vec<Milestone>,
    /// How many milestones are new since the lifter last looked.
    pub unread: u32,
    pub overview: Overview,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct Overview {
    /// All finished workouts.
    pub workouts: u32,
    /// Of the last 30 days, with today.
    pub workouts_30d: u32,
    pub trained_days_30d: u32,
    pub volume_30d: Weight,
    /// Of this week, from Monday.
    pub workouts_week: u32,
    pub hard_sets_week: u32,
    pub volume_week: Weight,
    /// The exercise whose estimate went up most in 30 days.
    pub most_improved: Option<Improved>,
    /// The muscle with the most hard sets of the last 7 days, and how many.
    pub top_muscle: Option<TopMuscle>,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct Improved {
    pub exercise: ExerciseName,
    pub change_30d: Weight,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq)]
pub struct TopMuscle {
    pub muscle: Muscle,
    pub sets: f64,
}

/// A step forward of a lift: a new best estimate, or a weight that was never lifted for as
/// many reps. The first workout of an exercise only says where the lifter starts.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct Milestone {
    pub exercise: ExerciseName,
    /// The set that did it.
    pub set: SetRef,
    pub kind: RecordKind,
    /// How much better it is than what was the best before: for an estimate, of the numbers
    /// as they are shown.
    pub gain: Weight,
    /// How many days of the calendar ago.
    pub days_ago: u32,
    /// Its workout was finished after the lifter last looked at the milestones.
    pub unread: bool,
}

/// Everything about one exercise.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct ExerciseProgress {
    pub lift: LiftProgress,
    /// The set with the highest estimate of all time.
    pub best: Option<StrengthPoint>,
    /// The heaviest weight for just so many reps, 1 to 10. Those that were never done are
    /// left out.
    pub records: Vec<RepRecord>,
    /// What the lifter could do now for 1 to 10 reps, from the current estimate.
    pub rep_maxes: Vec<RepMax>,
    /// What the current estimate is with each formula. All the same when it does not come
    /// from a formula.
    pub formulas: Vec<FormulaEstimate>,
    pub milestones: Vec<Milestone>,
    /// Its workouts, the newest first.
    pub history: Vec<ExerciseDay>,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct RepRecord {
    pub reps: u32,
    pub set: SetRef,
    /// As much weight, or more, was lifted for more reps.
    pub covered: bool,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq)]
pub struct RepMax {
    pub reps: u32,
    pub weight: Weight,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq)]
pub struct FormulaEstimate {
    pub formula: Formula,
    pub e1rm: Weight,
}

/// The work sets of an exercise in one workout.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct ExerciseDay {
    pub workout: String,
    /// As in [`super::WorkoutView::title`].
    pub title: String,
    pub at: f64,
    pub sets: Vec<WorkSet>,
    /// Its best estimate, in the unit of the settings.
    pub e1rm: Option<Weight>,
    pub volume: Weight,
    /// It has a milestone.
    pub milestone: bool,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct WorkSet {
    pub set: String,
    pub done: DoneSet,
    pub timed: bool,
    /// At RPE 6 or more or with 4 reps left or fewer, or when nobody said.
    pub hard: bool,
}

/// How the weeks of [`super::Request::Volume`] are counted.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum VolumeBy {
    /// From Monday to Sunday: the last 12 weeks, from the first workout on.
    Week,
    /// The weeks of the current program that were begun, however long they took. Only its
    /// own workouts.
    PlanWeek,
}

/// The competition lift an exercise is closest to.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum LiftGroup {
    /// Every kind of squat.
    Squat,
    /// The bench press and other horizontal presses.
    Bench,
    /// The deadlift and other hinges.
    Deadlift,
    Other,
}

/// The work of a week. In the order of time; a week without a workout is all zero.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct VolumeWeek {
    /// Monday and Sunday; for a week of the program, the first and last day with a workout.
    pub first: Date,
    pub last: Date,
    pub plan: Option<PlanWeek>,
    /// It is this week, or the week the program is in.
    pub current: bool,
    /// To ask for the sets with [`super::Request::WorkSets`].
    pub workouts: Vec<String>,
    pub all: Work,
    pub squat: Work,
    pub bench: Work,
    pub deadlift: Work,
    pub other: Work,
    /// The most hard sets first.
    pub exercises: Vec<ExerciseWork>,
}

/// What sets add up to.
#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq)]
pub struct Work {
    /// Weight times reps of all work sets, in the unit of the settings.
    pub volume: Weight,
    /// Work sets at RPE 6 or more, or without an RPE.
    pub hard_sets: u32,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct PlanWeek {
    /// Counted over all blocks, from 1.
    pub number: u32,
    /// How often the whole program was done before.
    pub round: u32,
    pub kind: WeekKind,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct ExerciseWork {
    pub exercise: ExerciseName,
    pub group: LiftGroup,
    pub work: Work,
    /// How many of the workouts have it.
    pub workouts: u32,
}

/// The hard sets each muscle got in the last days.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct MuscleLoad {
    pub first: Date,
    pub last: Date,
    /// All hard sets, each counted once.
    pub hard_sets: u32,
    /// Those of exercises whose muscles nobody knows.
    pub unknown: u32,
    /// To ask for the sets with [`super::Request::WorkSets`].
    pub workouts: Vec<String>,
    /// The muscles that were trained, the most first.
    pub muscles: Vec<MuscleSets>,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct MuscleSets {
    pub muscle: Muscle,
    /// A hard set counts 1 for a muscle its exercise trains first of all, and 0.5 for one
    /// it trains too.
    pub sets: f64,
    pub sets_a_week: f64,
    /// Of the muscle with the most: 1 for that one.
    pub share: f64,
    /// The most first.
    pub exercises: Vec<MuscleExercise>,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct MuscleExercise {
    pub exercise: ExerciseName,
    /// It trains the muscle first of all.
    pub main: bool,
    pub hard_sets: u32,
    /// What they count for the muscle.
    pub sets: f64,
}

/// The answer to [`super::Request::TrainingDays`].
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct TrainingDays {
    pub today: Date,
    /// The days with a finished workout, the newest first.
    pub days: Vec<TrainedDay>,
    /// The last 8 weeks from Monday, the oldest first.
    pub weeks: Vec<TrainedWeek>,
    /// The weeks since the current program was started, the oldest first. Empty without one.
    pub plan_weeks: Vec<TrainedWeek>,
    /// As for [`super::Request::Months`].
    pub months: Vec<MonthView>,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq)]
pub struct TrainedDay {
    pub date: Date,
    pub workouts: u32,
    pub volume: Weight,
    /// Its volume as a share of the day with the most, at least 0.2: how strong its colour
    /// is.
    pub shade: f64,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq)]
pub struct TrainedWeek {
    /// Its Monday.
    pub first: Date,
    pub trained_days: u32,
    pub workouts: u32,
}
