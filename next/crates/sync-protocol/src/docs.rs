//! The rule for documents: a gym, an exercise, a setting. Of these the last version counts.
//!
//! * A version by somebody who had read the one before takes its place.
//! * Two versions that did not know of each other: the later one in the account counts, and
//!   the other is kept beside it until the lifter chose.
//! * A deletion only takes away what its author had read. An edit nobody knew of when it was
//!   deleted keeps the document.

use serde::{Deserialize, Serialize};
use serde_json::Value;

use crate::{Event, Kind, Placed};

/// A version of a document.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq)]
pub struct Version {
    pub seq: u64,
    pub device: String,
    /// By the clock of the device. Shown only.
    pub at: i64,
    pub body: Value,
}

/// A document of the account after some of its events.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq, Default)]
pub struct Doc {
    /// The version that counts.
    pub head: Option<Version>,
    /// What the lifter has to look at: versions that were not known to the author of the one
    /// that counts, at most one of each device.
    pub beside: Vec<Version>,
}

/// A deleted document keeps its content: old workouts still show its name.
fn deleted(body: &Value) -> bool {
    matches!(body.get("deleted"), Some(gone) if gone != 0 && gone != false)
}

/// The same content, whenever it was saved.
pub fn same(a: &Value, b: &Value) -> bool {
    let content = |body: &Value| {
        let mut body = body.clone();
        if let Some(fields) = body.as_object_mut() {
            for when in ["updated_at_ms", "created_at_ms"] {
                fields.remove(when);
            }
        }
        body
    };
    content(a) == content(b)
}

impl Doc {
    /// Takes the next event of this document. `asks`: whether the lifter is asked about two
    /// versions; otherwise the later one counts.
    pub fn take(&mut self, placed: &Placed, asks: bool) {
        let Placed { seq, event } = placed;
        let new = Version {
            seq: *seq,
            device: event.device.clone(),
            at: event.at,
            body: event.body.clone(),
        };
        let Some(head) = &self.head else {
            self.head = Some(new);
            return;
        };
        if event.saw(&head.device, head.seq) {
            self.head = Some(new);
            return;
        }
        if first_wins(event) || (deleted(&new.body) && !deleted(&head.body)) {
            return;
        }
        // Its author goes on from an own version that lost earlier: that one is over.
        self.beside.retain(|version| version.device != new.device);
        if asks && !deleted(&head.body) && !same(&head.body, &new.body) {
            let head = head.clone();
            self.beside.retain(|version| version.device != head.device);
            self.beside.push(head);
        }
        self.head = Some(new);
    }

    /// The lifter chose, having read up to `base`.
    pub fn settle(&mut self, base: u64) {
        self.beside.retain(|version| version.seq > base);
    }
}

/// The settings of an account go before those a device had when it signed in.
fn first_wins(event: &Event) -> bool {
    event.kind == Kind::Setting && event.base == 0
}

#[cfg(test)]
mod tests {
    use serde_json::json;

    use super::*;

    fn put(seq: u64, device: &str, base: u64, body: Value) -> Placed {
        of(Kind::Gym, seq, device, base, body)
    }

    fn of(kind: Kind, seq: u64, device: &str, base: u64, body: Value) -> Placed {
        let event = Event {
            id: format!("{device}:{seq}"),
            kind,
            key: "home".into(),
            item: String::new(),
            base,
            device: device.into(),
            at: seq as i64 * 1000,
            format: crate::FORMAT,
            body,
        };
        Placed { seq, event }
    }

    fn doc(events: &[Placed]) -> Doc {
        let mut doc = Doc::default();
        for event in events {
            doc.take(event, true);
        }
        doc
    }

    fn head(doc: &Doc) -> &Value {
        &doc.head.as_ref().unwrap().body
    }

    fn beside(doc: &Doc) -> Vec<(u64, &str)> {
        doc.beside.iter().map(|version| (version.seq, version.device.as_str())).collect()
    }

    #[test]
    fn who_read_the_last_version_replaces_it() {
        let events = [
            put(1, "a", 0, json!({"n": 1})),
            put(2, "a", 0, json!({"n": 2})),
            put(3, "b", 2, json!({"n": 3})),
        ];
        let doc = doc(&events);
        assert_eq!(head(&doc), &json!({"n": 3}));
        assert_eq!(doc.head.as_ref().unwrap().at, 3000);
        assert!(doc.beside.is_empty());
    }

