//! Killing the app at any point loses nothing.
//!
//! This test has a `main` of its own. Run with `FITTIN_STORE_KILL_HELPER` set to a file,
//! it is the helper: it opens a store there, adds a workout and pushes a fixed sequence
//! of commands, printing each command id only after `push_command` returned. Run without
//! it, it is the test: it runs itself as the helper, kills it right after the k-th
//! acknowledgement for every k and at random moments, and checks the file each time.
//! For half of the random kills the helper waits a little after each push before it
//! prints, so that some kills come after a command was saved and before it was
//! acknowledged.

mod common;

use std::io::{BufRead, BufReader, Read, Write};
use std::path::Path;
use std::process::{Child, Command as Process, Output, Stdio};
use std::time::{Duration, Instant};

use common::{Random, TempDir, assert_summary, commands, program, started, with};
use fittin_session::{Command, Record};
use fittin_store::Store;

const HELPER: &str = "FITTIN_STORE_KILL_HELPER";
/// Set: the helper waits this many microseconds after each push.
const PAUSE: &str = "FITTIN_STORE_KILL_PAUSE";
const SEED: u64 = 0x2026_1220;
const COMMANDS: usize = 30;
const RANDOM_KILLS: usize = 40;
const PAUSE_MICROS: u64 = 3_000;
/// A second helper goes on after every this many kills.
const GO_ON_EVERY: usize = 3;

fn main() {
    match std::env::var_os(HELPER) {
        Some(path) => helper(Path::new(&path)),
        None => test(),
    }
}

fn workout() -> Record {
    started("w", &program("p"), "r", 0, 1_000)
}

fn sequence(record: &Record) -> Vec<Command> {
    commands(SEED, record, COMMANDS)
}

/// The helper: "workout" once the workout is saved, then the id of each command and
/// whether it was added or known, once it is saved.
fn helper(path: &Path) {
    let pause = std::env::var(PAUSE).map(|micros| Duration::from_micros(micros.parse().unwrap()));
    let record = workout();
    let mut store = Store::open(path).unwrap();
    store.add_workout(&record).unwrap();
    let mut out = std::io::stdout().lock();
    writeln!(out, "workout").unwrap();
    out.flush().unwrap();
    for command in sequence(&record) {
        let pushed = store.push_command(&record.id, &command).unwrap();
        if let Ok(pause) = pause {
            std::thread::sleep(pause);
        }
        writeln!(out, "{} {pushed:?}", command.id).unwrap();
        out.flush().unwrap();
    }
}

fn helper_process(path: &Path, pause: bool) -> Process {
    let mut process = Process::new(std::env::current_exe().unwrap());
    process.env(HELPER, path).stdin(Stdio::null()).stderr(Stdio::inherit());
    if pause {
        process.env(PAUSE, PAUSE_MICROS.to_string());
    }
    process
}

fn spawn(path: &Path, pause: bool) -> Child {
    helper_process(path, pause).stdout(Stdio::piped()).spawn().unwrap()
}

/// The whole lines of what the helper printed.
fn lines(printed: &str) -> Vec<String> {
    let whole = printed.split_inclusive('\n').filter(|line| line.ends_with('\n'));
    whole.map(|line| line.trim_end().to_owned()).collect()
}

/// Kills the helper right after it acknowledged `acks` commands (none: after the
/// workout), and gives all it printed before it died.
fn kill_after(path: &Path, acks: usize) -> Vec<String> {
    let mut child = spawn(path, false);
    let mut out = BufReader::new(child.stdout.take().unwrap());
    let mut printed = String::new();
    for _ in 0..=acks {
        if out.read_line(&mut printed).unwrap() == 0 {
            break;
        }
    }
    let _ = child.kill();
    child.wait().unwrap();
    out.read_to_string(&mut printed).unwrap();
    lines(&printed)
}

/// Kills the helper `after` it was started, whatever it is doing.
fn kill_at(path: &Path, after: Duration, pause: bool) -> Vec<String> {
    let mut child = spawn(path, pause);
    std::thread::sleep(after);
    let _ = child.kill();
    child.wait().unwrap();
    let mut printed = String::new();
    child.stdout.take().unwrap().read_to_string(&mut printed).unwrap();
    lines(&printed)
}

fn integrity(path: &Path) {
    let conn = rusqlite::Connection::open(path).unwrap();
    let check: String = conn.query_row("PRAGMA integrity_check", [], |r| r.get(0)).unwrap();
    assert_eq!(check, "ok");
}

