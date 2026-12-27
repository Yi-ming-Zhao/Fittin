//! `fittin_session::merge`: a workout that two devices changed without knowing of each other
//! loses no set.

mod common;

use common::*;
use fittin_plan::program::Role;
use fittin_session::merge::{Beside, Placed, Wrote, held, keep_beside};
use fittin_session::{Change, Command, On, Record, Start, Workout};

fn record(set: &str, weight: f64) -> Change {
    Change::Record { set: set.into(), done: did(weight, 5) }
}

/// Two exercises of three sets, `e1s1` to `e2s3`.
fn start() -> Start {
    let exercise = |id: &str, name: &str, weight: f64| {
        let sets = (1..=3)
            .map(|n| set(&format!("{id}s{n}"), Role::Work, planned(weight, 5), None))
            .collect();
        entry(id, name, None, sets)
    };
    let entries = vec![exercise("e1", "squat", 100.0), exercise("e2", "bench", 80.0)];
    Start { entries, ..Start::default() }
}

/// The commands as the server has them, and what is kept beside the workout after each.
#[derive(Default)]
struct Account {
    commands: Vec<Placed>,
    kept: Vec<Beside>,
}

impl Account {
    fn add(&mut self, device: &str, base: u64, changes: Vec<Change>) -> &mut Self {
        let seq = self.commands.len() as u64 + 1;
        let command = Command { id: format!("c{seq}"), at: seq as i64 * 1000, changes };
        self.commands.push(Placed { command, seq, device: device.into(), base });
        keep_beside("w", &start(), &self.commands, &mut self.kept);
        self
    }

    fn workout(&self) -> Workout {
        let mut record = Record::new("w", start());
        let held = held(&self.commands);
        for (command, _) in self.commands.iter().zip(held).filter(|(_, held)| !held) {
            record.push(command.command.clone());
        }
        record.workout()
    }

    fn weight(&self, set: &str) -> Option<f64> {
        let workout = self.workout();
        workout.set(set)?.1.done?.weight.map(|weight| weight.value())
    }

    fn beside(&self) -> Vec<(String, String, String)> {
        let text = |wrote: &Wrote| match wrote {
            Wrote::Set { exercise, number, role, done, .. } => {
                let kind = if *role == Role::Work { "" } else { "warm-up " };
                let weight = done.weight.map(|weight| weight.value()).unwrap_or_default();
                format!("{} {kind}{number}: {weight} x {}", exercise.id, done.reps)
            }
            Wrote::Note(text) => text.clone(),
        };
        self.kept.iter().map(|b| (b.name(), b.device.clone(), text(&b.wrote))).collect()
    }
}

fn one(name: &str, device: &str, wrote: &str) -> Vec<(String, String, String)> {
    vec![(name.into(), device.into(), wrote.into())]
}

#[test]
fn different_sets_add_up() {
    let mut account = Account::default();
    account.add("a", 0, vec![record("e1s1", 100.0)]);
    account.add("b", 0, vec![record("e1s2", 102.5)]);
    account.add("a", 0, vec![record("e2s1", 80.0)]);
    let sets = ["e1s1", "e1s2", "e2s1"].map(|set| account.weight(set).unwrap());
    assert_eq!(sets, [100.0, 102.5, 80.0]);
    assert!(account.beside().is_empty());
}

#[test]
fn the_same_set_on_two_devices_is_kept_twice() {
    let mut account = Account::default();
    account.add("a", 0, vec![record("e1s2", 100.0)]);
    account.add("b", 0, vec![record("e1s2", 102.5)]);
    assert_eq!(account.weight("e1s2"), Some(102.5));
    assert_eq!(account.beside(), one("set:set:e1s2", "a", "squat 2: 100 x 5"));
    assert_eq!((account.kept[0].seq, account.kept[0].at), (1, 1000));
    // Going on with the workout, having read both, does not choose for the lifter.
    account.add("b", 2, vec![record("e1s3", 100.0)]);
    assert_eq!(account.beside().len(), 1);
    // The same number after all: nothing to look at.
    account.add("b", 3, vec![record("e1s2", 100.0)]);
    assert!(account.beside().is_empty());
}

#[test]
fn the_same_numbers_on_two_devices_are_one_set() {
    let mut account = Account::default();
    account.add("a", 0, vec![record("e1s1", 100.0)]);
    account.add("b", 0, vec![record("e1s1", 100.0)]);
    assert!(account.beside().is_empty());
}

#[test]
fn a_correction_by_somebody_who_knew_is_no_conflict() {
    let mut account = Account::default();
    account.add("a", 0, vec![record("e1s1", 100.0)]);
    account.add("b", 1, vec![record("e1s1", 105.0)]);
    account.add("a", 1, vec![record("e1s2", 100.0)]);
    assert_eq!(account.weight("e1s1"), Some(105.0));
    assert!(account.beside().is_empty(), "a had not touched the set again: {:?}", account.beside());
}

