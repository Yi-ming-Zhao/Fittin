//! What the model reads of the log and the program, word for word where it matters.

mod common;
#[path = "agent/model.rs"]
mod model;

use common::*;
use fittin_api::Core;
use fittin_api::wire::{Change, ChatPhase, Request, Response, Role};
use fittin_plan::program::{AtEnd, Text};
use model::*;
use serde_json::{Value, json};

fn ready() -> Core {
    let mut core = core();
    connect(&mut core);
    core
}

/// The lifter agrees to a proposal.
fn agree(core: &mut Core, id: &str, tool: &str, arguments: Value) -> String {
    let proposal = propose(core, id, tool, arguments);
    decide(core, &proposal.id, true);
    proposal.id
}

/// A workout of one exercise on a day, with sets of a weight and reps.
fn log(core: &mut Core, date: &str, sets: &[(f64, u32)]) {
    let sets: Vec<Value> =
        sets.iter().map(|(weight, reps)| json!({ "weight": weight, "reps": reps })).collect();
    let exercises = json!([{ "exercise": "squat", "sets": sets }]);
    let arguments = json!({ "date": date, "exercises": exercises, "why": "Forgotten." });
    agree(core, date, "propose_workout", arguments);
}

fn progress(core: &mut Core, weeks: u32) -> Value {
    read(core, "get_progress", json!({ "exercise": "squat", "weeks": weeks })).0
}

#[test]
fn the_week_of_the_program_and_its_notes_are_read() {
    let slow = |sets| {
        let mut slot = slot("squat", "Squat", "squat", sets, vec![]);
        slot.note = Text::plain("Slowly down.");
        slot
    };
    let days =
        || vec![vec![slow("3x5 80%"), slot("bench_press", "Bench Press", "bench", "3x5", vec![])]];
    let blocks = vec![block("One", vec![days(), days()], &[]), block("Two", vec![days()], &[])];
    let dir = TempDir::new("agent-reads");
    let program = program("mine", blocks, AtEnd::Repeat);
    let mut core = core_with(&dir, &program, &[("squat", 140.0), ("bench", 100.0)]);
    connect(&mut core);
    let mut weeks = Vec::new();
    for id in ["w1", "w2", "w3"] {
        let (now, _) = read(&mut core, "get_program", json!({}));
        weeks.push(now["current_week"].clone());
        assert_eq!(now["week"], now["current_week"]);
        let slots = &now["days"][0]["exercises"];
        assert_eq!((&slots[0]["note"], slots[1].get("note")), (&json!("Slowly down."), None));
        skip(&mut core, id, 0);
    }
    assert_eq!(weeks, [1, 2, 3]);
}

#[test]
fn a_track_tells_its_stage_when_it_has_several() {
    let stages = |core: &mut Core| -> Vec<Value> {
        let (training, _) = read(core, "get_training", json!({}));
        let tracks = training["working_weights"].as_array().unwrap().iter();
        tracks.map(|track| track.get("stage").cloned().unwrap_or_default()).collect()
    };
    let mut core = ready();
    start_with(&mut core, "r1", GZCLP, &[("squat", 140.0), ("bench", 100.0)]);
    let (program, _) = read(&mut core, "get_program", json!({}));
    let first = &program["how_weights_move"][0]["stages"];
    assert!(first.as_array().unwrap().len() > 1);
    assert_eq!(stages(&mut core)[0], first[0]["stage"]);

    let day = json!({ "name": "A", "text": "Squat: 3x5 w" });
    let working = json!([{ "exercise": "Squat", "start": 100, "add": 2.5 }]);
    let arguments = json!({ "name": "One", "weeks": [{ "days": [day] }], "working": working,
                            "why": "x" });
    let id = agree(&mut core, "q1", "propose_new_program", arguments);
    start_with(&mut core, "r2", &format!("user-program:{id}"), &[]);
    assert_eq!(stages(&mut core), [Value::Null]);
}

#[test]
fn notes_and_the_length_are_read_where_there_are_some() {
    let mut core = ready();
    start_with(&mut core, "r1", GZCLP, &[("squat", 140.0), ("bench", 100.0)]);
    let view = start_workout(&mut core, "w1", Some(0));
    let squat = &view.entries[0];
    let last = squat.sets.last().unwrap().id.clone();
    let mut changes = as_planned(&view);
    changes.extend([
        Change::NoteWorkout { text: "Slept badly".into() },
        Change::NoteEntry { entry: squat.id.clone(), text: "New shoes".into() },
        Change::NoteSet { set: last, text: "Slow".into() },
    ]);
    send(&mut core, "w1", "done", changes);
    wait(HOUR);
    send(&mut core, "w1", "finish", vec![Change::Finish]);
    train(&mut core, "w2", 1);

    let (all, _) = read(&mut core, "get_history", json!({}));
    let (plain, noted) = (&all["workouts"][0], &all["workouts"][1]);
    assert_eq!((&noted["note"], &noted["minutes"]), (&json!("Slept badly"), &json!(60.0)));
    assert_eq!(noted["exercises"][0]["note"], "New shoes");
    assert_eq!((plain.get("note"), plain["exercises"][0].get("note")), (None, None));

    let (one, _) = read(&mut core, "get_workout", json!({ "workout": "w1" }));
    assert_eq!((&one["name"], &one["note"]), (&json!(view.title), &json!("Slept badly")));
    let squat = &one["exercises"][0];
    let sets = squat["sets"].as_array().unwrap();
    assert_eq!(
        (&squat["note"], &sets[sets.len() - 1]["note"]),
        (&json!("New shoes"), &json!("Slow"))
    );
    assert_eq!((sets[0].get("note"), one["exercises"][1].get("note")), (None, None));
    let warm: Vec<bool> = sets.iter().map(|set| set.get("warm_up").is_some()).collect();
    let planned: Vec<bool> =
        view.entries[0].sets.iter().map(|set| set.role == Role::Warmup).collect();
    assert!(planned.contains(&true) && planned.contains(&false));
    assert_eq!(warm, planned);
    let (other, _) = read(&mut core, "get_workout", json!({ "workout": "w2" }));
    assert_eq!(other.get("note"), None);
}

