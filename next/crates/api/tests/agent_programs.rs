//! Programs the model proposes to make, change and delete.

mod common;
#[path = "agent/model.rs"]
mod model;

use common::*;
use fittin_api::Core;
use fittin_api::wire::{
    AgentChange, AgentProposal, ChangeLabel, ChangeValue, GroupForm, LoadForm, ProgramCard,
    ProgramCopy, ProgramForm, ProposalState, Request, Response, SlotForm, WeekForm, WeekKind,
};
use model::*;
use serde_json::{Value, json};

const OWN: &str = "user-program:mine";

fn ready() -> Core {
    let mut core = core();
    connect(&mut core);
    core
}

/// GZCLP as a program of the lifter's own.
fn with_own() -> Core {
    let mut core = ready();
    let copy = Request::CopyProgram { id: GZCLP.into(), new_id: OWN.into() };
    assert!(matches!(core.answer(copy), Response::SavedProgram(_)));
    core
}

fn form(core: &mut Core, id: &str) -> ProgramForm {
    match core.answer(Request::ProgramForm { id: Some(id.into()) }) {
        Response::ProgramForm(form) => form,
        other => panic!("{other:?}"),
    }
}

fn card(core: &mut Core, id: &str) -> Option<ProgramCard> {
    programs(core).into_iter().find(|card| card.id == id)
}

fn undo(core: &mut Core, id: &str) {
    let undone = core.answer(Request::UndoProposal { id: id.into() });
    let Response::AgentProposal(undone) = undone else { panic!("{undone:?}") };
    assert_eq!(undone.state, ProposalState::Undone);
}

fn text(value: Option<&ChangeValue>) -> Option<&str> {
    value.map(|value| match value {
        ChangeValue::Text(text) => text.as_str(),
        other => panic!("{other:?}"),
    })
}

/// `weeks/day exercise: before → after`.
fn lines(proposal: &AgentProposal) -> Vec<String> {
    let row = |row: &fittin_api::wire::ChangeRow| {
        let what = match &row.label {
            ChangeLabel::ProgramName => "name".to_string(),
            ChangeLabel::PlanSlot { weeks, day, exercise } => {
                format!("{weeks:?}/{day} {exercise}")
            }
            ChangeLabel::PlanDay { weeks, number, kind, .. } => {
                format!("{weeks:?}/{number} {kind:?}")
            }
            other => panic!("{other:?}"),
        };
        let or = |value| text(value).unwrap_or("-").replace('\n', "; ");
        format!("{what}: {} → {}", or(row.before.as_ref()), or(row.after.as_ref()))
    };
    proposal.rows.iter().map(row).collect()
}

fn refused(core: &mut Core, tool: &str, arguments: Value) -> String {
    let (answer, _) = read(core, tool, arguments);
    answer["error"].as_str().unwrap_or_else(|| panic!("{answer}")).to_string()
}

#[test]
fn the_sets_of_a_day_change_in_place_and_come_back() {
    let mut core = with_own();
    let before = form(&mut core, OWN);
    let day = &before.blocks[0].weeks[0].days[0];
    let names: Vec<&str> = day.slots.iter().map(|slot| slot.name.text.as_str()).collect();
    let track = day.slots[0].track.clone();
    assert!(track.is_some());
    // The first exercise with fewer sets, the others left out but for a new one.
    let wanted = format!("{}: 2x5 90%w\nBarbell Curl: 3x10", names[0]);
    let arguments = json!({
        "program": OWN,
        "edits": [{ "do": "set_day", "weeks": [1, 2], "day": 1, "text": wanted }],
        "why": "Less time on day 1.",
    });
    let proposal = propose(&mut core, "q1", "propose_program_change", arguments);
    assert_eq!((proposal.kind, proposal.copy), (AgentChange::ProgramChange, None));
    let lines = lines(&proposal);
    assert_eq!(lines[0], format!("[1, 2]/1 {}:  → 2x5 90%w", names[0]), "{lines:?}");
    assert_eq!(lines[1], "[1, 2]/1 Barbell Curl: - → 3x10");
    assert!(lines[2..].iter().all(|line| line.ends_with("→ -")), "{lines:?}");
    assert_eq!(lines.len(), names.len() + 1);
    assert_eq!(form(&mut core, OWN), before, "nothing is saved yet");

    decide(&mut core, &proposal.id, true);
    let after = form(&mut core, OWN);
    let day = |week: usize| after.blocks[0].weeks[week].days[0].clone();
    assert_eq!(day(0).slots.len(), 2);
    // What the model did not mention stays: the track, the rest and the notes.
    assert_eq!(day(0).slots[0].track, track);
    assert_eq!(day(0).slots, day(1).slots);
    assert_eq!(day(2), before.blocks[0].weeks[2].days[0]);

    undo(&mut core, &proposal.id);
    assert_eq!(form(&mut core, OWN).blocks, before.blocks);
}

