//! Plans as codes to send to someone, on paper or as a QR code.
//!
//! The envelope is that of 1.x (`lib/src/application/services/export_service.dart`), with
//! its limits: `fittin-plan:`, then gzipped JSON as base64url. Inside is a 1.x template,
//! which the 1.x app reads too, or a program of 2.0, which has a mark of its own.
//!
//! No built-in plan fits in a QR code that way. Whoever scans one has the same plans, so
//! there is a short code that only names it: `fittin-plan:@gzclp-4day-12week`.

use std::io::{Read, Write};

use base64::Engine;
use base64::alphabet::URL_SAFE;
use base64::engine::{DecodePaddingMode, GeneralPurpose, GeneralPurposeConfig};
use flate2::read::GzDecoder;
use flate2::{Compression, GzBuilder};
use serde::{Deserialize, Serialize};
use serde_json::Value;

use super::check::check;
use super::from_v1::{Converted, convert};
use super::model::Program;
use crate::PlanTemplate;

pub const PREFIX: &str = "fittin-plan:";
pub const MAX_TEXT: usize = 128 * 1024;
/// As base64 this is exactly the longest text.
pub const MAX_ZIPPED: usize = 96 * 1024;
pub const MAX_JSON: usize = 512 * 1024;
/// The most bytes a QR code holds.
pub const MAX_QR: usize = 2953;

/// Stands before the id of a built-in plan. Base64 does not have this sign.
const BUILT_IN: char = '@';

/// The version of the program model that a code of this app has.
const VERSION: u32 = 2;

/// What is in the code of a 2.0 program. A 1.x template has no `fittinProgram`.
#[derive(Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
struct Body<P> {
    fittin_program: u32,
    program: P,
}

/// Why a text is not a plan that can be read.
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
pub enum CodeProblem {
    #[error("this is not the code of a plan")]
    NotACode,
    #[error("the plan is too large to share")]
    TooLarge,
    #[error("the plan was made with a newer version of the app")]
    Newer,
    #[error("the plan in the code is not complete: {0}")]
    BadPlan(String),
}

/// What a code has in it.
#[derive(Debug, Clone, PartialEq)]
pub enum Shared {
    /// The id of a plan that comes with the app.
    BuiltIn(String),
    Program(Converted),
}

/// The short code of a plan that comes with the app.
pub fn code_of_built_in(id: &str) -> String {
    format!("{PREFIX}{BUILT_IN}{id}")
}

/// The code of a plan as 1.x has it.
pub fn code_of_template(template: &PlanTemplate) -> Result<String, CodeProblem> {
    pack(&crate::encode(template))
}

pub fn code_of(program: &Program) -> Result<String, CodeProblem> {
    let shared = Body { fittin_program: VERSION, program };
    pack(&serde_json::to_string(&shared).expect("programs always serialize"))
}

/// The plan in a code. A program has no problems then. The prefix may be missing, and what
/// a chat app does to long lines is undone.
pub fn read(code: &str) -> Result<Shared, CodeProblem> {
    let code: String = code.split_whitespace().collect();
    let payload = code.strip_prefix(PREFIX).unwrap_or(&code);
    match payload.strip_prefix(BUILT_IN) {
        Some(id) => Ok(Shared::BuiltIn(id.to_string())),
        None => read_program(payload).map(Shared::Program),
    }
}

fn read_program(payload: &str) -> Result<Converted, CodeProblem> {
    let json: Value =
        serde_json::from_slice(&unpack(payload)?).map_err(|_| CodeProblem::NotACode)?;
    let converted = match json.get("fittinProgram") {
        None => of_template(json)?,
        Some(version) if version.as_u64() > Some(VERSION.into()) => return Err(CodeProblem::Newer),
        Some(_) => {
            let shared: Body<Program> = serde_json::from_value(json).map_err(bad)?;
            Converted { program: shared.program, notes: Vec::new() }
        }
    };
    match check(&converted.program).first() {
        Some(problem) => Err(bad(problem)),
        None => Ok(converted),
    }
}

fn bad(problem: impl ToString) -> CodeProblem {
    CodeProblem::BadPlan(problem.to_string())
}

fn of_template(json: Value) -> Result<Converted, CodeProblem> {
    if !json.is_object() {
        return Err(CodeProblem::NotACode);
    }
    let template: PlanTemplate = serde_json::from_value(json).map_err(bad)?;
    match crate::validate(&template).into_iter().next() {
        Some(issue) => Err(bad(issue.message)),
        None => Ok(convert(&template)),
    }
}

/// Reads padded and unpadded codes.
const BASE64: GeneralPurpose = GeneralPurpose::new(
    &URL_SAFE,
    GeneralPurposeConfig::new()
        .with_decode_padding_mode(DecodePaddingMode::Indifferent)
        .with_decode_allow_trailing_bits(true),
);

fn pack(json: &str) -> Result<String, CodeProblem> {
    if json.len() > MAX_JSON {
        return Err(CodeProblem::TooLarge);
    }
    // No time and no name, so that the same plan always has the same code.
    let mut gzip = GzBuilder::new().write(Vec::new(), Compression::best());
    let zipped = gzip.write_all(json.as_bytes()).and_then(|()| gzip.finish());
    let zipped = zipped.expect("writing to memory does not fail");
    if zipped.len() > MAX_ZIPPED {
        return Err(CodeProblem::TooLarge);
    }
    Ok(format!("{PREFIX}{}", BASE64.encode(zipped)))
}

fn unpack(payload: &str) -> Result<Vec<u8>, CodeProblem> {
    if payload.len() > MAX_TEXT {
        return Err(CodeProblem::TooLarge);
    }
    // Old codes use the other alphabet of base64.
    let payload = payload.replace('+', "-").replace('/', "_");
    let bytes = BASE64.decode(payload).map_err(|_| CodeProblem::NotACode)?;
    if !bytes.starts_with(&[0x1f, 0x8b]) {
        return Ok(bytes);
    }
    // A small code can unpack into gigabytes, so reading stops just behind the limit.
    let mut json = Vec::new();
    let read = GzDecoder::new(bytes.as_slice()).take(MAX_JSON as u64 + 1).read_to_end(&mut json);
    read.map_err(|_| CodeProblem::NotACode)?;
    if json.len() > MAX_JSON { Err(CodeProblem::TooLarge) } else { Ok(json) }
}
