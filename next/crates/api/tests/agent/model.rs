//! A model that says what the test wants, through the requests the app sends.
#![allow(dead_code)]

use fittin_api::Core;
use fittin_api::wire::{
    AgentCall, AgentEnd, AgentProposal, AgentView, ChatItem, ChatPhase, ChatTurn, ChatView,
    Request, Response,
};
use serde_json::{Value, json};

pub const CHAT: &str = "chat-1";
/// Tokyo.
pub const OFFSET: i32 = 540;

pub fn agent(response: Response) -> AgentView {
    match response {
        Response::Agent(view) => view,
        other => panic!("{other:?}"),
    }
}

pub fn turn(response: Response) -> ChatTurn {
    match response {
        Response::ChatTurn(turn) => turn,
        other => panic!("{other:?}"),
    }
}

pub fn chat(core: &mut Core, id: &str) -> ChatView {
    match core.answer(Request::Chat { id: id.into(), before: None }) {
        Response::Chat(view) => view,
        other => panic!("{other:?}"),
    }
}

pub fn changes(core: &mut Core) -> Vec<AgentProposal> {
    match core.answer(Request::AgentChanges) {
        Response::AgentChanges(changes) => changes,
        other => panic!("{other:?}"),
    }
}

pub fn connect(core: &mut Core) {
    let setup = Request::SaveAgentSetup {
        base_url: "https://example.com/v1".into(),
        model: "big".into(),
        context_tokens: 32_768,
    };
    assert!(agent(core.answer(setup)).setup.is_some());
}

pub fn ask(core: &mut Core, id: &str, text: &str) -> ChatTurn {
    let (chat, id, text) = (CHAT.into(), id.into(), text.into());
    turn(core.answer(Request::AskAgent { chat, id, text, offset_minutes: OFFSET }))
}

pub fn decide(core: &mut Core, id: &str, confirm: bool) -> ChatTurn {
    let id = id.into();
    turn(core.answer(Request::DecideProposal { id, confirm, offset_minutes: OFFSET }))
}

pub fn resume(core: &mut Core) -> ChatTurn {
    turn(core.answer(Request::ResumeAgent { chat: CHAT.into(), offset_minutes: OFFSET }))
}

pub fn call(turn: &ChatTurn) -> AgentCall {
    turn.call.clone().unwrap_or_else(|| panic!("no call: {turn:?}"))
}

pub fn body(turn: &ChatTurn) -> Value {
    serde_json::from_str(&call(turn).body).unwrap()
}

pub fn event(delta: &Value, finish: Option<&str>) -> String {
    let choice = json!({ "index": 0, "delta": delta, "finish_reason": finish });
    format!("data: {}\n\n", json!({ "choices": [choice] }))
}

pub fn piece(core: &mut Core, call: &AgentCall, text: String) -> ChatTurn {
    turn(core.answer(Request::AgentPiece { call: call.id.clone(), text }))
}

pub fn end(core: &mut Core, call: &AgentCall, end: AgentEnd) -> ChatTurn {
    turn(core.answer(Request::AgentEnded { call: call.id.clone(), end }))
}

/// The model writes this and is finished.
pub fn say(core: &mut Core, to: &ChatTurn, text: &str) -> ChatTurn {
    let call = call(to);
    piece(core, &call, event(&json!({ "content": text }), Some("stop")));
    end(core, &call, AgentEnd::Done)
}

/// The model asks for these tools at once.
pub fn use_tools(core: &mut Core, to: &ChatTurn, tools: &[(&str, Value)]) -> ChatTurn {
    let call = call(to);
    let calls: Vec<Value> = (0..)
        .zip(tools)
        .map(|(index, (tool, arguments))| {
            json!({ "index": index, "id": format!("{}-{index}", call.id), "type": "function",
                    "function": { "name": tool, "arguments": arguments.to_string() } })
        })
        .collect();
    piece(core, &call, event(&json!({ "tool_calls": calls }), Some("tool_calls")));
    end(core, &call, AgentEnd::Done)
}

/// What the tools of the last step answered, as the model reads it.
pub fn results(turn: &ChatTurn) -> Vec<Value> {
    let body = body(turn);
    let messages = body["messages"].as_array().unwrap().iter().rev();
    let mut results: Vec<Value> = messages
        .take_while(|message| message["role"] == "tool")
        .map(|message| serde_json::from_str(message["content"].as_str().unwrap()).unwrap())
        .collect();
    results.reverse();
    results
}

/// Asks something, and the model reads one thing for it.
pub fn read(core: &mut Core, tool: &str, arguments: Value) -> (Value, ChatTurn) {
    let id = format!("q-{tool}-{arguments}");
    let chat = format!("chat-{}", id.len());
    let request =
        Request::AskAgent { chat, id: "q".into(), text: "Look.".into(), offset_minutes: OFFSET };
    let asked = turn(core.answer(Request::clone(&request)));
    // The same chat may be there from another read: ask once more in it.
    let asked = if asked.call.is_some() {
        asked
    } else {
        let Request::AskAgent { chat, text, offset_minutes, .. } = request else { panic!() };
        turn(core.answer(Request::AskAgent { chat, id, text, offset_minutes }))
    };
    let next = use_tools(core, &asked, &[(tool, arguments)]);
    let mut results = results(&next);
    assert_eq!(results.len(), 1);
    (results.remove(0), next)
}

pub fn proposals(items: &[ChatItem]) -> Vec<AgentProposal> {
    let of = |item: &ChatItem| match item {
        ChatItem::Proposal(proposal) => Some(proposal.clone()),
        _ => None,
    };
    items.iter().filter_map(of).collect()
}

/// Asks for something, the model proposes it, and the card is there.
pub fn propose(core: &mut Core, id: &str, tool: &str, arguments: Value) -> AgentProposal {
    let asked = ask(core, id, "Change it.");
    let waits = use_tools(core, &asked, &[(tool, arguments)]);
    assert_eq!(waits.phase, ChatPhase::Waiting, "{waits:?}");
    assert_eq!(waits.call, None);
    let mut found = proposals(&waits.items);
    assert_eq!(found.len(), 1);
    found.remove(0)
}

/// One line for each item, to compare.
pub fn lines(items: &[ChatItem]) -> Vec<String> {
    let line = |item: &ChatItem| match item {
        ChatItem::Question { text, steered, .. } => {
            format!("{} {text}", if *steered { "meanwhile:" } else { "lifter:" })
        }
        ChatItem::Answer { plain, end, .. } => format!("model: {plain} ({end:?})"),
        ChatItem::Read(line) => {
            let failed = if line.failed { " failed" } else { "" };
            format!("read: {:?} {:?} {:?}{failed}", line.tool, line.subject, line.count)
        }
        ChatItem::Chart(chart) => format!("chart: {} {}", chart.exercise.name, chart.points.len()),
        ChatItem::Proposal(proposal) => {
            format!("proposal: {:?} {:?}", proposal.kind, proposal.state)
        }
        ChatItem::Shortened { .. } => "shortened".to_string(),
    };
    items.iter().map(line).collect()
}
