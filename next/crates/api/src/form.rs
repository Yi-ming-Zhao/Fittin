//! Between a program and the form the lifter changes it with.
//!
//! A form that was not changed gives exactly the program it was read from.

use fittin_core::{Ratio, Rpe};
use fittin_library::Found;
use fittin_plan::program::{
    self as plan, AtEnd, Block, Day, Drop, DropLoad, Exercise, GroupProblem, Lift, Load, MaxChange,
    MaxSource, Part, Place, Program, Rule, SetGroup, Sets, Slot, Stage, Start, Text, Then, Track,
    Week, What, When, check as limits, check,
};

use crate::Shown;
use crate::convert::{core_reps, core_role, core_unit, reps, role, weight};
use crate::exercises::text;
use crate::program::conditions;
use crate::wire::{
    ActionForm, BlockForm, Condition, DayForm, DropForm, DropLoadForm, EditText, GroupForm,
    LiftForm, LiftMaxForm, LoadForm, ProgramFault, ProgramForm, ProgramPart, ProgramPlace,
    ProgramProblem, ReviewForm, RuleForm, SlotForm, StageForm, StartForm, TrackForm, WeekForm,
    WeekKind, Weight,
};

// ---- Program to form ----

fn edit(text: &Text, language: &str) -> EditText {
    let own = (String::new(), text.text.clone());
    let translations = text.translations.iter();
    let translations = translations.map(|(language, text)| (language.clone(), text.clone()));
    EditText {
        text: text.in_language(language).to_string(),
        saved: std::iter::once(own).chain(translations).collect(),
    }
}

/// A text of the app's own.
pub(crate) fn new_text(text: &str) -> EditText {
    EditText { text: text.to_string(), saved: Default::default() }
}

pub(crate) fn program_form(program: &Program, version: u32, shown: &Shown) -> ProgramForm {
    let language = shown.language.as_str();
    let lifts = program.lifts.iter().map(|lift| LiftForm {
        id: lift.id.clone(),
        name: edit(&lift.name, language),
        max: match &lift.max {
            MaxSource::Own(kind) => LiftMaxForm::Own { kind: (*kind).into() },
            MaxSource::OfLift { lift, share } => {
                LiftMaxForm::OfLift { lift: lift.clone(), percent: share.as_percent() }
            }
        },
    });
    let tracks = program.tracks.iter().map(|track| TrackForm {
        id: track.id.clone(),
        start: match &track.start {
            Start::Ask => StartForm::Ask,
            Start::Weight(start) => StartForm::Weight { weight: weight(*start) },
            Start::OfMax { lift, share } => {
                StartForm::OfMax { lift: lift.clone(), percent: share.as_percent() }
            }
            Start::OfTrack { track, share } => {
                StartForm::OfTrack { track: track.clone(), percent: share.as_percent() }
            }
        },
        stages: track.stages.iter().map(|stage| stage_form(stage, language)).collect(),
    });
    let blocks = program.blocks.iter().map(|block| BlockForm {
        name: edit(&block.name, language),
        weeks: block
            .weeks
            .iter()
            .map(|week| WeekForm {
                name: edit(&week.name, language),
                kind: week.kind.into(),
                days: week.days.iter().map(|day| day_form(day, shown)).collect(),
            })
            .collect(),
        review: block
            .review
            .iter()
            .map(|change| ReviewForm { lift: change.lift.clone(), add: weight(change.add) })
            .collect(),
    });
    ProgramForm {
        id: program.id.clone(),
        version,
        language: shown.language.clone(),
        name: edit(&program.name, language),
        description: edit(&program.description, language),
        repeats: program.at_end == AtEnd::Repeat,
        lifts: lifts.collect(),
        tracks: tracks.collect(),
        blocks: blocks.collect(),
    }
}

/// What a new program starts with: one week with one day.
pub(crate) fn empty_form(language: &str) -> ProgramForm {
    let day = if language == "zh" { "第 1 天" } else { "Day 1" };
    let day = DayForm { name: new_text(day), minutes: None, slots: Vec::new() };
    let week = WeekForm { name: new_text(""), kind: WeekKind::Normal, days: vec![day] };
    ProgramForm {
        id: String::new(),
        version: 0,
        language: language.to_string(),
        name: new_text(""),
        description: new_text(""),
        repeats: true,
        lifts: Vec::new(),
        tracks: Vec::new(),
        blocks: vec![BlockForm { name: new_text(""), weeks: vec![week], review: Vec::new() }],
    }
}

fn stage_form(stage: &Stage, language: &str) -> StageForm {
    let name = Text { text: stage.name.clone(), translations: stage.translations.clone() };
    StageForm {
        id: stage.id.clone(),
        name: edit(&name, language),
        groups: stage.groups.iter().map(group_form).collect(),
        rules: stage.rules.iter().map(rule_form).collect(),
    }
}

fn day_form(day: &Day, shown: &Shown) -> DayForm {
    let language = shown.language.as_str();
    let slots = day.slots.iter().map(|slot| SlotForm {
        exercise: slot.exercise.id.clone(),
        name: EditText { text: shown.title(&slot.exercise), ..edit(&slot.exercise.name, language) },
        equipment: slot.exercise.equipment.map(Into::into),
        lift: slot.lift.clone(),
        track: slot.track.clone(),
        groups: slot.sets.iter().map(group_form).collect(),
        rest_seconds: slot.rest_seconds,
        note: edit(&slot.note, language),
        rules: slot.rules.iter().map(rule_form).collect(),
        superset: slot.superset.clone(),
        tier: slot.tier.clone(),
    });
    DayForm { name: edit(&day.name, language), minutes: day.minutes, slots: slots.collect() }
}

pub(crate) fn group_form(group: &SetGroup) -> GroupForm {
    let (Sets::Count(sets) | Sets::UpTo(sets)) = group.sets;
    GroupForm {
        role: role(group.role),
        sets,
        until_rpe: matches!(group.sets, Sets::UpTo(_)),
        reps: reps(group.reps),
        rpe: group.rpe.map(Rpe::value),
        load: match group.load {
            Load::Open => LoadForm::Open,
            Load::Fixed(fixed) => LoadForm::Fixed { weight: weight(fixed) },
            Load::OfMax(share) => LoadForm::OfMax { percent: share.as_percent() },
            // A share above the whole is no back-off; it is shown as one of nothing.
            Load::OfTopSet(share) => {
                LoadForm::BackOff { percent: share.rest().map_or(0.0, Ratio::as_percent) }
            }
            Load::OfWorking(share) => LoadForm::OfWorking { percent: share.as_percent() },
        },
        drops: group.drops.iter().map(drop_form).collect(),
    }
}

pub(crate) fn drop_form(drop: &Drop) -> DropForm {
    DropForm {
        reps: drop.reps,
        load: match drop.load {
            // As with a back-off, a share above the whole is shown as nothing less.
            DropLoad::OfBefore(share) => {
                DropLoadForm::Less { percent: share.rest().map_or(0.0, Ratio::as_percent) }
            }
            DropLoad::Fixed(fixed) => DropLoadForm::Fixed { weight: weight(fixed) },
        },
    }
}

fn rule_form(rule: &Rule) -> RuleForm {
    let mut when = Vec::new();
    conditions(&rule.when, &mut when);
    let then = rule.then.iter().map(|then| match then {
        Then::Add(by) => ActionForm::Add { weight: weight(*by) },
        Then::Subtract(by) => ActionForm::Subtract { weight: weight(*by) },
        Then::Scale(share) => ActionForm::Scale { percent: share.as_percent() },
        Then::TakeLifted(share) => ActionForm::TakeLifted { percent: share.as_percent() },
        Then::GoToStage(stage) => ActionForm::GoToStage { stage: stage.clone() },
        Then::RaiseMax { lift, by } => ActionForm::RaiseMax { lift: lift.clone(), by: weight(*by) },
    });
    RuleForm { when, then: then.collect() }
}

