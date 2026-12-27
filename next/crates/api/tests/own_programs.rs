//! Programs the lifter owns: making, changing, copying, naming, deleting and sharing them.

mod common;

use common::forms::*;
use common::*;
use fittin_api::Core;
use fittin_api::wire::{
    ActionForm, CodePreview, CodeProblem, Condition, EquipmentKind, GroupForm, ImportNote,
    LoadForm, ProgramCode, ProgramFault, ProgramPlace, Request, Response, Role, RuleForm, SlotForm,
    StageForm, StartForm, TrackForm,
};
use fittin_plan::program::share::{Shared, code_of_built_in, code_of_template, read};
use fittin_store::Store;

const MINE: &str = "user-program:1";
const OTHER: &str = "user-program:2";

#[test]
fn a_program_is_made_changed_in_its_place_and_started() {
    let mut core = core();
    let new = form(&mut core, None);
    assert_eq!((new.id.as_str(), new.version), ("", 0));
    let form_now = small(&mut core, "My Plan");
    let answer = save(&mut core, &form_now, MINE);
    assert_eq!(answer, Response::SavedProgram(saying(MINE, 1, "My Plan", true)));
    // Sent twice it is saved once.
    assert_eq!(save(&mut core, &form_now, MINE), answer);
    // The lifter's own come first, the one saved last at the top.
    wait(DAY);
    let other = small(&mut core, "Another");
    assert_eq!(saved(save(&mut core, &other, OTHER)).name, "Another");
    let cards = programs(&mut core);
    assert_eq!((cards.len(), cards[0].id.as_str(), cards[1].id.as_str()), (7, OTHER, MINE));
    assert!(!cards[0].builtin && !cards[0].active && cards[2].builtin);

    wait(DAY);
    let mut changed = form(&mut core, Some(MINE));
    assert_eq!((changed.id.as_str(), changed.version), (MINE, 1));
    changed.blocks[0].weeks[0].days[0].slots.push(new_slot("deadlift", "Deadlift"));
    let answer = save(&mut core, &changed, "user-program:unused");
    assert_eq!(answer, Response::SavedProgram(saying(MINE, 2, "My Plan", false)));
    assert_eq!(save(&mut core, &changed, "user-program:unused"), answer);
    let names: Vec<String> = programs(&mut core).into_iter().map(|card| card.name).collect();
    assert_eq!(names[..2], ["My Plan", "Another"]);
    assert_eq!(page(&mut core, MINE).program.exercises, 2);

    let run = start_run(&mut core, "r", MINE, None);
    assert_eq!((run.program.as_str(), run.program_id.as_str()), ("My Plan", MINE));
    assert_eq!(run.days[0].exercises, ["Squat", "Deadlift"]);
    assert!(programs(&mut core)[0].active);
}

#[test]
fn a_built_in_program_and_the_current_one_are_saved_as_a_copy() {
    let mut core = core();
    let mut gzclp = form(&mut core, Some(GZCLP));
    assert_eq!(gzclp.version, 0);
    gzclp.description = typed("With curls");
    let name = page(&mut core, GZCLP).program.name;
    let second = format!("{name} (2)");
    let copy = saved(save(&mut core, &gzclp, MINE));
    // Its name is taken by the one it was made of.
    assert_eq!(copy, saying(MINE, 1, &second, true));
    assert_eq!(page(&mut core, MINE).program.description, "With curls");
    assert_ne!(page(&mut core, GZCLP).program.description, "With curls");

    // While it is run it stays as it is.
    start_run(&mut core, "r", MINE, None);
    let mut current = form(&mut core, Some(MINE));
    current.blocks[0].weeks[0].days[0].name = typed("Legs");
    let copy = saved(save(&mut core, &current, OTHER));
    assert_eq!(copy, saying(OTHER, 1, &format!("{second} (2)"), true));
    assert_ne!(run(&mut core).days[0].name, "Legs");
    assert_eq!(page(&mut core, OTHER).program.day_names[0], "Legs");
    assert_eq!(form(&mut core, Some(MINE)).version, 1);

    // Afterwards it changes in its place, and the run keeps the version it started with.
    core.answer(Request::EndRun { run: "r".into() });
    let answer = saved(save(&mut core, &current, "user-program:3"));
    assert_eq!(answer, saying(MINE, 2, &second, false));
    core.answer(Request::ResumeRun { run: "r".into() });
    assert_ne!(run(&mut core).days[0].name, "Legs");

    // A copy when the lifter asks for one.
    let form = form(&mut core, Some(OTHER));
    let request = Request::SaveProgram { form, new_id: "user-program:4".into(), as_copy: true };
    let copy = saved(core.answer(request));
    assert_eq!((copy.id.as_str(), copy.copied), ("user-program:4", true));
}

