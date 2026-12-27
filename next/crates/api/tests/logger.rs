//! A lifter starts a program, trains a day and sees what the program does with it.

use fittin_api::Core;
use fittin_api::wire::{
    Change, DoneSet, Effect, LiftMax, Reps, Request, Response, Status, Target, Weight, WeightUnit,
};

fn now() -> f64 {
    1_766_000_000_000.0
}

fn kg(value: f64) -> Weight {
    Weight { value, unit: WeightUnit::Kg }
}

#[test]
fn a_day_of_gzclp_from_start_to_what_the_program_does_next() {
    let mut core = Core::in_memory(now).unwrap();
    let Response::Programs(programs) = core.answer(Request::Programs) else { panic!() };
    assert_eq!(programs.len(), 5);
    let gzclp = programs.iter().find(|program| program.id.contains("gzclp")).unwrap();

    let Response::Setup(setup) = core.answer(Request::Setup { program: gzclp.id.clone() }) else {
        panic!()
    };
    let maxes: Vec<LiftMax> =
        setup.maxes.iter().map(|max| LiftMax { lift: max.lift.clone(), max: kg(100.0) }).collect();
    let start =
        Request::StartRun { id: "run-1".into(), program: gzclp.id.clone(), maxes, weights: vec![] };
    let Response::Home(home) = core.answer(start.clone()) else { panic!() };
    // Asking twice starts one run.
    assert_eq!(core.answer(start), Response::Home(home.clone()));
    let run = home.run.unwrap();
    assert_eq!((run.round, run.block, run.week, run.next_day), (0, 0, 0, Some(0)));
    assert!(run.days.len() >= 3 && !run.days[0].exercises.is_empty());

    let Response::Day(day) = core.answer(Request::Day { day: 0 }) else { panic!() };
    assert!(!day.done && !day.slots.is_empty());

    let begin = Request::StartWorkout { id: "w-1".into(), day: Some(0) };
    let Response::Workout(workout) = core.answer(begin) else { panic!() };
    assert_eq!(workout.status, Status::Open);
    assert_eq!(workout.title, day.name);
    assert_eq!(workout.entries.len(), day.slots.len());

    // Every set is done as it was aimed at; where the lifter chooses, 40 kg for 10.
    let mut changes = Vec::new();
    for set in workout.entries.iter().flat_map(|entry| &entry.sets) {
        let planned = set.planned.as_ref().unwrap();
        let reps = match planned.reps {
            Reps::Fixed { reps } => reps,
            Reps::Range { max, .. } => max,
            Reps::Amrap { min, .. } => min + 2,
            Reps::Seconds { seconds } => seconds,
        };
        let weight = match &planned.target {
            Target::Load(load) => Some(load.weight),
            _ => Some(kg(40.0)),
        };
        changes.push(Change::Record {
            set: set.id.clone(),
            done: DoneSet { weight, reps, rpe: None },
        });
    }
    changes.push(Change::Finish);
    let command = Request::Command { workout: "w-1".into(), id: "c-1".into(), changes };
    let Response::Workout(finished) = core.answer(command) else { panic!() };
    assert_eq!(finished.status, Status::Finished);
    assert_eq!(finished.ignored, []);
    assert!(
        finished.effects.iter().any(|effect| matches!(effect, Effect::Working { .. })),
        "{:#?}",
        finished.effects
    );

    let Response::Home(home) = core.answer(Request::Home) else { panic!() };
    let run = home.run.unwrap();
    assert!(run.days[0].done && run.next_day == Some(1));
    assert!(home.open.is_empty());
    let Response::History(history) = core.answer(Request::History { before: None, limit: 10 })
    else {
        panic!()
    };
    assert_eq!(history.len(), 1);
    assert_eq!(history[0].lines.len(), finished.entries.len());

    // Correcting the past: the first exercise's last set was really one rep, not the plan.
    let first = &finished.entries[0];
    let last = first.sets.last().unwrap();
    let done = DoneSet { reps: 1, ..last.done.unwrap() };
    let fix = vec![Change::Record { set: last.id.clone(), done }];
    let preview = Request::Preview { workout: "w-1".into(), changes: fix.clone() };
    let Response::Preview(differences) = core.answer(preview.clone()) else { panic!() };
    assert!(!differences.is_empty(), "a missed set changes what the program does next");
    // A preview changes nothing: asked again, the answer is the same.
    assert_eq!(core.answer(preview), Response::Preview(differences));

    // The lifter keeps the loads: the set is corrected, the program stays where it is.
    let Response::Home(before) = core.answer(Request::Home) else { panic!() };
    let Response::Day(day_before) = core.answer(Request::Day { day: 1 }) else { panic!() };
    let keep =
        Request::CommandKeeping { workout: "w-1".into(), id: "c-2".into(), changes: fix.clone() };
    let Response::Workout(corrected) = core.answer(keep) else { panic!() };
    assert_eq!(corrected.entries[0].sets.last().unwrap().done.unwrap().reps, 1);
    // The program is where it was; the workout on the first screen is the corrected one.
    let Response::Home(after) = core.answer(Request::Home) else { panic!() };
    assert_eq!(after.run, before.run);
    assert_eq!(after.recent[0].totals.sets_done, before.recent[0].totals.sets_done);
    assert!(after.recent[0].totals.volume.value < before.recent[0].totals.volume.value);
    let Response::Day(day_after) = core.answer(Request::Day { day: 1 }) else { panic!() };
    assert_eq!(
        day_after.slots.iter().map(|slot| &slot.sets).collect::<Vec<_>>(),
        day_before.slots.iter().map(|slot| &slot.sets).collect::<Vec<_>>()
    );
    // Now there is nothing left that the same correction would change.
    let again = Request::Preview { workout: "w-1".into(), changes: fix };
    assert_eq!(core.answer(again), Response::Preview(vec![]));
}

#[test]
fn opening_the_app_makes_the_daily_backup_and_a_restore_can_be_taken_back() {
    use fittin_api::wire::BackupWhy;
    let dir = std::env::temp_dir().join(format!("fittin-api-backups-{}", std::process::id()));
    let _ = std::fs::remove_dir_all(&dir);
    std::fs::create_dir_all(&dir).unwrap();
    let mut core = Core::open(dir.join("fittin.db"), now).unwrap();
    let Response::Backups(first) = core.answer(Request::Backups) else { panic!() };
    assert_eq!(first.iter().map(|backup| backup.why).collect::<Vec<_>>(), [BackupWhy::Daily]);

    // Pounds after the backup; the restore brings kilograms back, and keeps the pounds.
    core.answer(Request::SetUnit { unit: WeightUnit::Lbs });
    let restore = Request::RestoreBackup { name: first[0].name.clone() };
    let Response::Home(home) = core.answer(restore) else { panic!() };
    assert_eq!(home.settings.unit, WeightUnit::Kg);
    let Response::Backups(after) = core.answer(Request::Backups) else { panic!() };
    assert_eq!(after.len(), 2);
    assert!(after.iter().any(|backup| backup.why == BackupWhy::BeforeRestore));

    // A second opening on the same day makes no second daily backup.
    drop(core);
    let mut core = Core::open(dir.join("fittin.db"), now).unwrap();
    let Response::Backups(again) = core.answer(Request::Backups) else { panic!() };
    assert_eq!(again.len(), 2);
    let missing = Request::RestoreBackup { name: "nothing.db".into() };
    assert!(matches!(core.answer(missing), Response::Failed(_)));
}
