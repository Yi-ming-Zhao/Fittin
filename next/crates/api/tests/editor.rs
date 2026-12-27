//! The plan editor: the page of a form while it is changed, drafts that outlive the app, and
//! how the weight of an exercise moves.

mod common;

use common::*;
use fittin_api::Core;
use fittin_api::wire::{
    ActionForm, Condition, Draft, DraftCard, EditText, FormView, LoadForm, PatternForm, Patterned,
    ProgramFault, ProgramForm, ProgramPlace, ProgramProblem, ProgramView, Request, Response,
    RuleForm, StartForm, StepBackForm,
};

fn form(core: &mut Core, id: Option<&str>) -> ProgramForm {
    match core.answer(Request::ProgramForm { id: id.map(Into::into) }) {
        Response::ProgramForm(form) => form,
        other => panic!("{other:?}"),
    }
}

fn seen(core: &mut Core, form: &ProgramForm) -> FormView {
    match core.answer(Request::FormView { form: form.clone() }) {
        Response::FormView(view) => view,
        other => panic!("{other:?}"),
    }
}

fn page(core: &mut Core, id: &str) -> ProgramView {
    match core.answer(Request::Program { id: id.into() }) {
        Response::Program(view) => view,
        other => panic!("{other:?}"),
    }
}

fn typed(text: &str) -> EditText {
    EditText { text: text.into(), saved: Default::default() }
}

#[test]
fn a_form_is_seen_as_the_page_it_will_be() {
    let mut core = core();
    for id in [GZCLP, JACKED, POWERBUILDING, SHENSHI, TSA] {
        let form = form(&mut core, Some(id));
        let FormView { mut program, problems } = seen(&mut core, &form);
        assert_eq!(problems, [], "{id}");
        // It is the lifter's own as soon as it is changed.
        program.program.builtin = true;
        assert_eq!(program, page(&mut core, id), "{id}");
    }
}

#[test]
fn a_form_with_problems_is_seen_too() {
    let mut core = core();
    let mut form = form(&mut core, Some(GZCLP));
    let day = &mut form.blocks[0].weeks[0].days[0];
    day.name = typed("Heavy");
    day.slots[1].rest_seconds = Some(9000);
    form.name = typed(" ");
    let FormView { program, problems } = seen(&mut core, &form);
    assert_eq!(program.blocks[0].weeks[0].days[0].name, "Heavy");
    let at = ProgramPlace {
        block: Some(0),
        week: Some(0),
        day: Some(0),
        slot: Some(1),
        ..Default::default()
    };
    let rest = ProgramProblem { place: at, problem: ProgramFault::Rest { most: 3600 } };
    let name = ProgramProblem { place: ProgramPlace::default(), problem: ProgramFault::NoName };
    assert_eq!(problems, [name, rest]);
}

fn keep(core: &mut Core, form: &ProgramForm) -> f64 {
    match core.answer(Request::KeepDraft { form: form.clone() }) {
        Response::Draft(Draft { form: None, changed_at: Some(at) }) => at,
        other => panic!("{other:?}"),
    }
}

fn draft(core: &mut Core, id: Option<&str>) -> Option<ProgramForm> {
    match core.answer(Request::Draft { id: id.map(Into::into) }) {
        Response::Draft(draft) => {
            assert_eq!(draft.form.is_some(), draft.changed_at.is_some());
            draft.form
        }
        other => panic!("{other:?}"),
    }
}

fn drafts(response: Response) -> Vec<DraftCard> {
    match response {
        Response::Drafts(drafts) => drafts,
        other => panic!("{other:?}"),
    }
}

