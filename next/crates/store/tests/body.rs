//! Measurements and photos.

use fittin_body::{Measurement, Photo};
use fittin_core::Weight;
use fittin_store::{Kept, Store};

fn weighed(id: &str, at: i64, kg: f64) -> Measurement {
    let weight = Weight::kg(kg);
    Measurement { id: id.into(), at, weight, body_fat: None, waist: None, note: String::new() }
}

fn photo(id: &str, at: i64) -> Photo {
    Photo { id: id.into(), at, bytes: 180_000, digest: "ab".into(), width: 1200, height: 1600 }
}

#[test]
fn a_measurement_is_saved_changed_deleted_and_brought_back() {
    let mut store = Store::open_in_memory().unwrap();
    let (first, second) = (weighed("a", 10, 82.0), weighed("b", 20, 81.5));
    store.save_measurement(&second, 1).unwrap();
    store.save_measurement(&first, 2).unwrap();
    assert_eq!(store.measurements().unwrap(), [second.clone(), first.clone()], "newest first");

    // Moved to another day: the order goes with it.
    let moved = weighed("a", 30, 82.4);
    store.save_measurement(&moved, 3).unwrap();
    assert_eq!(store.measurements().unwrap(), [moved.clone(), second.clone()]);

    assert!(store.delete_measurement("a", true, 4).unwrap());
    assert!(!store.delete_measurement("a", true, 5).unwrap());
    assert!(!store.delete_measurement("c", true, 5).unwrap());
    assert_eq!(store.measurements().unwrap(), [second]);
    let kept = store.measurement("a").unwrap();
    assert_eq!(kept, Some(Kept { doc: moved.clone(), deleted: true }));
    assert!(store.delete_measurement("a", false, 6).unwrap());
    assert_eq!(store.measurements().unwrap()[0], moved);
    assert_eq!(store.measurement("c").unwrap(), None);

    // To save it again brings it back too.
    store.delete_measurement("a", true, 7).unwrap();
    store.save_measurement(&moved, 8).unwrap();
    assert_eq!(store.measurements().unwrap().len(), 2);
}

#[test]
fn photos_are_listed_newest_first_until_they_are_deleted() {
    let mut store = Store::open_in_memory().unwrap();
    store.save_photo(&photo("a", 20), 1).unwrap();
    store.save_photo(&photo("b", 10), 1).unwrap();
    assert_eq!(store.photos().unwrap(), [photo("a", 20), photo("b", 10)]);
    assert!(store.delete_photo("a", 2).unwrap());
    assert!(!store.delete_photo("a", 2).unwrap());
    assert_eq!(store.photos().unwrap(), [photo("b", 10)]);
}
