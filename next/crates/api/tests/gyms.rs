//! Gyms: what is there, which one is used, and that every weight is made of its plates.

mod common;

use common::*;
use fittin_api::Core;
use fittin_api::wire::{
    BarForm, Change, Converted, ExerciseName, GymForm, GymProblem, GymSample, GymView, Loaded,
    Pick, PlateCount, PlatePairs, Request, Response, Target, Weight, WeightRow, WeightUnit, Why,
};
use fittin_core::{Gym, How, Item, Steps};
use fittin_store::Store;

fn views(response: Response) -> Vec<GymView> {
    match response {
        Response::Gyms(gyms) => gyms,
        other => panic!("{other:?}"),
    }
}

fn gyms(core: &mut Core) -> Vec<GymView> {
    views(core.answer(Request::Gyms))
}

fn save(core: &mut Core, id: &str, form: GymForm) -> Vec<GymView> {
    views(core.answer(Request::SaveGym { id: id.into(), form }))
}

fn take(core: &mut Core, id: &str) -> Vec<GymView> {
    views(core.answer(Request::UseGym { id: id.into() }))
}

fn names(gyms: &[GymView]) -> Vec<(&str, &str, bool, bool)> {
    gyms.iter()
        .map(|gym| (gym.id.as_str(), gym.form.name.as_str(), gym.active, gym.saved))
        .collect()
}

fn row(first: f64, last: f64, step: f64) -> WeightRow {
    WeightRow { first: kg(first), last: kg(last), step: kg(step) }
}

fn bar(id: &str, name: &str, weight: Weight) -> BarForm {
    BarForm { id: id.into(), name: name.into(), weight, collar_each: None, exercises: vec![] }
}

/// A small gym: a 20 kg bar and pairs of 20, 10 and 5 kg, so the smallest step is 10 kg.
fn garage() -> GymForm {
    GymForm {
        name: "Garage".into(),
        collar_each: kg(0.0),
        bars: vec![bar("bar", "Bar", kg(20.0))],
        main_bar: Some("bar".into()),
        plates: [20.0, 10.0, 5.0].map(|size| PlatePairs { plate: kg(size), pairs: 2 }).to_vec(),
        dumbbells: vec![row(10.0, 30.0, 5.0)],
        kettlebells: vec![],
    }
}

fn load(core: &mut Core, exercise: &str, wanted: Weight) -> Weight {
    let request = Request::Load { exercise: exercise.into(), wanted, pick: Pick::Nearest };
    match core.answer(request) {
        Response::Loaded(Loaded { weight: Some(weight), .. }) => weight,
        other => panic!("{other:?}"),
    }
}

#[test]
fn before_anything_is_saved_there_is_the_usual_gym_of_the_unit() {
    let mut core = core();
    let found = gyms(&mut core);
    assert_eq!(names(&found), [("gym:kg", "My gym", true, false)]);
    let form = &found[0].form;
    assert_eq!((form.collar_each, form.main_bar.as_deref()), (kg(0.0), Some("bar")));
    assert_eq!(form.bars, [bar("bar", "Bar", kg(20.0))]);
    assert_eq!(form.plates[0], PlatePairs { plate: kg(25.0), pairs: 10 });
    assert_eq!(form.plates.len(), 7);
    assert_eq!(form.dumbbells, [row(1.0, 10.0, 1.0), row(12.5, 100.0, 2.5)]);
    assert_eq!(form.kettlebells, []);
    core.answer(Request::SetLanguage { language: "zh".into() });
    core.answer(Request::SetUnit { unit: WeightUnit::Lbs });
    let found = gyms(&mut core);
    assert_eq!(names(&found), [("gym:lb", "我的健身房", true, false)]);
    assert_eq!(found[0].form.bars[0].weight, lbs(45.0));
}

