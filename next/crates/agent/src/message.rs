//! A conversation as it is kept: every message the lifter wrote, every answer of the
//! model, and what the app answered to its calls.
//!
//! Stored for ever, so a new field has a default.

use std::collections::BTreeSet;

use serde::{Deserialize, Serialize};
use serde_json::Value;

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct Message {
    pub id: String,
    /// Milliseconds since 1970.
    pub at: i64,
    pub said: Said,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
#[serde(rename_all = "snake_case")]
pub enum Said {
    Lifter {
        text: String,
        /// Written while the assistant was at work.
        #[serde(default)]
        steered: bool,
    },
    Model(Answer),
    /// The app's answer to a call of the model.
    App(Outcome),
}

#[derive(Serialize, Deserialize, Debug, Clone, Default, PartialEq)]
pub struct Answer {
    pub text: String,
    /// What some models think before they answer. It is never shown, and goes back to the
    /// model while it is still working on the same question: some refuse to go on without.
    #[serde(default, skip_serializing_if = "String::is_empty")]
    pub reasoning: String,
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub calls: Vec<Call>,
    #[serde(default)]
    pub end: End,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub usage: Option<Usage>,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq, Eq)]
pub struct Call {
    pub id: String,
    pub tool: String,
    /// JSON, as the model wrote it.
    pub arguments: String,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, Default, PartialEq, Eq)]
#[serde(rename_all = "snake_case")]
pub enum End {
    #[default]
    Done,
    /// The lifter stopped it.
    Stopped,
    /// The model may not write more.
    Length,
    /// The connection broke off.
    Cut,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, Default, PartialEq, Eq)]
pub struct Usage {
    /// Tokens read and written.
    pub read: u32,
    pub written: u32,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct Outcome {
    /// The id of the call.
    pub call: String,
    pub tool: String,
    /// JSON for the model.
    pub result: String,
    /// What the screen shows of it. This crate does not look inside.
    #[serde(default, skip_serializing_if = "Value::is_null")]
    pub shown: Value,
}

/// What the model is told about a call that was never answered: the app was closed, or the
/// lifter stopped it.
const NOT_DONE: &str = r#"{"error":"This was interrupted and not done."}"#;

/// The conversation as a model accepts it: every call has exactly one answer, right after
/// it, and nothing is empty.
pub fn whole(messages: &[Message]) -> Vec<Message> {
    let mut kept: Vec<Message> = Vec::new();
    let mut waiting: Vec<Call> = Vec::new();
    let mut from: Option<Message> = None;
    let close = |kept: &mut Vec<Message>, waiting: &mut Vec<Call>, from: &Option<Message>| {
        for call in waiting.drain(..) {
            let Some(from) = from else { continue };
            let said = Said::App(Outcome {
                call: call.id.clone(),
                tool: call.tool,
                result: NOT_DONE.to_string(),
                shown: Value::Null,
            });
            kept.push(Message { id: call.id, at: from.at, said });
        }
    };
    for message in messages {
        match &message.said {
            Said::App(outcome) => {
                let Some(index) = waiting.iter().position(|call| call.id == outcome.call) else {
                    continue;
                };
                waiting.remove(index);
            }
            Said::Lifter { .. } => close(&mut kept, &mut waiting, &from),
            Said::Model(answer) => {
                close(&mut kept, &mut waiting, &from);
                if answer.text.trim().is_empty() && answer.calls.is_empty() {
                    continue;
                }
                waiting = answer.calls.clone();
                from = Some(message.clone());
            }
        }
        kept.push(message.clone());
    }
    close(&mut kept, &mut waiting, &from);
    kept
}

/// Where the last question of the lifter stands: what comes after belongs to its answer.
/// What was written while the assistant worked on it belongs to it too.
pub fn last_question(messages: &[Message]) -> usize {
    let asked = |message: &Message| matches!(message.said, Said::Lifter { steered: false, .. });
    messages.iter().rposition(asked).unwrap_or(0)
}

/// Gives every call an id of its own: some services send none, or the same one twice.
pub fn name_calls(calls: &mut [Call], message: &str) {
    let mut known = BTreeSet::new();
    for (index, call) in calls.iter_mut().enumerate() {
        if call.id.is_empty() || !known.insert(call.id.clone()) {
            call.id = format!("{message}-{index}");
            known.insert(call.id.clone());
        }
    }
}

/// The first line of the first question, cut at a word: the title of a conversation.
pub fn title(text: &str) -> String {
    const MOST: usize = 60;
    let line = text.lines().map(str::trim).find(|line| !line.is_empty()).unwrap_or_default();
    if line.chars().count() <= MOST {
        return line.to_string();
    }
    let cut: String = line.chars().take(MOST).collect();
    let cut = match cut.rsplit_once(' ') {
        Some((words, _)) if !words.is_empty() => words,
        _ => &cut,
    };
    format!("{}…", cut.trim_end_matches([',', '，', ' ']))
}
