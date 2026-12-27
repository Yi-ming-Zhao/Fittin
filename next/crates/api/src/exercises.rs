//! The exercise library: choosing an exercise, the lifter's own ones, what each is called,
//! and the milestone lifts.

use std::cmp::Reverse;
use std::collections::BTreeMap;

use fittin_library::{
    self as library, Execution, Filter, Fit, Found, Library, Loading, MAX_ALIASES, Names, Origin,
    Wrong, check, key,
};
use fittin_plan::program::{Exercise, Program, Text};

use crate::convert::{bad, core_weight, ms, weight};
use crate::numbers::main_exercises;
use crate::wire::{
    ExerciseCard, ExerciseForm, ExerciseName, ExerciseProblem, ExerciseView, Failure, Measurement,
    Milestones, Response,
};
use crate::{Core, Shown};

/// What the ids of the lifter's own exercises start with, as in 1.x.
const OWN: &str = "user-exercise:";
const MAX_ID: usize = 120;
/// The setting with the ids of the milestone lifts, as a JSON list.
const MILESTONES: &str = "milestones";
/// The milestone lifts when neither the lifter nor the program names any, as in 1.6.
const DEFAULT_MILESTONES: [&str; 3] = ["squat", "bench_press", "deadlift"];

impl Shown {
    fn find<'a>(&'a self, exercise: &Exercise) -> Option<Found<'a>> {
        self.library.find(&exercise.id, exercise.names())
    }

    /// The id under which the library knows an exercise. 1.x had several for some.
    pub(crate) fn known_id(&self, exercise: &Exercise) -> String {
        self.find(exercise).map_or(exercise.id.as_str(), Found::id).to_string()
    }

    /// Whether it is held for a time instead of repeated.
    pub(crate) fn timed(&self, exercise: &Exercise) -> bool {
        self.find(exercise)
            .and_then(Found::exercise)
            .is_some_and(|known| known.execution.measurement == library::Measurement::Duration)
    }

    /// What to call an exercise. Programs and workouts keep the names they were saved
    /// with, sometimes in one language only. When these are names of an exercise in the
    /// library, its short name in the language of the app is shown. A name that says something
    /// else, such as "Barbell Curl (21s)", stays.
    pub(crate) fn title(&self, exercise: &Exercise) -> String {
        let saved = exercise.name.in_language(&self.language);
        let known = self.find(exercise).filter(|found| {
            exercise.names().all(|name| name.trim().is_empty() || found.is_called(name))
        });
        match known {
            Some(found) => found.short_name(&self.language).to_string(),
            None if saved.trim().is_empty() => exercise.id.clone(),
            None => saved.to_string(),
        }
    }

    pub(crate) fn exercise_name(&self, exercise: &Exercise) -> ExerciseName {
        ExerciseName { id: exercise.id.clone(), name: self.title(exercise) }
    }

    fn card(&self, known: &library::Exercise, last_at: Option<i64>) -> ExerciseCard {
        let loading = Loading::of(None, Some(known), self.unit);
        ExerciseCard {
            id: known.id.clone(),
            name: known.short_name(&self.language).to_string(),
            full_name: known.names.in_language(&self.language).to_string(),
            equipment: loading.kind.map(Into::into),
            per_hand: loading.per_hand,
            muscles: known.muscles.primary.iter().map(|&muscle| muscle.into()).collect(),
            measurement: known.execution.measurement.into(),
            own: known.origin == Origin::Own,
            last_at: last_at.map(ms),
        }
    }

    /// The card of an exercise the library does not know.
    fn card_of_unknown(&self, exercise: &Exercise, last_at: Option<i64>) -> ExerciseCard {
        let loading = Loading::of(exercise.equipment, None, self.unit);
        ExerciseCard {
            id: exercise.id.clone(),
            name: self.title(exercise),
            full_name: self.title(exercise),
            equipment: loading.kind.map(Into::into),
            per_hand: loading.per_hand,
            muscles: Vec::new(),
            measurement: Measurement::Repetitions,
            own: false,
            last_at: last_at.map(ms),
        }
    }
}

/// An exercise as a program or workout has it, and when it was last done.
struct Used {
    exercise: Exercise,
    last_at: Option<i64>,
}

/// The exercise the app names, as it is saved: with both names when the library has it.
pub(crate) fn chosen(library: &Library, name: &ExerciseName) -> Result<Exercise, Failure> {
    if name.id.is_empty() || name.name.trim().is_empty() {
        return Err(bad("an exercise needs an id and a name"));
    }
    let mut exercise = Exercise::named(&name.id, &name.name);
    if let Some(Found::Exercise(known)) = library.find(&name.id, std::iter::empty()) {
        exercise.name = text(&known.names);
    }
    Ok(exercise)
}

