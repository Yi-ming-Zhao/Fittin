//! Programs the model proposes: a new one, or changes to one there is.
//!
//! The model writes a day as text, as the lifter can (`Squat: wu 1x5 50%, 4x3 80%`), and
//! says what to do with whole weeks. Everything goes through the form the lifter's own
//! changes go through, so what cannot be saved there cannot be proposed here.

use fittin_agent::tools::{EditArgs, EditKind, NewProgramArgs, ProgramChangeArgs, WeekKindArg};
use serde_json::json;

use super::{No, no};
use crate::Core;
use crate::form::{new_text, read_form};
use crate::wire::{
    ActionForm, BlockForm, ChangeLabel, ChangeRow, ChangeValue, Condition, DayForm, GroupForm,
    LiftForm, LiftMaxForm, LoadForm, MaxKind, ProgramForm, Response, RuleForm, SlotForm, StageForm,
    StartForm, TrackForm, WeekForm, WeekKind, Weight, WeightUnit,
};

/// A program with its weeks in one row, each with where it comes from.
struct Weeks(Vec<Week>);

struct Week {
    block: usize,
    /// Which week it was, counted from 0 over the whole program.
    was: Option<usize>,
    form: WeekForm,
    /// Which day of that week each of its days was.
    days: Vec<Option<usize>>,
}

impl Weeks {
    fn of(form: &ProgramForm) -> Self {
        let blocks = form.blocks.iter().enumerate();
        let weeks = blocks.flat_map(|(block, it)| it.weeks.iter().map(move |week| (block, week)));
        let week = |(was, (block, form)): (usize, (usize, &WeekForm))| Week {
            block,
            was: Some(was),
            form: form.clone(),
            days: (0..form.days.len()).map(Some).collect(),
        };
        Self(weeks.enumerate().map(week).collect())
    }

    /// The weeks back in their blocks. A block without weeks goes.
    fn into_blocks(
        self,
        blocks: &[BlockForm],
    ) -> (Vec<BlockForm>, Vec<(Option<usize>, Vec<Option<usize>>)>) {
        let mut form: Vec<BlockForm> =
            blocks.iter().map(|block| BlockForm { weeks: Vec::new(), ..block.clone() }).collect();
        let mut origins = Vec::new();
        for week in self.0 {
            form[week.block].weeks.push(week.form);
            origins.push((week.was, week.days));
        }
        form.retain(|block| !block.weeks.is_empty());
        (form, origins)
    }

    fn at(&mut self, number: u32) -> Result<&mut Week, No> {
        let most = self.0.len();
        match (number as usize).checked_sub(1).and_then(|at| self.0.get_mut(at)) {
            Some(week) => Ok(week),
            None => no(format!("there is no week {number}; the program has {most}")),
        }
    }
}

/// Every week from 0, and where its days were.
type Origins = Vec<(Option<usize>, Vec<Option<usize>>)>;

impl Core {
    /// The form after the changes of the model, with what the lifter sees of them.
    pub(super) fn changed_program(
        &self,
        args: &ProgramChangeArgs,
    ) -> Result<(ProgramForm, Vec<ChangeRow>), No> {
        let current = self.active_program()?;
        let Some(id) = args.program.clone().or(current) else {
            return no("no program is being run; give the id of one from list_programs");
        };
        if self.startable_one(&id)?.is_none() {
            return no(format!("there is no program {id}; see list_programs"));
        }
        let before = self.program_form(Some(&id))?;
        let mut after = before.clone();
        if let Some(name) = args.name.as_deref().map(str::trim).filter(|name| !name.is_empty()) {
            after.name = new_text(name);
        }
        let mut weeks = Weeks::of(&before);
        for edit in &args.edits {
            self.edit(&mut weeks, &before, edit)?;
        }
        let (blocks, origins) = weeks.into_blocks(&before.blocks);
        after.blocks = blocks;
        self.checked(&after)?;
        let rows = self.rows_between(&before, &after, &origins)?;
        if rows.is_empty() {
            return no("this changes nothing");
        }
        Ok((after, rows))
    }

    /// What is wrong with a form, in words the model can act on.
    fn checked(&self, form: &ProgramForm) -> Result<(), No> {
        let (_, problems) = read_form(form, &self.shown()?);
        if problems.is_empty() {
            return Ok(());
        }
        let some: Vec<_> = problems.iter().take(6).collect();
        no(format!("the program cannot be saved like this (places count from 0): {}", json!(some)))
    }

