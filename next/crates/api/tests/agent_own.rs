//! Exercises and palettes the model proposes to make, change and delete.

mod common;
#[path = "agent/model.rs"]
mod model;

use common::*;
use fittin_api::Core;
use fittin_api::wire::{
    AgentChange, AgentProposal, ChangeLabel, ChangeValue, EquipmentKind, ExerciseCard,
    ExerciseView, Muscle, Palette, PalettePart, ProposalState, Request, Response, Settings,
};
use model::*;
use serde_json::{Value, json};

fn ready() -> Core {
    let mut core = core();
    connect(&mut core);
    core
}

fn undo(core: &mut Core, id: &str) {
    let undone = core.answer(Request::UndoProposal { id: id.into() });
    let Response::AgentProposal(undone) = undone else { panic!("{undone:?}") };
    assert_eq!((undone.state, undone.can_undo), (ProposalState::Undone, false));
}

fn refused(core: &mut Core, tool: &str, arguments: Value) -> String {
    let (answer, _) = read(core, tool, arguments);
    answer["error"].as_str().unwrap_or_else(|| panic!("{answer}")).to_string()
}

fn labels(proposal: &AgentProposal) -> Vec<&ChangeLabel> {
    proposal.rows.iter().map(|row| &row.label).collect()
}

fn exercise(core: &mut Core, id: &str) -> ExerciseView {
    match core.answer(Request::Exercise { id: id.into() }) {
        Response::Exercise(view) => view,
        other => panic!("{other:?}"),
    }
}

fn own_exercises(core: &mut Core) -> Vec<ExerciseCard> {
    let all = Request::Exercises { query: String::new(), equipment: None, muscle: None };
    let Response::Exercises(cards) = core.answer(all) else { panic!() };
    cards.into_iter().filter(|card| card.own).collect()
}

fn settings(core: &mut Core) -> Settings {
    match core.answer(Request::Settings) {
        Response::Settings(settings) => settings,
        other => panic!("{other:?}"),
    }
}

fn belt_squat() -> Value {
    json!({ "like": "squat", "name": "Pin Squat to Chair", "name_zh": "椅上深蹲",
            "primary": ["quadriceps"], "secondary": ["glutes"], "why": "You asked for it." })
}

#[test]
fn an_exercise_is_made_like_another_one_and_taken_back() {
    let mut core = ready();
    let like = exercise(&mut core, "squat");
    let proposal = propose(&mut core, "q1", "propose_exercise", belt_squat());
    assert_eq!(proposal.kind, AgentChange::NewExercise);
    assert_eq!(proposal.subject, "Pin Squat to Chair");
    let is = |at: usize| proposal.rows[at].after.clone().unwrap();
    assert_eq!(
        labels(&proposal),
        [
            &ChangeLabel::Name,
            &ChangeLabel::NameZh,
            &ChangeLabel::Equipment,
            &ChangeLabel::Muscles,
            &ChangeLabel::MoreMuscles,
        ]
    );
    assert_eq!(is(0), ChangeValue::Text("Pin Squat to Chair".into()));
    assert_eq!(is(2), ChangeValue::Equipment(EquipmentKind::Barbell));
    assert_eq!(is(3), ChangeValue::Muscles(vec![Muscle::Quadriceps]));
    assert_eq!(own_exercises(&mut core), [], "nothing is saved yet");

    decide(&mut core, &proposal.id, true);
    let made = own_exercises(&mut core);
    assert_eq!(made.len(), 1);
    let view = exercise(&mut core, &made[0].id);
    // What was not said is as in the other one.
    assert_eq!((view.form.step, view.form.load), (like.form.step, like.form.load));
    assert_eq!(view.copied_from.map(|from| from.id), Some("squat".into()));

    undo(&mut core, &proposal.id);
    assert_eq!(own_exercises(&mut core), []);
}

#[test]
fn an_own_exercise_is_changed_and_deleted_and_comes_back() {
    let mut core = ready();
    let made = propose(&mut core, "q1", "propose_exercise", belt_squat());
    decide(&mut core, &made.id, true);
    let id = own_exercises(&mut core)[0].id.clone();
    let before = exercise(&mut core, &id);

    let arguments = json!({ "exercise": id, "name": "Chair Squat", "why": "Shorter." });
    let renamed = propose(&mut core, "q2", "propose_exercise", arguments);
    assert_eq!(renamed.kind, AgentChange::ExerciseChange);
    assert_eq!(labels(&renamed), [&ChangeLabel::Name], "only what is different");
    decide(&mut core, &renamed.id, true);
    assert_eq!(exercise(&mut core, &id).form.name_en, "Chair Squat");
    undo(&mut core, &renamed.id);
    assert_eq!(exercise(&mut core, &id), before);

    let arguments = json!({ "exercise": id, "why": "Not used." });
    let gone = propose(&mut core, "q3", "propose_delete_exercise", arguments);
    assert_eq!(gone.kind, AgentChange::DeleteExercise);
    decide(&mut core, &gone.id, true);
    assert!(exercise(&mut core, &id).deleted);
    undo(&mut core, &gone.id);
    assert_eq!(exercise(&mut core, &id), before);
}

