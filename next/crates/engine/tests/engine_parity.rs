//! Ported from `test/domain/program_engine_test.dart` and `test/domain/gzclp_workbook_test.dart`
//! (same inputs, same expected values), plus checks for behaviour those tests leave implicit.
//! All loads are synthetic.

use fittin_engine::backoff::top_set_backoff;
use fittin_engine::engines::scheduled_retest_stage;
use fittin_engine::rules::{evaluate_next_workout, evaluate_stage};
use fittin_engine::{
    EffortSource, ExerciseLog, ExerciseSession, ProgramEngine, ProgramInstance, SetLog,
    TrainingState, WorkoutSession, schedule_token,
};
use fittin_plan::{PlanTemplate, SetRole, builtin};
use serde_json::{Value, json};

fn template(value: Value) -> PlanTemplate {
    serde_json::from_value(value).expect("test template decodes")
}

fn instance(value: Value) -> ProgramInstance {
    serde_json::from_value(value).expect("test instance decodes")
}

/// A one-workout, one-exercise template.
fn single(family: &str, exercise: Value, config: Value) -> PlanTemplate {
    template(json!({
        "id": "t", "name": "T", "description": "", "engineFamily": family, "engineConfig": config,
        "phases": [{ "id": "phase", "name": "Phase", "workouts": [
            { "id": "day1", "name": "Day 1", "exercises": [exercise] }
        ]}]
    }))
}

fn state(exercise_id: &str, base: f64, stage: &str) -> Value {
    json!({ "workoutId": "day1", "exerciseId": exercise_id, "exerciseName": "X",
            "baseWeight": base, "currentStageId": stage })
}

fn gzclp() -> PlanTemplate {
    builtin::all().unwrap().into_iter().find(|t| t.id == "gzclp-4day-12week").unwrap()
}

/// One state per exercise slot at its first stage.
fn starter_instance(template: &PlanTemplate, base: f64, engine_state: Value) -> ProgramInstance {
    let states: Vec<_> = template
        .workouts()
        .flat_map(|w| {
            w.exercises.iter().map(move |e| TrainingState {
                workout_id: w.id.clone(),
                exercise_id: e.id.clone(),
                exercise_name: e.name.clone(),
                base_weight: base,
                current_stage_id: e.stages[0].id.clone(),
                history: vec![],
            })
        })
        .collect();
    instance(json!({ "instanceId": "i", "templateId": template.id, "currentWorkoutIndex": 0,
                     "engineState": engine_state, "states": states }))
}

#[test]
fn linear_tm_carries_successful_load_increases_forward() {
    let t = single(
        "linear_tm",
        json!({ "id": "squat-day1", "exerciseId": "squat", "name": "Squat", "trainingMaxLift": "squat",
            "stages": [{ "id": "stage-1", "name": "3x5+",
                "sets": [{ "targetReps": 5, "intensity": 1.0, "isAmrap": true }],
                "rules": [{ "condition": "on_success",
                    "actions": [{ "type": "ADD_WEIGHT", "amount": 5 }, { "type": "STAY_STAGE" }] }] }] }),
        json!({}),
    );
    let i = instance(json!({ "instanceId": "i", "templateId": "t", "currentWorkoutIndex": 0,
        "trainingMaxProfile": { "squat": 180 }, "states": [state("squat-day1", 100.0, "stage-1")] }));
    let engine = ProgramEngine::for_template(&t);
    assert_eq!(engine, ProgramEngine::Linear);
    let mut session = engine.build_session(&t, &i, t.workout_by_index(0).unwrap()).unwrap();
    let set = &mut session.exercises[0].sets[0];
    set.completed_reps = 6;
    set.is_completed = true;

    let result = engine.conclude(&t, &i, &session).unwrap();
    assert_eq!(result.updated_states[0].base_weight, 105.0);
    assert_eq!(result.updated_states[0].history, ["day1"]);
    assert_eq!(result.next_workout_index, 0);
}