    fn edit(&self, weeks: &mut Weeks, before: &ProgramForm, edit: &EditArgs) -> Result<(), No> {
        let wanted = |weeks: &Weeks| -> Vec<u32> {
            if edit.weeks.is_empty() {
                (1..=weeks.0.len() as u32).collect()
            } else {
                edit.weeks.clone()
            }
        };
        match edit.kind {
            EditKind::SetDay | EditKind::RemoveDay => {
                let Some(number) = edit.day else { return no("say which day") };
                for week in wanted(weeks) {
                    let week = weeks.at(week)?;
                    let at = (number as usize).wrapping_sub(1);
                    if at >= week.form.days.len() {
                        return no(format!("this week has no day {number}"));
                    }
                    if edit.kind == EditKind::RemoveDay {
                        week.form.days.remove(at);
                        week.days.remove(at);
                    } else {
                        let day = week.form.days[at].clone();
                        week.form.days[at] = self.written_day(edit, day, before)?;
                    }
                }
            }
            EditKind::AddDay => {
                for week in wanted(weeks) {
                    let week = weeks.at(week)?;
                    let day = DayForm { name: new_text(""), minutes: None, slots: Vec::new() };
                    week.form.days.push(self.written_day(edit, day, before)?);
                    week.days.push(None);
                }
            }
            EditKind::SwapExercise => {
                let (Some(from), Some(to)) = (&edit.exercise, &edit.with) else {
                    return no("say which exercise, and with which");
                };
                let names = self.shown()?;
                let from = self.meant_exercise(from, &names)?;
                let to = self.meant_exercise(to, &names)?;
                let mut swapped = false;
                for week in wanted(weeks) {
                    let days = weeks.at(week)?.form.days.iter_mut().zip(1..);
                    let days = days.filter(|(_, number)| edit.day.is_none_or(|it| it == *number));
                    for slot in days.flat_map(|(day, _)| &mut day.slots) {
                        if slot.exercise == from.id {
                            slot.exercise.clone_from(&to.id);
                            slot.name = new_text(&to.name);
                            slot.equipment = None;
                            swapped = true;
                        }
                    }
                }
                if !swapped {
                    return no(format!("{} is not in these weeks", from.name));
                }
            }
            EditKind::AddWeek => {
                let (Some(after), Some(of)) = (edit.after, edit.copy_of) else {
                    return no("say after which week, and which week it is like");
                };
                let kind = edit.week_kind;
                let mut form = weeks.at(of)?.form.clone();
                let (block, at) = match after {
                    0 => (weeks.at(1)?.block, 0),
                    after => (weeks.at(after)?.block, after as usize),
                };
                form.name = new_text(edit.name.as_deref().unwrap_or_default());
                form.kind = kind.map_or(form.kind, week_kind);
                let percent = edit.load_percent.unwrap_or(100.0);
                if !(1.0..=200.0).contains(&percent) {
                    return no("load_percent is from 1 to 200");
                }
                let easy = matches!(form.kind, WeekKind::Deload | WeekKind::Taper);
                for slot in form.days.iter_mut().flat_map(|day| &mut day.slots) {
                    ease(slot, before, percent, edit.most_sets, easy);
                }
                let days = vec![None; form.days.len()];
                weeks.0.insert(at, Week { block, was: None, form, days });
            }
            EditKind::RemoveWeek => {
                let mut numbers = edit.weeks.clone();
                numbers.sort_unstable();
                numbers.dedup();
                if numbers.is_empty() || numbers.len() >= weeks.0.len() {
                    return no("say which weeks; at least one has to stay");
                }
                for number in numbers.into_iter().rev() {
                    weeks.at(number)?;
                    weeks.0.remove(number as usize - 1);
                }
            }
        }
        Ok(())
    }

    /// A day as the model wrote it. Exercises that were in it keep their rules, rests and
    /// notes, and a new one that the program has elsewhere takes its weights as it does there.
    fn written_day(
        &self,
        edit: &EditArgs,
        day: DayForm,
        program: &ProgramForm,
    ) -> Result<DayForm, No> {
        let Some(text) = edit.text.as_deref() else { return no("write the day as text") };
        let had: Vec<String> = day.slots.iter().map(|slot| slot.exercise.clone()).collect();
        let mut read = self.day_of(text, day)?;
        for slot in read.slots.iter_mut().filter(|slot| !had.contains(&slot.exercise)) {
            let same = slots(program).find(|other| other.exercise == slot.exercise);
            if let Some(same) = same {
                slot.lift.clone_from(&same.lift);
                slot.track.clone_from(&same.track);
                slot.rest_seconds = same.rest_seconds;
            }
        }
        if let Some(name) = edit.name.as_deref() {
            read.name = new_text(name.trim());
        }
        Ok(read)
    }

