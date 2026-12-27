//! The account as the app sees it: two cores and a server in memory.

mod common;

use common::forms::{forest, save_exercise};
use common::*;
use fittin_api::Core;
use fittin_api::wire::{
    AccountOwner, AccountView, BackupCard, BackupWhy, CardioActivityForm, CardioForm, CardioIcon,
    CardioMetric, Change, Conflict, ConflictAbout, ConflictShows, DoneSet, EntryView, ExerciseName,
    Failure, GymForm, MeasurementForm, MetricValue, OtherAccount, Palette, Request, Response, Role,
    Status,
};

fn owner(id: &str) -> AccountOwner {
    AccountOwner { id: id.into(), email: format!("{id}@example.com") }
}

fn open(core: &mut Core, account: &str, device: &str) -> Response {
    core.answer(Request::OpenAccount {
        account: owner(account),
        device: device.into(),
        device_name: format!("Phone {device}"),
    })
}

fn signed_in(device: &str) -> Core {
    let mut core = Core::in_memory(clock).unwrap();
    assert!(matches!(open(&mut core, "u1", device), Response::Account(_)));
    core
}

fn account(core: &mut Core) -> AccountView {
    match core.answer(Request::Account) {
        Response::Account(view) => view,
        other => panic!("{other:?}"),
    }
}

fn conflicts(core: &mut Core) -> Vec<Conflict> {
    match core.answer(Request::Conflicts) {
        Response::Conflicts(found) => found,
        other => panic!("{other:?}"),
    }
}

fn settle(core: &mut Core, conflict: &Conflict, version: usize, both: bool) -> Vec<Conflict> {
    let answer = core.answer(Request::Settle {
        conflict: conflict.id.clone(),
        keep: conflict.versions[version].id.clone(),
        both,
        new_id: "n1".into(),
    });
    match answer {
        Response::Conflicts(left) => left,
        other => panic!("{other:?}"),
    }
}

fn record(set: &str, weight: f64) -> Change {
    let done = DoneSet { weight: Some(kg(weight)), reps: 5, rpe: None };
    Change::Record { set: set.into(), done }
}

fn command(core: &mut Core, id: &str, changes: Vec<Change>) {
    let request = Request::Command { workout: "w1".into(), id: id.into(), changes };
    assert!(matches!(core.answer(request), Response::Workout(_)));
}

fn done(core: &mut Core) -> Vec<(String, f64)> {
    let Response::Workout(view) = core.answer(Request::Workout { id: "w1".into() }) else {
        panic!()
    };
    let sets = view.entries.iter().flat_map(|entry| &entry.sets);
    let done = sets.filter_map(|set| Some((set.id.clone(), set.done?.weight?.value)));
    done.collect()
}

/// A workout that two devices know, and its first set.
fn two_in_one_workout(server: &mut Server) -> (Core, Core, String) {
    set_clock(START);
    let (mut a, mut b) = (signed_in("a"), signed_in("b"));
    a.answer(Request::StartRun {
        id: "r1".into(),
        program: GZCLP.into(),
        maxes: vec![],
        weights: vec![],
    });
    let started = a.answer(Request::StartWorkout { id: "w1".into(), day: Some(0) });
    let Response::Workout(view) = started else { panic!("{started:?}") };
    let set = view.entries[0].sets.iter().find(|set| set.role != Role::Warmup).unwrap().id.clone();
    server.sync(&mut a);
    server.sync(&mut b);
    (a, b, set)
}

#[test]
fn a_core_nobody_signed_in_to_says_so() {
    let mut core = core();
    let view = account(&mut core);
    assert_eq!((view.owner, view.synced_at, view.waiting_workouts), (None, None, 0));
    refused(core.answer(Request::SyncCall));
    refused(core.answer(Request::SyncAnswer { status: 200, body: "{}".into() }));
    refused(open(&mut core, "", "a"));
    refused(open(&mut core, "u1", ""));
    assert_eq!(account(&mut core).owner, None);
}

