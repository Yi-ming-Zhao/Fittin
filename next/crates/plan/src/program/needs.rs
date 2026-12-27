//! Which maxes a program is built on.

use std::collections::BTreeSet;

use super::model::{MaxSource, Program, Start};
use super::sets::{Load, Role};

impl Program {
    /// The lifts whose max the program cannot do without: a work set or the first weight of
    /// a track is a share of it, or of a lift that takes its own max from it. The max of any
    /// other lift only helps to suggest a weight the lifter chooses anyway.
    pub fn needed_lifts(&self) -> BTreeSet<&str> {
        let mut needed = BTreeSet::new();
        for slot in
            self.blocks.iter().flat_map(|b| &b.weeks).flat_map(|w| &w.days).flat_map(|d| &d.slots)
        {
            let track = self.tracks.iter().find(|track| Some(&track.id) == slot.track.as_ref());
            let stages = track.iter().flat_map(|track| &track.stages).flat_map(|s| &s.groups);
            let own = !slot.sets.is_empty();
            let mut groups = slot.sets.iter().chain(stages.filter(|_| !own));
            if groups.any(|group| group.role == Role::Work && matches!(group.load, Load::OfMax(_)))
            {
                needed.extend(slot.lift.as_deref());
            }
        }
        for track in &self.tracks {
            if let Start::OfMax { lift, .. } = &track.start {
                needed.insert(lift.as_str());
            }
        }
        // Each round adds at least one lift, so this ends.
        loop {
            let bases = self.lifts.iter().filter_map(|lift| match &lift.max {
                MaxSource::OfLift { lift: base, .. } if needed.contains(lift.id.as_str()) => {
                    Some(base.as_str())
                }
                _ => None,
            });
            let missing: Vec<&str> = bases.filter(|base| !needed.contains(base)).collect();
            if missing.is_empty() {
                return needed;
            }
            needed.extend(missing);
        }
    }
}
