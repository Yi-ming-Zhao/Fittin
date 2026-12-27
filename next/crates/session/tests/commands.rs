//! `fittin_session`: a workout as its start and a list of commands that only grows; a
//! command applied once, taken back whole, and brought back (design D1 of
//! openspec/changes/fittin-2-0; spec `workout-session`).

mod common;

use common::*;
use fittin_core::Weight;
use fittin_session::{Change, Ignored, On, Record, Replay, Start, Status, Why, Workout};

fn aim(set: &str, weight: f64) -> Change {
    Change::Aim { set: set.into(), weight: Some(kg(weight)), reps: Some(3) }
}

fn aimed(workout: &Workout, set: &str) -> Option<Weight> {
    workout.set(set).unwrap().1.aim.weight
}

fn done(workout: &Workout) -> Vec<&str> {
    let sets = workout.entries.iter().flat_map(|entry| &entry.sets);
    sets.filter(|set| set.done.is_some()).map(|set| set.id.as_str()).collect()
}

/// Scenario "Double tap on complete": one set is completed, and it can be undone.
#[test]
fn double_tap_on_complete_completes_one_set_once_and_it_can_be_undone() {
    let mut record = Record::new("w", three());
    let tap = command("tap", 5_000, vec![complete("e1s2", did(100.0, 5))]);
    assert!(record.push(tap.clone()));
    // The second tap, even with another time, is the same command.
    assert!(!record.push(command("tap", 6_000, vec![complete("e1s3", did(100.0, 5))])));
    assert!(!record.push(tap.clone()));
    assert_eq!(record.commands, vec![tap]);
    let workout = record.workout();
    assert_eq!(done(&workout), ["e1s2"]);
    assert_eq!(workout.set("e1s2").unwrap().1.done_at, Some(5_000));
    assert_eq!(workout.undo.as_deref(), Some("tap"));

    assert!(record.push(command("u", 7_000, vec![undo("tap")])));
    assert!(!record.push(command("u", 7_000, vec![undo("tap")])));
    let replay = record.replay();
    assert_eq!(replay.ignored, vec![]);
    assert_eq!(replay.workout.entries, three().entries);
    assert_eq!(replay.workout.undo, None);
}

#[test]
fn a_command_is_applied_whole_and_taken_back_whole() {
    // Complete the top set heavier than planned and move its back-offs with it.
    let start = three();
    let heavier = vec![complete("e2s1", did(85.0, 1)), aim("e2s2", 77.5), aim("e2s3", 77.5)];
    let record = record_of(&start, vec![vec![aim("e1s2", 105.0)], heavier]);
    let replay = record.replay();
    assert_eq!(replay.ignored, vec![]);
    let workout = &replay.workout;
    assert_eq!(done(workout), ["e2s1"]);
    assert_eq!(aimed(workout, "e2s2"), Some(kg(77.5)));
    assert_eq!(aimed(workout, "e2s3"), Some(kg(77.5)));
    assert_eq!(workout.undo.as_deref(), Some("c1"));

    let mut undone = record.clone();
    undone.push(command("u", 30_000, vec![undo("c1")]));
    let workout = undone.workout();
    assert_eq!(done(&workout), Vec::<&str>::new());
    assert_eq!(aimed(&workout, "e2s2"), Some(kg(72.5)));
    assert_eq!(aimed(&workout, "e2s3"), Some(kg(72.5)));
    // The command before it stays.
    assert_eq!(aimed(&workout, "e1s2"), Some(kg(105.0)));
    assert_eq!(workout.undo.as_deref(), Some("c0"));
    // As if it had never been there.
    let without = record_of(&start, vec![vec![aim("e1s2", 105.0)]]).workout();
    assert_eq!(workout, without);
}

/// A command is a batch, but not all or nothing: a change that does not fit is left out
/// and the others apply (decided 2026-12-20).
#[test]
fn a_change_of_a_command_that_does_not_fit_leaves_the_others_to_apply() {
    let replay = play(
        &three(),
        vec![vec![aim("e2s2", 77.5), complete("nope", did(85.0, 1)), aim("e2s3", 77.5)]],
    );
    assert_eq!(
        replay.ignored,
        vec![Ignored { command: "c0".into(), change: 1, why: Why::NoSuchSet }]
    );
    assert_eq!(aimed(&replay.workout, "e2s2"), Some(kg(77.5)));
    assert_eq!(aimed(&replay.workout, "e2s3"), Some(kg(77.5)));
}

