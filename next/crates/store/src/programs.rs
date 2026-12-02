//! Program instance repository: the instance row plus one row per exercise state.

use fittin_engine::{ProgramInstance, ProgramProgress, TrainingState};
use rusqlite::{OptionalExtension, params};

use crate::{Result, Store};

impl Store {
    /// Saves the instance and replaces its exercise states, atomically.
    pub fn save_instance(&mut self, instance: &ProgramInstance, now_ms: i64) -> Result<()> {
        let tx = self.conn.transaction()?;
        tx.execute(
            "INSERT INTO program_instances
                 (id, template_id, current_workout_index, training_maxes, progress, updated_at_ms)
             VALUES (?1, ?2, ?3, ?4, ?5, ?6)
             ON CONFLICT(id) DO UPDATE SET template_id = ?2, current_workout_index = ?3,
                 training_maxes = ?4, progress = ?5, updated_at_ms = ?6, deleted = 0",
            params![
                instance.instance_id,
                instance.template_id,
                instance.current_workout_index as i64,
                serde_json::to_string(&instance.training_max_profile)?,
                serde_json::to_string(&instance.engine_state)?,
                now_ms
            ],
        )?;
        tx.execute("DELETE FROM exercise_states WHERE instance_id = ?1", [&instance.instance_id])?;
        {
            let mut insert = tx.prepare_cached(
                "INSERT INTO exercise_states (instance_id, position, exercise_id, workout_id,
                     exercise_name, base_weight, stage_id, history)
                 VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8)",
            )?;
            for (position, s) in instance.states.iter().enumerate() {
                insert.execute(params![
                    instance.instance_id,
                    position as i64,
                    s.exercise_id,
                    s.workout_id,
                    s.exercise_name,
                    s.base_weight,
                    s.current_stage_id,
                    serde_json::to_string(&s.history)?
                ])?;
            }
        }
        tx.commit()?;
        Ok(())
    }

    pub fn instance(&self, id: &str) -> Result<Option<ProgramInstance>> {
        let head = self
            .conn
            .query_row(
                "SELECT template_id, current_workout_index, training_maxes, progress
                 FROM program_instances WHERE id = ?1 AND deleted = 0",
                [id],
                |r| {
                    Ok((
                        r.get::<_, String>(0)?,
                        r.get::<_, i64>(1)?,
                        r.get::<_, String>(2)?,
                        r.get::<_, String>(3)?,
                    ))
                },
            )
            .optional()?;
        let Some((template_id, index, maxes, progress)) = head else { return Ok(None) };

        let mut stmt = self.conn.prepare_cached(
            "SELECT exercise_id, workout_id, exercise_name, base_weight, stage_id, history
             FROM exercise_states WHERE instance_id = ?1 ORDER BY position",
        )?;
        let rows = stmt.query_map([id], |r| {
            Ok((
                r.get::<_, String>(0)?,
                r.get::<_, String>(1)?,
                r.get::<_, String>(2)?,
                r.get::<_, f64>(3)?,
                r.get::<_, String>(4)?,
                r.get::<_, String>(5)?,
            ))
        })?;
        let mut states = Vec::new();
        for row in rows {
            let (exercise_id, workout_id, exercise_name, base_weight, stage, history) = row?;
            states.push(TrainingState {
                workout_id,
                exercise_id,
                exercise_name,
                base_weight,
                current_stage_id: stage,
                history: serde_json::from_str(&history)?,
            });
        }
        Ok(Some(ProgramInstance {
            instance_id: id.to_owned(),
            template_id,
            current_workout_index: usize::try_from(index).unwrap_or(0),
            training_max_profile: serde_json::from_str(&maxes)?,
            engine_state: serde_json::from_str::<ProgramProgress>(&progress)?,
            states,
        }))
    }

    /// Makes `id` the only active program.
    pub fn set_active_instance(&mut self, id: &str) -> Result<()> {
        let tx = self.conn.transaction()?;
        tx.execute("UPDATE program_instances SET active = 0 WHERE active = 1", [])?;
        tx.execute("UPDATE program_instances SET active = 1 WHERE id = ?1 AND deleted = 0", [id])?;
        tx.commit()?;
        Ok(())
    }

    pub fn active_instance_id(&self) -> Result<Option<String>> {
        Ok(self
            .conn
            .query_row(
                "SELECT id FROM program_instances WHERE active = 1 AND deleted = 0",
                [],
                |r| r.get(0),
            )
            .optional()?)
    }
}
