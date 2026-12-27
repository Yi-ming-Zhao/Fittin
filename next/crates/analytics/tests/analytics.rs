//! What the finished workouts say, on small made-up histories.

use fittin_analytics::{
    Amount, Day, Done, Group, How, Lift, Period, Point, Session, Stall, bests, current, heaviest,
    muscles, new_records, period, points, rep_records, singles, stall,
};
use fittin_core::OneRepMaxFormula::Epley;
use fittin_core::{Rpe, Weight, WeightUnit};
use fittin_library::{Exercise, Muscle, built_in};

const DAY: i64 = 86_400_000;
const SQUAT: &str = "squat";

fn known(id: &str) -> Option<&'static Exercise> {
    built_in().iter().find(|exercise| exercise.id == id)
}

fn kg(value: f64) -> Option<Weight> {
    Some(Weight::kg(value).unwrap())
}

/// `102.5 x 5`, without an RPE.
fn set(weight: f64, reps: u32) -> Done<'static> {
    Done {
        id: "s",
        weight: kg(weight),
        reps,
        rpe: None,
        timed: false,
        left: None,
        comparable: true,
        drops: 0,
    }
}

fn at_rpe(rpe: f64, set: Done<'static>) -> Done<'static> {
    Done { rpe: Rpe::new(rpe), ..set }
}

fn lift(exercise: &str, sets: &[Done<'static>]) -> Lift<'static> {
    Lift { exercise: exercise.into(), known: known(exercise), sets: sets.to_vec() }
}

/// A workout at noon of a day.
fn on(day: i64, lifts: Vec<Lift<'static>>) -> Session<'static> {
    let id: &'static str = format!("d{day}").leak();
    Session { id, at: day * DAY + DAY / 2, day: Day(day), lifts }
}

/// Squat workouts of one set each: the day, the weight and the reps.
fn squats(done: &[(i64, f64, u32)]) -> Vec<Session<'static>> {
    done.iter()
        .map(|&(day, weight, reps)| on(day, vec![lift(SQUAT, &[set(weight, reps)])]))
        .collect()
}

/// Singles, so that the estimate is the weight itself.
fn only_singles(done: &[(i64, f64)]) -> Vec<Session<'static>> {
    let done: Vec<_> = done.iter().map(|&(day, weight)| (day, weight, 1)).collect();
    squats(&done)
}

fn seen(points: &[Point]) -> Vec<(i64, f64)> {
    points.iter().map(|point| (point.day.0, point.estimate.weight.value())).collect()
}

#[test]
fn a_workout_gives_one_point_from_its_best_set() {
    let sets = [
        Done { id: "a", ..set(100.0, 5) },
        Done { id: "b", ..set(110.0, 3) },
        Done { id: "c", ..set(110.0, 3) },
        Done { id: "plank", timed: true, ..set(200.0, 5) },
    ];
    let sessions = [
        on(1, vec![lift(SQUAT, &sets), lift("bench_press", &[set(300.0, 1)])]),
        // Nothing that says something about the max.
        on(2, vec![lift(SQUAT, &[set(60.0, 20)])]),
        on(3, vec![lift("bench_press", &[set(80.0, 1)])]),
        // The same exercise twice in one workout.
        on(4, vec![lift(SQUAT, &[set(100.0, 1)]), lift(SQUAT, &[set(120.0, 1), set(90.0, 1)])]),
    ];
    let points = points(&sessions, SQUAT, Epley);
    assert_eq!(seen(&points), [(1, 121.0), (4, 120.0)]);
    assert_eq!((points[0].session, points[0].set.id, points[0].at), ("d1", "b", DAY + DAY / 2));
    assert_eq!(points[0].estimate.how, How::Formula { formula: Epley, reps: 3 });
    assert_eq!(points[1].estimate.how, How::Single);
}

#[test]
fn the_current_estimate_is_the_best_of_30_days_against_the_30_before() {
    let sessions = only_singles(&[
        (39, 200.0),
        (40, 101.0),
        (69, 100.0),
        (70, 104.0),
        (75, 106.0),
        (80, 105.0),
    ]);
    let points = points(&sessions, SQUAT, Epley);
    // Day 100 at noon: day 70 at noon is just 30 days ago, and day 40 just 60.
    let now = 100 * DAY + DAY / 2;
    let found = current(&points, now).unwrap();
    assert_eq!((found.best.day.0, found.before.unwrap().day.0), (75, 40));
    assert_eq!((found.sessions, found.last_at, found.recent), (3, 80 * DAY + DAY / 2, true));
    // A moment later both days have left their windows.
    let found = current(&points, now + 1).unwrap();
    assert_eq!((found.sessions, found.before.unwrap().day.0), (2, 70));
    // An hour before the workout of day 80 is entered, it still counts.
    assert_eq!(current(&points, 80 * DAY).unwrap().sessions, 4);
}

#[test]
fn after_30_days_without_the_exercise_the_last_estimate_is_shown_as_old() {
    let sessions = only_singles(&[(1, 120.0), (31, 110.0), (32, 100.0)]);
    let points = points(&sessions, SQUAT, Epley);
    let last = 32 * DAY + DAY / 2;
    let fresh = current(&points, last + 30 * DAY).unwrap();
    assert!(fresh.recent);
    assert_eq!((fresh.best.day.0, fresh.before.unwrap().day.0, fresh.sessions), (32, 31, 1));
    let old = current(&points, last + 30 * DAY + 1).unwrap();
    // The best of the 30 days up to the last workout, and no word about a change.
    assert_eq!((old.best.day.0, old.before, old.sessions), (31, None, 2));
    assert_eq!((old.recent, old.last_at), (false, last));
    assert_eq!(current(&[], last), None);
}

#[test]
fn a_new_best_is_better_by_half_a_kilogram_than_the_best_that_counted() {
    let done = [
        (1, 100.0),
        (2, 100.4),
        (3, 90.0),
        // Half a kilogram over day 1, though not over day 2.
        (4, 100.5),
        (5, 100.999),
        (6, 101.0),
        (7, 101.0),
    ];
    let sessions = only_singles(&done);
    let found = bests(&points(&sessions, SQUAT, Epley));
    assert_eq!(seen(&found), [(1, 100.0), (4, 100.5), (6, 101.0)]);
    assert_eq!(bests(&[]), []);
}

#[test]
fn a_record_is_the_heaviest_weight_for_just_so_many_reps() {
    let sessions = squats(&[
        (1, 100.0, 5),
        (2, 120.0, 3),
        // The same again is not newer.
        (3, 120.0, 3),
        (4, 110.0, 1),
        (5, 80.0, 10),
        (6, 80.0, 11),
        (7, 80.0, 8),
        (8, 0.0, 2),
    ]);
    let records = rep_records(&sessions, SQUAT);
    let seen: Vec<_> = records
        .iter()
        .map(|one| (one.reps, one.best.weight.value(), one.best.day.0, one.covered))
        .collect();
    let expected = [
        // 120 kg were lifted three times, so once is no feat.
        (1, 110.0, 4, true),
        (3, 120.0, 2, false),
        (5, 100.0, 1, false),
        (8, 80.0, 7, true),
        // As much weight for one rep more.
        (10, 80.0, 5, true),
    ];
    assert_eq!(seen, expected);
    assert_eq!(rep_records(&sessions, "bench_press"), []);
}

#[test]
fn sets_that_only_hold_or_carry_no_weight_are_no_records() {
    let sets =
        [Done { timed: true, ..set(50.0, 5) }, Done { weight: None, ..set(1.0, 5) }, set(50.0, 0)];
    let sessions = [on(1, vec![lift(SQUAT, &sets)])];
    assert_eq!(rep_records(&sessions, SQUAT), []);
    assert_eq!(heaviest(&sessions, SQUAT), None);
    assert_eq!(new_records(&sessions, SQUAT), []);
}

#[test]
fn the_heaviest_set_is_the_one_with_the_most_reps_and_then_the_first() {
    let sessions =
        squats(&[(1, 120.0, 1), (2, 120.0, 2), (3, 120.0, 2), (4, 110.0, 9), (5, 120.0, 1)]);
    let found = heaviest(&sessions, SQUAT).unwrap();
    assert_eq!((found.day.0, found.weight, found.set.reps), (2, kg(120.0).unwrap(), 2));
}

#[test]
fn the_singles_are_the_heaviest_one_of_each_workout() {
    let sessions = [
        on(1, vec![lift(SQUAT, &[set(100.0, 1), set(110.0, 1), set(120.0, 2)])]),
        on(2, vec![lift(SQUAT, &[set(120.0, 3)])]),
        on(3, vec![lift(SQUAT, &[set(105.0, 1)]), lift(SQUAT, &[set(100.0, 1)])]),
    ];
    let found = singles(&sessions, SQUAT);
    let found: Vec<_> = found.iter().map(|one| (one.day.0, one.weight.value())).collect();
    assert_eq!(found, [(1, 110.0), (3, 105.0)]);
}

/// A weight and its reps.
type Did = (f64, u32);

/// The day, the set, and the set it beat.
fn records(sessions: &[Session]) -> Vec<(i64, Did, Did)> {
    let text = |set: &fittin_analytics::Lifted| (set.weight.value(), set.set.reps);
    let found = new_records(sessions, SQUAT);
    found.iter().map(|one| (one.to.day.0, text(&one.to), text(&one.from))).collect()
}

#[test]
fn a_new_record_beats_every_earlier_set_with_as_many_reps() {
    let sessions = squats(&[
        // Where the lifter starts is no record.
        (1, 100.0, 5),
        (2, 102.5, 5),
        // Never done for 8 reps before: nothing is beaten.
        (3, 90.0, 8),
        // Lighter than 102.5 x 5, so not a record for a triple.
        (4, 100.0, 3),
        (5, 110.0, 3),
        // The first single beats everything.
        (6, 120.0, 1),
        (7, 120.0, 1),
        (8, 92.5, 8),
        // 12 reps count for the ones of fewer reps too.
        (9, 95.0, 12),
        (10, 95.0, 10),
        (11, 97.5, 10),
        (12, 97.5, 12),
    ]);
    let expected = [
        (2, (102.5, 5), (100.0, 5)),
        (5, (110.0, 3), (102.5, 5)),
        (6, (120.0, 1), (110.0, 3)),
        (8, (92.5, 8), (90.0, 8)),
        (11, (97.5, 10), (95.0, 10)),
        (12, (97.5, 12), (95.0, 12)),
    ];
    assert_eq!(records(&sessions), expected);
}

#[test]
fn a_workout_does_not_beat_itself_and_says_a_record_once() {
    let day = |day, sets: &[Done<'static>]| on(day, vec![lift(SQUAT, sets)]);
    let sessions = [
        day(1, &[set(100.0, 5), set(105.0, 3)]),
        // The heaviest of those that beat something, and the first of equal ones.
        day(2, &[set(110.0, 5), set(112.5, 3), set(112.5, 2), set(100.0, 6)]),
        // The heaviest set beats nothing, a lighter one does.
        day(3, &[set(112.5, 1), set(102.5, 6)]),
    ];
    let expected = [(2, (112.5, 3), (105.0, 3)), (3, (102.5, 6), (100.0, 6))];
    assert_eq!(records(&sessions), expected);
}

fn stuck(sessions: &[Session], today: i64) -> Option<(i64, i64, u32, i64)> {
    let points = points(sessions, SQUAT, Epley);
    match stall(&points, Day(today)) {
        Some(Stall::Stuck { best, since, sessions, days }) => {
            Some((best.day.0, since.day.0, sessions, days))
        }
        Some(Stall::Away { last, days }) => Some((last.day.0, last.day.0, 0, days)),
        None => None,
    }
}

#[test]
fn an_exercise_is_stuck_after_four_workouts_in_three_weeks_without_a_new_best() {
    let all = only_singles(&[
        (1, 100.0),
        (5, 110.0),
        (12, 105.0),
        (19, 107.0),
        (25, 107.0),
        (26, 110.4),
        (33, 110.5),
    ]);
    // Four workouts after the best, and 21 days: day 26 is 21 days after day 5.
    assert_eq!(stuck(&all[..6], 26), Some((5, 26, 4, 21)));
    // Four of them within 20 days are not enough, and nor are three in three weeks.
    let early = only_singles(&[(5, 110.0), (12, 105.0), (19, 107.0), (24, 107.0), (25, 100.0)]);
    assert_eq!(stuck(&early, 25), None);
    let few = only_singles(&[(5, 110.0), (12, 105.0), (19, 107.0), (26, 107.0)]);
    assert_eq!(stuck(&few, 26), None);
    // Half a kilogram more is a new best.
    assert_eq!(stuck(&all, 33), None);
    // The best since then is the first of equal ones.
    let same = only_singles(&[(1, 110.0), (8, 100.0), (15, 107.0), (22, 107.0), (29, 105.0)]);
    assert_eq!(stuck(&same, 29), Some((1, 15, 4, 28)));
}

#[test]
fn an_exercise_not_done_for_six_weeks_is_left_and_not_stuck() {
    let all = only_singles(&[(1, 110.0), (8, 100.0), (15, 100.0), (22, 100.0), (29, 100.0)]);
    assert_eq!(stuck(&all, 29 + 41), Some((1, 8, 4, 28)));
    assert_eq!(stuck(&all, 29 + 42), Some((29, 29, 0, 42)));
    assert_eq!(stuck(&[], 5), None);
}

fn hard(period: &Period, group: Option<Group>) -> (f64, u32) {
    let Amount { tonnage, hard_sets } = period.amount(group);
    (tonnage as f64 / 1e12, hard_sets)
}

#[test]
fn a_week_adds_up_its_work_and_says_from_which_exercises() {
    let sessions = [
        on(
            1,
            vec![
                lift(
                    SQUAT,
                    &[set(100.0, 5), at_rpe(6.0, set(100.0, 5)), at_rpe(5.5, set(80.0, 5))],
                ),
                lift("romanian_deadlift", &[set(80.0, 10)]),
                lift("plank", &[Done { timed: true, weight: None, ..set(1.0, 60) }]),
                lift("bench_press", &[]),
                // The same exercise again in the same workout.
                lift(SQUAT, &[set(50.0, 10)]),
            ],
        ),
        on(
            2,
            vec![
                lift("paused_bench_press", &[set(60.0, 10), set(60.0, 10), set(60.0, 10)]),
                lift("my own", &[set(10.0, 10)]),
                lift("front_squat", &[set(60.0, 5)]),
            ],
        ),
        on(3, vec![lift(SQUAT, &[set(100.0, 1)])]),
    ];
    let week = period(&sessions);
    assert_eq!(week.sessions, ["d1", "d2", "d3"]);
    let parts: Vec<_> = week
        .parts
        .iter()
        .map(|part| (part.exercise, part.group, part.amount.hard_sets, part.sessions))
        .collect();
    let expected = [
        (SQUAT, Group::Squat, 4, 2),
        ("paused_bench_press", Group::Bench, 3, 1),
        // One hard set each: the most tonnage first.
        ("romanian_deadlift", Group::Deadlift, 1, 1),
        ("front_squat", Group::Squat, 1, 1),
        ("my own", Group::Other, 1, 1),
        ("plank", Group::Other, 1, 1),
    ];
    assert_eq!(parts, expected);
    // 5 x 100 twice, 5 x 80, 10 x 50, 100 and 5 x 60.
    assert_eq!(hard(&week, Some(Group::Squat)), (2300.0, 5));
    assert_eq!(hard(&week, Some(Group::Bench)), (1800.0, 3));
    assert_eq!(hard(&week, Some(Group::Deadlift)), (800.0, 1));
    assert_eq!(hard(&week, Some(Group::Other)), (100.0, 2));
    assert_eq!(hard(&week, None), (5000.0, 11));
    assert_eq!(hard(&period([]), None), (0.0, 0));
}

#[test]
fn what_followed_a_set_adds_to_its_work_and_not_to_its_sets() {
    // 30 kg x 6, then 22.5 kg x 8 and 15 kg x 12 without a rest.
    let drops = 360_000_000_000_000;
    let day = on(1, vec![lift("curl", &[Done { drops, ..set(30.0, 6) }, set(30.0, 1)])]);
    assert_eq!(hard(&period(&[day]), None), (570.0, 2));
}

#[test]
fn the_reps_that_were_left_go_before_the_rpe() {
    let left = |left, set| Done { left: Some(left), ..set };
    assert!(left(4, set(100.0, 5)).is_hard() && !left(5, set(100.0, 5)).is_hard());
    assert!(left(4, at_rpe(5.0, set(100.0, 5))).is_hard());
    assert!(!left(5, at_rpe(9.0, set(100.0, 5))).is_hard());
}

#[test]
fn a_set_with_help_is_work_and_no_proof_of_strength() {
    let helped = Done { comparable: false, ..set(150.0, 1) };
    let days = [on(1, vec![lift(SQUAT, &[set(100.0, 5)])]), on(9, vec![lift(SQUAT, &[helped])])];
    assert_eq!(seen(&points(&days, SQUAT, Epley)), [(1, 116.667)]);
    assert_eq!(rep_records(&days, SQUAT).len(), 1);
    assert_eq!((heaviest(&days, SQUAT).unwrap().day, singles(&days, SQUAT)), (Day(1), vec![]));
    assert_eq!(new_records(&days, SQUAT), []);
    assert_eq!(hard(&period(&days), None), (650.0, 2));
}

#[test]
fn pounds_and_kilograms_add_up_exactly() {
    let pounds = Done { weight: Weight::lbs(100.0), ..set(1.0, 10) };
    let sessions = [on(1, vec![lift(SQUAT, &[pounds, set(100.0, 1)])])];
    let tonnage = period(&sessions).amount(None).tonnage;
    assert_eq!(tonnage, 453_592_370_000_000 + 100_000_000_000_000);
    let weight = Weight::new(tonnage as f64 / 1e12, WeightUnit::Kg);
    assert_eq!(weight, kg(553.592));
}

#[test]
fn a_hard_set_counts_in_full_for_the_main_muscles_and_half_for_the_others() {
    let bench = known("bench_press").unwrap();
    assert_eq!(bench.muscles.primary[0], Muscle::Chest);
    assert_eq!(bench.muscles.secondary, [Muscle::UpperBack]);
    let row = known("barbell_row").unwrap();
    assert!(row.muscles.primary.contains(&Muscle::UpperBack));
    let easy = at_rpe(5.0, set(40.0, 5));
    let sessions = [
        on(
            1,
            vec![
                lift("bench_press", &[set(80.0, 5), set(80.0, 5), easy]),
                lift("barbell_row", &[set(60.0, 8)]),
                lift("my own", &[set(10.0, 10), easy]),
            ],
        ),
        on(2, vec![lift("bench_press", &[set(80.0, 5)]), lift(SQUAT, &[easy])]),
    ];
    let found = muscles(&sessions);
    assert_eq!((found.hard_sets, found.unknown), (5, 1));
    let halves = |muscle| found.loads.iter().find(|load| load.muscle == muscle).map(|l| l.halves);
    assert_eq!(halves(Muscle::Chest), Some(6));
    // Three sets of the bench press in half, and one of the row in full.
    assert_eq!(halves(Muscle::UpperBack), Some(5));
    // An easy set trains nothing that counts.
    assert_eq!(halves(Muscle::Quadriceps), None);
    let back = found.loads.iter().find(|load| load.muscle == Muscle::UpperBack).unwrap();
    let parts: Vec<_> = back.parts.iter().map(|p| (p.exercise, p.main, p.hard_sets)).collect();
    assert_eq!(parts, [("bench_press", false, 3), ("barbell_row", true, 1)]);
    // The most first; equal ones in the order of the body.
    let order: Vec<_> = found.loads.iter().map(|load| (load.muscle, load.halves)).collect();
    assert!(order.is_sorted_by_key(|(muscle, halves)| (std::cmp::Reverse(*halves), *muscle)));
    assert_eq!(order[0], (Muscle::Chest, 6));
    let more =
        [on(3, vec![lift("bench_press", &[set(80.0, 5)]), lift("barbell_row", &[set(60.0, 8)])])];
    let back = muscles(&more).loads.into_iter().find(|load| load.muscle == Muscle::UpperBack);
    let first = back.unwrap().parts[0];
    // The row was done later, and did more.
    assert_eq!((first.exercise, first.halves()), ("barbell_row", 2));
}

#[test]
fn a_record_beats_the_first_of_two_equal_sets() {
    let sessions = squats(&[(1, 100.0, 5), (2, 100.0, 5), (3, 105.0, 5)]);
    let found = new_records(&sessions, SQUAT);
    assert_eq!((found.len(), found[0].from.day.0), (1, 1));
}

#[test]
fn an_exercise_twice_in_a_workout_is_one_workout_of_it() {
    let squat = || lift(SQUAT, &[set(100.0, 5)]);
    let other = || lift("bench_press", &[set(80.0, 5)]);
    let sessions = [
        on(1, vec![squat(), squat()]),
        // Another exercise before it does not count for it, nor does itself without a set.
        on(2, vec![other(), squat()]),
        on(3, vec![lift(SQUAT, &[]), squat()]),
    ];
    let week = period(&sessions);
    let of_squat = week.parts.iter().find(|part| part.exercise == SQUAT).unwrap();
    assert_eq!((of_squat.sessions, of_squat.amount.hard_sets), (3, 4));
}
