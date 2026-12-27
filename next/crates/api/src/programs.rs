//! The programs the lifter owns: saving, copying, renaming and deleting them, a day as
//! text, and codes to share.

use std::collections::BTreeSet;
use std::sync::Arc;

use fittin_library::{Found, Origin, key};
use fittin_plan::builtin;
use fittin_plan::program::day_text::{parse_day, print_day};
use fittin_plan::program::from_v1::{Converted, Lost, convert};
use fittin_plan::program::share::{self, MAX_QR, Shared};
use fittin_plan::program::{Exercise, Program, SetGroup, Text, TextError, TextProblem, sets};

use crate::convert::bad;
use crate::form::{
    empty_form, group_fault, group_form, new_text, program_form, read_form, read_groups,
};
use crate::wire::{
    self, CodePreview, CodeProblem, DayForm, Failure, GroupForm, ImportNote, ProgramCode,
    ProgramForm, ProgramPlace, Response, SavedProgram, SlotForm, TextFault,
};
use crate::{Core, Shown};

/// What the ids of the lifter's own programs start with. Those of 1.x have other ids.
const OWN: &str = "user-program:";
const MAX_ID: usize = 120;

impl Core {
    /// Every program that can be started: the lifter's own, the one saved last first, then
    /// the built-in ones.
    pub(crate) fn startable(&self) -> Result<Vec<Arc<Program>>, Failure> {
        let own = self.store.own_programs()?;
        let mut programs = Vec::new();
        for (id, version) in &own {
            programs.extend(self.store.program(id, *version)?);
        }
        let built_in = self.store.built_in_templates()?;
        let of_1x = self.store.template_names()?;
        let of_1x = of_1x.iter().filter(|(id, _)| !own.iter().any(|(saved, _)| saved == id));
        for (id, _) in of_1x {
            programs.extend(self.of_template(id, &built_in)?);
        }
        Ok(programs)
    }

    fn of_template(
        &self,
        id: &str,
        built_in: &BTreeSet<String>,
    ) -> Result<Option<Arc<Program>>, Failure> {
        let Some(template) = self.store.template(id)? else { return Ok(None) };
        let template = if built_in.contains(id) { builtin::complete(template) } else { template };
        Ok(Some(Arc::new(convert(&template).program)))
    }

    /// A program that can be started, in its newest version, and which one that is. Of a
    /// built-in program, and of one that 1.x made and nobody changed, there is only the one
    /// that comes with it: version 0.
    pub(crate) fn startable_one(&self, id: &str) -> Result<Option<(Arc<Program>, u32)>, Failure> {
        let built_in = self.store.built_in_templates()?;
        if !built_in.contains(id)
            && let Some(version) = self.store.newest_program_version(id)?
        {
            let program = self.store.program(id, version)?;
            return Ok(program.map(|program| (program, version as u32)));
        }
        Ok(self.of_template(id, &built_in)?.map(|program| (program, 0)))
    }

    pub(crate) fn wanted(&self, id: &str) -> Result<(Arc<Program>, u32), Failure> {
        self.startable_one(id)?.ok_or_else(|| bad(format!("there is no program {id}")))
    }

    /// Whether the lifter can change this program in its place.
    fn is_own(&self, id: &str) -> Result<bool, Failure> {
        Ok(!self.store.built_in_templates()?.contains(id) && self.startable_one(id)?.is_some())
    }

    pub(crate) fn program_form(&self, id: Option<&str>) -> Result<ProgramForm, Failure> {
        let shown = self.shown()?;
        let Some(id) = id else { return Ok(empty_form(&shown.language)) };
        let (program, version) = self.wanted(id)?;
        Ok(program_form(&program, version, &shown))
    }

    pub(crate) fn save_form(
        &mut self,
        form: &ProgramForm,
        new_id: &str,
        as_copy: bool,
    ) -> Result<Response, Failure> {
        let (program, problems) = read_form(form, &self.shown()?);
        if !problems.is_empty() {
            return Ok(Response::ProgramProblems(problems));
        }
        let in_place = !as_copy
            && self.is_own(&form.id)?
            && self.active_program()?.as_deref() != Some(form.id.as_str());
        if !in_place {
            let saved = self.save_new(&program, new_id)?;
            self.drop_draft(&form.id)?;
            return Ok(Response::SavedProgram(saved));
        }
        let (newest, version) = self.wanted(&form.id)?;
        if version > form.version && *newest != program {
            return Ok(Response::NewerProgram { version });
        }
        let saved = self.save(&program, false)?;
        self.drop_draft(&form.id)?;
        Ok(Response::SavedProgram(saved))
    }

