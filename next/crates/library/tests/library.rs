use fittin_core::{Kind, Weight, WeightUnit};
use fittin_library::{
    Choice, Execution, Exercise, Filter, Fit, Found, Library, LoadMeaning, Loading, Movement,
    Muscle, Muscles, Names, Origin, Technique, Variation, Wrong, built_in, check, choices, key,
    kind_labels,
};

fn exercise(id: &str) -> &'static Exercise {
    built_in().iter().find(|exercise| exercise.id == id).unwrap()
}

/// An exercise of the lifter's own.
fn own(id: &str, en: &str, zh: &str) -> Exercise {
    Exercise {
        id: id.to_string(),
        names: Names { en: en.to_string(), zh: zh.to_string() },
        short: Names::default(),
        aliases: Vec::new(),
        legacy_ids: Vec::new(),
        movement: Movement::HorizontalPress,
        equipment: Kind::Machine,
        load: LoadMeaning::MachineStack,
        step: Weight::kg(7.0).unwrap(),
        muscles: Muscles { primary: vec![Muscle::Chest], ..Muscles::default() },
        execution: Execution::default(),
        tags: Vec::new(),
        family: None,
        competition: false,
        ratio: None,
        copied_from: None,
        origin: Origin::Own,
    }
}

fn found<'a>(library: &'a Library, id: &str, names: &[&str]) -> Option<&'a str> {
    library.find(id, names.iter().copied()).map(Found::id)
}

#[test]
fn an_exercise_is_found_by_the_ids_and_names_older_programs_have_for_it() {
    let library = Library::default();
    let cases = [
        // Its id, an older id, and an id written another way.
        (("squat", vec![]), Some("squat")),
        (("competition_squat", vec![]), Some("squat")),
        (("bicep_curls", vec![]), Some("biceps_curl")),
        (("Bench-Press", vec![]), Some("bench_press")),
        // 1.x made these ids up from the name.
        (("custom:leg_extension", vec!["腿屈伸"]), Some("leg_extension")),
        (
            ("custom:one_arm_dumbbell_row", vec!["单臂哑铃划船（每侧）"]),
            Some("one_arm_dumbbell_row"),
        ),
        (("custom:cable_chest_fly", vec!["绳索夹胸"]), Some("cable_crossover")),
        // The id says it, whatever the name is.
        (("squat", vec!["Bench Press"]), Some("squat")),
        (("something", vec!["nothing", "Hammer  curl"]), Some("hammer_curl")),
        (("custom:nordic", vec!["Nordic"]), None),
        (("", vec![]), None),
    ];
    for ((id, names), expected) in cases {
        assert_eq!(found(&library, id, &names), expected, "{id} {names:?}");
    }
}

#[test]
fn a_choice_is_found_until_the_lifter_names_an_exercise() {
    let library = Library::default();
    let leg: &Choice = &choices()
        [choices().iter().position(|choice| choice.id == "leg_press_or_hack_squat_slot").unwrap()];
    let plain = library.find("leg_press_or_hack_squat", ["Leg Press or Hack Squat"].into_iter());
    assert_eq!(plain, Some(Found::Choice(leg)));
    assert_eq!(plain.unwrap().exercise(), None);
    assert_eq!(plain.unwrap().names().zh, "腿举或哈克深蹲（自选）");
    assert!(plain.unwrap().is_called("leg press or hack squat"));
    let chosen = library.find("leg_press_or_hack_squat", ["Hack Squat", "Squat"].into_iter());
    assert_eq!(chosen.and_then(Found::exercise), Some(exercise("hack_squat")));
}

#[test]
fn the_lifters_own_exercise_goes_before_the_built_in_ones_by_its_id_only() {
    let library = Library::new(vec![own("user-exercise:1", "Leg Press", "")]);
    assert_eq!(found(&library, "user-exercise:1", &["Squat"]), Some("user-exercise:1"));
    assert_eq!(found(&library, "leg_press", &[]), Some("leg_press"));
    assert_eq!(found(&library, "user-exercise:2", &["Leg Press"]), Some("leg_press"));
    assert_eq!(library.own("user-exercise:1").unwrap().names.en, "Leg Press");
    assert_eq!(library.own("leg_press"), None);
}

#[test]
fn a_name_is_the_same_however_it_is_written() {
    assert_eq!(key(" Close-Grip  Bench Press "), "closegripbenchpress");
    assert_eq!(key("中立握／反握"), "中立握反握");
    let bench = Found::Exercise(exercise("close_grip_bench_press"));
    assert!(bench.is_called("close grip bench press") && bench.is_called("窄握卧推"));
    assert!(!bench.is_called("Bench Press"));
    let mut renamed = own("user-exercise:1", "Belt Squat", "");
    renamed.aliases.push("Hip Belt Squat".to_string());
    assert!(Found::Exercise(&renamed).is_called("hip belt squat"));
}

