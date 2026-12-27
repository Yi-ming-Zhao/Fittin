//! `fittin_session`: records of random commands, sensible and not, never fail and keep
//! the promises of design D1 (openspec/changes/fittin-2-0).

mod common;

use std::collections::{BTreeMap, BTreeSet};

use common::*;
use fittin_engine::run::Performed;
use fittin_plan::program::Role;
use fittin_plan::program::sets::MAX_DROPS;
use fittin_session::{
    Change, Command, Dropped, MAX_ENTRIES, MAX_LABEL, MAX_NOTE, MAX_SETS, MAX_SETUP, Observed, On,
    Outcome, Record, Start, Why, Workout,
};

/// Small, fast and repeatable.
struct Random(u64);

impl Random {
    fn below(&mut self, limit: u64) -> u64 {
        self.0 ^= self.0 << 13;
        self.0 ^= self.0 >> 7;
        self.0 ^= self.0 << 17;
        self.0 % limit
    }

    fn one_in(&mut self, count: u64) -> bool {
        self.below(count) == 0
    }

    fn pick<T: Clone>(&mut self, from: &[T]) -> T {
        from[self.below(from.len() as u64) as usize].clone()
    }
}

const NEW_ENTRIES: [&str; 6] = ["a0", "a1", "a2", "a3", "a4", "a5"];
const NEW_SETS: [&str; 8] = ["n0", "n1", "n2", "n3", "n4", "n5", "n6", "n7"];
const EXERCISES: [&str; 4] = ["squat", "leg-press", "dip", "push-up"];

/// What the generator knows of the workout: the ids that are there now.
struct Known {
    entries: Vec<String>,
    sets: Vec<String>,
    /// The sets of each entry.
    sets_of: BTreeMap<String, Vec<String>>,
}

impl Known {
    fn of(workout: &Workout) -> Self {
        let entries = workout.entries.iter().map(|entry| entry.id.clone()).collect();
        let sets_of: BTreeMap<String, Vec<String>> = workout
            .entries
            .iter()
            .map(|entry| (entry.id.clone(), entry.sets.iter().map(|set| set.id.clone()).collect()))
            .collect();
        let sets = sets_of.values().flatten().cloned().collect();
        Self { entries, sets, sets_of }
    }
}

/// An entry that is there most of the time; otherwise a new id, a set's id or nothing.
fn entry_id(random: &mut Random, known: &Known) -> String {
    if !known.entries.is_empty() && random.below(5) > 0 {
        return random.pick(&known.entries);
    }
    match random.below(4) {
        0 if !known.sets.is_empty() => random.pick(&known.sets),
        1 => "nope".into(),
        _ => random.pick(&NEW_ENTRIES).into(),
    }
}

fn set_id(random: &mut Random, known: &Known) -> String {
    if !known.sets.is_empty() && random.below(5) > 0 {
        return random.pick(&known.sets);
    }
    match random.below(4) {
        0 if !known.entries.is_empty() => random.pick(&known.entries),
        1 => "nope".into(),
        _ => random.pick(&NEW_SETS).into(),
    }
}

fn new_entry_id(random: &mut Random, known: &Known) -> String {
    if random.one_in(5) { entry_id(random, known) } else { random.pick(&NEW_ENTRIES).into() }
}

fn new_set_id(random: &mut Random, known: &Known) -> String {
    if random.one_in(5) { set_id(random, known) } else { random.pick(&NEW_SETS).into() }
}

fn some_weight(random: &mut Random) -> Option<fittin_core::Weight> {
    (!random.one_in(4)).then(|| kg(random.below(120) as f64 * 2.5))
}

fn some_reps(random: &mut Random) -> Option<u32> {
    (!random.one_in(4)).then(|| random.below(20) as u32)
}

fn label(random: &mut Random) -> Option<String> {
    match random.below(8) {
        0 => None,
        1 => Some(String::new()),
        2 => Some("超".repeat(40)),
        3 => Some("x".repeat(41)),
        4 => Some("B".into()),
        _ => Some("A".into()),
    }
}

