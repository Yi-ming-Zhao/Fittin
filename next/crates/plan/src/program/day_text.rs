//! A training day as text: one exercise on a line, then its sets.
//!
//! ```text
//! Squat: wu 1x5 50%, 1x1 @8, 4x3 -10%
//! Bench Press: 3x5 w
//! Dip
//! ```
//!
//! An exercise without sets takes them from its track. What an exercise is called, and
//! which one is meant, is up to the caller.

use super::sets::{self, SetGroup, TextError, TextProblem};

/// One line that names an exercise.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Line {
    /// Which line of the text, counted from 1.
    pub number: usize,
    /// In which column the name starts, counted from 1.
    pub column: usize,
    pub name: String,
    pub groups: Vec<SetGroup>,
}

/// Why a line cannot be read. The columns are those of the line.
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
#[error("line {line}, column {}: {}", error.column, error.problem)]
pub struct LineError {
    /// Counted from 1.
    pub line: usize,
    pub error: TextError,
}

/// The text of a day. [`parse_day`] reads it back.
pub fn print_day<'a>(slots: impl Iterator<Item = (&'a str, &'a [SetGroup])>) -> String {
    let line = |(name, groups): (&str, &[SetGroup])| match groups {
        [] if !name.contains(COLONS) && sets::parse(name).is_err() => name.to_string(),
        // With a colon the name is not taken for sets.
        [] => format!("{name}:"),
        groups => format!("{name}: {}", sets::print(groups)),
    };
    slots.map(line).collect::<Vec<_>>().join("\n")
}

const COLONS: [char; 2] = [':', '：'];

/// Reads a day. Empty lines are left out.
pub fn parse_day(text: &str) -> Result<Vec<Line>, LineError> {
    let lines = text.lines().zip(1..).filter(|(line, _)| !line.trim().is_empty());
    lines
        .map(|(line, number)| {
            parse_line(line, number).map_err(|error| LineError { line: number, error })
        })
        .collect()
}

fn parse_line(line: &str, number: usize) -> Result<Line, TextError> {
    let (name, groups) = match line.char_indices().rfind(|(_, c)| COLONS.contains(c)) {
        Some((at, colon)) => (&line[..at], Some(&line[at + colon.len_utf8()..])),
        None => (line, None),
    };
    let column = 1 + name.chars().take_while(|c| c.is_whitespace()).count();
    // "3x5 80%" on its own is sets without an exercise, not an exercise of that name.
    if name.trim().is_empty() || groups.is_none() && sets::parse(name).is_ok() {
        return Err(TextError { group: 0, column, problem: TextProblem::NoExercise });
    }
    let groups = match groups {
        Some(text) if !text.trim().is_empty() => {
            let before = name.chars().count() + 1;
            sets::parse(text)
                .map_err(|error| TextError { column: error.column + before, ..error })?
        }
        _ => Vec::new(),
    };
    Ok(Line { number, column, name: name.trim().to_string(), groups })
}
