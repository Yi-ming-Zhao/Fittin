//! The plan of the year: phases of training with the days to train on, and weeks to
//! recover. A port of `lib/src/domain/annual_schedule.dart` at v1.7.1.
//!
//! It is a plan of dates and nothing else: it never says that something was trained, and
//! it moves no weight. What is past stays: a change that would move a day before today is
//! refused, and so is one that lets two phases overlap.
//!
//! Days are counted from 1970-01-01, as the lifter's own calendar has them, so a change of
//! summer time moves nothing.

use serde::{Deserialize, Serialize};

/// A day of the calendar: days since 1970-01-01.
pub type CivilDay = i32;

/// The most weeks of a program in one phase.
pub const MAX_WEEKS: u32 = 52;
pub const MAX_DAYS_BETWEEN: u32 = 90;
pub const MAX_RECOVERY_DAYS: u32 = 90;
pub const MAX_NAME: usize = 80;
/// The most sessions of a phase: a year of training twice a day.
pub const MAX_SESSIONS: usize = 730;
/// The furthest day of the calendar, in the year 2199.
pub const LAST_DAY: CivilDay = 84_000;

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct Session {
    pub id: String,
    pub day: CivilDay,
    /// The day of the program, as its name was when the phase was made.
    pub name: String,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct Phase {
    pub id: String,
    pub name: String,
    pub start: CivilDay,
    /// The day it ends when that is after its last session: a test day, or the end of a
    /// week without training.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub until: Option<CivilDay>,
    /// The program its sessions are of. `None` for a phase to recover.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub program: Option<String>,
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub sessions: Vec<Session>,
}

impl Phase {
    pub fn last_day(&self) -> CivilDay {
        let last = self.sessions.iter().map(|session| session.day).max();
        last.into_iter().chain(self.until).max().unwrap_or(self.start)
    }

    fn moved(&self, by: i32) -> Self {
        Self {
            start: self.start + by,
            until: self.until.map(|until| until + by),
            sessions: self.sessions.iter().map(|session| session.moved(by)).collect(),
            ..self.clone()
        }
    }
}

impl Session {
    fn moved(&self, by: i32) -> Self {
        Self { day: self.day + by, ..self.clone() }
    }
}

/// Phases one after the other. Made by [`YearPlan::new`] and the changes, so it is always in
/// order.
#[derive(Debug, Clone, PartialEq, Eq, Default, Serialize, Deserialize)]
#[serde(try_from = "Vec<Phase>", into = "Vec<Phase>")]
pub struct YearPlan {
    phases: Vec<Phase>,
}

/// Why a calendar, or a change of one, is refused.
#[derive(Debug, Clone, Copy, PartialEq, Eq, thiserror::Error)]
pub enum YearProblem {
    #[error("a phase needs a name of at most {MAX_NAME} characters")]
    Name,
    #[error("an id is empty or used twice")]
    Id,
    #[error("two phases overlap, or a phase ends before it starts")]
    Overlap,
    #[error("what is past cannot be moved, and nothing can be moved there")]
    Past,
    #[error("there is no such phase")]
    NoSuchPhase,
    #[error("a number is too large or too small")]
    Number,
}

impl TryFrom<Vec<Phase>> for YearPlan {
    type Error = YearProblem;

    fn try_from(phases: Vec<Phase>) -> Result<Self, YearProblem> {
        Self::new(phases)
    }
}

impl From<YearPlan> for Vec<Phase> {
    fn from(calendar: YearPlan) -> Self {
        calendar.phases
    }
}

impl YearPlan {
    /// The phases in the order of their days.
    pub fn new(mut phases: Vec<Phase>) -> Result<Self, YearProblem> {
        phases.sort_by_key(|phase| phase.start);
        let mut ids = std::collections::BTreeSet::new();
        let sessions = phases.iter().flat_map(|phase| &phase.sessions);
        let all = phases.iter().map(|phase| &phase.id).chain(sessions.map(|session| &session.id));
        for id in all {
            if id.is_empty() || !ids.insert(id) {
                return Err(YearProblem::Id);
            }
        }
        for phase in &phases {
            if phase.name.trim().is_empty() || phase.name.chars().count() > MAX_NAME {
                return Err(YearProblem::Name);
            }
            let ends_before = phase.until.is_some_and(|until| until < phase.start);
            if ends_before || phase.sessions.iter().any(|session| session.day < phase.start) {
                return Err(YearProblem::Overlap);
            }
            if phase.sessions.len() > MAX_SESSIONS
                || !(0..=LAST_DAY).contains(&phase.start)
                || phase.last_day() > LAST_DAY
            {
                return Err(YearProblem::Number);
            }
        }
        if phases.windows(2).any(|two| two[0].last_day() >= two[1].start) {
            return Err(YearProblem::Overlap);
        }
        Ok(Self { phases })
    }

    pub fn phases(&self) -> &[Phase] {
        &self.phases
    }

    fn at(&self, id: &str) -> Result<usize, YearProblem> {
        let at = self.phases.iter().position(|phase| phase.id == id);
        at.ok_or(YearProblem::NoSuchPhase)
    }

    /// With one more phase, from today on.
    pub fn with(&self, phase: Phase, today: CivilDay) -> Result<Self, YearProblem> {
        if phase.start < today {
            return Err(YearProblem::Past);
        }
        Self::new(self.phases.iter().cloned().chain([phase]).collect())
    }

    /// Without a phase that has not begun. The others stay where they are.
    pub fn without(&self, id: &str, today: CivilDay) -> Result<Self, YearProblem> {
        let at = self.at(id)?;
        if self.phases[at].start < today {
            return Err(YearProblem::Past);
        }
        let mut phases = self.phases.clone();
        phases.remove(at);
        Self::new(phases)
    }

    pub fn renamed(&self, id: &str, name: &str) -> Result<Self, YearProblem> {
        let at = self.at(id)?;
        let mut phases = self.phases.clone();
        phases[at].name = name.trim().to_string();
        Self::new(phases)
    }

    /// A phase begins on another day, and it and everything after it move as much.
    pub fn with_start(&self, id: &str, to: CivilDay, today: CivilDay) -> Result<Self, YearProblem> {
        let at = self.at(id)?;
        let start = self.phases[at].start;
        if start < today || to < today {
            return Err(YearProblem::Past);
        }
        let by = difference(to, start)?;
        let phases = self.phases.iter().enumerate();
        let moved =
            phases.map(|(index, phase)| if index < at { phase.clone() } else { phase.moved(by) });
        Self::new(moved.collect())
    }

    /// A phase ends, or has its test day, on another day. Its sessions from today on and
    /// everything after it move as much.
    pub fn with_end(&self, id: &str, to: CivilDay, today: CivilDay) -> Result<Self, YearProblem> {
        let at = self.at(id)?;
        let phase = &self.phases[at];
        if phase.last_day() < today || to < today {
            return Err(YearProblem::Past);
        }
        let by = difference(to, phase.last_day())?;
        let open = |session: &Session| session.day >= today;
        if phase.sessions.iter().any(|session| open(session) && session.day + by < today) {
            return Err(YearProblem::Past);
        }
        let sessions = phase.sessions.iter();
        let sessions = sessions.map(|one| if open(one) { one.moved(by) } else { one.clone() });
        let changed = Phase { sessions: sessions.collect(), until: Some(to), ..phase.clone() };
        let later = self.phases[at + 1..].iter().map(|phase| phase.moved(by));
        let before = self.phases[..at].iter().cloned();
        Self::new(before.chain([changed]).chain(later).collect())
    }

    /// Days without training from a day on. A phase that is under way there goes on after
    /// them, under the id `resume`, and everything later moves as much.
    pub fn with_recovery(
        &self,
        recovery: Recovery<'_>,
        today: CivilDay,
    ) -> Result<Self, YearProblem> {
        let Recovery { id, resume, name, from, days } = recovery;
        if !(1..=MAX_RECOVERY_DAYS).contains(&days) {
            return Err(YearProblem::Number);
        }
        if from < today {
            return Err(YearProblem::Past);
        }
        let days = days as i32;
        let until = difference(from, 1 - days)?;
        let mut phases = Vec::new();
        for phase in &self.phases {
            if phase.start >= from {
                phases.push(phase.moved(days));
            } else if phase.last_day() < from {
                phases.push(phase.clone());
            } else {
                let (before, after): (Vec<_>, Vec<_>) =
                    phase.sessions.iter().cloned().partition(|session| session.day < from);
                let rest = Phase { sessions: after, ..phase.clone() }.moved(days);
                phases.push(Phase { sessions: before, until: Some(from - 1), ..phase.clone() });
                phases.push(Phase { id: resume.to_string(), start: from + days, ..rest });
            }
        }
        phases.push(Phase {
            id: id.to_string(),
            name: name.trim().to_string(),
            start: from,
            until: Some(until),
            program: None,
            sessions: Vec::new(),
        });
        Self::new(phases)
    }
}

/// Days to put in, for [`YearPlan::with_recovery`].
#[derive(Debug, Clone, Copy)]
pub struct Recovery<'a> {
    pub id: &'a str,
    /// For the rest of a phase that is cut in two.
    pub resume: &'a str,
    pub name: &'a str,
    pub from: CivilDay,
    pub days: u32,
}

