//! A change the model proposed, and what became of it.

use serde::{Deserialize, Serialize};
use serde_json::Value;

#[derive(Debug, Clone, PartialEq)]
pub struct Proposal {
    pub id: String,
    pub conversation: String,
    /// Milliseconds since 1970.
    pub at: i64,
    pub state: State,
    /// When the lifter decided, or took it back.
    pub decided_at: Option<i64>,
    /// What is to change and how it is undone. `fittin-api` writes and reads it.
    pub doc: Value,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
#[serde(rename_all = "snake_case")]
pub enum State {
    /// Nothing has changed: the lifter was not asked yet, or has not answered.
    Waiting,
    Confirmed,
    Rejected,
    /// The data it was made from changed before the lifter answered. Nothing was done.
    Outdated,
    /// Confirmed, and taken back later.
    Undone,
}
