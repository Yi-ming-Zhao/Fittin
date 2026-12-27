//! `fittin_session`: what each change does to a workout, and each way it does nothing
//! (design D1 of openspec/changes/fittin-2-0).

mod common;

use common::*;
use fittin_engine::run::Performed;
use fittin_plan::program::{Reps, Role, Text};
use fittin_session::{
    Aim, Change, Dropped, Ignored, MAX_ENTRIES, MAX_LABEL, MAX_NOTE, MAX_SETS, MAX_SETUP, Observed,
    On, Outcome, Record, Removed, Status, Why, Workout,
};

fn add_set(entry: &str, set: &str, after: Option<&str>) -> Change {
    Change::AddSet {
        entry: entry.into(),
        set: set.into(),
        after: after.map(Into::into),
        role: Role::Work,
        weight: Some(kg(20.0)),
        reps: Some(8),
    }
}

fn add_entry(entry: &str, after: Option<&str>) -> Change {
    Change::AddEntry {
        entry: entry.into(),
        after: after.map(Into::into),
        exercise: exercise("dip"),
    }
}

fn move_entry(entry: &str, after: Option<&str>) -> Change {
    Change::Move { entry: entry.into(), after: after.map(Into::into) }
}

fn superset(entries: &[&str], label: Option<&str>) -> Change {
    Change::Superset {
        entries: entries.iter().map(|id| id.to_string()).collect(),
        label: label.map(Into::into),
    }
}

fn note(on: On, text: &str) -> Change {
    Change::Note { on, text: text.into() }
}

fn swap(entry: &str, to: &str, rest: &str) -> Change {
    Change::Swap { entry: entry.into(), exercise: exercise(to), rest: rest.into() }
}

/// The workout with `change` the only one that differs from `before`, field by field.
fn same_but(before: &Workout, change: impl FnOnce(&mut Workout)) -> Workout {
    let mut expected = before.clone();
    change(&mut expected);
    expected
}

#[test]
fn record_marks_a_set_done_and_a_correction_keeps_the_time_it_was_done() {
    let start = three();
    let before = untouched(&start);
    let first = Performed { weight: Some(kg(100.0)), reps: 5, rpe: Some(rpe(8.0)) };
    let replay = each(&start, vec![complete("e1s2", first)]);
    assert_eq!(replay.ignored, vec![]);
    let expected = same_but(&before, |workout| {
        let set = &mut workout.entries[0].sets[1];
        (set.done, set.done_at) = (Some(first), Some(10_000));
        workout.undo = Some("c0".into());
    });
    assert_eq!(replay.workout, expected);

    // A correction at 20 s: the new numbers, the first time.
    let replay = each(&start, vec![complete("e1s2", first), complete("e1s2", did(102.5, 4))]);
    let (_, set) = replay.workout.set("e1s2").unwrap();
    assert_eq!((set.done, set.done_at), (Some(did(102.5, 4)), Some(10_000)));
    // What was suggested and aimed at stays as it was.
    assert_eq!(
        (set.planned, set.aim),
        (Some(planned(100.0, 5)), Aim { weight: Some(kg(100.0)), reps: Some(5) })
    );

    // Cleared and done again: the time of the second time.
    let replay = each(
        &start,
        vec![
            complete("e1s2", first),
            Change::Clear { set: "e1s2".into() },
            complete("e1s2", did(100.0, 5)),
        ],
    );
    let (_, set) = replay.workout.set("e1s2").unwrap();
    assert_eq!((set.done, set.done_at), (Some(did(100.0, 5)), Some(30_000)));

    let replay = each(&start, vec![complete("e9s9", first), complete("e1", first)]);
    assert_eq!(whys(&replay), [Why::NoSuchSet, Why::NoSuchSet]);
    assert_eq!(replay.workout.entries, before.entries);
}

#[test]
fn clear_takes_a_set_back_and_names_the_change_that_did_nothing() {
    let start = three();
    let before = untouched(&start);
    let replay = each(
        &start,
        vec![
            complete("e1s3", did(100.0, 5)),
            complete("e1s4", did(100.0, 5)),
            Change::Clear { set: "e1s3".into() },
            // Not done: nothing to clear, and nothing wrong either.
            Change::Clear { set: "e1s2".into() },
            Change::Clear { set: "nope".into() },
        ],
    );
    assert_eq!(
        replay.ignored,
        vec![Ignored { command: "c4".into(), change: 0, why: Why::NoSuchSet }]
    );
    let expected = same_but(&before, |workout| {
        let set = &mut workout.entries[0].sets[3];
        (set.done, set.done_at) = (Some(did(100.0, 5)), Some(20_000));
    });
    assert_eq!(replay.workout.entries, expected.entries);
}

#[test]
fn aim_changes_that_set_only() {
    let start = three();
    let before = untouched(&start);
    let aim = |set: &str, weight: Option<f64>, reps: Option<u32>| Change::Aim {
        set: set.into(),
        weight: weight.map(kg),
        reps,
    };
    let replay = each(
        &start,
        vec![
            aim("e1s3", Some(105.0), Some(4)),
            aim("e3s1", None, Some(12)),
            aim("e1s4", None, None),
            aim("e1", Some(1.0), None),
        ],
    );
    assert_eq!(whys(&replay), [Why::NoSuchSet]);
    assert_eq!(replay.ignored[0].command, "c3");
    let expected = same_but(&before, |workout| {
        workout.entries[0].sets[2].aim = Aim { weight: Some(kg(105.0)), reps: Some(4) };
        workout.entries[2].sets[0].aim = Aim { weight: None, reps: Some(12) };
        workout.entries[0].sets[3].aim = Aim::default();
    });
    assert_eq!(replay.workout.entries, expected.entries);
}

/// The aim of a done set changes too, and counts again once the set is cleared
/// (decided 2026-12-20).
#[test]
fn aim_of_a_set_that_is_done_changes_it_too() {
    let replay = each(
        &three(),
        vec![
            complete("e1s2", did(100.0, 5)),
            Change::Aim { set: "e1s2".into(), weight: Some(kg(90.0)), reps: Some(3) },
        ],
    );
    assert_eq!(replay.ignored, vec![]);
    let (_, set) = replay.workout.set("e1s2").unwrap();
    assert_eq!(set.aim, Aim { weight: Some(kg(90.0)), reps: Some(3) });
    assert_eq!(set.done, Some(did(100.0, 5)));
}