#[test]
fn the_view_counts_workouts_and_changes_that_wait() {
    let mut server = Server::default();
    set_clock(START);
    let mut core = signed_in("a");
    core.answer(Request::SetDisplayName { name: "Mo".into() });
    core.answer(Request::StartWorkout { id: "w1".into(), day: None });
    command(&mut core, "c1", vec![Change::NoteWorkout { text: "easy".into() }]);
    let view = account(&mut core);
    assert_eq!((view.waiting_workouts, view.waiting_changes, view.synced_at), (1, 1, None));
    wait(HOUR);
    server.sync(&mut core);
    let view = account(&mut core);
    assert_eq!((view.waiting_workouts, view.waiting_changes), (0, 0));
    assert_eq!(view.synced_at, Some(START + HOUR));
    let this: Vec<_> = view.devices.iter().filter(|device| device.this_device).collect();
    assert_eq!((this.len(), this[0].name.as_str()), (1, "Phone a"));
}

#[test]
fn an_answer_that_is_no_answer_is_refused_and_everything_goes_on() {
    let mut server = Server::default();
    set_clock(START);
    let mut core = signed_in("a");
    core.answer(Request::StartWorkout { id: "w1".into(), day: None });
    core.answer(Request::SyncCall);
    let html = "<html>Welcome to Gym Wi-Fi</html>".to_string();
    refused(core.answer(Request::SyncAnswer { status: 200, body: html }));
    assert_eq!(account(&mut core).waiting_workouts, 1);
    server.sync(&mut core);
    assert_eq!(account(&mut core).waiting_workouts, 0);
}

#[test]
fn a_set_done_twice_is_shown_with_both_and_settled_with_one() {
    let mut server = Server::default();
    let (mut a, mut b, set) = two_in_one_workout(&mut server);
    command(&mut a, "ca", vec![record(&set, 60.0)]);
    wait(HOUR);
    command(&mut b, "cb", vec![record(&set, 62.5)]);
    server.sync(&mut a);
    server.sync(&mut b);
    server.sync(&mut a);
    let found = conflicts(&mut b);
    assert_eq!(found, {
        let mut of_a = conflicts(&mut a);
        // Only which of them is "this device" is not the same.
        for (version, other) in of_a[0].versions.iter_mut().zip(&found[0].versions) {
            version.this_device = other.this_device;
        }
        of_a
    });
    let ConflictAbout::Set { workout, exercise, number, warm_up } = &found[0].about else {
        panic!("{found:?}")
    };
    assert_eq!((workout.id.as_str(), workout.started_at), ("w1", START));
    assert!(!workout.title.is_empty() && !exercise.is_empty());
    assert_eq!((*number, *warm_up, found[0].both), (1, false, true));
    let weights: Vec<_> = found[0].versions.iter().map(|version| &version.shows).collect();
    let shows = |weight| ConflictShows::Set {
        done: DoneSet { weight: Some(kg(weight)), reps: 5, rpe: None },
        timed: false,
    };
    assert_eq!(weights, [&shows(62.5), &shows(60.0)]);
    let other = &found[0].versions[1];
    assert_eq!((other.device.as_deref(), other.this_device), (Some("Phone a"), false));
    assert_eq!(account(&mut b).conflicts, 1);

    assert_eq!(settle(&mut b, &found[0], 1, false), []);
    assert_eq!(done(&mut b), [(set.clone(), 60.0)]);
    // Once more, as from a screen that was open for long, does nothing.
    assert_eq!(settle(&mut b, &found[0], 1, false), []);
    for core in [&mut b, &mut a] {
        server.sync(core);
    }
    assert_eq!(done(&mut a), [(set, 60.0)]);
    assert_eq!(conflicts(&mut a), []);
}

#[test]
fn both_sets_can_be_kept() {
    let mut server = Server::default();
    let (mut a, mut b, set) = two_in_one_workout(&mut server);
    command(&mut a, "ca", vec![record(&set, 60.0)]);
    command(&mut b, "cb", vec![record(&set, 62.5)]);
    for core in [&mut a, &mut b] {
        server.sync(core);
    }
    let found = conflicts(&mut b);
    assert_eq!(settle(&mut b, &found[0], 1, true), []);
    assert_eq!(done(&mut b), [(set.clone(), 62.5), ("s:n1".into(), 60.0)]);
    server.sync(&mut b);
    server.sync(&mut a);
    assert_eq!(done(&mut a), done(&mut b));
}

