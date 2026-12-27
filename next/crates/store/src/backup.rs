//! Copies of the whole database, so that a mistake, a bad update or a broken file never
//! costs the lifter their training.
//!
//! * [`Store::snapshot_to`] writes a complete, consistent copy while the app goes on.
//! * [`inspect`] reads a copy without changing it: is it whole, which schema, how many rows.
//! * [`Backups`] keeps the copies of one device in a folder: one a day ([`Backups::due`]),
//!   one before every schema update ([`Store::open_keeping_a_copy`]) and one before every
//!   restore, so a restore can itself be taken back. [`expired`] thins them out with time.
//!
//! The private check-ins ([`check_ins`]) are in no copy, and a restore leaves them as they are.
//! It also leaves the data of others who use this device as it is.
//!
//! A copy is first written under another name, checked, and only then given its name, so a
//! file with the name of a backup is always a whole one.

use std::collections::BTreeMap;
use std::path::Path;

use rusqlite::backup::StepResult;
use rusqlite::{Connection, OpenFlags};

use crate::migrations::LATEST;
use crate::{Result, Store, StoreError, check_ins};

/// What a database file holds.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Inspection {
    pub schema: i64,
    /// Rows of every table, by table name.
    pub rows: BTreeMap<String, i64>,
}

impl Inspection {
    /// Whether this app can open the file: it has a schema, and not a newer one.
    pub fn can_be_opened(&self) -> bool {
        (1..=LATEST).contains(&self.schema)
    }
}

/// Reads a database file without changing it. Fails with [`StoreError::Damaged`] when the
/// file is not a whole database.
pub fn inspect(path: impl AsRef<Path>) -> Result<Inspection> {
    let path = path.as_ref();
    let conn = Connection::open_with_flags(path, OpenFlags::SQLITE_OPEN_READ_ONLY)?;
    let damaged = |error: rusqlite::Error| StoreError::Damaged(error.to_string());
    let check: String =
        conn.query_row("PRAGMA quick_check(1)", [], |r| r.get(0)).map_err(damaged)?;
    if check != "ok" {
        return Err(StoreError::Damaged(check));
    }
    // SQLite takes an empty file for an empty database and reads a missing end as zeros.
    // A whole copy has at least one page, and every page it counts.
    let pages: u32 = conn.pragma_query_value(None, "page_count", |r| r.get(0))?;
    let page_size: u32 = conn.pragma_query_value(None, "page_size", |r| r.get(0))?;
    let bytes = std::fs::metadata(path)?.len();
    if pages == 0 || bytes < u64::from(pages) * u64::from(page_size) {
        return Err(StoreError::Damaged(format!("{bytes} bytes cannot hold {pages} pages")));
    }
    let schema = conn.pragma_query_value(None, "user_version", |r| r.get(0))?;
    let mut tables = conn.prepare(
        "SELECT name FROM sqlite_schema WHERE type = 'table' AND name NOT LIKE 'sqlite_%'",
    )?;
    let names: Vec<String> =
        tables.query_map([], |r| r.get(0))?.collect::<rusqlite::Result<_>>()?;
    let mut rows = BTreeMap::new();
    for name in names {
        let count = format!("SELECT count(*) FROM \"{}\"", name.replace('"', "\"\""));
        let count = conn.query_row(&count, [], |r| r.get(0))?;
        rows.insert(name, count);
    }
    Ok(Inspection { schema, rows })
}

/// What a lifter wants to know of a backup before putting it back.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub struct Contents {
    /// Finished workouts that are not put away.
    pub workouts: i64,
    /// When the newest of them started, in milliseconds since 1970.
    pub newest_at_ms: Option<i64>,
}

/// Reads what is in a database file without changing it. Fails like [`inspect`].
pub fn contents(path: impl AsRef<Path>) -> Result<Contents> {
    let path = path.as_ref();
    // The first schemas had no workouts.
    if !inspect(path)?.rows.contains_key("workouts") {
        return Ok(Contents::default());
    }
    let conn = Connection::open_with_flags(path, OpenFlags::SQLITE_OPEN_READ_ONLY)?;
    let (workouts, newest_at_ms) = conn.query_row(
        "SELECT count(*), max(started_at_ms) FROM workouts
         WHERE finished_at_ms IS NOT NULL AND discarded_at_ms IS NULL AND deleted = 0",
        [],
        |r| Ok((r.get(0)?, r.get(1)?)),
    )?;
    Ok(Contents { workouts, newest_at_ms })
}

pub(crate) fn snapshot(conn: &Connection, to: &Path) -> Result<()> {
    let to = to.to_str().ok_or(StoreError::Path)?;
    conn.execute("VACUUM INTO ?1", [to])?;
    check_ins::leave_out(&Connection::open(to)?)
}

