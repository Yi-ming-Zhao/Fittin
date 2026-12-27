//! The exercise library as the app sees it: choosing, the lifter's own exercises, names,
//! equipment and milestone lifts.

mod common;

use common::*;
use fittin_api::Core;
use fittin_api::wire::{
    Change, DoneSet, EquipmentKind, ExerciseCard, ExerciseForm, ExerciseName, ExerciseProblem,
    ExerciseView, Failure, Grip, Laterality, LoadMeaning, Loaded, Measurement, Milestones,
    Movement, Muscle, Pick, Position, Request, Response, Role, Technique, Variation, WeightUnit,
};

fn found(core: &mut Core, request: Request) -> Vec<ExerciseCard> {
    match core.answer(request) {
        Response::Exercises(found) => found,
        other => panic!("{other:?}"),
    }
}

fn search(core: &mut Core, query: &str) -> Vec<ExerciseCard> {
    found(core, Request::Exercises { query: query.into(), equipment: None, muscle: None })
}

fn ids(cards: &[ExerciseCard]) -> Vec<&str> {
    cards.iter().map(|card| card.id.as_str()).collect()
}

fn exercise(core: &mut Core, id: &str) -> ExerciseView {
    match core.answer(Request::Exercise { id: id.into() }) {
        Response::Exercise(view) => view,
        other => panic!("{other:?}"),
    }
}

fn form(name_en: &str) -> ExerciseForm {
    ExerciseForm {
        name_en: name_en.into(),
        name_zh: String::new(),
        movement: Movement::Squat,
        equipment: EquipmentKind::Machine,
        load: LoadMeaning::MachineStack,
        step: kg(7.0),
        primary: vec![Muscle::Quadriceps],
        secondary: vec![Muscle::Glutes],
        laterality: Laterality::Bilateral,
        grip: Grip::Standard,
        position: Position::Standing,
        measurement: Measurement::Repetitions,
        techniques: vec![],
        variation: None,
        tags: vec![],
    }
}

fn save(core: &mut Core, id: &str, form: ExerciseForm, copied_from: Option<&str>) -> Response {
    let copied_from = copied_from.map(str::to_string);
    core.answer(Request::SaveExercise { id: id.into(), form, copied_from })
}

fn saved(core: &mut Core, id: &str, form: ExerciseForm) -> ExerciseView {
    match save(core, id, form, None) {
        Response::Exercise(view) => view,
        other => panic!("{other:?}"),
    }
}

fn name(id: &str, name: &str) -> ExerciseName {
    ExerciseName { id: id.into(), name: name.into() }
}

/// A finished workout of the lifter's own: one set of `reps` at `weight`.
fn lifted(core: &mut Core, id: &str, exercise: ExerciseName, weight: f64, reps: u32) {
    wait(DAY);
    start_workout(core, id, None);
    let changes = vec![
        Change::AddEntry { entry: "x".into(), after: None, exercise },
        Change::AddSet {
            entry: "x".into(),
            set: "s".into(),
            after: None,
            role: Role::Work,
            weight: None,
            reps: None,
        },
        Change::Record {
            set: "s".into(),
            done: DoneSet { weight: Some(kg(weight)), reps, rpe: None },
        },
        Change::Finish,
    ];
    let view = send(core, id, "all", changes);
    assert_eq!(view.ignored, []);
}

fn milestones(core: &mut Core) -> Milestones {
    match core.answer(Request::Milestones) {
        Response::Milestones(milestones) => milestones,
        other => panic!("{other:?}"),
    }
}

fn choose(core: &mut Core, exercises: &[&str]) -> Response {
    let exercises = exercises.iter().map(|id| id.to_string()).collect();
    core.answer(Request::SetMilestones { exercises })
}

fn in_chinese(core: &mut Core) {
    core.answer(Request::SetLanguage { language: "zh".into() });
}