/// Checks the file after a helper that printed `printed` was killed, and gives the number
/// of commands it holds.
fn check(path: &Path, printed: &[String], record: &Record, sequence: &[Command]) -> usize {
    let acked = printed.len().saturating_sub(1);
    if let Some(first) = printed.first() {
        assert_eq!(first, "workout");
    }
    for (line, command) in printed.iter().skip(1).zip(sequence) {
        assert_eq!(line, &format!("{} Added", command.id));
    }
    let store = Store::open(path).expect("the store opens");
    integrity(path);
    let Some(stored) = store.workout(&record.id).unwrap() else {
        assert!(printed.is_empty(), "the workout was acknowledged: {path:?}");
        return 0;
    };
    let held = stored.commands.len();
    // Every acknowledged command, and the one in flight at most, whole.
    assert!(held == acked || held == acked + 1, "{acked} acknowledged, {held} held: {path:?}");
    let memory = with(record, &sequence[..held]);
    assert_eq!(stored, memory, "{path:?}");
    assert_eq!(stored.replay(), memory.replay(), "{path:?}");
    assert_summary(&store, &memory);
    held
}

/// A second helper goes on where the file is, to the end of the sequence.
fn go_on(path: &Path, held: usize, record: &Record, sequence: &[Command], pause: bool) {
    let Output { status, stdout, .. } = helper_process(path, pause).output().unwrap();
    assert!(status.success(), "{path:?}");
    let printed = lines(&String::from_utf8(stdout).unwrap());
    assert_eq!(printed.len(), sequence.len() + 1, "{path:?}");
    for (at, (line, command)) in printed[1..].iter().zip(sequence).enumerate() {
        let pushed = if at < held { "Known" } else { "Added" };
        assert_eq!(line, &format!("{} {pushed}", command.id), "{path:?}");
    }
    let store = Store::open(path).unwrap();
    integrity(path);
    let all = with(record, sequence);
    assert_eq!(store.workout(&record.id).unwrap().as_ref(), Some(&all), "{path:?}");
    assert_summary(&store, &all);
}

fn test() {
    let begun = Instant::now();
    let dir = TempDir::new("kill");
    let record = workout();
    let sequence = sequence(&record);
    // Not killed: how long the helper takes, with and without pauses.
    let mut whole = [Duration::ZERO; 2];
    for (pause, whole) in [false, true].into_iter().zip(&mut whole) {
        let path = dir.file(&format!("whole-{pause}.db"));
        let started = Instant::now();
        go_on(&path, 0, &record, &sequence, pause);
        *whole = started.elapsed();
    }

    // (held, acknowledged) of each kill.
    let mut kills = Vec::new();
    let killed = |path: &Path, printed: Vec<String>, kills: &mut Vec<(usize, usize)>| {
        let held = check(path, &printed, &record, &sequence);
        kills.push((held, printed.len().saturating_sub(1)));
        if kills.len().is_multiple_of(GO_ON_EVERY) {
            go_on(path, held, &record, &sequence, false);
        }
    };
    for acks in 0..=sequence.len() {
        let path = dir.file(&format!("after-{acks}.db"));
        let printed = kill_after(&path, acks);
        assert!(printed.len() > acks, "{acks} acknowledged");
        killed(&path, printed, &mut kills);
    }
    let mut random = Random(SEED);
    for number in 0..RANDOM_KILLS {
        let path = dir.file(&format!("at-{number}.db"));
        let pause = number % 2 == 1;
        let after = whole[usize::from(pause)].mul_f64(random.below(1_001) as f64 / 1_000.0);
        let printed = kill_at(&path, after, pause);
        killed(&path, printed, &mut kills);
    }

    let midway = |kills: &[(usize, usize)]| {
        kills.iter().filter(|(held, _)| (1..sequence.len()).contains(held)).count()
    };
    let at_random = &kills[sequence.len() + 1..];
    let in_flight = kills.iter().filter(|(held, acked)| held > acked).count();
    println!(
        "kill: {} kills ({} at random moments, {} of them in the middle of the sequence; \
         {in_flight} with a command saved but not acknowledged), nothing lost; one helper \
         run {:?}, all {:?}",
        kills.len(),
        at_random.len(),
        midway(at_random),
        whole[0],
        begun.elapsed()
    );
    assert!(midway(at_random) >= RANDOM_KILLS / 4, "too few kills in the middle");
}
