//! The data of other accounts on this device.
//!
//! A database belongs to one account. When somebody signs in to another one, everything is
//! put aside as a whole database in a row of `sync_aside`, and what this account had here is
//! put back. So two people who share a phone never see each other's data, and what one of
//! them did without a connection waits for them.
//!
//! After an account was deleted its data belongs to nobody. It is never given to an account
//! that has data of its own here ([`Store::bring_back`]).

use std::io::Cursor;

use rusqlite::{Connection, OptionalExtension, params};

use crate::{Result, Store, check_ins, migrations};

/// What is about the device and stays when somebody else signs in.
const OF_THE_DEVICE: [&str; 2] = ["language", "built_in_plans"];

/// In the header of a database: how it is written and read. 2 is with a `-wal` file, which a
/// database in memory cannot have.
const FORMAT_BYTES: std::ops::Range<usize> = 18..20;

/// Under this name in `sync_state`, data of nobody has the name it is put aside by, so that
/// a backup of it finds the check-ins of the same person again.
pub const NOBODY: &str = "nobody";

/// Whether an account can have this id. What is put aside and is no account's has a name
/// that begins with a space.
pub fn can_be_account(id: &str) -> bool {
    !id.is_empty() && !id.starts_with(' ')
}

/// The name for the data of an account that is deleted at `now_ms`.
pub fn nobody_since(now_ms: i64) -> String {
    format!(" {NOBODY} {now_ms}")
}

/// Whose data this is: an account, or the name for nobody's.
fn owner_of(conn: &Connection) -> Result<String> {
    let sql = "SELECT value FROM sync_state WHERE key IN ('account', ?1) ORDER BY key LIMIT 1";
    let owner = conn.query_row(sql, [NOBODY], |r| r.get(0)).optional()?;
    Ok(owner.unwrap_or_else(|| format!(" {NOBODY}")))
}

fn has_aside(conn: &Connection, account: &str) -> Result<bool> {
    let sql = "SELECT EXISTS (SELECT 1 FROM sync_aside WHERE account = ?1)";
    Ok(conn.query_row(sql, [account], |r| r.get(0))?)
}

fn all_aside(conn: &Connection) -> Result<Vec<(String, Vec<u8>)>> {
    let mut select = conn.prepare("SELECT account, file FROM sync_aside")?;
    let rows = select.query_map([], |r| Ok((r.get(0)?, r.get(1)?)))?;
    Ok(rows.collect::<rusqlite::Result<_>>()?)
}

fn put_aside(conn: &Connection, account: &str, file: &[u8]) -> Result<()> {
    let sql = "INSERT INTO sync_aside (account, file) VALUES (?1, ?2)";
    conn.execute(sql, params![account, file])?;
    Ok(())
}

/// Gives what is there under the name of `owner` another one. There should be nothing, as
/// their data is in use; when there is, nobody can say which of the two is right, and both
/// are kept.
fn make_room(conn: &Connection, owner: &str) -> Result<()> {
    let taken = "SELECT EXISTS (SELECT 1 FROM sync_aside WHERE account = ?1
                                UNION ALL SELECT 1 FROM check_ins WHERE account = ?1)";
    let mut free = owner.to_string();
    while conn.query_row(taken, [&free], |r| r.get(0))? {
        free.insert(0, ' ');
    }
    for table in ["sync_aside", "check_ins"] {
        let sql = format!("UPDATE {table} SET account = ?2 WHERE account = ?1");
        conn.execute(&sql, [owner, &free])?;
    }
    Ok(())
}

/// Everything of the one whose data is in use, as a database of its own.
fn own_file(conn: &mut Connection) -> Result<Vec<u8>> {
    let mut own = open(&bytes_of(conn)?)?;
    own.execute_batch("DELETE FROM sync_aside; DELETE FROM check_ins; VACUUM")?;
    bytes_of(&mut own)
}

