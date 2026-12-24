use fittin_core::{Kind, Weight, WeightUnit};

use crate::exercise::{Exercise, small_step};
use crate::words::{LoadMeaning, Variation};

/// How an exercise is loaded: what a gym needs to know to find its weights, and the app to
/// show them.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Loading {
    /// `None`: nobody said.
    pub kind: Option<Kind>,
    /// The weight is the one in each hand.
    pub per_hand: bool,
    /// Loaded with a bar or a machine that is not the usual one of its kind, so the gym's
    /// bar says nothing about it: nobody knows what this trap bar weighs.
    pub special: bool,
    /// The step of its weights when the gym has nothing for it. `None`: its weights are
    /// not rounded.
    pub step: Option<Weight>,
}

impl Loading {
    /// `planned`: the kind the program says; it knows best what it means. `known`: the
    /// exercise in the library. `unit`: the one the lifter trains in.
    pub fn of(planned: Option<Kind>, known: Option<&Exercise>, unit: WeightUnit) -> Self {
        match (planned, known) {
            (Some(kind), Some(known)) if kind != known.equipment => {
                Self { step: Some(known.step_in(unit)), ..Self::of_kind(kind, unit) }
            }
            (_, Some(known)) => Self::of_known(known, unit),
            (Some(kind), None) => Self::of_kind(kind, unit),
            (None, None) => {
                Self { kind: None, per_hand: false, special: false, step: Some(small_step(unit)) }
            }
        }
    }

    fn of_known(known: &Exercise, unit: WeightUnit) -> Self {
        let rounded = !matches!(known.load, LoadMeaning::Bodyweight | LoadMeaning::BandResistance);
        Self {
            kind: Some(known.equipment),
            per_hand: known.load == LoadMeaning::PerDumbbell,
            // A band goes around the usual bar.
            special: !matches!(known.execution.variation, None | Some(Variation::ResistanceBand)),
            step: rounded.then(|| known.step_in(unit)),
        }
    }

    fn of_kind(kind: Kind, unit: WeightUnit) -> Self {
        let step = (kind != Kind::Band).then(|| small_step(unit));
        Self { kind: Some(kind), per_hand: kind == Kind::Dumbbell, special: false, step }
    }
}