#[test]
fn a_deload_week_is_lighter_and_raises_nothing() {
    let mut core = with_own();
    let before = form(&mut core, OWN);
    let edit = json!({ "do": "add_week", "after": 3, "copy_of": 3, "week_kind": "deload",
                       "name": "Easy", "load_percent": 85, "most_sets": 2 });
    let arguments = json!({ "program": OWN, "edits": [edit], "why": "Three hard weeks." });
    let proposal = propose(&mut core, "q1", "propose_program_change", arguments);
    let days = before.blocks[0].weeks[2].days.len();
    assert_eq!(proposal.rows.len(), days, "a row for each day of the new week");
    let new = |label: &ChangeLabel| {
        matches!(label, ChangeLabel::PlanDay { weeks, kind: WeekKind::Deload, .. }
            if *weeks == [4])
    };
    assert!(proposal.rows.iter().all(|row| new(&row.label) && row.before.is_none()));

    decide(&mut core, &proposal.id, true);
    let after = form(&mut core, OWN);
    let weeks: Vec<_> = after.blocks.iter().flat_map(|block| &block.weeks).collect();
    let old: Vec<_> = before.blocks.iter().flat_map(|block| &block.weeks).collect();
    assert_eq!(weeks.len(), old.len() + 1);
    assert_eq!((weeks[3].kind, weeks[3].name.text.as_str()), (WeekKind::Deload, "Easy"));
    assert_eq!((weeks[2], weeks[4]), (old[2], old[3]));
    for slot in weeks[3].days.iter().flat_map(|day| &day.slots) {
        assert!(slot.groups.iter().all(|group| group.sets <= 2));
        if slot.track.is_some() {
            let share = |load: &LoadForm| match load {
                LoadForm::OfWorking { percent } => *percent,
                _ => 0.0,
            };
            assert!(slot.groups.iter().all(|group| share(&group.load) <= 85.0), "{slot:?}");
            assert!(slot.rules.len() == 1 && slot.rules[0].then.is_empty());
        }
    }
}

/// The new week of an `add_week` like week 3, and week 3.
fn week_like(extra: &Value) -> (WeekForm, WeekForm, ProgramForm) {
    let mut core = with_own();
    let before = form(&mut core, OWN);
    let mut edit = json!({ "do": "add_week", "after": 3, "copy_of": 3 });
    edit.as_object_mut().unwrap().extend(extra.as_object().unwrap().clone());
    let arguments = json!({ "program": OWN, "edits": [edit], "why": "x" });
    let proposal = propose(&mut core, "q1", "propose_program_change", arguments);
    decide(&mut core, &proposal.id, true);
    let after = form(&mut core, OWN);
    let new = after.blocks.iter().flat_map(|block| &block.weeks).nth(3).unwrap().clone();
    let old = before.blocks.iter().flat_map(|block| &block.weeks).nth(2).unwrap().clone();
    (new, old, before)
}