impl Store {
    /// Writes a complete copy of the database as it is now. There must be no file at `to`.
    pub fn snapshot_to(&self, to: impl AsRef<Path>) -> Result<()> {
        snapshot(&self.conn, to.as_ref())
    }
}

/// Why a backup was made. It decides how long the backup is kept.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub enum Why {
    /// The daily one.
    Daily,
    /// The lifter asked for it.
    Asked,
    /// The schema was about to be updated.
    BeforeUpdate,
    /// Another backup was about to be restored over this data.
    BeforeRestore,
}

const DAY_MS: i64 = 24 * 60 * 60 * 1000;
/// How long a backup from before an update or a restore is kept.
const SAFETY_DAYS: i64 = 90;

/// Which backups to delete: `true` at the place of each one that is no longer needed.
///
/// Of the daily and asked-for ones, the newest of each of the last 7 days stays, then the
/// newest of each week up to 8 weeks, then the newest of each 30 days up to a year. The
/// ones from before an update or a restore stay for 90 days. The newest backup of all
/// always stays, and so does one with a time in the future, whatever the clock did.
///
/// Days, weeks and 30 days are counted from 1970 (UTC), not from now, so they do not move
/// with the clock. Counted from now, each new day would push the one before it out of its
/// week, and with a prune every day no backup would ever be older than a week.
pub fn expired(backups: &[(i64, Why)], now_ms: i64) -> Vec<bool> {
    let newest = backups.iter().map(|&(at, _)| at).max();
    // The period a regular backup belongs to; one backup is kept for each.
    let period = |at: i64| {
        let day = at.div_euclid(DAY_MS);
        match now_ms.saturating_sub(at).div_euclid(DAY_MS) {
            ..7 => Some((0, day)),
            7..56 => Some((1, day.div_euclid(7))),
            56..360 => Some((2, day.div_euclid(30))),
            _ => None,
        }
    };
    let mut kept: BTreeMap<(i32, i64), i64> = BTreeMap::new();
    for &(at, why) in backups {
        if let (Why::Daily | Why::Asked, Some(period)) = (why, period(at)) {
            let best = kept.entry(period).or_insert(at);
            *best = (*best).max(at);
        }
    }
    backups
        .iter()
        .map(|&(at, why)| {
            let stays = Some(at) == newest
                || at > now_ms
                || match why {
                    Why::Daily | Why::Asked => {
                        period(at).is_some_and(|period| kept.get(&period) == Some(&at))
                    }
                    Why::BeforeUpdate | Why::BeforeRestore => {
                        now_ms.saturating_sub(at) < SAFETY_DAYS * DAY_MS
                    }
                };
            !stays
        })
        .collect()
}

/// Puts everything in `from`, which has today's schema, in the place of everything in
/// `store`.
pub(crate) fn replace(store: &mut Store, from: &mut Connection) -> Result<()> {
    // A database in WAL mode only takes pages of its own size.
    let page_size = |conn: &Connection| -> rusqlite::Result<i64> {
        conn.pragma_query_value(None, "page_size", |r| r.get(0))
    };
    let wanted = page_size(&store.conn)?;
    if page_size(from)? != wanted {
        from.pragma_update(None, "page_size", wanted)?;
        from.execute_batch("VACUUM")?;
    }
    // All pages in one step: one transaction, which is undone when the step fails.
    store.known.forget_all();
    let step = rusqlite::backup::Backup::new(from, &mut store.conn)?.step(-1)?;
    match step {
        StepResult::Done => {
            // The commit of a backup does not run SQLite's automatic checkpoint. Without
            // one, every restore adds the whole database to the WAL.
            let _ = store.conn.query_row("PRAGMA wal_checkpoint(PASSIVE)", [], |_| Ok(()));
            Ok(())
        }
        // Something else is writing to the database right now.
        _ => Err(rusqlite::Error::SqliteFailure(
            rusqlite::ffi::Error::new(rusqlite::ffi::SQLITE_BUSY),
            Some("the database is in use, nothing was restored".to_string()),
        )
        .into()),
    }
}

#[cfg(not(target_family = "wasm"))]
pub use files::{Backup, Backups};

#[cfg(not(target_family = "wasm"))]
mod files {
    use std::fs::{self, File};
    use std::path::{Path, PathBuf};

    use rusqlite::{Connection, OpenFlags};

    use super::{Why, expired, inspect, snapshot};
    use crate::migrations::LATEST;
    use crate::{Result, Store, StoreError};

    /// A daily backup is due when the last regular one is older than this.
    const DUE_AFTER_MS: i64 = 20 * 60 * 60 * 1000;

