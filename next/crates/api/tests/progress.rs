//! The pages of the PR tab: maxes and records, milestones, volume, muscles, the calendar.

mod common;

use common::*;
use fittin_api::Core;
use fittin_api::wire::{
    Change, Date, DoneSet, EstimatedBy, ExerciseDay, ExerciseName, ExerciseProgress, Formula,
    LiftGroup, LiftProgress, Milestone, Muscle, MuscleLoad, NewRecord, Progress, RecordKind,
    Request, Response, Role, Stall, TrainedWeek, TrainingDays, VolumeBy, VolumeWeek, WeekKind,
    Weight, WeightUnit,
};

const TOKYO: i32 = 540;

/// A work set: the weight in kilograms, the reps, and the RPE.
type Set = (f64, u32, Option<f64>);

/// A finished workout of the lifter's own, `days` ago, with these exercises. The sets are
/// `x1s1`, `x1s2`, ..., `x2s1`.
fn did(core: &mut Core, id: &str, days: f64, exercises: &[(&str, &[Set])]) {
    start_workout(core, id, None);
    let mut changes = Vec::new();
    for (at, (exercise, sets)) in exercises.iter().enumerate() {
        let entry = format!("x{}", at + 1);
        changes.push(Change::AddEntry {
            entry: entry.clone(),
            after: (at > 0).then(|| format!("x{at}")),
            exercise: ExerciseName { id: exercise.to_string(), name: exercise.to_string() },
        });
        for (number, &(weight, reps, rpe)) in sets.iter().enumerate() {
            let set = format!("{entry}s{}", number + 1);
            changes.push(Change::AddSet {
                entry: entry.clone(),
                set: set.clone(),
                after: (number > 0).then(|| format!("{entry}s{number}")),
                role: Role::Work,
                weight: None,
                reps: None,
            });
            let weight = (weight > 0.0).then(|| kg(weight));
            changes.push(Change::Record { set, done: DoneSet { weight, reps, rpe } });
        }
    }
    changes.push(Change::StartedAt { at: clock() - days * DAY });
    changes.push(Change::Finish);
    assert_eq!(send(core, id, "made", changes).ignored, []);
}

fn one(exercise: &str, weight: f64, reps: u32) -> (&str, [Set; 1]) {
    (exercise, [(weight, reps, None)])
}

/// Workouts of one set each: the id, how many days ago, the exercise, the weight, the reps.
fn did_each(core: &mut Core, all: &[(&str, f64, &str, f64, u32)]) {
    for &(id, days, exercise, weight, reps) in all {
        let (exercise, sets) = one(exercise, weight, reps);
        did(core, id, days, &[(exercise, &sets)]);
    }
}

fn progress(core: &mut Core) -> Progress {
    match core.answer(Request::Progress { offset_minutes: 0 }) {
        Response::Progress(progress) => progress,
        other => panic!("{other:?}"),
    }
}

fn exercise(core: &mut Core, id: &str) -> ExerciseProgress {
    match core.answer(Request::ExerciseProgress { exercise: id.into(), offset_minutes: 0 }) {
        Response::ExerciseProgress(progress) => progress,
        other => panic!("{other:?}"),
    }
}

fn feed(core: &mut Core, request: Request) -> Vec<Milestone> {
    match core.answer(request) {
        Response::MilestoneFeed(milestones) => milestones,
        other => panic!("{other:?}"),
    }
}

fn milestones(core: &mut Core) -> Vec<Milestone> {
    feed(core, Request::MilestoneFeed { offset_minutes: 0 })
}

fn volume(core: &mut Core, by: VolumeBy, offset_minutes: i32) -> Vec<VolumeWeek> {
    match core.answer(Request::Volume { by, offset_minutes }) {
        Response::Volume(weeks) => weeks,
        other => panic!("{other:?}"),
    }
}

fn muscles(core: &mut Core, days: u32) -> MuscleLoad {
    match core.answer(Request::MuscleLoad { days, offset_minutes: 0 }) {
        Response::MuscleLoad(load) => load,
        other => panic!("{other:?}"),
    }
}

fn work_sets(core: &mut Core, exercise: &str, workouts: &[String]) -> Vec<ExerciseDay> {
    let request = Request::WorkSets { exercise: exercise.into(), workouts: workouts.to_vec() };
    match core.answer(request) {
        Response::WorkSets(days) => days,
        other => panic!("{other:?}"),
    }
}

fn training_days(core: &mut Core, offset_minutes: i32) -> TrainingDays {
    match core.answer(Request::TrainingDays { offset_minutes }) {
        Response::TrainingDays(days) => days,
        other => panic!("{other:?}"),
    }
}

fn ids(lifts: &[LiftProgress]) -> Vec<&str> {
    lifts.iter().map(|lift| lift.exercise.id.as_str()).collect()
}

fn date(year: i32, month: u32, day: u32) -> Date {
    Date { year, month, day }
}

