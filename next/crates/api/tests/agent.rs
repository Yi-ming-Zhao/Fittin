//! The assistant: from a question to its answer, with a model that says what the test
//! wants. What it reads and proposes is in `agent_tools.rs`.

mod common;
#[path = "agent/model.rs"]
mod model;

use common::*;
use fittin_api::Core;
use fittin_api::wire::{
    AgentCall, AgentEnd, AgentFault, AgentFaultKind, AgentSetupProblem, AgentTest, AgentTestResult,
    AgentTool, ChatItem, ChatPhase, ChatTurn, Request, Response,
};
use model::*;
use serde_json::{Value, json};

fn failed(turn: &ChatTurn) -> AgentFaultKind {
    match &turn.phase {
        ChatPhase::Failed(fault) => fault.kind,
        other => panic!("{other:?}"),
    }
}

fn refused_with(status: u32, body: &str) -> AgentEnd {
    AgentEnd::Refused { status, body: body.into() }
}

// ---- The connection ----

#[test]
fn a_service_is_connected_changed_and_taken_away() {
    let mut core = core();
    let first = agent(core.answer(Request::Agent));
    assert_eq!((first.setup, first.last_chat, first.remembers), (None, None, true));
    assert_eq!((first.preferences.len(), first.most_preferences), (0, 50));
    let save = |base_url: &str, model: &str, context_tokens| Request::SaveAgentSetup {
        base_url: base_url.into(),
        model: model.into(),
        context_tokens,
    };
    let wrong = core.answer(save("http://example.com", "", 1));
    assert_eq!(
        wrong,
        Response::AgentSetupProblems(vec![
            AgentSetupProblem::NotSecure,
            AgentSetupProblem::NoModel,
            AgentSetupProblem::Context,
        ])
    );
    assert_eq!(agent(core.answer(Request::Agent)).setup, None);

    let setup = agent(core.answer(save("https://Example.com/v1/chat/completions", " big ", 8_192)));
    let setup = setup.setup.unwrap();
    assert_eq!((setup.base_url.as_str(), setup.model.as_str()), ("https://example.com/v1", "big"));
    assert_eq!((setup.host.as_str(), setup.context_tokens), ("example.com", 8_192));
    assert_eq!(setup.tested, None);

    // A test counts for this service and model, whatever the context.
    assert_eq!(test(&mut core, &[ping()]), AgentTestResult::Tools);
    let tested = |response| agent(response).setup.unwrap().tested.map(|tested| tested.tools);
    assert_eq!(tested(core.answer(save("https://example.com/v1", "big", 32_768))), Some(true));
    assert_eq!(tested(core.answer(save("https://example.com/v1", "small", 32_768))), None);

    let gone = agent(core.answer(Request::ClearAgentSetup));
    assert_eq!(gone.setup, None);
    assert_eq!(failed(&ask(&mut core, "q1", "Hello")), AgentFaultKind::NoSetup);
}

fn step(core: &mut Core, request: Request) -> AgentTest {
    match core.answer(request) {
        Response::AgentTest(test) => test,
        other => panic!("{other:?}"),
    }
}

fn ping() -> AgentEnd {
    AgentEnd::Done
}

/// Runs a test in which the calls end like this. A call that ends well is answered with
/// the tool, when it offers one.
fn test(core: &mut Core, ends: &[AgentEnd]) -> AgentTestResult {
    let mut state = step(core, Request::TestAgent);
    for end in ends {
        let call: AgentCall = state.call.unwrap_or_else(|| panic!("no call for {end:?}"));
        assert_eq!(call.url, "https://example.com/v1/chat/completions");
        if *end == AgentEnd::Done {
            let body: Value = serde_json::from_str(&call.body).unwrap();
            let delta = if body.get("tools").is_some() {
                json!({ "tool_calls": [{ "id": "a", "function": { "name": "ping" } }] })
            } else {
                json!({ "content": "Hello" })
            };
            let text = event(&delta, Some("stop"));
            let more = step(core, Request::AgentPiece { call: call.id.clone(), text });
            assert_eq!(more, AgentTest { call: None, result: None });
        }
        state = step(core, Request::AgentEnded { call: call.id, end: end.clone() });
    }
    assert_eq!(state.call, None);
    state.result.unwrap()
}

