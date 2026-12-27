//! Devices that did anything at all and sync in any order end with the same data, and no
//! command of a workout is lost.

mod common;

use std::collections::BTreeSet;

use common::{Device, Random, Server, exercise, kg, named, program, started};
use fittin_body::Measurement;
use fittin_cardio::{Activity, Icon, Metric, Metrics, Names, Record, Source};
use fittin_core::{Gym, WeightUnit};
use fittin_engine::run::{self, Checkpoint, Performed};
use fittin_plan::program::Role;
use fittin_session::{Change, Command, On};
use fittin_store::Store;
use fittin_store::runs::Run;
use fittin_sync::{Choice, SyncError, answer, conflicts, next, replaced, settle};
use serde_json::{Value, json};

/// Does one random thing the app can do.
fn act(random: &mut Random, device: &mut Device, new: &str) {
    device.now += 1 + random.below(50) as i64;
    let now = device.now;
    let store = &mut device.store;
    let programs = ["p1".to_string(), "p2".to_string()];
    match random.below(24) {
        0 => {
            let gym = Gym::standard(&format!("gym {}", random.below(4)), WeightUnit::Kg).unwrap();
            store.save_gym(&format!("gym:{}", random.below(3)), &gym, now).unwrap();
        }
        1 => drop(store.delete_gym(&format!("gym:{}", random.below(3)), now).unwrap()),
        2 => {
            let value = random.below(3).to_string();
            let key = ["rest:squat", "unit", "language"][random.below(3)];
            store.set_setting(key, &value, now).unwrap();
        }
        3 => {
            let mut changed = program(random.pick(&programs));
            changed.name.text = format!("name {}", random.below(4));
            store.save_program(&changed, now).unwrap();
        }
        4 => drop(store.delete_program(random.pick(&programs), now).unwrap()),
        5 => {
            let id = random.pick(&programs).to_string();
            if let Some(version) = store.newest_program_version(&id).unwrap() {
                let run = Run {
                    id: format!("run:{new}"),
                    program_id: id,
                    program_version: version,
                    checkpoint: Checkpoint::default(),
                    started_at_ms: now,
                    ended_at_ms: None,
                    active: false,
                };
                assert!(store.add_run(&run).unwrap());
                store.set_active_run(Some(&run.id)).unwrap();
            }
        }
        6 => {
            if let Some(run) = store.active_run_id().unwrap() {
                match random.below(3) {
                    0 => drop(store.end_run(&run, now).unwrap()),
                    1 => store.set_active_run(None).unwrap(),
                    _ => {
                        let change = run::Change::SkipDay { day: 0 };
                        store.push_run_change(&run, new, now, &change).unwrap();
                    }
                }
            }
        }
        7 | 8 => {
            let record = started(&format!("w:{new}"), &program("p1"), "run", 0, now);
            assert!(store.add_workout(&record).unwrap());
        }
        9 => choose(random, store, now),
        10 => body_and_cardio(random, store, now),
        11 => device.file = Some(store.everything().unwrap()),
        12 | 13 => {
            let Some(file) = &device.file else { return };
            let file = Store::of_everything(store.schema_version().unwrap(), file).unwrap();
            if random.one_in(2) {
                store.replace_with(&file).unwrap();
                replaced(store).unwrap();
                device.replaced += 1;
            } else {
                store.add_from(&file).unwrap();
            }
        }
        _ => train(random, store, new, now),
    }
}

