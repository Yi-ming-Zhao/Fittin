//! A made-up lifter for screenshots and previews (`Request::Demo`, feature `demo`).
//!
//! Only what the lifter does is made up: the maxes entered, the weights and reps lifted,
//! the times. All of it goes through the requests the app sends, so the program, the
//! estimates, the months and the trends are the core's own answers. The dice are seeded:
//! the same `now` gives the same lifter.

use std::cell::Cell;
use std::collections::BTreeSet;

use fittin_cardio::{Fix, What};
use fittin_core::Loads;
use fittin_engine::run::next_day;
use fittin_plan::program::Exercise;

use crate::convert::{self, bad, core_ms};
use crate::place::Place;
use crate::wire::{
    CardioForm, CardioMetric, Change, DoneSet, EntryView, ExerciseName, Failure, Home, Length,
    LengthUnit, LiftMax, MeasurementForm, MetricValue, RecordingEvent, Reps, Request, Response,
    Role, SetView, Weight, WeightUnit, WorkoutView,
};
use crate::{Core, numbers};

const MINUTE: i64 = 60_000;
const DAY: i64 = 86_400_000;
/// The run started this many days ago.
const DAYS: i64 = 63;
const PROGRAM: &str = "gzclp-4day-12week";
const SEED: u64 = 9;

thread_local! {
    static NOW: Cell<Option<i64>> = const { Cell::new(None) };
}

/// What the clock says while the demo is being made; nothing at any other time.
pub(crate) fn now() -> Option<i64> {
    NOW.get()
}

/// While this is held the core reads [`NOW`]. Dropping it, also after an error or a panic,
/// gives the core its own clock back.
struct Pretend;

impl Pretend {
    fn at(&self, ms: i64) {
        NOW.set(Some(ms));
    }
}

impl Drop for Pretend {
    fn drop(&mut self) {
        NOW.set(None);
    }
}

/// `SplitMix64`.
struct Dice(u64);

impl Dice {
    fn below(&mut self, sides: u64) -> u64 {
        self.0 = self.0.wrapping_add(0x9e37_79b9_7f4a_7c15);
        let mut mixed = self.0;
        mixed = (mixed ^ (mixed >> 30)).wrapping_mul(0xbf58_476d_1ce4_e5b9);
        mixed = (mixed ^ (mixed >> 27)).wrapping_mul(0x94d0_49bb_1331_11eb);
        (mixed ^ (mixed >> 31)) % sides
    }

    fn one_in(&mut self, sides: u64) -> bool {
        self.below(sides) == 0
    }
}

/// The five-rep maxes entered at the start, in kilograms.
const MAXES: [(&str, f64); 4] =
    [("squat", 140.0), ("bench", 95.0), ("deadlift", 170.0), ("overhead_press", 60.0)];

/// Days off on which the lifter tries singles instead, and what goes up: squat, bench press
/// and deadlift, in kilograms.
const SINGLES: [(i64, [f64; 3]); 3] =
    [(13, [152.5, 102.5, 185.0]), (34, [160.0, 105.0, 195.0]), (55, [165.0, 110.0, 200.0])];
const SINGLE_LIFTS: [(&str, &str); 3] =
    [("squat", "Squat"), ("bench_press", "Bench Press"), ("deadlift", "Deadlift")];
/// The lifter last looked at the milestones when this day began.
const LOOKED: i64 = 58;

/// What the lifter can lift once at the start, and chooses to begin with where the program
/// leaves the weight open.
fn strength(exercise: &str) -> (f64, f64) {
    match exercise {
        "squat" => (163.0, 100.0),
        "bench_press" => (111.0, 65.0),
        "deadlift" => (198.0, 120.0),
        "overhead_press" => (70.0, 40.0),
        "barbell_row" => (95.0, 60.0),
        "chest_supported_row" => (75.0, 45.0),
        "close_grip_bench_press" => (98.0, 60.0),
        "lat_pulldowns" => (88.0, 55.0),
        "close_grip_pulldown" => (80.0, 45.0),
        "incline_db_bench" => (42.0, 22.5),
        "db_seated_press" => (30.0, 15.0),
        "bicep_curls" => (22.0, 12.5),
        "lateral_raises" => (16.0, 8.0),
        _ => (60.0, 30.0),
    }
}

