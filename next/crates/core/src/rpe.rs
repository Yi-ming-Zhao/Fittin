//! RPE load table. Ported from `resolveSetIntensity` / `_rpeLoadPercentages` in
//! `lib/src/domain/program_engine.dart`.

/// Fraction of 1RM for 1–12 reps, one row per half RPE step from 6.5 (13) to 10 (20).
const TABLE: [[f64; 12]; 8] = [
    // 6.5
    [0.878, 0.85, 0.824, 0.799, 0.774, 0.751, 0.723, 0.694, 0.667, 0.64, 0.613, 0.586],
    // 7
    [0.892, 0.863, 0.837, 0.811, 0.786, 0.762, 0.739, 0.707, 0.68, 0.653, 0.626, 0.599],
    // 7.5
    [0.907, 0.878, 0.85, 0.824, 0.799, 0.774, 0.751, 0.723, 0.694, 0.667, 0.64, 0.613],
    // 8
    [0.922, 0.892, 0.863, 0.837, 0.811, 0.786, 0.762, 0.739, 0.707, 0.68, 0.653, 0.626],
    // 8.5
    [0.939, 0.907, 0.878, 0.85, 0.824, 0.799, 0.774, 0.751, 0.723, 0.694, 0.667, 0.64],
    // 9
    [0.955, 0.922, 0.892, 0.863, 0.837, 0.811, 0.786, 0.762, 0.739, 0.707, 0.68, 0.653],
    // 9.5
    [0.978, 0.939, 0.907, 0.878, 0.85, 0.824, 0.799, 0.774, 0.751, 0.723, 0.694, 0.667],
    // 10
    [1.0, 0.955, 0.922, 0.892, 0.863, 0.837, 0.811, 0.786, 0.762, 0.739, 0.707, 0.68],
];

/// Fraction of 1RM for `reps` at `rpe`. RPE is rounded to the nearest half step and
/// clamped to 6.5–10; reps are clamped to 1–12, as in 1.x.
pub fn rpe_load_fraction(reps: i64, rpe: f64) -> f64 {
    let half_steps = (rpe * 2.0).round().clamp(13.0, 20.0) as usize;
    let reps = reps.clamp(1, 12) as usize;
    TABLE[half_steps - 13][reps - 1]
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn table_corners() {
        assert_eq!(rpe_load_fraction(1, 10.0), 1.0);
        assert_eq!(rpe_load_fraction(12, 10.0), 0.68);
        assert_eq!(rpe_load_fraction(1, 6.5), 0.878);
        assert_eq!(rpe_load_fraction(5, 8.0), 0.811);
    }

    #[test]
    fn clamps_out_of_range_inputs() {
        assert_eq!(rpe_load_fraction(0, 10.0), rpe_load_fraction(1, 10.0));
        assert_eq!(rpe_load_fraction(30, 10.0), rpe_load_fraction(12, 10.0));
        assert_eq!(rpe_load_fraction(3, 4.0), rpe_load_fraction(3, 6.5));
        assert_eq!(rpe_load_fraction(3, 11.0), rpe_load_fraction(3, 10.0));
        assert_eq!(rpe_load_fraction(3, 8.2), rpe_load_fraction(3, 8.0));
        assert_eq!(rpe_load_fraction(3, 8.25), rpe_load_fraction(3, 8.5));
    }

    #[test]
    fn harder_or_fewer_reps_means_heavier() {
        for row in TABLE {
            assert!(row.windows(2).all(|w| w[0] > w[1]));
        }
        for reps in 0..12 {
            assert!(TABLE.windows(2).all(|w| w[0][reps] < w[1][reps]));
        }
    }
}
