//! A conversation as it is kept, and as it is sent.

use fittin_agent::context::{Fitted, fit, room, tokens};
use fittin_agent::message::{last_question, name_calls, title, whole};
use fittin_agent::provider::{Provider, Seen};
use fittin_agent::request::{self, body};
use fittin_agent::tools::{self, Offered};
use fittin_agent::{Answer, Call, End, Message, Outcome, Said};
use serde_json::{Value, json};

fn message(id: &str, said: Said) -> Message {
    Message { id: id.into(), at: 7, said }
}

fn asked(id: &str, text: &str) -> Message {
    message(id, Said::Lifter { text: text.into(), steered: false })
}

fn steered(id: &str, text: &str) -> Message {
    message(id, Said::Lifter { text: text.into(), steered: true })
}

fn call(id: &str) -> Call {
    Call { id: id.into(), tool: "get_history".into(), arguments: r#"{"days":7}"#.into() }
}

fn answered(id: &str, text: &str, calls: &[&str]) -> Message {
    let calls = calls.iter().map(|id| call(id)).collect();
    message(id, Said::Model(Answer { text: text.into(), calls, ..Answer::default() }))
}

fn result(call: &str, result: &str) -> Message {
    let outcome = Outcome {
        call: call.into(),
        tool: "get_history".into(),
        result: result.into(),
        shown: json!({ "count": 3 }),
    };
    message(call, Said::App(outcome))
}

/// One line for each message, short enough to compare.
fn lines(messages: &[Message]) -> Vec<String> {
    let line = |message: &Message| match &message.said {
        Said::Lifter { text, .. } => format!("lifter: {text}"),
        Said::Model(answer) => {
            let calls: Vec<&str> = answer.calls.iter().map(|call| call.id.as_str()).collect();
            format!("model: {} {calls:?}", answer.text)
        }
        Said::App(outcome) => format!("app {}: {}", outcome.call, outcome.result),
    };
    messages.iter().map(line).collect()
}

#[test]
fn a_message_can_be_read_again_also_an_old_one() {
    let mut thought = answered("m2", "Look:", &["c1"]);
    if let Said::Model(answer) = &mut thought.said {
        answer.reasoning = "hm".into();
        answer.end = End::Stopped;
    }
    for message in [asked("m1", "How is my squat?"), thought, result("c1", "{}")] {
        let text = serde_json::to_string(&message).unwrap();
        assert_eq!(serde_json::from_str::<Message>(&text).unwrap(), message, "{text}");
    }
    let old = r#"{"id":"a","at":1,"said":{"model":{"text":"Yes"}}}"#;
    let read: Message = serde_json::from_str(old).unwrap();
    assert_eq!(read, Message { at: 1, ..answered("a", "Yes", &[]) });
    let old = r#"{"id":"a","at":7,"said":{"lifter":{"text":"Yes"}}}"#;
    assert_eq!(serde_json::from_str::<Message>(old).unwrap(), asked("a", "Yes"));
}

#[test]
fn every_call_has_one_answer_right_after_it() {
    let not_done = r#"{"error":"This was interrupted and not done."}"#;
    let kept = whole(&[
        asked("q1", "a"),
        answered("m1", "", &["c1", "c2"]),
        result("c1", "one"),
        // An answer nobody asked for, and one that comes twice.
        result("c9", "nine"),
        result("c1", "again"),
        // The app was closed before the second call.
        asked("q2", "b"),
        // Stopped before the first word.
        answered("m2", " ", &[]),
        answered("m3", "", &["c3"]),
        answered("m4", "", &["c4"]),
    ]);
    assert_eq!(
        lines(&kept),
        [
            "lifter: a".to_string(),
            "model:  [\"c1\", \"c2\"]".to_string(),
            "app c1: one".to_string(),
            format!("app c2: {not_done}"),
            "lifter: b".to_string(),
            "model:  [\"c3\"]".to_string(),
            format!("app c3: {not_done}"),
            "model:  [\"c4\"]".to_string(),
            format!("app c4: {not_done}"),
        ]
    );
    assert_eq!(whole(&[]), []);
}

#[test]
fn what_is_written_meanwhile_belongs_to_the_question() {
    let messages = [
        asked("q1", "a"),
        answered("m1", "b", &[]),
        asked("q2", "c"),
        answered("m2", "", &["c1"]),
        result("c1", "{}"),
        steered("q3", "d"),
    ];
    assert_eq!(last_question(&messages), 2);
    assert_eq!(last_question(&messages[..1]), 0);
    assert_eq!(last_question(&[]), 0);
}

#[test]
fn every_call_has_an_id_of_its_own() {
    let mut calls = [call(""), call("a"), call("a"), call("")];
    name_calls(&mut calls, "m1");
    let ids: Vec<&str> = calls.iter().map(|call| call.id.as_str()).collect();
    assert_eq!(ids, ["m1-0", "a", "m1-2", "m1-3"]);
}

#[test]
fn a_conversation_is_called_by_its_first_line() {
    assert_eq!(title("\n  How is my squat?  \nIt feels slow."), "How is my squat?");
    let sixty = "a".repeat(29) + " " + &"b".repeat(30);
    assert_eq!(title(&sixty), sixty);
    assert_eq!(title(&(sixty.clone() + "c")), "a".repeat(29) + "…");
    assert_eq!(title(&"卧".repeat(61)), "卧".repeat(60) + "…");
    assert_eq!(title("  "), "");
}

fn provider(seen: Option<Seen>) -> Provider {
    Provider { seen, ..Provider::read("https://example.com/v1", "big", 8_192).unwrap() }
}

fn sent(provider: &Provider, messages: &[Message]) -> Value {
    let tools = &tools::all(Offered::ALL)[..1];
    serde_json::from_str(&body(provider, "Be short.", messages, tools)).unwrap()
}

#[test]
fn a_request_has_the_fields_every_service_knows() {
    let mut first = answered("m1", "Look:", &["c1"]);
    let mut second = answered("m2", "", &["c2"]);
    for message in [&mut first, &mut second] {
        if let Said::Model(answer) = &mut message.said {
            answer.reasoning = "hm".into();
        }
    }
    let broken = Call { arguments: "{\"days\":".into(), ..call("c2") };
    if let Said::Model(answer) = &mut second.said {
        answer.calls = vec![broken];
    }
    let body = sent(
        &provider(None),
        &[
            asked("q1", "a"),
            first,
            result("c1", "{}"),
            asked("q2", "b"),
            second,
            result("c2", "[]"),
        ],
    );
    let calls = |id: &str, arguments: &str| {
        json!([{ "id": id, "type": "function",
                 "function": { "name": "get_history", "arguments": arguments } }])
    };
    assert_eq!(
        body["messages"],
        json!([
            { "role": "system", "content": "Be short." },
            { "role": "user", "content": "a" },
            { "role": "assistant", "content": "Look:", "tool_calls": calls("c1", r#"{"days":7}"#) },
            { "role": "tool", "tool_call_id": "c1", "content": "{}" },
            { "role": "user", "content": "b" },
            // Its thoughts go back only while it is at work on the same question.
            { "role": "assistant", "content": null, "tool_calls": calls("c2", "{}"),
              "reasoning_content": "hm" },
            { "role": "tool", "tool_call_id": "c2", "content": "[]" },
        ])
    );
    assert_eq!((&body["model"], &body["stream"]), (&json!("big"), &json!(true)));
    assert_eq!(body["tools"], json!([tools::all(Offered::ALL)[0].definition()]));
    let fields: Vec<&String> = body.as_object().unwrap().keys().collect();
    assert_eq!(fields, ["model", "messages", "stream", "tools"]);
}

#[test]
fn what_a_test_showed_is_used() {
    let fields = |tools, streams, usage| {
        let provider = provider(Some(Seen { at: 1, tools, streams, usage }));
        let body = sent(&provider, &[asked("q1", "a")]);
        body.as_object().unwrap().keys().skip(2).cloned().collect::<Vec<_>>()
    };
    assert_eq!(fields(true, true, true), ["stream", "stream_options", "tools"]);
    assert_eq!(fields(false, true, false), ["stream"]);
    assert_eq!(fields(true, false, true), ["tools"]);
}

#[test]
fn the_test_asks_for_one_call() {
    let test = |tools, usage| -> Value {
        serde_json::from_str(&request::test(&provider(None), tools, usage)).unwrap()
    };
    let body = test(true, true);
    assert_eq!(body["tools"][0]["function"]["name"], json!(request::PING));
    assert_eq!((&body["model"], &body["stream"]), (&json!("big"), &json!(true)));
    assert_eq!(body["stream_options"], json!({ "include_usage": true }));
    let less = test(true, false);
    assert!(less.get("stream_options").is_none() && less.get("tools").is_some());
    let words = test(false, false);
    assert!(words.get("tools").is_none());
    assert_eq!(words["messages"][1]["content"], json!("Say hello."));
}

#[test]
fn room_is_kept_for_the_answer() {
    assert_eq!(tokens(""), 0);
    assert_eq!(tokens("abcd"), 2);
    assert_eq!(tokens("深蹲"), 2);
    assert_eq!(room(8_192, 1_000), 8_192 - 2_048 - 1_000);
    assert_eq!(room(262_144, 1_000), 262_144 - 4_096 - 1_000);
    assert_eq!(room(8_192, 9_000), 0);
}

/// A result of about `size` tokens.
fn big(size: usize) -> String {
    format!("[{}]", "9".repeat(size * 3 - 2))
}

fn talk() -> Vec<Message> {
    vec![
        asked("q1", "How is my squat?"),
        answered("m1", "", &["c1"]),
        result("c1", &big(1_000)),
        answered("m2", &"Your squat goes up. ".repeat(60), &[]),
        asked("q2", "And my bench?"),
        answered("m3", "", &["c2"]),
        result("c2", &big(1_000)),
        answered("m4", "It is flat.", &[]),
        asked("q3", "What now?"),
        answered("m5", "", &["c3"]),
        result("c3", &big(500)),
        answered("m6", "", &["c4"]),
        result("c4", &big(500)),
    ]
}

fn fitted(room: usize) -> Fitted {
    fit(&talk(), room).unwrap()
}

fn results(fitted: &Fitted) -> Vec<(String, bool)> {
    let left_out = |text: &str| text.contains("Read it again");
    let outcomes = fitted.messages.iter().filter_map(|message| match &message.said {
        Said::App(outcome) => Some((outcome.call.clone(), left_out(&outcome.result))),
        _ => None,
    });
    outcomes.collect()
}

#[test]
fn what_fits_is_sent_as_it_is() {
    let fitted = fitted(4_000);
    assert_eq!(fitted.messages, talk());
    assert!(!fitted.shortened);
    // Exactly full is not too much: 16 + 8 tokens for each of these.
    let two = [asked("q1", &"a".repeat(48)), answered("m1", &"b".repeat(48), &[])];
    assert!(!fit(&two, 48).unwrap().shortened);
    assert!(fit(&two, 47).is_none());
}

#[test]
fn what_can_be_read_again_goes_first_and_the_oldest_of_it() {
    let one = fitted(3_200);
    assert!(one.shortened);
    let kept = |call: &str, left_out| (call.to_string(), left_out);
    assert_eq!(
        results(&one),
        [kept("c1", true), kept("c2", false), kept("c3", false), kept("c4", false)]
    );
    assert_eq!(one.messages.len(), talk().len());
    assert!(lines(&one.messages)[3].len() > 1_000, "the answer is still whole");

    // Then the old answers are cut.
    let two = fitted(1_400);
    assert_eq!(
        results(&two),
        [kept("c1", true), kept("c2", true), kept("c3", false), kept("c4", false)]
    );
    let answer = &lines(&two.messages)[3];
    assert!(answer.ends_with("… []") && answer.len() < 420, "{answer}");
    assert_eq!(lines(&two.messages)[7], "model: It is flat. []");
}

#[test]
fn what_was_read_last_for_the_question_stays() {
    let fitted = fitted(800);
    let text = lines(&fitted.messages);
    let kept: Vec<_> = results(&fitted).into_iter().rev().take(2).collect();
    assert_eq!(kept, [("c4".to_string(), false), ("c3".to_string(), true)]);
    assert!(text.contains(&"lifter: What now?".to_string()), "{text:?}");
}

#[test]
fn old_questions_go_whole_and_their_words_are_remembered() {
    let fitted = fitted(640);
    let text = lines(&fitted.messages);
    assert_eq!(
        text[0],
        "lifter: Asked earlier in this conversation:\n- How is my squat?\n- And my bench?"
    );
    assert_eq!(text[1], "lifter: What now?");
    assert_eq!(text.len(), 6);
    assert_eq!(fitted.messages[0].id, "q3-before");
    // Without room for the words, only the question that is asked now.
    let fitted = self::fitted(610);
    assert_eq!(lines(&fitted.messages)[0], "lifter: What now?");
    // What is asked now does not fit: nothing is sent.
    assert_eq!(fit(&talk(), 500), None);
}

#[test]
fn a_long_old_question_is_remembered_by_its_start() {
    let long = "squat ".repeat(100);
    let messages =
        [asked("q1", &long), answered("m1", &"b".repeat(3_000), &[]), asked("q2", "And now?")];
    let fitted = fit(&messages, 150).unwrap();
    let text = lines(&fitted.messages);
    assert_eq!(text.len(), 2);
    let start = "lifter: Asked earlier in this conversation:\n- squat squat";
    assert!(text[0].starts_with(start) && text[0].ends_with('…'), "{text:?}");
    assert!(text[0].len() < 260);
}

/// What stands for a result that was left out.
fn left_out() -> String {
    let fitted = fitted(3_200);
    let Said::App(outcome) = &fitted.messages[2].said else { panic!() };
    outcome.result.clone()
}

#[test]
fn everything_in_a_message_counts() {
    let mut thought = answered("m1", "abcd", &["c1"]);
    let Said::Model(answer) = &mut thought.said else { panic!() };
    answer.reasoning = "abcdefg".into();
    let talk = [asked("q1", "abc"), thought, result("c1", &big(100)), asked("q2", "abc")];
    // 8 for each, then the words; a call is 12, its arguments and its name.
    let full = (8 + 1) + (8 + 2 + 3 + 12 + 4 + 4) + (8 + 100) + (8 + 1);
    assert!(!fit(&talk, full).unwrap().shortened);
    assert!(fit(&talk, full - 1).unwrap().shortened);
}

#[test]
fn no_more_is_taken_away_than_has_to_be() {
    let talk = [
        asked("q1", "abc"),
        answered("m1", "", &["c1"]),
        result("c1", &big(100)),
        asked("q2", "abc"),
        answered("m2", "", &["c2"]),
        result("c2", &big(100)),
        asked("q3", "abc"),
    ];
    // Exactly full once the first result is out.
    let room = 3 * 9 + 2 * 28 + (8 + tokens(&left_out())) + (8 + 100);
    let fitted = fit(&talk, room).unwrap();
    assert_eq!(results(&fitted), [("c1".to_string(), true), ("c2".to_string(), false)]);
    assert_eq!(fitted.messages.len(), talk.len());
    // Exactly the question that is asked now.
    assert_eq!(lines(&fit(&talk, 9).unwrap().messages), ["lifter: abc"]);
    assert_eq!(fit(&talk, 8), None);
}

#[test]
fn a_result_that_is_as_short_as_the_note_stays() {
    let short = "9".repeat(left_out().len());
    let talk = [
        asked("q1", "abc"),
        answered("m1", &"b".repeat(3_000), &["c1"]),
        result("c1", &short),
        asked("q2", "abc"),
    ];
    let fitted = fit(&talk, 400).unwrap();
    assert!(fitted.shortened);
    assert_eq!(fitted.messages[2], talk[2]);
}

#[test]
fn an_old_question_is_remembered_when_it_just_fits() {
    let answer = answered("m1", &"b".repeat(3_000), &[]);
    let talk = [asked("q1", "How is my squat?"), answer, asked("q2", "abc")];
    let note = "Asked earlier in this conversation:\n- How is my squat?";
    let room = 9 + 8 + tokens(note);
    let sent = |room| lines(&fit(&talk, room).unwrap().messages);
    assert_eq!(sent(room), [format!("lifter: {note}"), "lifter: abc".to_string()]);
    assert_eq!(sent(room - 1), ["lifter: abc"]);
}