/// The nearest weight there is for the exercise.
fn loadable(place: &Place, exercise: &ExerciseName, wanted: Weight) -> Option<Weight> {
    let exercise = Exercise::named(&exercise.id, &exercise.name);
    let loaded = place.equipment_for(&exercise)?.nearest(convert::mass(wanted).ok()?);
    Some(convert::weight(loaded.weight()))
}

/// A set as it goes on `day` of the run: the weight aimed at, and as many reps as the
/// strength of that day allows after the `before` work sets of the exercise.
fn lift(
    dice: &mut Dice,
    place: &Place,
    entry: &EntryView,
    set: &SetView,
    day: i64,
    before: u32,
    warm_ups: usize,
) -> DoneSet {
    let (max, first) = strength(&entry.exercise.id);
    if set.role == Role::Warmup {
        let chosen = first * [0.6, 0.7, 0.85][warm_ups.min(2)];
        let chosen = Weight { value: chosen, unit: WeightUnit::Kg };
        let weight = set.aim_weight.or_else(|| loadable(place, &entry.exercise, chosen));
        return DoneSet { weight, reps: set.aim_reps.unwrap_or(5), rpe: None };
    }
    let weight = set.aim_weight.unwrap_or(Weight { value: first, unit: WeightUnit::Kg });
    // Stronger by 0.8 % a week, but for the press, which is stuck; good and bad days; tired
    // by the sets before.
    let stuck = entry.exercise.id == "overhead_press";
    let max = if stuck { max } else { max * (1.0 + 0.008 * day as f64 / 7.0) };
    let form = dice.below(5) as f64 * 0.5 - 1.0;
    let able = 30.0 * (max / weight.value - 1.0) + form - 0.5 * f64::from(before);
    let whole = able.max(1.0) as u32;
    let reps = match set.planned.as_ref().map(|planned| &planned.reps) {
        // One rep is left in the tank.
        Some(Reps::Amrap { min, .. }) => (whole - 1).clamp(min - 1, min + 5),
        Some(Reps::Fixed { reps }) => whole.clamp(reps - 1, *reps),
        _ => whole.min(10),
    };
    let rpe = 10.0 - (able - f64::from(reps));
    let rpe = ((rpe * 2.0).round() / 2.0).clamp(7.0, 9.5);
    DoneSet { weight: Some(weight), reps, rpe: (!dice.one_in(4)).then_some(rpe) }
}

