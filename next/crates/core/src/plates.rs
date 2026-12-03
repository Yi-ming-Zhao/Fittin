//! Barbell plate breakdown. Ported from `computePlateBreakdown` and `perSidePlateChanges`
//! in `lib/src/domain/weight_tools.dart` (greedy over standard denominations, as in 1.x).

use crate::units::WeightUnit;

pub const KG_PLATES: [f64; 7] = [25.0, 20.0, 15.0, 10.0, 5.0, 2.5, 1.25];
pub const LB_PLATES: [f64; 6] = [45.0, 35.0, 25.0, 10.0, 5.0, 2.5];
pub const DEFAULT_KG_BAR: f64 = 20.0;
pub const DEFAULT_LB_BAR: f64 = 45.0;

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct PlateCount {
    pub weight: f64,
    /// Plates per side. Negative in a change list means "remove".
    pub count: i64,
}

#[derive(Debug, Clone, PartialEq)]
pub struct PlateBreakdown {
    pub unit: WeightUnit,
    pub bar_weight: f64,
    pub collar_each: f64,
    pub exact: bool,
    pub plates_per_side: Vec<PlateCount>,
    /// Total weight (both sides) the plates could not make; 0 when exact.
    pub unresolved_weight: f64,
}

impl PlateBreakdown {
    pub fn mounted_weight(&self) -> f64 {
        let side: f64 = self.plates_per_side.iter().map(|p| p.weight * p.count as f64).sum();
        self.bar_weight + 2.0 * self.collar_each + 2.0 * side
    }
}

pub fn plate_breakdown(
    total_weight: f64,
    unit: WeightUnit,
    bar_weight: f64,
    collar_each: f64,
) -> PlateBreakdown {
    let pool: &[f64] = match unit {
        WeightUnit::Lbs => &LB_PLATES,
        WeightUnit::Kg => &KG_PLATES,
    };
    let remaining = total_weight - bar_weight - collar_each * 2.0;
    if remaining < 0.0 {
        return PlateBreakdown {
            unit,
            bar_weight,
            collar_each,
            exact: false,
            plates_per_side: Vec::new(),
            unresolved_weight: -remaining,
        };
    }
    let mut unresolved = remaining / 2.0;
    let mut plates = Vec::new();
    for &plate in pool {
        let count = (unresolved / plate).floor() as i64;
        if count <= 0 {
            continue;
        }
        plates.push(PlateCount { weight: plate, count });
        unresolved -= plate * count as f64;
    }
    let epsilon = match unit {
        WeightUnit::Lbs => 0.05,
        WeightUnit::Kg => 0.025,
    };
    let exact = unresolved.abs() <= epsilon;
    PlateBreakdown {
        unit,
        bar_weight,
        collar_each,
        exact,
        plates_per_side: plates,
        unresolved_weight: if exact { 0.0 } else { unresolved * 2.0 },
    }
}

/// Plates to add (positive counts, heaviest first) and remove (negative counts) per side to
/// go from `before` to `after`. `None` when the bar setup differs or `before` is not exact.
pub fn per_side_plate_changes(
    before: &PlateBreakdown,
    after: &PlateBreakdown,
) -> Option<Vec<PlateCount>> {
    if !before.exact
        || before.unit != after.unit
        || before.bar_weight != after.bar_weight
        || before.collar_each != after.collar_each
    {
        return None;
    }
    let mut counts: Vec<PlateCount> = Vec::new();
    let mut bump = |weight: f64, delta: i64| match counts.iter_mut().find(|c| c.weight == weight) {
        Some(c) => c.count += delta,
        None => counts.push(PlateCount { weight, count: delta }),
    };
    before.plates_per_side.iter().for_each(|p| bump(p.weight, -p.count));
    after.plates_per_side.iter().for_each(|p| bump(p.weight, p.count));
    counts.retain(|c| c.count != 0);
    // Dart: removals (sign -1) before additions (sign 1); within a sign, heaviest first.
    counts.sort_by(|a, b| {
        a.count.signum().cmp(&b.count.signum()).then(b.weight.total_cmp(&a.weight))
    });
    Some(counts)
}

#[cfg(test)]
mod tests {
    use super::*;

    fn kg(total: f64) -> PlateBreakdown {
        plate_breakdown(total, WeightUnit::Kg, DEFAULT_KG_BAR, 0.0)
    }

    #[test]
    fn greedy_breakdown() {
        let b = kg(142.5);
        assert!(b.exact);
        assert_eq!(
            b.plates_per_side,
            vec![
                PlateCount { weight: 25.0, count: 2 },
                PlateCount { weight: 10.0, count: 1 },
                PlateCount { weight: 1.25, count: 1 },
            ]
        );
        assert_eq!(b.mounted_weight(), 142.5);
    }

    #[test]
    fn light_and_unreachable_loads() {
        let b = kg(15.0);
        assert!(!b.exact);
        assert_eq!(b.unresolved_weight, 5.0);
        let b = kg(21.0); // 0.5 per side cannot be made
        assert!(!b.exact);
        assert_eq!(b.unresolved_weight, 1.0);
        let b = plate_breakdown(225.0, WeightUnit::Lbs, DEFAULT_LB_BAR, 0.0);
        assert!(b.exact);
        assert_eq!(b.plates_per_side, vec![PlateCount { weight: 45.0, count: 2 }]);
    }

    #[test]
    fn collars_are_part_of_the_load() {
        // 100 kg on a 20 kg bar with 2.5 kg collars leaves 37.5 kg of plates per side.
        let b = plate_breakdown(100.0, WeightUnit::Kg, DEFAULT_KG_BAR, 2.5);
        assert!(b.exact);
        assert_eq!(
            b.plates_per_side,
            vec![
                PlateCount { weight: 25.0, count: 1 },
                PlateCount { weight: 10.0, count: 1 },
                PlateCount { weight: 2.5, count: 1 },
            ]
        );
        assert_eq!(b.mounted_weight(), 100.0);
        // Bar and collars alone are 25 kg, so 22 kg is 3 kg short.
        let b = plate_breakdown(22.0, WeightUnit::Kg, DEFAULT_KG_BAR, 2.5);
        assert!(!b.exact);
        assert_eq!(b.unresolved_weight, 3.0);
        assert_eq!(b.mounted_weight(), 25.0);
    }

    #[test]
    fn mounted_weight_matches_target_when_exact() {
        for i in 0..400 {
            let total = 20.0 + i as f64 * 1.25 * 2.0;
            let b = kg(total);
            assert!(b.exact, "{total}");
            assert!((b.mounted_weight() - total).abs() < 1e-9);
        }
    }

    #[test]
    fn changes_between_sets() {
        let changes = per_side_plate_changes(&kg(100.0), &kg(110.0)).unwrap();
        // 100 = 25+15 per side; 110 = 25+20 per side.
        assert_eq!(
            changes,
            vec![PlateCount { weight: 15.0, count: -1 }, PlateCount { weight: 20.0, count: 1 }]
        );
        assert_eq!(per_side_plate_changes(&kg(21.0), &kg(100.0)), None);
        let other_bar = plate_breakdown(100.0, WeightUnit::Kg, 15.0, 0.0);
        assert_eq!(per_side_plate_changes(&kg(100.0), &other_bar), None);
    }
}
