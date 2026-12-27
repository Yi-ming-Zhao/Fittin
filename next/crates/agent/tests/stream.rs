//! Reading answers as services send them.

use fittin_agent::stream::{Broken, Reader, refusal_in};
use fittin_agent::{Answer, Call, End, Usage};
use serde_json::{Value, json};

fn event(payload: &Value) -> String {
    format!("data: {payload}\n\n")
}

fn delta(delta: Value) -> String {
    event(&json!({ "choices": [{ "index": 0, "delta": delta, "finish_reason": null }] }))
}

fn finish(reason: &str) -> String {
    event(&json!({ "choices": [{ "index": 0, "delta": {}, "finish_reason": reason }] }))
}

fn read(text: &str) -> Result<Answer, Broken> {
    let mut reader = Reader::default();
    reader.push(text)?;
    reader.finish()
}

fn call(id: &str, tool: &str, arguments: &str) -> Call {
    Call { id: id.into(), tool: tool.into(), arguments: arguments.into() }
}

/// Two calls in pieces, with a text before them, the usage in an event of its own, and
/// lines that mean nothing.
fn long() -> String {
    [
        ": connected\n\n".to_string(),
        "event: message\nid: 7\n".to_string() + &delta(json!({ "role": "assistant", "content": "" })),
        delta(json!({ "content": "看看你的" })),
        delta(json!({ "content": "深蹲。" })).replace('\n', "\r\n"),
        delta(json!({ "tool_calls": [{ "index": 0, "id": "a", "type": "function",
            "function": { "name": "get_progress", "arguments": "" } }] })),
        delta(json!({ "tool_calls": [{ "index": 0, "function": { "arguments": "{\"exercise\":" } }] })),
        delta(json!({ "tool_calls": [
            { "index": 0, "function": { "arguments": "\"squat\"}" } },
            { "index": 1, "id": "b", "function": { "name": "get_settings", "arguments": "{}" } },
        ] })),
        finish("tool_calls"),
        event(&json!({ "choices": [], "usage": { "prompt_tokens": 1200, "completion_tokens": 34 } })),
        "data: [DONE]\n\n".to_string(),
    ]
    .concat()
}

fn long_answer() -> Answer {
    Answer {
        text: "看看你的深蹲。".into(),
        reasoning: String::new(),
        calls: vec![
            call("a", "get_progress", "{\"exercise\":\"squat\"}"),
            call("b", "get_settings", "{}"),
        ],
        end: End::Done,
        usage: Some(Usage { read: 1_200, written: 34 }),
    }
}

#[test]
fn an_answer_is_the_same_in_whatever_pieces_it_arrives() {
    let text = long();
    assert_eq!(read(&text), Ok(long_answer()));
    let letters: Vec<char> = text.chars().collect();
    for size in [1, 2, 3, 7, 50, 333] {
        let mut reader = Reader::default();
        for piece in letters.chunks(size) {
            reader.push(&piece.iter().collect::<String>()).unwrap();
        }
        assert_eq!(reader.finish(), Ok(long_answer()), "in pieces of {size}");
    }
}

#[test]
fn what_is_there_by_now_is_shown_before_the_end() {
    let mut reader = Reader::default();
    assert_eq!(reader.so_far(), Answer::default());
    reader.push(&delta(json!({ "content": "Your squat " }))).unwrap();
    assert_eq!(reader.so_far().text, "Your squat ");
    assert!(reader.streams() && reader.calls_tool().is_none());
    // Half an event says nothing yet.
    let next = delta(json!({ "content": "goes up." }));
    reader.push(&next[..20]).unwrap();
    assert_eq!(reader.so_far().text, "Your squat ");
    reader.push(&next[20..]).unwrap();
    assert_eq!(reader.so_far().text, "Your squat goes up.");
    reader
        .push(&delta(json!({ "tool_calls": [{ "function": { "name": "get_workout" } }] })))
        .unwrap();
    assert_eq!(reader.calls_tool(), Some("get_workout"));
    assert_eq!(reader.so_far().calls, []);
}

#[test]
fn an_answer_in_one_document_is_read_too() {
    let document = json!({
        "choices": [{
            "message": {
                "content": [{ "type": "text", "text": "Hello " }, { "type": "text", "text": "you" }],
                "tool_calls": [
                    { "id": "a", "function": { "name": "one", "arguments": { "day": 2 } } },
                    { "id": "b", "function": { "name": "two", "arguments": "{}" } },
                    { "id": "c", "function": { "arguments": "{}" } },
                ],
            },
        }],
        "usage": { "prompt_tokens": 5, "completion_tokens": 6 },
    });
    let mut reader = Reader::default();
    reader.push("\u{feff}\n ").unwrap();
    assert!(!reader.streams());
    reader.push(&document.to_string()).unwrap();
    assert!(!reader.streams());
    let answer = reader.finish().unwrap();
    assert_eq!(answer.text, "Hello you");
    // A call without a name is no call.
    assert_eq!(answer.calls, [call("a", "one", "{\"day\":2}"), call("b", "two", "{}")]);
    assert_eq!((answer.end, answer.usage), (End::Done, Some(Usage { read: 5, written: 6 })));
}

#[test]
fn the_old_way_to_call_one_function_works() {
    let text = delta(json!({ "function_call": { "name": "ping", "arguments": "{" } }))
        + &delta(json!({ "function_call": { "arguments": "}" } }))
        + &finish("function_call");
    assert_eq!(read(&text).unwrap().calls, [call("", "ping", "{}")]);
}

