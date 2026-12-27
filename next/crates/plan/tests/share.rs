//! Plan codes: what 1.6 made can be read, and the limits are those of 1.6.

use std::io::{Read, Write};

use base64::Engine;
use base64::engine::general_purpose::{STANDARD, URL_SAFE};
use fittin_plan::program::from_v1::{Converted, Lost, convert};
use fittin_plan::program::share::{
    CodeProblem, MAX_JSON, MAX_TEXT, MAX_ZIPPED, PREFIX, Shared, code_of, code_of_built_in,
    code_of_template,
};
use fittin_plan::program::{Program, Text, share};
use fittin_plan::{builtin, encode};
use flate2::Compression;
use flate2::read::GzDecoder;
use flate2::write::GzEncoder;

fn gzip(json: &str) -> Vec<u8> {
    let mut gzip = GzEncoder::new(Vec::new(), Compression::default());
    gzip.write_all(json.as_bytes()).unwrap();
    gzip.finish().unwrap()
}

fn code(json: &str) -> String {
    format!("{PREFIX}{}", URL_SAFE.encode(gzip(json)))
}

/// The program in a code.
fn read(code: &str) -> Result<Converted, CodeProblem> {
    share::read(code).map(|shared| match shared {
        Shared::Program(program) => program,
        Shared::BuiltIn(id) => panic!("the code names {id}"),
    })
}

fn problem(code: &str) -> CodeProblem {
    read(code).unwrap_err()
}

#[test]
fn every_built_in_plan_goes_into_a_code_as_1x_has_it_and_comes_back() {
    for template in builtin::all().unwrap() {
        let code = code_of_template(&template).unwrap();
        assert!(code.starts_with(PREFIX));
        assert_eq!(read(&code).unwrap(), convert(&template), "{}", template.id);
        // The same plan always has the same code.
        assert_eq!(code_of_template(&template).unwrap(), code);
    }
}

#[test]
fn a_code_that_the_dart_app_made_is_read() {
    // `ExportService.exportTemplateToSharePayload` of 1.6.0 for a plan of one exercise.
    let code = include_str!("fixtures/share_1_6.txt");
    let program = read(code).unwrap().program;
    assert_eq!(program.name.text, "Two Day Squat");
    let days: Vec<&str> =
        program.blocks[0].weeks[0].days.iter().map(|day| day.name.text.as_str()).collect();
    assert_eq!(days, ["Heavy", "Light"]);
}

#[test]
fn a_code_is_read_however_it_was_copied() {
    let template = &builtin::all().unwrap()[0];
    let json = encode(template);
    let expected = convert(template);
    let zipped = gzip(&json);
    let standard = STANDARD.encode(&zipped);
    assert!(standard.contains(['+', '/']), "the alphabets differ here");
    let safe = URL_SAFE.encode(&zipped);
    let wrapped: Vec<String> = code(&json)
        .as_bytes()
        .chunks(76)
        .map(|line| String::from_utf8_lossy(line).into())
        .collect();
    for text in [
        safe.clone(),
        safe.trim_end_matches('=').to_string(),
        standard,
        format!("  {PREFIX}{safe}\n"),
        wrapped.join("\r\n "),
        // Not zipped at all.
        URL_SAFE.encode(&json),
    ] {
        assert_eq!(read(&text), Ok(expected.clone()), "{}", &text[..40]);
    }
}

#[test]
fn what_1x_had_and_a_program_has_not_is_told() {
    let mut template = builtin::all().unwrap().remove(0);
    template.phases[0].workouts[0].exercises[0].stages[0].sets[0].target_reps = 1_000_000;
    let converted = read(&code_of_template(&template).unwrap()).unwrap();
    assert_eq!(converted, convert(&template));
    assert!(converted.notes.iter().any(|note| note.what == Lost::Reps), "{:?}", converted.notes);
}

#[test]
fn a_short_code_names_a_built_in_plan() {
    let code = code_of_built_in("gzclp-4day-12week");
    assert_eq!(code, "fittin-plan:@gzclp-4day-12week");
    let named = Shared::BuiltIn("gzclp-4day-12week".into());
    for text in [code.as_str(), " fittin-plan:@gzclp-\n4day-12week ", "@gzclp-4day-12week"] {
        assert_eq!(share::read(text), Ok(named.clone()), "{text}");
    }
}

fn program() -> Program {
    convert(&builtin::all().unwrap()[0]).program
}

#[test]
fn a_program_of_2_0_comes_back_whole() {
    let mut program = program();
    program.name.translations.insert("zh".into(), "计划".into());
    let code = code_of(&program).unwrap();
    let back = read(&code).unwrap();
    assert_eq!((back.program, back.notes), (program, vec![]));
}