    fn day_of(&self, text: &str, day: DayForm) -> Result<DayForm, No> {
        match self.read_day(text, day)? {
            Response::DayForm(day) if day.slots.is_empty() => no("a day needs an exercise"),
            Response::DayForm(day) => Ok(day),
            Response::TextProblem(problem) => {
                no(format!("the day cannot be read: {}", json!(problem)))
            }
            _ => no("the day cannot be read"),
        }
    }

    // ---- A new program ----

    pub(super) fn new_program(
        &self,
        args: &NewProgramArgs,
    ) -> Result<(ProgramForm, Vec<ChangeRow>), No> {
        let mut form = self.program_form(None)?;
        let unit = self.settings()?.unit;
        let names = self.shown()?;
        form.name = new_text(args.name.trim());
        form.description = new_text(args.about.as_deref().unwrap_or_default().trim());
        form.repeats = args.repeats;
        let mut lifts: Vec<(String, String)> = Vec::new();
        for (max, number) in args.maxes.iter().zip(1..) {
            let lift = format!("lift-{number}");
            let kind = match max.kind.as_str() {
                "one_rep_max" => MaxKind::OneRepMax,
                "training_max" => MaxKind::TrainingMax,
                other => return no(format!("{other:?} is not one_rep_max or training_max")),
            };
            let mut name = None;
            for exercise in &max.exercises {
                let exercise = self.meant_exercise(exercise, &names)?;
                name.get_or_insert(exercise.name);
                lifts.push((exercise.id, lift.clone()));
            }
            let Some(name) = name else { return no("a max needs an exercise") };
            form.lifts.push(LiftForm {
                id: lift,
                name: new_text(&name),
                max: LiftMaxForm::Own { kind },
            });
        }
        let mut tracks: Vec<(String, String)> = Vec::new();
        for (working, number) in args.working.iter().zip(1..) {
            let exercise = self.meant_exercise(&working.exercise, &names)?;
            let track = format!("track-{number}");
            form.tracks.push(track_form(&track, working.start, working.add, unit));
            tracks.push((exercise.id, track));
        }
        let of = |list: &[(String, String)], exercise: &str| {
            list.iter().find(|(id, _)| id == exercise).map(|(_, it)| it.clone())
        };
        let mut weeks = Vec::new();
        for week in &args.weeks {
            let mut days = Vec::new();
            for day in &week.days {
                let empty =
                    DayForm { name: new_text(day.name.trim()), minutes: None, slots: Vec::new() };
                let mut read = self.day_of(&day.text, empty)?;
                for slot in &mut read.slots {
                    slot.lift = of(&lifts, &slot.exercise);
                    let uses = |load: fn(&LoadForm) -> bool| {
                        slot.groups.iter().any(|group| load(&group.load))
                    };
                    if uses(|load| matches!(load, LoadForm::OfWorking { .. })) {
                        slot.track = of(&tracks, &slot.exercise);
                        if slot.track.is_none() {
                            let name = &slot.name.text;
                            return no(format!("{name} uses w; list it under working"));
                        }
                    }
                    if uses(|load| matches!(load, LoadForm::OfMax { .. })) && slot.lift.is_none() {
                        let name = &slot.name.text;
                        return no(format!("{name} uses a percentage; list it under maxes"));
                    }
                }
                days.push(read);
            }
            weeks.push(WeekForm {
                name: new_text(week.name.as_deref().unwrap_or_default().trim()),
                kind: week.kind.map_or(WeekKind::Normal, week_kind),
                days,
            });
        }
        // What nothing uses is not asked for when the program starts.
        let used = |id: &str| {
            let mut slots = weeks.iter().flat_map(|week| &week.days).flat_map(|day| &day.slots);
            slots.any(|slot| slot.lift.as_deref() == Some(id) || slot.track.as_deref() == Some(id))
        };
        form.lifts.retain(|lift| used(&lift.id));
        form.tracks.retain(|track| used(&track.id));
        form.blocks = vec![BlockForm { name: new_text(""), weeks, review: Vec::new() }];
        self.checked(&form)?;
        let nothing = ProgramForm { blocks: Vec::new(), ..form.clone() };
        let origins: Origins =
            form.blocks[0].weeks.iter().map(|week| (None, vec![None; week.days.len()])).collect();
        let rows = self.rows_between(&nothing, &form, &origins)?;
        Ok((form, rows))
    }

