//! Worker-side half of the web storage test. `web/worker.js` calls it, `run.py` drives it.

use fittin_engine::ProgramInstance;
use fittin_plan::builtin;
use fittin_store::Store;
use rusqlite::{Connection, params};
use sqlite_wasm_rs::WasmOsCallback;
use sqlite_wasm_vfs::sahpool::{OpfsSAHPoolCfg, install};
use wasm_bindgen::prelude::*;

fn js<E: std::fmt::Display>(error: E) -> JsError {
    JsError::new(&error.to_string())
}

/// Must finish before anything is opened. Fails while another tab holds the files.
#[wasm_bindgen]
pub async fn install_storage() -> Result<(), JsError> {
    console_error_panic_hook::set_once();
    install::<WasmOsCallback>(&OpfsSAHPoolCfg::default(), true).await.map_err(js)?;
    Ok(())
}

#[wasm_bindgen]
pub struct App {
    store: Store,
}

#[wasm_bindgen]
impl App {
    /// The app's real schema and migrations.
    #[wasm_bindgen(constructor)]
    pub fn open() -> Result<App, JsError> {
        Ok(App { store: Store::open("fittin.db").map_err(js)? })
    }

    pub fn save_plans(&self) -> Result<usize, JsError> {
        let plans = builtin::all().map_err(js)?;
        for plan in &plans {
            self.store.save_template(plan, true, 1).map_err(js)?;
        }
        Ok(plans.len())
    }

    /// True when every built-in plan reads back equal to the original.
    pub fn plans_intact(&self) -> Result<bool, JsError> {
        for plan in builtin::all().map_err(js)? {
            if self.store.template(&plan.id).map_err(js)?.as_ref() != Some(&plan) {
                return Ok(false);
            }
        }
        Ok(true)
    }

    /// One committed transaction, about the size of finishing a set: a program and its
    /// 20 exercise states. Step `n` is written to every row, so a torn write shows.
    pub fn commit_step(&mut self, n: u32) -> Result<(), JsError> {
        let states: Vec<_> = (0..20)
            .map(|i| {
                serde_json::json!({
                    "workoutId": "w", "exerciseId": format!("e{i}"), "exerciseName": "Squat",
                    "baseWeight": f64::from(n), "currentStageId": "s", "history": []
                })
            })
            .collect();
        let program: ProgramInstance = serde_json::from_value(serde_json::json!({
            "instanceId": "run", "templateId": "t", "currentWorkoutIndex": n, "states": states
        }))
        .map_err(js)?;
        self.store.save_instance(&program, f64::from(n) as i64).map_err(js)
    }

    /// The last step on disk, or -1 if none. Errors when a transaction is torn.
    pub fn last_step(&self) -> Result<i32, JsError> {
        let Some(program) = self.store.instance("run").map_err(js)? else { return Ok(-1) };
        let step = program.current_workout_index;
        if program.states.len() != 20 || program.states.iter().any(|s| s.base_weight != step as f64)
        {
            return Err(JsError::new("torn write: the program and its states differ"));
        }
        Ok(step as i32)
    }
}

/// `PRAGMA integrity_check`. Close `App` first.
#[wasm_bindgen]
pub fn integrity() -> Result<String, JsError> {
    let conn = Connection::open("fittin.db").map_err(js)?;
    conn.query_row("PRAGMA integrity_check", [], |r| r.get(0)).map_err(js)
}

/// Ten years of training: `sets` rows, indexed the way analytics will read them.
#[wasm_bindgen]
pub fn fill_history(sets: u32) -> Result<(), JsError> {
    let mut conn = Connection::open("history.db").map_err(js)?;
    conn.pragma_update(None, "journal_mode", "TRUNCATE").map_err(js)?;
    let tx = conn.transaction().map_err(js)?;
    tx.execute_batch(
        "DROP TABLE IF EXISTS sets;
         CREATE TABLE sets (id INTEGER PRIMARY KEY, exercise TEXT NOT NULL, day INTEGER NOT NULL,
                            reps INTEGER NOT NULL, kg REAL NOT NULL, e1rm REAL NOT NULL) STRICT;
         CREATE INDEX by_exercise ON sets(exercise, day, e1rm);",
    )
    .map_err(js)?;
    {
        let mut insert = tx
            .prepare("INSERT INTO sets (exercise, day, reps, kg, e1rm) VALUES (?1, ?2, ?3, ?4, ?5)")
            .map_err(js)?;
        for i in 0..sets {
            let (reps, kg) = (1 + i % 10, 60.0 + f64::from(i % 140));
            let e1rm = kg * (1.0 + f64::from(reps) / 30.0);
            insert.execute(params![format!("e{}", i % 40), i / 55, reps, kg, e1rm]).map_err(js)?;
        }
    }
    tx.commit().map_err(js)
}

/// The best e1RM per training day of one lift: the query behind a progress chart.
#[wasm_bindgen]
pub fn chart_points() -> Result<u32, JsError> {
    let conn = Connection::open("history.db").map_err(js)?;
    let mut query = conn
        .prepare("SELECT day, max(e1rm) FROM sets WHERE exercise = 'e7' GROUP BY day")
        .map_err(js)?;
    let mut rows = query.query([]).map_err(js)?;
    let mut points = 0;
    while rows.next().map_err(js)?.is_some() {
        points += 1;
    }
    Ok(points)
}
