//! All of the lifter's data at once: written out for another program, or deleted.

use rusqlite::Connection;
use rusqlite::types::ValueRef;
use serde_json::{Map, Value};

use crate::{Result, Store};

/// The plans that come with the app. They are written again at every update, and are not
/// the lifter's data.
const BUILT_IN: &str = "plan_templates";

/// Every table there is.
pub(crate) fn tables(conn: &Connection) -> Result<Vec<String>> {
    let mut select = conn.prepare(
        "SELECT name FROM sqlite_schema WHERE type = 'table' AND name NOT LIKE 'sqlite_%'
         ORDER BY name",
    )?;
    let names = select.query_map([], |r| r.get(0))?;
    Ok(names.collect::<rusqlite::Result<_>>()?)
}

/// Whether a table is about this device, not about the lifter's training. Such a table is in
/// no file, and no file changes it:
/// * its account (`sync_`);
/// * the photos and the videos of sets, which are files of the app and could not be in a file
///   of text;
/// * the private check-ins;
/// * the service the assistant uses, whose key is in the safe of this device, and its log.
pub(crate) fn of_this_device(table: &str) -> bool {
    table.starts_with("sync_")
        || ["photos", "set_clips", "check_ins", "agent_settings", "agent_events"].contains(&table)
}

/// Whether a table has what the lifter chose, by a name: `settings`, and what is like it.
pub(crate) fn is_settings(conn: &Connection, table: &str) -> Result<bool> {
    let sql = "SELECT EXISTS (SELECT 1 FROM pragma_table_info(?1) WHERE name = 'key')";
    Ok(conn.query_row(sql, [table], |r| r.get(0))?)
}

impl Store {
    /// Every row of every table by the name of the table, whatever tables there are: what
    /// is added to the app later is never forgotten here. Stored documents are part of the
    /// answer, not text inside it. The plans that come with the app are left out, and what is
    /// about this device only.
    pub fn everything(&self) -> Result<Map<String, Value>> {
        let mut all = Map::new();
        for table in tables(&self.conn)?.into_iter().filter(|table| !of_this_device(table)) {
            let own = if table == BUILT_IN { " WHERE built_in = 0" } else { "" };
            let mut select =
                self.conn.prepare(&format!("SELECT * FROM \"{table}\"{own} ORDER BY rowid"))?;
            let columns: Vec<String> = select.column_names().map(str::to_string).collect();
            let mut found = select.query([])?;
            let mut rows = Vec::new();
            while let Some(row) = found.next()? {
                let mut fields = Map::new();
                for (at, column) in columns.iter().enumerate() {
                    fields.insert(column.clone(), value(row.get_ref(at)?));
                }
                rows.push(Value::Object(fields));
            }
            all.insert(table, Value::Array(rows));
        }
        Ok(all)
    }

    /// Whether there is nothing yet but settings and the plans of the app.
    pub fn is_empty(&self) -> Result<bool> {
        for table in tables(&self.conn)?.into_iter().filter(|table| !of_this_device(table)) {
            if is_settings(&self.conn, &table)? {
                continue;
            }
            let own = if table == BUILT_IN { " WHERE built_in = 0" } else { "" };
            let sql = format!("SELECT EXISTS (SELECT 1 FROM \"{table}\"{own})");
            if self.conn.query_row(&sql, [], |r| r.get(0))? {
                return Ok(false);
            }
        }
        Ok(true)
    }

    /// Deletes every row of every table. The file is written again without them, so that
    /// nothing of them is left in it.
    pub fn erase(&mut self) -> Result<()> {
        let tables = tables(&self.conn)?;
        self.known.forget_all();
        let tx = self.conn.transaction()?;
        // The tables refer to each other; at the end all are empty.
        tx.pragma_update(None, "defer_foreign_keys", "ON")?;
        for table in tables {
            tx.execute(&format!("DELETE FROM \"{table}\""), [])?;
        }
        tx.commit()?;
        // The data is gone for the app already. This only cleans up, and may fail when
        // something else has the file open.
        let _ = self.conn.execute_batch("VACUUM; PRAGMA wal_checkpoint(TRUNCATE);");
        Ok(())
    }
}

fn value(field: ValueRef<'_>) -> Value {
    match field {
        ValueRef::Null => Value::Null,
        ValueRef::Integer(number) => number.into(),
        ValueRef::Real(number) => number.into(),
        ValueRef::Text(text) => {
            let text = String::from_utf8_lossy(text);
            let document = text.starts_with(['{', '[']);
            let parsed = if document { serde_json::from_str(&text).ok() } else { None };
            parsed.unwrap_or_else(|| Value::String(text.into_owned()))
        }
        ValueRef::Blob(bytes) => Value::String(bytes.iter().map(|b| format!("{b:02x}")).collect()),
    }
}
