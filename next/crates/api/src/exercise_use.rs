//! What an exercise was used for: the last time it was done, and the programs that have it.

use fittin_plan::program::Role;

use crate::Core;
use crate::convert::{bad, done, ms};
use crate::wire::{ExerciseUse, Failure, LastUse, ProgramUse};

impl Core {
    pub(crate) fn exercise_use(&self, id: &str) -> Result<ExerciseUse, Failure> {
        let shown = self.shown()?;
        let Some(id) = shown.library.find(id, std::iter::empty()).map(|found| found.id()) else {
            return Err(bad(format!("there is no exercise {id}")));
        };
        let mut workouts = 0;
        let mut last = None;
        for row in self.store.finished_workouts()?.iter().rev() {
            let Some(workout) = self.store.workout_now(&row.id)? else { continue };
            let entries = workout.entries.iter();
            let entries = entries.filter(|entry| shown.known_id(&entry.exercise) == id);
            let mut sets = entries.flat_map(|entry| &entry.sets).filter(|set| set.done.is_some());
            if last.is_some() {
                workouts += u32::from(sets.next().is_some());
                continue;
            }
            let sets: Vec<_> = sets.collect();
            if sets.is_empty() {
                continue;
            }
            workouts += 1;
            let work = sets.iter().filter(|set| set.role == Role::Work);
            last = Some(LastUse {
                workout: row.id.clone(),
                title: self.title_of(&workout, &shown)?,
                at: ms(workout.started_at),
                sets: work.filter_map(|set| set.done.map(done)).collect(),
            });
        }
        Ok(ExerciseUse { workouts, last, programs: self.programs_with(id)? })
    }

    fn programs_with(&self, id: &str) -> Result<Vec<ProgramUse>, Failure> {
        let shown = self.shown()?;
        let active = self.active_program()?;
        let mut programs = Vec::new();
        for program in self.startable()? {
            let mut days: Vec<String> = Vec::new();
            let weeks = program.blocks.iter().flat_map(|block| &block.weeks);
            for day in weeks.flat_map(|week| &week.days) {
                let name = day.name.in_language(&shown.language);
                if !days.iter().any(|known| known == name)
                    && day.slots.iter().any(|slot| shown.known_id(&slot.exercise) == id)
                {
                    days.push(name.to_string());
                }
            }
            if !days.is_empty() {
                programs.push(ProgramUse {
                    id: program.id.clone(),
                    name: program.name.in_language(&shown.language).to_string(),
                    active: active.as_ref() == Some(&program.id),
                    days,
                });
            }
        }
        programs.sort_by_key(|program| !program.active);
        Ok(programs)
    }
}
