//! Differential test: the Rust engine against the 1.x Dart engine.
//!
//! `tool/parity/capture_engine_goldens_test.dart` plays made-up athletes through every
//! built-in plan, plus a variant of each plan that turns on features no built-in plan
//! uses, and writes the input and output of every step. This test replays each workout
//! and requires the same session, back-off suggestions and conclusion, field by field.
//! It also records how Dart prints a few thousand doubles, which Rust must match because
//! the schedule token contains printed numbers.
//!
//! CI runs the capture first and points `FITTIN_ENGINE_GOLDENS` at its output. Without
//! that variable the tests are skipped, so `cargo test` still works without Flutter.
//!
//! Every value goes through the Rust model on both sides before comparing, so a field
//! the Rust model drops shows up as a difference instead of being ignored.

use std::collections::BTreeSet;
use std::path::{Path, PathBuf};

use fittin_engine::backoff::top_set_backoff;
use fittin_engine::token::{dart_to_fixed6, dart_to_string};
use fittin_engine::{
    ExerciseLog, ProgramEngine, ProgramInstance, ProgramProgress, TrainingState, WorkoutSession,
};
use fittin_plan::{PlanTemplate, builtin};
use serde::de::DeserializeOwned;
use serde::{Deserialize, Serialize};
use serde_json::Value;

/// Must match `_format` in the capture script.
const FORMAT: u64 = 1;
/// A run with fewer workouts than this is not a real check.
const MIN_WORKOUTS: usize = 400;
const MAX_REPORTED: usize = 40;

/// The engine's answer for one workout, in the shape the capture script writes.
#[derive(Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
struct Conclusion {
    next_workout_index: usize,
    updated_states: Vec<TrainingState>,
    logs: Vec<ExerciseLog>,
    updated_engine_state: ProgramProgress,
}

#[derive(Deserialize)]
#[serde(rename_all = "camelCase")]
struct Index {
    format: u64,
    built_in_template_ids: Vec<String>,
    scenarios: Vec<String>,
}

fn goldens_dir() -> Option<PathBuf> {
    let dir = std::env::var_os("FITTIN_ENGINE_GOLDENS").map(PathBuf::from);
    if dir.is_none() {
        eprintln!(
            "skipped: set FITTIN_ENGINE_GOLDENS to the output of \
             tool/parity/capture_engine_goldens_test.dart"
        );
    }
    dir
}

fn read_json(path: &Path) -> Value {
    let text = std::fs::read_to_string(path)
        .unwrap_or_else(|e| panic!("cannot read {}: {e}", path.display()));
    serde_json::from_str(&text).unwrap_or_else(|e| panic!("{} is not JSON: {e}", path.display()))
}

fn read_index(dir: &Path) -> Index {
    let index: Index = serde_json::from_value(read_json(&dir.join("index.json")))
        .expect("index.json has the expected fields");
    assert_eq!(index.format, FORMAT, "capture script and test disagree on the file format");
    index
}

/// Dart writes `null` for absent optional fields; Rust leaves them out. Both mean "none".
fn strip_nulls(value: &mut Value) {
    match value {
        Value::Object(map) => {
            map.retain(|_, v| !v.is_null());
            map.values_mut().for_each(strip_nulls);
        }
        Value::Array(items) => items.iter_mut().for_each(strip_nulls),
        _ => {}
    }
}

fn encoded<T: Serialize>(value: &T) -> Value {
    let mut json = serde_json::to_value(value).expect("engine types serialize");
    strip_nulls(&mut json);
    json
}

/// Decodes Dart JSON into the Rust model.
fn decoded<T: DeserializeOwned>(what: &str, value: &Value) -> Result<T, String> {
    let mut value = value.clone();
    strip_nulls(&mut value);
    serde_json::from_value(value)
        .map_err(|e| format!("{what}: Rust cannot decode the Dart JSON: {e}"))
}

/// Dart JSON as the Rust model sees it.
fn canonical<T: DeserializeOwned + Serialize>(what: &str, value: &Value) -> Result<Value, String> {
    decoded::<T>(what, value).map(|typed| encoded(&typed))
}

/// Names an array item by its id where it has one, so reports point at the exercise or set.
fn item_label(item: &Value, index: usize) -> String {
    ["id", "exerciseId"]
        .iter()
        .find_map(|key| item.get(*key).and_then(Value::as_str))
        .map_or_else(|| index.to_string(), |id| format!("{index}:{id}"))
}