#[test]
fn a_new_set_goes_first_or_after_a_set_of_its_exercise_with_what_the_lifter_aims_at() {
    let start = three();
    let replay = each(
        &start,
        vec![
            add_set("e1", "a", None),
            add_set("e1", "b", Some("e1s2")),
            add_set("e1", "c", Some("e1s4")),
            Change::AddSet {
                entry: "e3".into(),
                set: "d".into(),
                after: Some("e3s2".into()),
                role: Role::Warmup,
                weight: None,
                reps: None,
            },
        ],
    );
    assert_eq!(replay.ignored, vec![]);
    let workout = &replay.workout;
    assert_eq!(set_ids(workout, "e1"), ["a", "e1s1", "e1s2", "b", "e1s3", "e1s4", "c"]);
    assert_eq!(set_ids(workout, "e3"), ["e3s1", "e3s2", "d"]);
    let (entry, set) = workout.set("b").unwrap();
    assert_eq!(entry.id, "e1");
    assert_eq!(
        *set,
        fittin_session::Set {
            id: "b".into(),
            role: Role::Work,
            planned: None,
            back_off: None,
            rated: None,
            drops: vec![],
            aim: Aim { weight: Some(kg(20.0)), reps: Some(8) },
            done: None,
            done_at: None,
            dropped: vec![],
            observed: Observed::default(),
            note: String::new(),
            skipped: false,
        }
    );
    let (_, set) = workout.set("d").unwrap();
    assert_eq!((set.role, set.aim), (Role::Warmup, Aim::default()));
    // Everything else is as it was.
    let mut back = workout.clone();
    for entry in &mut back.entries {
        entry.sets.retain(|set| !["a", "b", "c", "d"].contains(&set.id.as_str()));
    }
    assert_eq!(back.entries, untouched(&start).entries);
}

#[test]
fn a_new_set_needs_an_id_of_its_own_an_exercise_and_a_set_to_follow_in_it() {
    let start = three();
    let replay = each(
        &start,
        vec![
            // Taken in this exercise, in another one, and by a set added before.
            add_set("e1", "e1s2", None),
            add_set("e1", "e2s1", None),
            add_set("e1", "x", None),
            add_set("e3", "x", None),
            add_set("e9", "y", None),
            // The set to follow is in another exercise, or not there.
            add_set("e1", "z", Some("e2s1")),
            add_set("e1", "z", Some("nope")),
        ],
    );
    assert_eq!(
        whys(&replay),
        [
            Why::IdTaken,
            Why::IdTaken,
            Why::IdTaken,
            Why::NoSuchEntry,
            Why::NoSuchSet,
            Why::NoSuchSet
        ]
    );
    let places: Vec<(&str, usize)> =
        replay.ignored.iter().map(|ignored| (ignored.command.as_str(), ignored.change)).collect();
    assert_eq!(places, [("c0", 0), ("c1", 0), ("c3", 0), ("c4", 0), ("c5", 0), ("c6", 0)]);
    assert_eq!(set_ids(&replay.workout, "e1"), ["x", "e1s1", "e1s2", "e1s3", "e1s4"]);
    assert_eq!(set_ids(&replay.workout, "e3"), ["e3s1", "e3s2"]);
}

#[test]
fn an_exercise_has_at_most_max_sets() {
    let start = three();
    // e3 has 2 sets: 98 more make the most there can be.
    let fill: Vec<Change> =
        (0..MAX_SETS - 2).map(|number| add_set("e3", &format!("n{number}"), None)).collect();
    let replay = play(&start, vec![fill.clone(), vec![add_set("e3", "over", None)]]);
    assert_eq!(
        replay.ignored,
        vec![Ignored { command: "c1".into(), change: 0, why: Why::TooMany }]
    );
    assert_eq!(replay.workout.entry("e3").unwrap().sets.len(), MAX_SETS);
    assert!(replay.workout.set("over").is_none());
    // One fewer, and the last one fits.
    let replay = play(&start, vec![fill[1..].to_vec(), vec![add_set("e3", "last", None)]]);
    assert_eq!(replay.ignored, vec![]);
    assert_eq!(replay.workout.entry("e3").unwrap().sets.len(), MAX_SETS);
    // After one is removed there is room again.
    let replay = play(
        &start,
        vec![fill, vec![Change::RemoveSet { set: "e3s1".into() }, add_set("e3", "again", None)]],
    );
    assert_eq!(replay.ignored, vec![]);
    assert!(replay.workout.set("again").is_some());
}

#[test]
fn a_removed_set_is_gone_from_its_exercise_and_a_planned_one_is_kept_aside() {
    let start = three();
    let replay = each(
        &start,
        vec![
            complete("e1s2", did(100.0, 5)),
            Change::RemoveSet { set: "e1s2".into() },
            Change::RemoveSet { set: "e2s3".into() },
            Change::RemoveSet { set: "e2s3".into() },
            Change::RemoveSet { set: "e1".into() },
            add_set("e3", "x", None),
            Change::RemoveSet { set: "x".into() },
        ],
    );
    assert_eq!(whys(&replay), [Why::NoSuchSet, Why::NoSuchSet]);
    assert_eq!(
        (replay.ignored[0].command.as_str(), replay.ignored[1].command.as_str()),
        ("c3", "c4")
    );
    let workout = &replay.workout;
    assert_eq!(set_ids(workout, "e1"), ["e1s1", "e1s3", "e1s4"]);
    assert_eq!(set_ids(workout, "e2"), ["e2s1", "e2s2"]);
    assert_eq!(set_ids(workout, "e3"), ["e3s1", "e3s2"]);
    assert!(workout.set("e1s2").is_none());
    // The planned ones are kept aside with their place: before the set that followed
    // them, or after the last one. What the lifter did in them is not kept.
    let removed = |entry: &str| workout.entry(entry).unwrap().removed.clone();
    assert_eq!(
        removed("e1"),
        [Removed {
            id: "e1s2".into(),
            role: Role::Work,
            planned: planned(100.0, 5),
            before: Some("e1s3".into())
        }]
    );
    assert_eq!(
        removed("e2"),
        [Removed { id: "e2s3".into(), role: Role::Work, planned: planned(72.5, 3), before: None }]
    );
    // A set the lifter added is simply gone.
    assert_eq!(removed("e3"), []);
}

