//! The QR code of a plan, read as a camera reads it.

mod common;

use common::core;
use fittin_api::wire::{QrCode, Request, Response};

fn qr(text: &str) -> QrCode {
    match core().answer(Request::QrCode { text: text.into() }) {
        Response::QrCode(code) => code,
        other => panic!("{other:?}"),
    }
}

/// The text in a picture of the code, with its margin and squares of 3 pixels.
fn scan(code: &QrCode) -> String {
    let (side, margin, pixels) = (code.size as usize, 4, 3);
    let dark = |x: usize, y: usize| {
        let square = |at: usize| (at / pixels).checked_sub(margin).filter(|at| *at < side);
        square(x).zip(square(y)).is_some_and(|(x, y)| code.dark[y * side + x])
    };
    let width = (side + 2 * margin) * pixels;
    let mut picture =
        rqrr::PreparedImage::prepare_from_greyscale(
            width,
            width,
            |x, y| {
                if dark(x, y) { 0 } else { 255 }
            },
        );
    let found = picture.detect_grids();
    assert_eq!(found.len(), 1);
    found[0].decode().unwrap().1
}

#[test]
fn a_camera_reads_the_text_back() {
    for text in ["fittin-plan:@gzclp-4day-12week", &format!("fittin-plan:{}", "aB3_".repeat(200))] {
        let code = qr(text);
        assert_eq!(code.dark.len(), (code.size * code.size) as usize);
        assert_eq!(scan(&code), text);
    }
    // A short code has large squares.
    assert_eq!(qr("fittin-plan:@gzclp-4day-12week").size, 25);
}

#[test]
fn a_text_that_is_too_long_is_refused() {
    let answer = core().answer(Request::QrCode { text: "x".repeat(2954) });
    assert!(matches!(answer, Response::Failed(_)), "{answer:?}");
    // The most a plan says fits.
    assert_eq!(qr(&"x".repeat(2953)).size, 177);
}
