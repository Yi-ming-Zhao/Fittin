//! `fittin-sync`: keeps the database of this device and the account of the lifter the same.
//!
//! It does not talk to anybody. [`next`] gives what to send, the app sends it, and
//! [`answer`] takes in what came back, in one transaction. What is sent is found by looking:
//! everything that is not as it was last sent or read is a change of the lifter. So no
//! screen has to say that it changed something, and nothing can be forgotten.
//!
//! The rules by which devices end with the same data are in `fittin-sync-protocol`.

use std::collections::BTreeSet;

use fittin_store::aside::{NOBODY, nobody_since};
use fittin_store::sync::{Added, Beside, DOCUMENTS, Syncing, is_deleted};
use fittin_store::{Store, StoreError};
pub use fittin_sync_protocol::Kind;
use fittin_sync_protocol::docs::{Doc, same};
use fittin_sync_protocol::{
    Answer, BEHIND, Device, Event, FORMAT, News, PATH, PROTOCOL, PUSH_BYTES, PUSH_EVENTS, Placed,
    Push, TOO_OLD, Trouble,
};
use serde_json::{Value, json};

/// Settings that belong to the lifter and go with them to every device.
const OF_THE_LIFTER: [&str; 11] = [
    "unit",
    "body_unit",
    "formula",
    "display_name",
    "milestones",
    "milestones_seen",
    "reviewed_sets",
    "year_plan",
    "gym",
    "palette",
    "without_warm_ups",
];
/// The rest after sets of an exercise.
const RESTS: &str = "rest:";
/// Settings that stay on the device: how it looks, sounds and is held in the gym.
const OF_THE_DEVICE: [&str; 6] =
    ["language", "built_in_plans", "logging", "rest_sound", "rest_vibration", "glass"];
/// A plan that is being edited, by the id of its program.
const DRAFTS: &str = "draft:";

// The names in `sync_state`.
const ACCOUNT: &str = "account";
const EMAIL: &str = "email";
const DEVICE: &str = "device";
const DEVICE_NAME: &str = "device_name";
const CURSOR: &str = "cursor";
const COUNTER: &str = "counter";
/// The last event of the push that waits for an answer.
const PUSHED: &str = "pushed";
const SYNCED_AT: &str = "synced_at_ms";
/// The app has to be updated before it can read on.
const UPDATE: &str = "needs_update";

#[derive(Debug, thiserror::Error)]
pub enum SyncError {
    #[error(transparent)]
    Store(#[from] StoreError),
    #[error("nobody is signed in")]
    SignedOut,
    /// A copy of the data was restored: [`open`] has to give this device a new id.
    #[error("this device has no id")]
    NoDevice,
    /// Not something our server says.
    #[error("the answer of the server cannot be used: {0}")]
    Answer(String),
}

type Result<T> = std::result::Result<T, SyncError>;

/// Whose data this is.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Account {
    pub id: String,
    pub email: String,
}

/// How things are, for the screen.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct State {
    pub account: Account,
    /// This device, among [`Store::sync_devices`].
    pub device: String,
    /// When everything was sent and read last.
    pub synced_at_ms: Option<i64>,
    /// A newer app wrote something this one cannot read. It still sends what is done here.
    pub needs_update: bool,
}

/// What the app sends: a POST of `body` to `path` of the server, as the account.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Call {
    pub path: &'static str,
    pub body: String,
}

/// What an answer brought.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub struct Step {
    /// There is more to send or to read: ask [`next`] again.
    pub more: bool,
    /// The data of the lifter is not what it was.
    pub changed: bool,
}

/// Who asks, and how far it has read.
struct Me {
    device: Device,
    cursor: u64,
}

impl Me {
    fn of(s: &Syncing<'_>) -> Result<Self> {
        if s.state(ACCOUNT)?.is_none() {
            return Err(SyncError::SignedOut);
        }
        let device = Device {
            id: s.state(DEVICE)?.ok_or(SyncError::NoDevice)?,
            name: s.state(DEVICE_NAME)?.unwrap_or_default(),
        };
        Ok(Self { device, cursor: number(s, CURSOR)? })
    }
}

fn number(s: &Syncing<'_>, key: &str) -> Result<u64> {
    Ok(s.state(key)?.and_then(|number| number.parse().ok()).unwrap_or(0))
}

