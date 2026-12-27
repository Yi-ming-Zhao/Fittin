//! What a lifter would see: one case each.

mod common;

use common::{Device, Server, done_and_finished, kg, named, program, started};
use fittin_core::{Gym, WeightUnit};
use fittin_engine::run::{Checkpoint, Performed};
use fittin_session::{Change, Command};
use fittin_store::runs::Run;
use fittin_sync::{Account, Choice, SyncError, answer, next, open, restored, settle, state};
use fittin_sync_protocol::{BEHIND, Kind, Push, TOO_OLD, Trouble};

fn gym(name: &str) -> Gym {
    Gym::standard(name, WeightUnit::Kg).unwrap()
}

fn names(device: &Device) -> Vec<String> {
    let gyms = device.store.gyms().unwrap();
    gyms.iter().filter(|gym| !gym.deleted).map(|gym| gym.gym.name().to_string()).collect()
}

fn two() -> (Server, Device, Device) {
    (Server::default(), Device::new("a"), Device::new("b"))
}

fn record(set: &str, weight: f64) -> Change {
    let done = Performed { weight: Some(kg(weight)), reps: 5, rpe: None };
    Change::Record { set: set.into(), done }
}

#[test]
fn a_finished_workout_is_on_the_other_device_after_one_sync_each() {
    let (mut server, mut a, mut b) = two();
    let program = program("p");
    let version = a.store.save_program(&program, 1).unwrap();
    let run = Run {
        id: "run".into(),
        program_id: "p".into(),
        program_version: version,
        checkpoint: Checkpoint::default(),
        started_at_ms: 1,
        ended_at_ms: None,
        active: false,
    };
    assert!(a.store.add_run(&run).unwrap());
    a.store.set_active_run(Some("run")).unwrap();
    let workout = started("w", &program, "run", 0, 10);
    a.store.add_workout(&workout).unwrap();
    a.store.push_command("w", &done_and_finished(&workout, "c", 20, 5)).unwrap();
    assert!(!a.sync(&mut server), "nothing new came to the device that sent it");
    assert!(b.sync(&mut server));
    assert_eq!(b.store.finished_workouts().unwrap(), a.store.finished_workouts().unwrap());
    assert_eq!(b.store.active_run_id().unwrap().as_deref(), Some("run"));
    assert_eq!(b.store.run_events("run").unwrap(), a.store.run_events("run").unwrap());
    assert!(b.store.newest_program_version("p").unwrap().is_some());
    let kinds: Vec<_> = server.events.iter().map(|placed| placed.event.kind).collect();
    let expected = [Kind::Program, Kind::Run, Kind::ActiveRun, Kind::Workout, Kind::Command];
    assert_eq!(kinds, expected);
}

#[test]
fn a_gym_changed_on_two_devices_asks_and_the_choice_counts_everywhere() {
    let (mut server, mut a, mut b) = two();
    a.store.save_gym("g", &gym("Garage"), 1).unwrap();
    a.sync(&mut server);
    b.sync(&mut server);
    a.store.save_gym("g", &gym("Garage A"), 2).unwrap();
    b.store.save_gym("g", &gym("Garage B"), 3).unwrap();
    a.sync(&mut server);
    b.sync(&mut server);
    a.sync(&mut server);
    for device in [&a, &b] {
        assert_eq!(names(device), ["Garage B"]);
        let found = device.conflicts().documents;
        assert_eq!(found.len(), 1);
        let (kind, key, doc) = &found[0];
        assert_eq!((*kind, key.as_str(), doc.beside.len()), (Kind::Gym, "g", 1));
        assert_eq!(doc.beside[0].device, "a");
    }
    let take = a.conflicts().documents[0].2.beside[0].body.clone();
    settle(&mut a.store, Kind::Gym, "g", "", Choice::Take(&take), 9).unwrap();
    assert_eq!(names(&a), ["Garage A"]);
    assert!(a.conflicts().documents.is_empty(), "at once, not after the next sync");
    a.sync(&mut server);
    b.sync(&mut server);
    assert_eq!(names(&b), ["Garage A"]);
    assert!(b.conflicts().documents.is_empty());
    assert_eq!(a.everything(), b.everything());
}

