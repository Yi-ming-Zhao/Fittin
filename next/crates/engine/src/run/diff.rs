//! What is different between two states of the same run.
//!
//! When the lifter corrects an old workout, the run is replayed with the correction and
//! compared with the state before. The lifter sees the differences and either takes the
//! new values, or keeps the old ones: [`keep`] gives the changes that do that, so the
//! state stays a function of the events.

use fittin_core::Weight;
use fittin_plan::program::{MaxSource, Program};

use super::lookup::working_weight;
use super::state::{Change, State};

#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Difference {
    Max { lift: String, from: Option<Weight>, to: Option<Weight> },
    Working { track: String, from: Option<Weight>, to: Option<Weight> },
    Stage { track: String, from: String, to: String },
}

/// Maxes, working weights and stages that are not the same in `from` and `to`, in the
/// order of the program.
pub fn differences(program: &Program, from: &State, to: &State) -> Vec<Difference> {
    let mut found = Vec::new();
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
    found
}

/// The changes that bring back the old side of `differences`. A value that was not there
/// before cannot be taken away again and is left as it is.
pub fn keep(differences: &[Difference]) -> Vec<Change> {
    differences
        .iter()
        .filter_map(|difference| match difference {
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
