//! Proposals for the exercises and the palettes of the lifter.

use std::collections::BTreeMap;

use fittin_agent::tools::{DeleteExerciseArgs, DeletePaletteArgs, ExerciseArgs, PaletteArgs};
use fittin_look::palette::Brightness;
use fittin_look::{self as look, BUILT_IN, Color, Part};
use serde_json::{Value, json};

use super::changes::{Proposed, Undo, row};
use super::reads::{camel, snake};
use super::{No, no};
use crate::Core;
use crate::convert::bad;
use crate::wire::{
    AgentChange, ChangeLabel, ChangeValue, ExerciseForm, ExerciseView, Failure, Muscle, Response,
};

/// An exercise the way the model wants it.
struct Made {
    /// What it is now; without one it is new.
    before: Option<ExerciseView>,
    form: ExerciseForm,
    copied_from: Option<String>,
}

/// A palette the way the model wants it.
struct Painted {
    before: Option<look::Palette>,
    palette: look::Palette,
}

fn part_name(part: Part) -> String {
    snake(&format!("{part:?}"))
}

fn muscles(words: &[String]) -> Result<Vec<Muscle>, No> {
    let one = |word: &String| {
        serde_json::from_value(json!(camel(word)))
            .map_err(|_| No::Said(format!("there is no muscle {word}")))
    };
    words.iter().map(one).collect()
}

/// What a palette is, for the model.
pub(super) fn palette(palette: &look::Palette) -> Value {
    let colors = palette.colors.iter().map(|(&part, color)| (part_name(part), color.to_string()));
    json!({
        "id": palette.id,
        "name": palette.name,
        "dark": palette.brightness == Brightness::Dark,
        "like": palette.base_palette_key,
        "colors": colors.collect::<BTreeMap<_, _>>(),
    })
}

/// The rules a palette breaks, with a colour that would do where there is one.
fn broken(palette: &look::Palette) -> Option<String> {
    let wrong = palette.checks().into_iter().filter(|check| !check.passes);
    let words = wrong.map(|check| match check.rule {
        look::Rule::Name => format!("the name has 1 to {} characters", look::MAX_NAME),
        look::Rule::Readable { text, on } => {
            let fix = check.fix.map(|(_, color)| format!("; {color} would do"));
            format!(
                "{} on {} has a contrast of {:.1} and needs {}{}",
                part_name(text),
                part_name(on),
                check.found,
                check.needed,
                fix.unwrap_or_default(),
            )
        }
        look::Rule::Apart => "strength and cardio look alike".to_string(),
        look::Rule::Hue(part) => format!("{} is cyan or teal; take another hue", part_name(part)),
    });
    let words: Vec<_> = words.collect();
    (!words.is_empty()).then(|| words.join(". "))
}

impl Core {
    /// The exercise of a proposal, checked as when the lifter saves it.
    fn made_exercise(&self, args: &ExerciseArgs, id: &str) -> Result<Made, No> {
        let (before, base) = match (&args.exercise, &args.like) {
            (Some(own), _) => {
                let view = self.own_exercise(own)?;
                (Some(view.clone()), view)
            }
            (None, Some(like)) => {
                let meant = self.meant_exercise(like, &self.shown()?)?;
                match self.exercise(&meant.id) {
                    Ok(view) => (None, view),
                    Err(_) => return no(format!("{like} is not in the library; take another")),
                }
            }
            (None, None) => return no("a new exercise needs `like`: the nearest one there is"),
        };
        let mut form = base.form;
        let name = |name: &Option<String>| name.as_deref().map(str::trim).map(str::to_string);
        if before.is_none() {
            // The names are those of the other exercise.
            (form.name_en, form.name_zh) = Default::default();
        }
        form.name_en = name(&args.name).unwrap_or(form.name_en);
        form.name_zh = name(&args.name_zh).unwrap_or(form.name_zh);
        if let Some(primary) = &args.primary {
            form.primary = muscles(primary)?;
        }
        if let Some(secondary) = &args.secondary {
            form.secondary = muscles(secondary)?;
        }
        let names = self.shown()?;
        let itself = before.as_ref().map(|before| before.card.id.as_str());
        for name in [&form.name_en, &form.name_zh] {
            let taken = crate::programs::called(name, &names)
                .filter(|other| !name.is_empty() && Some(other.id.as_str()) != itself);
            if let Some(other) = taken {
                return no(format!("there is an exercise called {name} already: {}", other.id));
            }
        }
        let copied_from = before.is_none().then_some(base.card.id);
        let id = itself.map_or_else(|| exercise_id(id), str::to_string);
        if let Err(wrong) = self.checked_exercise(&id, form.clone(), copied_from.as_deref())? {
            return no(format!("the exercise cannot be saved: {wrong:?}"));
        }
        Ok(Made { before, form, copied_from })
    }

