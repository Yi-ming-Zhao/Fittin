//! A gym: shared plates, several bars, dumbbells and stacks, and which one each exercise
//! is loaded with.

use std::collections::BTreeMap;

use fittin_core::gym::{MAX_EXERCISES, MAX_ID, MAX_ITEMS, MAX_NAME, STANDARD_BAR};
use fittin_core::{
    Equipment, Gym, GymDoc, GymError, How, Item, Kind, Listed, Loads, Mass, Pick, PlateStock, Rack,
    RackError, Sides, Steps, Weight, WeightUnit,
};

fn kg(value: f64) -> Weight {
    Weight::kg(value).unwrap()
}

fn lb(value: f64) -> Weight {
    Weight::lbs(value).unwrap()
}

fn plates(list: &[(Weight, u32)]) -> Vec<PlateStock> {
    list.iter().map(|&(plate, pairs)| PlateStock { plate, pairs }).collect()
}

fn bar(name: &str, base: Weight, collar_each: Option<Weight>, sides: Sides) -> Item {
    Item { name: name.to_string(), how: How::Plates { base, collar_each, sides } }
}

fn item(name: &str, how: How) -> Item {
    Item { name: name.to_string(), how }
}

fn ids<T: Clone>(list: &[(&str, T)]) -> BTreeMap<String, T> {
    list.iter().map(|(id, value)| (id.to_string(), value.clone())).collect()
}

/// A powerlifter's gym: three bars that share the plates, a dip belt, dumbbells, a cable
/// stack in pounds and machines in 5 kg steps.
fn powerlifting() -> GymDoc {
    let dumbbells = Listed::range(kg(2.5), kg(50.0), kg(2.5)).unwrap();
    let stack = Listed::range(lb(10.0), lb(200.0), lb(10.0)).unwrap();
    GymDoc {
        name: "Iron Temple".to_string(),
        plates: plates(&[
            (kg(1.25), 1),
            (kg(25.0), 8),
            (kg(2.5), 1),
            (kg(20.0), 1),
            (kg(15.0), 1),
            (kg(10.0), 1),
            (kg(5.0), 1),
        ]),
        collar_each: kg(2.5),
        items: ids(&[
            ("power-bar", bar("Power bar", kg(20.0), None, Sides::Both)),
            ("deadlift-bar", bar("Deadlift bar", kg(20.0), None, Sides::Both)),
            ("safety-bar", bar("Safety squat bar", kg(30.0), Some(kg(0.5)), Sides::Both)),
            ("dip-belt", bar("Dip belt", kg(0.0), Some(kg(0.0)), Sides::One)),
            ("dumbbells", item("Dumbbells", How::Listed { weights: dumbbells })),
            ("cable", item("Cable stack", How::Listed { weights: stack })),
            ("machine", item("Machines", How::Steps { step: Steps::new(kg(5.0)).unwrap() })),
        ]),
        kinds: BTreeMap::from([
            (Kind::Barbell, "power-bar".to_string()),
            (Kind::Dumbbell, "dumbbells".to_string()),
            (Kind::Cable, "cable".to_string()),
            (Kind::Machine, "machine".to_string()),
        ]),
        exercises: ids(&[
            ("deadlift", Some("deadlift-bar".to_string())),
            ("ssb-squat", Some("safety-bar".to_string())),
            ("weighted-dip", Some("dip-belt".to_string())),
            ("face-pull", None),
        ]),
        setups: ids(&[("deadlift", "Rack 14".to_string())]),
    }
}

fn rack_of(gym: &Gym, id: &str) -> Rack {
    match gym.item(id) {
        Some(Equipment::Plates(rack)) => rack.clone(),
        other => panic!("{id} is {other:?}"),
    }
}

