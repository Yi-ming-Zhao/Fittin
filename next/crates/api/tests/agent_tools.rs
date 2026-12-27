//! What the model reads of the training data, and the changes it proposes: nothing happens
//! until the lifter confirms, and everything that was confirmed can be taken back.

mod common;
#[path = "agent/model.rs"]
mod model;

use common::*;
use fittin_api::wire::{
    AgentChange, AgentProposal, ChangeLabel, ChangeRow, ChangeValue, ChatItem, ChatPhase,
    Difference, DoneSet, MaxKind, ProposalState, Request, Response, Role, Status,
};
use fittin_api::{Core, Weight};
use model::*;
use serde_json::{Value, json};

const MAXES: [(&str, f64); 4] =
    [("squat", 140.0), ("bench", 100.0), ("deadlift", 180.0), ("overhead_press", 60.0)];

/// Two days of the first week of GZCLP are done.
fn trained() -> Core {
    let mut core = core();
    connect(&mut core);
    start_with(&mut core, "r1", GZCLP, &MAXES);
    train(&mut core, "w1", 0);
    train(&mut core, "w2", 1);
    core
}

fn row(label: ChangeLabel, before: Option<ChangeValue>, after: Option<ChangeValue>) -> ChangeRow {
    ChangeRow { label, before, after }
}

fn weight(value: f64) -> Option<ChangeValue> {
    Some(ChangeValue::Weight(kg(value)))
}

fn undo(core: &mut Core, id: &str) -> AgentProposal {
    match core.answer(Request::UndoProposal { id: id.into() }) {
        Response::AgentProposal(proposal) => proposal,
        other => panic!("{other:?}"),
    }
}

/// The working weight of a track, as the model reads it.
fn working(core: &mut Core, track: &str) -> String {
    let (training, _) = read(core, "get_training", json!({}));
    let tracks = training["working_weights"].as_array().unwrap().clone();
    let of = tracks.iter().find(|one| one["track"] == track);
    of.unwrap_or_else(|| panic!("{track}: {tracks:?}"))["weight"].as_str().unwrap().to_string()
}

fn first_track(core: &mut Core) -> String {
    let (training, _) = read(core, "get_training", json!({}));
    training["working_weights"][0]["track"].as_str().unwrap().to_string()
}

// ---- Reading ----

#[test]
fn the_program_that_is_run_is_read_with_its_weights() {
    let mut core = core();
    connect(&mut core);
    let (nothing, _) = read(&mut core, "get_training", json!({}));
    assert_eq!(nothing["program"], Value::Null);

    let mut core = trained();
    let (training, turn) = read(&mut core, "get_training", json!({}));
    assert_eq!(training["program"], "GZCLP 4-Day 12-Week");
    assert_eq!((&training["week"], &training["of_weeks"]), (&json!(1), &json!(13)));
    let days = training["days"].as_array().unwrap();
    let done: Vec<bool> = days.iter().map(|day| day["done"].as_bool().unwrap()).collect();
    assert_eq!(done, [true, true, false, false]);
    assert_eq!((&days[2]["day"], &days[2]["next"]), (&json!(3), &json!(true)));
    assert_eq!(days[3].get("next"), None);
    // The same weight as on the first screen.
    let planned = day(&mut core, 2);
    let first = planned.slots[0].sets.iter().map(weight_for).next_back().unwrap();
    let sets = days[2]["exercises"][0]["sets"].as_str().unwrap();
    assert!(sets.contains(&format!("at {} kg", first.value)), "{sets}");
    let track = days[2]["exercises"][0]["track"].as_str().unwrap();
    let tracks = training["working_weights"].as_array().unwrap();
    assert!(tracks.iter().any(|one| one["track"] == track));
    let squat = &training["maxes"][0];
    assert_eq!(
        (&squat["lift"], &squat["kind"], &squat["weight"]),
        (&json!("squat"), &json!("five-rep max"), &json!("140 kg"))
    );
    assert_eq!(lines(&turn.items)[1], "read: Training \"GZCLP 4-Day 12-Week\" None");
}

