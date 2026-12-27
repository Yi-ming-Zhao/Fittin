//! What a slot asks for, one group of equal sets at a time, and its text form.
//!
//! The text form and the grid in the app are two views of these types: anything that can
//! be typed can be shown in the grid, and the other way round.
//!
//! ```text
//! wu 1x5 50%, wu 1x3 70%, 1x1 @8, 4x3 -10%
//! ```
//!
//! | Text | Meaning |
//! |---|---|
//! | `3x5` | 3 sets of 5, the lifter chooses the weight |
//! | `3x8-12` | 8 to 12 reps |
//! | `1x5+` | as many reps as possible, at least 5 |
//! | `1x5-10+` | as many as possible, at least 5, stop at 10 |
//! | `3x30s` | 30 seconds |
//! | `<=6x3 @9` | sets of 3 until one reaches RPE 9, at most 6 |
//! | `3x5 85%` | 85 % of the max of the slot's lift |
//! | `1x1 @8` | the weight for a single at RPE 8 |
//! | `3x5 76% @7` | 76 %, expected to feel like RPE 7 |
//! | `4x3 -10%` | 10 % less than the top set lifted today |
//! | `4x3 -10%/-12%` | the same, but 12 % less when the top set was RPE 9 or more |
//! | `4x3 75% r-10%/-12%` | 75 % of the max; once the top set is rated, less than that |
//! | `3x10 w` | the slot's working weight, which its rules move |
//! | `2x5 60%w` | 60 % of the working weight |
//! | `3x5 100kg`, `3x5 225lb` | that weight |
//! | `wu ...` | a warm-up group |
//! | `3x8 w > 8 -25% > 10 15kg` | each set goes on at once: 8 more with 25 % less, then 10 more with 15 kg |

use std::fmt;

use fittin_core::{Ratio, Rpe, Weight};
use serde::{Deserialize, Serialize};

pub const MAX_SETS: u32 = 99;
pub const MAX_REPS: u32 = 999;
pub const MAX_SECONDS: u32 = 3600;
/// The most drops after one set, as in 1.7.
pub const MAX_DROPS: usize = 20;
/// What may be written after a number with a space in between.
const UNITS: [&str; 5] = ["kg", "lb", "lbs", "%", "%w"];

#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, Default, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum Role {
    Warmup,
    #[default]
    Work,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum Sets {
    Count(u32),
    /// Repeat until a set reaches the group's RPE, and at most this many sets.
    UpTo(u32),
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum Reps {
    Fixed(u32),
    Range {
        min: u32,
        max: u32,
    },
    /// As many as possible, at least `min`, and no more than `cap` when there is one.
    Amrap {
        min: u32,
        cap: Option<u32>,
    },
    Seconds(u32),
}

/// How the weight of a group is found.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum Load {
    /// Nothing is said about the weight. With an RPE on the group, the weight for that RPE
    /// is suggested when a one-rep max is known; otherwise the lifter chooses.
    Open,
    Fixed(Weight),
    /// A share of the max of the slot's lift.
    OfMax(Ratio),
    /// A share of the heaviest work set of this slot lifted today, which comes before.
    OfTopSet(Ratio),
    /// A share of the slot's working weight.
    OfWorking(Ratio),
}

/// Reps that follow a set without a rest, with less weight. Part of that set, not one of
/// its own.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, Serialize, Deserialize)]
pub struct Drop {
    pub reps: u32,
    pub load: DropLoad,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum DropLoad {
    /// A share of the weight just before it.
    OfBefore(Ratio),
    Fixed(Weight),
}

/// Shares of a top set that the lifter rated; the second one is for a hard top set. In text
/// it is `-10%/-12%` for a back-off of 10% until then, and with an r in front next to any
/// other load: `75% r-10%/-12%`. 1.7.1 had this as the rule `88-90/v1`.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, Serialize, Deserialize)]
pub struct Rated {
    pub share: Ratio,
    pub hard: Ratio,
}

impl Rated {
    /// Hard is this RPE, or more.
    pub const HARD: f64 = 9.0;