/// How the account of this data is, or `None` when it never had one.
pub fn state(store: &Store) -> Result<Option<State>> {
    let Some(id) = store.sync_state(ACCOUNT)? else { return Ok(None) };
    Ok(Some(State {
        account: Account { id, email: store.sync_state(EMAIL)?.unwrap_or_default() },
        device: store.sync_state(DEVICE)?.unwrap_or_default(),
        synced_at_ms: store.sync_state(SYNCED_AT)?.and_then(|at| at.parse().ok()),
        needs_update: store.sync_state(UPDATE)?.is_some(),
    }))
}

/// The lifter signed in. What is on this device becomes part of the account at the next
/// sync. `device` has a new id, which is only used when this data has none.
///
/// Data belongs to one account. When it is another one, nothing happens and the answer is
/// that account.
pub fn open(store: &mut Store, account: &Account, device: &Device) -> Result<Option<Account>> {
    let known = state(store)?;
    if let Some(known) = known.filter(|known| known.account.id != account.id) {
        return Ok(Some(known.account));
    }
    let s = store.syncing()?;
    s.set_state(ACCOUNT, &account.id)?;
    s.set_state(EMAIL, &account.email)?;
    s.set_state(DEVICE_NAME, &device.name)?;
    if s.state(DEVICE)?.is_none() {
        s.set_state(DEVICE, &device.id)?;
    }
    s.clear_state(NOBODY)?;
    // Perhaps this app can read, or its server take, what the last one could not.
    s.clear_state(UPDATE)?;
    s.send_refused_again()?;
    s.commit(false)?;
    Ok(None)
}

/// The account is no more since `now_ms`. What is here stays, and belongs to nobody.
pub fn leave(store: &mut Store, now_ms: i64) -> Result<()> {
    let s = store.syncing()?;
    s.forget_account()?;
    for key in [ACCOUNT, EMAIL, DEVICE, DEVICE_NAME, CURSOR, COUNTER, PUSHED, SYNCED_AT, UPDATE] {
        s.clear_state(key)?;
    }
    s.set_state(NOBODY, &nobody_since(now_ms))?;
    Ok(s.commit(false)?)
}

/// An older copy of the data took its place. For the account this is another device: it does
/// not know what it did after the copy was made.
pub fn restored(store: &mut Store) -> Result<()> {
    let s = store.syncing()?;
    s.clear_state(DEVICE)?;
    Ok(s.commit(false)?)
}

/// Something else took the place of all data here. It is new to the account, which is read
/// from its beginning again: what is there comes back beside it.
pub fn replaced(store: &mut Store) -> Result<()> {
    let s = store.syncing()?;
    start_over(&s)?;
    Ok(s.commit(false)?)
}

fn start_over(s: &Syncing<'_>) -> Result<()> {
    s.forget_account()?;
    for key in [CURSOR, PUSHED, SYNCED_AT] {
        s.clear_state(key)?;
    }
    Ok(())
}

/// What to send now: everything that was done here since the last time, and the question
/// what is new.
pub fn next(store: &mut Store, now_ms: i64) -> Result<Call> {
    let s = store.syncing()?;
    let me = Me::of(&s)?;
    collect(&s, &me, now_ms)?;
    let events = s.to_send(PUSH_EVENTS, PUSH_BYTES)?;
    match events.last() {
        Some(last) => s.set_state(PUSHED, &last.id)?,
        None => s.clear_state(PUSHED)?,
    }
    s.commit(false)?;
    let push = Push { protocol: PROTOCOL, device: me.device, after: me.cursor, events };
    let body = serde_json::to_string(&push).map_err(StoreError::from)?;
    Ok(Call { path: PATH, body })
}

/// Finds what was done a moment ago, so that [`Store::sync_counts`] counts it.
pub fn gather(store: &mut Store, now_ms: i64) -> Result<()> {
    let s = store.syncing()?;
    let me = Me::of(&s)?;
    collect(&s, &me, now_ms)?;
    Ok(s.commit(false)?)
}

/// Whether a setting goes to the other devices. `None`: nobody decided about it, so it stays
/// here, and a test fails.
pub fn setting_syncs(key: &str) -> Option<bool> {
    if OF_THE_LIFTER.contains(&key) || key.starts_with(RESTS) {
        return Some(true);
    }
    (OF_THE_DEVICE.contains(&key) || key.starts_with(DRAFTS)).then_some(false)
}

fn syncs(kind: Kind, key: &str) -> bool {
    kind != Kind::Setting || setting_syncs(key) == Some(true)
}