#[test]
fn a_program_is_read_a_week_at_a_time() {
    let mut core = trained();
    let (now, turn) = read(&mut core, "get_program", json!({}));
    assert_eq!(
        (&now["week"], &now["current_week"], &now["weeks"]),
        (&json!(1), &json!(1), &json!(13))
    );
    assert_eq!(now["days"].as_array().unwrap().len(), 4);
    let squat = &now["days"][0]["exercises"][0];
    assert_eq!(
        (&squat["exercise"], &squat["sets"]),
        (&json!("Squat"), &json!("wu 1x5 60%w, wu 1x5 70%w, wu 1x5 85%w, 2x5 w, 1x5+ w"))
    );
    let moves = now["how_weights_move"].as_array().unwrap();
    let track = moves.iter().find(|one| one["track"] == squat["track"]).unwrap();
    assert_eq!(track["starts_at"], "85% of the Squat five-rep max");
    let rules = track["stages"][0]["rules"].to_string();
    assert!(rules.contains("add ") && rules.contains("go to stage"), "{rules}");
    assert_eq!(lines(&turn.items)[1], "read: Program \"GZCLP 4-Day 12-Week\" Some(1)");

    let (last, _) = read(&mut core, "get_program", json!({ "program": TSA, "week": 2 }));
    assert_eq!((&last["week"], &last["current_week"]), (&json!(2), &Value::Null));
    assert!(last["days"][0]["exercises"][0]["sets"].as_str().unwrap().contains('x'));
    for wrong in [json!({ "week": 99 }), json!({ "program": "none" })] {
        let (answer, _) = read(&mut core, "get_program", wrong);
        assert!(answer["error"].is_string(), "{answer}");
    }
    let (list, _) = read(&mut core, "list_programs", json!({}));
    let running: Vec<&Value> =
        list["programs"].as_array().unwrap().iter().filter(|it| it["running"] == true).collect();
    assert_eq!((running.len(), &running[0]["id"]), (1, &json!(GZCLP)));
}

#[test]
fn the_history_is_read_newest_first_and_in_pages() {
    let mut core = trained();
    train(&mut core, "w3", 2);
    let (all, turn) = read(&mut core, "get_history", json!({}));
    let ids = |read: &Value| -> Vec<String> {
        let workouts = read["workouts"].as_array().unwrap().iter();
        workouts.map(|one| one["id"].as_str().unwrap().to_string()).collect()
    };
    assert_eq!(ids(&all), ["w3", "w2", "w1"]);
    assert_eq!(all.get("next"), None);
    assert_eq!(lines(&turn.items)[1], "read: History \"\" Some(3)");
    let newest = &all["workouts"][0];
    // Trained three days after the start of the clock; it is the next day in Tokyo.
    assert_eq!(newest["date"], "2025-12-21 Sun");
    let card = &history(&mut core, None, 1)[0];
    assert_eq!(newest["name"], json!(card.title));
    assert_eq!(newest["volume"], json!(format!("{} kg", card.totals.volume.value)));

    let (page, _) = read(&mut core, "get_history", json!({ "limit": 2 }));
    assert_eq!(ids(&page), ["w3", "w2"]);
    let (rest, _) = read(&mut core, "get_history", json!({ "before": page["next"] }));
    assert_eq!(ids(&rest), ["w1"]);
    let (days, _) = read(&mut core, "get_history", json!({ "days": 2 }));
    assert_eq!(ids(&days), ["w3", "w2"], "today and yesterday");

    // One exercise, by any of its names, with only its own sets.
    let (squats, turn) = read(&mut core, "get_history", json!({ "exercise": "back squat" }));
    assert_eq!(
        lines(&turn.items)[1],
        format!("read: History \"Squat\" Some({})", ids(&squats).len())
    );
    let first = squats["workouts"].as_array().unwrap().last().unwrap();
    assert_eq!((&first["id"], first.get("volume")), (&json!("w1"), None));
    let squat = &first["exercises"][0];
    assert_eq!(squat["sets"], "120 kg x 5, 120 kg x 5, 120 kg x 7");
    assert_eq!(squat["best_estimated_1rm"], "148 kg");
    for wrong in [json!({ "before": "soon" }), json!({ "exercise": "flying" })] {
        let (answer, _) = read(&mut core, "get_history", wrong);
        assert!(answer["error"].is_string(), "{answer}");
    }
}

#[test]
fn a_workout_is_read_set_by_set() {
    let mut core = trained();
    let (read_it, turn) = read(&mut core, "get_workout", json!({ "workout": "w1" }));
    assert_eq!(
        (&read_it["status"], &read_it["date"]),
        (&json!("finished"), &json!("2025-12-19 Fri"))
    );
    let sets = read_it["exercises"][0]["sets"].as_array().unwrap();
    let last = sets.last().unwrap();
    assert_eq!((&last["weight"], &last["reps"]), (&json!("120 kg"), &json!(7)));
    assert_eq!(last["planned"], "5+ at 120 kg");
    let known = workout(&mut core, "w1");
    assert_eq!(sets[0]["set"], json!(known.entries[0].sets[0].id));
    assert_eq!(lines(&turn.items)[1], "read: Workout \"Squat Focus\" None");
    let (answer, _) = read(&mut core, "get_workout", json!({ "workout": "w9" }));
    assert!(answer["error"].is_string());
}

