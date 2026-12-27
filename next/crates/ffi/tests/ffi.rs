//! Calls the C functions the way Dart does.

use std::path::PathBuf;
use std::sync::{Condvar, Mutex, MutexGuard};
use std::time::Duration;

use fittin_api::wire::{Formula, decode, encode};
use fittin_api::{Failure, Request, Response, Settings, WeightUnit};
use fittin_ffi::{fittin_free, fittin_lent, fittin_send, fittin_start, fittin_stop};

/// The library has one core per process, so these tests take turns.
static TURN: Mutex<()> = Mutex::new(());
static INBOX: Mutex<Vec<(char, i32, Vec<u8>)>> = Mutex::new(Vec::new());
static ARRIVED: Condvar = Condvar::new();

fn receive(who: char, id: i32, data: *mut u8, len: i32) {
    // SAFETY: the library hands over `len` bytes at `data` until `fittin_free`.
    let copy = unsafe { std::slice::from_raw_parts(data, len as usize) }.to_vec();
    // SAFETY: given back once, with the length received.
    unsafe { fittin_free(data, len) };
    INBOX.lock().unwrap().push((who, id, copy));
    ARRIVED.notify_all();
}

extern "C" fn reply_a(id: i32, data: *mut u8, len: i32) {
    receive('a', id, data, len);
}

extern "C" fn reply_b(id: i32, data: *mut u8, len: i32) {
    receive('b', id, data, len);
}

/// A receiver that keeps the answers instead of giving them back.
static KEPT: Mutex<Vec<(usize, i32)>> = Mutex::new(Vec::new());
/// Its own signal: a condition variable may be used with one lock only.
static KEPT_ONE: Condvar = Condvar::new();

extern "C" fn reply_keeping(_id: i32, data: *mut u8, len: i32) {
    KEPT.lock().unwrap().push((data as usize, len));
    KEPT_ONE.notify_all();
}

#[test]
fn answers_are_counted_as_lent_until_they_are_given_back() {
    let _turn = turn();
    assert_eq!(fittin_lent(), 0);
    assert_eq!(start(&database("lent"), reply_keeping), 0);
    send(1, &Request::About);
    send(2, &Request::Settings);
    let kept = KEPT.lock().unwrap();
    let (mut kept, timeout) =
        KEPT_ONE.wait_timeout_while(kept, Duration::from_secs(20), |kept| kept.len() < 2).unwrap();
    assert!(!timeout.timed_out());
    assert_eq!(fittin_lent(), 2);
    for (position, (data, len)) in kept.drain(..).enumerate() {
        // SAFETY: what `reply_keeping` received, given back once.
        unsafe { fittin_free(data as *mut u8, len) };
        assert_eq!(fittin_lent(), 1 - position as i32);
    }
    fittin_stop();
}

fn turn() -> MutexGuard<'static, ()> {
    let turn = TURN.lock().unwrap_or_else(std::sync::PoisonError::into_inner);
    fittin_stop();
    INBOX.lock().unwrap().clear();
    assert_eq!(fittin_lent(), 0, "the test before this one leaked an answer");
    turn
}

fn database(name: &str) -> PathBuf {
    let dir = std::env::temp_dir().join(format!("fittin-ffi-{}-{name}", std::process::id()));
    let _ = std::fs::remove_dir_all(&dir);
    std::fs::create_dir_all(&dir).unwrap();
    dir.join("fittin.db")
}

fn start(path: &std::path::Path, reply: fittin_ffi::Reply) -> i32 {
    let path = path.to_str().unwrap().as_bytes();
    // SAFETY: a live slice and its length.
    unsafe { fittin_start(path.as_ptr(), path.len() as i32, reply) }
}

fn send_bytes(id: i32, request: &[u8]) {
    // SAFETY: a live slice and its length.
    unsafe { fittin_send(id, request.as_ptr(), request.len() as i32) }
}

fn send(id: i32, request: &Request) {
    send_bytes(id, &encode(request));
}

/// Waits until `count` answers are in, and takes them.
fn answers(count: usize) -> Vec<(char, i32, Response)> {
    let inbox = INBOX.lock().unwrap();
    let (mut inbox, timeout) = ARRIVED
        .wait_timeout_while(inbox, Duration::from_secs(20), |inbox| inbox.len() < count)
        .unwrap();
    assert!(!timeout.timed_out(), "{} of {count} answers arrived", inbox.len());
    inbox.drain(..).map(|(who, id, bytes)| (who, id, decode(&bytes).unwrap())).collect()
}

fn ask(id: i32, request: &Request) -> Response {
    send(id, request);
    let mut answers = answers(1);
    assert_eq!(answers[0].1, id);
    answers.remove(0).2
}

fn nothing_arrives() {
    std::thread::sleep(Duration::from_millis(150));
    assert_eq!(INBOX.lock().unwrap().len(), 0);
}

fn settings(unit: WeightUnit) -> Response {
    let language = "en".to_string();
    Response::Settings(Settings {
        unit,
        language,
        formula: Formula::Epley,
        display_name: None,
        logging: None,
        rest_sound: true,
        rest_vibration: true,
        palette: None,
        glass: None,
        palettes: vec![],
    })
}