#[test]
fn the_exercises_done_last_come_first_and_the_others_by_name() {
    let mut core = core();
    let all = search(&mut core, "");
    assert_eq!(all.len(), 216);
    let names: Vec<String> = all.iter().map(|card| card.full_name.to_lowercase()).collect();
    assert!(names.windows(2).all(|two| two[0] <= two[1]), "{names:?}");
    assert!(all.iter().all(|card| card.last_at.is_none() && !card.own));

    lifted(&mut core, "w1", name("squat", "Squat"), 100.0, 5);
    // 1.x called the exercise so; it is the one of the library.
    lifted(&mut core, "w2", name("bicep_curls", "Bicep Curls"), 20.0, 10);
    // An exercise nobody knows.
    lifted(&mut core, "w3", name("zercher_carry", "Zercher Carry"), 80.0, 1);
    let at = clock();
    let all = search(&mut core, "");
    assert_eq!(all.len(), 217);
    assert_eq!(ids(&all)[..3], ["zercher_carry", "biceps_curl", "squat"]);
    assert_eq!(all[2].last_at, Some(at - 2.0 * DAY));
    assert_eq!(
        all[0],
        ExerciseCard {
            id: "zercher_carry".into(),
            name: "Zercher Carry".into(),
            full_name: "Zercher Carry".into(),
            equipment: None,
            per_hand: false,
            muscles: vec![],
            measurement: Measurement::Repetitions,
            own: false,
            last_at: Some(at),
        }
    );
    // One that was only looked at was not done.
    start_workout(&mut core, "w4", None);
    let add = Change::AddEntry { entry: "x".into(), after: None, exercise: name("dip", "Dip") };
    send(&mut core, "w4", "all", vec![add, Change::Finish]);
    assert_eq!(search(&mut core, "").iter().filter(|card| card.last_at.is_some()).count(), 3);
}

#[test]
fn a_search_shows_what_is_called_so_and_then_what_was_done_last() {
    let mut core = core();
    lifted(&mut core, "w1", name("front_squat", "Front Squat"), 100.0, 5);
    let squats = search(&mut core, " SQUAT ");
    assert_eq!(ids(&squats)[..2], ["squat", "front_squat"]);
    assert_eq!(ids(&search(&mut core, "carry zercher")), [""; 0]);
    lifted(&mut core, "w2", name("zercher_carry", "Zercher Carry"), 80.0, 1);
    assert_eq!(ids(&search(&mut core, "carry zercher")), ["zercher_carry"]);
    assert_eq!(search(&mut core, "no such thing"), []);
    // In the other language, whatever the language of the app is.
    assert_eq!(search(&mut core, "深蹲")[0].name, "Squat");
    in_chinese(&mut core);
    assert_eq!(search(&mut core, "squat")[0].name, "深蹲");

    // What nobody knows has no muscles and no equipment to filter by.
    let filtered = |equipment, muscle| Request::Exercises { query: "e".into(), equipment, muscle };
    let kettlebells = found(&mut core, filtered(Some(EquipmentKind::Kettlebell), None));
    assert!(!kettlebells.is_empty());
    assert!(kettlebells.iter().all(|card| card.equipment == Some(EquipmentKind::Kettlebell)));
    let triceps = found(&mut core, filtered(None, Some(Muscle::Triceps)));
    assert!(ids(&triceps).contains(&"bench_press"), "also trained: {triceps:?}");
    assert!(!ids(&triceps).contains(&"zercher_carry"));
}

#[test]
fn an_exercise_only_the_program_knows_can_be_chosen_by_its_equipment() {
    let mut core = core();
    let ask = |equipment| Request::Exercises {
        query: "Reverse Fly".into(),
        equipment: Some(equipment),
        muscle: None,
    };
    let fly = |cards: &[ExerciseCard]| cards.iter().any(|card| card.id == "custom:reverse_fly");
    assert!(!fly(&found(&mut core, ask(EquipmentKind::Dumbbell))));
    start_run(&mut core, "r", SHENSHI, Some(100.0));
    let cards = found(&mut core, ask(EquipmentKind::Dumbbell));
    let card = cards.iter().find(|card| card.id == "custom:reverse_fly").unwrap();
    assert_eq!((card.per_hand, card.last_at), (true, None));
    assert!(!fly(&found(&mut core, ask(EquipmentKind::Cable))));
}

