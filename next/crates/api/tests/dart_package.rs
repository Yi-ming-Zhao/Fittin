//! Keeps the Dart side of the wire equal to the Rust side.
//!
//! `next/app/packages/fittin_api` holds Dart classes generated from `fittin_api::wire`, and
//! `test/vectors.txt` holds values encoded by Rust that the Dart tests must read and write
//! back byte for byte. This test fails when either is out of date. To update them:
//!
//! ```sh
//! FITTIN_WRITE_DART=1 cargo test -p fittin-api --test dart_package
//! ```

use std::collections::BTreeMap;
use std::path::{Path, PathBuf};

use fittin_api::wire::{self, decode, encode};
use fittin_api::{
    About, BarLoad, Failure, PlanName, PlateCount, Request, Response, Settings, Weight, WeightUnit,
};
use serde_generate::{CodeGeneratorConfig, Encoding, SourceInstaller, dart};
use serde_reflection::{
    ContainerFormat, Format, Named, Registry, Tracer, TracerConfig, VariantFormat,
};

fn registry() -> Registry {
    let mut tracer = Tracer::new(TracerConfig::default());
    // Enums first: the tracer must see every variant before a type that contains them.
    tracer.trace_simple_type::<WeightUnit>().unwrap();
    tracer.trace_simple_type::<Failure>().unwrap();
    tracer.trace_simple_type::<wire::WeekKind>().unwrap();
    tracer.trace_simple_type::<wire::MaxKind>().unwrap();
    tracer.trace_simple_type::<wire::Role>().unwrap();
    tracer.trace_simple_type::<wire::Reps>().unwrap();
    tracer.trace_simple_type::<wire::Missing>().unwrap();
    tracer.trace_simple_type::<wire::Why>().unwrap();
    tracer.trace_simple_type::<wire::Target>().unwrap();
    tracer.trace_simple_type::<wire::Pick>().unwrap();
    tracer.trace_simple_type::<wire::Status>().unwrap();
    tracer.trace_simple_type::<wire::IgnoredWhy>().unwrap();
    tracer.trace_simple_type::<wire::Effect>().unwrap();
    tracer.trace_simple_type::<wire::Change>().unwrap();
    tracer.trace_simple_type::<wire::BackupWhy>().unwrap();
    tracer.trace_simple_type::<wire::Difference>().unwrap();
    tracer.trace_simple_type::<Request>().unwrap();
    tracer.trace_simple_type::<Response>().unwrap();
    tracer.registry().unwrap()
}

/// What may cross the bridge. A browser has no 64-bit integers, and the generated Dart code
/// for them throws there.
fn problems_in(format: &Format, at: &str, problems: &mut Vec<String>) {
    match format {
        Format::Bool | Format::I32 | Format::U32 | Format::F64 | Format::Str | Format::Unit => {}
        Format::TypeName(_) => {}
        Format::Option(inner) | Format::Seq(inner) => problems_in(inner, at, problems),
        Format::Map { key, value } => {
            problems_in(key, at, problems);
            problems_in(value, at, problems);
        }
        other => problems.push(format!("{at}: {other:?}")),
    }
}

fn problems_in_fields(fields: &[Named<Format>], at: &str, problems: &mut Vec<String>) {
    for field in fields {
        problems_in(&field.value, &format!("{at}.{}", field.name), problems);
    }
}

fn problems(registry: &Registry) -> Vec<String> {
    let mut problems = Vec::new();
    for (name, container) in registry {
        match container {
            ContainerFormat::UnitStruct => {}
            ContainerFormat::NewTypeStruct(inner) => problems_in(inner, name, &mut problems),
            ContainerFormat::TupleStruct(_) => problems.push(format!("{name}: tuple struct")),
            ContainerFormat::Struct(fields) => problems_in_fields(fields, name, &mut problems),
            ContainerFormat::Enum(variants) => {
                for variant in variants.values() {
                    let at = format!("{name}::{}", variant.name);
                    match &variant.value {
                        VariantFormat::Unit => {}
                        VariantFormat::NewType(inner) => problems_in(inner, &at, &mut problems),
                        VariantFormat::Struct(fields) => {
                            problems_in_fields(fields, &at, &mut problems);
                        }
                        other => problems.push(format!("{at}: {other:?}")),
                    }
                }
            }
        }
    }
    problems
}

#[test]
fn only_types_a_browser_can_hold_cross_the_bridge() {
    assert_eq!(problems(&registry()), Vec::<String>::new());
}

#[test]
fn the_check_itself_refuses_wide_integers_tuples_and_bytes() {
    #[derive(serde::Serialize, serde::Deserialize)]
    struct Bad {
        fine: Option<Vec<u32>>,
        wide: i64,
        nested: Vec<Option<u64>>,
        pair: (u32, u32),
        mixed: (u32, bool),
        small: u8,
        raw: serde_bytes_like::Bytes,
    }
    mod serde_bytes_like {
        #[derive(serde::Serialize, serde::Deserialize)]
        pub struct Bytes(pub f32);
    }
    #[derive(serde::Serialize, serde::Deserialize)]
    enum BadEnum {
        Fine,
        Pair(u32, u32),
        Wide { big: u64 },
    }
    let mut tracer = Tracer::new(TracerConfig::default());
    tracer.trace_simple_type::<Bad>().unwrap();
    tracer.trace_simple_type::<BadEnum>().unwrap();
    let found = problems(&tracer.registry().unwrap());
    let expected = [
        "Bad.wide: I64",
        "Bad.nested: U64",
        "Bad.pair: TupleArray { content: U32, size: 2 }",
        "Bad.mixed: Tuple([U32, Bool])",
        "Bad.small: U8",
        "BadEnum::Pair: Tuple([U32, U32])",
        "BadEnum::Wide.big: U64",
        "Bytes: F32",
    ];
    assert_eq!(found, expected);
}

