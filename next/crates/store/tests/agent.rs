//! What the store keeps for the assistant.

mod common;

use common::TempDir;
use fittin_agent::message::{Answer, Said};
use fittin_agent::proposal::{Proposal, State};
use fittin_agent::{Message, Provider};
use fittin_store::Store;
use fittin_store::agent::MOST_EVENTS;
use serde_json::json;

fn asked(id: &str, at: i64) -> Message {
    let said = Said::Lifter { text: format!("question {id}"), steered: false };
    Message { id: id.into(), at, said }
}

fn answered(id: &str, at: i64) -> Message {
    let said = Said::Model(Answer { text: format!("answer {id}"), ..Answer::default() });
    Message { id: id.into(), at, said }
}

fn proposal(id: &str, conversation: &str, at: i64, state: State) -> Proposal {
    let doc = json!({ "of": id });
    Proposal { id: id.into(), conversation: conversation.into(), at, state, decided_at: None, doc }
}

fn ids(store: &Store, before: Option<i64>, limit: u32) -> Vec<String> {
    let all = store.agent_conversations(before, limit).unwrap();
    all.into_iter().map(|conversation| conversation.id).collect()
}

#[test]
fn a_conversation_keeps_its_messages_in_order_and_its_first_title() {
    let dir = TempDir::new("agent-talk");
    let path = dir.file("app.db");
    let mut store = Store::open(&path).unwrap();
    // Nothing said: no conversation.
    store.add_agent_messages("empty", "Nothing", &[]).unwrap();
    store.add_agent_messages("a", "Bench", &[asked("1", 10)]).unwrap();
    store.add_agent_messages("b", "Squat", &[asked("2", 20)]).unwrap();
    store.add_agent_messages("a", "Later", &[answered("3", 30), asked("4", 31)]).unwrap();
    drop(store);

    let store = Store::open(&path).unwrap();
    let messages = store.agent_messages("a").unwrap();
    assert_eq!(messages, [asked("1", 10), answered("3", 30), asked("4", 31)]);
    let a = store.agent_conversation("a").unwrap().unwrap();
    assert_eq!((a.title.as_str(), a.created_at_ms, a.updated_at_ms), ("Bench", 10, 31));
    assert_eq!(store.agent_conversation("empty").unwrap(), None);
    // The one with the newest message first, a page at a time.
    assert_eq!(ids(&store, None, 9), ["a", "b"]);
    assert_eq!(ids(&store, None, 1), ["a"]);
    assert_eq!(ids(&store, Some(31), 9), ["b"]);
}

#[test]
fn a_deleted_conversation_leaves_the_changes_that_were_made() {
    let mut store = Store::open_in_memory().unwrap();
    store.add_agent_messages("a", "Bench", &[asked("1", 10)]).unwrap();
    store.add_agent_messages("b", "Squat", &[asked("2", 20)]).unwrap();
    for (id, conversation, at, state) in [
        ("waits", "a", 11, State::Waiting),
        ("made", "a", 12, State::Confirmed),
        ("no", "a", 13, State::Rejected),
        ("back", "a", 14, State::Undone),
        ("other", "b", 15, State::Waiting),
    ] {
        store.save_agent_proposal(&proposal(id, conversation, at, state)).unwrap();
    }
    assert!(store.delete_agent_conversation("a").unwrap());
    assert!(!store.delete_agent_conversation("a").unwrap());

    assert_eq!(store.agent_messages("a").unwrap(), []);
    assert_eq!(store.agent_messages("b").unwrap().len(), 1);
    assert_eq!(store.agent_proposal("waits").unwrap(), None);
    assert!(store.agent_proposal("other").unwrap().is_some());
    let changes: Vec<String> =
        store.agent_changes().unwrap().into_iter().map(|change| change.id).collect();
    assert_eq!(changes, ["back", "made"], "made or taken back, the newest first");
}

#[test]
fn a_decision_is_saved_over_the_proposal() {
    let mut store = Store::open_in_memory().unwrap();
    let mut one = proposal("p", "a", 5, State::Waiting);
    store.save_agent_proposal(&one).unwrap();
    one.state = State::Confirmed;
    one.decided_at = Some(9);
    one.doc = json!({ "undo": [1, 2] });
    store.save_agent_proposal(&one).unwrap();
    assert_eq!(store.agent_proposal("p").unwrap(), Some(one));
}

#[test]
fn settings_and_preferences_can_be_changed_and_taken_away() {
    let mut store = Store::open_in_memory().unwrap();
    assert_eq!(store.agent_provider().unwrap(), None);
    let provider = Provider::read("https://models.example/v1", "a-model", 32_000).unwrap();
    store.set_agent_provider(Some(&provider)).unwrap();
    assert_eq!(store.agent_provider().unwrap(), Some(provider));
    store.set_agent_provider(None).unwrap();
    assert_eq!(store.agent_provider().unwrap(), None);

    store.save_agent_preference("1", "Weekends only", 1).unwrap();
    store.save_agent_preference("2", "Short answers", 2).unwrap();
    store.save_agent_preference("1", "Not on Sundays", 3).unwrap();
    let texts = |store: &Store| -> Vec<String> {
        store.agent_preferences().unwrap().into_iter().map(|one| one.text).collect()
    };
    assert_eq!(texts(&store), ["Not on Sundays", "Short answers"]);
    store.delete_agent_preferences(Some("1")).unwrap();
    assert_eq!(texts(&store), ["Short answers"]);
    store.delete_agent_preferences(None).unwrap();
    assert_eq!(texts(&store), [""; 0]);
}

#[test]
fn only_the_newest_events_are_kept() {
    let mut store = Store::open_in_memory().unwrap();
    let most = i64::from(MOST_EVENTS);
    for at in 0..most + 3 {
        store.add_agent_event(at, &json!({ "at": at })).unwrap();
    }
    let events = store.agent_events().unwrap();
    assert_eq!(events.len() as i64, most);
    assert_eq!(events[0], (3, json!({ "at": 3 })));
    assert_eq!(events.last().unwrap().0, most + 2);
}
