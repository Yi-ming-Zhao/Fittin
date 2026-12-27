//! The text of an answer as blocks a screen can draw. Models write Markdown.
//!
//! No picture is ever loaded and no HTML is read as such: both would let an answer reach
//! out to the web on its own. A picture becomes its description, HTML stays text.

use pulldown_cmark::{Event, HeadingLevel, Options, Parser, Tag, TagEnd};

#[derive(Debug, Clone, PartialEq)]
pub struct Block {
    pub kind: Kind,
    /// Inside a quote.
    pub quoted: bool,
    pub spans: Vec<Span>,
}

#[derive(Debug, Clone, PartialEq)]
pub enum Kind {
    Text,
    /// From 1, the largest.
    Heading(u8),
    /// An entry of a list, `depth` lists deep from 0, with its number in a numbered one.
    Item {
        depth: u8,
        number: Option<u32>,
    },
    /// More of the list entry before it.
    More {
        depth: u8,
    },
    Code,
    Rule,
    Table(Vec<Row>),
}

/// A row of a table: the text of each cell. The first one is the head.
pub type Row = Vec<Vec<Span>>;

#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct Span {
    pub text: String,
    pub bold: bool,
    pub italic: bool,
    pub struck: bool,
    pub code: bool,
    /// Only `https://`, `http://` and `mailto:`.
    pub link: Option<String>,
}

#[derive(Default)]
struct Reading {
    blocks: Vec<Block>,
    spans: Vec<Span>,
    bold: u32,
    italic: u32,
    struck: u32,
    link: Option<String>,
    quotes: u32,
    /// For each list that is open: the number of the next entry.
    lists: Vec<Option<u32>>,
    /// The entry that is open has had its first block.
    begun: Vec<bool>,
    kind: Option<Kind>,
    table: Vec<Row>,
}

/// Reads the text. `more`: it is still being written, so a mark at its end that is not
/// closed yet counts as closed and the text does not jump when it is.
pub fn read(text: &str, more: bool) -> Vec<Block> {
    let closed;
    let text = if more {
        closed = close(text);
        &closed
    } else {
        text
    };
    let options = Options::ENABLE_TABLES | Options::ENABLE_STRIKETHROUGH;
    let mut reading = Reading::default();
    for event in Parser::new_ext(text, options) {
        reading.event(event);
    }
    reading.flush();
    reading.blocks
}

/// The plain words, to copy and for a screen reader.
pub fn plain(blocks: &[Block]) -> String {
    let words = |spans: &[Span]| spans.iter().map(|span| span.text.as_str()).collect::<String>();
    let lines = blocks.iter().filter_map(|block| {
        Some(match &block.kind {
            Kind::Rule => return None,
            Kind::Item { depth, number } => {
                let mark = number.map_or("•".to_string(), |number| format!("{number}."));
                format!("{}{mark} {}", "  ".repeat(usize::from(*depth)), words(&block.spans))
            }
            Kind::Table(rows) => {
                let row = |row: &Row| row.iter().map(|cell| words(cell)).collect::<Vec<_>>();
                rows.iter().map(|cells| row(cells).join("\t")).collect::<Vec<_>>().join("\n")
            }
            _ => words(&block.spans),
        })
    });
    lines.collect::<Vec<_>>().join("\n")
}

/// Closes a bold, a struck and a code mark that is open in the last paragraph.
fn close(text: &str) -> String {
    let paragraph = text.rfind("\n\n").map_or(text, |at| &text[at..]);
    let mut closed = text.trim_end().to_string();
    if paragraph.matches("```").count() % 2 == 1 {
        return closed;
    }
    // Half of a mark: `*` may become `**`.
    let bare = closed.trim_end_matches(['*', '`', '~', '_']).len();
    let marks = closed.split_off(bare);
    let open = |mark: &str| paragraph.matches(mark).count() % 2 == 1;
    let opens = |mark: &str| open(mark) && !marks.contains(mark);
    let code = paragraph.matches('`').count() % 2 == 1 && !marks.contains('`');
    // A mark at the very end either closes something, or opens nothing yet.
    if !marks.is_empty() && !open(&marks) {
        closed.push_str(&marks);
        return closed;
    }
    if code {
        closed.push('`');
    }
    for mark in ["**", "~~"] {
        if opens(mark) {
            closed.push_str(mark);
        }
    }
    closed
}

