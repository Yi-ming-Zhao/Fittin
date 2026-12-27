//! The rest since the set done last (`Workout::rest`).

mod common;

use common::*;
use fittin_session::{Change, Replay, Start, Why};

fn rest(entry: &str, seconds: Option<u32>) -> Change {
    Change::Rest { entry: entry.into(), seconds }
}

/// The set the rest is after, when it was done, and how long the rest is meant to be.
fn now(replay: &Replay) -> Option<(&str, i64, Option<u32>)> {
    replay.workout.rest().map(|rest| {
        assert!(rest.entry.sets.iter().any(|set| set.id == rest.set.id));
        (rest.set.id.as_str(), rest.since, rest.planned)
    })
}

/// The squat with 180 s of rest, the bench with 150 s, both as in [`three`], no superset.
fn timed() -> Start {
    let mut start = three();
    start.entries[0].rest_seconds = Some(180);
    start.entries[1].rest_seconds = Some(150);
    start.entries[1].superset = None;
    start
}

#[test]
fn it_counts_from_the_set_done_last_until_nothing_is_left_to_do() {
    let start = timed();
    assert_eq!(now(&each(&start, vec![])), None);
    let first = complete("e1s2", did(100.0, 5));
    let second = complete("e1s3", did(100.0, 5));
    assert_eq!(now(&each(&start, vec![first.clone()])), Some(("e1s2", 10_000, Some(180))));
    let both = vec![first.clone(), second.clone()];
    assert_eq!(now(&each(&start, both.clone())), Some(("e1s3", 20_000, Some(180))));
    // Not the last one on the list: the one done last. A correction does not start it again.
    let back = vec![second.clone(), first.clone(), complete("e1s3", did(100.0, 4))];
    assert_eq!(now(&each(&start, back)), Some(("e1s2", 20_000, Some(180))));
    // Taken back, the set before it counts again.
    let undone = play(&start, vec![vec![first.clone()], vec![second], vec![undo("c1")]]);
    assert_eq!(now(&undone), Some(("e1s2", 10_000, Some(180))));
    // Of sets recorded together, the later one.
    let warm = vec![complete("e1s1", did(60.0, 5)), first];
    assert_eq!(now(&play(&start, vec![warm])), Some(("e1s2", 10_000, Some(180))));

    // Every set done, skipped, or of a skipped exercise: there is nothing to rest for.
    let skip = |set: &str| Change::SkipSet { set: set.into(), skipped: true };
    let mut all: Vec<Change> = both;
    all.extend([skip("e1s1"), Change::Skip { entry: "e2".into(), skipped: true }]);
    all.extend([skip("e3s1"), skip("e3s2")]);
    assert_eq!(now(&each(&start, all.clone())), Some(("e1s3", 20_000, Some(180))));
    all.push(skip("e1s4"));
    assert_eq!(now(&each(&start, all)), None);
}

#[test]
fn a_workout_that_is_finished_or_put_away_has_no_rest() {
    let start = timed();
    for (end, back) in [(Change::Finish, Change::Reopen), (Change::Discard, Change::Restore)] {
        let set = complete("e1s2", did(100.0, 5));
        assert_eq!(now(&each(&start, vec![set.clone(), end.clone()])), None);
        let again = each(&start, vec![set, end, back]);
        assert_eq!(now(&again), Some(("e1s2", 10_000, Some(180))));
    }
}

#[test]
fn a_warm_up_needs_a_minute_at_most() {
    let warm = vec![complete("e1s1", did(60.0, 5))];
    assert_eq!(now(&each(&timed(), warm.clone())), Some(("e1s1", 10_000, Some(60))));
    let mut short = warm.clone();
    short.push(rest("e1", Some(45)));
    assert_eq!(now(&each(&timed(), short)), Some(("e1s1", 10_000, Some(45))));
    let mut none = warm;
    none.push(rest("e1", None));
    assert_eq!(now(&each(&timed(), none)), Some(("e1s1", 10_000, None)));
}

#[test]
fn the_lifter_changes_how_long_it_is_meant_to_be() {
    let start = timed();
    let set = complete("e1s2", did(100.0, 5));
    let replay = each(&start, vec![set.clone(), rest("e1", Some(240)), rest("nope", Some(1))]);
    assert_eq!(now(&replay), Some(("e1s2", 10_000, Some(240))));
    assert_eq!(whys(&replay), [Why::NoSuchEntry]);
    assert_eq!(replay.workout.undo.as_deref(), Some("c1"));
    // The other exercises keep theirs.
    let seconds: Vec<_> = replay.workout.entries.iter().map(|entry| entry.rest_seconds).collect();
    assert_eq!(seconds, [Some(240), Some(150), None]);
    let undone = play(&start, vec![vec![set], vec![rest("e1", Some(240))], vec![undo("c1")]]);
    assert_eq!(now(&undone), Some(("e1s2", 10_000, Some(180))));
}

#[test]
fn in_a_superset_the_lifter_rests_after_the_last_exercise_of_the_round() {
    let mut start = timed();
    start.entries[0].superset = Some("A".into());
    start.entries[1].superset = Some("A".into());
    let squat = complete("e1s2", did(100.0, 5));
    let bench = complete("e2s1", did(80.0, 1));
    let straight_on = each(&start, vec![squat.clone()]);
    assert_eq!(now(&straight_on), Some(("e1s2", 10_000, None)));
    let round = each(&start, vec![squat.clone(), bench]);
    assert_eq!(now(&round), Some(("e2s1", 20_000, Some(150))));
    // Nothing is left of the partner, or it is left out today: then it is a rest.
    let skip = |set: &str| Change::SkipSet { set: set.into(), skipped: true };
    let mut alone = vec![skip("e2s1"), skip("e2s2"), squat.clone()];
    assert_eq!(now(&each(&start, alone.clone())), Some(("e1s2", 30_000, None)));
    alone.push(skip("e2s3"));
    assert_eq!(now(&each(&start, alone)), Some(("e1s2", 30_000, Some(180))));
    let out = vec![squat, Change::Skip { entry: "e2".into(), skipped: true }];
    assert_eq!(now(&each(&start, out)), Some(("e1s2", 10_000, Some(180))));
}