#[test]
fn a_program_that_was_saved_elsewhere_since_is_not_written_over() {
    let mut core = core();
    let first = small(&mut core, "My Plan");
    save(&mut core, &first, MINE);
    let mut here = form(&mut core, Some(MINE));
    let mut there = here.clone();
    there.description = typed("From the tablet");
    here.description = typed("From the phone");
    assert_eq!(saved(save(&mut core, &there, OTHER)).version, 2);
    assert_eq!(save(&mut core, &here, OTHER), Response::NewerProgram { version: 2 });
    assert_eq!(page(&mut core, MINE).program.description, "From the tablet");
    // As a copy nothing is lost.
    let copy = Request::SaveProgram { form: here, new_id: OTHER.into(), as_copy: true };
    assert_eq!(saved(core.answer(copy)), saying(OTHER, 1, "My Plan (2)", true));
}

#[test]
fn a_program_with_problems_is_not_saved() {
    let mut core = core();
    let mut broken = small(&mut core, "");
    broken.blocks[0].weeks[0].days[0].slots[0].groups[0].load = LoadForm::OfMax { percent: 80.0 };
    let place = ProgramPlace {
        block: Some(0),
        week: Some(0),
        day: Some(0),
        slot: Some(0),
        group: Some(0),
        ..ProgramPlace::default()
    };
    for request in [
        Request::CheckProgram { form: broken.clone() },
        Request::SaveProgram { form: broken.clone(), new_id: MINE.into(), as_copy: false },
        Request::ShareForm { form: broken.clone() },
    ] {
        assert_eq!(
            problems(core.answer(request)),
            [
                (ProgramPlace::default(), ProgramFault::NoName),
                (place, ProgramFault::PercentNeedsLift),
            ]
        );
    }
    assert_eq!(programs(&mut core).len(), 5);
    let fine = small(&mut core, "Fine");
    assert_eq!(problems(core.answer(Request::CheckProgram { form: fine })), []);
}

#[test]
fn the_app_gives_a_new_program_an_id_of_its_own() {
    let mut core = core();
    let first = small(&mut core, "First");
    let longest = format!("user-program:{}", "0".repeat(107));
    let too_long = format!("{longest}0");
    for id in ["", "mine", "user-program:", "user-program:  ", GZCLP, &too_long] {
        let detail = refused(save(&mut core, &first, id));
        assert!(detail.contains("not the id of a program of the lifter"), "{detail}");
    }
    assert_eq!(saved(save(&mut core, &first, &longest)).id, longest);
    save(&mut core, &first, MINE);
    let second = small(&mut core, "Second");
    let detail = refused(save(&mut core, &second, MINE));
    assert!(detail.contains("there is another program"), "{detail}");
    for request in [
        Request::ProgramForm { id: Some("nope".into()) },
        Request::CopyProgram { id: "nope".into(), new_id: OTHER.into() },
        Request::ShareProgram { id: "nope".into() },
    ] {
        assert!(refused(core.answer(request)).contains("there is no program nope"));
    }
}

fn rename(id: &str, name: &str) -> Request {
    Request::RenameProgram { id: id.into(), name: name.into() }
}

#[test]
fn a_copy_and_a_new_name() {
    let mut core = core();
    let name = page(&mut core, JACKED).program.name;
    assert_eq!(copied(&mut core, JACKED, MINE), saying(MINE, 1, &format!("{name} (2)"), true));
    assert_eq!(copied(&mut core, JACKED, MINE).version, 1);
    assert_eq!(copied(&mut core, JACKED, OTHER).name, format!("{name} (3)"));
    let (copy, first) = (page(&mut core, MINE), page(&mut core, JACKED));
    assert_eq!((copy.blocks, copy.tracks, copy.maxes), (first.blocks, first.tracks, first.maxes));

    assert_eq!(saved(core.answer(rename(MINE, "  Strong  "))), saying(MINE, 2, "Strong", false));
    // The same name again is no change.
    assert_eq!(saved(core.answer(rename(MINE, "Strong"))).version, 2);
    // Also in the middle of a run, which goes on as it was.
    start_run(&mut core, "r", MINE, None);
    train(&mut core, "w1", 0);
    assert_eq!(saved(core.answer(rename(MINE, "Stronger"))), saying(MINE, 3, "Stronger", false));
    let now = run(&mut core);
    assert_eq!((now.program.as_str(), now.next_day), ("Stronger", Some(1)));

    assert!(refused(core.answer(rename(MINE, "  "))).contains("needs a name"));
    for id in [GZCLP, "nope"] {
        let detail = refused(core.answer(rename(id, "Mine")));
        assert!(detail.contains("not a program of the lifter"), "{detail}");
    }
}

