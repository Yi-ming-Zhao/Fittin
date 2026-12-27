//! The numbers the screens show: estimated one-rep maxes, what a workout adds up to, the
//! months of the history, the trends of the milestone lifts, and the settings they use.

mod common;

use common::*;
use fittin_api::Core;
use fittin_api::wire::{
    BestSet, Change, DoneSet, ExerciseName, Formula, LiftTrend, MonthView, Request, Response, Role,
    Settings, Totals, Weight, WeightUnit, WorkoutView,
};

fn settings_of(core: &mut Core, request: Request) -> Settings {
    match core.answer(request) {
        Response::Settings(settings) => settings,
        other => panic!("{other:?}"),
    }
}

fn name(id: &str, name: &str) -> ExerciseName {
    ExerciseName { id: id.into(), name: name.into() }
}

fn did(weight: Option<Weight>, reps: u32, rpe: Option<f64>) -> DoneSet {
    DoneSet { weight, reps, rpe }
}

fn work(weight: Option<Weight>, reps: u32, rpe: Option<f64>) -> (Role, Option<DoneSet>) {
    (Role::Work, Some(did(weight, reps, rpe)))
}

/// An exercise of a workout of the lifter's own, with its sets: a role, and what was done.
type Exercise = (&'static str, &'static str, Vec<(Role, Option<DoneSet>)>);

/// Starts workout `id` of the lifter's own with these exercises, `x1`, `x2`, ... with
/// sets `x1s1`, ..., and records what was done.
fn free(core: &mut Core, id: &str, exercises: &[Exercise]) -> WorkoutView {
    start_workout(core, id, None);
    let mut changes = Vec::new();
    for (at, (exercise, called, sets)) in exercises.iter().enumerate() {
        let entry = format!("x{}", at + 1);
        let after = (at > 0).then(|| format!("x{at}"));
        changes.push(Change::AddEntry {
            entry: entry.clone(),
            after,
            exercise: name(exercise, called),
        });
        for (number, (role, done)) in sets.iter().enumerate() {
            let set = format!("{entry}s{}", number + 1);
            let after = (number > 0).then(|| format!("{entry}s{number}"));
            changes.push(Change::AddSet {
                entry: entry.clone(),
                set: set.clone(),
                after,
                role: *role,
                weight: None,
                reps: None,
            });
            if let Some(done) = done {
                changes.push(Change::Record { set, done: *done });
            }
        }
    }
    let view = send(core, id, "made", changes);
    assert_eq!(view.ignored, []);
    view
}

/// Like [`free`], started at `at` and finished.
fn finished_at(core: &mut Core, id: &str, at: f64, exercises: &[Exercise]) -> WorkoutView {
    free(core, id, exercises);
    send(core, id, "done", vec![Change::StartedAt { at }, Change::Finish])
}

fn estimates(view: &WorkoutView) -> Vec<Option<Weight>> {
    view.entries.iter().flat_map(|entry| &entry.sets).map(|set| set.e1rm).collect()
}

#[test]
fn the_formula_and_the_display_name_are_settings_of_their_own() {
    let mut core = core();
    let first = settings_of(&mut core, Request::Settings);
    assert_eq!((first.formula, first.display_name), (Formula::Epley, None));
    let all = [
        Formula::Epley,
        Formula::Brzycki,
        Formula::Landers,
        Formula::Lombardi,
        Formula::Mayhew,
        Formula::Oconner,
        Formula::Wathan,
    ];
    for formula in all {
        assert_eq!(settings_of(&mut core, Request::SetFormula { formula }).formula, formula);
        assert_eq!(settings_of(&mut core, Request::Settings).formula, formula);
    }

    let named = |core: &mut Core, name: &str| {
        settings_of(core, Request::SetDisplayName { name: name.into() }).display_name
    };
    assert_eq!(named(&mut core, "  Sam  "), Some("Sam".into()));
    assert_eq!(home(&mut core).settings.display_name, Some("Sam".into()));
    // Forty characters, not bytes; spaces around them do not count.
    let forty = "力".repeat(40);
    assert_eq!(named(&mut core, &format!(" {forty} ")), Some(forty.clone()));
    let detail = refused(core.answer(Request::SetDisplayName { name: "x".repeat(41) }));
    assert!(detail.contains("40"), "{detail}");
    assert_eq!(settings_of(&mut core, Request::Settings).display_name, Some(forty));
    assert_eq!(named(&mut core, "   "), None);
    assert_eq!(named(&mut core, "Ana"), Some("Ana".into()));
    assert_eq!(named(&mut core, ""), None);
    // The other settings stay as they were.
    let last = settings_of(&mut core, Request::Settings);
    assert_eq!(
        (last.unit, last.language.as_str(), last.formula),
        (WeightUnit::Kg, "en", Formula::Wathan)
    );
}

