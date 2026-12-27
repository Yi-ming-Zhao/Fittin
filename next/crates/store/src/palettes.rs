//! The palettes the lifter made.

use fittin_look::Palette;
use rusqlite::params;

use crate::{Result, Store};

impl Store {
    /// Saves a palette, over the one with the same id. It keeps its place in the list.
    pub fn save_palette(&mut self, palette: &Palette, now_ms: i64) -> Result<()> {
        self.conn.execute(
            "INSERT INTO palettes (id, doc, created_at_ms, updated_at_ms) VALUES (?1, ?2, ?3, ?3)
             ON CONFLICT (id) DO UPDATE SET doc = excluded.doc, deleted = 0,
                                             updated_at_ms = excluded.updated_at_ms",
            params![palette.id, serde_json::to_string(palette)?, now_ms],
        )?;
        Ok(())
    }

    /// `false` when there is no such palette, or it was deleted before.
    pub fn delete_palette(&mut self, id: &str, now_ms: i64) -> Result<bool> {
        let deleted = self.conn.execute(
            "UPDATE palettes SET deleted = 1, updated_at_ms = ?2 WHERE id = ?1 AND deleted = 0",
            params![id, now_ms],
        )?;
        Ok(deleted == 1)
    }

    /// In the order they were made.
    pub fn palettes(&self) -> Result<Vec<Palette>> {
        let mut select = self.conn.prepare_cached(
            "SELECT doc FROM palettes WHERE deleted = 0 ORDER BY created_at_ms, id",
        )?;
        let docs = select.query_map([], |r| r.get::<_, String>(0))?;
        docs.map(|doc| Ok(serde_json::from_str(&doc?)?)).collect()
    }
}
