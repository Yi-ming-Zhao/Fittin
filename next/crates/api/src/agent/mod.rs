//! The assistant: what the lifter asks goes to the model of their own choice, and what the
//! model asks for is answered from the training data.
//!
//! * [`talk`]: a question from its first word to its answer.
//! * [`reads`]: the tools that read, as JSON for the model.
//! * [`changes`]: the tools that propose, and making and undoing what was confirmed.
//! * [`plans`] and [`own`]: the longer ones of them, for programs, exercises and palettes.
//! * [`body`]: what it reads and proposes about the body, and the volume of each muscle.
//! * [`show`]: a conversation as the app shows it.
//! * [`test`]: whether a connection works.
//!
//! Three promises are kept here and nowhere else: the key is never seen by the core,
//! nothing changes without [`Request::DecideProposal`](crate::wire::Request::DecideProposal),
//! and every change that was confirmed can be taken back.

mod body;
mod changes;
mod dates;
mod own;
mod plans;
mod reads;
mod show;
mod talk;
mod test;

use fittin_agent::provider::Wrong;
use fittin_agent::{Provider, Seen};
use fittin_store::StoreError;
use serde_json::{Value, json};

use crate::convert::{bad, ms};
use crate::wire::{
    AgentEnd, AgentPreference, AgentSetup, AgentSetupProblem, AgentTested, AgentView, ChatCard,
    Failure, Response,
};
use crate::{Core, VERSION};

/// The most preferences that are kept, as in 1.6, and the most characters of one.
const MOST_PREFERENCES: usize = 50;
const MOST_OF_PREFERENCE: usize = 200;
/// The setting that says whether the assistant is told the preferences: on until the lifter
/// turns it off.
const REMEMBERS: &str = "remembers";
const MAX_ID: usize = 120;

/// What is going on right now. It is not stored: after a restart the conversation says how
/// far it came.
#[derive(Debug, Default)]
pub(crate) struct Assistant {
    /// How many calls were made. Ids of calls are never used twice, so a piece of a call
    /// that was given up is recognized.
    calls: u32,
    run: Option<talk::Run>,
    test: Option<test::Test>,
}

impl Assistant {
    fn next_call(&mut self) -> String {
        self.calls += 1;
        format!("call-{}", self.calls)
    }
}

/// Why something the model asked for was not done.
#[derive(Debug, PartialEq)]
enum No {
    /// The model is told, and can ask for something else.
    Said(String),
    /// The core itself failed: the lifter is told.
    Failed(Failure),
}

impl From<Failure> for No {
    fn from(failure: Failure) -> Self {
        match failure {
            Failure::BadRequest { detail } => Self::Said(detail),
            failure => Self::Failed(failure),
        }
    }
}

impl From<StoreError> for No {
    fn from(error: StoreError) -> Self {
        Self::Failed(error.into())
    }
}

fn no<T>(words: impl Into<String>) -> Result<T, No> {
    Err(No::Said(words.into()))
}

/// An id the app made.
fn app_id(id: &str) -> Result<(), Failure> {
    if id.trim().is_empty() || id.len() > MAX_ID {
        return Err(bad(format!("{id:?} is not an id")));
    }
    Ok(())
}

impl Core {
    pub(crate) fn agent(&self) -> Result<AgentView, Failure> {
        let setup = self.store.agent_provider()?.map(|provider| AgentSetup {
            host: provider.host().to_string(),
            base_url: provider.base_url,
            model: provider.model,
            context_tokens: provider.context_tokens,
            tested: provider.seen.map(|seen| AgentTested { at: ms(seen.at), tools: seen.tools }),
        });
        let preferences = self.store.agent_preferences()?.into_iter();
        Ok(AgentView {
            setup,
            last_chat: self.store.agent_conversations(None, 1)?.pop().map(|chat| chat.id),
            remembers: self.agent_remembers()?,
            preferences: preferences
                .map(|one| AgentPreference { id: one.id, text: one.text, at: ms(one.at_ms) })
                .collect(),
            most_preferences: MOST_PREFERENCES as u32,
        })
    }

    pub(crate) fn save_agent_setup(
        &mut self,
        base_url: &str,
        model: &str,
        context_tokens: u32,
    ) -> Result<Response, Failure> {
        let provider = match Provider::read(base_url, model, context_tokens) {
            Ok(provider) => provider,
            Err(wrong) => {
                return Ok(Response::AgentSetupProblems(wrong.into_iter().map(problem).collect()));
            }
        };
        let before = self.store.agent_provider()?;
        // How much it may read at once changes nothing about the connection.
        let seen = before.filter(|before| {
            (&before.base_url, &before.model) == (&provider.base_url, &provider.model)
        });
        let provider = Provider { seen: seen.and_then(|before| before.seen), ..provider };
        self.store.set_agent_provider(Some(&provider))?;
        Ok(Response::Agent(self.agent()?))
    }

    pub(crate) fn clear_agent_setup(&mut self) -> Result<AgentView, Failure> {
        self.assistant.run = None;
        self.assistant.test = None;
        self.store.set_agent_provider(None)?;
        self.agent()
    }

