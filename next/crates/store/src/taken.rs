//! Reading back what [`Store::everything`] wrote: the file becomes a database of its own,
//! at today's schema, and only what could be read as a whole is taken over.
//!
//! * [`Store::of_everything`] makes that database, in memory, without touching this one.
//! * [`Store::replace_with`] puts it in the place of the lifter's data.
//! * [`Store::add_from`] adds what is not here yet. A row with a known id is passed over,
//!   so nothing that is here is ever changed.

use std::collections::{BTreeMap, BTreeSet};

use rusqlite::types::{Value as Field, ValueRef};
use rusqlite::{Connection, OptionalExtension, Transaction, params, params_from_iter};
use serde_json::{Map, Value};

use crate::migrations::{LATEST, migrate_to};
use crate::whole::{is_settings, of_this_device, tables};
use crate::{Result, Store, StoreError};

/// What has ids of its own.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Kind {
    Workouts,
    Runs,
    Programs,
    Exercises,
    Gyms,
    Palettes,
    Measurements,
    Cardio,
}

fn damaged(what: impl ToString) -> StoreError {
    StoreError::Damaged(what.to_string())
}

impl Store {
    /// The data of a file that [`Store::everything`] wrote at `schema`. Fails with
    /// [`StoreError::Damaged`] when it is not whole, and with [`StoreError::NewerSchema`]
    /// when a newer app wrote it.
    pub fn of_everything(schema: i64, data: &Map<String, Value>) -> Result<Self> {
        if schema > LATEST {
            return Err(StoreError::NewerSchema { found: schema, supported: LATEST });
        }
        if schema < 1 {
            return Err(damaged(format!("there is no schema {schema}")));
        }
        let mut conn = Connection::open_in_memory()?;
        conn.pragma_update(None, "foreign_keys", "ON")?;
        migrate_to(&mut conn, schema)?;
        let tx = conn.transaction()?;
        // The tables refer to each other; at the end everything is there.
        tx.pragma_update(None, "defer_foreign_keys", "ON")?;
        let known = tables(&tx)?;
        for (table, rows) in data {
            if of_this_device(table) {
                continue;
            }
            if !known.contains(table) {
                return Err(damaged(format!("there is no table {table}")));
            }
            let types = column_types(&tx, table)?;
            let rows = rows.as_array().ok_or_else(|| damaged(format!("{table} is no list")))?;
            for row in rows {
                let row = row.as_object().ok_or_else(|| damaged(format!("a row of {table}")))?;
                // A command that is held is not in its workout, and only the account can say
                // whether it will be.
                if row.get("held").and_then(Value::as_i64) == Some(1) {
                    continue;
                }
                let mut fields = BTreeMap::new();
                for (column, value) in row {
                    let Some(kind) = types.get(column) else {
                        return Err(damaged(format!("there is no column {table}.{column}")));
                    };
                    fields.insert(column.clone(), field(value, kind).map_err(damaged)?);
                }
                insert(&tx, table, fields, "ABORT").map_err(damaged)?;
            }
        }
        tx.commit().map_err(damaged)?;
        Self::init(conn)
    }

    /// Puts the data of `other` in the place of the lifter's data, all or nothing.
    pub fn replace_with(&mut self, other: &Self) -> Result<()> {
        self.known.forget_all();
        let tx = self.conn.transaction()?;
        tx.pragma_update(None, "defer_foreign_keys", "ON")?;
        for table in tables(&tx)?.iter().filter(|table| !of_this_device(table)) {
            tx.execute(&format!("DELETE FROM \"{table}\""), [])?;
        }
        for table in tables(&other.conn)?.iter().filter(|table| !of_this_device(table)) {
            for row in rows(&other.conn, table)? {
                insert(&tx, table, row, "ABORT")?;
            }
        }
        tx.commit()?;
        Ok(())
    }

    /// Adds what `other` has and this one does not, all or nothing. What is here stays as
    /// it is, also when the file has something else under the same id, and so do all
    /// settings. The run that goes on here goes on; the one of the file is there beside it.
    pub fn add_from(&mut self, other: &Self) -> Result<()> {
        self.known.forget_all();
        let tx = self.conn.transaction()?;
        tx.pragma_update(None, "defer_foreign_keys", "ON")?;
        let versions = add_programs(&tx, &other.conn)?;
        // The ids of the rows that are new, of every table that is done.
        let mut added: BTreeMap<String, BTreeSet<String>> = BTreeMap::new();
        let mut waiting = tables(&other.conn)?;
        waiting.retain(|table| !of_this_device(table) && table != PROGRAMS);
        // A table comes after the one that owns its rows.
        while let Some(at) = waiting.iter().position(|table| {
            parent(&tx, table)
                .is_ok_and(|parent| parent.is_none_or(|p| !waiting.contains(&p.table)))
        }) {
            let table = waiting.remove(at);
            let columns = column_types(&tx, &table)?;
            let parent = parent(&tx, &table)?;
            let mut new = BTreeSet::new();
            // What the lifter has chosen stays as it is.
            if !is_settings(&tx, &table)? {
                for mut row in rows(&other.conn, &table)? {
                    if let Some(parent) = &parent
                        && !comes_along(
                            &tx,
                            parent,
                            &row,
                            &added,
                            columns.contains_key("position"),
                        )?
                    {
                        continue;
                    }
                    if table == RUNS {
                        renumber(&mut row, &versions);
                    }
                    if row.get("active") == Some(&Field::Integer(1)) && one_is_active(&tx, &table)?
                    {
                        row.insert("active".into(), Field::Integer(0));
                    }
                    let id = row.get("id").cloned();
                    if insert(&tx, &table, row, "IGNORE")? == 1
                        && let Some(Field::Text(id)) = id
                    {
                        new.insert(id);
                    }
                }
            }
            added.insert(table, new);
        }
        tx.commit()?;
        Ok(())
    }