#[test]
fn the_id_of_a_removed_planned_set_stays_taken_and_that_of_an_added_one_is_free_again() {
    let start = three();
    let replay = each(
        &start,
        vec![
            Change::RemoveSet { set: "e1s2".into() },
            add_set("e3", "e1s2", None),
            add_set("e1", "e1s2", None),
            add_set("e3", "x", None),
            Change::RemoveSet { set: "x".into() },
            add_set("e1", "x", Some("e1s3")),
        ],
    );
    assert_eq!(whys(&replay), [Why::IdTaken, Why::IdTaken]);
    assert_eq!(set_ids(&replay.workout, "e1"), ["e1s1", "e1s3", "x", "e1s4"]);
    // Nor can a removed set be named.
    let replay = each(
        &start,
        vec![
            Change::RemoveSet { set: "e1s2".into() },
            complete("e1s2", did(100.0, 5)),
            Change::Clear { set: "e1s2".into() },
            Change::Aim { set: "e1s2".into(), weight: None, reps: None },
            Change::Note { on: On::Set("e1s2".into()), text: "x".into() },
            add_set("e1", "y", Some("e1s2")),
            Change::RemoveSet { set: "e1s2".into() },
        ],
    );
    assert_eq!(whys(&replay), [Why::NoSuchSet; 6]);
    assert_eq!(replay.workout.entry("e1").unwrap().removed.len(), 1);
}

#[test]
fn removed_planned_sets_keep_their_place_when_the_sets_around_them_change() {
    let start = three();
    let before = |changes: Vec<Change>| -> Vec<(String, Option<String>)> {
        let replay = each(&start, changes);
        assert_eq!(replay.ignored, vec![]);
        let removed = &replay.workout.entry("e1").unwrap().removed;
        removed.iter().map(|removed| (removed.id.clone(), removed.before.clone())).collect()
    };
    let remove = |set: &str| Change::RemoveSet { set: set.into() };
    let pair = |id: &str, before: Option<&str>| (id.to_string(), before.map(Into::into));
    // Each before the set that followed it then, even when that one goes later.
    assert_eq!(
        before(vec![remove("e1s2"), remove("e1s3"), remove("e1s4")]),
        [pair("e1s2", Some("e1s3")), pair("e1s3", Some("e1s4")), pair("e1s4", None)]
    );
    assert_eq!(
        before(vec![remove("e1s4"), remove("e1s3")]),
        [pair("e1s4", None), pair("e1s3", None)]
    );
    // An added set that goes passes its place on to the set after it.
    assert_eq!(
        before(vec![add_set("e1", "x", Some("e1s2")), remove("e1s2"), remove("x")]),
        [pair("e1s2", Some("e1s3"))]
    );
    assert_eq!(
        before(vec![add_set("e1", "x", Some("e1s4")), remove("e1s4"), remove("x")]),
        [pair("e1s4", None)]
    );
    assert_eq!(
        before(vec![
            add_set("e1", "x", Some("e1s1")),
            add_set("e1", "y", Some("x")),
            remove("e1s1"),
            remove("x"),
            remove("y"),
        ]),
        [pair("e1s1", Some("e1s2"))]
    );
    // An added set that is not the place of a removed one changes nothing.
    assert_eq!(
        before(vec![add_set("e1", "x", None), remove("e1s2"), remove("x")]),
        [pair("e1s2", Some("e1s3"))]
    );
}

#[test]
fn a_new_exercise_goes_first_or_after_another_one_with_nothing_planned() {
    let start = three();
    let replay = each(
        &start,
        vec![add_entry("x", Some("e1")), add_entry("y", None), add_entry("z", Some("e3"))],
    );
    assert_eq!(replay.ignored, vec![]);
    assert_eq!(entry_ids(&replay.workout), ["y", "e1", "x", "e2", "e3", "z"]);
    assert_eq!(*replay.workout.entry("x").unwrap(), entry("x", "dip", None, vec![]));
}

#[test]
fn a_new_exercise_needs_an_id_of_its_own_and_an_exercise_to_follow() {
    let start = three();
    let replay = each(
        &start,
        vec![
            add_entry("e2", None),
            add_entry("x", Some("nope")),
            add_entry("x", Some("e2s1")),
            add_entry("x", None),
            add_entry("x", Some("e3")),
        ],
    );
    assert_eq!(whys(&replay), [Why::IdTaken, Why::NoSuchEntry, Why::NoSuchEntry, Why::IdTaken]);
    assert_eq!(entry_ids(&replay.workout), ["x", "e1", "e2", "e3"]);
    assert_eq!(replay.workout.entry("e2").unwrap(), untouched(&start).entry("e2").unwrap());
}

#[test]
fn a_workout_has_at_most_max_entries() {
    let start = three();
    let fill: Vec<Change> =
        (0..MAX_ENTRIES - 3).map(|number| add_entry(&format!("n{number}"), None)).collect();
    let replay = play(&start, vec![fill.clone(), vec![add_entry("over", None)]]);
    assert_eq!(whys(&replay), [Why::TooMany]);
    assert_eq!(replay.workout.entries.len(), MAX_ENTRIES);
    let replay = play(&start, vec![fill[1..].to_vec(), vec![add_entry("last", None)]]);
    assert_eq!(replay.ignored, vec![]);
    assert_eq!(replay.workout.entries.len(), MAX_ENTRIES);
}

#[test]
fn an_exercise_can_be_removed_with_its_sets() {
    let start = three();
    let replay = each(
        &start,
        vec![
            complete("e2s1", did(80.0, 1)),
            Change::RemoveEntry { entry: "e2".into() },
            Change::RemoveEntry { entry: "e2".into() },
            Change::RemoveEntry { entry: "e1s1".into() },
            complete("e2s2", did(72.5, 3)),
        ],
    );
    assert_eq!(whys(&replay), [Why::NoSuchEntry, Why::NoSuchEntry, Why::NoSuchSet]);
    assert_eq!(entry_ids(&replay.workout), ["e1", "e3"]);
    assert!(replay.workout.set("e2s1").is_none());
}

