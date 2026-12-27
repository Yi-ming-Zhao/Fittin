//! Values of the requests and answers of the assistant.

use fittin_api::wire::{
    AgentCall, AgentChange, AgentEnd, AgentFault, AgentFaultKind, AgentPreference, AgentProposal,
    AgentSetup, AgentSetupProblem, AgentTest, AgentTestResult, AgentTested, AgentTool, AgentView,
    AnswerEnd, ChangeLabel, ChangeRow, ChangeValue, ChartPoint, ChatCard, ChatChart, ChatItem,
    ChatPhase, ChatSpan, ChatTurn, ChatView, Difference, DoneSet, EquipmentKind, Length,
    LengthUnit, MaxKind, Muscle, PalettePart, ProgramCopy, ProposalState, Request, Response,
    TextBlock, TextCell, TextKind, TextRow, ToolLine, WeekKind, WeightUnit,
};
use serde_reflection::Tracer;

use super::{kg, name};

const AT: f64 = 1_766_000_000_000.0;

/// Enums first, as in `registry`.
pub fn trace(tracer: &mut Tracer) {
    tracer.trace_simple_type::<AgentSetupProblem>().unwrap();
    tracer.trace_simple_type::<AgentFaultKind>().unwrap();
    tracer.trace_simple_type::<AgentEnd>().unwrap();
    tracer.trace_simple_type::<AgentTestResult>().unwrap();
    tracer.trace_simple_type::<AgentTool>().unwrap();
    tracer.trace_simple_type::<ChatPhase>().unwrap();
    tracer.trace_simple_type::<AnswerEnd>().unwrap();
    tracer.trace_simple_type::<TextKind>().unwrap();
    tracer.trace_simple_type::<AgentChange>().unwrap();
    tracer.trace_simple_type::<ProposalState>().unwrap();
    tracer.trace_simple_type::<ProgramCopy>().unwrap();
    tracer.trace_simple_type::<ChangeLabel>().unwrap();
    tracer.trace_simple_type::<ChangeValue>().unwrap();
    tracer.trace_simple_type::<ChatItem>().unwrap();
}

pub fn requests() -> Vec<(&'static str, Request)> {
    let ended = |name, end| (name, Request::AgentEnded { call: "call-1".into(), end });
    vec![
        ("agent", Request::Agent),
        (
            "save-agent-setup",
            Request::SaveAgentSetup {
                base_url: "https://example.com/v1".into(),
                model: "big".into(),
                context_tokens: 32_768,
            },
        ),
        ("clear-agent-setup", Request::ClearAgentSetup),
        ("test-agent", Request::TestAgent),
        ("agent-piece", Request::AgentPiece { call: "call-1".into(), text: "data: 深\n".into() }),
        ended("agent-ended", AgentEnd::Done),
        ended("agent-refused", AgentEnd::Refused { status: 429, body: "{}".into() }),
        ended("agent-unreachable", AgentEnd::Unreachable),
        ended("agent-timed-out", AgentEnd::TimedOut),
        ended("agent-no-key", AgentEnd::NoKey),
        ("chats", Request::Chats { before: Some(AT), limit: 20 }),
        ("chat", Request::Chat { id: "c".into(), before: Some(40) }),
        ("delete-chat", Request::DeleteChat { id: "c".into() }),
        (
            "ask-agent",
            Request::AskAgent {
                chat: "c".into(),
                id: "q".into(),
                text: "How is my squat?".into(),
                offset_minutes: 540,
            },
        ),
        ("stop-agent", Request::StopAgent { chat: "c".into() }),
        ("resume-agent", Request::ResumeAgent { chat: "c".into(), offset_minutes: -300 }),
        (
            "decide-proposal",
            Request::DecideProposal { id: "p".into(), confirm: true, offset_minutes: 540 },
        ),
        ("undo-proposal", Request::UndoProposal { id: "p".into() }),
        ("agent-changes", Request::AgentChanges),
        ("set-agent-remembers", Request::SetAgentRemembers { on: false }),
        (
            "save-agent-preference",
            Request::SaveAgentPreference { id: "r".into(), text: "No dips".into() },
        ),
        ("delete-agent-preference", Request::DeleteAgentPreference { id: Some("r".into()) }),
        ("delete-agent-preferences", Request::DeleteAgentPreference { id: None }),
        ("agent-diagnostics", Request::AgentDiagnostics),
    ]
}

