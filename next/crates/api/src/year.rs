//! The plan of the year (`Request::YearPlan`): its dates come from the engine, the days of
//! the programs from the store.

use fittin_analytics::Day;
use fittin_engine::year::{self, CivilDay, Phase, Recovery, Session};
use fittin_plan::program::Program;
use serde::{Deserialize, Serialize};

use crate::Core;
use crate::convert::bad;
use crate::numbers::offset_ms;
use crate::progress::{core_day, wire_date};
use crate::wire::{
    self, DayOf, Failure, MovedDay, PhaseContent, PlanName, Response, YearChange, YearPhase,
    YearPreview, YearProblem, YearSession,
};

/// The setting it is kept in.
const YEAR: &str = "year_plan";
/// The most days of a phase without sessions.
const MAX_FREE_DAYS: u32 = 366;

/// How it is stored. A later version may write another number, and this one leaves it alone.
#[derive(Serialize, Deserialize)]
struct Stored {
    version: u32,
    phases: year::YearPlan,
}

const VERSION: u32 = 1;

/// Why a change was not made.
enum Refused {
    /// For the lifter.
    Problem(YearProblem),
    Failed(Failure),
}

impl From<Failure> for Refused {
    fn from(failure: Failure) -> Self {
        Self::Failed(failure)
    }
}

impl From<year::YearProblem> for Refused {
    fn from(problem: year::YearProblem) -> Self {
        Self::Problem(match problem {
            year::YearProblem::Name => YearProblem::Name,
            year::YearProblem::Overlap => YearProblem::Overlap,
            year::YearProblem::Past => YearProblem::Past,
            year::YearProblem::Number => YearProblem::Number,
            year::YearProblem::Id | year::YearProblem::NoSuchPhase => {
                return Self::Failed(bad(problem.to_string()));
            }
        })
    }
}

impl Core {
    pub(crate) fn year_plan(&self, offset_minutes: i32) -> Result<wire::YearPlan, Failure> {
        let today = self.today(offset_minutes)?;
        let stored = self.stored_year()?;
        let unreadable = stored.is_none();
        let view = self.year_view(&stored.unwrap_or_default(), today)?;
        Ok(wire::YearPlan { unreadable, ..view })
    }

    pub(crate) fn preview_year(
        &self,
        change: &YearChange,
        offset_minutes: i32,
    ) -> Result<Response, Failure> {
        let today = self.today(offset_minutes)?;
        let (before, after) = match self.changed_year(change, today) {
            Ok(both) => both,
            Err(Refused::Problem(problem)) => return Ok(Response::YearProblem(problem)),
            Err(Refused::Failed(failure)) => return Err(failure),
        };
        let moved = year::moved_days(&before, &after).into_iter().map(|moved| MovedDay {
            what: match moved.what {
                year::DayOf::Start => DayOf::Start,
                year::DayOf::End => DayOf::End,
                year::DayOf::Session => DayOf::Session,
            },
            name: moved.name,
            from: moved.from.map(date),
            to: moved.to.map(date),
        });
        let after = self.year_view(&after, today)?;
        Ok(Response::YearPreview(YearPreview { after, moved: moved.collect() }))
    }

    pub(crate) fn change_year(
        &mut self,
        change: &YearChange,
        offset_minutes: i32,
    ) -> Result<Response, Failure> {
        let today = self.today(offset_minutes)?;
        let phases = match self.changed_year(change, today) {
            Ok((_, after)) => after,
            Err(Refused::Problem(problem)) => return Ok(Response::YearProblem(problem)),
            Err(Refused::Failed(failure)) => return Err(failure),
        };
        let stored = serde_json::to_string(&Stored { version: VERSION, phases })
            .map_err(|error| Failure::Bug { detail: error.to_string() })?;
        let now = self.now_ms();
        self.store.set_setting(YEAR, &stored, now)?;
        Ok(Response::YearPlan(self.year_plan(offset_minutes)?))
    }

    fn today(&self, offset_minutes: i32) -> Result<CivilDay, Failure> {
        let day = Day::at(self.now_ms(), offset_ms(offset_minutes)?);
        CivilDay::try_from(day.0).map_err(|_| bad(format!("day {} is no day", day.0)))
    }

    /// `None` for one that this version cannot read.
    fn stored_year(&self) -> Result<Option<year::YearPlan>, Failure> {
        let Some(saved) = self.store.setting(YEAR)? else { return Ok(Some(Default::default())) };
        let stored = serde_json::from_str::<Stored>(&saved).ok();
        Ok(stored.filter(|stored| stored.version == VERSION).map(|stored| stored.phases))
    }