#[test]
fn a_wrong_exercise_is_explained_to_the_model() {
    let mut core = ready();
    let mut say = |arguments: Value| refused(&mut core, "propose_exercise", arguments);
    assert!(say(json!({ "name": "X", "why": "" })).contains("`like`"));
    assert!(say(json!({ "like": "squat", "why": "" })).contains("NoName"));
    assert!(say(json!({ "like": "squat", "name": "Deadlift", "why": "" })).contains("already"));
    assert!(say(json!({ "exercise": "squat", "name": "X", "why": "" })).contains("app"));
    let muscle = json!({ "like": "squat", "name": "X", "primary": ["wings"], "why": "" });
    assert!(say(muscle).contains("wings"));
    let gone = json!({ "exercise": "squat", "why": "" });
    assert!(refused(&mut core, "propose_delete_exercise", gone).contains("app"));
}

fn night() -> Value {
    json!({ "name": "Night", "dark": true, "like": "inkSaffron", "why": "Dark and warm.",
            "colors": {
                "background": "#101014", "surface": "#1A1A20", "foreground": "#F4F1EA",
                "muted_foreground": "#A8A39A", "accent": "#E0A030", "accent_ink": "#101014",
                "strength": "#E0A030", "cardio": "#7E8CE0", "success": "#6FBF73",
                "warning": "#E8B84A", "danger": "#E5645A" } })
}

fn own_palettes(core: &mut Core) -> Vec<Palette> {
    settings(core).palettes
}

#[test]
fn a_palette_is_put_on_when_it_is_confirmed_and_off_when_it_is_undone() {
    let mut core = ready();
    core.answer(Request::SetPalette { id: "porcelainInk".into() });
    let proposal = propose(&mut core, "q1", "propose_palette", night());
    assert_eq!((proposal.kind, proposal.subject.as_str()), (AgentChange::NewPalette, "Night"));
    // The name, light or dark, and every colour.
    assert_eq!(proposal.rows.len(), 13);
    let background = &proposal.rows[2];
    assert_eq!(background.label, ChangeLabel::Color { part: PalettePart::Background });
    assert_eq!(background.after, Some(ChangeValue::Color("#101014".into())));
    assert_eq!(own_palettes(&mut core), []);

    decide(&mut core, &proposal.id, true);
    let id = own_palettes(&mut core)[0].id.clone();
    assert_eq!(settings(&mut core).palette, Some(id.clone()));
    let (read, _) = read(&mut core, "get_settings", json!({}));
    assert_eq!(read["own_palettes"][0]["colors"]["accent"], "#E0A030");
    assert!(read["gym"]["bars"].as_array().is_some_and(|bars| !bars.is_empty()), "{read}");

    // One colour of it.
    let arguments = json!({ "palette": id, "colors": { "accent": "#F0B040" }, "why": "Brighter." });
    let brighter = propose(&mut core, "q2", "propose_palette", arguments);
    assert_eq!(labels(&brighter), [&ChangeLabel::Color { part: PalettePart::Accent }]);
    decide(&mut core, &brighter.id, true);
    undo(&mut core, &brighter.id);
    let accent = |core: &mut Core| {
        let palette = own_palettes(core).remove(0);
        let color = palette.colors.into_iter().find(|it| it.part == PalettePart::Accent);
        color.unwrap().color
    };
    assert_eq!(accent(&mut core), "#E0A030");

    let gone = json!({ "palette": id, "why": "Too dark." });
    let gone = propose(&mut core, "q3", "propose_delete_palette", gone);
    decide(&mut core, &gone.id, true);
    assert_eq!(own_palettes(&mut core), []);
    undo(&mut core, &gone.id);
    assert_eq!(settings(&mut core).palette, Some(id));

    undo(&mut core, &proposal.id);
    assert_eq!(own_palettes(&mut core), []);
    assert_eq!(settings(&mut core).palette, Some("porcelainInk".into()));
}

#[test]
fn colours_that_cannot_be_read_are_not_proposed() {
    let mut core = ready();
    let with = |part: &str, color: &str| {
        let mut palette = night();
        palette["colors"][part] = json!(color);
        palette
    };
    let mut say = |arguments: Value| refused(&mut core, "propose_palette", arguments);
    let grey = say(with("foreground", "#303036"));
    assert!(grey.contains("foreground on background has a contrast of"), "{grey}");
    assert!(grey.contains("would do"), "{grey}");
    assert!(say(with("cardio", "#20C0C0")).contains("cyan"));
    assert!(say(with("cardio", "blue")).contains("#1A2B3C"));
    assert!(say(with("glow", "#FFFFFF")).contains("no glow"));
    let few = json!({ "name": "Few", "colors": { "accent": "#E0A030" }, "why": "" });
    assert!(say(few).contains("missing: background, surface"));
}
