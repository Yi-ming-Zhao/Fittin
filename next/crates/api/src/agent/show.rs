//! A conversation as the app shows it.

use fittin_agent::markdown::{self, Kind};
use fittin_agent::{Answer, End, Outcome};
use fittin_store::agent::Conversation;
use serde::{Deserialize, Serialize};
use serde_json::Value;

use crate::convert::ms;
use crate::wire::{
    AgentTool, AnswerEnd, ChatCard, ChatChart, ChatItem, ChatSpan, TextBlock, TextCell, TextKind,
    TextRow, ToolLine,
};

/// What is kept with a result to show it: a new field needs a default.
#[derive(Serialize, Deserialize, Debug, Clone, Default, PartialEq)]
#[serde(default)]
pub(super) struct Shown {
    pub(super) subject: String,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub(super) count: Option<u32>,
    #[serde(skip_serializing_if = "std::ops::Not::not")]
    pub(super) failed: bool,
    /// A [`ChatChart`]. One that cannot be read any more is shown as a line.
    #[serde(skip_serializing_if = "Value::is_null")]
    pub(super) chart: Value,
}

impl Shown {
    pub(super) fn failed() -> Self {
        Self { failed: true, ..Self::default() }
    }

    pub(super) fn of(subject: impl Into<String>, count: Option<usize>) -> Self {
        let count = count.map(|count| count as u32);
        Self { subject: subject.into(), count, ..Self::default() }
    }
}

pub(super) fn card(conversation: Conversation) -> ChatCard {
    ChatCard {
        id: conversation.id,
        title: conversation.title,
        updated_at: ms(conversation.updated_at_ms),
    }
}

pub(super) fn tool(name: &str) -> AgentTool {
    match name {
        "get_training" => AgentTool::Training,
        "list_programs" => AgentTool::Programs,
        "get_program" => AgentTool::Program,
        "get_history" => AgentTool::History,
        "get_workout" => AgentTool::Workout,
        "get_progress" => AgentTool::Progress,
        "find_exercises" => AgentTool::Exercises,
        "get_settings" => AgentTool::Settings,
        "show_chart" => AgentTool::Chart,
        "get_volume" => AgentTool::Volume,
        "get_body" => AgentTool::Body,
        name if name.starts_with("propose_") => AgentTool::Proposal,
        _ => AgentTool::Unknown,
    }
}

pub(super) fn outcome(id: String, outcome: &Outcome) -> ChatItem {
    let shown: Shown = serde_json::from_value(outcome.shown.clone()).unwrap_or_default();
    if let Ok(chart) = serde_json::from_value::<ChatChart>(shown.chart) {
        return ChatItem::Chart(ChatChart { id, ..chart });
    }
    ChatItem::Read(ToolLine {
        id,
        tool: tool(&outcome.tool),
        subject: shown.subject,
        count: shown.count,
        failed: shown.failed,
    })
}

/// `open`: it is still being written. `tokens`: those of the whole question.
pub(super) fn answer(id: &str, answer: &Answer, open: bool, tokens: Option<u32>) -> ChatItem {
    let blocks = markdown::read(&answer.text, open);
    let end = match answer.end {
        _ if open => AnswerEnd::Open,
        End::Done => AnswerEnd::Done,
        End::Stopped => AnswerEnd::Stopped,
        End::Length => AnswerEnd::Length,
        End::Cut => AnswerEnd::Cut,
    };
    let plain = markdown::plain(&blocks);
    let blocks = blocks.into_iter().map(block).collect();
    ChatItem::Answer { id: id.to_string(), blocks, plain, end, tokens }
}

fn block(block: markdown::Block) -> TextBlock {
    let kind = match block.kind {
        Kind::Text => TextKind::Paragraph,
        Kind::Heading(level) => TextKind::Heading { level: level.into() },
        Kind::Item { depth, number } => TextKind::Item { depth: depth.into(), number },
        Kind::More { depth } => TextKind::More { depth: depth.into() },
        Kind::Code => TextKind::Code,
        Kind::Rule => TextKind::Rule,
        Kind::Table(rows) => {
            let cells =
                |row: markdown::Row| row.into_iter().map(|cell| TextCell { spans: spans(cell) });
            TextKind::Table {
                rows: rows.into_iter().map(|row| TextRow { cells: cells(row).collect() }).collect(),
            }
        }
    };
    TextBlock { kind, quoted: block.quoted, spans: spans(block.spans) }
}

fn spans(spans: Vec<markdown::Span>) -> Vec<ChatSpan> {
    let one = |span: markdown::Span| ChatSpan {
        text: span.text,
        bold: span.bold,
        italic: span.italic,
        struck: span.struck,
        code: span.code,
        link: span.link,
    };
    spans.into_iter().map(one).collect()
}

#[cfg(test)]
mod tests {
    use serde_json::json;

    use super::*;
    use crate::wire::{ExerciseName, Weight, WeightUnit};

    #[test]
    fn a_tool_is_known_by_its_name() {
        assert_eq!(tool("show_chart"), AgentTool::Chart);
        assert_eq!(tool("propose_max"), AgentTool::Proposal);
        assert_eq!(tool("max_propose_"), AgentTool::Unknown);
    }

    /// A chart is kept before its call has a place in the conversation.
    #[test]
    fn a_chart_has_the_id_of_its_place() {
        let kg = |value| Weight { value, unit: WeightUnit::Kg };
        let chart = ChatChart {
            id: String::new(),
            exercise: ExerciseName { id: "squat".into(), name: "Squat".into() },
            weeks: 8,
            unit: WeightUnit::Kg,
            points: vec![],
            lines: vec![100.0, 105.0],
            now: kg(104.0),
            change: kg(4.0),
        };
        let kept = Outcome {
            call: "c".into(),
            tool: "show_chart".into(),
            result: String::new(),
            shown: json!({ "chart": chart }),
        };
        let shown = ChatChart { id: "m1-0".into(), ..chart };
        assert_eq!(outcome("m1-0".into(), &kept), ChatItem::Chart(shown));
    }

    #[test]
    fn an_answer_keeps_how_its_words_are_written() {
        let said =
            Answer { text: "Rest **two** minutes".into(), end: End::Done, ..Answer::default() };
        let ChatItem::Answer { blocks, .. } = answer("m1", &said, false, None) else { panic!() };
        let words: Vec<_> =
            blocks[0].spans.iter().map(|span| (span.text.as_str(), span.bold)).collect();
        assert_eq!(words, [("Rest ", false), ("two", true), (" minutes", false)]);
    }
}