    pub fn after(self, top_set: Rpe) -> Ratio {
        if top_set.value() >= Self::HARD { self.hard } else { self.share }
    }
}

/// Equal sets: `4x3 -10%`.
#[derive(Debug, Clone, PartialEq, Eq, Hash, Serialize, Deserialize)]
pub struct SetGroup {
    #[serde(default)]
    pub role: Role,
    pub sets: Sets,
    pub reps: Reps,
    pub load: Load,
    /// What the sets weigh once the top set before them is rated. Until then `load` counts.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub rated: Option<Rated>,
    /// How hard the sets should be. With [`Load::Open`] it also chooses the weight.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub rpe: Option<Rpe>,
    /// What follows each of the sets.
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub drops: Vec<Drop>,
}

/// Why a group is not allowed. The same checks run for typed text and for stored programs.
#[derive(Debug, Clone, Copy, PartialEq, Eq, thiserror::Error)]
pub enum GroupProblem {
    #[error("the number of sets must be from 1 to {MAX_SETS}")]
    Sets,
    #[error("reps must be from 1 to {MAX_REPS}")]
    Reps,
    #[error("seconds must be from 1 to {MAX_SECONDS}")]
    Seconds,
    #[error("the lower number of reps must be below the upper one")]
    RepRange,
    #[error("a percentage must be above 0")]
    ZeroShare,
    #[error("a back-off must be lighter than the top set")]
    BackOffNotLighter,
    #[error("sets \"until an RPE\" need the RPE")]
    UpToWithoutRpe,
    #[error("a set has at most {MAX_DROPS} drops")]
    TooManyDrops,
    #[error("a drop must be lighter than what comes before it")]
    DropNotLighter,
}

impl SetGroup {
    /// Whether the weight follows a top set, always or once that is rated. Such a set is no
    /// top set itself.
    pub fn follows_top_set(&self) -> bool {
        self.rated.is_some() || matches!(self.load, Load::OfTopSet(_))
    }

    /// The first problem with this group on its own, if any.
    pub fn problem(&self) -> Option<GroupProblem> {
        let (Sets::Count(sets) | Sets::UpTo(sets)) = self.sets;
        if !(1..=MAX_SETS).contains(&sets) {
            return Some(GroupProblem::Sets);
        }
        if matches!(self.sets, Sets::UpTo(_)) && self.rpe.is_none() {
            return Some(GroupProblem::UpToWithoutRpe);
        }
        let reps_ok = |reps: u32| (1..=MAX_REPS).contains(&reps);
        match self.reps {
            Reps::Fixed(reps) | Reps::Amrap { min: reps, cap: None } if !reps_ok(reps) => {
                return Some(GroupProblem::Reps);
            }
            Reps::Range { min, max } | Reps::Amrap { min, cap: Some(max) } => {
                if !reps_ok(min) || !reps_ok(max) {
                    return Some(GroupProblem::Reps);
                }
                if min >= max {
                    return Some(GroupProblem::RepRange);
                }
            }
            Reps::Seconds(seconds) if !(1..=MAX_SECONDS).contains(&seconds) => {
                return Some(GroupProblem::Seconds);
            }
            _ => {}
        }
        match self.load {
            Load::OfMax(share) | Load::OfWorking(share) | Load::OfTopSet(share)
                if share.millionths() == 0 =>
            {
                return Some(GroupProblem::ZeroShare);
            }
            Load::OfTopSet(share) if share >= Ratio::ONE => {
                return Some(GroupProblem::BackOffNotLighter);
            }
            _ => {}
        }
        if let Some(Rated { share, hard }) = self.rated {
            if hard.millionths() == 0 {
                return Some(GroupProblem::ZeroShare);
            }
            if hard >= share || share >= Ratio::ONE {
                return Some(GroupProblem::BackOffNotLighter);
            }
        }
        if self.drops.len() > MAX_DROPS {
            return Some(GroupProblem::TooManyDrops);
        }
        self.drops.iter().find_map(|drop| match drop.load {
            _ if !reps_ok(drop.reps) => Some(GroupProblem::Reps),
            DropLoad::OfBefore(share) if share.millionths() == 0 => Some(GroupProblem::ZeroShare),
            DropLoad::OfBefore(share) if share >= Ratio::ONE => Some(GroupProblem::DropNotLighter),
            _ => None,
        })
    }
}

impl fmt::Display for Reps {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Fixed(reps) => write!(f, "{reps}"),
            Self::Range { min, max } => write!(f, "{min}-{max}"),
            Self::Amrap { min, cap: None } => write!(f, "{min}+"),
            Self::Amrap { min, cap: Some(cap) } => write!(f, "{min}-{cap}+"),
            Self::Seconds(seconds) => write!(f, "{seconds}s"),
        }
    }
}

