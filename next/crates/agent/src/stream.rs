//! Reading an answer while it arrives.
//!
//! A service answers with server-sent events, or with one JSON document when it does not
//! stream. Which one it is shows in the first character, so nothing depends on a header.
//! The app hands over text in whatever pieces the network makes; a piece may end anywhere.

use std::collections::BTreeMap;

use serde_json::Value;

use crate::message::{Answer, Call, End, Usage};

/// An answer is larger than this only by mistake.
const MAX_BYTES: usize = 4 * 1024 * 1024;
/// How much is kept of what a service says went wrong.
const MAX_MESSAGE: usize = 300;

#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Broken {
    /// Something came back, and it is not an answer of a chat service.
    NotAnAnswer,
    TooLarge,
    /// The service said no, in its own words.
    Refused {
        message: String,
    },
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum Shape {
    Events,
    Document,
}

#[derive(Debug, Default)]
pub struct Reader {
    shape: Option<Shape>,
    /// What is not read yet: the start of a line, or the whole document.
    rest: String,
    /// The `data:` lines of the event that is being read.
    data: Vec<String>,
    bytes: usize,
    text: String,
    reasoning: String,
    thinks: bool,
    calls: BTreeMap<u64, Call>,
    usage: Option<Usage>,
    end: Option<End>,
}

impl Reader {
    /// Reads the next piece.
    pub fn push(&mut self, piece: &str) -> Result<(), Broken> {
        self.bytes += piece.len();
        if self.bytes > MAX_BYTES {
            return Err(Broken::TooLarge);
        }
        self.rest.push_str(piece);
        let shape = match self.shape {
            Some(shape) => shape,
            None => {
                let start = self.rest.trim_start_matches(['\u{feff}', ' ', '\r', '\n', '\t']);
                let Some(first) = start.chars().next() else { return Ok(()) };
                let shape = if first == '{' { Shape::Document } else { Shape::Events };
                self.rest = start.to_string();
                self.shape = Some(shape);
                shape
            }
        };
        if shape == Shape::Events {
            while let Some(at) = self.rest.find('\n') {
                let line: String = self.rest.drain(..=at).collect();
                self.line(line.trim_end_matches(['\n', '\r']))?;
            }
        }
        Ok(())
    }

    /// The answer, after the last piece. `End::Cut` when the service never said that it was
    /// finished; what it asked for by then is left out, as it may be half of it.
    pub fn finish(mut self) -> Result<Answer, Broken> {
        match self.shape {
            None => return Err(Broken::NotAnAnswer),
            Some(Shape::Document) => {
                let document: Value =
                    serde_json::from_str(&self.rest).map_err(|_| Broken::NotAnAnswer)?;
                self.payload(&document)?;
                if document.get("choices").is_none() {
                    return Err(Broken::NotAnAnswer);
                }
                self.end.get_or_insert(End::Done);
            }
            Some(Shape::Events) => {
                let last = std::mem::take(&mut self.rest);
                self.line(last.trim_end_matches('\r'))?;
                self.line("")?;
            }
        }
        let end = self.end.unwrap_or(End::Cut);
        let mut answer = self.so_far();
        answer.end = end;
        if end != End::Cut {
            answer.calls = self.calls.into_values().filter(|call| !call.tool.is_empty()).collect();
        }
        Ok(answer)
    }

    /// What there is by now, without its calls: they are only whole at the end.
    pub fn so_far(&self) -> Answer {
        let (inline, text) = without_thinking(&self.text);
        Answer {
            text: text.to_string(),
            reasoning: if self.reasoning.is_empty() { inline } else { &self.reasoning }.to_string(),
            calls: Vec::new(),
            end: End::Done,
            usage: self.usage,
        }
    }

    /// It thinks and has not written anything yet.
    pub fn is_thinking(&self) -> bool {
        self.thinks && self.so_far().text.trim().is_empty()
    }

    /// The tool it is asking for.
    pub fn calls_tool(&self) -> Option<&str> {
        self.calls.values().next_back().map(|call| call.tool.as_str())
    }

    pub fn streams(&self) -> bool {
        self.shape == Some(Shape::Events)
    }

    fn line(&mut self, line: &str) -> Result<(), Broken> {
        if line.is_empty() {
            let data = std::mem::take(&mut self.data).join("\n");
            return self.event(data.trim());
        }
        // Everything else, such as `event:` and comments, says nothing about the answer.
        let Some((field, data)) = line.split_once(':') else { return Err(Broken::NotAnAnswer) };
        if field == "data" {
            self.data.push(data.strip_prefix(' ').unwrap_or(data).to_string());
        } else if !field.chars().all(char::is_alphanumeric) {
            // A web page in the place of events.
            return Err(Broken::NotAnAnswer);
        }
        Ok(())
    }