#[test]
fn a_set_has_an_estimated_max_only_when_it_can_be_known() {
    let mut core = core();
    let squat = vec![
        work(Some(kg(100.0)), 5, None),
        // 5 reps at RPE 8 are 81.1% of the max.
        work(Some(kg(100.0)), 5, Some(8.0)),
        // A single is its own max, whatever its RPE.
        work(Some(kg(100.0)), 1, Some(7.0)),
        work(Some(kg(100.0)), 12, None),
        work(Some(kg(100.0)), 13, None),
        work(Some(kg(100.0)), 0, None),
        // The chart has no value for 12 reps at RPE 6, and the formula would take the set
        // for one to failure.
        work(Some(kg(100.0)), 12, Some(6.0)),
        work(Some(kg(0.0)), 5, None),
        work(None, 10, None),
        work(Some(lbs(225.0)), 5, None),
        (Role::Warmup, Some(did(Some(kg(100.0)), 5, None))),
        (Role::Work, None),
    ];
    let view = free(&mut core, "w", &[("squat", "Squat", squat)]);
    let epley = [
        Some(kg(116.667)),
        Some(kg(123.305)),
        Some(kg(100.0)),
        Some(kg(140.0)),
        None,
        None,
        None,
        None,
        None,
        Some(lbs(262.5)),
        None,
        None,
    ];
    assert_eq!(estimates(&view), epley);
    // The formula of the settings, for the sets without an RPE only.
    core.answer(Request::SetFormula { formula: Formula::Brzycki });
    let brzycki = [
        Some(kg(112.5)),
        Some(kg(123.305)),
        Some(kg(100.0)),
        Some(kg(144.0)),
        None,
        None,
        None,
        None,
        None,
        Some(lbs(253.125)),
        None,
        None,
    ];
    assert_eq!(estimates(&workout(&mut core, "w")), brzycki);
}

#[test]
fn every_formula_gives_its_own_estimate() {
    let mut core = core();
    let sets = vec![work(Some(kg(100.0)), 5, None), work(Some(kg(100.0)), 10, None)];
    free(&mut core, "w", &[("squat", "Squat", sets)]);
    let expected = [
        (Formula::Epley, 116.667, 133.333),
        (Formula::Brzycki, 112.5, 133.333),
        (Formula::Landers, 113.709, 134.07),
        (Formula::Lombardi, 117.462, 125.893),
        (Formula::Mayhew, 119.011, 130.934),
        (Formula::Oconner, 112.5, 125.0),
        (Formula::Wathan, 116.583, 134.747),
    ];
    for (formula, five, ten) in expected {
        core.answer(Request::SetFormula { formula });
        assert_eq!(
            estimates(&workout(&mut core, "w")),
            [Some(kg(five)), Some(kg(ten))],
            "{formula:?}"
        );
    }
}

/// A program with a timed plank and a squat with a warm-up.
fn with_a_plank(dir: &TempDir) -> Core {
    let day = vec![
        slot("plank", "Plank", "squat", "3x30s", vec![]),
        slot("squat", "Squat", "squat", "wu 1x5 50%, 2x5 80%", vec![]),
    ];
    let program = program(
        "planks",
        vec![block("b", vec![vec![day]], &[])],
        fittin_plan::program::AtEnd::Finish,
    );
    core_with(dir, &program, &[("squat", 100.0)])
}

#[test]
fn a_timed_set_has_no_estimate_and_no_volume() {
    let dir = TempDir::new("plank");
    let mut core = with_a_plank(&dir);
    start_workout(&mut core, "w", Some(0));
    let changes = vec![
        Change::Record { set: "e1s1".into(), done: did(Some(kg(20.0)), 10, None) },
        // Added by the lifter: it counts seconds like the planned sets.
        Change::AddSet {
            entry: "e1".into(),
            set: "more".into(),
            after: Some("e1s3".into()),
            role: Role::Work,
            weight: None,
            reps: None,
        },
        Change::Record { set: "more".into(), done: did(Some(kg(20.0)), 5, None) },
        Change::Record { set: "e2s2".into(), done: did(Some(kg(80.0)), 5, None) },
    ];
    let view = send(&mut core, "w", "c1", changes);
    assert_eq!(view.entries[0].sets.iter().map(|set| set.e1rm).collect::<Vec<_>>(), [None; 4]);
    assert_eq!(view.entries[1].sets[1].e1rm, Some(kg(93.333)));
    // Only the squat: 80 kg for 5. The plank's sets are done but weigh nothing in time.
    assert_eq!(
        (view.totals.volume, view.totals.sets_done, view.totals.sets_planned),
        (kg(400.0), 3, 6)
    );
    assert_eq!(view.totals.best.unwrap().exercise.id, "squat");
}

