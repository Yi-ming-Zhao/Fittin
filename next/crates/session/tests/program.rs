//! `fittin_session` with a program: a workout started from a planned day, and the
//! finished workout given back to the program engine (design D1 and D2 of
//! openspec/changes/fittin-2-0; spec `workout-session`).

mod common;

use std::collections::BTreeSet;

use common::*;
use fittin_core::Rack;
use fittin_engine::run::{
    self, Checkpoint, Effect, Event, Performed, PlannedDay, SetDone, SlotDone, State, apply,
    plan_day, working_weight,
};
use fittin_plan::program::{
    AtEnd, Lift, MaxKind, MaxSource, Program, Reps, Role, Start as TrackStart, Text, Then, When,
};
use fittin_session::{Aim, Change, MAX_SETS, Record, Source, Start, Status, Workout, from_day};

fn own(id: &str, kind: MaxKind) -> Lift {
    Lift { id: id.into(), name: Text::plain(id), max: MaxSource::Own(kind) }
}

/// Two days a week for two weeks:
///
/// * day 1: squat at a share of its training max with a warm-up; bench on a track that
///   runs down a ladder of stages and ends with as many reps as possible; a deadlift top
///   set at RPE 8 with back-offs; rows and curls in a superset; planks;
/// * day 2: bench again.
fn gym_program() -> Program {
    let ladder = |next: &str| {
        vec![
            rule(When::AllSetsDone, vec![Then::Add(kg(5.0))]),
            rule(When::AnySetMissed, vec![Then::GoToStage(next.into())]),
        ]
    };
    let stages = vec![
        stage("5x3", "4x3 w, 1x3+ w", ladder("6x2")),
        stage("6x2", "5x2 w, 1x2+ w", ladder("5x3")),
    ];
    let tracks = vec![track("bench", TrackStart::Weight(kg(100.0)), stages)];
    let mut squat = slot("squat", Some("squat"), None, "wu 1x5 40%, 3x5 80%");
    squat.rest_seconds = Some(240);
    squat.note = Text::plain("brace");
    let mut row = slot("row", None, None, "3x10 40kg");
    row.superset = Some("A".into());
    let mut curl = slot("curl", None, None, "3x8-12");
    curl.superset = Some("A".into());
    let day1 = vec![
        squat,
        slot("bench", None, Some("bench"), ""),
        slot("deadlift", Some("deadlift"), None, "1x1 @8, 3x3 -10%"),
        row,
        curl,
        slot("plank", None, None, "2x30s"),
    ];
    let day2 = vec![slot("bench", None, Some("bench"), "")];
    let weeks = vec![week(vec![day1.clone(), day2.clone()]), week(vec![day1, day2])];
    let lifts = vec![own("squat", MaxKind::TrainingMax), own("deadlift", MaxKind::OneRepMax)];
    program(lifts, tracks, vec![block(weeks)], AtEnd::Finish)
}

fn first_state(program: &Program) -> State {
    let maxes = [("squat", kg(200.0)), ("deadlift", kg(250.0))];
    let checkpoint = Checkpoint {
        maxes: maxes.into_iter().map(|(lift, max)| (lift.to_string(), max)).collect(),
        ..Checkpoint::default()
    };
    run::start(program, &checkpoint)
}

fn planned_day(program: &Program, state: &State, day: u32) -> PlannedDay {
    plan_day(program, state, day_at(0, 0, day), &Rack::standard_kg()).unwrap()
}

/// The record of a workout started from day `day` as `state` plans it.
fn started(program: &Program, state: &State, day: u32) -> Record {
    let plan = planned_day(program, state, day);
    Record::new(format!("w{day}"), from_day(program, &plan, "run", 1_000))
}

fn push(record: &mut Record, changes: Vec<Change>) {
    let number = record.commands.len();
    assert!(record.push(command(&format!("k{number}"), 100_000 + number as i64, changes)));
}

/// The fewest reps that do what was asked.
fn least(reps: Reps) -> u32 {
    match reps {
        Reps::Fixed(reps) | Reps::Seconds(reps) => reps,
        Reps::Range { min, .. } | Reps::Amrap { min, .. } => min,
    }
}

/// A change that completes a set of `gym_program`'s first day as it was planned.
fn as_aimed_planned(set: &str) -> Change {
    let program = gym_program();
    let workout = started(&program, &first_state(&program), 0).workout();
    as_aimed(&workout, set)
}