/// A name of the library as a program keeps it.
pub(crate) fn text(names: &Names) -> Text {
    let mut text = Text::plain(names.in_language("en"));
    if !names.zh.is_empty() && !names.en.is_empty() {
        text.translations.insert("zh".to_string(), names.zh.clone());
    }
    text
}

fn form(shown: &Shown, exercise: &library::Exercise) -> ExerciseForm {
    let done = &exercise.execution;
    ExerciseForm {
        name_en: exercise.names.en.clone(),
        name_zh: exercise.names.zh.clone(),
        movement: exercise.movement.into(),
        equipment: exercise.equipment.into(),
        load: exercise.load.into(),
        step: weight(exercise.step_in(shown.unit)),
        primary: exercise.muscles.primary.iter().map(|&muscle| muscle.into()).collect(),
        secondary: exercise.muscles.secondary.iter().map(|&muscle| muscle.into()).collect(),
        laterality: done.laterality.into(),
        grip: done.grip.into(),
        position: done.position.into(),
        measurement: done.measurement.into(),
        techniques: done.techniques.iter().map(|&technique| technique.into()).collect(),
        variation: done.variation.map(Into::into),
        tags: exercise.tags.clone(),
    }
}

/// The exercise of a form. `base`: what it was before, or what it is a copy of; it gives
/// what the form does not ask for.
fn filled(
    id: &str,
    form: ExerciseForm,
    base: Option<&library::Exercise>,
) -> Result<library::Exercise, Failure> {
    let mut muscles = library::Muscles {
        primary: form.primary.into_iter().map(Into::into).collect(),
        secondary: form.secondary.into_iter().map(Into::into).collect(),
        ..Default::default()
    };
    if let Some(base) = base
        && (&base.muscles.primary, &base.muscles.secondary)
            == (&muscles.primary, &muscles.secondary)
    {
        muscles.weights = base.muscles.weights.clone();
    }
    Ok(library::Exercise {
        id: id.to_string(),
        names: Names { en: form.name_en, zh: form.name_zh },
        short: Names::default(),
        aliases: Vec::new(),
        legacy_ids: Vec::new(),
        movement: form.movement.into(),
        equipment: form.equipment.into(),
        load: form.load.into(),
        step: core_weight(form.step)?,
        muscles,
        execution: Execution {
            laterality: form.laterality.into(),
            grip: form.grip.into(),
            position: form.position.into(),
            measurement: form.measurement.into(),
            techniques: form.techniques.into_iter().map(Into::into).collect(),
            variation: form.variation.map(Into::into),
        },
        tags: form.tags,
        family: base.and_then(|base| base.family),
        competition: false,
        ratio: base.and_then(|base| base.ratio),
        copied_from: None,
        origin: Origin::Own,
    })
}

/// The aliases that are not its short name, which the lifter sees everywhere already.
fn other_names(shown: &Shown, exercise: &library::Exercise) -> Vec<String> {
    let short = key(exercise.short_name(&shown.language));
    exercise.aliases.iter().filter(|alias| key(alias) != short).cloned().collect()
}

/// The names an exercise had and has no longer, so that old workouts are still
/// recognized. The oldest are let go when there are too many.
fn former_names(before: &library::Exercise, now: &Names) -> Vec<String> {
    let mut names: Vec<String> = Vec::new();
    for name in before.aliases.iter().map(String::as_str).chain(before.names.all()) {
        if !now.all().any(|now| now == name) && !names.iter().any(|known| known == name) {
            names.push(name.to_string());
        }
    }
    names.split_off(names.len().saturating_sub(MAX_ALIASES))
}

fn problem(wrong: Wrong) -> ExerciseProblem {
    match wrong {
        Wrong::NoName => ExerciseProblem::NoName,
        Wrong::Name => ExerciseProblem::Name,
        Wrong::Step => ExerciseProblem::Step,
        Wrong::NoMuscle => ExerciseProblem::NoMuscle,
        Wrong::MuscleTwice => ExerciseProblem::MuscleTwice,
        Wrong::Techniques => ExerciseProblem::Techniques,
        Wrong::Tags => ExerciseProblem::Tags,
    }
}

impl Core {
    /// The exercises the lifter meets: those of the current program and those done, by the
    /// id under which they are known.
    fn used(&self, shown: &Shown) -> Result<BTreeMap<String, Used>, Failure> {
        let mut used: BTreeMap<String, Used> = BTreeMap::new();
        for row in self.store.finished_workouts()?.iter().rev() {
            let Some(workout) = self.store.workout_now(&row.id)? else { continue };
            for entry in &workout.entries {
                if entry.sets.iter().any(|set| set.done.is_some()) {
                    used.entry(shown.known_id(&entry.exercise)).or_insert_with(|| Used {
                        exercise: entry.exercise.clone(),
                        last_at: Some(row.started_at_ms),
                    });
                }
            }
        }
        if let Some(running) = self.current()? {
            let weeks = running.program.blocks.iter().flat_map(|block| &block.weeks);
            for slot in weeks.flat_map(|week| &week.days).flat_map(|day| &day.slots) {
                used.entry(shown.known_id(&slot.exercise))
                    .or_insert_with(|| Used { exercise: slot.exercise.clone(), last_at: None });
            }
        }
        Ok(used)
    }

