//! The bar and plates of one gym, and the loads they can really make.
//!
//! A suggested load is rounded once, here, to something the lifter can put on the bar
//! (audit B9, B14). The bar, the collars and every plate size keep their own unit, so a
//! kilogram bar with pound plates is exact. Plate stock is limited: with one pair of 2.5s
//! there is no way to load 2.5 + 2.5 per side.
//!
//! Finding the nearest load is a subset-sum problem. The plate sizes are split in two
//! halves; every per-side total of each half is listed once, when the rack is built, and a
//! search then pairs each total of one half with the best match in the other.

use std::cmp::Reverse;

use serde::{Deserialize, Serialize};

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

#[derive(Debug, Clone, Copy, PartialEq, Eq, thiserror::Error)]
pub enum RackError {
    #[error("the bar must weigh something")]
    NoBar,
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
    /// Bar, collars and plates together.
    pub total: Mass,
    /// Plates for one side, heaviest first.
    pub per_side: Vec<(Weight, u32)>,
}

impl Loaded {
    pub fn plates_per_side(&self) -> u32 {
        self.per_side.iter().map(|(_, count)| count).sum()
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(try_from = "RackDoc", into = "RackDoc")]
pub struct Rack {
    bar: Weight,
    collar_each: Weight,
    /// Heaviest first, no empty stock.
    plates: Vec<PlateStock>,
    /// Sorted per-side totals of the two halves of `plates`, one entry per total.
    halves: [Vec<(i64, Counts)>; 2],
}

impl PartialEq for Rack {
    fn eq(&self, other: &Self) -> bool {
        (self.bar, self.collar_each, &self.plates) == (other.bar, other.collar_each, &other.plates)
    }
}

impl Rack {
    pub fn new(
        bar: Weight,
        collar_each: Weight,
        plates: Vec<PlateStock>,
    ) -> Result<Self, RackError> {
        if bar.is_zero() {
            return Err(RackError::NoBar);
        }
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
            totals_of(&plates, (first..plates.len()).step_by(2)).ok_or(RackError::TooManyPlates)
        };
        let halves = [half(0)?, half(1)?];
        Ok(Self { bar, collar_each, plates, halves })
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

    pub fn plates(&self) -> &[PlateStock] {
        &self.plates
    }

    /// The bar with its collars and no plates: the lightest load there is.
    pub fn empty(&self) -> Mass {
        self.bar.mass() + self.collar_each.mass() * 2
    }

    /// The load to use for `wanted`. `None` only for `Heavier` above the heaviest load and
    /// `Lighter` at or below the empty bar.
    pub fn load(&self, wanted: Mass, pick: Pick) -> Option<Loaded> {
        // Twice the per-side plate mass is what is missing, so compare doubled totals.
        let missing = (wanted - self.empty()).nanograms();
        let [first, second] = &self.halves;
        let candidates = first.iter().flat_map(|(total_a, counts_a)| {
            // Entries of `second` at `split` and after make a side total that is too heavy
            // (Lighter: not lighter). The one before is the heaviest that is not.
            let need = missing - 2 * total_a;
            let split = second.partition_point(|(total_b, _)| match pick {
                Pick::Lighter => 2 * total_b < need,
                Pick::Nearest | Pick::Heavier => 2 * total_b <= need,
            });
            let below = split.checked_sub(1).filter(|_| pick != Pick::Heavier);
            let above = Some(split).filter(|&at| at < second.len() && pick != Pick::Lighter);
            [below, above].into_iter().flatten().map(move |at| {
                let (total_b, counts_b) = &second[at];
                let side = total_a + total_b;
                let plates = plate_count(counts_a) + plate_count(counts_b);
                ((2 * side - missing).abs(), side, plates, counts_a, counts_b)
            })
        });
        // Closest first, then the lighter load, then fewer plates.
        let best = candidates.min_by_key(|&(off, side, plates, ..)| (off, side, plates));
        let (_, side, _, counts_a, counts_b) = best?;
        let per_side = (0..self.plates.len())
            .map(|index| (self.plates[index].plate, u32::from(counts_a[index] + counts_b[index])))
            .filter(|&(_, count)| count > 0)
            .collect();
        Some(Loaded { total: self.empty() + Mass::from_nanograms(2 * side), per_side })
    }

    /// The closest loadable weight. Exactly between two, the lighter one.
    pub fn nearest(&self, wanted: Mass) -> Loaded {
        self.load(wanted, Pick::Nearest).expect("the empty bar is always a load")
    }
}

fn plate_count(counts: &Counts) -> u32 {
    counts.iter().map(|&count| u32::from(count)).sum()
}

/// Every per-side total the given plate sizes can make, sorted, once each. Of two ways to
/// make a total, the one with fewer plates is kept. `None` when there are too many.
fn totals_of(
    plates: &[PlateStock],
    members: impl Iterator<Item = usize>,
) -> Option<Vec<(i64, Counts)>> {
    let mut totals = vec![(0_i64, [0_u8; MAX_PLATE_SIZES])];
    for index in members {
        let each = plates[index].plate.mass().nanograms();
        let stock = plates[index].pairs as usize;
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
        next.sort_by_key(|(total, counts)| (*total, plate_count(counts)));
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
    plates: Vec<PlateStock>,
}

impl From<Rack> for RackDoc {
    fn from(rack: Rack) -> Self {
        Self { bar: rack.bar, collar_each: rack.collar_each, plates: rack.plates }
    }
}

impl TryFrom<RackDoc> for Rack {
    type Error = RackError;
    fn try_from(doc: RackDoc) -> Result<Self, RackError> {
        Self::new(doc.bar, doc.collar_each, doc.plates)
    }
}