/// `set` done as the lifter aimed, with the fewest reps asked for when no number was.
fn as_aimed(workout: &Workout, set: &str) -> Change {
    let (_, set) = workout.set(set).unwrap();
    let reps = set.aim.reps.or(set.planned.map(|planned| least(planned.reps))).unwrap_or(5);
    let done = Performed { weight: set.aim.weight, reps, rpe: None };
    Change::Record { set: set.id.clone(), done }
}

/// Every set of the workout done as aimed, one command each, then finished.
fn complete_all_and_finish(record: &mut Record) {
    let workout = record.workout();
    for set in workout.entries.iter().flat_map(|entry| &entry.sets) {
        push(record, vec![as_aimed(&workout, &set.id)]);
    }
    push(record, vec![Change::Finish]);
}

type Aims = Vec<(Option<f64>, Option<u32>)>;

fn aims(start: &Start) -> Vec<Aims> {
    let aim = |aim: &Aim| (aim.weight.map(|weight| weight.value()), aim.reps);
    start.entries.iter().map(|entry| entry.sets.iter().map(|set| aim(&set.aim)).collect()).collect()
}

#[test]
fn a_day_of_a_program_starts_with_every_set_as_it_was_suggested() {
    let program = gym_program();
    let plan = planned_day(&program, &first_state(&program), 0);
    let start = from_day(&program, &plan, "run", 1_000);
    assert_eq!(start.at, 1_000);
    assert_eq!(start.source, Some(Source { run: "run".into(), day: day_at(0, 0, 0) }));
    let entries = &start.entries;
    let ids: Vec<&str> = entries.iter().map(|entry| entry.id.as_str()).collect();
    assert_eq!(ids, ["e1", "e2", "e3", "e4", "e5", "e6"]);
    let exercises: Vec<&str> = entries.iter().map(|entry| entry.exercise.id.as_str()).collect();
    assert_eq!(exercises, ["squat", "bench", "deadlift", "row", "curl", "plank"]);
    let slots: Vec<Option<u32>> = entries.iter().map(|entry| entry.slot).collect();
    assert_eq!(slots, [Some(0), Some(1), Some(2), Some(3), Some(4), Some(5)]);
    let supersets: Vec<Option<&str>> =
        entries.iter().map(|entry| entry.superset.as_deref()).collect();
    assert_eq!(supersets, [None, None, None, Some("A"), Some("A"), None]);
    let rests: Vec<Option<u32>> = entries.iter().map(|entry| entry.rest_seconds).collect();
    assert_eq!(rests, [Some(240), None, None, None, None, None]);
    assert_eq!(entries[0].hint, Text::plain("brace"));
    assert!(entries[1..].iter().all(|entry| entry.hint.is_empty()));
    for entry in entries {
        assert_eq!(
            (entry.swapped_from.clone(), entry.skipped, entry.note.as_str()),
            (None, false, "")
        );
    }

    // Each set: its own id, and a copy of what was suggested, which the rules judge it by.
    for (entry, slot) in entries.iter().zip(&plan.slots) {
        assert_eq!(entry.sets.len(), slot.sets.len());
        for (index, (set, planned)) in entry.sets.iter().zip(&slot.sets).enumerate() {
            assert_eq!(set.id, format!("{}s{}", entry.id, index + 1));
            assert_eq!(set.role, planned.role);
            assert_eq!(set.planned, Some(planned.copy()));
            assert_eq!(set.back_off, planned.back_off);
            assert_eq!(set.aim.weight, planned.target.weight());
            assert_eq!((set.done, set.done_at, set.note.as_str()), (None, None, ""));
        }
    }
    assert_eq!(entries[0].sets[0].role, Role::Warmup);
    assert_eq!(entries[2].sets[0].planned.unwrap().rpe, Some(rpe(8.0)));
    assert_eq!(entries[1].sets[4].planned.unwrap().reps, Reps::Amrap { min: 3, cap: None });
    let shares: Vec<_> = entries[2].sets.iter().map(|set| set.back_off).collect();
    assert_eq!(shares, [None, Some(pct(90.0)), Some(pct(90.0)), Some(pct(90.0))]);

    // The aim is the suggestion; reps only where one number was asked for.
    let (back_off, amrap) = ((Some(207.5), Some(3)), (Some(100.0), None));
    assert_eq!(
        aims(&start),
        [
            vec![
                (Some(80.0), Some(5)),
                (Some(160.0), Some(5)),
                (Some(160.0), Some(5)),
                (Some(160.0), Some(5))
            ],
            vec![
                (Some(100.0), Some(3)),
                (Some(100.0), Some(3)),
                (Some(100.0), Some(3)),
                (Some(100.0), Some(3)),
                amrap
            ],
            vec![(Some(230.0), Some(1)), back_off, back_off, back_off],
            vec![(Some(40.0), Some(10)); 3],
            vec![(None, None); 3],
            vec![(None, Some(30)); 2],
        ]
    );
}

