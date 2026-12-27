//! Warm-up sets for a lift with a bar, when the program names none.
//!
//! The empty bar, then 40, 60 and 80 % of the first work set, each with fewer reps than the
//! one before, and one more single close to a heavy set. Steps that are hardly heavier than
//! the one before are left out, so a light day has a short warm-up. Every weight is one the
//! rack can make.

use crate::load::{Ratio, Suggestion, WorkingLoad};
use crate::rack::Rack;
use crate::weight::{Mass, Weight};

/// Percent of the work set, and the reps.
const STEPS: [(f64, u32); 3] = [(40.0, 5), (60.0, 3), (80.0, 2)];
const LAST_SINGLE: (f64, u32) = (90.0, 1);
const BAR_REPS: u32 = 10;
/// Work sets with this many reps or fewer are heavy enough for the single.
const HEAVY_REPS: u32 = 3;
/// The least difference between two steps, about 20 lb.
const STEP: Mass = Mass::from_nanograms(9_000_000_000_000);
/// The least difference between the last step and the work set.
const BELOW: Mass = Mass::from_nanograms(4_500_000_000_000);

/// One warm-up set.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct WarmUp {
    pub reps: u32,
    pub load: Suggestion,
}

/// The warm-up sets before `reps` reps with `work`. `from_floor`: the bar is lifted off the
/// floor, where an empty one lies too low.
pub fn warm_ups(rack: &Rack, work: Weight, reps: u32, from_floor: bool) -> Vec<WarmUp> {
    let single = (reps <= HEAVY_REPS).then_some(LAST_SINGLE);
    let steps = STEPS.into_iter().chain(single).filter_map(|(percent, reps)| {
        Some((WorkingLoad::warm_up(work, Ratio::percent(percent)?), reps))
    });
    let bar = (WorkingLoad::empty_bar(rack.empty().to_weight(rack.bar().unit())), BAR_REPS);
    let mut found: Vec<WarmUp> = Vec::new();
    for (load, reps) in std::iter::once(bar).chain(steps) {
        let load = load.on(rack);
        let total = load.loaded.total;
        let heavier = match found.last() {
            Some(last) => total - last.load.loaded.total >= STEP,
            None => !from_floor || total > rack.empty(),
        };
        if heavier && work.mass() - total >= BELOW {
            found.push(WarmUp { reps, load });
        }
    }
    found
}