#[test]
fn a_set_of_an_exercise_that_is_gone_can_come_back() {
    let mut server = Server::default();
    let (mut a, mut b, set) = two_in_one_workout(&mut server);
    command(&mut a, "ca", vec![record(&set, 60.0)]);
    let Response::Workout(view) = b.answer(Request::Workout { id: "w1".into() }) else { panic!() };
    let entry = view.entries[0].id.clone();
    let count = view.entries.len();
    command(&mut b, "cb", vec![Change::RemoveEntry { entry }]);
    for core in [&mut a, &mut b] {
        server.sync(core);
    }
    let found = conflicts(&mut b);
    assert_eq!(found[0].versions[0].shows, ConflictShows::Nothing);
    assert!(!found[0].both, "there is only one");
    assert_eq!(settle(&mut b, &found[0], 1, false), []);
    assert_eq!(done(&mut b), [("s:n1".to_string(), 60.0)]);
    let Response::Workout(view) = b.answer(Request::Workout { id: "w1".into() }) else { panic!() };
    assert_eq!((view.entries.len(), view.status), (count, Status::Open));
}

fn note(core: &mut Core) -> String {
    match core.answer(Request::Workout { id: "w1".into() }) {
        Response::Workout(view) => view.note,
        other => panic!("{other:?}"),
    }
}

#[test]
fn two_notes_can_become_one() {
    let mut server = Server::default();
    let (mut a, mut b, _) = two_in_one_workout(&mut server);
    let write = |text: &str| vec![Change::NoteWorkout { text: text.into() }];
    command(&mut a, "ca", write("knee fine"));
    command(&mut b, "cb", write("slept badly"));
    server.sync(&mut a);
    server.sync(&mut b);
    server.sync(&mut a);
    let found = conflicts(&mut a);
    assert!(matches!(&found[0].about, ConflictAbout::Note { exercise: None, .. }));
    assert_eq!(settle(&mut a, &found[0], 1, true), []);
    assert_eq!(note(&mut a), "slept badly\nknee fine");
}

fn gym(core: &mut Core, name: &str) {
    let Response::Gyms(gyms) = core.answer(Request::Gyms) else { panic!() };
    let form = GymForm { name: name.into(), ..gyms[0].form.clone() };
    let saved = core.answer(Request::SaveGym { id: "gym:1".into(), form });
    assert!(matches!(saved, Response::Gyms(_)), "{saved:?}");
}

fn gyms(core: &mut Core) -> Vec<(String, String)> {
    let Response::Gyms(gyms) = core.answer(Request::Gyms) else { panic!() };
    let saved = gyms.into_iter().filter(|gym| gym.saved);
    let mut saved: Vec<_> = saved.map(|gym| (gym.id, gym.form.name)).collect();
    saved.sort();
    saved
}

#[test]
fn both_gyms_can_be_kept_and_a_choice_needs_a_version() {
    let mut server = Server::default();
    set_clock(START);
    let (mut a, mut b) = (signed_in("a"), signed_in("b"));
    gym(&mut a, "Garage");
    gym(&mut b, "Hall");
    server.sync(&mut a);
    server.sync(&mut b);
    server.sync(&mut a);
    let found = conflicts(&mut a);
    assert_eq!(found.len(), 1);
    assert_eq!(found[0].about, ConflictAbout::Gym { name: "Hall".into() });
    refused(a.answer(Request::Settle {
        conflict: found[0].id.clone(),
        keep: "77".into(),
        both: false,
        new_id: "n1".into(),
    }));
    assert_eq!(settle(&mut a, &found[0], 1, true), []);
    let both = [("gym:1".to_string(), "Hall".to_string()), ("gym:n1".into(), "Garage (2)".into())];
    assert_eq!(gyms(&mut a), both);
    server.sync(&mut a);
    server.sync(&mut b);
    assert_eq!(gyms(&mut b), both);
    assert_eq!(conflicts(&mut b), []);
}

