//! Load rounding. Ported from `roundToIncrement` in `lib/src/domain/models/training_max.dart`.

/// Rounds `value` to the nearest multiple of `increment`, halves away from zero
/// (Dart's `roundToDouble` and Rust's `f64::round` agree). A non-positive increment
/// returns the value unchanged.
pub fn round_to_increment(value: f64, increment: f64) -> f64 {
    if increment <= 0.0 {
        return value;
    }
    (value / increment).round() * increment
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn rounds_to_nearest_step() {
        assert_eq!(round_to_increment(101.2, 2.5), 100.0);
        assert_eq!(round_to_increment(101.25, 2.5), 102.5); // tie goes away from zero
        assert_eq!(round_to_increment(-1.25, 2.5), -2.5);
        assert_eq!(round_to_increment(77.0, 0.0), 77.0);
        assert_eq!(round_to_increment(77.0, -1.0), 77.0);
    }

    #[test]
    fn result_is_a_multiple_of_the_step() {
        for step in [0.5, 1.0, 1.25, 2.5, 5.0] {
            for i in 0..2000 {
                let v = i as f64 * 0.37;
                let r = round_to_increment(v, step);
                assert!((r / step - (r / step).round()).abs() < 1e-9, "{v} {step} {r}");
                assert!((r - v).abs() <= step / 2.0 + 1e-9);
            }
        }
    }
}