impl fmt::Display for SetGroup {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        if self.role == Role::Warmup {
            f.write_str("wu ")?;
        }
        match self.sets {
            Sets::Count(sets) => write!(f, "{sets}x")?,
            Sets::UpTo(sets) => write!(f, "<={sets}x")?,
        }
        write!(f, "{}", self.reps)?;
        let one_word_for_both =
            self.rated.is_some_and(|rated| self.load == Load::OfTopSet(rated.share));
        match self.load {
            Load::Open => {}
            Load::Fixed(weight) => write!(f, " {}", one_word(weight))?,
            Load::OfMax(share) => write!(f, " {share}")?,
            // A share above the whole is refused by `problem`; it prints as no back-off.
            Load::OfTopSet(_) if one_word_for_both => f.write_str(" ")?,
            Load::OfTopSet(share) => write!(f, " -{}", share.rest().unwrap_or(Ratio::ONE))?,
            Load::OfWorking(share) if share == Ratio::ONE => f.write_str(" w")?,
            Load::OfWorking(share) => write!(f, " {share}w")?,
        }
        if let Some(Rated { share, hard }) = self.rated {
            let less = |share: Ratio| share.rest().unwrap_or(Ratio::ONE);
            let sign = if one_word_for_both { "" } else { " r" };
            write!(f, "{sign}-{}/-{}", less(share), less(hard))?;
        }
        if let Some(rpe) = self.rpe {
            write!(f, " @{rpe}")?;
        }
        for drop in &self.drops {
            write!(f, " > {}", drop.reps)?;
            match drop.load {
                DropLoad::OfBefore(share) => {
                    write!(f, " -{}", share.rest().unwrap_or(Ratio::ONE))?;
                }
                DropLoad::Fixed(weight) => write!(f, " {}", one_word(weight))?,
            }
        }
        Ok(())
    }
}

/// `102.5kg`
fn one_word(weight: Weight) -> String {
    weight.to_string().replace(' ', "")
}

/// The groups of a slot, separated by commas.
pub fn print(groups: &[SetGroup]) -> String {
    groups.iter().map(SetGroup::to_string).collect::<Vec<_>>().join(", ")
}

/// Where and why typed text is not a list of groups.
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
#[error("group {group}: {problem}")]
pub struct TextError {
    /// Which group, counted from 1.
    pub group: usize,
    /// Where in the text, in characters counted from 1: the word that is wrong, or the
    /// place where one is missing.
    pub column: usize,
    pub problem: TextProblem,
}

