use std::path::PathBuf;

use fittin_api::wire::{Formula, MAX_BYTES, decode, encode};
use fittin_api::{
    About, BarLoad, Core, Failure, PlateCount, Request, Response, Settings, Weight, WeightUnit,
};
use fittin_store::Store;

fn clock() -> f64 {
    1_797_552_000_123.9
}

fn database(name: &str) -> PathBuf {
    let dir = std::env::temp_dir().join(format!("fittin-api-{}-{name}", std::process::id()));
    let _ = std::fs::remove_dir_all(&dir);
    std::fs::create_dir_all(&dir).unwrap();
    dir.join("fittin.db")
}

/// The settings as they are before the lifter changes more than the unit.
fn settings(unit: WeightUnit) -> Settings {
    Settings {
        unit,
        language: "en".to_string(),
        formula: Formula::Epley,
        display_name: None,
        logging: None,
        rest_sound: true,
        rest_vibration: true,
        palette: None,
        glass: None,
        palettes: vec![],
    }
}

fn kg(value: f64) -> Weight {
    Weight { value, unit: WeightUnit::Kg }
}

fn lbs(value: f64) -> Weight {
    Weight { value, unit: WeightUnit::Lbs }
}

fn about(core: &mut Core) -> About {
    match core.answer(Request::About) {
        Response::About(about) => about,
        other => panic!("{other:?}"),
    }
}

fn load(wanted: Weight) -> Response {
    Core::in_memory(clock).unwrap().answer(Request::LoadBar { wanted })
}

#[test]
fn a_new_database_has_the_built_in_plans_and_the_newest_schema() {
    let mut core = Core::in_memory(clock).unwrap();
    let about = about(&mut core);
    assert_eq!(about.version, env!("CARGO_PKG_VERSION"));
    assert_eq!(i64::from(about.schema), fittin_store::migrations::LATEST);
    let mut built_in: Vec<_> =
        fittin_plan::builtin::all().unwrap().into_iter().map(|plan| (plan.id, plan.name)).collect();
    let mut listed: Vec<_> = about.plans.into_iter().map(|plan| (plan.id, plan.name)).collect();
    built_in.sort();
    listed.sort();
    assert_eq!(listed, built_in);
    assert_eq!(listed.len(), 5);
}

#[test]
fn built_in_plans_are_written_once_per_app_version_at_the_clock_time() {
    let path = database("seed");
    drop(Core::open(&path, clock).unwrap());

    let store = Store::open(&path).unwrap();
    assert_eq!(
        store.setting("built_in_plans").unwrap().as_deref(),
        Some(env!("CARGO_PKG_VERSION"))
    );
    assert_eq!(store.setting_changed_at("built_in_plans").unwrap(), Some(1_797_552_000_123));
    let removed = store.template_names().unwrap()[0].0.clone();
    assert!(store.delete_template(&removed, 1).unwrap());
    drop(store);

    // Same version: the athlete's removal stays.
    let mut core = Core::open(&path, clock).unwrap();
    assert_eq!(about(&mut core).plans.len(), 4);
    drop(core);

    // Another version wrote them: this one writes its own.
    let mut store = Store::open(&path).unwrap();
    store.set_setting("built_in_plans", "0.0.1", 1).unwrap();
    drop(store);
    let mut core = Core::open(&path, clock).unwrap();
    assert_eq!(about(&mut core).plans.len(), 5);
}

#[test]
fn the_unit_starts_as_kg_and_a_change_is_kept_after_reopening() {
    let path = database("unit");
    let mut core = Core::open(&path, clock).unwrap();
    let in_kg = Response::Settings(settings(WeightUnit::Kg));
    let in_lbs = Response::Settings(settings(WeightUnit::Lbs));
    assert_eq!(core.answer(Request::Settings), in_kg);
    assert_eq!(core.answer(Request::SetUnit { unit: WeightUnit::Lbs }), in_lbs);
    assert_eq!(core.answer(Request::Settings), in_lbs);
    drop(core);

    let mut core = Core::open(&path, clock).unwrap();
    assert_eq!(core.answer(Request::Settings), in_lbs);
    assert_eq!(core.answer(Request::SetUnit { unit: WeightUnit::Kg }), in_kg);
    drop(core);
    let store = Store::open(&path).unwrap();
    assert_eq!(store.setting("unit").unwrap().as_deref(), Some("kg"));
    assert_eq!(store.setting_changed_at("unit").unwrap(), Some(1_797_552_000_123));
}

#[test]
fn a_unit_this_version_does_not_know_is_an_error_not_a_guess() {
    let path = database("unknown-unit");
    drop(Core::open(&path, clock).unwrap());
    let mut store = Store::open(&path).unwrap();
    store.set_setting("unit", "stone", 1).unwrap();
    drop(store);
    match Core::open(&path, clock).unwrap().answer(Request::Settings) {
        Response::Failed(Failure::Storage { detail }) => {
            assert!(detail.contains("stone"), "{detail}")
        }
        other => panic!("{other:?}"),
    }
}

