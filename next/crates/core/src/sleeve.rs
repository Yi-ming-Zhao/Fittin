//! Whether the plates of a load have room on the bar.
//!
//! The room is the length of a sleeve that can be loaded: 415 mm on a men's bar of 20 kg, as
//! the IPF and IWF use it, and 320 mm on a women's bar of 15 kg. A gym does not say how long
//! its bars are, so nothing is said about lighter bars, nor about machines and pins.
//!
//! The plates are taken as calibrated steel plates, the thinnest there are, with the measures
//! of the drawings (`app/tool/models/measures.py`). So a load that has no room has none with
//! any other plates; with bumper plates it can be full earlier.

use crate::rack::{Loaded, Rack, Sides};
use crate::units::WeightUnit;
use crate::weight::Weight;

const MEN: f64 = 415.0;
const WOMEN: f64 = 320.0;
/// The 2.5 kg collar of a meet. A clip that is not counted needs next to nothing.
const COLLAR: f64 = 70.0;

/// Plates and their thickness in mm, heaviest first.
const KG: [(f64, f64); 11] = [
    (50.0, 45.5),
    (25.0, 27.0),
    (20.0, 20.0),
    (15.0, 19.0),
    (10.0, 19.0),
    (5.0, 20.0),
    (2.5, 15.0),
    (1.25, 12.0),
    (1.0, 11.0),
    (0.5, 8.0),
    (0.25, 7.0),
];
const LB: [(f64, f64); 10] = [
    (55.0, 25.0),
    (45.0, 20.5),
    (35.0, 20.0),
    (25.0, 21.0),
    (10.0, 19.0),
    (5.0, 14.0),
    (2.5, 11.0),
    (1.25, 8.5),
    (1.0, 7.0),
    (0.5, 6.0),
];

impl Rack {
    /// The plates of `load`, with the collar when it is counted, are longer than the sleeve.
    pub fn over_sleeve(&self, load: &Loaded) -> bool {
        let Some(room) = self.sleeve() else { return false };
        let collar = if self.collar_each().is_zero() { 0.0 } else { COLLAR };
        let plates =
            load.per_side.iter().map(|&(plate, count)| thickness(plate) * f64::from(count));
        plates.sum::<f64>() + collar > room
    }

    fn sleeve(&self) -> Option<f64> {
        // A bar of 45 lb is one of 20 kg, one of 35 lb is one of 15 kg.
        match self.bar().mass().to_weight(WeightUnit::Kg).value() {
            _ if self.sides() == Sides::One => None,
            bar if bar >= 19.0 => Some(MEN),
            bar if bar >= 14.0 => Some(WOMEN),
            _ => None,
        }
    }
}

/// Of a plate that is not in the table: as the next lighter one, so never too thick.
fn thickness(plate: Weight) -> f64 {
    let table: &[(f64, f64)] = match plate.unit() {
        WeightUnit::Kg => &KG,
        WeightUnit::Lbs => &LB,
    };
    let known = table.iter().find(|&&(weight, _)| weight <= plate.value());
    known.map_or(0.0, |&(_, thickness)| thickness)
}