#[test]
fn a_text_that_is_no_plan_says_why() {
    let bad = |text: &str| CodeProblem::BadPlan(text.into());
    for text in ["", "fittin-plan:", "hello", "fittin-plan:%%%", "https://example.com/plan"] {
        assert_eq!(problem(text), CodeProblem::NotACode, "{text}");
    }
    for json in ["", "[]", "3", "{", "\"plan\""] {
        assert_eq!(problem(&code(json)), CodeProblem::NotACode, "{json}");
    }
    // Cut off while copying.
    let whole = code(&encode(&builtin::all().unwrap()[0]));
    assert_eq!(problem(&whole[..whole.len() - 40]), CodeProblem::NotACode);

    assert!(matches!(problem(&code("{\"name\":3}")), CodeProblem::BadPlan(_)));
    let mut template = builtin::all().unwrap().remove(0);
    template.name.clear();
    let unnamed = code_of_template(&template).unwrap();
    assert_eq!(problem(&unnamed), bad("Template name is required."));
    let empty = Program { blocks: vec![], ..program() };
    assert_eq!(
        problem(&code_of(&empty).unwrap()),
        bad("program: there must be from 1 to 50 blocks")
    );
    assert!(matches!(problem(&code("{\"fittinProgram\":2}")), CodeProblem::BadPlan(_)));
    assert_eq!(problem(&code("{\"fittinProgram\":3,\"plan\":[]}")), CodeProblem::Newer);

    let said = [CodeProblem::NotACode, CodeProblem::TooLarge, CodeProblem::Newer, bad("x")];
    assert_eq!(
        said.map(|problem| problem.to_string()),
        [
            "this is not the code of a plan",
            "the plan is too large to share",
            "the plan was made with a newer version of the app",
            "the plan in the code is not complete: x",
        ]
    );
}

/// JSON of this many bytes that does not get smaller in a zip by much, or does.
fn json(bytes: usize, dense: bool) -> String {
    let mut state = 1_u64;
    let mut letter = || {
        state = state.wrapping_mul(6_364_136_223_846_793_005).wrapping_add(1);
        if dense { char::from(b' ' + 2 + ((state >> 33) % 90) as u8) } else { 'a' }
    };
    let text: String =
        (0..bytes - 2).map(|_| letter()).map(|c| if c == '\\' { 'b' } else { c }).collect();
    format!("\"{text}\"")
}

#[test]
fn the_limits_are_those_of_1x() {
    // Unpacked: one byte more is too much, however small the code is.
    assert_eq!(problem(&code(&json(MAX_JSON, false))), CodeProblem::NotACode);
    assert_eq!(problem(&code(&json(MAX_JSON + 1, false))), CodeProblem::TooLarge);
    // The text itself, without the prefix.
    let long = "A".repeat(MAX_TEXT);
    assert_eq!(problem(&format!("{PREFIX}{long}")), CodeProblem::NotACode);
    assert_eq!(problem(&format!("{PREFIX}{long}A")), CodeProblem::TooLarge);
    // The largest zip is exactly the longest text.
    assert_eq!(MAX_ZIPPED.div_ceil(3) * 4, MAX_TEXT);

    // What nobody could read back is not given out.
    let described = |text: String| {
        let mut program = program();
        program.description = Text::plain(text);
        code_of(&program)
    };
    assert_eq!(described("a".repeat(MAX_JSON)), Err(CodeProblem::TooLarge));
    // The longest plan and the largest zip still go out, and come back.
    let zipped = |code: &str| URL_SAFE.decode(&code[PREFIX.len()..]).unwrap();
    let mut plain = Vec::new();
    let one = zipped(&described("a".into()).unwrap());
    GzDecoder::new(one.as_slice()).read_to_end(&mut plain).unwrap();
    let longest = "a".repeat(MAX_JSON - plain.len() + 1);
    let back = read(&described(longest.clone()).unwrap()).unwrap().program;
    assert_eq!(back.description.text, longest);
    assert_eq!(described(longest + "a"), Err(CodeProblem::TooLarge));

    let dense = json(130_000, true);
    let size = |length: usize| described(dense[..length].into()).map(|code| zipped(&code).len());
    let (mut fits, mut too_long) = (90_000_usize, 130_000);
    while too_long - fits > 1 {
        let middle = fits.midpoint(too_long);
        if size(middle).is_ok() { fits = middle } else { too_long = middle }
    }
    let largest = (fits - 6..fits + 6).filter_map(|length| size(length).ok()).max();
    assert_eq!(largest, Some(MAX_ZIPPED));
    assert_eq!(described(json(130_000, true)), Err(CodeProblem::TooLarge));
    let program = read(&described(json(90_000, true)).unwrap()).unwrap().program;
    assert_eq!(program.description.text, json(90_000, true));
}
