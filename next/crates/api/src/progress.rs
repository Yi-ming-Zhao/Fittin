//! How the lifter is doing: the maxes, records and milestones of the PR tab. The rules are
//! in `fittin_analytics`; here the finished workouts are read, and the numbers get their
//! names and units. Volume, muscles and the calendar are in `training.rs`.

use std::collections::{BTreeSet, HashMap, HashSet};
use std::sync::Arc;

use fittin_analytics::{
    self as analytics, Amount, Current, Day, Done, How, Lifted, MAX_RECORD_REPS, Point, Session,
    bests, current, heaviest, new_records, points, rep_max, rep_records, shown as rounded, singles,
    stall,
};
use fittin_core::{Mass, OneRepMaxFormula};
use fittin_library::Found;
use fittin_plan::program::{Exercise, Role};
use fittin_session::Workout;

use crate::convert::{bad, formula, ms, share, weight};
use crate::numbers::{difference, drops_volume, timed, total};
use crate::wire::{
    CurrentEstimate, Date, DoneSet, EstimatedBy, ExerciseDay, ExerciseName, ExerciseProgress,
    Failure, FormulaEstimate, Improved, LiftProgress, LiftTrend, Milestone, NewRecord, Overview,
    Progress, RecordKind, RepMax, RepRecord, SetRef, Stall, StrengthPoint, TopMuscle, Total,
    Weight, WorkSet,
};
use crate::{Core, Shown};

/// Points of an exercise on the first page.
const POINTS: usize = 12;
/// Milestones on the first page.
const NEWEST: usize = 3;
const MONTH: i64 = analytics::WINDOW_DAYS;
const DAY_MS: i64 = 86_400_000;
/// The setting with the time the lifter last looked at the milestones.
const SEEN: &str = "milestones_seen";
/// Until then, those of the last two weeks are new: not everything a lifter who comes from
/// 1.x ever did.
const NEW_FOR_MS: i64 = 14 * DAY_MS;
/// The three lifts of a meet, each with the exercises that count for it.
const MEET: [&[&str]; 3] =
    [&["squat", "high_bar_squat"], &["bench_press"], &["deadlift", "sumo_deadlift"]];

/// Finished workouts, the oldest first.
pub(crate) struct Finished(Vec<Arc<Workout>>);

/// Finished workouts as the numbers need them.
pub(crate) struct Past<'a> {
    pub(crate) shown: &'a Shown,
    pub(crate) sessions: Vec<Session<'a>>,
    pub(crate) today: Day,
    now: i64,
    workouts: HashMap<&'a str, &'a Workout>,
    /// The exercises the library does not know, as the last workout with them has them.
    unknown: HashMap<&'a str, &'a Exercise>,
}

/// A step forward, before it is known whether the lifter has seen it.
struct Step<'a> {
    session: &'a str,
    at: i64,
    day: Day,
    set: Done<'a>,
    kind: RecordKind,
    gain: Weight,
}

impl Core {
    /// Those that started at `since` or later.
    pub(crate) fn finished(&self, since: i64) -> Result<Finished, Failure> {
        let mut workouts = Vec::new();
        for row in self.store.finished_workouts()?.iter().filter(|row| row.started_at_ms >= since) {
            workouts.extend(self.store.workout_now(&row.id)?);
        }
        Ok(Finished(workouts))
    }