#[test]
fn everything_that_has_a_name_can_be_kept_twice() {
    let mut server = Server::default();
    set_clock(START);
    let (mut a, mut b) = (signed_in("a"), signed_in("b"));
    for (core, name) in [(&mut a, "of a"), (&mut b, "of b")] {
        core.answer(Request::CopyProgram { id: GZCLP.into(), new_id: "user-program:p".into() });
        let id = "user-program:p".to_string();
        let renamed = core.answer(Request::RenameProgram { id, name: name.into() });
        assert!(matches!(renamed, Response::SavedProgram(_)), "{renamed:?}");
    }
    for core in [&mut a, &mut b] {
        server.sync(core);
    }
    let found = conflicts(&mut b);
    let ConflictShows::Program { name, weeks, days } = &found[0].versions[1].shows else {
        panic!("{found:?}")
    };
    assert_eq!((name.as_str(), *weeks > 0, *days > 0), ("of a", true, true));
    assert_eq!(settle(&mut b, &found[0], 1, true), []);
    server.sync(&mut b);
    server.sync(&mut a);
    let Response::Programs(cards) = a.answer(Request::Programs) else { panic!() };
    let own: Vec<_> = cards.iter().filter(|card| card.name.starts_with("of")).collect();
    let mut names: Vec<_> = own.iter().map(|card| card.name.as_str()).collect();
    names.sort_unstable();
    assert_eq!(names, ["of a (2)", "of b"]);
}

/// One of everything the lifter makes that is no program, gym or workout.
fn one_of_each(core: &mut Core, name: &str, weight: f64) {
    save_exercise(core, "user-exercise:1", name);
    let palette = Palette { name: name.into(), ..forest() };
    let form = MeasurementForm {
        at: START,
        weight: Some(kg(weight)),
        body_fat: None,
        waist: None,
        note: String::new(),
    };
    let activity = CardioActivityForm {
        name_en: name.into(),
        name_zh: String::new(),
        icon: CardioIcon::Run,
        gps: false,
        required: vec![],
        optional: vec![],
    };
    let ran = CardioForm {
        activity: "cardio:running".into(),
        at: START,
        metrics: vec![
            MetricValue { metric: CardioMetric::Duration, value: 1_800.0 },
            MetricValue { metric: CardioMetric::Distance, value: 5.0 },
        ],
        elapsed: None,
        note: name.into(),
    };
    for request in [
        Request::SavePalette { palette },
        Request::SaveMeasurement { id: "m1".into(), form },
        Request::SaveCardioActivity { id: "user-cardio:1".into(), form: activity },
        Request::SaveCardioRecord { id: "c1".into(), form: ran },
    ] {
        let answer = core.answer(request);
        let saved = matches!(
            answer,
            Response::Settings(_)
                | Response::Measurement(_)
                | Response::CardioActivity(_)
                | Response::CardioRecord(_)
        );
        assert!(saved, "{answer:?}");
    }
}

#[test]
fn everything_changed_twice_is_shown_as_what_it_is() {
    let mut server = Server::default();
    set_clock(START);
    let (mut a, mut b) = (signed_in("a"), signed_in("b"));
    one_of_each(&mut a, "of a", 80.0);
    one_of_each(&mut b, "of b", 81.0);
    server.sync(&mut a);
    server.sync(&mut b);
    let found = conflicts(&mut b);
    assert_eq!(found.len(), 5, "{found:?}");
    for conflict in &found {
        let from: Vec<_> = conflict
            .versions
            .iter()
            .map(|version| (version.id == "now", version.device.as_deref(), version.this_device))
            .collect();
        assert_eq!(from, [(true, Some("Phone b"), true), (false, Some("Phone a"), false)]);
        let shows = [&conflict.versions[0].shows, &conflict.versions[1].shows];
        let name = "of b".to_string();
        let both = match &conflict.about {
            ConflictAbout::Exercise { name: about } => {
                assert_eq!(about, &name);
                let named = |name: &str| ConflictShows::Exercise { name: name.into() };
                assert_eq!(shows, [&named("of b"), &named("of a")]);
                true
            }
            ConflictAbout::Activity { name: about } => {
                assert_eq!(about, &name);
                let named = |name: &str| ConflictShows::Activity { name: name.into() };
                assert_eq!(shows, [&named("of b"), &named("of a")]);
                true
            }
            ConflictAbout::Palette { name: about } => {
                assert_eq!(about, &name);
                let ConflictShows::Palette { name, colors } = shows[1] else { panic!("{shows:?}") };
                assert_eq!((name.as_str(), colors[0].as_str()), ("of a", "#10130F"));
                true
            }
            ConflictAbout::Measurement { at } => {
                assert_eq!(*at, START);
                let weights = shows.map(|shows| match shows {
                    ConflictShows::Measurement { weight, .. } => *weight,
                    other => panic!("{other:?}"),
                });
                assert_eq!(weights, [Some(81.0), Some(80.0)]);
                false
            }
            ConflictAbout::Cardio { name, at } => {
                assert_eq!((name.as_str(), *at), ("Running", START));
                let notes = shows.map(|shows| match shows {
                    ConflictShows::Cardio { note, .. } => note.as_str(),
                    other => panic!("{other:?}"),
                });
                assert_eq!(notes, ["of b", "of a"]);
                false
            }
            other => panic!("{other:?}"),
        };
        assert_eq!(conflict.both, both, "{:?}", conflict.about);
    }
}

