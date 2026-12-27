//! 2.0 programs: every edit is a new version, and every version can be read again.

mod common;

use common::{TempDir, program};
use fittin_plan::builtin;
use fittin_plan::program::{Program, Text, from_v1};
use fittin_store::Store;

/// The five built-in plans as programs.
fn built_in() -> Vec<Program> {
    let all = builtin::all().unwrap();
    assert_eq!(all.len(), 5);
    all.iter().map(|template| from_v1::convert(template).program).collect()
}

#[test]
fn saving_the_same_program_again_makes_no_new_version_and_a_changed_one_makes_the_next() {
    let dir = TempDir::new("program-versions");
    let path = dir.file("app.db");
    let mut store = Store::open(&path).unwrap();
    for (at, first) in built_in().into_iter().enumerate() {
        let id = first.id.clone();
        assert_eq!(store.newest_program_version(&id).unwrap(), None, "{id}");
        assert_eq!(store.save_program(&first, 1).unwrap(), 1, "{id}");
        assert_eq!(store.save_program(&first, 2).unwrap(), 1, "{id}: identical");
        assert_eq!(store.newest_program_version(&id).unwrap(), Some(1), "{id}");

        let mut second = first.clone();
        second.name = Text::plain(format!("mine {at}"));
        assert_eq!(store.save_program(&second, 3).unwrap(), 2, "{id}: changed");
        assert_eq!(store.save_program(&second, 4).unwrap(), 2, "{id}: identical");
        // Going back to the first is an edit too: the newest version is not it.
        assert_eq!(store.save_program(&first, 5).unwrap(), 3, "{id}: back");
        assert_eq!(store.newest_program_version(&id).unwrap(), Some(3), "{id}");
        assert_eq!(store.save_program(&first, 6).unwrap(), 3, "{id}: identical");

        assert_eq!(store.program(&id, 1).unwrap().as_deref(), Some(&first), "{id}");
        assert_eq!(store.program(&id, 2).unwrap().as_deref(), Some(&second), "{id}");
        assert_eq!(store.program(&id, 3).unwrap().as_deref(), Some(&first), "{id}");
        assert_eq!(store.program(&id, 4).unwrap(), None, "{id}");
        assert_eq!(store.program(&id, 0).unwrap(), None, "{id}");
    }
    drop(store);

    // All of it is in the file.
    let store = Store::open(&path).unwrap();
    for program in built_in() {
        assert_eq!(store.newest_program_version(&program.id).unwrap(), Some(3));
        assert_eq!(store.program(&program.id, 3).unwrap().as_deref(), Some(&program));
    }
}

#[test]
fn the_versions_of_one_program_are_its_own() {
    let dir = TempDir::new("program-ids");
    let mut store = Store::open(dir.file("app.db")).unwrap();
    let (a, mut b) = (program("a"), program("b"));
    assert_eq!(store.save_program(&a, 1).unwrap(), 1);
    assert_eq!(store.save_program(&b, 1).unwrap(), 1);
    b.at_end = fittin_plan::program::AtEnd::Finish;
    assert_eq!(store.save_program(&b, 2).unwrap(), 2);
    assert_eq!(store.save_program(&a, 3).unwrap(), 1);
    assert_eq!(store.newest_program_version("a").unwrap(), Some(1));
    assert_eq!(store.newest_program_version("b").unwrap(), Some(2));
    assert_eq!(store.program("a", 2).unwrap(), None);
    assert_eq!(store.program("b", 2).unwrap().as_deref(), Some(&b));
    assert_eq!(store.program("c", 1).unwrap(), None);
    assert_eq!(store.newest_program_version("c").unwrap(), None);
}