fn text(random: &mut Random) -> String {
    match random.below(30) {
        0 => "重".repeat(MAX_NOTE),
        1 => "x".repeat(MAX_NOTE + 1),
        2 => String::new(),
        _ => format!("note {}", random.below(100)),
    }
}

/// A change that may or may not fit the workout. `own` is the id of its command and
/// `earlier` those of the commands before it.
fn any_change(
    random: &mut Random,
    workout: &Workout,
    known: &Known,
    own: &str,
    earlier: &[String],
) -> Change {
    let exercise = |random: &mut Random| exercise(random.pick(&EXERCISES));
    // A workout that is put away is mostly restored soon.
    if workout.discarded_at.is_some() && random.one_in(3) {
        return Change::Restore;
    }
    match random.below(50) {
        0..=7 => {
            let done = Performed {
                weight: some_weight(random),
                reps: random.below(15) as u32,
                rpe: (random.one_in(3)).then(|| rpe(6.0 + random.below(9) as f64 / 2.0)),
            };
            Change::Record { set: set_id(random, known), done }
        }
        8 | 9 => Change::Clear { set: set_id(random, known) },
        10..=12 => Change::Aim {
            set: set_id(random, known),
            weight: some_weight(random),
            reps: some_reps(random),
        },
        13..=16 => {
            let entry = entry_id(random, known);
            let after = match random.below(4) {
                0 => None,
                1 => Some(set_id(random, known)),
                _ => known
                    .sets_of
                    .get(&entry)
                    .filter(|sets| !sets.is_empty())
                    .map(|sets| random.pick(sets)),
            };
            let role = if random.one_in(4) { Role::Warmup } else { Role::Work };
            let set = new_set_id(random, known);
            Change::AddSet {
                entry,
                set,
                after,
                role,
                weight: some_weight(random),
                reps: some_reps(random),
            }
        }
        17 | 18 => Change::RemoveSet { set: set_id(random, known) },
        19 | 20 => {
            let after = (!random.one_in(3)).then(|| entry_id(random, known));
            Change::AddEntry {
                entry: new_entry_id(random, known),
                after,
                exercise: exercise(random),
            }
        }
        21 => Change::RemoveEntry { entry: entry_id(random, known) },
        22 | 23 => {
            let entry = entry_id(random, known);
            let after = match random.below(4) {
                0 => None,
                1 => Some(entry.clone()),
                _ => Some(entry_id(random, known)),
            };
            Change::Move { entry, after }
        }
        24..=26 => Change::Swap {
            entry: entry_id(random, known),
            exercise: exercise(random),
            rest: new_entry_id(random, known),
        },
        27 | 28 => {
            let count = random.below(4);
            let entries = (0..count).map(|_| entry_id(random, known)).collect();
            Change::Superset { entries, label: label(random) }
        }
        29 => Change::Skip { entry: entry_id(random, known), skipped: !random.one_in(3) },
        30 => Change::SkipSet { set: set_id(random, known), skipped: !random.one_in(3) },
        31 if random.one_in(3) => {
            let role = if random.one_in(2) { Role::Warmup } else { Role::Work };
            Change::Role { set: set_id(random, known), role }
        }
        31 if random.one_in(2) => Change::Rest {
            entry: entry_id(random, known),
            seconds: random.pick(&[None, Some(30), Some(180)]),
        },
        31 | 32 => {
            let on = match random.below(3) {
                0 => On::Workout,
                1 => On::Entry(entry_id(random, known)),
                _ => On::Set(set_id(random, known)),
            };
            Change::Note { on, text: text(random) }
        }
        33 => Change::StartedAt { at: random.below(1_000_000) as i64 - 500_000 },
        34 | 35 => Change::Finish,
        36 => Change::Reopen,
        37 => Change::Discard,
        38 | 39 => Change::Restore,
        40..=42 => {
            let count = if random.one_in(12) { MAX_DROPS + 1 } else { random.below(4) as usize };
            let dropped = |random: &mut Random| Dropped {
                weight: some_weight(random),
                reps: random.below(15) as u32,
            };
            let done = (0..count).map(|_| dropped(random)).collect();
            Change::Drops { set: set_id(random, known), done }
        }
        43 => {
            let observed = Observed {
                left: some_reps(random),
                outcome: random.pick(&[None, Some(Outcome::Missed), Some(Outcome::Assisted)]),
                standard_met: random.pick(&[None, Some(true), Some(false)]),
                setup: "x".repeat(random.pick(&[0, 8, MAX_SETUP, MAX_SETUP + 1])),
            };
            Change::Observe { set: set_id(random, known), observed }
        }
        _ => {
            let command = match random.below(8) {
                0 => own.to_string(),
                1 => "k999".into(),
                2 => "nope".into(),
                3 | 4 => workout.undo.clone().unwrap_or_else(|| "nope".into()),
                _ if !earlier.is_empty() => random.pick(earlier),
                _ => "nope".into(),
            };
            Change::Undo { command }
        }
    }
}