fn body_and_cardio(random: &mut Random, store: &mut Store, now: i64) {
    let id = format!("one:{}", random.below(3));
    let deleted = random.one_in(2);
    match random.below(5) {
        0 => {
            let weight = Some(kg(80.0 + 0.5 * random.below(4) as f64));
            let note = String::new();
            let one = Measurement { id, at: now, weight, body_fat: None, waist: None, note };
            store.save_measurement(&one, now).unwrap();
        }
        1 => drop(store.delete_measurement(&id, deleted, now).unwrap()),
        2 => {
            let one = Record {
                id,
                activity: "running".into(),
                name: "Running".into(),
                at: now,
                metrics: Metrics::from([(Metric::Duration, 600.0 + random.below(3) as f64)]),
                elapsed: None,
                note: String::new(),
                source: Source::Manual,
                file: None,
            };
            store.save_cardio_record(&one, now).unwrap();
        }
        3 => drop(store.delete_cardio_record(&id, deleted, now).unwrap()),
        _ => {
            let names = Names::new(&format!("Rucking {}", random.below(3)), "");
            let (required, optional) = (vec![Metric::Duration], Vec::new());
            let icon = Icon::Generic;
            let one = Activity { id, names, icon, sport: None, required, optional };
            store.save_cardio_activity(&one, now).unwrap();
        }
    }
}

/// One change to a workout that is there, as it is shown on this device.
fn train(random: &mut Random, store: &mut Store, new: &str, now: i64) {
    let lists = [store.open_workouts(), store.finished_workouts(), store.discarded_workouts()];
    let ids: Vec<String> =
        lists.into_iter().flat_map(|rows| rows.unwrap()).map(|row| row.id).collect();
    if ids.is_empty() {
        return;
    }
    let id = random.pick(&ids).to_string();
    let record = store.workout(&id).unwrap().unwrap();
    let workout = record.workout();
    let pick = |random: &mut Random, ids: Vec<&String>| match ids.len() {
        0 => "nope".to_string(),
        count => ids[random.below(count)].clone(),
    };
    let sets = workout.entries.iter().flat_map(|entry| &entry.sets).map(|set| &set.id);
    let set = pick(random, sets.collect());
    let entry = pick(random, workout.entries.iter().map(|entry| &entry.id).collect());
    let command = pick(random, record.commands.iter().map(|command| &command.id).collect());
    let weight = Some(kg(20.0 + 2.5 * random.below(60) as f64));
    let change = match random.below(18) {
        0..=6 => Change::Record { set, done: Performed { weight, reps: 5, rpe: None } },
        7 => Change::Clear { set },
        8 => {
            let added = format!("s:{new}");
            Change::AddSet { entry, set: added, after: None, role: Role::Work, weight, reps: None }
        }
        9 => Change::RemoveSet { set },
        10 => Change::RemoveEntry { entry },
        11 => {
            Change::AddEntry { entry: format!("e:{new}"), after: None, exercise: exercise("dip") }
        }
        12 => Change::Note { on: On::Workout, text: format!("note {new}") },
        13 => Change::Undo { command },
        14 => Change::Discard,
        15 => Change::Restore,
        16 => Change::Reopen,
        _ => Change::Finish,
    };
    let command = Command { id: format!("c:{new}"), at: now, changes: vec![change] };
    store.push_command(&id, &command).unwrap();
}

/// Settles one of the conflicts that are shown.
fn choose(random: &mut Random, store: &mut Store, now: i64) {
    let found = conflicts(store).unwrap();
    if let Some((kind, key, doc)) = found.documents.first() {
        let choice =
            if random.one_in(2) { Choice::Take(&doc.beside[0].body) } else { Choice::Stay };
        settle(store, *kind, key, "", choice, now).unwrap();
        let left = conflicts(store).unwrap().documents;
        assert!(left.iter().all(|(of, other, _)| (of, other) != (kind, key)));
    } else if let Some((workout, beside)) = found.workouts.first() {
        let kind = fittin_sync_protocol::Kind::Workout;
        settle(store, kind, workout, &beside.name(), Choice::Stay, now).unwrap();
    }
}

fn commands(everything: &Value) -> BTreeSet<String> {
    let rows = everything["workout_commands"].as_array().unwrap();
    rows.iter().map(|row| format!("{} {}", row["workout_id"], row["id"])).collect()
}

