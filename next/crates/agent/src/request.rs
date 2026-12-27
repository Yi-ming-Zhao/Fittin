//! The body of a request to `/chat/completions`, with only the fields every service knows.

use serde_json::{Value, json};

use crate::message::{Message, Said, last_question};
use crate::provider::Provider;
use crate::tools::Tool;

/// `messages` are those of [`crate::message::whole`], so that every call has its answer.
pub fn body(provider: &Provider, system: &str, messages: &[Message], tools: &[Tool]) -> String {
    let (before, now) = messages.split_at(last_question(messages));
    let mut said = vec![json!({ "role": "system", "content": system })];
    said.extend(before.iter().map(|message| one(message, false)));
    said.extend(now.iter().map(|message| one(message, true)));
    let mut body = json!({ "model": provider.model, "messages": said });
    if provider.seen.is_none_or(|seen| seen.streams) {
        body["stream"] = json!(true);
        if provider.seen.is_some_and(|seen| seen.usage) {
            body["stream_options"] = json!({ "include_usage": true });
        }
    }
    if provider.has_tools() && !tools.is_empty() {
        body["tools"] = tools.iter().map(Tool::definition).collect();
    }
    body.to_string()
}

fn one(message: &Message, of_this_answer: bool) -> Value {
    match &message.said {
        Said::Lifter { text, .. } => json!({ "role": "user", "content": text }),
        Said::App(outcome) => json!({
            "role": "tool",
            "tool_call_id": outcome.call,
            "content": outcome.result,
        }),
        Said::Model(answer) => {
            let calls = answer.calls.iter().map(|call| {
                json!({
                    "id": call.id,
                    "type": "function",
                    "function": { "name": call.tool, "arguments": arguments(&call.arguments) },
                })
            });
            let calls: Vec<Value> = calls.collect();
            let text = if answer.text.is_empty() { Value::Null } else { json!(answer.text) };
            let mut said = json!({ "role": "assistant", "content": text });
            if !calls.is_empty() {
                said["tool_calls"] = calls.into();
                if of_this_answer && !answer.reasoning.is_empty() {
                    said["reasoning_content"] = json!(answer.reasoning);
                }
            }
            said
        }
    }
}

/// Arguments as they were written. Some services refuse a conversation in which they are
/// not JSON, though it was the model that wrote them.
fn arguments(written: &str) -> &str {
    if serde_json::from_str::<Value>(written).is_ok_and(|value| value.is_object()) {
        written
    } else {
        "{}"
    }
}

/// The name of the tool in [`test`].
pub const PING: &str = "ping";

/// A first small request: can the service be reached, does it know the model, and can the
/// model call a tool? `tools` and `usage` (how many tokens were used) are left out for a
/// service that refuses them.
pub fn test(provider: &Provider, tools: bool, usage: bool) -> String {
    let question = if tools { "Call the tool ping once, with no arguments." } else { "Say hello." };
    let mut body = json!({
        "model": provider.model,
        "messages": [
            { "role": "system", "content": "This is a test of the connection." },
            { "role": "user", "content": question },
        ],
        "stream": true,
    });
    if usage {
        body["stream_options"] = json!({ "include_usage": true });
    }
    if tools {
        let nothing = json!({ "type": "object", "properties": {}, "additionalProperties": false });
        let ping =
            Tool { name: PING, what: "Answers a test of the connection.", parameters: nothing };
        body["tools"] = json!([ping.definition()]);
    }
    body.to_string()
}
