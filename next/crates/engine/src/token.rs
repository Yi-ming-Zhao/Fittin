//! The schedule token: a fingerprint of everything that decides today's session. A draft
//! whose token no longer matches the instance is stale. Ported from
//! `buildWorkoutScheduleToken` in `program_engine.dart`; the text is byte-identical to 1.x
//! so drafts imported from 1.x stay valid.

use serde_json::Value;

use crate::model::{ProgramInstance, progress_keys};

pub fn schedule_token(instance: &ProgramInstance) -> String {
    let mut parts = vec![format!("workout={}", instance.current_workout_index)];

    let mut engine: Vec<_> = instance
        .engine_state
        .0
        .iter()
        .filter(|(k, _)| !progress_keys::NOT_IN_TOKEN.contains(&k.as_str()))
        .collect();
    engine.sort_by(|a, b| a.0.cmp(b.0));
    parts.extend(engine.into_iter().map(|(k, v)| format!("{k}={}", dart_to_string(v))));

    let mut states: Vec<_> = instance.states.iter().collect();
    states.sort_by(|a, b| a.workout_id.cmp(&b.workout_id).then(a.exercise_id.cmp(&b.exercise_id)));
    parts.extend(states.into_iter().map(|s| {
        format!(
            "{}:{}:{}:{}:{}:{}",
            s.workout_id,
            s.exercise_id,
            s.current_stage_id,
            dart_to_fixed6(s.base_weight),
            s.history.len(),
            s.history.join(",")
        )
    }));

    // BTreeMap iterates in key order, matching the 1.x sort.
    parts.extend(
        instance.training_max_profile.iter().map(|(k, v)| format!("tm:{k}={}", dart_to_fixed6(*v))),
    );
    parts.join("|")
}

/// Dart `toStringAsFixed(6)`. Rust's `{:.6}` rounds exact ties to even; Dart rounds them
/// away from zero. An exact tie at the 7th decimal is only possible when the value has at
/// most 7 binary fraction digits (`v * 128` is whole), so only that case needs care.
///
/// From 1e21 up Dart switches to `toStringAsExponential()`, which prints like `toString()`.
pub fn dart_to_fixed6(v: f64) -> String {
    if v.abs() >= 1e21 {
        return dart_double(v);
    }
    if (v * 128.0).fract() == 0.0 {
        let seven = format!("{v:.7}"); // exact for such values
        if let Some(six) = seven.strip_suffix('5') {
            return increment_last_digit(six);
        }
    }
    format!("{v:.6}")
}

/// Adds one unit in the last place to a decimal string, carrying as needed.
fn increment_last_digit(text: &str) -> String {
    let mut digits: Vec<u8> = text.bytes().collect();
    let mut i = digits.len();
    loop {
        if i == 0 {
            let at = usize::from(digits.first() == Some(&b'-'));
            digits.insert(at, b'1');
            break;
        }
        i -= 1;
        match digits[i] {
            b'9' => digits[i] = b'0',
            b'0'..=b'8' => {
                digits[i] += 1;
                break;
            }
            _ => {}
        }
    }
    String::from_utf8(digits).expect("ASCII digits")
}

/// Dart's `toString()` for a decoded JSON value.
pub fn dart_to_string(value: &Value) -> String {
    match value {
        Value::Null => "null".into(),
        Value::Bool(b) => b.to_string(),
        Value::Number(n) => match n.as_f64() {
            Some(v) if n.is_f64() => dart_double(v),
            _ => n.to_string(),
        },
        Value::String(s) => s.clone(),
        Value::Array(items) => {
            format!("[{}]", items.iter().map(dart_to_string).collect::<Vec<_>>().join(", "))
        }
        Value::Object(map) => format!(
            "{{{}}}",
            map.iter()
                .map(|(k, v)| format!("{k}: {}", dart_to_string(v)))
                .collect::<Vec<_>>()
                .join(", ")
        ),
    }
}

/// Dart `double.toString()` for a finite value (JSON has no NaN or infinity): shortest
/// round-trip digits padded with zeros, `.0` on integral values, and exponent form below
/// 1e-6 or from 1e21 (with an explicit `+` for positive exponents). serde_json's own
/// output differs: it uses exponents from 1e16 and below 1e-5.
fn dart_double(v: f64) -> String {
    let magnitude = v.abs();
    if magnitude != 0.0 && !(1e-6..1e21).contains(&magnitude) {
        let s = format!("{v:e}");
        return match s.split_once('e') {
            Some((m, e)) if !e.starts_with('-') => format!("{m}e+{e}"),
            _ => s,
        };
    }
    // `{v}` is the shortest form padded with zeros; `{v:.1}` would print the exact binary
    // value (1070033427045336320.0 where Dart prints 1070033427045336300.0).
    if v.fract() == 0.0 { format!("{v}.0") } else { format!("{v}") }
}

#[cfg(test)]
mod tests {
    use super::*;
    use serde_json::json;

    #[test]
    fn fixed_six_matches_dart_on_ties() {
        let cases = [
            (102.5, "102.500000"),
            (0.0078125, "0.007813"),
            (-0.0078125, "-0.007813"),
            (0.0234375, "0.023438"), // 3/128: tie that rounds up either way
            (100.0078125, "100.007813"),
            (0.1 + 0.2, "0.300000"),
            (0.123_456_49, "0.123456"), // looks like a tie at 7 digits, but is not one
        ];
        for (v, expected) in cases {
            assert_eq!(dart_to_fixed6(v), expected, "{v:?}");
        }
        assert_eq!(increment_last_digit("9.999999"), "10.000000");
        assert_eq!(increment_last_digit("-9.999999"), "-10.000000");
    }

    #[test]
    fn dart_number_and_collection_text() {
        let cases = [
            (json!(3), "3"),
            (serde_json::from_str::<Value>("3.0").unwrap(), "3.0"),
            (json!(0.1), "0.1"),
            (json!(1.5e-7), "1.5e-7"),
            (json!(1e21), "1e+21"),
            (json!(1e17), "100000000000000000.0"),
            (json!(1.070_033_427_045_336_3e18), "1070033427045336300.0"),
            (json!(2.5e-6), "0.0000025"),
            (json!(-2.5), "-2.5"),
            (json!(null), "null"),
            (json!(true), "true"),
            (json!("text"), "text"),
            (json!([1, "a", [2.5]]), "[1, a, [2.5]]"),
            (json!({"schemaVersion": 1, "x": {"y": false}}), "{schemaVersion: 1, x: {y: false}}"),
        ];
        for (value, expected) in cases {
            assert_eq!(dart_to_string(&value), expected, "{value}");
        }
    }
}