// ---- Form to program ----

/// The program of a form, and everything that is wrong with it. With problems it is only
/// good for finding more of them.
pub(crate) fn read_form(form: &ProgramForm, shown: &Shown) -> (Program, Vec<ProgramProblem>) {
    let shown = Shown { language: form.language.clone(), ..shown.clone() };
    let mut read = Read { shown: &shown, problems: Vec::new() };
    let program = read.program(form);
    let mut problems = read.problems;
    problems.extend(
        check::check(&program).into_iter().map(|problem| ProgramProblem {
            place: place(problem.at),
            problem: fault(&problem.what),
        }),
    );
    (program, problems)
}

/// The groups of a list of sets, or what is wrong with them on their own.
pub(crate) fn read_groups(
    groups: &[GroupForm],
    shown: &Shown,
) -> Result<Vec<SetGroup>, Vec<ProgramProblem>> {
    let mut read = Read { shown, problems: Vec::new() };
    let groups = read.groups(Place::default(), groups);
    for (index, group) in groups.iter().enumerate() {
        if let Some(problem) = group.problem() {
            read.add(Place { group: Some(index), ..Place::default() }, group_fault(problem));
        }
    }
    if read.problems.is_empty() { Ok(groups) } else { Err(read.problems) }
}

/// Reads the values of a form. A value that is none is told with its place, and something
/// harmless stands in for it, so that all problems are found at once.
struct Read<'a> {
    shown: &'a Shown,
    problems: Vec<ProgramProblem>,
}

impl Read<'_> {
    fn add(&mut self, at: Place, problem: ProgramFault) {
        self.problems.push(ProgramProblem { place: place(at), problem });
    }

    fn weight(&mut self, at: Place, weight: Weight) -> fittin_core::Weight {
        let read = fittin_core::Weight::new(weight.value, core_unit(weight.unit));
        read.unwrap_or_else(|| {
            self.add(at, ProgramFault::Weight);
            fittin_core::Weight::kg(1.0).expect("a weight")
        })
    }

    fn percent(&mut self, at: Place, percent: f64) -> Ratio {
        Ratio::percent(percent).unwrap_or_else(|| {
            self.add(at, ProgramFault::Percent);
            Ratio::ONE
        })
    }

    fn rpe(&mut self, at: Place, rpe: f64) -> Rpe {
        Rpe::new(rpe).unwrap_or_else(|| {
            self.add(at, ProgramFault::Rpe);
            Rpe::new(8.0).expect("an RPE")
        })
    }

    /// The translations stay when the lifter did not change the text.
    fn text(&self, edit: &EditText) -> Text {
        let before = saved(edit);
        if before.in_language(&self.shown.language) == edit.text {
            before
        } else {
            Text::plain(edit.text.trim())
        }
    }

    fn exercise(&self, slot: &SlotForm) -> Exercise {
        let equipment = slot.equipment.map(Into::into);
        let exercise = |name| Exercise { id: slot.exercise.clone(), name, equipment };
        let before = exercise(saved(&slot.name));
        if !slot.name.saved.is_empty() && self.shown.title(&before) == slot.name.text {
            return before;
        }
        let known = self.shown.library.find(&slot.exercise, std::iter::empty());
        exercise(match known {
            Some(Found::Exercise(known)) if Found::Exercise(known).is_called(&slot.name.text) => {
                text(&known.names)
            }
            _ => Text::plain(slot.name.text.trim()),
        })
    }

    fn program(&mut self, form: &ProgramForm) -> Program {
        let lifts = form.lifts.iter().enumerate().map(|(index, lift)| {
            let at = Place { lift: Some(index), ..Place::default() };
            Lift {
                id: lift.id.clone(),
                name: self.text(&lift.name),
                max: match &lift.max {
                    LiftMaxForm::Own { kind } => MaxSource::Own((*kind).into()),
                    LiftMaxForm::OfLift { lift, percent } => {
                        MaxSource::OfLift { lift: lift.clone(), share: self.percent(at, *percent) }
                    }
                },
            }
        });
        let lifts = lifts.collect();
        let tracks = form.tracks.iter().enumerate().map(|(index, track)| {
            self.track(Place { track: Some(index), ..Place::default() }, track)
        });
        let tracks = tracks.collect();
        let blocks = form.blocks.iter().enumerate().map(|(index, block)| {
            self.block(Place { block: Some(index), ..Place::default() }, block)
        });
        let blocks = blocks.collect();
        Program {
            // A new program gets its id when it is saved.
            id: if form.id.is_empty() { "new".to_string() } else { form.id.clone() },
            name: self.text(&form.name),
            description: self.text(&form.description),
            lifts,
            tracks,
            blocks,
            at_end: if form.repeats { AtEnd::Repeat } else { AtEnd::Finish },
        }
    }

    fn track(&mut self, at: Place, form: &TrackForm) -> Track {
        let start = match &form.start {
            StartForm::Ask => Start::Ask,
            StartForm::Weight { weight } => Start::Weight(self.weight(at, *weight)),
            StartForm::OfMax { lift, percent } => {
                Start::OfMax { lift: lift.clone(), share: self.percent(at, *percent) }
            }
            StartForm::OfTrack { track, percent } => {
                Start::OfTrack { track: track.clone(), share: self.percent(at, *percent) }
            }
        };
        let stages = form.stages.iter().enumerate().map(|(index, stage)| {
            let at = Place { stage: Some(index), ..at };
            let name = self.text(&stage.name);
            Stage {
                id: stage.id.clone(),
                name: name.text,
                translations: name.translations,
                groups: self.groups(at, &stage.groups),
                rules: self.rules(at, &stage.rules),
            }
        });
        Track { id: form.id.clone(), start, stages: stages.collect() }
    }

    fn block(&mut self, at: Place, form: &BlockForm) -> Block {
        let weeks = form.weeks.iter().enumerate().map(|(index, week)| {
            let at = Place { week: Some(index), ..at };
            let days = week.days.iter().enumerate();
            Week {
                name: self.text(&week.name),
                kind: week.kind.into(),
                days: days
                    .map(|(index, day)| self.day(Place { day: Some(index), ..at }, day))
                    .collect(),
            }
        });
        let weeks = weeks.collect();
        let review = form.review.iter().enumerate().map(|(index, change)| MaxChange {
            lift: change.lift.clone(),
            add: self.weight(Place { review: Some(index), ..at }, change.add),
        });
        let review = review.collect();
        Block { name: self.text(&form.name), weeks, review }
    }

    fn day(&mut self, at: Place, form: &DayForm) -> Day {
        let slots = form.slots.iter().enumerate().map(|(index, slot)| {
            let at = Place { slot: Some(index), ..at };
            Slot {
                exercise: self.exercise(slot),
                lift: slot.lift.clone(),
                track: slot.track.clone(),
                sets: self.groups(at, &slot.groups),
                rest_seconds: slot.rest_seconds,
                note: self.text(&slot.note),
                rules: self.rules(at, &slot.rules),
                superset: slot.superset.clone(),
                tier: slot.tier.clone(),
            }
        });
        let slots = slots.collect();
        Day { name: self.text(&form.name), minutes: form.minutes, slots }
    }

    fn groups(&mut self, at: Place, forms: &[GroupForm]) -> Vec<SetGroup> {
        let groups = forms.iter().enumerate().map(|(index, form)| {
            let at = Place { group: Some(index), ..at };
            SetGroup {
                role: core_role(form.role),
                sets: if form.until_rpe { Sets::UpTo(form.sets) } else { Sets::Count(form.sets) },
                reps: core_reps(form.reps),
                load: match form.load {
                    LoadForm::Open => Load::Open,
                    LoadForm::Fixed { weight } => Load::Fixed(self.weight(at, weight)),
                    LoadForm::OfMax { percent } => Load::OfMax(self.percent(at, percent)),
                    LoadForm::BackOff { percent } => Load::OfTopSet(self.rest(at, percent)),
                    LoadForm::OfWorking { percent } => Load::OfWorking(self.percent(at, percent)),
                },
                rpe: form.rpe.map(|rpe| self.rpe(at, rpe)),
                drops: form.drops.iter().map(|drop| self.drop(at, drop)).collect(),
            }
        });
        groups.collect()
    }

    fn drop(&mut self, at: Place, form: &DropForm) -> Drop {
        let load = match form.load {
            DropLoadForm::Less { percent } => DropLoad::OfBefore(self.rest(at, percent)),
            DropLoadForm::Fixed { weight } => DropLoad::Fixed(self.weight(at, weight)),
        };
        Drop { reps: form.reps, load }
    }

    /// What is left when a weight is this much less.
    fn rest(&mut self, at: Place, less: f64) -> Ratio {
        Ratio::percent(less).and_then(Ratio::rest).unwrap_or_else(|| {
            self.add(at, ProgramFault::Percent);
            Ratio::percent(90.0).expect("a share")
        })
    }

    fn rules(&mut self, at: Place, forms: &[RuleForm]) -> Vec<Rule> {
        let rules = forms.iter().enumerate().map(|(index, form)| {
            let at = Place { rule: Some(index), ..at };
            let mut when: Vec<When> =
                form.when.iter().map(|condition| self.condition(at, condition)).collect();
            let then = form.then.iter().map(|action| self.action(at, action)).collect();
            let when = match when.pop() {
                Some(only) if when.is_empty() => only,
                last => When::All(when.into_iter().chain(last).collect()),
            };
            Rule { when, then }
        });
        rules.collect()
    }

    fn condition(&mut self, at: Place, condition: &Condition) -> When {
        match condition {
            Condition::AllSetsDone => When::AllSetsDone,
            Condition::AnySetMissed => When::AnySetMissed,
            Condition::TopOfRange => When::TopOfRange,
            Condition::LastSetReps { at_least } => When::LastSetReps { at_least: *at_least },
            Condition::RpeAtMost { rpe } => When::RpeAtMost(self.rpe(at, *rpe)),
            Condition::RpeAsPlanned => When::RpeAsPlanned,
            Condition::TotalRepsDone => When::TotalRepsDone,
            Condition::Always => When::Always,
        }
    }

    fn action(&mut self, at: Place, action: &ActionForm) -> Then {
        match action {
            ActionForm::Add { weight } => Then::Add(self.weight(at, *weight)),
            ActionForm::Subtract { weight } => Then::Subtract(self.weight(at, *weight)),
            ActionForm::Scale { percent } => Then::Scale(self.percent(at, *percent)),
            ActionForm::TakeLifted { percent } => Then::TakeLifted(self.percent(at, *percent)),
            ActionForm::GoToStage { stage } => Then::GoToStage(stage.clone()),
            ActionForm::RaiseMax { lift, by } => {
                Then::RaiseMax { lift: lift.clone(), by: self.weight(at, *by) }
            }
        }
    }
}

