use std::collections::HashMap;
use std::sync::LazyLock;

use fittin_core::Kind;

use crate::built_in::{Choice, built_in, choices};
use crate::exercise::{Exercise, Names, Origin};
use crate::words::{Muscle, kind_labels};

/// What an id or a name stands for.
#[derive(Debug, Clone, Copy, PartialEq)]
pub enum Found<'a> {
    Exercise(&'a Exercise),
    /// The program leaves the exercise to the lifter.
    Choice(&'a Choice),
}

impl<'a> Found<'a> {
    pub fn exercise(self) -> Option<&'a Exercise> {
        match self {
            Self::Exercise(exercise) => Some(exercise),
            Self::Choice(_) => None,
        }
    }

    pub fn id(self) -> &'a str {
        match self {
            Self::Exercise(exercise) => &exercise.id,
            Self::Choice(choice) => &choice.id,
        }
    }

    pub fn names(self) -> &'a Names {
        match self {
            Self::Exercise(exercise) => &exercise.names,
            Self::Choice(choice) => &choice.names,
        }
    }

    /// What to call it while training and in lists.
    pub fn short_name(self, language: &str) -> &'a str {
        match self {
            Self::Exercise(exercise) => exercise.short_name(language),
            Self::Choice(choice) => choice.names.or_short(&choice.short, language),
        }
    }

    /// Whether this is one of its names, however it is written.
    pub fn is_called(self, name: &str) -> bool {
        let (short, aliases) = match self {
            Self::Exercise(exercise) => (&exercise.short, &exercise.aliases),
            Self::Choice(choice) => (&choice.short, &choice.aliases),
        };
        let name = key(name);
        let aliases = aliases.iter().map(String::as_str);
        self.names().all().chain(short.all()).chain(aliases).any(|own| key(own) == name)
    }
}

/// A name or id without what people write differently: capitals, spaces and signs.
pub fn key(text: &str) -> String {
    text.chars().filter(|c| c.is_alphanumeric()).flat_map(char::to_lowercase).collect()
}

/// Everything the built-in exercises and choices are known by. No two share a key.
static KEYS: LazyLock<HashMap<String, Found<'static>>> = LazyLock::new(|| {
    let exercises = built_in()
        .iter()
        .map(|it| (Found::Exercise(it), [&it.names, &it.short], [&it.aliases, &it.legacy_ids]));
    let choices = choices()
        .iter()
        .map(|it| (Found::Choice(it), [&it.names, &it.short], [&it.aliases, &it.legacy_ids]));
    let mut keys = HashMap::new();
    for (found, names, others) in exercises.chain(choices) {
        let names = names.into_iter().flat_map(Names::all);
        let others = others.into_iter().flatten().map(String::as_str);
        for text in names.chain(others).chain([found.id()]) {
            keys.insert(key(text), found);
        }
    }
    keys
});

/// What a search asks for. Everything that is given must hold.
#[derive(Debug, Clone, Copy, Default)]
pub struct Filter<'a> {
    /// Words in any order, English or Chinese.
    pub query: &'a str,
    pub equipment: Option<Kind>,
    /// Trained by the exercise, first of all or also.
    pub muscle: Option<Muscle>,
}

/// How well an exercise answers a search. The best comes first.
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord)]
pub enum Fit {
    /// The search is its name.
    Name,
    /// Its names have every word of the search.
    PartOfName,
    /// Some of the words are about it: its muscles, its equipment, a tag.
    About,
}

impl Fit {
    /// How well something with these names answers `query`.
    pub fn of_names<'a>(query: &str, names: impl Iterator<Item = &'a str>) -> Option<Self> {
        let names: Vec<String> = names.map(key).collect();
        if names.contains(&key(query)) {
            return Some(Self::Name);
        }
        words(query)
            .all(|word| names.iter().any(|name| name.contains(&word)))
            .then_some(Self::PartOfName)
    }
}

fn words(query: &str) -> impl Iterator<Item = String> {
    query.split_whitespace().map(key).filter(|word| !word.is_empty())
}

/// What else an exercise is found by.
fn about(exercise: &Exercise) -> impl Iterator<Item = &str> {
    let done = &exercise.execution;
    let labels = [
        kind_labels(exercise.equipment),
        exercise.movement.labels(),
        exercise.load.labels(),
        done.laterality.labels(),
        done.grip.labels(),
        done.position.labels(),
        done.measurement.labels(),
    ];
    let labels = labels
        .into_iter()
        .chain(exercise.muscles.all().map(Muscle::labels))
        .chain(done.techniques.iter().map(|technique| technique.labels()))
        .chain(done.variation.map(|variation| variation.labels()));
    let labels: Vec<&'static str> = labels.flatten().collect();
    labels.into_iter().chain(exercise.tags.iter().map(String::as_str))
}

fn fit(exercise: &Exercise, filter: &Filter) -> Option<Fit> {
    if filter.equipment.is_some_and(|kind| kind != exercise.equipment)
        || filter.muscle.is_some_and(|muscle| !exercise.muscles.all().any(|it| it == muscle))
    {
        return None;
    }
    Fit::of_names(filter.query, exercise.all_names()).or_else(|| {
        let texts: Vec<String> = exercise.all_names().chain(about(exercise)).map(key).collect();
        words(filter.query)
            .all(|word| texts.iter().any(|text| text.contains(&word)))
            .then_some(Fit::About)
    })
}

/// The built-in exercises and the lifter's own.
#[derive(Debug, Clone, Default)]
pub struct Library {
    own: Vec<Exercise>,
}

impl Library {
    /// `own`: the exercises the lifter made, also those that were deleted.
    pub fn new(own: Vec<Exercise>) -> Self {
        Self { own }
    }

    /// The exercises the lifter made, also the deleted ones.
    pub fn all_own(&self) -> &[Exercise] {
        &self.own
    }

    /// The lifter's own exercise with this id, also when it was deleted.
    pub fn own(&self, id: &str) -> Option<&Exercise> {
        self.own.iter().find(|exercise| exercise.id == id)
    }

    /// What a program or an old workout means by `id`, which it calls `names`. The id
    /// says it when it is known. An id made up by 1.x (`custom:hammercurl`) says nothing,
    /// so then a name decides.
    pub fn find<'a, 'b>(
        &'a self,
        id: &'b str,
        names: impl Iterator<Item = &'b str>,
    ) -> Option<Found<'a>> {
        if let Some(own) = self.own(id) {
            return Some(Found::Exercise(own));
        }
        let id = id.strip_prefix("custom:").unwrap_or(id);
        let mut choice = None;
        for text in std::iter::once(id).chain(names) {
            match KEYS.get(&key(text)) {
                Some(found @ Found::Exercise(_)) => return Some(*found),
                // The lifter may have named an exercise in the place of the choice.
                Some(found) => choice = choice.or(Some(*found)),
                None => {}
            }
        }
        choice
    }

    /// The exercises that answer the filter, and how well. Deleted ones are left out.
    pub fn search<'a>(&'a self, filter: &'a Filter) -> impl Iterator<Item = (Fit, &'a Exercise)> {
        let own = self.own.iter().filter(|exercise| exercise.origin != Origin::Deleted);
        built_in().iter().chain(own).filter_map(|exercise| Some((fit(exercise, filter)?, exercise)))
    }
}