    pub(crate) fn past<'a>(
        &self,
        finished: &'a Finished,
        shown: &'a Shown,
        offset: i64,
    ) -> Past<'a> {
        let now = self.now_ms();
        let mut past = Past {
            shown,
            sessions: Vec::with_capacity(finished.0.len()),
            today: Day::at(now, offset),
            now,
            workouts: HashMap::new(),
            unknown: HashMap::new(),
        };
        for workout in &finished.0 {
            past.add(workout, offset);
        }
        past
    }

    /// The trends of these exercises, of those with an estimate in the last 30 days.
    pub(crate) fn trends(
        &self,
        wanted: &[String],
        shown: &Shown,
    ) -> Result<Vec<LiftTrend>, Failure> {
        // The last 30 days are compared with the 30 before.
        let finished = self.finished(self.now_ms() - 2 * MONTH * DAY_MS)?;
        let past = self.past(&finished, shown, 0);
        let trend = |id: &String| {
            let now = past.current(id).filter(|now| now.recent)?;
            Some(LiftTrend {
                exercise: past.name(id),
                e1rm: past.weight(now.best.mass()),
                change_30d: past.change(&now),
                sessions: now.sessions,
                last_at: ms(now.last_at),
            })
        };
        Ok(wanted.iter().filter_map(trend).collect())
    }

    /// The milestone lifts.
    fn followed(&self, shown: &Shown) -> Result<Vec<String>, Failure> {
        let running = self.current()?;
        self.milestone_ids(running.as_ref().map(|running| running.program.as_ref()), shown)
    }

    /// When the lifter last looked at the milestones.
    fn seen(&self) -> Result<i64, Failure> {
        let seen = self.store.setting(SEEN)?;
        let seen = seen.as_deref().and_then(|text| text.parse().ok());
        Ok(seen.unwrap_or_else(|| self.now_ms() - NEW_FOR_MS))
    }

    pub(crate) fn milestones_seen(&mut self) -> Result<(), Failure> {
        let now = self.now_ms();
        Ok(self.store.set_setting(SEEN, &now.to_string(), now)?)
    }

    pub(crate) fn progress(&self, offset: i64) -> Result<Progress, Failure> {
        let shown = self.shown()?;
        let finished = self.finished(i64::MIN)?;
        let past = self.past(&finished, &shown, offset);
        let followed = self.followed(&shown)?;
        let lifts: Vec<LiftProgress> = followed.iter().map(|id| past.lift(id, POINTS)).collect();
        let others = past.exercises().into_iter().filter(|id| !followed.iter().any(|it| it == id));
        let others: Vec<LiftProgress> = others.map(|id| past.lift(id, POINTS)).collect();
        let mut milestones = past.milestones(&followed, self.seen()?);
        let unread = milestones.iter().filter(|milestone| milestone.unread).count() as u32;
        milestones.truncate(NEWEST);
        Ok(Progress {
            estimated_total: past.estimated_total(),
            lifted_total: past.lifted_total(),
            milestones,
            unread,
            overview: past.overview(lifts.iter().chain(&others)),
            lifts,
            others,
        })
    }

    pub(crate) fn milestone_feed(&self, offset: i64) -> Result<Vec<Milestone>, Failure> {
        let shown = self.shown()?;
        let finished = self.finished(i64::MIN)?;
        let past = self.past(&finished, &shown, offset);
        Ok(past.milestones(&self.followed(&shown)?, self.seen()?))
    }

    /// What a finished workout has that the lifter never did before, in the order of its
    /// exercises.
    pub(crate) fn records(
        &self,
        workout: &Workout,
        shown: &Shown,
    ) -> Result<Vec<NewRecord>, Failure> {
        if workout.finished_at.is_none() || workout.discarded_at.is_some() {
            return Ok(Vec::new());
        }
        let finished = self.finished(i64::MIN)?;
        let past = self.past(&finished, shown, 0);
        let mut told = HashSet::new();
        let mut records = Vec::new();
        for entry in &workout.entries {
            let id = shown.known_id(&entry.exercise);
            let steps = past.steps(&id).into_iter().filter(|step| step.session == workout.id);
            let new = steps.map(|step| NewRecord {
                exercise: shown.exercise_name(&entry.exercise),
                set: step.set.id.to_string(),
                done: done_set(&step.set),
                kind: step.kind,
            });
            let new: Vec<NewRecord> = new.collect();
            // An exercise can come twice in a workout.
            if told.insert(id) {
                records.extend(new);
            }
        }
        Ok(records)
    }

    pub(crate) fn exercise_progress(
        &self,
        exercise: &str,
        offset: i64,
    ) -> Result<ExerciseProgress, Failure> {
        let shown = self.shown()?;
        let finished = self.finished(i64::MIN)?;
        let past = self.past(&finished, &shown, offset);
        let id = shown.known_id(&Exercise::named(exercise, ""));
        let lift = past.lift(&id, usize::MAX);
        if lift.sessions == 0 {
            return Err(bad(format!("{exercise} was never done")));
        }
        let points = points(&past.sessions, &id, shown.formula);
        let best = points.iter().copied().reduce(|a, b| if b.mass() > a.mass() { b } else { a });
        let now = current(&points, past.now).map(|now| now.best.mass());
        let formulas = OneRepMaxFormula::ALL.into_iter().filter_map(|one| {
            let points = analytics::points(&past.sessions, &id, one);
            let e1rm = past.weight(current(&points, past.now)?.best.mass());
            Some(FormulaEstimate { formula: formula(one), e1rm })
        });
        let rep_maxes = (1..=MAX_RECORD_REPS).filter_map(|reps| {
            Some(RepMax { reps, weight: past.weight(rep_max(now?, reps, shown.formula)?) })
        });
        let records = rep_records(&past.sessions, &id);
        let records = records.iter().map(|record| RepRecord {
            reps: record.reps,
            set: lifted_ref(&record.best),
            covered: record.covered,
        });
        Ok(ExerciseProgress {
            best: best.map(|best| past.point(&best)),
            records: records.collect(),
            rep_maxes: rep_maxes.collect(),
            formulas: formulas.collect(),
            milestones: past.milestones(std::slice::from_ref(&id), self.seen()?),
            history: self.exercise_days(&past, &id, past.sessions.iter().rev())?,
            lift,
        })
    }

    pub(crate) fn work_sets(
        &self,
        exercise: &str,
        workouts: &[String],
    ) -> Result<Vec<ExerciseDay>, Failure> {
        let shown = self.shown()?;
        let finished = self.finished(i64::MIN)?;
        let past = self.past(&finished, &shown, 0);
        let id = shown.known_id(&Exercise::named(exercise, ""));
        let wanted: HashSet<&str> = workouts.iter().map(String::as_str).collect();
        let sessions = past.sessions.iter().rev().filter(|session| wanted.contains(session.id));
        self.exercise_days(&past, &id, sessions)
    }

    /// The sets of an exercise in the workouts that have it.
    fn exercise_days<'s>(
        &self,
        past: &Past,
        exercise: &str,
        sessions: impl Iterator<Item = &'s Session<'s>>,
    ) -> Result<Vec<ExerciseDay>, Failure> {
        let steps: HashSet<&str> =
            past.steps(exercise).into_iter().map(|step| step.session).collect();
        let mut days = Vec::new();
        for session in sessions {
            let lifts = session.lifts.iter().filter(|lift| lift.exercise == exercise);
            let sets: Vec<&Done> = lifts.flat_map(|lift| &lift.sets).collect();
            let Some(workout) = past.workout(session.id).filter(|_| !sets.is_empty()) else {
                continue;
            };
            let best = points(std::slice::from_ref(session), exercise, past.shown.formula);
            let amount: Amount = sets.iter().map(|set| set.amount()).sum();
            days.push(ExerciseDay {
                workout: session.id.to_string(),
                title: self.title(workout, &past.shown.language)?,
                at: ms(session.at),
                sets: sets.into_iter().map(work_set).collect(),
                e1rm: best.first().map(|best| past.weight(best.mass())),
                volume: total(amount.tonnage, past.shown.unit),
                milestone: steps.contains(session.id),
            });
        }
        Ok(days)
    }
}