#[test]
fn a_set_recorded_twice_is_kept_beside_until_somebody_chose() {
    let (mut server, mut a, mut b) = two();
    let workout = started("w", &program("p"), "run", 0, 10);
    let set = workout.start.entries[0].sets[0].id.clone();
    a.store.add_workout(&workout).unwrap();
    a.sync(&mut server);
    b.sync(&mut server);
    for (device, weight) in [(&mut a, 100.0), (&mut b, 102.5)] {
        let id = format!("c{weight}");
        let command = Command { id, at: 20, changes: vec![record(&set, weight)] };
        device.store.push_command("w", &command).unwrap();
    }
    a.sync(&mut server);
    b.sync(&mut server);
    a.sync(&mut server);
    let done = |device: &Device| {
        let workout = device.store.workout_now("w").unwrap().unwrap();
        workout.set(&set).unwrap().1.done.unwrap().weight.unwrap().value()
    };
    assert_eq!([done(&a), done(&b)], [102.5, 102.5]);
    let found = a.conflicts().workouts;
    assert_eq!(found, b.conflicts().workouts);
    assert_eq!((found.len(), found[0].0.as_str(), found[0].1.device.as_str()), (1, "w", "a"));
    // The lifter takes the other one: a command like any other, and the choice.
    let command = Command { id: "chosen".into(), at: 30, changes: vec![record(&set, 100.0)] };
    b.store.push_command("w", &command).unwrap();
    settle(&mut b.store, Kind::Workout, "w", &found[0].1.name(), Choice::Stay, 30).unwrap();
    assert!(b.conflicts().workouts.is_empty());
    b.sync(&mut server);
    a.sync(&mut server);
    assert_eq!([done(&a), done(&b)], [100.0, 100.0]);
    assert!(a.conflicts().workouts.is_empty());
}

#[test]
fn deleting_a_workout_deletes_it_everywhere_but_not_under_somebody_who_trains() {
    let (mut server, mut a, mut b) = two();
    let workout = started("w", &program("p"), "run", 0, 10);
    a.store.add_workout(&workout).unwrap();
    a.sync(&mut server);
    b.sync(&mut server);
    let discard = |id: &str| Command { id: id.into(), at: 20, changes: vec![Change::Discard] };
    a.store.push_command("w", &discard("c1")).unwrap();
    a.sync(&mut server);
    b.sync(&mut server);
    assert!(b.store.open_workouts().unwrap().is_empty());
    assert_eq!(b.store.discarded_workouts().unwrap().len(), 1);

    let again = started("w2", &program("p"), "run", 0, 30);
    let set = again.start.entries[0].sets[0].id.clone();
    a.store.add_workout(&again).unwrap();
    a.sync(&mut server);
    b.sync(&mut server);
    let command = Command { id: "c2".into(), at: 40, changes: vec![record(&set, 100.0)] };
    b.store.push_command("w2", &command).unwrap();
    a.store.push_command("w2", &discard("c3")).unwrap();
    b.sync(&mut server);
    a.sync(&mut server);
    b.sync(&mut server);
    assert_eq!(a.store.open_workouts().unwrap().len(), 1, "it is open again");
    assert_eq!(a.everything(), b.everything());
}

#[test]
fn the_unit_goes_with_the_lifter_and_the_language_stays_on_the_device() {
    let (mut server, mut a, mut b) = two();
    a.store.set_setting("unit", "lbs", 1).unwrap();
    a.store.set_setting("language", "zh", 1).unwrap();
    a.sync(&mut server);
    // A new device has settings of its own, but the lifter's are those of the account.
    b.store.set_setting("unit", "kg", 5).unwrap();
    b.sync(&mut server);
    assert_eq!(b.store.setting("unit").unwrap().as_deref(), Some("lbs"));
    assert_eq!(b.store.setting("language").unwrap(), None);
    b.store.set_setting("unit", "kg", 9).unwrap();
    b.sync(&mut server);
    a.sync(&mut server);
    assert_eq!(a.store.setting("unit").unwrap().as_deref(), Some("kg"));
}