#[test]
fn a_copy_has_its_own_id_and_says_that_it_is_the_second() {
    let mut server = Server::default();
    set_clock(START);
    let (mut a, mut b) = (signed_in("a"), signed_in("b"));
    one_of_each(&mut a, "of a", 80.0);
    one_of_each(&mut b, "of b", 81.0);
    server.sync(&mut a);
    server.sync(&mut b);
    for conflict in conflicts(&mut b) {
        let keep = |new_id: &str| Request::Settle {
            conflict: conflict.id.clone(),
            keep: conflict.versions[1].id.clone(),
            both: true,
            new_id: new_id.into(),
        };
        // A copy needs an id, and nobody weighs two things at once.
        refused(b.answer(keep("")));
        if conflict.both {
            assert!(matches!(b.answer(keep("n1")), Response::Conflicts(_)));
        } else {
            refused(b.answer(keep("n1")));
        }
    }
    assert_eq!(conflicts(&mut b).len(), 2);
    server.sync(&mut b);
    server.sync(&mut a);

    let copy = Request::Exercise { id: "user-exercise:n1".into() };
    let Response::Exercise(exercise) = a.answer(copy) else { panic!() };
    let form = exercise.form;
    assert_eq!((form.name_en.as_str(), form.name_zh.as_str()), ("of a (2)", ""));
    let palettes = home(&mut a).settings.palettes;
    let mut palettes: Vec<_> =
        palettes.iter().map(|palette| (palette.id.as_str(), palette.name.as_str())).collect();
    palettes.sort_unstable();
    assert_eq!(palettes, [("user-palette:forest", "of b"), ("user-palette:n1", "of a (2)")]);
    let Response::CardioActivities(all) = a.answer(Request::CardioActivities) else { panic!() };
    let copy = all.iter().find(|activity| activity.id == "user-cardio:n1").unwrap();
    assert_eq!(copy.name, "of a (2)");
}

#[test]
fn a_gym_that_was_deleted_can_still_be_had_from_the_other_device() {
    let mut server = Server::default();
    set_clock(START);
    let (mut a, mut b) = (signed_in("a"), signed_in("b"));
    gym(&mut a, "Garage");
    gym(&mut b, "Hall");
    server.sync(&mut a);
    server.sync(&mut b);
    b.answer(Request::DeleteGym { id: "gym:1".into() });
    server.sync(&mut b);
    let found = conflicts(&mut b);
    assert_eq!(found[0].about, ConflictAbout::Gym { name: "Garage".into() });
    assert_eq!((&found[0].versions[0].shows, found[0].both), (&ConflictShows::Nothing, false));
    assert_eq!(settle(&mut b, &found[0], 1, false), []);
    assert_eq!(gyms(&mut b), [("gym:1".to_string(), "Garage".to_string())]);
}

fn entries(core: &mut Core) -> Vec<EntryView> {
    workout(core, "w1").entries
}

fn set_ids(core: &mut Core, entry: &str) -> Vec<String> {
    let entry = entries(core).into_iter().find(|there| there.id == entry).unwrap();
    entry.sets.into_iter().map(|set| set.id).collect()
}

/// The first exercise of the day once more at the end, as "again": a warm-up and three sets.
fn with_an_exercise_twice(server: &mut Server) -> (Core, Core) {
    let (mut a, mut b, _) = two_in_one_workout(server);
    let there = entries(&mut a);
    let exercise: ExerciseName = there[0].exercise.clone();
    let after = there.last().map(|entry| entry.id.clone());
    let mut changes = vec![Change::AddEntry { entry: "again".into(), after, exercise }];
    let mut last = None;
    for (set, role) in
        [("warm", Role::Warmup), ("s1", Role::Work), ("s2", Role::Work), ("s3", Role::Work)]
    {
        changes.push(Change::AddSet {
            entry: "again".into(),
            set: set.into(),
            after: last.replace(set.to_string()),
            role,
            weight: None,
            reps: None,
        });
    }
    command(&mut a, "more", changes);
    server.sync(&mut a);
    server.sync(&mut b);
    (a, b)
}

