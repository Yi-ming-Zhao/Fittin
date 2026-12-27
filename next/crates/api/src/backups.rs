//! Backups as the app sees them. On a phone or a computer they are files next to the
//! database, in the folder `backups`; a browser has no folder to keep them in yet.

use crate::wire::BackupCard;
#[cfg(not(target_family = "wasm"))]
use crate::wire::BackupWhy;
use crate::wire::Failure;
use crate::{Clock, Core};

#[cfg(not(target_family = "wasm"))]
mod files {
    use std::path::{Path, PathBuf};

    use fittin_store::backup::{Backup, Backups, Why, contents};
    use fittin_store::{Store, StoreError};

    use super::{BackupCard, BackupWhy, Clock, Core, Failure};
    use crate::convert::bad;

    /// Where the database of a core is, and where its backups go.
    #[derive(Debug, Clone)]
    pub(crate) struct Files {
        live: PathBuf,
        backups: Backups,
    }

    impl Files {
        fn new(live: &Path) -> Self {
            let dir = live.parent().unwrap_or(Path::new("")).join("backups");
            Self { live: live.to_path_buf(), backups: Backups::new(dir) }
        }
    }

    fn card(backup: &Backup) -> BackupCard {
        let name = backup.path.file_name().and_then(|name| name.to_str()).unwrap_or_default();
        BackupCard {
            name: name.to_string(),
            at: backup.at_ms as f64,
            why: match backup.why {
                Why::Daily => BackupWhy::Daily,
                Why::Asked => BackupWhy::Asked,
                Why::BeforeUpdate => BackupWhy::BeforeUpdate,
                Why::BeforeRestore => BackupWhy::BeforeRestore,
            },
            schema: backup.schema as u32,
            bytes: backup.bytes as f64,
        }
    }

    impl Core {
        /// Opens the database. Its data is copied first when the schema is about to be
        /// updated, and once a day after that.
        pub fn open(path: impl AsRef<Path>, now: Clock) -> Result<Self, Failure> {
            let files = Files::new(path.as_ref());
            let store = Store::open_keeping_a_copy(&files.live, &files.backups, now() as i64)?;
            let mut core = Self::start(store, now)?;
            // A backup that cannot be made today must not keep the lifter from training;
            // the list of backups shows what there is.
            let _ = core.daily_backup(&files);
            core.files = Some(files);
            Ok(core)
        }

        fn daily_backup(&self, files: &Files) -> Result<(), StoreError> {
            let now = self.now_ms();
            if files.backups.due(now)? {
                files.backups.make(&self.store, now, Why::Daily)?;
                files.backups.prune(now)?;
            }
            Ok(())
        }

        pub(crate) fn backups(&self) -> Result<Vec<BackupCard>, Failure> {
            let Some(files) = &self.files else { return Ok(Vec::new()) };
            Ok(files.backups.list()?.iter().map(card).collect())
        }

        pub(crate) fn make_backup(&mut self) -> Result<(), Failure> {
            let Some(files) = &self.files else {
                return Err(bad("this database is not in a file"));
            };
            files.backups.make(&self.store, self.now_ms(), Why::Asked)?;
            Ok(())
        }

        /// Before something else takes the place of what is here now, so that it can be had
        /// back. `false` where no backups are kept.
        pub(crate) fn backup_before_taking(&self) -> Result<bool, Failure> {
            let Some(files) = &self.files else { return Ok(false) };
            files.backups.make(&self.store, self.now_ms(), Why::BeforeRestore)?;
            Ok(true)
        }

        fn backup_named(&self, name: &str) -> Result<(Files, Backup), Failure> {
            let Some(files) = self.files.clone() else {
                return Err(bad("this database is not in a file"));
            };
            let named = |backup: &Backup| backup.path.file_name().is_some_and(|n| n == name);
            match files.backups.list()?.into_iter().find(named) {
                Some(backup) => Ok((files, backup)),
                None => Err(bad(format!("there is no backup {name}"))),
            }
        }

        /// How many finished workouts a backup has, and when the newest started.
        pub(crate) fn contents_of(&self, name: &str) -> Result<(i64, Option<i64>), Failure> {
            let (_, backup) = self.backup_named(name)?;
            let found = contents(&backup.path)?;
            Ok((found.workouts, found.newest_at_ms))
        }

        pub(crate) fn delete_backups(&self) -> Result<(), Failure> {
            if let Some(files) = &self.files {
                files.backups.delete_all()?;
            }
            Ok(())
        }

        /// Puts a backup in the place of the data. What is there now becomes a backup.
        pub(crate) fn restore_backup(&mut self, name: &str) -> Result<(), Failure> {
            let (files, backup) = self.backup_named(name)?;
            let now = self.now_ms();
            // The backup that is made of the data as it is now has all of a recording.
            self.write_live()?;
            files.backups.restore(&mut self.store, &backup.path, now)?;
            self.live = None;
            fittin_sync::restored(&mut self.store)?;
            Ok(())
        }
    }
}

#[cfg(not(target_family = "wasm"))]
pub(crate) use files::Files;

#[cfg(target_family = "wasm")]
mod browser {
    use std::path::Path;

    use fittin_store::Store;

    use super::{BackupCard, Clock, Core, Failure};
    use crate::convert::bad;

    impl Core {
        pub fn open(path: impl AsRef<Path>, now: Clock) -> Result<Self, Failure> {
            Self::start(Store::open(path)?, now)
        }

        pub(crate) fn backups(&self) -> Result<Vec<BackupCard>, Failure> {
            Ok(Vec::new())
        }

        pub(crate) fn make_backup(&mut self) -> Result<(), Failure> {
            Err(bad("a browser keeps no backup files"))
        }

        /// The app offers to save a file first.
        pub(crate) fn backup_before_taking(&self) -> Result<bool, Failure> {
            Ok(false)
        }

        pub(crate) fn restore_backup(&mut self, _name: &str) -> Result<(), Failure> {
            Err(bad("a browser keeps no backup files"))
        }

        pub(crate) fn contents_of(&self, _name: &str) -> Result<(i64, Option<i64>), Failure> {
            Err(bad("a browser keeps no backup files"))
        }

        pub(crate) fn delete_backups(&self) -> Result<(), Failure> {
            Ok(())
        }
    }
}