#[test]
fn a_gym_is_saved_used_and_every_weight_is_made_of_its_plates() {
    let mut core = core();
    assert_eq!(load(&mut core, "squat", kg(101.0)), kg(100.0));
    assert_eq!(load(&mut core, "squat", kg(102.0)), kg(102.5));
    // The gym the lifter is in stays it when a new one is saved.
    let found = save(&mut core, "gym:1", garage());
    let both = [("gym:kg", "My gym", true, false), ("gym:1", "Garage", false, true)];
    assert_eq!(names(&found), both);
    assert_eq!(found[1].form, garage());
    assert_eq!(load(&mut core, "squat", kg(102.0)), kg(102.5));

    let found = take(&mut core, "gym:1");
    assert_eq!(names(&found), [("gym:1", "Garage", true, true)]);
    assert_eq!(load(&mut core, "squat", kg(102.0)), kg(100.0));
    assert_eq!(load(&mut core, "db_seated_press", kg(12.4)), kg(10.0));
    assert_eq!(load(&mut core, "db_seated_press", kg(80.0)), kg(30.0));
    // Plates are kept heaviest first, and a size there is none of is not kept.
    let mut form = garage();
    form.plates.reverse();
    form.plates.push(PlatePairs { plate: lbs(45.0), pairs: 1 });
    form.plates.push(PlatePairs { plate: kg(2.5), pairs: 0 });
    let found = save(&mut core, "gym:1", form);
    let sizes: Vec<Weight> = found[0].form.plates.iter().map(|stock| stock.plate).collect();
    assert_eq!(sizes, [lbs(45.0), kg(20.0), kg(10.0), kg(5.0)]);
    save(&mut core, "gym:1", garage());
    // Two pairs of each are all there is.
    assert_eq!(load(&mut core, "squat", kg(300.0)), kg(160.0));
    start_run(&mut core, "r", GZCLP, Some(100.0));
    for sets in targets(&day(&mut core, 0)) {
        for target in sets {
            if let Target::Load(load) = target
                && let Some(plates) = &load.plates
            {
                assert_eq!(load.weight.value % 10.0, 0.0, "{load:?}");
                assert_eq!(plates.bar, kg(20.0));
            }
        }
    }
    refused(core.answer(Request::UseGym { id: "gym:2".into() }));
    refused(core.answer(Request::UseGym { id: "gym:lb".into() }));
}

#[test]
fn the_usual_gym_keeps_its_id_when_it_is_changed() {
    let mut core = core();
    let mut form = gyms(&mut core)[0].form.clone();
    form.name = " Iron House ".into();
    form.bars[0].weight = kg(15.0);
    let found = save(&mut core, "gym:kg", form);
    assert_eq!(names(&found), [("gym:kg", "Iron House", true, true)]);
    assert_eq!(load(&mut core, "squat", kg(5.0)), kg(15.0));
    // Deleted, it is the usual one again.
    let found = views(core.answer(Request::DeleteGym { id: "gym:kg".into() }));
    assert_eq!(names(&found), [("gym:kg", "My gym", true, false)]);
    assert_eq!(load(&mut core, "squat", kg(5.0)), kg(20.0));
    refused(core.answer(Request::DeleteGym { id: "gym:kg".into() }));
}

#[test]
fn the_active_gym_is_first_and_the_others_go_by_name() {
    let mut core = core();
    for (id, name) in [("gym:3", "beach"), ("gym:1", "Club"), ("gym:2", "Attic")] {
        save(&mut core, id, GymForm { name: name.into(), ..garage() });
    }
    let listed = |found: Vec<GymView>| -> Vec<String> {
        found.into_iter().map(|gym| gym.form.name).collect()
    };
    assert_eq!(listed(gyms(&mut core)), ["My gym", "Attic", "beach", "Club"]);
    assert_eq!(listed(take(&mut core, "gym:1")), ["Club", "Attic", "beach"]);
    // The gym in use is deleted: back to the usual one.
    let left = views(core.answer(Request::DeleteGym { id: "gym:1".into() }));
    assert_eq!(listed(left), ["My gym", "Attic", "beach"]);
}