/// Whether workouts and records name documents of this kind. Such a one is needed also after
/// it was deleted: a workout keeps the gym it was started in.
fn is_named_elsewhere(kind: Kind) -> bool {
    matches!(kind, Kind::Gym | Kind::Exercise | Kind::CardioActivity)
}

/// Makes the events of this device.
struct Writer<'a, 'b> {
    s: &'a Syncing<'b>,
    me: &'a Me,
    now: i64,
}

impl Writer<'_, '_> {
    fn event(&self, id: String, kind: Kind, key: &str, item: &str, at: i64, body: Value) -> Event {
        Event {
            id,
            kind,
            key: key.to_string(),
            item: item.to_string(),
            base: self.me.cursor,
            device: self.me.device.id.clone(),
            at,
            format: FORMAT,
            body,
        }
    }

    /// Something that can happen again, so its id is a new one. Gives the id.
    fn put(&self, kind: Kind, key: &str, item: &str, body: Value) -> Result<String> {
        let counter = number(self.s, COUNTER)? + 1;
        self.s.set_state(COUNTER, &counter.to_string())?;
        let id = format!("{}:{counter}", self.me.device.id);
        let saved = |name: &str| body.get(name)?.as_i64();
        let at = saved("updated_at_ms").or_else(|| saved("created_at_ms")).unwrap_or(self.now);
        self.s.push_out(&self.event(id.clone(), kind, key, item, at, body))?;
        Ok(id)
    }
}

/// Makes an event of everything the lifter changed since the last time.
fn collect(s: &Syncing<'_>, me: &Me, now: i64) -> Result<()> {
    let writer = Writer { s, me, now };
    for kind in DOCUMENTS {
        for document in s.documents(kind)? {
            let key = document.key.as_str();
            if let Some(version) = document.version {
                let event = writer.put(kind, key, "", document.body)?;
                s.program_sent(key, version, &event)?;
                continue;
            }
            let changed = match s.last_known(kind, key)? {
                Some(known) => !same(&known, &document.body),
                // Made and deleted before anybody knew of it.
                None => !is_deleted(&document.body) || is_named_elsewhere(kind),
            };
            if changed && syncs(kind, key) {
                writer.put(kind, key, "", document.body)?;
            }
        }
        if kind == Kind::Program {
            for (key, gone) in s.programs_put_away()? {
                let Some(mut body) = s.last_known(kind, &key)? else { continue };
                body["deleted"] = i32::from(gone).into();
                body["created_at_ms"] = now.into();
                writer.put(kind, &key, "", body)?;
            }
        }
    }
    for Added { kind, key, item, at_ms, body } in s.take_added()? {
        // Its name says what it is, so adding it again adds nothing, whoever does it.
        let id = if item.is_empty() {
            format!("{}:{key}", kind.word())
        } else {
            format!("{}:{key}:{item}", kind.word())
        };
        s.push_out(&writer.event(id, kind, &key, &item, at_ms, body))?;
    }
    Ok(())
}

/// What the lifter has to look at: what was changed on two devices that did not know of each
/// other.
#[derive(Debug, Clone, PartialEq, Default)]
pub struct Conflicts {
    /// Documents with the versions beside the one that counts.
    pub documents: Vec<(Kind, String, Doc)>,
    /// Sets and notes that do not show in their workout, by its id.
    pub workouts: Vec<(String, Beside)>,
}

/// Without those the lifter chose about already, even if the account does not know it yet.
pub fn conflicts(store: &Store) -> Result<Conflicts> {
    let mut found =
        Conflicts { documents: store.documents_beside()?, workouts: store.workouts_beside()? };
    if found == Conflicts::default() {
        return Ok(found);
    }
    for chosen in store.waiting_events(Kind::Settled)? {
        match settles(&chosen) {
            Some(Kind::Workout) => found.workouts.retain(|(workout, beside)| {
                *workout != chosen.key || beside.name() != chosen.item || beside.seq > chosen.base
            }),
            Some(of) => {
                for (kind, key, doc) in &mut found.documents {
                    if *kind == of && *key == chosen.key {
                        doc.settle(chosen.base);
                    }
                }
            }
            None => {}
        }
    }
    found.documents.retain(|(_, _, doc)| !doc.beside.is_empty());
    Ok(found)
}

/// What the lifter chose.
#[derive(Debug, Clone, Copy, PartialEq)]
pub enum Choice<'a> {
    /// Everything is right as it is.
    Stay,
    /// This version of the document counts from now on.
    Take(&'a Value),
    /// Both: this one is there too, as a new document.
    Add { key: &'a str, body: &'a Value },
}