/// The text as it was when the form was read.
fn saved(edit: &EditText) -> Text {
    let mut translations = edit.saved.clone();
    Text { text: translations.remove("").unwrap_or_default(), translations }
}

fn place(at: Place) -> ProgramPlace {
    let position = |index: Option<usize>| index.map(|index| index as u32);
    ProgramPlace {
        lift: position(at.lift),
        track: position(at.track),
        block: position(at.block),
        week: position(at.week),
        day: position(at.day),
        slot: position(at.slot),
        stage: position(at.stage),
        group: position(at.group),
        rule: position(at.rule),
        review: position(at.review),
    }
}

fn fault(what: &What) -> ProgramFault {
    match what {
        What::Empty => ProgramFault::NoName,
        What::Duplicate(id) => ProgramFault::SameId { id: id.clone() },
        What::Count(part, most) => ProgramFault::Count {
            part: match part {
                Part::Blocks => ProgramPart::Blocks,
                Part::Weeks => ProgramPart::Weeks,
                Part::Days => ProgramPart::Days,
                Part::Slots => ProgramPart::Exercises,
                Part::Groups => ProgramPart::Groups,
                Part::Stages => ProgramPart::Stages,
                Part::Conditions => ProgramPart::Conditions,
            },
            most: *most as u32,
        },
        What::NoSuchLift(lift) => ProgramFault::NoSuchLift { lift: lift.clone() },
        What::NoSuchTrack(track) => ProgramFault::NoSuchTrack { track: track.clone() },
        What::NoSuchStage(stage) => ProgramFault::NoSuchStage { stage: stage.clone() },
        What::Circle => ProgramFault::Circle,
        What::ZeroShare => ProgramFault::Percent,
        What::NotAnOwnMax(lift) => ProgramFault::NotAnOwnMax { lift: lift.clone() },
        What::PercentWithoutLift => ProgramFault::PercentNeedsLift,
        What::WorkingWithoutTrack => ProgramFault::WorkingWeightNeedsTrack,
        What::RuleWithoutTrack => ProgramFault::RuleNeedsTrack,
        What::BackOffWithoutTopSet => ProgramFault::BackOffNeedsTopSet,
        What::NoSets => ProgramFault::NoSets,
        What::Rest => ProgramFault::Rest { most: limits::MAX_REST_SECONDS },
        What::Minutes => ProgramFault::Minutes { most: limits::MAX_MINUTES },
        What::LongTier => ProgramFault::LongTier { most: limits::MAX_TIER as u32 },
        What::TooManySets => ProgramFault::TooManySets { most: limits::MAX_SLOT_SETS as u32 },
        What::LonelySuperset(label) => ProgramFault::LonelySuperset { label: label.clone() },
        What::Group(problem) => group_fault(*problem),
    }
}

pub(crate) fn group_fault(problem: GroupProblem) -> ProgramFault {
    match problem {
        GroupProblem::Sets => ProgramFault::Sets { most: plan::sets::MAX_SETS },
        GroupProblem::Reps => ProgramFault::Reps { most: plan::sets::MAX_REPS },
        GroupProblem::Seconds => ProgramFault::Seconds { most: plan::sets::MAX_SECONDS },
        GroupProblem::RepRange => ProgramFault::RepRange,
        GroupProblem::ZeroShare => ProgramFault::Percent,
        GroupProblem::BackOffNotLighter => ProgramFault::BackOffNotLighter,
        GroupProblem::UpToWithoutRpe => ProgramFault::UntilNeedsRpe,
        GroupProblem::TooManyDrops => ProgramFault::Drops { most: plan::sets::MAX_DROPS as u32 },
        GroupProblem::DropNotLighter => ProgramFault::DropNotLighter,
    }
}

#[cfg(test)]
mod tests {
    use std::sync::Arc;

    use fittin_core::{Kind, OneRepMaxFormula, WeightUnit};
    use fittin_library::Library;
    use fittin_plan::builtin;
    use fittin_plan::program::from_v1::convert;
    use fittin_plan::program::{MaxKind, WeekKind as PlanWeekKind, sets};

    use super::*;
    use crate::wire;

    fn shown(language: &str) -> Shown {
        Shown {
            library: Arc::new(Library::default()),
            language: language.to_string(),
            unit: WeightUnit::Kg,
            formula: OneRepMaxFormula::Epley,
        }
    }

    fn both(en: &str, zh: &str) -> Text {
        let mut text = Text::plain(en);
        text.translations.insert("zh".to_string(), zh.to_string());
        text
    }

    fn kg(value: f64) -> fittin_core::Weight {
        fittin_core::Weight::kg(value).unwrap()
    }

    fn pct(percent: f64) -> Ratio {
        Ratio::percent(percent).unwrap()
    }

