//! The exercises the lifter made. The built-in ones are not in the database.

use fittin_library::{Exercise, Origin};
use rusqlite::params;

use crate::{Result, Store};

impl Store {
    /// Saves an exercise of the lifter, over the one with the same id. One that was
    /// deleted is there again.
    pub fn save_exercise(&mut self, exercise: &Exercise, now_ms: i64) -> Result<()> {
        self.conn.execute(
            "INSERT INTO exercises (id, doc, updated_at_ms) VALUES (?1, ?2, ?3)
             ON CONFLICT (id) DO UPDATE SET doc = excluded.doc, deleted = 0,
                                             updated_at_ms = excluded.updated_at_ms",
            params![exercise.id, serde_json::to_string(exercise)?, now_ms],
        )?;
        self.known.forget_library();
        Ok(())
    }

    /// `false` when the lifter has no such exercise, or deleted it before.
    pub fn delete_exercise(&mut self, id: &str, now_ms: i64) -> Result<bool> {
        let deleted = self.conn.execute(
            "UPDATE exercises SET deleted = 1, updated_at_ms = ?2 WHERE id = ?1 AND deleted = 0",
            params![id, now_ms],
        )? == 1;
        self.known.forget_library();
        Ok(deleted)
    }

    /// All exercises the lifter ever made, also the deleted ones, by id.
    pub fn own_exercises(&self) -> Result<Vec<Exercise>> {
        let mut select = self.conn.prepare("SELECT doc, deleted FROM exercises ORDER BY id")?;
        let rows = select.query_map([], |r| Ok((r.get::<_, String>(0)?, r.get::<_, bool>(1)?)))?;
        let mut exercises = Vec::new();
        for row in rows {
            let (doc, deleted) = row?;
            let mut exercise: Exercise = serde_json::from_str(&doc)?;
            exercise.origin = if deleted { Origin::Deleted } else { Origin::Own };
            exercises.push(exercise);
        }
        Ok(exercises)
    }
}