#[test]
fn versions_of_a_program_keep_their_runs() {
    let (mut server, mut a, mut b) = two();
    let version = |name: &str| {
        let mut changed = program("p");
        changed.name.text = name.into();
        changed
    };
    a.store.save_program(&version("one"), 1).unwrap();
    a.sync(&mut server);
    b.sync(&mut server);
    // Both make a second version and start a run with it.
    for (device, name) in [(&mut a, "of a"), (&mut b, "of b")] {
        let program_version = device.store.save_program(&version(name), 2).unwrap();
        assert_eq!(program_version, 2);
        let run = Run {
            id: format!("run {name}"),
            program_id: "p".into(),
            program_version,
            checkpoint: Checkpoint::default(),
            started_at_ms: 3,
            ended_at_ms: None,
            active: false,
        };
        assert!(device.store.add_run(&run).unwrap());
    }
    a.sync(&mut server);
    b.sync(&mut server);
    a.sync(&mut server);
    for device in [&a, &b] {
        for name in ["of a", "of b"] {
            let run = device.store.run(&format!("run {name}")).unwrap().unwrap();
            let program = device.store.program("p", run.program_version).unwrap().unwrap();
            assert_eq!(program.name.text, name);
        }
    }
    assert_eq!(a.conflicts().documents.len(), 1);
}

#[test]
fn an_answer_that_was_lost_sends_nothing_twice() {
    let (mut server, mut a, mut b) = two();
    a.store.save_gym("g", &gym("Garage"), 1).unwrap();
    let call = next(&mut a.store, 5).unwrap();
    server.answer(&call);
    assert_eq!(server.events.len(), 1);
    a.store.save_gym("g", &gym("Garage 2"), 6).unwrap();
    a.sync(&mut server);
    assert_eq!(server.events.len(), 2);
    b.sync(&mut server);
    assert_eq!(names(&b), ["Garage 2"]);
}

#[test]
fn an_answer_that_makes_no_sense_changes_nothing() {
    let (mut server, mut a, mut b) = two();
    a.store.save_gym("g", &gym("Garage"), 1).unwrap();
    a.store.save_gym("h", &gym("Hall"), 1).unwrap();
    a.sync(&mut server);
    let call = next(&mut b.store, 5).unwrap();
    let (_, body) = server.answer(&call);
    let good = String::from_utf8(body).unwrap();
    let bad = [
        (200, "<html>Sign in to the Wi-Fi</html>".to_string()),
        (502, "Bad gateway".to_string()),
        (200, good.replace("\"seq\":2", "\"seq\":3")),
        (200, good.replace("\"upto\":2", "\"upto\":3")),
        (200, good.replace("\"after\":0", "\"after\":7")),
    ];
    for (status, body) in bad {
        let failed = answer(&mut b.store, status, body.as_bytes(), 6);
        assert!(matches!(failed, Err(SyncError::Answer(_))), "{status} {body}");
        assert!(names(&b).is_empty());
    }
    answer(&mut b.store, 200, good.as_bytes(), 6).unwrap();
    assert_eq!(names(&b), ["Garage", "Hall"]);
}

#[test]
fn a_server_that_was_set_back_gets_everything_again() {
    let (mut server, mut a, mut b) = two();
    a.store.save_gym("g", &gym("Garage"), 1).unwrap();
    a.store.add_workout(&started("w", &program("p"), "run", 0, 10)).unwrap();
    a.sync(&mut server);
    b.sync(&mut server);
    server.events.clear();
    a.sync(&mut server);
    b.sync(&mut server);
    a.sync(&mut server);
    assert_eq!(a.everything(), b.everything());
    assert_eq!(names(&a), ["Garage"]);
    assert_eq!(server.about("workout").len(), 1);
}

