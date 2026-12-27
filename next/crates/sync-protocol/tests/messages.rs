//! The messages as they stand on the wire. The server is written in another language and
//! reads the same names, so a change here breaks devices that are not updated yet.

use fittin_sync_protocol::{Answer, Device, Event, FORMAT, Kind, News, PROTOCOL, Placed, Push};
use serde_json::{Value, json};

fn event() -> Event {
    Event {
        id: "command:w1:c1".into(),
        kind: Kind::Command,
        key: "w1".into(),
        item: "c1".into(),
        base: 7,
        device: "phone".into(),
        at: 1_766_000_000_000,
        format: FORMAT,
        body: json!({"changes": ["finish"], "at": 1}),
    }
}

#[test]
fn a_push_has_these_names() {
    let push = Push {
        protocol: PROTOCOL,
        device: Device { id: "phone".into(), name: "iPhone".into() },
        after: 7,
        events: vec![event(), Event { item: String::new(), kind: Kind::Workout, ..event() }],
    };
    let written = serde_json::to_value(&push).unwrap();
    let expected = json!({
        "protocol": 1,
        "device": {"id": "phone", "name": "iPhone"},
        "after": 7,
        "events": [
            {"id": "command:w1:c1", "kind": "command", "key": "w1", "item": "c1", "base": 7,
             "device": "phone", "at": 1_766_000_000_000_i64, "format": 1,
             "body": {"changes": ["finish"], "at": 1}},
            {"id": "command:w1:c1", "kind": "workout", "key": "w1", "base": 7,
             "device": "phone", "at": 1_766_000_000_000_i64, "format": 1,
             "body": {"changes": ["finish"], "at": 1}},
        ],
    });
    assert_eq!(written, expected);
    assert_eq!(serde_json::from_value::<Push>(written).unwrap(), push);
}

#[test]
fn an_answer_is_read_with_events_of_both_kinds() {
    let text = json!({
        "after": 7,
        "events": [
            {"seq": 8, "id": "gym:1", "kind": "gym", "key": "home", "base": 3, "device": "tablet",
             "at": 5, "format": 1, "body": {"deleted": 0}},
            {"seq": 9, "id": "command:w1:c1"},
            {"seq": 10, "id": "meet:1", "kind": "meet", "key": "m", "base": 3, "device": "tablet",
             "at": 5, "format": FORMAT + 1, "body": [1]},
        ],
        "upto": 10, "more": false,
        "refused": [{"id": "photo:1", "why": "too_large"}],
        "devices": [{"id": "phone", "name": "iPhone", "seen_at": 5}],
        "added later": true,
    });
    let answer: Answer = serde_json::from_value(text).unwrap();
    let News::Event(Placed { seq: 8, event }) = &answer.events[0] else { panic!("{answer:?}") };
    assert_eq!((event.kind, event.item.as_str(), event.base), (Kind::Gym, "", 3));
    assert_eq!(answer.events[1], News::Own { seq: 9, id: "command:w1:c1".into() });
    assert_eq!(answer.events[2], News::Newer { seq: 10, format: FORMAT + 1 });
    assert_eq!((answer.upto, answer.more), (10, false));
    assert_eq!(answer.refused[0].why, "too_large");
    assert_eq!(answer.devices[0].name, "iPhone");
}

#[test]
fn a_kind_is_the_same_word_everywhere() {
    let all = [
        (Kind::Setting, "setting", false, false),
        (Kind::ActiveRun, "active_run", false, true),
        (Kind::Program, "program", false, true),
        (Kind::Run, "run", false, false),
        (Kind::RunChange, "run_change", true, true),
        (Kind::Workout, "workout", true, true),
        (Kind::Command, "command", true, true),
        (Kind::Exercise, "exercise", false, true),
        (Kind::Gym, "gym", false, true),
        (Kind::Palette, "palette", false, true),
        (Kind::Measurement, "measurement", false, true),
        (Kind::Photo, "photo", false, true),
        (Kind::CardioRecord, "cardio_record", false, true),
        (Kind::CardioActivity, "cardio_activity", false, true),
        (Kind::Settled, "settled", false, false),
    ];
    for (kind, word, only_added, asks) in all {
        assert_eq!(kind.word(), word);
        assert_eq!(serde_json::to_value(kind).unwrap(), Value::String(word.into()));
        assert_eq!(Kind::from_word(word), Some(kind));
        assert_eq!((kind.only_added(), kind.asks()), (only_added, asks), "{word}");
    }
    assert_eq!(Kind::from_word("meet"), None);
}

#[test]
fn a_device_knows_what_it_did_and_what_it_read() {
    let event = event();
    assert!(event.saw("tablet", 7));
    assert!(!event.saw("tablet", 8));
    assert!(event.saw("phone", 8));
}

#[test]
fn an_event_that_is_not_newer_and_makes_no_sense_is_an_error() {
    let event = json!({"after": 0, "upto": 1, "more": false,
                       "events": [{"seq": 1, "id": "x", "kind": "meet", "format": FORMAT}]});
    assert!(serde_json::from_value::<Answer>(event).is_err());
}
