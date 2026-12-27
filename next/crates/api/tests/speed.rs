//! How long a request takes when the run is long: the run is replayed after
//! every change that counts.
//! Only numbers, no limits, as machines differ. Run it with
//!
//! ```sh
//! cargo test --release -p fittin-api --test speed -- --ignored --nocapture
//! ```
//!
//! On 2026-12-27, with 300 workouts, on a busy machine with 4 cores (two runs, in ms): Home 3.6
//! and 5.1, a start 5.1 and 5.5, a command 4.5 and 4.1. The goal is 10. The first Home after
//! opening the file takes 49 and 68: it reads every workout once.

mod common;

use std::time::{Duration, Instant};

use common::*;
use fittin_api::Core;
use fittin_api::wire::{Change, DoneSet, Request, Response, VolumeBy};

/// The middle of five timings of one request, in milliseconds.
fn time(core: &mut Core, mut ask: impl FnMut(&mut Core, usize) -> (Duration, Response)) -> f64 {
    let mut spent: Vec<f64> = (0..5)
        .map(|round| {
            let (spent, response) = ask(core, round);
            assert!(!matches!(response, Response::Failed(_)), "{response:?}");
            spent.as_secs_f64() * 1000.0
        })
        .collect();
    spent.sort_by(f64::total_cmp);
    spent[2]
}

/// How long `request` takes, and its answer.
fn timed(core: &mut Core, request: Request) -> (Duration, Response) {
    let start = Instant::now();
    let response = core.answer(request);
    (start.elapsed(), response)
}

#[test]
#[ignore = "prints how long requests take; run it in a release build"]
fn requests_on_a_run_of_three_hundred_workouts() {
    let dir = TempDir::new("speed");
    set_clock(START);
    let mut core = Core::open(dir.file("fittin.db"), clock).unwrap();
    let maxes = [("squat", 100.0), ("bench", 70.0), ("deadlift", 120.0), ("overhead_press", 45.0)];
    start_with(&mut core, "r", GZCLP, &maxes);
    println!("workouts   Home    Day  Start  Command  Workout  History  Preview  (ms)");
    let mut done = 0;
    for size in [0, 100, 200, 300] {
        while done < size {
            let day = run(&mut core).next_day.unwrap_or(0);
            wait(DAY);
            let id = format!("w{done:03}");
            let started = start_workout(&mut core, &id, Some(day));
            // Five sets are enough for the replay to have something to do.
            let mut changes: Vec<_> = as_planned(&started).into_iter().take(5).collect();
            changes.push(Change::Finish);
            send(&mut core, &id, "done", changes);
            done += 1;
        }
        wait(DAY);
        let home = time(&mut core, |core, _| timed(core, Request::Home));
        let day = time(&mut core, |core, _| timed(core, Request::Day { day: 0 }));
        let start = time(&mut core, |core, round| {
            // The one before is put away first, so that each starts as the first did.
            if round > 0 {
                send(core, &format!("open{size}-{}", round - 1), "away", vec![Change::Discard]);
            }
            let id = format!("open{size}-{round}");
            let start = Instant::now();
            let response = core.answer(Request::StartWorkout { id, day: Some(0) });
            (start.elapsed(), response)
        });
        send(&mut core, &format!("open{size}-4"), "away", vec![Change::Discard]);
        let open = format!("open{size}");
        let started = start_workout(&mut core, &open, Some(1));
        let sets: Vec<String> = started
            .entries
            .iter()
            .flat_map(|entry| &entry.sets)
            .map(|set| set.id.clone())
            .collect();
        let command = time(&mut core, |core, round| {
            let done = DoneSet { weight: Some(kg(60.0)), reps: 5, rpe: None };
            // In a week of tests a day may have one set only.
            let set = sets[round % sets.len()].clone();
            let changes = vec![Change::Record { set, done }];
            let id = format!("set{round}");
            timed(core, Request::Command { workout: open.clone(), id, changes })
        });
        let workout = time(&mut core, |core, _| timed(core, Request::Workout { id: open.clone() }));
        send(&mut core, &open, "away", vec![Change::Discard]);
        let history =
            time(&mut core, |core, _| timed(core, Request::History { before: None, limit: 30 }));
        let preview = if size == 0 {
            0.0
        } else {
            let (oldest, set) = oldest(&mut core);
            time(&mut core, |core, _| {
                let done = DoneSet { weight: Some(kg(85.0)), reps: 1, rpe: None };
                let changes = vec![Change::Record { set: set.clone(), done }];
                timed(core, Request::Preview { workout: oldest.clone(), changes })
            })
        };
        println!(
            "{size:>8} {home:>6.1} {day:>6.1} {start:>6.1} {command:>8.1} {workout:>8.1} \
             {history:>8.1} {preview:>8.1}"
        );
        // Nothing was done yet, so there is no progress to ask for.
        if size == 0 {
            continue;
        }
        let workouts: Vec<String> = (0..done).map(|at| format!("w{at:03}")).collect();
        let exercise = || "squat".to_string();
        for (name, request) in [
            ("Progress", Request::Progress { offset_minutes: 540 }),
            (
                "ExerciseProgress",
                Request::ExerciseProgress { exercise: exercise(), offset_minutes: 540 },
            ),
            ("MilestoneFeed", Request::MilestoneFeed { offset_minutes: 540 }),
            ("Volume", Request::Volume { by: VolumeBy::Week, offset_minutes: 540 }),
            ("Volume, plan", Request::Volume { by: VolumeBy::PlanWeek, offset_minutes: 540 }),
            ("MuscleLoad", Request::MuscleLoad { days: 28, offset_minutes: 540 }),
            ("WorkSets", Request::WorkSets { exercise: exercise(), workouts }),
            ("TrainingDays", Request::TrainingDays { offset_minutes: 540 }),
        ] {
            let spent = time(&mut core, |core, _| timed(core, request.clone()));
            println!("{:>24} {spent:>6.1}", name);
        }
    }
    // The first requests after the app was opened: nothing is remembered yet.
    for request in [Request::Home, Request::StartWorkout { id: "cold".into(), day: Some(0) }] {
        drop(core);
        core = Core::open(dir.file("fittin.db"), clock).unwrap();
        let (spent, _) = timed(&mut core, request);
        println!("first after opening: {:.1}", spent.as_secs_f64() * 1000.0);
    }
}

/// The oldest workout and the id of its first set.
fn oldest(core: &mut Core) -> (String, String) {
    let view = workout(core, "w000");
    (view.id.clone(), view.entries[0].sets[0].id.clone())
}
