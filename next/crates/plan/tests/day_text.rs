//! The text form of a day: an exercise and its sets on each line.

use fittin_plan::program::day_text::{Line, parse_day, print_day};
use fittin_plan::program::sets::parse;
use fittin_plan::program::{SetGroup, TextProblem};

fn line(number: usize, column: usize, name: &str, sets: &str) -> Line {
    let groups = if sets.is_empty() { vec![] } else { parse(sets).unwrap() };
    Line { number, column, name: name.into(), groups }
}

#[test]
fn a_day_is_read_line_by_line() {
    let day = "Squat: wu 1x5 50%, 1x1 @8, 4x3 -10%\n\n  Bench Press :3x5 w\r\nDip\nRow:\n深蹲：3x5";
    assert_eq!(
        parse_day(day).unwrap(),
        [
            line(1, 1, "Squat", "wu 1x5 50%, 1x1 @8, 4x3 -10%"),
            line(3, 3, "Bench Press", "3x5 w"),
            line(4, 1, "Dip", ""),
            line(5, 1, "Row", ""),
            line(6, 1, "深蹲", "3x5"),
        ]
    );
    assert_eq!(parse_day("").unwrap(), []);
    assert_eq!(parse_day(" \n\n").unwrap(), []);
}

#[test]
fn a_printed_day_reads_back_the_same() {
    let slots: [(&str, Vec<SetGroup>); 6] = [
        ("Squat", parse("wu 1x5 50%, 1x1 @8, 4x3 -10%").unwrap()),
        ("Dip", vec![]),
        // Names that look like something else.
        ("Curl: slow", vec![]),
        ("Curl: slow", parse("3x10 w").unwrap()),
        ("弯举：慢", vec![]),
        ("5x5", vec![]),
    ];
    let text = print_day(slots.iter().map(|(name, groups)| (*name, groups.as_slice())));
    assert_eq!(
        text,
        "Squat: wu 1x5 50%, 1x1 @8, 4x3 -10%\nDip\nCurl: slow:\nCurl: slow: 3x10 w\n弯举：慢:\n5x5:"
    );
    let read = parse_day(&text).unwrap();
    assert_eq!(read.len(), slots.len());
    for (line, (name, groups)) in read.iter().zip(&slots) {
        assert_eq!((line.name.as_str(), &line.groups), (*name, groups));
    }
    assert_eq!(print_day(std::iter::empty()), "");
}

#[test]
fn a_problem_has_its_line_and_column() {
    let not_load = |text: &str| TextProblem::NotALoad(text.into());
    let cases = [
        ("Squat: 3x5\n\nBench: 3x5 85", 3, 12, 1, not_load("85")),
        ("Squat: 3x5, 2x2 9", 1, 17, 2, not_load("9")),
        ("深蹲：3x5 9", 1, 8, 1, not_load("9")),
        ("Squat: 3x5,", 1, 12, 2, TextProblem::Empty),
        ("Squat\n : 3x5", 2, 2, 0, TextProblem::NoExercise),
        ("  3x5 80%", 1, 3, 0, TextProblem::NoExercise),
    ];
    for (text, line, column, group, problem) in cases {
        let error = parse_day(text).unwrap_err();
        let at = (error.line, error.error.column, error.error.group);
        assert_eq!(at, (line, column, group), "{text:?}");
        assert_eq!(error.error.problem, problem, "{text:?}");
    }
    assert_eq!(
        parse_day("Dip\n3x5").unwrap_err().to_string(),
        "line 2, column 1: the name of an exercise goes before the sets, with a colon after it"
    );
}