#[test]
fn a_name_in_one_language_is_used_for_both() {
    let both = Names { en: "Squat".to_string(), zh: "深蹲".to_string() };
    assert_eq!((both.in_language("en"), both.in_language("zh")), ("Squat", "深蹲"));
    let english = Names { en: "Squat".to_string(), zh: String::new() };
    assert_eq!((english.in_language("en"), english.in_language("zh")), ("Squat", "Squat"));
    let chinese = Names { en: String::new(), zh: "深蹲".to_string() };
    assert_eq!((chinese.in_language("en"), chinese.in_language("zh")), ("深蹲", "深蹲"));
    assert_eq!(chinese.all().collect::<Vec<_>>(), ["深蹲"]);
}

fn searched<'a>(library: &'a Library, filter: &'a Filter) -> Vec<(Fit, &'a str)> {
    let mut all: Vec<_> = library.search(filter).map(|(fit, one)| (fit, one.id.as_str())).collect();
    all.sort();
    all
}

#[test]
fn a_search_finds_names_in_both_languages_and_then_what_the_exercise_is_about() {
    let library = Library::default();
    let search = |query| {
        let filter = Filter { query, ..Filter::default() };
        searched(&library, &filter)
            .into_iter()
            .map(|(fit, id)| (fit, id.to_string()))
            .collect::<Vec<_>>()
    };
    assert_eq!(search("").len(), 216);
    assert_eq!(search("  - ").len(), 216);
    let squats = search("squat");
    assert_eq!(squats[0], (Fit::Name, "squat".to_string()));
    assert!(squats.contains(&(Fit::PartOfName, "front_squat".to_string())));
    // Words in any order, and written as people write them.
    assert_eq!(search("bench close-grip")[0].1, "close_grip_bench_press");
    // An alias, and Chinese.
    assert_eq!(search("深蹲")[0], (Fit::Name, "squat".to_string()));
    assert_eq!(search("绳索 下压")[0], (Fit::Name, "cable_triceps_pressdown".to_string()));
    let pressdowns = search("下压 三头");
    assert!(pressdowns.contains(&(Fit::PartOfName, "cable_triceps_pressdown".to_string())));
    // What it is about: the muscle, the equipment, how it is done.
    assert!(search("腘绳肌 器械").contains(&(Fit::About, "leg_curl".to_string())));
    assert!(search("hamstrings").contains(&(Fit::About, "romanian_deadlift".to_string())));
    // A word of the name and one that is about it.
    assert!(search("curl ez").contains(&(Fit::About, "preacher_curl".to_string())));
    assert!(search("bench paused").contains(&(Fit::PartOfName, "paused_bench_press".to_string())));
    assert_eq!(search("bench nonsense"), []);
}

#[test]
fn every_word_about_an_exercise_is_searched() {
    let mut one = own("user-exercise:1", "Thing", "");
    one.execution.techniques = vec![Technique::Isometric];
    one.execution.variation = Some(Variation::Landmine);
    one.muscles.secondary = vec![Muscle::TibialisAnterior];
    one.tags = vec!["home-gym".to_string()];
    let library = Library::new(vec![one]);
    for query in [
        "horizontal press",
        "machine stack",
        "bilateral",
        "standard grip",
        "standing",
        "repetitions",
        "isometric",
        "landmine",
        "chest",
        "tibialis",
        "home gym",
        "站姿 地雷架",
    ] {
        let query = format!("thing {query}");
        let filter = Filter { query: &query, ..Filter::default() };
        assert_eq!(searched(&library, &filter), [(Fit::About, "user-exercise:1")], "{query}");
    }
}

#[test]
fn a_filter_keeps_what_has_the_equipment_and_the_muscle() {
    let library = Library::new(vec![own("user-exercise:1", "Pec Deck 7", "")]);
    let filter =
        Filter { equipment: Some(Kind::Machine), muscle: Some(Muscle::Chest), ..Filter::default() };
    let ids: Vec<&str> = searched(&library, &filter).into_iter().map(|(_, id)| id).collect();
    assert!(ids.contains(&"user-exercise:1") && ids.contains(&"smith_bench_press"));
    assert!(!ids.contains(&"bench_press") && !ids.contains(&"leg_press"));
    // A muscle that is trained too, not first of all.
    let filter = Filter { muscle: Some(Muscle::Triceps), query: "bench press", equipment: None };
    assert!(searched(&library, &filter).contains(&(Fit::Name, "bench_press")));
}