#[test]
fn a_bar_can_be_for_some_lifts_and_a_lift_goes_with_the_first_that_names_it() {
    let mut core = core();
    let name = |id: &str| ExerciseName { id: id.into(), name: String::new() };
    let mut heavy = bar("bar:2", "Squat bar", kg(25.0));
    heavy.exercises = vec![name("squat")];
    let mut third = bar("bar:1", "Third", kg(10.0));
    third.exercises = vec![name("squat"), name("deadlift")];
    let form = GymForm { bars: vec![heavy, third, bar("bar", "Bar", kg(20.0))], ..garage() };
    save(&mut core, "gym:1", form);
    let found = take(&mut core, "gym:1");
    assert_eq!(load(&mut core, "squat", kg(1.0)), kg(25.0));
    // A program may call it by the name 1.x had.
    assert_eq!(load(&mut core, "competition_squat", kg(1.0)), kg(25.0));
    assert_eq!(load(&mut core, "deadlift", kg(1.0)), kg(10.0));
    assert_eq!(load(&mut core, "bench_press", kg(1.0)), kg(20.0));
    // The main bar is first; the lifts have their names.
    let bars = &found[0].form.bars;
    let ids: Vec<&str> = bars.iter().map(|bar| bar.id.as_str()).collect();
    assert_eq!(ids, ["bar", "bar:1", "bar:2"]);
    let lifts = |at: usize| bars[at].exercises.clone();
    assert_eq!(lifts(1), [ExerciseName { id: "deadlift".into(), name: "Deadlift".into() }]);
    assert_eq!(lifts(2), [ExerciseName { id: "squat".into(), name: "Squat".into() }]);
    // A lift that is taken off its bar goes with the main one again.
    let mut form = found[0].form.clone();
    form.bars[2].exercises.clear();
    save(&mut core, "gym:1", form);
    assert_eq!(load(&mut core, "squat", kg(1.0)), kg(20.0));
}

#[test]
fn a_gym_without_a_bar_or_dumbbells_goes_by_the_step_of_the_exercise() {
    let mut core = core();
    let form = GymForm { bars: vec![], main_bar: None, dumbbells: vec![], ..garage() };
    save(&mut core, "gym:1", form);
    take(&mut core, "gym:1");
    let request = Request::Load { exercise: "squat".into(), wanted: kg(1.0), pick: Pick::Heavier };
    let Response::Loaded(loaded) = core.answer(request) else { panic!() };
    assert_eq!(loaded.plates, None);
    assert!(loaded.weight.unwrap().value < 20.0, "{loaded:?}");
    assert_eq!(load(&mut core, "db_seated_press", kg(61.0)).value.fract() % 0.5, 0.0);
}