fn call() -> AgentCall {
    AgentCall {
        id: "call-1".into(),
        url: "https://example.com/v1/chat/completions".into(),
        body: "{}".into(),
        wait_ms: 1_500,
    }
}

fn span(text: &str) -> ChatSpan {
    ChatSpan {
        text: text.into(),
        bold: false,
        italic: false,
        struck: false,
        code: false,
        link: None,
    }
}

fn blocks() -> Vec<TextBlock> {
    let kinds = [
        TextKind::Paragraph,
        TextKind::Heading { level: 2 },
        TextKind::Item { depth: 1, number: Some(3) },
        TextKind::More { depth: 1 },
        TextKind::Code,
        TextKind::Rule,
        TextKind::Table {
            rows: vec![TextRow { cells: vec![TextCell { spans: vec![span("Week")] }] }],
        },
    ];
    let link = ChatSpan { bold: true, link: Some("https://example.com".into()), ..span("深蹲") };
    let spans = vec![span("Your "), link];
    let blocks =
        kinds.into_iter().map(|kind| TextBlock { kind, quoted: false, spans: spans.clone() });
    blocks.collect()
}

fn proposal(kind: AgentChange, state: ProposalState) -> AgentProposal {
    let done = DoneSet { weight: Some(kg(120.0)), reps: 5, rpe: Some(8.5) };
    let labels = [
        ChangeLabel::WorkingWeight,
        ChangeLabel::Max { kind: MaxKind::FiveRepMax },
        ChangeLabel::Day { number: 3, name: "Squat Focus".into() },
        ChangeLabel::Set { exercise: "Squat".into(), number: 2, warm_up: false },
        ChangeLabel::Exercise { name: "Squat".into() },
        ChangeLabel::Date,
        ChangeLabel::Workout { name: "Squat Focus".into() },
        ChangeLabel::Note,
        ChangeLabel::Preference,
        ChangeLabel::ProgramName,
        ChangeLabel::PlanDay {
            weeks: vec![4],
            number: 2,
            name: "Press Focus".into(),
            kind: WeekKind::Deload,
        },
        ChangeLabel::PlanSlot { weeks: vec![1, 2, 3], day: 2, exercise: "Squat".into() },
        ChangeLabel::Name,
        ChangeLabel::NameZh,
        ChangeLabel::Equipment,
        ChangeLabel::Muscles,
        ChangeLabel::MoreMuscles,
        ChangeLabel::Brightness,
        ChangeLabel::Color { part: PalettePart::Accent },
        ChangeLabel::BodyWeight,
        ChangeLabel::BodyFat,
        ChangeLabel::Waist,
    ];
    let values = [
        ChangeValue::Weight(kg(120.0)),
        ChangeValue::Set { done, timed: false },
        ChangeValue::Sets { done: vec![done] },
        ChangeValue::NotDone,
        ChangeValue::LeftOut,
        ChangeValue::Time { at: AT },
        ChangeValue::Text("Hotel gym".into()),
        ChangeValue::Equipment(EquipmentKind::Cable),
        ChangeValue::Muscles(vec![Muscle::Quadriceps, Muscle::Glutes]),
        ChangeValue::Dark(true),
        ChangeValue::Color("#E2B23C".into()),
        ChangeValue::Percent(14.5),
        ChangeValue::Length(Length { value: 84.0, unit: LengthUnit::Cm }),
    ];
    let rows = labels.into_iter().zip(values.into_iter().cycle());
    AgentProposal {
        id: "p".into(),
        at: AT,
        kind,
        subject: "Squat".into(),
        why: "RPE 9 twice.".into(),
        rows: rows
            .map(|(label, value)| ChangeRow { label, before: Some(value), after: None })
            .collect(),
        effects: vec![Difference::Working {
            name: "Squat".into(),
            from: None,
            to: Some(kg(100.0)),
        }],
        state,
        decided_at: Some(AT),
        can_undo: true,
        copy: Some(if kind == AgentChange::ProgramChange {
            ProgramCopy::OfCurrent
        } else {
            ProgramCopy::OfBuiltin
        }),
    }
}