    // ---- What the lifter sees ----

    /// Every difference between two forms, as text. The same change in several weeks is one
    /// row.
    fn rows_between(
        &self,
        before: &ProgramForm,
        after: &ProgramForm,
        origins: &Origins,
    ) -> Result<Vec<ChangeRow>, No> {
        let old: Vec<&WeekForm> = before.blocks.iter().flat_map(|block| &block.weeks).collect();
        let new: Vec<&WeekForm> = after.blocks.iter().flat_map(|block| &block.weeks).collect();
        let mut rows = Rows::default();
        if before.name.text != after.name.text {
            let text = |form: &ProgramForm| Some(form.name.text.clone());
            rows.add(ChangeLabel::ProgramName, text(before), text(after));
        }
        for (at, week) in old.iter().enumerate() {
            if !origins.iter().any(|(was, _)| *was == Some(at)) {
                for (day, number) in week.days.iter().zip(1..) {
                    let text = self.text_of(&day.slots)?;
                    rows.day(at, week, number, day, Some(text), None);
                }
            }
        }
        for (at, (week, (was, days))) in new.iter().zip(origins).enumerate() {
            let old_week = was.map(|was| old[was]);
            if let Some(old_week) = old_week {
                for (day, number) in old_week.days.iter().zip(1..) {
                    if !days.contains(&Some(number as usize - 1)) {
                        let text = self.text_of(&day.slots)?;
                        rows.day(at, week, number, day, Some(text), None);
                    }
                }
            }
            for ((day, number), was) in week.days.iter().zip(1..).zip(days) {
                let old_day = old_week.zip(*was).map(|(week, was)| &week.days[was]);
                match old_day {
                    None => {
                        let text = self.text_of(&day.slots)?;
                        rows.day(at, week, number, day, None, Some(text));
                    }
                    Some(old_day) if old_day != day => {
                        self.slots_between(&mut rows, at, number, old_day, day)?;
                    }
                    Some(_) => {}
                }
            }
        }
        Ok(rows.0)
    }

    fn slots_between(
        &self,
        rows: &mut Rows,
        week: usize,
        day: u32,
        before: &DayForm,
        after: &DayForm,
    ) -> Result<(), No> {
        let known = rows.0.len();
        let mut left: Vec<&SlotForm> = before.slots.iter().collect();
        let mut seen = false;
        for slot in &after.slots {
            let same = left.iter().position(|old| old.exercise == slot.exercise);
            let old = same.map(|at| left.remove(at));
            if old.is_some_and(|old| old.groups == slot.groups) {
                continue;
            }
            seen = true;
            let old = old.map(|old| self.sets_of(old)).transpose()?;
            rows.slot(week, day, slot, old, Some(self.sets_of(slot)?));
        }
        for old in left {
            seen = true;
            rows.slot(week, day, old, Some(self.sets_of(old)?), None);
        }
        // Another name or order: the day as a whole.
        if !seen && rows.0.len() == known {
            let (old, new) = (self.text_of(&before.slots)?, self.text_of(&after.slots)?);
            if old != new || before.name.text != after.name.text {
                let named = |day: &DayForm, text: &str| {
                    Some(if day.name.text.is_empty() {
                        text.to_string()
                    } else {
                        format!("{}\n{text}", day.name.text)
                    })
                };
                let label = ChangeLabel::PlanDay {
                    weeks: vec![week as u32 + 1],
                    number: day,
                    name: after.name.text.clone(),
                    kind: WeekKind::Normal,
                };
                rows.add(label, named(before, &old), named(after, &new));
            }
        }
        Ok(())
    }

    /// The sets of a slot as the lifter writes them; empty when they are those of its track.
    fn sets_of(&self, slot: &SlotForm) -> Result<String, No> {
        match self.sets_text(&slot.groups)? {
            Response::Text(text) => Ok(text),
            _ => no("the sets cannot be written as text"),
        }
    }

    fn text_of(&self, slots: &[SlotForm]) -> Result<String, No> {
        let mut lines = Vec::new();
        for slot in slots {
            let sets = self.sets_of(slot)?;
            let name = &slot.name.text;
            lines.push(if sets.is_empty() { name.clone() } else { format!("{name}: {sets}") });
        }
        Ok(lines.join("\n"))
    }
}

/// The rows so far.
#[derive(Default)]
struct Rows(Vec<ChangeRow>);