#[test]
fn what_a_newer_app_wrote_waits_for_the_update_and_own_work_goes_on() {
    let (mut server, mut a, mut b) = two();
    a.store.save_gym("g", &gym("Garage"), 1).unwrap();
    a.sync(&mut server);
    b.sync(&mut server);
    a.store.save_gym("g", &gym("Garage of tomorrow"), 2).unwrap();
    a.sync(&mut server);
    server.events[1].event.format = 99;
    b.store.save_gym("h", &gym("Hall"), 3).unwrap();
    b.sync(&mut server);
    assert_eq!(server.events.len(), 3);
    assert_eq!(names(&b), ["Garage", "Hall"]);
    assert!(state(&b.store).unwrap().unwrap().needs_update);
    // An updated app reads on from there.
    server.events[1].event.format = 1;
    open(&mut b.store, &common::account(), &named("b")).unwrap();
    b.sync(&mut server);
    assert_eq!(names(&b), ["Garage of tomorrow", "Hall"]);
    assert!(!state(&b.store).unwrap().unwrap().needs_update);

    let old = serde_json::to_vec(&Trouble { code: TOO_OLD.into() }).unwrap();
    next(&mut b.store, 9).unwrap();
    let step = answer(&mut b.store, 426, &old, 9).unwrap();
    assert!(!step.more);
    assert!(state(&b.store).unwrap().unwrap().needs_update);
}

#[test]
fn an_event_nobody_can_read_does_not_stop_the_others() {
    let (mut server, mut a, mut b) = two();
    a.store.save_gym("g", &gym("Garage"), 1).unwrap();
    a.store.save_gym("h", &gym("Hall"), 1).unwrap();
    let workout = started("w", &program("p"), "run", 0, 10);
    a.store.add_workout(&workout).unwrap();
    a.store.push_command("w", &done_and_finished(&workout, "c", 20, 5)).unwrap();
    a.sync(&mut server);
    server.events[0].event.body["doc"] = "not a gym".into();
    // A command without its workout.
    server.events[3].event.key = "elsewhere".into();
    b.sync(&mut server);
    assert_eq!(names(&b), ["Hall"]);
    assert_eq!(b.store.open_workouts().unwrap().len(), 1);
    assert_eq!(b.store.sync_counts().unwrap().unread, 2);
    let said = server.events.len();
    b.sync(&mut server);
    assert_eq!(server.events.len(), said, "b does not take it for a change of the lifter");
}

#[test]
fn what_the_server_does_not_take_stays_and_is_counted() {
    let (mut server, mut a, _) = two();
    server.refuses.insert("workout:w".into());
    a.store.add_workout(&started("w", &program("p"), "run", 0, 10)).unwrap();
    a.store.save_gym("g", &gym("Garage"), 1).unwrap();
    a.sync(&mut server);
    assert_eq!(server.events.len(), 1);
    assert_eq!(a.store.sync_counts().unwrap().refused, 1);
    assert_eq!(a.store.open_workouts().unwrap().len(), 1);
    // The next start of the app tries again.
    server.refuses.clear();
    open(&mut a.store, &common::account(), &named("a")).unwrap();
    a.sync(&mut server);
    assert_eq!(server.about("workout").len(), 1);
    assert_eq!(a.store.sync_counts().unwrap().refused, 0);
}

#[test]
fn data_belongs_to_one_account() {
    let mut a = Device::new("a");
    a.store.save_gym("g", &gym("Garage"), 1).unwrap();
    let other = Account { id: "u2".into(), email: "other@example.com".into() };
    let owner = open(&mut a.store, &other, &named("x")).unwrap();
    assert_eq!(owner, Some(common::account()));
    assert_eq!(state(&a.store).unwrap().unwrap().account, common::account());
    let mut nobody = Device::signed_out();
    assert!(matches!(next(&mut nobody.store, 1), Err(SyncError::SignedOut)));
    assert_eq!(state(&nobody.store).unwrap(), None);
}

#[test]
fn a_device_keeps_its_id_until_an_older_copy_of_the_data_is_restored() {
    let mut a = Device::new("a");
    open(&mut a.store, &common::account(), &named("candidate")).unwrap();
    assert_eq!(state(&a.store).unwrap().unwrap().device, "a");
    restored(&mut a.store).unwrap();
    open(&mut a.store, &common::account(), &named("a2")).unwrap();
    let push: Push = serde_json::from_str(&next(&mut a.store, 1).unwrap().body).unwrap();
    assert_eq!((push.device.id.as_str(), push.device.name.as_str()), ("a2", "phone a2"));
}