fn totals_of(core: &mut Core, id: &str) -> Totals {
    workout(core, id).totals
}

#[test]
fn a_workout_adds_up_its_work_sets_in_the_unit_of_the_settings() {
    let mut core = core();
    let squat = vec![
        (Role::Warmup, Some(did(Some(kg(60.0)), 5, None))),
        work(Some(kg(100.0)), 5, None),
        (Role::Work, None),
    ];
    let bench = vec![work(Some(lbs(225.0)), 3, None)];
    let pull_up = vec![work(None, 10, None)];
    let curl = vec![work(Some(kg(20.0)), 10, None)];
    let started = clock();
    free(
        &mut core,
        "w",
        &[
            ("squat", "Squat", squat),
            ("bench_press", "Bench", bench),
            ("pull_up", "Pull-up", pull_up),
            ("curl", "Curl", curl),
        ],
    );
    let view =
        send(&mut core, "w", "skip", vec![Change::Skip { entry: "x4".into(), skipped: true }]);
    // 100 kg x 5 and 225 lb x 3 is 806.17485 kg. The warm-up, the pull-ups without a
    // weight and the skipped curls add nothing.
    let best = BestSet {
        exercise: name("squat", "Squat"),
        done: did(Some(kg(100.0)), 5, None),
        e1rm: kg(116.667),
    };
    let expected = Totals {
        volume: kg(806.175),
        sets_done: 3,
        sets_planned: 4,
        duration: None,
        best: Some(best),
    };
    assert_eq!(view.totals, expected);

    wait(HOUR);
    let done = send(&mut core, "w", "finish", vec![Change::Finish]);
    assert_eq!(done.totals, Totals { duration: Some(HOUR), ..expected.clone() });
    // The card adds up the same.
    assert_eq!(history(&mut core, None, 1)[0].totals, done.totals);
    // In pounds: 500 kg is 1102.311 lb, and 675 lb more. Each estimate keeps its unit.
    core.answer(Request::SetUnit { unit: WeightUnit::Lbs });
    let in_lbs = totals_of(&mut core, "w");
    assert_eq!((in_lbs.volume, in_lbs.best), (lbs(1777.311), done.totals.best));

    // Moved to another day it took as long as before.
    assert_eq!(done.finished_at, Some(started + HOUR));
    let moved = send(&mut core, "w", "moved", vec![Change::StartedAt { at: started - 2.0 * DAY }]);
    assert_eq!(moved.finished_at, Some(started - 2.0 * DAY + HOUR));
    assert_eq!(moved.totals.duration, Some(HOUR));
    // While it is open its start alone moves: to the finish or past it nobody knows how long it took.
    let open = |at| vec![Change::Reopen, Change::StartedAt { at }, Change::Finish];
    let now = clock();
    send(&mut core, "w", "same", open(now));
    assert_eq!(totals_of(&mut core, "w").duration, None);
    send(&mut core, "w", "later", open(now + 1.0));
    assert_eq!(totals_of(&mut core, "w").duration, None);
    send(&mut core, "w", "again", vec![Change::Reopen]);
    assert_eq!(totals_of(&mut core, "w").duration, None);
}