#[test]
fn periodized_tm_advances_to_the_next_fixed_week_without_carry_forward() {
    let t = single(
        "periodized_tm",
        json!({ "id": "squat-day1", "exerciseId": "squat", "name": "Squat",
            "trainingMaxLift": "squat", "trainingMaxMultiplier": 1.0,
            "stages": [
                { "id": "week-1", "name": "Week 1", "basePercent": 0.7,
                  "sets": [{ "targetReps": 6, "intensity": 1.0 }], "rules": [] },
                { "id": "week-2", "name": "Week 2", "basePercent": 0.75, "order": 1,
                  "sets": [{ "targetReps": 5, "intensity": 1.0 }], "rules": [] }
            ] }),
        json!({ "cycleLengthWeeks": 2 }),
    );
    let i = instance(json!({ "instanceId": "i", "templateId": "t", "currentWorkoutIndex": 0,
        "trainingMaxProfile": { "squat": 200 },
        "engineState": { "currentWeekIndex": 0, "cycleLengthWeeks": 2,
                         "planStartLoadReviewV1": { "schemaVersion": 1 } },
        "states": [state("squat-day1", 140.0, "week-1")] }));
    let engine = ProgramEngine::for_template(&t);
    let mut session = engine.build_session(&t, &i, t.workout_by_index(0).unwrap()).unwrap();
    assert_eq!(session.exercises[0].sets[0].target_weight, 140.0);

    let set = &mut session.exercises[0].sets[0];
    set.completed_reps = 2;
    set.is_completed = true;
    let result = engine.conclude(&t, &i, &session).unwrap();
    assert_eq!(result.updated_states[0].current_stage_id, "week-2");
    assert_eq!(result.updated_states[0].base_weight, 150.0);
    let progress = &result.updated_engine_state.0;
    assert_eq!(progress["currentWeekIndex"], 1);
    assert_eq!(progress["currentBlockIndex"], 0);
    assert_eq!(progress["planStartLoadReviewV1"], json!({ "schemaVersion": 1 }));
}

#[test]
fn session_display_unit_defaults_to_kilograms_for_weight_based_lifts() {
    let t = single(
        "linear_tm",
        json!({ "id": "bench-day1", "exerciseId": "bench_press", "name": "Bench Press", "loadUnit": "lbs",
            "stages": [{ "id": "stage-1", "name": "3x5",
                "sets": [{ "targetReps": 5, "intensity": 1.0 }], "rules": [] }] }),
        json!({}),
    );
    let i = instance(json!({ "instanceId": "i", "templateId": "t", "currentWorkoutIndex": 0,
        "states": [state("bench-day1", 100.0, "stage-1")] }));
    let session =
        ProgramEngine::Linear.build_session(&t, &i, t.workout_by_index(0).unwrap()).unwrap();
    assert_eq!(session.exercises[0].display_load_unit, "kg");
    assert!(session.exercises[0].shows_plate_breakdown);
}

#[test]
fn rpe_only_prescriptions_use_the_workbook_percentage_chart() {
    let t = single(
        "linear_tm",
        json!({ "id": "squat-day1", "exerciseId": "squat", "name": "Squat", "roundingIncrement": 2.5,
            "stages": [{ "id": "stage-1", "name": "RPE work", "rules": [], "sets": [
                { "targetReps": 6, "intensity": 1.0, "targetRpe": 7.5 },
                { "targetReps": 1, "intensity": 0.001, "targetRpe": 8.0 },
                { "targetReps": 6, "intensity": 0.8, "targetRpe": 7.5 }
            ] }] }),
        json!({}),
    );
    let i = instance(json!({ "instanceId": "i", "templateId": "t", "currentWorkoutIndex": 0,
        "states": [state("squat-day1", 200.0, "stage-1")] }));
    let session =
        ProgramEngine::Linear.build_session(&t, &i, t.workout_by_index(0).unwrap()).unwrap();
    let targets: Vec<_> = session.exercises[0].sets.iter().map(|s| s.target_weight).collect();
    assert_eq!(targets, [155.0, 185.0, 160.0]);
}

