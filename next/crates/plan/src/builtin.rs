//! Built-in plan catalog, embedded at build time from `assets/plans/`.
//! (At the switch these JSON files move into this crate.)

use crate::{DecodeError, PlanTemplate, decode};

macro_rules! plan_file {
    ($file:literal) => {
        include_str!(concat!(env!("CARGO_MANIFEST_DIR"), "/../../../assets/plans/", $file))
    };
}

/// `(file name, JSON text)` for every built-in plan.
pub const BUILT_IN: [(&str, &str); 5] = [
    ("gzclp_4day_12week.json", plan_file!("gzclp_4day_12week.json")),
    ("jacked_and_tan_2_0.json", plan_file!("jacked_and_tan_2_0.json")),
    ("powerbuilding_4day_12week.json", plan_file!("powerbuilding_4day_12week.json")),
    ("shenshi_five_day_split.json", plan_file!("shenshi_five_day_split.json")),
    ("tsa_intermediate_approach_2_0.json", plan_file!("tsa_intermediate_approach_2_0.json")),
];

/// Decodes all built-in plans.
pub fn all() -> Result<Vec<PlanTemplate>, DecodeError> {
    BUILT_IN.iter().map(|(_, json)| decode(json)).collect()
}
