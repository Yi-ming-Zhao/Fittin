//! Tables of documents that look alike (migration 5): an id, a time for lists, the document.

use rusqlite::{Connection, OptionalExtension, params};
use serde::Serialize;
use serde::de::DeserializeOwned;

use crate::Result;

/// A document and whether it was deleted.
#[derive(Debug, Clone, PartialEq)]
pub struct Kept<T> {
    pub doc: T,
    pub deleted: bool,
}

/// Saves a document over the one with the same id. One that was deleted is there again.
pub(crate) fn save<T: Serialize>(
    conn: &Connection,
    table: &str,
    (id, at_ms): (&str, i64),
    doc: &T,
    now_ms: i64,
) -> Result<()> {
    conn.execute(
        &format!(
            "INSERT INTO {table} (id, at_ms, doc, updated_at_ms) VALUES (?1, ?2, ?3, ?4)
             ON CONFLICT (id) DO UPDATE SET at_ms = excluded.at_ms, doc = excluded.doc,
                                             updated_at_ms = excluded.updated_at_ms, deleted = 0"
        ),
        params![id, at_ms, serde_json::to_string(doc)?, now_ms],
    )?;
    Ok(())
}

/// Deletes a document, or takes that back. `false` when nothing changed.
pub(crate) fn set_deleted(
    conn: &Connection,
    table: &str,
    id: &str,
    deleted: bool,
    now_ms: i64,
) -> Result<bool> {
    let changed = conn.execute(
        &format!(
            "UPDATE {table} SET deleted = ?2, updated_at_ms = ?3 WHERE id = ?1 AND deleted <> ?2"
        ),
        params![id, deleted, now_ms],
    )?;
    Ok(changed == 1)
}

pub(crate) fn find<T: DeserializeOwned>(
    conn: &Connection,
    table: &str,
    id: &str,
) -> Result<Option<Kept<T>>> {
    let row = conn
        .query_row(&format!("SELECT doc, deleted FROM {table} WHERE id = ?1"), [id], |r| {
            Ok((r.get::<_, String>(0)?, r.get::<_, bool>(1)?))
        })
        .optional()?;
    row.map(|(doc, deleted)| Ok(Kept { doc: serde_json::from_str(&doc)?, deleted })).transpose()
}

/// All of them, newest first, also the deleted ones.
pub(crate) fn all<T: DeserializeOwned>(conn: &Connection, table: &str) -> Result<Vec<Kept<T>>> {
    let mut select =
        conn.prepare(&format!("SELECT doc, deleted FROM {table} ORDER BY at_ms DESC, id DESC"))?;
    let rows = select.query_map([], |r| Ok((r.get::<_, String>(0)?, r.get::<_, bool>(1)?)))?;
    let mut documents = Vec::new();
    for row in rows {
        let (doc, deleted) = row?;
        documents.push(Kept { doc: serde_json::from_str(&doc)?, deleted });
    }
    Ok(documents)
}

/// Those that are not deleted, newest first.
pub(crate) fn there<T: DeserializeOwned>(conn: &Connection, table: &str) -> Result<Vec<T>> {
    let all = all(conn, table)?.into_iter();
    Ok(all.filter(|kept| !kept.deleted).map(|kept| kept.doc).collect())
}
