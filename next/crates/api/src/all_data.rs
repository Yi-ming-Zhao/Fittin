//! The lifter's data as a whole: how much there is, a file with all of it, and deleting it.

use fittin_library::Origin;
use fittin_plan::program::Role;
use fittin_session::Workout;
use serde_json::{Map, Value, json};

use crate::convert::{ms, weight};
use crate::numbers::{civil, offset_ms, set_e1rm, timed};
use crate::wire::{BackupContents, DataView, ExportFile, ExportFormat, Failure, WeightUnit};
use crate::{Core, Shown, VERSION};

const DAY_MS: i64 = 86_400_000;
const MINUTE_MS: i64 = 60_000;
/// The version of the file with everything. It grows when an older app could no longer read
/// the file.
const FILE_VERSION: u32 = 1;

/// `2026-12-27` and `18:05`, of a local time.
fn date_and_time(local_ms: i64) -> (String, String) {
    let day = local_ms.div_euclid(DAY_MS);
    let (year, month) = civil(day);
    // The day of the month: how many days ago the month before ended.
    let of_month = (1..=31).find(|back| civil(day - back) != (year, month)).unwrap_or(1);
    let minutes = local_ms.rem_euclid(DAY_MS) / MINUTE_MS;
    let time = format!("{:02}:{:02}", minutes / 60, minutes % 60);
    (format!("{year:04}-{month:02}-{of_month:02}"), time)
}

/// A field of a table: in quotes when it needs them. A text that a spreadsheet would take
/// for a formula gets a quote mark first, so it stays a text.
fn field(text: &str) -> String {
    let formula = text.starts_with(['=', '+', '-', '@']);
    let text = if formula { format!("'{text}") } else { text.to_string() };
    if text.contains(['"', ',', '\n', '\r']) {
        format!("\"{}\"", text.replace('"', "\"\""))
    } else {
        text
    }
}

const COLUMNS: &str =
    "date,time,workout,exercise,set,kind,weight,unit,reps,seconds,rpe,e1rm,e1rm unit,note";

/// A line for every set of the workout that was done.
fn lines(workout: &Workout, title: &str, shown: &Shown, offset: i64, table: &mut String) {
    let (date, time) = date_and_time(workout.started_at + offset);
    for entry in &workout.entries {
        let name = shown.title(&entry.exercise);
        let timed = timed(entry);
        let (mut work, mut warm_ups) = (0, 0);
        for set in &entry.sets {
            let (number, kind) = match set.role {
                Role::Work => (&mut work, "work"),
                Role::Warmup => (&mut warm_ups, "warm-up"),
            };
            *number += 1;
            let Some(done) = &set.done else { continue };
            let unit = |unit| if unit == WeightUnit::Kg { "kg" } else { "lb" };
            let number_and_unit = |of: Option<fittin_core::Weight>| match of.map(weight) {
                Some(weight) => (weight.value.to_string(), unit(weight.unit).to_string()),
                None => Default::default(),
            };
            let (weight, weight_unit) = number_and_unit(done.weight);
            let (e1rm, e1rm_unit) = number_and_unit(set_e1rm(timed, set, shown.formula));
            let (reps, seconds) = if timed {
                (String::new(), done.reps.to_string())
            } else {
                (done.reps.to_string(), String::new())
            };
            let fields = [
                date.clone(),
                time.clone(),
                field(title),
                field(&name),
                number.to_string(),
                kind.to_string(),
                weight,
                weight_unit,
                reps,
                seconds,
                done.rpe.map(|rpe| rpe.value().to_string()).unwrap_or_default(),
                e1rm,
                e1rm_unit,
                field(&set.note),
            ];
            table.push_str(&fields.join(","));
            table.push_str("\r\n");
        }
    }
}