#[test]
fn a_set_whose_exercise_is_gone_is_kept_beside() {
    let gone = [
        Change::RemoveEntry { entry: "e1".into() },
        Change::RemoveSet { set: "e1s1".into() },
        Change::Swap { entry: "e1".into(), exercise: exercise("leg-press"), rest: "r".into() },
    ];
    for change in gone {
        for first in [true, false] {
            let mut account = Account::default();
            if first {
                account.add("a", 0, vec![change.clone()]);
                account.add("b", 0, vec![record("e1s1", 100.0)]);
            } else {
                account.add("b", 0, vec![record("e1s1", 100.0)]);
                account.add("a", 0, vec![change.clone()]);
            }
            let workout = account.workout();
            let there = workout.set("e1s1").is_some_and(|(entry, set)| {
                entry.exercise.id == "squat" && set.done == Some(did(100.0, 5))
            });
            let beside = account.beside() == one("set:set:e1s1", "b", "squat 1: 100 x 5");
            assert!(there != beside, "{change:?}, first: {first}: {:?}", account.beside());
        }
    }
}

#[test]
fn a_set_that_was_cleared_elsewhere_is_kept_beside() {
    let mut account = Account::default();
    account.add("a", 0, vec![record("e1s1", 100.0)]);
    account.add("b", 1, vec![record("e1s1", 105.0)]);
    account.add("a", 1, vec![Change::Clear { set: "e1s1".into() }]);
    assert_eq!(account.weight("e1s1"), None);
    assert_eq!(account.beside(), one("set:set:e1s1", "b", "squat 1: 105 x 5"));
}

#[test]
fn a_workout_somebody_still_trains_in_is_not_put_away() {
    let mut account = Account::default();
    account.add("a", 0, vec![record("e1s1", 100.0)]);
    account.add("a", 0, vec![Change::Discard]);
    assert_eq!(held(&account.commands), [false, false]);
    account.add("b", 1, vec![record("e1s2", 100.0)]);
    assert_eq!(held(&account.commands), [false, true, false]);
    assert_eq!(account.workout().discarded_at, None);
    assert_eq!(account.weight("e1s2"), Some(100.0));
    // Who knows of both can put it away.
    account.add("b", 3, vec![Change::Discard]);
    assert_eq!(held(&account.commands), [false, true, false, false]);
    assert_eq!(account.workout().discarded_at, Some(4000));
}

#[test]
fn put_away_on_both_devices_is_put_away() {
    let mut account = Account::default();
    account.add("a", 0, vec![Change::Discard]);
    account.add("b", 0, vec![Change::Discard]);
    assert_eq!(held(&account.commands), [false, false]);
    assert!(account.workout().discarded_at.is_some());
}

#[test]
fn notes_are_kept_like_sets() {
    let note = |on: On, text: &str| vec![Change::Note { on, text: text.into() }];
    let mut account = Account::default();
    account.add("a", 0, note(On::Workout, "tired"));
    account.add("b", 0, note(On::Workout, "strong"));
    account.add("a", 0, note(On::Entry("e1".into()), "belt"));
    account.add("a", 0, note(On::Set("e1s1".into()), "slow"));
    let workout = account.workout();
    assert_eq!(workout.note, "strong");
    assert_eq!(workout.entry("e1").unwrap().note, "belt");
    assert_eq!(workout.set("e1s1").unwrap().1.note, "slow");
    assert_eq!(account.beside(), one("note", "a", "tired"));
}

#[test]
fn of_every_device_the_last_word_is_kept() {
    let mut account = Account::default();
    account.add("a", 0, vec![record("e1s1", 100.0)]);
    account.add("b", 0, vec![record("e1s1", 102.5)]);
    account.add("a", 0, vec![record("e1s1", 97.5)]);
    assert_eq!(account.weight("e1s1"), Some(97.5));
    assert_eq!(account.beside(), one("set:set:e1s1", "b", "squat 1: 102.5 x 5"));
    account.add("c", 0, vec![record("e1s1", 90.0)]);
    let kept: Vec<_> = account.beside().into_iter().map(|(_, device, _)| device).collect();
    assert_eq!(kept, ["b", "a"]);
}

#[test]
fn a_third_device_loses_nothing_of_the_other_two() {
    let mut account = Account::default();
    account.add("a", 0, vec![record("e1s1", 100.0)]);
    account.add("b", 0, vec![record("e1s2", 100.0)]);
    account.add("c", 0, vec![record("e1s1", 90.0)]);
    assert_eq!(account.beside(), one("set:set:e1s1", "a", "squat 1: 100 x 5"));
}

