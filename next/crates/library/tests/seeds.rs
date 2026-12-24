//! The built-in file keeps the rules 1.x checks it with (`ExerciseLibrary` in
//! `lib/src/domain/exercise_library.dart`), and all of it arrives in the types.

use std::collections::{BTreeMap, BTreeSet};

use fittin_core::Kind;
use fittin_library::{Family, LoadMeaning, Muscle, Origin, built_in, choices, key};
use serde_json::Value;

fn file() -> Value {
    let path =
        concat!(env!("CARGO_MANIFEST_DIR"), "/../../../assets/exercises/exercise_library.v1.json");
    serde_json::from_str(&std::fs::read_to_string(path).unwrap()).unwrap()
}

fn texts(value: &Value) -> Vec<&str> {
    value.as_array().unwrap().iter().map(|text| text.as_str().unwrap()).collect()
}

#[test]
fn every_definition_is_read() {
    assert_eq!((built_in().len(), choices().len()), (216, 6));
    let file = file();
    let written = file["definitions"].as_array().unwrap();
    let ids: BTreeSet<&str> = written.iter().map(|one| one["id"].as_str().unwrap()).collect();
    let read = built_in().iter().map(|one| &one.id).chain(choices().iter().map(|one| &one.id));
    assert_eq!(read.map(String::as_str).collect::<BTreeSet<_>>(), ids);
    assert_eq!(ids.len(), 222);
}

#[test]
fn every_exercise_is_as_the_file_says() {
    let file = file();
    let written: BTreeMap<&str, &Value> = file["definitions"]
        .as_array()
        .unwrap()
        .iter()
        .map(|one| (one["id"].as_str().unwrap(), one))
        .collect();
    for exercise in built_in() {
        let (id, written) = (&exercise.id, written[exercise.id.as_str()]);
        let word = |value: Value| value.as_str().unwrap().to_string();
        assert_eq!(exercise.names.en, written["names"]["en"], "{id}");
        assert_eq!(exercise.names.zh, written["names"]["zhCn"], "{id}");
        assert_eq!(exercise.aliases, texts(&written["aliases"]), "{id}");
        assert_eq!(exercise.legacy_ids, texts(&written["legacyIds"]), "{id}");
        assert_eq!(serde_json::to_value(exercise.movement).unwrap(), written["movement"], "{id}");
        assert_eq!(serde_json::to_value(exercise.load).unwrap(), written["loadSemantics"], "{id}");
        assert_eq!(exercise.step.value(), written["roundingIncrementKg"].as_f64().unwrap(), "{id}");
        assert_eq!(exercise.competition, written["isCompetitionLift"], "{id}");
        assert_eq!(
            serde_json::to_value(&exercise.muscles.primary).unwrap(),
            written["muscles"]["primary"]
        );
        assert_eq!(
            serde_json::to_value(&exercise.muscles.secondary).unwrap(),
            written["muscles"]["secondary"]
        );
        for (muscle, weight) in &exercise.muscles.weights {
            let muscle = word(serde_json::to_value(muscle).unwrap());
            let written = written["muscles"]["weights"][&muscle].as_f64();
            assert_eq!(Some(*weight), written, "{id} {muscle}");
        }
        let family = exercise
            .family
            .map_or("none".to_string(), |family| word(serde_json::to_value(family).unwrap()));
        assert_eq!(family, written["strengthFamily"], "{id}");
        let done = &written["execution"];
        let ours = &exercise.execution;
        assert_eq!(serde_json::to_value(ours.laterality).unwrap(), done["laterality"], "{id}");
        assert_eq!(serde_json::to_value(ours.grip).unwrap(), done["grip"], "{id}");
        assert_eq!(serde_json::to_value(ours.position).unwrap(), done["position"], "{id}");
        assert_eq!(serde_json::to_value(ours.measurement).unwrap(), done["measurement"], "{id}");
        assert_eq!(serde_json::to_value(&ours.techniques).unwrap(), done["techniques"], "{id}");
        let variant = word(done["equipmentVariant"].clone());
        if variant == "kettlebell" {
            assert_eq!((exercise.equipment, ours.variation), (Kind::Kettlebell, None), "{id}");
        } else {
            assert_eq!(serde_json::to_value(exercise.equipment).unwrap(), written["equipment"]);
            let ours = ours.variation.map(|variation| serde_json::to_value(variation).unwrap());
            assert_eq!(ours.map(word).unwrap_or_default(), variant, "{id}");
        }
        assert_eq!(exercise.origin, Origin::BuiltIn);
        assert_eq!(exercise.copied_from, None);
        assert!(exercise.tags.is_empty());
    }
}