#[test]
fn an_exercise_moves_to_the_top_or_after_another_one() {
    let start = three();
    let order = |changes: Vec<Change>| {
        let replay = each(&start, changes);
        assert_eq!(replay.ignored, vec![]);
        entry_ids(&replay.workout).join(" ")
    };
    assert_eq!(order(vec![move_entry("e3", None)]), "e3 e1 e2");
    assert_eq!(order(vec![move_entry("e1", None)]), "e1 e2 e3");
    assert_eq!(order(vec![move_entry("e1", Some("e3"))]), "e2 e3 e1");
    assert_eq!(order(vec![move_entry("e1", Some("e2"))]), "e2 e1 e3");
    assert_eq!(order(vec![move_entry("e3", Some("e1"))]), "e1 e3 e2");
    assert_eq!(order(vec![move_entry("e2", Some("e1"))]), "e1 e2 e3");
    // Moving keeps everything else about the exercise.
    let replay = each(&start, vec![move_entry("e2", None)]);
    assert_eq!(replay.workout.entries[0], untouched(&start).entries[1]);
}

/// Moving an exercise after itself is answered with `NoSuchEntry` (decided 2026-12-20).
#[test]
fn an_exercise_that_or_whose_place_is_not_there_does_not_move() {
    let start = three();
    let replay = each(
        &start,
        vec![
            move_entry("nope", None),
            move_entry("e1", Some("nope")),
            move_entry("e1", Some("e1s1")),
            move_entry("e2", Some("e2")),
        ],
    );
    assert_eq!(whys(&replay), [Why::NoSuchEntry; 4]);
    assert_eq!(replay.workout.entries, untouched(&start).entries);
}

#[test]
fn a_superset_label_groups_the_named_exercises_and_none_takes_them_out() {
    let start = three();
    let labels = |replay: &fittin_session::Replay| -> Vec<Option<String>> {
        replay.workout.entries.iter().map(|entry| entry.superset.clone()).collect()
    };
    let replay = each(&start, vec![superset(&["e1", "e3"], Some("B"))]);
    assert_eq!(replay.ignored, vec![]);
    assert_eq!(labels(&replay), [Some("B".into()), Some("A".into()), Some("B".into())]);
    let replay =
        each(&start, vec![superset(&["e1", "e3"], Some("B")), superset(&["e2", "e3"], None)]);
    assert_eq!(labels(&replay), [Some("B".into()), None, None]);

    // A label of 40 characters is long enough; any of them may take more than a byte.
    assert_eq!(MAX_LABEL, 40);
    let forty = "深".repeat(MAX_LABEL);
    let replay = each(&start, vec![superset(&["e1"], Some(&forty))]);
    assert_eq!(replay.ignored, vec![]);
    assert_eq!(replay.workout.entries[0].superset.as_deref(), Some(forty.as_str()));

    let replay = each(
        &start,
        vec![
            superset(&["e1"], Some(&"x".repeat(MAX_LABEL + 1))),
            // All the exercises are there, or none is changed.
            superset(&["e1", "nope"], Some("C")),
            superset(&["e1s1"], Some("C")),
        ],
    );
    assert_eq!(whys(&replay), [Why::TooLong, Why::NoSuchEntry, Why::NoSuchEntry]);
    assert_eq!(replay.workout.entries, untouched(&start).entries);
}

#[test]
fn an_exercise_is_skipped_and_taken_back() {
    let start = three();
    let skip = |entry: &str, skipped: bool| Change::Skip { entry: entry.into(), skipped };
    let replay = each(&start, vec![skip("e1", true), skip("e2", true), skip("nope", true)]);
    assert_eq!(whys(&replay), [Why::NoSuchEntry]);
    let skipped: Vec<bool> = replay.workout.entries.iter().map(|entry| entry.skipped).collect();
    assert_eq!(skipped, [true, true, false]);
    let replay = each(&start, vec![skip("e1", true), skip("e1", false)]);
    assert_eq!(replay.workout.entries, untouched(&start).entries);
}

#[test]
fn a_set_is_skipped_until_it_is_done_or_the_skip_is_taken_back() {
    let start = three();
    let skip = |set: &str, skipped: bool| Change::SkipSet { set: set.into(), skipped };
    let replay = each(&start, vec![skip("e1s2", true), skip("e2s3", true), skip("nope", true)]);
    assert_eq!(whys(&replay), [Why::NoSuchSet]);
    let expected = same_but(&untouched(&start), |workout| {
        workout.entries[0].sets[1].skipped = true;
        workout.entries[1].sets[2].skipped = true;
    });
    assert_eq!(replay.workout.entries, expected.entries);
    // Taken back, by the lifter or by an undo.
    let replay = each(&start, vec![skip("e1s2", true), skip("e1s2", false)]);
    assert_eq!(replay.workout.entries, untouched(&start).entries);
    let record = record_of(&start, vec![vec![skip("e1s2", true)], vec![undo("c0")]]);
    assert_eq!(record.workout().entries, untouched(&start).entries);
    let record = record_of(&start, vec![vec![skip("e1s2", true)]]);
    assert_eq!(record.workout().undo.as_deref(), Some("c0"));
    // Done after all.
    let replay = each(&start, vec![skip("e1s2", true), complete("e1s2", did(100.0, 4))]);
    let (_, set) = replay.workout.set("e1s2").unwrap();
    assert_eq!((set.skipped, set.done), (false, Some(did(100.0, 4))));
    // A set that is done is not skipped; once it is cleared, it can be.
    let clear = Change::Clear { set: "e1s2".into() };
    let done = complete("e1s2", did(100.0, 5));
    let replay = each(&start, vec![done.clone(), skip("e1s2", true), skip("e1s2", false)]);
    assert_eq!(whys(&replay), [Why::AlreadyDone]);
    let (_, set) = replay.workout.set("e1s2").unwrap();
    assert_eq!((set.skipped, set.done), (false, Some(did(100.0, 5))));
    let replay = each(&start, vec![done, clear, skip("e1s2", true)]);
    assert_eq!(whys(&replay), []);
    let (_, set) = replay.workout.set("e1s2").unwrap();
    assert_eq!((set.skipped, set.done, set.done_at), (true, None, None));
}