#[test]
fn what_a_device_kept_beside_goes_when_it_wrote_again_without_reading_the_others() {
    let kept = |known: &[(&str, u64, &str, f64)]| {
        let mut account = Account::default();
        for &(device, base, set, weight) in known {
            account.add(device, base, vec![record(set, weight)]);
        }
        account.beside().into_iter().map(|(_, device, text)| (device, text)).collect::<Vec<_>>()
    };
    let is = |device: &str, text: &str| vec![(device.to_string(), text.to_string())];
    let first = [("a", 0, "e1s1", 100.0), ("b", 0, "e1s1", 102.5)];
    assert_eq!(kept(&first), is("a", "squat 1: 100 x 5"));
    // It read what the other did and went on: both numbers are still there to choose from.
    let read = [first[0], first[1], ("a", 2, "e1s2", 100.0)];
    assert_eq!(kept(&read), is("a", "squat 1: 100 x 5"));
    // It has only heard that its own set arrived.
    let own = [first[0], first[1], ("a", 1, "e1s1", 97.5)];
    assert_eq!(kept(&own), is("b", "squat 1: 102.5 x 5"));
    // The last it read of the other it knew before its first number, too.
    let before = [
        ("b", 0, "e2s1", 80.0),
        ("a", 1, "e1s1", 100.0),
        ("b", 1, "e1s1", 102.5),
        ("a", 1, "e1s1", 97.5),
    ];
    assert_eq!(kept(&before), is("b", "squat 1: 102.5 x 5"));
}

/// Small, fast and repeatable.
struct Random(u64);

impl Random {
    fn below(&mut self, limit: u64) -> u64 {
        self.0 ^= self.0 << 13;
        self.0 ^= self.0 >> 7;
        self.0 ^= self.0 << 17;
        self.0 % limit
    }
}

/// A random change that fits the workout as a device sees it.
fn change(random: &mut Random, workout: &Workout, new: &str) -> Change {
    let sets: Vec<_> = workout.entries.iter().flat_map(|entry| &entry.sets).collect();
    let entries = &workout.entries;
    if sets.is_empty() || entries.is_empty() {
        return Change::AddEntry { entry: new.into(), after: None, exercise: exercise("dip") };
    }
    let set = sets[random.below(sets.len() as u64) as usize].id.clone();
    let entry = entries[random.below(entries.len() as u64) as usize].id.clone();
    match random.below(16) {
        0..=7 => record(&set, 50.0 + 2.5 * random.below(40) as f64),
        8 => Change::Clear { set },
        9 => Change::RemoveSet { set },
        10 => Change::RemoveEntry { entry },
        11 => Change::Swap { entry, exercise: exercise("leg-press"), rest: new.into() },
        12 => Change::Note { on: On::Set(set), text: format!("note {}", random.below(5)) },
        13 => Change::Discard,
        14 => Change::Move { entry, after: None },
        _ => Change::AddSet {
            entry,
            set: new.into(),
            after: None,
            role: Role::Work,
            weight: None,
            reps: None,
        },
    }
}

/// Every set a device showed and nobody changed knowingly is in the workout or beside it.
#[test]
fn whatever_two_devices_do_no_set_is_lost() {
    let mut random = Random(20_261_227);
    let (mut merged, mut kept) = (0, 0);
    for round in 0..400 {
        // What both devices know, then what each does alone.
        let mut account = Account::default();
        let common = random.below(4);
        let shown = |account: &Account, device: &str| {
            let mut record = Record::new("w", start());
            for placed in &account.commands {
                if placed.seq <= common || placed.device == device {
                    record.push(placed.command.clone());
                }
            }
            record.workout()
        };
        for step in 0..common + 4 + random.below(8) {
            let (device, base) = if step < common {
                ("a", step)
            } else {
                (["a", "b"][random.below(2) as usize], common)
            };
            let change = change(&mut random, &shown(&account, device), &format!("n{step}"));
            account.add(device, base, vec![change]);
        }
        let before = shown(&account, "nobody");
        let result = account.workout();
        let is = |workout: &Workout, exercise: &str, set: &fittin_session::Set| {
            workout.set(&set.id).is_some_and(|(entry, there)| {
                entry.exercise.id == exercise && there.done == set.done
            })
        };
        for device in ["a", "b"] {
            let workout = shown(&account, device);
            for entry in &workout.entries {
                for set in entry.sets.iter().filter(|set| set.done.is_some()) {
                    if is(&before, &entry.exercise.id, set) {
                        continue;
                    }
                    if is(&result, &entry.exercise.id, set) {
                        merged += 1;
                        continue;
                    }
                    let beside = account.kept.iter().any(|beside| {
                        beside.device == device
                            && beside.on == On::Set(set.id.clone())
                            && matches!(&beside.wrote, Wrote::Set { done, .. } if Some(*done) == set.done)
                    });
                    assert!(beside, "round {round}: {} of {device} is lost", set.id);
                    kept += 1;
                }
            }
        }
    }
    assert!(merged > 300 && kept > 100, "the test saw too little: {merged} and {kept}");
}