#[test]
fn a_week_like_another_is_the_same_until_something_is_said_about_it() {
    let (new, old, _) = week_like(&json!({}));
    assert_eq!(new.days, old.days);
    // Sets that are those of the track are written out before they are changed.
    for change in [json!({ "load_percent": 90 }), json!({ "most_sets": 1 })] {
        let (new, old, program) = week_like(&change);
        let slots = |week: &WeekForm| -> Vec<SlotForm> {
            week.days.iter().flat_map(|day| day.slots.clone()).collect()
        };
        let (mut written, mut shares) = (0, 0);
        for (new, old) in slots(&new).iter().zip(slots(&old)) {
            let Some(id) = old.track.filter(|_| old.groups.is_empty()) else { continue };
            let track = program.tracks.iter().find(|track| track.id == id).unwrap();
            let reps = |groups: &[GroupForm]| -> Vec<_> {
                groups.iter().map(|group| group.reps).collect()
            };
            assert_eq!(reps(&new.groups), reps(&track.stages[0].groups), "{change}");
            assert_eq!(new.rules, old.rules, "no easy week");
            // To half a percent.
            let share = change["load_percent"].as_f64().unwrap_or(100.0);
            for (new, old) in new.groups.iter().zip(&track.stages[0].groups) {
                let (LoadForm::OfWorking { percent: new }, LoadForm::OfWorking { percent: old }) =
                    (&new.load, &old.load)
                else {
                    continue;
                };
                assert!((new - old * share / 100.0).abs() <= 0.25, "{old} {new}");
                shares += 1;
            }
            written += 1;
        }
        assert!(written > 0 && shares > 0);
    }
}

#[test]
fn the_weeks_that_were_named_go_and_the_others_stay() {
    let mut core = with_own();
    let weeks = |core: &mut Core| -> Vec<WeekForm> {
        form(core, OWN).blocks.into_iter().flat_map(|block| block.weeks).collect()
    };
    let mut wanted = weeks(&mut core);
    // Told apart by their names.
    let mut named = form(&mut core, OWN);
    for (week, number) in named.blocks.iter_mut().flat_map(|block| &mut block.weeks).zip(1..) {
        week.name.text = format!("Week no. {number}");
    }
    let save = Request::SaveProgram { form: named, new_id: "x".into(), as_copy: false };
    assert!(matches!(core.answer(save), Response::SavedProgram(_)));
    for (week, now) in wanted.iter_mut().zip(weeks(&mut core)) {
        *week = now;
    }
    let edits = json!([{ "do": "remove_week", "weeks": [4, 2] }]);
    let arguments = json!({ "program": OWN, "edits": edits, "why": "Shorter." });
    let proposal = propose(&mut core, "q1", "propose_program_change", arguments);
    decide(&mut core, &proposal.id, true);
    wanted.remove(3);
    wanted.remove(1);
    assert_eq!(weeks(&mut core), wanted);
}

#[test]
fn an_exercise_is_swapped_only_on_the_day_that_was_named() {
    let mut core = with_own();
    let add = json!({ "do": "add_day", "weeks": [1], "name": "Extra", "text": "Squat: 3x5" });
    let swap = json!({ "do": "swap_exercise", "weeks": [1], "day": 5, "exercise": "Squat",
                       "with": "Front Squat" });
    let arguments = json!({ "program": OWN, "edits": [add, swap], "why": "x" });
    let before = form(&mut core, OWN).blocks[0].weeks[0].days.clone();
    let proposal = propose(&mut core, "q1", "propose_program_change", arguments);
    decide(&mut core, &proposal.id, true);
    let days = form(&mut core, OWN).blocks[0].weeks[0].days.clone();
    assert_eq!(days[..4], before[..]);
    assert_eq!(days[4].slots[0].name.text, "Front Squat");
}