#[test]
fn what_is_wrong_with_a_gym_is_said_and_nothing_is_saved() {
    let mut core = core();
    let mut problems =
        |form: GymForm| match core.answer(Request::SaveGym { id: "gym:1".into(), form }) {
            Response::GymProblems(problems) => problems,
            other => panic!("{other:?}"),
        };
    use GymProblem::*;
    assert_eq!(problems(GymForm { name: "  ".into(), ..garage() }), [Name]);
    let nameless = GymForm { bars: vec![bar("bar", " ", kg(20.0))], ..garage() };
    assert_eq!(problems(nameless), [BarName]);
    let pairs = |sizes: &[f64]| -> Vec<PlatePairs> {
        sizes.iter().map(|&size| PlatePairs { plate: kg(size), pairs: 2 }).collect()
    };
    assert_eq!(problems(GymForm { plates: pairs(&[20.0, 20.0]), ..garage() }), [Plates]);
    assert_eq!(problems(GymForm { plates: pairs(&[20.0, 0.0]), ..garage() }), [Plates]);
    let stacks = vec![PlatePairs { plate: kg(20.0), pairs: 61 }];
    assert_eq!(problems(GymForm { plates: stacks, ..garage() }), [TooMany]);
    let down = vec![row(20.0, 10.0, 1.0)];
    assert_eq!(problems(GymForm { dumbbells: down.clone(), ..garage() }), [Dumbbells]);
    assert_eq!(problems(GymForm { kettlebells: down.clone(), ..garage() }), [Kettlebells]);
    let many = vec![row(0.5, 500.0, 0.5)];
    assert_eq!(problems(GymForm { dumbbells: many, ..garage() }), [TooMany]);
    let both = GymForm { name: String::new(), dumbbells: down, ..garage() };
    assert_eq!(problems(both), [Name, Dumbbells]);
    let bars = |count: usize| -> Vec<BarForm> {
        (0..count).map(|at| bar(&format!("bar:{at}"), "Bar", kg(20.0))).collect()
    };
    let racks = |count| GymForm { bars: bars(count), main_bar: None, ..garage() };
    assert_eq!(problems(racks(21)), [TooMany]);
    assert_eq!(save(&mut core, "gym:1", racks(20)).len(), 2);
    core.answer(Request::DeleteGym { id: "gym:1".into() });

    // Mistakes of the app.
    let twice = GymForm {
        bars: vec![bar("bar", "One", kg(20.0)), bar("bar", "Two", kg(20.0))],
        ..garage()
    };
    let taken = GymForm { bars: vec![bar("dumbbells", "One", kg(20.0))], ..garage() };
    let nowhere = GymForm { main_bar: Some("bar:9".into()), ..garage() };
    for form in [twice, taken, nowhere] {
        refused(core.answer(Request::SaveGym { id: "gym:1".into(), form }));
    }
    for id in ["", "gym:", "gym: ", "bar:1", &format!("gym:{}", "x".repeat(61))] {
        refused(core.answer(Request::SaveGym { id: id.into(), form: garage() }));
    }
    assert_eq!(names(&gyms(&mut core)), [("gym:kg", "My gym", true, false)]);
}

#[test]
fn changing_the_unit_moves_to_a_gym_of_that_unit_and_a_gym_can_be_of_the_other() {
    let mut core = core();
    save(&mut core, "gym:1", garage());
    take(&mut core, "gym:1");
    core.answer(Request::SetUnit { unit: WeightUnit::Kg });
    assert_eq!(gyms(&mut core)[0].id, "gym:1", "it is of this unit already");
    core.answer(Request::SetUnit { unit: WeightUnit::Lbs });
    let found = gyms(&mut core);
    let both = [("gym:lb", "My gym", true, false), ("gym:1", "Garage", false, true)];
    assert_eq!(names(&found), both);
    assert_eq!(load(&mut core, "squat", lbs(226.0)), lbs(225.0));
    // A lifter who counts in pounds trains in the garage today.
    take(&mut core, "gym:1");
    assert_eq!(load(&mut core, "squat", lbs(225.0)), kg(100.0));
    // Back to kilograms: the saved gym of that unit, not the usual one.
    core.answer(Request::SetUnit { unit: WeightUnit::Kg });
    core.answer(Request::SetUnit { unit: WeightUnit::Lbs });
    let found = views(core.answer(Request::Gyms));
    assert_eq!(found[0].id, "gym:lb");
    core.answer(Request::SetUnit { unit: WeightUnit::Kg });
    assert_eq!(gyms(&mut core)[0].id, "gym:1");
}

#[test]
fn the_usual_gym_never_has_the_name_of_a_saved_one() {
    let mut core = core();
    save(&mut core, "gym:1", GymForm { name: "My gym".into(), ..garage() });
    let found = gyms(&mut core);
    assert_eq!(found[0].form.name, "My gym (kg)");
    core.answer(Request::SetUnit { unit: WeightUnit::Lbs });
    assert_eq!(gyms(&mut core)[0].form.name, "My gym (lb)");
}