    /// Every id of a kind that was ever used here, also of what was deleted: what
    /// [`Store::add_from`] passes over.
    pub fn ids(&self, of: Kind) -> Result<BTreeSet<String>> {
        let mut select = self.conn.prepare(match of {
            Kind::Workouts => "SELECT id FROM workouts",
            Kind::Runs => "SELECT id FROM runs",
            // Those of 1.x are not in `programs` until they are run or changed.
            Kind::Programs => {
                "SELECT id FROM programs UNION SELECT id FROM plan_templates WHERE built_in = 0"
            }
            Kind::Exercises => "SELECT id FROM exercises",
            Kind::Gyms => "SELECT id FROM gyms",
            Kind::Palettes => "SELECT id FROM palettes",
            Kind::Measurements => "SELECT id FROM measurements",
            Kind::Cardio => "SELECT id FROM cardio_records",
        })?;
        let ids = select.query_map([], |r| r.get(0))?;
        Ok(ids.collect::<rusqlite::Result<_>>()?)
    }
}

/// The declared type of every column.
fn column_types(conn: &Connection, table: &str) -> Result<BTreeMap<String, String>> {
    let mut select = conn.prepare(&format!("PRAGMA table_info(\"{table}\")"))?;
    let columns = select.query_map([], |r| Ok((r.get(1)?, r.get(2)?)))?;
    Ok(columns.collect::<rusqlite::Result<_>>()?)
}

/// The table whose rows own the rows of another one, which are deleted with them.
struct Parent {
    table: String,
    /// The column with the id of the owner, in the table that is owned.
    column: String,
}

fn parent(conn: &Connection, table: &str) -> Result<Option<Parent>> {
    let mut select = conn.prepare_cached(
        "SELECT \"table\", \"from\" FROM pragma_foreign_key_list(?1) WHERE on_delete = 'CASCADE'",
    )?;
    let read = |r: &rusqlite::Row<'_>| Ok(Parent { table: r.get(0)?, column: r.get(1)? });
    Ok(select.query_row([table], read).optional()?)
}

/// Whether a row that belongs to another one is taken over. Rows in an order (the commands
/// of a workout) are one thing with their owner: they come with a new one, and never go into
/// one that is here. Others (what the lifter decided in a run) stand for themselves, and one
/// that is missing here is added.
fn comes_along(
    tx: &Transaction<'_>,
    parent: &Parent,
    row: &Row,
    added: &BTreeMap<String, BTreeSet<String>>,
    in_order: bool,
) -> Result<bool> {
    let Some(Field::Text(owner)) = row.get(&parent.column) else { return Ok(false) };
    if in_order {
        return Ok(added.get(&parent.table).is_some_and(|added| added.contains(owner)));
    }
    let sql = format!("SELECT EXISTS (SELECT 1 FROM \"{}\" WHERE id = ?1)", parent.table);
    Ok(tx.prepare_cached(&sql)?.query_row([owner], |r| r.get(0))?)
}

/// Of runs, and of the programs of 1.x, one at most is active.
fn one_is_active(tx: &Transaction<'_>, table: &str) -> Result<bool> {
    let sql = format!("SELECT EXISTS (SELECT 1 FROM \"{table}\" WHERE active = 1)");
    Ok(tx.query_row(&sql, [], |r| r.get(0))?)
}

const PROGRAMS: &str = "programs";
const RUNS: &str = "runs";

/// Which version a version of the file is here, by the id of the program.
type Versions = BTreeMap<(String, i64), i64>;

