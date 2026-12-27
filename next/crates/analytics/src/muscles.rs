//! Hard sets for each muscle.

use fittin_library::Muscle;

use crate::Session;

/// The hard sets a muscle got.
#[derive(Debug, Clone, PartialEq)]
pub struct MuscleLoad<'s> {
    pub muscle: Muscle,
    /// In halves of a set: 2 for a hard set of an exercise that trains the muscle first of
    /// all, 1 for one that trains it too.
    pub halves: u32,
    /// The most first; equal ones in the order they were done in.
    pub parts: Vec<MusclePart<'s>>,
}

/// What an exercise did for a muscle.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct MusclePart<'s> {
    pub exercise: &'s str,
    /// The exercise trains the muscle first of all.
    pub main: bool,
    pub hard_sets: u32,
}

impl MusclePart<'_> {
    pub fn halves(&self) -> u32 {
        self.hard_sets * if self.main { 2 } else { 1 }
    }
}

#[derive(Debug, Clone, PartialEq, Default)]
pub struct Muscles<'s> {
    /// All hard sets, each counted once.
    pub hard_sets: u32,
    /// Those of exercises the library does not know, so that nobody can say what they train.
    pub unknown: u32,
    /// The muscles that were trained, the most first; equal ones in the order of the body.
    pub loads: Vec<MuscleLoad<'s>>,
}

/// A hard set counts in full for the muscles its exercise trains first of all, and half for
/// those it trains too.
pub fn muscles<'s>(sessions: impl IntoIterator<Item = &'s Session<'s>>) -> Muscles<'s> {
    let mut all = Muscles::default();
    for lift in sessions.into_iter().flat_map(|session| &session.lifts) {
        let hard_sets = lift.sets.iter().filter(|set| set.is_hard()).count() as u32;
        all.hard_sets += hard_sets;
        let Some(known) = lift.known.filter(|_| hard_sets > 0) else {
            all.unknown += hard_sets;
            continue;
        };
        let main = known.muscles.primary.iter().map(|&muscle| (muscle, true));
        let too = known.muscles.secondary.iter().map(|&muscle| (muscle, false));
        for (muscle, main) in main.chain(too) {
            let part = MusclePart { exercise: &lift.exercise, main, hard_sets };
            let load = match all.loads.iter().position(|load| load.muscle == muscle) {
                Some(at) => &mut all.loads[at],
                None => {
                    all.loads.push(MuscleLoad { muscle, halves: 0, parts: Vec::new() });
                    all.loads.last_mut().expect("just added")
                }
            };
            load.halves += part.halves();
            match load.parts.iter_mut().find(|part| part.exercise == lift.exercise) {
                Some(known) => known.hard_sets += hard_sets,
                None => load.parts.push(part),
            }
        }
    }
    for load in &mut all.loads {
        load.parts.sort_by_key(|part| std::cmp::Reverse(part.halves()));
    }
    all.loads.sort_by_key(|load| (std::cmp::Reverse(load.halves), load.muscle));
    all
}