    fn slot(id: &str, name: &str, lift: Option<&str>, track: Option<&str>, text: &str) -> Slot {
        Slot {
            exercise: Exercise::named(id, name),
            lift: lift.map(str::to_string),
            track: track.map(str::to_string),
            sets: if text.is_empty() { Vec::new() } else { sets::parse(text).unwrap() },
            rest_seconds: None,
            note: Text::default(),
            rules: Vec::new(),
            superset: None,
            tier: None,
        }
    }

    /// A program with every kind of part.
    fn everything() -> Program {
        let rule = |when, then| Rule { when, then };
        let rules = vec![
            rule(
                When::All(vec![When::AllSetsDone, When::RpeAtMost(Rpe::new(8.5).unwrap())]),
                vec![Then::Add(kg(2.5)), Then::RaiseMax { lift: "squat".into(), by: kg(5.0) }],
            ),
            rule(When::AnySetMissed, vec![Then::Subtract(kg(5.0)), Then::Scale(pct(90.0))]),
            rule(When::TopOfRange, vec![Then::TakeLifted(pct(85.0))]),
            rule(When::LastSetReps { at_least: 8 }, vec![Then::GoToStage("heavy".into())]),
            rule(When::RpeAsPlanned, vec![]),
            rule(When::TotalRepsDone, vec![]),
            rule(When::Always, vec![]),
        ];
        let stage = |id: &str, name: Text, text: &str| Stage {
            id: id.into(),
            name: name.text,
            translations: name.translations,
            groups: sets::parse(text).unwrap(),
            rules: vec![],
        };
        let ladder = vec![
            Stage { rules: rules.clone(), ..stage("light", both("5x3", "5 组 3 次"), "5x3 w") },
            stage("heavy", Text::default(), "10x1 105%w, 1x5+ w"),
        ];
        let only = || vec![stage("only", Text::default(), "3x8-12 w, 2x5-10+ 60%w")];
        let track = |id: &str, start, stages| Track { id: id.into(), start, stages };
        let of_max = Start::OfMax { lift: "squat".into(), share: pct(85.0) };
        let of_track = Start::OfTrack { track: "asked".into(), share: pct(70.0) };
        let mut curl = slot("barbell_curl", "Barbell Curl (21s)", None, Some("fixed"), "");
        curl.exercise.equipment = Some(Kind::Dumbbell);
        curl.superset = Some("A".into());
        curl.tier = Some("T3".into());
        let mut row = slot("barbell_row", "Row", None, Some("shared"), "");
        row.superset = Some("A".into());
        row.rest_seconds = Some(90);
        row.note = both("Slow", "慢");
        row.rules = rules[..1].to_vec();
        let mut squat = slot(
            "competition_squat",
            "Competition Squat",
            Some("squat"),
            None,
            "wu 2x5 50%, <=6x3 @9, 1x1 @8, 4x3 -10%, 1x3 80% @7.5, 1x5 100kg, 1x5 225lb",
        );
        squat.exercise.name = both("Competition Squat", "竞技深蹲");
        let day = |name: Text, minutes, slots| Day { name, minutes, slots };
        let weeks = vec![
            Week {
                name: both("Intro", "入门"),
                kind: PlanWeekKind::Normal,
                days: vec![
                    day(both("Squat Day", "深蹲日"), Some(75), vec![squat, curl, row]),
                    day(Text::plain("B"), None, vec![slot("plank", "Plank", None, None, "3x30s")]),
                ],
            },
            Week {
                name: Text::default(),
                kind: PlanWeekKind::Deload,
                days: vec![day(
                    Text::plain("C"),
                    None,
                    vec![slot("front_squat", "Front Squat", Some("front"), Some("asked"), "")],
                )],
            },
        ];
        let lift = |id: &str, name: Text, max| Lift { id: id.into(), name, max };
        Program {
            id: "mine".into(),
            name: both("Everything", "所有"),
            description: Text::plain("All of it"),
            lifts: vec![
                lift("squat", both("Squat", "深蹲"), MaxSource::Own(MaxKind::FiveRepMax)),
                lift(
                    "front",
                    Text::plain("Front"),
                    MaxSource::OfLift { lift: "squat".into(), share: pct(82.5) },
                ),
            ],
            tracks: vec![
                track("asked", Start::Ask, ladder),
                track("fixed", Start::Weight(kg(20.0)), only()),
                track("of-max", of_max, only()),
                track("shared", of_track, only()),
            ],
            blocks: vec![Block {
                name: both("Block", "阶段"),
                weeks,
                review: vec![MaxChange { lift: "squat".into(), add: kg(5.0) }],
            }],
            at_end: AtEnd::Finish,
        }
    }

    fn form() -> ProgramForm {
        program_form(&everything(), 3, &shown("en"))
    }

    #[test]
    fn a_form_that_was_not_changed_gives_the_same_program() {
        let built_in = builtin::all().unwrap();
        let programs = built_in.iter().map(|template| convert(template).program);
        for program in programs.chain([everything()]) {
            assert_eq!(check::check(&program), vec![], "{}", program.id);
            for language in ["en", "zh"] {
                let form = program_form(&program, 7, &shown(language));
                assert_eq!((form.version, form.language.as_str()), (7, language));
                // Also when the lifter changes the language while the form is open.
                for now in ["en", "zh"] {
                    let read = read_form(&form, &shown(now));
                    assert_eq!(read, (program.clone(), vec![]), "{} {language}", program.id);
                }
            }
        }
    }

    #[test]
    fn a_form_shows_its_texts_in_one_language_and_numbers_as_they_are_typed() {
        let form = program_form(&everything(), 3, &shown("zh"));
        assert_eq!(form.name.text, "所有");
        assert_eq!(form.name.saved.get("").map(String::as_str), Some("Everything"));
        assert!(!form.repeats);
        assert_eq!(form.lifts[1].max, LiftMaxForm::OfLift { lift: "squat".into(), percent: 82.5 });
        assert_eq!(form.tracks[0].stages[0].name.text, "5 组 3 次");
        let day = &form.blocks[0].weeks[0].days[0];
        // As everywhere: the library's name, unless the program says more.
        let names: Vec<&str> = day.slots.iter().map(|slot| slot.name.text.as_str()).collect();
        assert_eq!(names, ["竞技深蹲", "Barbell Curl (21s)", "Row"]);
        let loads: Vec<&LoadForm> = day.slots[0].groups.iter().map(|group| &group.load).collect();
        let fixed = |value, unit| LoadForm::Fixed { weight: Weight { value, unit } };
        assert_eq!(
            loads,
            [
                &LoadForm::OfMax { percent: 50.0 },
                &LoadForm::Open,
                &LoadForm::Open,
                &LoadForm::BackOff { percent: 10.0 },
                &LoadForm::OfMax { percent: 80.0 },
                &fixed(100.0, wire::WeightUnit::Kg),
                &fixed(225.0, wire::WeightUnit::Lbs),
            ]
        );
        assert!(day.slots[0].groups[1].until_rpe);
        assert_eq!(day.slots[0].groups[1].sets, 6);
        assert_eq!(form.tracks[0].stages[1].groups[0].load, LoadForm::OfWorking { percent: 105.0 });
    }

    #[test]
    fn a_text_the_lifter_changed_has_no_translations() {
        let mut changed = form();
        changed.name.text = "  Mine ".into();
        changed.blocks[0].weeks[0].days[0].name = new_text("Heavy");
        changed.blocks[0].weeks[0].days[0].slots[2].note.text = String::new();
        let (program, problems) = read_form(&changed, &shown("en"));
        assert_eq!(problems, vec![]);
        assert_eq!(program.name, Text::plain("Mine"));
        let day = &program.blocks[0].weeks[0].days[0];
        assert_eq!(day.name, Text::plain("Heavy"));
        assert!(day.slots[2].note.is_empty());
        // The others keep theirs.
        assert_eq!(program.blocks[0].name, both("Block", "阶段"));
    }

