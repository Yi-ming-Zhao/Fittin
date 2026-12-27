//! The lifter's own review (`Request::ReviewPeriod` and the next ones), as in 1.7
//! (`lib/src/domain/strength_review_period.dart`). It judges nothing: every number names
//! the sets it is made of, and what is not known is said.

use std::collections::{BTreeMap, BTreeSet};

use fittin_analytics::Day;
use fittin_core::{Ratio, Rpe, Weight};
use fittin_engine::run::Performed;
use fittin_plan::program::{Reps, Role};
use fittin_session::{Entry, Set, Workout};

use crate::convert::{bad, core_weight, done, ms, observed, reps, weight};
use crate::numbers::{offset_ms, set_volume, timed, total};
use crate::progress::{Finished, core_day, wire_date};
use crate::wire::{
    Date, ExerciseName, Failure, IntensityReview, IntensitySet, LeftOut, PeriodReview, PeriodWork,
    PlannedAim, QueueFilter, QueuedSet, ReviewQueue, ReviewedExercise, ReviewedOnly, ReviewedSet,
    SetRef,
};
use crate::{Core, Shown};

/// The longest review, in days.
const MOST_DAYS: i64 = 366;
/// How far back the queue goes: what is older is not looked at any more.
const QUEUE_MS: i64 = 90 * DAY_MS;
const DAY_MS: i64 = 24 * 60 * 60 * 1000;
/// How many sets of the queue are shown.
const QUEUE_SHOWN: usize = 50;
/// The setting with the keys of the sets that were reviewed, as a JSON list.
const REVIEWED: &str = "reviewed_sets";
const HARD: f64 = 8.0;
const HARD_LEFT: u32 = 2;

/// A work set and where it is.
#[derive(Clone, Copy)]
struct Place<'a> {
    workout: &'a Workout,
    entry: &'a Entry,
    set: &'a Set,
    number: u32,
}

/// The work sets of a workout, without exercises that were skipped.
fn work_sets(workout: &Workout) -> impl Iterator<Item = Place<'_>> {
    let entries = workout.entries.iter().filter(|entry| !entry.skipped);
    entries.flat_map(move |entry| {
        let work = entry.sets.iter().filter(|set| set.role == Role::Work);
        work.zip(1..).map(move |(set, number)| Place { workout, entry, set, number })
    })
}

/// Whether the lifter said how hard it was.
fn is_rated(set: &Set, done: Performed) -> bool {
    set.observed.left.is_some() || done.rpe.is_some()
}

/// Known to be close to failure. The reps the lifter counted go before the RPE.
fn is_hard(set: &Set, done: Performed) -> bool {
    match set.observed.left {
        Some(left) => left <= HARD_LEFT,
        None => done.rpe.map(Rpe::value).is_some_and(|rpe| rpe >= HARD),
    }
}

/// From one day to another, both included.
#[derive(Clone, Copy)]
struct Days {
    first: Day,
    last: Day,
}

impl Days {
    fn of(first: Date, last: Date) -> Result<Self, Failure> {
        let days = Self { first: core_day(first)?, last: core_day(last)? };
        if !(1..=MOST_DAYS).contains(&days.count()) {
            return Err(bad(format!("a review has from 1 to {MOST_DAYS} days")));
        }
        Ok(days)
    }

    fn count(self) -> i64 {
        self.last.since(self.first) + 1
    }

    /// As many days, just before these.
    fn before(self) -> Self {
        Self { first: self.first.plus(-self.count()), last: self.first.plus(-1) }
    }

    /// When the first of them begins, in milliseconds since 1970.
    fn begin(self, offset: i64) -> i64 {
        self.first.0 * DAY_MS - offset
    }

    fn has(self, at: i64, offset: i64) -> bool {
        (self.first..=self.last).contains(&Day::at(at, offset))
    }
}