#[test]
fn a_set_that_is_held_is_read_in_seconds() {
    let mut core = ready();
    let day = json!({ "name": "A", "text": "Plank: 1x30s\nSquat: 1x5" });
    let arguments = json!({ "name": "Core", "weeks": [{ "days": [day] }], "why": "x" });
    let id = agree(&mut core, "q1", "propose_new_program", arguments);
    start_with(&mut core, "r1", &format!("user-program:{id}"), &[]);
    train(&mut core, "w1", 0);
    let (workout, _) = read(&mut core, "get_workout", json!({ "workout": "w1" }));
    let set = |at: usize| workout["exercises"][at]["sets"].as_array().unwrap().last().unwrap();
    assert_eq!((&set(0)["seconds"], set(0).get("reps")), (&json!(30), None), "{workout}");
    assert_eq!((&set(1)["reps"], set(1).get("seconds")), (&json!(5), None));
}

#[test]
fn progress_goes_back_whole_weeks_to_the_day() {
    let mut core = ready();
    log(&mut core, "2025-12-10", &[(100.0, 5)]);
    // Today is the 18th: 14 days are the 10th to the 23rd.
    wait(5.0 * DAY);
    let one = progress(&mut core, 2);
    assert_eq!(one["by_week"].as_array().unwrap().len(), 1);
    assert_eq!(one.get("change_first_to_last_week"), None, "one week is no change");
    wait(DAY);
    let none = progress(&mut core, 2);
    assert_eq!(none["by_week"], json!([]));
    assert_eq!(none["heaviest_ever_for_reps"][0]["on"], "2025-12-10");
}

#[test]
fn a_week_is_told_by_its_best_set_and_a_weight_by_its_first_day() {
    let mut core = ready();
    // The best first, a lighter day, and the same estimate again from another set.
    log(&mut core, "2025-12-08", &[(120.0, 5)]);
    log(&mut core, "2025-12-09", &[(100.0, 5)]);
    log(&mut core, "2025-12-10", &[(105.0, 10)]);
    // The next week it goes up, and a weight of the week before comes back.
    log(&mut core, "2025-12-15", &[(110.0, 5)]);
    log(&mut core, "2025-12-16", &[(120.0, 5)]);
    let read = progress(&mut core, 4);
    let week = |of: &str, workouts: u32| {
        json!({ "week_of": of, "best_estimated_1rm": "140 kg", "from": "120 kg x 5",
                "workouts": workouts })
    };
    assert_eq!(read["by_week"], json!([week("2025-12-08", 3), week("2025-12-15", 2)]));
    assert_eq!(
        read["heaviest_ever_for_reps"],
        json!([{ "reps": 5, "weight": "120 kg", "on": "2025-12-08" },
               { "reps": 10, "weight": "105 kg", "on": "2025-12-10" }])
    );
}

#[test]
fn an_exercise_is_known_by_its_id_and_only_by_a_name_that_fits_one() {
    let mut core = ready();
    let (found, _) = read(&mut core, "find_exercises", json!({ "query": "curl", "limit": 40 }));
    let cards = found["exercises"].as_array().unwrap();
    assert!(cards.iter().all(|card| !card["trains"].as_array().unwrap().is_empty()), "{found}");
    // Each of them, by the id that was just read.
    for card in cards {
        let ask = json!({ "exercise": card["id"] });
        let (never, _) = read(&mut core, "get_progress", ask);
        let error = never["error"].as_str().unwrap().to_string();
        assert!(error.contains("was never done"), "{card}: {error}");
    }
    let (which, _) = read(&mut core, "get_progress", json!({ "exercise": "curl" }));
    assert!(which["error"].as_str().unwrap().contains("can be: "), "{which}");
}

#[test]
fn the_conversation_is_read_as_it_is_written() {
    let mut core = ready();
    let asked = ask(&mut core, "q1", "How is my squat?");
    piece(&mut core, &call(&asked), event(&json!({ "content": "It goes" }), None));
    let view = chat(&mut core, CHAT);
    assert_eq!(view.phase, ChatPhase::Writing);
    assert_eq!(lines(&view.items), ["lifter: How is my squat?", "model: It goes (Open)"]);
    // A page of before is what is stored, whatever goes on now.
    let before = core.answer(Request::Chat { id: CHAT.into(), before: Some(1) });
    let Response::Chat(before) = before else { panic!("{before:?}") };
    assert_eq!(lines(&before.items), ["lifter: How is my squat?"]);
}
