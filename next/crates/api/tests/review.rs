//! The lifter's own review: some days next to those before them, sets against a max that
//! was measured, and the sets to look at once more.

mod common;

use common::*;
use fittin_api::Core;
use fittin_api::wire::{
    Change, Date, DateOrder, DoneSet, DropSet, ExerciseName, HistoryTable, IntensityReview,
    LeftOut, Observed, Outcome, PeriodReview, PlannedAim, QueueFilter, Reps, Request, Response,
    ReviewQueue, ReviewedOnly, Role, TableContent, Weight, WorkoutView,
};

/// The clock of the tests stands on 17 December 2025, in the evening in UTC.
fn date(day: u32) -> Date {
    Date { year: 2025, month: 12, day }
}

fn did(weight: f64, reps: u32, rpe: Option<f64>) -> DoneSet {
    DoneSet { weight: Some(kg(weight)), reps, rpe }
}

fn seen(outcome: Option<Outcome>, left: Option<u32>, setup: &str) -> Observed {
    Observed { left, outcome, standard_met: None, setup: setup.into() }
}

/// Adds exercise `entry` with these work sets, `<entry>s1`, `<entry>s2`, ..., to a workout.
fn lift(core: &mut Core, workout: &str, entry: &str, exercise: &str, sets: &[DoneSet]) {
    let name = ExerciseName { id: exercise.into(), name: exercise.into() };
    let mut changes = vec![Change::AddEntry { entry: entry.into(), after: None, exercise: name }];
    for (done, number) in sets.iter().zip(1..) {
        let set = format!("{entry}s{number}");
        let after = (number > 1).then(|| format!("{entry}s{}", number - 1));
        changes.push(Change::AddSet {
            entry: entry.into(),
            set: set.clone(),
            after,
            role: Role::Work,
            weight: None,
            reps: None,
        });
        changes.push(Change::Record { set, done: *done });
    }
    said(core, workout, &format!("add-{entry}"), changes);
}

/// Sends changes that all count.
fn said(core: &mut Core, workout: &str, id: &str, changes: Vec<Change>) -> WorkoutView {
    let view = send(core, workout, id, changes);
    assert_eq!(view.ignored, []);
    view
}

fn observe(set: &str, observed: Observed) -> Change {
    Change::Observe { set: set.into(), observed }
}

fn only(exercise: &str, setup: Option<&str>) -> Option<ReviewedOnly> {
    Some(ReviewedOnly { exercise: exercise.into(), setup: setup.map(str::to_string) })
}

fn period(first: Date, last: Date, only: Option<ReviewedOnly>, offset_minutes: i32) -> Request {
    Request::ReviewPeriod { first, last, only, offset_minutes }
}

fn reviewed(core: &mut Core, request: Request) -> PeriodReview {
    match core.answer(request) {
        Response::PeriodReview(review) => review,
        other => panic!("{other:?}"),
    }
}

/// Workouts, work sets, rated and hard ones, and the volume.
fn counts(work: &fittin_api::wire::PeriodWork) -> (u32, u32, u32, u32, Weight) {
    (work.workouts, work.work_sets, work.rated_sets, work.hard_sets, work.volume)
}