impl Core {
    pub(crate) fn review_period(
        &self,
        first: Date,
        last: Date,
        only: Option<&ReviewedOnly>,
        offset_minutes: i32,
    ) -> Result<PeriodReview, Failure> {
        let offset = offset_ms(offset_minutes)?;
        let days = Days::of(first, last)?;
        let shown = self.shown()?;
        let finished = self.finished(days.before().begin(offset))?;
        let review = Review { shown: &shown, finished: &finished, offset };
        let mut exercises: BTreeMap<String, (String, BTreeSet<String>)> = BTreeMap::new();
        for days in [days, days.before()] {
            for place in review.done_in(days, None) {
                let name = shown.exercise_name(&place.entry.exercise);
                let known = exercises.entry(shown.known_id(&place.entry.exercise));
                let (_, setups) = known.or_insert_with(|| (name.name, BTreeSet::new()));
                setups.insert(place.set.observed.setup.clone());
            }
        }
        let exercises = exercises.into_iter().map(|(id, (name, setups))| ReviewedExercise {
            exercise: ExerciseName { id, name },
            setups: setups.into_iter().collect(),
        });
        let mut exercises: Vec<ReviewedExercise> = exercises.collect();
        exercises.sort_by(|a, b| a.exercise.name.cmp(&b.exercise.name));
        Ok(PeriodReview {
            now: review.work(days, only),
            before: review.work(days.before(), only),
            exercises,
        })
    }

    pub(crate) fn relative_intensity(
        &self,
        (first, last): (Date, Date),
        only: &ReviewedOnly,
        max: crate::wire::Weight,
        at_least: f64,
        offset_minutes: i32,
    ) -> Result<IntensityReview, Failure> {
        let days = Days::of(first, last)?;
        let max = core_weight(max)?;
        if max.is_zero() {
            return Err(bad("a max is more than nothing"));
        }
        let least = Ratio::percent(at_least).filter(|share| *share <= Ratio::ONE);
        let least = least.ok_or_else(|| bad(format!("{at_least} % is no share of a max")))?;
        let shown = self.shown()?;
        let offset = offset_ms(offset_minutes)?;
        let finished = self.finished(days.begin(offset))?;
        let review = Review { shown: &shown, finished: &finished, offset };
        let mut found = IntensityReview { reps: 0, inol: None, sets: Vec::new() };
        for place in review.done_in(days, Some(only)) {
            let Some(done) = place.set.done else { continue };
            let left_out = left_out(place, done, max);
            let lifted = done.weight.filter(|weight| !weight.is_zero() && !timed(place.entry));
            let comparable = matches!(left_out, None | Some(LeftOut::AtMax));
            let heavy = comparable && lifted.is_some_and(|weight| is_heavy(weight, max, least));
            let percent = lifted.map(|weight| 100.0 * share_of(weight, max));
            if heavy {
                found.reps += done.reps;
            }
            if left_out.is_none() {
                let inol = percent.map_or(0.0, |percent| f64::from(done.reps) / (100.0 - percent));
                found.inol = Some(found.inol.unwrap_or(0.0) + inol);
            }
            let set = review.set(place, done);
            let percent = percent.map(|percent| (percent * 10.0).round() / 10.0);
            found.sets.push(IntensitySet { set, percent, heavy, left_out });
        }
        found.inol = found.inol.map(|inol| (inol * 100.0).round() / 100.0);
        Ok(found)
    }

    pub(crate) fn review_queue(&self, show: QueueFilter) -> Result<ReviewQueue, Failure> {
        let reviewed = self.reviewed()?;
        let queue = self.queue()?;
        let open = || queue.iter().filter(|one| !reviewed.contains(&one.key));
        let count = |show| open().filter(|one| is_shown(one, show)).count() as u32;
        Ok(ReviewQueue {
            sets: open().filter(|one| is_shown(one, show)).take(QUEUE_SHOWN).cloned().collect(),
            all: count(QueueFilter::All),
            deviations: count(QueueFilter::Deviations),
            notes: count(QueueFilter::Notes),
        })
    }