#[test]
fn what_was_saved_is_there_after_a_stop_and_a_new_start() {
    let _turn = turn();
    let path = database("restart");
    assert_eq!(start(&path, reply_a), 0);
    match ask(7, &Request::About) {
        Response::About(about) => assert_eq!(about.plans.len(), 5),
        other => panic!("{other:?}"),
    }
    assert_eq!(ask(8, &Request::Settings), settings(WeightUnit::Kg));
    let lbs = settings(WeightUnit::Lbs);
    assert_eq!(ask(9, &Request::SetUnit { unit: WeightUnit::Lbs }), lbs);
    fittin_stop();

    assert_eq!(start(&path, reply_a), 0);
    assert_eq!(ask(1, &Request::Settings), lbs);
    fittin_stop();
}

#[test]
fn answers_come_back_in_the_order_asked_each_with_its_id() {
    let _turn = turn();
    assert_eq!(start(&database("order"), reply_a), 0);
    for id in 0..300 {
        let unit = if id % 2 == 0 { WeightUnit::Lbs } else { WeightUnit::Kg };
        send(id, &Request::SetUnit { unit });
    }
    let answers = answers(300);
    for (position, (who, id, response)) in answers.into_iter().enumerate() {
        let unit = if position % 2 == 0 { WeightUnit::Lbs } else { WeightUnit::Kg };
        assert_eq!((who, id, response), ('a', position as i32, settings(unit)));
    }
    fittin_stop();
}

#[test]
fn bytes_that_are_not_a_request_get_an_answer_and_the_core_keeps_working() {
    let _turn = turn();
    assert_eq!(start(&database("bad"), reply_a), 0);
    for (id, bad) in [(1, &[][..]), (2, &[9, 9, 9, 9][..]), (3, &[0, 0, 0, 0, 1][..])] {
        send_bytes(id, bad);
        let (_, answered, response) = answers(1).remove(0);
        assert_eq!(answered, id);
        assert!(matches!(response, Response::Failed(Failure::BadRequest { .. })), "{response:?}");
    }
    assert!(matches!(ask(4, &Request::About), Response::About(_)));
    // SAFETY: a null pointer with a length is refused before it is read.
    unsafe { fittin_send(5, std::ptr::null(), 3) };
    // SAFETY: a negative length is refused before the pointer is read.
    unsafe { fittin_send(6, [0u8; 4].as_ptr(), -1) };
    nothing_arrives();
    fittin_stop();
}

#[test]
fn a_database_that_cannot_be_opened_is_reported_on_every_request_until_it_can() {
    let _turn = turn();
    let missing = database("missing").parent().unwrap().join("no-such-folder").join("fittin.db");
    assert_eq!(start(&missing, reply_a), 0);
    for id in [1, 2] {
        match ask(id, &Request::About) {
            Response::Failed(Failure::Storage { detail }) => assert!(!detail.is_empty()),
            other => panic!("{other:?}"),
        }
    }
    // As soon as it can be opened, it is.
    std::fs::create_dir_all(missing.parent().unwrap()).unwrap();
    assert!(matches!(ask(3, &Request::About), Response::About(_)));
    fittin_stop();
}

#[test]
fn a_path_that_is_not_text_is_refused() {
    let _turn = turn();
    let not_text = [0xff, 0xfe, 0x2f];
    // SAFETY: a live slice and its length.
    assert_eq!(unsafe { fittin_start(not_text.as_ptr(), 3, reply_a) }, 1);
    // SAFETY: refused before the pointer is read.
    assert_eq!(unsafe { fittin_start(std::ptr::null(), 3, reply_a) }, 1);
    // SAFETY: refused before the pointer is read.
    assert_eq!(unsafe { fittin_start(not_text.as_ptr(), -1, reply_a) }, 1);
    send(1, &Request::About);
    nothing_arrives();
}

#[test]
fn after_stop_nothing_is_answered() {
    let _turn = turn();
    assert_eq!(start(&database("stopped"), reply_a), 0);
    assert!(matches!(ask(1, &Request::About), Response::About(_)));
    fittin_stop();
    send(2, &Request::About);
    nothing_arrives();
    fittin_stop();
}

#[test]
fn a_second_start_moves_the_answers_to_the_new_receiver() {
    let _turn = turn();
    let path = database("twice");
    assert_eq!(start(&path, reply_a), 0);
    assert_eq!(answers_from(1), 'a');
    assert_eq!(start(&path, reply_b), 0);
    assert_eq!(answers_from(2), 'b');
    fittin_stop();
}

fn answers_from(id: i32) -> char {
    send(id, &Request::About);
    answers(1)[0].0
}

#[test]
fn freeing_nothing_is_harmless_and_is_not_counted() {
    let _turn = turn();
    // SAFETY: null and negative lengths are refused before anything is freed.
    unsafe {
        fittin_free(std::ptr::null_mut(), 0);
        fittin_free(std::ptr::null_mut(), 8);
        fittin_free(std::ptr::NonNull::<u8>::dangling().as_ptr(), -1);
    }
    assert_eq!(fittin_lent(), 0);
}

#[test]
fn app_builds_use_the_workspace_toolchain() {
    let channel = |file: &str| {
        let line = file.lines().find(|line| line.starts_with("channel")).unwrap().to_string();
        assert!(line.contains('"'), "{line}");
        line
    };
    assert_eq!(
        channel(include_str!("../rust-toolchain.toml")),
        channel(include_str!("../../../rust-toolchain.toml"))
    );
}
