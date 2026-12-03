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

/// Dart `double.toString()` for a finite value (JSON has no NaN or infinity): the shortest
/// digits that read back as the same double, padded with zeros, `.0` on whole values, and
/// exponent form when the decimal exponent is below -6 or from 21 (with an explicit `+`).
/// serde_json's own output differs: it uses exponents from 1e16 and below 1e-5.
fn dart_double(v: f64) -> String {
    let sign = if v.is_sign_negative() { "-" } else { "" };
    if v == 0.0 {
        return format!("{sign}0.0");
    }
    let (digits, exp) = shortest_digits(v.abs());
    // `digits` is d1 d2 ... dn and the value is d1.d2...dn × 10^exp.
    let n = digits.len() as i32;
    let text = if !(-6..21).contains(&exp) {
        let (head, tail) = digits.split_at(1);
        let plus = if exp >= 0 { "+" } else { "" };
        if tail.is_empty() {
            format!("{head}e{plus}{exp}")
        } else {
            format!("{head}.{tail}e{plus}{exp}")
        }
    } else if exp < 0 {
        format!("0.{}{digits}", "0".repeat((-exp - 1) as usize))
    } else if exp + 1 >= n {
        format!("{digits}{}.0", "0".repeat((exp + 1 - n) as usize))
    } else {
        let (whole, fraction) = digits.split_at((exp + 1) as usize);
        format!("{whole}.{fraction}")
    };
    format!("{sign}{text}")
}

/// Shortest round-trip digits of a positive `m`, and its decimal exponent.
///
/// Rust and Dart find the same number of digits. They differ only when the two closest
/// candidates of that length are exactly equally far from `m` (1113183699207714.25 can be
/// ...714.2 or ...714.3): Rust takes the upper one, Dart (double-conversion) the even one.
fn shortest_digits(m: f64) -> (String, i32) {
    let (digits, exp) = scientific(&format!("{m:e}"));
    if ends_odd(&digits)
        && let Some(even) = even_tie_candidate(m, digits.len())
    {
        return even;
    }
    (digits, exp)
}

/// When `m` is exactly halfway between two `n`-digit decimals, the even one, if it also
/// reads back as `m`.
fn even_tie_candidate(m: f64, n: usize) -> Option<(String, i32)> {
    // Cheap test first: halfway means the (n+1)-digit rounding ends in 5.
    let (next, _) = scientific(&format!("{m:.n$e}"));
    if !next.ends_with('5') {
        return None;
    }
    // 800 digits are more than any double has, so this is the exact value.
    let (exact, exp) = scientific(&format!("{m:.800e}"));
    let (lower, rest) = exact.split_at(n);
    if !rest.starts_with('5') || rest.bytes().skip(1).any(|d| d != b'0') {
        return None;
    }
    let (digits, exp) = if !ends_odd(lower) {
        (lower.to_owned(), exp)
    } else {
        let upper = increment_last_digit(lower);
        if upper.len() > lower.len() { (upper, exp + 1) } else { (upper, exp) }
    };
    let digits = digits.trim_end_matches('0').to_owned();
    let reads_back = format!("{digits}e{}", exp - digits.len() as i32 + 1).parse() == Ok(m);
    reads_back.then_some((digits, exp))
}

fn ends_odd(digits: &str) -> bool {
    digits.bytes().last().is_some_and(|d| (d - b'0') % 2 == 1)
}

/// Splits Rust's `{:e}` text ("1.25e-3") into its digits ("125") and exponent (-3).
fn scientific(text: &str) -> (String, i32) {
    let (mantissa, exp) = text.split_once('e').expect("`{:e}` output has an exponent");
    let digits = mantissa.bytes().filter(u8::is_ascii_digit).map(char::from).collect();
    (digits, exp.parse().expect("`{:e}` exponent is an integer"))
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
            (json!(-0.0), "-0.0"),
            (json!(1e-6), "0.000001"),
            (json!(1.5e300), "1.5e+300"),
            (json!(5e-324), "5e-324"),
            // Exactly halfway between two shortest candidates: Dart takes the even one.
            // (Written as sums because the exact values have more digits than clippy allows.)
            (json!(1_113_183_699_207_714.0 + 0.25), "1113183699207714.2"),
            (json!(-1_113_183_699_207_714.0 - 0.25), "-1113183699207714.2"),
            (json!(165_925_124_938_524.0 + 0.125), "165925124938524.12"),
            (json!(1_113_183_699_207_714.0 + 0.75), "1113183699207714.8"),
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