#[test]
fn the_first_page_of_a_new_lifter_makes_nothing_up() {
    let mut core = core();
    let page = progress(&mut core);
    assert_eq!(ids(&page.lifts), ["squat", "bench_press", "deadlift"]);
    for lift in &page.lifts {
        assert_eq!((lift.sessions, lift.last_at), (0, None));
        assert_eq!((&lift.estimate, &lift.single, &lift.heaviest), (&None, &None, &None));
        assert_eq!((lift.points.len(), lift.singles.len(), &lift.stall), (0, 0, &None));
    }
    assert_eq!(page.lifts[1].exercise.name, "Bench Press");
    assert_eq!((page.others, page.estimated_total, page.lifted_total), (vec![], None, None));
    assert_eq!((page.milestones, page.unread), (vec![], 0));
    let all = page.overview;
    assert_eq!((all.workouts, all.workouts_30d, all.trained_days_30d), (0, 0, 0));
    assert_eq!((all.volume_30d, all.volume_week, all.hard_sets_week), (kg(0.0), kg(0.0), 0));
    assert_eq!((all.most_improved, all.top_muscle), (None, None));
    assert!(
        refused(
            core.answer(Request::ExerciseProgress { exercise: "squat".into(), offset_minutes: 0 })
        )
        .contains("squat")
    );
    assert_eq!(volume(&mut core, VolumeBy::Week, 0), []);
    assert_eq!(volume(&mut core, VolumeBy::PlanWeek, 0), []);
    assert_eq!(muscles(&mut core, 7).muscles, []);
    let days = training_days(&mut core, 0);
    assert_eq!((days.days, days.plan_weeks, days.weeks.len()), (vec![], vec![], 8));
}

#[test]
fn a_lift_says_what_it_is_now_against_the_month_before_and_from_which_sets() {
    let mut core = core();
    did_each(
        &mut core,
        &[
            ("a", 40.0, "squat", 140.0, 5),
            ("b", 12.0, "competition_squat", 145.0, 5),
            ("d", 2.0, "squat", 150.0, 1),
        ],
    );
    did(&mut core, "c", 5.0, &[("squat", &[(120.0, 5, Some(8.0)), (100.0, 20, None)])]);
    let squat = progress(&mut core).lifts.remove(0);
    // One exercise under two ids.
    assert_eq!((squat.exercise.id.as_str(), squat.exercise.name.as_str()), ("squat", "Squat"));
    assert_eq!((squat.sessions, squat.last_at), (4, Some(clock() - 2.0 * DAY)));
    let now = squat.estimate.unwrap();
    // 145 x 5 by Epley.
    assert_eq!((now.best.e1rm, now.best.set.workout.as_str()), (kg(169.167), "b"));
    assert_eq!(now.best.set.set, "x1s1");
    assert_eq!(now.best.set.at, clock() - 12.0 * DAY);
    assert_eq!(now.best.by, EstimatedBy::Formula { formula: Formula::Epley, reps: 5 });
    // What it says for 3 and 5 reps: 145 x 5 is where it comes from.
    assert_eq!((now.best.three, now.best.five), (kg(153.788), kg(145.0)));
    let before = now.before.unwrap();
    assert_eq!((before.e1rm, before.set.workout.as_str()), (kg(163.333), "a"));
    // 169 less 163.5, as they are shown.
    assert_eq!(now.change_30d, Some(kg(5.5)));
    assert_eq!((now.sessions, now.recent), (3, true));
    // Lifted: the single, which is also the heaviest set.
    let single = squat.single.unwrap();
    assert_eq!((single.workout.as_str(), single.done.weight), ("d", Some(kg(150.0))));
    assert_eq!(squat.heaviest, Some(single.clone()));
    assert_eq!(squat.singles, [single]);
    let points: Vec<_> = squat.points.iter().map(|point| point.set.workout.as_str()).collect();
    assert_eq!(points, ["a", "b", "c", "d"]);
    let by = EstimatedBy::Chart { reps: 5, rpe: 8.0, share: 0.811 };
    assert_eq!((squat.points[2].by, squat.points[3].by), (by, EstimatedBy::Single));

    // A month later nothing is known about now, and nothing is said about a change.
    wait(35.0 * DAY);
    let old = progress(&mut core).lifts.remove(0).estimate.unwrap();
    assert_eq!((old.recent, old.change_30d, old.before), (false, None, None));
    assert_eq!(old.best.e1rm, kg(169.167));
}

