//! `fittin_session`: a record and a workout are stored and sent as JSON and read back
//! the same (design D1 of openspec/changes/fittin-2-0).

mod common;

use common::*;
use fittin_core::Rack;
use fittin_engine::run::{self, Checkpoint, Performed, plan_day};
use fittin_plan::program::{AtEnd, Lift, MaxKind, MaxSource, Role, Text};
use fittin_session::{Change, On, Record, Start, from_day};
use serde::Serialize;
use serde::de::DeserializeOwned;

fn round_trip<T: Serialize + DeserializeOwned + PartialEq + std::fmt::Debug>(value: &T) {
    let text = serde_json::to_string(value).unwrap();
    let read: T = serde_json::from_str(&text).unwrap();
    assert_eq!(read, *value, "{text}");
    // As the store keeps it, a value of its own.
    let read: T = serde_json::from_value(serde_json::to_value(value).unwrap()).unwrap();
    assert_eq!(read, *value);
}

/// One of each change, with every optional part filled in and left out.
fn every_change() -> Vec<Change> {
    let done = Performed { weight: Some(kg(102.5)), reps: 5, rpe: Some(rpe(8.5)) };
    let bodyweight = Performed { weight: None, reps: 12, rpe: None };
    vec![
        complete("e1s2", done),
        complete("e1s3", bodyweight),
        Change::Clear { set: "e1s3".into() },
        Change::Aim { set: "e1s4".into(), weight: Some(kg(97.5)), reps: Some(4) },
        Change::Aim { set: "e1s4".into(), weight: None, reps: None },
        Change::AddSet {
            entry: "e1".into(),
            set: "a".into(),
            after: Some("e1s4".into()),
            role: Role::Warmup,
            weight: Some(kg(20.0)),
            reps: Some(10),
        },
        Change::AddSet {
            entry: "e1".into(),
            set: "b".into(),
            after: None,
            role: Role::Work,
            weight: None,
            reps: None,
        },
        Change::RemoveSet { set: "b".into() },
        Change::AddEntry { entry: "x".into(), after: Some("e3".into()), exercise: exercise("dip") },
        Change::AddEntry { entry: "y".into(), after: None, exercise: exercise("plank") },
        Change::RemoveEntry { entry: "y".into() },
        Change::Move { entry: "x".into(), after: None },
        Change::Move { entry: "x".into(), after: Some("e1".into()) },
        Change::Swap { entry: "e2".into(), exercise: exercise("dumbbell-press"), rest: "r".into() },
        Change::Superset { entries: vec!["e1".into(), "x".into()], label: Some("B".into()) },
        Change::Superset { entries: vec!["e3".into()], label: None },
        Change::Skip { entry: "e3".into(), skipped: true },
        Change::Note { on: On::Workout, text: "good day".into() },
        Change::Note { on: On::Entry("e1".into()), text: "knees".into() },
        Change::Note { on: On::Set("e1s2".into()), text: "深蹲 \"slow\"\n".into() },
        Change::StartedAt { at: -1 },
        Change::Finish,
        Change::Reopen,
        Change::Discard,
        Change::Restore,
        Change::Undo { command: "c3".into() },
        Change::SkipSet { set: "e1s4".into(), skipped: true },
        Change::SkipSet { set: "e1s4".into(), skipped: false },
        Change::Role { set: "a".into(), role: Role::Work },
        Change::Rest { entry: "e1".into(), seconds: Some(150) },
        Change::Rest { entry: "e1".into(), seconds: None },
    ]
}

#[test]
fn a_record_with_every_change_reads_back_the_same() {
    let start = three();
    let mut record = Record::new("w", start.clone());
    for (number, change) in every_change().into_iter().enumerate() {
        record.push(command(&format!("c{number}"), number as i64 * 1_000, vec![change]));
    }
    record.push(command("all", i64::MAX, every_change()));
    record.push(command("none", i64::MIN, vec![]));
    round_trip(&record);
    round_trip(&start);
    for command in &record.commands {
        round_trip(command);
        round_trip(&command.changes);
    }
    // What it amounts to as well.
    let workout = record.workout();
    assert_eq!(workout.entries.len(), 4);
    round_trip(&workout);
}

