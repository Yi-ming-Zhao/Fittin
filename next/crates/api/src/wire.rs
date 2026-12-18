//! Everything that crosses between the app and the core.
//!
//! The Dart classes in `next/app/packages/fittin_api` are generated from these types
//! (`tests/dart_package.rs`), so a change here is a change there.
//!
//! Only `bool`, `i32`, `u32`, `f64`, text, lists, options, maps, structs and enums are
//! allowed: a browser has no 64-bit integers. Times are `f64` milliseconds since 1970.

use serde::de::DeserializeOwned;
use serde::{Deserialize, Serialize};

/// A message is larger than this only by mistake.
pub const MAX_BYTES: usize = 16 * 1024 * 1024;

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub enum Request {
    About,
    Settings,
    SetUnit {
        unit: WeightUnit,
    },
    /// The nearest weight a standard rack of the weight's unit can load.
    LoadBar {
        wanted: Weight,
    },
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub enum Response {
    About(About),
    Settings(Settings),
    BarLoad(BarLoad),
    Failed(Failure),
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct About {
    pub version: String,
    pub schema: u32,
    pub plans: Vec<PlanName>,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct PlanName {
    pub id: String,
    pub name: String,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct Settings {
    pub unit: WeightUnit,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub enum WeightUnit {
    Kg,
    Lbs,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq)]
pub struct Weight {
    pub value: f64,
    pub unit: WeightUnit,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct BarLoad {
    pub wanted: Weight,
    pub total: Weight,
    pub bar: Weight,
    /// Heaviest first.
    pub per_side: Vec<PlateCount>,
}

#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct PlateCount {
    pub plate: Weight,
    pub count: u32,
}

/// Why a request could not be answered. `detail` is for logs and bug reports, not for
/// showing to the athlete as it is.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub enum Failure {
    /// The app sent something the core cannot accept. Sending it again will not help.
    BadRequest { detail: String },
    /// The database could not be opened, read or written.
    Storage { detail: String },
    /// A fault in the core.
    Bug { detail: String },
}

pub fn encode<T: Serialize>(value: &T) -> Vec<u8> {
    // Fails only for a type with a broken `Serialize`.
    bincode::serialize(value).expect("wire types always encode")
}

/// Decodes exactly one value: bytes left over are an error.
pub fn decode<T: DeserializeOwned>(bytes: &[u8]) -> Result<T, String> {
    use bincode::Options;
    // The library applies no size limit to bytes already in memory, so it is checked here.
    if bytes.len() > MAX_BYTES {
        return Err(format!("{} bytes is more than the limit of {MAX_BYTES}", bytes.len()));
    }
    // The same format as `bincode::serialize`, and it refuses bytes left over.
    bincode::options().with_fixint_encoding().deserialize(bytes).map_err(|error| error.to_string())
}