#[test]
fn some_days_stand_next_to_as_many_days_before_them() {
    let mut core = core();
    set_clock(START - 10.0 * DAY);
    start_workout(&mut core, "old", None);
    lift(&mut core, "old", "a", "squat", &[did(100.0, 5, None), did(100.0, 5, Some(8.0))]);
    lift(&mut core, "old", "b", "bench_press", &[did(80.0, 5, Some(7.5))]);
    lift(&mut core, "old", "c", "deadlift", &[did(200.0, 1, Some(9.0))]);
    let skip = Change::Skip { entry: "c".into(), skipped: true };
    said(&mut core, "old", "done", vec![skip, Change::Finish]);
    set_clock(START - 3.0 * DAY);
    start_workout(&mut core, "new", None);
    let sets = [did(105.0, 5, Some(8.5)), did(90.0, 8, Some(9.0)), did(80.0, 8, None)];
    lift(&mut core, "new", "a", "squat", &sets);
    // The reps left that the lifter counted go before the RPE, and a warm-up never counts.
    let warm_up = Change::AddSet {
        entry: "a".into(),
        set: "warm".into(),
        after: None,
        role: Role::Warmup,
        weight: None,
        reps: None,
    };
    let changes = vec![
        warm_up,
        Change::Record { set: "warm".into(), done: did(60.0, 5, Some(9.0)) },
        observe("as2", seen(None, Some(3), "SSB")),
        observe("as3", seen(None, Some(2), "")),
        Change::Drops {
            set: "as1".into(),
            done: vec![DropSet { weight: Some(kg(50.0)), reps: 10 }],
        },
        Change::Finish,
    ];
    said(&mut core, "new", "done", changes);
    set_clock(START);
    start_workout(&mut core, "open", None);
    lift(&mut core, "open", "a", "squat", &[did(100.0, 5, None)]);

    let review = reviewed(&mut core, period(date(11), date(17), None, 0));
    let (now, before) = (&review.now, &review.before);
    assert_eq!(
        (now.first, now.last, before.first, before.last),
        (date(11), date(17), date(4), date(10))
    );
    // 105 x 5 and 50 x 10, 90 x 8, 80 x 8.
    assert_eq!(counts(now), (1, 3, 3, 2, kg(2385.0)));
    assert_eq!(counts(before), (1, 3, 2, 1, kg(1400.0)));
    let sets: Vec<_> = now
        .sets
        .iter()
        .map(|one| (one.set.set.as_str(), one.number, one.rated, one.hard, one.volume))
        .collect();
    assert_eq!(
        sets,
        [
            ("as1", 1, true, true, kg(1025.0)),
            ("as2", 2, true, false, kg(720.0)),
            ("as3", 3, true, true, kg(640.0)),
        ]
    );
    let first = &now.sets[0];
    assert_eq!((first.set.workout.as_str(), first.set.at), ("new", START - 3.0 * DAY));
    assert_eq!((first.set.done, now.sets[1].observed.left), (did(105.0, 5, Some(8.5)), Some(3)));
    let hard: Vec<_> = before.sets.iter().map(|one| (one.rated, one.hard)).collect();
    assert_eq!(hard, [(true, false), (false, false), (true, true)], "the bench press stands first");
    // What there is to choose from.
    let known: Vec<_> = review
        .exercises
        .iter()
        .map(|one| (one.exercise.id.as_str(), one.setups.join("|")))
        .collect();
    assert_eq!(known, [("bench_press", String::new()), ("squat", "|SSB".into())]);

    for (chosen, sets) in [
        (only("squat", None), (3, 2)),
        (only("squat", Some("")), (2, 2)),
        (only("squat", Some("SSB")), (1, 0)),
        (only("bench_press", None), (0, 1)),
        (only("nope", None), (0, 0)),
    ] {
        let some = reviewed(&mut core, period(date(11), date(17), chosen, 0));
        assert_eq!((some.now.work_sets, some.before.work_sets), sets);
        assert_eq!(some.exercises, review.exercises, "always all of them");
    }
}

#[test]
fn a_day_is_a_day_where_the_lifter_is() {
    let mut core = core();
    // 19:33 in UTC is the next morning in Tokyo.
    start_workout(&mut core, "w", None);
    lift(&mut core, "w", "a", "squat", &[did(100.0, 5, None)]);
    said(&mut core, "w", "done", vec![Change::Finish]);
    let mut sets = |day, offset| {
        let review = reviewed(&mut core, period(date(day), date(day), None, offset));
        (review.now.work_sets, review.before.work_sets)
    };
    assert_eq!((sets(17, 0), sets(18, 0)), ((1, 0), (0, 1)));
    assert_eq!((sets(17, 540), sets(18, 540), sets(19, 540)), ((0, 0), (1, 0), (0, 1)));

    let mut answer = |first, last, offset| core.answer(period(first, last, None, offset));
    let year = Date { year: 2024, month: 12, day: 17 };
    assert!(matches!(answer(year, date(17), 0), Response::PeriodReview(_)), "366 days");
    let longer = Date { day: 16, ..year };
    refused(answer(longer, date(17), 0));
    refused(answer(date(17), date(16), 0));
    refused(answer(Date { month: 2, ..date(30) }, date(17), 0));
    refused(answer(date(1), date(32), 0));
    refused(answer(date(1), date(17), 10_000));
}