impl Core {
    pub(crate) fn demo(&mut self, now: f64, offset_minutes: i32) -> Result<Home, Failure> {
        let now = core_ms(now)?;
        let offset = numbers::offset_ms(offset_minutes)?;
        if !self.is_empty()? {
            return Err(bad("demo data only goes into an empty database"));
        }
        let clock = Pretend;
        let mut dice = Dice(SEED);
        // Midnight where the lifter lives, on the day of the start.
        let first = (now + offset).div_euclid(DAY) * DAY - offset - DAYS * DAY;
        clock.at(first + 6 * 60 * MINUTE);
        self.try_answer(Request::SetUnit { unit: WeightUnit::Kg })?;
        self.try_answer(Request::SetDisplayName { name: "Alex".into() })?;
        let max = |(lift, value): (&str, f64)| LiftMax {
            lift: lift.into(),
            max: Weight { value, unit: WeightUnit::Kg },
        };
        let maxes = MAXES.map(max).to_vec();
        let run = Request::StartRun {
            id: "demo".into(),
            program: PROGRAM.into(),
            maxes,
            weights: vec![],
        };
        self.try_answer(run)?;

        for day in 0..DAYS {
            if day == LOOKED {
                clock.at(first + day * DAY);
                self.try_answer(Request::MilestonesSeen { offset_minutes })?;
            }
            if let Some((_, weights)) = SINGLES.iter().find(|(at, _)| *at == day) {
                let afternoon = first + day * DAY + 16 * 60 * MINUTE;
                self.lift_singles(&clock, &format!("demo-{day}"), afternoon, weights)?;
            }
            // Three days a week, now and then a fourth, and one workout that came to nothing.
            let put_away = day == 48;
            let trains = match day % 7 {
                0 | 2 | 4 => true,
                5 => dice.below(20) < 9,
                _ => put_away,
            };
            if !trains {
                continue;
            }
            // From 06:30 to 20:00, for 55 to 80 minutes.
            let start = first + day * DAY + (390 + dice.below(811) as i64) * MINUTE;
            let end = start + (55 + dice.below(26) as i64) * MINUTE;
            let id = format!("demo-{day}");
            if put_away {
                self.train(&clock, &mut dice, &id, day, (start, end), Some(2))?;
                self.save_command(&id, "put-away", &[Change::Discard])?;
                continue;
            }
            self.train(&clock, &mut dice, &id, day, (start, end), None)?;
            clock.at(end);
            self.save_command(&id, "finish", &[Change::Finish])?;
        }
        self.weigh_ins(&clock, first)?;
        self.cardio_of_the_demo(&clock, first)?;
        // Today: 7 sets in, the last a minute ago.
        let today = (now - 25 * MINUTE, now - MINUTE);
        self.train(&clock, &mut dice, "demo-today", DAYS, today, Some(7))?;
        clock.at(now);
        self.home()
    }

    /// A workout without the program: a single of each of the three lifts after a warm-up.
    fn lift_singles(
        &mut self,
        clock: &Pretend,
        id: &str,
        start: i64,
        weights: &[f64; 3],
    ) -> Result<(), Failure> {
        clock.at(start);
        self.try_answer(Request::StartWorkout { id: id.into(), day: None })?;
        let mut after = None;
        for (number, ((exercise, name), weight)) in SINGLE_LIFTS.iter().zip(weights).enumerate() {
            clock.at(start + (number as i64 + 1) * 22 * MINUTE);
            let entry = format!("x{number}");
            let mut changes = vec![Change::AddEntry {
                entry: entry.clone(),
                after: after.replace(entry.clone()),
                exercise: ExerciseName { id: (*exercise).into(), name: (*name).into() },
            }];
            let sets = [
                (Role::Warmup, 0.6, 5, None),
                (Role::Warmup, 0.8, 3, None),
                (Role::Work, 1.0, 1, Some(9.0)),
            ];
            let mut last = None;
            for (at, (role, share, reps, rpe)) in sets.into_iter().enumerate() {
                let set = format!("{entry}s{at}");
                let value = (weight * share / 2.5).round() * 2.5;
                changes.push(Change::AddSet {
                    entry: entry.clone(),
                    set: set.clone(),
                    after: last.replace(set.clone()),
                    role,
                    weight: None,
                    reps: None,
                });
                let weight = Some(Weight { value, unit: WeightUnit::Kg });
                changes.push(Change::Record { set, done: DoneSet { weight, reps, rpe } });
            }
            self.save_command(id, &format!("lift-{number}"), &changes)?;
        }
        clock.at(start + 70 * MINUTE);
        self.save_command(id, "finish", &[Change::Finish])?;
        Ok(())
    }

    /// Whether no program was ever started and no workout made. Every start of a program
    /// saves the program.
    fn is_empty(&self) -> Result<bool, Failure> {
        for (id, _) in self.store.template_names()? {
            if self.store.newest_program_version(&id)?.is_some() {
                return Ok(false);
            }
        }
        Ok(self.store.own_programs()?.is_empty()
            && self.store.active_run_id()?.is_none()
            && self.store.open_workouts()?.is_empty()
            && self.store.finished_workouts()?.is_empty()
            && self.store.discarded_workouts()?.is_empty()
            && self.store.measurements()?.is_empty()
            && self.store.cardio_records()?.is_empty()
            && self.store.recordings()?.is_empty())
    }