#[test]
fn an_open_workout_goes_on_with_the_plates_of_the_new_gym_and_one_undo_takes_it_back() {
    let mut core = core();
    save(&mut core, "gym:1", garage());
    start_run(&mut core, "r", GZCLP, Some(105.0));
    let before = start_workout(&mut core, "w", Some(0));
    let first = before.entries[0].sets[0].clone();
    let aim = |view: &fittin_api::wire::WorkoutView, set: usize| {
        let set = &view.entries[0].sets[set];
        (set.aim_weight, set.aim_reps)
    };
    // 90 kg for the squat, and one set is done.
    let done = as_planned(&before)[0].clone();
    send(&mut core, "w", "c1", vec![done]);
    let before = workout(&mut core, "w");
    let heavy = aim(&before, 1).0.unwrap();
    assert!(heavy.value % 10.0 != 0.0, "{heavy:?} can be loaded in the garage");

    take(&mut core, "gym:1");
    let after = workout(&mut core, "w");
    assert_eq!(aim(&after, 0), aim(&before, 0), "a set that is done stays");
    let here = aim(&after, 1).0.unwrap();
    assert_eq!(here.value % 10.0, 0.0);
    assert!((here.value - heavy.value).abs() <= 5.0, "{here:?} for {heavy:?}");
    // The reasons are of the gym it was started in, so they are still known.
    let why = |view: &fittin_api::wire::WorkoutView| match &view.entries[0].sets[1].planned {
        Some(planned) => match &planned.target {
            Target::Load(load) => load.why.clone(),
            other => panic!("{other:?}"),
        },
        None => panic!("not planned"),
    };
    assert_eq!(why(&after), why(&before));
    assert_ne!(why(&after), Why::Fixed);
    assert_eq!(after.entries[0].sets[0].id, first.id);

    let undo = after.undo.clone().unwrap();
    let back = send(&mut core, "w", "c2", vec![fittin_api::wire::Change::Undo { command: undo }]);
    assert_eq!(aim(&back, 1), aim(&before, 1));
    // The same gym again changes nothing.
    take(&mut core, "gym:1");
    take(&mut core, "gym:1");
    assert_eq!(aim(&workout(&mut core, "w"), 1).0, Some(here));
}

#[test]
fn a_finished_workout_is_explained_with_the_gym_it_was_done_in() {
    let mut core = core();
    start_run(&mut core, "r", GZCLP, Some(105.0));
    train(&mut core, "w", 0);
    let before = workout(&mut core, "w");
    save(&mut core, "gym:1", garage());
    take(&mut core, "gym:1");
    assert_eq!(workout(&mut core, "w"), before, "the usual gym, which nobody saved");
    wait(DAY);
    train(&mut core, "w2", 1);
    let before = workout(&mut core, "w2");
    core.answer(Request::DeleteGym { id: "gym:1".into() });
    assert_eq!(workout(&mut core, "w2"), before, "a gym that was deleted");
}

fn sample(
    core: &mut Core,
    form: GymForm,
    bar: Option<&str>,
    wanted: Weight,
    pick: Pick,
) -> GymSample {
    let bar = bar.map(str::to_string);
    match core.answer(Request::GymSample { form, bar, wanted, pick }) {
        Response::GymSample(sample) => sample,
        other => panic!("{other:?}"),
    }
}

