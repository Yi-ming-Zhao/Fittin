//! Videos of sets: what is known about them. The videos themselves are files of the app and
//! never leave the device by themselves.

use rusqlite::types::Type;
use rusqlite::{OptionalExtension, Row, params};
use serde::{Deserialize, Serialize};

use crate::{Result, Store};

/// What was written or drawn at one moment of a video.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct ClipNote {
    /// In seconds from the start.
    pub at: f64,
    pub text: String,
    /// The corners of a line or an angle, in shares of the picture.
    pub points: Vec<(f64, f64)>,
}

/// The video of one set.
#[derive(Debug, Clone, PartialEq)]
pub struct Clip {
    pub id: String,
    pub workout: String,
    pub set: String,
    /// When it was added, in milliseconds since 1970.
    pub at: i64,
    /// The name of the file among those of the app.
    pub file: String,
    pub bytes: u64,
    pub seconds: f64,
    /// The width of the picture by its height.
    pub aspect: f64,
    pub notes: Vec<ClipNote>,
    /// What to play: the seconds it begins and ends at. The file stays whole.
    pub part: Option<(f64, f64)>,
}

const COLUMNS: &str =
    "id, workout_id, set_id, at_ms, file, bytes, seconds, from_s, to_s, aspect, notes";

fn clip(row: &Row<'_>) -> rusqlite::Result<Clip> {
    let (from, to): (Option<f64>, Option<f64>) = (row.get(7)?, row.get(8)?);
    let notes = serde_json::from_str(&row.get::<_, String>(10)?)
        .map_err(|e| rusqlite::Error::FromSqlConversionFailure(10, Type::Text, Box::new(e)))?;
    Ok(Clip {
        id: row.get(0)?,
        workout: row.get(1)?,
        set: row.get(2)?,
        at: row.get(3)?,
        file: row.get(4)?,
        bytes: row.get::<_, i64>(5)? as u64,
        seconds: row.get(6)?,
        part: from.zip(to),
        aspect: row.get(9)?,
        notes,
    })
}

impl Store {
    /// Saves a clip over the one with the same id.
    pub fn save_clip(&mut self, clip: &Clip) -> Result<()> {
        let (from, to) = clip.part.unzip();
        self.conn.execute(
            &format!(
                "INSERT OR REPLACE INTO set_clips ({COLUMNS})
                 VALUES (?1,?2,?3,?4,?5,?6,?7,?8,?9,?10,?11)"
            ),
            params![
                clip.id,
                clip.workout,
                clip.set,
                clip.at,
                clip.file,
                clip.bytes as i64,
                clip.seconds,
                from,
                to,
                clip.aspect,
                serde_json::to_string(&clip.notes)?
            ],
        )?;
        Ok(())
    }

    pub fn clip(&self, id: &str) -> Result<Option<Clip>> {
        let sql = format!("SELECT {COLUMNS} FROM set_clips WHERE id = ?1");
        Ok(self.conn.query_row(&sql, [id], clip).optional()?)
    }

    /// Those of a workout, or all, oldest first.
    pub fn clips(&self, workout: Option<&str>) -> Result<Vec<Clip>> {
        let mut select = self.conn.prepare(&format!(
            "SELECT {COLUMNS} FROM set_clips WHERE ?1 IS NULL OR workout_id = ?1
             ORDER BY at_ms, id"
        ))?;
        let clips = select.query_map([workout], clip)?;
        Ok(clips.collect::<rusqlite::Result<_>>()?)
    }

    /// `false` when there is no such clip.
    pub fn delete_clip(&mut self, id: &str) -> Result<bool> {
        Ok(self.conn.execute("DELETE FROM set_clips WHERE id = ?1", [id])? == 1)
    }

    /// Whether the workout was deleted for good. One this database never had is not: it may
    /// belong to an account that is signed out.
    pub fn is_workout_deleted(&self, id: &str) -> Result<bool> {
        let sql = "SELECT EXISTS (SELECT 1 FROM workouts WHERE id = ?1 AND deleted = 1)";
        Ok(self.conn.query_row(sql, [id], |r| r.get(0))?)
    }
}