#[test]
fn a_set_the_lifter_added_can_be_a_warm_up_and_one_of_the_program_keeps_its_role() {
    let start = three();
    let role = |set: &str, role: Role| Change::Role { set: set.into(), role };
    let added = add_set("e3", "a", Some("e3s2"));
    let replay = each(&start, vec![added.clone(), role("a", Role::Warmup)]);
    assert_eq!(replay.ignored, vec![]);
    let roles = |workout: &Workout| -> Vec<Role> {
        workout.entry("e3").unwrap().sets.iter().map(|set| set.role).collect()
    };
    assert_eq!(roles(&replay.workout), [Role::Work, Role::Work, Role::Warmup]);
    let replay = each(&start, vec![added, role("a", Role::Warmup), role("a", Role::Work)]);
    assert_eq!(roles(&replay.workout), [Role::Work; 3]);
    let replay = each(&start, vec![role("e3s1", Role::Warmup), role("nope", Role::Work)]);
    assert_eq!(whys(&replay), [Why::Planned, Why::NoSuchSet]);
    assert_eq!(replay.workout.entries, untouched(&start).entries);
}

#[test]
fn a_skipped_set_is_not_one_of_the_remaining_ones_and_is_missed_like_an_open_one() {
    let start = three();
    let skip = |set: &str| Change::SkipSet { set: set.into(), skipped: true };
    let workout = each(&start, vec![skip("e1s3")]).workout;
    let after: Vec<&str> =
        workout.same_plan_after("e1s2").iter().map(|set| set.id.as_str()).collect();
    assert_eq!(after, ["e1s4"]);
    // The program gets skipped sets as not done, the same as sets left open.
    let squat = complete("e1s2", did(100.0, 5));
    let finished = |mut changes: Vec<Change>| {
        changes.push(Change::Finish);
        each(&start, changes).workout.done().unwrap()
    };
    let skipped = finished(vec![squat.clone(), skip("e1s3"), skip("e1s4"), skip("e3s1")]);
    assert_eq!(skipped, finished(vec![squat]));
}

#[test]
fn a_note_is_on_the_workout_an_exercise_or_a_set_and_has_at_most_max_note_characters() {
    let start = three();
    let longest = "重".repeat(MAX_NOTE);
    let replay = each(
        &start,
        vec![
            note(On::Workout, "felt good"),
            note(On::Entry("e2".into()), "elbow"),
            note(On::Set("e2s2".into()), &longest),
            note(On::Entry("e2".into()), "elbow again"),
        ],
    );
    assert_eq!(replay.ignored, vec![]);
    let expected = same_but(&untouched(&start), |workout| {
        workout.note = "felt good".into();
        workout.entries[1].note = "elbow again".into();
        workout.entries[1].sets[1].note.clone_from(&longest);
        workout.undo = Some("c3".into());
    });
    assert_eq!(replay.workout, expected);

    let replay = each(
        &start,
        vec![
            note(On::Workout, "felt good"),
            note(On::Workout, &"x".repeat(MAX_NOTE + 1)),
            note(On::Entry("e2s2".into()), "x"),
            note(On::Set("e2".into()), "x"),
            // An empty note takes the note away.
            note(On::Workout, ""),
        ],
    );
    assert_eq!(whys(&replay), [Why::TooLong, Why::NoSuchEntry, Why::NoSuchSet]);
    assert_eq!(replay.workout.note, "");
}

#[test]
fn the_start_moves_for_a_workout_entered_later() {
    let replay = each(&three(), vec![Change::StartedAt { at: -5 }, Change::StartedAt { at: 500 }]);
    assert_eq!(replay.ignored, vec![]);
    assert_eq!(replay.workout.started_at, 500);
    assert_eq!(untouched(&three()).started_at, 1_000);
    assert_eq!(replay.workout.finished_at, None);
}

#[test]
fn a_finished_workout_that_is_moved_keeps_its_length() {
    // It went from 1,000 to 10,000.
    for (at, end) in [(500, 9_500), (3_000, 12_000), (-4_000, 5_000), (i64::MAX, i64::MAX)] {
        let replay = each(&three(), vec![Change::Finish, Change::StartedAt { at }]);
        assert_eq!((replay.workout.started_at, replay.workout.finished_at), (at, Some(end)));
    }
}

#[test]
fn a_workout_is_finished_once_and_can_be_open_again() {
    let start = three();
    let replay = each(&start, vec![Change::Finish]);
    assert_eq!(
        (replay.workout.status(), replay.workout.finished_at),
        (Status::Finished, Some(10_000))
    );
    assert_eq!(untouched(&start).status(), Status::Open);
    assert_eq!(untouched(&start).finished_at, None);

    // Finished twice: the first time stands.
    let replay = each(&start, vec![Change::Finish, Change::Finish]);
    assert_eq!(
        replay.ignored,
        vec![Ignored { command: "c1".into(), change: 0, why: Why::AlreadyFinished }]
    );
    assert_eq!(replay.workout.finished_at, Some(10_000));

    let replay = each(&start, vec![Change::Reopen, Change::Finish, Change::Reopen, Change::Reopen]);
    assert_eq!(whys(&replay), [Why::NotFinished, Why::NotFinished]);
    assert_eq!(replay.ignored[0].command, "c0");
    assert_eq!(replay.ignored[1].command, "c3");
    assert_eq!((replay.workout.status(), replay.workout.finished_at), (Status::Open, None));

    let replay = each(&start, vec![Change::Finish, Change::Reopen, Change::Finish]);
    assert_eq!(replay.ignored, vec![]);
    assert_eq!(replay.workout.finished_at, Some(30_000));

    // A finished workout can still be corrected.
    let replay = each(&start, vec![Change::Finish, complete("e1s2", did(100.0, 5))]);
    assert_eq!(replay.ignored, vec![]);
    assert_eq!(replay.workout.set("e1s2").unwrap().1.done, Some(did(100.0, 5)));
}