#[test]
fn a_set_that_is_kept_too_comes_right_after_the_one_it_was_meant_for() {
    let mut server = Server::default();
    let (mut a, mut b) = with_an_exercise_twice(&mut server);
    command(&mut a, "ca", vec![record("s1", 60.0)]);
    command(&mut b, "cb", vec![record("s1", 62.5)]);
    server.sync(&mut a);
    server.sync(&mut b);
    let found = conflicts(&mut b);
    assert_eq!(settle(&mut b, &found[0], 1, true), []);
    assert_eq!(set_ids(&mut b, "again"), ["warm", "s1", "s:n1", "s2", "s3"]);
}

#[test]
fn a_set_that_was_taken_out_comes_back_after_the_last_of_its_kind() {
    let mut server = Server::default();
    let (mut a, mut b) = with_an_exercise_twice(&mut server);
    command(&mut a, "ca", vec![record("s2", 60.0)]);
    command(&mut b, "cb", vec![Change::RemoveSet { set: "s2".into() }]);
    server.sync(&mut a);
    server.sync(&mut b);
    let found = conflicts(&mut b);
    assert_eq!(settle(&mut b, &found[0], 1, false), []);
    assert_eq!(set_ids(&mut b, "again"), ["warm", "s1", "s3", "s:n1"]);
}

#[test]
fn a_warm_up_done_twice_is_called_one() {
    let mut server = Server::default();
    let (mut a, mut b) = with_an_exercise_twice(&mut server);
    command(&mut a, "ca", vec![record("warm", 20.0)]);
    command(&mut b, "cb", vec![record("warm", 40.0)]);
    server.sync(&mut a);
    server.sync(&mut b);
    // On the other device this time: what counts is from b, what is beside its own.
    server.sync(&mut a);
    let found = conflicts(&mut a);
    assert!(matches!(found[0].about, ConflictAbout::Set { warm_up: true, number: 1, .. }));
    let beside = &found[0].versions[1];
    assert_eq!((beside.device.as_deref(), beside.this_device), (Some("Phone a"), true));
}

#[test]
fn a_note_about_an_exercise_names_it_and_one_can_take_the_place_of_the_other() {
    let mut server = Server::default();
    let (mut a, mut b, _) = two_in_one_workout(&mut server);
    let about = entries(&mut a)[1].clone();
    let write = |text: &str| vec![Change::NoteEntry { entry: about.id.clone(), text: text.into() }];
    command(&mut a, "ca", write("elbows in"));
    command(&mut b, "cb", write("slow"));
    server.sync(&mut a);
    server.sync(&mut b);
    let found = conflicts(&mut b);
    let ConflictAbout::Note { exercise, .. } = &found[0].about else { panic!("{found:?}") };
    assert_eq!(exercise.as_deref(), Some(about.exercise.name.as_str()));
    assert_eq!(found[0].versions[0].shows, ConflictShows::Note { text: "slow".into() });
    assert_eq!(settle(&mut b, &found[0], 1, false), []);
    assert_eq!(entries(&mut b)[1].note, "elbows in");
}

#[test]
fn two_programs_at_once_ask_which_one_is_trained() {
    let mut server = Server::default();
    set_clock(START);
    let (mut a, mut b) = (signed_in("a"), signed_in("b"));
    start_run(&mut a, "ra", GZCLP, Some(100.0));
    start_run(&mut b, "rb", JACKED, Some(100.0));
    server.sync(&mut a);
    server.sync(&mut b);
    server.sync(&mut a);
    let run = |core: &mut Core| home(core).run.unwrap().id;
    assert_eq!([run(&mut a), run(&mut b)], ["rb", "rb"]);
    let found = conflicts(&mut a);
    assert_eq!(found.len(), 1, "{found:?}");
    assert_eq!((&found[0].about, found[0].both), (&ConflictAbout::ActiveProgram, false));
    assert_eq!(settle(&mut a, &found[0], 1, false), []);
    server.sync(&mut a);
    server.sync(&mut b);
    assert_eq!([run(&mut a), run(&mut b)], ["ra", "ra"]);
}