#[test]
fn a_name_that_was_not_changed_keeps_its_translations() {
    let mut core = core();
    copied(&mut core, GZCLP, MINE);
    let english = page(&mut core, MINE).program.name;
    core.answer(Request::SetLanguage { language: "zh".into() });
    let chinese = page(&mut core, MINE).program.name;
    assert_ne!(chinese, english);
    assert!(chinese.ends_with(" (2)"), "{chinese}");
    core.answer(rename(MINE, &chinese));
    core.answer(Request::SetLanguage { language: "en".into() });
    assert_eq!(page(&mut core, MINE).program.name, english);
}

#[test]
fn a_deleted_program_leaves_the_list_and_its_workouts_stay() {
    let mut core = core();
    copied(&mut core, GZCLP, MINE);
    let delete = |id: &str| Request::DeleteProgram { id: id.into() };
    start_run(&mut core, "r", MINE, Some(100.0));
    let title = train(&mut core, "w1", 0).title;
    assert!(refused(core.answer(delete(MINE))).contains("the current program"));
    core.answer(Request::EndRun { run: "r".into() });
    let Response::Programs(left) = core.answer(delete(MINE)) else { panic!() };
    assert_eq!(left.len(), 5);
    for id in [MINE, GZCLP, "nope"] {
        assert!(refused(core.answer(delete(id))).contains("not a program of the lifter"));
    }
    assert!(refused(core.answer(Request::Program { id: MINE.into() })).contains("no program"));
    // The workout still knows what it was, and what the program did with it.
    let workout = workout(&mut core, "w1");
    assert_eq!(workout.title, title);
    assert!(!workout.effects.is_empty());
    assert_eq!(history(&mut core, None, 5)[0].title, title);
    // Its form is still open somewhere: saving it makes a new program, under a new id.
    let mut form = form(&mut core, Some(GZCLP));
    form.id = MINE.into();
    form.name = typed("Again");
    assert_eq!(saved(save(&mut core, &form, OTHER)), saying(OTHER, 1, "Again", true));
}

#[test]
fn a_plan_of_1x_can_be_changed_shared_and_deleted() {
    let dir = TempDir::new("plan-of-1x");
    set_clock(START);
    let path = dir.file("fittin.db");
    drop(Core::open(&path, clock).unwrap());
    let mut old = fittin_plan::builtin::all().unwrap().remove(0);
    old.id = "my-old-plan".into();
    old.name = "Old Plan".into();
    let store = Store::open(&path).unwrap();
    store.save_template(&old, false, 1).unwrap();
    drop(store);

    let mut core = Core::open(&path, clock).unwrap();
    let card = page(&mut core, "my-old-plan").program;
    assert_eq!((card.name.as_str(), card.builtin), ("Old Plan", false));
    // As 1.x wrote it, whole: nobody else has a plan of this name.
    let code = code(&mut core, "my-old-plan");
    assert_eq!(code.text, code_of_template(&old).unwrap());
    assert_eq!(code.qr, code.text);

    let mut changed = form(&mut core, Some("my-old-plan"));
    assert_eq!(changed.version, 0);
    changed.description = typed("Changed");
    assert_eq!(saved(save(&mut core, &changed, MINE)), saying("my-old-plan", 1, "Old Plan", false));
    assert_eq!(programs(&mut core).len(), 6);
    assert_eq!(page(&mut core, "my-old-plan").program.description, "Changed");
    let delete = Request::DeleteProgram { id: "my-old-plan".into() };
    let Response::Programs(left) = core.answer(delete) else { panic!() };
    assert_eq!(left.len(), 5);
}

// ---- Codes ----

fn code(core: &mut Core, id: &str) -> ProgramCode {
    match core.answer(Request::ShareProgram { id: id.into() }) {
        Response::ProgramCode(code) => code,
        other => panic!("{other:?}"),
    }
}

fn preview(core: &mut Core, code: &str) -> CodePreview {
    match core.answer(Request::ReadCode { code: code.into() }) {
        Response::CodePreview(preview) => preview,
        other => panic!("{other:?}"),
    }
}

