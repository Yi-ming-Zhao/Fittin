//! Every read helper on a decoded plan: lookups, localized text, `engineConfig` accessors
//! and the 1.x defaults for missing fields. The engine relies on these, but its tests only
//! reach the parts the built-in plans happen to use, so each helper is pinned here.

use fittin_core::LoadUnit;
use fittin_plan::lookup::Condition;
use fittin_plan::{
    CompletionMetric, Exercise, PlanTemplate, ProgressionRule, SetDefinition, SetRole, SetType,
    decode,
};
use serde_json::{Value, json};

fn plan(value: Value) -> PlanTemplate {
    decode(&value.to_string()).expect("test plan decodes")
}

fn exercise(fields: Value) -> Exercise {
    let mut value = json!({ "id": "e", "exerciseId": "x", "name": "X", "stages": [] });
    value.as_object_mut().unwrap().extend(fields.as_object().unwrap().clone());
    serde_json::from_value(value).expect("test exercise decodes")
}

fn workout(id: &str) -> Value {
    json!({ "id": id, "name": id, "exercises": [] })
}

/// Phase 1 has no workouts, phase 2 has a and b, phase 3 has c.
fn three_phases() -> PlanTemplate {
    plan(json!({ "id": "t", "name": "T", "description": "", "phases": [
        { "id": "p1", "name": "P1", "workouts": [] },
        { "id": "p2", "name": "P2", "workouts": [workout("a"), workout("b")] },
        { "id": "p3", "name": "P3", "workouts": [workout("c")] }
    ] }))
}

#[test]
fn workouts_are_found_across_phases() {
    let t = three_phases();
    let ids = |w: Option<&fittin_plan::Workout>| w.map(|w| w.id.clone());
    assert_eq!(t.workout_count(), 3);
    assert_eq!(ids(t.workout_by_index(0)), Some("a".into()));
    assert_eq!(ids(t.workout_by_index(2)), Some("c".into()));
    // Wraps around like 1.x `workoutByIndex`.
    assert_eq!(ids(t.workout_by_index(3)), Some("a".into()));
    assert_eq!(ids(t.workout_by_index(7)), Some("b".into()));
    assert_eq!(ids(t.find_workout("b")), Some("b".into()));
    assert_eq!(ids(t.find_workout("z")), None);
    assert_eq!(t.index_of_workout("a"), Some(0));
    assert_eq!(t.index_of_workout("c"), Some(2));
    assert_eq!(t.index_of_workout("z"), None);
    // The first phase with workouts sets the week length.
    assert_eq!(t.workouts_per_cycle_week(), Some(2));

    let empty = plan(json!({ "id": "t", "name": "T", "description": "", "phases": [
        { "id": "p1", "name": "P1", "workouts": [] }
    ] }));
    assert_eq!(empty.workout_count(), 0);
    assert!(empty.workout_by_index(0).is_none());
    assert_eq!(empty.workouts_per_cycle_week(), None);
}

#[test]
fn localized_text_falls_back_to_the_plain_text() {
    let t = plan(json!({
        "id": "t", "name": "Strength", "description": "Plain",
        "localizedName": { "zh": "力量" }, "localizedDescription": { "zh": "说明" },
        "phases": [{ "id": "p", "name": "P", "workouts": [{
            "id": "w", "name": "Day 1", "dayLabel": "Mon",
            "localizedName": { "zh": "第一天" }, "localizedDayLabel": { "zh": "周一" },
            "exercises": [{ "id": "e", "exerciseId": "x", "name": "Squat",
                            "localizedName": { "zh": "深蹲" }, "stages": [] }] }] }]
    }));
    let w = t.workout_by_index(0).unwrap();
    let e = &w.exercises[0];
    for (locale, expected) in [
        ("zh", ["力量", "说明", "第一天", "周一", "深蹲"]),
        ("ja", ["Strength", "Plain", "Day 1", "Mon", "Squat"]),
    ] {
        let shown = [
            t.display_name(locale),
            t.display_description(locale),
            w.display_name(locale),
            w.display_day_label(locale),
            e.display_name(locale),
        ];
        assert_eq!(shown, expected, "{locale}");
    }
}