    impl Why {
        const ALL: [Self; 4] = [Self::Daily, Self::Asked, Self::BeforeUpdate, Self::BeforeRestore];

        /// The word for it in a file name.
        const fn word(self) -> &'static str {
            match self {
                Self::Daily => "daily",
                Self::Asked => "asked",
                Self::BeforeUpdate => "update",
                Self::BeforeRestore => "restore",
            }
        }
    }

    /// One backup file.
    #[derive(Debug, Clone, PartialEq, Eq)]
    pub struct Backup {
        pub path: PathBuf,
        /// When it was made, in milliseconds since 1970.
        pub at_ms: i64,
        /// The schema of the data in it.
        pub schema: i64,
        pub why: Why,
        pub bytes: u64,
    }

    /// The backups of this device: a folder of database files.
    #[derive(Debug, Clone)]
    pub struct Backups {
        dir: PathBuf,
    }

    /// `fittin-0001766212345678-v3-daily.db`: the time first, so names sort by age.
    fn name(at_ms: i64, schema: i64, why: Why) -> String {
        format!("fittin-{:016}-v{schema}-{}.db", at_ms.max(0), why.word())
    }

    fn parse(name: &str) -> Option<(i64, i64, Why)> {
        let mut parts = name.strip_prefix("fittin-")?.strip_suffix(".db")?.split('-');
        let at_ms = parts.next()?.parse().ok()?;
        let schema = parts.next()?.strip_prefix('v')?.parse().ok()?;
        let word = parts.next()?;
        let why = Why::ALL.into_iter().find(|why| why.word() == word)?;
        parts.next().is_none().then_some((at_ms, schema, why))
    }

    /// Makes sure the bytes of a finished file are on the disk before it gets its name.
    fn sync(path: &Path) -> std::io::Result<()> {
        File::options().read(true).write(true).open(path)?.sync_all()
    }

    fn sync_dir(dir: &Path) {
        // A folder can only be synced on Unix. Without it the name may be lost in a
        // power cut, never the data of an older file.
        #[cfg(unix)]
        let _ = File::open(dir).and_then(|dir| dir.sync_all());
        #[cfg(not(unix))]
        let _ = dir;
    }

    impl Backups {
        pub fn new(dir: impl Into<PathBuf>) -> Self {
            Self { dir: dir.into() }
        }

        pub fn dir(&self) -> &Path {
            &self.dir
        }

        /// Copies the database as it is now into the folder. Fails when the folder has a
        /// backup of the same time, schema and reason already.
        pub fn make(&self, store: &Store, now_ms: i64, why: Why) -> Result<Backup> {
            self.make_from(&store.conn, now_ms, why)
        }

        pub(crate) fn make_from(&self, conn: &Connection, now_ms: i64, why: Why) -> Result<Backup> {
            fs::create_dir_all(&self.dir)?;
            let schema: i64 = conn.pragma_query_value(None, "user_version", |r| r.get(0))?;
            let path = self.dir.join(name(now_ms, schema, why));
            if path.exists() {
                // A copy never takes the place of another one.
                return Err(std::io::Error::from(std::io::ErrorKind::AlreadyExists).into());
            }
            // Left by copies that were cut off, with the journal SQLite keeps while it writes.
            for entry in fs::read_dir(&self.dir)?.flatten() {
                let file = entry.file_name();
                let stem = file.to_str().and_then(|file| {
                    file.strip_suffix(".part").or_else(|| file.strip_suffix(".part-journal"))
                });
                if stem.is_some_and(|stem| parse(&format!("{stem}.db")).is_some()) {
                    let _ = fs::remove_file(entry.path());
                }
            }
            let part = path.with_extension("part");
            snapshot(conn, &part)?;
            inspect(&part)?;
            sync(&part)?;
            fs::rename(&part, &path)?;
            sync_dir(&self.dir);
            let bytes = fs::metadata(&path)?.len();
            Ok(Backup { path, at_ms: now_ms.max(0), schema, why, bytes })
        }

        /// The backups in the folder, newest first. Other files are passed over.
        pub fn list(&self) -> Result<Vec<Backup>> {
            let entries = match fs::read_dir(&self.dir) {
                Ok(entries) => entries,
                Err(error) if error.kind() == std::io::ErrorKind::NotFound => return Ok(Vec::new()),
                Err(error) => return Err(error.into()),
            };
            let mut found = Vec::new();
            for entry in entries {
                let entry = entry?;
                let parsed = entry.file_name().to_str().and_then(parse);
                if let Some((at_ms, schema, why)) = parsed {
                    let bytes = entry.metadata()?.len();
                    found.push(Backup { path: entry.path(), at_ms, schema, why, bytes });
                }
            }
            found.sort_by(|a, b| (b.at_ms, &b.path).cmp(&(a.at_ms, &a.path)));
            Ok(found)
        }

        /// Whether it is time for the daily backup: there is no daily or asked-for one
        /// from the last 20 hours.
        pub fn due(&self, now_ms: i64) -> Result<bool> {
            let recent = |backup: &Backup| {
                matches!(backup.why, Why::Daily | Why::Asked)
                    && (0..DUE_AFTER_MS).contains(&now_ms.saturating_sub(backup.at_ms))
            };
            Ok(!self.list()?.iter().any(recent))
        }

        /// Deletes the backups that [`expired`] names, and gives them back.
        pub fn prune(&self, now_ms: i64) -> Result<Vec<Backup>> {
            let all = self.list()?;
            let times: Vec<_> = all.iter().map(|backup| (backup.at_ms, backup.why)).collect();
            let mut deleted = Vec::new();
            for (backup, gone) in all.into_iter().zip(expired(&times, now_ms)) {
                if gone {
                    fs::remove_file(&backup.path)?;
                    deleted.push(backup);
                }
            }
            Ok(deleted)
        }

        /// Deletes all backups, and what is left of copies that were cut off.
        pub fn delete_all(&self) -> Result<()> {
            for backup in self.list()? {
                fs::remove_file(&backup.path)?;
                for suffix in ["-journal", "-wal", "-shm"] {
                    let _ = fs::remove_file(side_file(&backup.path, suffix));
                }
            }
            sync_dir(&self.dir);
            Ok(())
        }

        /// Puts the data of `backup` into the database of `store`.
        ///
        /// What the store holds now is first copied into the folder, so the restore can be
        /// taken back. A backup that is damaged, or from a newer app, is refused before
        /// anything is touched.
        ///
        /// The new data arrives in one transaction of the open database: no file is
        /// swapped and the store is never closed. So a restore that fails, or is cut off
        /// at any moment, leaves the old data whole, and whatever else has the file open
        /// sees the old data or the new, never a mix.
        pub fn restore(
            &self,
            store: &mut Store,
            backup: impl AsRef<Path>,
            now_ms: i64,
        ) -> Result<()> {
            let backup = backup.as_ref();
            let found = inspect(backup)?.schema;
            if found > LATEST {
                return Err(StoreError::NewerSchema { found, supported: LATEST });
            }
            if found < 1 {
                return Err(StoreError::Damaged("not a Fittin database".to_string()));
            }
            self.make(store, now_ms, Why::BeforeRestore)?;

            // The backup stays as it was made. A copy of it is brought to today's schema
            // first, so the database only ever receives data it can use as it is.
            let work = self.dir.join(RESTORE_WORK);
            remove_work(&work);
            let result = pour(backup, &work, store);
            remove_work(&work);
            result
        }
    }

    /// The copy of a backup that a restore works on, in the backups folder.
    const RESTORE_WORK: &str = "restore.part";

    fn remove_work(work: &Path) {
        for suffix in ["", "-journal", "-wal", "-shm"] {
            let _ = fs::remove_file(side_file(work, suffix));
        }
    }

    /// Copies `backup` to `work`, brings the copy to today's schema, then replaces
    /// everything in `store` with it.
    fn pour(backup: &Path, work: &Path, store: &mut Store) -> Result<()> {
        // Copied by SQLite, not as a file: rows that are still in a `-wal` next to the
        // backup come along, as `inspect` counted them.
        snapshot(&Connection::open_with_flags(backup, OpenFlags::SQLITE_OPEN_READ_ONLY)?, work)?;
        let mut from = Connection::open(work)?;
        from.pragma_update(None, "foreign_keys", "ON")?;
        crate::migrations::migrate(&mut from)?;
        crate::aside::carry_to_backup(&mut store.conn, &from)?;
        super::replace(store, &mut from)
    }

    /// `restore.part` → `restore.part-journal`: the name of a file with something added.
    fn side_file(live: &Path, suffix: &str) -> PathBuf {
        let mut name = live.as_os_str().to_os_string();
        name.push(suffix);
        PathBuf::from(name)
    }

    impl Store {
        /// Opens the database like [`Store::open`]. When its schema is about to be
        /// updated, the data is first copied into `backups` as it is.
        pub fn open_keeping_a_copy(
            path: impl AsRef<Path>,
            backups: &Backups,
            now_ms: i64,
        ) -> Result<Self> {
            let conn = Self::connect(path)?;
            let found: i64 = conn.pragma_query_value(None, "user_version", |r| r.get(0))?;
            if (1..LATEST).contains(&found) {
                backups.make_from(&conn, now_ms, Why::BeforeUpdate)?;
            }
            Self::init(conn)
        }
    }
}