fn kg(value: f64) -> Weight {
    Weight { value, unit: WeightUnit::Kg }
}

/// One line per value, every variant at least once.
fn vectors() -> String {
    let requests = [
        ("about", Request::About),
        ("settings", Request::Settings),
        ("set-unit", Request::SetUnit { unit: WeightUnit::Lbs }),
        ("load-bar", Request::LoadBar { wanted: kg(101.3) }),
    ];
    let responses = [
        (
            "about",
            Response::About(About {
                version: "2.0.0".into(),
                schema: 2,
                plans: vec![
                    PlanName { id: "gzclp".into(), name: "GZCLP".into() },
                    PlanName { id: "mine".into(), name: "深蹲日 Squat day 💪".into() },
                ],
            }),
        ),
        (
            "about-empty",
            Response::About(About { version: String::new(), schema: 0, plans: vec![] }),
        ),
        (
            "settings",
            Response::Settings(Settings { unit: WeightUnit::Lbs, language: "en".to_string() }),
        ),
        (
            "bar-load",
            Response::BarLoad(BarLoad {
                wanted: kg(101.3),
                total: kg(102.5),
                bar: kg(20.0),
                per_side: vec![
                    PlateCount { plate: kg(25.0), count: 1 },
                    PlateCount {
                        plate: Weight { value: 2.5, unit: WeightUnit::Lbs },
                        count: 4_000_000_000,
                    },
                ],
            }),
        ),
        ("bad-request", Response::Failed(Failure::BadRequest { detail: "not a weight".into() })),
        ("storage", Response::Failed(Failure::Storage { detail: "disk full".into() })),
        ("bug", Response::Failed(Failure::Bug { detail: String::new() })),
    ];
    let hex = |bytes: Vec<u8>| bytes.iter().map(|byte| format!("{byte:02x}")).collect::<String>();
    let mut lines = String::new();
    for (name, request) in &requests {
        assert_eq!(decode::<Request>(&encode(request)).as_ref(), Ok(request));
        lines += &format!("request {name} {}\n", hex(encode(request)));
    }
    for (name, response) in &responses {
        assert_eq!(decode::<Response>(&encode(response)).as_ref(), Ok(response));
        lines += &format!("response {name} {}\n", hex(encode(response)));
    }
    lines
}

fn files_under(root: &Path) -> BTreeMap<PathBuf, String> {
    fn visit(root: &Path, dir: &Path, files: &mut BTreeMap<PathBuf, String>) {
        for entry in std::fs::read_dir(dir).unwrap() {
            let path = entry.unwrap().path();
            if path.is_dir() {
                visit(root, &path, files);
            } else {
                let text = std::fs::read_to_string(&path).unwrap().replace("\r\n", "\n");
                files.insert(path.strip_prefix(root).unwrap().to_path_buf(), text);
            }
        }
    }
    let mut files = BTreeMap::new();
    visit(root, root, &mut files);
    files
}

#[test]
fn the_dart_package_matches_the_rust_types() {
    let fresh = std::env::temp_dir().join(format!("fittin-api-dart-{}", std::process::id()));
    let _ = std::fs::remove_dir_all(&fresh);
    let config =
        CodeGeneratorConfig::new("fittin_api".to_string()).with_encodings(vec![Encoding::Bincode]);
    let installer = dart::Installer::new(fresh.clone());
    installer.install_module(&config, &registry()).unwrap();
    installer.install_serde_runtime().unwrap();
    installer.install_bincode_runtime().unwrap();
    std::fs::create_dir_all(fresh.join("test")).unwrap();
    std::fs::write(fresh.join("test/vectors.txt"), vectors()).unwrap();

    let package = Path::new(env!("CARGO_MANIFEST_DIR")).join("../../app/packages/fittin_api");
    let generated = files_under(&fresh);
    std::fs::remove_dir_all(&fresh).unwrap();
    assert!(generated.len() > 15, "{:?}", generated.keys());

    if std::env::var_os("FITTIN_WRITE_DART").is_some() {
        // Generated folders are replaced whole, so a removed type leaves no file behind.
        let _ = std::fs::remove_dir_all(package.join("lib"));
        for (file, text) in &generated {
            std::fs::create_dir_all(package.join(file).parent().unwrap()).unwrap();
            std::fs::write(package.join(file), text).unwrap();
        }
    }

    let how = "run: FITTIN_WRITE_DART=1 cargo test -p fittin-api --test dart_package";
    let committed = files_under(&package);
    for (file, text) in &generated {
        assert!(committed.get(file) == Some(text), "{} is out of date; {how}", file.display());
    }
    for file in committed.keys().filter(|file| file.starts_with("lib")) {
        assert!(generated.contains_key(file), "{} is no longer generated; {how}", file.display());
    }
}