#[test]
fn undo_goes_back_one_command_at_a_time_and_an_undo_can_be_undone() {
    let start = three();
    let mut record = record_of(
        &start,
        vec![vec![aim("e1s2", 101.0)], vec![aim("e1s2", 102.0)], vec![aim("e1s2", 103.0)]],
    );
    let mut seen = vec![];
    let mut tap = |record: &mut Record, target: &str| {
        let id = format!("u{}", record.commands.len());
        assert!(record.push(command(&id, 0, vec![undo(target)])));
        let workout = record.workout();
        seen.push((aimed(&workout, "e1s2").map(Weight::value), workout.undo.clone()));
        id
    };
    let before = record.workout();
    assert_eq!(before.undo.as_deref(), Some("c2"));
    // What the undo button does: take back what `undo` names.
    tap(&mut record, "c2");
    tap(&mut record, "c1");
    let back_to_c0 = record.workout();
    let third = tap(&mut record, "c0");
    // Undo of the last undo: c0 is back.
    tap(&mut record, &third);
    assert_eq!(record.workout(), back_to_c0);
    // Undo of that undo: c0 is taken back again.
    let fifth = format!("u{}", record.commands.len() - 1);
    tap(&mut record, &fifth);
    assert_eq!(
        seen,
        [
            (Some(102.0), Some("c1".to_string())),
            (Some(101.0), Some("c0".to_string())),
            (Some(100.0), None),
            (Some(101.0), Some("c0".to_string())),
            (Some(100.0), None),
        ]
    );
    assert_eq!(record.replay().ignored, vec![]);
}

#[test]
fn undoing_the_undo_of_a_command_in_the_middle_brings_it_back_where_it_was() {
    let start = three();
    let commands =
        vec![vec![aim("e1s2", 101.0)], vec![aim("e1s3", 102.0)], vec![aim("e1s4", 103.0)]];
    let all = record_of(&start, commands.clone()).workout();
    let mut record = record_of(&start, commands);
    record.push(command("u1", 0, vec![undo("c1")]));
    let workout = record.workout();
    assert_eq!(aimed(&workout, "e1s3"), Some(kg(100.0)));
    assert_eq!(aimed(&workout, "e1s4"), Some(kg(103.0)));
    // The last command that counts is still c2.
    assert_eq!(workout.undo.as_deref(), Some("c2"));
    record.push(command("u2", 0, vec![undo("u1")]));
    assert_eq!(record.workout(), all);
}

#[test]
fn an_undo_of_a_command_that_is_not_before_it_does_nothing() {
    let start = three();
    let mut record = record_of(&start, vec![vec![aim("e1s2", 101.0)]]);
    record.push(command("u", 0, vec![undo("u"), undo("later"), undo("nope")]));
    record.push(command("later", 0, vec![aim("e1s3", 102.0)]));
    let replay = record.replay();
    let expected = ["u", "u", "u"].map(|command| (command.to_string(), Why::NoSuchCommand));
    let found: Vec<(String, Why)> =
        replay.ignored.iter().map(|ignored| (ignored.command.clone(), ignored.why)).collect();
    assert_eq!(found, expected);
    assert_eq!(replay.ignored.iter().map(|ignored| ignored.change).collect::<Vec<_>>(), [0, 1, 2]);
    assert_eq!(aimed(&replay.workout, "e1s2"), Some(kg(101.0)));
    assert_eq!(aimed(&replay.workout, "e1s3"), Some(kg(102.0)));
    assert_eq!(replay.workout.undo.as_deref(), Some("later"));

    // An undo is never what the undo button takes back, even when it did nothing.
    let mut record = record_of(&start, vec![vec![aim("e1s2", 101.0)]]);
    record.push(command("u", 0, vec![undo("nope")]));
    assert_eq!(record.workout().undo.as_deref(), Some("c0"));
    // Nor is a command with an undo among other changes.
    record.push(command("both", 0, vec![aim("e1s3", 102.0), undo("nope")]));
    let workout = record.workout();
    assert_eq!(aimed(&workout, "e1s3"), Some(kg(102.0)));
    assert_eq!(workout.undo.as_deref(), Some("c0"));
}