#[test]
fn every_item_is_ready_to_round_loads() {
    let gym = Gym::new(powerlifting()).unwrap();
    assert_eq!(gym.name(), "Iron Temple");
    assert_eq!(gym.doc(), &powerlifting());
    // The plates are owned once: every bar has all of them, heaviest first.
    let shared = rack_of(&gym, "power-bar").plates().to_vec();
    assert_eq!(shared.len(), 7);
    assert_eq!(shared[0], PlateStock { plate: kg(25.0), pairs: 8 });
    assert_eq!(shared[6], PlateStock { plate: kg(1.25), pairs: 1 });
    for id in ["power-bar", "deadlift-bar", "safety-bar", "dip-belt"] {
        assert_eq!(rack_of(&gym, id).plates(), shared, "{id}");
    }
    // The gym's collars, unless the item has its own.
    let power = rack_of(&gym, "power-bar");
    assert_eq!((power.bar(), power.collar_each(), power.sides()), (kg(20.0), kg(2.5), Sides::Both));
    assert_eq!(power.empty(), kg(25.0).mass());
    let safety = rack_of(&gym, "safety-bar");
    assert_eq!((safety.bar(), safety.collar_each()), (kg(30.0), kg(0.5)));
    assert_eq!(safety.nearest(kg(101.0).mass()).total, kg(101.0).mass());
    let belt = rack_of(&gym, "dip-belt");
    assert_eq!((belt.empty(), belt.sides()), (Mass::ZERO, Sides::One));
    // Three 25s: with one place an odd number of plates is fine.
    assert_eq!(belt.nearest(kg(75.0).mass()).per_side, [(kg(25.0), 3)]);
    assert_eq!(power.nearest(kg(75.0).mass()).total, kg(75.0).mass());
    assert_ne!(power.nearest(kg(75.0).mass()).per_side, [(kg(25.0), 3)]);
    // The two bars of 20 kg load the same.
    let deadlift = rack_of(&gym, "deadlift-bar");
    for step in 0..200 {
        let wanted = kg(2.0 * f64::from(step)).mass();
        assert_eq!(deadlift.nearest(wanted), power.nearest(wanted));
    }
    // Dumbbells, the stack and the machines.
    let near = |id: &str, wanted: Weight| gym.item(id).unwrap().nearest(wanted.mass()).weight();
    assert_eq!(near("dumbbells", kg(23.0)), kg(22.5));
    assert_eq!(near("cable", kg(30.0)), lb(70.0));
    assert_eq!(near("machine", kg(83.0)), kg(85.0));
    assert!(matches!(gym.item("dumbbells"), Some(Equipment::Listed(_))));
    assert!(matches!(gym.item("machine"), Some(Equipment::Steps(_))));
    assert!(gym.item("nothing").is_none());
}

#[test]
fn the_lifters_choice_for_an_exercise_wins_then_the_item_for_its_kind() {
    let gym = Gym::new(powerlifting()).unwrap();
    let barbell = Some(Kind::Barbell);
    // A barbell exercise with nothing chosen: the item for barbells.
    assert_eq!(gym.item_for("squat", barbell), Some("power-bar"));
    assert_eq!(gym.item_for("bench", barbell), Some("power-bar"));
    // The exercise's own choice wins, with or without a kind.
    assert_eq!(gym.item_for("deadlift", barbell), Some("deadlift-bar"));
    assert_eq!(gym.item_for("deadlift", None), Some("deadlift-bar"));
    assert_eq!(gym.item_for("ssb-squat", Some(Kind::Machine)), Some("safety-bar"));
    // `null`: not rounded, even though cables have an item.
    assert_eq!(gym.item_for("face-pull", Some(Kind::Cable)), None);
    assert_eq!(gym.item_for("lat-pulldown", Some(Kind::Cable)), Some("cable"));
    // Nothing chosen and no kind, or a kind without an item: not rounded.
    assert_eq!(gym.item_for("unknown", None), None);
    assert_eq!(gym.item_for("plank", Some(Kind::Bodyweight)), None);
    assert_eq!(gym.item_for("swing", Some(Kind::Kettlebell)), None);
    assert_eq!(gym.item_for("curl", Some(Kind::Dumbbell)), Some("dumbbells"));

    // The equipment is that of the item.
    let equipment = |exercise, kind| gym.equipment_for(exercise, kind);
    assert_eq!(equipment("deadlift", barbell), gym.item("deadlift-bar"));
    assert_eq!(equipment("squat", barbell), gym.item("power-bar"));
    assert_eq!(equipment("weighted-dip", None), gym.item("dip-belt"));
    assert_eq!(equipment("curl", Some(Kind::Dumbbell)), gym.item("dumbbells"));
    assert_eq!(equipment("face-pull", Some(Kind::Cable)), None);
    assert_eq!(equipment("plank", Some(Kind::Bodyweight)), None);
    assert_eq!(equipment("unknown", None), None);
    let dip = equipment("weighted-dip", None).unwrap();
    assert_eq!(dip.load(kg(10.0).mass(), Pick::Heavier).unwrap().weight(), kg(11.25));
}