/// Every change but restoring, each in a command of its own.
fn everything_but_restore() -> Vec<Change> {
    vec![
        complete("e1s2", did(100.0, 5)),
        Change::Clear { set: "e1s3".into() },
        Change::Aim { set: "e1s2".into(), weight: None, reps: None },
        add_set("e1", "x", None),
        Change::RemoveSet { set: "e1s3".into() },
        add_entry("y", None),
        Change::RemoveEntry { entry: "e3".into() },
        move_entry("e3", None),
        swap("e1", "front-squat", "rest"),
        superset(&["e1"], Some("B")),
        Change::Skip { entry: "e1".into(), skipped: true },
        note(On::Workout, "x"),
        Change::StartedAt { at: 0 },
        Change::Finish,
        Change::Reopen,
        Change::Discard,
    ]
}

#[test]
fn a_discarded_workout_changes_only_when_it_is_restored() {
    let start = three();
    // e1s3 is done before the workout is put away.
    let mut commands =
        vec![vec![complete("e1s3", did(100.0, 5))], vec![Change::Finish], vec![Change::Discard]];
    let before = play(&start, commands.clone()).workout;
    assert_eq!(before.status(), Status::Discarded);
    assert_eq!((before.discarded_at, before.finished_at), (Some(30_000), Some(20_000)));
    commands.extend(everything_but_restore().into_iter().map(|change| vec![change]));
    let replay = play(&start, commands.clone());
    let count = everything_but_restore().len();
    assert_eq!(whys(&replay), vec![Why::Discarded; count]);
    assert_eq!(Workout { undo: before.undo.clone(), ..replay.workout.clone() }, before);

    // Restored: as it was, finished as it was, and it changes again.
    commands.push(vec![Change::Restore]);
    commands.push(vec![note(On::Workout, "back")]);
    let replay = play(&start, commands);
    assert_eq!(replay.ignored.len(), count);
    assert_eq!(replay.workout.status(), Status::Finished);
    assert_eq!(replay.workout.discarded_at, None);
    assert_eq!(replay.workout.note, "back");
    assert_eq!(replay.workout.entries, before.entries);
}

#[test]
fn only_a_discarded_workout_can_be_restored() {
    let start = three();
    let replay =
        each(&start, vec![Change::Restore, Change::Discard, Change::Restore, Change::Restore]);
    assert_eq!(whys(&replay), [Why::NotDiscarded, Why::NotDiscarded]);
    assert_eq!(replay.ignored[1].command, "c3");
    assert_eq!(replay.workout.status(), Status::Open);
    // An open workout can be put away, and is open again when it is restored.
    let replay = each(&start, vec![Change::Discard]);
    assert_eq!(
        (replay.workout.status(), replay.workout.discarded_at),
        (Status::Discarded, Some(10_000))
    );
}

#[test]
fn the_changes_of_one_command_apply_in_their_order() {
    let start = three();
    // Restored first, the note is written; put away first, it is not.
    let replay = play(
        &start,
        vec![
            vec![Change::Discard],
            vec![Change::Restore, note(On::Workout, "a"), Change::Discard, note(On::Workout, "b")],
        ],
    );
    assert_eq!(
        replay.ignored,
        vec![Ignored { command: "c1".into(), change: 3, why: Why::Discarded }]
    );
    assert_eq!(replay.workout.note, "a");
    assert_eq!(replay.workout.discarded_at, Some(20_000));
}

// Swap.

#[test]
fn a_swap_before_any_set_is_done_puts_another_exercise_in_its_place() {
    let start = three();
    let replay = each(
        &start,
        vec![
            note(On::Entry("e2".into()), "shoulder"),
            note(On::Set("e2s2".into()), "slow"),
            swap("e2", "dumbbell-press", "rest"),
        ],
    );
    assert_eq!(replay.ignored, vec![]);
    let before = untouched(&start);
    let old = before.entry("e2").unwrap();
    let new = replay.workout.entry("e2").unwrap();
    assert_eq!(entry_ids(&replay.workout), ["e1", "e2", "e3"]);
    assert_eq!(new.exercise, exercise("dumbbell-press"));
    assert_eq!(new.swapped_from, Some(exercise("bench")));
    // No longer the planned slot, so it moves nothing in the program.
    assert_eq!(new.slot, None);
    // The rest stays: superset, rest, hint, note.
    assert_eq!(new.superset.as_deref(), Some("A"));
    assert_eq!(new.tier.as_deref(), Some("T2"));
    assert_eq!(new.rest_seconds, Some(180));
    assert_eq!(new.hint, old.hint);
    assert_eq!(new.note, "shoulder");
    assert!(!new.skipped);
    // The sets keep their ids, roles, reps and notes, and lose what was planned.
    let expected: Vec<fittin_session::Set> = old
        .sets
        .iter()
        .map(|set| fittin_session::Set {
            planned: None,
            back_off: None,
            rated: None,
            aim: Aim { weight: None, ..set.aim },
            note: if set.id == "e2s2" { "slow".into() } else { String::new() },
            ..set.clone()
        })
        .collect();
    assert_eq!(new.sets, expected);
    assert_eq!(new.sets[1].aim.reps, Some(3));
    // The exercises around it are as they were.
    assert_eq!(replay.workout.entries[0], before.entries[0]);
    assert_eq!(replay.workout.entries[2], before.entries[2]);
}

#[test]
fn a_swap_after_some_sets_keeps_them_with_their_exercise_and_moves_the_rest() {
    let start = three();
    let replay = each(
        &start,
        vec![
            complete("e1s1", did(60.0, 5)),
            complete("e1s3", did(100.0, 5)),
            swap("e1", "leg-press", "rest"),
        ],
    );
    assert_eq!(replay.ignored, vec![]);
    let workout = &replay.workout;
    assert_eq!(entry_ids(workout), ["e1", "rest", "e2", "e3"]);

    // The done sets stay as they were, with the planned exercise, which is no longer the
    // planned slot.
    let old = workout.entry("e1").unwrap();
    assert_eq!(set_ids(workout, "e1"), ["e1s1", "e1s3"]);
    assert_eq!(old.exercise, exercise("squat"));
    assert_eq!(old.swapped_from, None);
    assert_eq!(old.slot, None);
    assert_eq!(old.sets[1].planned, Some(planned(100.0, 5)));
    assert_eq!(old.sets[1].done, Some(did(100.0, 5)));

    // The others go on with the new exercise.
    let rest = workout.entry("rest").unwrap();
    assert_eq!(set_ids(workout, "rest"), ["e1s2", "e1s4"]);
    assert_eq!(rest.exercise, exercise("leg-press"));
    assert_eq!(rest.swapped_from, Some(exercise("squat")));
    assert_eq!(rest.slot, None);
    for set in &rest.sets {
        assert_eq!((set.planned, set.back_off, set.done), (None, None, None));
        assert_eq!(set.aim, Aim { weight: None, reps: Some(5) });
        assert_eq!(set.role, Role::Work);
    }
}