#[test]
fn the_best_set_is_the_first_with_the_highest_estimate_and_warm_ups_are_not_counted() {
    let mut core = core();
    let view = free(
        &mut core,
        "w",
        &[
            ("squat", "Squat", vec![work(Some(kg(100.0)), 5, None)]),
            // 262.5 lb is 119.068 kg: more than the squat's 116.667 kg.
            ("bench_press", "Bench", vec![work(Some(lbs(225.0)), 5, None)]),
            // As much as the bench, and after it.
            ("front_squat", "Front Squat", vec![work(Some(lbs(225.0)), 5, None)]),
            ("deadlift", "Deadlift", vec![(Role::Warmup, Some(did(Some(kg(300.0)), 5, None)))]),
        ],
    );
    let best = BestSet {
        exercise: name("bench_press", "Bench Press"),
        done: did(Some(lbs(225.0)), 5, None),
        e1rm: lbs(262.5),
    };
    assert_eq!(view.totals.best, Some(best));

    // Only warm-ups: nothing adds up.
    let warm = free(
        &mut core,
        "w2",
        &[("deadlift", "Deadlift", vec![(Role::Warmup, Some(did(Some(kg(60.0)), 5, None)))])],
    );
    assert_eq!(
        warm.totals,
        Totals { volume: kg(0.0), sets_done: 0, sets_planned: 0, duration: None, best: None }
    );
}

fn months(core: &mut Core, offset_minutes: i32) -> Vec<(i32, u32, u32, Weight)> {
    match core.answer(Request::Months { offset_minutes }) {
        Response::Months(months) => months
            .into_iter()
            .map(|MonthView { year, month, sessions, volume }| (year, month, sessions, volume))
            .collect(),
        other => panic!("{other:?}"),
    }
}

#[test]
fn finished_workouts_are_counted_by_month_in_the_time_of_the_app() {
    let mut core = core();
    let squat = || ("squat", "Squat", vec![work(Some(kg(100.0)), 5, None)]);
    // 2025-12-17, 19:33 UTC.
    finished_at(&mut core, "december", START, &[squat()]);
    // 2026-01-31, 23:30 UTC.
    finished_at(&mut core, "january", 1_769_902_200_000.0, &[squat()]);
    // 2026-02-01, 00:30 UTC.
    let bench = (
        "bench_press",
        "Bench",
        vec![work(Some(kg(50.0)), 10, None), work(Some(kg(20.0)), 1, None)],
    );
    finished_at(&mut core, "february", 1_769_905_800_000.0, &[bench]);
    // A millisecond before 1970.
    finished_at(
        &mut core,
        "old",
        -1.0,
        &[("squat", "Squat", vec![work(Some(kg(100.0)), 1, None)])],
    );
    // Put away, and not finished: not counted.
    finished_at(&mut core, "away", 1_769_905_800_000.0, &[squat()]);
    send(&mut core, "away", "away", vec![Change::Discard]);
    free(&mut core, "open", &[squat()]);

    assert_eq!(
        months(&mut core, 0),
        [
            (2026, 2, 1, kg(520.0)),
            (2026, 1, 1, kg(500.0)),
            (2025, 12, 1, kg(500.0)),
            (1969, 12, 1, kg(100.0)),
        ]
    );
    // An hour ahead of UTC, the last evening of January is in February.
    assert_eq!(
        months(&mut core, 60),
        [(2026, 2, 2, kg(1020.0)), (2025, 12, 1, kg(500.0)), (1970, 1, 1, kg(100.0))]
    );
    // An hour behind, the first night of February is in January.
    assert_eq!(
        months(&mut core, -60),
        [(2026, 1, 2, kg(1020.0)), (2025, 12, 1, kg(500.0)), (1969, 12, 1, kg(100.0))]
    );
    assert_eq!(months(&mut core, 1080)[0], (2026, 2, 2, kg(1020.0)));
    assert_eq!(months(&mut core, -1080)[0], (2026, 1, 2, kg(1020.0)));
    for wrong in [1081, -1081, i32::MAX, i32::MIN] {
        let detail = refused(core.answer(Request::Months { offset_minutes: wrong }));
        assert!(detail.contains(&wrong.to_string()), "{detail}");
    }
    core.answer(Request::SetUnit { unit: WeightUnit::Lbs });
    // 1020 kg is 2248.715 lb.
    assert_eq!(months(&mut core, 60)[0], (2026, 2, 2, lbs(2248.715)));

    let mut empty = common::core();
    assert_eq!(months(&mut empty, 0), []);
}

#[test]
fn the_first_screen_shows_the_last_three_finished_workouts() {
    let mut core = core();
    let squat = || ("squat", "Squat", vec![work(Some(kg(100.0)), 5, None)]);
    for (at, id) in ["a", "b", "c", "d"].iter().enumerate() {
        finished_at(&mut core, id, START - (4 - at) as f64 * DAY, &[squat()]);
    }
    finished_at(&mut core, "away", START, &[squat()]);
    send(&mut core, "away", "away", vec![Change::Discard]);
    free(&mut core, "open", &[squat()]);
    let recent = home(&mut core).recent;
    assert_eq!(recent.iter().map(|card| card.id.as_str()).collect::<Vec<_>>(), ["d", "c", "b"]);
    assert_eq!(recent[0], history(&mut core, None, 1)[0]);
    assert_eq!(common::home(&mut common::core()).recent, []);
}