#[test]
fn a_workout_with_everything_that_can_happen_to_it_reads_back_the_same() {
    let start = three();
    let replay = each(
        &start,
        vec![
            complete("e1s2", Performed { weight: Some(kg(100.0)), reps: 5, rpe: Some(rpe(9.0)) }),
            complete("e2s1", did(80.0, 1)),
            Change::Swap {
                entry: "e2".into(),
                exercise: exercise("dumbbell-press"),
                rest: "r".into(),
            },
            Change::Note { on: On::Set("e1s2".into()), text: "x".into() },
            Change::Note { on: On::Entry("r".into()), text: "y".into() },
            Change::Note { on: On::Workout, text: "z".into() },
            Change::Superset { entries: vec!["e3".into()], label: Some("".into()) },
            Change::Skip { entry: "e3".into(), skipped: true },
            Change::SkipSet { set: "e3s2".into(), skipped: true },
            Change::RemoveSet { set: "e1s3".into() },
            Change::RemoveSet { set: "e1s4".into() },
            Change::Finish,
            Change::Discard,
        ],
    );
    let workout = replay.workout;
    assert_eq!(workout.entries.len(), 4);
    assert_eq!(workout.entries[0].removed.len(), 2);
    // A removed set is kept as this, with its place unless it was the last.
    let stored: Vec<String> = workout.entries[0]
        .removed
        .iter()
        .map(|removed| serde_json::to_string(removed).unwrap())
        .collect();
    assert_eq!(
        stored,
        [
            r#"{"id":"e1s3","role":"work","planned":{"weight":{"value":100.0,"unit":"kg"},"reps":{"fixed":5},"optional":false},"before":"e1s4"}"#,
            r#"{"id":"e1s4","role":"work","planned":{"weight":{"value":100.0,"unit":"kg"},"reps":{"fixed":5},"optional":false}}"#,
        ]
    );
    let entry = serde_json::to_string(&workout.entries[2]).unwrap();
    assert!(!entry.contains("removed"), "{entry}");
    assert_eq!(workout.entry("e3").unwrap().superset.as_deref(), Some(""));
    // A skipped set says so; a set that is not skipped says nothing about it.
    let (_, skipped) = workout.set("e3s2").unwrap();
    assert!(serde_json::to_string(skipped).unwrap().ends_with(r#","skipped":true}"#));
    let (_, open) = workout.set("e3s1").unwrap();
    assert!(!serde_json::to_string(open).unwrap().contains("skipped"));
    round_trip(&workout);
    // And one with nothing at all.
    round_trip(&untouched(&Start::default()));
}

#[test]
fn a_start_from_a_day_of_a_program_reads_back_the_same() {
    let lifts = vec![Lift {
        id: "deadlift".into(),
        name: Text::plain("deadlift"),
        max: MaxSource::Own(MaxKind::OneRepMax),
    }];
    let mut row = slot("row", None, None, "3x8-12 60kg");
    row.superset = Some("A".into());
    row.rest_seconds = Some(90);
    row.note = Text::plain("squeeze");
    let day = vec![
        slot("deadlift", Some("deadlift"), None, "wu 1x5 50%, 1x1 @8, 3x3 -10%, 1x5+ 70%"),
        row,
        slot("plank", None, None, "<=3x30s @8"),
        slot("press", None, Some("missing"), "3x5 w"),
    ];
    let program = program(lifts, vec![], vec![block(vec![week(vec![day])])], AtEnd::Finish);
    let checkpoint = Checkpoint {
        maxes: [("deadlift".to_string(), kg(232.5))].into_iter().collect(),
        ..Checkpoint::default()
    };
    let state = run::start(&program, &checkpoint);
    let plan = plan_day(&program, &state, day_at(0, 0, 0), &Rack::standard_kg()).unwrap();
    let start = from_day(&program, &plan, "run-1", 1_734_567_890_123);
    assert_eq!(start.entries.len(), 4);
    let record = Record::new("w", start.clone());
    round_trip(&start);
    round_trip(&record);
    let text = serde_json::to_string(&record).unwrap();
    let read: Record = serde_json::from_str(&text).unwrap();
    assert_eq!(read.workout(), record.workout());
}

/// The store keeps a start and the changes of each command as this JSON, so it must
/// not change by accident.
#[test]
fn the_stored_form_of_changes_and_of_a_start_stays_the_same() {
    let changes = every_change();
    let stored = |at: usize| serde_json::to_string(&changes[at]).unwrap();
    let expected = [
        (
            0,
            r#"{"record":{"set":"e1s2","done":{"weight":{"value":102.5,"unit":"kg"},"reps":5,"rpe":8.5}}}"#,
        ),
        (1, r#"{"record":{"set":"e1s3","done":{"weight":null,"reps":12,"rpe":null}}}"#),
        (4, r#"{"aim":{"set":"e1s4","weight":null,"reps":null}}"#),
        (
            5,
            r#"{"add_set":{"entry":"e1","set":"a","after":"e1s4","role":"warmup","weight":{"value":20.0,"unit":"kg"},"reps":10}}"#,
        ),
        (
            8,
            r#"{"add_entry":{"entry":"x","after":"e3","exercise":{"id":"dip","name":{"text":"dip"}}}}"#,
        ),
        (11, r#"{"move":{"entry":"x","after":null}}"#),
        (
            13,
            r#"{"swap":{"entry":"e2","exercise":{"id":"dumbbell-press","name":{"text":"dumbbell-press"}},"rest":"r"}}"#,
        ),
        (15, r#"{"superset":{"entries":["e3"],"label":null}}"#),
        (16, r#"{"skip":{"entry":"e3","skipped":true}}"#),
        (17, r#"{"note":{"on":"workout","text":"good day"}}"#),
        (18, r#"{"note":{"on":{"entry":"e1"},"text":"knees"}}"#),
        (20, r#"{"started_at":{"at":-1}}"#),
        (21, r#""finish""#),
        (25, r#"{"undo":{"command":"c3"}}"#),
        (26, r#"{"skip_set":{"set":"e1s4","skipped":true}}"#),
    ];
    for (at, json) in expected {
        assert_eq!(stored(at), json);
    }
    let empty = Record::new("w", Start::default());
    assert_eq!(serde_json::to_string(&empty).unwrap(), r#"{"id":"w","start":{"at":0}}"#);
    let back_off = &three().entries[1].sets[1];
    assert_eq!(
        serde_json::to_string(back_off).unwrap(),
        r#"{"id":"e2s2","role":"work","planned":{"weight":{"value":72.5,"unit":"kg"},"reps":{"fixed":3},"optional":false},"back_off":90.0,"aim":{"weight":{"value":72.5,"unit":"kg"},"reps":3}}"#
    );
    // What is left out reads back as nothing.
    let start: Start = serde_json::from_str(r#"{"at":5}"#).unwrap();
    assert_eq!(start, Start { at: 5, ..Start::default() });
    let there = Start { at: 5, gym: Some("gym:1".into()), ..Start::default() };
    assert_eq!(serde_json::to_string(&there).unwrap(), r#"{"at":5,"gym":"gym:1"}"#);
    let set: fittin_session::Set = serde_json::from_str(r#"{"id":"s","role":"work"}"#).unwrap();
    assert_eq!(set.aim, fittin_session::Aim::default());
    assert_eq!((set.planned, set.done, set.done_at, set.note.as_str()), (None, None, None, ""));
    assert!(!set.skipped);
}

#[test]
fn a_change_that_is_not_one_is_not_read() {
    for text in [
        r#"{"record":{"set":"e1s2"}}"#,
        r#"{"jump":{}}"#,
        r#""undo""#,
        r#"{"record":{"set":"e1s2","done":{"weight":{"value":-1.0,"unit":"kg"},"reps":5,"rpe":null}}}"#,
    ] {
        assert!(serde_json::from_str::<Change>(text).is_err(), "{text}");
    }
}