    /// Marks these sets, or all that are shown with this filter, also those after the first
    /// 50.
    pub(crate) fn mark_reviewed(
        &mut self,
        keys: Option<&[String]>,
        show: QueueFilter,
    ) -> Result<ReviewQueue, Failure> {
        let queue = self.queue()?;
        let reviewed = self.reviewed()?;
        let marked = |one: &QueuedSet| match keys {
            Some(keys) => keys.contains(&one.key),
            None => is_shown(one, show),
        };
        // Only what is still in the queue is kept, so the list does not grow for ever.
        let kept = queue.iter().filter(|one| reviewed.contains(&one.key) || marked(one));
        let kept: Vec<&str> = kept.map(|one| one.key.as_str()).collect();
        let stored = serde_json::to_string(&kept)
            .map_err(|error| Failure::Bug { detail: error.to_string() })?;
        let now = self.now_ms();
        self.store.set_setting(REVIEWED, &stored, now)?;
        self.review_queue(show)
    }

    fn reviewed(&self) -> Result<BTreeSet<String>, Failure> {
        let Some(saved) = self.store.setting(REVIEWED)? else { return Ok(BTreeSet::new()) };
        serde_json::from_str(&saved).map_err(|error| Failure::Storage { detail: error.to_string() })
    }

    /// Every set of the queue, also the reviewed ones, the newest first.
    fn queue(&self) -> Result<Vec<QueuedSet>, Failure> {
        let shown = self.shown()?;
        let finished = self.finished(self.now_ms() - QUEUE_MS)?;
        let places = finished.newest_first().flat_map(work_sets);
        let queued = places.filter_map(|place| {
            let Place { workout, entry, set, number } = place;
            let deviates = deviates(set);
            let queued = deviates || !set.note.is_empty();
            queued.then(|| QueuedSet {
                key: key(workout, set),
                workout: workout.id.clone(),
                at: ms(workout.started_at),
                exercise: shown.exercise_name(&entry.exercise),
                number,
                planned: set.planned.map(|planned| PlannedAim {
                    weight: planned.weight.map(weight),
                    reps: reps(planned.reps),
                }),
                done: set.done.map(done),
                observed: observed(&set.observed),
                note: set.note.clone(),
                deviates,
                timed: timed(entry),
            })
        });
        Ok(queued.collect())
    }
}

/// The finished workouts, and how they are shown.
struct Review<'a> {
    shown: &'a Shown,
    finished: &'a Finished,
    offset: i64,
}

impl<'a> Review<'a> {
    /// The work sets that were done in these days, the newest workout first.
    fn done_in(
        &self,
        days: Days,
        only: Option<&'a ReviewedOnly>,
    ) -> impl Iterator<Item = Place<'a>> {
        let workouts = self.finished.newest_first();
        let places = workouts
            .filter(move |workout| days.has(workout.started_at, self.offset))
            .flat_map(work_sets);
        places.filter(move |place| {
            place.set.done.is_some() && only.is_none_or(|only| self.is_of(place, only))
        })
    }

    fn is_of(&self, place: &Place, only: &ReviewedOnly) -> bool {
        self.shown.known_id(&place.entry.exercise) == only.exercise
            && only.setup.as_ref().is_none_or(|setup| *setup == place.set.observed.setup)
    }

    fn work(&self, days: Days, only: Option<&'a ReviewedOnly>) -> PeriodWork {
        let mut work = PeriodWork {
            first: wire_date(days.first),
            last: wire_date(days.last),
            workouts: 0,
            work_sets: 0,
            rated_sets: 0,
            hard_sets: 0,
            volume: total(0, self.shown.unit),
            sets: Vec::new(),
        };
        let (mut volume, mut workouts) = (0, BTreeSet::new());
        for place in self.done_in(days, only) {
            let Some(done) = place.set.done else { continue };
            let set = self.set(place, done);
            workouts.insert(&place.workout.id);
            volume += set_volume(timed(place.entry), place.set);
            work.work_sets += 1;
            work.rated_sets += u32::from(set.rated);
            work.hard_sets += u32::from(set.hard);
            work.sets.push(set);
        }
        PeriodWork {
            workouts: workouts.len() as u32,
            volume: total(volume, self.shown.unit),
            ..work
        }
    }

    fn set(&self, place: Place, performed: Performed) -> ReviewedSet {
        let Place { workout, entry, set, number } = place;
        ReviewedSet {
            exercise: self.shown.exercise_name(&entry.exercise),
            set: SetRef {
                workout: workout.id.clone(),
                set: set.id.clone(),
                at: ms(workout.started_at),
                done: done(performed),
            },
            number,
            observed: observed(&set.observed),
            volume: total(set_volume(timed(entry), set), self.shown.unit),
            rated: is_rated(set, performed),
            hard: is_hard(set, performed),
            timed: timed(entry),
        }
    }
}