fn intensity(max: f64, at_least: f64) -> Request {
    Request::RelativeIntensity {
        first: date(1),
        last: date(17),
        only: only("squat", None).unwrap(),
        max: kg(max),
        at_least,
        offset_minutes: 0,
    }
}

#[test]
fn sets_are_weighed_against_a_max_that_was_measured() {
    let mut core = core();
    start_workout(&mut core, "w", None);
    let sets = [
        did(160.0, 5, None),
        did(150.0, 5, None),
        did(200.0, 1, None),
        did(210.0, 1, None),
        did(170.0, 3, None),
        did(165.0, 3, None),
        DoneSet { weight: None, reps: 20, rpe: None },
        did(133.4, 3, None),
    ];
    lift(&mut core, "w", "a", "squat", &sets);
    lift(&mut core, "w", "b", "bench_press", &[did(180.0, 5, None)]);
    let drops = vec![DropSet { weight: Some(kg(100.0)), reps: 8 }];
    let changes = vec![
        observe("as5", seen(Some(Outcome::Failed), None, "")),
        Change::Drops { set: "as6".into(), done: drops },
        Change::Finish,
    ];
    said(&mut core, "w", "done", changes);
    let mut ask = |request| -> IntensityReview {
        match core.answer(request) {
            Response::IntensityReview(review) => review,
            other => panic!("{other:?}"),
        }
    };
    let review = ask(intensity(200.0, 80.0));
    let sets: Vec<_> =
        review.sets.iter().map(|one| (one.percent, one.heavy, one.left_out)).collect();
    assert_eq!(
        sets,
        [
            (Some(80.0), true, None),
            (Some(75.0), false, None),
            (Some(100.0), true, Some(LeftOut::AtMax)),
            (Some(105.0), true, Some(LeftOut::AtMax)),
            (Some(85.0), false, Some(LeftOut::NotComparable)),
            (Some(82.5), false, Some(LeftOut::Drops)),
            (None, false, Some(LeftOut::NoWeight)),
            (Some(66.7), false, None),
        ]
    );
    // 5 / 20 + 5 / 25 + 3 / 33.3.
    assert_eq!((review.reps, review.inol), (7, Some(0.54)));
    assert_eq!(ask(intensity(200.0, 0.0)).reps, 5 + 5 + 1 + 1 + 3);
    assert_eq!(ask(intensity(200.0, 100.0)).reps, 2);
    // Every set is as heavy as this max: there is nothing to add up.
    let light = ask(intensity(130.0, 80.0));
    assert_eq!((light.reps, light.inol), (5 + 5 + 1 + 1 + 3, None));

    refused(core.answer(intensity(200.0, 100.1)));
    refused(core.answer(intensity(200.0, -1.0)));
    refused(core.answer(intensity(0.0, 80.0)));
    refused(core.answer(intensity(-5.0, 80.0)));
}

#[test]
fn a_set_of_seconds_has_no_volume_and_no_share_of_a_max() {
    let mut core = core();
    let table = HistoryTable {
        name: "old.csv".into(),
        content: TableContent::Text {
            text: "date,exercise,weight (kg),seconds\n2025-12-15,Squat,100,60\n".into(),
        },
        order: DateOrder::Clear,
        unit: None,
        columns: vec![],
    };
    let request = Request::ImportHistory { tables: vec![table], offset_minutes: 0 };
    assert!(
        matches!(core.answer(request), Response::HistoryPreview(done) if done.added.len() == 1)
    );
    let review = reviewed(&mut core, period(date(11), date(17), None, 0));
    assert_eq!(counts(&review.now), (1, 1, 0, 0, kg(0.0)));
    let Response::IntensityReview(review) = core.answer(intensity(200.0, 0.0)) else { panic!() };
    assert_eq!((review.reps, review.inol), (0, None));
    let set = &review.sets[0];
    assert_eq!((set.percent, set.left_out), (None, Some(LeftOut::NoWeight)));
    // So that 60 is not read as reps.
    assert!(set.set.timed);
}

