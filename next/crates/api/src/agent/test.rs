//! Whether a connection works: can the service be reached, does it take the key, does it
//! know the model, and can the model use tools?

use fittin_agent::stream::Reader;
use fittin_agent::{Answer, End, Provider, Seen, request};
use serde_json::json;

use super::talk::{broken, fault, refused};
use crate::Core;
use crate::wire::{
    AgentCall, AgentEnd, AgentFault, AgentFaultKind, AgentTest, AgentTestResult, Failure,
};

/// What is asked for, the most first. A service that refuses a request may accept one that
/// asks for less.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum Asks {
    ToolsAndUsage,
    Tools,
    Words,
}

#[derive(Debug)]
pub(super) struct Test {
    provider: Provider,
    asks: Asks,
    call: String,
    reader: Reader,
    /// What was wrong with the first request: that is what the lifter is told.
    first: Option<AgentFault>,
}

impl Test {
    pub(super) fn is(&self, call: &str) -> bool {
        self.call == call
    }
}

fn result(result: AgentTestResult) -> AgentTest {
    AgentTest { call: None, result: Some(result) }
}

impl Core {
    pub(crate) fn test_agent(&mut self) -> Result<AgentTest, Failure> {
        self.assistant.test = None;
        Ok(match self.store.agent_provider()? {
            Some(provider) => self.ask_test(provider, Asks::ToolsAndUsage, None),
            None => result(AgentTestResult::Failed(fault(AgentFaultKind::NoSetup, None))),
        })
    }

    fn ask_test(&mut self, provider: Provider, asks: Asks, first: Option<AgentFault>) -> AgentTest {
        let call = AgentCall {
            id: self.assistant.next_call(),
            url: provider.endpoint(),
            body: request::test(&provider, asks != Asks::Words, asks == Asks::ToolsAndUsage),
            wait_ms: 0,
        };
        let reader = Reader::default();
        self.assistant.test = Some(Test { provider, asks, call: call.id.clone(), reader, first });
        AgentTest { call: Some(call), result: None }
    }

    pub(super) fn test_piece(&mut self, text: &str) -> Result<AgentTest, Failure> {
        let Some(test) = &mut self.assistant.test else {
            return Ok(AgentTest { call: None, result: None });
        };
        match test.reader.push(text) {
            Ok(()) => Ok(AgentTest { call: None, result: None }),
            Err(why) => self.test_failed(broken(why)),
        }
    }

    pub(super) fn test_ended(&mut self, end: AgentEnd) -> Result<AgentTest, Failure> {
        let Some(test) = self.assistant.test.take() else {
            return Ok(AgentTest { call: None, result: None });
        };
        let Test { provider, asks, reader, first, .. } = test;
        match end {
            AgentEnd::Done => {
                let streams = reader.streams();
                match reader.finish() {
                    Ok(Answer { end: End::Cut, .. }) => {
                        self.test_failed(fault(AgentFaultKind::Cut, None))
                    }
                    Ok(answer) => {
                        let tools = asks != Asks::Words
                            && answer.calls.iter().any(|call| call.tool == request::PING);
                        let usage = asks == Asks::ToolsAndUsage && answer.usage.is_some();
                        let at = self.now_ms();
                        self.saw(&provider, Seen { at, tools, streams, usage })?;
                        self.note(&json!({ "what": "test", "tools": tools, "streams": streams }))?;
                        Ok(result(if tools {
                            AgentTestResult::Tools
                        } else {
                            AgentTestResult::ChatOnly
                        }))
                    }
                    Err(why) => self.test_failed(broken(why)),
                }
            }
            AgentEnd::Refused { status, body } => {
                let why = first.unwrap_or_else(|| refused(status, &body));
                let less = match asks {
                    // Some say "not found" when no model with this name has tools.
                    _ if !matches!(status, 400 | 404 | 405 | 415 | 422 | 501) => None,
                    Asks::ToolsAndUsage => Some(Asks::Tools),
                    Asks::Tools => Some(Asks::Words),
                    Asks::Words => None,
                };
                match less {
                    Some(less) => Ok(self.ask_test(provider, less, Some(why))),
                    None => self.test_failed(why),
                }
            }
            AgentEnd::Unreachable => self.test_failed(fault(AgentFaultKind::Unreachable, None)),
            AgentEnd::TimedOut => self.test_failed(fault(AgentFaultKind::TimedOut, None)),
            AgentEnd::NoKey => self.test_failed(fault(AgentFaultKind::NoKey, None)),
        }
    }

    fn test_failed(&mut self, why: AgentFault) -> Result<AgentTest, Failure> {
        self.assistant.test = None;
        self.note(&json!({ "what": "test failed", "why": format!("{:?}", why.kind) }))?;
        Ok(result(AgentTestResult::Failed(why)))
    }
}
