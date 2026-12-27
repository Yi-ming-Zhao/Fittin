//! The text of an answer as blocks.

use fittin_agent::markdown::{Block, Kind, Span, plain, read};

fn span(text: &str) -> Span {
    Span { text: text.into(), ..Span::default() }
}

fn bold(text: &str) -> Span {
    Span { bold: true, ..span(text) }
}

fn block(kind: Kind, spans: Vec<Span>) -> Block {
    Block { kind, quoted: false, spans }
}

fn text(words: &str) -> Block {
    block(Kind::Text, vec![span(words)])
}

fn item(depth: u8, number: Option<u32>, words: &str) -> Block {
    block(Kind::Item { depth, number }, vec![span(words)])
}

#[test]
fn an_answer_becomes_blocks() {
    let answer = "# Squat\n\nYour squat **goes up**:\nfrom *164* to `174` kg.\n\n\
        ## Next\n\n- Keep the plan\n- Sleep\n  1. early\n  2. long\n\n  Every night.\n- Eat\n\n\
        ---\n\n#### Small\n\nLine one  \nline ~~two~~";
    let italic = Span { italic: true, ..span("164") };
    let code = Span { code: true, ..span("174") };
    let struck = Span { struck: true, ..span("two") };
    assert_eq!(
        read(answer, false),
        [
            block(Kind::Heading(1), vec![span("Squat")]),
            block(
                Kind::Text,
                vec![
                    span("Your squat "),
                    bold("goes up"),
                    span(": from "),
                    italic,
                    span(" to "),
                    code,
                    span(" kg."),
                ]
            ),
            block(Kind::Heading(2), vec![span("Next")]),
            item(0, None, "Keep the plan"),
            item(0, None, "Sleep"),
            item(1, Some(1), "early"),
            item(1, Some(2), "long"),
            block(Kind::More { depth: 0 }, vec![span("Every night.")]),
            item(0, None, "Eat"),
            block(Kind::Rule, vec![]),
            block(Kind::Heading(3), vec![span("Small")]),
            block(Kind::Text, vec![span("Line one\nline "), struck]),
        ]
    );
}

#[test]
fn a_numbered_list_starts_where_it_says() {
    assert_eq!(read("3. a\n4. b", false), [item(0, Some(3), "a"), item(0, Some(4), "b")]);
    // An entry without words, as while it is written.
    assert_eq!(
        read("1. a\n2.", false),
        [item(0, Some(1), "a"), block(Kind::Item { depth: 0, number: Some(2) }, vec![])]
    );
}

#[test]
fn a_table_is_rows_of_cells_with_the_head_first() {
    let table = "| Week | e1RM |\n| --- | ---: |\n| 1 | **170** kg |\n| 2 | |\n\nDone.";
    assert_eq!(
        read(table, false),
        [
            block(
                Kind::Table(vec![
                    vec![vec![span("Week")], vec![span("e1RM")]],
                    vec![vec![span("1")], vec![bold("170"), span(" kg")]],
                    vec![vec![span("2")], vec![]],
                ]),
                vec![]
            ),
            text("Done."),
        ]
    );
}

#[test]
fn a_mark_ends_where_it_is_closed_and_a_block_begins_a_new_one() {
    let struck = Span { struck: true, ..span("164") };
    assert_eq!(read("~~164~~ 174", false), [block(Kind::Text, vec![struck, span(" 174")])]);
    assert_eq!(
        read("- a\n  <div>b</div>", false),
        [item(0, None, "a"), block(Kind::More { depth: 0 }, vec![span("<div>b</div>")])]
    );
}

#[test]
fn quotes_and_code_keep_their_shape() {
    let quoted = Block { quoted: true, ..text("Slow is smooth.") };
    assert_eq!(read("> Slow is smooth.\n\nYes.", false), [quoted, text("Yes.")]);
    let code = block(Kind::Code, vec![span("Squat: 3x5\n  Row: 3x10")]);
    assert_eq!(read("```text\nSquat: 3x5\n  Row: 3x10\n```", false), [code]);
}

#[test]
fn nothing_reaches_out_to_the_web_on_its_own() {
    let answer = "![a chart](https://example.com/x.png) and [this](https://example.com/a), \
        [that](javascript:alert(1)), <b>bold</b>";
    let linked = Span { link: Some("https://example.com/a".into()), ..span("this") };
    assert_eq!(
        read(answer, false),
        [block(Kind::Text, vec![span("a chart and "), linked, span(", that, <b>bold</b>")])]
    );
    assert_eq!(read("<img src=x>\n", false), [text("<img src=x>\n")]);
}

#[test]
fn marks_that_are_not_closed_yet_do_not_flicker() {
    let so_far = |text: &str| read(text, true);
    let one = |spans: Vec<Span>| [block(Kind::Text, spans)];
    let code = |text: &str| Span { code: true, ..span(text) };
    assert_eq!(so_far("It **goes"), one(vec![span("It "), bold("goes")]));
    assert_eq!(so_far("It **"), one(vec![span("It")]));
    assert_eq!(so_far("It **goes*"), one(vec![span("It "), bold("goes")]));
    assert_eq!(so_far("It **goes**"), one(vec![span("It "), bold("goes")]));
    assert_eq!(so_far("It `17"), one(vec![span("It "), code("17")]));
    assert_eq!(so_far("It `17`"), one(vec![span("It "), code("17")]));
    assert_eq!(so_far("**a** and **b"), one(vec![bold("a"), span(" and "), bold("b")]));
    // Written in full, an open mark is only a mark.
    assert_eq!(read("It **goes", false), one(vec![span("It **goes")]));
    // The marks of an older paragraph do not count.
    assert_eq!(so_far("2 ** 3\n\n**a"), [text("2 ** 3"), one(vec![bold("a")])[0].clone()]);
    assert_eq!(so_far("```\na ** b"), [block(Kind::Code, vec![span("a ** b")])]);
}

#[test]
fn the_plain_words_can_be_copied() {
    let answer = "# Squat\n\nIt **goes up**.\n\n- a\n  1. b\n\n---\n\n| x | y |\n|-|-|\n| 1 | 2 |";
    assert_eq!(plain(&read(answer, false)), "Squat\nIt goes up.\n• a\n  1. b\nx\ty\n1\t2");
}
