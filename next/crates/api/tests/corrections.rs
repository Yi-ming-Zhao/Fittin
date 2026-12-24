//! Correcting a workout of the past: what it would change, taking it, or keeping the
//! loads the program has now.

mod common;

use common::*;
use fittin_api::Core;
use fittin_api::wire::{
    Change, Difference, DoneSet, PlaceView, PlannedDay, Plates, Request, Response, Status, Weight,
    Why,
};

/// A whole first week of GZCLP, trained as planned: `w0` to `w3`.
fn a_week(core: &mut Core) {
    start_with(core, "r", GZCLP, &[("squat", 100.0), ("bench", 100.0)]);
    for day in 0..4 {
        train(core, &format!("w{day}"), day);
    }
    wait(HOUR);
}

/// The last squat set of the first workout: one rep instead of seven.
fn one_rep() -> Vec<Change> {
    vec![Change::Record {
        set: "e1s6".into(),
        done: DoneSet { weight: Some(kg(85.0)), reps: 1, rpe: None },
    }]
}

/// Everything the app can see, to compare before and after.
fn everything(core: &mut Core) -> (Response, Vec<PlannedDay>, Vec<Response>, Response, Response) {
    let days = (0..4).map(|number| day(core, number)).collect();
    let workouts =
        (0..4).map(|number| core.answer(Request::Workout { id: format!("w{number}") })).collect();
    let history = core.answer(Request::History { before: None, limit: 50 });
    let discarded = core.answer(Request::Discarded);
    (core.answer(Request::Home), days, workouts, history, discarded)
}

/// What a set of a planned day asks for, without its explanation.
type Asked =
    (fittin_api::wire::Role, fittin_api::wire::Reps, Option<(Weight, Weight, Option<Plates>)>);

/// What the first screen shows of the program, and the estimated max of the squat.
fn program_part(home: &Response) -> (Option<fittin_api::wire::RunView>, Weight) {
    let Response::Home(home) = home else { panic!("{home:?}") };
    assert_eq!(home.trends[0].exercise.id, "squat");
    (home.run.clone(), home.trends[0].e1rm)
}

/// The days without "last time" and the explanations.
fn plans(days: &[PlannedDay]) -> Vec<(String, bool, Vec<Vec<Asked>>)> {
    let asked = |set: &fittin_api::wire::PlannedSet| {
        let load = match &set.target {
            fittin_api::wire::Target::Load(load) => {
                Some((load.weight, load.exact, load.plates.clone()))
            }
            _ => None,
        };
        (set.role, set.reps, load)
    };
    let sets = |day: &PlannedDay| {
        day.slots.iter().map(|slot| slot.sets.iter().map(asked).collect()).collect()
    };
    days.iter().map(|day| (day.name.clone(), day.done, sets(day))).collect()
}

fn preview(core: &mut Core, workout: &str, changes: Vec<Change>) -> Vec<Difference> {
    match core.answer(Request::Preview { workout: workout.into(), changes }) {
        Response::Preview(differences) => differences,
        other => panic!("{other:?}"),
    }
}

fn squat_differences() -> Vec<Difference> {
    vec![
        Difference::Working { name: "Squat".into(), from: Some(kg(90.0)), to: Some(kg(85.0)) },
        Difference::Stage { name: "Squat".into(), from: "3x5+".into(), to: "4x3+".into() },
    ]
}

/// The work sets of the squat on its next day: how many, and their weight.
fn squat_work(core: &mut Core) -> (usize, fittin_api::wire::Target) {
    let planned = day(core, 0);
    let work: Vec<_> = planned.slots[0]
        .sets
        .iter()
        .filter(|set| set.role == fittin_api::wire::Role::Work)
        .collect();
    (work.len(), work[0].target.clone())
}

#[test]
fn a_preview_says_what_would_change_and_changes_nothing() {
    let mut core = core();
    a_week(&mut core);
    let before = everything(&mut core);
    assert_eq!(preview(&mut core, "w0", one_rep()), squat_differences());
    assert_eq!(preview(&mut core, "w0", one_rep()), squat_differences());
    assert_eq!(everything(&mut core), before);
    // A correction that changes nothing next shows nothing.
    let more = vec![Change::Record {
        set: "e1s6".into(),
        done: DoneSet { weight: Some(kg(85.0)), reps: 12, rpe: None },
    }];
    assert_eq!(preview(&mut core, "w0", more), []);
    assert_eq!(preview(&mut core, "w0", vec![Change::NoteWorkout { text: "good".into() }]), []);
    assert_eq!(preview(&mut core, "w0", vec![]), []);
    // A wrong change is refused as in a command.
    let wrong = vec![Change::Record {
        set: "e1s6".into(),
        done: DoneSet { weight: Some(kg(85.0)), reps: 1, rpe: Some(11.0) },
    }];
    refused(core.answer(Request::Preview { workout: "w0".into(), changes: wrong }));
    assert_eq!(everything(&mut core), before);
}