/// Many sets of one exercise, or many exercises, at once: to reach the limits.
fn burst(random: &mut Random, known: &Known, own: &str) -> Vec<Change> {
    let entry = entry_id(random, known);
    let entries = random.one_in(2);
    (0..MAX_SETS + 5)
        .map(|number| {
            let id = format!("{own}-{number}");
            if entries {
                Change::AddEntry { entry: id, after: None, exercise: exercise("dip") }
            } else {
                Change::AddSet {
                    entry: entry.clone(),
                    set: id,
                    after: None,
                    role: Role::Work,
                    weight: None,
                    reps: Some(5),
                }
            }
        })
        .collect()
}

fn kind(change: &Change) -> &'static str {
    match change {
        Change::Record { .. } => "record",
        Change::Clear { .. } => "clear",
        Change::Aim { .. } => "aim",
        Change::AddSet { .. } => "add_set",
        Change::RemoveSet { .. } => "remove_set",
        Change::AddEntry { .. } => "add_entry",
        Change::RemoveEntry { .. } => "remove_entry",
        Change::Move { .. } => "move",
        Change::Swap { .. } => "swap",
        Change::Superset { .. } => "superset",
        Change::Skip { .. } => "skip",
        Change::SkipSet { .. } => "skip_set",
        Change::Rest { .. } => "rest",
        Change::Role { .. } => "role",
        Change::Note { .. } => "note",
        Change::Drops { .. } => "drops",
        Change::Observe { .. } => "observe",
        Change::StartedAt { .. } => "started_at",
        Change::Finish => "finish",
        Change::Reopen => "reopen",
        Change::Discard => "discard",
        Change::Restore => "restore",
        Change::Undo { .. } => "undo",
    }
}

/// The promises that hold for every workout, whatever the commands were.
fn check_workout(workout: &Workout) {
    assert!(workout.entries.len() <= MAX_ENTRIES);
    let mut entries = BTreeSet::new();
    let mut sets = BTreeSet::new();
    for entry in &workout.entries {
        assert!(entries.insert(entry.id.as_str()), "entry {} twice", entry.id);
        assert!(entry.sets.len() <= MAX_SETS);
        for set in &entry.sets {
            assert!(sets.insert(set.id.as_str()), "set {} twice", set.id);
            // A set is done at a time, and only when it is done.
            assert_eq!(set.done.is_some(), set.done_at.is_some(), "{}", set.id);
            // A set is done or skipped, never both.
            assert!(!(set.skipped && set.done.is_some()), "{}", set.id);
            // Drops follow a set that is done.
            assert!(set.dropped.is_empty() || set.done.is_some(), "{}", set.id);
            assert!(set.dropped.len() <= MAX_DROPS);
            assert!(set.observed.setup.chars().count() <= MAX_SETUP);
            assert!(set.note.chars().count() <= MAX_NOTE);
            // Only a planned set can be a back-off.
            if set.planned.is_none() {
                assert_eq!(set.back_off, None);
            }
        }
        // A removed planned set keeps its id, and its place is a set of its exercise
        // while that is still the planned slot.
        for removed in &entry.removed {
            assert!(sets.insert(removed.id.as_str()), "set {} twice", removed.id);
        }
        if entry.slot.is_some() {
            for before in entry.removed.iter().filter_map(|removed| removed.before.as_deref()) {
                let shown = entry.sets.iter().any(|set| set.id == before);
                assert!(shown || entry.removed.iter().any(|removed| removed.id == before));
            }
        }
        assert!(entry.note.chars().count() <= MAX_NOTE);
        assert!(entry.superset.as_ref().is_none_or(|label| label.chars().count() <= MAX_LABEL));
        // An exercise done in place of the planned one is not the planned slot, and
        // none of its sets has a plan.
        if entry.swapped_from.is_some() {
            assert_eq!(entry.slot, None);
            assert!(entry.sets.iter().all(|set| set.planned.is_none()));
        }
    }
    assert!(workout.note.chars().count() <= MAX_NOTE);
}