#[test]
fn an_exercise_is_shown_with_everything_about_it() {
    let mut core = core();
    let press = exercise(&mut core, "db_seated_press");
    assert_eq!((press.card.id.as_str(), press.card.per_hand), ("seated_dumbbell_press", true));
    assert_eq!(press.card.equipment, Some(EquipmentKind::Dumbbell));
    assert_eq!((press.deleted, press.card.own, press.copied_from), (false, false, None));
    // Short everywhere, in full on its own page and to be copied.
    assert_eq!(press.card.name, "Seated DB Press");
    assert_eq!(press.card.full_name, "Seated Dumbbell Shoulder Press");
    assert_eq!(press.form.name_en, press.card.full_name);
    assert_eq!(press.form.name_zh, "坐姿哑铃推举");
    assert!(press.aliases.contains(&"Dumbbell Shoulder Press".to_string()));
    let overhead = exercise(&mut core, "overhead_press");
    assert_eq!(overhead.card.name, "Overhead Press");
    assert_eq!(overhead.card.full_name, "Standing Barbell Overhead Press");
    // The name it has everywhere is not one of its other names.
    assert!(!overhead.aliases.contains(&"Overhead Press".to_string()));
    assert!(overhead.aliases.contains(&"OHP".to_string()));
    assert_eq!(press.form.position, Position::Seated);
    assert_eq!(press.form.load, LoadMeaning::PerDumbbell);
    let squat = exercise(&mut core, "squat");
    assert_eq!(squat.form.step, kg(2.5));
    assert_eq!(squat.card.muscles, squat.form.primary);
    assert!(squat.form.secondary.contains(&Muscle::Core));
    assert!(squat.aliases.contains(&"Back Squat".to_string()), "{:?}", squat.aliases);
    core.answer(Request::SetUnit { unit: WeightUnit::Lbs });
    assert_eq!(exercise(&mut core, "squat").form.step, lbs(5.0));
    let curl = exercise(&mut core, "preacher_curl");
    assert_eq!(curl.form.variation, Some(Variation::EzBar));

    // A choice is not an exercise.
    for id in ["auxiliary_squat", "nope", ""] {
        let detail = refused(core.answer(Request::Exercise { id: id.into() }));
        assert!(detail.contains("no exercise"), "{detail}");
    }
}

#[test]
fn the_lifter_makes_changes_and_deletes_an_exercise() {
    let mut core = core();
    let id = "user-exercise:1";
    let view =
        saved(&mut core, id, ExerciseForm { tags: vec!["Home Gym".into()], ..form(" Pit Squat ") });
    assert_eq!(view.card.name, "Pit Squat");
    assert!(view.card.own && !view.deleted);
    assert_eq!(view.form, ExerciseForm { tags: vec!["home-gym".into()], ..form("Pit Squat") });
    assert_eq!(search(&mut core, "pit squat")[0].id, id);
    assert_eq!(search(&mut core, "home gym")[0].id, id);
    // Only a name in one language: it is used for both.
    in_chinese(&mut core);
    assert_eq!(exercise(&mut core, id).card.name, "Pit Squat");
    core.answer(Request::SetLanguage { language: "en".into() });

    // It is loaded in its own steps, also by a lifter who trains in pounds.
    lifted(&mut core, "w1", name(id, "Pit Squat"), 63.0, 8);
    core.answer(Request::SetUnit { unit: WeightUnit::Lbs });
    let load = Request::Load { exercise: id.into(), wanted: kg(65.0), pick: Pick::Nearest };
    let loaded = Loaded { weight: Some(kg(63.0)), plates: None };
    assert_eq!(core.answer(load), Response::Loaded(loaded));

    // A new name is shown everywhere, and the old one still finds it.
    let view = saved(&mut core, id, form("Hip Pit Squat"));
    assert_eq!(view.aliases, ["Pit Squat"]);
    assert_eq!(view.card.last_at, Some(clock()));
    assert_eq!(history(&mut core, None, 1)[0].lines[0].name, "Hip Pit Squat");
    assert_eq!(search(&mut core, "pit squat")[0].id, id);
    // Back to the first name: that is no other name any more.
    let view = saved(&mut core, id, form("Pit Squat"));
    assert_eq!(view.aliases, ["Hip Pit Squat"]);

    let delete = || Request::DeleteExercise { id: id.into() };
    let Response::Exercise(gone) = core.answer(delete()) else { panic!() };
    assert!(gone.deleted && !gone.card.own);
    assert!(!ids(&search(&mut core, "pit squat")).contains(&id));
    // The workouts that have it can still be read.
    let entry = &workout(&mut core, "w1").entries[0];
    assert_eq!(
        (entry.exercise.name.as_str(), entry.equipment),
        ("Pit Squat", Some(EquipmentKind::Machine))
    );
    assert_eq!(core.answer(delete()), Response::Exercise(gone));
    let back = saved(&mut core, id, form("Pit Squat"));
    assert!(back.card.own && !back.deleted);

    for wrong in ["squat", "user-exercise:2"] {
        let detail = refused(core.answer(Request::DeleteExercise { id: wrong.into() }));
        assert!(detail.contains("no exercise"), "{detail}");
    }
}

