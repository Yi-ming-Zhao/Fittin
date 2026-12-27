//! How the estimated one-rep max of an exercise goes from workout to workout.

use fittin_core::{Mass, OneRepMaxFormula};

use crate::{Day, Done, Estimate, Session, estimate};

/// The current estimate is the best of this many days, and is compared with the best of as
/// many days before them.
pub const WINDOW_DAYS: i64 = 30;
const WINDOW_MS: i64 = WINDOW_DAYS * 86_400_000;

/// An estimate is only better than another one by this much: less is what every set differs
/// by anyway, and would be shown as no change.
const GAIN: Mass = Mass::from_nanograms(500_000_000_000);

/// The best estimate of an exercise in one workout.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Point<'a> {
    pub session: &'a str,
    pub at: i64,
    pub day: Day,
    /// The set it comes from.
    pub set: Done<'a>,
    pub estimate: Estimate,
}

impl Point<'_> {
    pub fn mass(&self) -> Mass {
        self.estimate.weight.mass()
    }
}

/// The best estimate of the exercise in each workout that has one. Of equal ones, the first
/// set counts.
pub fn points<'a>(
    sessions: &'a [Session<'a>],
    exercise: &'a str,
    formula: OneRepMaxFormula,
) -> Vec<Point<'a>> {
    let point = |session: &'a Session<'a>| {
        let sets = session.sets_of(exercise).filter(|set| !set.timed && set.comparable);
        let estimates = sets.filter_map(|&set| {
            let estimate = estimate(set.weight, set.reps, set.rpe, formula)?;
            Some(Point { session: session.id, at: session.at, day: session.day, set, estimate })
        });
        best(estimates)
    };
    sessions.iter().filter_map(point).collect()
}

/// The highest; of equal ones, the first.
fn best<'a>(points: impl Iterator<Item = Point<'a>>) -> Option<Point<'a>> {
    points.reduce(|best, next| if next.mass() > best.mass() { next } else { best })
}

/// What the lifter can lift now.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Current<'a> {
    /// The best of the last 30 days. Without a workout in these, the best of the 30 days
    /// up to the last workout with an estimate.
    pub best: Point<'a>,
    /// The best of the 30 days before. `None` without one, and when the current one is
    /// old: then nothing is known about the last 30 days.
    pub before: Option<Point<'a>>,
    /// Workouts with an estimate in the days `best` is of.
    pub sessions: u32,
    pub last_at: i64,
    /// It is of the last 30 days.
    pub recent: bool,
}

/// `now` in milliseconds since 1970.
pub fn current<'a>(points: &[Point<'a>], now: i64) -> Option<Current<'a>> {
    let last = points.last()?;
    let recent = last.at >= now - WINDOW_MS;
    let from = if recent { now } else { last.at } - WINDOW_MS;
    let window = |from: i64, to: i64| {
        points.iter().copied().filter(move |point| (from..to).contains(&point.at))
    };
    Some(Current {
        best: best(window(from, i64::MAX))?,
        before: best(window(from - WINDOW_MS, from)).filter(|_| recent),
        sessions: window(from, i64::MAX).count() as u32,
        last_at: last.at,
        recent,
    })
}

/// The first estimate, and then every one that was better than all before it by half a
/// kilogram or more.
pub fn bests<'a>(points: &[Point<'a>]) -> Vec<Point<'a>> {
    let mut bests: Vec<Point<'a>> = Vec::new();
    for point in points {
        if bests.last().is_none_or(|best| point.mass() >= best.mass() + GAIN) {
            bests.push(*point);
        }
    }
    bests
}
