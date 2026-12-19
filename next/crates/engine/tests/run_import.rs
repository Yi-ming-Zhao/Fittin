//! `run::import`: where a 1.x plan in progress stood, as the checkpoint of a 2.0 run.

mod common;

use std::collections::BTreeMap;

use common::{kg, lbs};
use fittin_engine::ProgramInstance;
use fittin_engine::run::{Checkpoint, TrackAt, WeekRef, import, next_day, start};
use fittin_plan::program::check;
use fittin_plan::{PlanTemplate, decode};
use serde_json::{Value, json};

fn plan(fields: Value, workouts: Value) -> PlanTemplate {
    let mut value = json!({ "id": "t", "name": "T", "description": "",
        "phases": [{ "id": "p", "name": "P", "workouts": workouts }] });
    value.as_object_mut().unwrap().extend(fields.as_object().unwrap().clone());
    decode(&value.to_string()).expect("the test plan decodes")
}

fn workout(id: &str, exercises: Value) -> Value {
    json!({ "id": id, "name": id, "exercises": exercises })
}

fn exercise(id: &str, fields: Value, stages: Value) -> Value {
    let mut value = json!({ "id": id, "exerciseId": id, "name": id, "stages": stages });
    value.as_object_mut().unwrap().extend(fields.as_object().unwrap().clone());
    value
}

/// A stage of three sets of five at the base weight, or at RPE 8 from the table.
fn stage(id: &str, from_table: bool, rules: Value) -> Value {
    let set = match from_table {
        true => json!({ "targetReps": 5, "intensity": 1.0, "targetRpe": 8.0 }),
        false => json!({ "targetReps": 5, "intensity": 1.0 }),
    };
    json!({ "id": id, "name": id, "sets": [set.clone(), set.clone(), set], "rules": rules })
}

fn raise() -> Value {
    json!([{ "condition": "on_success", "actions": [{ "type": "ADD_WEIGHT", "amount": 2.5 }] }])
}

fn state(exercise: &str, base: f64, stage: &str) -> Value {
    json!({ "workoutId": "a", "exerciseId": exercise, "exerciseName": exercise,
            "baseWeight": base, "currentStageId": stage })
}

fn instance(index: usize, maxes: Value, progress: Value, states: Value) -> ProgramInstance {
    serde_json::from_value(json!({
        "instanceId": "i", "templateId": "t", "currentWorkoutIndex": index,
        "trainingMaxProfile": maxes, "engineState": progress, "states": states,
    }))
    .expect("the test instance decodes")
}

fn week(round: u32, block: u32, week: u32) -> WeekRef {
    WeekRef { round, block, week }
}

/// Four weeks, three days. Only the first day has anything on it.
fn periodized() -> PlanTemplate {
    let none = json!({});
    let weeks = |from_table: bool, rules: fn() -> Value| {
        json!([
            stage("w1", from_table, rules()),
            stage("w2", from_table, rules()),
            stage("w3", from_table, rules()),
            stage("w4", from_table, rules()),
        ])
    };
    let no_rules = || json!([]);
    plan(
        json!({ "engineFamily": "periodized_tm", "requiredTrainingMaxKeys": ["squat", "bench"] }),
        json!([
            workout(
                "a",
                json!([
                    // The main lift, a variation with a rule of its own, and a share of it.
                    exercise(
                        "squat",
                        json!({ "trainingMaxLift": "squat" }),
                        weeks(false, no_rules)
                    ),
                    exercise(
                        "pause",
                        json!({ "exerciseId": "pause_squat", "trainingMaxLift": "squat",
                    "trainingMaxMultiplier": 0.8 }),
                        weeks(false, raise)
                    ),
                    exercise(
                        "front",
                        json!({ "trainingMaxLift": "squat", "trainingMaxMultiplier": 0.7 }),
                        weeks(false, no_rules)
                    ),
                    // Pounds: a main lift and a lift whose base weight stood for its max.
                    exercise(
                        "bench",
                        json!({ "trainingMaxLift": "bench", "loadUnit": "lbs" }),
                        weeks(false, no_rules)
                    ),
                    exercise("row", json!({ "loadUnit": "lbs" }), weeks(true, no_rules)),
                    // A working weight; a lift that is not weighed; a slot without stages.
                    exercise("curl", none.clone(), weeks(false, no_rules)),
                    exercise("plank", json!({ "loadUnit": "bodyweight" }), weeks(false, no_rules)),
                    exercise("nothing", none.clone(), json!([])),
                    exercise("calf", none.clone(), weeks(false, no_rules)),
                ])
            ),
            workout("b", json!([exercise("row", none.clone(), weeks(true, no_rules))])),
            workout("c", json!([exercise("curl", none.clone(), weeks(false, no_rules))])),
        ]),
    )
}