fn done_set(set: &Done) -> DoneSet {
    DoneSet {
        weight: set.weight.map(weight),
        reps: set.reps,
        rpe: set.rpe.map(fittin_core::Rpe::value),
    }
}

fn work_set(set: &Done) -> WorkSet {
    WorkSet { set: set.id.to_string(), done: done_set(set), timed: set.timed, hard: set.is_hard() }
}

fn set_ref(session: &str, at: i64, set: &Done) -> SetRef {
    SetRef {
        workout: session.to_string(),
        set: set.id.to_string(),
        at: ms(at),
        done: done_set(set),
    }
}

fn lifted_ref(lifted: &Lifted) -> SetRef {
    set_ref(lifted.session, lifted.at, &lifted.set)
}

fn estimated_by(how: How) -> EstimatedBy {
    match how {
        How::Single => EstimatedBy::Single,
        How::Chart { reps, rpe, share: part } => {
            EstimatedBy::Chart { reps, rpe: rpe.value(), share: share(part) }
        }
        How::Formula { formula: by, reps } => EstimatedBy::Formula { formula: formula(by), reps },
    }
}

pub(crate) fn wire_date(day: Day) -> Date {
    let analytics::Date { year, month, day } = day.date();
    Date { year, month, day }
}

pub(crate) fn core_day(date: Date) -> Result<Day, Failure> {
    let Date { year, month, day } = date;
    let day = analytics::Date { year, month, day }.day();
    day.ok_or_else(|| bad(format!("{date:?} is not a day")))
}