/// The lifter chose about a document, or about a set or a note of a workout. For those `item`
/// is the [`Beside::name`], and what they took is a command of the workout already.
pub fn settle(
    store: &mut Store,
    of: Kind,
    key: &str,
    item: &str,
    choice: Choice<'_>,
    now_ms: i64,
) -> Result<()> {
    let s = store.syncing()?;
    if of == Kind::Workout && s.state(ACCOUNT)?.is_none() {
        // The account is gone, and there is nobody to tell.
        s.settle_workout(key, item, None)?;
        return Ok(s.commit(false)?);
    }
    let me = Me::of(&s)?;
    collect(&s, &me, now_ms)?;
    match choice {
        Choice::Stay => {}
        Choice::Take(body) => s.choose(of, key, body, now_ms)?,
        Choice::Add { key, body } => s.choose(of, key, body, now_ms)?,
    }
    collect(&s, &me, now_ms)?;
    let writer = Writer { s: &s, me: &me, now: now_ms };
    writer.put(Kind::Settled, key, item, json!({ "of": of.word() }))?;
    Ok(s.commit(choice != Choice::Stay)?)
}

/// What a [`Kind::Settled`] is about.
fn settles(event: &Event) -> Option<Kind> {
    event.body.get("of").and_then(Value::as_str).and_then(Kind::from_word)
}

/// Takes in what the server answered to the last [`next`]. An answer that cannot be used
/// changes nothing, and the same is sent again the next time.
pub fn answer(store: &mut Store, status: u32, body: &[u8], now_ms: i64) -> Result<Step> {
    if status == 200 {
        let answer =
            serde_json::from_slice(body).map_err(|error| SyncError::Answer(error.to_string()))?;
        return take_in(store, &answer, now_ms);
    }
    let trouble: Trouble =
        serde_json::from_slice(body).map_err(|_| SyncError::Answer(format!("status {status}")))?;
    let s = store.syncing()?;
    match trouble.code.as_str() {
        BEHIND => {
            start_over(&s)?;
            s.commit(false)?;
            Ok(Step { more: true, changed: false })
        }
        TOO_OLD => {
            s.set_state(UPDATE, "app")?;
            s.commit(false)?;
            Ok(Step::default())
        }
        code => Err(SyncError::Answer(code.to_string())),
    }
}

/// What the events of an answer were about.
#[derive(Default)]
struct Touched {
    documents: BTreeSet<(Kind, String)>,
    /// They wait until their run is there.
    run_changes: Vec<Placed>,
    workouts: BTreeSet<String>,
    changed: bool,
}

fn take_in(store: &mut Store, answer: &Answer, now: i64) -> Result<Step> {
    let unusable = |why: &str| Err(SyncError::Answer(why.to_string()));
    let s = store.syncing()?;
    let me = Me::of(&s)?;
    if answer.after != me.cursor {
        return unusable("it is about another time");
    }
    // What the lifter did since the push did not know of this answer.
    collect(&s, &me, now)?;
    if let Some(last) = s.state(PUSHED)? {
        s.sent_up_to(&last)?;
        s.clear_state(PUSHED)?;
    }
    for refused in &answer.refused {
        s.refused(&refused.id, &refused.why)?;
    }
    let mut touched = Touched::default();
    let mut cursor = me.cursor;
    let mut newer = false;
    for news in &answer.events {
        let (seq, event) = match news {
            News::Newer { .. } => {
                newer = true;
                break;
            }
            News::Own { seq, id } => (*seq, s.take_out(id)?),
            News::Event(placed) => {
                let own = s.take_out(&placed.event.id)?.is_some();
                touched.changed |= !own;
                (placed.seq, Some(placed.event.clone()))
            }
        };
        let Some(event) = event else { return unusable("an event nobody knows") };
        if seq != cursor + 1 {
            return unusable("an event is missing");
        }
        cursor = seq;
        take(&s, &Placed { seq, event }, &mut touched)?;
    }
    if newer {
        s.set_state(UPDATE, "event")?;
    } else if cursor != answer.upto {
        return unusable("the last events are missing");
    }
    show(&s, &mut touched)?;
    s.set_devices(answer.devices.iter().map(|of| (of.id.as_str(), of.name.as_str(), of.seen_at)))?;
    s.set_state(CURSOR, &cursor.to_string())?;
    let more = s.anything_to_send()? || (answer.more && !newer);
    if !more && !newer {
        s.set_state(SYNCED_AT, &now.to_string())?;
    }
    s.commit(touched.changed)?;
    Ok(Step { more, changed: touched.changed })
}