#[test]
fn stages_are_found_by_id_or_fall_back_to_the_first() {
    let e = exercise(json!({ "stages": [
        { "id": "s1", "name": "S1", "sets": [], "rules": [] },
        { "id": "s2", "name": "S2", "sets": [], "rules": [] }
    ] }));
    assert_eq!(e.stage_by_id("s2").unwrap().id, "s2");
    assert_eq!(e.stage_by_id("gone").unwrap().id, "s1");
    assert_eq!(e.stage_index("s1"), Some(0));
    assert_eq!(e.stage_index("s2"), Some(1));
    assert_eq!(e.stage_index("gone"), None);
    assert!(exercise(json!({})).stage_by_id("s1").is_none());
}

#[test]
fn load_units() {
    let cases = [
        ("kg", Some(LoadUnit::Kg), LoadUnit::Kg),
        ("lbs", Some(LoadUnit::Lbs), LoadUnit::Kg),
        ("bodyweight", Some(LoadUnit::Bodyweight), LoadUnit::Bodyweight),
        ("cable_stack", Some(LoadUnit::CableStack), LoadUnit::CableStack),
        ("percent_1rm", Some(LoadUnit::Percent1rm), LoadUnit::Percent1rm),
        ("stone", None, LoadUnit::Kg),
    ];
    for (wire, unit, shown) in cases {
        let e = exercise(json!({ "loadUnit": wire }));
        assert_eq!(e.load_unit(), unit, "{wire}");
        assert_eq!(e.session_display_unit(), shown, "{wire}");
        assert_eq!(e.uses_percent_1rm(), wire == "percent_1rm", "{wire}");
    }
    assert_eq!(exercise(json!({})).load_unit(), Some(LoadUnit::Kg));
}

#[test]
fn set_types_are_inferred_when_missing() {
    let set = |fields: Value| -> SetDefinition {
        let mut value = json!({ "targetReps": 5, "intensity": 1.0 });
        value.as_object_mut().unwrap().extend(fields.as_object().unwrap().clone());
        serde_json::from_value(value).unwrap()
    };
    let cases = [
        (json!({}), SetType::StraightSet, true),
        (json!({ "isAmrap": true }), SetType::AmrapSet, true),
        (json!({ "kind": "warmup" }), SetType::WarmupSet, false),
        (json!({ "kind": "warmup", "isAmrap": true }), SetType::WarmupSet, false),
        (json!({ "setType": "top_set", "isAmrap": true }), SetType::TopSet, true),
        (json!({ "kind": "working", "setType": "backoff_set" }), SetType::BackoffSet, true),
    ];
    for (fields, expected, working) in cases {
        let s = set(fields.clone());
        assert_eq!(s.resolved_set_type(), expected, "{fields}");
        assert_eq!(s.is_working(), working, "{fields}");
        assert_eq!(s.kind == SetRole::Working, working, "{fields}");
    }
}

#[test]
fn rule_conditions_have_one_wire_form_each() {
    for condition in [Condition::OnSuccess, Condition::OnFailure] {
        let rule: ProgressionRule =
            serde_json::from_value(json!({ "condition": condition.as_wire(), "actions": [] }))
                .unwrap();
        assert_eq!(rule.condition(), Some(condition));
    }
    assert_eq!(Condition::OnSuccess.as_wire(), "on_success");
    assert_eq!(Condition::OnFailure.as_wire(), "on_failure");
}

#[test]
fn missing_fields_take_the_1x_defaults() {
    let t = plan(json!({ "id": "t", "name": "T", "description": "", "phases": [
        { "id": "p", "name": "P", "workouts": [{ "id": "w", "name": "W", "exercises": [
            { "id": "e", "exerciseId": "x", "name": "X",
              "stages": [{ "id": "s", "name": "S", "sets": [], "rules": [] }] }] }] }
    ] }));
    let w = t.workout_by_index(0).unwrap();
    let e = &w.exercises[0];
    assert_eq!(w.estimated_duration_minutes, 45);
    assert_eq!(e.rest_seconds, 120);
    assert_eq!(e.rounding_increment, 2.5);
    assert_eq!(e.training_max_multiplier, 1.0);
    assert_eq!(e.stages[0].base_percent, 1.0);
}