#[test]
fn the_other_exercises_follow_the_one_done_last_first_with_their_last_points() {
    let mut core = core();
    for day in 0..14 {
        let weight = 40.0 + f64::from(day);
        did_each(
            &mut core,
            &[(&format!("c{day}"), 50.0 - f64::from(day), "bicep_curls", weight, 1)],
        );
    }
    did_each(
        &mut core,
        &[
            ("r", 3.0, "barbell_row", 80.0, 5),
            ("s", 2.0, "squat", 100.0, 5),
            ("m", 1.0, "mine", 10.0, 5),
        ],
    );
    let page = progress(&mut core);
    let curl = page.others[2].exercise.id.clone();
    assert_eq!(ids(&page.others), ["mine", "barbell_row", &curl]);
    // An exercise nobody knows has the name the lifter gave it.
    assert_eq!(page.others[0].exercise.name, "mine");
    let curls = &page.others[2];
    assert_eq!((curls.sessions, curls.points.len(), curls.singles.len()), (14, 12, 12));
    assert_eq!((curls.points[0].e1rm, curls.points[11].e1rm), (kg(42.0), kg(53.0)));
    // Its own page has all of them.
    let lift = exercise(&mut core, &curl).lift;
    assert_eq!((lift.points.len(), lift.singles.len()), (14, 14));
}

#[test]
fn the_total_adds_up_the_three_lifts_as_they_are_shown() {
    let mut core = core();
    did_each(
        &mut core,
        &[
            ("s1", 40.0, "squat", 140.0, 5),
            ("b1", 40.0, "bench_press", 90.0, 5),
            ("s2", 3.0, "squat", 145.0, 5),
            ("b2", 3.0, "bench_press", 92.5, 5),
        ],
    );
    assert_eq!(progress(&mut core).estimated_total, None);
    did_each(&mut core, &[("d2", 2.0, "deadlift", 180.0, 5)]);
    // 169 + 108 + 210. The deadlift has nothing before to compare with.
    let total = progress(&mut core).estimated_total.unwrap();
    assert_eq!((total.total, total.change_30d), (kg(487.0), None));
    did_each(
        &mut core,
        &[("d1", 45.0, "sumo_deadlift", 170.0, 5), ("d3", 1.0, "sumo_deadlift", 185.0, 5)],
    );
    // The better of the two deadlifts counts: 216 now and 198.5 before.
    let total = progress(&mut core).estimated_total.unwrap();
    assert_eq!((total.total, total.change_30d), (kg(493.0), Some(kg(5.5 + 3.0 + 17.5))));
    assert_eq!(progress(&mut core).lifted_total, None);

    // Singles add up exactly, against the best ones a month ago.
    did_each(
        &mut core,
        &[
            ("1", 60.0, "squat", 160.0, 1),
            ("2", 10.0, "squat", 162.5, 1),
            ("3", 5.0, "squat", 150.0, 1),
            ("4", 60.0, "bench_press", 100.0, 1),
            ("5", 60.0, "deadlift", 200.0, 1),
            ("6", 10.0, "deadlift", 205.0, 1),
        ],
    );
    let total = progress(&mut core).lifted_total.unwrap();
    assert_eq!((total.total, total.change_30d), (kg(467.5), Some(kg(7.5))));
    core.answer(Request::SetUnit { unit: WeightUnit::Lbs });
    let total = progress(&mut core).lifted_total.unwrap();
    assert_eq!((total.total, total.change_30d), (lbs(1030.661), Some(lbs(16.535))));
}

fn kinds(milestones: &[Milestone]) -> Vec<(&str, &str, u32, &RecordKind)> {
    milestones
        .iter()
        .map(|one| (one.set.workout.as_str(), one.exercise.id.as_str(), one.days_ago, &one.kind))
        .collect()
}

#[test]
fn milestones_are_new_until_the_lifter_has_looked() {
    let mut core = core();
    did_each(
        &mut core,
        &[
            ("a", 20.0, "squat", 100.0, 5),
            ("b", 16.0, "squat", 102.5, 5),
            // Not a milestone lift.
            ("c", 9.0, "barbell_row", 60.0, 5),
            ("d", 8.0, "barbell_row", 70.0, 5),
            ("e", 3.0, "squat", 100.0, 1),
            ("f", 2.0, "squat", 105.0, 5),
        ],
    );
    let found = milestones(&mut core);
    let estimate = |e1rm, before| RecordKind::EstimatedMax { e1rm: kg(e1rm), before: kg(before) };
    let weight = |before| RecordKind::Weight { before: kg(before) };
    let expected = [
        ("f", "squat", 2, &estimate(122.5, 119.583)),
        ("f", "squat", 2, &weight(102.5)),
        ("b", "squat", 16, &estimate(119.583, 116.667)),
        ("b", "squat", 16, &weight(100.0)),
    ];
    assert_eq!(kinds(&found), expected);
    // 122.5 less 119.5 as they are shown, and 105 less 102.5.
    assert_eq!((found[0].gain, found[1].gain), (kg(3.0), kg(2.5)));
    // Before the first look all those finished in the last two weeks are new. These were
    // all finished just now, whenever they took place.
    assert_eq!(found.iter().filter(|one| one.unread).count(), 4);
    let page = progress(&mut core);
    assert_eq!((page.unread, page.milestones.as_slice()), (4, &found[..3]));

    wait(HOUR);
    let seen = feed(&mut core, Request::MilestonesSeen { offset_minutes: 0 });
    assert!(seen.iter().all(|one| !one.unread) && seen.len() == 4);
    assert_eq!(progress(&mut core).unread, 0);
    wait(HOUR);
    did_each(&mut core, &[("g", 0.0, "squat", 110.0, 5)]);
    let found = milestones(&mut core);
    let unread: Vec<_> = found.iter().map(|one| one.unread).collect();
    assert_eq!(unread, [true, true, false, false, false, false]);
    assert_eq!(found[0].set.done.weight, Some(kg(110.0)));

    // Without a look, those of three weeks ago are not new any more.
    let mut late = common::core();
    did_each(&mut late, &[("a", 2.0, "squat", 100.0, 5), ("b", 1.0, "squat", 110.0, 5)]);
    wait(14.0 * DAY);
    assert_eq!(progress(&mut late).unread, 0);
    wait(-1.0);
    assert_eq!(progress(&mut late).unread, 2);
}

