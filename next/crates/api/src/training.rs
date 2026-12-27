//! What was done and when: the volume of each week, the muscles, and the calendar.

use std::collections::BTreeMap;

use fittin_analytics::{self as analytics, Amount, Day, Group, Session, muscles, period};
use fittin_engine::run::WeekRef;

use crate::Core;
use crate::convert::bad;
use crate::home::week_of;
use crate::numbers::{offset_ms, total};
use crate::progress::{Past, wire_date};
use crate::wire::{
    Date, ExerciseWork, Failure, LiftGroup, MuscleExercise, MuscleLoad, MuscleSets, PlanWeek,
    TrainedDay, TrainedWeek, TrainingDays, VolumeBy, VolumeWeek, Work, WorkoutCard,
};

/// Weeks of the volume page and of the calendar.
const VOLUME_WEEKS: i64 = 12;
const TRAINED_WEEKS: i64 = 8;
/// The palest day of the calendar.
const PALEST: f64 = 0.2;
const MOST_DAYS: u32 = 366;

fn halves(halves: u32) -> f64 {
    f64::from(halves) / 2.0
}

impl Core {
    pub(crate) fn volume(&self, by: VolumeBy, offset: i64) -> Result<Vec<VolumeWeek>, Failure> {
        let shown = self.shown()?;
        let finished = self.finished(i64::MIN)?;
        let past = self.past(&finished, &shown, offset);
        match by {
            VolumeBy::Week => Ok(past.volume_weeks()),
            VolumeBy::PlanWeek => self.plan_weeks(&past),
        }
    }

    /// The weeks of the current program that have a workout.
    fn plan_weeks(&self, past: &Past) -> Result<Vec<VolumeWeek>, Failure> {
        let Some(running) = self.current()? else { return Ok(Vec::new()) };
        let mut weeks: BTreeMap<WeekRef, Vec<&Session>> = BTreeMap::new();
        for session in &past.sessions {
            let source = past.workout(session.id).and_then(|workout| workout.source.as_ref());
            if let Some(source) = source.filter(|source| source.run == running.run.id) {
                weeks.entry(source.day.week).or_default().push(session);
            }
        }
        let state = running.state();
        let week = |(at, sessions): (WeekRef, Vec<&Session>)| {
            let before = running.program.blocks.iter().take(at.block as usize);
            let before: usize = before.map(|block| block.weeks.len()).sum();
            let kind = week_of(&running.program, at).map(|week| week.kind).unwrap_or_default();
            let plan = PlanWeek {
                number: before as u32 + at.week + 1,
                round: at.round,
                kind: kind.into(),
            };
            let days = || sessions.iter().map(|session| session.day);
            let span = days().min().zip(days().max())?;
            let current = !state.finished && at == state.week;
            Some(past.volume_week(span, Some(plan), current, sessions.into_iter()))
        };
        Ok(weeks.into_iter().filter_map(week).collect())
    }

    pub(crate) fn muscle_load(&self, days: u32, offset: i64) -> Result<MuscleLoad, Failure> {
        if !(1..=MOST_DAYS).contains(&days) {
            return Err(bad(format!("{days} days are not from 1 to {MOST_DAYS}")));
        }
        let shown = self.shown()?;
        let finished = self.finished(i64::MIN)?;
        let past = self.past(&finished, &shown, offset);
        let first = past.today.plus(1 - i64::from(days));
        let sessions = || past.sessions.iter().filter(|session| session.day >= first);
        let found = muscles(sessions());
        let most = found.loads.first().map_or(0, |load| load.halves);
        let loads = found.loads.iter().map(|load| MuscleSets {
            muscle: load.muscle.into(),
            sets: halves(load.halves),
            sets_a_week: halves(load.halves) * 7.0 / f64::from(days),
            share: f64::from(load.halves) / f64::from(most),
            exercises: load
                .parts
                .iter()
                .map(|part| MuscleExercise {
                    exercise: past.name(part.exercise),
                    main: part.main,
                    hard_sets: part.hard_sets,
                    sets: halves(part.halves()),
                })
                .collect(),
        });
        Ok(MuscleLoad {
            first: wire_date(first),
            last: wire_date(past.today),
            hard_sets: found.hard_sets,
            unknown: found.unknown,
            workouts: sessions().map(|session| session.id.to_string()).collect(),
            muscles: loads.collect(),
        })
    }