#[test]
fn up_to_twenty_drop_segments() {
    let set = |count: usize| {
        let segments: Vec<_> =
            (0..count).map(|i| json!({ "id": format!("d{i}"), "kg": 10, "reps": 8 })).collect();
        serde_json::from_value::<SetDefinition>(
            json!({ "targetReps": 5, "intensity": 1.0, "dropTargets": segments }),
        )
    };
    assert_eq!(set(19).unwrap().drop_targets.len(), 19);
    assert_eq!(set(20).unwrap().drop_targets.len(), 20);
    let err = set(21).unwrap_err().to_string();
    assert!(err.contains("too many drop-set segments"), "{err}");
}

#[test]
fn template_config() {
    let t = |config: Value| {
        plan(json!({ "id": "t", "name": "T", "description": "", "engineConfig": config,
                     "phases": [] }))
        .engine_config
    };
    let c = t(json!({ "retestWeekStage": "t1-retest", "cycleLengthWeeks": 12,
                      "strengthBasis": "fiveRepMax" }));
    assert_eq!(c.retest_week_stage(), Some("t1-retest"));
    assert_eq!(c.cycle_length_weeks(), Some(12));
    assert!(c.uses_five_rep_max());
    // 1.x type checks: a number is not a stage id, and 12.0 is not an int.
    let c = t(json!({ "retestWeekStage": 3, "cycleLengthWeeks": 12.0, "strengthBasis": "tm" }));
    assert_eq!(c.retest_week_stage(), None);
    assert_eq!(c.cycle_length_weeks(), None);
    assert!(!c.uses_five_rep_max());
}

#[test]
fn exercise_config() {
    let c = exercise(json!({ "engineConfig": {
        "notes": "Brace hard", "progression": "Add 2.5 kg after a clean session",
        "localizedNotes": { "zh": "核心收紧", "ja": 3 }
    } }))
    .engine_config;
    assert_eq!(c.notes(), Some("Brace hard"));
    assert_eq!(c.progression_note(), Some("Add 2.5 kg after a clean session"));
    // Entries that are not text are dropped.
    assert_eq!(
        c.localized_notes().into_iter().collect::<Vec<_>>(),
        [("zh".into(), "核心收紧".into())]
    );

    let empty = exercise(json!({})).engine_config;
    assert_eq!(empty.notes(), None);
    assert_eq!(empty.progression_note(), None);
    assert!(empty.localized_notes().is_empty());
}

#[test]
fn stage_config() {
    let stage = |config: Value| {
        exercise(json!({ "stages": [
            { "id": "s", "name": "S", "engineConfig": config, "sets": [], "rules": [] }] }))
        .stages[0]
            .engine_config
            .clone()
    };
    let metric = |config: Value| stage(config).completion_metric();
    assert_eq!(metric(json!({})), None);
    assert_eq!(metric(json!({ "completionMetric": "perSet" })), None);
    assert_eq!(
        metric(json!({ "completionMetric": "totalWorkReps" })),
        Some(CompletionMetric::TotalWorkReps)
    );
    assert_eq!(
        metric(json!({ "completionMetric": "lastWorkReps", "lastWorkReps": 8 })),
        Some(CompletionMetric::LastWorkReps { threshold: Some(8) })
    );
    assert_eq!(
        metric(json!({ "completionMetric": "lastWorkReps" })),
        Some(CompletionMetric::LastWorkReps { threshold: None })
    );

    let on = stage(json!({ "requiresEnteredLoad": true, "loadSource": "fixedBase",
                           "topSetBackoff": "88-90/v1" }));
    assert!(on.requires_entered_load());
    assert!(on.uses_fixed_base());
    assert!(on.uses_top_set_backoff());
    // Only the exact values count: no truthy strings, no other rule versions.
    let off = stage(json!({ "requiresEnteredLoad": "true", "loadSource": "rpeTable",
                            "topSetBackoff": "88-90/v2" }));
    assert!(!off.requires_entered_load());
    assert!(!off.uses_fixed_base());
    assert!(!off.uses_top_set_backoff());
    let unset = stage(json!({}));
    assert!(!unset.requires_entered_load() && !unset.uses_fixed_base());
    assert!(!unset.uses_top_set_backoff());
}