#[test]
fn a_day_is_found_by_its_block_week_and_day() {
    let program = gym_program();
    let state = first_state(&program);
    // The second week's first day, from a plan that says so.
    let mut plan = planned_day(&program, &state, 0);
    plan.day = day_at(0, 1, 0);
    let start = from_day(&program, &plan, "run", 0);
    assert_eq!(start.entries.len(), 6);
    // The first week's second day has one slot: the plan's other slots are not in it.
    plan.day = day_at(0, 0, 1);
    let start = from_day(&program, &plan, "run", 0);
    assert_eq!(start.entries.len(), 1);
    assert_eq!(start.entries[0].exercise.id, "bench");
    // A day that is not there starts with nothing, from that day.
    for missing in [day_at(1, 0, 0), day_at(0, 2, 0), day_at(0, 0, 2)] {
        plan.day = missing;
        let start = from_day(&program, &plan, "run", 0);
        assert_eq!(start.entries, vec![]);
        assert_eq!(start.source.unwrap().day, missing);
    }
}

#[test]
fn the_sets_like_one_and_the_back_offs_of_a_top_set_are_those_not_done_yet() {
    let program = gym_program();
    let plan = planned_day(&program, &first_state(&program), 0);
    let workout = Record::new("w", from_day(&program, &plan, "run", 0)).workout();
    let ids = |sets: Vec<&fittin_session::Set>| -> Vec<String> {
        sets.into_iter().map(|set| set.id.clone()).collect()
    };
    assert_eq!(ids(workout.same_plan_after("e1s2")), ["e1s3", "e1s4"]);
    assert_eq!(ids(workout.same_plan_after("e1s3")), ["e1s4"]);
    assert_eq!(ids(workout.same_plan_after("e1s4")), Vec::<String>::new());
    // A warm-up is planned unlike the work sets.
    assert_eq!(ids(workout.same_plan_after("e1s1")), Vec::<String>::new());
    // The last bench set asks for as many reps as possible: another plan.
    assert_eq!(ids(workout.same_plan_after("e2s1")), ["e2s2", "e2s3", "e2s4"]);
    assert_eq!(ids(workout.same_plan_after("e3s1")), Vec::<String>::new());
    assert_eq!(ids(workout.same_plan_after("e3s2")), ["e3s3", "e3s4"]);
    assert_eq!(ids(workout.same_plan_after("nope")), Vec::<String>::new());

    let back_offs = |workout: &Workout, set: &str| -> Vec<(String, f64)> {
        let found = workout.back_offs_of(set).into_iter();
        found.map(|(set, share)| (set.id.clone(), f64::from(share))).collect()
    };
    assert_eq!(
        back_offs(&workout, "e3s1"),
        [("e3s2".to_string(), 90.0), ("e3s3".to_string(), 90.0), ("e3s4".to_string(), 90.0)]
    );
    // A back-off, a warm-up, a set without back-offs and no set have none.
    for set in ["e3s2", "e1s1", "e1s2", "e2s4", "nope"] {
        assert_eq!(back_offs(&workout, set), [], "{set}");
    }

    // Sets that are done are not offered.
    let mut record = Record::new("w", from_day(&program, &plan, "run", 0));
    push(&mut record, vec![as_aimed(&workout, "e1s3"), as_aimed(&workout, "e3s3")]);
    let workout = record.workout();
    assert_eq!(ids(workout.same_plan_after("e1s2")), ["e1s4"]);
    assert_eq!(ids(workout.same_plan_after("e3s2")), ["e3s4"]);
    assert_eq!(
        back_offs(&workout, "e3s1"),
        [("e3s2".to_string(), 90.0), ("e3s4".to_string(), 90.0)]
    );
    // Done or not, the top set has its back-offs.
    push(&mut record, vec![as_aimed(&workout, "e3s1")]);
    assert_eq!(back_offs(&record.workout(), "e3s1").len(), 2);
}