#[test]
fn two_undos_of_one_command_take_it_back_once_and_both_must_be_undone_to_bring_it_back() {
    let start = three();
    let mut record = record_of(&start, vec![vec![aim("e1s2", 101.0)], vec![aim("e1s3", 102.0)]]);
    record.push(command("u1", 0, vec![undo("c1")]));
    record.push(command("u2", 0, vec![undo("c1")]));
    let replay = record.replay();
    assert_eq!(replay.ignored, vec![]);
    assert_eq!(aimed(&replay.workout, "e1s3"), Some(kg(100.0)));
    assert_eq!(replay.workout.undo.as_deref(), Some("c0"));
    record.push(command("u3", 0, vec![undo("u2")]));
    assert_eq!(aimed(&record.workout(), "e1s3"), Some(kg(100.0)));
    record.push(command("u4", 0, vec![undo("u1")]));
    assert_eq!(aimed(&record.workout(), "e1s3"), Some(kg(102.0)));
    assert_eq!(record.workout().undo.as_deref(), Some("c1"));
}

#[test]
fn an_undo_in_the_middle_leaves_the_later_changes_that_need_it_with_nothing_to_do() {
    let start = three();
    let add_set = |set: &str, after: Option<&str>| Change::AddSet {
        entry: "x".into(),
        set: set.into(),
        after: after.map(Into::into),
        role: fittin_plan::program::Role::Work,
        weight: None,
        reps: Some(10),
    };
    let mut record = record_of(
        &start,
        vec![
            vec![Change::AddEntry {
                entry: "x".into(),
                after: Some("e3".into()),
                exercise: exercise("dip"),
            }],
            vec![add_set("x1", None), add_set("x2", Some("x1"))],
            vec![
                complete("x1", did(10.0, 10)),
                Change::Note { on: On::Set("x1".into()), text: "easy".into() },
            ],
            vec![Change::Superset {
                entries: vec!["x".into(), "e3".into()],
                label: Some("B".into()),
            }],
            vec![Change::Swap {
                entry: "x".into(),
                exercise: exercise("ring-dip"),
                rest: "y".into(),
            }],
            vec![aim("e1s2", 105.0)],
        ],
    );
    let full = record.workout();
    assert_eq!(entry_ids(&full), ["e1", "e2", "e3", "x", "y"]);
    assert_eq!(set_ids(&full, "y"), ["x2"]);
    record.push(command("u", 0, vec![undo("c0")]));
    let replay = record.replay();
    let found: Vec<(&str, usize, Why)> = replay
        .ignored
        .iter()
        .map(|ignored| (ignored.command.as_str(), ignored.change, ignored.why))
        .collect();
    assert_eq!(
        found,
        [
            ("c1", 0, Why::NoSuchEntry),
            ("c1", 1, Why::NoSuchEntry),
            ("c2", 0, Why::NoSuchSet),
            ("c2", 1, Why::NoSuchSet),
            ("c3", 0, Why::NoSuchEntry),
            ("c4", 0, Why::NoSuchEntry),
        ]
    );
    // What did not need the new exercise is still there.
    assert_eq!(entry_ids(&replay.workout), ["e1", "e2", "e3"]);
    assert_eq!(aimed(&replay.workout, "e1s2"), Some(kg(105.0)));
    assert_eq!(replay.workout.entry("e3").unwrap().superset, None);
    assert_eq!(replay.workout.undo.as_deref(), Some("c5"));
    // And all of it is back with the undo undone.
    record.push(command("uu", 0, vec![undo("u")]));
    assert_eq!(record.workout(), full);
}