#[test]
fn a_finished_workout_says_what_the_lifter_never_did_before() {
    let mut core = core();
    did(&mut core, "a", 9.0, &[("squat", &[(100.0, 5, None)]), ("mine", &[(10.0, 10, None)])]);
    assert_eq!(workout(&mut core, "a").records, []);
    let sets: &[Set] = &[(105.0, 5, None), (107.5, 3, None), (100.0, 4, None)];
    did(
        &mut core,
        "b",
        5.0,
        &[
            ("mine", &[(12.5, 10, None)]),
            ("squat", sets),
            ("deadlift", &[(200.0, 1, None)]),
            ("squat", &[(108.0, 1, None)]),
        ],
    );
    let record = |exercise: &str, name: &str, set: &str, weight, reps, kind| NewRecord {
        exercise: ExerciseName { id: exercise.into(), name: name.into() },
        set: set.into(),
        done: DoneSet { weight: Some(kg(weight)), reps, rpe: None },
        kind,
    };
    let estimate = |e1rm, before| RecordKind::EstimatedMax { e1rm: kg(e1rm), before: kg(before) };
    let expected = [
        record("mine", "mine", "x1s1", 12.5, 10, estimate(16.667, 13.333)),
        record("mine", "mine", "x1s1", 12.5, 10, RecordKind::Weight { before: kg(10.0) }),
        record("squat", "Squat", "x2s1", 105.0, 5, estimate(122.5, 116.667)),
        // The heaviest of those that beat something, once for an exercise.
        record("squat", "Squat", "x4s1", 108.0, 1, RecordKind::Weight { before: kg(100.0) }),
    ];
    assert_eq!(workout(&mut core, "b").records, expected);
    // Nothing is said before the end, nor about one that was put away.
    send(&mut core, "b", "again", vec![Change::Reopen]);
    assert_eq!(workout(&mut core, "b").records, []);
    send(&mut core, "b", "end", vec![Change::Finish, Change::Discard]);
    assert_eq!(workout(&mut core, "b").records, []);
    send(&mut core, "b", "back", vec![Change::Restore]);
    assert_eq!(workout(&mut core, "b").records, expected);
    // A skipped exercise did nothing.
    send(&mut core, "b", "skip", vec![Change::Skip { entry: "x1".into(), skipped: true }]);
    assert_eq!(workout(&mut core, "b").records, expected[2..]);
    // An older workout is compared with those before it, not with those after.
    did(&mut core, "c", 7.0, &[("squat", &[(102.5, 5, None)])]);
    assert_eq!(workout(&mut core, "c").records.len(), 2);
}

