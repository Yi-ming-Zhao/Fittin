//! Preferences the athlete has chosen, as text by key. The caller owns what a value means.

use rusqlite::OptionalExtension;

use crate::{Result, Store};

impl Store {
    /// The stored value, or `None` when the athlete never chose one.
    pub fn setting(&self, key: &str) -> Result<Option<String>> {
        Ok(self
            .conn
            .query_row("SELECT value FROM settings WHERE key = ?1", [key], |r| r.get(0))
            .optional()?)
    }

    /// When the value was last set, in milliseconds since 1970.
    pub fn setting_changed_at(&self, key: &str) -> Result<Option<i64>> {
        Ok(self
            .conn
            .query_row("SELECT updated_at_ms FROM settings WHERE key = ?1", [key], |r| r.get(0))
            .optional()?)
    }

    pub fn set_setting(&mut self, key: &str, value: &str, now_ms: i64) -> Result<()> {
        self.conn.execute(
            "INSERT INTO settings (key, value, updated_at_ms) VALUES (?1, ?2, ?3)
             ON CONFLICT (key) DO UPDATE SET value = excluded.value,
                                             updated_at_ms = excluded.updated_at_ms",
            rusqlite::params![key, value, now_ms],
        )?;
        Ok(())
    }

    /// The keys that start with `prefix`, with their values and when they were set, the last
    /// one first.
    pub fn settings_under(&self, prefix: &str) -> Result<Vec<(String, String, i64)>> {
        let mut found = self.conn.prepare_cached(
            "SELECT key, value, updated_at_ms FROM settings WHERE substr(key, 1, length(?1)) = ?1
             ORDER BY updated_at_ms DESC, key",
        )?;
        let rows = found.query_map([prefix], |r| Ok((r.get(0)?, r.get(1)?, r.get(2)?)))?;
        Ok(rows.collect::<rusqlite::Result<_>>()?)
    }

    pub fn remove_setting(&mut self, key: &str) -> Result<()> {
        self.conn.execute("DELETE FROM settings WHERE key = ?1", [key])?;
        Ok(())
    }
}
