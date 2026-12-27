//! Values of the requests and answers about the account and what is in it.

use fittin_api::wire::{
    AccountDevice, AccountOwner, AccountView, Conflict, ConflictAbout, ConflictShows,
    ConflictVersion, ConflictWorkout, DoneSet, OtherAccount, Request, Response, ServerCall, Synced,
};
use serde_reflection::Tracer;

use super::kg;

/// Enums first, as in `registry`.
pub fn trace(tracer: &mut Tracer) {
    tracer.trace_simple_type::<ConflictAbout>().unwrap();
    tracer.trace_simple_type::<ConflictShows>().unwrap();
}

fn owner() -> AccountOwner {
    AccountOwner { id: "5b0c".into(), email: "lifter@example.com".into() }
}

pub fn requests() -> Vec<(&'static str, Request)> {
    let (account, device) = (owner(), "d1".to_string());
    let device_name = "手机".to_string();
    vec![
        ("account", Request::Account),
        (
            "open-account",
            Request::OpenAccount {
                account: account.clone(),
                device: device.clone(),
                device_name: device_name.clone(),
            },
        ),
        ("switch-account", Request::SwitchAccount { account, device, device_name }),
        ("leave-account", Request::LeaveAccount),
        ("sync-call", Request::SyncCall),
        ("sync-answer", Request::SyncAnswer { status: 200, body: "{\"after\":0}".into() }),
        ("conflicts", Request::Conflicts),
        (
            "settle",
            Request::Settle {
                conflict: "gym:gym:kg".into(),
                keep: "now".into(),
                both: true,
                new_id: "n1".into(),
            },
        ),
    ]
}

fn version(id: &str, shows: ConflictShows) -> ConflictVersion {
    ConflictVersion {
        id: id.into(),
        device: Some("Pixel 9".into()),
        this_device: id == "now",
        at: Some(1_766_000_000_000.0),
        shows,
    }
}

fn conflicts() -> Vec<Conflict> {
    let workout = || ConflictWorkout {
        id: "w1".into(),
        title: "Squat Focus".into(),
        started_at: 1_766_000_000_000.0,
    };
    let set = |weight, timed| {
        let done = DoneSet { weight: Some(kg(weight)), reps: 5, rpe: Some(8.0) };
        ConflictShows::Set { done, timed }
    };
    let conflict = |about, first, second| Conflict {
        id: "id".into(),
        about,
        versions: vec![version("now", first), version("12", second)],
        both: true,
    };
    let of_set = ConflictAbout::Set {
        workout: workout(),
        exercise: "Squat".into(),
        number: 2,
        warm_up: false,
    };
    let of_note = ConflictAbout::Note { workout: workout(), exercise: Some("Squat".into()) };
    let name = || "Garage".to_string();
    let program = |weeks| ConflictShows::Program { name: name(), weeks, days: 4 };
    let gym = |bars: &[&str]| ConflictShows::Gym {
        name: name(),
        bars: bars.iter().map(ToString::to_string).collect(),
    };
    let palette =
        |color: &str| ConflictShows::Palette { name: name(), colors: vec![color.to_string()] };
    vec![
        conflict(of_set, set(100.0, false), set(102.5, true)),
        conflict(of_note, ConflictShows::Nothing, ConflictShows::Note { text: "膝盖".into() }),
        conflict(
            ConflictAbout::ActiveProgram,
            ConflictShows::Nothing,
            ConflictShows::ActiveProgram { name: name() },
        ),
        conflict(ConflictAbout::Program { name: name() }, program(8), program(12)),
        conflict(
            ConflictAbout::Exercise { name: name() },
            ConflictShows::Exercise { name: name() },
            ConflictShows::Exercise { name: "Hall".into() },
        ),
        conflict(ConflictAbout::Gym { name: name() }, gym(&[]), gym(&["Power bar"])),
        conflict(ConflictAbout::Palette { name: name() }, palette("#101010"), palette("#F0F0F0")),
    ]
}

pub fn responses() -> Vec<(&'static str, Response)> {
    let nobody = AccountView {
        owner: None,
        synced_at: None,
        waiting_workouts: 0,
        waiting_changes: 0,
        refused: 0,
        unread: 0,
        needs_update: false,
        conflicts: 0,
        devices: vec![],
    };
    let somebody = AccountView {
        owner: Some(owner()),
        synced_at: Some(1_766_000_000_000.0),
        waiting_workouts: 1,
        waiting_changes: 2,
        refused: 3,
        unread: 4,
        needs_update: true,
        conflicts: 5,
        devices: vec![AccountDevice {
            id: "d1".into(),
            name: "手机".into(),
            synced_at: 1_766_000_000_000.0,
            this_device: true,
        }],
    };
    let other = OtherAccount {
        email: "other@example.com".into(),
        workouts: 37,
        waiting_workouts: 1,
        waiting_changes: 0,
    };
    let call = ServerCall { path: "/v2/sync".into(), body: "{}".into() };
    vec![
        ("account-of-nobody", Response::Account(nobody)),
        ("account", Response::Account(somebody)),
        ("other-account", Response::OtherAccount(other)),
        ("server-call", Response::ServerCall(call)),
        ("synced", Response::Synced(Synced { more: true, changed: false })),
        ("conflicts", Response::Conflicts(conflicts())),
    ]
}