/// Why a set is not in the INOL.
fn left_out(place: Place, done: Performed, max: Weight) -> Option<LeftOut> {
    let lifted = done.weight.filter(|weight| !weight.is_zero() && !timed(place.entry));
    let Some(lifted) = lifted else { return Some(LeftOut::NoWeight) };
    if !place.set.observed.is_comparable() {
        Some(LeftOut::NotComparable)
    } else if !place.set.dropped.is_empty() {
        Some(LeftOut::Drops)
    } else if lifted.mass() >= max.mass() {
        Some(LeftOut::AtMax)
    } else {
        None
    }
}

/// Whether a weight is at least this share of a max. Whole numbers, so that 80 kg is 80 %
/// of 100 kg.
fn is_heavy(weight: Weight, max: Weight, least: Ratio) -> bool {
    let [weight, max] = [weight, max].map(|weight| i128::from(weight.mass().nanograms()));
    weight * i128::from(Ratio::ONE.millionths()) >= max * i128::from(least.millionths())
}

fn share_of(weight: Weight, max: Weight) -> f64 {
    weight.mass().nanograms() as f64 / max.mass().nanograms() as f64
}

fn is_shown(set: &QueuedSet, show: QueueFilter) -> bool {
    match show {
        QueueFilter::All => true,
        QueueFilter::Deviations => set.deviates,
        QueueFilter::Notes => !set.note.is_empty(),
    }
}

/// Not done, done with another weight or not the reps that were planned, or not as it
/// should be. More reps than planned are none when the program asked for as many as go.
fn deviates(set: &Set) -> bool {
    if !set.observed.counts() {
        return true;
    }
    let Some(planned) = set.planned else { return false };
    let Some(done) = set.done else { return !planned.optional };
    let other_weight = planned.weight.is_some() && planned.weight != done.weight;
    let other_reps = match planned.reps {
        Reps::Fixed(reps) | Reps::Seconds(reps) => done.reps != reps,
        Reps::Range { min, max } => !(min..=max).contains(&done.reps),
        Reps::Amrap { min, .. } => done.reps < min,
    };
    other_weight || other_reps
}

/// Names a set as it is now: another one after every change of what is reviewed.
fn key(workout: &Workout, set: &Set) -> String {
    let said = (set.done, &set.dropped, &set.observed, &set.note);
    let said = serde_json::to_string(&said).unwrap_or_default();
    // FNV-1a: the same in every version, unlike the hash of the standard library.
    let hash = said.bytes().fold(0xcbf2_9ce4_8422_2325_u64, |hash, byte| {
        (hash ^ u64::from(byte)).wrapping_mul(0x0100_0000_01b3)
    });
    format!("{}/{}/{hash:016x}", workout.id, set.id)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn days_begin_at_midnight_where_the_lifter_is() {
        let tokyo = 9 * 3_600_000;
        let day = Date { year: 2025, month: 12, day: 17 };
        let days = Days::of(day, day).unwrap();
        let begin = days.begin(tokyo);
        assert!(days.has(begin, tokyo) && !days.has(begin - 1, tokyo));
    }
}