#[test]
fn the_page_of_an_exercise_has_its_records_its_formulas_and_its_workouts() {
    let mut core = core();
    did(&mut core, "a", 50.0, &[("squat", &[(100.0, 5, None), (90.0, 8, None)])]);
    did(&mut core, "b", 10.0, &[("squat", &[(110.0, 3, None), (100.0, 3, None)])]);
    did(&mut core, "c", 5.0, &[("bench_press", &[(80.0, 5, None)])]);
    did(&mut core, "d", 4.0, &[("squat", &[(60.0, 15, Some(5.0))]), ("squat", &[(95.0, 8, None)])]);
    let page = exercise(&mut core, "competition_squat");
    assert_eq!((page.lift.exercise.id.as_str(), page.lift.sessions), ("squat", 3));
    let records: Vec<_> = page
        .records
        .iter()
        .map(|one| (one.reps, one.set.done.weight.unwrap(), one.set.workout.as_str(), one.covered))
        .collect();
    let expected =
        [(3, kg(110.0), "b", false), (5, kg(100.0), "a", false), (8, kg(95.0), "d", false)];
    assert_eq!(records, expected);
    // 110 x 3 is the best of now and of all time: 121 kg.
    assert_eq!(page.best.as_ref().unwrap().e1rm, kg(121.0));
    let maxes: Vec<_> = page.rep_maxes.iter().map(|max| (max.reps, max.weight)).collect();
    assert_eq!(maxes.len(), 10);
    assert_eq!((maxes[0], maxes[2]), ((1, kg(121.0)), (3, kg(110.0))));
    assert_eq!((maxes[7], maxes[9]), ((8, kg(95.526)), (10, kg(90.75))));
    // Each formula picks its own best set: 95 x 8 with Brzycki, 110 x 3 with the others.
    let formulas: Vec<_> = page.formulas.iter().map(|one| (one.formula, one.e1rm)).collect();
    assert_eq!(formulas.len(), 7);
    assert_eq!(formulas[0], (Formula::Epley, kg(121.0)));
    assert_eq!(formulas[1], (Formula::Brzycki, kg(117.931)));
    assert_eq!(formulas[5], (Formula::Oconner, kg(118.25)));
    // The workouts that have it, the newest first.
    let days: Vec<_> = page
        .history
        .iter()
        .map(|day| (day.workout.as_str(), day.e1rm, day.volume, day.milestone))
        .collect();
    let expected = [
        ("d", Some(kg(120.333)), kg(60.0 * 15.0 + 95.0 * 8.0), true),
        ("b", Some(kg(121.0)), kg(630.0), true),
        ("a", Some(kg(116.667)), kg(1220.0), false),
    ];
    assert_eq!(days, expected);
    let sets: Vec<_> = page.history[0]
        .sets
        .iter()
        .map(|set| (set.set.as_str(), set.done.reps, set.hard, set.timed))
        .collect();
    assert_eq!(sets, [("x1s1", 15, false, false), ("x2s1", 8, true, false)]);
    assert!(page.milestones.iter().all(|one| one.exercise.id == "squat"));
    assert_eq!(page.milestones.len(), 3);
    // With another formula every number follows.
    core.answer(Request::SetFormula { formula: Formula::Brzycki });
    let page = exercise(&mut core, "squat");
    assert_eq!(page.rep_maxes[0].weight, page.formulas[1].e1rm);
    assert_eq!(page.lift.estimate.unwrap().best.e1rm, page.formulas[1].e1rm);
}

#[test]
fn an_exercise_that_no_longer_gets_better_says_since_when() {
    let mut core = core();
    did_each(
        &mut core,
        &[
            ("a", 40.0, "squat", 150.0, 1),
            ("b", 30.0, "squat", 140.0, 1),
            ("c", 23.0, "squat", 145.0, 1),
            ("d", 12.0, "squat", 140.0, 1),
            ("e", 5.0, "squat", 140.0, 1),
            ("f", 50.0, "bench_press", 100.0, 1),
        ],
    );
    let page = progress(&mut core);
    let Some(Stall::Stuck { best, since, sessions, days }) = &page.lifts[0].stall else {
        panic!("{:?}", page.lifts[0].stall)
    };
    assert_eq!((best.set.workout.as_str(), since.set.workout.as_str()), ("a", "c"));
    assert_eq!((*sessions, *days), (4, 35));
    let away = Stall::Away { last_at: clock() - 50.0 * DAY, days: 50 };
    assert_eq!(page.lifts[1].stall, Some(away));
}

#[test]
fn the_overview_counts_the_last_30_days_and_this_week() {
    // The clock starts on Wednesday, 17 December 2025, at 19:33 UTC.
    let mut core = core();
    did(&mut core, "old", 30.0, &[("squat", &[(100.0, 5, None)])]);
    did(&mut core, "in", 29.0, &[("squat", &[(100.0, 10, None)])]);
    did(&mut core, "sun", 3.0, &[("bench_press", &[(100.0, 4, None)])]);
    did(&mut core, "mon", 2.0, &[("squat", &[(100.0, 3, None), (100.0, 1, Some(5.0))])]);
    did(&mut core, "mon2", 2.0, &[("bench_press", &[(50.0, 2, None)])]);
    let all = progress(&mut core).overview;
    assert_eq!((all.workouts, all.workouts_30d, all.trained_days_30d), (5, 4, 3));
    assert_eq!(all.volume_30d, kg(1000.0 + 400.0 + 400.0 + 100.0));
    assert_eq!((all.workouts_week, all.hard_sets_week), (2, 2));
    assert_eq!(all.volume_week, kg(500.0));
    // In the last 7 days: two hard sets of the bench press, one of the squat.
    let top = all.top_muscle.unwrap();
    assert_eq!((top.muscle, top.sets), (Muscle::Chest, 2.0));
    assert_eq!(all.most_improved, None);
    did_each(
        &mut core,
        &[
            ("r1", 40.0, "barbell_row", 60.0, 1),
            ("r2", 4.0, "barbell_row", 65.0, 1),
            ("d1", 40.0, "deadlift", 200.0, 1),
            ("d2", 4.0, "deadlift", 210.0, 1),
            ("o1", 40.0, "overhead_press", 60.0, 1),
            ("o2", 4.0, "overhead_press", 55.0, 1),
        ],
    );
    let best = progress(&mut core).overview.most_improved.unwrap();
    assert_eq!((best.exercise.id.as_str(), best.change_30d), ("deadlift", kg(10.0)));
}