#[test]
fn progress_is_the_best_of_each_week() {
    let mut core = trained();
    train(&mut core, "w3", 2);
    train(&mut core, "w4", 3);
    wait(3.0 * DAY);
    train(&mut core, "w5", 0);
    let (squat, turn) = read(&mut core, "get_progress", json!({ "exercise": "squat" }));
    let weeks = squat["by_week"].as_array().unwrap();
    assert_eq!(weeks.len(), 2, "{squat}");
    assert_eq!(
        (&weeks[0]["week_of"], &weeks[0]["best_estimated_1rm"]),
        (&json!("2025-12-15"), &json!("148 kg"))
    );
    assert_eq!(weeks[0]["from"], "120 kg x 7");
    assert_eq!(squat["change_first_to_last_week"], "6 kg");
    let bests = squat["heaviest_ever_for_reps"].as_array().unwrap();
    assert!(bests.iter().any(|best| best["reps"] == 7 && best["weight"] == "125 kg"), "{squat}");
    assert_eq!(lines(&turn.items)[1], "read: Progress \"Squat\" Some(12)");
    let (never, _) = read(&mut core, "get_progress", json!({ "exercise": "snatch" }));
    assert!(never["error"].is_string(), "{never}");
}

#[test]
fn a_chart_is_drawn_from_the_log() {
    let mut core = trained();
    let (one, _) = read(&mut core, "show_chart", json!({ "exercise": "squat" }));
    assert!(one["error"].as_str().unwrap().contains("only one workout"), "{one}");
    train(&mut core, "w3", 2);
    train(&mut core, "w4", 3);
    train(&mut core, "w5", 0);
    let (told, turn) = read(&mut core, "show_chart", json!({ "exercise": "squat", "weeks": 8 }));
    let ChatItem::Chart(chart) = &turn.items[1] else { panic!("{turn:?}") };
    assert_eq!((chart.exercise.name.as_str(), chart.weeks), ("Squat", 8));
    let first = chart.points.first().unwrap();
    assert_eq!((first.value, first.done.weight, first.done.reps), (148.0, Some(kg(120.0)), 7));
    assert_eq!(first.at, START + DAY);
    let last = chart.points.last().unwrap();
    assert_eq!((chart.now, chart.change), (kg(last.value), kg(last.value - first.value)));
    assert!(chart.lines[0] <= 148.0 && *chart.lines.last().unwrap() >= last.value);
    assert_eq!(told["workouts"], json!(chart.points.len()));
    // It is there again when the conversation is opened later.
    let view = chat(&mut core, &turn.chat);
    assert!(view.items.contains(&turn.items[1]));
}

#[test]
fn the_hard_sets_of_each_muscle_are_read() {
    let mut core = trained();
    let (told, turn) = read(&mut core, "get_volume", json!({ "weeks": 2 }));
    let muscles = &told["muscles"];
    let each = muscles["each"].as_array().unwrap();
    let sets = |one: &Value| one["hard_sets_a_week"].as_f64().unwrap();
    assert!(each.windows(2).all(|two| sets(&two[0]) >= sets(&two[1])), "{told}");
    let quadriceps = each.iter().find(|one| one["muscle"] == "quadriceps").unwrap();
    assert!(sets(quadriceps) > 0.0 && quadriceps["most_from"][0] == "Squat", "{told}");
    let named = |muscle: &Value| each.iter().any(|one| one["muscle"] == *muscle);
    let without = muscles["without_a_set"].as_array().unwrap();
    assert!(!without.is_empty() && !without.iter().any(named), "{told}");
    // It is the 20th in Tokyo.
    assert_eq!(
        (&muscles["from"], &muscles["to"]),
        (&json!("2025-12-07"), &json!("2025-12-20")),
        "two weeks to the day"
    );
    let week = &told["weeks_from_monday"][0];
    assert_eq!((&week["from"], &week["not_over_yet"]), (&json!("2025-12-15"), &json!(true)));
    assert!(week["squat"]["hard_sets"].as_u64().unwrap() > 0, "{told}");
    assert_eq!(lines(&turn.items)[1], "read: Volume \"\" Some(2)");
}

#[test]
fn exercises_are_found_with_the_words_of_the_schema() {
    let mut core = trained();
    let ask = json!({ "equipment": "dumbbell", "muscle": "lateral_deltoids", "limit": 3 });
    let (found, turn) = read(&mut core, "find_exercises", ask);
    let list = found["exercises"].as_array().unwrap();
    assert_eq!(list.len(), 3);
    assert!(list.iter().all(|one| one["equipment"] == "dumbbell"), "{found}");
    assert!(found["found"].as_u64().unwrap() > 3);
    assert_eq!(lines(&turn.items)[1], "read: Exercises \"\" Some(3)");
    let (squat, _) = read(&mut core, "find_exercises", json!({ "query": "深蹲", "limit": 1 }));
    assert_eq!(squat["exercises"][0]["last_done"], "2025-12-19");
    let (wrong, _) = read(&mut core, "find_exercises", json!({ "muscle": "ears" }));
    assert!(wrong["error"].is_string());
    let (settings, _) = read(&mut core, "get_settings", json!({}));
    assert_eq!(
        (&settings["unit"], &settings["one_rep_max_formula"]),
        (&json!("kg"), &json!("Epley"))
    );
}

