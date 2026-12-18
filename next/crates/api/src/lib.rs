//! `fittin-api`: the only door into the core.
//!
//! The app sends one [`Request`] and gets one [`Response`], both as bytes, through
//! [`Core::handle`]. The shells around this crate only move those bytes: `fittin-ffi` on
//! phones and desktops, `fittin-web` in a browser worker. Nothing else is exported to the app.

pub mod wire;

use std::path::Path;

use fittin_core::{Mass, Rack};
use fittin_plan::builtin;
use fittin_store::{Store, StoreError};

pub use wire::{
    About, BarLoad, Failure, PlanName, PlateCount, Request, Response, Settings, Weight, WeightUnit,
};

/// Milliseconds since 1970. Passed in because a browser has no system clock for Rust.
pub type Clock = fn() -> f64;

const UNIT: &str = "unit";
/// Which app version last wrote the built-in plans into the database.
const BUILT_IN_PLANS: &str = "built_in_plans";
const VERSION: &str = env!("CARGO_PKG_VERSION");

#[derive(Debug)]
pub struct Core {
    store: Store,
    now: Clock,
}

impl Core {
    pub fn open(path: impl AsRef<Path>, now: Clock) -> Result<Self, Failure> {
        Self::start(Store::open(path)?, now)
    }

    /// A private database that is gone when the core is dropped.
    pub fn in_memory(now: Clock) -> Result<Self, Failure> {
        Self::start(Store::open_in_memory()?, now)
    }

    fn start(store: Store, now: Clock) -> Result<Self, Failure> {
        let mut core = Self { store, now };
        if core.store.setting(BUILT_IN_PLANS)?.as_deref() != Some(VERSION) {
            let plans =
                builtin::all().map_err(|error| Failure::Bug { detail: error.to_string() })?;
            for plan in &plans {
                core.store.save_template(plan, true, core.now_ms())?;
            }
            // Written last, so a stop in the middle repeats the work next time.
            core.store.set_setting(BUILT_IN_PLANS, VERSION, core.now_ms())?;
        }
        Ok(core)
    }

    /// Answers encoded bytes with encoded bytes. Bytes that are not a request get
    /// [`Failure::BadRequest`].
    pub fn handle(&mut self, request: &[u8]) -> Vec<u8> {
        let response = match wire::decode::<Request>(request) {
            Ok(request) => self.answer(request),
            Err(detail) => Response::Failed(Failure::BadRequest { detail }),
        };
        wire::encode(&response)
    }

    pub fn answer(&mut self, request: Request) -> Response {
        self.try_answer(request).unwrap_or_else(Response::Failed)
    }

    fn try_answer(&mut self, request: Request) -> Result<Response, Failure> {
        Ok(match request {
            Request::About => Response::About(About {
                version: VERSION.to_string(),
                schema: self.store.schema_version()? as u32,
                plans: self
                    .store
                    .template_names()?
                    .into_iter()
                    .map(|(id, name)| PlanName { id, name })
                    .collect(),
            }),
            Request::Settings => Response::Settings(self.settings()?),
            Request::SetUnit { unit } => {
                let now = self.now_ms();
                self.store.set_setting(UNIT, unit_text(unit), now)?;
                Response::Settings(self.settings()?)
            }
            Request::LoadBar { wanted } => Response::BarLoad(load_bar(wanted)?),
        })
    }

    fn settings(&self) -> Result<Settings, Failure> {
        let unit = match self.store.setting(UNIT)?.as_deref() {
            None | Some("kg") => WeightUnit::Kg,
            Some("lbs") => WeightUnit::Lbs,
            Some(other) => {
                return Err(Failure::Storage { detail: format!("unknown unit setting {other:?}") });
            }
        };
        Ok(Settings { unit })
    }

    fn now_ms(&self) -> i64 {
        (self.now)() as i64
    }
}

fn unit_text(unit: WeightUnit) -> &'static str {
    match unit {
        WeightUnit::Kg => "kg",
        WeightUnit::Lbs => "lbs",
    }
}

fn load_bar(wanted: Weight) -> Result<BarLoad, Failure> {
    let unit = core_unit(wanted.unit);
    let mass = Mass::from_f64(wanted.value, unit).ok_or_else(|| Failure::BadRequest {
        detail: format!("{} is not a weight", wanted.value),
    })?;
    let rack = match wanted.unit {
        WeightUnit::Kg => Rack::standard_kg(),
        WeightUnit::Lbs => Rack::standard_lb(),
    };
    let loaded = rack.nearest(mass);
    Ok(BarLoad {
        wanted: weight(mass.to_weight(unit)),
        total: weight(loaded.total.to_weight(unit)),
        bar: weight(rack.bar()),
        per_side: loaded
            .per_side
            .iter()
            .map(|&(plate, count)| PlateCount { plate: weight(plate), count })
            .collect(),
    })
}

fn core_unit(unit: WeightUnit) -> fittin_core::WeightUnit {
    match unit {
        WeightUnit::Kg => fittin_core::WeightUnit::Kg,
        WeightUnit::Lbs => fittin_core::WeightUnit::Lbs,
    }
}

fn weight(weight: fittin_core::Weight) -> Weight {
    let unit = match weight.unit() {
        fittin_core::WeightUnit::Kg => WeightUnit::Kg,
        fittin_core::WeightUnit::Lbs => WeightUnit::Lbs,
    };
    Weight { value: weight.value(), unit }
}

impl From<StoreError> for Failure {
    fn from(error: StoreError) -> Self {
        Self::Storage { detail: error.to_string() }
    }
}