#[derive(Default)]
struct Seen {
    applied: BTreeMap<&'static str, usize>,
    ignored: BTreeMap<String, usize>,
    commands: usize,
    repeated: usize,
    undos_checked: usize,
    left_out_checked: usize,
}

/// One record of `count` random commands, with every promise checked on the way.
fn any_record(random: &mut Random, number: usize, count: usize, seen: &mut Seen) {
    let start = match random.below(3) {
        0 => Start { at: 5, ..Start::default() },
        _ => three(),
    };
    let mut record = Record::new(format!("w{number}"), start);
    let mut shown = vec![record.workout()];
    for index in 0..count {
        let workout = record.workout();
        let known = Known::of(&workout);
        let earlier: Vec<String> =
            record.commands.iter().map(|command| command.id.clone()).collect();
        // Now and then a command that was sent before arrives again.
        if !earlier.is_empty() && random.one_in(8) {
            let again = random.pick(&record.commands);
            let changed =
                Command { at: again.at + 1, changes: vec![Change::Finish], ..again.clone() };
            assert!(!record.push(if random.one_in(2) { again } else { changed }));
            assert_eq!(record.workout(), workout);
            seen.repeated += 1;
            continue;
        }
        let own = format!("k{index}");
        let changes = if random.one_in(40) {
            burst(random, &known, &own)
        } else {
            (0..1 + random.below(3))
                .map(|_| any_change(random, &workout, &known, &own, &earlier))
                .collect()
        };
        let command = command(&own, index as i64 * 1_000, changes);
        assert!(record.push(command.clone()));
        seen.commands += 1;
        let replay = record.replay();
        // The last command counts: what it did is what was not ignored.
        let ignored: Vec<usize> = replay
            .ignored
            .iter()
            .filter(|ignored| ignored.command == own)
            .map(|ignored| ignored.change)
            .collect();
        for (place, change) in command.changes.iter().enumerate() {
            if !ignored.contains(&place) {
                *seen.applied.entry(kind(change)).or_default() += 1;
            }
        }
        for ignored in replay.ignored.iter().filter(|ignored| ignored.command == own) {
            let change = &command.changes[ignored.change];
            *seen.ignored.entry(format!("{} {:?}", kind(change), ignored.why)).or_default() += 1;
        }
        check_workout(&replay.workout);
        shown.push(replay.workout);
    }

    // The same record gives the same replay, and so does a copy read back from JSON.
    let replay = record.replay();
    assert_eq!(record.replay(), replay);
    let read: Record = serde_json::from_str(&serde_json::to_string(&record).unwrap()).unwrap();
    assert_eq!(read, record);
    assert_eq!(read.replay(), replay);
    let workout: Workout =
        serde_json::from_str(&serde_json::to_string(&replay.workout).unwrap()).unwrap();
    assert_eq!(workout, replay.workout);
    // Killed after any command, the next start shows what was shown then.
    assert_eq!(shown.len(), record.commands.len() + 1);
    for (count, workout) in shown.iter().enumerate() {
        let prefix = Record { commands: record.commands[..count].to_vec(), ..record.clone() };
        assert_eq!(prefix.workout(), *workout);
    }
    // Every command a second time changes nothing.
    let mut twice = record.clone();
    for command in &record.commands {
        assert!(!twice.push(command.clone()));
    }
    assert_eq!(twice, record);

    // Every ignored change names a change of a command that is there.
    for ignored in &replay.ignored {
        let command = record.commands.iter().find(|command| command.id == ignored.command).unwrap();
        assert!(ignored.change < command.changes.len());
    }

    // An ignored change did nothing: without it the workout is the same.
    if let Some(ignored) = replay.ignored.first() {
        let mut without = record.clone();
        let command = without.commands.iter_mut().find(|command| command.id == ignored.command);
        let removed = command.unwrap().changes.remove(ignored.change);
        let other = without.workout();
        if matches!(removed, Change::Undo { .. }) {
            assert_eq!(
                Workout { undo: None, ..other },
                Workout { undo: None, ..replay.workout.clone() }
            );
        } else {
            assert_eq!(other, replay.workout);
        }
        seen.left_out_checked += 1;
    }

    // Undo takes back the whole command, as if it had never been there; undoing the undo
    // brings it back.
    if let Some(last) = replay.workout.undo.clone() {
        let command = record.commands.iter().find(|command| command.id == last).unwrap();
        assert!(command.changes.iter().all(|change| !matches!(change, Change::Undo { .. })));
        // It did something.
        let ignored = replay.ignored.iter().filter(|ignored| ignored.command == last).count();
        assert!(ignored < command.changes.len());
        let mut undone = record.clone();
        assert!(undone.push(fittin_session::Command {
            id: "undo".into(),
            at: 0,
            changes: vec![Change::Undo { command: last.clone() }],
        }));
        let mut never = record.clone();
        never.commands.retain(|command| command.id != last);
        assert_eq!(undone.workout(), never.workout());
        check_workout(&undone.workout());
        assert_ne!(undone.workout().undo, Some(last));
        undone.push(fittin_session::Command {
            id: "redo".into(),
            at: 0,
            changes: vec![Change::Undo { command: "undo".into() }],
        });
        assert_eq!(undone.workout(), replay.workout);
        seen.undos_checked += 1;
    }
}

