//! What is different between two states of the same run.
//!
//! When the lifter corrects an old workout, the run is replayed with the correction and
//! compared with the state before ([`correction`]). The lifter sees the differences and
//! either takes the new values, or keeps the old ones: [`keep`] gives the changes that do
//! that, so the state stays a function of the events.

use fittin_core::Weight;
use fittin_plan::program::{MaxSource, Program};

use super::lookup::working_weight;
use super::replay::apply;
use super::state::{Change, Checkpoint, Event, Place, Proposal, State};
use super::timeline::Timeline;

#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Difference {
    /// The week, its done days, or whether the program is over.
    Place {
        from: Place,
        to: Place,
    },
    Max {
        lift: String,
        from: Option<Weight>,
        to: Option<Weight>,
    },
    Working {
        track: String,
        from: Option<Weight>,
        to: Option<Weight>,
    },
    Stage {
        track: String,
        from: String,
        to: String,
    },
    /// A question about a max that waits for an answer in `to` and not in `from`.
    Asked(Proposal),
    /// A question that waits in `from` and not in `to`.
    NotAsked(Proposal),
}

/// The place, maxes, working weights, stages and open questions that are not the same in
/// `from` and `to`: the place first, then in the order of the program, the questions last.
pub fn differences(program: &Program, from: &State, to: &State) -> Vec<Difference> {
    let mut found = Vec::new();
    if from.place() != to.place() {
        found.push(Difference::Place { from: from.place(), to: to.place() });
    }
    for lift in program.lifts.iter().filter(|lift| matches!(lift.max, MaxSource::Own(_))) {
        let (old, new) = (from.maxes.get(&lift.id).copied(), to.maxes.get(&lift.id).copied());
        if old != new {
            found.push(Difference::Max { lift: lift.id.clone(), from: old, to: new });
        }
    }
    for track in &program.tracks {
        let id = &track.id;
        let (old, new) = (working_weight(program, from, id), working_weight(program, to, id));
        if old != new {
            found.push(Difference::Working { track: id.clone(), from: old, to: new });
        }
        if let (Some(old), Some(new)) = (from.tracks.get(id), to.tracks.get(id))
            && old.stage != new.stage
        {
            found.push(Difference::Stage {
                track: id.clone(),
                from: old.stage.clone(),
                to: new.stage.clone(),
            });
        }
    }
    let waiting = |state: &State, proposal: &Proposal| state.proposals.contains(proposal);
    let asked = to.proposals.iter().filter(|proposal| !waiting(from, proposal));
    found.extend(asked.cloned().map(Difference::Asked));
    let not_asked = from.proposals.iter().filter(|proposal| !waiting(to, proposal));
    found.extend(not_asked.cloned().map(Difference::NotAsked));
    found
}

/// The changes that bring back the old side of `differences`. A value that was not there
/// before cannot be taken away again and is left as it is, and so is a question: it is
/// asked, or not, by what was lifted.
pub fn keep(differences: &[Difference]) -> Vec<Change> {
    differences
        .iter()
        .filter_map(|difference| match difference {
            Difference::Place { from, .. } => Some(Change::Place(from.clone())),
            Difference::Asked(_) | Difference::NotAsked(_) => None,
            Difference::Max { lift, from, .. } => {
                Some(Change::SetMax { lift: lift.clone(), max: (*from)? })
            }
            Difference::Working { track, from, .. } => {
                Some(Change::SetWorking { track: track.clone(), weight: (*from)? })
            }
            Difference::Stage { track, from, .. } => {
                Some(Change::SetStage { track: track.clone(), stage: from.clone() })
            }
        })
        .collect()
}

/// What a correction of the past does to a run.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Correction {
    /// The state as it is.
    pub before: State,
    /// The state with the correction.
    pub after: State,
    /// From `before` to `after`. Nothing here: the correction changes the past only.
    pub differences: Vec<Difference>,
    keep: Vec<Change>,
}

impl Correction {
    /// The changes to add after the correction to go on training as before it.
    ///
    /// The place and the maxes are put back first. A working weight is then held on to
    /// only when it is still different: one that follows a max is right again with the
    /// max, and goes on following it.
    pub fn keep(&self) -> Vec<Change> {
        self.keep.clone()
    }
}

/// Replays the run as it is and as it would be, and compares where they end.
pub fn correction(
    program: &Program,
    checkpoint: &Checkpoint,
    before: &Timeline,
    after: &Timeline,
) -> Correction {
    let before = before.replay(program, checkpoint).state;
    let after = after.replay(program, checkpoint).state;
    let found = differences(program, &before, &after);
    let first: Vec<_> = found
        .iter()
        .filter(|difference| {
            matches!(difference, Difference::Place { .. } | Difference::Max { .. })
        })
        .cloned()
        .collect();
    let mut kept = keep(&first);
    let mut state = after.clone();
    for change in &kept {
        apply(program, &mut state, &Event::Change(change.clone()));
    }
    let rest: Vec<_> = differences(program, &before, &state)
        .into_iter()
        .filter(|difference| {
            matches!(difference, Difference::Working { .. } | Difference::Stage { .. })
        })
        .collect();
    kept.extend(keep(&rest));
    Correction { before, after, differences: found, keep: kept }
}