    /// Ten weeks on the scale, at first on Mondays and in the last ten days every morning
    /// but one. With body fat and waist now and then.
    fn weigh_ins(&mut self, clock: &Pretend, first: i64) -> Result<(), Failure> {
        // Dice of its own: what is lifted does not depend on it.
        let mut dice = Dice(SEED + 1);
        let weekly = (0..DAYS).step_by(7);
        let daily = (DAYS - 10..=DAYS).filter(|day| *day != DAYS - 4);
        let days: BTreeSet<i64> = weekly.chain(daily).collect();
        for day in days {
            let at = first + day * DAY + (415 + dice.below(40) as i64) * MINUTE;
            clock.at(at);
            // Down by about 250 g a week, and up to 600 g more or less from day to day.
            let kg = 84.6 - 0.25 * day as f64 / 7.0 + dice.below(13) as f64 * 0.1 - 0.6;
            let measured = day % 21 == 0;
            let note = match (day == DAYS - 7, self.language()?.as_str()) {
                (false, _) => "",
                (true, "zh") => "昨晚聚餐",
                (true, _) => "After a big dinner",
            };
            let share = day as f64 / DAYS as f64;
            let form = MeasurementForm {
                at: at as f64,
                weight: Some(Weight { value: (kg * 10.0).round() / 10.0, unit: WeightUnit::Kg }),
                body_fat: measured.then(|| ((18.4 - 1.2 * share) * 10.0).round() / 10.0),
                waist: measured.then(|| Length {
                    value: 87.5 - (4.0 * share).round() / 2.0,
                    unit: LengthUnit::Cm,
                }),
                note: note.to_string(),
            };
            self.done(Request::SaveMeasurement { id: format!("demo-weight-{day}"), form })?;
        }
        Ok(())
    }

    /// Two runs in a park, the second with a stop, and a ride on the spot by the clock.
    fn cardio_of_the_demo(&mut self, clock: &Pretend, first: i64) -> Result<(), Failure> {
        let evening = |day: i64| first + day * DAY + 18 * 60 * MINUTE;
        for (day, turns, stop) in [(DAYS - 9, 1.0, None), (DAYS - 2, 1.25, Some(420))] {
            let (id, at) = (format!("demo-run-{day}"), evening(day));
            clock.at(at);
            self.done(Request::StartRecording {
                id: id.clone(),
                activity: "cardio:running".into(),
                at: at as f64,
                ticks: 0.0,
                auto_pause: false,
            })?;
            let end = self.run_in_the_park(at, turns, stop)?;
            clock.at(at + end);
            // By the clocks no time has gone by since the start: the positions brought it along.
            self.done(Request::Record {
                id: id.clone(),
                at: at as f64,
                ticks: 0.0,
                events: vec![RecordingEvent::Finish],
                save: true,
            })?;
            self.done(Request::SaveRecording { id, form: None })?;
        }
        let (id, at) = ("demo-ride".to_string(), evening(DAYS - 5));
        clock.at(at);
        self.done(Request::StartRecording {
            id: id.clone(),
            activity: "cardio:indoor-cycling".into(),
            at: at as f64,
            ticks: 0.0,
            auto_pause: false,
        })?;
        let end = 32 * MINUTE;
        clock.at(at + end);
        self.done(Request::Record {
            id: id.clone(),
            at: (at + end) as f64,
            ticks: end as f64,
            events: vec![RecordingEvent::Finish],
            save: true,
        })?;
        let value = |metric, value| MetricValue { metric, value };
        let form = CardioForm {
            activity: "cardio:indoor-cycling".into(),
            at: at as f64,
            metrics: vec![
                value(CardioMetric::Duration, 1920.0),
                value(CardioMetric::HeartRate, 131.0),
                value(CardioMetric::Calories, 290.0),
            ],
            elapsed: None,
            note: String::new(),
        };
        self.done(Request::SaveRecording { id, form: Some(form) })
    }