#[test]
fn a_draft_is_kept_until_it_is_saved_or_dropped() {
    let dir = TempDir::new("drafts");
    set_clock(START);
    let path = dir.file("fittin.db");
    let mut core = Core::open(&path, clock).unwrap();
    assert_eq!(draft(&mut core, None), None);
    // Even one that cannot be saved.
    let mut own = form(&mut core, None);
    own.name = typed("My plan");
    let slot = form(&mut core, Some(GZCLP)).blocks[0].weeks[0].days[0].slots[0].clone();
    own.blocks[0].weeks[0].days[0].slots = vec![slot];
    own.blocks[0].weeks[0].days[0].slots[0].rest_seconds = Some(9000);
    let mut gzclp = form(&mut core, Some(GZCLP));
    gzclp.name = typed("GZCLP, mine");
    let first = keep(&mut core, &own);
    wait(1000.0);
    let second = keep(&mut core, &gzclp);
    assert_eq!(second - first, 1000.0);
    drop(core);

    let mut core = Core::open(&path, clock).unwrap();
    assert_eq!(draft(&mut core, None).as_ref(), Some(&own));
    assert_eq!(draft(&mut core, Some(GZCLP)).as_ref(), Some(&gzclp));
    assert_eq!(draft(&mut core, Some(JACKED)), None);
    let card = |id: &str, name: &str, changed_at| DraftCard {
        id: id.into(),
        name: name.into(),
        changed_at,
    };
    let both = [card(GZCLP, "GZCLP, mine", second), card("", "My plan", first)];
    assert_eq!(drafts(core.answer(Request::Drafts)), both);

    // Saving ends it, whatever it was saved as; a problem does not.
    let save = |form: &ProgramForm| Request::SaveProgram {
        form: form.clone(),
        new_id: "user-program:1".into(),
        as_copy: false,
    };
    assert!(matches!(core.answer(save(&own)), Response::ProgramProblems(_)));
    assert_eq!(drafts(core.answer(Request::Drafts)).len(), 2);
    assert!(matches!(core.answer(save(&gzclp)), Response::SavedProgram(saved) if saved.copied));
    assert_eq!(drafts(core.answer(Request::Drafts)), [card("", "My plan", first)]);
    assert_eq!(drafts(core.answer(Request::DropDraft { id: None })), []);
    assert_eq!(draft(&mut core, None), None);

    let mut mine = form(&mut core, Some("user-program:1"));
    mine.description = typed("Four days");
    keep(&mut core, &mine);
    assert!(matches!(core.answer(save(&mine)), Response::SavedProgram(saved) if !saved.copied));
    assert_eq!(draft(&mut core, Some("user-program:1")), None);
    keep(&mut core, &mine);
    core.answer(Request::DeleteProgram { id: "user-program:1".into() });
    assert_eq!(drafts(core.answer(Request::Drafts)), []);
}

/// A draft from the first version that kept any. It must stay readable: a new field of a
/// form needs `#[serde(default)]`.
const FIRST_DRAFT: &str = include_str!("fixtures/draft_1.json");

#[test]
fn an_old_draft_can_still_be_read() {
    let dir = TempDir::new("old-draft");
    set_clock(START);
    let path = dir.file("fittin.db");
    drop(Core::open(&path, clock).unwrap());
    let mut store = fittin_store::Store::open(&path).unwrap();
    store.set_setting("draft:user-program:1", FIRST_DRAFT, 5).unwrap();
    store.set_setting("draft:broken", "{", 6).unwrap();
    drop(store);
    let mut core = Core::open(&path, clock).unwrap();
    let form = draft(&mut core, Some("user-program:1")).expect("the draft");
    assert_eq!((form.name.text.as_str(), form.version), ("我的计划", 3));
    assert_eq!(form.blocks[0].weeks[0].days[0].slots[0].groups.len(), 5);
    assert_eq!(draft(&mut core, Some("broken")), None);
}

fn pattern(core: &mut Core, on: &Patterned) -> Option<PatternForm> {
    let (slot, track) = (on.slot.clone(), on.track.clone());
    match core.answer(Request::Pattern { slot, track }) {
        Response::Pattern(pattern) => pattern,
        other => panic!("{other:?}"),
    }
}