    /// Notes what a test showed, when the connection is still the one that was tested.
    fn saw(&mut self, tested: &Provider, seen: Seen) -> Result<(), Failure> {
        let provider = self
            .store
            .agent_provider()?
            .filter(|now| (&now.base_url, &now.model) == (&tested.base_url, &tested.model));
        if let Some(provider) = provider {
            self.store.set_agent_provider(Some(&Provider { seen: Some(seen), ..provider }))?;
        }
        Ok(())
    }

    fn agent_remembers(&self) -> Result<bool, Failure> {
        Ok(self.store.agent_setting(REMEMBERS)?.as_deref() != Some("no"))
    }

    pub(crate) fn set_agent_remembers(&mut self, on: bool) -> Result<AgentView, Failure> {
        self.store.set_agent_setting(REMEMBERS, (!on).then_some("no"))?;
        self.agent()
    }

    pub(crate) fn save_agent_preference(
        &mut self,
        id: &str,
        text: &str,
    ) -> Result<AgentView, Failure> {
        app_id(id)?;
        let text = text.split_whitespace().collect::<Vec<_>>().join(" ");
        if text.is_empty() || text.chars().count() > MOST_OF_PREFERENCE {
            return Err(bad(format!("a preference is 1 to {MOST_OF_PREFERENCE} characters long")));
        }
        let kept = self.store.agent_preferences()?;
        if kept.len() >= MOST_PREFERENCES && kept.iter().all(|one| one.id != id) {
            return Err(bad(format!("there are {MOST_PREFERENCES} preferences already")));
        }
        let now = self.now_ms();
        self.store.save_agent_preference(id, &text, now)?;
        self.agent()
    }

    pub(crate) fn delete_agent_preference(
        &mut self,
        id: Option<&str>,
    ) -> Result<AgentView, Failure> {
        self.store.delete_agent_preferences(id)?;
        self.agent()
    }

    pub(crate) fn agent_piece(&mut self, call: &str, text: &str) -> Result<Response, Failure> {
        if self.assistant.test.as_ref().is_some_and(|test| test.is(call)) {
            return Ok(Response::AgentTest(self.test_piece(text)?));
        }
        Ok(Response::ChatTurn(self.chat_piece(call, text)?))
    }

    pub(crate) fn agent_ended(&mut self, call: &str, end: AgentEnd) -> Result<Response, Failure> {
        if self.assistant.test.as_ref().is_some_and(|test| test.is(call)) {
            return Ok(Response::AgentTest(self.test_ended(end)?));
        }
        Ok(Response::ChatTurn(self.chat_ended(call, end)?))
    }

    pub(crate) fn chats(&self, before: Option<f64>, limit: u32) -> Result<Vec<ChatCard>, Failure> {
        let before = before.map(crate::convert::core_ms).transpose()?;
        let chats = self.store.agent_conversations(before, limit.min(100))?;
        Ok(chats.into_iter().map(show::card).collect())
    }

    pub(crate) fn delete_chat(&mut self, id: &str) -> Result<AgentView, Failure> {
        if self.assistant.run.as_ref().is_some_and(|run| run.is_in(id)) {
            self.assistant.run = None;
        }
        self.store.delete_agent_conversation(id)?;
        self.agent()
    }

    /// Notes something for finding faults. What is noted has no words of the lifter or the
    /// model, no number of the training, no address and no key.
    fn note(&mut self, event: &Value) -> Result<(), Failure> {
        let now = self.now_ms();
        self.store.add_agent_event(now, event)?;
        Ok(())
    }

    pub(crate) fn agent_diagnostics(&self) -> Result<String, Failure> {
        let provider = self.store.agent_provider()?;
        let events = self.store.agent_events()?.into_iter().map(|(at, event)| {
            let mut noted = json!({ "at": dates::utc(at) });
            if let (Some(noted), Value::Object(event)) = (noted.as_object_mut(), event) {
                noted.extend(event);
            }
            noted
        });
        let report = json!({
            "app": VERSION,
            "context_tokens": provider.as_ref().map(|provider| provider.context_tokens),
            "tools": provider.as_ref().and_then(|provider| provider.seen).map(|seen| seen.tools),
            "streams": provider.and_then(|provider| provider.seen).map(|seen| seen.streams),
            "events": events.collect::<Vec<_>>(),
        });
        // A tree of JSON values always turns into text.
        Ok(serde_json::to_string_pretty(&report).unwrap_or_default())
    }
}

fn problem(wrong: Wrong) -> AgentSetupProblem {
    match wrong {
        Wrong::NoAddress => AgentSetupProblem::NoAddress,
        Wrong::Address => AgentSetupProblem::Address,
        Wrong::NotSecure => AgentSetupProblem::NotSecure,
        Wrong::NoModel => AgentSetupProblem::NoModel,
        Wrong::Model => AgentSetupProblem::Model,
        Wrong::Context => AgentSetupProblem::Context,
    }
}
