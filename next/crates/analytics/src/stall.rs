//! An exercise that no longer gets better.

use crate::Day;
use crate::strength::{Point, bests};

/// Workouts without a new best before an exercise is called stuck.
pub const STALL_SESSIONS: usize = 4;
/// Days from the best to the last workout before an exercise is called stuck.
pub const STALL_DAYS: i64 = 21;
/// Days without the exercise before it counts as left. The number of 1.6, which called
/// such an exercise stagnating.
pub const AWAY_DAYS: i64 = 42;

/// Why an exercise does not get better.
#[derive(Debug, Clone, Copy, PartialEq)]
pub enum Stall<'a> {
    /// It is trained, and the estimate does not go up.
    Stuck {
        best: Point<'a>,
        /// The best since then.
        since: Point<'a>,
        /// Workouts since then, with an estimate.
        sessions: u32,
        /// From the best to the last of them.
        days: i64,
    },
    /// It was not done for this long.
    Away { last: Point<'a>, days: i64 },
}

/// The rule: at least 4 workouts with an estimate since the best one, the last of them at
/// least 21 days after it, and none better by half a kilogram. An exercise that was not
/// done for 42 days is not stuck but left.
///
/// 1.6 only looked at the 42 days. An exercise done every week without any progress was
/// fine there, which is the one case a lifter wants to hear about.
pub fn stall<'a>(points: &[Point<'a>], today: Day) -> Option<Stall<'a>> {
    let last = *points.last()?;
    let away = today.since(last.day);
    if away >= AWAY_DAYS {
        return Some(Stall::Away { last, days: away });
    }
    let best = *bests(points).last()?;
    let place = points.iter().position(|point| point.session == best.session)?;
    let after = &points[place + 1..];
    let days = last.day.since(best.day);
    if after.len() < STALL_SESSIONS || days < STALL_DAYS {
        return None;
    }
    let since = after.iter().copied().reduce(|a, b| if b.mass() > a.mass() { b } else { a })?;
    Some(Stall::Stuck { best, since, sessions: after.len() as u32, days })
}
