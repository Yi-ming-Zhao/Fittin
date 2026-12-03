//! Differential test: `validate` against the 1.x Dart validator.
//!
//! The capture script (`tool/parity/capture_engine_goldens_test.dart`) breaks one thing at
//! a time in copies of the built-in plans (blank names, zero reps, unknown actions, jumps
//! to missing stages, ...) and records what `TemplateValidation.validate` reports. Rust must
//! report the same messages, at the same places, in the same order.
//!
//! Skipped without `FITTIN_ENGINE_GOLDENS`, like the engine parity test. The one check only
//! Rust has (unknown rule conditions) is tested in `builtin_round_trip.rs`.

use std::path::PathBuf;

use fittin_plan::{decode, validate};
use serde::Deserialize;
use serde_json::Value;

/// Must match `_format` in the capture script.
const FORMAT: u64 = 1;

#[derive(Deserialize)]
struct Captured {
    format: u64,
    cases: Vec<Case>,
}

#[derive(Deserialize)]
struct Case {
    name: String,
    template: Value,
    issues: Vec<Issue>,
}

#[derive(Debug, PartialEq, Deserialize)]
#[serde(rename_all = "camelCase")]
struct Issue {
    message: String,
    workout_id: Option<String>,
    exercise_id: Option<String>,
    stage_id: Option<String>,
}

#[test]
fn validation_matches_dart() {
    let Some(dir) = std::env::var_os("FITTIN_ENGINE_GOLDENS").map(PathBuf::from) else {
        eprintln!("skipped: set FITTIN_ENGINE_GOLDENS (see engine/tests/golden_parity.rs)");
        return;
    };
    let path = dir.join("validation.json");
    let text = std::fs::read_to_string(&path)
        .unwrap_or_else(|e| panic!("cannot read {}: {e}", path.display()));
    let captured: Captured = serde_json::from_str(&text).expect("validation.json has cases");
    assert_eq!(captured.format, FORMAT, "capture script and test disagree on the file format");

    let mut failures = Vec::new();
    for case in &captured.cases {
        let template = match decode(&case.template.to_string()) {
            Ok(t) => t,
            Err(e) => {
                failures.push(format!("{}: Rust cannot decode it: {e}", case.name));
                continue;
            }
        };
        let rust: Vec<Issue> = validate(&template)
            .into_iter()
            .map(|i| Issue {
                message: i.message,
                workout_id: i.workout_id,
                exercise_id: i.exercise_id,
                stage_id: i.stage_id,
            })
            .collect();
        if rust != case.issues {
            failures.push(format!("{}\n  Dart: {:?}\n  Rust: {:?}", case.name, case.issues, rust));
        }
    }

    let invalid = captured.cases.iter().filter(|c| !c.issues.is_empty()).count();
    eprintln!("checked {} validation cases, {invalid} of them invalid", captured.cases.len());
    let shown: Vec<&str> = failures.iter().take(20).map(String::as_str).collect();
    assert!(
        failures.is_empty(),
        "{} of {} cases differ from the Dart validator:\n{}",
        failures.len(),
        captured.cases.len(),
        shown.join("\n")
    );
    assert!(captured.cases.len() >= 100, "too few cases to be a real check");
    assert!(invalid < captured.cases.len(), "the valid boundary case is missing");
}