fn periodized_states() -> Value {
    json!([
        state("squat", 126.0, "w2"),
        state("pause", 100.0, "w2"),
        state("front", 87.5, "w2"),
        state("bench", 200.0, "w2"),
        state("row", 135.0, "w2"),
        state("curl", 22.5, "w2"),
        state("plank", 0.0, "w2"),
        state("calf", 0.0, "w2"),
    ])
}

#[test]
fn a_periodized_plan_keeps_its_maxes_its_weights_and_its_week() {
    let template = periodized();
    let maxes = json!({ "squat": 140.0, "bench": 225.0, "deadlift": 180.0, "zero": 0.0 });
    let progress = json!({ "currentWeekIndex": 1 });
    let imported = import(&template, &instance(2, maxes, progress, periodized_states()));
    assert_eq!(check(&imported.program), vec![]);
    assert_eq!(imported.notes.len(), 2, "{:?}", imported.notes);

    let expected = Checkpoint {
        week: week(0, 0, 1),
        done_days: [0, 1].into(),
        maxes: BTreeMap::from([
            ("squat".to_string(), kg(140.0)),
            ("bench".to_string(), lbs(225.0)),
            // 80 % of the squat max, as 1.x took it; from now on it moves by itself.
            ("pause".to_string(), kg(112.0)),
            // The base weight the RPE table was applied to, in pounds.
            ("row".to_string(), lbs(135.0)),
        ]),
        tracks: BTreeMap::from([
            // A week is not a stage of the track, and zero is "not known".
            ("curl".to_string(), TrackAt { weight: Some(kg(22.5)), stage: None }),
            ("calf".to_string(), TrackAt { weight: None, stage: None }),
        ]),
        finished: false,
    };
    assert_eq!(imported.checkpoint, expected);

    // The run goes on with the day that was next.
    let state = start(&imported.program, &imported.checkpoint);
    assert_eq!(
        next_day(&imported.program, &state).map(|day| (day.week, day.day)),
        Some((week(0, 0, 1), 2))
    );
}

#[test]
fn a_periodized_plan_past_its_last_week_is_finished() {
    let template = periodized();
    let at = |week: Value, index: usize| {
        let progress = json!({ "currentWeekIndex": week });
        import(&template, &instance(index, json!({}), progress, json!([]))).checkpoint
    };
    let place = |checkpoint: &Checkpoint| {
        (
            checkpoint.week,
            checkpoint.done_days.iter().copied().collect::<Vec<u32>>(),
            checkpoint.finished,
        )
    };
    assert_eq!(place(&at(json!(0), 0)), (week(0, 0, 0), vec![], false));
    assert_eq!(place(&at(json!(3), 1)), (week(0, 0, 3), vec![0], false));
    // 1.x counted on and repeated the last week (audit B1).
    assert_eq!(place(&at(json!(4), 1)), (week(0, 0, 3), vec![0, 1, 2], true));
    assert_eq!(place(&at(json!(99), 0)), (week(0, 0, 3), vec![0, 1, 2], true));
    // Numbers 1.x could not have written still give a place in the plan.
    assert_eq!(place(&at(json!(-2), 0)), (week(0, 0, 0), vec![], false));
    assert_eq!(place(&at(json!(2.9), 5)), (week(0, 0, 2), vec![0, 1], false));
    assert_eq!(place(&at(Value::Null, 3)), (week(0, 0, 0), vec![], false));

    // Without maxes and states nothing is made up.
    let empty = at(json!(0), 0);
    assert!(empty.maxes.is_empty() && empty.tracks.is_empty());
    let finished =
        import(&template, &instance(0, json!({}), json!({ "currentWeekIndex": 4 }), json!([])));
    let state = start(&finished.program, &finished.checkpoint);
    assert_eq!(next_day(&finished.program, &state), None);
}