    #[test]
    fn an_exercise_that_is_put_in_gets_both_names_of_the_library() {
        let named = |id: &str, name: EditText| {
            let mut changed = form();
            let slot = &mut changed.blocks[0].weeks[0].days[1].slots[0];
            slot.exercise = id.into();
            slot.name = name;
            let program = read_form(&changed, &shown("en")).0;
            program.blocks[0].weeks[0].days[1].slots[0].exercise.clone()
        };
        let press = named("overhead_press", new_text("Overhead Press"));
        assert_eq!(press.id, "overhead_press");
        assert_eq!(press.name, both("Standing Barbell Overhead Press", "站姿杠铃推举"));
        // The old name is still in the form.
        let old = EditText { text: "卧推".into(), ..edit(&Text::plain("Plank"), "en") };
        assert_eq!(named("bench_press", old).name, both("Bench Press", "卧推"));
        // The lifter calls it something else, or nobody knows it.
        assert_eq!(
            named("bench_press", new_text(" Bench, slow ")).name,
            Text::plain("Bench, slow")
        );
        assert_eq!(named("sled", new_text("Sled")).name, Text::plain("Sled"));
    }

    #[test]
    fn a_new_program_has_a_day_and_wants_a_name_and_an_exercise() {
        let place = |block: Option<u32>| ProgramPlace {
            block,
            week: block,
            day: block,
            ..ProgramPlace::default()
        };
        for (language, day) in [("en", "Day 1"), ("zh", "第 1 天")] {
            let form = empty_form(language);
            assert_eq!(form.language, language);
            assert_eq!(form.blocks[0].weeks[0].days[0].name.text, day);
            let (program, problems) = read_form(&form, &shown("en"));
            assert_eq!(program.at_end, AtEnd::Repeat);
            assert_eq!(
                problems,
                [
                    ProgramProblem { place: place(None), problem: ProgramFault::NoName },
                    ProgramProblem {
                        place: place(Some(0)),
                        problem: ProgramFault::Count { part: ProgramPart::Exercises, most: 40 },
                    },
                ]
            );
        }
    }

    /// What is wrong after one change, each as its place and problem.
    fn broken(change: impl FnOnce(&mut ProgramForm)) -> Vec<(ProgramPlace, ProgramFault)> {
        let mut form = form();
        change(&mut form);
        let problems = read_form(&form, &shown("en")).1;
        problems.into_iter().map(|problem| (problem.place, problem.problem)).collect()
    }

    fn group(form: &mut ProgramForm, index: usize) -> &mut GroupForm {
        &mut form.blocks[0].weeks[0].days[0].slots[0].groups[index]
    }

    const AT: ProgramPlace = ProgramPlace {
        lift: None,
        track: None,
        block: None,
        week: None,
        day: None,
        slot: None,
        stage: None,
        group: None,
        rule: None,
        review: None,
    };

    fn at_group(group: u32) -> ProgramPlace {
        let zero = Some(0);
        ProgramPlace { block: zero, week: zero, day: zero, slot: zero, group: Some(group), ..AT }
    }

    #[test]
    fn a_number_that_is_none_is_told_with_its_place() {
        use ProgramFault::{Percent, Rpe, Weight as NoWeight};
        let kg = |value| Weight { value, unit: wire::WeightUnit::Kg };
        let lift = |index| ProgramPlace { lift: Some(index), ..AT };
        let track = |index| ProgramPlace { track: Some(index), ..AT };
        let rule = |index| ProgramPlace { stage: Some(0), rule: Some(index), ..track(0) };

        let load = |load: LoadForm| broken(|form| group(form, 0).load = load);
        for percent in [-1.0, 1001.0, f64::NAN, f64::INFINITY] {
            assert_eq!(load(LoadForm::OfMax { percent }), [(at_group(0), Percent)], "{percent}");
        }
        assert_eq!(load(LoadForm::OfWorking { percent: -5.0 })[0], (at_group(0), Percent));
        let back_off = |percent| broken(|form| group(form, 3).load = LoadForm::BackOff { percent });
        assert_eq!(back_off(100.5), [(at_group(3), Percent)]);
        assert_eq!(back_off(-1.0), [(at_group(3), Percent)]);
        assert_eq!(back_off(100.0), [(at_group(3), Percent)]);
        assert_eq!(back_off(0.0), [(at_group(3), ProgramFault::BackOffNotLighter)]);
        assert_eq!(back_off(99.5), []);
        assert_eq!(load(LoadForm::Fixed { weight: kg(-1.0) }), [(at_group(0), NoWeight)]);
        for rpe in [8.3, 0.0, 10.5] {
            assert_eq!(broken(|form| group(form, 2).rpe = Some(rpe)), [(at_group(2), Rpe)]);
        }

        let max = LiftMaxForm::OfLift { lift: "squat".into(), percent: -1.0 };
        assert_eq!(broken(|form| form.lifts[1].max = max), [(lift(1), Percent)]);
        let start =
            |index: u32, start: StartForm| broken(|form| form.tracks[index as usize].start = start);
        assert_eq!(start(1, StartForm::Weight { weight: kg(1e9) }), [(track(1), NoWeight)]);
        let of_max = StartForm::OfMax { lift: "squat".into(), percent: 2000.0 };
        assert_eq!(start(2, of_max), [(track(2), Percent)]);
        let of_track = StartForm::OfTrack { track: "asked".into(), percent: -2.0 };
        assert_eq!(start(3, of_track), [(track(3), Percent)]);

        let act = |action: ActionForm| {
            broken(|form| form.tracks[0].stages[0].rules[1].then = vec![action])
        };
        assert_eq!(act(ActionForm::Add { weight: kg(-1.0) }), [(rule(1), NoWeight)]);
        assert_eq!(act(ActionForm::Subtract { weight: kg(-1.0) }), [(rule(1), NoWeight)]);
        assert_eq!(act(ActionForm::Scale { percent: -1.0 }), [(rule(1), Percent)]);
        assert_eq!(act(ActionForm::TakeLifted { percent: -1.0 }), [(rule(1), Percent)]);
        let raise = ActionForm::RaiseMax { lift: "squat".into(), by: kg(-1.0) };
        assert_eq!(act(raise), [(rule(1), NoWeight)]);
        let when = vec![Condition::RpeAtMost { rpe: 11.0 }];
        assert_eq!(broken(|form| form.tracks[0].stages[0].rules[2].when = when), [(rule(2), Rpe)]);
        let review = ProgramPlace { block: Some(0), review: Some(0), ..AT };
        assert_eq!(broken(|form| form.blocks[0].review[0].add = kg(-1.0)), [(review, NoWeight)]);
        // All of them at once, together with what the check of the program finds.
        let many = broken(|form| {
            form.name.text = " ".into();
            group(form, 0).load = LoadForm::OfMax { percent: -1.0 };
            group(form, 2).rpe = Some(0.0);
        });
        assert_eq!(many, [(at_group(0), Percent), (at_group(2), Rpe), (AT, ProgramFault::NoName)]);
    }

