//! Plan template repository.

use std::collections::BTreeSet;

use fittin_plan::PlanTemplate;
use rusqlite::{OptionalExtension, params};

use crate::{Result, Store};

impl Store {
    /// Inserts or replaces a template.
    pub fn save_template(
        &self,
        template: &PlanTemplate,
        built_in: bool,
        now_ms: i64,
    ) -> Result<()> {
        self.conn.execute(
            "INSERT INTO plan_templates (id, name, engine_family, built_in, doc, updated_at_ms)
             VALUES (?1, ?2, ?3, ?4, ?5, ?6)
             ON CONFLICT(id) DO UPDATE SET name = ?2, engine_family = ?3, built_in = ?4,
                 doc = ?5, updated_at_ms = ?6, deleted = 0",
            params![
                template.id,
                template.name,
                template.engine_family.as_wire(),
                built_in,
                serde_json::to_string(template)?,
                now_ms
            ],
        )?;
        Ok(())
    }

    pub fn template(&self, id: &str) -> Result<Option<PlanTemplate>> {
        let doc: Option<String> = self
            .conn
            .query_row("SELECT doc FROM plan_templates WHERE id = ?1 AND deleted = 0", [id], |r| {
                r.get(0)
            })
            .optional()?;
        Ok(doc.map(|d| serde_json::from_str(&d)).transpose()?)
    }

    /// `(id, name)` of every template, built-in first, then by name.
    pub fn template_names(&self) -> Result<Vec<(String, String)>> {
        let mut stmt = self.conn.prepare_cached(
            "SELECT id, name FROM plan_templates WHERE deleted = 0
             ORDER BY built_in DESC, name COLLATE NOCASE, id",
        )?;
        let rows = stmt.query_map([], |r| Ok((r.get(0)?, r.get(1)?)))?;
        Ok(rows.collect::<rusqlite::Result<_>>()?)
    }

    /// The ids of the templates that come with the app.
    pub fn built_in_templates(&self) -> Result<BTreeSet<String>> {
        let mut stmt = self
            .conn
            .prepare_cached("SELECT id FROM plan_templates WHERE deleted = 0 AND built_in = 1")?;
        let rows = stmt.query_map([], |r| r.get(0))?;
        Ok(rows.collect::<rusqlite::Result<_>>()?)
    }

    /// Marks a template deleted (kept as a tombstone for sync).
    pub fn delete_template(&self, id: &str, now_ms: i64) -> Result<bool> {
        let n = self.conn.execute(
            "UPDATE plan_templates SET deleted = 1, updated_at_ms = ?2 WHERE id = ?1 AND deleted = 0",
            params![id, now_ms],
        )?;
        Ok(n == 1)
    }
}