fn import(core: &mut Core, code: &str, new_id: &str) -> Response {
    core.answer(Request::ImportCode { code: code.into(), new_id: new_id.into() })
}

#[test]
fn a_built_in_program_is_shared_whole_and_by_its_name() {
    let mut core = core();
    for template in fittin_plan::builtin::all().unwrap() {
        let id = template.id.as_str();
        let code = code(&mut core, id);
        assert_eq!(code.text, code_of_template(&template).unwrap());
        assert_eq!((code.qr.as_str(), code.fits_qr), (code_of_built_in(id).as_str(), true));
        // The short one is the program itself: there is nothing to import.
        let named = preview(&mut core, &code.qr);
        assert_eq!((&named.program, named.notes), (&page(&mut core, id), vec![]));
        assert!(named.program.program.builtin);
        let opened = saying(id, 0, &named.program.program.name, false);
        assert_eq!(import(&mut core, &code.qr, MINE), Response::SavedProgram(opened));
        assert_eq!(programs(&mut core).len(), 5);
        // The whole one is a program that is not there yet.
        let whole = preview(&mut core, &code.text).program;
        assert_eq!((whole.program.builtin, whole.program.active), (false, false));
        assert_eq!((whole.blocks, whole.tracks), (named.program.blocks, named.program.tracks));
    }
    let gzclp = code(&mut core, GZCLP).text;
    let name = page(&mut core, GZCLP).program.name;
    let imported = Response::SavedProgram(saying(MINE, 1, &format!("{name} (2)"), true));
    assert_eq!(import(&mut core, &gzclp, MINE), imported);
    assert_eq!(import(&mut core, &gzclp, MINE), imported);
    assert_eq!(programs(&mut core).len(), 6);
    assert_eq!(page(&mut core, MINE).blocks, page(&mut core, GZCLP).blocks);
    // A program that a later version brings.
    let later = "fittin-plan:@starting-over";
    let answer = core.answer(Request::ReadCode { code: later.into() });
    assert_eq!(answer, Response::CodeProblem(CodeProblem::Newer));
    assert_eq!(import(&mut core, later, OTHER), Response::CodeProblem(CodeProblem::Newer));
}

#[test]
fn a_program_of_the_lifter_is_shared_with_what_others_do_not_have() {
    let mut core = core();
    let sled_id = "user-exercise:sled";
    save_sled(&mut core, sled_id);
    let mut mine = small(&mut core, "Small");
    let slots = &mut mine.blocks[0].weeks[0].days[0].slots;
    slots.push(new_slot(sled_id, "Sled Row"));
    let cable = Some(EquipmentKind::Cable);
    slots.push(SlotForm { equipment: cable, ..new_slot(sled_id, "Sled Row with a cable") });
    save(&mut core, &mine, MINE);
    let code = code(&mut core, MINE);
    assert_eq!((code.text == code.qr, code.fits_qr), (true, true));
    // A draft has the same program before it is saved.
    let Response::ProgramCode(draft) = core.answer(Request::ShareForm { form: mine }) else {
        panic!()
    };
    let programs = [&code.text, &draft.text].map(|text| match read(text).unwrap() {
        Shared::Program(shared) => shared.program,
        other => panic!("{other:?}"),
    });
    assert_eq!(programs[0].blocks, programs[1].blocks);
    let slots = &programs[0].blocks[0].weeks[0].days[0].slots;
    let equipment: Vec<_> = slots.iter().map(|slot| slot.exercise.equipment).collect();
    assert_eq!(equipment, [None, Some(fittin_core::Kind::Machine), Some(fittin_core::Kind::Cable)]);

    // On another phone.
    let mut other = common::core();
    let read = preview(&mut other, &code.text);
    assert_eq!((read.program.program.name.as_str(), read.notes.len()), ("Small", 0));
    let there = &read.program.blocks[0].weeks[0].days[0].slots[1];
    assert_eq!(there.exercise.name, "Sled Row");
    assert_eq!(there.equipment, Some(EquipmentKind::Machine));
    let imported = Response::SavedProgram(saying(OTHER, 1, "Small", true));
    assert_eq!(import(&mut other, &code.text, OTHER), imported);
    start_run(&mut other, "r", OTHER, None);
}

