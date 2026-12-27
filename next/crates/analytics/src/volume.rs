//! Tonnage and hard sets.

use std::iter::Sum;

use fittin_library::Movement;

use crate::{Done, Lift, Session};

/// A set below this RPE is not hard: it could have gone on for more than 4 reps.
const HARD_RPE: f64 = 6.0;
const HARD_LEFT: u32 = 4;

/// What sets add up to.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub struct Amount {
    /// Weight times reps, in nanograms, so that kilograms and pounds add up exactly. Sets
    /// without a weight and timed sets add nothing.
    pub tonnage: i128,
    pub hard_sets: u32,
}

impl Done<'_> {
    /// At RPE 6 or more, or without an RPE: a work set nobody called easy. The reps the
    /// lifter had left go before the RPE.
    pub fn is_hard(&self) -> bool {
        match self.left {
            Some(left) => left <= HARD_LEFT,
            None => self.rpe.is_none_or(|rpe| rpe.value() >= HARD_RPE),
        }
    }

    pub fn amount(&self) -> Amount {
        let weight = self.load().map_or(0, |weight| i128::from(weight.mass().nanograms()));
        let tonnage = weight * i128::from(self.reps) + self.drops;
        Amount { tonnage, hard_sets: u32::from(self.is_hard()) }
    }
}

impl std::ops::AddAssign for Amount {
    fn add_assign(&mut self, other: Self) {
        self.tonnage += other.tonnage;
        self.hard_sets += other.hard_sets;
    }
}

impl Sum for Amount {
    fn sum<I: Iterator<Item = Self>>(all: I) -> Self {
        let mut sum = Self::default();
        all.for_each(|one| sum += one);
        sum
    }
}

/// The competition lift an exercise is closest to, by the way it moves.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Group {
    /// Every kind of squat.
    Squat,
    /// The bench press and other horizontal presses.
    Bench,
    /// The deadlift and other hinges.
    Deadlift,
    /// Everything else, and what the library does not know.
    Other,
}

impl Lift<'_> {
    pub fn group(&self) -> Group {
        match self.known.map(|known| known.movement) {
            Some(Movement::Squat) => Group::Squat,
            Some(Movement::HorizontalPress) => Group::Bench,
            Some(Movement::Hinge) => Group::Deadlift,
            _ => Group::Other,
        }
    }

    fn amount(&self) -> Amount {
        self.sets.iter().map(Done::amount).sum()
    }
}

/// An exercise in some workouts.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Part<'s> {
    pub exercise: &'s str,
    pub group: Group,
    pub amount: Amount,
    /// Workouts with a set of it.
    pub sessions: u32,
}

/// Some workouts together: a week.
#[derive(Debug, Clone, PartialEq, Default)]
pub struct Period<'s> {
    /// The ids of the workouts.
    pub sessions: Vec<&'s str>,
    /// The most hard sets first, then the most tonnage; equal ones in the order they were
    /// done in.
    pub parts: Vec<Part<'s>>,
}

impl Period<'_> {
    /// What the exercises of a group add up to; of all without one.
    pub fn amount(&self, group: Option<Group>) -> Amount {
        let parts = self.parts.iter().filter(|part| group.is_none_or(|group| part.group == group));
        parts.map(|part| part.amount).sum()
    }
}

pub fn period<'s>(sessions: impl IntoIterator<Item = &'s Session<'s>>) -> Period<'s> {
    let mut period = Period::default();
    for session in sessions {
        period.sessions.push(session.id);
        for (at, lift) in session.lifts.iter().enumerate() {
            if lift.sets.is_empty() {
                continue;
            }
            let again = session.lifts[..at]
                .iter()
                .any(|before| before.exercise == lift.exercise && !before.sets.is_empty());
            let amount = lift.amount();
            match period.parts.iter_mut().find(|part| part.exercise == lift.exercise) {
                Some(part) => {
                    part.amount += amount;
                    part.sessions += u32::from(!again);
                }
                None => period.parts.push(Part {
                    exercise: &lift.exercise,
                    group: lift.group(),
                    amount,
                    sessions: 1,
                }),
            }
        }
    }
    period
        .parts
        .sort_by_key(|part| std::cmp::Reverse((part.amount.hard_sets, part.amount.tonnage)));
    period
}