#[test]
fn a_correction_that_is_taken_changes_what_comes_next() {
    let mut core = core();
    a_week(&mut core);
    let home = home(&mut core);
    let (sets, target) = squat_work(&mut core);
    assert_eq!(sets, 3);
    let fittin_api::wire::Target::Load(load) = target else { panic!() };
    assert_eq!(load.weight, kg(90.0));

    let view = send(&mut core, "w0", "fix", one_rep());
    assert_eq!(view.entries[0].sets[5].done.unwrap().reps, 1);
    // Four sets of three at 85 kg, as the preview said; the place stays.
    let (sets, target) = squat_work(&mut core);
    assert_eq!(sets, 4);
    let fittin_api::wire::Target::Load(load) = target else { panic!() };
    assert_eq!(load.weight, kg(85.0));
    assert_eq!(home.run.unwrap().week, run(&mut core).week);
    assert_eq!(preview(&mut core, "w0", one_rep()), []);
}

#[test]
fn a_correction_keeping_the_loads_changes_only_the_workout() {
    let dir = TempDir::new("keeping");
    set_clock(START);
    let mut core = Core::open(dir.file("fittin.db"), clock).unwrap();
    a_week(&mut core);
    let (home_before, days_before, ..) = everything(&mut core);
    let keep =
        Request::CommandKeeping { workout: "w0".into(), id: "fix".into(), changes: one_rep() };
    let view = match core.answer(keep.clone()) {
        Response::Workout(view) => view,
        other => panic!("{other:?}"),
    };
    assert_eq!(view.entries[0].sets[5].done.unwrap().reps, 1);
    assert_eq!(view.undo.as_deref(), Some("fix"));
    let (home_after, days_after, ..) = everything(&mut core);
    // The program stays; the estimated max follows the corrected set: 85 kg for 5 is now
    // the best squat set, not 85 kg for 7.
    let (run_before, squat_before) = program_part(&home_before);
    assert_eq!(program_part(&home_after), (run_before.clone(), kg(99.167)));
    assert_eq!(squat_before, kg(104.833));
    // The days plan the same weights; "last time" shows the corrected set.
    assert_eq!(plans(&days_after), plans(&days_before));
    assert_ne!(days_after, days_before);
    // The squat is held at 90 kg: no longer as a step up from 85 kg after a good session,
    // which it was not, but as the working weight it is.
    let why = |days: &[PlannedDay]| match &days[0].slots[0].sets[3].target {
        fittin_api::wire::Target::Load(load) => load.why.clone(),
        other => panic!("{other:?}"),
    };
    assert_eq!(why(&days_before), Why::Step { last: kg(85.0), by: kg(5.0), heavier: true });
    assert_eq!(why(&days_after), Why::PercentOfWorking { share: 1.0, working: kg(90.0) });
    assert_eq!(preview(&mut core, "w0", one_rep()), []);

    // The loads are held by changes of the run, named after the command.
    let store = fittin_store::Store::open(dir.file("fittin.db")).unwrap();
    let ids = |store: &fittin_store::Store| -> Vec<String> {
        store.run_timeline("r").unwrap().events().iter().map(|timed| timed.id.clone()).collect()
    };
    assert_eq!(ids(&store), ["w0", "w1", "w2", "w3", "fix-keep-0", "fix-keep-1"]);
    // Sent again: nothing more.
    let again = match core.answer(keep) {
        Response::Workout(again) => again,
        other => panic!("{other:?}"),
    };
    assert_eq!(again, view);
    assert_eq!(ids(&store), ["w0", "w1", "w2", "w3", "fix-keep-0", "fix-keep-1"]);
    let (home_again, days_again, ..) = everything(&mut core);
    assert_eq!(
        (program_part(&home_again).0, plans(&days_again)),
        (run_before, plans(&days_before))
    );
    // Undone, the set is as it was, and the loads stay where they were kept.
    let undone = send(&mut core, "w0", "undo", vec![Change::Undo { command: "fix".into() }]);
    assert_eq!(undone.entries[0].sets[5].done.unwrap().reps, 7);
    let (sets, _) = squat_work(&mut core);
    assert_eq!(sets, 3);
}

