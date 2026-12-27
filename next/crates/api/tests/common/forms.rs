//! Short ways to make and send the forms of programs.

use fittin_api::Core;
use fittin_api::wire::{
    EditText, EquipmentKind, ExerciseForm, Grip, GroupForm, Laterality, LoadForm, LoadMeaning,
    Measurement, Movement, Muscle, Position, ProgramFault, ProgramForm, ProgramPlace, ProgramView,
    Reps, Request, Response, Role, SavedProgram, SlotForm,
};

use super::kg;

pub fn typed(text: &str) -> EditText {
    EditText { text: text.into(), saved: Default::default() }
}

pub fn form(core: &mut Core, id: Option<&str>) -> ProgramForm {
    match core.answer(Request::ProgramForm { id: id.map(str::to_string) }) {
        Response::ProgramForm(form) => form,
        other => panic!("{other:?}"),
    }
}

pub fn save(core: &mut Core, form: &ProgramForm, new_id: &str) -> Response {
    core.answer(Request::SaveProgram { form: form.clone(), new_id: new_id.into(), as_copy: false })
}

pub fn saved(response: Response) -> SavedProgram {
    match response {
        Response::SavedProgram(saved) => saved,
        other => panic!("{other:?}"),
    }
}

pub fn copied(core: &mut Core, id: &str, new_id: &str) -> SavedProgram {
    saved(core.answer(Request::CopyProgram { id: id.into(), new_id: new_id.into() }))
}

pub fn saying(id: &str, version: u32, name: &str, copied: bool) -> SavedProgram {
    SavedProgram { id: id.into(), version, name: name.into(), copied }
}

pub fn page(core: &mut Core, id: &str) -> ProgramView {
    match core.answer(Request::Program { id: id.into() }) {
        Response::Program(view) => view,
        other => panic!("{other:?}"),
    }
}

pub fn problems(response: Response) -> Vec<(ProgramPlace, ProgramFault)> {
    match response {
        Response::ProgramProblems(problems) => {
            problems.into_iter().map(|problem| (problem.place, problem.problem)).collect()
        }
        other => panic!("{other:?}"),
    }
}

/// `3x5`
pub fn working() -> GroupForm {
    GroupForm {
        role: Role::Work,
        sets: 3,
        until_rpe: false,
        reps: Reps::Fixed { reps: 5 },
        rpe: None,
        load: LoadForm::Open,
        rated: None,
        drops: vec![],
    }
}

pub fn new_slot(exercise: &str, name: &str) -> SlotForm {
    SlotForm {
        exercise: exercise.into(),
        name: typed(name),
        equipment: None,
        lift: None,
        track: None,
        groups: vec![working()],
        rest_seconds: None,
        note: typed(""),
        rules: vec![],
        superset: None,
        tier: None,
    }
}

/// The form of a new program with one exercise.
pub fn small(core: &mut Core, name: &str) -> ProgramForm {
    let mut form = form(core, None);
    form.name = typed(name);
    form.blocks[0].weeks[0].days[0].slots = vec![new_slot("squat", "Squat")];
    form
}

/// Saves an exercise of the lifter called "Sled Row".
pub fn save_sled(core: &mut Core, id: &str) {
    let form = ExerciseForm {
        name_en: "Sled Row".into(),
        name_zh: String::new(),
        movement: Movement::HorizontalPull,
        equipment: EquipmentKind::Machine,
        load: LoadMeaning::MachineStack,
        step: kg(5.0),
        primary: vec![Muscle::Lats],
        secondary: vec![],
        laterality: Laterality::Bilateral,
        grip: Grip::Standard,
        position: Position::Standing,
        measurement: Measurement::Repetitions,
        techniques: vec![],
        variation: None,
        tags: vec![],
    };
    let request = Request::SaveExercise { id: id.into(), form, copied_from: None };
    assert!(matches!(core.answer(request), Response::Exercise(_)));
}