// ---- Proposing ----

#[test]
fn a_working_weight_changes_only_when_the_lifter_confirms() {
    let mut core = trained();
    let track = first_track(&mut core);
    let before = working(&mut core, &track);
    assert_eq!(before, "124 kg");
    let days = |core: &mut Core| (0..4).map(|at| day(core, at)).collect::<Vec<_>>();
    let planned = days(&mut core);
    let arguments = json!({ "track": track, "weight": 115, "why": " RPE 9\n twice. " });
    let proposal = propose(&mut core, "q1", "propose_working_weight", arguments.clone());
    assert_eq!(
        proposal,
        AgentProposal {
            id: proposal.id.clone(),
            at: clock(),
            kind: AgentChange::WorkingWeight,
            subject: "Squat".into(),
            why: "RPE 9 twice.".into(),
            rows: vec![row(ChangeLabel::WorkingWeight, weight(124.0), weight(115.0))],
            effects: vec![],
            state: ProposalState::Waiting,
            decided_at: None,
            can_undo: false,
            copy: None,
        }
    );
    assert_eq!(days(&mut core), planned, "nothing has changed");
    assert_eq!(changes(&mut core), []);
    assert_eq!(chat(&mut core, CHAT).phase, ChatPhase::Waiting);

    let goes_on = decide(&mut core, &proposal.id, true);
    assert_eq!(results(&goes_on), [json!({ "status": "confirmed", "note": "It is done now." })]);
    let done = say(&mut core, &goes_on, "Done.");
    let confirmed = &proposals(&done.items)[0];
    assert_eq!((confirmed.state, confirmed.can_undo), (ProposalState::Confirmed, true));
    assert_eq!(confirmed.decided_at, Some(clock()));
    assert_eq!(changes(&mut core), std::slice::from_ref(confirmed));
    assert_eq!(working(&mut core, &track), "115 kg");
    let (again, _) = read(&mut core, "propose_working_weight", arguments);
    assert_eq!(again, json!({ "error": "this is the working weight already" }));
    // Asked twice, it is done once.
    assert_eq!(decide(&mut core, &proposal.id, true).call, None);

    // Taken back it counts as never made, also after a workout.
    train(&mut core, "w3", 2);
    let undone = undo(&mut core, &proposal.id);
    assert_eq!((undone.state, undone.can_undo), (ProposalState::Undone, false));
    assert_eq!(undone.decided_at, Some(clock()));
    assert_eq!(undo(&mut core, &proposal.id), undone);
    assert_eq!(working(&mut core, &track), "124 kg");
    assert_eq!(changes(&mut core), [undone]);
}

#[test]
fn what_the_lifter_declines_is_not_done() {
    let mut core = trained();
    let track = first_track(&mut core);
    let arguments = json!({ "track": track, "weight": 115, "why": "Tired." });
    let proposal = propose(&mut core, "q1", "propose_working_weight", arguments.clone());
    let declined = decide(&mut core, &proposal.id, false);
    assert_eq!((&declined.phase, &declined.call), (&ChatPhase::Idle, &None));
    assert_eq!(proposals(&declined.items)[0].state, ProposalState::Rejected);
    refused(core.answer(Request::UndoProposal { id: proposal.id }));
    assert_eq!(chat(&mut core, CHAT).phase, ChatPhase::Idle);

    // Writing something else is a no as well, and the model is told.
    let proposal = propose(&mut core, "q2", "propose_working_weight", arguments);
    let next = ask(&mut core, "q3", "Make it 117.5.");
    assert!(call(&next).body.contains("wrote something else instead"));
    let view = chat(&mut core, CHAT);
    assert_eq!(proposals(&view.items)[1].state, ProposalState::Rejected);
    // Too late to confirm it.
    let late = decide(&mut core, &proposal.id, true);
    assert_eq!(late.phase, ChatPhase::Connecting);
    assert_eq!(working(&mut core, &track), "124 kg");
}

#[test]
fn a_change_the_lifter_did_not_see_is_not_made() {
    let mut core = trained();
    let track = first_track(&mut core);
    let arguments = json!({ "track": track, "weight": 115, "why": "Tired." });
    let proposal = propose(&mut core, "q1", "propose_working_weight", arguments);
    // Meanwhile the weight becomes another one.
    let by_hand =
        Request::SetWorking { id: "hand".into(), track: track.clone(), weight: kg(130.0) };
    assert!(matches!(core.answer(by_hand), Response::Home(_)));
    let goes_on = decide(&mut core, &proposal.id, true);
    assert_eq!(results(&goes_on)[0]["status"], "not done");
    assert_eq!(proposals(&goes_on.items)[0].state, ProposalState::Outdated);
    say(&mut core, &goes_on, "Look again.");
    assert_eq!(working(&mut core, &track), "130 kg");
    assert_eq!(changes(&mut core), []);
}