#[test]
fn logging_objective_work_does_not_imply_a_reported_effort() {
    let set = json!({ "targetReps": 5, "intensity": 0.8, "targetRpe": 8.0 });
    let t = single(
        "linear_tm",
        json!({ "id": "bench-day1", "exerciseId": "bench", "name": "Bench Press",
            "stages": [{ "id": "stage-1", "name": "RPE work", "rules": [], "sets": [set, set, set] }] }),
        json!({}),
    );
    let i = instance(json!({ "instanceId": "i", "templateId": "t", "currentWorkoutIndex": 0,
        "states": [state("bench-day1", 100.0, "stage-1")] }));
    let engine = ProgramEngine::Linear;
    let mut session = engine.build_session(&t, &i, t.workout_by_index(0).unwrap()).unwrap();
    let sets = &mut session.exercises[0].sets;
    sets[0].is_completed = true;
    sets[1].is_completed = true;
    sets[1].completed_rpe = Some(9.0);

    let result = engine.conclude(&t, &i, &session).unwrap();
    assert_eq!(result.logs.len(), 1);
    assert_eq!(result.logs[0].exercise_id, "bench-day1");
    assert_eq!(result.logs[0].exercise_definition_id, "bench");
    let rpes: Vec<_> = result.logs[0].sets.iter().map(|s| s.completed_rpe).collect();
    assert_eq!(rpes, [None, Some(9.0), None]);
    assert!(result.logs[0].sets.iter().all(|s| s.effort_source.is_none()));
}

#[test]
fn schedule_token_advances_when_a_fixed_workout_cycle_completes() {
    let before = instance(json!({ "instanceId": "i", "templateId": "t", "currentWorkoutIndex": 0,
        "states": [state("squat-day1", 100.0, "fixed-stage")] }));
    let mut after = before.clone();
    after.states[0].history.push("day1".into());
    assert_ne!(schedule_token(&after), schedule_token(&before));
}

#[test]
fn schedule_token_text_matches_1x_format() {
    let i = instance(json!({
        "instanceId": "i", "templateId": "t", "currentWorkoutIndex": 3,
        "trainingMaxProfile": { "squat": 142.5, "bench": 100 },
        "engineState": {
            "microcycleOrder": ["day1", "day2"], "lifecycle": { "state": "active" },
            "microcycleGeneration": 2, "planStartLoadReviewV1": { "schemaVersion": 1 },
            "currentWeekIndex": 1, "restartedAs": "x", "personalAnnualCalendar": {}
        },
        "states": [
            { "workoutId": "day2", "exerciseId": "bench-day2", "exerciseName": "B",
              "baseWeight": 0.0078125, "currentStageId": "t2" },
            { "workoutId": "day1", "exerciseId": "squat-day1", "exerciseName": "S",
              "baseWeight": 102.5, "currentStageId": "t1", "history": ["day1", "day2"] }
        ]
    }));
    assert_eq!(
        schedule_token(&i),
        "workout=3|currentWeekIndex=1|microcycleGeneration=2|microcycleOrder=[day1, day2]\
         |day1:squat-day1:t1:102.500000:2:day1,day2|day2:bench-day2:t2:0.007813:0:\
         |tm:bench=100.000000|tm:squat=142.500000"
    );
}