    /// Positions along a crooked loop of 5 km, one every three seconds: so many turns, with
    /// a stop of two minutes after so many positions. The milliseconds it took.
    fn run_in_the_park(&mut self, at: i64, turns: f64, stop: Option<i64>) -> Result<i64, Failure> {
        let mut dice = Dice(at as u64);
        let live = self.live.as_mut().ok_or_else(|| bad("nothing is recorded"))?;
        // In metres from the middle: an egg with two bays.
        let place = |angle: f64| {
            let far = 760.0 + 130.0 * (2.0 * angle + 0.6).cos() + 60.0 * (3.0 * angle).sin();
            (1.12 * far * angle.cos(), 0.82 * far * angle.sin())
        };
        let (mut angle, mut elapsed) = (0.0_f64, 0);
        for number in 0.. {
            if angle > turns * std::f64::consts::TAU {
                break;
            }
            if stop == Some(number) {
                live.happened(elapsed, What::Pause);
                elapsed += 120_000;
                live.happened(elapsed, What::Resume);
            }
            let (east, north) = place(angle);
            let wander = |dice: &mut Dice| dice.below(21) as f64 * 0.1 - 1.0;
            let fix = Fix {
                lat: 51.5073 + (north + wander(&mut dice)) / 111_195.0,
                lon: -0.1657 + (east + wander(&mut dice)) / 69_200.0,
                at: at + elapsed,
                accuracy: 4.0,
                altitude: None,
            };
            live.happened(elapsed, What::Fix(fix));
            // Between 5:20 and 5:50 for a kilometre, slowest in the middle.
            let speed = 3.0 + 0.15 * (angle * 1.7).cos();
            // The metres along the path for a turn here, so that the speed is that over ground.
            let (ahead_east, ahead_north) = place(angle + 0.001);
            angle += speed * 3.0 * 0.001 / (ahead_east - east).hypot(ahead_north - north);
            elapsed += 3000;
        }
        Ok(elapsed)
    }

    /// Asks the core something that must work.
    fn done(&mut self, request: Request) -> Result<(), Failure> {
        match self.try_answer(request)? {
            Response::MeasurementProblems(wrong) => {
                Err(Failure::Bug { detail: format!("{wrong:?}") })
            }
            Response::CardioProblems(wrong) => Err(Failure::Bug { detail: format!("{wrong:?}") }),
            _ => Ok(()),
        }
    }

    /// Starts the next day of the program and does its sets between the two times: all of
    /// them, or the first `only`.
    fn train(
        &mut self,
        clock: &Pretend,
        dice: &mut Dice,
        id: &str,
        day: i64,
        (start, end): (i64, i64),
        only: Option<usize>,
    ) -> Result<(), Failure> {
        clock.at(start);
        let gym = self.place()?;
        let running = self.current()?;
        let next = running.and_then(|run| next_day(&run.program, run.state())).map(|at| at.day);
        let view =
            workout_in(self.try_answer(Request::StartWorkout { id: id.into(), day: next })?)?;
        let sets = view.entries.iter().enumerate();
        let sets = sets.flat_map(|(at, entry)| (0..entry.sets.len()).map(move |set| (at, set)));
        let sets: Vec<(usize, usize)> = sets.take(only.unwrap_or(usize::MAX)).collect();
        // A set takes its time and the rest after it.
        let takes = |view: &WorkoutView, at: usize| {
            40 + i64::from(view.entries[at].rest_seconds.unwrap_or(120))
        };
        let whole: i64 = sets.iter().map(|(at, _)| takes(&view, *at)).sum();
        let skips = only.is_none() && dice.one_in(7);
        // Sets of a workout of the past are sent an exercise at a time, those of today one
        // by one, as they are lifted. The program has no back-offs, so no set changes what
        // another one asks for, and the view of the start serves for all.
        let mut changes = Vec::new();
        let mut taken = 0;
        for (number, (at, place)) in sets.iter().copied().enumerate() {
            taken += takes(&view, at);
            clock.at(start + (end - start) * taken / whole);
            let entry = &view.entries[at];
            let set = &entry.sets[place];
            let done_before = |role| entry.sets[..place].iter().filter(|s| s.role == role).count();
            // On some days the last set of all is let go.
            let change = if skips && number + 1 == sets.len() {
                Change::SkipSet { set: set.id.clone(), skipped: true }
            } else {
                let (work, warm) = (done_before(Role::Work) as u32, done_before(Role::Warmup));
                let done = lift(dice, &gym, entry, set, day, work, warm);
                Change::Record { set: set.id.clone(), done }
            };
            changes.push(change);
            let next = sets.get(number + 1);
            if only.is_some() || next.is_none_or(|(entry, _)| *entry != at) {
                let sent = std::mem::take(&mut changes);
                self.save_command(id, &format!("sets-{number}"), &sent)?;
            }
        }
        Ok(())
    }
}

