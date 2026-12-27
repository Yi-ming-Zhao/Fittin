//! Weights that were really lifted, for each number of reps. Nothing here is estimated.

use std::collections::BTreeMap;

use fittin_core::{Mass, Weight};

use crate::{Day, Done, Session};

/// The table of rep records goes to this many reps.
pub const MAX_RECORD_REPS: u32 = 10;

/// A set with a weight.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Lifted<'a> {
    pub session: &'a str,
    pub at: i64,
    pub day: Day,
    pub set: Done<'a>,
    pub weight: Weight,
}

impl Lifted<'_> {
    pub fn mass(&self) -> Mass {
        self.weight.mass()
    }
}

/// The heaviest weight for exactly this many reps.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct RepRecord<'a> {
    pub reps: u32,
    /// The first time it was done.
    pub best: Lifted<'a>,
    /// As much weight, or more, was lifted for more reps, so it is no feat any more.
    pub covered: bool,
}

/// A set that was heavier than everything before its workout.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct NewRecord<'a> {
    pub to: Lifted<'a>,
    /// The heaviest set before with as many reps or more.
    pub from: Lifted<'a>,
}

fn lifted<'a>(session: &'a Session<'a>, exercise: &'a str) -> impl Iterator<Item = Lifted<'a>> {
    session.sets_of(exercise).filter_map(|&set| {
        let weight = set.proof()?;
        Some(Lifted { session: session.id, at: session.at, day: session.day, set, weight })
    })
}

/// The heaviest; of equal ones, the first.
fn heaviest_of<'a>(sets: impl Iterator<Item = Lifted<'a>>) -> Option<Lifted<'a>> {
    sets.reduce(|best, next| if next.mass() > best.mass() { next } else { best })
}

/// The heaviest weight for each number of reps from 1 to 10 that was done.
pub fn rep_records<'a>(sessions: &'a [Session<'a>], exercise: &'a str) -> Vec<RepRecord<'a>> {
    let all: Vec<Lifted<'a>> =
        sessions.iter().flat_map(|session| lifted(session, exercise)).collect();
    let record = |reps: u32| {
        let best = heaviest_of(all.iter().copied().filter(|one| one.set.reps == reps))?;
        let covered = all.iter().any(|one| one.set.reps > reps && one.mass() >= best.mass());
        Some(RepRecord { reps, best, covered })
    };
    (1..=MAX_RECORD_REPS).filter_map(record).collect()
}

/// The heaviest weight that was lifted at all; of equal ones the set with the most reps,
/// and then the first.
pub fn heaviest<'a>(sessions: &'a [Session<'a>], exercise: &'a str) -> Option<Lifted<'a>> {
    let all = sessions.iter().flat_map(|session| lifted(session, exercise));
    all.reduce(|best, next| {
        let better = (next.mass(), next.set.reps) > (best.mass(), best.set.reps);
        if better { next } else { best }
    })
}

/// The heaviest single of each workout that has one, the oldest first.
pub fn singles<'a>(sessions: &'a [Session<'a>], exercise: &'a str) -> Vec<Lifted<'a>> {
    let of = |session| heaviest_of(lifted(session, exercise).filter(|one| one.set.reps == 1));
    sessions.iter().filter_map(of).collect()
}

/// For each workout, its heaviest set that beats all sets of earlier workouts with as many
/// reps or more. What was never done before is no record: there is nothing it beats, so the
/// first workout only says where the lifter starts.
pub fn new_records<'a>(sessions: &'a [Session<'a>], exercise: &'a str) -> Vec<NewRecord<'a>> {
    // The heaviest set of earlier workouts for each number of reps.
    let mut before: BTreeMap<u32, Lifted<'a>> = BTreeMap::new();
    let mut records = Vec::new();
    for session in sessions {
        let to_beat =
            |set: &Lifted| heaviest_of(before.range(set.set.reps..).map(|(_, earlier)| *earlier));
        let better = lifted(session, exercise)
            .filter(|set| to_beat(set).is_some_and(|from| set.mass() > from.mass()));
        if let Some(to) = heaviest_of(better)
            && let Some(from) = to_beat(&to)
        {
            records.push(NewRecord { to, from });
        }
        for set in lifted(session, exercise) {
            let best = before.entry(set.set.reps).or_insert(set);
            if set.mass() > best.mass() {
                *best = set;
            }
        }
    }
    records
}
