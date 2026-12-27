//! Making a long conversation fit into what a model can read.
//!
//! What the lifter sees is never touched: this only decides what is sent. Nothing is
//! summed up by a model, which could change a number on the way. What can be read again
//! goes first: old answers of the app, then the end of old answers of the model, then whole
//! old questions, of which the lifter's own words stay for a while.

use serde_json::Value;

use crate::message::{Message, Said, last_question, whole};

/// What stands in the place of an answer of the app that was left out.
const LEFT_OUT: &str = r#"{"note":"Left out to save room. Read it again when you need it."}"#;
/// What stays of an old answer of the model, in characters.
const KEPT: usize = 400;
/// What stays of a question that was left out.
const KEPT_QUESTION: usize = 200;

/// About how many tokens a text is: a little more than it really is in English, and close
/// in Chinese.
pub fn tokens(text: &str) -> usize {
    text.len().div_ceil(3)
}

/// How many tokens the messages may have, next to the instructions and tools and with room
/// for an answer.
pub fn room(context: u32, fixed: usize) -> usize {
    let context = context as usize;
    context.saturating_sub((context / 4).min(4_096) + fixed)
}

#[derive(Debug, Clone, PartialEq)]
pub struct Fitted {
    pub messages: Vec<Message>,
    /// The model does not see everything any more.
    pub shortened: bool,
}

fn size(message: &Message) -> usize {
    // Around each message there is a little that is not text.
    8 + match &message.said {
        Said::Lifter { text, .. } => tokens(text),
        Said::App(outcome) => tokens(&outcome.result),
        Said::Model(answer) => {
            let calls = answer.calls.iter();
            let calls: usize =
                calls.map(|call| 12 + tokens(&call.arguments) + tokens(&call.tool)).sum();
            tokens(&answer.text) + tokens(&answer.reasoning) + calls
        }
    }
}

/// The messages that are sent, in at most `room` tokens. `None` when the last question
/// alone does not fit.
pub fn fit(messages: &[Message], room: usize) -> Option<Fitted> {
    let mut messages = whole(messages);
    let mut total: usize = messages.iter().map(size).sum();
    if total <= room {
        return Some(Fitted { messages, shortened: false });
    }
    let question = last_question(&messages);
    let mut shorten = |message: &mut Message, how: fn(&mut Message)| {
        if total > room {
            let before = size(message);
            how(message);
            total = total + size(message) - before;
        }
    };
    let (old, new) = messages.split_at_mut(question);
    for message in old.iter_mut() {
        shorten(message, leave_out);
    }
    for message in old.iter_mut() {
        shorten(message, cut);
    }
    // Of the answer that is being worked on, what was read last is needed most.
    let last = new.iter().rposition(|message| matches!(message.said, Said::Model(_)));
    for message in new[..last.unwrap_or(0)].iter_mut() {
        shorten(message, leave_out);
    }
    let mut dropped = Vec::new();
    let mut from = 0;
    while total > room && from < question {
        total -= size(&messages[from]);
        if let Said::Lifter { text, .. } = &messages[from].said {
            dropped.push(first(text, KEPT_QUESTION));
        }
        from += 1;
        // A question goes with its whole answer; the last question ends that.
        while !matches!(messages[from].said, Said::Lifter { .. }) {
            total -= size(&messages[from]);
            from += 1;
        }
    }
    if total > room {
        return None;
    }
    let mut kept = messages.split_off(from);
    remember(&mut kept, &dropped, room - total);
    Some(Fitted { messages: kept, shortened: true })
}

/// Tells the model what it was asked before, as far as there is room: the newest questions
/// that were left out.
fn remember(kept: &mut Vec<Message>, dropped: &[String], room: usize) {
    let Some(first) = kept.first() else { return };
    let mut lines: Vec<String> = Vec::new();
    let mut text = String::new();
    for question in dropped.iter().rev() {
        lines.insert(0, format!("- {question}"));
        let next = format!("Asked earlier in this conversation:\n{}", lines.join("\n"));
        if tokens(&next) + 8 > room.min(2_000) {
            break;
        }
        text = next;
    }
    if text.is_empty() {
        return;
    }
    let said = Said::Lifter { text, steered: false };
    kept.insert(0, Message { id: format!("{}-before", first.id), at: first.at, said });
}

fn leave_out(message: &mut Message) {
    if let Said::App(outcome) = &mut message.said
        && outcome.result.len() > LEFT_OUT.len()
    {
        outcome.result = LEFT_OUT.to_string();
        outcome.shown = Value::Null;
    }
}

fn cut(message: &mut Message) {
    if let Said::Model(answer) = &mut message.said {
        answer.text = first(&answer.text, KEPT);
        answer.reasoning.clear();
    }
}

/// The first `most` characters, with an ellipsis when there were more.
fn first(text: &str, most: usize) -> String {
    match text.char_indices().nth(most) {
        Some((at, _)) => format!("{}…", text[..at].trim_end()),
        None => text.to_string(),
    }
}