#[test]
fn two_accounts_on_one_device_never_mix() {
    let mut server = Server::default();
    set_clock(START);
    let mut core = signed_in("a");
    core.answer(Request::SetLanguage { language: "zh".into() });
    core.answer(Request::StartWorkout { id: "w1".into(), day: None });
    command(&mut core, "c1", vec![Change::Finish]);
    let other = open(&mut core, "u2", "x");
    let expected = OtherAccount {
        email: "u1@example.com".into(),
        workouts: 1,
        waiting_workouts: 1,
        waiting_changes: 0,
    };
    assert_eq!(other, Response::OtherAccount(expected));
    assert_eq!(account(&mut core).owner, Some(owner("u1")), "nothing happened yet");

    let view = switch(&mut core, "u2");
    assert_eq!((view.owner, view.waiting_workouts), (Some(owner("u2")), 0));
    let first = home(&mut core);
    assert_eq!((first.recent.len(), first.settings.language.as_str()), (0, "zh"));
    let Response::Programs(programs) = core.answer(Request::Programs) else { panic!() };
    assert_eq!(programs.len(), ALL.len());

    let view = switch(&mut core, "u1");
    assert_eq!((view.owner, view.waiting_workouts), (Some(owner("u1")), 1));
    assert_eq!(home(&mut core).recent.len(), 1);
    server.sync(&mut core);
    assert_eq!(server.events.iter().filter(|event| event["kind"] == "workout").count(), 1);
}

#[test]
fn leaving_the_account_keeps_the_data() {
    let mut server = Server::default();
    set_clock(START);
    let mut core = signed_in("a");
    core.answer(Request::StartWorkout { id: "w1".into(), day: None });
    server.sync(&mut core);
    let Response::Account(view) = core.answer(Request::LeaveAccount) else { panic!() };
    assert_eq!((view.owner, view.devices.len(), view.synced_at), (None, 0, None));
    assert_eq!(home(&mut core).open.len(), 1);
    // The next account starts with it.
    assert!(matches!(open(&mut core, "u2", "a2"), Response::Account(_)));
    let mut next = Server::default();
    next.sync(&mut core);
    assert_eq!(next.events.iter().filter(|event| event["kind"] == "workout").count(), 1);
}

fn switch(core: &mut Core, to: &str) -> AccountView {
    let device = format!("of {to}");
    let request =
        Request::SwitchAccount { account: owner(to), device, device_name: "Phone".into() };
    match core.answer(request) {
        Response::Account(view) => view,
        other => panic!("{other:?}"),
    }
}

fn train(core: &mut Core, id: &str) {
    let started = core.answer(Request::StartWorkout { id: id.into(), day: None });
    assert!(matches!(started, Response::Workout(_)), "{started:?}");
}

fn open_workouts(core: &mut Core) -> Vec<String> {
    home(core).open.into_iter().map(|card| card.id).collect()
}

fn backups(core: &mut Core) -> Vec<BackupCard> {
    let Response::Backups(backups) = core.answer(Request::Backups) else { panic!() };
    backups
}

/// `u2` has data aside, and `u1`, who trains here, deletes the account.
fn left_beside_another(core: &mut Core) {
    set_clock(START);
    open(core, "u2", "b");
    train(core, "of u2");
    switch(core, "u1");
    train(core, "of u1");
    core.answer(Request::LeaveAccount);
}

#[test]
fn what_nobody_owns_is_not_given_to_an_account_with_data_of_its_own() {
    let dir = TempDir::new("nobody");
    let mut core = Core::open(dir.file("fittin.db"), clock).unwrap();
    left_beside_another(&mut core);
    let before = backups(&mut core).len();

    assert!(matches!(open(&mut core, "u2", "x"), Response::Account(_)));
    assert_eq!(account(&mut core).owner, Some(owner("u2")));
    assert_eq!(open_workouts(&mut core), ["of u2"]);
    let made = backups(&mut core);
    assert_eq!((made.len(), &made[0].why), (before + 1, &BackupWhy::BeforeRestore));

    // There and back, as often as they like.
    for _ in 0..2 {
        switch(&mut core, "u1");
        assert!(open_workouts(&mut core).is_empty(), "the account is new here");
        switch(&mut core, "u2");
        assert_eq!(open_workouts(&mut core), ["of u2"]);
    }

    // What was nobody's can be had back, and what `u2` did since is not lost by it.
    train(&mut core, "later");
    wait(1_000.0);
    core.answer(Request::RestoreBackup { name: made[0].name.clone() });
    assert_eq!(account(&mut core).owner, None);
    assert_eq!(open_workouts(&mut core), ["of u1"]);
    wait(1_000.0);
    open(&mut core, "u2", "y");
    let mut own = open_workouts(&mut core);
    own.sort();
    assert_eq!(own, ["later", "of u2"]);
}