#[test]
fn several_proposals_wait_for_all_answers() {
    let mut core = trained();
    let track = first_track(&mut core);
    let asked = ask(&mut core, "q1", "Lighter squats, and skip Friday.");
    let waits = use_tools(
        &mut core,
        &asked,
        &[
            ("propose_working_weight", json!({ "track": track, "weight": 115, "why": "a" })),
            ("get_settings", json!({})),
            ("propose_skip_day", json!({ "day": 4, "why": "b" })),
        ],
    );
    let found = proposals(&waits.items);
    assert_eq!(found.len(), 2);
    let still = decide(&mut core, &found[1].id, true);
    assert_eq!((&still.phase, &still.call), (&ChatPhase::Waiting, &None));
    let goes_on = decide(&mut core, &found[0].id, false);
    let statuses: Vec<Value> =
        results(&goes_on).iter().filter_map(|one| one.get("status").cloned()).collect();
    assert_eq!(statuses, ["confirmed", "not confirmed"]);
}

#[test]
fn a_max_moves_what_rests_on_it() {
    let mut core = core();
    connect(&mut core);
    start_with(&mut core, "r1", TSA, &[("squat", 180.0), ("bench", 120.0), ("deadlift", 220.0)]);
    let planned = day(&mut core, 0);
    let (training, _) = read(&mut core, "get_training", json!({}));
    let squat = training["maxes"].as_array().unwrap().iter().find(|max| max["weight"] == "180 kg");
    let lift = squat.unwrap()["lift"].clone();
    let proposal =
        propose(&mut core, "q1", "propose_max", json!({ "lift": lift, "weight": 175, "why": "x" }));
    assert_eq!(proposal.kind, AgentChange::Max);
    let ChangeLabel::Max { kind } = proposal.rows[0].label else { panic!() };
    assert!(kind != MaxKind::FiveRepMax);
    assert_eq!(
        (&proposal.rows[0].before, &proposal.rows[0].after),
        (&weight(180.0), &weight(175.0))
    );
    let own =
        |one: &Difference| matches!(one, Difference::Max { name, .. } if *name == proposal.subject);
    assert!(!proposal.effects.iter().any(own), "{:?}", proposal.effects);
    decide(&mut core, &proposal.id, true);
    assert_ne!(day(&mut core, 0), planned);
    undo(&mut core, &proposal.id);
    assert_eq!(day(&mut core, 0), planned);
}

#[test]
fn a_day_is_left_out_and_comes_back() {
    let mut core = trained();
    let skip = |day: u32| json!({ "day": day, "why": "Travelling." });
    let proposal = propose(&mut core, "q1", "propose_skip_day", skip(3));
    let name = run(&mut core).days[2].name.clone();
    let label = ChangeLabel::Day { number: 3, name: name.clone() };
    assert_eq!(proposal.rows, [row(label, None, Some(ChangeValue::LeftOut))]);
    assert_eq!((proposal.subject, proposal.effects), (name, vec![]));
    decide(&mut core, &proposal.id, true);
    assert_eq!(run(&mut core).next_day, Some(3));

    // The last day of the week: the next week begins, and that is said.
    let last = propose(&mut core, "q2", "propose_skip_day", skip(4));
    assert!(
        matches!(&last.effects[..], [Difference::Place { from, to }] if from.week + 1 == to.week)
    );
    decide(&mut core, &last.id, true);
    assert_eq!(run(&mut core).week, 1);
    undo(&mut core, &last.id);
    undo(&mut core, &proposal.id);
    let now = run(&mut core);
    assert_eq!((now.week, now.next_day), (0, Some(2)));
}

#[test]
fn a_set_that_was_logged_wrong_is_corrected_with_what_follows() {
    let mut core = trained();
    let logged = workout(&mut core, "w1");
    let sets = &logged.entries[0].sets;
    let first = sets.iter().find(|set| set.role == Role::Work).unwrap();
    let last = sets.last().unwrap();
    let arguments = json!({
        "workout": "w1",
        "sets": [{ "set": last.id, "reps": 3, "rpe": 9.5 }, { "set": first.id, "not_done": true }],
        "why": "You said the last set was 3 reps.",
    });
    let proposal = propose(&mut core, "q1", "propose_correction", arguments);
    let done = |reps, rpe| ChangeValue::Set {
        done: DoneSet { weight: Some(kg(120.0)), reps, rpe },
        timed: false,
    };
    let set = |number| ChangeLabel::Set { exercise: "Squat".into(), number, warm_up: false };
    assert_eq!(proposal.rows[0], row(set(3), Some(done(7, None)), Some(done(3, Some(9.5)))));
    assert_eq!(proposal.rows[1], row(set(1), Some(done(5, None)), Some(ChangeValue::NotDone)));
    assert_eq!(proposal.subject, logged.title);
    // Missed reps: the program moves differently, as the correction sheet says.
    let changes = vec![
        fittin_api::wire::Change::Record {
            set: last.id.clone(),
            done: DoneSet { weight: Some(kg(120.0)), reps: 3, rpe: Some(9.5) },
        },
        fittin_api::wire::Change::Clear { set: first.id.clone() },
    ];
    let preview = core.answer(Request::Preview { workout: "w1".into(), changes });
    assert_eq!(Response::Preview(proposal.effects.clone()), preview);
    assert!(!proposal.effects.is_empty());

    decide(&mut core, &proposal.id, true);
    let corrected = workout(&mut core, "w1");
    assert_eq!(corrected.entries[0].sets.last().unwrap().done.unwrap().reps, 3);
    undo(&mut core, &proposal.id);
    let back = workout(&mut core, "w1");
    assert_eq!((back.entries, back.effects), (logged.entries, logged.effects));
}

