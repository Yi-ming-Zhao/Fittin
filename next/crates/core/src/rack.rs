//! The bar and plates of one gym, and the loads they can really make.
//!
//! A suggested load is rounded once, here, to something the lifter can put on the bar
//! (audit B9, B14). The bar, the collars and every plate size keep their own unit, so a
//! kilogram bar with pound plates is exact. Plate stock is limited: with one pair of 2.5s
//! there is no way to load 2.5 + 2.5 per side.
//!
//! Not everything with plates is a bar. A leg press is loaded on both sides like one; a
//! dip belt, a landmine or a loading pin has one place for plates ([`Sides::One`]), and
//! there both plates of a pair can go on it. What carries the plates may weigh nothing:
//! many lifters count only the plates on a machine.
//!
//! Finding the nearest load is a subset-sum problem. The plate sizes are split in two
//! halves; every per-side total of each half is listed once, when the rack is built, and a
//! search then pairs each total of one half with the best match in the other.

use std::cmp::Reverse;

use serde::{Deserialize, Serialize};

use crate::units::WeightUnit;
use crate::weight::{Mass, Weight};

pub const MAX_PLATE_SIZES: usize = 16;
pub const MAX_PAIRS: u32 = 60;
/// Per-side totals listed per half. Real racks need a few thousand.
const MAX_HALF_TOTALS: usize = 200_000;

/// How many of each plate size go on one side, heaviest first.
type Counts = [u8; MAX_PLATE_SIZES];

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub struct PlateStock {
    pub plate: Weight,
    /// Pairs owned: one plate of a pair goes on each side.
    pub pairs: u32,
}

/// Where the plates go.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, Default, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub enum Sides {
    /// The same plates on both sides: a bar, a leg press.
    #[default]
    Both,
    /// One place for all plates: a dip belt, a landmine, a loading pin.
    One,
}

impl Sides {
    pub const fn count(self) -> u32 {
        match self {
            Self::Both => 2,
            Self::One => 1,
        }
    }

    fn is_both(&self) -> bool {
        *self == Self::Both
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, thiserror::Error)]
pub enum RackError {
    #[error("a plate must weigh something")]
    WeightlessPlate,
    #[error("the same plate size is listed twice")]
    DuplicatePlate,
    #[error("at most {MAX_PLATE_SIZES} plate sizes and {MAX_PAIRS} pairs of each")]
    TooManyPlates,
}

/// Which loadable weight to pick for a wanted one.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Pick {
    /// The closest. Exactly between two, the lighter one.
    Nearest,
    /// The next one that is heavier than the wanted weight.
    Heavier,
    /// The next one that is lighter than the wanted weight.
    Lighter,
}

/// A load this rack can make.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Loaded {
    /// Bar, collars and plates together; the one dumbbell; the place of the pin.
    pub total: Mass,
    /// The unit to show `total` in: that of the bar, or of the dumbbell.
    pub unit: WeightUnit,
    /// Plates for one side, heaviest first. Nothing when the weight is not made of plates.
    pub per_side: Vec<(Weight, u32)>,
}

impl Loaded {
    /// `total` as the lifter reads it.
    pub fn weight(&self) -> Weight {
        self.total.to_weight(self.unit)
    }

    pub fn plates_per_side(&self) -> u32 {
        self.per_side.iter().map(|(_, count)| count).sum()
    }

    /// What changes on one side when this load follows `before` on the same rack: first the
    /// plates that come off, as less than 0, then those that go on; each heaviest first.
    pub fn plate_changes(&self, before: &Self) -> Vec<(Weight, i64)> {
        let on = self.per_side.iter().map(|&(plate, count)| (plate, i64::from(count)));
        let off = before.per_side.iter().map(|&(plate, count)| (plate, -i64::from(count)));
        let mut changes: Vec<(Weight, i64)> = Vec::new();
        for (plate, count) in off.chain(on) {
            match changes.iter_mut().find(|(known, _)| *known == plate) {
                Some((_, sum)) => *sum += count,
                None => changes.push((plate, count)),
            }
        }
        changes.retain(|&(_, count)| count != 0);
        changes
            .sort_by_key(|&(plate, count)| (count.is_positive(), std::cmp::Reverse(plate.mass())));
        changes
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(try_from = "RackDoc", into = "RackDoc")]
pub struct Rack {
    bar: Weight,
    collar_each: Weight,
    sides: Sides,
    /// Heaviest first, no empty stock.
    plates: Vec<PlateStock>,
    /// Sorted per-side totals of the two halves of `plates`, one entry per total.
    halves: [Vec<(i64, Counts)>; 2],
}

impl PartialEq for Rack {
    fn eq(&self, other: &Self) -> bool {
        (self.bar, self.collar_each, self.sides, &self.plates)
            == (other.bar, other.collar_each, other.sides, &other.plates)
    }
}

impl Rack {
    /// A bar: plates on both sides.
    pub fn new(
        bar: Weight,
        collar_each: Weight,
        plates: Vec<PlateStock>,
    ) -> Result<Self, RackError> {
        Self::with_sides(Sides::Both, bar, collar_each, plates)
    }

