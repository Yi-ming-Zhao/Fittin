//! `fittin-ffi`: the core as a C library. Dart calls it through `dart:ffi`
//! (`next/app/lib/bridge/channel_native.dart`).
//!
//! The core runs on its own thread, so the screen never waits for the database.
//!
//! ```c
//! typedef void (*fittin_reply)(int32_t id, uint8_t *data, int32_t len);
//! int32_t fittin_start(const uint8_t *path, int32_t len, fittin_reply reply);
//! void    fittin_send(int32_t id, const uint8_t *request, int32_t len);
//! void    fittin_free(uint8_t *data, int32_t len);
//! void    fittin_stop(void);
//! int32_t fittin_lent(void);
//! ```
//!
//! * `fittin_start` opens the database at `path` (UTF-8) and returns at once: 0, or 1 when
//!   the path is not text. A database that cannot be opened is tried again at
//!   every request, and answers with `Failure::Storage` until it can. Starting again stops the running core first.
//! * `fittin_send` queues one request. Its answer comes later, on the core's thread, as
//!   `reply(id, data, len)`. Answers arrive in the order the requests were sent.
//! * The receiver owns `data` and gives it back with `fittin_free(data, len)`.
//! * `fittin_stop` returns when the database is closed. `reply` is never called after that,
//!   so only then may the caller destroy it. Requests still waiting get no answer.
//! * `fittin_lent` counts the answers handed over and not yet given back. It is 0 when the
//!   receiver leaks nothing.

use std::panic::{AssertUnwindSafe, catch_unwind};
use std::sync::atomic::{AtomicI32, Ordering};
use std::sync::mpsc::{Receiver, Sender, channel};
use std::sync::{Mutex, MutexGuard, PoisonError};
use std::thread::JoinHandle;
use std::time::{SystemTime, UNIX_EPOCH};

use fittin_api::{Core, Failure, Response, wire};

pub type Reply = extern "C" fn(id: i32, data: *mut u8, len: i32);

struct Job {
    id: i32,
    request: Vec<u8>,
}

struct Running {
    jobs: Sender<Job>,
    thread: JoinHandle<()>,
}

static RUNNING: Mutex<Option<Running>> = Mutex::new(None);
/// Where answers go. Held while calling it, so `fittin_stop` can wait for the last call.
static REPLY: Mutex<Option<Reply>> = Mutex::new(None);

/// Answers handed to `reply` and not yet given back through `fittin_free`.
static LENT: AtomicI32 = AtomicI32::new(0);

/// Nothing here can leave the data half changed, so a panic elsewhere must not block it.
fn lock<T>(mutex: &Mutex<T>) -> MutexGuard<'_, T> {
    mutex.lock().unwrap_or_else(PoisonError::into_inner)
}

fn now() -> f64 {
    SystemTime::now().duration_since(UNIX_EPOCH).map_or(0.0, |since| since.as_secs_f64() * 1000.0)
}

fn serve(path: String, jobs: Receiver<Job>) {
    let mut core = Core::open(&path, now);
    for job in jobs {
        // The disk may be free again, or the file back: "Try again" is a real try.
        if core.is_err() {
            core = Core::open(&path, now);
        }
        let answer = match &mut core {
            Ok(core) => guarded(|| core.handle(&job.request)),
            Err(failure) => failed(failure.clone()),
        };
        deliver(job.id, answer);
    }
}

/// A panic in the core becomes an answer, so the app can report it and the thread lives on.
fn guarded(handle: impl FnOnce() -> Vec<u8>) -> Vec<u8> {
    catch_unwind(AssertUnwindSafe(handle))
        .unwrap_or_else(|panic| failed(Failure::Bug { detail: panic_text(&*panic) }))
}

fn failed(failure: Failure) -> Vec<u8> {
    wire::encode(&Response::Failed(failure))
}

fn panic_text(panic: &(dyn std::any::Any + Send)) -> String {
    panic
        .downcast_ref::<&str>()
        .map(|text| (*text).to_string())
        .or_else(|| panic.downcast_ref::<String>().cloned())
        .unwrap_or_else(|| "the core stopped without a message".to_string())
}