#[test]
fn a_sample_shows_what_a_gym_makes_of_a_weight_before_it_is_saved() {
    let mut core = core();
    let found = sample(&mut core, garage(), None, kg(142.5), Pick::Nearest);
    assert_eq!((found.weight, found.step, found.heaviest), (kg(140.0), Some(kg(10.0)), kg(160.0)));
    let plates = found.plates.unwrap();
    let side = [(20.0, 2), (10.0, 2)].map(|(size, count)| PlateCount { plate: kg(size), count });
    assert_eq!((plates.bar, plates.per_side), (kg(20.0), side.to_vec()));
    let up = sample(&mut core, garage(), None, kg(140.0), Pick::Heavier);
    assert_eq!(up.weight, kg(150.0));
    let down = sample(&mut core, garage(), None, kg(140.0), Pick::Lighter);
    assert_eq!(down.weight, kg(130.0));
    // It stays at both ends.
    let top = sample(&mut core, garage(), None, kg(160.0), Pick::Heavier);
    assert_eq!((top.weight, top.step), (kg(160.0), None));
    let empty = sample(&mut core, garage(), None, kg(20.0), Pick::Lighter);
    assert_eq!((empty.weight, empty.step), (kg(20.0), Some(kg(10.0))));

    let mut form = garage();
    form.collar_each = kg(2.5);
    form.bars.push(BarForm { collar_each: Some(kg(0.0)), ..bar("bar:2", "Women's bar", kg(15.0)) });
    let main = sample(&mut core, form.clone(), None, kg(100.0), Pick::Nearest);
    assert_eq!(main.weight, kg(95.0), "with 2.5 kg collars");
    let second = sample(&mut core, form.clone(), Some("bar:2"), kg(100.0), Pick::Nearest);
    assert_eq!(second.weight, kg(95.0), "15 kg and no collars");
    let lone = second.plates.unwrap();
    assert_eq!((lone.bar, lone.collar_each), (kg(15.0), kg(0.0)));
    let bar = Some("bar:3".to_string());
    let request = Request::GymSample { form, bar, wanted: kg(1.0), pick: Pick::Nearest };
    refused(core.answer(request));

    let none = GymForm { bars: vec![], main_bar: None, ..garage() };
    let found = sample(&mut core, none, None, lbs(100.0), Pick::Nearest);
    assert_eq!((found.weight, found.plates, found.step), (kg(45.359), None, None));
    let wrong = GymForm { name: String::new(), ..garage() };
    let request =
        Request::GymSample { form: wrong, bar: None, wanted: kg(1.0), pick: Pick::Nearest };
    assert_eq!(core.answer(request), Response::GymProblems(vec![GymProblem::Name]));
    assert_eq!(gyms(&mut core).len(), 1);
}

#[test]
fn a_weight_in_the_other_unit_and_what_a_usual_bar_makes_of_it() {
    let mut core = core();
    let mut convert = |weight, to| -> Converted {
        match core.answer(Request::Convert { weight, to }) {
            Response::Converted(converted) => converted,
            other => panic!("{other:?}"),
        }
    };
    let pounds = convert(kg(100.0), WeightUnit::Lbs);
    assert_eq!((pounds.weight, pounds.loaded, pounds.back), (lbs(220.5), lbs(220.0), kg(99.8)));
    assert_eq!(pounds.plates.bar, lbs(45.0));
    let kilos = convert(lbs(315.0), WeightUnit::Kg);
    assert_eq!((kilos.weight, kilos.loaded, kilos.back), (kg(142.9), kg(142.5), lbs(314.2)));
    assert_eq!(convert(kg(60.0), WeightUnit::Kg).weight, kg(60.0));
    refused(core.answer(Request::Convert { weight: kg(-1.0), to: WeightUnit::Lbs }));
}