#[test]
fn a_standard_gym_loads_like_the_standard_rack() {
    for (unit, rack, top) in [
        (WeightUnit::Kg, Rack::standard_kg(), kg(700.0)),
        (WeightUnit::Lbs, Rack::standard_lb(), lb(1500.0)),
    ] {
        let gym = Gym::standard("Home", unit).unwrap();
        assert_eq!(gym.name(), "Home");
        assert_eq!(gym.item_for("squat", Some(Kind::Barbell)), Some(STANDARD_BAR));
        assert_eq!(STANDARD_BAR, "bar");
        assert_eq!(gym.doc().items[STANDARD_BAR].name, "Bar");
        let Some(Equipment::Plates(bar)) = gym.equipment_for("squat", Some(Kind::Barbell)) else {
            panic!("{unit:?}");
        };
        assert_eq!(bar, &rack);
        for step in 0..=1000 {
            let wanted = Mass::from_nanograms(top.mass().nanograms() / 1000 * step);
            assert_eq!(bar.nearest(wanted), rack.nearest(wanted), "{unit:?} {wanted:?}");
        }
        // Nothing else is rounded until the lifter describes it.
        assert_eq!(gym.doc().kinds.len(), 1);
        assert!(gym.doc().exercises.is_empty());
        assert_eq!(gym.equipment_for("curl", Some(Kind::Dumbbell)), None);
        assert_eq!(gym.equipment_for("squat", None), None);
    }
    assert_eq!(Gym::standard(" ", WeightUnit::Kg).unwrap_err(), GymError::Name);
}

/// A gym with one bar and one row of dumbbells, for the checks.
fn small() -> GymDoc {
    let dumbbells = Listed::range(kg(5.0), kg(30.0), kg(5.0)).unwrap();
    GymDoc {
        name: "Small".to_string(),
        plates: plates(&[(kg(20.0), 2), (kg(5.0), 1)]),
        collar_each: kg(0.0),
        items: ids(&[
            ("bar", bar("Bar", kg(20.0), None, Sides::Both)),
            ("dumbbells", item("Dumbbells", How::Listed { weights: dumbbells })),
        ]),
        kinds: BTreeMap::from([(Kind::Barbell, "bar".to_string())]),
        exercises: ids(&[("curl", Some("dumbbells".to_string()))]),
        setups: BTreeMap::new(),
    }
}

fn check(change: impl FnOnce(&mut GymDoc)) -> Result<(), GymError> {
    let mut doc = small();
    change(&mut doc);
    Gym::new(doc).map(|_| ())
}

#[test]
fn a_gym_counts_in_the_unit_of_its_collars() {
    for unit in [WeightUnit::Kg, WeightUnit::Lbs] {
        assert_eq!(Gym::standard("Gym", unit).unwrap().unit(), unit);
    }
}

#[test]
fn a_gym_needs_a_name_and_ids_of_the_right_length() {
    assert_eq!(check(|_| {}), Ok(()));
    assert_eq!(check(|doc| doc.name = String::new()), Err(GymError::Name));
    assert_eq!(check(|doc| doc.name = " \t ".to_string()), Err(GymError::Name));
    assert_eq!(check(|doc| doc.name = "a".repeat(MAX_NAME + 1)), Err(GymError::Name));
    assert_eq!(check(|doc| doc.name = "a".repeat(MAX_NAME)), Ok(()));
    // Characters are counted, not bytes.
    assert_eq!(check(|doc| doc.name = "練".repeat(MAX_NAME)), Ok(()));
    assert_eq!(check(|doc| doc.name = " Home ".to_string()), Ok(()));

    // An item's id and name.
    let add = |id: &str, name: &str| {
        check(|doc| _ = doc.items.insert(id.into(), bar(name, kg(15.0), None, Sides::Both)))
    };
    assert_eq!(add("", "Bar"), Err(GymError::Id(String::new())));
    let long = "b".repeat(MAX_ID + 1);
    assert_eq!(add(&long, "Bar"), Err(GymError::Id(long)));
    assert_eq!(add(&"b".repeat(MAX_ID), "Bar"), Ok(()));
    // Bytes are counted: 22 characters of 3 bytes are 66.
    let wide = "練".repeat(22);
    assert_eq!(add(&wide, "Bar"), Err(GymError::Id(wide)));
    let unnamed = Err(GymError::ItemName("womens-bar".into()));
    assert_eq!(add("womens-bar", ""), unnamed);
    assert_eq!(add("womens-bar", "  "), unnamed);
    assert_eq!(add("womens-bar", &"n".repeat(MAX_NAME + 1)), unnamed);
    assert_eq!(add("womens-bar", &"n".repeat(MAX_NAME)), Ok(()));
    // Items are checked before exercises.
    let both = check(|doc| {
        doc.items.insert(String::new(), bar("Bar", kg(15.0), None, Sides::Both));
        doc.exercises.insert("e".repeat(MAX_ID + 1), None);
    });
    assert_eq!(both, Err(GymError::Id(String::new())));

    // An exercise's id.
    let choose = |id: &str| check(|doc| _ = doc.exercises.insert(id.into(), None));
    assert_eq!(choose(""), Err(GymError::Id(String::new())));
    let long = "e".repeat(MAX_ID + 1);
    assert_eq!(choose(&long), Err(GymError::Id(long)));
    assert_eq!(choose(&"e".repeat(MAX_ID)), Ok(()));
}