fn items() -> Vec<ChatItem> {
    let tools = [
        AgentTool::Training,
        AgentTool::Programs,
        AgentTool::Program,
        AgentTool::History,
        AgentTool::Workout,
        AgentTool::Progress,
        AgentTool::Exercises,
        AgentTool::Settings,
        AgentTool::Chart,
        AgentTool::Proposal,
        AgentTool::Unknown,
        AgentTool::Volume,
        AgentTool::Body,
    ];
    let kinds = [
        AgentChange::WorkingWeight,
        AgentChange::Max,
        AgentChange::SkipDay,
        AgentChange::Correction,
        AgentChange::NewWorkout,
        AgentChange::DeleteWorkout,
        AgentChange::Preference,
        AgentChange::NewProgram,
        AgentChange::ProgramChange,
        AgentChange::DeleteProgram,
        AgentChange::NewExercise,
        AgentChange::ExerciseChange,
        AgentChange::DeleteExercise,
        AgentChange::NewPalette,
        AgentChange::PaletteChange,
        AgentChange::DeletePalette,
        AgentChange::NewMeasurement,
        AgentChange::MeasurementChange,
        AgentChange::DeleteMeasurement,
    ];
    let states = [
        ProposalState::Waiting,
        ProposalState::Confirmed,
        ProposalState::Rejected,
        ProposalState::Outdated,
        ProposalState::Undone,
    ];
    let ends =
        [AnswerEnd::Open, AnswerEnd::Done, AnswerEnd::Stopped, AnswerEnd::Length, AnswerEnd::Cut];
    let mut items = vec![ChatItem::Question {
        id: "q".into(),
        at: AT,
        text: "How is my squat?".into(),
        steered: true,
    }];
    items.extend(ends.map(|end| ChatItem::Answer {
        id: "m1".into(),
        blocks: blocks(),
        plain: "Your 深蹲".into(),
        end,
        tokens: matches!(end, AnswerEnd::Done).then_some(12_345),
    }));
    items.extend(tools.map(|tool| {
        ChatItem::Read(ToolLine {
            id: "m1-0".into(),
            tool,
            subject: "Squat".into(),
            count: Some(12),
            failed: false,
        })
    }));
    items.push(ChatItem::Chart(ChatChart {
        id: "m1-1".into(),
        exercise: name("squat", "Squat"),
        weeks: 8,
        unit: WeightUnit::Kg,
        points: vec![ChartPoint {
            at: AT,
            value: 148.0,
            done: DoneSet { weight: Some(kg(120.0)), reps: 7, rpe: None },
        }],
        lines: vec![140.0, 150.0],
        now: kg(148.0),
        change: kg(-2.0),
    }));
    let states = states.into_iter().cycle();
    items.extend(
        kinds
            .into_iter()
            .zip(states)
            .map(|(kind, state)| ChatItem::Proposal(proposal(kind, state))),
    );
    items.push(ChatItem::Shortened { id: "q-shortened".into() });
    items
}