    fn save(&mut self, program: &Program, copied: bool) -> Result<SavedProgram, Failure> {
        let now = self.now_ms();
        let version = self.store.save_program(program, now)?;
        let name = program.name.in_language(&self.language()?).to_string();
        Ok(SavedProgram { id: program.id.clone(), version: version as u32, name, copied })
    }

    /// Saves a program as a new one of the lifter's own.
    fn save_new(&mut self, program: &Program, id: &str) -> Result<SavedProgram, Failure> {
        let made = id.strip_prefix(OWN).is_some_and(|rest| !rest.trim().is_empty());
        if !made || id.len() > MAX_ID {
            return Err(bad(format!("{id:?} is not the id of a program of the lifter")));
        }
        let others = self.startable()?.into_iter().filter(|other| other.id != id);
        let taken: Vec<Arc<Program>> = others.collect();
        let program = Program {
            id: id.to_string(),
            name: free_name(&program.name, &taken),
            ..program.clone()
        };
        match self.store.newest_program_version(id)? {
            // Asked twice: it is saved already.
            Some(version) if self.store.program(id, version)?.as_deref() == Some(&program) => {}
            Some(_) => return Err(bad(format!("there is another program {id}"))),
            None => {}
        }
        self.save(&program, true)
    }

    pub(crate) fn copy_program(&mut self, id: &str, new_id: &str) -> Result<SavedProgram, Failure> {
        let (program, _) = self.wanted(id)?;
        self.save_new(&program, new_id)
    }

    pub(crate) fn rename_program(&mut self, id: &str, name: &str) -> Result<SavedProgram, Failure> {
        let name = name.trim();
        if name.is_empty() {
            return Err(bad("a program needs a name"));
        }
        if !self.is_own(id)? {
            return Err(bad(format!("{id} is not a program of the lifter")));
        }
        let (program, _) = self.wanted(id)?;
        let renamed = if program.name.in_language(&self.language()?) == name {
            program.name.clone()
        } else {
            Text::plain(name)
        };
        self.save(&Program { name: renamed, ..Program::clone(&program) }, false)
    }

    pub(crate) fn delete_program(&mut self, id: &str) -> Result<(), Failure> {
        if !self.is_own(id)? {
            return Err(bad(format!("{id} is not a program of the lifter")));
        }
        if self.active_program()?.as_deref() == Some(id) {
            return Err(bad("the current program cannot be deleted"));
        }
        let now = self.now_ms();
        self.store.delete_program(id, now)?;
        self.drop_draft(id)
    }

    // ---- Text ----

    pub(crate) fn sets_text(&self, groups: &[GroupForm]) -> Result<Response, Failure> {
        Ok(match read_groups(groups, &self.shown()?) {
            Ok(groups) => Response::Text(sets::print(&groups)),
            Err(problems) => Response::ProgramProblems(problems),
        })
    }

    pub(crate) fn day_text(&self, day: &DayForm) -> Result<Response, Failure> {
        let shown = self.shown()?;
        let mut lines: Vec<(&str, Vec<SetGroup>)> = Vec::new();
        for (index, slot) in (0..).zip(&day.slots) {
            match read_groups(&slot.groups, &shown) {
                Ok(groups) => lines.push((&slot.name.text, groups)),
                Err(mut problems) => {
                    for problem in &mut problems {
                        problem.place = ProgramPlace { slot: Some(index), ..problem.place };
                    }
                    return Ok(Response::ProgramProblems(problems));
                }
            }
        }
        let lines = lines.iter().map(|(name, groups)| (*name, groups.as_slice()));
        Ok(Response::Text(print_day(lines)))
    }

