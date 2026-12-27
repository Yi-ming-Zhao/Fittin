//! Exercises, palettes and measurements the model proposes to make, change and delete.

mod common;
#[path = "agent/model.rs"]
mod model;

use common::*;
use fittin_agent::proposal::State;
use fittin_api::Core;
use fittin_api::wire::{
    AgentChange, AgentProposal, ChangeLabel, ChangeValue, EquipmentKind, ExerciseCard,
    ExerciseView, MeasurementForm, MeasurementView, Muscle, Palette, PalettePart, ProposalState,
    Request, Response, Settings, WeightUnit,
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
fn an_exercise_goes_by_its_name_in_the_language_of_the_app() {
    let mut core = ready();
    let mut subject = |id: &str, language: &str, names: Value| {
        core.answer(Request::SetLanguage { language: language.into() });
        let mut arguments = json!({ "like": "squat", "why": "" });
        arguments.as_object_mut().unwrap().extend(names.as_object().unwrap().clone());
        propose(&mut core, id, "propose_exercise", arguments).subject
    };
    let both = json!({ "name": "Chair Squat", "name_zh": "椅上深蹲" });
    assert_eq!(subject("q1", "zh", both.clone()), "椅上深蹲");
    assert_eq!(subject("q2", "en", both), "Chair Squat");
    // The other one when there is only that.
    assert_eq!(subject("q3", "zh", json!({ "name": "Chair Squat" })), "Chair Squat");
    assert_eq!(subject("q4", "en", json!({ "name_zh": "椅上深蹲" })), "椅上深蹲");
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
    assert_eq!(proposal.rows[1].after, Some(ChangeValue::Dark(true)));
    let background = &proposal.rows[2];
    assert_eq!(background.label, ChangeLabel::Color { part: PalettePart::Background });
    assert_eq!(background.after, Some(ChangeValue::Color("#101014".into())));
    assert_eq!(own_palettes(&mut core), []);

    decide(&mut core, &proposal.id, true);
    let id = own_palettes(&mut core)[0].id.clone();
    assert_eq!(id, format!("user-palette:{}", proposal.id));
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

fn log(core: &mut Core) -> Vec<MeasurementView> {
    match core.answer(Request::Body { offset_minutes: OFFSET, days: None }) {
        Response::Body(body) => body.log,
        other => panic!("{other:?}"),
    }
}

#[test]
fn a_measurement_is_added_corrected_and_deleted_and_comes_back() {
    let mut core = ready();
    assert!(refused(&mut core, "get_body", json!({})).contains("not written down"));

    let told = json!({ "date": "2025-12-17", "time": "07:30", "weight": 92.4, "body_fat": 15,
                       "why": "You told me." });
    let new = propose(&mut core, "q1", "propose_measurement", told);
    assert_eq!(new.kind, AgentChange::NewMeasurement);
    assert_eq!(labels(&new), [&ChangeLabel::Date, &ChangeLabel::BodyWeight, &ChangeLabel::BodyFat]);
    assert_eq!(new.rows[1].after, Some(ChangeValue::Weight(kg(92.4))));
    assert_eq!(log(&mut core), [], "nothing is saved yet");
    decide(&mut core, &new.id, true);
    let added = log(&mut core);
    assert_eq!((added.len(), added[0].weight, added[0].body_fat), (1, Some(92.4), Some(15.0)));

    let (body, turn) = read(&mut core, "get_body", json!({}));
    assert_eq!(body["weight"]["latest"], 92.4);
    let one = &body["measurements"][0];
    assert_eq!((&one["date"], &one["time"]), (&json!("2025-12-17"), &json!("07:30")));
    assert_eq!(lines(&turn.items)[1], "read: Body \"\" Some(1)");

    let id = one["id"].as_str().unwrap().to_string();
    let arguments = json!({ "measurement": id, "weight": 91.4, "why": "A typo." });
    let changed = propose(&mut core, "q2", "propose_measurement", arguments);
    assert_eq!(changed.kind, AgentChange::MeasurementChange);
    assert_eq!(labels(&changed), [&ChangeLabel::Date, &ChangeLabel::BodyWeight]);
    assert_eq!(changed.rows[0].before, None, "the day stays");
    decide(&mut core, &changed.id, true);
    let now = log(&mut core);
    assert_eq!((now[0].at, now[0].weight), (added[0].at, Some(91.4)));
    assert_eq!(now[0].body_fat, Some(15.0), "what was not said stays");
    undo(&mut core, &changed.id);
    assert_eq!(log(&mut core), added);

    let arguments = json!({ "measurement": id, "why": "Twice." });
    let gone = propose(&mut core, "q3", "propose_delete_measurement", arguments);
    assert_eq!(gone.kind, AgentChange::DeleteMeasurement);
    decide(&mut core, &gone.id, true);
    assert_eq!(log(&mut core), []);
    undo(&mut core, &gone.id);
    assert_eq!(log(&mut core), added);
    undo(&mut core, &new.id);
    assert_eq!(log(&mut core), []);
}

#[test]
fn a_measurement_that_cannot_be_is_explained_to_the_model() {
    let mut core = ready();
    let mut say = |arguments: Value| refused(&mut core, "propose_measurement", arguments);
    assert!(say(json!({ "weight": 90, "why": "" })).contains("date"));
    assert!(say(json!({ "date": "2025-12-17", "why": "" })).contains("give a weight"));
    assert!(say(json!({ "date": "2025-12-17", "weight": 9, "why": "" })).contains("20 to 500"));
    // It is before noon.
    assert!(say(json!({ "date": "2025-12-18", "weight": 90, "why": "" })).contains("to come"));
    let gone = json!({ "measurement": "none", "why": "" });
    assert!(refused(&mut core, "propose_delete_measurement", gone).contains("get_body"));
}

/// All the lifter has, as the app shows it.
fn everything(core: &mut Core) -> Vec<Response> {
    [
        Request::Home,
        Request::Day { day: 0 },
        Request::History { before: None, limit: 100 },
        Request::Programs,
        Request::Exercises { query: String::new(), equipment: None, muscle: None },
        Request::Settings,
        Request::Body { offset_minutes: OFFSET, days: None },
    ]
    .into_iter()
    .map(|request| core.answer(request))
    .collect()
}

#[test]
fn a_change_that_was_saved_just_before_the_app_was_closed_is_not_made_again() {
    let dir = TempDir::new("closed");
    let path = dir.file("fittin.db");
    let reopen = || Core::open(path.clone(), clock).unwrap();
    set_clock(START);
    let mut core = reopen();
    connect(&mut core);
    core.answer(Request::SetPalette { id: fittin_look::DEFAULT.into() });
    start_with(&mut core, "r1", GZCLP, &[("squat", 140.0), ("bench", 100.0), ("deadlift", 180.0)]);
    train(&mut core, "w1", 0);
    let last = train(&mut core, "w2", 1).entries[0].sets.last().unwrap().id.clone();
    let (training, _) = read(&mut core, "get_training", json!({}));
    let track = &training["working_weights"][0]["track"];
    let sets = json!([{ "weight": 100, "reps": 5 }]);
    let week = json!([{ "days": [{ "name": "A", "text": "Squat: 3x5 w" }] }]);
    let working = json!([{ "exercise": "Squat", "start": 100, "add": 2.5 }]);

    for (at, (tool, arguments)) in [
        ("propose_working_weight", json!({ "track": track, "weight": 115, "why": "" })),
        ("propose_max", json!({ "lift": "squat", "weight": 150, "why": "" })),
        ("propose_skip_day", json!({ "day": 3, "why": "" })),
        (
            "propose_correction",
            json!({ "workout": "w2", "sets": [{ "set": last, "reps": 2 }], "why": "" }),
        ),
        ("propose_delete_workout", json!({ "workout": "w1", "why": "" })),
        (
            "propose_workout",
            json!({ "date": "2025-12-10", "why": "",
                    "exercises": [{ "exercise": "squat", "sets": sets }] }),
        ),
        (
            "propose_new_program",
            json!({ "name": "Mine", "weeks": week, "working": working, "why": "" }),
        ),
        ("propose_exercise", belt_squat()),
        ("propose_palette", night()),
        ("propose_measurement", json!({ "date": "2025-12-10", "weight": 90, "why": "" })),
    ]
    .into_iter()
    .enumerate()
    {
        // The lifter comes back and changes the unit first.
        let unit = |core: &mut Core, unit| drop(core.answer(Request::SetUnit { unit }));
        unit(&mut core, WeightUnit::Lbs);
        let before = everything(&mut core);
        unit(&mut core, WeightUnit::Kg);
        let id = propose(&mut core, &format!("q{at}"), tool, arguments).id;
        decide(&mut core, &id, true);
        drop(core);
        let mut store = fittin_store::Store::open(&path).unwrap();
        let mut proposal = store.agent_proposal(&id).unwrap().unwrap();
        proposal.state = State::Waiting;
        proposal.decided_at = None;
        proposal.doc.as_object_mut().unwrap().remove("undo");
        store.save_agent_proposal(&proposal).unwrap();
        drop(store);

        core = reopen();
        unit(&mut core, WeightUnit::Lbs);
        let saved = everything(&mut core);
        assert!(saved != before, "{tool}: made");
        decide(&mut core, &id, true);
        let known = changes(&mut core).into_iter().find(|one| one.id == id);
        assert_eq!(known.map(|one| one.state), Some(ProposalState::Confirmed), "{tool}");
        assert!(everything(&mut core) == saved, "{tool}: made once");
        undo(&mut core, &id);
        assert!(everything(&mut core) == before, "{tool}: taken back");
        unit(&mut core, WeightUnit::Kg);
    }
}

fn measured(core: &mut Core, id: &str, at: f64, note: &str) {
    let form = MeasurementForm {
        at,
        weight: Some(kg(90.0)),
        body_fat: None,
        waist: None,
        note: note.into(),
    };
    let saved = core.answer(Request::SaveMeasurement { id: id.into(), form });
    assert!(matches!(saved, Response::Measurement(_)), "{saved:?}");
}

#[test]
fn the_measurements_of_the_last_days_are_read() {
    let mut core = ready();
    // Yesterday, just after midnight in Tokyo, and the evening before.
    let midnight = 1_765_983_600_000.0 - DAY;
    measured(&mut core, "in", midnight, "After a run");
    measured(&mut core, "out", midnight - 1.0, "");
    let ids = |read: &Value| -> Vec<Value> {
        read["measurements"].as_array().unwrap().iter().map(|one| one["id"].clone()).collect()
    };
    let (two, _) = read(&mut core, "get_body", json!({ "days": 2 }));
    assert_eq!(ids(&two), ["in"]);
    let (all, _) = read(&mut core, "get_body", json!({}));
    assert_eq!(ids(&all), ["in", "out"]);
    let note = |at: usize| all["measurements"][at].get("note");
    assert_eq!((note(0), note(1)), (Some(&json!("After a run")), None));
}

#[test]
fn a_long_list_of_measurements_says_how_many_are_missing() {
    let mut core = ready();
    for (count, more) in [(30, None), (31, Some("1 older")), (32, Some("2 older"))] {
        for one in 0..count {
            measured(&mut core, &format!("m{one}"), START - f64::from(one) * HOUR, "");
        }
        let (read, _) = read(&mut core, "get_body", json!({}));
        assert_eq!(read["measurements"].as_array().unwrap().len(), 30);
        let told = read.get("more").map(|more| more.as_str().unwrap());
        assert_eq!(told, more.map(|more| format!("{more} ones are not listed")).as_deref());
    }
}

#[test]
fn a_measurement_is_corrected_only_while_it_is_there_and_with_a_day() {
    let mut core = ready();
    measured(&mut core, "m", START - DAY, "");
    let time = json!({ "measurement": "m", "time": "07:30", "why": "" });
    assert_eq!(refused(&mut core, "propose_measurement", time), "give the date");
    core.answer(Request::DeleteMeasurement { id: "m".into(), deleted: true });
    let lighter = json!({ "measurement": "m", "weight": 80, "why": "" });
    assert!(refused(&mut core, "propose_measurement", lighter).contains("no measurement m"));
}