/// Scenario "Weight of one set": the back-off sets keep their own weights unless the
/// lifter asks for the change.
#[test]
fn weight_of_one_set_changes_the_back_offs_only_when_the_lifter_asks() {
    let program = gym_program();
    let plan = planned_day(&program, &first_state(&program), 0);
    let mut record = Record::new("w", from_day(&program, &plan, "run", 0));
    push(
        &mut record,
        vec![Change::Aim { set: "e3s1".into(), weight: Some(kg(240.0)), reps: Some(1) }],
    );
    let workout = record.workout();
    let weights = |workout: &Workout, entry: &str| -> Vec<f64> {
        let sets = &workout.entry(entry).unwrap().sets;
        sets.iter().map(|set| set.aim.weight.unwrap().value()).collect()
    };
    assert_eq!(weights(&workout, "e3"), [240.0, 207.5, 207.5, 207.5]);

    // Asked for: each back-off at its share of the new top set, in one command.
    let top = workout.set("e3s1").unwrap().1.aim.weight.unwrap();
    let changes = workout
        .back_offs_of("e3s1")
        .into_iter()
        .map(|(set, share)| Change::Aim {
            set: set.id.clone(),
            weight: Some(share.of(top.mass()).to_weight(top.unit())),
            reps: set.aim.reps,
        })
        .collect();
    push(&mut record, changes);
    assert_eq!(weights(&record.workout(), "e3"), [240.0, 216.0, 216.0, 216.0]);
    // Undone together.
    push(&mut record, vec![undo("k1")]);
    assert_eq!(weights(&record.workout(), "e3"), [240.0, 207.5, 207.5, 207.5]);

    // "The remaining sets like this one" leaves the warm-up and the sets before alone.
    let workout = record.workout();
    let changes = std::iter::once("e1s3")
        .chain(workout.same_plan_after("e1s3").into_iter().map(|set| set.id.as_str()))
        .map(|set| Change::Aim { set: set.into(), weight: Some(kg(150.0)), reps: Some(5) })
        .collect();
    push(&mut record, changes);
    assert_eq!(weights(&record.workout(), "e1"), [80.0, 160.0, 150.0, 150.0]);
}

#[test]
fn a_finished_workout_moves_the_program_like_the_day_it_was_started_from() {
    let program = gym_program();
    let mut state = first_state(&program);
    let mut record = started(&program, &state, 0);
    complete_all_and_finish(&mut record);
    let workout = record.workout();
    assert_eq!(workout.status(), Status::Finished);
    assert_eq!(record.replay().ignored, vec![]);

    let done = workout.done().unwrap();
    assert_eq!((done.id.as_str(), done.day), ("w0", day_at(0, 0, 0)));
    let slots: Vec<u32> = done.slots.iter().map(|slot| slot.slot).collect();
    assert_eq!(slots, [0, 1, 2, 3, 4, 5]);
    // Every set with what was planned for it and what was done.
    let plan = planned_day(&program, &first_state(&program), 0);
    for (slot, planned) in done.slots.iter().zip(&plan.slots) {
        let copies: Vec<_> = planned.sets.iter().map(|set| (set.role, Some(set.copy()))).collect();
        let found: Vec<_> = slot.sets.iter().map(|set| (set.role, set.planned)).collect();
        assert_eq!(found, copies);
        assert!(slot.sets.iter().all(|set| set.done.is_some()));
    }
    assert_eq!(done.slots[1].sets[4].done, Some(did(100.0, 3)));
    assert_eq!(done.slots[2].sets[1].done, Some(did(207.5, 3)));
    let plank = Performed { weight: None, reps: 30, rpe: None };
    assert_eq!(done.slots[5].sets[0].done, Some(plank));

    let effects = apply(&program, &mut state, &Event::Workout(done));
    assert_eq!(
        effects,
        [
            Effect::Rule { track: "bench".into(), stage: "5x3".into(), rule: 0 },
            Effect::Working { track: "bench".into(), from: Some(kg(100.0)), to: kg(105.0) },
            Effect::DayDone(day_at(0, 0, 0)),
        ]
    );
    assert_eq!(state.done_days, BTreeSet::from([0]));
    assert_eq!(working_weight(&program, &state, "bench"), Some(kg(105.0)));
    // The next bench day is planned from there.
    let next = planned_day(&program, &state, 1);
    assert_eq!(next.slots[0].sets[0].target.weight(), Some(kg(105.0)));
}