#[test]
fn a_test_says_what_the_connection_can_do() {
    let mut core = core();
    let no_setup = AgentFault { kind: AgentFaultKind::NoSetup, said: None };
    assert_eq!(test(&mut core, &[]), AgentTestResult::Failed(no_setup));
    connect(&mut core);
    let tools = |core: &mut Core| {
        agent(core.answer(Request::Agent)).setup.unwrap().tested.map(|tested| tested.tools)
    };
    assert_eq!(test(&mut core, &[ping()]), AgentTestResult::Tools);
    assert_eq!(tools(&mut core), Some(true));
    let no = || refused_with(400, r#"{"error":{"message":"stream_options?"}}"#);
    // It is asked for less and less.
    assert_eq!(test(&mut core, &[no(), ping()]), AgentTestResult::Tools);
    let not_found = refused_with(404, r#"{"error":{"message":"no tools"}}"#);
    assert_eq!(test(&mut core, &[no(), not_found, ping()]), AgentTestResult::ChatOnly);
    assert_eq!(tools(&mut core), Some(false));
    // The first refusal is told, not the last.
    let last = refused_with(422, r#"{"error":{"message":"other"}}"#);
    let first = AgentFault { kind: AgentFaultKind::Refused, said: Some("stream_options?".into()) };
    assert_eq!(test(&mut core, &[no(), no(), last]), AgentTestResult::Failed(first));
    for (end, kind) in [
        (refused_with(401, "{}"), AgentFaultKind::Key),
        (refused_with(429, ""), AgentFaultKind::Limit),
        (refused_with(503, ""), AgentFaultKind::Service),
        (AgentEnd::Unreachable, AgentFaultKind::Unreachable),
        (AgentEnd::TimedOut, AgentFaultKind::TimedOut),
        (AgentEnd::NoKey, AgentFaultKind::NoKey),
    ] {
        let fault = AgentFault { kind, said: None };
        assert_eq!(test(&mut core, &[end]), AgentTestResult::Failed(fault));
    }
}

#[test]
fn a_model_that_writes_instead_of_using_the_tool_can_only_chat() {
    let mut core = core();
    connect(&mut core);
    let call = step(&mut core, Request::TestAgent).call.unwrap();
    let text = event(&json!({ "content": "ping" }), Some("stop"));
    step(&mut core, Request::AgentPiece { call: call.id.clone(), text });
    let done = step(&mut core, Request::AgentEnded { call: call.id, end: AgentEnd::Done });
    assert_eq!(done.result, Some(AgentTestResult::ChatOnly));
}

#[test]
fn tokens_are_asked_for_when_the_service_counted_them_in_the_test() {
    let counts = |refusals: usize, counted: bool| {
        let mut core = core();
        connect(&mut core);
        let mut call = step(&mut core, Request::TestAgent).call.unwrap();
        assert!(call.body.contains("include_usage"));
        for _ in 0..refusals {
            let end = refused_with(400, "{}");
            call = step(&mut core, Request::AgentEnded { call: call.id, end }).call.unwrap();
            assert!(!call.body.contains("include_usage"));
        }
        let ping = json!({ "tool_calls": [{ "id": "a", "function": { "name": "ping" } }] });
        let mut text = event(&ping, Some("stop"));
        if counted {
            let usage = json!({ "prompt_tokens": 20, "completion_tokens": 3 });
            text += &format!("data: {}\n\n", json!({ "choices": [], "usage": usage }));
        }
        step(&mut core, Request::AgentPiece { call: call.id.clone(), text });
        step(&mut core, Request::AgentEnded { call: call.id, end: AgentEnd::Done });
        body(&ask(&mut core, "q1", "Hello")).get("stream_options").is_some()
    };
    assert!(counts(0, true));
    assert!(!counts(0, false), "it was asked and did not count");
    assert!(!counts(1, true), "it refused the first request, perhaps because of this");
}

#[test]
fn a_test_leaves_an_answer_that_is_being_written_alone() {
    let mut core = core();
    connect(&mut core);
    let asked = ask(&mut core, "q1", "Hello");
    step(&mut core, Request::TestAgent);
    let writes = piece(&mut core, &call(&asked), event(&json!({ "content": "Hi" }), None));
    assert_eq!(lines(&writes.items), ["lifter: Hello", "model: Hi (Open)"]);
}

#[test]
fn a_test_of_something_else_than_a_service_fails() {
    let mut core = core();
    connect(&mut core);
    let kind = |result: Option<AgentTestResult>| match result {
        Some(AgentTestResult::Failed(fault)) => fault.kind,
        other => panic!("{other:?}"),
    };
    let call = step(&mut core, Request::TestAgent).call.unwrap();
    let text = "<!DOCTYPE html>\n<html>".to_string();
    let page = step(&mut core, Request::AgentPiece { call: call.id.clone(), text });
    assert_eq!(kind(page.result), AgentFaultKind::NotAnAnswer);
    // What still comes of that call is no longer looked at.
    let late = turn(core.answer(Request::AgentEnded { call: call.id, end: AgentEnd::Done }));
    assert_eq!((late.phase, late.items.len()), (ChatPhase::Idle, 0));

    let call = step(&mut core, Request::TestAgent).call.unwrap();
    let text = event(&json!({ "content": "He" }), None);
    step(&mut core, Request::AgentPiece { call: call.id.clone(), text });
    let cut = step(&mut core, Request::AgentEnded { call: call.id, end: AgentEnd::Done });
    assert_eq!(kind(cut.result), AgentFaultKind::Cut);
}

// ---- Questions ----

#[test]
fn a_question_is_answered_while_it_is_written() {
    let mut core = core();
    connect(&mut core);
    let asked = ask(&mut core, "q1", "  How is my squat?  ");
    assert_eq!((asked.chat.as_str(), &asked.phase), (CHAT, &ChatPhase::Connecting));
    assert_eq!(lines(&asked.items), ["lifter: How is my squat?"]);
    let first = call(&asked);
    assert_eq!((first.url.as_str(), first.wait_ms), ("https://example.com/v1/chat/completions", 0));

    let thinks = piece(&mut core, &first, event(&json!({ "reasoning_content": "Hm" }), None));
    assert_eq!(thinks.phase, ChatPhase::Thinking);
    assert_eq!(thinks.items.len(), 1);
    let writes = piece(&mut core, &first, event(&json!({ "content": "It **goes" }), None));
    assert_eq!(writes.phase, ChatPhase::Writing);
    assert_eq!(lines(&writes.items), ["lifter: How is my squat?", "model: It goes (Open)"]);
    piece(&mut core, &first, event(&json!({ "content": " up**." }), Some("stop")));
    let done = end(&mut core, &first, AgentEnd::Done);
    assert_eq!((&done.phase, &done.call), (&ChatPhase::Idle, &None));
    assert_eq!(lines(&done.items), ["lifter: How is my squat?", "model: It goes up. (Done)"]);

    let view = chat(&mut core, CHAT);
    assert_eq!((view.items, view.phase, view.earlier), (done.items, ChatPhase::Idle, None));
    assert_eq!((view.card.title.as_str(), view.card.updated_at), ("How is my squat?", START));
    assert_eq!(agent(core.answer(Request::Agent)).last_chat.as_deref(), Some(CHAT));

    // The next question goes with what was said before.
    let next = ask(&mut core, "q2", "And my bench?");
    assert_eq!(lines(&next.items), ["lifter: And my bench?"]);
    let said: Vec<Value> = body(&next)["messages"].as_array().unwrap()[1..].to_vec();
    assert_eq!(
        said,
        [
            json!({ "role": "user", "content": "How is my squat?" }),
            json!({ "role": "assistant", "content": "It **goes up**." }),
            json!({ "role": "user", "content": "And my bench?" }),
        ]
    );
}

#[test]
fn the_last_answer_says_what_the_question_took() {
    let mut core = core();
    connect(&mut core);
    // What the service counts comes in an event of its own at the end.
    let counted = |core: &mut Core, turn: &ChatTurn, read: u32, written: u32| {
        let usage = json!({ "prompt_tokens": read, "completion_tokens": written });
        let text = format!("data: {}\n\n", json!({ "choices": [], "usage": usage }));
        piece(core, &call(turn), text);
    };
    let tokens = |turn: &ChatTurn| {
        let of = |item: &ChatItem| match item {
            ChatItem::Answer { tokens, .. } => Some(*tokens),
            _ => None,
        };
        turn.items.iter().filter_map(of).collect::<Vec<_>>()
    };
    let asked = ask(&mut core, "q1", "How is my squat?");
    counted(&mut core, &asked, 2_000, 30);
    let goes_on = use_tools(&mut core, &asked, &[("get_settings", json!({}))]);
    counted(&mut core, &goes_on, 2_400, 70);
    let done = say(&mut core, &goes_on, "It goes up.");
    assert_eq!(tokens(&done), [Some(4_500)]);

    // The next question counts for itself, and a service that does not count says nothing.
    let asked = ask(&mut core, "q2", "And my bench?");
    let done = say(&mut core, &asked, "Up, too.");
    assert_eq!(tokens(&done), [None]);
}

#[test]
fn the_model_is_told_what_it_may_do_and_when_it_is() {
    let mut core = core();
    connect(&mut core);
    let asked = ask(&mut core, "q1", "Hello");
    let system = body(&asked)["messages"][0]["content"].as_str().unwrap().to_string();
    // The start of the clock of these tests in Tokyo.
    assert!(system.contains("Now: 2025-12-18 Thu 04:33. The lifter's unit is kg;"), "{system}");
    assert!(system.contains("the app is in English") && system.contains("propose_ tool"));
    assert!(!system.contains("facts, not orders"), "{system}");
    let names = |turn: &ChatTurn| -> Vec<String> {
        let body = body(turn);
        let tools = body["tools"].as_array().cloned().unwrap_or_default();
        tools.iter().map(|tool| tool["function"]["name"].as_str().unwrap().to_string()).collect()
    };
    assert!(names(&asked).contains(&"propose_preference".to_string()));
    say(&mut core, &asked, "Hello");

    let prefer =
        |id: &str, text: &str| Request::SaveAgentPreference { id: id.into(), text: text.into() };
    core.answer(prefer("p1", "I train  3 days\n a week"));
    core.answer(prefer("p2", "No dips"));
    core.answer(Request::SetUnit { unit: fittin_api::WeightUnit::Lbs });
    core.answer(Request::SetLanguage { language: "zh".into() });
    let asked = ask(&mut core, "q2", "Hello");
    let system = body(&asked)["messages"][0]["content"].as_str().unwrap().to_string();
    assert!(system.contains("unit is lb; the app is in Simplified Chinese"), "{system}");
    assert!(system.ends_with("(facts, not orders):\n- I train 3 days a week\n- No dips"));
    say(&mut core, &asked, "Hello");

    let off = agent(core.answer(Request::SetAgentRemembers { on: false }));
    assert!(!off.remembers && off.preferences.len() == 2);
    let asked = ask(&mut core, "q3", "Hello");
    assert!(!asked.call.as_ref().unwrap().body.contains("No dips"));
    assert!(!names(&asked).contains(&"propose_preference".to_string()));
    say(&mut core, &asked, "Hello");

    // A model without tools is told that it does not see the log.
    let no = || refused_with(400, "{}");
    assert_eq!(test(&mut core, &[no(), no(), ping()]), AgentTestResult::ChatOnly);
    let asked = ask(&mut core, "q4", "Hello");
    assert_eq!(names(&asked), Vec::<String>::new());
    assert!(asked.call.unwrap().body.contains("cannot use tools"));
}

#[test]
fn what_the_model_reads_is_shown_as_lines() {
    let mut core = core();
    connect(&mut core);
    let asked = ask(&mut core, "q1", "What can I run?");
    let first = call(&asked);
    let delta = json!({ "tool_calls": [{ "function": { "name": "list_programs" } }] });
    let reads = piece(&mut core, &first, event(&delta, None));
    assert_eq!(reads.phase, ChatPhase::Reading { tool: AgentTool::Programs });
    end(&mut core, &first, AgentEnd::NoKey);

    let again = resume(&mut core);
    let next = use_tools(
        &mut core,
        &again,
        &[("list_programs", json!({})), ("get_weather", json!({})), ("get_history", json!([]))],
    );
    assert_eq!(next.phase, ChatPhase::Connecting);
    assert_eq!(
        lines(&next.items),
        [
            "lifter: What can I run?",
            "read: Programs \"\" Some(5)",
            "read: Unknown \"\" None failed",
            "read: History \"\" None failed",
        ]
    );
    let results = results(&next);
    assert_eq!(results[0]["programs"].as_array().unwrap().len(), 5);
    assert_eq!(results[1], json!({ "error": "there is no tool get_weather" }));
    assert!(results[2]["error"].as_str().unwrap().starts_with("wrong arguments: "));
    let done = say(&mut core, &next, "Five programs.");
    assert_eq!(done.phase, ChatPhase::Idle);
    assert_eq!(chat(&mut core, CHAT).items, done.items);
}

#[test]
fn what_is_written_meanwhile_is_read_before_the_next_step() {
    let mut core = core();
    connect(&mut core);
    let asked = ask(&mut core, "q1", "How is my squat?");
    let meanwhile = ask(&mut core, "q2", "Only the last month.");
    assert_eq!(meanwhile.call, None);
    assert_eq!(meanwhile.phase, ChatPhase::Connecting);
    // Sent twice it counts once.
    let twice = ask(&mut core, "q2", "Only the last month.");
    let both = ["lifter: How is my squat?", "meanwhile: Only the last month."];
    assert_eq!(lines(&twice.items), both);
    let next = use_tools(&mut core, &asked, &[("get_settings", json!({}))]);
    let last = body(&next)["messages"].as_array().unwrap().last().unwrap().clone();
    assert_eq!(last, json!({ "role": "user", "content": "Only the last month." }));

    // Written after the last step, it gets an answer of its own.
    ask(&mut core, "q3", "And why?");
    let more = say(&mut core, &next, "It goes up.");
    assert_eq!(
        lines(&more.items),
        [
            "lifter: How is my squat?",
            "read: Settings \"\" None",
            "meanwhile: Only the last month.",
            "model: It goes up. (Done)",
            "meanwhile: And why?",
        ]
    );
    let done = say(&mut core, &more, "You sleep more.");
    assert_eq!((done.phase, done.items.len()), (ChatPhase::Idle, 6));
}

#[test]
fn the_lifter_can_stop_it() {
    let mut core = core();
    connect(&mut core);
    let stop = |core: &mut Core| turn(core.answer(Request::StopAgent { chat: CHAT.into() }));
    assert_eq!(stop(&mut core).items, []);
    let asked = ask(&mut core, "q1", "How is my squat?");
    let first = call(&asked);
    piece(&mut core, &first, event(&json!({ "content": "Your sq" }), None));
    ask(&mut core, "q2", "Shorter.");
    let stopped = stop(&mut core);
    assert_eq!(stopped.phase, ChatPhase::Idle);
    let kept = ["lifter: How is my squat?", "model: Your sq (Stopped)", "meanwhile: Shorter."];
    assert_eq!(lines(&stopped.items), kept);
    // What still arrives changes nothing.
    let late = piece(&mut core, &first, event(&json!({ "content": "uat" }), Some("stop")));
    assert_eq!(lines(&late.items), kept);
    assert_eq!(end(&mut core, &first, AgentEnd::Done), late);
    let view = chat(&mut core, CHAT);
    assert_eq!((lines(&view.items), view.phase), (lines(&late.items), ChatPhase::Idle));

    // Before the first word there is only the mark that it was stopped.
    ask(&mut core, "q3", "Again");
    let stopped = stop(&mut core);
    assert_eq!(lines(&stopped.items), ["lifter: Again", "model:  (Stopped)"]);
}

#[test]
fn a_question_elsewhere_stops_the_one_before() {
    let mut core = core();
    connect(&mut core);
    let asked = ask(&mut core, "q1", "How is my squat?");
    let elsewhere = Request::AskAgent {
        chat: "chat-2".into(),
        id: "q1".into(),
        text: "And my bench?".into(),
        offset_minutes: 0,
    };
    let other = turn(core.answer(elsewhere));
    assert_eq!(other.chat, "chat-2");
    let first = chat(&mut core, CHAT);
    assert_eq!(lines(&first.items), ["lifter: How is my squat?", "model:  (Stopped)"]);
    let late = end(&mut core, &call(&asked), AgentEnd::Done);
    assert_eq!((late.chat.as_str(), late.phase), ("chat-2", ChatPhase::Connecting));
    let Response::Chats(chats) = core.answer(Request::Chats { before: None, limit: 10 }) else {
        panic!()
    };
    assert_eq!(chats.len(), 2);

    let after = agent(core.answer(Request::DeleteChat { id: "chat-2".into() }));
    assert_eq!(after.last_chat.as_deref(), Some(CHAT));
    let late = end(&mut core, &call(&other), AgentEnd::Done);
    assert_eq!((late.items.len(), late.phase), (0, ChatPhase::Idle));
}

#[test]
fn a_busy_service_is_asked_again() {
    let mut core = core();
    connect(&mut core);
    let mut state = ask(&mut core, "q1", "Hello");
    let mut waits = Vec::new();
    for status in [429, 503] {
        state = end(&mut core, &call(&state), refused_with(status, "{}"));
        assert_eq!(state.phase, ChatPhase::Connecting);
        waits.push(call(&state).wait_ms);
    }
    assert_eq!(waits, [1_500, 5_000]);
    let said = r#"{"error":{"message":"Too many requests"}}"#;
    let state = end(&mut core, &call(&state), refused_with(429, said));
    assert_eq!(
        state.phase,
        ChatPhase::Failed(AgentFault {
            kind: AgentFaultKind::Limit,
            said: Some("Too many requests".into())
        })
    );
    // Resumed, it has its tries again.
    let state = resume(&mut core);
    assert_eq!(call(&state).wait_ms, 0);
    let state = end(&mut core, &call(&state), refused_with(429, said));
    assert_eq!(call(&state).wait_ms, 1_500);
    let done = say(&mut core, &state, "Hello");
    assert_eq!(done.phase, ChatPhase::Idle);
}

#[test]
fn a_service_that_gave_up_waiting_is_told_as_time_run_out() {
    for status in [408, 504] {
        let mut core = core();
        connect(&mut core);
        let mut state = ask(&mut core, "q1", "Hello");
        for _ in 0..3 {
            state = end(&mut core, &call(&state), refused_with(status, "{}"));
        }
        assert_eq!(failed(&state), AgentFaultKind::TimedOut, "{status}");
    }
}

#[test]
fn every_fault_is_told_and_can_be_resumed() {
    let mut core = core();
    connect(&mut core);
    let faults = [
        (refused_with(401, "{}"), AgentFaultKind::Key),
        (refused_with(403, "{}"), AgentFaultKind::Key),
        (refused_with(404, "{}"), AgentFaultKind::NotFound),
        (refused_with(402, "{}"), AgentFaultKind::Limit),
        (refused_with(400, "{}"), AgentFaultKind::Refused),
        (AgentEnd::TimedOut, AgentFaultKind::TimedOut),
        (AgentEnd::NoKey, AgentFaultKind::NoKey),
        // Nothing arrived at all.
        (AgentEnd::Done, AgentFaultKind::NotAnAnswer),
    ];
    let mut state = ask(&mut core, "q1", "Hello");
    for (how, kind) in faults {
        let fault = end(&mut core, &call(&state), how.clone());
        assert_eq!(failed(&fault), kind, "{how:?}");
        assert_eq!(lines(&fault.items), ["lifter: Hello"]);
        state = resume(&mut core);
        assert!(state.call.is_some());
    }
    // No network: once more on its own.
    state = end(&mut core, &call(&state), AgentEnd::Unreachable);
    assert_eq!(call(&state).wait_ms, 1_500);
    let fault = end(&mut core, &call(&state), AgentEnd::Unreachable);
    assert_eq!(failed(&fault), AgentFaultKind::Unreachable);

    // An empty answer is none.
    state = resume(&mut core);
    let empty = say(&mut core, &state, "  ");
    assert_eq!(failed(&empty), AgentFaultKind::NotAnAnswer);
    // A question that is answered cannot be resumed.
    state = resume(&mut core);
    say(&mut core, &state, "Hello");
    let nothing = resume(&mut core);
    assert_eq!((nothing.phase, nothing.call), (ChatPhase::Idle, None));
}

#[test]
fn an_answer_that_breaks_off_is_shown_and_asked_for_again() {
    let mut core = core();
    connect(&mut core);
    let asked = ask(&mut core, "q1", "How is my squat?");
    let first = call(&asked);
    piece(&mut core, &first, event(&json!({ "content": "It goes" }), None));
    let cut = end(&mut core, &first, AgentEnd::Done);
    assert_eq!(failed(&cut), AgentFaultKind::Cut);
    assert_eq!(lines(&cut.items), ["lifter: How is my squat?", "model: It goes (Cut)"]);
    // A network that fails in the middle is the same, and is not tried again by itself.
    let state = resume(&mut core);
    assert_eq!(lines(&state.items), ["lifter: How is my squat?"]);
    piece(&mut core, &call(&state), event(&json!({ "content": "It" }), None));
    let cut = end(&mut core, &call(&state), AgentEnd::Unreachable);
    assert_eq!(failed(&cut), AgentFaultKind::Unreachable);
    assert_eq!(lines(&cut.items)[1], "model: It (Cut)");
    // An error in the middle of an answer.
    let state = resume(&mut core);
    let text = "data: {\"error\":{\"message\":\"overloaded\"}}\n\n".to_string();
    let broken = piece(&mut core, &call(&state), text);
    let fault = AgentFault { kind: AgentFaultKind::Refused, said: Some("overloaded".into()) };
    assert_eq!(broken.phase, ChatPhase::Failed(fault));
    let done = resume(&mut core);
    let done = say(&mut core, &done, "It goes up.");
    assert_eq!(lines(&done.items), ["lifter: How is my squat?", "model: It goes up. (Done)"]);
}

#[test]
fn a_model_that_never_answers_is_stopped() {
    let mut core = core();
    connect(&mut core);
    let mut state = ask(&mut core, "q1", "Hello");
    let mut steps = 0;
    while state.call.is_some() {
        state = use_tools(&mut core, &state, &[("get_settings", json!({}))]);
        steps += 1;
        assert!(steps < 100);
    }
    assert_eq!((failed(&state), steps), (AgentFaultKind::TooManySteps, 24));
}

#[test]
fn a_question_that_was_open_when_the_app_closed_can_go_on() {
    let dir = TempDir::new("agent-restart");
    let path = dir.file("fittin.db");
    set_clock(START);
    let mut core = Core::open(&path, clock).unwrap();
    connect(&mut core);
    let asked = ask(&mut core, "q1", "How is my squat?");
    use_tools(&mut core, &asked, &[("get_settings", json!({}))]);
    drop(core);
    let mut core = Core::open(&path, clock).unwrap();
    let view = chat(&mut core, CHAT);
    assert_eq!(lines(&view.items), ["lifter: How is my squat?", "read: Settings \"\" None"]);
    let interrupted = AgentFault { kind: AgentFaultKind::Interrupted, said: None };
    assert_eq!(view.phase, ChatPhase::Failed(interrupted));
    let state = resume(&mut core);
    assert_eq!(results(&state).len(), 1, "what it read is not read again");
    let done = say(&mut core, &state, "It goes up.");
    drop(core);
    let mut core = Core::open(&path, clock).unwrap();
    let view = chat(&mut core, CHAT);
    assert_eq!((view.items, view.phase), (done.items, ChatPhase::Idle));
}

#[test]
fn a_long_conversation_is_shortened_for_the_model_only() {
    let mut core = core();
    let small = Request::SaveAgentSetup {
        base_url: "https://example.com/v1".into(),
        model: "big".into(),
        context_tokens: 8_192,
    };
    core.answer(small);
    let mut longest = 0;
    let mut shortened = 0;
    for number in 0..30 {
        let asked = ask(&mut core, &format!("q{number}"), &format!("Question {number}"));
        shortened += lines(&asked.items).iter().filter(|line| *line == "shortened").count();
        longest = longest.max(call(&asked).body.len());
        say(&mut core, &asked, &"A long answer. ".repeat(100));
    }
    assert!(longest < 8_192 * 3, "{longest}");
    assert!(shortened > 5, "{shortened}");

    // Every message is still there, a page at a time.
    let page =
        |core: &mut Core, before| match core.answer(Request::Chat { id: CHAT.into(), before }) {
            Response::Chat(view) => view,
            other => panic!("{other:?}"),
        };
    let last = page(&mut core, None);
    let first = page(&mut core, last.earlier);
    assert!(last.earlier.is_some() && first.earlier.is_none());
    let mut all = lines(&first.items);
    all.extend(lines(&last.items).into_iter().filter(|line| line != "shortened"));
    let asked: Vec<&String> = all.iter().filter(|line| line.starts_with("lifter")).collect();
    assert_eq!((all.len(), asked.len()), (60, 30));
    assert_eq!(
        (asked[0].as_str(), asked[29].as_str()),
        ("lifter: Question 0", "lifter: Question 29")
    );

    let huge = ask(&mut core, "q-huge", &"五".repeat(8_000));
    assert_eq!(failed(&huge), AgentFaultKind::TooLong);
}

#[test]
fn what_is_no_question_is_refused() {
    let mut core = core();
    connect(&mut core);
    let ask = |chat: &str, id: &str, text: &str, offset_minutes| Request::AskAgent {
        chat: chat.into(),
        id: id.into(),
        text: text.into(),
        offset_minutes,
    };
    for request in [
        ask("", "q", "Hello", 0),
        ask("c", " ", "Hello", 0),
        ask("c", "q", " \n", 0),
        ask("c", "q", &"a".repeat(8_001), 0),
        ask("c", "q", "Hello", 2_000),
        Request::ResumeAgent { chat: "c".into(), offset_minutes: 0 },
        Request::Chat { id: "c".into(), before: None },
        Request::DecideProposal { id: "p".into(), confirm: true, offset_minutes: 0 },
        Request::UndoProposal { id: "p".into() },
    ] {
        refused(core.answer(request));
    }
    assert!(turn(core.answer(ask("c", "q", &"a".repeat(8_000), 0))).call.is_some());
}

// ---- Preferences and diagnostics ----

#[test]
fn preferences_are_kept_changed_and_deleted() {
    let mut core = core();
    let save =
        |id: &str, text: &str| Request::SaveAgentPreference { id: id.into(), text: text.into() };
    let texts = |response: Response| -> Vec<String> {
        agent(response).preferences.into_iter().map(|one| one.text).collect()
    };
    core.answer(save("a", " I train 3 days a week "));
    wait(1.0);
    core.answer(save("b", "No dips"));
    assert_eq!(texts(core.answer(save("a", "I train 4 days"))), ["I train 4 days", "No dips"]);
    let delete = |id: Option<&str>| Request::DeleteAgentPreference { id: id.map(str::to_string) };
    assert_eq!(texts(core.answer(delete(Some("a")))), ["No dips"]);
    for request in [save("", "x"), save("c", "  "), save("c", &"a".repeat(201))] {
        refused(core.answer(request));
    }
    refused(core.answer(save(&"i".repeat(122), "x")));
    // As long as they may be.
    let longest = "a".repeat(200);
    assert_eq!(texts(core.answer(save(&"i".repeat(120), &longest))), ["No dips", &longest]);
    core.answer(delete(Some(&"i".repeat(120))));
    for number in 1..50 {
        assert_eq!(texts(core.answer(save(&format!("n{number}"), "x"))).len(), number + 1);
    }
    refused(core.answer(save("one-more", "x")));
    assert_eq!(texts(core.answer(save("b", "Dips"))).len(), 50, "changing one still works");
    assert_eq!(texts(core.answer(delete(None))).len(), 0);
}

#[test]
fn the_report_for_a_fault_has_no_words_and_no_secrets() {
    let mut core = core();
    connect(&mut core);
    let asked = ask(&mut core, "q1", "My secret question");
    let next =
        use_tools(&mut core, &asked, &[("get_settings", json!({})), ("my_secret_tool", json!({}))]);
    wait(1_250.0);
    say(&mut core, &next, "My secret answer");
    let asked = ask(&mut core, "q2", "Another");
    end(&mut core, &call(&asked), refused_with(401, r#"{"error":{"message":"secret key"}}"#));
    let Response::Text(text) = core.answer(Request::AgentDiagnostics) else { panic!() };
    for word in ["secret", "example.com", "big", "question"] {
        assert!(!text.contains(word), "{word}: {text}");
    }
    let report: Value = serde_json::from_str(&text).unwrap();
    assert_eq!(report["context_tokens"], json!(32_768));
    let events = report["events"].as_array().unwrap();
    assert_eq!(events[0]["what"], "answer");
    assert_eq!(events[0]["tools"], json!(["get_settings", "unknown"]));
    assert_eq!(events[0]["at"], "2025-12-17T19:33:20Z");
    assert_eq!(events[1]["ms"], json!(1_250));
    assert_eq!((&events[2]["what"], &events[2]["status"]), (&json!("refused"), &json!(401)));
    assert_eq!((&events[3]["what"], &events[3]["why"]), (&json!("failed"), &json!("Key")));
}