#[test]
fn a_gym_has_at_most_60_items_and_2000_exercises() {
    let items = |count: usize| {
        move |doc: &mut GymDoc| {
            doc.items = (0..count)
                .map(|i| (format!("bar-{i}"), bar("Bar", kg(20.0), None, Sides::Both)))
                .collect();
            doc.kinds.clear();
            doc.exercises.clear();
        }
    };
    assert_eq!((MAX_ITEMS, MAX_EXERCISES), (60, 2000));
    assert_eq!(check(items(60)), Ok(()));
    assert_eq!(check(items(61)), Err(GymError::TooMany));
    // No items at all is a gym too: nothing is rounded there.
    assert_eq!(check(items(0)), Ok(()));
    let exercises = |count: usize| {
        move |doc: &mut GymDoc| {
            doc.exercises = (0..count).map(|i| (format!("exercise-{i}"), None)).collect();
        }
    };
    assert_eq!(check(exercises(2000)), Ok(()));
    assert_eq!(check(exercises(2001)), Err(GymError::TooMany));
}

#[test]
fn a_gym_refuses_bad_plates_through_the_items_that_use_them_and_names_that_point_nowhere() {
    // The plates are checked as part of every item that uses them.
    let weightless = |doc: &mut GymDoc| doc.plates.push(PlateStock { plate: kg(0.0), pairs: 1 });
    let error = GymError::Rack { item: "bar".into(), error: RackError::WeightlessPlate };
    assert_eq!(check(weightless), Err(error));
    let twice = |doc: &mut GymDoc| doc.plates.push(PlateStock { plate: kg(5.0), pairs: 3 });
    let error = GymError::Rack { item: "bar".into(), error: RackError::DuplicatePlate };
    assert_eq!(check(twice), Err(error));
    let too_many = |doc: &mut GymDoc| doc.plates[0].pairs = 61;
    let error = GymError::Rack { item: "bar".into(), error: RackError::TooManyPlates };
    assert_eq!(check(too_many), Err(error));
    // Plates that are fine on a bar can be too many to list for one place.
    let spread = |doc: &mut GymDoc| {
        doc.plates =
            plates(&[(kg(1000.0), 7), (kg(100.0), 1), (kg(5.0), 60), (kg(1.0), 1), (kg(0.01), 60)]);
    };
    assert_eq!(check(spread), Ok(()));
    let with_belt = |doc: &mut GymDoc| {
        spread(doc);
        doc.items.insert("belt".into(), bar("Belt", kg(0.0), None, Sides::One));
    };
    let error = GymError::Rack { item: "belt".into(), error: RackError::TooManyPlates };
    assert_eq!(check(with_belt), Err(error));
    // An item's own collar is its own: with the gym's collar the bar would weigh 30 kg.
    let own_collar = |doc: &mut GymDoc| {
        doc.collar_each = kg(5.0);
        doc.items.insert("light".into(), bar("Light", kg(15.0), Some(kg(0.0)), Sides::Both));
    };
    let mut doc = small();
    own_collar(&mut doc);
    let gym = Gym::new(doc).unwrap();
    assert_eq!(gym.item("light").unwrap().nearest(Mass::ZERO).weight(), kg(15.0));
    assert_eq!(gym.item("bar").unwrap().nearest(Mass::ZERO).weight(), kg(30.0));

    // Kinds and exercises name items that are there.
    let kind = |doc: &mut GymDoc| _ = doc.kinds.insert(Kind::Cable, "cable".into());
    assert_eq!(check(kind), Err(GymError::NoSuchItem("cable".into())));
    let exercise = |doc: &mut GymDoc| _ = doc.exercises.insert("row".into(), Some("cable".into()));
    assert_eq!(check(exercise), Err(GymError::NoSuchItem("cable".into())));
    let removed = |doc: &mut GymDoc| _ = doc.items.remove("dumbbells");
    assert_eq!(check(removed), Err(GymError::NoSuchItem("dumbbells".into())));
    let unrounded = |doc: &mut GymDoc| _ = doc.exercises.insert("row".into(), None);
    assert_eq!(check(unrounded), Ok(()));
}

