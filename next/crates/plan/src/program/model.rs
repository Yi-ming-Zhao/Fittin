//! `Program → Block → Week → Day → Slot → SetGroup`, with lifts and tracks beside them.
//!
//! * A **lift** has a max the lifter enters (or a share of another lift's max). Percentages
//!   in a slot refer to the max of the slot's lift.
//! * A **track** is something that moves from session to session: a working weight, and
//!   for ladders such as GZCLP a stage. Its rules look at what was lifted and change them.
//!   Slots that share a track share its weight.
//! * A slot either writes its own sets for that week, or takes them from its track's stage.

use std::collections::BTreeMap;

use fittin_core::{Kind, Ratio, Rpe, Weight};
use serde::{Deserialize, Serialize};

use super::sets::{Reps, Role, SetGroup, Sets};

/// Text with optional translations by language code (`zh`, `en`).
#[derive(Debug, Clone, PartialEq, Eq, Default, Serialize, Deserialize)]
pub struct Text {
    pub text: String,
    #[serde(default, skip_serializing_if = "BTreeMap::is_empty")]
    pub translations: BTreeMap<String, String>,
}

impl Text {
    pub fn plain(text: impl Into<String>) -> Self {
        Self { text: text.into(), translations: BTreeMap::new() }
    }

    /// The translation for `language`, or the original text.
    pub fn in_language(&self, language: &str) -> &str {
        self.translations.get(language).map_or(&self.text, String::as_str)
    }