/// Three days and a workout without exercises; the squat has a retest stage.
fn ladder(config: Value) -> PlanTemplate {
    let none = json!({});
    plan(
        json!({ "engineConfig": config, "requiredTrainingMaxKeys": ["squat"] }),
        json!([
            workout(
                "a",
                json!([
                    exercise(
                        "squat",
                        json!({ "trainingMaxLift": "squat" }),
                        json!([stage("3x5", false, raise()), stage("test", false, raise()),])
                    ),
                    exercise("curl", none.clone(), json!([stage("only-one", false, json!([]))])),
                    exercise(
                        "dips",
                        json!({ "loadUnit": "bodyweight" }),
                        json!([stage("s", false, json!([]))])
                    ),
                ])
            ),
            workout(
                "b",
                json!([
                    exercise(
                        "row",
                        json!({ "loadUnit": "lbs" }),
                        json!([stage("3x5", false, raise()), stage("3x3", false, raise()),])
                    ),
                    // The same slot again: 1.x had one state for both.
                    exercise("curl", none.clone(), json!([stage("only-one", false, json!([]))])),
                ])
            ),
            workout("rest", json!([exercise("nothing", none.clone(), json!([]))])),
            workout(
                "c",
                json!([exercise("press", none.clone(), json!([stage("s", false, raise()),]))])
            ),
        ]),
    )
}

fn retest() -> Value {
    json!({ "retestWeekStage": "test", "cycleLengthWeeks": 2 })
}

#[test]
fn a_ladder_plan_keeps_the_weight_and_stage_of_each_track() {
    let template = ladder(json!({}));
    let states = json!([
        state("squat", 100.0, "test"),
        state("curl", 12.5, "gone"),
        state("row", 135.0, "3x3"),
        state("dips", 10.0, "s"),
        state("unknown", 50.0, "s"),
    ]);
    let progress = json!({ "microcycleGeneration": 7 });
    let imported = import(&template, &instance(1, json!({ "squat": 120.0 }), progress, states));
    assert_eq!(check(&imported.program), vec![]);
    let expected = Checkpoint {
        week: week(7, 0, 0),
        done_days: [0].into(),
        maxes: BTreeMap::from([("squat".to_string(), kg(120.0))]),
        tracks: BTreeMap::from([
            ("squat".to_string(), TrackAt { weight: Some(kg(100.0)), stage: Some("test".into()) }),
            // 1.x fell back to the first stage for a stage it did not find; so does `start`.
            ("curl".to_string(), TrackAt { weight: Some(kg(12.5)), stage: None }),
            ("row".to_string(), TrackAt { weight: Some(lbs(135.0)), stage: Some("3x3".into()) }),
        ]),
        finished: false,
    };
    assert_eq!(imported.checkpoint, expected);
    let state = start(&imported.program, &imported.checkpoint);
    assert_eq!(state.tracks["curl"].stage, "only-one");
    assert_eq!(state.tracks["row"].stage, "3x3");
}