/// Far apart enough to leave the calendar is refused before anything is added up.
fn difference(to: CivilDay, from: CivilDay) -> Result<i32, YearProblem> {
    let by = to.checked_sub(from).filter(|by| by.abs() <= LAST_DAY);
    by.ok_or(YearProblem::Number)
}

/// A day that moved, or is new. `None` for a day that is gone.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct MovedDay {
    pub what: DayOf,
    /// Of the phase or of the session.
    pub name: String,
    pub from: Option<CivilDay>,
    pub to: Option<CivilDay>,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum DayOf {
    Start,
    End,
    Session,
}

/// What a change moves, phase by phase.
pub fn moved_days(before: &YearPlan, after: &YearPlan) -> Vec<MovedDay> {
    let days = |calendar: &YearPlan| {
        let mut days = Vec::new();
        for phase in &calendar.phases {
            days.push(((DayOf::Start, phase.id.clone()), phase.name.clone(), phase.start));
            let sessions = phase.sessions.iter();
            days.extend(sessions.map(|session| {
                ((DayOf::Session, session.id.clone()), session.name.clone(), session.day)
            }));
            days.push(((DayOf::End, phase.id.clone()), phase.name.clone(), phase.last_day()));
        }
        days
    };
    let (old, new) = (days(before), days(after));
    let mut found = Vec::new();
    for (key, name, to) in &new {
        let from = old.iter().find(|(known, _, _)| known == key).map(|(_, _, day)| *day);
        if from != Some(*to) {
            found.push(MovedDay { what: key.0, name: name.clone(), from, to: Some(*to) });
        }
    }
    for (key, name, from) in &old {
        if !new.iter().any(|(known, _, _)| known == key) {
            found.push(MovedDay { what: key.0, name: name.clone(), from: Some(*from), to: None });
        }
    }
    found
}
