//! What an exercise the lifter made must have. The limits are those of 1.x, which syncs
//! the same exercises.

use std::collections::BTreeSet;

use crate::exercise::Exercise;

pub const MAX_NAME: usize = 80;
/// In the unit of the step.
pub const MAX_STEP: f64 = 25.0;
pub const MAX_TAGS: usize = 20;
pub const MAX_TAG: usize = 32;
pub const MAX_TECHNIQUES: usize = 6;
/// Former names that are kept.
pub const MAX_ALIASES: usize = 20;

#[derive(Debug, Clone, Copy, PartialEq, Eq, thiserror::Error)]
pub enum Wrong {
    #[error("an exercise needs a name")]
    NoName,
    #[error("a name has at most {MAX_NAME} characters, on one line")]
    Name,
    #[error("the step is more than 0 and at most {MAX_STEP}")]
    Step,
    #[error("an exercise needs a muscle it trains first of all")]
    NoMuscle,
    #[error("a muscle is named twice")]
    MuscleTwice,
    #[error("at most {MAX_TECHNIQUES} techniques, each once")]
    Techniques,
    #[error("at most {MAX_TAGS} tags of at most {MAX_TAG} characters")]
    Tags,
}

/// The exercise as it is kept: names without spaces around them, tags in small letters
/// with `-` for a space, each once. Or everything that is wrong with it.
pub fn check(mut exercise: Exercise) -> Result<Exercise, Vec<Wrong>> {
    let names = &mut exercise.names;
    names.en = names.en.trim().to_string();
    names.zh = names.zh.trim().to_string();
    let tags: BTreeSet<String> = exercise.tags.iter().map(|tag| tidy(tag)).collect();
    exercise.tags = tags.into_iter().filter(|tag| !tag.is_empty()).collect();

    let mut wrong = Vec::new();
    let mut need = |fine: bool, problem: Wrong| {
        if !fine {
            wrong.push(problem);
        }
    };
    need(exercise.names.all().next().is_some(), Wrong::NoName);
    need(exercise.names.all().all(is_name), Wrong::Name);
    let step = exercise.step.value();
    need(step > 0.0 && step <= MAX_STEP, Wrong::Step);
    need(!exercise.muscles.primary.is_empty(), Wrong::NoMuscle);
    need(each_once(exercise.muscles.all()), Wrong::MuscleTwice);
    let techniques = &exercise.execution.techniques;
    need(techniques.len() <= MAX_TECHNIQUES && each_once(techniques), Wrong::Techniques);
    let short = exercise.tags.iter().all(|tag| tag.chars().count() <= MAX_TAG);
    need(exercise.tags.len() <= MAX_TAGS && short, Wrong::Tags);
    if wrong.is_empty() { Ok(exercise) } else { Err(wrong) }
}

fn tidy(tag: &str) -> String {
    tag.to_lowercase().split_whitespace().collect::<Vec<_>>().join("-")
}

fn is_name(name: &str) -> bool {
    name.chars().count() <= MAX_NAME && !name.chars().any(char::is_control)
}

fn each_once<T: Ord>(items: impl IntoIterator<Item = T>) -> bool {
    let mut seen = BTreeSet::new();
    items.into_iter().all(|item| seen.insert(item))
}