fn queue(core: &mut Core, show: QueueFilter) -> ReviewQueue {
    match core.answer(Request::ReviewQueue { show }) {
        Response::ReviewQueue(queue) => queue,
        other => panic!("{other:?}"),
    }
}

fn mark(core: &mut Core, keys: Option<Vec<String>>, show: QueueFilter) -> ReviewQueue {
    match core.answer(Request::MarkReviewed { keys, show }) {
        Response::ReviewQueue(queue) => queue,
        other => panic!("{other:?}"),
    }
}

fn ids(queue: &ReviewQueue) -> Vec<&str> {
    queue.sets.iter().map(|one| one.key.split('/').nth(1).unwrap()).collect()
}

#[test]
fn sets_that_went_another_way_wait_to_be_looked_at() {
    let mut core = core();
    start_with(&mut core, "r", GZCLP, &[("squat", 100.0), ("bench", 80.0)]);
    let view = start_workout(&mut core, "w", Some(0));
    let entries = view.entries.iter();
    let work: Vec<_> =
        entries.flat_map(|entry| &entry.sets).filter(|set| set.role == Role::Work).collect();
    let id = |at: usize| work[at].id.clone();
    let planned = |at: usize| work[at].planned.as_ref().unwrap();
    let weight = weight_for(planned(0));
    let reps = reps_for(planned(0).reps);
    let done = |weight: Weight, reps| DoneSet { weight: Some(weight), reps, rpe: None };
    let record = |at: usize, done| Change::Record { set: id(at), done };
    let mut changes = as_planned(&view);
    // More than planned where the program asks for as many as go is no deviation.
    let most = (0..work.len()).find(|&at| matches!(planned(at).reps, Reps::Amrap { .. })).unwrap();
    let more = done(weight_for(planned(most)), reps_for(planned(most).reps) + 4);
    changes.extend([record(most, more), Change::Finish]);
    said(&mut core, "w", "all", changes);
    let empty = queue(&mut core, QueueFilter::All);
    assert_eq!((empty.all, empty.deviations, empty.notes, empty.sets.len()), (0, 0, 0, 0));

    // Lighter, fewer reps, not done, a note, and not to the standard.
    let lighter = kg(weight.value - 5.0);
    let [lift, note] = [most + 1, most + 2];
    assert!(most >= 2, "a lift has more than two sets");
    let low = Observed { standard_met: Some(false), ..seen(None, None, "") };
    let changes = vec![
        record(0, done(lighter, reps)),
        record(1, done(weight, reps + 1)),
        Change::Clear { set: id(most) },
        Change::NoteSet { set: id(lift), text: "fast".into() },
        observe(&id(note), low.clone()),
    ];
    said(&mut core, "w", "other", changes);
    let all = queue(&mut core, QueueFilter::All);
    assert_eq!((all.all, all.deviations, all.notes), (5, 4, 1));
    assert_eq!(ids(&all), [id(0), id(1), id(most), id(lift), id(note)]);
    let first = &all.sets[0];
    assert_eq!(
        first.planned,
        Some(PlannedAim { weight: Some(weight), reps: Reps::Fixed { reps } })
    );
    assert_eq!((first.done, first.number), (Some(done(lighter, reps)), 1));
    assert_eq!((first.workout.as_str(), first.exercise.id.as_str()), ("w", "squat"));
    assert_eq!((all.sets[2].done, all.sets[3].note.as_str()), (None, "fast"));
    assert_eq!((all.sets[4].observed.clone(), all.sets[3].deviates), (low, false));
    assert_eq!(ids(&queue(&mut core, QueueFilter::Notes)), [id(lift)]);
    let deviations = queue(&mut core, QueueFilter::Deviations);
    assert_eq!(ids(&deviations), [id(0), id(1), id(most), id(note)]);

    // Looked at: it is gone, and comes back when it is changed.
    let left = mark(&mut core, Some(vec![first.key.clone()]), QueueFilter::All);
    assert_eq!((left.all, ids(&left)[0]), (4, id(1).as_str()));
    let left = mark(&mut core, None, QueueFilter::Notes);
    assert_eq!((left.all, left.notes, left.sets.len()), (3, 0, 0));
    assert_eq!(queue(&mut core, QueueFilter::All).all, 3);
    said(&mut core, "w", "again", vec![record(0, done(lighter, reps + 1))]);
    let back = queue(&mut core, QueueFilter::All);
    assert_eq!((back.all, ids(&back)[0]), (4, id(0).as_str()));
    // A key that is not there marks nothing.
    assert_eq!(mark(&mut core, Some(vec![first.key.clone()]), QueueFilter::All).all, 4);

    // After 90 days nobody looks at it any more.
    wait(90.0 * DAY - HOUR);
    assert_eq!(queue(&mut core, QueueFilter::All).all, 4);
    wait(2.0 * HOUR);
    assert_eq!(queue(&mut core, QueueFilter::All).all, 0);
}

