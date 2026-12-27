//! Private check-ins: how the lifter slept and feels on a day, and four entries that only the
//! lifter may read. They stay on this device. They are in no backup, no file and no sync, and
//! what is deleted is overwritten at once.

use fittin_body::{CheckIn, PrivateKind};
use rusqlite::{Connection, OptionalExtension, params};

use crate::{Result, Store};

const FORM: &str = "form";

fn there(conn: &Connection) -> Result<bool> {
    let sql = "SELECT EXISTS (SELECT 1 FROM sqlite_schema WHERE name = 'check_ins')";
    Ok(conn.query_row(sql, [], |r| r.get(0))?)
}

/// Takes them out of a copy of the database, whatever schema it has.
pub(crate) fn leave_out(copy: &Connection) -> Result<()> {
    if there(copy)?
        && copy.query_row("SELECT EXISTS (SELECT 1 FROM check_ins)", [], |r| r.get(0))?
    {
        copy.execute_batch("PRAGMA secure_delete = ON; DELETE FROM check_ins; VACUUM;")?;
    }
    Ok(())
}

#[cfg(not(target_family = "wasm"))]
fn account(conn: &Connection) -> Result<Option<String>> {
    let sql = "SELECT value FROM sync_state WHERE key = 'account'";
    Ok(conn.query_row(sql, [], |r| r.get(0)).optional()?)
}

/// Brings those of the database in use to the one that takes its place.
pub(crate) fn carry(from: &Connection, to: &Connection) -> Result<()> {
    let mut select =
        from.prepare("SELECT account, day, kind, doc, updated_at_ms FROM check_ins")?;
    let mut rows = select.query([])?;
    while let Some(row) = rows.next()? {
        to.execute(
            "INSERT INTO check_ins (account, day, kind, doc, updated_at_ms)
             VALUES (?1, ?2, ?3, ?4, ?5)",
            params![
                row.get::<_, String>(0)?,
                row.get::<_, i64>(1)?,
                row.get::<_, String>(2)?,
                row.get::<_, String>(3)?,
                row.get::<_, i64>(4)?
            ],
        )?;
    }
    Ok(())
}

/// Like [`carry`], to a backup, which can be from when somebody else was signed in.
#[cfg(not(target_family = "wasm"))]
pub(crate) fn carry_to_backup(from: &Connection, to: &Connection) -> Result<()> {
    carry(from, to)?;
    match (account(from)?, account(to)?) {
        (Some(owner), Some(next)) if owner != next => change_owner(to, &owner, &next),
        _ => Ok(()),
    }
}

/// Puts those that are here away as `owner`'s, and takes out `next`'s.
pub(crate) fn change_owner(conn: &Connection, owner: &str, next: &str) -> Result<()> {
    let give = "UPDATE OR REPLACE check_ins SET account = ?2 WHERE account = ?1";
    conn.execute(give, ["", owner])?;
    conn.execute(give, [next, ""])?;
    Ok(())
}

impl Store {
    fn write_check_in(&self, day: i64, kind: &str, doc: Option<&str>, now_ms: i64) -> Result<()> {
        match doc {
            Some(doc) => self.conn.execute(
                "INSERT INTO check_ins (account, day, kind, doc, updated_at_ms)
                 VALUES ('', ?1, ?2, ?3, ?4)
                 ON CONFLICT (account, day, kind)
                 DO UPDATE SET doc = excluded.doc, updated_at_ms = excluded.updated_at_ms",
                params![day, kind, doc, now_ms],
            )?,
            None => self.conn.execute(
                "DELETE FROM check_ins WHERE account = '' AND day = ?1 AND kind = ?2",
                params![day, kind],
            )?,
        };
        self.forget_old_pages();
        Ok(())
    }

    /// The words from before are still in the write-ahead log until it is emptied. This may
    /// fail when something else reads the file; the next write tries again.
    fn forget_old_pages(&self) {
        let _ = self.conn.query_row("PRAGMA wal_checkpoint(TRUNCATE)", [], |_| Ok(()));
    }

    fn read_check_in(&self, day: i64, kind: &str) -> Result<Option<String>> {
        let sql = "SELECT doc FROM check_ins WHERE account = '' AND day = ?1 AND kind = ?2";
        Ok(self.conn.query_row(sql, params![day, kind], |r| r.get(0)).optional()?)
    }

    /// One with nothing in it is deleted.
    pub fn save_check_in(&mut self, day: i64, form: &CheckIn, now_ms: i64) -> Result<()> {
        let doc = serde_json::to_string(form)?;
        let doc = (*form != CheckIn::default()).then_some(doc.as_str());
        self.write_check_in(day, FORM, doc, now_ms)
    }

    pub fn check_in(&self, day: i64) -> Result<Option<CheckIn>> {
        let doc = self.read_check_in(day, FORM)?;
        Ok(doc.map(|doc| serde_json::from_str(&doc)).transpose()?)
    }

    /// No words delete the entry.
    pub fn save_private(
        &mut self,
        day: i64,
        kind: PrivateKind,
        words: &str,
        now_ms: i64,
    ) -> Result<()> {
        let words = Some(words).filter(|words| !words.is_empty());
        self.write_check_in(day, kind.key(), words, now_ms)
    }

    pub fn private(&self, day: i64, kind: PrivateKind) -> Result<Option<String>> {
        self.read_check_in(day, kind.key())
    }

    /// Which private entries a day has, without their words.
    pub fn private_kinds(&self, day: i64) -> Result<Vec<PrivateKind>> {
        let mut select =
            self.conn.prepare("SELECT kind FROM check_ins WHERE account = '' AND day = ?1")?;
        let found: Vec<String> =
            select.query_map([day], |r| r.get(0))?.collect::<rusqlite::Result<_>>()?;
        let has = |kind: &PrivateKind| found.iter().any(|found| found == kind.key());
        Ok(PrivateKind::ALL.into_iter().filter(has).collect())
    }

    /// Deletes everything of a day. `false` when there was nothing.
    pub fn clear_check_in(&mut self, day: i64) -> Result<bool> {
        let sql = "DELETE FROM check_ins WHERE account = '' AND day = ?1";
        let gone = self.conn.execute(sql, [day])? > 0;
        self.forget_old_pages();
        Ok(gone)
    }
}
