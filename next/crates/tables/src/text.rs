/// A quotation mark that is never closed: the rest of the text would be one cell.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Unclosed;

/// The cells of CSV text, or of text with tabs, as a spreadsheet copies it. Rows without
/// anything in them are left out, and so are spaces around a cell.
pub fn cells(text: &str) -> Result<Vec<Vec<String>>, Unclosed> {
    let text = text.strip_prefix('\u{feff}').unwrap_or(text);
    let separator = if text.contains('\t') { '\t' } else { ',' };
    let mut rows = vec![vec![String::new()]];
    let mut quoted = false;
    let mut chars = text.chars().peekable();
    while let Some(c) = chars.next() {
        let row = rows.last_mut().expect("there is always a row");
        let cell = row.last_mut().expect("there is always a cell");
        match c {
            // Two in a quoted cell stand for one.
            '"' if quoted && chars.next_if_eq(&'"').is_some() => cell.push('"'),
            '"' => quoted = !quoted,
            _ if quoted => cell.push(c),
            _ if c == separator => row.push(String::new()),
            '\n' => rows.push(vec![String::new()]),
            _ => cell.push(c),
        }
    }
    if quoted {
        return Err(Unclosed);
    }
    for cell in rows.iter_mut().flatten() {
        *cell = cell.trim().to_string();
    }
    rows.retain(|row| row.iter().any(|cell| !cell.is_empty()));
    Ok(rows)
}