/// Starts the run "run" of a program.
fn start_run(device: &mut Device) {
    let version = device.store.save_program(&program("p"), 1).unwrap();
    let run = Run {
        id: "run".into(),
        program_id: "p".into(),
        program_version: version,
        checkpoint: Checkpoint::default(),
        started_at_ms: 1,
        ended_at_ms: None,
        active: false,
    };
    device.store.add_run(&run).unwrap();
    device.store.set_active_run(Some("run")).unwrap();
}

#[test]
fn a_run_and_what_was_decided_in_it_come_together() {
    let (mut server, mut a, mut b) = two();
    start_run(&mut a);
    let skip = fittin_engine::run::Change::SkipDay { day: 0 };
    a.store.push_run_change("run", "c1", 2, &skip).unwrap();
    a.sync(&mut server);
    b.sync(&mut server);
    assert_eq!(b.store.run_events("run").unwrap(), a.store.run_events("run").unwrap());
    assert_eq!(b.store.run_events("run").unwrap().len(), 1);
    assert_eq!(b.store.sync_counts().unwrap().unread, 0);
}

#[test]
fn a_run_that_ended_elsewhere_is_not_told_again() {
    let (mut server, mut a, mut b) = two();
    start_run(&mut a);
    a.sync(&mut server);
    b.sync(&mut server);
    a.store.end_run("run", 5).unwrap();
    a.sync(&mut server);
    let said = server.events.len();
    // b reads the end of the run and that no run is active in two answers.
    server.page = 1;
    b.sync(&mut server);
    assert_eq!(b.store.active_run_id().unwrap(), None);
    assert_eq!(server.events.len(), said);
}

#[test]
fn a_server_behind_is_a_409() {
    let (mut server, mut a, _) = two();
    a.store.save_gym("g", &gym("Garage"), 1).unwrap();
    a.sync(&mut server);
    next(&mut a.store, 9).unwrap();
    let body = serde_json::to_vec(&Trouble { code: BEHIND.into() }).unwrap();
    assert!(answer(&mut a.store, 409, &body, 9).unwrap().more);
}

/// A workout keeps the gym it was started in and its exercises, also after the lifter deleted
/// them, and a cardio record its activity. Nothing names a measurement.
#[test]
fn what_a_workout_names_comes_along_also_when_it_was_deleted_before_the_first_sync() {
    let (mut server, mut a, mut b) = two();
    a.store.save_gym("g", &gym("Garage"), 1).unwrap();
    a.store.delete_gym("g", 2).unwrap();
    let exercise = serde_json::from_value(serde_json::json!({
        "id": "user-exercise:1", "names": { "en": "Belt Squat" }, "movement": "squat",
        "equipment": "machine", "load": "totalExternal", "step": { "value": 2.5, "unit": "kg" },
        "muscles": { "primary": ["quadriceps"] },
    }));
    a.store.save_exercise(&exercise.unwrap(), 1).unwrap();
    a.store.delete_exercise("user-exercise:1", 2).unwrap();
    let running = &fittin_cardio::built_in()[0];
    let activity = fittin_cardio::Activity { id: "user-cardio:1".into(), ..running.clone() };
    a.store.save_cardio_activity(&activity, 1).unwrap();
    a.store.delete_cardio_activity("user-cardio:1", true, 2).unwrap();
    let measurement = fittin_body::Measurement {
        id: "m".into(),
        at: 1,
        weight: Some(kg(80.0)),
        body_fat: None,
        waist: None,
        note: String::new(),
    };
    a.store.save_measurement(&measurement, 1).unwrap();
    a.store.delete_measurement("m", true, 2).unwrap();

    a.sync(&mut server);
    b.sync(&mut server);
    assert_eq!(names(&b), Vec::<String>::new());
    let gyms = b.store.gyms().unwrap();
    assert_eq!((gyms[0].gym.name(), gyms[0].deleted), ("Garage", true));
    let library = b.store.library().unwrap();
    let found = library.find("user-exercise:1", std::iter::empty()).unwrap();
    assert_eq!(found.names().en, "Belt Squat");
    let activities = b.store.cardio_activities().unwrap();
    assert_eq!((activities[0].doc.id.as_str(), activities[0].deleted), ("user-cardio:1", true));
    assert!(b.store.measurement("m").unwrap().is_none());
}