#[test]
fn a_deleted_exercise_is_found_by_its_id_and_not_by_a_search() {
    let mut gone = own("user-exercise:1", "Belt Squat", "");
    gone.origin = Origin::Deleted;
    let library = Library::new(vec![gone]);
    let filter = Filter { query: "belt squat", ..Filter::default() };
    assert!(!searched(&library, &filter).iter().any(|(_, id)| *id == "user-exercise:1"));
    assert_eq!(found(&library, "user-exercise:1", &[]), Some("user-exercise:1"));
}

#[test]
fn an_exercise_is_loaded_as_the_program_says_and_then_as_the_library_does() {
    let kg = |step: f64| Weight::kg(step);
    let of = |planned, id: &str| Loading::of(planned, Some(exercise(id)), WeightUnit::Kg);
    let loading =
        |kind, per_hand, special, step| Loading { kind: Some(kind), per_hand, special, step };
    assert_eq!(of(None, "squat"), loading(Kind::Barbell, false, false, kg(2.5)));
    assert_eq!(of(None, "trap_bar_deadlift"), loading(Kind::Barbell, false, true, kg(2.5)));
    assert_eq!(of(None, "dumbbell_bench_press"), loading(Kind::Dumbbell, true, false, kg(0.5)));
    assert_eq!(of(None, "goblet_squat"), loading(Kind::Dumbbell, false, false, kg(0.5)));
    assert_eq!(of(None, "leg_press"), loading(Kind::Machine, false, false, kg(5.0)));
    assert_eq!(of(None, "pull_up"), loading(Kind::Bodyweight, false, false, None));
    assert_eq!(of(None, "weighted_pull_up"), loading(Kind::Bodyweight, false, false, kg(0.5)));
    assert_eq!(of(None, "band_pull_apart"), loading(Kind::Band, false, false, None));
    assert_eq!(of(None, "biceps_curl"), loading(Kind::Mixed, false, false, kg(0.5)));
    // The program says the same thing: the special bar stays.
    let preacher = of(Some(Kind::Barbell), "preacher_curl");
    assert_eq!(preacher, loading(Kind::Barbell, false, true, kg(2.5)));
    // The program says another thing: a curl with dumbbells.
    let curl = of(Some(Kind::Dumbbell), "biceps_curl");
    assert_eq!(curl, loading(Kind::Dumbbell, true, false, kg(0.5)));
    let press = of(Some(Kind::Machine), "bench_press");
    assert_eq!(press, loading(Kind::Machine, false, false, kg(2.5)));
}

#[test]
fn a_band_around_the_bar_does_not_make_it_a_special_bar() {
    let mut banded = own("user-exercise:1", "Banded Bench", "");
    banded.equipment = Kind::Barbell;
    banded.load = LoadMeaning::TotalExternal;
    banded.execution.variation = Some(Variation::ResistanceBand);
    assert!(!Loading::of(None, Some(&banded), WeightUnit::Kg).special);
}

#[test]
fn what_nobody_knows_moves_in_small_steps() {
    let of = |planned, unit| Loading::of(planned, None, unit);
    let unknown = of(None, WeightUnit::Kg);
    let steps = Loading { kind: None, per_hand: false, special: false, step: Weight::kg(0.5) };
    assert_eq!(unknown, steps);
    assert_eq!(of(None, WeightUnit::Lbs).step, Weight::lbs(2.5));
    let dumbbell = of(Some(Kind::Dumbbell), WeightUnit::Kg);
    assert!(dumbbell.per_hand && dumbbell.kind == Some(Kind::Dumbbell));
    let machine = of(Some(Kind::Machine), WeightUnit::Lbs);
    assert!(!machine.per_hand && machine.step == Weight::lbs(2.5));
    assert_eq!(of(Some(Kind::Band), WeightUnit::Kg).step, None);
}

#[test]
fn a_usual_step_is_the_usual_one_in_pounds_and_the_lifters_own_stays() {
    let pounds = |id: &str| exercise(id).step_in(WeightUnit::Lbs);
    assert_eq!(Some(pounds("squat")), Weight::lbs(5.0));
    assert_eq!(Some(pounds("leg_press")), Weight::lbs(10.0));
    assert_eq!(Some(pounds("face_pull")), Weight::lbs(2.5));
    assert_eq!(Some(exercise("squat").step_in(WeightUnit::Kg)), Weight::kg(2.5));
    assert_eq!(Some(exercise("leg_press").step_in(WeightUnit::Kg)), Weight::kg(5.0));
    // Programs add 2.5 kg at a time, and 12.5 is no number of single kilograms.
    assert_eq!(Some(exercise("face_pull").step_in(WeightUnit::Kg)), Weight::kg(0.5));
    let own = own("user-exercise:1", "Stack", "");
    assert_eq!(Some(own.step_in(WeightUnit::Lbs)), Weight::kg(7.0));
}