/// The undo button never takes back a command that did nothing.
#[test]
fn undo_passes_over_commands_that_did_nothing() {
    let start = three();
    // Finished twice: the second did nothing, so the first is what undo takes back.
    let mut record = record_of(&start, vec![vec![Change::Finish], vec![Change::Finish]]);
    let replay = record.replay();
    assert_eq!(whys(&replay), [Why::AlreadyFinished]);
    assert_eq!(replay.workout.undo.as_deref(), Some("c0"));
    // Without c0 the second finish is the one that finishes, and undo takes it back next.
    record.push(command("u", 0, vec![undo("c0")]));
    let workout = record.workout();
    assert_eq!((workout.status(), workout.finished_at), (Status::Finished, Some(20_000)));
    assert_eq!(workout.undo.as_deref(), Some("c1"));
    record.push(command("v", 0, vec![undo("c1")]));
    let workout = record.workout();
    assert_eq!((workout.status(), workout.undo), (Status::Open, None));

    // A command without changes, one whose every change was ignored, and one that did
    // one thing of two.
    let mut record = record_of(&start, vec![vec![aim("e1s2", 101.0)]]);
    record.push(command("empty", 0, vec![]));
    record.push(command("nothing", 0, vec![complete("nope", did(1.0, 1)), Change::Reopen]));
    assert_eq!(record.workout().undo.as_deref(), Some("c0"));
    record.push(command("half", 0, vec![complete("nope", did(1.0, 1)), aim("e1s3", 102.0)]));
    assert_eq!(record.workout().undo.as_deref(), Some("half"));
    // Whether a command did something is decided anew with each replay: once c0 is
    // taken back, a command that needed it has done nothing.
    let mut record = record_of(
        &start,
        vec![
            vec![Change::AddEntry { entry: "x".into(), after: None, exercise: exercise("dip") }],
            vec![Change::Skip { entry: "x".into(), skipped: true }],
        ],
    );
    assert_eq!(record.workout().undo.as_deref(), Some("c1"));
    record.push(command("u", 0, vec![undo("c0")]));
    assert_eq!(record.workout().undo, None);
}

/// Scenario "Process killed": the next start shows the workout with the last action.
#[test]
fn process_killed_after_any_command_the_next_start_shows_it_applied() {
    let start = three();
    let commands = vec![
        command("a", 1, vec![complete("e1s1", did(60.0, 5))]),
        command("b", 2, vec![aim("e1s2", 102.5)]),
        command("a", 3, vec![complete("e1s1", did(70.0, 5))]),
        command(
            "c",
            4,
            vec![Change::Swap {
                entry: "e3".into(),
                exercise: exercise("hammer-curl"),
                rest: "r".into(),
            }],
        ),
        command("d", 5, vec![undo("b")]),
        command("e", 6, vec![Change::Finish]),
        command("f", 7, vec![undo("d")]),
        command("g", 8, vec![Change::Discard]),
    ];
    let mut record = Record::new("w", start.clone());
    let mut shown: Vec<(usize, Workout)> = vec![(0, record.workout())];
    for command in commands {
        record.push(command);
        let on_screen = record.workout();
        // Saved after every command, then killed: what was saved is all there is.
        let saved = serde_json::to_string(&record).unwrap();
        let read: Record = serde_json::from_str(&saved).unwrap();
        assert_eq!(read, record);
        assert_eq!(read.workout(), on_screen);
        shown.push((read.commands.len(), on_screen));
    }
    assert_eq!(record.commands.len(), 7);
    // Later commands never change what an earlier point of the record shows.
    for (count, workout) in &shown {
        let prefix = Record { commands: record.commands[..*count].to_vec(), ..record.clone() };
        assert_eq!(prefix.workout(), *workout, "after {count} commands");
    }
    let step = |at: usize| &shown[at].1;
    assert_eq!(step(1).set("e1s1").unwrap().1.done, Some(did(60.0, 5)));
    assert_eq!(aimed(step(2), "e1s2"), Some(kg(102.5)));
    // The repeated "a" changed nothing.
    assert_eq!(step(3), step(2));
    assert_eq!(step(4).entry("e3").unwrap().exercise.id, "hammer-curl");
    assert_eq!(aimed(step(5), "e1s2"), Some(kg(100.0)));
    assert_eq!(step(6).status(), Status::Finished);
    assert_eq!(aimed(step(7), "e1s2"), Some(kg(102.5)));
    let last = step(8);
    assert_eq!(last.status(), Status::Discarded);
    assert_eq!((last.finished_at, last.discarded_at), (Some(6), Some(8)));
    assert_eq!(last.set("e1s1").unwrap().1.done, Some(did(60.0, 5)));
    assert_eq!(aimed(last, "e1s2"), Some(kg(102.5)));
    assert_eq!(last.entry("e3").unwrap().exercise.id, "hammer-curl");
}

