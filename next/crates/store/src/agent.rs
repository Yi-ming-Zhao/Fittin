//! The assistant: the service that is connected, conversations, proposals, preferences and
//! what is kept for finding faults. All of it stays on this device.

use fittin_agent::proposal::{Proposal, State};
use fittin_agent::{Message, Provider};
use rusqlite::{OptionalExtension, Row, params};
use serde_json::Value;

use crate::{Result, Store};

/// How many events are kept for finding faults.
pub const MOST_EVENTS: u32 = 200;

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Conversation {
    pub id: String,
    pub title: String,
    pub created_at_ms: i64,
    /// Of its last message.
    pub updated_at_ms: i64,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Preference {
    pub id: String,
    pub text: String,
    pub at_ms: i64,
}

const PROVIDER: &str = "provider";
const PROPOSAL: &str = "id, conversation_id, at_ms, state, decided_at_ms, doc";

type ProposalRow = (String, String, i64, String, Option<i64>, String);

fn proposal_row(r: &Row<'_>) -> rusqlite::Result<ProposalRow> {
    Ok((r.get(0)?, r.get(1)?, r.get(2)?, r.get(3)?, r.get(4)?, r.get(5)?))
}

fn proposal((id, conversation, at, state, decided_at, doc): ProposalRow) -> Result<Proposal> {
    let state = serde_json::from_value(Value::String(state))?;
    Ok(Proposal { id, conversation, at, state, decided_at, doc: serde_json::from_str(&doc)? })
}

fn state_text(state: State) -> Result<String> {
    Ok(serde_json::from_value(serde_json::to_value(state)?)?)
}

fn conversation(r: &Row<'_>) -> rusqlite::Result<Conversation> {
    Ok(Conversation {
        id: r.get(0)?,
        title: r.get(1)?,
        created_at_ms: r.get(2)?,
        updated_at_ms: r.get(3)?,
    })
}

impl Store {
    /// The service the lifter connected. Its key is not here.
    pub fn agent_provider(&self) -> Result<Option<Provider>> {
        let doc = self.agent_setting(PROVIDER)?;
        Ok(doc.map(|doc| serde_json::from_str(&doc)).transpose()?)
    }

    pub fn set_agent_provider(&mut self, provider: Option<&Provider>) -> Result<()> {
        let doc = provider.map(serde_json::to_string).transpose()?;
        self.set_agent_setting(PROVIDER, doc.as_deref())
    }

    pub fn agent_setting(&self, key: &str) -> Result<Option<String>> {
        let mut select =
            self.conn.prepare_cached("SELECT value FROM agent_settings WHERE key = ?1")?;
        Ok(select.query_row([key], |r| r.get(0)).optional()?)
    }

    /// `None` takes it away.
    pub fn set_agent_setting(&mut self, key: &str, value: Option<&str>) -> Result<()> {
        match value {
            Some(value) => self.conn.execute(
                "INSERT INTO agent_settings (key, value) VALUES (?1, ?2)
                 ON CONFLICT (key) DO UPDATE SET value = excluded.value",
                [key, value],
            )?,
            None => self.conn.execute("DELETE FROM agent_settings WHERE key = ?1", [key])?,
        };
        Ok(())
    }

    /// Those with the newest message first, `limit` of them, before the time `before_ms`.
    pub fn agent_conversations(
        &self,
        before_ms: Option<i64>,
        limit: u32,
    ) -> Result<Vec<Conversation>> {
        let mut select = self.conn.prepare_cached(
            "SELECT id, title, created_at_ms, updated_at_ms FROM agent_conversations
             WHERE ?1 IS NULL OR updated_at_ms < ?1
             ORDER BY updated_at_ms DESC, id DESC LIMIT ?2",
        )?;
        let rows = select.query_map(params![before_ms, limit], conversation)?;
        Ok(rows.collect::<rusqlite::Result<_>>()?)
    }

    pub fn agent_conversation(&self, id: &str) -> Result<Option<Conversation>> {
        let mut select = self.conn.prepare_cached(
            "SELECT id, title, created_at_ms, updated_at_ms FROM agent_conversations WHERE id = ?1",
        )?;
        Ok(select.query_row([id], conversation).optional()?)
    }

    /// Every message, the oldest first.
    pub fn agent_messages(&self, conversation: &str) -> Result<Vec<Message>> {
        let mut select = self.conn.prepare_cached(
            "SELECT doc FROM agent_messages WHERE conversation_id = ?1 ORDER BY position",
        )?;
        let rows = select.query_map([conversation], |r| r.get::<_, String>(0))?;
        let mut messages = Vec::new();
        for doc in rows {
            messages.push(serde_json::from_str(&doc?)?);
        }
        Ok(messages)
    }

    /// Adds messages at the end of a conversation, which is made with `title` when it is
    /// new. All of them or none.
    pub fn add_agent_messages(
        &mut self,
        conversation: &str,
        title: &str,
        messages: &[Message],
    ) -> Result<()> {
        let Some(last) = messages.last() else { return Ok(()) };
        let tx = self.conn.transaction()?;
        tx.execute(
            "INSERT INTO agent_conversations (id, title, created_at_ms, updated_at_ms)
             VALUES (?1, ?2, ?3, ?3)
             ON CONFLICT (id) DO UPDATE SET updated_at_ms = excluded.updated_at_ms",
            params![conversation, title, last.at],
        )?;
        for message in messages {
            tx.execute(
                "INSERT INTO agent_messages (conversation_id, position, doc)
                 SELECT ?1, ifnull(max(position) + 1, 0), ?2 FROM agent_messages
                 WHERE conversation_id = ?1",
                params![conversation, serde_json::to_string(message)?],
            )?;
        }
        tx.commit()?;
        Ok(())
    }

    /// Deletes a conversation with its messages. What was changed from it stays in the list
    /// of changes, where it can be undone; what still waits for an answer goes too.
    pub fn delete_agent_conversation(&mut self, id: &str) -> Result<bool> {
        let tx = self.conn.transaction()?;
        tx.execute(
            "DELETE FROM agent_proposals WHERE conversation_id = ?1 AND state = 'waiting'",
            [id],
        )?;
        let deleted = tx.execute("DELETE FROM agent_conversations WHERE id = ?1", [id])? == 1;
        tx.commit()?;
        Ok(deleted)
    }

    pub fn agent_proposal(&self, id: &str) -> Result<Option<Proposal>> {
        let sql = format!("SELECT {PROPOSAL} FROM agent_proposals WHERE id = ?1");
        let row = self.conn.prepare_cached(&sql)?.query_row([id], proposal_row).optional()?;
        row.map(proposal).transpose()
    }

    /// The changes that were made, the newest first, also those taken back.
    pub fn agent_changes(&self) -> Result<Vec<Proposal>> {
        let sql = format!(
            "SELECT {PROPOSAL} FROM agent_proposals WHERE state IN ('confirmed', 'undone')
             ORDER BY at_ms DESC, id DESC"
        );
        let mut select = self.conn.prepare_cached(&sql)?;
        let rows = select.query_map([], proposal_row)?;
        rows.map(|row| proposal(row?)).collect()
    }

    /// Saves a proposal, over the one with the same id.
    pub fn save_agent_proposal(&mut self, proposal: &Proposal) -> Result<()> {
        self.conn.execute(
            "INSERT INTO agent_proposals (id, conversation_id, at_ms, state, decided_at_ms, doc)
             VALUES (?1, ?2, ?3, ?4, ?5, ?6)
             ON CONFLICT (id) DO UPDATE SET state = excluded.state, doc = excluded.doc,
                                             decided_at_ms = excluded.decided_at_ms",
            params![
                proposal.id,
                proposal.conversation,
                proposal.at,
                state_text(proposal.state)?,
                proposal.decided_at,
                proposal.doc.to_string(),
            ],
        )?;
        Ok(())
    }

    /// What the lifter wants the assistant to know, the oldest first.
    pub fn agent_preferences(&self) -> Result<Vec<Preference>> {
        let mut select = self
            .conn
            .prepare_cached("SELECT id, text, at_ms FROM agent_preferences ORDER BY at_ms, id")?;
        let rows = select.query_map([], |r| {
            Ok(Preference { id: r.get(0)?, text: r.get(1)?, at_ms: r.get(2)? })
        })?;
        Ok(rows.collect::<rusqlite::Result<_>>()?)
    }

    /// Saves a preference. One that is there keeps its place in the list.
    pub fn save_agent_preference(&mut self, id: &str, text: &str, now_ms: i64) -> Result<()> {
        self.conn.execute(
            "INSERT INTO agent_preferences (id, text, at_ms) VALUES (?1, ?2, ?3)
             ON CONFLICT (id) DO UPDATE SET text = excluded.text",
            params![id, text, now_ms],
        )?;
        Ok(())
    }

    /// Deletes one, or with `None` all.
    pub fn delete_agent_preferences(&mut self, id: Option<&str>) -> Result<()> {
        self.conn
            .execute("DELETE FROM agent_preferences WHERE ?1 IS NULL OR id = ?1", params![id])?;
        Ok(())
    }

    /// Notes what happened, for finding faults: never what was said, a number of the
    /// lifter or a key. Only the newest [`MOST_EVENTS`] are kept.
    pub fn add_agent_event(&mut self, at_ms: i64, event: &Value) -> Result<()> {
        let tx = self.conn.transaction()?;
        tx.execute(
            "INSERT INTO agent_events (at_ms, doc) VALUES (?1, ?2)",
            params![at_ms, event.to_string()],
        )?;
        tx.execute(
            "DELETE FROM agent_events WHERE id NOT IN
                 (SELECT id FROM agent_events ORDER BY id DESC LIMIT ?1)",
            [MOST_EVENTS],
        )?;
        tx.commit()?;
        Ok(())
    }

    /// The oldest first.
    pub fn agent_events(&self) -> Result<Vec<(i64, Value)>> {
        let mut select = self.conn.prepare("SELECT at_ms, doc FROM agent_events ORDER BY id")?;
        let rows = select.query_map([], |r| Ok((r.get::<_, i64>(0)?, r.get::<_, String>(1)?)))?;
        let mut events = Vec::new();
        for row in rows {
            let (at, doc) = row?;
            events.push((at, serde_json::from_str(&doc)?));
        }
        Ok(events)
    }
}