/// Brings what is in no backup, and what is not of the lifter whose backup it is, from the
/// database in use to the backup that takes its place: the private check-ins, and the data
/// of all others who use this device, as it is today.
#[cfg(not(target_family = "wasm"))]
pub(crate) fn carry_to_backup(from: &mut Connection, to: &Connection) -> Result<()> {
    check_ins::carry(from, to)?;
    let (here, there) = (owner_of(from)?, owner_of(to)?);
    // Data of nobody can be of the same person, who made a new account, unless that account
    // had data of its own beside it.
    let others = match (can_be_account(&here), can_be_account(&there)) {
        (true, false) => has_aside(to, &here)?,
        (false, true) => has_aside(from, &there)?,
        _ => here != there,
    };
    let mut aside = all_aside(from)?;
    aside.retain(|(account, _)| *account != there);
    if others && can_be_account(&here) {
        aside.push((here.clone(), own_file(from)?));
    }
    for (account, _) in &aside {
        to.execute("DELETE FROM sync_aside WHERE account = ?1", [account])?;
    }
    if others {
        make_room(to, &here)?;
        check_ins::change_owner(to, &here, &there)?;
    }
    for (account, file) in aside {
        put_aside(to, &account, &file)?;
    }
    Ok(())
}

fn bytes_of(conn: &mut Connection) -> Result<Vec<u8>> {
    let mut bytes = conn.serialize("main")?.to_vec();
    if let Some(format) = bytes.get_mut(FORMAT_BYTES) {
        format.fill(1);
    }
    Ok(bytes)
}

fn open(bytes: &[u8]) -> Result<Connection> {
    let mut conn = Connection::open_in_memory()?;
    conn.deserialize_read_exact("main", Cursor::new(bytes), bytes.len(), false)?;
    conn.pragma_update(None, "foreign_keys", "ON")?;
    migrations::migrate(&mut conn)?;
    Ok(conn)
}

impl Store {
    /// Puts everything aside as the data of `owner`, and brings back the data of `next`, or
    /// starts with none. It happens in one transaction of the database: a kill leaves
    /// everything as it was.
    pub fn change_owner(&mut self, owner: &str, next: &str) -> Result<()> {
        self.swap(owner, next, true)
    }

    /// Whether the data of `account` is put aside here.
    pub fn has_aside(&self, account: &str) -> Result<bool> {
        has_aside(&self.conn, account)
    }

    /// Brings back the data of `next` in the place of data that belongs to nobody, like
    /// [`Store::change_owner`]. That is put aside too when it is to be kept here, because it
    /// is in no backup. Its private check-ins, which never are, always stay.
    pub fn bring_back(&mut self, next: &str, keep: bool) -> Result<()> {
        self.swap(&owner_of(&self.conn)?, next, keep)
    }

    fn swap(&mut self, owner: &str, next: &str, keep: bool) -> Result<()> {
        let own = if keep { Some(own_file(&mut self.conn)?) } else { None };
        let mut others = all_aside(&self.conn)?;
        let back = others.iter().position(|(account, _)| account == next);
        let mut conn = match back.map(|at| others.swap_remove(at)) {
            Some((_, file)) => open(&file)?,
            None => {
                let mut conn = Connection::open_in_memory()?;
                migrations::migrate(&mut conn)?;
                conn
            }
        };
        let tx = conn.transaction()?;
        for (account, file) in others {
            put_aside(&tx, &account, &file)?;
        }
        // Those of everybody are in the one table, where a backup finds them to leave them out.
        check_ins::carry(&self.conn, &tx)?;
        make_room(&tx, owner)?;
        check_ins::change_owner(&tx, owner, next)?;
        if let Some(own) = own {
            put_aside(&tx, owner, &own)?;
        }
        for key in OF_THE_DEVICE {
            tx.execute("DELETE FROM settings WHERE key = ?1", [key])?;
            let Some(value) = self.setting(key)? else { continue };
            tx.execute(
                "INSERT INTO settings (key, value, updated_at_ms) VALUES (?1, ?2, ?3)",
                params![key, value, self.setting_changed_at(key)?],
            )?;
        }
        // The plans that come with the app are no data of anybody.
        tx.execute("DELETE FROM plan_templates WHERE built_in = 1", [])?;
        let mut select = self.conn.prepare(
            "SELECT id, name, engine_family, doc, updated_at_ms FROM plan_templates
             WHERE built_in = 1 AND deleted = 0",
        )?;
        let mut plans = select.query([])?;
        while let Some(plan) = plans.next()? {
            tx.execute(
                "INSERT INTO plan_templates (id, name, engine_family, doc, updated_at_ms, built_in)
                 VALUES (?1, ?2, ?3, ?4, ?5, 1)",
                params![
                    plan.get::<_, String>(0)?,
                    plan.get::<_, String>(1)?,
                    plan.get::<_, String>(2)?,
                    plan.get::<_, String>(3)?,
                    plan.get::<_, i64>(4)?
                ],
            )?;
        }
        drop(plans);
        drop(select);
        tx.commit()?;
        crate::backup::replace(self, &mut conn)
    }
}