#[test]
fn as_many_as_go_is_at_least_what_was_asked_for() {
    let mut core = core();
    start_with(&mut core, "r", GZCLP, &[("squat", 100.0), ("bench", 80.0)]);
    let view = start_workout(&mut core, "w", Some(0));
    let last = view.entries[0].sets.last().unwrap();
    let Reps::Amrap { min, .. } = last.planned.as_ref().unwrap().reps else { panic!("{last:?}") };
    let weight = Some(weight_for(last.planned.as_ref().unwrap()));
    let mut changes = as_planned(&view);
    changes.push(Change::Finish);
    said(&mut core, "w", "all", changes);
    let mut waiting = |id: &str, reps: u32| {
        let done = DoneSet { weight, reps, rpe: None };
        said(&mut core, "w", id, vec![Change::Record { set: last.id.clone(), done }]);
        queue(&mut core, QueueFilter::Deviations).all
    };
    assert_eq!((waiting("least", min), waiting("fewer", min - 1)), (0, 1));
}

#[test]
fn a_set_that_was_looked_at_stays_so_in_the_next_version_of_the_app() {
    let mut core = core();
    start_workout(&mut core, "w", None);
    lift(&mut core, "w", "a", "squat", &[did(100.0, 5, Some(8.0))]);
    let note = Change::NoteSet { set: "as1".into(), text: "fast".into() };
    said(&mut core, "w", "note", vec![note, Change::Finish]);
    // Another key would bring back every set the lifter has looked at.
    assert_eq!(queue(&mut core, QueueFilter::All).sets[0].key, "w/as1/affd29b90b28dfb5");
}

#[test]
fn a_long_queue_shows_the_newest_and_counts_all() {
    let mut core = core();
    for (workout, sets) in [("old", 30), ("new", 30)] {
        start_workout(&mut core, workout, None);
        lift(&mut core, workout, "a", "squat", &vec![did(100.0, 5, None); sets]);
        let missed =
            |number| observe(&format!("as{number}"), seen(Some(Outcome::Missed), None, ""));
        let changes = (1..=sets).map(missed).chain([Change::Finish]);
        said(&mut core, workout, "done", changes.collect());
        wait(DAY);
    }
    let shown = queue(&mut core, QueueFilter::Deviations);
    assert_eq!((shown.sets.len(), shown.all, shown.deviations), (50, 60, 60));
    assert_eq!((shown.sets[0].workout.as_str(), shown.sets[30].workout.as_str()), ("new", "old"));
    assert_eq!(shown.sets[0].planned, None, "nobody planned it");
    assert_eq!(mark(&mut core, None, QueueFilter::Deviations).all, 0, "also those not shown");
}