#[test]
fn a_setup_belongs_to_an_exercise_in_a_gym() {
    let mut core = core();
    start_with(&mut core, "r", GZCLP, &[("squat", 100.0)]);
    start_workout(&mut core, "w", Some(0));
    let setups = |response: Response| match response {
        Response::Workout(view) => {
            view.entries.iter().map(|entry| entry.setup.clone()).collect::<Vec<_>>()
        }
        other => panic!("{other:?}"),
    };
    let ask = |entry: &str, text: &str| Request::SaveSetup {
        workout: "w".into(),
        entry: entry.into(),
        text: text.into(),
    };
    let see = |id: &str| Request::Workout { id: id.into() };

    // The usual gym is saved with it, and stays the one in use.
    assert_eq!(setups(core.answer(ask("e1", " Rack 14 ")))[..2], ["Rack 14", ""]);
    let here = gyms(&mut core);
    assert_eq!((here.len(), here[0].active, here[0].saved), (1, true, true));
    // It outlives a change of the plates, and is there in the next workout.
    let GymView { id, form, .. } = here[0].clone();
    save(&mut core, &id, form);
    assert_eq!(setups(core.answer(see("w")))[0], "Rack 14");

    // Another gym has other racks.
    save(&mut core, "gym:garage", garage());
    take(&mut core, "gym:garage");
    assert_eq!(setups(core.answer(see("w")))[0], "");
    assert_eq!(setups(core.answer(ask("e1", "Safeties 6")))[0], "Safeties 6");
    take(&mut core, &id);
    assert_eq!(setups(core.answer(see("w")))[0], "Rack 14");

    assert_eq!(setups(core.answer(ask("e1", " ")))[0], "");
    refused(core.answer(ask("e1", &"x".repeat(81))));
    refused(core.answer(ask("e99", "Seat 4")));
    send(&mut core, "w", "end", vec![Change::Finish]);
    refused(core.answer(ask("e1", "Seat 4")));
}

#[test]
fn more_plates_than_the_sleeve_holds_are_said() {
    let mut core = core();
    let form = GymForm { plates: vec![PlatePairs { plate: kg(20.0), pairs: 30 }], ..garage() };
    let mut over = |wanted: f64| {
        let request = Request::GymSample {
            form: form.clone(),
            bar: None,
            wanted: kg(wanted),
            pick: Pick::Nearest,
        };
        match core.answer(request) {
            Response::GymSample(GymSample { plates: Some(plates), .. }) => plates.over_sleeve,
            other => panic!("{other:?}"),
        }
    };
    // 20 and 21 plates of 20 mm on 415 mm.
    assert_eq!((over(820.0), over(860.0)), (false, true));
}

#[test]
fn the_id_of_a_gym_has_at_most_64_characters() {
    let mut core = core();
    let id = |length: usize| format!("gym:{}", "g".repeat(length - 4));
    let long = Request::SaveGym { id: id(65), form: garage() };
    assert!(refused(core.answer(long)).contains("not the id of a gym"));
    assert!(save(&mut core, &id(64), garage()).iter().any(|gym| gym.id == id(64)));
}

#[test]
fn what_the_form_does_not_show_stays_when_a_gym_is_saved() {
    let dir = TempDir::new("gym-rest");
    let path = dir.file("fittin.db");
    set_clock(START);
    let mut core = Core::open(&path, clock).unwrap();
    save(&mut core, "gym:garage", GymForm { kettlebells: vec![row(8.0, 32.0, 8.0)], ..garage() });
    drop(core);

    // A leg press in steps of 20 kg, as another version of the app may have saved it.
    let mut store = Store::open(&path).unwrap();
    let mut doc = store.gyms().unwrap()[0].gym.doc().clone();
    let how = How::Steps { step: Steps::new(fittin_core::Weight::kg(20.0).unwrap()).unwrap() };
    doc.items.insert("press".into(), Item { name: "Press".into(), how });
    doc.exercises.insert("leg_press".into(), Some("press".into()));
    store.save_gym("gym:garage", &Gym::new(doc).unwrap(), 1).unwrap();
    drop(store);

    let mut core = Core::open(&path, clock).unwrap();
    take(&mut core, "gym:garage");
    assert_eq!(load(&mut core, "leg_press", kg(111.0)), kg(120.0));
    let form = GymForm { dumbbells: vec![], kettlebells: vec![], ..garage() };
    let saved = save(&mut core, "gym:garage", form);
    assert_eq!(load(&mut core, "leg_press", kg(111.0)), kg(120.0));
    // What the form shows is as the form says: gone.
    assert_eq!((&saved[0].form.dumbbells, &saved[0].form.kettlebells), (&vec![], &vec![]));
}