/// Scenario "Discard": a discarded workout keeps everything and can be restored.
#[test]
fn discard_keeps_the_workout_to_be_restored_by_restore_or_by_undo() {
    let start = three();
    let record = record_of(
        &start,
        vec![
            vec![complete("e1s2", did(100.0, 5))],
            vec![Change::Note { on: On::Workout, text: "good".into() }],
        ],
    );
    let open = record.workout();
    let mut discarded = record.clone();
    discarded.push(command("discard", 99, vec![Change::Discard]));
    let workout = discarded.workout();
    assert_eq!(workout.status(), Status::Discarded);
    assert_eq!(workout.discarded_at, Some(99));
    assert_eq!(
        (workout.entries.clone(), workout.note.clone()),
        (open.entries.clone(), open.note.clone())
    );
    assert_eq!(workout.undo.as_deref(), Some("discard"));
    // The record keeps every command.
    assert_eq!(discarded.commands.len(), 3);

    let mut restored = discarded.clone();
    restored.push(command("restore", 100, vec![Change::Restore]));
    assert_eq!(Workout { undo: open.undo.clone(), ..restored.workout() }, open);
    let mut undone = discarded.clone();
    undone.push(command("undo", 100, vec![undo("discard")]));
    assert_eq!(undone.workout(), open);
}

/// An undo takes a command back wherever the workout is, and the workout stays discarded
/// (decided 2026-12-20).
#[test]
fn an_undo_takes_a_command_back_also_while_the_workout_is_discarded() {
    let start = three();
    let mut record =
        record_of(&start, vec![vec![complete("e1s2", did(100.0, 5))], vec![Change::Discard]]);
    record.push(command("u", 0, vec![undo("c0")]));
    let replay = record.replay();
    assert_eq!(replay.ignored, vec![]);
    assert_eq!(replay.workout.status(), Status::Discarded);
    assert_eq!(done(&replay.workout), Vec::<&str>::new());
    assert_eq!(replay.workout.undo.as_deref(), Some("c1"));
    // An undo that names no earlier command is ignored there too, as anywhere.
    record.push(command("v", 0, vec![undo("later")]));
    assert_eq!(whys(&record.replay()), [Why::NoSuchCommand]);
}

#[test]
fn a_replay_depends_on_the_record_only() {
    let record = record_of(
        &three(),
        vec![
            vec![complete("e1s2", did(100.0, 5))],
            vec![Change::Swap {
                entry: "e1".into(),
                exercise: exercise("leg-press"),
                rest: "r".into(),
            }],
            vec![undo("c0"), complete("nope", did(1.0, 1))],
            vec![Change::Finish],
        ],
    );
    let first = record.replay();
    assert_eq!(record.replay(), first);
    assert_eq!(record.clone().replay(), first);
    assert_eq!(record.workout(), first.workout);
    assert_eq!(first.workout.id, "w");
    assert_eq!(first.workout.source, three().source);
    assert_eq!(first.workout.started_at, 1_000);
}

#[test]
fn a_free_workout_starts_empty() {
    let record = Record::new("free", Start { at: 7, ..Start::default() });
    let replay = record.replay();
    assert_eq!(
        replay,
        Replay {
            workout: Workout {
                id: "free".into(),
                started_at: 7,
                finished_at: None,
                discarded_at: None,
                source: None,
                title: String::new(),
                entries: vec![],
                note: String::new(),
                undo: None,
            },
            ignored: vec![],
        }
    );
    assert_eq!(replay.workout.status(), Status::Open);
}