#[test]
fn the_volume_of_a_week_goes_from_monday_to_sunday_where_the_lifter_is() {
    // Wednesday, 17 December 2025, 19:33 UTC: Thursday 04:33 in Tokyo.
    let mut core = core();
    did(&mut core, "a", 9.0, &[("squat", &[(100.0, 5, None)])]);
    // Sunday 19:33 UTC is Monday in Tokyo.
    did(
        &mut core,
        "b",
        3.0,
        &[("squat", &[(100.0, 5, None)]), ("paused_bench_press", &[(80.0, 5, None)])],
    );
    did(
        &mut core,
        "c",
        1.0,
        &[
            ("bench_press", &[(80.0, 5, None), (80.0, 5, Some(5.0))]),
            ("deadlift", &[(180.0, 1, None)]),
            ("lateral_raises", &[(10.0, 10, None)]),
        ],
    );
    let weeks = volume(&mut core, VolumeBy::Week, 0);
    let seen: Vec<_> = weeks
        .iter()
        .map(|week| (week.first, week.last, week.current, week.workouts.join(" ")))
        .collect();
    let expected = [
        (date(2025, 12, 8), date(2025, 12, 14), false, "a b".to_string()),
        (date(2025, 12, 15), date(2025, 12, 21), true, "c".to_string()),
    ];
    assert_eq!(seen, expected);
    let work = |work: fittin_api::wire::Work| (work.volume, work.hard_sets);
    let week = &weeks[0];
    assert_eq!((work(week.all), work(week.squat)), ((kg(1400.0), 3), (kg(1000.0), 2)));
    assert_eq!((work(week.bench), work(week.deadlift)), ((kg(400.0), 1), (kg(0.0), 0)));
    let week = &weeks[1];
    assert_eq!((work(week.bench), work(week.deadlift)), ((kg(800.0), 1), (kg(180.0), 1)));
    assert_eq!((work(week.other), &week.plan), ((kg(100.0), 1), &None));
    let exercises: Vec<_> = week
        .exercises
        .iter()
        .map(|part| (part.exercise.name.as_str(), part.group, part.work.volume, part.workouts))
        .collect();
    assert_eq!(exercises[0], ("Bench Press", LiftGroup::Bench, kg(800.0), 1));
    assert_eq!(exercises[1], ("Deadlift", LiftGroup::Deadlift, kg(180.0), 1));
    assert_eq!((exercises[2].1, exercises.len()), (LiftGroup::Other, 3));
    // The sets behind a number.
    let sets = work_sets(&mut core, "squat", &weeks[0].workouts);
    let from: Vec<_> = sets.iter().map(|day| (day.workout.as_str(), day.sets.len())).collect();
    assert_eq!(from, [("b", 1), ("a", 1)]);
    assert_eq!(work_sets(&mut core, "squat", &weeks[1].workouts), []);

    let tokyo = volume(&mut core, VolumeBy::Week, TOKYO);
    assert_eq!(tokyo[1].workouts, ["b", "c"]);
    // Never more than 12 weeks, and those without a workout are there too.
    did_each(&mut core, &[("z", 200.0, "squat", 100.0, 5)]);
    let weeks = volume(&mut core, VolumeBy::Week, 0);
    assert_eq!((weeks.len(), weeks[0].first), (12, date(2025, 9, 29)));
    assert_eq!((weeks[0].all.volume, weeks[0].workouts.len()), (kg(0.0), 0));
}

#[test]
fn a_week_of_the_program_has_its_own_workouts_only() {
    let mut core = core();
    start_run(&mut core, "r0", GZCLP, Some(100.0));
    train(&mut core, "x", 0);
    start_run(&mut core, "r", GZCLP, Some(100.0));
    for day in 0..4 {
        train(&mut core, &format!("a{day}"), day);
    }
    did(&mut core, "own", 0.0, &[("squat", &[(100.0, 5, None)])]);
    train(&mut core, "b0", 0);
    let weeks = volume(&mut core, VolumeBy::PlanWeek, 0);
    let seen: Vec<_> = weeks
        .iter()
        .map(|week| {
            let plan = week.plan.as_ref().unwrap();
            (plan.number, plan.round, plan.kind, week.current, week.workouts.join(" "))
        })
        .collect();
    let expected = [
        (1, 0, WeekKind::Normal, false, "a0 a1 a2 a3".to_string()),
        (2, 0, WeekKind::Normal, true, "b0".to_string()),
    ];
    assert_eq!(seen, expected);
    // From its first workout to its last.
    assert_eq!((weeks[0].first, weeks[0].last), (date(2025, 12, 19), date(2025, 12, 22)));
    assert!(weeks[0].all.hard_sets > weeks[1].all.hard_sets && weeks[1].all.hard_sets > 0);
}