#[test]
fn a_copy_starts_from_the_exercise_it_was_made_of() {
    let mut core = core();
    let bench = exercise(&mut core, "bench_press");
    let id = "user-exercise:slow";
    let copy = ExerciseForm {
        name_en: "Slow Bench".into(),
        techniques: vec![Technique::Tempo],
        ..bench.form.clone()
    };
    let Response::Exercise(view) = save(&mut core, id, copy.clone(), Some("bench_press")) else {
        panic!()
    };
    assert_eq!(view.form, copy);
    assert_eq!(view.copied_from, Some(name("bench_press", "Bench Press")));
    // The bar of the gym, as for the bench press.
    let load = Request::Load { exercise: id.into(), wanted: kg(61.0), pick: Pick::Nearest };
    let Response::Loaded(loaded) = core.answer(load) else { panic!() };
    assert_eq!(loaded.weight, Some(kg(60.0)));
    assert!(loaded.plates.is_some());
    // Where it comes from is only asked once.
    let Response::Exercise(view) = save(&mut core, id, copy, Some("squat")) else { panic!() };
    assert_eq!(view.copied_from, Some(name("bench_press", "Bench Press")));
}

#[test]
fn an_exercise_that_is_not_complete_is_not_saved() {
    let mut core = core();
    let nothing = ExerciseForm {
        step: kg(0.0),
        primary: vec![],
        secondary: vec![Muscle::Core, Muscle::Core],
        techniques: vec![Technique::Tempo, Technique::Tempo],
        tags: vec!["x".repeat(33)],
        ..form("")
    };
    let problems = vec![
        ExerciseProblem::NoName,
        ExerciseProblem::Step,
        ExerciseProblem::NoMuscle,
        ExerciseProblem::MuscleTwice,
        ExerciseProblem::Techniques,
        ExerciseProblem::Tags,
    ];
    let answer = save(&mut core, "user-exercise:1", nothing, None);
    assert_eq!(answer, Response::ExerciseProblems(problems));
    let answer = save(&mut core, "user-exercise:1", form(&"x".repeat(81)), None);
    assert_eq!(answer, Response::ExerciseProblems(vec![ExerciseProblem::Name]));
    assert_eq!(search(&mut core, "").len(), 216);

    // Not a number, and ids that are not the lifter's.
    let answer =
        save(&mut core, "user-exercise:1", ExerciseForm { step: kg(f64::NAN), ..form("A") }, None);
    refused(answer);
    let long = format!("user-exercise:{}", "x".repeat(107));
    for id in ["squat", "user-exercise:", "user-exercise: ", "", long.as_str()] {
        let detail = refused(save(&mut core, id, form("A"), None));
        assert!(detail.contains("not the id"), "{detail}");
    }
    saved(&mut core, &long[..120], form("A"));
}