#[test]
fn days_that_look_alike_are_told_apart_and_a_new_order_or_name_is_seen() {
    let mut core = with_own();
    let mut change = |edits: Value| {
        let arguments = json!({ "program": OWN, "edits": edits, "why": "x" });
        lines(&propose(&mut core, "q1", "propose_program_change", arguments))
    };
    let add = json!({ "do": "add_day", "weeks": [1], "name": "Extra",
                       "text": "Squat: 3x5" });
    let added = change(json!([add, add]));
    let new: Vec<&String> = added.iter().filter(|line| line.contains(": - →")).collect();
    assert_eq!(new, ["[1]/5 Normal: - → Squat: 3x5", "[1]/6 Normal: - → Squat: 3x5"]);

    let mut core = with_own();
    let day = form(&mut core, OWN).blocks[0].weeks[0].days[0].clone();
    let Response::Text(text) = core.answer(Request::DayText { day: day.clone() }) else { panic!() };
    let turned: Vec<&str> = text.lines().rev().collect();
    let mut change = |question: &str, text: &str, name: Option<&str>| {
        let edit = json!({ "do": "set_day", "weeks": [1], "day": 1, "text": text, "name": name });
        let arguments = json!({ "program": OWN, "edits": [edit], "why": "x" });
        lines(&propose(&mut core, question, "propose_program_change", arguments))
    };
    let order = change("q1", &turned.join("\n"), None);
    assert!(order.len() == 1 && order[0].starts_with("[1]/1 Normal: "), "{order:?}");
    let name = change("q2", &text, Some("Heavy"));
    assert!(name.len() == 1 && name[0].contains("→ Heavy; "), "{name:?}");
}

#[test]
fn an_exercise_of_another_day_brings_its_weights() {
    let mut core = with_own();
    let before = form(&mut core, OWN);
    let days = &before.blocks[0].weeks[0].days;
    let there = |slot: &&SlotForm| days[0].slots.iter().any(|it| it.exercise == slot.exercise);
    let other = days[1..].iter().flat_map(|day| &day.slots);
    let other = other.filter(|slot| slot.track.is_some()).find(|slot| !there(slot)).unwrap();
    let edit = json!({ "do": "set_day", "weeks": [1], "day": 1, "text": other.name.text });
    let arguments = json!({ "program": OWN, "edits": [edit], "why": "x" });
    let proposal = propose(&mut core, "q1", "propose_program_change", arguments);
    decide(&mut core, &proposal.id, true);
    let slot = form(&mut core, OWN).blocks[0].weeks[0].days[0].slots[0].clone();
    let of = |slot: &SlotForm| (slot.track.clone(), slot.lift.clone(), slot.rest_seconds);
    assert_eq!(of(&slot), of(other));
}

#[test]
fn the_program_that_is_run_is_changed_as_a_copy() {
    let mut core = ready();
    start_with(&mut core, "r1", GZCLP, &[("squat", 140.0), ("bench", 100.0)]);
    let edit = json!({ "do": "swap_exercise", "exercise": "Bench Press",
                       "with": "Close-Grip Bench Press" });
    let arguments = json!({ "edits": [edit], "name": "Close grip", "why": "Shoulder room." });
    let proposal = propose(&mut core, "q1", "propose_program_change", arguments);
    assert_eq!(proposal.copy, Some(ProgramCopy::OfCurrent));
    assert_eq!(proposal.subject, "Close grip");
    assert!(lines(&proposal)[0].starts_with("name: GZCLP"));

    let mine = programs(&mut core).len();
    let done = decide(&mut core, &proposal.id, true);
    assert!(proposals(&done.items)[0].copy.is_none(), "only said while it waits");
    let id = format!("user-program:{}", proposal.id);
    assert_eq!(card(&mut core, &id).unwrap().name, "Close grip");
    assert!(card(&mut core, GZCLP).unwrap().active, "the run goes on");
    undo(&mut core, &proposal.id);
    assert_eq!(programs(&mut core).len(), mine);

    // Of a built-in program that is not run it is said, too.
    let other = programs(&mut core).into_iter().find(|card| card.builtin && !card.active).unwrap();
    let edits = json!([{ "do": "remove_week", "weeks": [1] }]);
    let arguments = json!({ "program": other.id, "edits": edits, "why": "Shorter." });
    let proposal = propose(&mut core, "q2", "propose_program_change", arguments);
    assert_eq!(proposal.copy, Some(ProgramCopy::OfBuiltin));
}