#[test]
fn the_rest_of_a_swapped_exercise_stays_in_its_superset_with_its_rest_time() {
    let start = three();
    let replay = each(
        &start,
        vec![
            note(On::Entry("e2".into()), "shoulder"),
            complete("e2s1", did(80.0, 1)),
            swap("e2", "dumbbell-press", "rest"),
        ],
    );
    assert_eq!(replay.ignored, vec![]);
    let rest = replay.workout.entry("rest").unwrap();
    assert_eq!(rest.superset.as_deref(), Some("A"));
    assert_eq!(rest.rest_seconds, Some(180));
    assert_eq!(rest.tier.as_deref(), Some("T2"));
    // The hint and the note belong to the exercise that was planned.
    assert_eq!((rest.hint.clone(), rest.note.as_str()), (Text::default(), ""));
    let old = replay.workout.entry("e2").unwrap();
    assert_eq!(old.note, "shoulder");
    assert_eq!(old.superset.as_deref(), Some("A"));
    assert_eq!(old.hint, Text::plain("pause on the chest"));
    // Back-offs moved to another exercise lose their share of the top set.
    assert!(rest.sets.iter().all(|set| set.back_off.is_none()));
}

#[test]
fn an_exercise_with_every_set_done_cannot_be_swapped() {
    let start = three();
    let replay = each(
        &start,
        vec![
            complete("e3s1", did(10.0, 10)),
            complete("e3s2", did(10.0, 10)),
            swap("e3", "hammer-curl", "rest"),
        ],
    );
    assert_eq!(
        replay.ignored,
        vec![Ignored { command: "c2".into(), change: 0, why: Why::NothingLeft }]
    );
    let curl = replay.workout.entry("e3").unwrap();
    assert_eq!((curl.slot, curl.exercise.id.as_str()), (Some(2), "curl"));
    assert_eq!(replay.workout.entries.len(), 3);
}

#[test]
fn an_exercise_without_sets_can_be_swapped() {
    let replay = each(&three(), vec![add_entry("x", None), swap("x", "ring-dip", "rest")]);
    assert_eq!(replay.ignored, vec![]);
    let x = replay.workout.entry("x").unwrap();
    assert_eq!(
        (x.exercise.id.as_str(), x.swapped_from.clone()),
        ("ring-dip", Some(exercise("dip")))
    );
    assert_eq!(entry_ids(&replay.workout), ["x", "e1", "e2", "e3"]);
}

#[test]
fn a_swap_twice_remembers_the_exercise_that_was_planned() {
    let start = three();
    // Nothing done, then nothing done.
    let replay = each(&start, vec![swap("e1", "leg-press", "r1"), swap("e1", "hack-squat", "r2")]);
    assert_eq!(replay.ignored, vec![]);
    let e1 = replay.workout.entry("e1").unwrap();
    assert_eq!(
        (e1.exercise.id.as_str(), e1.swapped_from.clone()),
        ("hack-squat", Some(exercise("squat")))
    );
    assert_eq!(entry_ids(&replay.workout), ["e1", "e2", "e3"]);

    // Some done, then the rest swapped again after one more set.
    let replay = each(
        &start,
        vec![
            complete("e1s2", did(100.0, 5)),
            swap("e1", "leg-press", "r1"),
            complete("e1s3", did(140.0, 5)),
            swap("r1", "hack-squat", "r2"),
        ],
    );
    assert_eq!(replay.ignored, vec![]);
    let workout = &replay.workout;
    assert_eq!(entry_ids(workout), ["e1", "r1", "r2", "e2", "e3"]);
    assert_eq!(set_ids(workout, "e1"), ["e1s2"]);
    assert_eq!(set_ids(workout, "r1"), ["e1s3"]);
    assert_eq!(set_ids(workout, "r2"), ["e1s1", "e1s4"]);
    let r1 = workout.entry("r1").unwrap();
    assert_eq!(
        (r1.exercise.id.as_str(), r1.swapped_from.clone()),
        ("leg-press", Some(exercise("squat")))
    );
    let r2 = workout.entry("r2").unwrap();
    assert_eq!(
        (r2.exercise.id.as_str(), r2.swapped_from.clone()),
        ("hack-squat", Some(exercise("squat")))
    );
    assert_eq!(workout.set("e1s1").unwrap().1.role, Role::Warmup);
}

#[test]
fn a_swap_needs_the_exercise_and_a_new_id_and_room_only_when_it_splits() {
    let start = three();
    // Nothing done: `rest` is not used, so it may be taken, and the workout may be full.
    let replay = each(&start, vec![swap("e1", "leg-press", "e2")]);
    assert_eq!(replay.ignored, vec![]);
    assert_eq!(entry_ids(&replay.workout), ["e1", "e2", "e3"]);

    let replay = each(
        &start,
        vec![
            swap("nope", "leg-press", "rest"),
            swap("e1s1", "leg-press", "rest"),
            complete("e1s2", did(100.0, 5)),
            swap("e1", "leg-press", "e3"),
            swap("e1", "leg-press", "e1"),
        ],
    );
    assert_eq!(whys(&replay), [Why::NoSuchEntry, Why::NoSuchEntry, Why::IdTaken, Why::IdTaken]);
    let mut expected = untouched(&start).entries;
    expected[0].sets[1].done = Some(did(100.0, 5));
    expected[0].sets[1].done_at = Some(30_000);
    assert_eq!(replay.workout.entries, expected);

    let fill: Vec<Change> =
        (0..MAX_ENTRIES - 3).map(|number| add_entry(&format!("n{number}"), Some("e3"))).collect();
    let full = |last: Vec<Change>| play(&start, vec![fill.clone(), last]);
    let replay = full(vec![swap("e1", "leg-press", "rest")]);
    assert_eq!(replay.ignored, vec![]);
    assert_eq!(replay.workout.entry("e1").unwrap().exercise.id, "leg-press");
    let replay = full(vec![complete("e1s2", did(100.0, 5)), swap("e1", "leg-press", "rest")]);
    assert_eq!(
        replay.ignored,
        vec![Ignored { command: "c1".into(), change: 1, why: Why::TooMany }]
    );
    assert_eq!(replay.workout.entry("e1").unwrap().exercise.id, "squat");
    assert_eq!(replay.workout.entry("e1").unwrap().slot, Some(0));
    // With one fewer the split fits.
    let replay = play(
        &start,
        vec![
            fill[1..].to_vec(),
            vec![complete("e1s2", did(100.0, 5)), swap("e1", "leg-press", "rest")],
        ],
    );
    assert_eq!(replay.ignored, vec![]);
    assert_eq!(replay.workout.entries.len(), MAX_ENTRIES);
}