/// Adds the programs. Of one that is here in another version, the version of the file is
/// only kept for the runs that go by it: the lifter keeps the program that is here.
fn add_programs(tx: &Transaction<'_>, other: &Connection) -> Result<Versions> {
    let mut here = BTreeSet::new();
    let mut select = tx.prepare("SELECT DISTINCT id FROM programs")?;
    for id in select.query_map([], |r| r.get::<_, String>(0))? {
        here.insert(id?);
    }
    let mut versions = Versions::new();
    for mut row in rows(other, PROGRAMS)? {
        let (Some(Field::Text(id)), Some(Field::Integer(version)), Some(Field::Text(doc))) =
            (row.get("id").cloned(), row.get("version").cloned(), row.get("doc").cloned())
        else {
            continue;
        };
        if here.contains(&id) {
            let same = "SELECT version FROM programs WHERE id = ?1 AND doc = ?2
                 ORDER BY version = ?3 DESC, version DESC LIMIT 1";
            let same: Option<i64> =
                tx.query_row(same, params![id, doc, version], |r| r.get(0)).optional()?;
            if let Some(same) = same {
                versions.insert((id, version), same);
                continue;
            }
            let next = "SELECT max(version) + 1 FROM programs WHERE id = ?1";
            let next: i64 = tx.query_row(next, [&id], |r| r.get(0))?;
            row.insert("version".into(), Field::Integer(next));
            row.insert("deleted".into(), Field::Integer(1));
            versions.insert((id, version), next);
        }
        insert(tx, PROGRAMS, row, "ABORT")?;
    }
    Ok(versions)
}

fn renumber(run: &mut Row, versions: &Versions) {
    if let (Some(Field::Text(id)), Some(Field::Integer(version))) =
        (run.get("program_id"), run.get("program_version"))
        && let Some(here) = versions.get(&(id.clone(), *version))
    {
        run.insert("program_version".into(), Field::Integer(*here));
    }
}

type Row = BTreeMap<String, Field>;

fn rows(conn: &Connection, table: &str) -> Result<Vec<Row>> {
    let mut select = conn.prepare(&format!("SELECT * FROM \"{table}\" ORDER BY rowid"))?;
    let columns: Vec<String> = select.column_names().map(str::to_string).collect();
    let rows = select.query_map([], |r| {
        let field = |(at, name): (usize, &String)| {
            let field: ValueRef<'_> = r.get_ref(at)?;
            Ok((name.clone(), Field::try_from(field)?))
        };
        columns.iter().enumerate().map(field).collect::<rusqlite::Result<Row>>()
    })?;
    Ok(rows.collect::<rusqlite::Result<_>>()?)
}

/// What the account knows of a row, which is nothing yet.
const OF_THE_ACCOUNT: [&str; 4] = ["rev", "event", "device", "base"];

/// Inserts a row, as something new.
fn insert(tx: &Transaction<'_>, table: &str, mut row: Row, or: &str) -> Result<usize> {
    for column in OF_THE_ACCOUNT {
        row.remove(column);
    }
    let columns: Vec<String> = row.keys().map(|column| format!("\"{column}\"")).collect();
    let places = vec!["?"; row.len()].join(", ");
    let columns = columns.join(", ");
    let sql = format!("INSERT OR {or} INTO \"{table}\" ({columns}) VALUES ({places})");
    Ok(tx.prepare_cached(&sql)?.execute(params_from_iter(row.into_values()))?)
}

/// The other way around of `whole::value`: a document is a text again.
fn field(value: &Value, kind: &str) -> std::result::Result<Field, String> {
    Ok(match value {
        Value::Null => Field::Null,
        Value::Bool(yes) => Field::Integer(i64::from(*yes)),
        Value::Number(number) => match number.as_i64() {
            Some(whole) => Field::Integer(whole),
            None => Field::Real(number.as_f64().ok_or("a number that is too large")?),
        },
        Value::String(text) if kind == "BLOB" => Field::Blob(bytes(text)?),
        Value::String(text) => Field::Text(text.clone()),
        Value::Array(_) | Value::Object(_) => Field::Text(value.to_string()),
    })
}

fn bytes(hex: &str) -> std::result::Result<Vec<u8>, String> {
    let pair = |pair: &[u8]| {
        let pair = std::str::from_utf8(pair).ok().filter(|pair| pair.len() == 2);
        pair.and_then(|pair| u8::from_str_radix(pair, 16).ok()).ok_or("bytes that are not hex")
    };
    Ok(hex.as_bytes().chunks(2).map(pair).collect::<std::result::Result<_, _>>()?)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_field_is_what_it_was() {
        let same = |value: Value, kind: &str, field_: Field| {
            assert_eq!(field(&value, kind).unwrap(), field_);
        };
        same(Value::Null, "TEXT", Field::Null);
        same(serde_json::json!(3), "INTEGER", Field::Integer(3));
        same(serde_json::json!(102.5), "REAL", Field::Real(102.5));
        same(serde_json::json!("0aff"), "TEXT", Field::Text("0aff".into()));
        same(serde_json::json!("0aff"), "BLOB", Field::Blob(vec![10, 255]));
        same(
            serde_json::json!({"b": 1, "a": [2.5]}),
            "TEXT",
            Field::Text(r#"{"b":1,"a":[2.5]}"#.into()),
        );
        for odd in ["0", "0g", "héé"] {
            assert!(field(&Value::String(odd.into()), "BLOB").is_err(), "{odd}");
        }
    }
}