#[test]
fn an_answer_that_breaks_off_keeps_its_words_and_loses_its_calls() {
    let text = delta(json!({ "content": "I will look" }))
        + &delta(json!({ "tool_calls": [{ "id": "a",
            "function": { "name": "get_history", "arguments": "{\"days\"" } }] }));
    let answer = read(&text).unwrap();
    assert_eq!((answer.text.as_str(), answer.end), ("I will look", End::Cut));
    assert_eq!(answer.calls, []);
    // `[DONE]` alone is an end, also without a line break after it.
    let done = delta(json!({ "content": "Yes" })) + "data: [DONE]";
    assert_eq!(read(&done).unwrap().end, End::Done);
    let full = delta(json!({ "content": "Yes" })) + &finish("length") + "data: [DONE]\n\n";
    assert_eq!(read(&full).unwrap().end, End::Length);
}

#[test]
fn an_error_of_the_service_is_told_in_its_words() {
    let refused = |text: &str| match read(text) {
        Err(Broken::Refused { message }) => message,
        other => panic!("{other:?}"),
    };
    let error = json!({ "error": { "message": "The model\n is  busy", "code": 1 } });
    assert_eq!(refused(&error.to_string()), "The model is busy");
    let text = delta(json!({ "content": "a" })) + &event(&json!({ "error": "quota" }));
    assert_eq!(refused(&text), "quota");
    assert_eq!(refused(r#"{"error":{"code":7}}"#), r#"{"code":7}"#);
    let long = json!({ "error": { "message": "é".repeat(301) } });
    assert_eq!(refused(&long.to_string()), "é".repeat(300) + "…");
    let fits = json!({ "error": { "message": "é".repeat(300) } });
    assert_eq!(refused(&fits.to_string()), "é".repeat(300));
    // `"error": null` is no error.
    let fine = json!({ "error": null, "choices": [{ "message": { "content": "ok" } }] });
    assert_eq!(read(&fine.to_string()).unwrap().text, "ok");
}

#[test]
fn the_body_of_a_refused_request_says_why() {
    assert_eq!(refusal_in(r#"{"error":{"message":"no key"}}"#).as_deref(), Some("no key"));
    assert_eq!(refusal_in(r#"{"message":"no model"}"#).as_deref(), Some("no model"));
    assert_eq!(refusal_in(r#"{"detail":"Not Found"}"#).as_deref(), Some("Not Found"));
    assert_eq!(refusal_in(r#"{"detail":{"a":1}}"#), None);
    assert_eq!(refusal_in("<html>502</html>"), None);
    assert_eq!(refusal_in("{}"), None);
}

#[test]
fn what_is_no_answer_is_said_so() {
    for text in [
        "",
        " \n",
        "<!DOCTYPE html>\n<p>Hello</p>",
        "<html><a href=\"https://example.com\">Sign in</a></html>",
        "Not found",
        "{\"choices\":",
        "{\"ok\":true}",
        "data: {oops}\n\n",
    ] {
        assert_eq!(read(text), Err(Broken::NotAnAnswer), "{text:?}");
    }
    let mut reader = Reader::default();
    let line = format!(": {}\n", "x".repeat(1024 * 1024 - 3));
    for _ in 0..4 {
        assert_eq!(reader.push(&line), Ok(()));
    }
    assert_eq!(reader.push("x"), Err(Broken::TooLarge));
}

#[test]
fn events_without_choices_say_nothing() {
    let text = event(&json!({ "type": "ping" }))
        + &event(&json!({ "choices": [] }))
        + &event(&json!({ "choices": [{}] }))
        + &delta(json!({ "content": null }))
        + &delta(json!({ "content": "Yes" }))
        + &finish("stop");
    let answer = read(&text).unwrap();
    assert_eq!((answer.text.as_str(), answer.end, answer.usage), ("Yes", End::Done, None));
}

#[test]
fn thoughts_are_kept_apart_from_the_answer() {
    let mut reader = Reader::default();
    assert!(!reader.is_thinking());
    reader.push(&delta(json!({ "reasoning_content": "Let me " }))).unwrap();
    reader.push(&delta(json!({ "reasoning_content": "see." }))).unwrap();
    assert!(reader.is_thinking());
    reader.push(&delta(json!({ "content": "Fine" }))).unwrap();
    assert!(!reader.is_thinking());
    reader.push(&finish("stop")).unwrap();
    let answer = reader.finish().unwrap();
    assert_eq!((answer.text.as_str(), answer.reasoning.as_str()), ("Fine", "Let me see."));

    // Under its other name it is not kept: nobody asks for it back.
    let mut reader = Reader::default();
    reader.push(&delta(json!({ "reasoning": null }))).unwrap();
    assert!(!reader.is_thinking());
    reader.push(&delta(json!({ "reasoning": "Hm" }))).unwrap();
    assert!(reader.is_thinking());
    assert_eq!(reader.so_far().reasoning, "");
}

#[test]
fn thoughts_inside_the_text_are_not_shown() {
    let mut reader = Reader::default();
    let mut shown = Vec::new();
    for piece in ["<th", "ink>\nHm, 5", " reps</thi", "nk>\n\nFive", " reps."] {
        reader.push(&delta(json!({ "content": piece }))).unwrap();
        shown.push((reader.so_far().text, reader.is_thinking()));
    }
    let shown: Vec<(&str, bool)> =
        shown.iter().map(|(text, thinks)| (text.as_str(), *thinks)).collect();
    assert_eq!(
        shown,
        [("", false), ("", true), ("", true), ("Five", false), ("Five reps.", false)]
    );
    reader.push(&finish("stop")).unwrap();
    assert_eq!(reader.finish().unwrap().reasoning, "Hm, 5 reps");
    // Only at the start, and only the whole tag.
    let text = "Say <think> to think. </think>";
    let said = delta(json!({ "content": text })) + &finish("stop");
    assert_eq!(read(&said).unwrap().text, text);
}