#[test]
fn any_commands_give_a_workout_that_keeps_every_promise() {
    let mut random = Random(0x2545_F491_4F6C_DD1D);
    let mut seen = Seen::default();
    for number in 0..300 {
        let count = 5 + random.below(36) as usize;
        any_record(&mut random, number, count, &mut seen);
    }
    // The run did reach what it is meant to shake.
    let applied = |kind: &str| seen.applied.get(kind).copied().unwrap_or(0);
    let ignored = |why: Why| {
        let suffix = format!(" {why:?}");
        seen.ignored
            .iter()
            .filter(|(key, _)| key.ends_with(&suffix))
            .map(|(_, count)| count)
            .sum::<usize>()
    };
    for kind in [
        "record",
        "clear",
        "aim",
        "add_set",
        "remove_set",
        "add_entry",
        "remove_entry",
        "move",
        "swap",
        "superset",
        "skip",
        "skip_set",
        "note",
        "drops",
        "observe",
        "started_at",
        "finish",
        "reopen",
        "discard",
        "restore",
        "undo",
    ] {
        assert!(applied(kind) >= 50, "{kind} applied {} times: {:?}", applied(kind), seen.applied);
    }
    for why in [
        Why::NoSuchSet,
        Why::NoSuchEntry,
        Why::NoSuchCommand,
        Why::IdTaken,
        Why::TooMany,
        Why::TooLong,
        Why::Discarded,
        Why::NotDiscarded,
        Why::NotFinished,
        Why::AlreadyFinished,
        Why::NothingLeft,
        Why::AlreadyDone,
        Why::NotDone,
    ] {
        assert!(ignored(why) >= 10, "{why:?} {} times: {:?}", ignored(why), seen.ignored);
    }
    // Both limits, and a swap to an entry id that is taken.
    for both in ["add_set TooMany", "add_entry TooMany", "swap IdTaken"] {
        assert!(seen.ignored.get(both).copied().unwrap_or(0) >= 3, "{both}: {:?}", seen.ignored);
    }
    assert!(seen.commands > 5_000 && seen.repeated > 600, "{} {}", seen.commands, seen.repeated);
    let (undos, left_out) = (seen.undos_checked, seen.left_out_checked);
    assert!(undos > 250 && left_out > 250, "{undos} {left_out}");
}