/// What became of the bench track and the week after day 1 was trained: `first` is
/// done to the workout, then every set that is not done yet is done as aimed, except
/// those in `leave`.
fn bench_after(first: Vec<Vec<Change>>, leave: &[&str]) -> (Option<f64>, String, BTreeSet<u32>) {
    let program = gym_program();
    let mut state = first_state(&program);
    let mut record = started(&program, &state, 0);
    for changes in first {
        push(&mut record, changes);
    }
    let workout = record.workout();
    for set in workout.entries.iter().flat_map(|entry| &entry.sets) {
        if set.done.is_none() && !leave.contains(&set.id.as_str()) {
            push(&mut record, vec![as_aimed(&workout, &set.id)]);
        }
    }
    push(&mut record, vec![Change::Finish]);
    assert_eq!(record.replay().ignored, vec![]);
    apply(&program, &mut state, &Event::Workout(record.workout().done().unwrap()));
    let bench = &state.tracks["bench"];
    (bench.weight.map(|weight| weight.value()), bench.stage.clone(), state.done_days)
}

#[test]
fn an_exercise_swapped_skipped_or_removed_leaves_the_planned_lift_as_it_was() {
    let swap = || Change::Swap {
        entry: "e2".into(),
        exercise: exercise("dumbbell-press"),
        rest: "r".into(),
    };
    let first_two = || vec![as_aimed_planned("e2s1"), as_aimed_planned("e2s2")];
    let day = BTreeSet::from([0]);
    let moved = (Some(105.0), "5x3".to_string(), day.clone());
    // Never trained: no weight of its own yet, first stage.
    let untouched = (None, "5x3".to_string(), day.clone());
    assert_eq!(bench_after(vec![], &[]), moved);
    // Without a swap, two sets of five are a session that missed: the ladder goes down.
    let missed = (Some(100.0), "6x2".to_string(), day.clone());
    assert_eq!(bench_after(vec![first_two()], &["e2s3", "e2s4", "e2s5"]), missed);

    assert_eq!(bench_after(vec![vec![swap()]], &[]), untouched);
    assert_eq!(bench_after(vec![first_two(), vec![swap()]], &[]), untouched);
    assert_eq!(bench_after(vec![first_two(), vec![swap()]], &["e2s3", "e2s4", "e2s5"]), untouched);
    // Skipped, even with its sets done.
    let skip = Change::Skip { entry: "e2".into(), skipped: true };
    assert_eq!(bench_after(vec![vec![skip]], &[]), untouched);
    assert_eq!(bench_after(vec![vec![Change::RemoveEntry { entry: "e2".into() }]], &[]), untouched);
    // Skipped, then not after all.
    let skips = vec![
        Change::Skip { entry: "e2".into(), skipped: true },
        Change::Skip { entry: "e2".into(), skipped: false },
    ];
    assert_eq!(bench_after(vec![skips], &[]), moved);
}

#[test]
fn sets_and_exercises_the_lifter_adds_are_not_judged() {
    let day = BTreeSet::from([0]);
    let moved = (Some(105.0), "5x3".to_string(), day.clone());
    let add_set = Change::AddSet {
        entry: "e2".into(),
        set: "x".into(),
        after: Some("e2s5".into()),
        role: Role::Work,
        weight: Some(kg(120.0)),
        reps: Some(10),
    };
    // A set added to the bench and not done, or done poorly.
    assert_eq!(bench_after(vec![vec![add_set.clone()]], &["x"]), moved);
    assert_eq!(bench_after(vec![vec![add_set, complete("x", did(20.0, 1))]], &[]), moved);
    // An exercise added and done poorly.
    let added = vec![
        Change::AddEntry {
            entry: "x".into(),
            after: Some("e2".into()),
            exercise: exercise("bench"),
        },
        Change::AddSet {
            entry: "x".into(),
            set: "x1".into(),
            after: None,
            role: Role::Work,
            weight: None,
            reps: None,
        },
        complete("x1", did(20.0, 1)),
    ];
    assert_eq!(bench_after(vec![added], &[]), moved);
}

/// Current behaviour, a question for the design: a planned set the lifter removed is not
/// there for the rules, so the others can make "all sets done" true.
#[test]
fn a_planned_set_that_was_removed_is_not_judged_as_missed() {
    let removed = vec![Change::RemoveSet { set: "e2s5".into() }];
    assert_eq!(
        bench_after(vec![removed], &[]),
        (Some(105.0), "5x3".to_string(), BTreeSet::from([0]))
    );
    let left = bench_after(vec![], &["e2s5"]);
    assert_eq!(left, (Some(100.0), "6x2".to_string(), BTreeSet::from([0])));
}