/// Lists every difference. Numbers must match exactly, including int versus float, because
/// 1.x writes `1` and `1.0` differently into the schedule token.
fn diff(path: &str, dart: &Value, rust: &Value, out: &mut Vec<String>) {
    match (dart, rust) {
        (Value::Object(d), Value::Object(r)) => {
            let keys: BTreeSet<&String> = d.keys().chain(r.keys()).collect();
            for key in keys {
                let path = format!("{path}.{key}");
                match (d.get(key), r.get(key)) {
                    (Some(d), Some(r)) => diff(&path, d, r, out),
                    (Some(d), None) => out.push(format!("{path}: Dart {d}, Rust has no value")),
                    (None, Some(r)) => out.push(format!("{path}: Dart has no value, Rust {r}")),
                    (None, None) => {}
                }
            }
        }
        (Value::Array(d), Value::Array(r)) => {
            if d.len() != r.len() {
                out.push(format!("{path}: Dart has {} items, Rust {}", d.len(), r.len()));
            }
            for (i, (d, r)) in d.iter().zip(r).enumerate() {
                diff(&format!("{path}[{}]", item_label(d, i)), d, r, out);
            }
        }
        _ if dart == rust => {}
        _ => out.push(format!("{path}: Dart {dart}, Rust {rust}")),
    }
}

fn fail_with(failures: &[String], checked: &str) -> ! {
    let shown: Vec<&str> = failures.iter().take(MAX_REPORTED).map(String::as_str).collect();
    panic!(
        "{} differences from the Dart engine ({checked}). First {}:\n{}",
        failures.len(),
        shown.len(),
        shown.join("\n")
    );
}

#[derive(Default)]
struct Tally {
    workouts: usize,
    sets: usize,
    backoff_suggestions: usize,
    /// Reorder and skip steps; checked once microcycle scheduling is ported (tasks.md 1.3).
    schedule_steps: usize,
    templates: BTreeSet<String>,
}

fn check_workout(
    template: &PlanTemplate,
    step: &Value,
    at: &str,
    tally: &mut Tally,
    failures: &mut Vec<String>,
) -> Result<(), String> {
    let engine = ProgramEngine::for_template(template);
    let instance: ProgramInstance = decoded(&format!("{at}: instance"), &step["instance"])?;
    let workout_id = step["workoutId"].as_str().ok_or(format!("{at}: no workoutId"))?;
    let workout = template
        .find_workout(workout_id)
        .ok_or(format!("{at}: workout {workout_id} is not in the plan"))?;

    // 1. The session the engine prescribes.
    let expected = canonical::<WorkoutSession>(&format!("{at}: session"), &step["session"])?;
    match engine.build_session(template, &instance, workout) {
        Ok(session) => diff(&format!("{at}: session"), &expected, &encoded(&session), failures),
        Err(e) => failures.push(format!("{at}: build_session failed: {e}")),
    }

    // 2. Top-set back-off for every set of what the athlete did.
    let performed: WorkoutSession = decoded(&format!("{at}: performed"), &step["performed"])?;
    let backoff: Vec<Vec<Option<f64>>> = performed
        .exercises
        .iter()
        .map(|e| (0..e.sets.len()).map(|i| top_set_backoff(&performed, e, i)).collect())
        .collect();
    tally.sets += backoff.iter().map(Vec::len).sum::<usize>();
    tally.backoff_suggestions += backoff.iter().flatten().flatten().count();
    diff(&format!("{at}: backoff"), &step["backoff"], &encoded(&backoff), failures);

    // 3. The conclusion: next workout, new states, logs, engine state.
    let expected = canonical::<Conclusion>(&format!("{at}: result"), &step["result"])?;
    match engine.conclude(template, &instance, &performed) {
        Ok(r) => {
            let actual = Conclusion {
                next_workout_index: r.next_workout_index,
                updated_states: r.updated_states,
                logs: r.logs,
                updated_engine_state: r.updated_engine_state,
            };
            diff(&format!("{at}: result"), &expected, &encoded(&actual), failures);
        }
        Err(e) => failures.push(format!("{at}: conclude failed: {e}")),
    }
    tally.workouts += 1;
    Ok(())
}

