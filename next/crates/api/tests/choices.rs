//! The exercises to choose from before anything is searched (`Request::Choices`).

mod common;

use common::*;
use fittin_api::Core;
use fittin_api::wire::{
    Change, ChoiceGroup, Choices, DoneSet, ExerciseName, Request, Response, Role,
};

fn choices(core: &mut Core, instead_of: Option<&str>) -> Vec<Choices> {
    match core.answer(Request::Choices { instead_of: instead_of.map(Into::into) }) {
        Response::Choices(choices) => choices,
        other => panic!("{other:?}"),
    }
}

fn ids(choices: &[Choices], group: ChoiceGroup) -> Vec<&str> {
    let found = choices.iter().find(|choices| choices.group == group);
    found.map_or_else(Vec::new, |choices| {
        choices.exercises.iter().map(|card| card.id.as_str()).collect()
    })
}

/// A finished workout with one set of each of these.
fn did(core: &mut Core, workout: &str, exercises: &[&str]) {
    start_workout(core, workout, None);
    let mut changes = Vec::new();
    for (at, id) in exercises.iter().enumerate() {
        let (entry, set) = (format!("n{at}"), format!("s{at}"));
        let exercise = ExerciseName { id: id.to_string(), name: id.to_string() };
        changes.push(Change::AddEntry { entry: entry.clone(), after: None, exercise });
        let (role, weight, reps) = (Role::Work, None, None);
        changes.push(Change::AddSet { entry, set: set.clone(), after: None, role, weight, reps });
        let done = DoneSet { weight: Some(kg(20.0)), reps: 5, rpe: None };
        changes.push(Change::Record { set, done });
    }
    changes.push(Change::Finish);
    send(core, workout, &format!("{workout}-all"), changes);
    wait(DAY);
}

#[test]
fn nothing_done_yet_is_one_list_by_name() {
    let mut core = core();
    let all = choices(&mut core, None);
    assert_eq!(all.len(), 1);
    assert_eq!(all[0].group, ChoiceGroup::Others);
    let names: Vec<String> = all[0].exercises.iter().map(|card| card.name.to_lowercase()).collect();
    assert!(names.len() > 100 && names.is_sorted(), "{names:?}");
}

#[test]
fn the_ones_done_lately_come_before_the_rest_and_only_once() {
    let mut core = core();
    let known = ["squat", "leg_curl", "face_pull", "pull_up", "deadlift"];
    did(&mut core, "a", &known);
    did(&mut core, "b", &["leg_press", "barbell_row", "own:drag", "overhead_press"]);
    did(&mut core, "c", &["bench_press"]);
    let all = choices(&mut core, None);
    let groups: Vec<ChoiceGroup> = all.iter().map(|choices| choices.group).collect();
    assert_eq!(groups, [ChoiceGroup::Recent, ChoiceGroup::Others]);
    let recent = ids(&all, ChoiceGroup::Recent);
    assert_eq!(recent.len(), 8, "{recent:?}");
    assert_eq!(recent[0], "bench_press");
    let second: std::collections::BTreeSet<&str> = recent[1..5].iter().copied().collect();
    let expected = ["barbell_row", "leg_press", "overhead_press", "own:drag"];
    assert_eq!(second, expected.into());
    // The two done longest ago that did not fit are with the others, in their place.
    let others = ids(&all, ChoiceGroup::Others);
    assert_eq!(others.iter().filter(|id| known.contains(id)).count(), 2);
    assert!(others.iter().all(|id| !recent.contains(id)));
    let names = &all[1].exercises;
    assert!(names.is_sorted_by_key(|card| card.name.to_lowercase()));
}

#[test]
fn in_the_place_of_an_exercise_the_ones_like_it_come_first() {
    let mut core = core();
    did(&mut core, "a", &["deadlift", "incline_dumbbell_press", "bench_press"]);
    let all = choices(&mut core, Some("bench_press"));
    let similar = ids(&all, ChoiceGroup::Similar);
    assert_eq!(similar.len(), 8, "{similar:?}");
    // The one the lifter knows, then those of the same muscles and with the same bar.
    assert_eq!(similar[0], "incline_dumbbell_press");
    let cards = &all[0].exercises;
    use fittin_api::wire::{EquipmentKind, Muscle};
    assert!(cards.iter().all(|card| card.muscles.contains(&Muscle::Chest)), "{similar:?}");
    assert_eq!(cards[1].equipment, Some(EquipmentKind::Barbell));
    assert_eq!(ids(&all, ChoiceGroup::Recent), ["deadlift"]);
    // Itself is nowhere, and nothing is twice.
    let every: Vec<&str> =
        all.iter().flat_map(|choices| &choices.exercises).map(|card| card.id.as_str()).collect();
    assert!(!every.contains(&"bench_press"));
    let once: std::collections::BTreeSet<&&str> = every.iter().collect();
    assert_eq!(once.len(), every.len());
    let all: usize = choices(&mut core, None).iter().map(|c| c.exercises.len()).sum();
    assert_eq!(every.len() + 1, all);
    // The program's name for an exercise finds it too; what nobody knows is like nothing.
    let by_old_id = choices(&mut core, Some("custom:hammer_curl"));
    assert!(by_old_id[0].exercises.iter().all(|card| card.name != "Hammer Curl"));
    assert_eq!(by_old_id[0].group, ChoiceGroup::Similar);
    assert_eq!(choices(&mut core, Some("own:sled"))[0].group, ChoiceGroup::Recent);
}