/// Scenario "Swap to a bodyweight exercise": the workout finishes normally and the
/// planned lift keeps its progress.
#[test]
fn swap_to_a_bodyweight_exercise_finishes_normally_and_the_lift_keeps_its_progress() {
    let program = gym_program();
    let mut state = first_state(&program);
    let mut record = started(&program, &state, 0);
    complete_all_and_finish(&mut record);
    apply(&program, &mut state, &Event::Workout(record.workout().done().unwrap()));
    assert_eq!(working_weight(&program, &state, "bench"), Some(kg(105.0)));

    // Day 2: the bench becomes push-ups, done without any weight.
    let mut record = started(&program, &state, 1);
    push(
        &mut record,
        vec![Change::Swap { entry: "e1".into(), exercise: exercise("push-up"), rest: "r".into() }],
    );
    let workout = record.workout();
    for set in &workout.entry("e1").unwrap().sets {
        // As many as possible in the last set: no number to aim at.
        let reps = (set.id != "e1s5").then_some(3);
        assert_eq!(set.aim, Aim { weight: None, reps });
        let reps = if set.id == "e1s5" { 25 } else { 20 };
        push(&mut record, vec![complete(&set.id, Performed { weight: None, reps, rpe: None })]);
    }
    push(&mut record, vec![Change::Finish]);
    let workout = record.workout();
    assert_eq!(record.replay().ignored, vec![]);
    assert_eq!(workout.status(), Status::Finished);
    let done = workout.done().unwrap();
    assert_eq!(done.slots, vec![]);
    let effects = apply(&program, &mut state, &Event::Workout(done));
    // The day is done and with it the week; the bench is where it was.
    assert_eq!(effects[0], Effect::DayDone(day_at(0, 0, 1)));
    assert_eq!(state.week, day_at(0, 1, 0).week);
    assert_eq!(state.tracks["bench"].weight, Some(kg(105.0)));
    assert_eq!(state.tracks["bench"].stage, "5x3");
    let next = planned_day(&program, &state, 1);
    assert_eq!(next.slots[0].sets[0].target.weight(), Some(kg(105.0)));
}

#[test]
fn only_a_finished_workout_from_a_program_goes_to_the_engine() {
    let program = gym_program();
    let state = first_state(&program);
    let mut record = started(&program, &state, 0);
    push(&mut record, vec![complete("e1s1", did(80.0, 5))]);
    assert_eq!(record.workout().done(), None);
    push(&mut record, vec![Change::Finish]);
    let done = record.workout().done().unwrap();
    assert_eq!(done.slots.len(), 6);
    assert_eq!(done.slots[0].sets[0].done, Some(did(80.0, 5)));
    assert_eq!(done.slots[0].sets[1].done, None);
    push(&mut record, vec![Change::Discard]);
    assert_eq!(record.workout().done(), None);
    push(&mut record, vec![Change::Restore]);
    assert_eq!(record.workout().done(), Some(done.clone()));
    push(&mut record, vec![Change::Reopen]);
    assert_eq!(record.workout().done(), None);

    // A workout that was not started from a program moves nothing.
    let free =
        Start { source: None, ..from_day(&program, &planned_day(&program, &state, 0), "run", 0) };
    let mut record = Record::new("free", free);
    complete_all_and_finish(&mut record);
    assert_eq!(record.workout().status(), Status::Finished);
    assert_eq!(record.workout().done(), None);
}