    pub(crate) fn read_day(&self, text: &str, day: DayForm) -> Result<Response, Failure> {
        let shown = self.shown()?;
        let lines = match parse_day(text) {
            Ok(lines) => lines,
            Err(wrong) => return Ok(text_problem(wrong.line, wrong.error)),
        };
        let mut left: Vec<Option<SlotForm>> = day.slots.into_iter().map(Some).collect();
        let mut slots = Vec::new();
        for line in lines {
            let kept = left.iter_mut().find(|slot| {
                slot.as_ref().is_some_and(|slot| key(&slot.name.text) == key(&line.name))
            });
            let slot = match kept.and_then(Option::take) {
                Some(slot) => slot,
                None => match called(&line.name, &shown) {
                    Some(exercise) => new_slot(&exercise),
                    None => {
                        return Ok(Response::TextProblem(wire::TextProblem {
                            line: line.number as u32,
                            column: line.column as u32,
                            fault: TextFault::UnknownExercise { name: line.name },
                        }));
                    }
                },
            };
            slots.push(SlotForm { groups: line.groups.iter().map(group_form).collect(), ..slot });
        }
        Ok(Response::DayForm(DayForm { slots, ..day }))
    }

    // ---- Codes ----

    pub(crate) fn share_program(&self, id: &str) -> Result<Response, Failure> {
        let built_in = self.store.built_in_templates()?.contains(id);
        let (program, version) = self.wanted(id)?;
        // As 1.x has it, so that the 1.x app can read it too.
        let template = if version == 0 { self.store.template(id)? } else { None };
        Ok(match template {
            Some(template) if built_in => {
                let text = share::code_of_template(&builtin::complete(template));
                code(text, Some(share::code_of_built_in(id)))
            }
            Some(template) => code(share::code_of_template(&template), None),
            None => code(share::code_of(&for_others(&program, &self.shown()?)), None),
        })
    }

    pub(crate) fn share_form(&self, form: &ProgramForm) -> Result<Response, Failure> {
        let shown = self.shown()?;
        let (program, problems) = read_form(form, &shown);
        if !problems.is_empty() {
            return Ok(Response::ProgramProblems(problems));
        }
        Ok(code(share::code_of(&for_others(&program, &shown)), None))
    }

    pub(crate) fn read_code(&self, code: &str) -> Result<Response, Failure> {
        let (program, notes) = match share::read(code) {
            Ok(Shared::BuiltIn(id)) if self.store.built_in_templates()?.contains(&id) => {
                (self.program_view(&id)?, Vec::new())
            }
            Ok(Shared::BuiltIn(_)) => return Ok(Response::CodeProblem(CodeProblem::Newer)),
            Ok(Shared::Program(Converted { program, notes })) => {
                (self.view_of_new(&program)?, notes)
            }
            Err(problem) => return Ok(Response::CodeProblem(code_problem(&problem))),
        };
        let notes: BTreeSet<_> = notes.iter().map(|note| import_note(&note.what)).collect();
        Ok(Response::CodePreview(CodePreview { program, notes: notes.into_iter().collect() }))
    }

    pub(crate) fn import_code(&mut self, code: &str, new_id: &str) -> Result<Response, Failure> {
        Ok(match share::read(code) {
            Ok(Shared::BuiltIn(id)) if self.store.built_in_templates()?.contains(&id) => {
                let (program, version) = self.wanted(&id)?;
                let name = program.name.in_language(&self.language()?).to_string();
                Response::SavedProgram(SavedProgram { id, version, name, copied: false })
            }
            Ok(Shared::BuiltIn(_)) => Response::CodeProblem(CodeProblem::Newer),
            Ok(Shared::Program(converted)) => {
                Response::SavedProgram(self.save_new(&converted.program, new_id)?)
            }
            Err(problem) => Response::CodeProblem(code_problem(&problem)),
        })
    }
}

/// The name, or with a number after it when another program is called so: "GZCLP (2)".
fn free_name(name: &Text, taken: &[Arc<Program>]) -> Text {
    let numbered = |number: usize| {
        let with = |text: &String| match number {
            1 => text.clone(),
            _ => format!("{text} ({number})"),
        };
        let translations = name.translations.iter();
        Text {
            text: with(&name.text),
            translations: translations.map(|(at, text)| (at.clone(), with(text))).collect(),
        }
    };
    let is_free = |name: &Text| !taken.iter().any(|other| other.name.text == name.text);
    // Each of the taken names can rule out one number only.
    (1..=taken.len() + 1).map(numbered).find(is_free).unwrap_or_else(|| name.clone())
}