    pub(crate) fn training_days(&self, offset_minutes: i32) -> Result<TrainingDays, Failure> {
        let offset = offset_ms(offset_minutes)?;
        let shown = self.shown()?;
        let finished = self.finished(i64::MIN)?;
        let past = self.past(&finished, &shown, offset);
        // How many workouts, and their tonnage.
        let mut days: BTreeMap<Day, (u32, i128)> = BTreeMap::new();
        for session in &past.sessions {
            let day = days.entry(session.day).or_default();
            day.0 += 1;
            day.1 += period([session]).amount(None).tonnage;
        }
        let most = days.values().map(|(_, volume)| *volume).max().unwrap_or(0);
        let shade = |volume: i128| match most {
            // Without any weight every day is as strong as the others.
            0 => 1.0,
            _ => (volume as f64 / most as f64).max(PALEST),
        };
        let week = |monday: Day| {
            let trained = || days.range(monday..monday.plus(7));
            TrainedWeek {
                first: wire_date(monday),
                trained_days: trained().count() as u32,
                workouts: trained().map(|(_, (workouts, _))| workouts).sum(),
            }
        };
        let this = past.today.monday();
        let weeks_from =
            |monday: Day| (0..=this.since(monday) / 7).map(|n| week(monday.plus(7 * n))).collect();
        let started = self.current()?.map(|running| Day::at(running.run.started_at_ms, offset));
        let trained = days.iter().rev().map(|(day, &(workouts, volume))| TrainedDay {
            date: wire_date(*day),
            workouts,
            volume: total(volume, shown.unit),
            shade: shade(volume),
        });
        Ok(TrainingDays {
            today: wire_date(past.today),
            days: trained.collect(),
            weeks: weeks_from(this.plus(-7 * (TRAINED_WEEKS - 1))),
            plan_weeks: started.map_or_else(Vec::new, |day| weeks_from(day.monday())),
            months: self.months(offset_minutes)?,
        })
    }

    pub(crate) fn workouts_between(
        &self,
        first: Date,
        last: Date,
        offset: i64,
    ) -> Result<Vec<WorkoutCard>, Failure> {
        let day = |Date { year, month, day }| analytics::Date { year, month, day }.day();
        let (Some(first), Some(last)) = (day(first), day(last)) else {
            return Err(bad(format!("{first:?} or {last:?} is not a day")));
        };
        let shown = self.shown()?;
        let mut cards = Vec::new();
        for row in self.store.finished_workouts()?.iter().rev() {
            if (first..=last).contains(&Day::at(row.started_at_ms, offset)) {
                cards.extend(self.workout_card(&row.id, &shown)?);
            }
        }
        Ok(cards)
    }
}

impl Past<'_> {
    /// The last 12 weeks from Monday, from the first workout on.
    fn volume_weeks(&self) -> Vec<VolumeWeek> {
        // The oldest workout comes first.
        let Some(oldest) = self.sessions.first() else { return Vec::new() };
        let this = self.today.monday();
        let first = oldest.day.monday().max(this.plus(-7 * (VOLUME_WEEKS - 1)));
        let week = |n: i64| {
            let monday = first.plus(7 * n);
            let days = monday..monday.plus(7);
            let sessions = self.sessions.iter().filter(|session| days.contains(&session.day));
            self.volume_week((monday, monday.plus(6)), None, monday == this, sessions)
        };
        (0..=this.since(first) / 7).map(week).collect()
    }

    fn volume_week<'s>(
        &self,
        (first, last): (Day, Day),
        plan: Option<PlanWeek>,
        current: bool,
        sessions: impl Iterator<Item = &'s Session<'s>>,
    ) -> VolumeWeek {
        let week = period(sessions);
        let work = |amount: Amount| Work {
            volume: total(amount.tonnage, self.shown.unit),
            hard_sets: amount.hard_sets,
        };
        let of = |group| work(week.amount(Some(group)));
        let exercises = week.parts.iter().map(|part| ExerciseWork {
            exercise: self.name(part.exercise),
            group: match part.group {
                Group::Squat => LiftGroup::Squat,
                Group::Bench => LiftGroup::Bench,
                Group::Deadlift => LiftGroup::Deadlift,
                Group::Other => LiftGroup::Other,
            },
            work: work(part.amount),
            workouts: part.sessions,
        });
        VolumeWeek {
            first: wire_date(first),
            last: wire_date(last),
            plan,
            current,
            workouts: week.sessions.iter().map(ToString::to_string).collect(),
            all: work(week.amount(None)),
            squat: of(Group::Squat),
            bench: of(Group::Bench),
            deadlift: of(Group::Deadlift),
            other: of(Group::Other),
            exercises: exercises.collect(),
        }
    }
}