/// Whether `change` names the set `gone` (but for a note), swaps its exercise, or takes
/// back the command `special`.
fn touches(change: &Change, gone: &str, entry: &str, special: &str) -> bool {
    match change {
        Change::Record { set, .. }
        | Change::Clear { set }
        | Change::Aim { set, .. }
        | Change::RemoveSet { set } => set == gone,
        Change::AddSet { after, .. } => after.as_deref() == Some(gone),
        Change::Swap { entry: swapped, .. } => swapped == entry,
        Change::Undo { command } => command == special,
        _ => false,
    }
}

/// A planned set the lifter removed goes to the engine as if it had been left not done,
/// whatever else happens to the workout before and after, unless its exercise is swapped.
#[test]
fn removing_a_planned_set_gives_the_engine_what_leaving_it_not_done_gives() {
    let mut random = Random(0x9E37_79B9_7F4A_7C15);
    let start = three();
    let planned: Vec<(String, String)> = start
        .entries
        .iter()
        .flat_map(|entry| entry.sets.iter().map(|set| (entry.id.clone(), set.id.clone())))
        .collect();
    let mut effective = 0;
    for _ in 0..300 {
        let (entry, gone) = random.pick(&planned);
        let mut removed = Record::new("w", start.clone());
        let mut left = Record::new("w", start.clone());
        let count = 3 + random.below(30) as usize;
        let at = random.below(count as u64) as usize;
        let special = format!("k{at}");
        for index in 0..count {
            let own = format!("k{index}");
            let (one, other) = if index == at {
                let set = gone.clone();
                (vec![Change::RemoveSet { set: set.clone() }], vec![Change::Clear { set }])
            } else {
                let workout = removed.workout();
                let known = Known::of(&workout);
                let earlier: Vec<String> =
                    removed.commands.iter().map(|command| command.id.clone()).collect();
                let changes: Vec<Change> = (0..1 + random.below(3))
                    .map(|_| any_change(&mut random, &workout, &known, &own, &earlier))
                    .filter(|change| !touches(change, &gone, &entry, &special))
                    .collect();
                (changes.clone(), changes)
            };
            removed.push(command(&own, index as i64 * 1_000, one));
            left.push(command(&own, index as i64 * 1_000, other));
        }
        let end = vec![Change::Restore, Change::Finish];
        removed.push(command("end", 1_000_000, end.clone()));
        left.push(command("end", 1_000_000, end));

        let (one, other) = (removed.workout(), left.workout());
        assert!(one.done().is_some());
        assert_eq!(one.done(), other.done());
        check_workout(&one);
        let read: Record = serde_json::from_str(&serde_json::to_string(&removed).unwrap()).unwrap();
        assert_eq!(read.workout(), one);
        let read: Workout = serde_json::from_str(&serde_json::to_string(&one).unwrap()).unwrap();
        assert_eq!(read, one);
        if one.set(&gone).is_none() && one.entries.iter().any(|entry| !entry.removed.is_empty()) {
            effective += 1;
        }
        // Undone, the removal leaves the workout as undoing the clear does.
        for record in [&mut removed, &mut left] {
            record.push(command(
                "undo",
                2_000_000,
                vec![Change::Undo { command: special.clone() }],
            ));
        }
        assert_eq!(removed.workout(), left.workout());
    }
    assert!(effective > 150, "{effective}");
}