    #[test]
    fn every_problem_of_a_program_has_a_word_on_the_wire() {
        use ProgramFault as F;
        let group = [
            (GroupProblem::Sets, F::Sets { most: 99 }),
            (GroupProblem::Reps, F::Reps { most: 999 }),
            (GroupProblem::Seconds, F::Seconds { most: 3600 }),
            (GroupProblem::RepRange, F::RepRange),
            (GroupProblem::ZeroShare, F::Percent),
            (GroupProblem::BackOffNotLighter, F::BackOffNotLighter),
            (GroupProblem::UpToWithoutRpe, F::UntilNeedsRpe),
            (GroupProblem::TooManyDrops, F::Drops { most: 20 }),
            (GroupProblem::DropNotLighter, F::DropNotLighter),
        ];
        let group = group.map(|(problem, fault)| (What::Group(problem), fault));
        let parts = [
            (Part::Blocks, ProgramPart::Blocks),
            (Part::Weeks, ProgramPart::Weeks),
            (Part::Days, ProgramPart::Days),
            (Part::Slots, ProgramPart::Exercises),
            (Part::Groups, ProgramPart::Groups),
            (Part::Stages, ProgramPart::Stages),
            (Part::Conditions, ProgramPart::Conditions),
        ];
        let parts =
            parts.map(|(part, wire)| (What::Count(part, 7), F::Count { part: wire, most: 7 }));
        let x = || "x".to_string();
        let others = [
            (What::Empty, F::NoName),
            (What::Duplicate(x()), F::SameId { id: x() }),
            (What::NoSuchLift(x()), F::NoSuchLift { lift: x() }),
            (What::NoSuchTrack(x()), F::NoSuchTrack { track: x() }),
            (What::NoSuchStage(x()), F::NoSuchStage { stage: x() }),
            (What::Circle, F::Circle),
            (What::ZeroShare, F::Percent),
            (What::NotAnOwnMax(x()), F::NotAnOwnMax { lift: x() }),
            (What::PercentWithoutLift, F::PercentNeedsLift),
            (What::WorkingWithoutTrack, F::WorkingWeightNeedsTrack),
            (What::RuleWithoutTrack, F::RuleNeedsTrack),
            (What::BackOffWithoutTopSet, F::BackOffNeedsTopSet),
            (What::NoSets, F::NoSets),
            (What::Rest, F::Rest { most: 3600 }),
            (What::Minutes, F::Minutes { most: 1440 }),
            (What::LongTier, F::LongTier { most: 20 }),
            (What::TooManySets, F::TooManySets { most: 100 }),
            (What::LonelySuperset(x()), F::LonelySuperset { label: x() }),
        ];
        for (what, expected) in others.into_iter().chain(group).chain(parts) {
            assert_eq!(fault(&what), expected, "{what:?}");
        }
        let everywhere = Place {
            lift: Some(0),
            track: Some(1),
            block: Some(2),
            week: Some(3),
            day: Some(4),
            slot: Some(5),
            stage: Some(6),
            group: Some(7),
            rule: Some(8),
            review: Some(9),
        };
        let place = place(everywhere);
        assert_eq!([place.lift, place.track, place.block], [Some(0), Some(1), Some(2)]);
        assert_eq!([place.week, place.day, place.slot], [Some(3), Some(4), Some(5)]);
        assert_eq!([place.stage, place.group], [Some(6), Some(7)]);
        assert_eq!([place.rule, place.review], [Some(8), Some(9)]);
    }

    #[test]
    fn conditions_that_hold_together_are_one_list() {
        let when = |when: Vec<Condition>| {
            let mut changed = form();
            changed.tracks[0].stages[0].rules[0].when = when;
            let (program, problems) = read_form(&changed, &shown("en"));
            (program.tracks[0].stages[0].rules[0].when.clone(), problems.len())
        };
        assert_eq!(when(vec![Condition::TopOfRange]), (When::TopOfRange, 0));
        let two = when(vec![Condition::TopOfRange, Condition::TotalRepsDone]);
        assert_eq!(two, (When::All(vec![When::TopOfRange, When::TotalRepsDone]), 0));
        assert_eq!(when(vec![]), (When::All(vec![]), 1));
    }
}

#[cfg(test)]
mod tests {
    use std::sync::Arc;

    use fittin_core::{Kind, OneRepMaxFormula, WeightUnit};
    use fittin_library::Library;
    use fittin_plan::builtin;
    use fittin_plan::program::from_v1::convert;
    use fittin_plan::program::{MaxKind, WeekKind as PlanWeekKind, sets};

    use super::*;
    use crate::wire;

    fn shown(language: &str) -> Shown {
        Shown {
            library: Arc::new(Library::default()),
            language: language.to_string(),
            unit: WeightUnit::Kg,
            formula: OneRepMaxFormula::Epley,
        }
    }

    fn both(en: &str, zh: &str) -> Text {
        let mut text = Text::plain(en);
        text.translations.insert("zh".to_string(), zh.to_string());
        text
    }

    fn kg(value: f64) -> fittin_core::Weight {
        fittin_core::Weight::kg(value).unwrap()
    }

    fn pct(percent: f64) -> Ratio {
        Ratio::percent(percent).unwrap()
    }

    fn slot(id: &str, name: &str, lift: Option<&str>, track: Option<&str>, text: &str) -> Slot {
        Slot {
            exercise: Exercise::named(id, name),
            lift: lift.map(str::to_string),
            track: track.map(str::to_string),
            sets: if text.is_empty() { Vec::new() } else { sets::parse(text).unwrap() },
            rest_seconds: None,
            note: Text::default(),
            rules: Vec::new(),
            superset: None,
            tier: None,
        }
    }

    /// A program with every kind of part.
    fn everything() -> Program {
        let rule = |when, then| Rule { when, then };
        let rules = vec![
            rule(
                When::All(vec![When::AllSetsDone, When::RpeAtMost(Rpe::new(8.5).unwrap())]),
                vec![Then::Add(kg(2.5)), Then::RaiseMax { lift: "squat".into(), by: kg(5.0) }],
            ),
            rule(When::AnySetMissed, vec![Then::Subtract(kg(5.0)), Then::Scale(pct(90.0))]),
            rule(When::TopOfRange, vec![Then::TakeLifted(pct(85.0))]),
            rule(When::LastSetReps { at_least: 8 }, vec![Then::GoToStage("heavy".into())]),
            rule(When::RpeAsPlanned, vec![]),
            rule(When::TotalRepsDone, vec![]),
            rule(When::Always, vec![]),
        ];
        let stage = |id: &str, name: Text, text: &str| Stage {
            id: id.into(),
            name: name.text,
            translations: name.translations,
            groups: sets::parse(text).unwrap(),
            rules: vec![],
        };
        let ladder = vec![
            Stage { rules: rules.clone(), ..stage("light", both("5x3", "5 组 3 次"), "5x3 w") },
            stage("heavy", Text::default(), "10x1 105%w, 1x5+ w"),
        ];
        let only = || vec![stage("only", Text::default(), "3x8-12 w, 2x5-10+ 60%w")];
        let track = |id: &str, start, stages| Track { id: id.into(), start, stages };
        let of_max = Start::OfMax { lift: "squat".into(), share: pct(85.0) };
        let of_track = Start::OfTrack { track: "asked".into(), share: pct(70.0) };
        let mut curl = slot("barbell_curl", "Barbell Curl (21s)", None, Some("fixed"), "");
        curl.exercise.equipment = Some(Kind::Dumbbell);
        curl.superset = Some("A".into());
        curl.tier = Some("T3".into());
        let mut row = slot("barbell_row", "Row", None, Some("shared"), "");
        row.superset = Some("A".into());
        row.rest_seconds = Some(90);
        row.note = both("Slow", "慢");
        row.rules = rules[..1].to_vec();
        let mut squat = slot(
            "competition_squat",
            "Competition Squat",
            Some("squat"),
            None,
            "wu 2x5 50%, <=6x3 @9, 1x1 @8, 4x3 -10%, 1x3 80% @7.5, 1x5 100kg, 1x5 225lb",
        );
        squat.exercise.name = both("Competition Squat", "竞技深蹲");
        let day = |name: Text, minutes, slots| Day { name, minutes, slots };
        let weeks = vec![
            Week {
                name: both("Intro", "入门"),
                kind: PlanWeekKind::Normal,
                days: vec![
                    day(both("Squat Day", "深蹲日"), Some(75), vec![squat, curl, row]),
                    day(Text::plain("B"), None, vec![slot("plank", "Plank", None, None, "3x30s")]),
                ],
            },
            Week {
                name: Text::default(),
                kind: PlanWeekKind::Deload,
                days: vec![day(
                    Text::plain("C"),
                    None,
                    vec![slot("front_squat", "Front Squat", Some("front"), Some("asked"), "")],
                )],
            },
        ];
        let lift = |id: &str, name: Text, max| Lift { id: id.into(), name, max };
        Program {
            id: "mine".into(),
            name: both("Everything", "所有"),
            description: Text::plain("All of it"),
            lifts: vec![
                lift("squat", both("Squat", "深蹲"), MaxSource::Own(MaxKind::FiveRepMax)),
                lift(
                    "front",
                    Text::plain("Front"),
                    MaxSource::OfLift { lift: "squat".into(), share: pct(82.5) },
                ),
            ],
            tracks: vec![
                track("asked", Start::Ask, ladder),
                track("fixed", Start::Weight(kg(20.0)), only()),
                track("of-max", of_max, only()),
                track("shared", of_track, only()),
            ],
            blocks: vec![Block {
                name: both("Block", "阶段"),
                weeks,
                review: vec![MaxChange { lift: "squat".into(), add: kg(5.0) }],
            }],
            at_end: AtEnd::Finish,
        }
    }

