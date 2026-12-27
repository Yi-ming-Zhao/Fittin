//! Values of the requests and answers about the account and what is in it.

use fittin_api::wire::{
    AccountDevice, AccountOwner, AccountView, CardioCard, CardioIcon, CardioSource, Conflict,
    ConflictAbout, ConflictShows, ConflictVersion, ConflictWorkout, DoneSet, LengthUnit,
    OtherAccount, Request, Response, RouteHere, RoutePart, RouteToSend, ServerCall, Synced,
    TakenRoute, Tempo, UnusualWeight, WeightUnit,
};
use serde_reflection::Tracer;

use super::{kg, lbs};

/// Enums first, as in `registry`.
pub fn trace(tracer: &mut Tracer) {
    tracer.trace_simple_type::<ConflictAbout>().unwrap();
    tracer.trace_simple_type::<ConflictShows>().unwrap();
    tracer.trace_simple_type::<TakenRoute>().unwrap();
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
        ("routes-here", Request::RoutesHere),
        ("route-to-send", Request::RouteToSend { record: "r1".into() }),
        (
            "take-route",
            Request::TakeRoute {
                id: "cardio-record:1".into(),
                manifest: "{\"version\":1}".into(),
                parts: vec!["{\"points\":[]}".into()],
            },
        ),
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
        (
            "check-weight",
            Request::CheckWeight { workout: "w1".into(), set: "e1s1".into(), typed: kg(250.0) },
        ),
        (
            "save-setup",
            Request::SaveSetup {
                workout: "w1".into(),
                entry: "e1".into(),
                text: "Rack 14, seat 4".into(),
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
    let measurement = |weight_unit, waist_unit| ConflictShows::Measurement {
        at: 1_766_000_000_000.0,
        weight: Some(82.4),
        weight_unit,
        body_fat: None,
        waist: Some(84.5),
        waist_unit,
        note: String::new(),
    };
    let run = |km| ConflictShows::Cardio {
        card: CardioCard {
            id: "r1".into(),
            activity: "running".into(),
            name: name(),
            icon: CardioIcon::Run,
            tempo: Tempo::PerKm,
            at: 1_766_000_000_000.0,
            seconds: 1690.0,
            km,
            pace: None,
            speed: None,
            source: CardioSource::Manual,
        },
        note: "Easy".into(),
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
        conflict(
            ConflictAbout::Measurement { at: 1_766_000_000_000.0 },
            measurement(WeightUnit::Kg, LengthUnit::Cm),
            measurement(WeightUnit::Lbs, LengthUnit::Inch),
        ),
        conflict(
            ConflictAbout::Cardio { name: name(), at: 1_766_000_000_000.0 },
            run(Some(5.29)),
            run(None),
        ),
        conflict(
            ConflictAbout::Activity { name: name() },
            ConflictShows::Activity { name: name() },
            ConflictShows::Activity { name: "Rucking".into() },
        ),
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
    let to_send = RouteToSend {
        id: "cardio-record:1".into(),
        session: "{\"phase\":\"finished\"}".into(),
        parts: vec![RoutePart { hash: "ab12".into(), body: "{\"points\":[]}".into() }],
    };
    let unusual = UnusualWeight { last: kg(100.0), times: 2.3, instead: Some(lbs(225.0)) };
    vec![
        ("account-of-nobody", Response::Account(nobody)),
        ("account", Response::Account(somebody)),
        ("other-account", Response::OtherAccount(other)),
        ("server-call", Response::ServerCall(call)),
        ("synced", Response::Synced(Synced { more: true, changed: false })),
        ("conflicts", Response::Conflicts(conflicts())),
        ("weight-check", Response::WeightCheck(Some(unusual))),
        ("weight-check-none", Response::WeightCheck(None)),
        (
            "routes-here",
            Response::RoutesHere(vec![RouteHere {
                record: "r1".into(),
                id: "cardio-record:1".into(),
            }]),
        ),
        ("route-to-send", Response::RouteToSend(Some(to_send))),
        ("route-too-long", Response::RouteToSend(None)),
        ("route-added", Response::RouteTaken(TakenRoute::Added { record: "r1".into() })),
        ("route-made", Response::RouteTaken(TakenRoute::Made { record: "r1".into() })),
        ("route-here", Response::RouteTaken(TakenRoute::Here { record: "r1".into() })),
        ("route-damaged", Response::RouteTaken(TakenRoute::Damaged)),
    ]
}