fn trends(core: &mut Core) -> Vec<LiftTrend> {
    home(core).trends
}

fn trend(
    id: &str,
    called: &str,
    e1rm: Weight,
    change_30d: Option<Weight>,
    sessions: u32,
    last_at: f64,
) -> LiftTrend {
    LiftTrend { exercise: name(id, called), e1rm, change_30d, sessions, last_at }
}

#[test]
fn a_milestone_lift_shows_its_best_estimate_of_30_days_and_the_change_from_the_30_before() {
    let mut core = core();
    start_with(&mut core, "r", GZCLP, &[("squat", 100.0)]);
    let now = clock();
    let ago = |days: f64| now - days * DAY;
    let one = |id: &'static str, called: &'static str, weight: f64, reps: u32, rpe: Option<f64>| {
        (id, called, vec![work(Some(kg(weight)), reps, rpe)])
    };
    // The 30 days before: the squat's best is 116.667 kg; the bench's, exactly 60 days ago.
    finished_at(&mut core, "s50", ago(50.0), &[one("squat", "Squat", 100.0, 5, None)]);
    finished_at(&mut core, "s40", ago(40.0), &[one("squat", "Squat", 110.0, 1, None)]);
    finished_at(&mut core, "b60", ago(60.0), &[one("bench_press", "Bench", 100.0, 5, None)]);
    // A millisecond older: too old to count.
    finished_at(&mut core, "b61", ago(60.0) - 1.0, &[one("bench_press", "Bench", 120.0, 5, None)]);
    // Only before: no trend.
    finished_at(&mut core, "o35", ago(35.0), &[one("overhead_press", "OHP", 60.0, 5, None)]);
    // The last 30 days: 122.5 kg is the squat's best; exactly 30 days ago counts.
    finished_at(
        &mut core,
        "s20",
        ago(20.0),
        &[one("squat", "Squat", 105.0, 5, None), one("bench_press", "Bench", 80.0, 5, None)],
    );
    finished_at(&mut core, "s30", ago(30.0), &[one("squat", "Squat", 100.0, 3, Some(9.0))]);
    // Twice in one workout is one session; skipped, warm-up, put away or open: nothing.
    free(
        &mut core,
        "s10",
        &[
            one("squat", "Squat", 100.0, 5, None),
            one("squat", "Squat", 90.0, 5, None),
            one("squat", "Squat", 200.0, 1, None),
            ("squat", "Squat", vec![(Role::Warmup, Some(did(Some(kg(200.0)), 1, None)))]),
        ],
    );
    send(&mut core, "s10", "skip", vec![Change::Skip { entry: "x3".into(), skipped: true }]);
    send(&mut core, "s10", "done", vec![Change::StartedAt { at: ago(10.0) }, Change::Finish]);
    finished_at(&mut core, "away", ago(5.0), &[one("squat", "Squat", 300.0, 1, None)]);
    send(&mut core, "away", "away", vec![Change::Discard]);
    free(&mut core, "open", &[one("squat", "Squat", 300.0, 1, None)]);

    // In the order of the program's lifts: squat, bench, deadlift, overhead press. The
    // changes are of the numbers as they are shown: 122.5 less 116.5, and 93.5 less 116.5.
    let expected = vec![
        trend("squat", "Squat", kg(122.5), Some(kg(6.0)), 3, ago(10.0)),
        trend("bench_press", "Bench Press", kg(93.333), Some(kg(-23.0)), 1, ago(20.0)),
    ];
    assert_eq!(trends(&mut core), expected);
    // In pounds, from the exact masses: 270 less 257.
    core.answer(Request::SetUnit { unit: WeightUnit::Lbs });
    let in_lbs = trends(&mut core);
    assert_eq!((in_lbs[0].e1rm, in_lbs[0].change_30d), (lbs(270.066), Some(lbs(13.0))));
    core.answer(Request::SetUnit { unit: WeightUnit::Kg });

    // Ten days on, the windows move: the squat 20 days ago is still recent, the one 50
    // days ago still counts before, the bench 60 days ago no longer does.
    wait(10.0 * DAY);
    assert_eq!(
        trends(&mut core),
        [
            trend("squat", "Squat", kg(122.5), Some(kg(6.0)), 2, ago(10.0)),
            trend("bench_press", "Bench Press", kg(93.333), None, 1, ago(20.0)),
        ]
    );
    // A millisecond later the workout 20 days ago is one of the 30 days before.
    wait(1.0);
    assert_eq!(
        trends(&mut core),
        [trend("squat", "Squat", kg(116.667), Some(kg(-6.0)), 1, ago(10.0))]
    );
}