#[test]
fn an_exercise_is_called_as_the_library_does_unless_its_name_says_more() {
    let mut core = core();
    start_run(&mut core, "r", GZCLP, Some(100.0));
    let bench = day(&mut core, 1);
    // The program says "Bench" and "DB Seated Press".
    let names: Vec<&str> = bench.slots.iter().map(|slot| slot.exercise.name.as_str()).collect();
    assert_eq!(names[0], "Bench Press");
    assert!(names.contains(&"Seated DB Press"), "{names:?}");
    // The ids stay those of the program.
    assert_eq!(bench.slots[0].exercise.id, "bench_press");

    lifted(&mut core, "w1", name("barbell_curl", "My Curl"), 30.0, 10);
    // With an id of the library, its names are saved.
    assert_eq!(workout(&mut core, "w1").entries[0].exercise.name, "Barbell Curl");
    in_chinese(&mut core);
    assert_eq!(workout(&mut core, "w1").entries[0].exercise.name, "杠铃弯举");
    let sevens = day_names(&mut core, SHENSHI);
    assert!(sevens.contains(&"杠铃弯举（21响礼炮）".to_string()), "{sevens:?}");
    assert!(sevens.contains(&"哑铃锤式弯举".to_string()), "{sevens:?}");
}

/// The names of every exercise of a program.
fn day_names(core: &mut Core, program: &str) -> Vec<String> {
    let Response::Program(view) = core.answer(Request::Program { id: program.into() }) else {
        panic!()
    };
    let weeks = view.blocks.into_iter().flat_map(|block| block.weeks);
    let slots = weeks.flat_map(|week| week.days).flat_map(|day| day.slots);
    slots.map(|slot| slot.exercise.name).collect()
}

#[test]
fn every_view_says_what_an_exercise_is_loaded_with() {
    let mut core = core();
    start_run(&mut core, "r", SHENSHI, Some(100.0));
    let Response::Program(program) = core.answer(Request::Program { id: SHENSHI.into() }) else {
        panic!()
    };
    let mut seen = Vec::new();
    for (index, plan) in program.blocks[0].weeks[0].days.iter().enumerate() {
        let planned = day(&mut core, index as u32);
        let id = format!("w{index}");
        let started = start_workout(&mut core, &id, Some(index as u32));
        for ((plan, planned), entry) in plan.slots.iter().zip(planned.slots).zip(started.entries) {
            let of_plan = (plan.equipment, plan.per_hand);
            assert_eq!((planned.equipment, planned.per_hand), of_plan, "{}", plan.exercise.id);
            assert_eq!((entry.equipment, entry.per_hand), of_plan, "{}", plan.exercise.id);
            seen.push((plan.exercise.id.clone(), plan.equipment, plan.per_hand));
        }
        send(&mut core, &id, "away", vec![Change::Discard]);
    }
    let of =
        |id: &str| seen.iter().find(|(known, ..)| known == id).map(|&(_, kind, hand)| (kind, hand));
    assert_eq!(of("squat"), Some((Some(EquipmentKind::Barbell), false)));
    // The program says so; the library does not know it.
    assert_eq!(of("custom:reverse_fly"), Some((Some(EquipmentKind::Dumbbell), true)));
    assert_eq!(of("custom:leg_extension"), Some((Some(EquipmentKind::Machine), false)));
    assert_eq!(of("pull_up"), Some((Some(EquipmentKind::Bodyweight), false)));
}

#[test]
fn a_load_is_made_with_what_the_program_says() {
    let mut core = core();
    let load = |core: &mut Core| {
        let exercise = "custom:reverse_fly".to_string();
        let request = Request::Load { exercise, wanted: kg(11.0), pick: Pick::Heavier };
        let Response::Loaded(loaded) = core.answer(request) else { panic!() };
        loaded.weight.unwrap().value
    };
    // Unknown: small steps. With dumbbells: the next one of the row.
    assert_eq!(load(&mut core), 11.5);
    start_run(&mut core, "r", SHENSHI, Some(100.0));
    assert_eq!(load(&mut core), 12.5);
    // The run is over, but a workout of it is still open.
    let day = (0..5).find(|&at| {
        day(&mut core, at).slots.iter().any(|slot| slot.exercise.id == "custom:reverse_fly")
    });
    start_workout(&mut core, "w", day);
    core.answer(Request::EndRun { run: "r".into() });
    assert_eq!(load(&mut core), 12.5);
    send(&mut core, "w", "away", vec![Change::Discard]);
    assert_eq!(load(&mut core), 11.5);
}