/// `gzclp_workbook_test.dart`: "four-day workbook volume, misses, final-set gate and
/// measured resets". `None` reps means a skipped set.
#[test]
fn gzclp_workbook_volume_misses_final_set_gate_and_measured_resets() {
    let t = gzclp();
    let record =
        |id: &str, stage_id: &str, reps: &[Option<i64>], load: f64, actual: Option<f64>| {
            let exercise = t.find_exercise(id).unwrap();
            let stage = exercise.stage_by_id(stage_id).unwrap();
            let sets: Vec<_> = stage.sets.iter().filter(|s| s.kind == SetRole::Working).collect();
            let log = ExerciseLog {
                exercise_id: id.into(),
                exercise_definition_id: String::new(),
                exercise_name: exercise.name.clone(),
                stage_id: stage_id.into(),
                display_load_unit: "kg".into(),
                sets: sets
                    .iter()
                    .zip(reps)
                    .map(|(def, r)| SetLog {
                        role: SetRole::Working,
                        target_reps: def.target_reps,
                        completed_reps: r.unwrap_or(def.target_reps),
                        target_weight: load,
                        weight: actual.unwrap_or(load),
                        is_completed: r.is_some(),
                        is_skipped: r.is_none(),
                        ..serde_json::from_value(json!({ "role": "working", "targetReps": 0,
                        "completedReps": 0, "targetWeight": 0, "weight": 0 }))
                        .unwrap()
                    })
                    .collect(),
                extra: Default::default(),
            };
            let state = TrainingState {
                workout_id: "test".into(),
                exercise_id: id.into(),
                exercise_name: exercise.name.clone(),
                base_weight: load,
                current_stage_id: stage_id.into(),
                history: vec![],
            };
            let next = evaluate_stage(&state, &log, stage, exercise.rounding_increment);
            (next.current_stage_id, next.base_weight)
        };
    let s = |v: &[i64]| v.iter().copied().map(Some).collect::<Vec<_>>();

    assert_eq!(record("day1-squat", "t1-3x5", &s(&[4, 5, 6]), 135.0, None).1, 140.0);
    assert_eq!(record("day2-bench", "t1-3x5", &s(&[4, 5, 6]), 85.0, None).1, 87.5);
    assert_eq!(
        record("day1-squat", "t1-3x5", &s(&[5, 5, 4]), 135.0, None),
        ("t1-4x3".into(), 135.0)
    );
    assert_eq!(record("day1-squat", "t1-4x3", &s(&[3, 3, 3, 2]), 135.0, None).0, "t1-5x2");
    assert_eq!(
        record("day1-squat", "t1-5x2", &s(&[2, 2, 2, 2, 1]), 135.0, None),
        ("t1-retest".into(), 0.0)
    );
    assert_eq!(record("day1-squat", "t1-retest", &s(&[5]), 0.0, None).0, "t1-retest");
    assert_eq!(record("day1-squat", "t1-retest", &s(&[4]), 0.0, Some(150.0)).0, "t1-retest");
    assert_eq!(
        record("day1-squat", "t1-retest", &s(&[5]), 0.0, Some(150.0)),
        ("t1-3x5".into(), 127.5)
    );
    assert_eq!(record("day1-barbell-row", "t2-3x10", &s(&[9, 10, 11]), 50.0, None).1, 52.5);
    assert_eq!(record("day1-barbell-row", "t2-3x10", &s(&[10, 10, 9]), 50.0, None).0, "t2-3x8");
    assert_eq!(record("day1-barbell-row", "t2-3x8", &s(&[8, 8, 7]), 50.0, None).0, "t2-3x6");
    assert_eq!(record("day1-barbell-row", "t2-3x6", &s(&[6, 6, 5]), 50.0, None).0, "t2-restart");
    assert_eq!(
        record("day1-barbell-row", "t2-restart", &s(&[10, 10, 10]), 0.0, Some(35.0)),
        ("t2-3x10".into(), 37.5)
    );
    assert_eq!(record("day1-bicep-curls", "t3-4x12", &s(&[12, 12, 12, 17]), 20.0, None).1, 20.0);
    assert_eq!(record("day1-bicep-curls", "t3-4x12", &s(&[12, 12, 12, 18]), 20.0, None).1, 25.0);
    assert_eq!(record("day1-squat", "t1-3x5", &[None, None, None], 135.0, None).0, "t1-3x5");
    assert_eq!(record("day1-squat", "t1-3x5", &[Some(5), Some(5), None], 135.0, None).0, "t1-4x3");
}

#[test]
fn gzclp_retest_week_needs_the_workbook_schedule() {
    let t = gzclp();
    let day1 = t.workout_by_index(0).unwrap();
    let old = starter_instance(&t, 50.0, json!({ "microcycleGeneration": 12 }));
    assert_eq!(scheduled_retest_stage(&t, &old, day1), None);

    let retest = starter_instance(
        &t,
        50.0,
        json!({ "microcycleGeneration": 12, "workbookScheduleVersion": 1 }),
    );
    assert_eq!(scheduled_retest_stage(&t, &retest, day1), Some("t1-retest"));
    let session = ProgramEngine::Linear.build_session(&t, &retest, day1).unwrap();
    assert_eq!(session.exercises.len(), 1, "only the T1 lift is retested");
    assert_eq!(session.exercises[0].stage_id, "t1-retest");
    assert!(session.exercises[0].sets.iter().all(|s| s.target_weight == 0.0));

    let normal = starter_instance(
        &t,
        50.0,
        json!({ "microcycleGeneration": 11, "workbookScheduleVersion": 1.0 }),
    );
    assert_eq!(scheduled_retest_stage(&t, &normal, day1), None);
}