#[test]
fn without_a_backup_nobodys_data_stays_where_it_is() {
    let dir = TempDir::new("nobody-full");
    let mut core = Core::open(dir.file("fittin.db"), clock).unwrap();
    left_beside_another(&mut core);
    // Nothing can be written to a folder that is a file.
    std::fs::remove_dir_all(dir.file("backups")).unwrap();
    std::fs::write(dir.file("backups"), "").unwrap();
    let answer = open(&mut core, "u2", "x");
    assert!(matches!(answer, Response::Failed(Failure::Storage { .. })), "{answer:?}");
    assert_eq!(account(&mut core).owner, None);
    assert_eq!(open_workouts(&mut core), ["of u1"]);

    std::fs::remove_file(dir.file("backups")).unwrap();
    open(&mut core, "u2", "x");
    assert_eq!(open_workouts(&mut core), ["of u2"]);
}

#[test]
fn where_there_are_no_backups_an_account_finds_its_own_data_too() {
    let mut core = Core::in_memory(clock).unwrap();
    left_beside_another(&mut core);
    open(&mut core, "u2", "x");
    assert_eq!(open_workouts(&mut core), ["of u2"]);
    switch(&mut core, "u1");
    switch(&mut core, "u2");
    assert_eq!(open_workouts(&mut core), ["of u2"]);
}

#[test]
fn an_account_without_data_here_gets_what_nobody_owns() {
    let mut core = Core::in_memory(clock).unwrap();
    left_beside_another(&mut core);
    open(&mut core, "u3", "x");
    assert_eq!(open_workouts(&mut core), ["of u1"]);
    switch(&mut core, "u2");
    assert_eq!(open_workouts(&mut core), ["of u2"]);
}

#[test]
fn an_account_that_cannot_be_opened_changes_nothing() {
    let mut core = signed_in("a");
    train(&mut core, "w1");
    for id in ["", " u2"] {
        let device_name = "Phone".to_string();
        let request =
            Request::SwitchAccount { account: owner(id), device: "d".into(), device_name };
        refused(core.answer(request));
        assert_eq!(account(&mut core).owner, Some(owner("u1")));
        assert_eq!(open_workouts(&mut core), ["w1"]);
    }
}

#[test]
fn a_recording_stays_with_whoever_makes_it() {
    let mut core = signed_in("a");
    set_clock(START);
    let started = core.answer(Request::StartRecording {
        id: "rec".into(),
        activity: "cardio:cycling".into(),
        at: START,
        ticks: START,
        auto_pause: false,
    });
    assert!(matches!(started, Response::Recording(_)), "{started:?}");
    switch(&mut core, "u2");
    refused(core.answer(Request::Recording { id: "rec".into() }));
    switch(&mut core, "u1");
    assert!(matches!(core.answer(Request::Recording { id: "rec".into() }), Response::Recording(_)));
}

#[test]
fn a_restored_backup_does_not_undo_what_the_account_has() {
    let mut server = Server::default();
    let dir = TempDir::new("sync");
    set_clock(START);
    let mut core = Core::open(dir.file("fittin.db"), clock).unwrap();
    open(&mut core, "u1", "a");
    server.sync(&mut core);
    let Response::Backups(backups) = core.answer(Request::MakeBackup) else { panic!() };
    core.answer(Request::StartWorkout { id: "w1".into(), day: None });
    server.sync(&mut core);
    core.answer(Request::RestoreBackup { name: backups[0].name.clone() });
    assert_eq!(home(&mut core).open.len(), 0);
    refused(core.answer(Request::SyncCall));
    open(&mut core, "u1", "a2");
    server.sync(&mut core);
    assert_eq!(home(&mut core).open.len(), 1);
}