impl Finished {
    pub(crate) fn newest_first(&self) -> impl Iterator<Item = &Workout> {
        self.0.iter().rev().map(AsRef::as_ref)
    }
}

impl<'a> Past<'a> {
    /// Exercises that were skipped, warm-ups and sets that were not done say nothing.
    fn add(&mut self, workout: &'a Workout, offset: i64) {
        let mut lifts = Vec::new();
        for entry in workout.entries.iter().filter(|entry| !entry.skipped) {
            let timed = timed(entry);
            let work = entry.sets.iter().filter(|set| set.role == Role::Work);
            let sets = work.filter_map(|set| {
                let done = set.done?;
                let (weight, reps, rpe) = (done.weight, done.reps, done.rpe);
                Some(Done {
                    id: &set.id,
                    weight,
                    reps,
                    rpe,
                    timed,
                    left: set.observed.left,
                    comparable: set.observed.is_comparable(),
                    drops: drops_volume(timed, set),
                })
            });
            let sets: Vec<Done> = sets.collect();
            if sets.is_empty() {
                continue;
            }
            let found = self.shown.library.find(&entry.exercise.id, entry.exercise.names());
            if found.is_none() {
                self.unknown.insert(&entry.exercise.id, &entry.exercise);
            }
            lifts.push(analytics::Lift {
                exercise: found.map_or(entry.exercise.id.as_str(), Found::id).to_string(),
                known: found.and_then(Found::exercise),
                sets,
            });
        }
        let at = workout.started_at;
        self.workouts.insert(&workout.id, workout);
        self.sessions.push(Session { id: &workout.id, at, day: Day::at(at, offset), lifts });
    }