#[test]
fn substitute_weight_is_not_a_new_working_weight() {
    let t = gzclp();
    let i = starter_instance(&t, 60.0, json!({}));
    let engine = ProgramEngine::for_template(&t);
    let mut session = engine.build_session(&t, &i, t.workout_by_index(0).unwrap()).unwrap();
    session.exercises.truncate(1);
    session.exercises[0].is_substituted = true;
    for set in &mut session.exercises[0].sets {
        set.weight = 35.0;
        set.is_completed = true;
    }
    let result = engine.conclude(&t, &i, &session).unwrap();
    assert_eq!(result.updated_states[0].base_weight, 60.0);
    assert_eq!(result.updated_states[0].current_stage_id, "t1-3x5");
    assert_eq!(result.updated_states[0].history, ["day1"]);
    assert_eq!(result.next_workout_index, 1);
}

#[test]
fn substitution_mid_exercise_splits_the_logs_per_movement() {
    let t = gzclp();
    let i = starter_instance(&t, 60.0, json!({}));
    let engine = ProgramEngine::Linear;
    let mut session = engine.build_session(&t, &i, t.workout_by_index(0).unwrap()).unwrap();
    session.exercises.truncate(1);
    let sets = &mut session.exercises[0].sets;
    let n = sets.len();
    for set in sets.iter_mut().skip(n - 2) {
        set.performed_exercise_id = Some("safety_bar_squat".into());
        set.performed_exercise_name = Some("Safety Bar Squat".into());
    }
    let result = engine.conclude(&t, &i, &session).unwrap();
    let movements: Vec<_> =
        result.logs.iter().map(|l| (l.exercise_definition_id.as_str(), l.sets.len())).collect();
    assert_eq!(movements, [("squat", n - 2), ("safety_bar_squat", 2)]);
    assert!(result.logs.iter().all(|l| l.exercise_id == "day1-squat" && l.stage_id == "t1-3x5"));
}

#[test]
fn top_set_backoff_reads_the_session_snapshot() {
    let mut workout: WorkoutSession = serde_json::from_value(json!({
        "instanceId": "i", "templateId": "t", "workoutId": "day1", "workoutName": "D",
        "dayLabel": "", "estimatedDurationMinutes": 45,
        "prescription": { "workout": { "exercises": [{ "id": "bench-day1", "roundingIncrement": 2.5,
            "stages": [{ "id": "top", "engineConfig": { "topSetBackoff": "88-90/v1" } }] }] } },
        "exercises": [{ "id": "bench-day1", "exerciseId": "bench", "exerciseName": "Bench",
            "tier": "T1", "restSeconds": 180, "stageId": "top",
            "sets": [{ "id": "s0", "role": "working", "targetReps": 1, "completedReps": 1,
                       "targetWeight": 100, "weight": 100, "completedRpe": 9.0,
                       "effortSource": "self", "isCompleted": true }] }]
    }))
    .unwrap();
    let ex = workout.exercises[0].clone();
    assert_eq!(top_set_backoff(&workout, &ex, 0), Some(87.5));
    assert_eq!(top_set_backoff(&workout, &ex, 1), None);

    let mut lighter = ex.clone();
    lighter.sets[0].completed_rpe = Some(8.0);
    lighter.sets[0].weight = 102.5;
    assert_eq!(top_set_backoff(&workout, &lighter, 0), Some(92.5));

    let mut auto = ex.clone();
    auto.sets[0].effort_source = Some(EffortSource::Auto);
    assert_eq!(top_set_backoff(&workout, &auto, 0), None);

    let mut unrounded = workout.clone();
    unrounded.prescription.as_mut().unwrap()["workout"]["exercises"][0]["roundingIncrement"] =
        json!(0);
    assert_eq!(top_set_backoff(&unrounded, &ex, 0), None, "a zero increment cannot round");

    workout.prescription = None;
    assert_eq!(top_set_backoff(&workout, &ex, 0), None);
}

#[test]
fn missing_state_is_an_error_not_a_crash() {
    let t = gzclp();
    let mut i = starter_instance(&t, 60.0, json!({}));
    i.states.retain(|s| s.exercise_id != "day1-squat");
    let err = ProgramEngine::Linear.build_session(&t, &i, t.workout_by_index(0).unwrap());
    assert_eq!(err.unwrap_err().to_string(), "no training state for `day1-squat`");
}

// ---- Edge cases the made-up workouts in the goldens rarely or never reach ----