    fn own_exercise(&self, id: &str) -> Result<ExerciseView, No> {
        match self.exercise(id) {
            Ok(view) if view.card.own && !view.deleted => Ok(view),
            Ok(_) => no("this exercise belongs to the app; make a new one with `like`"),
            Err(_) => no(format!("there is no exercise {id}; see find_exercises")),
        }
    }

    pub(super) fn propose_exercise<'a>(
        &self,
        id: &str,
        args: &'a ExerciseArgs,
    ) -> Result<Proposed<'a>, No> {
        let Made { before, form, .. } = self.made_exercise(args, id)?;
        let old = before.as_ref().map(|before| &before.form);
        let mut rows = Vec::new();
        let mut add = |label, was: Option<ChangeValue>, is: Option<ChangeValue>| {
            if was != is {
                rows.push(row(label, was, is));
            }
        };
        let name = |name: &str| (!name.is_empty()).then(|| ChangeValue::Text(name.to_string()));
        for (label, of) in [
            (ChangeLabel::Name, (|form| &form.name_en) as fn(&ExerciseForm) -> &String),
            (ChangeLabel::NameZh, |form| &form.name_zh),
        ] {
            add(label, old.and_then(|old| name(of(old))), name(of(&form)));
        }
        let kind = |form: &ExerciseForm| ChangeValue::Equipment(form.equipment);
        add(ChangeLabel::Equipment, old.map(kind), Some(kind(&form)));
        for (label, of) in [
            (ChangeLabel::Muscles, (|form| &form.primary) as fn(&ExerciseForm) -> &Vec<Muscle>),
            (ChangeLabel::MoreMuscles, |form| &form.secondary),
        ] {
            let of = |form| Some(of(form)).filter(|it| !it.is_empty()).cloned();
            add(
                label,
                old.and_then(of).map(ChangeValue::Muscles),
                of(&form).map(ChangeValue::Muscles),
            );
        }
        if rows.is_empty() {
            return no("this changes nothing");
        }
        let kind =
            if before.is_some() { AgentChange::ExerciseChange } else { AgentChange::NewExercise };
        let subject = match (self.language()?.as_str(), form.name_zh.as_str()) {
            ("zh", name) if !name.is_empty() => name.to_string(),
            _ if form.name_en.is_empty() => form.name_zh,
            _ => form.name_en,
        };
        Ok((kind, subject, &args.why, rows, Vec::new()))
    }

    pub(super) fn make_exercise(&mut self, args: &ExerciseArgs, id: &str) -> Result<Undo, Failure> {
        let made = self.made_exercise(args, id).map_err(super::changes::failure)?;
        let (id, undo) = match &made.before {
            Some(before) => (before.card.id.clone(), self.exercise_before(&before.card.id)?),
            None => (exercise_id(id), Undo::NewExercise { id: exercise_id(id) }),
        };
        match self.save_exercise(&id, made.form, made.copied_from.as_deref())? {
            Response::Exercise(_) => Ok(undo),
            other => Err(bad(format!("the exercise was not saved: {other:?}"))),
        }
    }

    /// The exercise as it is, to bring it back.
    pub(super) fn exercise_before(&self, id: &str) -> Result<Undo, Failure> {
        let library = self.store.library()?;
        let own = library.own(id).ok_or_else(|| bad(format!("the lifter has no exercise {id}")))?;
        Ok(Undo::Exercise { before: Box::new(own.clone()) })
    }

    pub(super) fn propose_delete_exercise<'a>(
        &self,
        args: &'a DeleteExerciseArgs,
    ) -> Result<Proposed<'a>, No> {
        let view = self.own_exercise(&args.exercise)?;
        let name = view.card.full_name;
        let rows = vec![row(ChangeLabel::Name, Some(ChangeValue::Text(name.clone())), None)];
        Ok((AgentChange::DeleteExercise, name, &args.why, rows, Vec::new()))
    }

    fn own_palette(&self, id: &str) -> Result<look::Palette, No> {
        match self.store.palettes().map_err(Failure::from)?.into_iter().find(|own| own.id == id) {
            Some(palette) => Ok(palette),
            None => no(format!("the lifter has no palette {id}; see get_settings")),
        }
    }

    fn painted(&self, args: &PaletteArgs, id: &str) -> Result<Painted, No> {
        let before = args.palette.as_deref().map(|id| self.own_palette(id)).transpose()?;
        let mut palette = before.clone().unwrap_or_else(|| look::Palette {
            id: palette_id(id),
            name: String::new(),
            brightness: Brightness::Dark,
            colors: BTreeMap::new(),
            base_palette_key: look::DEFAULT.to_string(),
        });
        if let Some(name) = &args.name {
            palette.name = name.trim().to_string();
        }
        if let Some(dark) = args.dark {
            palette.brightness = if dark { Brightness::Dark } else { Brightness::Light };
        }
        if let Some(like) = &args.like {
            if !BUILT_IN.contains(&like.as_str()) {
                return no(format!("`like` is one of {}", BUILT_IN.join(", ")));
            }
            palette.base_palette_key.clone_from(like);
        }
        for (name, color) in &args.colors {
            let Some(part) = Part::ALL.into_iter().find(|part| part_name(*part) == *name) else {
                return no(format!("a palette has no {name}"));
            };
            let Some(color) = Color::parse(color) else {
                return no(format!("{color:?} is not a colour like #1A2B3C"));
            };
            palette.colors.insert(part, color);
        }
        let missing = Part::ALL.into_iter().filter(|part| !palette.colors.contains_key(part));
        let missing: Vec<_> = missing.map(part_name).collect();
        if !missing.is_empty() {
            return no(format!("colours are missing: {}", missing.join(", ")));
        }
        match broken(&palette) {
            Some(rules) => no(rules),
            None => Ok(Painted { before, palette }),
        }
    }

    pub(super) fn propose_palette<'a>(
        &self,
        id: &str,
        args: &'a PaletteArgs,
    ) -> Result<Proposed<'a>, No> {
        let Painted { before, palette } = self.painted(args, id)?;
        let mut rows = Vec::new();
        let mut add = |label, was: Option<ChangeValue>, is: ChangeValue| {
            if was.as_ref() != Some(&is) {
                rows.push(row(label, was, Some(is)));
            }
        };
        let name = |palette: &look::Palette| ChangeValue::Text(palette.name.clone());
        let dark =
            |palette: &look::Palette| ChangeValue::Dark(palette.brightness == Brightness::Dark);
        add(ChangeLabel::Name, before.as_ref().map(name), name(&palette));
        add(ChangeLabel::Brightness, before.as_ref().map(dark), dark(&palette));
        for (&part, color) in &palette.colors {
            let was = before.as_ref().and_then(|before| before.colors.get(&part));
            add(
                ChangeLabel::Color { part: part.into() },
                was.map(|color| ChangeValue::Color(color.to_string())),
                ChangeValue::Color(color.to_string()),
            );
        }
        if rows.is_empty() {
            return no("this changes nothing");
        }
        let kind =
            if before.is_some() { AgentChange::PaletteChange } else { AgentChange::NewPalette };
        Ok((kind, palette.name, &args.why, rows, Vec::new()))
    }

    /// Saves the palette, and the app wears it.
    pub(super) fn make_palette(&mut self, args: &PaletteArgs, id: &str) -> Result<Undo, Failure> {
        let Painted { before, palette } =
            self.painted(args, id).map_err(super::changes::failure)?;
        let worn = self.settings()?.palette;
        let now = self.now_ms();
        self.store.save_palette(&palette, now)?;
        self.set_palette(&palette.id)?;
        Ok(Undo::Palette { id: palette.id, before: before.map(Box::new), worn })
    }

    pub(super) fn propose_delete_palette<'a>(
        &self,
        args: &'a DeletePaletteArgs,
    ) -> Result<Proposed<'a>, No> {
        let name = self.own_palette(&args.palette)?.name;
        let rows = vec![row(ChangeLabel::Name, Some(ChangeValue::Text(name.clone())), None)];
        Ok((AgentChange::DeletePalette, name, &args.why, rows, Vec::new()))
    }

    pub(super) fn drop_palette(&mut self, id: &str) -> Result<Undo, Failure> {
        let before = self.own_palette(id).map_err(super::changes::failure)?;
        let worn = self.settings()?.palette;
        self.delete_palette(id)?;
        Ok(Undo::Palette { id: id.to_string(), before: Some(Box::new(before)), worn })
    }

    /// The palette as it was, and on the app what was on it.
    pub(super) fn palette_back(
        &mut self,
        id: &str,
        before: Option<&look::Palette>,
        worn: Option<&str>,
    ) -> Result<(), Failure> {
        let now = self.now_ms();
        match before {
            Some(before) => self.store.save_palette(before, now)?,
            None => {
                self.store.delete_palette(id, now)?;
            }
        }
        let own = self.store.palettes()?;
        let there = |id: &&str| BUILT_IN.contains(id) || own.iter().any(|own| own.id == *id);
        self.set_palette(worn.filter(there).unwrap_or(look::DEFAULT))?;
        Ok(())
    }
}

/// The ids of what is made from a proposal.
pub(super) fn exercise_id(proposal: &str) -> String {
    format!("user-exercise:{proposal}")
}

pub(super) fn palette_id(proposal: &str) -> String {
    format!("{}{proposal}", look::OWN)
}
