//! The tools: what the model is told about them is what the app understands.

use std::collections::BTreeSet;

use fittin_agent::tools::{self, Ask, HistoryArgs, Offered, SetArgs, WorkingArgs, all, read};
use serde_json::{Map, Value, json};

/// A value that fits a schema: with everything in it, or only what must be there.
fn example(schema: &Value, everything: bool) -> Value {
    if let Some(first) = schema.get("enum").and_then(|words| words.get(0)) {
        return first.clone();
    }
    match schema["type"].as_str().unwrap_or_else(|| panic!("no type: {schema}")) {
        "string" => json!("squat"),
        "integer" | "number" => schema.get("minimum").cloned().unwrap_or(json!(1)),
        "boolean" => json!(true),
        "array" => json!([example(&schema["items"], everything)]),
        "object" => {
            let required: BTreeSet<&str> =
                schema["required"].as_array().unwrap().iter().filter_map(Value::as_str).collect();
            let properties = schema["properties"].as_object().unwrap();
            for name in &required {
                assert!(properties.contains_key(*name), "{name} is required and not there");
            }
            let wanted = properties
                .iter()
                .filter(|(name, _)| everything || required.contains(name.as_str()));
            let made = wanted.map(|(name, schema)| (name.clone(), example(schema, everything)));
            Value::Object(made.collect::<Map<_, _>>())
        }
        other => panic!("{other}"),
    }
}

#[test]
fn the_app_understands_every_call_the_schemas_allow() {
    let tools = all(Offered::ALL);
    assert!(tools.len() >= 15);
    for tool in &tools {
        for everything in [false, true] {
            let arguments = example(&tool.parameters, everything).to_string();
            let ask = read(tool.name, &arguments);
            assert!(ask.is_ok(), "{} {arguments}: {ask:?}", tool.name);
        }
        let strange = json!({ "strange": 1 }).to_string();
        assert!(read(tool.name, &strange).unwrap_err().starts_with("wrong arguments: "));
        assert!(!tool.what.is_empty() && tool.what.len() < 520, "{}", tool.name);
    }
    let names: BTreeSet<&str> = tools.iter().map(|tool| tool.name).collect();
    assert_eq!(names.len(), tools.len(), "each name once");
}

#[test]
fn a_call_is_read_into_its_arguments() {
    let history = HistoryArgs { days: Some(28), ..HistoryArgs::default() };
    assert_eq!(read("get_history", r#"{"days":28}"#), Ok(Ask::History(history)));
    assert_eq!(read("get_history", " "), Ok(Ask::History(HistoryArgs::default())));
    assert_eq!(read("get_training", ""), Ok(Ask::Training));
    let working = r#"{"track":"t1","weight":102.5,"why":"RPE 9 twice."}"#;
    assert_eq!(
        read("propose_working_weight", working),
        Ok(Ask::ProposeWorking(WorkingArgs {
            track: "t1".into(),
            weight: 102.5,
            why: "RPE 9 twice.".into()
        }))
    );
    let correction = r#"{"workout":"w","sets":[{"set":"e1s1","reps":4}],"why":"Typo."}"#;
    let Ok(Ask::ProposeCorrection(correction)) = read("propose_correction", correction) else {
        panic!()
    };
    let set =
        SetArgs { set: "e1s1".into(), weight: None, reps: Some(4), rpe: None, not_done: false };
    assert_eq!(correction.sets, [set]);
}

#[test]
fn a_wrong_call_is_answered_with_what_is_wrong() {
    assert_eq!(read("delete_everything", "{}"), Err("there is no tool delete_everything".into()));
    let wrong = |tool, arguments| read(tool, arguments).unwrap_err();
    assert!(wrong("propose_max", r#"{"weight":100,"why":"x"}"#).contains("missing field `lift`"));
    assert!(wrong("get_history", r#"{"day":3}"#).contains("unknown field `day`"));
    assert!(wrong("get_history", r#"{"days":-3}"#).contains("invalid value"));
    assert!(wrong("get_history", r#"{"days":"#).contains("EOF"));
}

#[test]
fn a_tool_that_changes_something_only_proposes_it() {
    for tool in all(Offered::ALL) {
        let reads = ["get_", "list_", "find_", "show_"].iter().any(|at| tool.name.starts_with(at));
        assert_eq!(tool.proposes(), !reads, "{}", tool.name);
        if tool.proposes() {
            assert!(tool.what.starts_with("Proposes "), "{}", tool.name);
        }
    }
}

#[test]
fn preferences_are_only_proposed_when_the_lifter_lets_it() {
    let has = |remembers| {
        all(Offered { preferences: remembers, ..Offered::ALL })
            .iter()
            .any(|tool| tool.name == "propose_preference")
    };
    assert!(has(true) && !has(false));
}

#[test]
fn a_small_model_is_offered_everything_but_to_make_what_is_long_to_describe() {
    let names = |own| -> Vec<&str> {
        all(Offered { own, ..Offered::ALL }).iter().map(|tool| tool.name).collect()
    };
    let (all, few) = (names(true), names(false));
    let gone: Vec<&str> = all.into_iter().filter(|name| !few.contains(name)).collect();
    let long = |name: &str| ["program", "exercise", "palette"].iter().any(|it| name.contains(it));
    assert!(!gone.is_empty() && gone.iter().all(|name| name.starts_with("propose_") && long(name)));
    assert!(few.iter().any(|name| name.starts_with("propose_")), "{few:?}");
    assert!(few.iter().any(|name| !name.starts_with("propose_") && long(name)), "{few:?}");
    assert!(!few.iter().any(|name| name.starts_with("propose_") && long(name)), "{few:?}");
}

#[test]
fn a_tool_is_told_as_a_function() {
    let tool = &all(Offered::ALL)[0];
    let told = tool.definition();
    assert_eq!(told["type"], "function");
    assert_eq!(told["function"]["name"], tool.name);
    assert_eq!(told["function"]["description"], tool.what);
    assert_eq!(told["function"]["parameters"], tool.parameters);
}

#[test]
fn all_tools_together_leave_room_in_the_smallest_context() {
    let tokens = |offered| -> usize {
        let tools = all(offered);
        let told = tools.iter().map(|tool| tool.definition().to_string());
        told.map(|text| fittin_agent::context::tokens(&text)).sum()
    };
    // A program is long: a model that reads little at once is not asked to write one.
    let small = tokens(Offered { own: false, ..Offered::ALL });
    assert!(small < 4_000, "{small}");
    let all = tokens(Offered::ALL);
    assert!(all < 7_500 && all < tools::OWN_NEEDS as usize / 2, "{all}");
}