    fn event(&mut self, data: &str) -> Result<(), Broken> {
        if data.is_empty() {
            return Ok(());
        }
        if data == "[DONE]" {
            self.end.get_or_insert(End::Done);
            return Ok(());
        }
        let payload = serde_json::from_str(data).map_err(|_| Broken::NotAnAnswer)?;
        self.payload(&payload)
    }

    fn payload(&mut self, payload: &Value) -> Result<(), Broken> {
        if let Some(message) = refusal(payload) {
            return Err(Broken::Refused { message });
        }
        if let Some(usage) = payload.get("usage").filter(|usage| usage.is_object()) {
            let tokens = |key: &str| usage.get(key).and_then(Value::as_u64).unwrap_or(0) as u32;
            self.usage =
                Some(Usage { read: tokens("prompt_tokens"), written: tokens("completion_tokens") });
        }
        // The event with the usage has none.
        let choices = payload.get("choices").and_then(Value::as_array);
        let Some(choice) = choices.and_then(|choices| choices.first()) else { return Ok(()) };
        if let Some(message) = choice.get("delta").or_else(|| choice.get("message")) {
            self.message(message);
        }
        match choice.get("finish_reason").and_then(Value::as_str) {
            Some("length") => self.end = Some(End::Length),
            Some(_) => self.end = Some(End::Done),
            None => {}
        }
        Ok(())
    }

    fn message(&mut self, message: &Value) {
        if let Some(thought) = message.get("reasoning_content").and_then(Value::as_str) {
            self.reasoning.push_str(thought);
            self.thinks = true;
        } else if message.get("reasoning").is_some_and(|thought| !thought.is_null()) {
            // The same under another name; nobody asks for it back.
            self.thinks = true;
        }
        match message.get("content") {
            Some(Value::String(text)) => self.text.push_str(text),
            Some(Value::Array(parts)) => {
                for text in parts.iter().filter_map(|part| part.get("text")?.as_str()) {
                    self.text.push_str(text);
                }
            }
            _ => {}
        }
        self.thinks |= self.text.trim_start().starts_with("<think>");
        let calls = message.get("tool_calls").and_then(Value::as_array);
        for (place, call) in (0..).zip(calls.into_iter().flatten()) {
            let index = call.get("index").and_then(Value::as_u64).unwrap_or(place);
            let id = call.get("id").and_then(Value::as_str);
            self.call(index, id, call.get("function"));
        }
        // How it was called before there could be several.
        if message.get("function_call").is_some() {
            self.call(0, None, message.get("function_call"));
        }
    }

    /// Part of a call: its name comes once, its arguments in pieces.
    fn call(&mut self, index: u64, id: Option<&str>, function: Option<&Value>) {
        let empty = || Call { id: String::new(), tool: String::new(), arguments: String::new() };
        let call = self.calls.entry(index).or_insert_with(empty);
        if let Some(id) = id.filter(|id| !id.is_empty()) {
            call.id = id.to_string();
        }
        let Some(function) = function else { return };
        if let Some(name) = function.get("name").and_then(Value::as_str)
            && !name.is_empty()
        {
            call.tool = name.to_string();
        }
        match function.get("arguments") {
            Some(Value::String(piece)) => call.arguments.push_str(piece),
            Some(whole @ Value::Object(_)) => call.arguments = whole.to_string(),
            _ => {}
        }
    }
}

/// What the service says is wrong, on one line.
pub fn refusal(payload: &Value) -> Option<String> {
    let error = payload.get("error").filter(|error| !error.is_null())?;
    let message = error.get("message").unwrap_or(error);
    let message = message.as_str().map_or_else(|| message.to_string(), str::to_string);
    Some(short(&message))
}

/// The words of a service about an error, from the body of its answer.
pub fn refusal_in(body: &str) -> Option<String> {
    let payload: Value = serde_json::from_str(body).ok()?;
    refusal(&payload).or_else(|| {
        let message = payload.get("message").or_else(|| payload.get("detail"))?;
        Some(short(message.as_str()?))
    })
}

fn short(message: &str) -> String {
    let words = message.split_whitespace().collect::<Vec<_>>().join(" ");
    if words.chars().count() <= MAX_MESSAGE {
        return words;
    }
    words.chars().take(MAX_MESSAGE).chain(['…']).collect()
}

/// Splits off the thoughts some local servers leave in the text: `<think>…</think>`.
fn without_thinking(text: &str) -> (&str, &str) {
    const OPEN: &str = "<think>";
    const CLOSE: &str = "</think>";
    let start = text.trim_start();
    if let Some(thinking) = start.strip_prefix(OPEN) {
        return match thinking.split_once(CLOSE) {
            Some((thought, answer)) => (thought.trim(), answer.trim_start()),
            None => (thinking.trim(), ""),
        };
    }
    // The tag itself may be half here.
    if !start.is_empty() && OPEN.starts_with(start) { ("", "") } else { ("", text) }
}