#[test]
fn a_workout_that_was_not_logged_is_added() {
    let mut core = trained();
    let place = run(&mut core);
    let arguments = json!({
        "date": "2025-12-10", "time": "18:30", "minutes": 45, "note": "Hotel gym",
        "exercises": [
            { "exercise": "bench press", "sets": [
                { "weight": 60, "reps": 5, "warm_up": true },
                { "weight": 90, "reps": 5, "rpe": 8 },
            ] },
            { "exercise": "Pull-Up", "sets": [{ "reps": 8 }] },
        ],
        "why": "You forgot to log it.",
    });
    let proposal = propose(&mut core, "q1", "propose_workout", arguments.clone());
    // 18:30 in Tokyo.
    let at = 1_765_359_000_000.0;
    let set = |weight: Option<Weight>, reps, rpe| DoneSet { weight, reps, rpe };
    let exercise = |name: &str| ChangeLabel::Exercise { name: name.into() };
    let bench = vec![set(Some(kg(60.0)), 5, None), set(Some(kg(90.0)), 5, Some(8.0))];
    assert_eq!(
        proposal.rows,
        [
            row(ChangeLabel::Date, None, Some(ChangeValue::Time { at })),
            row(exercise("Bench Press"), None, Some(ChangeValue::Sets { done: bench })),
            row(
                exercise("Pull-Up"),
                None,
                Some(ChangeValue::Sets { done: vec![set(None, 8, None)] })
            ),
            row(ChangeLabel::Note, None, Some(ChangeValue::Text("Hotel gym".into()))),
        ]
    );
    decide(&mut core, &proposal.id, true);
    let added = history(&mut core, None, 10).pop().unwrap();
    assert_eq!((added.started_at, added.totals.duration), (at, Some(45.0 * 60_000.0)));
    assert_eq!(added.totals.sets_done, 2);
    assert_eq!(run(&mut core), place, "no program moves");
    undo(&mut core, &proposal.id);
    assert_eq!(history(&mut core, None, 10).len(), 2);
    assert_eq!(workout(&mut core, &added.id).status, Status::Discarded);

    // How long it took is not made up.
    let mut short = arguments;
    for key in ["minutes", "time", "note"] {
        short.as_object_mut().unwrap().remove(key);
    }
    let proposal = propose(&mut core, "q2", "propose_workout", short);
    assert_eq!(proposal.rows.len(), 3);
    decide(&mut core, &proposal.id, true);
    assert_eq!(history(&mut core, None, 10).pop().unwrap().totals.duration, None);
}

#[test]
fn a_workout_is_deleted_and_brought_back() {
    let mut core = trained();
    let before = run(&mut core);
    let arguments = json!({ "workout": "w2", "why": "It was a test." });
    let proposal = propose(&mut core, "q1", "propose_delete_workout", arguments);
    let card = &history(&mut core, None, 1)[0];
    assert_eq!(proposal.subject, card.title);
    let label = ChangeLabel::Workout { name: card.title.clone() };
    assert_eq!(proposal.rows[0], row(label, Some(ChangeValue::Time { at: card.started_at }), None));
    assert_eq!(proposal.rows.len(), 1 + card.lines.len());
    assert!(proposal.effects.iter().any(|one| matches!(one, Difference::Place { .. })));
    decide(&mut core, &proposal.id, true);
    assert_eq!(history(&mut core, None, 10).len(), 1);
    assert_eq!(run(&mut core).next_day, Some(1));
    undo(&mut core, &proposal.id);
    assert_eq!(run(&mut core), before);
}