#[test]
fn the_engine_gets_the_planned_exercises_in_the_order_they_are_on_screen() {
    let program = gym_program();
    let mut record = started(&program, &first_state(&program), 0);
    push(
        &mut record,
        vec![
            Change::Move { entry: "e3".into(), after: None },
            Change::AddEntry {
                entry: "x".into(),
                after: Some("e1".into()),
                exercise: exercise("dip"),
            },
            Change::AddSet {
                entry: "x".into(),
                set: "x1".into(),
                after: None,
                role: Role::Work,
                weight: None,
                reps: Some(8),
            },
            Change::AddSet {
                entry: "e1".into(),
                set: "y".into(),
                after: Some("e1s4".into()),
                role: Role::Work,
                weight: Some(kg(140.0)),
                reps: Some(8),
            },
            complete("y", did(140.0, 8)),
            Change::Finish,
        ],
    );
    let done = record.workout().done().unwrap();
    let slots: Vec<u32> = done.slots.iter().map(|slot| slot.slot).collect();
    assert_eq!(slots, [2, 0, 1, 3, 4, 5]);
    let squat = &done.slots[1].sets;
    assert_eq!(squat.len(), 5);
    assert_eq!(squat[4], SetDone { role: Role::Work, planned: None, done: Some(did(140.0, 8)) });
    assert_eq!(
        done.slots[0],
        SlotDone {
            slot: 2,
            sets: record
                .workout()
                .entry("e3")
                .unwrap()
                .sets
                .iter()
                .map(|set| SetDone { role: set.role, planned: set.planned, done: None })
                .collect(),
        }
    );
}

/// Scenario "Plan changes during a workout": every recorded set is still there and the
/// workout can be finished.
#[test]
fn plan_changes_during_a_workout_leave_every_recorded_set_and_it_can_be_finished() {
    let program = gym_program();
    let mut state = first_state(&program);
    let mut record = started(&program, &state, 0);
    let workout = record.workout();
    for set in ["e1s1", "e1s2", "e2s1", "e3s1", "e6s1"] {
        push(&mut record, vec![as_aimed(&workout, set)]);
    }
    let before = record.workout();

    // Meanwhile the plan changes: other squat sets, no planks, a new track start, and
    // another bench stage. The record holds nothing of the plan, so nothing changes.
    let mut edited = program.clone();
    let day = &mut edited.blocks[0].weeks[0].days[0];
    day.slots[0].sets = fittin_plan::program::sets::parse("5x5 70%").unwrap();
    day.slots.remove(5);
    edited.tracks[0].start = TrackStart::Weight(kg(60.0));
    edited.tracks[0].stages.remove(0);
    let replanned = planned_day(&edited, &state, 0);
    assert_ne!(replanned, planned_day(&program, &state, 0));
    assert_eq!(record.workout(), before);
    assert_eq!(
        serde_json::from_str::<Record>(&serde_json::to_string(&record).unwrap()).unwrap().workout(),
        before
    );

    push(&mut record, vec![Change::Finish]);
    let workout = record.workout();
    assert_eq!(workout.status(), Status::Finished);
    for set in ["e1s1", "e1s2", "e2s1", "e3s1", "e6s1"] {
        assert_eq!(workout.set(set).unwrap().1.done, before.set(set).unwrap().1.done);
        assert!(workout.set(set).unwrap().1.done.is_some());
    }
    // The engine judges it by the copies it carries; the slot that is gone is passed by.
    let effects = apply(&edited, &mut state, &Event::Workout(workout.done().unwrap()));
    assert!(effects.contains(&Effect::Ignored(run::Ignored::NoSuchSlot)), "{effects:?}");
    assert!(effects.contains(&Effect::DayDone(day_at(0, 0, 0))), "{effects:?}");
}

/// Current behaviour, a question for the design: a slot of a checked program may have
/// 20 groups of 99 sets, and the start keeps every one of them, more than `MAX_SETS`.
/// The lifter cannot add another set to such an exercise.
#[test]
fn a_start_keeps_every_planned_set_even_more_than_max_sets() {
    let mut program = gym_program();
    let groups = fittin_plan::program::sets::parse("99x1 40kg, 99x1 40kg").unwrap();
    program.blocks[0].weeks[0].days[0].slots[3].sets = groups;
    assert_eq!(fittin_plan::program::check(&program), vec![]);
    let start = from_day(&program, &planned_day(&program, &first_state(&program), 0), "run", 0);
    assert_eq!(start.entries[3].sets.len(), 198);
    assert!(start.entries[3].sets.len() > MAX_SETS);
    let mut record = Record::new("w", start);
    let add = Change::AddSet {
        entry: "e4".into(),
        set: "x".into(),
        after: None,
        role: Role::Work,
        weight: None,
        reps: None,
    };
    push(&mut record, vec![add]);
    assert_eq!(whys(&record.replay()), [fittin_session::Why::TooMany]);
}