impl Core {
    pub(crate) fn data(&self) -> Result<DataView, Failure> {
        let library = self.store.library()?;
        let own = library.all_own().iter().filter(|exercise| exercise.origin == Origin::Own);
        let mut view =
            DataView { workouts: 0, sets: 0, first_at: None, exercises: own.count() as u32 };
        for row in self.store.finished_workouts()? {
            let Some(workout) = self.store.workout_now(&row.id)? else { continue };
            view.workouts += 1;
            view.first_at = view.first_at.or(Some(ms(row.started_at_ms)));
            let sets = workout.entries.iter().flat_map(|entry| &entry.sets);
            view.sets += sets.filter(|set| set.done.is_some()).count() as u32;
        }
        Ok(view)
    }

    pub(crate) fn backup_contents(&self, name: &str) -> Result<BackupContents, Failure> {
        let (workouts, newest_at) = self.contents_of(name)?;
        let today = self.store.finished_workouts()?;
        let missing = today.iter().filter(|row| newest_at.is_none_or(|at| row.started_at_ms > at));
        Ok(BackupContents {
            workouts: workouts as u32,
            newest_at: newest_at.map(ms),
            missing: missing.count() as u32,
        })
    }

    pub(crate) fn export(
        &self,
        format: ExportFormat,
        offset_minutes: i32,
    ) -> Result<ExportFile, Failure> {
        let offset = offset_ms(offset_minutes)?;
        let now = self.now_ms();
        let (date, _) = date_and_time(now + offset);
        Ok(match format {
            ExportFormat::Csv => {
                let shown = self.shown()?;
                // Without the mark at the start, a spreadsheet reads Chinese as noise.
                let mut table = format!("\u{feff}{COLUMNS}\r\n");
                for row in self.store.finished_workouts()? {
                    let Some(workout) = self.store.workout_now(&row.id)? else { continue };
                    let title = self.title_of(&workout, &shown)?;
                    lines(&workout, &title, &shown, offset, &mut table);
                }
                ExportFile { name: format!("fittin-sets-{date}.csv"), text: table }
            }
            ExportFormat::Json => {
                let mut file = Map::new();
                file.insert("fittin".into(), json!(FILE_VERSION));
                file.insert("app".into(), VERSION.into());
                file.insert("schema".into(), self.store.schema_version()?.into());
                file.insert("exported_at_ms".into(), now.into());
                file.insert("data".into(), Value::Object(self.store.everything()?));
                let text = Value::Object(file).to_string();
                ExportFile { name: format!("fittin-everything-{date}.json"), text }
            }
        })
    }

    pub(crate) fn delete_everything(&mut self) -> Result<(), Failure> {
        self.store.erase()?;
        // What is being recorded, or was about to be imported, is in memory too.
        (self.live, self.upload) = (None, None);
        // The data first: when something fails after it, a backup is still there.
        self.delete_backups()?;
        self.add_built_in_plans()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_local_time_is_written_as_a_date_and_a_time() {
        let written = |ms: i64| {
            let (date, time) = date_and_time(ms);
            format!("{date} {time}")
        };
        assert_eq!(written(0), "1970-01-01 00:00");
        assert_eq!(written(-1), "1969-12-31 23:59");
        assert_eq!(written(1_798_394_759_999), "2026-12-27 18:05");
        assert_eq!(written(951_782_400_000), "2000-02-29 00:00");
        assert_eq!(written(951_868_800_000), "2000-03-01 00:00");
        assert_eq!(written(1_767_225_599_999), "2025-12-31 23:59");
        assert_eq!(written(1_767_225_600_000), "2026-01-01 00:00");
    }

    #[test]
    fn a_field_never_breaks_the_table_and_is_never_a_formula() {
        let texts =
            ["Squat", "a, b", "say \"hi\"", "two\nlines", "cr\r", "=1+1", "-5 kg", "+1", "@me", ""];
        let fields = texts.map(field);
        let written = [
            "Squat",
            "\"a, b\"",
            "\"say \"\"hi\"\"\"",
            "\"two\nlines\"",
            "\"cr\r\"",
            "'=1+1",
            "'-5 kg",
            "'+1",
            "'@me",
            "",
        ];
        assert_eq!(fields, written);
    }
}