#[test]
fn a_database_that_cannot_be_opened_is_a_storage_failure() {
    let missing = database("missing").parent().unwrap().join("no-such-folder").join("fittin.db");
    match Core::open(missing, clock) {
        Err(Failure::Storage { detail }) => assert!(!detail.is_empty()),
        other => panic!("{other:?}"),
    }
}

#[test]
fn a_bar_is_loaded_with_the_nearest_weight_the_standard_rack_can_make() {
    assert_eq!(
        load(kg(101.3)),
        Response::BarLoad(BarLoad {
            wanted: kg(101.3),
            total: kg(102.5),
            bar: kg(20.0),
            per_side: vec![
                PlateCount { plate: kg(25.0), count: 1 },
                PlateCount { plate: kg(15.0), count: 1 },
                PlateCount { plate: kg(1.25), count: 1 },
            ],
        })
    );
    assert_eq!(
        load(lbs(224.0)),
        Response::BarLoad(BarLoad {
            wanted: lbs(224.0),
            total: lbs(225.0),
            bar: lbs(45.0),
            per_side: vec![PlateCount { plate: lbs(45.0), count: 2 }],
        })
    );
    // Less than the bar: the empty bar.
    assert_eq!(
        load(kg(0.0)),
        Response::BarLoad(BarLoad {
            wanted: kg(0.0),
            total: kg(20.0),
            bar: kg(20.0),
            per_side: vec![]
        })
    );
}

#[test]
fn a_number_that_is_not_a_weight_is_refused() {
    for value in [f64::NAN, f64::INFINITY, -1.0, 1e9] {
        match load(kg(value)) {
            Response::Failed(Failure::BadRequest { detail }) => assert!(!detail.is_empty()),
            other => panic!("{value}: {other:?}"),
        }
    }
}

#[test]
fn bytes_go_in_and_bytes_come_out() {
    let mut core = Core::in_memory(clock).unwrap();
    let answer = core.handle(&encode(&Request::SetUnit { unit: WeightUnit::Lbs }));
    assert_eq!(decode(&answer), Ok(Response::Settings(settings(WeightUnit::Lbs))));
    assert_eq!(core.handle(&encode(&Request::About)), encode(&core.answer(Request::About)));
}

/// Small, fast and repeatable; quality does not matter here.
struct Random(u64);

impl Random {
    fn next(&mut self) -> u64 {
        self.0 ^= self.0 << 13;
        self.0 ^= self.0 >> 7;
        self.0 ^= self.0 << 17;
        self.0
    }
}

#[test]
fn no_bytes_make_the_core_panic_and_every_answer_is_a_response() {
    let mut core = Core::in_memory(clock).unwrap();
    let mut random = Random(0x9E37_79B9_7F4A_7C15);
    let mut refused = 0;
    for round in 0..20_000 {
        let mut bytes: Vec<u8> = (0..random.next() % 24).map(|_| random.next() as u8).collect();
        if round % 2 == 0 && bytes.len() >= 4 {
            // Half of them start like a real request.
            bytes[..4].copy_from_slice(&((random.next() % 5) as u32).to_le_bytes());
        }
        match decode::<Response>(&core.handle(&bytes)) {
            Ok(Response::Failed(Failure::BadRequest { .. })) => refused += 1,
            Ok(Response::Failed(other)) => panic!("{bytes:?}: {other:?}"),
            Ok(_) => assert!(decode::<Request>(&bytes).is_ok(), "{bytes:?} was answered"),
            Err(error) => panic!("{bytes:?}: {error}"),
        }
    }
    assert!((1_000..20_000).contains(&refused), "{refused} refused");
}

#[test]
fn decoding_takes_one_whole_value_and_nothing_else() {
    let request = Request::LoadBar { wanted: kg(102.5) };
    let bytes = encode(&request);
    assert_eq!(decode(&bytes), Ok(request));
    assert!(decode::<Request>(&bytes[..bytes.len() - 1]).is_err(), "cut short");
    assert!(decode::<Request>(&[bytes.as_slice(), &[0]].concat()).is_err(), "bytes left over");
    assert!(decode::<Request>(&[]).is_err());

    // A list that claims more items than the size limit allows is refused at once.
    let mut huge =
        encode(&Response::About(About { version: String::new(), schema: 1, plans: vec![] }));
    let len = huge.len();
    huge[len - 8..].copy_from_slice(&u64::MAX.to_le_bytes());
    assert!(decode::<Response>(&huge).is_err());
    // The size limit counts the whole message, to the byte.
    let about_of = |bytes: usize| {
        let version = "a".repeat(bytes - 24);
        let message = encode(&Response::About(About { version, schema: 1, plans: vec![] }));
        assert_eq!(message.len(), bytes);
        message
    };
    assert_eq!(MAX_BYTES, 16 * 1024 * 1024);
    assert!(decode::<Response>(&about_of(MAX_BYTES)).is_ok(), "at the limit");
    match decode::<Response>(&about_of(MAX_BYTES + 1)) {
        Err(error) => assert!(error.contains("16777217 bytes is more than"), "{error}"),
        Ok(_) => panic!("over the limit"),
    }
}