#[test]
fn a_small_change_deep_in_a_program_is_a_new_version() {
    let dir = TempDir::new("program-deep");
    let mut store = Store::open(dir.file("app.db")).unwrap();
    let first = program("p");
    store.save_program(&first, 1).unwrap();
    let mut second = first.clone();
    second.blocks[0].weeks[0].days[1].slots[0].rest_seconds = Some(180);
    assert_eq!(store.save_program(&second, 2).unwrap(), 2);
    assert_eq!(store.program("p", 1).unwrap().as_deref(), Some(&first));
    assert_eq!(store.program("p", 2).unwrap().as_deref(), Some(&second));
}

#[test]
fn the_lifters_own_programs_are_listed_without_the_versions_that_runs_save() {
    let dir = TempDir::new("own-programs");
    let mut store = Store::open(dir.file("app.db")).unwrap();
    let templates = fittin_plan::builtin::all().unwrap();
    store.save_template(&templates[0], true, 1).unwrap();
    // One that 1.x made and that was saved again since.
    store.save_template(&templates[1], false, 1).unwrap();
    assert_eq!(store.built_in_templates().unwrap(), [templates[0].id.clone()].into());
    assert_eq!(store.own_programs().unwrap(), []);
    store.save_program(&program(&templates[0].id), 5).unwrap();
    assert_eq!(store.own_programs().unwrap(), []);
    store.save_program(&program(&templates[1].id), 1).unwrap();
    store.save_program(&program("b"), 2).unwrap();
    store.save_program(&program("a"), 2).unwrap();
    let old = templates[1].id.as_str();
    let own = |store: &Store| store.own_programs().unwrap();
    let list = |of: &[(&str, i64)]| -> Vec<(String, i64)> {
        of.iter().map(|(id, version)| (id.to_string(), *version)).collect()
    };
    assert_eq!(own(&store), list(&[("a", 1), ("b", 1), (old, 1)]));
    let mut changed = program("b");
    changed.name = Text::plain("B");
    store.save_program(&changed, 3).unwrap();
    assert_eq!(own(&store), list(&[("b", 2), ("a", 1), (old, 1)]));
}

#[test]
fn a_deleted_program_can_still_be_read_by_its_runs_and_comes_back_when_it_is_saved() {
    let dir = TempDir::new("delete-program");
    let mut store = Store::open(dir.file("app.db")).unwrap();
    let first = program("p");
    store.save_program(&first, 1).unwrap();
    assert!(store.delete_program("p", 2).unwrap());
    assert!(!store.delete_program("p", 3).unwrap());
    assert!(!store.delete_program("q", 3).unwrap());
    assert_eq!(store.own_programs().unwrap(), []);
    assert_eq!(store.newest_program_version("p").unwrap(), None);
    assert_eq!(store.program("p", 1).unwrap().as_deref(), Some(&first));
    // Read from the file as well, not only from what is kept in memory.
    let store_again = Store::open(dir.file("app.db")).unwrap();
    assert_eq!(store_again.program("p", 1).unwrap().as_deref(), Some(&first));
    drop(store_again);

    assert_eq!(store.save_program(&first, 4).unwrap(), 1);
    assert_eq!(store.own_programs().unwrap(), [("p".to_string(), 1)]);
    store.delete_program("p", 5).unwrap();
    let mut second = first.clone();
    second.name = Text::plain("Second");
    assert_eq!(store.save_program(&second, 6).unwrap(), 2);
    assert_eq!(store.own_programs().unwrap(), [("p".to_string(), 2)]);
}

#[test]
fn a_plan_of_1x_is_deleted_and_a_built_in_one_never() {
    let dir = TempDir::new("delete-template");
    let mut store = Store::open(dir.file("app.db")).unwrap();
    let templates = fittin_plan::builtin::all().unwrap();
    store.save_template(&templates[0], true, 1).unwrap();
    store.save_template(&templates[1], false, 1).unwrap();
    assert!(!store.delete_program(&templates[0].id, 2).unwrap());
    assert!(store.delete_program(&templates[1].id, 2).unwrap());
    let left: Vec<String> = store.template_names().unwrap().into_iter().map(|one| one.0).collect();
    assert_eq!(left, [templates[0].id.as_str()]);
}
