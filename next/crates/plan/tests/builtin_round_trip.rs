//! Every built-in plan decodes, validates, and round-trips without losing a field.

use fittin_plan::{
    ActionType, LoadUnitWire, ScheduleMode, SetType, builtin, decode, encode, validate,
};
use serde_json::Value;

/// `input ⊆ output`: every field in `input` exists in `output` with an equal value.
/// Numbers compare by value (`0` equals `0.0`); output may add defaulted fields.
fn assert_subset(input: &Value, output: &Value, path: &str) {
    match (input, output) {
        (Value::Object(a), Value::Object(b)) => {
            for (k, v) in a {
                let w = b.get(k).unwrap_or_else(|| panic!("{path}.{k} missing after round trip"));
                assert_subset(v, w, &format!("{path}.{k}"));
            }
        }
        (Value::Array(a), Value::Array(b)) => {
            assert_eq!(a.len(), b.len(), "{path} length changed");
            for (i, (v, w)) in a.iter().zip(b).enumerate() {
                assert_subset(v, w, &format!("{path}[{i}]"));
            }
        }
        (Value::Number(a), Value::Number(b)) => {
            assert_eq!(a.as_f64(), b.as_f64(), "{path} changed");
        }
        (a, b) => assert_eq!(a, b, "{path} changed"),
    }
}

#[test]
fn built_in_plans_round_trip_losslessly() {
    for (file, json) in builtin::BUILT_IN {
        let template = decode(json).unwrap_or_else(|e| panic!("{file}: {e}"));
        let encoded = encode(&template);
        let input: Value = serde_json::from_str(json).unwrap();
        let output: Value = serde_json::from_str(&encoded).unwrap();
        assert_subset(&input, &output, file);
        assert_eq!(decode(&encoded).unwrap(), template, "{file}: second decode differs");
    }
}

#[test]
fn built_in_plans_are_valid() {
    for (file, json) in builtin::BUILT_IN {
        let issues = validate(&decode(json).unwrap());
        assert!(issues.is_empty(), "{file}: {issues:#?}");
    }
}

#[test]
fn built_in_plans_use_only_known_values() {
    for template in builtin::all().unwrap() {
        assert!(template.engine_family.is_known(), "{}", template.id);
        for w in template.workouts() {
            for e in &w.exercises {
                assert!(e.tier.is_known() && e.equipment_type.is_known(), "{}", e.id);
                assert_ne!(e.load_unit, LoadUnitWire::Unknown(String::new()));
                for s in &e.stages {
                    for set in &s.sets {
                        assert!(set.set_type.is_known(), "{}/{}", e.id, s.id);
                    }
                    for r in &s.rules {
                        assert!(r.condition().is_some(), "{}/{}", e.id, s.id);
                        assert!(r.actions.iter().all(|a| a.action_type.is_known()));
                    }
                }
            }
        }
    }
}

#[test]
fn catalog_shape_matches_1x() {
    let all = builtin::all().unwrap();
    let ids: Vec<_> = all.iter().map(|t| (t.id.as_str(), t.workout_count())).collect();
    assert_eq!(ids.len(), 5);
    assert!(all.iter().all(|t| t.workout_count() >= 4));
    let gzclp = all.iter().find(|t| t.engine_config.retest_week_stage().is_some()).unwrap();
    assert_eq!(gzclp.engine_config.cycle_length_weeks(), Some(12));
    assert_eq!(gzclp.resolved_schedule_mode(), ScheduleMode::Linear);
    let periodized = all.iter().filter(|t| t.is_periodized()).count();
    assert_eq!(periodized, 3, "{ids:?}");
}

#[test]
fn unknown_values_survive_and_are_reported() {
    let json = r#"{
      "id": "t", "name": "T", "description": "", "scheduleMode": "weekly", "futureField": [1, 2],
      "phases": [{ "id": "p", "name": "P", "workouts": [{ "id": "w", "name": "W", "exercises": [{
        "id": "e", "exerciseId": "squat", "name": "Squat", "loadUnit": "stone",
        "stages": [{ "id": "s1", "name": "5x3",
          "sets": [{ "targetReps": 3, "intensity": 0.85, "setType": "cluster" }],
          "rules": [
            { "condition": "${failed_sets} >= 2", "actions": [{ "type": "DOUBLE_IT" }] },
            { "condition": "on_failure", "actions": [{ "type": "JUMP_TO_STAGE", "targetStageId": "nope" }] }
          ]}]
      }]}]}]
    }"#;
    let t = decode(json).unwrap();
    assert_eq!(t.schedule_mode, ScheduleMode::Unknown("weekly".into()));
    assert_eq!(t.extra["futureField"], serde_json::json!([1, 2]));
    let ex = &t.phases[0].workouts[0].exercises[0];
    assert_eq!(ex.load_unit, LoadUnitWire::Unknown("stone".into()));
    assert_eq!(ex.stages[0].sets[0].set_type, SetType::Unknown("cluster".into()));
    assert_eq!(
        ex.stages[0].rules[0].actions[0].action_type,
        ActionType::Unknown("DOUBLE_IT".into())
    );

    let back: Value = serde_json::from_str(&encode(&t)).unwrap();
    assert_eq!(back["futureField"], serde_json::json!([1, 2]));
    assert_eq!(back["phases"][0]["workouts"][0]["exercises"][0]["loadUnit"], "stone");

    let messages: Vec<_> = validate(&t).into_iter().map(|i| i.message).collect();
    let expect = [
        "Template schedule mode is invalid.",
        "Exercise \"Squat\" uses an unsupported load unit.",
        "Stage \"5x3\" in exercise \"Squat\" has a set with invalid type.",
        "Stage \"5x3\" in exercise \"Squat\" uses unsupported condition \"${failed_sets} >= 2\".",
        "Stage \"5x3\" in exercise \"Squat\" uses unsupported action \"DOUBLE_IT\".",
        "Stage \"5x3\" in exercise \"Squat\" jumps to an unknown stage.",
    ];
    assert_eq!(messages, expect);
}

#[test]
fn legacy_conditions_match_like_1x() {
    let rule = |c: &str| fittin_plan::ProgressionRule {
        condition: c.into(),
        actions: vec![],
        extra: Default::default(),
    };
    assert!(rule("on_success").matches(false) && !rule("on_success").matches(true));
    assert!(rule("on_failure").matches(true) && !rule("on_failure").matches(false));
    assert!(rule("${failed_sets} == 0").matches(false));
    assert!(rule("${failed_sets} > 0").matches(true));
    assert!(!rule("${failed_sets} >= 2").matches(true));
    assert!(!rule("${failed_sets} >= 2").matches(false));
}

#[test]
fn invalid_drop_segments_fail_to_decode_like_1x() {
    let with = |segments: &str| {
        format!(
            r#"{{"id":"t","name":"T","description":"","phases":[{{"id":"p","name":"P","workouts":[{{"id":"w","name":"W","exercises":[{{"id":"e","exerciseId":"x","name":"X","stages":[{{"id":"s","name":"S","rules":[],"sets":[{{"targetReps":5,"intensity":1,"dropTargets":{segments}}}]}}]}}]}}]}}]}}"#
        )
    };
    assert!(decode(&with(r#"[{"id":"a","kg":20,"reps":8}]"#)).is_ok());
    assert!(decode(&with("null")).is_ok());
    assert!(decode(&with(r#"[{"id":"a","kg":0,"reps":8}]"#)).is_err());
    assert!(decode(&with(r#"[{"id":"a","kg":20,"reps":8},{"id":"a","kg":10,"reps":8}]"#)).is_err());
}
