//! The settings of the app itself, and the palettes the lifter makes.

use std::collections::BTreeMap;

use fittin_look::palette::Brightness;
use fittin_look::{self as look, BUILT_IN, Color};

use crate::Core;
use crate::convert::bad;
use crate::wire::{
    Failure, LoggingMode, Palette, PaletteCheck, PaletteColor, PaletteRule, Response, Settings,
};

const LOGGING: &str = "logging";
const REST_SOUND: &str = "rest_sound";
const REST_VIBRATION: &str = "rest_vibration";
const PALETTE: &str = "palette";
const GLASS: &str = "glass";
/// Text on glass that covers less than this cannot be read over content.
const LEAST_GLASS: f64 = 0.35;

fn damaged(key: &str, value: &str) -> Failure {
    Failure::Storage { detail: format!("unknown {key} setting {value:?}") }
}

fn logging_word(mode: LoggingMode) -> &'static str {
    match mode {
        LoggingMode::Cards => "cards",
        LoggingMode::List => "list",
    }
}

fn on_or_off(on: bool) -> &'static str {
    if on { "on" } else { "off" }
}

fn shown(palette: look::Palette) -> Palette {
    Palette {
        id: palette.id,
        name: palette.name,
        base: palette.base_palette_key,
        dark: palette.brightness == Brightness::Dark,
        colors: palette.colors.into_iter().map(shown_color).collect(),
    }
}

fn shown_color((part, color): (look::Part, Color)) -> PaletteColor {
    PaletteColor { part: part.into(), color: color.to_string() }
}

fn read(palette: &Palette) -> Result<look::Palette, Failure> {
    let mut colors = BTreeMap::new();
    for PaletteColor { part, color } in &palette.colors {
        let known = Color::parse(color).ok_or_else(|| bad(format!("{color:?} is not a colour")))?;
        colors.insert((*part).into(), known);
    }
    let palette = look::Palette {
        id: palette.id.clone(),
        name: palette.name.trim().to_string(),
        brightness: if palette.dark { Brightness::Dark } else { Brightness::Light },
        colors,
        base_palette_key: palette.base.clone(),
    };
    match palette.whole() {
        Ok(()) => Ok(palette),
        Err(wrong) => Err(bad(wrong.to_string())),
    }
}

fn check(check: look::Check) -> PaletteCheck {
    PaletteCheck {
        rule: match check.rule {
            look::Rule::Name => PaletteRule::Name,
            look::Rule::Readable { text, on } => {
                PaletteRule::Readable { text: text.into(), on: on.into() }
            }
            look::Rule::Apart => PaletteRule::Apart,
            look::Rule::Hue(part) => PaletteRule::Hue { part: part.into() },
        },
        found: check.found,
        needed: check.needed,
        passes: check.passes,
        fix: check.fix.map(shown_color),
    }
}

fn checks(palette: &look::Palette) -> Vec<PaletteCheck> {
    palette.checks().into_iter().map(check).collect()
}

pub(crate) fn check_palette(palette: &Palette) -> Result<Vec<PaletteCheck>, Failure> {
    Ok(checks(&read(palette)?))
}

impl Core {
    /// Adds what this file knows to the settings.
    pub(crate) fn with_me(&self, mut settings: Settings) -> Result<Settings, Failure> {
        settings.logging = match self.store.setting(LOGGING)?.as_deref() {
            None => None,
            Some("cards") => Some(LoggingMode::Cards),
            Some("list") => Some(LoggingMode::List),
            Some(other) => return Err(damaged(LOGGING, other)),
        };
        settings.rest_sound = self.is_on(REST_SOUND)?;
        settings.rest_vibration = self.is_on(REST_VIBRATION)?;
        settings.palettes = self.store.palettes()?.into_iter().map(shown).collect();
        // A palette that is gone, or of a newer app, is no choice.
        settings.palette = self.store.setting(PALETTE)?.filter(|id| {
            BUILT_IN.contains(&id.as_str()) || settings.palettes.iter().any(|own| own.id == *id)
        });
        settings.glass = match self.store.setting(GLASS)? {
            None => None,
            Some(glass) => Some(glass.parse().map_err(|_| damaged(GLASS, &glass))?),
        };
        Ok(settings)
    }

    /// On until the lifter turns it off.
    fn is_on(&self, key: &str) -> Result<bool, Failure> {
        Ok(self.store.setting(key)?.as_deref() != Some("off"))
    }

    fn set(&mut self, key: &str, value: &str) -> Result<(), Failure> {
        let now = self.now_ms();
        Ok(self.store.set_setting(key, value, now)?)
    }

    pub(crate) fn set_logging(&mut self, mode: LoggingMode) -> Result<Settings, Failure> {
        self.set(LOGGING, logging_word(mode))?;
        self.settings()
    }

    pub(crate) fn set_rest_signal(
        &mut self,
        sound: bool,
        vibration: bool,
    ) -> Result<Settings, Failure> {
        self.set(REST_SOUND, on_or_off(sound))?;
        self.set(REST_VIBRATION, on_or_off(vibration))?;
        self.settings()
    }

    pub(crate) fn set_palette(&mut self, id: &str) -> Result<Settings, Failure> {
        let own = self.store.palettes()?.iter().any(|palette| palette.id == id);
        if !own && !BUILT_IN.contains(&id) {
            return Err(bad(format!("there is no palette {id}")));
        }
        self.set(PALETTE, id)?;
        self.settings()
    }

    pub(crate) fn set_glass(&mut self, opacity: f64) -> Result<Settings, Failure> {
        if !(LEAST_GLASS..=1.0).contains(&opacity) {
            return Err(bad(format!("{opacity} is not an opacity from {LEAST_GLASS} to 1")));
        }
        self.set(GLASS, &opacity.to_string())?;
        self.settings()
    }

    pub(crate) fn save_palette(&mut self, palette: &Palette) -> Result<Response, Failure> {
        let palette = read(palette)?;
        if !palette.passes() {
            return Ok(Response::PaletteChecks(checks(&palette)));
        }
        let now = self.now_ms();
        self.store.save_palette(&palette, now)?;
        Ok(Response::Settings(self.settings()?))
    }

    pub(crate) fn delete_palette(&mut self, id: &str) -> Result<Settings, Failure> {
        let now = self.now_ms();
        if !self.store.delete_palette(id, now)? {
            return Err(bad(format!("the lifter has no palette {id}")));
        }
        self.settings()
    }
}