#[test]
fn an_exercise_of_the_lifter_is_tidied_and_checked() {
    let mut one = own("user-exercise:1", " Belt Squat ", "  ");
    one.tags = ["Home Gym", "heavy", "home-gym", " "].map(str::to_string).to_vec();
    let kept = check(one.clone()).unwrap();
    assert_eq!((kept.names.en.as_str(), kept.names.zh.as_str()), ("Belt Squat", ""));
    assert_eq!(kept.tags, ["heavy", "home-gym"]);

    let wrong = |change: fn(&mut Exercise)| {
        let mut one = one.clone();
        change(&mut one);
        check(one).err().unwrap_or_default()
    };
    assert_eq!(wrong(|_| {}), []);
    assert_eq!(wrong(|one| one.names.en = "  ".to_string()), [Wrong::NoName]);
    assert_eq!(wrong(|one| one.names.en = "x".repeat(81)), [Wrong::Name]);
    assert_eq!(wrong(|one| one.names.en = "x".repeat(80)), []);
    assert_eq!(wrong(|one| one.names.zh = "a\nb".to_string()), [Wrong::Name]);
    assert_eq!(wrong(|one| one.step = Weight::kg(0.0).unwrap()), [Wrong::Step]);
    assert_eq!(wrong(|one| one.step = Weight::kg(25.5).unwrap()), [Wrong::Step]);
    assert_eq!(wrong(|one| one.step = Weight::lbs(25.0).unwrap()), []);
    assert_eq!(wrong(|one| one.muscles.primary.clear()), [Wrong::NoMuscle]);
    let twice = wrong(|one| one.muscles.secondary = vec![Muscle::Chest]);
    assert_eq!(twice, [Wrong::MuscleTwice]);
    let techniques = wrong(|one| one.execution.techniques = Technique::ALL[..7].to_vec());
    assert_eq!(techniques, [Wrong::Techniques]);
    assert_eq!(wrong(|one| one.execution.techniques = Technique::ALL[..6].to_vec()), []);
    let paused = wrong(|one| one.execution.techniques = vec![Technique::Paused; 2]);
    assert_eq!(paused, [Wrong::Techniques]);
    assert_eq!(wrong(|one| one.tags = vec!["x".repeat(33)]), [Wrong::Tags]);
    assert_eq!(wrong(|one| one.tags = vec!["x".repeat(32)]), []);
    assert_eq!(wrong(|one| one.tags = (0..21).map(|n| n.to_string()).collect()), [Wrong::Tags]);
    assert_eq!(wrong(|one| one.tags = (0..20).map(|n| n.to_string()).collect()), []);
    let all = wrong(|one| {
        one.names.en.clear();
        one.muscles.primary.clear();
    });
    assert_eq!(all, [Wrong::NoName, Wrong::NoMuscle]);
}

#[test]
fn an_exercise_is_stored_and_read_back() {
    let mut one = own("user-exercise:1", "Belt Squat", "腰带深蹲");
    one.aliases = vec!["Hip Belt Squat".to_string()];
    one.execution.variation = Some(Variation::Landmine);
    one.copied_from = Some("squat".to_string());
    let text = serde_json::to_string(&one).unwrap();
    assert_eq!(serde_json::from_str::<Exercise>(&text).unwrap(), one);
    // What a first version wrote stays readable when fields are added.
    let least = r#"{"id":"user-exercise:1","names":{"en":"Belt Squat"},"movement":"squat",
        "equipment":"machine","load":"totalExternal","step":{"value":2.5,"unit":"kg"},
        "muscles":{"primary":["quadriceps"]}}"#;
    let least: Exercise = serde_json::from_str(least).unwrap();
    assert_eq!(least.step, Weight::kg(2.5).unwrap());
    assert_eq!((least.origin, least.execution), (Origin::Own, Execution::default()));
}

#[test]
fn a_library_gives_back_all_the_exercises_of_the_lifter() {
    let gone = Exercise { origin: Origin::Deleted, ..own("user-exercise:2", "Sled", "") };
    let mine = vec![own("user-exercise:1", "Belt Squat", "腰带深蹲"), gone];
    assert_eq!(Library::new(mine.clone()).all_own(), mine);
}

#[test]
fn every_kind_of_equipment_has_a_name_in_both_languages() {
    assert_eq!(kind_labels(Kind::Barbell), ["barbell", "杠铃"]);
    assert_eq!(kind_labels(Kind::Mixed), ["mixed", "混合"]);
}