fn apply(core: &mut Core, on: &Patterned, pattern: PatternForm) -> Response {
    core.answer(Request::ApplyPattern {
        slot: on.slot.clone(),
        track: on.track.clone(),
        pattern,
        new_track: "t9".into(),
    })
}

#[test]
fn every_pattern_can_be_chosen_and_is_read_back() {
    let mut core = core();
    let back = Some(StepBackForm { misses: 2, less_percent: 10.0 });
    let patterns = [
        PatternForm::AddWeight { add: kg(2.5), back },
        PatternForm::AddWeight { add: lbs(5.0), back: None },
        PatternForm::Steps { add: kg(5.0), less_percent: 15.0 },
        PatternForm::RepsFirst { add: kg(2.5) },
        PatternForm::ByRpe { add: kg(2.5) },
        PatternForm::Stay,
        PatternForm::OfMax { raise: Some(kg(2.5)) },
        PatternForm::OfMax { raise: None },
        PatternForm::Choose,
    ];
    let form = form(&mut core, Some(GZCLP));
    let slot = form.blocks[0].weeks[0].days[0].slots[0].clone();
    let track = form.tracks.iter().find(|track| Some(&track.id) == slot.track.as_ref()).cloned();
    let mut on = Patterned { slot: slot.clone(), track };
    assert_eq!(pattern(&mut core, &on), None, "GZCLP has rules of its own");
    let mut form = form;
    // The test week goes to a step of the ladder, which the other patterns do not have. The
    // app leaves such rules out.
    form.blocks.truncate(1);
    for wanted in patterns {
        on = match apply(&mut core, &on, wanted.clone()) {
            Response::Patterned(made) => made,
            other => panic!("{other:?}"),
        };
        assert_eq!(pattern(&mut core, &on), Some(wanted.clone()));
        assert_eq!((&on.slot.name, on.slot.rest_seconds), (&slot.name, slot.rest_seconds));
        // The program is still a good one, and its page says the same.
        for week in &mut form.blocks[0].weeks {
            week.days[0].slots[0] = on.slot.clone();
        }
        form.tracks.retain(|track| Some(&track.id) != on.track.as_ref().map(|track| &track.id));
        form.tracks.extend(on.track.clone());
        let FormView { program, problems } = seen(&mut core, &form);
        assert_eq!(problems, [], "{wanted:?}");
        if let Some(track) = &on.track {
            let shown = program.tracks.iter().find(|shown| shown.id == track.id).unwrap();
            assert_eq!(shown.pattern, Some(wanted));
        }
    }
    // Without a track, a new one gets the id of the app.
    let add = PatternForm::AddWeight { add: kg(2.5), back: None };
    let Response::Patterned(made) = apply(&mut core, &on, add) else { panic!() };
    let track = made.track.unwrap();
    assert_eq!((track.id.as_str(), &track.start), ("t9", &StartForm::Ask));
    assert_eq!(made.slot.track.as_deref(), Some("t9"));
    assert_eq!(made.slot.groups[0].load, LoadForm::Open);
    let done = RuleForm {
        when: vec![Condition::AllSetsDone],
        then: vec![ActionForm::Add { weight: kg(2.5) }],
    };
    assert_eq!(track.stages[0].rules, [done]);
}

#[test]
fn a_pattern_with_a_wrong_number_is_refused() {
    let mut core = core();
    let slot = form(&mut core, Some(GZCLP)).blocks[0].weeks[0].days[0].slots[1].clone();
    let on = Patterned { slot, track: None };
    for wrong in [
        PatternForm::ByRpe { add: kg(-1.0) },
        PatternForm::Steps { add: kg(2.5), less_percent: 100.0 },
        PatternForm::Steps { add: kg(2.5), less_percent: f64::NAN },
        PatternForm::AddWeight {
            add: kg(2.5),
            back: Some(StepBackForm { misses: 2, less_percent: -5.0 }),
        },
    ] {
        assert!(!refused(apply(&mut core, &on, wrong.clone())).is_empty(), "{wrong:?}");
    }
}