/// Takes the next event of the account.
fn take(s: &Syncing<'_>, placed: &Placed, touched: &mut Touched) -> Result<()> {
    let event = &placed.event;
    match event.kind {
        Kind::Settled => settled(s, event)?,
        Kind::RunChange => touched.run_changes.push(placed.clone()),
        Kind::Workout | Kind::Command => {
            if let Some(met) = read(s, placed, s.place(placed))? {
                touched.changed |= met;
                touched.workouts.insert(event.key.clone());
            }
        }
        kind => {
            if let Some(met) = read(s, placed, document(s, placed))? {
                touched.changed |= met;
                touched.documents.insert((kind, event.key.clone()));
            }
        }
    }
    Ok(())
}

/// `None` for an event that cannot be read here. It is safe in the account, and everything
/// else goes on without it.
fn read<T>(
    s: &Syncing<'_>,
    placed: &Placed,
    taken: std::result::Result<T, StoreError>,
) -> Result<Option<T>> {
    match taken {
        Ok(taken) => Ok(Some(taken)),
        Err(error) if cannot_be_read(&error) => {
            s.unread(placed.seq, &json!(placed), &error.to_string())?;
            Ok(None)
        }
        Err(error) => Err(error.into()),
    }
}

/// The content is the trouble, and not the database.
fn cannot_be_read(error: &StoreError) -> bool {
    match error {
        StoreError::Document(_) | StoreError::Damaged(_) => true,
        error => error.is_broken_rule(),
    }
}

/// Takes a version of a document. Says whether it met one its author did not know of.
fn document(s: &Syncing<'_>, placed: &Placed) -> std::result::Result<bool, StoreError> {
    let Placed { seq, event } = placed;
    let mut doc = s.doc(event.kind, &event.key)?;
    // The plans of the app change with the app, not by hand.
    let built_in = event.body.get("built_in") == Some(&Value::Bool(true));
    doc.take(placed, event.kind.asks() && !built_in);
    s.set_doc(event.kind, &event.key, &doc)?;
    if event.kind == Kind::Program {
        s.place_program(placed)?;
    }
    Ok(!doc.beside.is_empty() || doc.head.is_some_and(|head| head.seq != *seq))
}

/// Whoever chose has seen what was there up to then.
fn settled(s: &Syncing<'_>, event: &Event) -> Result<()> {
    match settles(event) {
        Some(Kind::Workout) => s.settle_workout(&event.key, &event.item, Some(event.base))?,
        Some(kind) => {
            let mut doc = s.doc(kind, &event.key)?;
            doc.settle(event.base);
            s.set_doc(kind, &event.key, &doc)?;
        }
        None => {}
    }
    Ok(())
}

/// Puts what the account has now where the app reads it, except what was changed here and is
/// not in the account yet.
fn show(s: &Syncing<'_>, touched: &mut Touched) -> Result<()> {
    if touched.documents.iter().any(|(kind, _)| *kind == Kind::Run) {
        // A run that ended elsewhere is no longer the active one.
        touched.documents.insert((Kind::ActiveRun, String::new()));
    }
    for kind in DOCUMENTS {
        let keys = touched.documents.iter().filter(|(of, _)| *of == kind);
        let mut written = BTreeSet::new();
        for (_, key) in keys {
            if s.last_waiting(kind, key)?.is_some() || !syncs(kind, key) {
                continue;
            }
            let Some(head) = s.doc(kind, key)?.head else { continue };
            match s.write_document(kind, key, &head.body) {
                Ok(()) => {}
                Err(error) if cannot_be_read(&error) => {
                    s.unread(head.seq, &json!(head), &error.to_string())?;
                }
                Err(error) => return Err(error.into()),
            }
            written.insert(key.as_str());
        }
        // Programs are compared by whether they are deleted, and that is always written.
        if written.is_empty() || kind == Kind::Program {
            continue;
        }
        for document in s.documents(kind)? {
            if let Some(key) = written.take(document.key.as_str()) {
                let head = s.doc(kind, key)?.head;
                let as_read = head.is_some_and(|head| same(&head.body, &document.body));
                s.set_here(kind, key, (!as_read).then_some(&document.body))?;
            }
        }
    }
    for placed in &touched.run_changes {
        read(s, placed, s.place(placed))?;
    }
    for workout in &touched.workouts {
        s.order_workout(workout)?;
    }
    Ok(())
}