    fn form() -> ProgramForm {
        program_form(&everything(), 3, &shown("en"))
    }

    #[test]
    fn a_form_that_was_not_changed_gives_the_same_program() {
        let built_in = builtin::all().unwrap();
        let programs = built_in.iter().map(|template| convert(template).program);
        for program in programs.chain([everything()]) {
            assert_eq!(check::check(&program), vec![], "{}", program.id);
            for language in ["en", "zh"] {
                let form = program_form(&program, 7, &shown(language));
                assert_eq!((form.version, form.language.as_str()), (7, language));
                // Also when the lifter changes the language while the form is open.
                for now in ["en", "zh"] {
                    let read = read_form(&form, &shown(now));
                    assert_eq!(read, (program.clone(), vec![]), "{} {language}", program.id);
                }
            }
        }
    }

    #[test]
    fn a_form_shows_its_texts_in_one_language_and_numbers_as_they_are_typed() {
        let form = program_form(&everything(), 3, &shown("zh"));
        assert_eq!(form.name.text, "所有");
        assert_eq!(form.name.saved.get("").map(String::as_str), Some("Everything"));
        assert!(!form.repeats);
        assert_eq!(form.lifts[1].max, LiftMaxForm::OfLift { lift: "squat".into(), percent: 82.5 });
        assert_eq!(form.tracks[0].stages[0].name.text, "5 组 3 次");
        let day = &form.blocks[0].weeks[0].days[0];
        // As everywhere: the library's name, unless the program says more.
        let names: Vec<&str> = day.slots.iter().map(|slot| slot.name.text.as_str()).collect();
        assert_eq!(names, ["竞技深蹲", "Barbell Curl (21s)", "Row"]);
        let loads: Vec<&LoadForm> = day.slots[0].groups.iter().map(|group| &group.load).collect();
        let fixed = |value, unit| LoadForm::Fixed { weight: Weight { value, unit } };
        assert_eq!(
            loads,
            [
                &LoadForm::OfMax { percent: 50.0 },
                &LoadForm::Open,
                &LoadForm::Open,
                &LoadForm::BackOff { percent: 10.0 },
                &LoadForm::OfMax { percent: 80.0 },
                &fixed(100.0, wire::WeightUnit::Kg),
                &fixed(225.0, wire::WeightUnit::Lbs),
            ]
        );
        assert!(day.slots[0].groups[1].until_rpe);
        assert_eq!(day.slots[0].groups[1].sets, 6);
        assert_eq!(form.tracks[0].stages[1].groups[0].load, LoadForm::OfWorking { percent: 105.0 });
    }

    #[test]
    fn a_text_the_lifter_changed_has_no_translations() {
        let mut changed = form();
        changed.name.text = "  Mine ".into();
        changed.blocks[0].weeks[0].days[0].name = new_text("Heavy");
        changed.blocks[0].weeks[0].days[0].slots[2].note.text = String::new();
        let (program, problems) = read_form(&changed, &shown("en"));
        assert_eq!(problems, vec![]);
        assert_eq!(program.name, Text::plain("Mine"));
        let day = &program.blocks[0].weeks[0].days[0];
        assert_eq!(day.name, Text::plain("Heavy"));
        assert!(day.slots[2].note.is_empty());
        // The others keep theirs.
        assert_eq!(program.blocks[0].name, both("Block", "阶段"));
    }

    #[test]
    fn an_exercise_that_is_put_in_gets_both_names_of_the_library() {
        let named = |id: &str, name: EditText| {
            let mut changed = form();
            let slot = &mut changed.blocks[0].weeks[0].days[1].slots[0];
            slot.exercise = id.into();
            slot.name = name;
            let program = read_form(&changed, &shown("en")).0;
            program.blocks[0].weeks[0].days[1].slots[0].exercise.clone()
        };
        let press = named("overhead_press", new_text("Overhead Press"));
        assert_eq!(press.id, "overhead_press");
        assert_eq!(press.name, both("Standing Barbell Overhead Press", "站姿杠铃推举"));
        // The old name is still in the form.
        let old = EditText { text: "卧推".into(), ..edit(&Text::plain("Plank"), "en") };
        assert_eq!(named("bench_press", old).name, both("Bench Press", "卧推"));
        // The lifter calls it something else, or nobody knows it.
        assert_eq!(
            named("bench_press", new_text(" Bench, slow ")).name,
            Text::plain("Bench, slow")
        );
        assert_eq!(named("sled", new_text("Sled")).name, Text::plain("Sled"));
    }

    #[test]
    fn a_new_program_has_a_day_and_wants_a_name_and_an_exercise() {
        let place = |block: Option<u32>| ProgramPlace {
            block,
            week: block,
            day: block,
            ..ProgramPlace::default()
        };
        for (language, day) in [("en", "Day 1"), ("zh", "第 1 天")] {
            let form = empty_form(language);
            assert_eq!(form.language, language);
            assert_eq!(form.blocks[0].weeks[0].days[0].name.text, day);
            let (program, problems) = read_form(&form, &shown("en"));
            assert_eq!(program.at_end, AtEnd::Repeat);
            assert_eq!(
                problems,
                [
                    ProgramProblem { place: place(None), problem: ProgramFault::NoName },
                    ProgramProblem {
                        place: place(Some(0)),
                        problem: ProgramFault::Count { part: ProgramPart::Exercises, most: 40 },
                    },
                ]
            );
        }
    }

    /// What is wrong after one change, each as its place and problem.
    fn broken(change: impl FnOnce(&mut ProgramForm)) -> Vec<(ProgramPlace, ProgramFault)> {
        let mut form = form();
        change(&mut form);
        let problems = read_form(&form, &shown("en")).1;
        problems.into_iter().map(|problem| (problem.place, problem.problem)).collect()
    }

    fn group(form: &mut ProgramForm, index: usize) -> &mut GroupForm {
        &mut form.blocks[0].weeks[0].days[0].slots[0].groups[index]
    }

    const AT: ProgramPlace = ProgramPlace {
        lift: None,
        track: None,
        block: None,
        week: None,
        day: None,
        slot: None,
        stage: None,
        group: None,
        rule: None,
        review: None,
    };

    fn at_group(group: u32) -> ProgramPlace {
        let zero = Some(0);
        ProgramPlace { block: zero, week: zero, day: zero, slot: zero, group: Some(group), ..AT }
    }

