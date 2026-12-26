//! Weights that were really lifted, for each number of reps. Nothing here is estimated.

use fittin_core::{Mass, Weight};

use crate::{Day, Done, Session};

/// The most reps a record is kept for.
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
    fn mass(&self) -> Mass {
        self.weight.mass()
    }

    /// It is at least as good as `other`: as many reps or more with as much weight or more.
    fn covers(&self, other: &Self) -> bool {
        self.set.reps >= other.set.reps && self.mass() >= other.mass()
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

/// A set that was better than everything before that workout.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct NewRecord<'a> {
    pub to: Lifted<'a>,
    /// The heaviest set before with as many reps or more.
    pub from: Lifted<'a>,
}

fn lifted<'a>(session: &'a Session<'a>, exercise: &'a str) -> impl Iterator<Item = Lifted<'a>> {
    session.sets_of(exercise).filter_map(|&set| {
        let weight = set.load()?;
        Some(Lifted { session: session.id, at: session.at, day: session.day, set, weight })
    })
}

/// The heavier one; of equal ones, the first.
fn heavier<'a>(best: Option<Lifted<'a>>, next: Lifted<'a>) -> Option<Lifted<'a>> {
    match best {
        Some(best) if next.mass() <= best.mass() => Some(best),
        _ => Some(next),
    }
}

/// The heaviest weight for each number of reps from 1 to 10 that was done.
pub fn rep_records<'a>(sessions: &'a [Session<'a>], exercise: &'a str) -> Vec<RepRecord<'a>> {
    let all: Vec<Lifted<'a>> =
        sessions.iter().flat_map(|session| lifted(session, exercise)).collect();
    let record = |reps: u32| {
        let exactly = all.iter().copied().filter(|one| one.set.reps == reps);
        let best = exactly.fold(None, heavier)?;
        let covered = all.iter().any(|one| one.set.reps > reps && one.covers(&best));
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

/// Every set of 1 to 10 reps that was heavier than all sets of earlier workouts with as
/// many reps or more. What was never done before is no record: there is nothing it beats,
/// so the first workout only says where the lifter starts. Of sets of one workout where one
/// is at least as good as the other, only the better one counts.
pub fn new_records<'a>(sessions: &'a [Session<'a>], exercise: &'a str) -> Vec<NewRecord<'a>> {
    // The heaviest set with at least so many reps: from 1.
    let mut before: [Option<Lifted<'a>>; MAX_RECORD_REPS as usize] = [None; _];
    let mut records = Vec::new();
    for session in sessions {
        let today: Vec<Lifted<'a>> = lifted(session, exercise).collect();
        for (at, set) in today.iter().enumerate() {
            let Some(Some(from)) = before.get(set.set.reps as usize - 1) else { continue };
            let covered = today.iter().enumerate().any(|(other_at, other)| {
                other.covers(set) && (!set.covers(other) || other_at < at)
            });
            if set.mass() > from.mass() && !covered {
                records.push(NewRecord { to: *set, from: *from });
            }
        }
        for set in today {
            for best in before.iter_mut().take(set.set.reps as usize) {
                *best = heavier(*best, set);
            }
        }
    }
    records
}