    /// The plan now and after a change.
    fn changed_year(
        &self,
        change: &YearChange,
        today: CivilDay,
    ) -> Result<(year::YearPlan, year::YearPlan), Refused> {
        let before = self.stored_year()?.ok_or(Refused::Problem(YearProblem::Unreadable))?;
        let after = match change {
            YearChange::AddPhase { id, name, first, content } => {
                before.with(self.new_phase(id, name, day(*first)?, content)?, today)?
            }
            YearChange::AddRecovery { id, name, first, days } => {
                let resume = format!("{id}:rest");
                let recovery =
                    Recovery { id, resume: &resume, name, from: day(*first)?, days: *days };
                before.with_recovery(recovery, today)?
            }
            YearChange::MoveStart { phase, to } => before.with_start(phase, day(*to)?, today)?,
            YearChange::MoveEnd { phase, to } => before.with_end(phase, day(*to)?, today)?,
            YearChange::Rename { phase, name } => before.renamed(phase, name)?,
            YearChange::Remove { phase } => before.without(phase, today)?,
        };
        Ok((before, after))
    }

    fn new_phase(
        &self,
        id: &str,
        name: &str,
        start: CivilDay,
        content: &PhaseContent,
    ) -> Result<Phase, Refused> {
        let phase = Phase {
            id: id.to_string(),
            name: name.trim().to_string(),
            start,
            until: None,
            program: None,
            sessions: Vec::new(),
        };
        let within = |number: u32, most: u32| (1..=most).contains(&number);
        match content {
            PhaseContent::Days { days } => {
                if !within(*days, MAX_FREE_DAYS) {
                    return Err(Refused::Problem(YearProblem::Number));
                }
                Ok(Phase { until: Some(start + *days as i32 - 1), ..phase })
            }
            PhaseContent::Program { program, weeks, every_days } => {
                if !within(*weeks, year::MAX_WEEKS) || !within(*every_days, year::MAX_DAYS_BETWEEN)
                {
                    return Err(Refused::Problem(YearProblem::Number));
                }
                let (known, _) = self.wanted(program)?;
                let names = day_names(&known, *weeks as usize, &self.language()?);
                let sessions = names.into_iter().zip(0..).map(|(name, number)| Session {
                    id: format!("{id}:{number}"),
                    day: start + number * *every_days as i32,
                    name,
                });
                Ok(Phase { program: Some(program.clone()), sessions: sessions.collect(), ..phase })
            }
        }
    }

    fn year_view(&self, plan: &year::YearPlan, today: CivilDay) -> Result<wire::YearPlan, Failure> {
        let language = self.language()?;
        let phases = plan.phases().iter().map(|phase| {
            let program = phase.program.as_deref();
            let sessions = phase.sessions.iter();
            Ok(YearPhase {
                id: phase.id.clone(),
                name: phase.name.clone(),
                first: date(phase.start),
                last: date(phase.last_day()),
                days: (phase.last_day() - phase.start + 1) as u32,
                program: program.map(|id| self.plan_name(id, &language)).transpose()?.flatten(),
                sessions: sessions
                    .map(|session| YearSession {
                        date: date(session.day),
                        name: session.name.clone(),
                    })
                    .collect(),
                to_come: phase.start >= today,
                over: phase.last_day() < today,
            })
        });
        Ok(wire::YearPlan {
            today: date(today),
            phases: phases.collect::<Result<_, Failure>>()?,
            unreadable: false,
        })
    }

    /// `None` when it is no longer there.
    fn plan_name(&self, id: &str, language: &str) -> Result<Option<PlanName>, Failure> {
        let program = self.startable_one(id)?;
        Ok(program.map(|(program, _)| PlanName {
            id: program.id.clone(),
            name: program.name.in_language(language).to_string(),
        }))
    }
}

/// The names of the days of so many weeks of a program; after its last week it begins again.
fn day_names(program: &Program, weeks: usize, language: &str) -> Vec<String> {
    let weeks = program.blocks.iter().flat_map(|block| &block.weeks).cycle().take(weeks);
    let days = weeks.flat_map(|week| &week.days);
    days.map(|day| day.name.in_language(language).to_string()).collect()
}

fn date(day: CivilDay) -> wire::Date {
    wire_date(Day(i64::from(day)))
}

fn day(date: wire::Date) -> Result<CivilDay, Refused> {
    // Before anything is added to it.
    let day = CivilDay::try_from(core_day(date)?.0).ok();
    let day = day.filter(|day| (0..=year::LAST_DAY).contains(day));
    day.ok_or(Refused::Problem(YearProblem::Number))
}
