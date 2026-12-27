//! The data of other accounts on this device.
//!
//! A database belongs to one account. When somebody signs in to another one, everything is
//! put aside as a whole database in a row of `sync_aside`, and what this account had here is
//! put back. So two people who share a phone never see each other's data, and what one of
//! them did without a connection waits for them.

use std::io::Cursor;

use rusqlite::{Connection, params};

use crate::{Result, Store, check_ins, migrations};

/// What is about the device and stays when somebody else signs in.
const OF_THE_DEVICE: [&str; 2] = ["language", "built_in_plans"];

/// In the header of a database: how it is written and read. 2 is with a `-wal` file, which a
/// database in memory cannot have.
const FORMAT_BYTES: std::ops::Range<usize> = 18..20;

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
        let mut own = open(&bytes_of(&mut self.conn)?)?;
        own.execute_batch("DELETE FROM sync_aside; DELETE FROM check_ins; VACUUM")?;
        let own = bytes_of(&mut own)?;

        let mut select = self.conn.prepare("SELECT account, file FROM sync_aside")?;
        let mut others: Vec<(String, Vec<u8>)> = select
            .query_map([], |r| Ok((r.get(0)?, r.get(1)?)))?
            .collect::<rusqlite::Result<_>>()?;
        drop(select);
        let back = others.iter().position(|(account, _)| account == next);
        let mut conn = match back.map(|at| others.swap_remove(at)) {
            Some((_, file)) => open(&file)?,
            None => {
                let mut conn = Connection::open_in_memory()?;
                migrations::migrate(&mut conn)?;
                conn
            }
        };
        others.push((owner.to_string(), own));
        let tx = conn.transaction()?;
        for (account, file) in others {
            tx.execute(
                "INSERT INTO sync_aside (account, file) VALUES (?1, ?2)",
                params![account, file],
            )?;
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
        // Those of everybody are in the one table, where a backup finds them to leave them out.
        check_ins::carry(&self.conn, &conn)?;
        check_ins::change_owner(&conn, owner, next)?;
        crate::backup::replace(self, &mut conn)
    }
}