#[test]
fn a_preference_is_remembered_when_the_lifter_agrees() {
    let mut core = trained();
    let arguments = json!({ "text": "I train on  Mondays" });
    let proposal = propose(&mut core, "q1", "propose_preference", arguments.clone());
    let text = Some(ChangeValue::Text("I train on Mondays".into()));
    assert_eq!(proposal.rows, [row(ChangeLabel::Preference, None, text)]);
    let kept = |core: &mut Core| agent(core.answer(Request::Agent)).preferences.len();
    assert_eq!(kept(&mut core), 0);
    decide(&mut core, &proposal.id, true);
    assert_eq!(kept(&mut core), 1);
    let (again, _) = read(&mut core, "propose_preference", arguments);
    assert_eq!(again, json!({ "error": "this is remembered already" }));
    undo(&mut core, &proposal.id);
    assert_eq!(kept(&mut core), 0);
}

#[test]
fn a_change_that_cannot_be_is_answered_and_not_shown() {
    let mut core = trained();
    let track = first_track(&mut core);
    let set = workout(&mut core, "w1").entries[0].sets[0].id.clone();
    let day = |date: &str| {
        let sets = json!([{ "reps": 5, "weight": 100 }]);
        json!({ "date": date, "exercises": [{ "exercise": "squat", "sets": sets }], "why": "x" })
    };
    let one = |set: Value| json!({ "workout": "w1", "sets": [set], "why": "x" });
    for (tool, arguments, why) in [
        ("propose_working_weight", json!({ "track": "x", "weight": 100, "why": "x" }), "no track"),
        (
            "propose_working_weight",
            json!({ "track": track, "weight": 0, "why": "x" }),
            "not a work",
        ),
        (
            "propose_working_weight",
            json!({ "track": track, "weight": 1600, "why": "x" }),
            "not a work",
        ),
        (
            "propose_working_weight",
            json!({ "track": track, "weight": 101, "why": "x" }),
            "nearest is",
        ),
        ("propose_max", json!({ "lift": "x", "weight": 100, "why": "x" }), "no max of its own"),
        ("propose_max", json!({ "lift": "squat", "weight": 140, "why": "x" }), "already"),
        ("propose_max", json!({ "lift": "squat", "weight": 0, "why": "x" }), "not a max"),
        ("propose_skip_day", json!({ "day": 0, "why": "x" }), "no day 0"),
        ("propose_skip_day", json!({ "day": 5, "why": "x" }), "no day 5"),
        ("propose_skip_day", json!({ "day": 1, "why": "x" }), "done already"),
        ("propose_correction", one(json!({ "set": "x" })), "no set x"),
        ("propose_correction", one(json!({ "set": set })), "like this already"),
        ("propose_correction", one(json!({ "set": set, "rpe": 11 })), "not an RPE"),
        ("propose_correction", json!({ "workout": "w1", "sets": [], "why": "x" }), "1 to 40"),
        ("propose_correction", json!({ "workout": "w9", "sets": [], "why": "x" }), "no workout"),
        ("propose_workout", day("2099-01-01"), "future"),
        ("propose_workout", day("yesterday"), "not a day"),
        (
            "propose_workout",
            json!({ "date": "2025-12-10", "exercises": [], "why": "x" }),
            "1 to 20",
        ),
        ("propose_delete_workout", json!({ "workout": "w9", "why": "x" }), "no workout"),
        ("propose_preference", json!({ "text": " " }), "1 to 200"),
    ] {
        let (answer, turn) = read(&mut core, tool, arguments);
        let words = answer["error"].as_str().unwrap_or_else(|| panic!("{tool}: {answer}"));
        assert!(words.contains(why), "{tool}: {words}");
        assert_eq!(proposals(&turn.items), []);
        assert!(lines(&turn.items).last().unwrap().ends_with("failed"));
    }
    assert_eq!(changes(&mut core), []);
}

#[test]
fn a_change_can_be_undone_after_its_conversation_is_deleted() {
    let mut core = trained();
    let track = first_track(&mut core);
    let arguments = json!({ "track": track, "weight": 115, "why": "x" });
    let made = propose(&mut core, "q1", "propose_working_weight", arguments.clone());
    decide(&mut core, &made.id, true);
    core.answer(Request::StopAgent { chat: CHAT.into() });
    let waits = json!({ "day": 3, "why": "x" });
    let waits = propose(&mut core, "q2", "propose_skip_day", waits);
    core.answer(Request::DeleteChat { id: CHAT.into() });
    let there = Request::DecideProposal { id: waits.id, confirm: true, offset_minutes: 0 };
    refused(core.answer(there));
    assert_eq!(changes(&mut core).len(), 1);
    undo(&mut core, &made.id);
    assert_eq!(working(&mut core, &track), "124 kg");
}

