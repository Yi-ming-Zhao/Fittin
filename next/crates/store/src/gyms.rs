//! The gyms the lifter described.

use std::sync::Arc;

use fittin_core::Gym;
use rusqlite::params;

use crate::{Result, Store};

/// A gym as it is stored.
#[derive(Debug, Clone, PartialEq)]
pub struct StoredGym {
    pub id: String,
    pub gym: Arc<Gym>,
    pub deleted: bool,
}

impl Store {
    /// Saves a gym, over the one with the same id. One that was deleted is there again.
    pub fn save_gym(&mut self, id: &str, gym: &Gym, now_ms: i64) -> Result<()> {
        self.conn.execute(
            "INSERT INTO gyms (id, doc, updated_at_ms) VALUES (?1, ?2, ?3)
             ON CONFLICT (id) DO UPDATE SET doc = excluded.doc, deleted = 0,
                                             updated_at_ms = excluded.updated_at_ms",
            params![id, serde_json::to_string(gym)?, now_ms],
        )?;
        self.known.forget_gyms();
        Ok(())
    }

    /// `false` when there is no such gym, or it was deleted before.
    pub fn delete_gym(&mut self, id: &str, now_ms: i64) -> Result<bool> {
        let deleted = self.conn.execute(
            "UPDATE gyms SET deleted = 1, updated_at_ms = ?2 WHERE id = ?1 AND deleted = 0",
            params![id, now_ms],
        )? == 1;
        self.known.forget_gyms();
        Ok(deleted)
    }

    /// Reads all gyms, also the deleted ones, by id. See [`Store::gyms`].
    pub(crate) fn read_gyms(&self) -> Result<Vec<StoredGym>> {
        let mut select = self.conn.prepare("SELECT id, doc, deleted FROM gyms ORDER BY id")?;
        let rows = select.query_map([], |r| {
            Ok((r.get::<_, String>(0)?, r.get::<_, String>(1)?, r.get::<_, bool>(2)?))
        })?;
        let mut gyms = Vec::new();
        for row in rows {
            let (id, doc, deleted) = row?;
            gyms.push(StoredGym { id, gym: Arc::new(serde_json::from_str(&doc)?), deleted });
        }
        Ok(gyms)
    }
}