#[test]
fn weeks_of_the_program_are_counted_over_its_blocks() {
    use fittin_plan::program::AtEnd;
    let week = || vec![vec![slot("squat", "Squat", "squat", "1x5 80%", vec![])]];
    let two = block("one", vec![week(), week()], &[]);
    let program = program("p", vec![two, block("two", vec![week()], &[])], AtEnd::Repeat);
    let dir = TempDir::new("plan-weeks");
    let mut core = core_with(&dir, &program, &[("squat", 100.0)]);
    for number in 0..4 {
        train(&mut core, &format!("w{number}"), 0);
    }
    let weeks = volume(&mut core, VolumeBy::PlanWeek, 0);
    let plan = |week: &VolumeWeek| week.plan.clone().unwrap();
    let numbers: Vec<_> = weeks.iter().map(|week| (plan(week).round, plan(week).number)).collect();
    assert_eq!(numbers, [(0, 1), (0, 2), (0, 3), (1, 1)]);
    // The next week has no workout yet, so none of these is the current one.
    assert!(weeks.iter().all(|week| !week.current));
}

#[test]
fn the_muscles_of_the_last_days_say_which_exercises_trained_them() {
    let mut core = core();
    did(&mut core, "old", 7.0, &[("squat", &[(100.0, 5, None)])]);
    did(
        &mut core,
        "a",
        6.0,
        &[("bench_press", &[(80.0, 5, None), (80.0, 5, None), (60.0, 5, Some(5.0))])],
    );
    did(&mut core, "b", 0.0, &[("barbell_row", &[(60.0, 8, None)]), ("mine", &[(10.0, 8, None)])]);
    let load = muscles(&mut core, 7);
    assert_eq!((load.first, load.last), (date(2025, 12, 11), date(2025, 12, 17)));
    assert_eq!((load.hard_sets, load.unknown), (4, 1));
    assert_eq!(load.workouts, ["a", "b"]);
    let of = |load: &MuscleLoad, muscle| {
        load.muscles.iter().find(|one| one.muscle == muscle).cloned().unwrap()
    };
    let back = of(&load, Muscle::UpperBack);
    assert_eq!((back.sets, back.sets_a_week, back.share), (2.0, 2.0, 1.0));
    let from: Vec<_> = back
        .exercises
        .iter()
        .map(|one| (one.exercise.name.as_str(), one.main, one.hard_sets, one.sets))
        .collect();
    // Two sets in half and one in full are as much; the bench press came first.
    assert_eq!(from, [("Bench Press", false, 2, 1.0), ("Barbell Row", true, 1, 1.0)]);
    let rear = of(&load, Muscle::RearDeltoids);
    assert_eq!((rear.sets, rear.share), (0.5, 0.25));
    assert!(load.muscles.iter().all(|one| one.muscle != Muscle::Quadriceps));
    let month = muscles(&mut core, 28);
    assert_eq!((month.hard_sets, month.first), (5, date(2025, 11, 20)));
    let quads = of(&month, Muscle::Quadriceps);
    assert_eq!((quads.sets, quads.sets_a_week), (1.0, 0.25));
    for days in [0, 367] {
        let request = Request::MuscleLoad { days, offset_minutes: 0 };
        assert!(refused(core.answer(request)).contains(&days.to_string()));
    }
    assert_eq!(muscles(&mut core, 1).hard_sets, 2);
    assert_eq!(muscles(&mut core, 366).hard_sets, 5);
}