fn deliver(id: i32, answer: Vec<u8>) {
    let reply = lock(&REPLY);
    let (Some(reply), Ok(len)) = (*reply, i32::try_from(answer.len())) else { return };
    let data = Box::into_raw(answer.into_boxed_slice()).cast::<u8>();
    LENT.fetch_add(1, Ordering::SeqCst);
    reply(id, data, len);
}

fn stop() {
    let running = lock(&RUNNING).take();
    *lock(&REPLY) = None;
    if let Some(Running { jobs, thread }) = running {
        drop(jobs);
        // A panic in the thread was already answered as `Failure::Bug`.
        let _ = thread.join();
    }
}

/// # Safety
/// `path` must point to `len` readable bytes. `reply` must stay callable from any thread
/// until `fittin_stop` returns.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn fittin_start(path: *const u8, len: i32, reply: Reply) -> i32 {
    // SAFETY: the caller promises `path` points to `len` readable bytes.
    let Some(path) = (unsafe { bytes(path, len) }).and_then(|path| String::from_utf8(path).ok())
    else {
        return 1;
    };
    stop();
    *lock(&REPLY) = Some(reply);
    let (jobs, queue) = channel();
    let thread = std::thread::spawn(move || serve(path, queue));
    *lock(&RUNNING) = Some(Running { jobs, thread });
    0
}

/// # Safety
/// `request` must point to `len` readable bytes.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn fittin_send(id: i32, request: *const u8, len: i32) {
    // SAFETY: the caller promises `request` points to `len` readable bytes.
    let Some(request) = (unsafe { bytes(request, len) }) else { return };
    if let Some(running) = lock(&RUNNING).as_ref() {
        // Fails only when the thread is gone; then nothing can answer.
        let _ = running.jobs.send(Job { id, request });
    }
}

/// # Safety
/// `data` and `len` must be exactly what one `reply` call received, given back once.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn fittin_free(data: *mut u8, len: i32) {
    let Ok(len) = usize::try_from(len) else { return };
    if data.is_null() {
        return;
    }
    // SAFETY: `deliver` made this pointer from a boxed slice of this length, and the caller
    // gives it back only once.
    drop(unsafe { Box::from_raw(std::ptr::slice_from_raw_parts_mut(data, len)) });
    LENT.fetch_sub(1, Ordering::SeqCst);
}

#[unsafe(no_mangle)]
pub extern "C" fn fittin_stop() {
    stop();
}

#[unsafe(no_mangle)]
pub extern "C" fn fittin_lent() -> i32 {
    LENT.load(Ordering::SeqCst)
}

/// # Safety
/// `data` must point to `len` readable bytes, or `len` must be 0.
unsafe fn bytes(data: *const u8, len: i32) -> Option<Vec<u8>> {
    let len = usize::try_from(len).ok()?;
    if len == 0 {
        return Some(Vec::new());
    }
    if data.is_null() {
        return None;
    }
    // SAFETY: not null, and the caller promises `len` readable bytes.
    Some(unsafe { std::slice::from_raw_parts(data, len) }.to_vec())
}

#[cfg(test)]
mod tests {
    use super::*;

    fn bug(handle: impl FnOnce() -> Vec<u8>) -> String {
        match wire::decode(&guarded(handle)) {
            Ok(Response::Failed(Failure::Bug { detail })) => detail,
            other => panic!("{other:?}"),
        }
    }

    #[test]
    fn a_panic_becomes_an_answer_that_carries_its_message() {
        assert_eq!(guarded(|| vec![1, 2, 3]), [1, 2, 3]);
        assert_eq!(bug(|| panic!("plain text")), "plain text");
        assert_eq!(bug(|| panic!("made {}", "text")), "made text");
        assert_eq!(bug(|| std::panic::panic_any(7_u8)), "the core stopped without a message");
    }

    #[test]
    fn the_clock_is_the_system_clock_in_milliseconds() {
        let system = SystemTime::now().duration_since(UNIX_EPOCH).unwrap().as_millis() as f64;
        assert!((now() - system).abs() < 5_000.0, "{} vs {system}", now());
    }
}