impl Rows {
    fn add(&mut self, label: ChangeLabel, before: Option<String>, after: Option<String>) {
        let row = ChangeRow {
            label,
            before: before.map(ChangeValue::Text),
            after: after.map(ChangeValue::Text),
        };
        // The same in another week: one row for both.
        for known in &mut self.0 {
            if (&known.before, &known.after) != (&row.before, &row.after) {
                continue;
            }
            match (&mut known.label, &row.label) {
                (
                    ChangeLabel::PlanSlot { weeks, day, exercise },
                    ChangeLabel::PlanSlot { weeks: more, day: other_day, exercise: other },
                ) if day == other_day && exercise == other => {
                    weeks.extend(more);
                    return;
                }
                (
                    ChangeLabel::PlanDay { weeks, number, name, kind },
                    ChangeLabel::PlanDay {
                        weeks: more,
                        number: other_number,
                        name: other,
                        kind: other_kind,
                    },
                ) if number == other_number && name == other && kind == other_kind => {
                    weeks.extend(more);
                    return;
                }
                _ => {}
            }
        }
        self.0.push(row);
    }

    fn day(
        &mut self,
        week: usize,
        form: &WeekForm,
        number: u32,
        day: &DayForm,
        before: Option<String>,
        after: Option<String>,
    ) {
        let label = ChangeLabel::PlanDay {
            weeks: vec![week as u32 + 1],
            number,
            name: day.name.text.clone(),
            kind: form.kind,
        };
        self.add(label, before, after);
    }

    fn slot(
        &mut self,
        week: usize,
        day: u32,
        slot: &SlotForm,
        before: Option<String>,
        after: Option<String>,
    ) {
        let exercise = slot.name.text.clone();
        let label = ChangeLabel::PlanSlot { weeks: vec![week as u32 + 1], day, exercise };
        self.add(label, before, after);
    }
}

fn slots(form: &ProgramForm) -> impl Iterator<Item = &SlotForm> {
    let weeks = form.blocks.iter().flat_map(|block| &block.weeks);
    weeks.flat_map(|week| &week.days).flat_map(|day| &day.slots)
}

fn week_kind(kind: WeekKindArg) -> WeekKind {
    match kind {
        WeekKindArg::Normal => WeekKind::Normal,
        WeekKindArg::Deload => WeekKind::Deload,
        WeekKindArg::Taper => WeekKind::Taper,
        WeekKindArg::Test => WeekKind::Test,
    }
}

/// Another share of the weight and fewer sets. In an `easy` week no working weight goes up
/// for having done it.
fn ease(slot: &mut SlotForm, program: &ProgramForm, percent: f64, most: Option<u32>, easy: bool) {
    let track = slot.track.as_ref();
    let track = track.and_then(|id| program.tracks.iter().find(|track| track.id == *id));
    let changes = percent != 100.0 || most.is_some();
    if slot.groups.is_empty()
        && changes
        && let Some(stage) = track.and_then(|track| track.stages.first())
    {
        slot.groups.clone_from(&stage.groups);
    }
    for group in &mut slot.groups {
        lighten(group, percent / 100.0);
        if let Some(most) = most {
            group.sets = group.sets.min(most.max(1));
        }
    }
    if easy && track.is_some() {
        slot.rules = vec![RuleForm { when: vec![Condition::Always], then: Vec::new() }];
    }
}

fn lighten(group: &mut GroupForm, share: f64) {
    // To half a percent, and to half a kilogram or pound.
    let half = |value: f64| (value * share * 2.0).round() / 2.0;
    match &mut group.load {
        LoadForm::OfMax { percent } | LoadForm::OfWorking { percent } => *percent = half(*percent),
        LoadForm::Fixed { weight } => weight.value = half(weight.value),
        // Less than the top set, which is lighter itself; or what the lifter chooses.
        LoadForm::BackOff { .. } | LoadForm::Open => {}
    }
}

/// A working weight that goes up by `add` after a session with every set done.
fn track_form(id: &str, start: Option<f64>, add: f64, unit: WeightUnit) -> TrackForm {
    let weight = |value: f64| Weight { value, unit };
    let up = RuleForm {
        when: vec![Condition::AllSetsDone],
        then: vec![ActionForm::Add { weight: weight(add) }],
    };
    TrackForm {
        id: id.to_string(),
        start: start.map_or(StartForm::Ask, |value| StartForm::Weight { weight: weight(value) }),
        stages: vec![StageForm {
            id: format!("{id}-1"),
            name: new_text(""),
            groups: Vec::new(),
            rules: vec![up],
        }],
    }
}