fn round(seed: u64) {
    let mut random = Random(seed.wrapping_mul(0x9E37_79B9_7F4A_7C15) | 1);
    let mut server = Server { page: [0, 1, 3, 7][random.below(4)], ..Server::default() };
    let mut devices: Vec<Device> = (0..3).map(|at| Device::new(&format!("d{at}"))).collect();
    let mut done = BTreeSet::new();
    for number in 0..120 {
        let at = random.below(devices.len());
        let device = &mut devices[at];
        if !random.one_in(5) {
            act(&mut random, device, &format!("{at}.{number}"));
            continue;
        }
        done.extend(commands(&device.everything()));
        match random.below(4) {
            // The answer is lost on the way.
            0 => {
                let call = next(&mut device.store, device.now).unwrap();
                server.answer(&call);
            }
            // The lifter goes on while the server answers.
            1 => {
                let call = next(&mut device.store, device.now).unwrap();
                let (status, body) = server.answer(&call);
                let before = device.replaced;
                act(&mut random, device, &format!("{at}.{number}"));
                let taken = answer(&mut device.store, status, &body, device.now);
                // The answer is about nothing that is still here when a file took its place.
                assert!(taken.is_ok() || device.replaced > before, "seed {seed}: {taken:?}");
                // The same answer once more is not used.
                if server.events.len() > 1 {
                    let again = answer(&mut device.store, status, &body, device.now);
                    assert!(matches!(again, Err(SyncError::Answer(_)) | Ok(_)));
                }
            }
            2 => drop(device.step(&mut server).unwrap()),
            _ => drop(device.sync(&mut server)),
        }
    }
    for device in &mut devices {
        done.extend(commands(&device.everything()));
        device.sync(&mut server);
    }
    for device in &mut devices {
        device.sync(&mut server);
    }
    // Everything is said: syncing again sends nothing and brings nothing.
    let said = server.events.len();
    for device in &mut devices {
        assert!(!device.sync(&mut server), "seed {seed}: something new came");
    }
    assert_eq!(server.events.len(), said, "seed {seed}: a device goes on talking");
    devices.push(Device::new("late"));
    devices[3].sync(&mut server);
    assert_eq!(server.events.len(), said, "seed {seed}: a new device has nothing to say");
    let first = devices[0].everything();
    for device in &devices[1..] {
        let other = device.everything();
        for (table, rows) in first.as_object().unwrap() {
            assert_eq!(&other[table], rows, "seed {seed}: {table}");
        }
        assert_eq!(device.store.sync_counts().unwrap().unread, 0, "seed {seed}");
    }
    assert_eq!(commands(&first), done, "seed {seed}: a command is lost");
}

#[test]
fn devices_end_equal_whatever_they_do_and_in_whatever_order_they_sync() {
    let rounds = std::env::var("FITTIN_ROUNDS").ok().and_then(|n| n.parse().ok()).unwrap_or(25);
    for seed in 1..=rounds {
        round(seed);
    }
}

#[test]
fn a_device_that_starts_with_data_of_its_own_adds_it() {
    let mut server = Server::default();
    let mut old = Device::new("old");
    let mut new = Device::signed_out();
    let mut random = Random(77);
    for number in 0..80 {
        act(&mut random, &mut old, &format!("old.{number}"));
        // Nobody is signed in here, so nothing can be settled either.
        if number % 2 == 0 {
            train(&mut random, &mut new.store, &format!("new.{number}"), number);
        }
    }
    let record = started("w:new", &program("p1"), "run", 0, 5);
    assert!(new.store.add_workout(&record).unwrap());
    old.sync(&mut server);
    fittin_sync::open(&mut new.store, &common::account(), &named("new")).unwrap();
    assert!(new.sync(&mut server));
    assert!(old.sync(&mut server));
    assert_eq!(new.everything(), old.everything());
    assert!(old.store.workout("w:new").unwrap().is_some());
    assert_ne!(old.everything()["workouts"], json!([]));
}