#[test]
fn gym_errors_say_what_is_wrong() {
    let error = |error: GymError| error.to_string();
    assert_eq!(error(GymError::Name), "a gym needs a name of at most 80 characters");
    assert_eq!(error(GymError::TooMany), "at most 60 items and 2000 exercises");
    assert_eq!(error(GymError::Id(String::new())), "`` is not an id: 1 to 64 characters");
    assert_eq!(
        error(GymError::ItemName("bar".into())),
        "item `bar` needs a name of at most 80 characters"
    );
    assert_eq!(
        error(GymError::Rack { item: "belt".into(), error: RackError::TooManyPlates }),
        "item `belt`: at most 16 plate sizes and 60 pairs of each"
    );
    assert_eq!(error(GymError::NoSuchItem("cable".into())), "there is no item `cable`");
}

#[test]
fn a_gym_is_stored_as_its_doc_with_stable_names() {
    let gym = Gym::new(powerlifting()).unwrap();
    let json = serde_json::to_string(&gym).unwrap();
    let weights = |from: f64, to: f64, step: f64, unit: &str| {
        let count = ((to - from) / step).round() as u32;
        let each = (0..=count)
            .map(|i| format!(r#"{{"value":{:.1},"unit":"{unit}"}}"#, from + step * f64::from(i)));
        each.collect::<Vec<_>>().join(",")
    };
    let expected = [
        r#"{"name":"Iron Temple","#,
        r#""plates":["#,
        r#"{"plate":{"value":1.25,"unit":"kg"},"pairs":1},"#,
        r#"{"plate":{"value":25.0,"unit":"kg"},"pairs":8},"#,
        r#"{"plate":{"value":2.5,"unit":"kg"},"pairs":1},"#,
        r#"{"plate":{"value":20.0,"unit":"kg"},"pairs":1},"#,
        r#"{"plate":{"value":15.0,"unit":"kg"},"pairs":1},"#,
        r#"{"plate":{"value":10.0,"unit":"kg"},"pairs":1},"#,
        r#"{"plate":{"value":5.0,"unit":"kg"},"pairs":1}],"#,
        r#""collarEach":{"value":2.5,"unit":"kg"},"#,
        r#""items":{"#,
        r#""cable":{"name":"Cable stack","kind":"listed","weights":["#,
        &weights(10.0, 200.0, 10.0, "lbs"),
        r#"]},"#,
        r#""deadlift-bar":{"name":"Deadlift bar","kind":"plates","#,
        r#""base":{"value":20.0,"unit":"kg"},"sides":"both"},"#,
        r#""dip-belt":{"name":"Dip belt","kind":"plates","base":{"value":0.0,"unit":"kg"},"#,
        r#""collarEach":{"value":0.0,"unit":"kg"},"sides":"one"},"#,
        r#""dumbbells":{"name":"Dumbbells","kind":"listed","weights":["#,
        &weights(2.5, 50.0, 2.5, "kg"),
        r#"]},"#,
        r#""machine":{"name":"Machines","kind":"steps","step":{"value":5.0,"unit":"kg"}},"#,
        r#""power-bar":{"name":"Power bar","kind":"plates","#,
        r#""base":{"value":20.0,"unit":"kg"},"sides":"both"},"#,
        r#""safety-bar":{"name":"Safety squat bar","kind":"plates","#,
        r#""base":{"value":30.0,"unit":"kg"},"collarEach":{"value":0.5,"unit":"kg"},"sides":"both"}},"#,
        r#""kinds":{"barbell":"power-bar","dumbbell":"dumbbells","cable":"cable","machine":"machine"},"#,
        r#""exercises":{"deadlift":"deadlift-bar","face-pull":null,"ssb-squat":"safety-bar","weighted-dip":"dip-belt"},"#,
        r#""setups":{"deadlift":"Rack 14"}}"#,
    ]
    .concat();
    assert_eq!(json, expected);
    // Read back the same, as a gym and as a doc.
    let back: Gym = serde_json::from_str(&json).unwrap();
    assert_eq!(back, gym);
    assert_eq!(back.doc(), gym.doc());
    assert_eq!(serde_json::from_str::<GymDoc>(&json).unwrap(), powerlifting());
    assert_eq!(serde_json::to_string(&powerlifting()).unwrap(), json);
    assert_eq!(GymDoc::from(back.clone()), powerlifting());
    for id in ["power-bar", "safety-bar", "dip-belt", "dumbbells", "cable", "machine"] {
        assert_eq!(back.item(id), gym.item(id), "{id}");
    }
    // A gym is equal to another by what it is made of.
    let mut other = powerlifting();
    other.collar_each = kg(0.0);
    assert_ne!(Gym::new(other).unwrap(), gym);
    assert_eq!(Gym::try_from(powerlifting()), Ok(gym.clone()));

    // Without kinds and exercises: nothing is chosen.
    let bare = r#"{"name":"Bare","plates":[],"collarEach":{"value":0.0,"unit":"kg"},"items":{}}"#;
    let bare: Gym = serde_json::from_str(bare).unwrap();
    assert_eq!(bare.item_for("squat", Some(Kind::Barbell)), None);
    // An item without `sides` is loaded on both sides, without `collarEach` with the gym's.
    let short = json.replace(r#","sides":"both""#, "");
    let short: Gym = serde_json::from_str(&short).unwrap();
    assert_eq!(short, gym);
    // A doc that is not a gym is refused when it is read.
    let refused = |json: &str| serde_json::from_str::<Gym>(json).unwrap_err().to_string();
    let missing = json.replace(r#""machine":"machine""#, r#""machine":"leg-press""#);
    assert!(refused(&missing).contains("there is no item `leg-press`"), "{}", refused(&missing));
    let unnamed = json.replace(r#""name":"Iron Temple""#, r#""name":"""#);
    assert!(refused(&unnamed).contains("a gym needs a name"));
    let empty_stack = json.replace(&weights(10.0, 200.0, 10.0, "lbs"), "");
    assert!(refused(&empty_stack).contains("a list of weights needs a weight"));
    let stepless = json.replace(r#""step":{"value":5.0"#, r#""step":{"value":0.0"#);
    assert!(refused(&stepless).contains("a step must weigh something"));
    let other_kind = json.replace(r#""kind":"steps""#, r#""kind":"chains""#);
    assert!(refused(&other_kind).contains("unknown variant `chains`"), "{}", refused(&other_kind));
    let other_key = json.replace(r#""cable":"cable""#, r#""sled":"cable""#);
    assert!(refused(&other_key).contains("unknown variant `sled`"), "{}", refused(&other_key));
}

#[test]
fn a_setup_is_for_one_exercise_and_short() {
    let gym = Gym::new(powerlifting()).unwrap();
    assert_eq!((gym.setup("deadlift"), gym.setup("squat")), (Some("Rack 14"), None));
    let with = |text: String| check(|doc| doc.setups = ids(&[("leg-press", text.clone())]));
    assert_eq!(with("座".repeat(80)), Ok(()));
    for wrong in ["x".repeat(81), "  ".into(), String::new()] {
        assert_eq!(with(wrong), Err(GymError::Setup("leg-press".into())));
    }
    // A gym from before there were setups is read, and one without them is written as before.
    let doc = serde_json::to_value(Gym::new(small()).unwrap()).unwrap();
    assert_eq!(doc.get("setups"), None);
    assert_eq!(serde_json::from_value::<GymDoc>(doc).unwrap(), small());
}
