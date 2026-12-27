//! Between a program and the form the lifter changes it with.
//!
//! A form that was not changed gives exactly the program it was read from.

use fittin_core::{Ratio, Rpe};
use fittin_library::Found;
use fittin_plan::program::{
    self as plan, AtEnd, Block, Day, Exercise, GroupProblem, Lift, Load, MaxChange, MaxSource,
    Part, Place, Program, Rule, SetGroup, Sets, Slot, Stage, Start, Text, Then, Track, Week, What,
    When, check as limits, check,
};

use crate::Shown;
use crate::convert::{core_reps, core_role, core_unit, reps, role, weight};
use crate::exercises::text;
use crate::program::conditions;
use crate::wire::{
    ActionForm, BlockForm, Condition, DayForm, EditText, GroupForm, LiftForm, LiftMaxForm,
    LoadForm, ProgramFault, ProgramForm, ProgramPart, ProgramPlace, ProgramProblem, ReviewForm,
    RuleForm, SlotForm, StageForm, StartForm, TrackForm, WeekForm, WeekKind, Weight,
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
    let tracks = program.tracks.iter().map(|track| track_form(track, language));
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

pub(crate) fn track_form(track: &Track, language: &str) -> TrackForm {
    TrackForm {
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
    }
}

pub(crate) fn rule_form(rule: &Rule) -> RuleForm {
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

/// An exercise and its track. What is wrong in them is told by [`read_form`].
pub(crate) fn read_slot(
    slot: &SlotForm,
    track: Option<&TrackForm>,
    shown: &Shown,
) -> (Slot, Option<Track>) {
    let mut read = Read { shown, problems: Vec::new() };
    let at = Place::default();
    (read.slot(at, slot), track.map(|track| read.track(at, track)))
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
        let slots = form.slots.iter().enumerate();
        let slots = slots.map(|(index, slot)| self.slot(Place { slot: Some(index), ..at }, slot));
        let slots = slots.collect();
        Day { name: self.text(&form.name), minutes: form.minutes, slots }
    }

    fn slot(&mut self, at: Place, slot: &SlotForm) -> Slot {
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
                    LoadForm::BackOff { percent } => Load::OfTopSet(self.back_off(at, percent)),
                    LoadForm::OfWorking { percent } => Load::OfWorking(self.percent(at, percent)),
                },
                rpe: form.rpe.map(|rpe| self.rpe(at, rpe)),
            }
        });
        groups.collect()
    }

    /// What is left of the top set.
    fn back_off(&mut self, at: Place, less: f64) -> Ratio {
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
    }
}