#[test]
fn ids_never_collide_whatever_the_changes() {
    // A record made by hand, with ids that the start uses too.
    let start = three();
    let mut record = Record::new("w", start.clone());
    let changes = vec![
        add_entry("e1", None),
        add_entry("e1s1", None),
        add_set("e1s1", "e1", None),
        add_set("e1s1", "e1s1", None),
        swap("e1s1", "x", "e1"),
    ];
    for (number, change) in changes.into_iter().enumerate() {
        record.push(command(&number.to_string(), 0, vec![change]));
    }
    let replay = record.replay();
    assert_eq!(whys(&replay), [Why::IdTaken, Why::IdTaken]);
    // An entry and a set may share an id: they are different things.
    assert_eq!(entry_ids(&replay.workout), ["e1s1", "e1", "e2", "e3"]);
    assert_eq!(set_ids(&replay.workout, "e1s1"), ["e1"]);
    assert_eq!(replay.workout.entry("e1s1").unwrap().exercise.id, "x");
    assert_eq!(replay.workout.set("e1").unwrap().0.id, "e1s1");
    let reps = Reps::Fixed(5);
    assert_eq!(replay.workout.set("e1s1").unwrap().1.planned.unwrap().reps, reps);
}

fn drops(set: &str, done: &[(f64, u32)]) -> Change {
    let done = done.iter().map(|&(weight, reps)| Dropped { weight: Some(kg(weight)), reps });
    Change::Drops { set: set.into(), done: done.collect() }
}

#[test]
fn what_follows_a_set_belongs_to_it() {
    let start = three();
    let record = |set: &str| Change::Record { set: set.into(), done: did(100.0, 6) };
    let replay = each(&start, vec![drops("e1s2", &[(75.0, 8)]), drops("nope", &[])]);
    let whys: Vec<Why> = replay.ignored.iter().map(|ignored| ignored.why).collect();
    assert_eq!(whys, [Why::NotDone, Why::NoSuchSet]);

    let done = each(&start, vec![record("e1s2"), drops("e1s2", &[(75.0, 8), (50.0, 12)])]);
    let set = done.workout.set("e1s2").unwrap().1.clone();
    assert_eq!(set.dropped.len(), 2);
    assert_eq!(set.dropped[1], Dropped { weight: Some(kg(50.0)), reps: 12 });
    assert_eq!(set.done, Some(did(100.0, 6)));
    // A correction of the set keeps them, new ones take their place, and nothing takes
    // them away. A set that was not done has none.
    let first = vec![record("e1s2"), drops("e1s2", &[(75.0, 8), (50.0, 12)])];
    let after = |change: Change| {
        let replay = each(&start, [first.clone(), vec![change]].concat());
        replay.workout.set("e1s2").unwrap().1.dropped.len()
    };
    assert_eq!(after(Change::Record { set: "e1s2".into(), done: did(102.5, 5) }), 2);
    assert_eq!(after(drops("e1s2", &[(75.0, 8)])), 1);
    assert_eq!(after(drops("e1s2", &[])), 0);
    assert_eq!(after(Change::Clear { set: "e1s2".into() }), 0);
    let many = vec![(10.0, 1); 21];
    assert_eq!(after(drops("e1s2", &many[..20])), 20);
    assert_eq!(after(drops("e1s2", &many)), 2);
}

#[test]
fn a_set_that_did_not_go_well_is_no_success_for_the_program() {
    let start = three();
    let observe = |observed: Observed| Change::Observe { set: "e1s2".into(), observed };
    let of = |outcome| Observed { outcome, ..Observed::default() };
    let seen = |observed: Observed| {
        let record = Change::Record { set: "e1s2".into(), done: did(100.0, 5) };
        let replay = each(&start, vec![record, observe(observed.clone()), Change::Finish]);
        assert_eq!(replay.ignored, vec![]);
        let set = replay.workout.set("e1s2").unwrap().1;
        assert_eq!((&set.observed, set.done), (&observed, Some(did(100.0, 5))));
        let done = replay.workout.done().unwrap();
        let reps = done.slots[0].sets[1].done.unwrap().reps;
        (observed.is_comparable(), reps)
    };
    assert!(Observed::default().is_empty());
    let fine =
        Observed { left: Some(2), standard_met: Some(true), setup: "seat 4".into(), outcome: None };
    assert!(!fine.is_empty());
    assert_eq!(seen(fine), (true, 5));
    // Missed reps are still strength; the others are not to be compared.
    assert_eq!(seen(of(Some(Outcome::Missed))), (true, 0));
    for outcome in [Outcome::Failed, Outcome::Assisted, Outcome::Partial] {
        assert_eq!(seen(of(Some(outcome))), (false, 0), "{outcome:?}");
    }
    let below = Observed { standard_met: Some(false), ..Observed::default() };
    assert_eq!(seen(below), (false, 0));

    let setup = |count: usize| Observed { setup: "座".repeat(count), ..Observed::default() };
    let why = |observed: Observed| {
        let replay = each(&start, vec![observe(observed)]);
        replay.ignored.first().map(|ignored| ignored.why)
    };
    assert_eq!(MAX_SETUP, 80);
    assert_eq!((why(setup(80)), why(setup(81))), (None, Some(Why::TooLong)));
    let nowhere = Change::Observe { set: "nope".into(), observed: Observed::default() };
    assert_eq!(each(&start, vec![nowhere]).ignored[0].why, Why::NoSuchSet);
}