    #[test]
    fn two_versions_that_did_not_know_of_each_other_are_kept() {
        let mut both = doc(&[
            put(1, "a", 0, json!({"n": 1})),
            put(2, "a", 1, json!({"n": 2})),
            put(3, "b", 1, json!({"n": 3})),
        ]);
        assert_eq!(head(&both), &json!({"n": 3}));
        assert_eq!(beside(&both), [(2, "a")]);
        // An edit by somebody who has read both does not choose for the lifter.
        both.take(&put(4, "a", 3, json!({"n": 4})), true);
        assert_eq!(head(&both), &json!({"n": 4}));
        assert_eq!(beside(&both), [(2, "a")]);
        both.settle(1);
        assert_eq!(beside(&both), [(2, "a")], "the one who chose had not read it");
        both.settle(2);
        assert_eq!(beside(&both), []);
    }

    #[test]
    fn of_every_device_only_its_last_version_is_kept() {
        let doc = doc(&[
            put(1, "a", 0, json!({"n": 1})),
            put(2, "b", 0, json!({"n": 2})),
            put(3, "c", 0, json!({"n": 3})),
            // a goes on without having read the others.
            put(4, "a", 0, json!({"n": 4})),
        ]);
        assert_eq!(head(&doc), &json!({"n": 4}));
        assert_eq!(beside(&doc), [(2, "b"), (3, "c")]);
        // b does the same; its own older version is over, that of a is kept.
        let mut later = doc;
        later.take(&put(5, "b", 1, json!({"n": 5})), true);
        assert_eq!(head(&later), &json!({"n": 5}));
        assert_eq!(beside(&later), [(3, "c"), (4, "a")]);
    }

    #[test]
    fn the_same_change_twice_is_no_conflict() {
        let doc = doc(&[
            put(1, "a", 0, json!({"n": 1, "updated_at_ms": 5})),
            put(2, "b", 0, json!({"n": 1, "updated_at_ms": 9})),
        ]);
        assert!(doc.beside.is_empty());
        assert_eq!(head(&doc)["updated_at_ms"], 9);
    }

    #[test]
    fn when_a_run_ended_is_a_change() {
        let run = |ended: Value| json!({"started_at_ms": 1, "ended_at_ms": ended});
        assert!(!same(&run(Value::Null), &run(json!(5))));
        assert!(same(&json!({"created_at_ms": 1}), &json!({"created_at_ms": 2})));
    }

    #[test]
    fn a_deletion_takes_only_what_its_author_had_read() {
        let one = put(1, "a", 0, json!({"n": 1, "deleted": 0}));
        let edit = |seq| put(seq, "a", 1, json!({"n": 2, "deleted": 0}));
        let delete = |seq, base| put(seq, "b", base, json!({"n": 1, "deleted": 1}));
        let gone = doc(&[one.clone(), delete(2, 1)]);
        assert_eq!(head(&gone)["deleted"], 1);
        for events in [[one.clone(), edit(2), delete(3, 1)], [one, delete(2, 1), edit(3)]] {
            let kept = doc(&events);
            assert_eq!(head(&kept), &json!({"n": 2, "deleted": 0}));
            assert!(kept.beside.is_empty(), "nothing was lost, so nothing is asked");
        }
    }

    #[test]
    fn deleted_twice_is_deleted() {
        let doc = doc(&[
            put(1, "a", 0, json!({"n": 1, "deleted": false})),
            put(2, "a", 1, json!({"n": 1, "deleted": true})),
            put(3, "b", 1, json!({"n": 1, "deleted": true})),
        ]);
        assert_eq!(doc.head.as_ref().unwrap().seq, 3);
        assert!(doc.beside.is_empty());
    }

    #[test]
    fn a_kind_that_does_not_ask_takes_the_later_version() {
        let mut doc = Doc::default();
        doc.take(&put(1, "a", 0, json!({"n": 1})), false);
        doc.take(&put(2, "b", 0, json!({"n": 2})), false);
        assert_eq!(head(&doc), &json!({"n": 2}));
        assert!(doc.beside.is_empty());
    }

    #[test]
    fn the_settings_of_the_account_go_before_those_of_a_new_device() {
        let setting = |seq, device: &str, base, unit: &str| {
            of(Kind::Setting, seq, device, base, json!({"value": unit}))
        };
        let mut doc = Doc::default();
        doc.take(&setting(1, "a", 0, "lbs"), false);
        doc.take(&setting(2, "new", 0, "kg"), false);
        assert_eq!(head(&doc), &json!({"value": "lbs"}));
        doc.take(&setting(3, "a", 0, "kg"), false);
        assert_eq!(head(&doc), &json!({"value": "kg"}), "its own setting is changed");
        doc.take(&setting(4, "new", 2, "lbs"), false);
        assert_eq!(
            head(&doc),
            &json!({"value": "lbs"}),
            "the later one of two that know the account"
        );
    }
}