#[test]
fn an_exercise_with_another_id_in_an_older_program_is_the_same_one() {
    let mut core = core();
    // The first program calls it `competition_squat`.
    lifted(&mut core, "w1", name("competition_squat", "Competition Squat"), 100.0, 5);
    lifted(&mut core, "w2", name("squat", "Squat"), 105.0, 5);
    let view = workout(&mut core, "w2");
    let last = &view.entries[0].last_time;
    assert_eq!(last.iter().map(|set| set.weight).collect::<Vec<_>>(), [Some(kg(100.0))]);
    let trends = home(&mut core).trends;
    assert_eq!((trends.len(), trends[0].sessions), (1, 2));
}

#[test]
fn the_lifter_chooses_the_milestone_lifts() {
    let mut core = core();
    let default = milestones(&mut core);
    assert!(!default.chosen);
    assert_eq!(ids(&default.exercises), ["squat", "bench_press", "deadlift"]);
    start_run(&mut core, "r", GZCLP, Some(100.0));
    let of_program = milestones(&mut core);
    assert!(!of_program.chosen);
    assert_eq!(ids(&of_program.exercises), ["squat", "bench_press", "deadlift", "overhead_press"]);

    lifted(&mut core, "w1", name("squat", "Squat"), 100.0, 5);
    lifted(&mut core, "w2", name("barbell_row", "Barbell Row"), 80.0, 5);
    lifted(&mut core, "w3", name("zercher_carry", "Zercher Carry"), 60.0, 5);
    saved(&mut core, "user-exercise:1", form("Belt Squat"));
    lifted(&mut core, "w4", name("user-exercise:1", "Belt Squat"), 90.0, 5);
    let trends = |core: &mut Core| -> Vec<String> {
        home(core).trends.into_iter().map(|trend| trend.exercise.name).collect()
    };
    assert_eq!(trends(&mut core), ["Squat"]);
    // In the lifter's order, each once, by the id of the library.
    let wanted = ["zercher_carry", "barbell_row", "user-exercise:1", "competition_squat", "squat"];
    let Response::Milestones(chosen) = choose(&mut core, &wanted) else { panic!() };
    assert!(chosen.chosen);
    assert_eq!(
        ids(&chosen.exercises),
        ["zercher_carry", "barbell_row", "user-exercise:1", "squat"]
    );
    assert_eq!(chosen.exercises[1].last_at, Some(clock() - 2.0 * DAY));
    assert_eq!(milestones(&mut core), chosen);
    assert_eq!(trends(&mut core), ["Zercher Carry", "Barbell Row", "Belt Squat", "Squat"]);

    // One that is not there changes nothing.
    let detail = refused(choose(&mut core, &["squat", "nope"]));
    assert!(detail.contains("nope"), "{detail}");
    assert_eq!(milestones(&mut core), chosen);
    // A deleted exercise stays a milestone until the lifter takes it away.
    core.answer(Request::DeleteExercise { id: "user-exercise:1".into() });
    assert_eq!(milestones(&mut core).exercises[2].name, "Belt Squat");
    // One that was never done goes with its deletion.
    saved(&mut core, "user-exercise:2", form("Pit Squat"));
    choose(&mut core, &["user-exercise:2", "squat"]);
    assert_eq!(ids(&milestones(&mut core).exercises), ["user-exercise:2", "squat"]);
    core.answer(Request::DeleteExercise { id: "user-exercise:2".into() });
    assert_eq!(ids(&milestones(&mut core).exercises), ["squat"]);
    assert_eq!(choose(&mut core, &[]), Response::Milestones(milestones(&mut core)));
    assert!(!milestones(&mut core).chosen);
    assert_eq!(trends(&mut core), ["Squat"]);
}

#[test]
fn an_entry_needs_an_id_and_a_name() {
    let mut core = core();
    start_workout(&mut core, "w", None);
    for exercise in [name("", "Squat"), name("squat", " ")] {
        let changes = vec![Change::AddEntry { entry: "x".into(), after: None, exercise }];
        let command = Request::Command { workout: "w".into(), id: "c".into(), changes };
        let Response::Failed(Failure::BadRequest { detail }) = core.answer(command) else {
            panic!()
        };
        assert!(detail.contains("an id and a name"), "{detail}");
    }
}