#[test]
fn the_round_of_a_ladder_plan_is_its_week_or_its_retest_week() {
    let template = ladder(retest());
    let at = |generation: Value| {
        let progress = json!({ "microcycleGeneration": generation });
        import(&template, &instance(0, json!({}), progress, json!([]))).checkpoint.week
    };
    // Two weeks, then the retest week, then again.
    assert_eq!(at(json!(0)), week(0, 0, 0));
    assert_eq!(at(json!(1)), week(0, 0, 1));
    assert_eq!(at(json!(2)), week(0, 1, 0));
    assert_eq!(at(json!(3)), week(1, 0, 0));
    assert_eq!(at(json!(5)), week(1, 1, 0));
    assert_eq!(at(json!(301)), week(100, 0, 1));
    assert_eq!(at(json!(-4)), week(0, 0, 0));
    assert_eq!(at(Value::Null), week(0, 0, 0));

    // Without a retest week every round is the same week again.
    let plain = ladder(json!({}));
    let progress = json!({ "microcycleGeneration": 5 });
    let checkpoint = import(&plain, &instance(0, json!({}), progress, json!([]))).checkpoint;
    assert_eq!(checkpoint.week, week(5, 0, 0));
}

#[test]
fn the_days_that_are_done_follow_the_order_the_lifter_gave_the_round() {
    // The workouts are a, b, rest and c; "rest" has no exercises and is no day.
    let template = ladder(json!({}));
    let done = |index: usize, progress: Value| -> Vec<u32> {
        let checkpoint =
            import(&template, &instance(index, json!({}), progress, json!([]))).checkpoint;
        checkpoint.done_days.into_iter().collect()
    };
    let order = |generation: Value, ids: Value| {
        json!({ "microcycleGeneration": 4,
                "microcycleOrder": { "cycleGeneration": generation, "orderedWorkoutIds": ids } })
    };
    let none: Vec<u32> = vec![];
    assert_eq!(done(0, json!({})), none);
    assert_eq!(done(1, json!({})), vec![0]);
    assert_eq!(done(2, json!({})), vec![0, 1]);
    assert_eq!(done(3, json!({})), vec![0, 1]);
    // The index counts on from round to round in old data.
    assert_eq!(done(4, json!({})), none);
    assert_eq!(done(9, json!({})), vec![0]);
    // c and a are done; b is left.
    let changed = || order(json!(4), json!(["c", "a", "rest", "b"]));
    assert_eq!(done(0, changed()), none);
    assert_eq!(done(1, changed()), vec![2]);
    assert_eq!(done(2, changed()), vec![0, 2]);
    assert_eq!(done(3, changed()), vec![0, 2]);
    // 1.x skipped what was not a workout id.
    assert_eq!(done(2, order(json!(4), json!([2, "c", "a", "rest", "b"]))), vec![0, 2]);
    // An order of another round, or one that is not all the workouts once, is not used.
    for unused in [
        order(json!(3), json!(["c", "a", "rest", "b"])),
        order(Value::Null, json!(["c", "a", "rest", "b"])),
        order(json!(4), json!(["c", "a", "b"])),
        order(json!(4), json!(["c", "c", "a", "b"])),
        order(json!(4), json!(["c", "x", "a", "b"])),
        order(json!(4), json!(["c", "a", "rest", "b", "a"])),
        order(json!(4), json!("c")),
        order(json!(4), json!([2, "a", "rest", "b"])),
        json!({ "microcycleGeneration": 4, "microcycleOrder": ["c", "a", "rest", "b"] }),
    ] {
        assert_eq!(done(2, unused.clone()), vec![0, 1], "{unused}");
    }
}

#[test]
fn a_plan_with_nothing_in_it_starts_at_the_beginning() {
    let nothing = json!({ "currentWeekIndex": 3, "microcycleGeneration": 3 });
    let no_workouts = plan(json!({}), json!([]));
    let imported =
        import(&no_workouts, &instance(0, json!({ "squat": 100.0 }), nothing.clone(), json!([])));
    assert_eq!(imported.checkpoint, Checkpoint::default());

    // Workouts, but no exercise with a stage: there are no weeks to be in.
    let no_stages = plan(
        json!({ "engineFamily": "periodized_tm" }),
        json!([workout("a", json!([exercise("x", json!({}), json!([]))]))]),
    );
    let imported =
        import(&no_stages, &instance(0, json!({}), nothing, json!([state("x", 50.0, "s")])));
    assert_eq!(imported.checkpoint, Checkpoint::default());
}