    /// `bar` is whatever carries the plates and may weigh nothing. With [`Sides::One`]
    /// there is one collar, and every plate that is owned can be used.
    pub fn with_sides(
        sides: Sides,
        bar: Weight,
        collar_each: Weight,
        plates: Vec<PlateStock>,
    ) -> Result<Self, RackError> {
        if plates.iter().any(|stock| stock.plate.is_zero()) {
            return Err(RackError::WeightlessPlate);
        }
        let mut plates: Vec<_> = plates.into_iter().filter(|stock| stock.pairs > 0).collect();
        plates.sort_by_key(|stock| Reverse(stock.plate.mass()));
        if plates.windows(2).any(|pair| pair[0].plate.mass() == pair[1].plate.mass()) {
            return Err(RackError::DuplicatePlate);
        }
        if plates.len() > MAX_PLATE_SIZES || plates.iter().any(|stock| stock.pairs > MAX_PAIRS) {
            return Err(RackError::TooManyPlates);
        }
        // Even and odd positions, so both halves get heavy and light plates.
        let half = |first: usize| {
            totals_of(&plates, sides, (first..plates.len()).step_by(2))
                .ok_or(RackError::TooManyPlates)
        };
        let halves = [half(0)?, half(1)?];
        Ok(Self { bar, collar_each, sides, plates, halves })
    }

    /// 20 kg bar, ten pairs of 25 kg and one pair of each smaller plate down to 1.25 kg:
    /// every 2.5 kg step up to 627.5 kg.
    pub fn standard_kg() -> Self {
        let pairs = [(25.0, 10), (20.0, 1), (15.0, 1), (10.0, 1), (5.0, 1), (2.5, 1), (1.25, 1)];
        Self::standard(Weight::kg, 20.0, &pairs)
    }

    /// 45 lb bar, ten pairs of 45 lb, then 35, 25, two pairs of 10, 5 and 2.5 lb: every 5 lb
    /// step up to 1,120 lb.
    pub fn standard_lb() -> Self {
        let pairs = [(45.0, 10), (35.0, 1), (25.0, 1), (10.0, 2), (5.0, 1), (2.5, 1)];
        Self::standard(Weight::lbs, 45.0, &pairs)
    }

    fn standard(weight: fn(f64) -> Option<Weight>, bar: f64, pairs: &[(f64, u32)]) -> Self {
        let exact = |value| weight(value).expect("a built-in rack uses valid weights");
        let plates = pairs.iter().map(|&(size, pairs)| PlateStock { plate: exact(size), pairs });
        Self::new(exact(bar), exact(0.0), plates.collect()).expect("a built-in rack is valid")
    }

    pub fn bar(&self) -> Weight {
        self.bar
    }

    pub fn collar_each(&self) -> Weight {
        self.collar_each
    }

    pub fn sides(&self) -> Sides {
        self.sides
    }

    pub fn plates(&self) -> &[PlateStock] {
        &self.plates
    }

    /// The bar with its collars and no plates: the lightest load there is.
    pub fn empty(&self) -> Mass {
        self.bar.mass() + self.collar_each.mass() * i64::from(self.sides.count())
    }