pub fn responses() -> Vec<(&'static str, Response)> {
    let faults = [
        AgentFaultKind::NoSetup,
        AgentFaultKind::NoKey,
        AgentFaultKind::Key,
        AgentFaultKind::NotFound,
        AgentFaultKind::Limit,
        AgentFaultKind::Service,
        AgentFaultKind::Refused,
        AgentFaultKind::Unreachable,
        AgentFaultKind::TimedOut,
        AgentFaultKind::NotAnAnswer,
        AgentFaultKind::Cut,
        AgentFaultKind::TooLong,
        AgentFaultKind::TooManySteps,
        AgentFaultKind::Interrupted,
    ];
    let fault = |kind| AgentFault { kind, said: Some("no".into()) };
    let turn = |phase| {
        Response::ChatTurn(ChatTurn { chat: "c".into(), items: vec![], phase, call: Some(call()) })
    };
    let card = ChatCard { id: "c".into(), title: "How is my squat?".into(), updated_at: AT };
    let mut responses = vec![
        (
            "agent",
            Response::Agent(AgentView {
                setup: Some(AgentSetup {
                    base_url: "https://example.com/v1".into(),
                    host: "example.com".into(),
                    model: "big".into(),
                    context_tokens: 32_768,
                    tested: Some(AgentTested { at: AT, tools: true }),
                }),
                last_chat: Some("c".into()),
                remembers: true,
                preferences: vec![AgentPreference {
                    id: "r".into(),
                    text: "No dips".into(),
                    at: AT,
                }],
                most_preferences: 50,
            }),
        ),
        (
            "agent-setup-problems",
            Response::AgentSetupProblems(vec![
                AgentSetupProblem::NoAddress,
                AgentSetupProblem::Address,
                AgentSetupProblem::NotSecure,
                AgentSetupProblem::NoModel,
                AgentSetupProblem::Model,
                AgentSetupProblem::Context,
            ]),
        ),
        ("agent-test-call", Response::AgentTest(AgentTest { call: Some(call()), result: None })),
        (
            "agent-test-tools",
            Response::AgentTest(AgentTest { call: None, result: Some(AgentTestResult::Tools) }),
        ),
        (
            "agent-test-chat",
            Response::AgentTest(AgentTest { call: None, result: Some(AgentTestResult::ChatOnly) }),
        ),
        ("chats", Response::Chats(vec![card.clone()])),
        (
            "chat",
            Response::Chat(ChatView {
                card,
                items: items(),
                earlier: Some(40),
                phase: ChatPhase::Waiting,
            }),
        ),
        ("chat-turn", turn(ChatPhase::Idle)),
        ("chat-turn-connecting", turn(ChatPhase::Connecting)),
        ("chat-turn-thinking", turn(ChatPhase::Thinking)),
        ("chat-turn-writing", turn(ChatPhase::Writing)),
        ("chat-turn-reading", turn(ChatPhase::Reading { tool: AgentTool::History })),
        ("chat-turn-failed", turn(ChatPhase::Failed(fault(AgentFaultKind::Cut)))),
        (
            "agent-proposal",
            Response::AgentProposal(proposal(AgentChange::Max, ProposalState::Undone)),
        ),
        (
            "agent-changes",
            Response::AgentChanges(vec![proposal(AgentChange::Max, ProposalState::Confirmed)]),
        ),
    ];
    let names = [
        "agent-test-no-setup",
        "agent-test-no-key",
        "agent-test-key",
        "agent-test-not-found",
        "agent-test-limit",
        "agent-test-service",
        "agent-test-refused",
        "agent-test-unreachable",
        "agent-test-timed-out",
        "agent-test-not-an-answer",
        "agent-test-cut",
        "agent-test-too-long",
        "agent-test-too-many-steps",
        "agent-test-interrupted",
    ];
    responses.extend(names.into_iter().zip(faults).map(|(name, kind)| {
        let result = Some(AgentTestResult::Failed(fault(kind)));
        (name, Response::AgentTest(AgentTest { call: None, result }))
    }));
    responses
}
