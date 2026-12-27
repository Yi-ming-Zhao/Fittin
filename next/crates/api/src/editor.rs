//! The plan editor: the page of a form, what is kept of it until it is saved, and patterns.

use fittin_core::Ratio;
use fittin_plan::program::{Pattern, StepBack};

use crate::Core;
use crate::convert::{bad, core_weight, core_weight_or_none, weight};
use crate::form::{group_form, read_form, read_slot, rule_form, track_form};
use crate::wire::{
    Draft, DraftCard, Failure, FormView, PatternForm, Patterned, ProgramForm, SlotForm,
    StepBackForm, TrackForm,
};

/// A draft is kept with what this device has chosen, under this and the id of its program.
const DRAFT: &str = "draft:";

impl Core {
    pub(crate) fn form_view(&self, form: &ProgramForm) -> Result<FormView, Failure> {
        let (program, problems) = read_form(form, &self.shown()?);
        Ok(FormView { program: self.view_of_new(&program)?, problems })
    }

    // ---- Drafts ----

    pub(crate) fn keep_draft(&mut self, form: &ProgramForm) -> Result<Draft, Failure> {
        let text = serde_json::to_string(form)
            .map_err(|error| Failure::Bug { detail: error.to_string() })?;
        let now = self.now_ms();
        self.store.set_setting(&format!("{DRAFT}{}", form.id), &text, now)?;
        Ok(Draft { form: None, changed_at: Some(now as f64) })
    }

    pub(crate) fn draft(&self, id: Option<&str>) -> Result<Draft, Failure> {
        let id = id.unwrap_or_default();
        let kept = self.kept()?.into_iter().find(|(form, _)| form.id == id);
        Ok(match kept {
            Some((form, at)) => Draft { form: Some(form), changed_at: Some(at) },
            None => Draft { form: None, changed_at: None },
        })
    }

    pub(crate) fn drafts(&self) -> Result<Vec<DraftCard>, Failure> {
        let card = |(form, changed_at): (ProgramForm, f64)| DraftCard {
            id: form.id,
            name: form.name.text,
            changed_at,
        };
        Ok(self.kept()?.into_iter().map(card).collect())
    }

    pub(crate) fn drop_draft(&mut self, id: &str) -> Result<(), Failure> {
        Ok(self.store.remove_setting(&format!("{DRAFT}{id}"))?)
    }

    /// The forms that are kept. One that cannot be read any more is as good as none.
    fn kept(&self) -> Result<Vec<(ProgramForm, f64)>, Failure> {
        let kept = self.store.settings_under(DRAFT)?.into_iter();
        Ok(kept
            .filter_map(|(_, text, at)| Some((serde_json::from_str(&text).ok()?, at as f64)))
            .collect())
    }

    // ---- Patterns ----

    pub(crate) fn pattern(
        &self,
        slot: &SlotForm,
        track: Option<&TrackForm>,
    ) -> Result<Option<PatternForm>, Failure> {
        let (slot, track) = read_slot(slot, track, &self.shown()?);
        Ok(Pattern::of(&slot, track.as_ref()).map(pattern_form))
    }

    pub(crate) fn apply_pattern(
        &self,
        form: &SlotForm,
        track: Option<&TrackForm>,
        pattern: &PatternForm,
        new_track: &str,
    ) -> Result<Patterned, Failure> {
        let shown = self.shown()?;
        let pattern = core_pattern(pattern)?;
        let (slot, track) = read_slot(form, track, &shown);
        let (slot, track) = pattern.apply(&slot, track.as_ref(), new_track);
        Ok(Patterned {
            slot: SlotForm {
                lift: slot.lift,
                track: slot.track,
                groups: slot.sets.iter().map(group_form).collect(),
                rules: slot.rules.iter().map(rule_form).collect(),
                ..form.clone()
            },
            track: track.map(|track| track_form(&track, &shown.language)),
        })
    }
}

pub(crate) fn pattern_form(pattern: Pattern) -> PatternForm {
    match pattern {
        Pattern::Choose => PatternForm::Choose,
        Pattern::OfMax { raise } => PatternForm::OfMax { raise: raise.map(weight) },
        Pattern::Stay => PatternForm::Stay,
        Pattern::AddWeight { add, back } => PatternForm::AddWeight {
            add: weight(add),
            back: back.map(|back| StepBackForm {
                misses: back.misses,
                less_percent: back.less.as_percent(),
            }),
        },
        Pattern::RepsFirst { add } => PatternForm::RepsFirst { add: weight(add) },
        Pattern::ByRpe { add } => PatternForm::ByRpe { add: weight(add) },
        Pattern::Steps { add, less } => {
            PatternForm::Steps { add: weight(add), less_percent: less.as_percent() }
        }
    }
}

fn core_pattern(pattern: &PatternForm) -> Result<Pattern, Failure> {
    let less = |percent: f64| {
        let share = Ratio::percent(percent).filter(|less| *less < Ratio::ONE);
        share.ok_or_else(|| bad(format!("a weight cannot get {percent} % lighter")))
    };
    Ok(match pattern {
        PatternForm::Choose => Pattern::Choose,
        PatternForm::OfMax { raise } => Pattern::OfMax { raise: core_weight_or_none(*raise)? },
        PatternForm::Stay => Pattern::Stay,
        PatternForm::AddWeight { add, back } => Pattern::AddWeight {
            add: core_weight(*add)?,
            back: match back {
                Some(back) => {
                    Some(StepBack { misses: back.misses, less: less(back.less_percent)? })
                }
                None => None,
            },
        },
        PatternForm::RepsFirst { add } => Pattern::RepsFirst { add: core_weight(*add)? },
        PatternForm::ByRpe { add } => Pattern::ByRpe { add: core_weight(*add)? },
        PatternForm::Steps { add, less_percent } => {
            Pattern::Steps { add: core_weight(*add)?, less: less(*less_percent)? }
        }
    })
}