    /// The load to use for `wanted`. `None` only for `Heavier` above the heaviest load and
    /// `Lighter` at or below the empty bar.
    pub fn load(&self, wanted: Mass, pick: Pick) -> Option<Loaded> {
        // The plate mass of every side together is what is missing, so compare the totals
        // of one side times the number of sides.
        let sides = i64::from(self.sides.count());
        let missing = (wanted - self.empty()).nanograms();
        let [first, second] = &self.halves;
        let candidates = first.iter().flat_map(|(total_a, counts_a)| {
            // Entries of `second` at `split` and after make a side total that is too heavy
            // (Lighter: not lighter). The one before is the heaviest that is not.
            let need = missing - sides * total_a;
            let split = second.partition_point(|(total_b, _)| match pick {
                Pick::Lighter => sides * total_b < need,
                Pick::Nearest | Pick::Heavier => sides * total_b <= need,
            });
            let below = split.checked_sub(1).filter(|_| pick != Pick::Heavier);
            let above = Some(split).filter(|&at| at < second.len() && pick != Pick::Lighter);
            [below, above].into_iter().flatten().map(move |at| {
                let (total_b, counts_b) = &second[at];
                let side = total_a + total_b;
                let plates = plate_count(counts_a) + plate_count(counts_b);
                ((sides * side - missing).abs(), side, plates, counts_a, counts_b)
            })
        });
        // Closest first, then the lighter load, then fewer plates, then the heavier ones:
        // 25 + 25 + 10, as a lifter loads it, not 20 + 20 + 20.
        let best = candidates.min_by_key(|&(off, side, plates, counts_a, counts_b)| {
            (off, side, plates, Reverse(sum(counts_a, counts_b)))
        });
        let (_, side, _, counts_a, counts_b) = best?;
        let per_side = (0..self.plates.len())
            .map(|index| (self.plates[index].plate, u32::from(counts_a[index] + counts_b[index])))
            .filter(|&(_, count)| count > 0)
            .collect();
        let total = self.empty() + Mass::from_nanograms(sides * side);
        Some(Loaded { total, unit: self.bar.unit(), per_side })
    }

    /// The closest loadable weight. Exactly between two, the lighter one.
    pub fn nearest(&self, wanted: Mass) -> Loaded {
        self.load(wanted, Pick::Nearest).expect("the empty bar is always a load")
    }
}

/// Both halves together. Plates are kept heaviest first, so of two such lists with as many
/// plates the greater one starts with the heavier plates.
fn sum(a: &Counts, b: &Counts) -> Counts {
    std::array::from_fn(|index| a[index] + b[index])
}

fn plate_count(counts: &Counts) -> u32 {
    counts.iter().map(|&count| u32::from(count)).sum()
}

/// Every per-side total the given plate sizes can make, sorted, once each. Of two ways to
/// make a total, the one with fewer plates is kept, then the one with the heavier plates.
/// `None` when there are too many.
fn totals_of(
    plates: &[PlateStock],
    sides: Sides,
    members: impl Iterator<Item = usize>,
) -> Option<Vec<(i64, Counts)>> {
    let mut totals = vec![(0_i64, [0_u8; MAX_PLATE_SIZES])];
    for index in members {
        let each = plates[index].plate.mass().nanograms();
        // A pair is two plates: one for each side, or both for the only one.
        let stock = (plates[index].pairs * 2 / sides.count()) as usize;
        if totals.len() * (stock + 1) > MAX_HALF_TOTALS {
            return None;
        }
        let mut next = Vec::with_capacity(totals.len() * (stock + 1));
        for (total, counts) in &totals {
            for used in 0..=stock {
                let mut counts = *counts;
                counts[index] = used as u8;
                next.push((total + each * used as i64, counts));
            }
        }
        next.sort_by_key(|(total, counts)| (*total, plate_count(counts), Reverse(*counts)));
        next.dedup_by_key(|(total, _)| *total);
        totals = next;
    }
    Some(totals)
}

#[derive(Serialize, Deserialize)]
struct RackDoc {
    bar: Weight,
    #[serde(rename = "collarEach")]
    collar_each: Weight,
    #[serde(default, skip_serializing_if = "Sides::is_both")]
    sides: Sides,
    plates: Vec<PlateStock>,
}

impl From<Rack> for RackDoc {
    fn from(rack: Rack) -> Self {
        Self {
            bar: rack.bar,
            collar_each: rack.collar_each,
            sides: rack.sides,
            plates: rack.plates,
        }
    }
}

impl TryFrom<RackDoc> for Rack {
    type Error = RackError;
    fn try_from(doc: RackDoc) -> Result<Self, RackError> {
        Self::with_sides(doc.sides, doc.bar, doc.collar_each, doc.plates)
    }
}