/// The start of a one-slot day with these sets, planned without a rack.
fn one_slot(sets: &str) -> (PlannedDay, Workout) {
    let lifts = vec![own("bench", MaxKind::OneRepMax)];
    let day = vec![slot("bench", Some("bench"), None, sets)];
    let program = program(lifts, vec![], vec![block(vec![week(vec![day])])], AtEnd::Finish);
    let checkpoint = Checkpoint {
        maxes: [("bench".to_string(), kg(150.0))].into_iter().collect(),
        ..Checkpoint::default()
    };
    let state = run::start(&program, &checkpoint);
    let plan = plan_day(&program, &state, day_at(0, 0, 0), &run::NoRack).unwrap();
    let workout = Record::new("w", from_day(&program, &plan, "run", 0)).workout();
    (plan, workout)
}

fn ids(sets: Vec<&fittin_session::Set>) -> Vec<&str> {
    sets.into_iter().map(|set| set.id.as_str()).collect()
}

#[test]
fn back_offs_pass_by_warm_ups_and_stop_at_the_next_set_that_is_not_one() {
    let (_, workout) = one_slot("1x1 120kg, wu 1x3 60kg, 2x3 -10%, 1x5 100kg, 1x5 -20%");
    let back_offs = |set: &str| -> Vec<&str> {
        workout.back_offs_of(set).into_iter().map(|(set, _)| set.id.as_str()).collect()
    };
    assert_eq!(back_offs("e1s1"), ["e1s3", "e1s4"]);
    assert_eq!(back_offs("e1s5"), ["e1s6"]);
    assert_eq!(workout.back_offs_of("e1s6"), []);
    let (_, share) = workout.back_offs_of("e1s5")[0];
    assert_eq!(share, pct(80.0));
}

/// Current behaviour, a question for the design: the engine plans a back-off from the
/// heaviest top set before it, `back_offs_of` gives it to the last top set before it.
/// They differ when a lighter top set follows a heavier one.
#[test]
fn back_offs_belong_to_the_last_top_set_before_them_and_the_engine_plans_from_the_heaviest() {
    let (plan, workout) = one_slot("1x1 120kg, 1x1 110kg, 2x3 -10%");
    let weights: Vec<f64> =
        plan.slots[0].sets.iter().map(|set| set.target.weight().unwrap().value()).collect();
    // 90 % of 120 kg, not of 110 kg.
    assert_eq!(weights, [120.0, 110.0, 108.0, 108.0]);
    assert_eq!(workout.back_offs_of("e1s1"), []);
    let found: Vec<&str> =
        workout.back_offs_of("e1s2").into_iter().map(|(set, _)| set.id.as_str()).collect();
    assert_eq!(found, ["e1s3", "e1s4"]);
}

/// Current behaviour, a question for the design: in "sets until RPE 9" the later sets may
/// be left out, so they are not planned "exactly like" the first one, and changing the
/// first does not offer them.
#[test]
fn the_sets_after_the_first_of_sets_until_an_rpe_are_not_offered_with_it() {
    let (plan, workout) = one_slot("<=4x3 @9");
    let sets = &plan.slots[0].sets;
    assert_eq!(sets.iter().map(|set| set.optional).collect::<Vec<_>>(), [false, true, true, true]);
    assert!(sets.iter().all(|set| set.target.weight() == sets[0].target.weight()));
    assert_eq!(ids(workout.same_plan_after("e1s1")), Vec::<&str>::new());
    assert_eq!(ids(workout.same_plan_after("e1s2")), ["e1s3", "e1s4"]);
}

#[test]
fn sets_the_lifter_added_are_like_each_other() {
    let (_, workout) = one_slot("3x5 100kg");
    let mut record =
        Record::new("w", Start { entries: workout.entries.clone(), ..Start::default() });
    let add = |set: &str, role: Role| Change::AddSet {
        entry: "e1".into(),
        set: set.into(),
        after: Some("e1s3".into()),
        role,
        weight: Some(kg(80.0)),
        reps: Some(8),
    };
    // In order: e1s1 to e1s3, then c, w, b, a.
    push(
        &mut record,
        vec![
            add("a", Role::Work),
            add("b", Role::Work),
            add("w", Role::Warmup),
            add("c", Role::Work),
        ],
    );
    let workout = record.workout();
    assert_eq!(set_ids(&workout, "e1"), ["e1s1", "e1s2", "e1s3", "c", "w", "b", "a"]);
    assert_eq!(ids(workout.same_plan_after("c")), ["b", "a"]);
    assert_eq!(ids(workout.same_plan_after("w")), Vec::<&str>::new());
    assert_eq!(ids(workout.same_plan_after("e1s1")), ["e1s2", "e1s3"]);
}
