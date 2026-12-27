//! The exercises to choose from before anything is searched: what fits in the place of
//! another one, then what the lifter did lately, then the rest.

use std::collections::BTreeSet;

use fittin_library::{Exercise, Filter, Found};

use crate::wire::{ChoiceGroup, Choices, ExerciseCard, Failure};
use crate::{Core, Shown};

/// How many a group has that stands before the others.
const MOST: usize = 8;

/// How well `other` stands in for `this`, the best first. `None` when it does not.
fn likeness(this: &Exercise, other: &Exercise) -> Option<(bool, usize, bool)> {
    let mine = &this.muscles.primary;
    let shared = other.muscles.primary.iter().filter(|muscle| mine.contains(muscle)).count();
    let same_movement = this.movement == other.movement && shared > 0;
    if !same_movement && mine.first() != other.muscles.primary.first() {
        return None;
    }
    Some((!same_movement, mine.len() - shared, this.equipment != other.equipment))
}

/// The ids of the exercises that can stand in for `this`.
fn similar(this: &Exercise, shown: &Shown, cards: &[ExerciseCard]) -> Vec<String> {
    let all = Filter::default();
    let alike = shown.library.search(&all).filter_map(|(_, other)| {
        let (moves, muscles, equipment) = likeness(this, other)?;
        // The cards stand in the order of when they were done last, so the place says it.
        let at = cards.iter().position(|card| card.id == other.id)?;
        Some(((moves, cards[at].last_at.is_none(), muscles, equipment, at), other.id.clone()))
    });
    let mut alike: Vec<_> = alike.collect();
    alike.sort();
    alike.into_iter().take(MOST).map(|(_, id)| id).collect()
}

impl Core {
    pub(crate) fn choices(&self, instead_of: Option<&str>) -> Result<Vec<Choices>, Failure> {
        let shown = self.shown()?;
        // Those done last first, then by name.
        let mut cards = self.exercises(&Filter::default())?;
        let replaced = match instead_of {
            Some(id) => {
                let known = shown.known_id(&self.written(id)?);
                cards.retain(|card| card.id != known && card.id != id);
                shown.library.find(&known, std::iter::empty()).and_then(Found::exercise)
            }
            None => None,
        };
        let similar = replaced.map_or_else(Vec::new, |this| similar(this, &shown, &cards));
        let mut first = Vec::new();
        for id in &similar {
            let at = cards.iter().position(|card| card.id == *id);
            first.extend(at.map(|at| cards.remove(at)));
        }
        let recent = cards.iter().filter(|card| card.last_at.is_some()).take(MOST);
        let recent: BTreeSet<String> = recent.map(|card| card.id.clone()).collect();
        let (recent, mut others): (Vec<_>, Vec<_>) =
            cards.into_iter().partition(|card| recent.contains(&card.id));
        others.sort_by_cached_key(|card| (card.name.to_lowercase(), card.id.clone()));
        let groups = [
            (ChoiceGroup::Similar, first),
            (ChoiceGroup::Recent, recent),
            (ChoiceGroup::Others, others),
        ];
        let groups = groups.into_iter().filter(|(_, exercises)| !exercises.is_empty());
        Ok(groups.map(|(group, exercises)| Choices { group, exercises }).collect())
    }
}