/// A working set: `(reps done, load, completed, skipped)` against a target of 5 reps.
fn log_of(sets: &[(i64, f64, bool, bool)]) -> ExerciseLog {
    serde_json::from_value(json!({
        "exerciseId": "x", "exerciseName": "X", "stageId": "s",
        "sets": sets.iter().map(|&(reps, load, completed, skipped)| json!({
            "role": "working", "targetReps": 5, "completedReps": reps, "targetWeight": load,
            "weight": load, "isCompleted": completed, "isSkipped": skipped })).collect::<Vec<_>>()
    }))
    .unwrap()
}

/// Two working sets of 5. Success adds 5 kg; failure moves to stage `s2`.
fn judged_stage(config: Value) -> fittin_plan::Stage {
    let t = single(
        "linear_tm",
        json!({ "id": "x", "exerciseId": "x", "name": "X", "stages": [
            { "id": "s", "name": "S", "engineConfig": config,
              "sets": [{ "targetReps": 5, "intensity": 1.0 }, { "targetReps": 5, "intensity": 1.0 }],
              "rules": [
                { "condition": "on_success", "actions": [{ "type": "ADD_WEIGHT", "amount": 5 }] },
                { "condition": "on_failure",
                  "actions": [{ "type": "JUMP_TO_STAGE", "targetStageId": "s2" }] }] },
            { "id": "s2", "name": "S2", "sets": [{ "targetReps": 3, "intensity": 1.0 }], "rules": [] }] }),
        json!({}),
    );
    t.find_exercise("x").unwrap().stages[0].clone()
}

fn at_stage_s(base: f64) -> TrainingState {
    serde_json::from_value(state("x", base, "s")).unwrap()
}

#[test]
fn stage_judgement_edges() {
    let judge = |config: Value, sets: &[(i64, f64, bool, bool)]| {
        let next = evaluate_stage(&at_stage_s(100.0), &log_of(sets), &judged_stage(config), 2.5);
        (next.current_stage_id, next.base_weight)
    };
    let total = json!({ "completionMetric": "totalWorkReps" });
    let unchanged = ("s".to_owned(), 100.0);

    assert_eq!(judge(total.clone(), &[(5, 100.0, true, false); 2]), ("s".into(), 105.0));
    // A set left open (not ticked off, not skipped) does not count, even with reps typed in.
    assert_eq!(
        judge(total.clone(), &[(5, 100.0, true, false), (5, 100.0, false, false)]),
        ("s2".into(), 100.0)
    );
    // A negative load is a typo, not a result.
    assert_eq!(judge(total, &[(5, -5.0, true, false); 2]), unchanged);
    // `lastWorkReps` needs a positive threshold; without one the stage is not judged.
    for threshold in [json!(0), json!(-1), json!("5"), Value::Null] {
        let config = json!({ "completionMetric": "lastWorkReps", "lastWorkReps": threshold });
        assert_eq!(judge(config, &[(9, 100.0, true, false); 2]), unchanged, "{threshold}");
    }
    let config = json!({ "completionMetric": "lastWorkReps", "lastWorkReps": 1 });
    assert_eq!(judge(config, &[(1, 100.0, true, false); 2]), ("s".into(), 105.0));
}

#[test]
fn a_set_left_open_fails_the_classic_rule() {
    let rules = judged_stage(json!({})).rules;
    let next = |sets: &[(i64, f64, bool, bool)]| {
        let next = evaluate_next_workout(&at_stage_s(100.0), &log_of(sets), &rules);
        (next.current_stage_id, next.base_weight)
    };
    assert_eq!(next(&[(5, 100.0, true, false); 2]), ("s".into(), 105.0));
    assert_eq!(next(&[(5, 100.0, true, false), (5, 100.0, false, false)]), ("s2".into(), 100.0));
    assert_eq!(next(&[(5, 100.0, true, false), (5, 100.0, true, true)]), ("s2".into(), 100.0));
}