#[test]
fn the_calendar_has_the_days_the_weeks_and_the_weeks_since_the_program_began() {
    let mut core = core();
    did(&mut core, "a", 9.0, &[("squat", &[(100.0, 10, None)])]);
    did(&mut core, "b", 3.0, &[("squat", &[(100.0, 5, None)])]);
    did(&mut core, "b2", 3.0, &[("squat", &[(50.0, 5, None)])]);
    did(&mut core, "c", 1.0, &[("pull_ups", &[(0.0, 10, None)])]);
    let days = training_days(&mut core, 0);
    assert_eq!(days.today, date(2025, 12, 17));
    let seen: Vec<_> =
        days.days.iter().map(|day| (day.date.day, day.workouts, day.volume, day.shade)).collect();
    // The palest day still shows.
    let expected = [(16, 1, kg(0.0), 0.2), (14, 2, kg(750.0), 0.75), (8, 1, kg(1000.0), 1.0)];
    assert_eq!(seen, expected);
    let week = |first, trained_days, workouts| TrainedWeek { first, trained_days, workouts };
    assert_eq!(days.weeks.len(), 8);
    assert_eq!(days.weeks[0], week(date(2025, 10, 27), 0, 0));
    assert_eq!(days.weeks[6], week(date(2025, 12, 8), 2, 3));
    assert_eq!(days.weeks[7], week(date(2025, 12, 15), 1, 1));
    assert_eq!(days.plan_weeks, []);
    assert_eq!((days.months.len(), days.months[0].sessions), (1, 4));
    // In Tokyo the Sunday evening is a Monday.
    let tokyo = training_days(&mut core, TOKYO);
    assert_eq!((tokyo.today, tokyo.days[1].date), (date(2025, 12, 18), date(2025, 12, 15)));
    start_run(&mut core, "r", GZCLP, Some(100.0));
    wait(7.0 * DAY);
    let days = training_days(&mut core, 0);
    let firsts: Vec<_> = days.plan_weeks.iter().map(|week| week.first).collect();
    assert_eq!(firsts, [date(2025, 12, 15), date(2025, 12, 22)]);

    // The workouts of some days.
    let on = |core: &mut Core, first, last, offset_minutes| match core
        .answer(Request::WorkoutsBetween { first, last, offset_minutes })
    {
        Response::History(cards) => cards.into_iter().map(|card| card.id).collect::<Vec<_>>(),
        other => panic!("{other:?}"),
    };
    let day = |day| date(2025, 12, day);
    assert_eq!(on(&mut core, day(14), day(14), 0), ["b2", "b"]);
    assert_eq!(on(&mut core, day(14), day(14), TOKYO), Vec::<String>::new());
    assert_eq!(on(&mut core, day(9), day(13), 0), Vec::<String>::new());
    assert_eq!(on(&mut core, day(8), day(16), 0), ["c", "b2", "b", "a"]);
    for (first, last) in [(date(2025, 2, 30), day(1)), (day(1), date(2025, 2, 30))] {
        let request = Request::WorkoutsBetween { first, last, offset_minutes: 0 };
        assert!(refused(core.answer(request)).contains("30"));
    }
}

#[test]
fn days_without_any_weight_are_all_as_strong() {
    let mut core = core();
    did(&mut core, "a", 2.0, &[("pull_ups", &[(0.0, 10, None)])]);
    assert_eq!(training_days(&mut core, 0).days[0].shade, 1.0);
}

#[test]
fn numbers_come_in_the_unit_of_the_lifter_and_sets_as_they_were_entered() {
    let mut core = core();
    did_each(&mut core, &[("a", 3.0, "squat", 100.0, 1)]);
    core.answer(Request::SetUnit { unit: WeightUnit::Lbs });
    let squat = progress(&mut core).lifts.remove(0).estimate.unwrap().best;
    assert_eq!((squat.e1rm, squat.set.done.weight), (lbs(220.462), Some(kg(100.0))));
    let volume: Weight = volume(&mut core, VolumeBy::Week, 0)[0].all.volume;
    assert_eq!(volume, lbs(220.462));
}

#[test]
fn a_workout_of_a_program_has_the_name_of_its_day() {
    let mut core = core();
    let day = start_with(&mut core, "r", GZCLP, &[("squat", 100.0)]).days.remove(0).name;
    train(&mut core, "w1", 0);
    assert!(!day.is_empty());
    assert_eq!(exercise(&mut core, "squat").history[0].title, day);
}

#[test]
fn of_two_equal_bests_the_first_one_stands() {
    let mut core = core();
    did_each(&mut core, &[("a", 9.0, "squat", 100.0, 5), ("b", 2.0, "squat", 100.0, 5)]);
    assert_eq!(exercise(&mut core, "squat").best.unwrap().set.workout, "a");
}

#[test]
fn a_total_is_compared_with_what_was_lifted_more_than_30_days_ago() {
    let mut core = core();
    did_each(
        &mut core,
        &[
            ("s", 60.0, "squat", 150.0, 1),
            ("b", 60.0, "bench_press", 100.0, 1),
            ("d", 60.0, "deadlift", 200.0, 1),
            ("new", 30.0, "squat", 160.0, 1),
        ],
    );
    assert_eq!(progress(&mut core).lifted_total.unwrap().change_30d, Some(kg(10.0)));
    wait(1.0);
    assert_eq!(progress(&mut core).lifted_total.unwrap().change_30d, Some(kg(0.0)));
}

#[test]
fn most_improved_needs_a_step_forward_and_goes_to_the_first_of_two() {
    let mut core = core();
    did_each(&mut core, &[("s1", 40.0, "squat", 150.0, 1), ("s2", 4.0, "squat", 150.0, 1)]);
    let page = progress(&mut core);
    assert_eq!(page.lifts[0].estimate.as_ref().unwrap().change_30d, Some(kg(0.0)));
    assert_eq!(page.overview.most_improved, None);
    did_each(
        &mut core,
        &[
            ("d1", 40.0, "deadlift", 200.0, 1),
            ("d2", 4.0, "deadlift", 205.0, 1),
            ("s3", 3.0, "squat", 155.0, 1),
        ],
    );
    let best = progress(&mut core).overview.most_improved.unwrap();
    assert_eq!((best.exercise.id.as_str(), best.change_30d), ("squat", kg(5.0)));
}