    pub(crate) fn exercises(&self, filter: &Filter) -> Result<Vec<ExerciseCard>, Failure> {
        let shown = self.shown()?;
        let used = self.used(&shown)?;
        let last = |id: &str| used.get(id).and_then(|used| used.last_at);
        let known = shown.library.search(filter);
        let known = known.map(|(fit, one)| (fit, last(&one.id), shown.card(one, last(&one.id))));
        let mut found: Vec<(Fit, Option<i64>, ExerciseCard)> = known.collect();
        // What only the lifter's workouts and program know. Nothing says its muscles.
        for Used { exercise, last_at } in used.values() {
            let kind = exercise.equipment;
            if shown.find(exercise).is_some()
                || filter.muscle.is_some()
                || filter.equipment.is_some() && filter.equipment != kind
            {
                continue;
            }
            if let Some(fit) = Fit::of_names(filter.query, exercise.names()) {
                found.push((fit, *last_at, shown.card_of_unknown(exercise, *last_at)));
            }
        }
        found.sort_by_cached_key(|(fit, last_at, card)| {
            (*fit, Reverse(*last_at), card.full_name.to_lowercase(), card.id.clone())
        });
        Ok(found.into_iter().map(|(_, _, card)| card).collect())
    }

    pub(crate) fn exercise(&self, id: &str) -> Result<ExerciseView, Failure> {
        let shown = self.shown()?;
        let found = shown.library.find(id, std::iter::empty()).and_then(Found::exercise);
        let Some(exercise) = found else {
            return Err(bad(format!("there is no exercise {id}")));
        };
        let last_at = self.used(&shown)?.get(&exercise.id).and_then(|used| used.last_at);
        let source = exercise.copied_from.as_deref().and_then(|source| {
            let source = shown.library.find(source, std::iter::empty())?;
            let name = source.short_name(&shown.language).to_string();
            Some(ExerciseName { id: source.id().to_string(), name })
        });
        Ok(ExerciseView {
            card: shown.card(exercise, last_at),
            aliases: other_names(&shown, exercise),
            form: form(&shown, exercise),
            copied_from: source,
            deleted: exercise.origin == Origin::Deleted,
            warm_ups: self.has_warm_ups(&exercise.id)?,
        })
    }

    pub(crate) fn save_exercise(
        &mut self,
        id: &str,
        form: ExerciseForm,
        copied_from: Option<&str>,
    ) -> Result<Response, Failure> {
        let exercise = match self.checked_exercise(id, form, copied_from)? {
            Ok(exercise) => exercise,
            Err(wrong) => return Ok(Response::ExerciseProblems(wrong)),
        };
        let now = self.now_ms();
        self.store.save_exercise(&exercise, now)?;
        Ok(Response::Exercise(self.exercise(id)?))
    }

    /// The exercise as it would be saved, or what is wrong with it.
    pub(crate) fn checked_exercise(
        &self,
        id: &str,
        form: ExerciseForm,
        copied_from: Option<&str>,
    ) -> Result<Result<library::Exercise, Vec<ExerciseProblem>>, Failure> {
        let made = id.strip_prefix(OWN).is_some_and(|rest| !rest.trim().is_empty());
        if !made || id.len() > MAX_ID {
            return Err(bad(format!("{id:?} is not the id of an exercise of the lifter")));
        }
        let library = self.store.library()?;
        let before = library.own(id);
        let source = copied_from
            .and_then(|source| library.find(source, std::iter::empty()).and_then(Found::exercise));
        let exercise = match check(filled(id, form, before.or(source))?) {
            Ok(exercise) => exercise,
            Err(wrong) => return Ok(Err(wrong.into_iter().map(problem).collect())),
        };
        Ok(Ok(library::Exercise {
            aliases: before.map_or_else(Vec::new, |before| former_names(before, &exercise.names)),
            copied_from: match before {
                Some(before) => before.copied_from.clone(),
                None => source.map(|source| source.id.clone()),
            },
            ..exercise
        }))
    }

    pub(crate) fn delete_exercise(&mut self, id: &str) -> Result<ExerciseView, Failure> {
        if self.store.library()?.own(id).is_none() {
            return Err(bad(format!("the lifter has no exercise {id}")));
        }
        let now = self.now_ms();
        self.store.delete_exercise(id, now)?;
        self.exercise(id)
    }