#[test]
fn an_estimate_as_good_as_before_is_no_change_and_not_less_than_nothing() {
    let mut core = core();
    let now = clock();
    let bench = || ("bench_press", "Bench", vec![work(Some(kg(100.0)), 5, None)]);
    finished_at(&mut core, "before", now - 40.0 * DAY, &[bench()]);
    finished_at(&mut core, "after", now - DAY, &[bench()]);
    let change = trends(&mut core)[0].change_30d.unwrap();
    assert_eq!(change, kg(0.0));
    assert!(change.value.is_sign_positive());
}

/// One set of each exercise, a day ago.
fn one_of_each(core: &mut Core, exercises: &[&'static str]) {
    let now = clock();
    let each: Vec<Exercise> =
        exercises.iter().map(|id| (*id, *id, vec![work(Some(kg(100.0)), 1, None)])).collect();
    finished_at(core, "w", now - DAY, &each);
}

fn followed(core: &mut Core) -> Vec<String> {
    trends(core).into_iter().map(|trend| trend.exercise.id).collect()
}

#[test]
fn the_milestone_lifts_are_the_main_exercises_of_the_program_or_else_the_big_three() {
    let exercises = [
        "deadlift",
        "squat",
        "competition_squat",
        "bench_press",
        "chest_supported_row",
        "standing_barbell_press",
        "overhead_press",
    ];
    // No run: as 1.6, the squat, the bench press and the deadlift, in that order.
    let mut core = core();
    one_of_each(&mut core, &exercises);
    assert_eq!(followed(&mut core), ["squat", "bench_press", "deadlift"]);
    // A program whose lifts have no max of their own: the same.
    start_run(&mut core, "r1", SHENSHI, None);
    assert_eq!(followed(&mut core), ["squat", "bench_press", "deadlift"]);
    // GZCLP's lifts start its tracks.
    start_run(&mut core, "r2", GZCLP, None);
    assert_eq!(followed(&mut core), ["squat", "bench_press", "deadlift", "overhead_press"]);
    // TSA calls the squat `competition_squat`; it is the same lift. Its maxes of single
    // exercises are not milestones.
    start_run(&mut core, "r3", TSA, None);
    assert_eq!(followed(&mut core), ["squat", "bench_press", "deadlift"]);
    // Jacked & Tan has no exercise on the deadlift's own max, and another id for the press.
    start_run(&mut core, "r4", JACKED, None);
    assert_eq!(followed(&mut core), ["squat", "bench_press", "overhead_press"]);
}

#[test]
fn without_a_main_lift_every_lift_with_a_max_of_its_own_is_a_milestone_once() {
    use fittin_plan::program::{AtEnd, Lift, MaxKind, MaxSource, Text};
    let own = |id: &str| Lift {
        id: id.into(),
        name: Text::plain(id),
        max: MaxSource::Own(MaxKind::OneRepMax),
    };
    let day = vec![
        slot("push_press", "Push Press", "press", "3x5 80%", vec![]),
        slot("pendlay_row", "Pendlay Row", "row", "3x5 80%", vec![]),
        // Its first exercise is the push press too.
        slot("push_press", "Push Press", "press2", "3x5 70%", vec![]),
    ];
    let program = fittin_plan::program::Program {
        id: "own".into(),
        name: Text::plain("Own"),
        description: Text::default(),
        lifts: vec![own("press"), own("row"), own("press2")],
        tracks: vec![],
        blocks: vec![block("b", vec![vec![day]], &[])],
        at_end: AtEnd::Finish,
    };
    assert_eq!(fittin_plan::program::check(&program), vec![]);
    let dir = TempDir::new("own-lifts");
    let mut core = core_with(&dir, &program, &[]);
    one_of_each(&mut core, &["squat", "push_press", "pendlay_row"]);
    assert_eq!(followed(&mut core), ["push_press", "pendlay_row"]);
}