#[test]
fn a_new_program_is_made_from_text() {
    let mut core = ready();
    let day = |name: &str, text: &str| json!({ "name": name, "text": text });
    let week = json!({ "days": [
        day("Squat", "Squat: 3x5 w\nBarbell Row: 3x8-12"),
        day("Bench", "Bench Press: 1x5 @8, 3x5 75%"),
    ] });
    let arguments = json!({
        "name": " Two days ",
        "repeats": true,
        "maxes": [{ "exercises": ["Bench Press"], "kind": "training_max" },
                  { "exercises": ["Deadlift"], "kind": "one_rep_max" }],
        "working": [{ "exercise": "Squat", "start": 100, "add": 2.5 }],
        "weeks": [week, week],
        "why": "You have two days.",
    });
    let proposal = propose(&mut core, "q1", "propose_new_program", arguments);
    assert_eq!((proposal.kind, proposal.subject.as_str()), (AgentChange::NewProgram, "Two days"));
    assert_eq!(
        lines(&proposal),
        [
            "[1, 2]/1 Normal: - → Squat: 3x5 w; Barbell Row: 3x8-12",
            "[1, 2]/2 Normal: - → Bench Press: 1x5 @8, 3x5 75%",
        ]
    );
    let id = format!("user-program:{}", proposal.id);
    assert_eq!(card(&mut core, &id), None);
    decide(&mut core, &proposal.id, true);
    let made = form(&mut core, &id);
    // The deadlift is in no day, so its max is not asked for.
    assert_eq!((made.lifts.len(), made.tracks.len(), made.repeats), (1, 1, true));
    let card = card(&mut core, &id).unwrap();
    assert_eq!((card.weeks, card.days_a_week, card.active), (2, 2, false));
    undo(&mut core, &proposal.id);
    assert_eq!(programs(&mut core).iter().filter(|card| !card.builtin).count(), 0);
}

#[test]
fn an_own_program_is_deleted_and_brought_back() {
    let mut core = with_own();
    let arguments = json!({ "program": OWN, "why": "Not used any more." });
    let proposal = propose(&mut core, "q1", "propose_delete_program", arguments);
    assert_eq!((proposal.kind, proposal.copy), (AgentChange::DeleteProgram, None));
    let before = card(&mut core, OWN);
    assert!(before.is_some());
    decide(&mut core, &proposal.id, true);
    assert_eq!(card(&mut core, OWN), None);
    undo(&mut core, &proposal.id);
    assert_eq!(card(&mut core, OWN), before);
}

#[test]
fn what_cannot_be_saved_is_told_to_the_model() {
    let mut core = with_own();
    let mut change = |edit: Value| {
        let arguments = json!({ "program": OWN, "edits": [edit], "why": "x" });
        refused(&mut core, "propose_program_change", arguments)
    };
    let day = |text: &str| json!({ "do": "set_day", "weeks": [1], "day": 1, "text": text });
    assert!(change(day("Squat: 3 by 5")).contains("cannot be read"));
    assert_eq!(change(day("\n")), "a day needs an exercise");
    assert!(change(day("Moon Press: 3x5")).contains("Moon Press"));
    assert!(change(day("Barbell Curl: 3x5 80%")).contains("PercentNeedsLift"));
    assert!(
        change(json!({ "do": "set_day", "weeks": [99], "day": 1, "text": "Squat" }))
            .contains("no week 99")
    );
    assert!(change(json!({ "do": "remove_day", "weeks": [1], "day": 9 })).contains("no day 9"));
    assert!(change(json!({ "do": "remove_week" })).contains("which weeks"));
    let swap = json!({ "do": "swap_exercise", "exercise": "Barbell Curl", "with": "Squat" });
    assert!(change(swap).contains("not in these weeks"));

    let nothing = json!({ "program": OWN, "edits": [], "why": "x" });
    assert_eq!(refused(&mut core, "propose_program_change", nothing), "this changes nothing");
    let gone = json!({ "program": GZCLP, "why": "x" });
    assert!(refused(&mut core, "propose_delete_program", gone).contains("comes with the app"));
    let week = json!([{ "days": [{ "name": "A", "text": "Squat: 3x5 80%" }] }]);
    let without = json!({ "name": "A", "weeks": week, "why": "x" });
    assert!(refused(&mut core, "propose_new_program", without).contains("list it under maxes"));
}