#[test]
fn a_workout_taken_out_of_the_past_moves_the_place_unless_it_is_kept() {
    let mut core = core();
    a_week(&mut core);
    let before = run(&mut core);
    assert_eq!((before.week, before.days.iter().filter(|day| day.done).count()), (1, 0));
    let found = preview(&mut core, "w0", vec![Change::Discard]);
    let place = |week, done_days: &[u32]| PlaceView {
        round: 0,
        block: 0,
        week,
        done_days: done_days.to_vec(),
        finished: false,
    };
    assert_eq!(found[0], Difference::Place { from: place(1, &[]), to: place(0, &[1, 2, 3]) });
    assert!(
        found.contains(&Difference::Working {
            name: "Squat".into(),
            from: Some(kg(90.0)),
            to: Some(kg(85.0))
        }),
        "{found:?}"
    );

    let keep = Request::CommandKeeping {
        workout: "w0".into(),
        id: "away".into(),
        changes: vec![Change::Discard],
    };
    let Response::Workout(view) = core.answer(keep) else { panic!() };
    assert_eq!(view.status, Status::Discarded);
    assert_eq!(run(&mut core), before);
    // The squat goes on at 90 kg.
    let fittin_api::wire::Target::Load(load) = squat_work(&mut core).1 else { panic!() };
    assert_eq!(load.weight, kg(90.0));

    // Taken without keeping, on another core: the squat day is to do again.
    let mut core = common::core();
    a_week(&mut core);
    send(&mut core, "w0", "away", vec![Change::Discard]);
    let now = run(&mut core);
    assert_eq!((now.week, now.next_day), (0, Some(0)));
}

#[test]
fn a_workout_without_a_program_has_nothing_to_preview_or_keep() {
    let mut core = core();
    start_run(&mut core, "r", GZCLP, Some(100.0));
    start_workout(&mut core, "own", None);
    let add = Change::AddEntry {
        entry: "x".into(),
        after: None,
        exercise: fittin_api::wire::ExerciseName { id: "squat".into(), name: "Squat".into() },
    };
    send(&mut core, "own", "c1", vec![add, Change::Finish]);
    assert_eq!(preview(&mut core, "own", vec![Change::Discard]), []);
    let before = run(&mut core);
    let keep = Request::CommandKeeping {
        workout: "own".into(),
        id: "c2".into(),
        changes: vec![Change::NoteWorkout { text: "light".into() }],
    };
    let Response::Workout(view) = core.answer(keep) else { panic!() };
    assert_eq!((view.note.as_str(), view.undo.as_deref()), ("light", Some("c2")));
    assert_eq!(run(&mut core), before);
    // An open workout of the program does not count yet: nothing to show either.
    start_workout(&mut core, "open", Some(0));
    assert_eq!(
        preview(
            &mut core,
            "open",
            vec![Change::Record {
                set: "e1s4".into(),
                done: DoneSet { weight: Some(kg(200.0)), reps: 1, rpe: None }
            }]
        ),
        []
    );
}

#[test]
fn a_preview_names_the_weights_the_next_workout_asks_for() {
    let mut core = core();
    start_with(&mut core, "r", GZCLP, &[("squat", 114.5)]);
    let first = train(&mut core, "w0", 0);
    // 85% of 114.5 kg is 97.325 kg, and 102.325 kg after a good day.
    let working = |name: &str, from, to| Difference::Working {
        name: name.into(),
        from: Some(kg(from)),
        to: Some(kg(to)),
    };
    let found = preview(&mut core, "w0", one_rep());
    assert_eq!(found[0], working("Squat", 102.5, 97.5));
    assert_eq!(found.len(), 2, "{found:?}");

    // The row was done with 40 kg and goes on with 42.5 kg.
    let row = |weight: f64| -> Vec<Change> {
        let sets = first.entries[1].sets.iter().filter(|set| set.done.is_some());
        let done = DoneSet { weight: Some(kg(weight)), reps: 10, rpe: None };
        sets.map(|set| Change::Record { set: set.id.clone(), done }).collect()
    };
    assert_eq!(preview(&mut core, "w0", row(50.0)), [working("Barbell Row", 42.5, 52.5)]);
    // From 40.5 kg it would be 43 kg: the same plates.
    assert_eq!(preview(&mut core, "w0", row(40.5)), []);
}