#[test]
fn rust_engine_matches_dart_goldens() {
    let Some(dir) = goldens_dir() else { return };
    let index = read_index(&dir);
    let mut tally = Tally::default();
    let mut failures = Vec::new();

    for scenario in &index.scenarios {
        let doc = read_json(&dir.join(format!("{scenario}.json")));
        assert_eq!(doc["format"].as_u64(), Some(FORMAT), "{scenario}: file format");
        let template: PlanTemplate =
            match decoded(&format!("{scenario}: template"), &doc["template"]) {
                Ok(t) => t,
                Err(e) => {
                    failures.push(e);
                    continue;
                }
            };
        tally.templates.insert(template.id.clone());
        let steps = doc["steps"].as_array().expect("steps is an array");
        for (n, step) in steps.iter().enumerate() {
            let at = format!("{scenario} step {n}");
            let outcome = match step["kind"].as_str() {
                Some("workout") => check_workout(&template, step, &at, &mut tally, &mut failures),
                Some("reorder" | "skip") => {
                    tally.schedule_steps += 1;
                    Ok(())
                }
                other => Err(format!("{at}: unknown step kind {other:?}")),
            };
            if let Err(e) = outcome {
                failures.push(e);
            }
        }
    }

    let checked = format!(
        "{} workouts, {} sets, {} back-off suggestions, {} plans; {} reorder/skip steps not yet checked",
        tally.workouts,
        tally.sets,
        tally.backoff_suggestions,
        tally.templates.len(),
        tally.schedule_steps,
    );
    eprintln!("checked {checked}");
    if !failures.is_empty() {
        fail_with(&failures, &checked);
    }
    assert!(tally.workouts >= MIN_WORKOUTS, "only {checked}; the capture is too small");
    assert!(tally.backoff_suggestions > 0, "no back-off suggestion was checked");
    for id in &index.built_in_template_ids {
        assert!(tally.templates.contains(id), "built-in plan {id} was not replayed");
    }
}

/// Clears the fields the Rust model does not know, which the engine cannot read anyway.
fn known_fields(mut t: PlanTemplate) -> PlanTemplate {
    t.extra.clear();
    for phase in &mut t.phases {
        phase.extra.clear();
        for workout in &mut phase.workouts {
            workout.extra.clear();
            for exercise in &mut workout.exercises {
                exercise.extra.clear();
                for stage in &mut exercise.stages {
                    stage.extra.clear();
                    stage.sets.iter_mut().for_each(|s| s.extra.clear());
                    for rule in &mut stage.rules {
                        rule.extra.clear();
                        rule.actions.iter_mut().for_each(|a| a.extra.clear());
                    }
                }
            }
        }
    }
    t
}

/// The app normalizes built-in plans when it loads them (`seed_utils.dart`). The Rust
/// catalog must give the engine the same plan, or every user of that plan would diverge.
#[test]
fn built_in_catalog_matches_the_plans_the_dart_app_loads() {
    let Some(dir) = goldens_dir() else { return };
    let index = read_index(&dir);
    let rust_catalog = builtin::all().expect("built-in plans decode");

    let rust_ids: BTreeSet<&str> = rust_catalog.iter().map(|t| t.id.as_str()).collect();
    let dart_ids: BTreeSet<&str> = index.built_in_template_ids.iter().map(String::as_str).collect();
    assert_eq!(rust_ids, dart_ids, "the Rust catalog and the Dart seeds list different plans");

    let mut failures = Vec::new();
    for rust in rust_catalog {
        let scenario = index
            .scenarios
            .iter()
            .find(|s| s.starts_with(&format!("{}.", rust.id)) && !s.ends_with(".variant"))
            .unwrap_or_else(|| panic!("no captured scenario for {}", rust.id));
        let doc = read_json(&dir.join(format!("{scenario}.json")));
        let dart: PlanTemplate = match decoded(&rust.id, &doc["template"]) {
            Ok(t) => t,
            Err(e) => {
                failures.push(e);
                continue;
            }
        };
        let id = rust.id.clone();
        diff(&id, &encoded(&known_fields(dart)), &encoded(&known_fields(rust)), &mut failures);
    }
    if !failures.is_empty() {
        fail_with(&failures, "built-in plan catalog");
    }
}

/// The schedule token embeds Dart's `toString()` and `toStringAsFixed(6)` text. The capture
/// records both for a few thousand doubles (ties, huge and tiny values, negative zero).
#[test]
fn numbers_print_like_dart() {
    let Some(dir) = goldens_dir() else { return };
    let doc = read_json(&dir.join("numbers.json"));
    assert_eq!(doc["format"].as_u64(), Some(FORMAT), "numbers.json: file format");
    let cases = doc["cases"].as_array().expect("cases is an array");
    let mut failures = Vec::new();
    for case in cases {
        let value = &case["value"];
        let v = value.as_f64().expect("every case is a number");
        let text = dart_to_string(value);
        if case["toString"].as_str() != Some(text.as_str()) {
            failures.push(format!("{v:?}.toString(): Dart {}, Rust {text}", case["toString"]));
        }
        let fixed = dart_to_fixed6(v);
        if case["fixed6"].as_str() != Some(fixed.as_str()) {
            failures
                .push(format!("{v:?}.toStringAsFixed(6): Dart {}, Rust {fixed}", case["fixed6"]));
        }
    }
    if !failures.is_empty() {
        fail_with(&failures, &format!("{} numbers", cases.len()));
    }
    assert!(cases.len() >= 5000, "only {} numbers; the capture is too small", cases.len());
}