fn workout_in(response: Response) -> Result<WorkoutView, Failure> {
    match response {
        Response::Workout(view) => Ok(view),
        other => Err(Failure::Bug { detail: format!("not a workout: {other:?}") }),
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::wire::Stall;

    /// 2026-12-20 04:33:20 UTC, 13:33 in Tokyo.
    const TODAY: f64 = 1_797_741_200_000.0;
    const TOKYO: i32 = 540;

    fn fresh() -> Core {
        Core::in_memory(|| TODAY + 5_000.0).unwrap()
    }

    fn fill(core: &mut Core) -> Home {
        match core.answer(Request::Demo { now: TODAY, offset_minutes: TOKYO }) {
            Response::Home(home) => home,
            other => panic!("{other:?}"),
        }
    }

    fn history(core: &mut Core) -> Vec<crate::wire::WorkoutCard> {
        match core.answer(Request::History { before: None, limit: 100 }) {
            Response::History(cards) => cards,
            other => panic!("{other:?}"),
        }
    }

    fn refused(response: Response) -> bool {
        matches!(response, Response::Failed(Failure::BadRequest { .. }))
    }

    #[test]
    fn the_demo_is_a_lifter_nine_weeks_into_a_program() {
        let mut core = fresh();
        core.answer(Request::SetLanguage { language: "zh".into() });
        core.answer(Request::SetUnit { unit: WeightUnit::Lbs });
        let home = fill(&mut core);
        assert_eq!(home.settings.display_name.as_deref(), Some("Alex"));
        assert_eq!((home.settings.unit, home.settings.language.as_str()), (WeightUnit::Kg, "zh"));
        assert_eq!(home.recent.len(), 3);
        assert_eq!(home.trends.len(), 4);
        let up = home.trends.iter().filter(|trend| trend.change_30d.unwrap().value > 0.0);
        assert!(up.count() >= 3, "{:?}", home.trends);

        let cards = history(&mut core);
        assert!((31..=37).contains(&cards.len()), "{}", cards.len());
        let mut skipped = 0;
        let mut missed = 0;
        let (mut with_rpe, mut without) = (0, 0);
        for card in &cards {
            let minutes = card.totals.duration.unwrap() / MINUTE as f64;
            assert!((55.0..=80.0).contains(&minutes), "{minutes}");
            let local = card.started_at as i64 + i64::from(TOKYO) * MINUTE;
            let minute = local.rem_euclid(DAY) / MINUTE;
            assert!((390..=1200).contains(&minute), "{minute}");
            let id = card.id.clone();
            let view = workout_in(core.answer(Request::Workout { id })).unwrap();
            // Every dumbbell that was lifted is one of the row.
            let dumbbells = ["incline_db_bench", "db_seated_press", "lateral_raises"];
            for entry in view.entries.iter().filter(|e| dumbbells.contains(&e.exercise.id.as_str()))
            {
                for done in entry.sets.iter().filter_map(|set| set.done?.weight) {
                    let step = if done.value <= 10.0 { 1.0 } else { 2.5 };
                    assert_eq!(done.value % step, 0.0, "{}: {done:?}", entry.exercise.id);
                }
            }
            for (at, set) in view.entries.iter().flat_map(|e| e.sets.iter().enumerate()) {
                skipped += u32::from(set.skipped);
                assert!(set.skipped || set.done.is_some(), "{set:?}");
                assert!(set.done_at.is_none_or(|at| at <= card.finished_at.unwrap()));
                let (Some(done), Role::Work) = (set.done, set.role) else { continue };
                assert!(done.weight.is_some_and(|weight| weight.value > 0.0));
                assert!(done.rpe.is_none_or(|rpe| (7.0..=9.5).contains(&rpe)));
                if done.rpe.is_some() {
                    with_rpe += 1
                } else {
                    without += 1
                }
                // The singles are the lifter's own.
                let Some(planned) = &set.planned else { continue };
                let min = match planned.reps {
                    Reps::Fixed { reps } | Reps::Amrap { min: reps, .. } => reps,
                    _ => 0,
                };
                missed += u32::from(done.reps < min);
                assert!(at < 8 && done.reps + 1 >= min, "{set:?}");
            }
        }
        assert!((2..=8).contains(&skipped), "{skipped}");
        assert!((5..=80).contains(&missed), "{missed}");
        assert!(with_rpe > 2 * without && without > 50, "{with_rpe} {without}");

        // Today's workout is open, seven sets in, with the rest after the last running.
        assert_eq!(home.open.len(), 1);
        assert_eq!(home.open[0].started_at, TODAY - 25.0 * MINUTE as f64);
        let id = home.open[0].id.clone();
        let view = workout_in(core.answer(Request::Workout { id })).unwrap();
        let sets = view.entries.iter().flat_map(|entry| &entry.sets);
        let done: Vec<f64> = sets.filter_map(|set| set.done_at).collect();
        assert_eq!((done.len(), done[6]), (7, TODAY - MINUTE as f64));
        let Response::History(away) = core.answer(Request::Discarded) else { panic!() };
        assert_eq!(away.len(), 1);

        // Every progress page has something to show: a total of singles that were lifted, a
        // press that is stuck, two milestones to look at.
        let ask = Request::Progress { offset_minutes: TOKYO };
        let Response::Progress(progress) = core.answer(ask) else { panic!() };
        assert_eq!(progress.lifted_total.unwrap().total.value, 475.0);
        let stuck =
            |lift: &&crate::wire::LiftProgress| matches!(lift.stall, Some(Stall::Stuck { .. }));
        let stuck: Vec<_> =
            progress.lifts.iter().filter(stuck).map(|lift| lift.exercise.id.as_str()).collect();
        assert_eq!((stuck, progress.unread), (vec!["overhead_press"], 2));
        // On the scale and outdoors.
        let Response::Body(body) = core.answer(Request::Body { offset_minutes: TOKYO, days: None })
        else {
            panic!()
        };
        assert_eq!((body.log.len(), body.weight.days), (18, 6));
        assert!(body.weight.week_change.unwrap() < 0.0, "{:?}", body.weight);
        assert!(body.log.iter().all(|one| (81.0..=85.5).contains(&one.weight.unwrap())));
        assert_eq!((body.body_fat.points.len(), body.waist.points.len()), (4, 4));
        let Response::Cardio(cardio) = core.answer(Request::Cardio { offset_minutes: TOKYO })
        else {
            panic!()
        };
        let done: Vec<_> = cardio.recent.iter().map(|card| (card.id.as_str(), card.km)).collect();
        assert_eq!((done.len(), cardio.open.len()), (3, 0));
        assert!((6.1..6.4).contains(&done[0].1.unwrap()), "{done:?}");
        assert_eq!(done[1], ("demo-ride", None));
        assert!((5.0..5.1).contains(&done[2].1.unwrap()), "{done:?}");
        let pace = cardio.recent[0].pace.unwrap();
        assert!((310.0..360.0).contains(&pace), "{pace}");
        let id = cardio.recent[0].id.clone();
        let Response::Route(route) = core.answer(Request::Route { id }) else { panic!() };
        assert_eq!((route.lines.len(), route.kilometres.len()), (2, 6));

        // The clock is the core's own again, and there is no second lifter on top.
        assert_eq!((now(), core.now_ms()), (None, TODAY as i64 + 5_000));
        let before = core.answer(Request::Home);
        assert!(refused(core.answer(Request::Demo { now: TODAY, offset_minutes: TOKYO })));
        assert_eq!(core.answer(Request::Home), before);
    }

    #[test]
    #[ignore = "prints how long the demo takes; run it in a release build"]
    fn how_long_the_demo_takes() {
        for _ in 0..3 {
            let mut core = fresh();
            let start = std::time::Instant::now();
            fill(&mut core);
            println!("demo: {:.0} ms", start.elapsed().as_secs_f64() * 1000.0);
        }
    }

    #[test]
    fn the_demo_is_the_same_every_time() {
        // The numbers themselves are kept here: another run of the tests finds the same.
        let mut core = fresh();
        let home = fill(&mut core);
        let run = home.run.unwrap();
        let trends: Vec<_> = home
            .trends
            .iter()
            .map(|trend| {
                (trend.exercise.id.as_str(), trend.e1rm.value, trend.change_30d.unwrap().value)
            })
            .collect();
        let Response::Months(months) = core.answer(Request::Months { offset_minutes: TOKYO })
        else {
            panic!()
        };
        let months: Vec<_> =
            months.iter().map(|m| (m.year, m.month, m.sessions, m.volume.value)).collect();
        assert_eq!((run.week, run.next_day), (8, Some(1)));
        assert_eq!(
            trends,
            [
                ("squat", 173.812, 10.0),
                ("bench_press", 120.865, 4.5),
                ("deadlift", 212.766, 9.5),
                ("overhead_press", 70.588, -0.5),
            ]
        );
        assert_eq!(
            months,
            [(2026, 12, 11, 54088.5), (2026, 11, 16, 91183.5), (2026, 10, 9, 45310.5)]
        );
    }

    #[test]
    fn the_demo_only_goes_into_an_empty_database_and_leaves_the_clock_alone() {
        let demo = |now, offset_minutes| Request::Demo { now, offset_minutes };
        let mut core = fresh();
        assert!(refused(core.answer(demo(f64::NAN, 0))));
        assert!(refused(core.answer(demo(TODAY, 1081))));
        // The clock comes back after a panic.
        let panicked = std::panic::catch_unwind(|| {
            let clock = Pretend;
            clock.at(5);
            assert_ne!(now(), Some(5));
        });
        assert!(panicked.is_err());
        assert_eq!(now(), None);

        // Each kind of thing that is in the way.
        let start = |day| Request::StartWorkout { id: "w".into(), day };
        let change = |change| Request::Command {
            workout: "w".into(),
            id: "c".into(),
            changes: vec![change],
        };
        let run = || Request::StartRun {
            id: "r".into(),
            program: PROGRAM.into(),
            maxes: vec![],
            weights: vec![],
        };
        let measured = MeasurementForm {
            at: TODAY,
            weight: Some(Weight { value: 80.0, unit: WeightUnit::Kg }),
            body_fat: None,
            waist: None,
            note: String::new(),
        };
        let row = |id: &str| Request::StartRecording {
            id: id.into(),
            activity: "cardio:rowing".into(),
            at: TODAY,
            ticks: 0.0,
            auto_pause: false,
        };
        let over = Request::Record {
            id: "c".into(),
            at: TODAY + 5_000.0,
            ticks: 5_000.0,
            events: vec![RecordingEvent::Finish],
            save: false,
        };
        for steps in [
            vec![Request::SaveMeasurement { id: "m".into(), form: measured }],
            vec![row("c")],
            vec![row("c"), over, Request::SaveRecording { id: "c".into(), form: None }],
            vec![start(None)],
            vec![start(None), change(Change::Finish)],
            vec![start(None), change(Change::Discard)],
            vec![run()],
            vec![run(), Request::EndRun { run: "r".into() }],
        ] {
            let mut core = fresh();
            for step in steps {
                assert!(!refused(core.answer(step)));
            }
            assert!(refused(core.answer(demo(TODAY, TOKYO))));
        }
    }
}