    pub(crate) fn workout(&self, id: &str) -> Option<&'a Workout> {
        self.workouts.get(id).copied()
    }

    pub(crate) fn name(&self, id: &str) -> ExerciseName {
        let name = match (self.shown.library.find(id, std::iter::empty()), self.unknown.get(id)) {
            (Some(found), _) => found.short_name(&self.shown.language).to_string(),
            (None, Some(exercise)) => self.shown.title(exercise),
            (None, None) => id.to_string(),
        };
        ExerciseName { id: id.to_string(), name }
    }

    fn weight(&self, mass: Mass) -> Weight {
        weight(mass.to_weight(self.shown.unit))
    }

    /// The exercises that were done, the one done last first.
    fn exercises(&self) -> Vec<&str> {
        let mut seen = HashSet::new();
        let lifts = self.sessions.iter().rev().flat_map(|session| &session.lifts);
        lifts.map(|lift| lift.exercise.as_str()).filter(|id| seen.insert(*id)).collect()
    }

    fn current<'s>(&'s self, id: &'s str) -> Option<Current<'s>> {
        current(&points(&self.sessions, id, self.shown.formula), self.now)
    }

    /// The change of an estimate in 30 days: the difference of the two as they are shown, so
    /// that the numbers on the screen add up.
    fn change(&self, now: &Current) -> Option<Weight> {
        Some(self.gain(now.best.mass(), now.before?.mass()))
    }

    fn gain(&self, now: Mass, before: Mass) -> Weight {
        let unit = self.shown.unit;
        let nanograms = |mass| i128::from(rounded(mass, unit).mass().nanograms());
        difference(nanograms(now) - nanograms(before), unit)
    }

    fn point(&self, point: &Point) -> StrengthPoint {
        let max = |reps| rep_max(point.mass(), reps, self.shown.formula).unwrap_or_default();
        StrengthPoint {
            set: set_ref(point.session, point.at, &point.set),
            by: estimated_by(point.estimate.how),
            e1rm: self.weight(point.mass()),
            three: self.weight(max(3)),
            five: self.weight(max(5)),
        }
    }

    /// `most`: only so many of its last points.
    fn lift(&self, id: &str, most: usize) -> LiftProgress {
        let all = points(&self.sessions, id, self.shown.formula);
        let singles = singles(&self.sessions, id);
        let now = current(&all, self.now).map(|now| CurrentEstimate {
            best: self.point(&now.best),
            before: now.before.map(|before| self.point(&before)),
            change_30d: self.change(&now),
            sessions: now.sessions,
            recent: now.recent,
        });
        let stall = stall(&all, self.today).map(|stall| match stall {
            analytics::Stall::Stuck { best, since, sessions, days } => Stall::Stuck {
                best: self.point(&best),
                since: self.point(&since),
                sessions,
                days: days as u32,
            },
            analytics::Stall::Away { last, days } => {
                Stall::Away { last_at: ms(last.at), days: days as u32 }
            }
        });
        let has = |session: &&Session| session.lifts.iter().any(|lift| lift.exercise == id);
        let single = rep_records(&self.sessions, id).into_iter().find(|record| record.reps == 1);
        LiftProgress {
            exercise: self.name(id),
            sessions: self.sessions.iter().filter(has).count() as u32,
            last_at: self.sessions.iter().rev().find(has).map(|session| ms(session.at)),
            estimate: now,
            single: single.map(|record| lifted_ref(&record.best)),
            heaviest: heaviest(&self.sessions, id).map(|set| lifted_ref(&set)),
            stall,
            points: last(&all, most).iter().map(|point| self.point(point)).collect(),
            singles: last(&singles, most).iter().map(lifted_ref).collect(),
        }
    }

    /// The best of the exercises that count for each lift of a meet. `None` unless there is
    /// one for each of the three.
    fn meet<T>(&self, of: impl Fn(&str) -> Option<(Mass, T)>) -> Option<[(Mass, T); 3]> {
        let best = |ids: &[&str]| ids.iter().filter_map(|id| of(id)).max_by_key(|(now, _)| *now);
        let [squat, bench, deadlift] = MEET;
        Some([best(squat)?, best(bench)?, best(deadlift)?])
    }

    fn estimated_total(&self) -> Option<Total> {
        let as_shown = |mass| rounded(mass, self.shown.unit).mass();
        self.total(|id| {
            let now = self.current(id)?;
            Some((as_shown(now.best.mass()), now.before.map(|before| as_shown(before.mass()))))
        })
    }

    fn lifted_total(&self) -> Option<Total> {
        let month_ago = self.now - MONTH * DAY_MS;
        self.total(|id| {
            let singles = singles(&self.sessions, id);
            let before = singles.iter().filter(|set| set.at < month_ago);
            let now = singles.iter().map(Lifted::mass).max()?;
            Some((now, before.map(Lifted::mass).max()))
        })
    }

    /// Adds up what `of` says about each lift: what it is now, and what it was before.
    fn total(&self, of: impl Fn(&str) -> Option<(Mass, Option<Mass>)>) -> Option<Total> {
        let three = self.meet(of)?;
        let now: i128 = three.iter().map(|(now, _)| i128::from(now.nanograms())).sum();
        let before: Option<i128> =
            three.iter().map(|(_, before)| Some(i128::from(before.as_ref()?.nanograms()))).sum();
        Some(Total {
            total: total(now, self.shown.unit),
            change_30d: before.map(|before| difference(now - before, self.shown.unit)),
        })
    }

    /// The steps forward of an exercise, in the order of time; of one workout the estimate
    /// comes first.
    fn steps<'s>(&'s self, id: &'s str) -> Vec<Step<'s>> {
        let bests = bests(&points(&self.sessions, id, self.shown.formula));
        let estimates = bests.iter().zip(bests.iter().skip(1)).map(|(from, to)| Step {
            session: to.session,
            at: to.at,
            day: to.day,
            set: to.set,
            kind: RecordKind::EstimatedMax {
                e1rm: self.weight(to.mass()),
                before: self.weight(from.mass()),
            },
            gain: self.gain(to.mass(), from.mass()),
        });
        let records = new_records(&self.sessions, id).into_iter().map(|record| Step {
            session: record.to.session,
            at: record.to.at,
            day: record.to.day,
            set: record.to.set,
            kind: RecordKind::Weight { before: weight(record.from.weight) },
            gain: difference(
                i128::from((record.to.mass() - record.from.mass()).nanograms()),
                self.shown.unit,
            ),
        });
        let mut steps: Vec<Step> = estimates.chain(records).collect();
        steps.sort_by_key(|step| step.at);
        steps
    }

    /// The milestones of these exercises, the newest first.
    fn milestones(&self, ids: &[String], seen: i64) -> Vec<Milestone> {
        let mut milestones = Vec::new();
        for id in ids {
            milestones.extend(self.steps(id).into_iter().map(|step| {
                Milestone {
                    exercise: self.name(id),
                    set: set_ref(step.session, step.at, &step.set),
                    kind: step.kind,
                    gain: step.gain,
                    // A workout can be dated later than today.
                    days_ago: self.today.since(step.day).max(0) as u32,
                    unread: self
                        .workout(step.session)
                        .and_then(|workout| workout.finished_at)
                        .is_some_and(|finished| finished > seen),
                }
            }));
        }
        milestones.sort_by(|a, b| b.set.at.total_cmp(&a.set.at));
        milestones
    }

    fn overview<'l>(&self, lifts: impl Iterator<Item = &'l LiftProgress>) -> Overview {
        let since = |day: Day| self.sessions.iter().filter(move |session| session.day >= day);
        let (month, week) = (self.today.plus(1 - MONTH), self.today.monday());
        let days: BTreeSet<Day> = since(month).map(|session| session.day).collect();
        let amount = |day| analytics::period(since(day)).amount(None);
        let unit = self.shown.unit;
        let improved = lifts.filter_map(|lift| {
            let change_30d = lift.estimate.as_ref()?.change_30d?;
            Some(Improved { exercise: lift.exercise.clone(), change_30d })
        });
        let improved = improved.filter(|one| one.change_30d.value > 0.0);
        let muscles = analytics::muscles(since(self.today.plus(1 - 7)));
        Overview {
            workouts: self.sessions.len() as u32,
            workouts_30d: since(month).count() as u32,
            trained_days_30d: days.len() as u32,
            volume_30d: total(amount(month).tonnage, unit),
            workouts_week: since(week).count() as u32,
            hard_sets_week: amount(week).hard_sets,
            volume_week: total(amount(week).tonnage, unit),
            most_improved: improved
                .reduce(|a, b| if b.change_30d.value > a.change_30d.value { b } else { a }),
            top_muscle: muscles.loads.first().map(|load| TopMuscle {
                muscle: load.muscle.into(),
                sets: f64::from(load.halves) / 2.0,
            }),
        }
    }
}

/// The last `most` of them.
fn last<T>(all: &[T], most: usize) -> &[T] {
    &all[all.len().saturating_sub(most)..]
}