#[test]
fn every_id_and_name_belongs_to_one_exercise() {
    let mut owners: BTreeMap<String, &str> = BTreeMap::new();
    let exercises =
        built_in().iter().map(|one| (one.id.as_str(), &one.names, &one.aliases, &one.legacy_ids));
    let choices =
        choices().iter().map(|one| (one.id.as_str(), &one.names, &one.aliases, &one.legacy_ids));
    for (id, names, aliases, legacy) in exercises.chain(choices) {
        assert!(id.starts_with(|c: char| c.is_ascii_lowercase()), "{id}");
        assert!(id.chars().all(|c| c.is_ascii_lowercase() || c.is_ascii_digit() || c == '_'));
        assert_eq!(names.all().count(), 2, "{id} has a name in both languages");
        assert_ne!(key(&names.en), key(&names.zh), "{id}");
        for text in [id].into_iter().chain(names.all()).chain(texts_of(aliases, legacy)) {
            let key = key(text);
            assert!(!key.is_empty(), "{id}: {text:?}");
            let owner = *owners.entry(key).or_insert(id);
            assert_eq!(owner, id, "{text:?}");
        }
    }
}

fn texts_of<'a>(aliases: &'a [String], legacy: &'a [String]) -> impl Iterator<Item = &'a str> {
    aliases.iter().chain(legacy).map(String::as_str)
}

#[test]
fn muscles_steps_and_shares_make_sense() {
    for exercise in built_in() {
        let id = &exercise.id;
        assert!(!exercise.muscles.primary.is_empty(), "{id}");
        let all: Vec<Muscle> = exercise.muscles.all().collect();
        let once: BTreeSet<Muscle> = all.iter().copied().collect();
        assert_eq!(all.len(), once.len(), "{id} names a muscle twice");
        assert_eq!(exercise.muscles.weights.keys().copied().collect::<BTreeSet<_>>(), once, "{id}");
        let total: f64 = exercise.muscles.weights.values().sum();
        assert!((total - 1.0).abs() < 0.0001, "{id}: {total}");
        assert!(exercise.step.value() > 0.0, "{id}");
        if let Some(ratio) = exercise.ratio {
            assert!(0.0 < ratio.lower && ratio.lower <= ratio.center, "{id}");
            assert!(ratio.center <= ratio.upper && ratio.upper <= 1.25, "{id}");
            // What a machine shows differs from machine to machine.
            assert!(![Kind::Machine, Kind::Cable].contains(&exercise.equipment), "{id}");
        }
        if exercise.load == LoadMeaning::PerDumbbell {
            assert_eq!(exercise.equipment, Kind::Dumbbell, "{id}");
        }
    }
    assert_eq!(built_in().iter().filter(|one| one.ratio.is_some()).count(), 17);
    let meet: Vec<(&str, Option<Family>)> = built_in()
        .iter()
        .filter(|one| one.competition)
        .map(|one| (one.id.as_str(), one.family))
        .collect();
    let expected = [
        ("bench_press", Some(Family::Bench)),
        ("squat", Some(Family::Squat)),
        ("deadlift", Some(Family::Deadlift)),
    ];
    assert_eq!(meet, expected);
}