    #[test]
    fn a_number_that_is_none_is_told_with_its_place() {
        use ProgramFault::{Percent, Rpe, Weight as NoWeight};
        let kg = |value| Weight { value, unit: wire::WeightUnit::Kg };
        let lift = |index| ProgramPlace { lift: Some(index), ..AT };
        let track = |index| ProgramPlace { track: Some(index), ..AT };
        let rule = |index| ProgramPlace { stage: Some(0), rule: Some(index), ..track(0) };

        let load = |load: LoadForm| broken(|form| group(form, 0).load = load);
        for percent in [-1.0, 1001.0, f64::NAN, f64::INFINITY] {
            assert_eq!(load(LoadForm::OfMax { percent }), [(at_group(0), Percent)], "{percent}");
        }
        assert_eq!(load(LoadForm::OfWorking { percent: -5.0 })[0], (at_group(0), Percent));
        let back_off = |percent| broken(|form| group(form, 3).load = LoadForm::BackOff { percent });
        assert_eq!(back_off(100.5), [(at_group(3), Percent)]);
        assert_eq!(back_off(-1.0), [(at_group(3), Percent)]);
        assert_eq!(back_off(100.0), [(at_group(3), Percent)]);
        assert_eq!(back_off(0.0), [(at_group(3), ProgramFault::BackOffNotLighter)]);
        assert_eq!(back_off(99.5), []);
        assert_eq!(load(LoadForm::Fixed { weight: kg(-1.0) }), [(at_group(0), NoWeight)]);
        for rpe in [8.3, 0.0, 10.5] {
            assert_eq!(broken(|form| group(form, 2).rpe = Some(rpe)), [(at_group(2), Rpe)]);
        }

        let max = LiftMaxForm::OfLift { lift: "squat".into(), percent: -1.0 };
        assert_eq!(broken(|form| form.lifts[1].max = max), [(lift(1), Percent)]);
        let start =
            |index: u32, start: StartForm| broken(|form| form.tracks[index as usize].start = start);
        assert_eq!(start(1, StartForm::Weight { weight: kg(1e9) }), [(track(1), NoWeight)]);
        let of_max = StartForm::OfMax { lift: "squat".into(), percent: 2000.0 };
        assert_eq!(start(2, of_max), [(track(2), Percent)]);
        let of_track = StartForm::OfTrack { track: "asked".into(), percent: -2.0 };
        assert_eq!(start(3, of_track), [(track(3), Percent)]);

        let act = |action: ActionForm| {
            broken(|form| form.tracks[0].stages[0].rules[1].then = vec![action])
        };
        assert_eq!(act(ActionForm::Add { weight: kg(-1.0) }), [(rule(1), NoWeight)]);
        assert_eq!(act(ActionForm::Subtract { weight: kg(-1.0) }), [(rule(1), NoWeight)]);
        assert_eq!(act(ActionForm::Scale { percent: -1.0 }), [(rule(1), Percent)]);
        assert_eq!(act(ActionForm::TakeLifted { percent: -1.0 }), [(rule(1), Percent)]);
        let raise = ActionForm::RaiseMax { lift: "squat".into(), by: kg(-1.0) };
        assert_eq!(act(raise), [(rule(1), NoWeight)]);
        let when = vec![Condition::RpeAtMost { rpe: 11.0 }];
        assert_eq!(broken(|form| form.tracks[0].stages[0].rules[2].when = when), [(rule(2), Rpe)]);
        let review = ProgramPlace { block: Some(0), review: Some(0), ..AT };
        assert_eq!(broken(|form| form.blocks[0].review[0].add = kg(-1.0)), [(review, NoWeight)]);
        // All of them at once, together with what the check of the program finds.
        let many = broken(|form| {
            form.name.text = " ".into();
            group(form, 0).load = LoadForm::OfMax { percent: -1.0 };
            group(form, 2).rpe = Some(0.0);
        });
        assert_eq!(many, [(at_group(0), Percent), (at_group(2), Rpe), (AT, ProgramFault::NoName)]);
    }

    #[test]
    fn every_problem_of_a_program_has_a_word_on_the_wire() {
        use ProgramFault as F;
        let group = [
            (GroupProblem::Sets, F::Sets { most: 99 }),
            (GroupProblem::Reps, F::Reps { most: 999 }),
            (GroupProblem::Seconds, F::Seconds { most: 3600 }),
            (GroupProblem::RepRange, F::RepRange),
            (GroupProblem::ZeroShare, F::Percent),
            (GroupProblem::BackOffNotLighter, F::BackOffNotLighter),
            (GroupProblem::UpToWithoutRpe, F::UntilNeedsRpe),
        ];
        let group = group.map(|(problem, fault)| (What::Group(problem), fault));
        let parts = [
            (Part::Blocks, ProgramPart::Blocks),
            (Part::Weeks, ProgramPart::Weeks),
            (Part::Days, ProgramPart::Days),
            (Part::Slots, ProgramPart::Exercises),
            (Part::Groups, ProgramPart::Groups),
            (Part::Stages, ProgramPart::Stages),
            (Part::Conditions, ProgramPart::Conditions),
        ];
        let parts =
            parts.map(|(part, wire)| (What::Count(part, 7), F::Count { part: wire, most: 7 }));
        let x = || "x".to_string();
        let others = [
            (What::Empty, F::NoName),
            (What::Duplicate(x()), F::SameId { id: x() }),
            (What::NoSuchLift(x()), F::NoSuchLift { lift: x() }),
            (What::NoSuchTrack(x()), F::NoSuchTrack { track: x() }),
            (What::NoSuchStage(x()), F::NoSuchStage { stage: x() }),
            (What::Circle, F::Circle),
            (What::ZeroShare, F::Percent),
            (What::NotAnOwnMax(x()), F::NotAnOwnMax { lift: x() }),
            (What::PercentWithoutLift, F::PercentNeedsLift),
            (What::WorkingWithoutTrack, F::WorkingWeightNeedsTrack),
            (What::RuleWithoutTrack, F::RuleNeedsTrack),
            (What::BackOffWithoutTopSet, F::BackOffNeedsTopSet),
            (What::NoSets, F::NoSets),
            (What::Rest, F::Rest { most: 3600 }),
            (What::Minutes, F::Minutes { most: 1440 }),
            (What::LongTier, F::LongTier { most: 20 }),
            (What::TooManySets, F::TooManySets { most: 100 }),
            (What::LonelySuperset(x()), F::LonelySuperset { label: x() }),
        ];
        for (what, expected) in others.into_iter().chain(group).chain(parts) {
            assert_eq!(fault(&what), expected, "{what:?}");
        }
        let everywhere = Place {
            lift: Some(0),
            track: Some(1),
            block: Some(2),
            week: Some(3),
            day: Some(4),
            slot: Some(5),
            stage: Some(6),
            group: Some(7),
            rule: Some(8),
            review: Some(9),
        };
        let place = place(everywhere);
        assert_eq!([place.lift, place.track, place.block], [Some(0), Some(1), Some(2)]);
        assert_eq!([place.week, place.day, place.slot], [Some(3), Some(4), Some(5)]);
        assert_eq!([place.stage, place.group], [Some(6), Some(7)]);
        assert_eq!([place.rule, place.review], [Some(8), Some(9)]);
    }

    #[test]
    fn conditions_that_hold_together_are_one_list() {
        let when = |when: Vec<Condition>| {
            let mut changed = form();
            changed.tracks[0].stages[0].rules[0].when = when;
            let (program, problems) = read_form(&changed, &shown("en"));
            (program.tracks[0].stages[0].rules[0].when.clone(), problems.len())
        };
        assert_eq!(when(vec![Condition::TopOfRange]), (When::TopOfRange, 0));
        let two = when(vec![Condition::TopOfRange, Condition::TotalRepsDone]);
        assert_eq!(two, (When::All(vec![When::TopOfRange, When::TotalRepsDone]), 0));
        assert_eq!(when(vec![]), (When::All(vec![]), 1));
    }
}