#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
pub enum TextProblem {
    #[error("nothing is written")]
    Empty,
    #[error("\"{0}\" is not sets x reps, like 3x5")]
    NotSetsByReps(String),
    #[error("\"{0}\" is not a number of reps: use 5, 8-12, 5+, 5-10+ or 30s")]
    NotReps(String),
    #[error("\"{0}\" is not a load: use 85%, -10%, w, 60%w, 100kg or 225lb")]
    NotALoad(String),
    #[error("\"{0}\" is not an RPE: use @8 or @8.5")]
    NotAnRpe(String),
    #[error("the name of an exercise goes before the sets, with a colon after it")]
    NoExercise,
    #[error("a group has one load and one RPE, and \"{0}\" is one more")]
    TooMuch(String),
    #[error("\"{0}\" is not a drop: write the reps and then -25% or 15kg after the >")]
    NotADrop(String),
    #[error(transparent)]
    Group(#[from] GroupProblem),
}

/// Reads groups separated by commas. Letters may be upper case, `×` may stand for `x`, and
/// `lbs` for `lb`. [`print`] writes the one standard spelling.
pub fn parse(text: &str) -> Result<Vec<SetGroup>, TextError> {
    let mut before = 0;
    let mut groups = Vec::new();
    for (index, part) in text.split(',').enumerate() {
        groups.push(parse_group(part).map_err(|(at, problem)| TextError {
            group: index + 1,
            column: before + at + 1,
            problem,
        })?);
        before += part.chars().count() + 1;
    }
    Ok(groups)
}

/// How many characters come before something in the text of its group.
type At = usize;

/// The words of a group in lower case, each with its place. "100 kg", "85 %" and "-10 %"
/// are one word each.
fn words(text: &str) -> Vec<(At, String)> {
    let mut words: Vec<(At, String)> = Vec::new();
    let mut inside = false;
    for (at, c) in text.chars().enumerate() {
        if c.is_whitespace() {
            inside = false;
            continue;
        }
        // The sign between a set and its drops is a word of its own.
        if c == '>' {
            words.push((at, c.to_string()));
            inside = false;
            continue;
        }
        match words.last_mut() {
            Some((_, word)) if inside => word.push(c),
            _ => words.push((at, c.to_string())),
        }
        inside = true;
    }
    let mut joined: Vec<(At, String)> = Vec::new();
    for (at, word) in words {
        let word = word.to_lowercase().replace('×', "x");
        match joined.last_mut() {
            Some((_, last)) if UNITS.contains(&word.as_str()) && is_amount(last) => {
                last.push_str(&word);
            }
            _ => joined.push((at, word)),
        }
    }
    joined
}

/// `85`, or `-10` for so much less.
fn is_amount(word: &str) -> bool {
    decimal(word.strip_prefix('-').unwrap_or(word)).is_some()
}

fn parse_group(text: &str) -> Result<SetGroup, (At, TextProblem)> {
    let words = words(text);
    let (role, words) = match words.split_first() {
        Some(((_, word), rest)) if word == "wu" => (Role::Warmup, rest),
        _ => (Role::Work, words.as_slice()),
    };
    let end = text.chars().count();
    let mut parts = words.split(|(_, word)| word == ">");
    let Some(((start, first), rest)) = parts.next().and_then(<[_]>::split_first) else {
        return Err((words.first().map_or(end, |(at, _)| *at), TextProblem::Empty));
    };
    let not_sets = || (*start, TextProblem::NotSetsByReps(first.clone()));
    let (sets, reps) = first.split_once('x').ok_or_else(not_sets)?;
    let reps_at = start + sets.chars().count() + 1;
    let sets = match sets.strip_prefix("<=") {
        Some(most) => Sets::UpTo(number(most).ok_or_else(not_sets)?),
        None => Sets::Count(number(sets).ok_or_else(not_sets)?),
    };
    let reps = parse_reps(reps).ok_or_else(|| (reps_at, TextProblem::NotReps(reps.to_string())))?;

    let (mut load, mut rpe, mut rated) = (None, None, None);
    for (at, word) in rest {
        let wrong = |problem: fn(String) -> TextProblem| (*at, problem(word.clone()));
        let one_more = if let Some(value) = word.strip_prefix('@') {
            let parsed = decimal(value).and_then(Rpe::new);
            rpe.replace(parsed.ok_or_else(|| wrong(TextProblem::NotAnRpe))?).is_some()
        } else if let Some((share, hard)) = word.split_once('/') {
            let (share, next_to_load) = match share.strip_prefix('r') {
                Some(share) => (share, true),
                None => (share, false),
            };
            let parsed = less(share).zip(less(hard)).map(|(share, hard)| Rated { share, hard });
            let parsed = parsed.ok_or_else(|| wrong(TextProblem::NotALoad))?;
            let back_off = (*at, Load::OfTopSet(parsed.share));
            rated.replace((*at, parsed)).is_some()
                || !next_to_load && load.replace(back_off).is_some()
        } else {
            let parsed = parse_load(word).ok_or_else(|| wrong(TextProblem::NotALoad))?;
            load.replace((*at, parsed)).is_some()
        };
        if one_more {
            return Err(wrong(TextProblem::TooMuch));
        }
    }
    let (load_at, load) = load.unwrap_or((*start, Load::Open));
    let (rated_at, rated) = rated.unzip();
    let load_at = rated_at.unwrap_or(load_at);
    let drops = parts.map(|drop| parse_drop(drop, end)).collect::<Result<_, _>>()?;
    let group = SetGroup { role, sets, reps, load, rated, rpe, drops };
    let at = |problem| match problem {
        GroupProblem::ZeroShare | GroupProblem::BackOffNotLighter => load_at,
        GroupProblem::Reps | GroupProblem::RepRange | GroupProblem::Seconds => reps_at,
        GroupProblem::Sets
        | GroupProblem::UpToWithoutRpe
        | GroupProblem::TooManyDrops
        | GroupProblem::DropNotLighter => *start,
    };
    match group.problem() {
        Some(problem) => Err((at(problem), problem.into())),
        None => Ok(group),
    }
}

/// The words after a `>`: reps and a weight. `end` is where something is missing after the
/// last one.
fn parse_drop(words: &[(At, String)], end: usize) -> Result<Drop, (At, TextProblem)> {
    let wrong = |(at, word): &(At, String)| (*at, TextProblem::NotADrop(word.clone()));
    let missing = || (end, TextProblem::Empty);
    let first = words.first().ok_or_else(missing)?;
    let reps = number(&first.1).ok_or_else(|| wrong(first))?;
    let second = words.get(1).ok_or_else(missing)?;
    let load = match parse_load(&second.1) {
        Some(Load::OfTopSet(share)) => DropLoad::OfBefore(share),
        Some(Load::Fixed(weight)) => DropLoad::Fixed(weight),
        _ => return Err(wrong(second)),
    };
    match words.get(2) {
        Some(more) => Err(wrong(more)),
        None => Ok(Drop { reps, load }),
    }
}

/// Digits only: no sign, no spaces, and short enough not to overflow.
fn number(text: &str) -> Option<u32> {
    (!text.is_empty() && text.len() <= 6 && text.bytes().all(|b| b.is_ascii_digit()))
        .then(|| text.parse().ok())
        .flatten()
}

/// Digits with at most one point: `8`, `8.5`, `102.5`.
fn decimal(text: &str) -> Option<f64> {
    let (whole, part) = text.split_once('.').unwrap_or((text, "0"));
    let digits = |text: &str| !text.is_empty() && text.bytes().all(|b| b.is_ascii_digit());
    (digits(whole) && digits(part) && text.len() <= 12).then(|| text.parse().ok()).flatten()
}

fn parse_reps(text: &str) -> Option<Reps> {
    if let Some(seconds) = text.strip_suffix('s') {
        return number(seconds).map(Reps::Seconds);
    }
    let (text, amrap) = match text.strip_suffix('+') {
        Some(rest) => (rest, true),
        None => (text, false),
    };
    let (min, max) = match text.split_once('-') {
        Some((min, max)) => (number(min)?, Some(number(max)?)),
        None => (number(text)?, None),
    };
    Some(match (amrap, max) {
        (true, cap) => Reps::Amrap { min, cap },
        (false, Some(max)) => Reps::Range { min, max },
        (false, None) => Reps::Fixed(min),
    })
}

/// `-10%`, as what is left.
fn less(word: &str) -> Option<Ratio> {
    match parse_load(word) {
        Some(Load::OfTopSet(share)) => Some(share),
        _ => None,
    }
}

fn parse_load(word: &str) -> Option<Load> {
    if word == "w" {
        return Some(Load::OfWorking(Ratio::ONE));
    }
    for (unit, make) in
        [("kg", Weight::kg as fn(f64) -> Option<Weight>), ("lbs", Weight::lbs), ("lb", Weight::lbs)]
    {
        if let Some(value) = word.strip_suffix(unit) {
            return decimal(value).and_then(make).map(Load::Fixed);
        }
    }
    if let Some(share) = word.strip_suffix("%w") {
        return decimal(share).and_then(Ratio::percent).map(Load::OfWorking);
    }
    let share = word.strip_suffix('%')?;
    match share.strip_prefix('-') {
        Some(less) => decimal(less).and_then(Ratio::percent)?.rest().map(Load::OfTopSet),
        None => decimal(share).and_then(Ratio::percent).map(Load::OfMax),
    }
}