/// The exercise the lifter means by a name.
pub(crate) fn called(name: &str, shown: &Shown) -> Option<Exercise> {
    let own = shown.library.all_own().iter().filter(|own| own.origin != Origin::Deleted);
    let own = own.map(Found::Exercise).find(|own| own.is_called(name));
    let found = own.or_else(|| shown.library.find("", std::iter::once(name)))?;
    Some(Exercise::named(found.id(), found.short_name(&shown.language)))
}

fn new_slot(exercise: &Exercise) -> SlotForm {
    SlotForm {
        exercise: exercise.id.clone(),
        name: new_text(&exercise.name.text),
        equipment: None,
        lift: None,
        track: None,
        groups: Vec::new(),
        rest_seconds: None,
        note: new_text(""),
        rules: Vec::new(),
        superset: None,
        tier: None,
    }
}

/// A program for someone who does not have the lifter's own exercises: it says itself what
/// they are loaded with.
fn for_others(program: &Program, shown: &Shown) -> Program {
    let mut program = program.clone();
    let weeks = program.blocks.iter_mut().flat_map(|block| &mut block.weeks);
    for slot in weeks.flat_map(|week| &mut week.days).flat_map(|day| &mut day.slots) {
        if let Some(own) = shown.library.own(&slot.exercise.id) {
            slot.exercise.equipment.get_or_insert(own.equipment);
        }
    }
    program
}

/// `short`: what the QR code has in place of the whole text.
fn code(text: Result<String, share::CodeProblem>, short: Option<String>) -> Response {
    match text {
        Ok(text) => {
            let qr = short.unwrap_or_else(|| text.clone());
            Response::ProgramCode(ProgramCode { fits_qr: qr.len() <= MAX_QR, text, qr })
        }
        Err(problem) => Response::CodeProblem(code_problem(&problem)),
    }
}

fn code_problem(problem: &share::CodeProblem) -> CodeProblem {
    match problem {
        share::CodeProblem::NotACode => CodeProblem::NotACode,
        share::CodeProblem::TooLarge => CodeProblem::TooLarge,
        share::CodeProblem::Newer => CodeProblem::Newer,
        share::CodeProblem::BadPlan(_) => CodeProblem::BadProgram,
    }
}

fn import_note(lost: &Lost) -> ImportNote {
    match lost {
        Lost::NoStages | Lost::EmptyWorkout => ImportNote::EmptyParts,
        Lost::Rpe | Lost::Reps | Lost::Share | Lost::Weight => ImportNote::NumbersMoved,
        Lost::CableStack => ImportNote::CableStackInKilograms,
        Lost::Action(_) | Lost::Condition(_) | Lost::Stage => ImportNote::RulesLeftOut,
        Lost::OwnMax { .. } => ImportNote::OwnMax,
    }
}

/// The groups in a text; none in an empty one.
pub(crate) fn read_sets(text: &str) -> Response {
    if text.trim().is_empty() {
        return Response::Sets(Vec::new());
    }
    match sets::parse(text) {
        Ok(groups) => Response::Sets(groups.iter().map(group_form).collect()),
        Err(error) => text_problem(1, error),
    }
}

fn text_problem(line: usize, error: TextError) -> Response {
    let fault = match error.problem {
        TextProblem::Empty => TextFault::Empty,
        TextProblem::NoExercise => TextFault::NoExercise,
        TextProblem::NotSetsByReps(word) => TextFault::NotSetsByReps { word },
        TextProblem::NotReps(word) => TextFault::NotReps { word },
        TextProblem::NotALoad(word) => TextFault::NotALoad { word },
        TextProblem::NotAnRpe(word) => TextFault::NotAnRpe { word },
        TextProblem::TooMuch(word) => TextFault::OneTooMany { word },
        TextProblem::NotADrop(word) => TextFault::NotADrop { word },
        TextProblem::Group(problem) => TextFault::Group { problem: group_fault(problem) },
    };
    Response::TextProblem(wire::TextProblem {
        line: line as u32,
        column: error.column as u32,
        fault,
    })
}