    pub fn is_empty(&self) -> bool {
        self.text.is_empty() && self.translations.is_empty()
    }
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct Program {
    pub id: String,
    pub name: Text,
    #[serde(default, skip_serializing_if = "Text::is_empty")]
    pub description: Text,
    #[serde(default)]
    pub lifts: Vec<Lift>,
    #[serde(default)]
    pub tracks: Vec<Track>,
    pub blocks: Vec<Block>,
    pub at_end: AtEnd,
}

/// What happens after the last week of the last block. Nothing repeats by itself unless
/// the program says so.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum AtEnd {
    /// The program is over; the lifter gets a review.
    Finish,
    /// Start again at the first block, keeping maxes and tracks.
    Repeat,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct Lift {
    pub id: String,
    pub name: Text,
    pub max: MaxSource,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum MaxSource {
    /// The lifter enters it.
    Own(MaxKind),
    /// A share of another lift's max: a block pull at 90 % of the deadlift.
    OfLift { lift: String, share: Ratio },
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum MaxKind {
    TrainingMax,
    OneRepMax,
    /// The most the lifter can do for five reps. A program that starts from it must ask
    /// for this number by its name: a one-rep max in its place makes every set too heavy.
    FiveRepMax,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct Track {
    pub id: String,
    pub start: Start,
    /// At least one. A track without a ladder has a single stage.
    pub stages: Vec<Stage>,
}

/// The first working weight of a track.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum Start {
    /// The lifter chooses it.
    Ask,
    Weight(Weight),
    OfMax {
        lift: String,
        share: Ratio,
    },
    /// A share of another track's working weight, until this track is first used: from
    /// then on it has a weight of its own.
    OfTrack {
        track: String,
        share: Ratio,
    },
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct Stage {
    pub id: String,
    #[serde(default, skip_serializing_if = "String::is_empty")]
    pub name: String,
    /// The name in other languages.
    #[serde(default, skip_serializing_if = "BTreeMap::is_empty")]
    pub translations: BTreeMap<String, String>,
    /// The sets of a slot on this track that writes none of its own.
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub groups: Vec<SetGroup>,
    /// Checked in order after a session; the first whose condition holds is applied.
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub rules: Vec<Rule>,
}

impl Stage {
    /// What to call the stage: its name; without one, its work sets, as in "4×3+"; without
    /// those, its id.
    pub fn title(&self, language: &str) -> String {
        let name = self.translations.get(language).unwrap_or(&self.name);
        if !name.is_empty() {
            return name.clone();
        }
        let mut sets: Vec<(u32, Reps)> = Vec::new();
        for group in self.groups.iter().filter(|group| group.role == Role::Work) {
            let (Sets::Count(more) | Sets::UpTo(more)) = group.sets;
            match sets.last_mut() {
                // Equal sets, and a last one of as many reps as possible, are said once.
                Some((sets, reps)) if goes_on(*reps, group.reps) => {
                    (*sets, *reps) = (*sets + more, group.reps);
                }
                _ => sets.push((more, group.reps)),
            }
        }
        if sets.is_empty() {
            return self.id.clone();
        }
        let sets: Vec<String> = sets.iter().map(|(sets, reps)| format!("{sets}×{reps}")).collect();
        sets.join(" + ")
    }
}

/// Whether sets of `next` read as more of the sets before them: 2×5 and 1×5+ are 3×5+.
fn goes_on(before: Reps, next: Reps) -> bool {
    match (before, next) {
        (Reps::Fixed(reps), Reps::Amrap { min, cap: None }) => reps == min,
        _ => before == next,
    }
}

/// A rule may have no actions: it then only keeps the rules after it from being applied.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct Rule {
    pub when: When,
    pub then: Vec<Then>,
}

/// A condition on the work sets that were performed. A slot that was skipped, or has no
/// performed work set, fulfils none of them. Each set is compared with what was suggested
/// for it on that day; a set the lifter added has no such weight or reps to miss.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum When {
    /// Every planned work set was done with at least its reps, at no less than its weight.
    AllSetsDone,
    /// A planned work set was done with fewer reps or less weight, or not done.
    AnySetMissed,
    /// Every work set reached the top of its rep range, at no less than its weight.
    TopOfRange,
    /// The last work set that was done reached this many reps, at no less than its weight.
    LastSetReps { at_least: u32 },
    /// No work set was recorded harder than this, and at least one has an RPE.
    RpeAtMost(Rpe),
    /// No work set was recorded harder than its own target RPE. Sets without a target or
    /// without a recorded RPE say nothing against it.
    RpeAsPlanned,
    /// The reps of the work sets that were done, at no less than their weight, add up to
    /// the reps that were planned: one short set can be made up for in another.
    TotalRepsDone,
    /// Every session with a performed work set. As the last rule it is "otherwise".
    Always,
    /// Every one of these holds, and there is at least one.
    All(Vec<When>),
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum Then {
    Add(Weight),
    Subtract(Weight),
    /// The working weight times this share.
    Scale(Ratio),
    /// The working weight becomes this share of the heaviest work set of the session:
    /// after a test set the lifter chose, or to go on from what was lifted last time.
    TakeLifted(Ratio),
    GoToStage(String),
    /// Propose a higher max for a lift; used once the lifter accepts.
    RaiseMax {
        lift: String,
        by: Weight,
    },
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct Block {
    pub name: Text,
    pub weeks: Vec<Week>,
    /// Proposed when the block is completed, each with its reason.
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub review: Vec<MaxChange>,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct MaxChange {
    pub lift: String,
    pub add: Weight,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct Week {
    #[serde(default, skip_serializing_if = "Text::is_empty")]
    pub name: Text,
    #[serde(default)]
    pub kind: WeekKind,
    pub days: Vec<Day>,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Default, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum WeekKind {
    #[default]
    Normal,
    Deload,
    Taper,
    Test,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct Day {
    pub name: Text,
    /// How long the day takes, when the program says so itself.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub minutes: Option<u32>,
    pub slots: Vec<Slot>,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct Slot {
    pub exercise: Exercise,
    /// The lift whose max percentages refer to.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub lift: Option<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub track: Option<String>,
    /// Empty: the sets come from the track's stage.
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub sets: Vec<SetGroup>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub rest_seconds: Option<u32>,
    #[serde(default, skip_serializing_if = "Text::is_empty")]
    pub note: Text,
    /// Rules for this slot in this week. When there are any, they are checked after the
    /// session in place of the rules of the track's stage, and only for this slot's sets.
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub rules: Vec<Rule>,
    /// Slots of a day with the same label are done in turns.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub superset: Option<String>,
    /// What the slot is for, as a short label: "T1", "Main", "Accessory". Only shown.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub tier: Option<String>,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct Exercise {
    /// The exercise's key in the library.
    pub id: String,
    pub name: Text,
    /// What the program loads it with, when it says so: a curl with dumbbells. The library
    /// knows the usual equipment.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub equipment: Option<Kind>,
}

impl Exercise {
    /// An exercise the program says nothing special about.
    pub fn named(id: impl Into<String>, name: impl Into<String>) -> Self {
        Self { id: id.into(), name: Text::plain(name), equipment: None }
    }

    /// Everything it is called: the text and its translations.
    pub fn names(&self) -> impl Iterator<Item = &str> {
        let translations = self.name.translations.values();
        std::iter::once(&self.name.text).chain(translations).map(String::as_str)
    }
}
