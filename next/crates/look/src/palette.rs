//! A palette the lifter made, and what must be true of it.

use std::collections::BTreeMap;
use std::fmt;

use serde::{Deserialize, Serialize};

use crate::color::Color;

/// The palettes that come with the app, by the ids 1.x saved. The lifter's own take their
/// fonts and shapes from one of them.
pub const BUILT_IN: [&str; 8] = [
    "obsidianBrass",
    "midnightCobalt",
    "bordeauxVelvet",
    "porcelainInk",
    "espressoEmber",
    "graphiteOrchid",
    "inkSaffron",
    "oliveManuscript",
];
/// The one a new lifter sees.
pub const DEFAULT: &str = BUILT_IN[0];
/// What the ids of the lifter's own palettes start with, as in 1.x.
pub const OWN: &str = "user-palette:";
pub const MAX_NAME: usize = 48;
const MAX_ID: usize = 120;

/// What a colour is for. The other colours of the app are mixed from these.
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Hash, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub enum Part {
    Background,
    /// Cards and sheets.
    Surface,
    Foreground,
    MutedForeground,
    Accent,
    /// Text on the accent.
    AccentInk,
    Strength,
    Cardio,
    Success,
    Warning,
    Danger,
}

impl Part {
    pub const ALL: [Self; 11] = [
        Self::Background,
        Self::Surface,
        Self::Foreground,
        Self::MutedForeground,
        Self::Accent,
        Self::AccentInk,
        Self::Strength,
        Self::Cardio,
        Self::Success,
        Self::Warning,
        Self::Danger,
    ];
}

/// The document of 1.x.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct Palette {
    pub id: String,
    pub name: String,
    pub brightness: Brightness,
    pub colors: BTreeMap<Part, Color>,
    /// The built-in palette whose fonts and shapes it has.
    #[serde(default = "default_base")]
    pub base_palette_key: String,
}

fn default_base() -> String {
    DEFAULT.to_string()
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub enum Brightness {
    Dark,
    Light,
}

/// Not something a lifter can type: the app or a file is wrong.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum NotAPalette {
    Id,
    Base,
    /// A colour is missing.
    Missing(Part),
}

impl fmt::Display for NotAPalette {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Id => write!(f, "the id of a palette starts with {OWN}"),
            Self::Base => write!(f, "the base is not a palette of the app"),
            Self::Missing(part) => write!(f, "the palette has no colour for {part:?}"),
        }
    }
}

/// What must be true of a palette.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Rule {
    /// It has a name of at most [`MAX_NAME`] characters on one line.
    Name,
    /// `text` can be read on `on`.
    Readable { text: Part, on: Part },
    /// Strength and cardio are told apart in charts.
    Apart,
    /// The colour is neither cyan nor teal.
    Hue(Part),
}

/// What became of one rule.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Check {
    pub rule: Rule,
    /// The contrast, or how far apart the colours are. `needed` is the least of it.
    pub found: f64,
    pub needed: f64,
    pub passes: bool,
    /// The colour nearest to the chosen one that would pass, for the part it is about.
    pub fix: Option<(Part, Color)>,
}

/// Text needs more contrast than large marks (WCAG 2, level AA).
const TEXT: f64 = 4.5;
const MARKS: f64 = 3.0;
const APART: f64 = 0.22;

/// The pairs that are looked at. The first colour is the one a fix changes.
const READABLE: [(Part, Part, f64); 9] = [
    (Part::Foreground, Part::Background, TEXT),
    (Part::Foreground, Part::Surface, TEXT),
    (Part::MutedForeground, Part::Background, MARKS),
    (Part::AccentInk, Part::Accent, TEXT),
    (Part::Strength, Part::Surface, MARKS),
    (Part::Cardio, Part::Surface, MARKS),
    (Part::Success, Part::Surface, MARKS),
    (Part::Warning, Part::Surface, MARKS),
    (Part::Danger, Part::Surface, MARKS),
];

/// The nearest colour that can be read on `on`: a little more white or black at a time.
fn readable(color: Color, on: Color, needed: f64) -> Option<Color> {
    const STEPS: u32 = 64;
    (1..=STEPS).find_map(|step| {
        let way = f64::from(step) / f64::from(STEPS);
        [Color::WHITE, Color::BLACK]
            .map(|end| color.toward(end, way))
            .into_iter()
            .find(|mixed| mixed.contrast(on) >= needed && !mixed.is_cyan_or_teal())
    })
}

impl Palette {
    /// Whether everything is there that the lifter does not type.
    pub fn whole(&self) -> Result<(), NotAPalette> {
        let made = self.id.strip_prefix(OWN).is_some_and(|rest| !rest.trim().is_empty());
        if !made || self.id.len() > MAX_ID || self.id.trim() != self.id {
            return Err(NotAPalette::Id);
        }
        if !BUILT_IN.contains(&self.base_palette_key.as_str()) {
            return Err(NotAPalette::Base);
        }
        match Part::ALL.into_iter().find(|part| !self.colors.contains_key(part)) {
            Some(part) => Err(NotAPalette::Missing(part)),
            None => Ok(()),
        }
    }

    /// Looks at every rule. The palette can be used when all pass. A cyan or teal colour is
    /// only named when there is one. Parts without a colour are passed over.
    pub fn checks(&self) -> Vec<Check> {
        let name = self.name.trim();
        let length = name.chars().count();
        let named = (1..=MAX_NAME).contains(&length) && !name.chars().any(char::is_control);
        let mut checks = vec![Check {
            rule: Rule::Name,
            found: length as f64,
            needed: 1.0,
            passes: named,
            fix: None,
        }];
        for (text, on, needed) in READABLE {
            let Some((&color, &ground)) = self.colors.get(&text).zip(self.colors.get(&on)) else {
                continue;
            };
            let found = color.contrast(ground);
            let passes = found >= needed;
            let fix = if passes { None } else { readable(color, ground, needed) };
            checks.push(Check {
                rule: Rule::Readable { text, on },
                found,
                needed,
                passes,
                fix: fix.map(|color| (text, color)),
            });
        }
        if let Some((strength, &cardio)) =
            self.colors.get(&Part::Strength).zip(self.colors.get(&Part::Cardio))
        {
            let found = strength.distance(cardio);
            checks.push(Check {
                rule: Rule::Apart,
                found,
                needed: APART,
                passes: found >= APART,
                fix: None,
            });
        }
        let refused = self.colors.iter().filter(|(_, color)| color.is_cyan_or_teal());
        checks.extend(refused.map(|(&part, _)| Check {
            rule: Rule::Hue(part),
            found: 0.0,
            needed: 0.0,
            passes: false,
            fix: None,
        }));
        checks
    }

    pub fn passes(&self) -> bool {
        self.checks().iter().all(|check| check.passes)
    }
}