#[test]
fn a_large_program_has_a_code_that_does_not_fit_in_a_picture() {
    let mut core = core();
    copied(&mut core, SHENSHI, MINE);
    let code = code(&mut core, MINE);
    assert!(code.qr.len() > 2953);
    assert_eq!((code.text == code.qr, code.fits_qr), (true, false));
    // And one that is too large for any code.
    let mut huge = small(&mut core, "Huge");
    huge.description = typed(&"a".repeat(600_000));
    let answer = core.answer(Request::ShareForm { form: huge });
    assert_eq!(answer, Response::CodeProblem(CodeProblem::TooLarge));
}

#[test]
fn a_text_that_is_no_program_is_not_imported() {
    let mut core = core();
    let mut unnamed = fittin_plan::builtin::all().unwrap().remove(0);
    unnamed.name.clear();
    let unnamed = code_of_template(&unnamed).unwrap();
    let long = "A".repeat(200_000);
    for (code, problem) in [
        ("hello", CodeProblem::NotACode),
        (long.as_str(), CodeProblem::TooLarge),
        (unnamed.as_str(), CodeProblem::BadProgram),
    ] {
        let answer = core.answer(Request::ReadCode { code: code.into() });
        assert_eq!(answer, Response::CodeProblem(problem));
        assert_eq!(import(&mut core, code, MINE), Response::CodeProblem(problem));
    }
    assert_eq!(programs(&mut core).len(), 5);
}

#[test]
fn what_a_1x_plan_had_and_2_0_has_not_is_told_once() {
    let mut core = core();
    let mut templates = fittin_plan::builtin::all().unwrap().into_iter();
    let mut gzclp = templates.find(|template| template.id == GZCLP).unwrap();
    assert_eq!(preview(&mut core, &code_of_template(&gzclp).unwrap()).notes, []);
    for exercise in &mut gzclp.phases[0].workouts[0].exercises {
        exercise.stages[0].sets[0].target_reps = 5000;
    }
    let notes = preview(&mut core, &code_of_template(&gzclp).unwrap()).notes;
    assert_eq!(notes, [ImportNote::NumbersMoved]);
}

/// As the app copies a phase: with tracks of its own.
#[test]
fn a_change_in_a_copied_phase_leaves_the_first_phase_alone() {
    let mut core = core();
    let add = |weight| RuleForm {
        when: vec![Condition::AllSetsDone],
        then: vec![ActionForm::Add { weight: kg(weight) }],
    };
    let track = |id: &str, start| TrackForm {
        id: id.into(),
        start,
        stages: vec![StageForm {
            id: "only".into(),
            name: typed(""),
            groups: vec![GroupForm { load: LoadForm::OfWorking { percent: 100.0 }, ..working() }],
            rules: vec![add(2.5)],
        }],
    };
    let mut plan = small(&mut core, "Two phases");
    let on = |track: &str| SlotForm {
        track: Some(track.into()),
        groups: vec![],
        ..new_slot("squat", "Squat")
    };
    plan.blocks[0].weeks[0].days[0].slots = vec![on("first")];
    let mut copy = plan.blocks[0].clone();
    copy.weeks[0].days[0].slots = vec![on("copy")];
    plan.blocks.push(copy);
    let start = StartForm::Weight { weight: kg(100.0) };
    plan.tracks = vec![track("first", start.clone()), track("copy", start)];
    saved(save(&mut core, &plan, MINE));
    let before = page(&mut core, MINE);

    let mut changed = form(&mut core, Some(MINE));
    changed.tracks[1].stages[0].groups[0].sets = 5;
    changed.tracks[1].stages[0].rules = vec![add(10.0)];
    saved(save(&mut core, &changed, "user-program:unused"));
    let after = page(&mut core, MINE);
    assert_eq!((&after.blocks[0], &after.tracks[0]), (&before.blocks[0], &before.tracks[0]));
    assert_ne!((&after.blocks[1], &after.tracks[1]), (&before.blocks[1], &before.tracks[1]));

    // Trained too: what the first phase added is not in the weight of the second.
    start_run(&mut core, "r", MINE, None);
    let asked = |core: &mut Core| {
        let mut sets = day(core, 0).slots[0].sets.clone();
        sets.retain(|set| set.role == Role::Work);
        (sets.len(), weight_for(&sets[0]))
    };
    assert_eq!(asked(&mut core), (3, kg(100.0)));
    for (workout, next) in [("w1", (5, kg(100.0))), ("w2", (3, kg(102.5))), ("w3", (5, kg(110.0)))]
    {
        wait(DAY);
        train(&mut core, workout, 0);
        assert_eq!(asked(&mut core), next, "after {workout}");
    }
}