#[test]
fn as_much_as_the_schema_says_can_be_asked_for_and_no_more() {
    let mut core = trained();
    let track = first_track(&mut core);
    let weighs = |key: &str, of: &str, weight: u32| json!({ key: of, "weight": weight, "why": "" });
    let corrects = |count: usize| {
        let sets: Vec<Value> = (0..count).map(|at| json!({ "set": format!("x{at}") })).collect();
        json!({ "workout": "w1", "sets": sets, "why": "" })
    };
    let logs = |exercises: usize, sets: usize| {
        let one = json!({ "exercise": "squat", "sets": vec![json!({ "reps": 5 }); sets] });
        json!({ "date": "2025-12-10", "exercises": vec![one; exercises], "why": "" })
    };
    let remembers = |length: usize| json!({ "text": "力".repeat(length) });
    for (tool, arguments, expected) in [
        ("propose_working_weight", weighs("track", &track, 1500), Some("the nearest is")),
        ("propose_max", weighs("lift", "squat", 1500), None),
        ("propose_max", weighs("lift", "squat", 1502), Some("not a max")),
        ("propose_correction", corrects(40), Some("no set x0")),
        ("propose_correction", corrects(42), Some("1 to 40 sets")),
        ("propose_workout", logs(20, 1), None),
        ("propose_workout", logs(22, 1), Some("1 to 20 exercises")),
        ("propose_workout", logs(1, 40), None),
        ("propose_workout", logs(1, 42), Some("1 to 40 sets")),
        ("propose_workout", logs(1, 0), Some("1 to 40 sets")),
        ("propose_preference", remembers(200), None),
        ("propose_preference", remembers(202), Some("1 to 200 characters")),
    ] {
        let Some(expected) = expected else {
            propose(&mut core, &format!("{tool}-{}", arguments.to_string().len()), tool, arguments);
            continue;
        };
        let (answer, _) = read(&mut core, tool, arguments);
        let words = answer["error"].as_str().unwrap_or_else(|| panic!("{tool}: {answer}"));
        assert!(words.contains(expected), "{tool}: {words}");
    }
}

#[test]
fn a_workout_of_today_without_a_name_goes_by_its_exercises() {
    let mut core = trained();
    let sets = |count: usize| vec![json!({ "weight": 100, "reps": 5 }); count];
    let exercises = json!([{ "exercise": "squat", "sets": sets(2) },
                           { "exercise": "bench press", "sets": sets(1) }]);
    // It is the 20th in Tokyo.
    let arguments = json!({ "date": "2025-12-20", "exercises": exercises, "why": "" });
    let added = propose(&mut core, "q1", "propose_workout", arguments);
    decide(&mut core, &added.id, true);
    let logged = workout(&mut core, &added.id);
    let sets = logged.entries.iter().flat_map(|entry| &entry.sets);
    let sets: Vec<Value> = sets.map(|set| json!({ "set": set.id, "reps": 4 })).collect();
    let arguments = json!({ "workout": added.id, "sets": sets, "why": "" });
    let corrected = propose(&mut core, "q2", "propose_correction", arguments);
    assert_eq!(corrected.subject, "Squat, Bench Press");
}

#[test]
fn a_program_with_a_hold_and_a_dumbbell_is_changed_in_its_own_terms() {
    let mut core = core();
    connect(&mut core);
    let day =
        json!({ "name": "A", "text": "Squat: 3x5 w\nDumbbell Bench Press: 3x8 w\nPlank: 1x30s" });
    let working = json!([{ "exercise": "Squat", "start": 100, "add": 2.5 },
                         { "exercise": "Dumbbell Bench Press", "start": 20, "add": 2 }]);
    let arguments =
        json!({ "name": "Mine", "weeks": [{ "days": [day] }], "working": working, "why": "" });
    let made = propose(&mut core, "q1", "propose_new_program", arguments);
    decide(&mut core, &made.id, true);
    start_with(&mut core, "r1", &format!("user-program:{}", made.id), &[]);

    // A barbell can weigh this, no dumbbell can.
    let (training, _) = read(&mut core, "get_training", json!({}));
    let track = |at: usize| training["working_weights"][at]["track"].clone();
    let heavy = |at: usize| json!({ "track": track(at), "weight": 102.5, "why": "" });
    let proposal = propose(&mut core, "q2", "propose_working_weight", heavy(0));
    assert_eq!(proposal.rows[0].after, weight(102.5));
    let (answer, _) = read(&mut core, "propose_working_weight", heavy(1));
    assert!(answer["error"].as_str().unwrap().contains("cannot be loaded"), "{answer}");

    let logged = train(&mut core, "w1", 0);
    let held = &logged.entries[2].sets[0].id;
    let sets = json!([{ "set": held, "reps": 20 }]);
    let arguments = json!({ "workout": "w1", "sets": sets, "why": "" });
    let proposal = propose(&mut core, "q3", "propose_correction", arguments);
    let seconds = |reps| {
        Some(ChangeValue::Set {
            done: DoneSet { weight: Some(kg(40.0)), reps, rpe: None },
            timed: true,
        })
    };
    let rows = &proposal.rows[0];
    assert_eq!((&rows.before, &rows.after), (&seconds(30), &seconds(20)));
}