#[test]
fn retest_week_edges() {
    let plan = |weeks: i64| {
        template(json!({
            "id": "t", "name": "T", "description": "", "engineFamily": "linear_tm",
            "engineConfig": { "retestWeekStage": "r", "cycleLengthWeeks": weeks },
            "phases": [{ "id": "p", "name": "P", "workouts": [
                { "id": "day1", "name": "Day 1", "exercises": [{ "id": "a", "exerciseId": "a",
                  "name": "A", "stages": [{ "id": "w", "name": "W", "sets": [], "rules": [] },
                                          { "id": "r", "name": "R", "sets": [], "rules": [] }] }] },
                { "id": "day2", "name": "Day 2", "exercises": [{ "id": "b", "exerciseId": "b",
                  "name": "B", "stages": [{ "id": "w", "name": "W", "sets": [], "rules": [] },
                                          { "id": "v", "name": "V", "sets": [], "rules": [] }] }] }] }]
        }))
    };
    let retest = |weeks: i64, generation: i64, day: usize| {
        let t = plan(weeks);
        let progress = json!({ "microcycleGeneration": generation, "workbookScheduleVersion": 1 });
        let i = starter_instance(&t, 50.0, progress);
        scheduled_retest_stage(&t, &i, t.workout_by_index(day).unwrap()).map(str::to_owned)
    };
    // One training week, then the retest week.
    assert_eq!(retest(1, 0, 0), None);
    assert_eq!(retest(1, 1, 0), Some("r".into()));
    assert_eq!(retest(1, 3, 0), Some("r".into()));
    // Day 2 has no retest stage, so it runs as normal.
    assert_eq!(retest(1, 1, 1), None);
    // A zero-week cycle has no retest week.
    assert_eq!(retest(0, 0, 0), None);
    assert_eq!(retest(0, 1, 0), None);
}

#[test]
fn periodized_accessories_follow_their_rules_unless_substituted() {
    let t = template(json!({
        "id": "t", "name": "T", "description": "", "engineFamily": "periodized_tm",
        "phases": [{ "id": "p", "name": "P", "workouts": [{ "id": "day1", "name": "Day 1",
            "exercises": [{ "id": "curl", "exerciseId": "curl", "name": "Curl", "stages": [
                { "id": "week-1", "name": "Week 1", "sets": [{ "targetReps": 10, "intensity": 1.0 }],
                  "rules": [{ "condition": "on_success",
                              "actions": [{ "type": "ADD_WEIGHT", "amount": 2.5 }] }] },
                { "id": "week-2", "name": "Week 2", "sets": [{ "targetReps": 8, "intensity": 1.0 }],
                  "rules": [] },
                { "id": "week-3", "name": "Week 3", "sets": [{ "targetReps": 6, "intensity": 1.0 }],
                  "rules": [] }
            ] }] }] }]
    }));
    // The saved cycle length (1 week) wins over the number of stages (3).
    let i = starter_instance(&t, 20.0, json!({ "cycleLengthWeeks": 1 }));
    let engine = ProgramEngine::for_template(&t);
    assert_eq!(engine, ProgramEngine::Periodized);
    let finish = |substituted: bool| {
        let mut session = engine.build_session(&t, &i, t.workout_by_index(0).unwrap()).unwrap();
        let exercise: &mut ExerciseSession = &mut session.exercises[0];
        exercise.is_substituted = substituted;
        for set in &mut exercise.sets {
            set.completed_reps = set.target_reps;
            set.is_completed = true;
        }
        engine.conclude(&t, &i, &session).unwrap()
    };

    let done = finish(false);
    assert_eq!(done.updated_states[0].base_weight, 22.5);
    assert_eq!(done.updated_states[0].current_stage_id, "week-2");
    assert_eq!(done.updated_engine_state.0["currentWeekIndex"], 1);
    assert_eq!(done.updated_engine_state.0["currentBlockIndex"], 1);
    assert_eq!(done.updated_engine_state.0["cycleLengthWeeks"], 1);

    let substituted = finish(true);
    assert_eq!(substituted.updated_states[0].base_weight, 20.0);
    assert_eq!(substituted.updated_states[0].current_stage_id, "week-2");
}

#[test]
fn missing_fields_take_the_1x_defaults() {
    let session: WorkoutSession = serde_json::from_value(json!({
        "instanceId": "i", "templateId": "t", "workoutId": "day1", "workoutName": "D",
        "dayLabel": "", "estimatedDurationMinutes": 45,
        "exercises": [{ "id": "x", "exerciseId": "x", "exerciseName": "X", "tier": "T1",
                        "restSeconds": 90, "stageId": "s", "sets": [], "rules": [] }]
    }))
    .unwrap();
    assert!(session.auto_rest);
    assert_eq!(session.exercises[0].display_load_unit, "kg");
    assert_eq!(log_of(&[]).display_load_unit, "kg");
}