impl Reading {
    fn event(&mut self, event: Event<'_>) {
        match event {
            Event::Start(tag) => self.start(tag),
            Event::End(tag) => self.end(tag),
            Event::Text(text) | Event::Html(text) | Event::InlineHtml(text) => {
                self.span(&text, false);
            }
            Event::Code(text) => self.span(&text, true),
            Event::SoftBreak => self.span(" ", false),
            Event::HardBreak => self.span("\n", false),
            Event::Rule => {
                self.flush();
                self.push(Kind::Rule);
            }
            _ => {}
        }
    }

    fn start(&mut self, tag: Tag<'_>) {
        match tag {
            Tag::Strong => self.bold += 1,
            Tag::Emphasis => self.italic += 1,
            Tag::Strikethrough => self.struck += 1,
            Tag::Link { dest_url, .. } => self.link = safe(&dest_url),
            Tag::Heading { level, .. } => {
                self.flush();
                self.kind = Some(Kind::Heading(match level {
                    HeadingLevel::H1 => 1,
                    HeadingLevel::H2 => 2,
                    _ => 3,
                }));
            }
            Tag::CodeBlock(_) => {
                self.flush();
                self.kind = Some(Kind::Code);
            }
            Tag::BlockQuote(_) => {
                self.flush();
                self.quotes += 1;
            }
            Tag::List(first) => {
                self.flush();
                self.lists.push(first.map(|first| first.min(u64::from(u32::MAX)) as u32));
            }
            Tag::Item => {
                self.flush();
                self.begun.push(false);
            }
            Tag::Paragraph | Tag::HtmlBlock => self.flush(),
            Tag::Table(_) => {
                self.flush();
                self.table.clear();
            }
            Tag::TableHead | Tag::TableRow => self.table.push(Vec::new()),
            _ => {}
        }
    }

    fn end(&mut self, tag: TagEnd) {
        match tag {
            TagEnd::Strong => self.bold -= 1,
            TagEnd::Emphasis => self.italic -= 1,
            TagEnd::Strikethrough => self.struck -= 1,
            TagEnd::Link => self.link = None,
            TagEnd::BlockQuote(_) => {
                self.flush();
                self.quotes -= 1;
            }
            TagEnd::List(_) => {
                self.flush();
                self.lists.pop();
            }
            TagEnd::Item => {
                // An entry without a word still has its number.
                if self.begun.last() == Some(&false) {
                    self.push_text();
                }
                self.begun.pop();
            }
            TagEnd::TableCell => {
                let cell = std::mem::take(&mut self.spans);
                if let Some(row) = self.table.last_mut() {
                    row.push(cell);
                }
            }
            TagEnd::Table => {
                let table = std::mem::take(&mut self.table);
                self.push(Kind::Table(table));
            }
            TagEnd::Heading(_) | TagEnd::CodeBlock | TagEnd::Paragraph | TagEnd::HtmlBlock => {
                self.flush();
            }
            _ => {}
        }
    }

    fn span(&mut self, text: &str, code: bool) {
        let next = Span {
            text: String::new(),
            bold: self.bold > 0,
            italic: self.italic > 0,
            struck: self.struck > 0,
            code,
            link: self.link.clone(),
        };
        let same = |last: &Span| Span { text: String::new(), ..last.clone() } == next;
        match self.spans.last_mut().filter(|last| same(last)) {
            Some(last) => last.text.push_str(text),
            None => self.spans.push(Span { text: text.to_string(), ..next }),
        }
    }

    /// Ends the block that is being read, if it has any words.
    fn flush(&mut self) {
        if self.spans.is_empty() {
            self.kind = None;
            return;
        }
        self.push_text();
    }

    fn push_text(&mut self) {
        let depth = self.lists.len().saturating_sub(1).min(8) as u8;
        let kind = match (self.kind.take(), self.begun.last_mut()) {
            (Some(kind), _) => kind,
            (None, Some(begun)) if !*begun => {
                *begun = true;
                let number = self.lists.last_mut().and_then(Option::as_mut);
                let number = number.map(|next| {
                    *next += 1;
                    *next - 1
                });
                Kind::Item { depth, number }
            }
            (None, Some(_)) => Kind::More { depth },
            (None, None) => Kind::Text,
        };
        self.push(kind);
    }

    fn push(&mut self, kind: Kind) {
        let mut spans = std::mem::take(&mut self.spans);
        if kind == Kind::Code
            && let Some(last) = spans.last_mut()
        {
            last.text.truncate(last.text.trim_end_matches('\n').len());
        }
        self.blocks.push(Block { kind, quoted: self.quotes > 0, spans });
    }
}

fn safe(link: &str) -> Option<String> {
    let lower = link.to_ascii_lowercase();
    let known = ["https://", "http://", "mailto:"].iter().any(|start| lower.starts_with(start));
    known.then(|| link.to_string())
}