    /// The ids of the milestone lifts the lifter chose.
    fn chosen_milestones(&self) -> Result<Vec<String>, Failure> {
        let Some(chosen) = self.store.setting(MILESTONES)? else { return Ok(Vec::new()) };
        serde_json::from_str(&chosen).map_err(|error| Failure::Storage {
            detail: format!("the milestone lifts are not a list: {error}"),
        })
    }

    /// The ids of the milestone lifts: those the lifter chose, or else those of the
    /// program, or else the big three.
    pub(crate) fn milestone_ids(
        &self,
        program: Option<&Program>,
        shown: &Shown,
    ) -> Result<Vec<String>, Failure> {
        let chosen = self.chosen_milestones()?;
        if !chosen.is_empty() {
            return Ok(chosen);
        }
        let of_program = program.map(|program| main_exercises(program, shown));
        Ok(of_program
            .filter(|found| !found.is_empty())
            .unwrap_or_else(|| DEFAULT_MILESTONES.map(str::to_string).to_vec()))
    }

    pub(crate) fn milestones(&self) -> Result<Milestones, Failure> {
        let shown = self.shown()?;
        let used = self.used(&shown)?;
        let running = self.current()?;
        let program = running.as_ref().map(|running| running.program.as_ref());
        let cards = self.milestone_ids(program, &shown)?.into_iter().filter_map(|id| {
            let used = used.get(&id);
            let last_at = used.and_then(|used| used.last_at);
            // Other devices never hear of a deleted exercise, so it is shown as they show it:
            // by its workouts, and not at all without one.
            match shown.library.find(&id, std::iter::empty()) {
                Some(Found::Exercise(known)) if known.origin != Origin::Deleted => {
                    Some(shown.card(known, last_at))
                }
                _ => Some(shown.card_of_unknown(&used?.exercise, last_at)),
            }
        });
        Ok(Milestones { exercises: cards.collect(), chosen: !self.chosen_milestones()?.is_empty() })
    }

    pub(crate) fn set_milestones(&mut self, exercises: &[String]) -> Result<(), Failure> {
        let shown = self.shown()?;
        let used = self.used(&shown)?;
        let mut chosen: Vec<&str> = Vec::new();
        for id in exercises {
            let known = shown.library.find(id, std::iter::empty()).and_then(Found::exercise);
            let id = match known {
                Some(known) => known.id.as_str(),
                None if used.contains_key(id) => id,
                None => return Err(bad(format!("there is no exercise {id}"))),
            };
            if !chosen.contains(&id) {
                chosen.push(id);
            }
        }
        // A list of texts always turns into text.
        let chosen = serde_json::to_string(&chosen).unwrap_or_default();
        let now = self.now_ms();
        self.store.set_setting(MILESTONES, &chosen, now)?;
        Ok(())
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn names(en: &str, zh: &str) -> Names {
        Names { en: en.into(), zh: zh.into() }
    }

    #[test]
    fn a_name_in_one_language_has_no_translation() {
        assert_eq!(text(&names("Sled", "")), Text::plain("Sled"));
        assert_eq!(text(&names("", "雪橇")), Text::plain("雪橇"));
        assert_eq!(text(&names("Sled", "雪橇")).in_language("zh"), "雪橇");
    }

    #[test]
    fn an_exercise_without_a_name_goes_by_its_id() {
        let core = Core::in_memory(|| 0.0).unwrap();
        assert_eq!(
            core.shown().unwrap().title(&Exercise::named("custom:sled", " ")),
            "custom:sled"
        );
    }

    #[test]
    fn an_exercise_keeps_the_names_it_had_once_each() {
        let mut before = library::built_in()[0].clone();
        before.names = names("Sled", "雪橇");
        before.aliases = vec!["Push".into(), "Sled".into(), "Prowler".into()];
        assert_eq!(former_names(&before, &names("Prowler", "")), ["Push", "Sled", "雪橇"]);
    }

    /// The form has no field for how the work is shared between the muscles.
    #[test]
    fn the_shares_of_the_muscles_stay_until_the_muscles_change() {
        let core = Core::in_memory(|| 0.0).unwrap();
        let shown = core.shown().unwrap();
        let mut base = library::built_in()[0].clone();
        base.muscles = library::Muscles {
            primary: vec![library::Muscle::Chest],
            secondary: vec![library::Muscle::Triceps],
            weights: [(library::Muscle::Chest, 0.7), (library::Muscle::Triceps, 0.3)].into(),
        };
        let mut form = form(&shown, &base);
        let kept = filled("own", form.clone(), Some(&base)).unwrap();
        assert_eq!(kept.muscles, base.muscles);
        form.secondary.clear();
        assert!(filled("own", form, Some(&base)).unwrap().muscles.weights.is_empty());
    }
}
