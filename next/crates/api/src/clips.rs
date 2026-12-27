//! Videos of sets. The app keeps the files; what is known about them is here.

use fittin_session::Status;
use fittin_store::clips::{Clip, ClipNote as Note};
use serde::{Deserialize, Serialize};

use crate::Core;
use crate::body::new_id;
use crate::convert::{bad, core_ms, ms};
use crate::wire::{
    ClipFound, ClipHead, ClipNote, ClipPlace, ClipPoint, Failure, FoundClip, SetClip,
};

/// A longer one is no video of a set.
const MAX_SECONDS: f64 = 3600.0;
const MAX_NOTES: usize = 5000;
const MAX_TEXT: usize = 400;

/// What stands before a video in a file: that of 1.7, which reads these files too, and what
/// 2.0 adds.
#[derive(Serialize, Deserialize)]
struct Head {
    mime: String,
    /// "1500\tKnees in": milliseconds and words.
    notes: Vec<String>,
    /// Each is JSON itself, a [`Mark`].
    marks: Vec<String>,
    bytes: Option<u64>,
    fittin: Option<Own>,
}

#[derive(Serialize, Deserialize)]
struct Mark {
    ms: u32,
    xy: Vec<(f64, f64)>,
}

#[derive(Serialize, Deserialize)]
struct Own {
    id: String,
    workout: String,
    set: String,
    at: i64,
    seconds: f64,
    aspect: f64,
    part: Option<(f64, f64)>,
}

/// The kinds of files, the usual one first.
const KINDS: [(&str, &str); 6] = [
    ("mp4", "video/mp4"),
    ("mov", "video/quicktime"),
    ("m4v", "video/x-m4v"),
    ("webm", "video/webm"),
    ("3gp", "video/3gpp"),
    ("mkv", "video/x-matroska"),
];

/// The angle at the second of three points, in whole degrees.
pub(crate) fn angle_of(aspect: f64, points: &[ClipPoint]) -> Option<f64> {
    let [a, corner, b] = points else { return None };
    let from_corner = |p: &ClipPoint| ((p.x - corner.x) * aspect, p.y - corner.y);
    let ((ax, ay), (bx, by)) = (from_corner(a), from_corner(b));
    let share = (ax * bx + ay * by) / (ax.hypot(ay) * bx.hypot(by));
    share.is_finite().then(|| share.clamp(-1.0, 1.0).acos().to_degrees().round())
}

fn noted(note: Note, aspect: f64) -> ClipNote {
    let points: Vec<_> = note.points.into_iter().map(|(x, y)| ClipPoint { x, y }).collect();
    ClipNote { at: note.at, text: note.text, angle: angle_of(aspect, &points), points }
}

fn shown(clip: Clip) -> SetClip {
    SetClip {
        id: clip.id,
        workout: clip.workout,
        set: clip.set,
        at: ms(clip.at),
        file: clip.file,
        bytes: clip.bytes as f64,
        seconds: clip.seconds,
        from: clip.part.map(|(from, _)| from),
        to: clip.part.map(|(_, to)| to),
        aspect: clip.aspect,
        notes: clip.notes.into_iter().map(|note| noted(note, clip.aspect)).collect(),
    }
}

/// A note as it is kept. `None` when it says nothing, or is nowhere.
fn kept(note: ClipNote) -> Option<Note> {
    let text = note.text.trim();
    let points: Vec<_> = note.points.iter().map(|point| (point.x, point.y)).collect();
    let share = |value: f64| (0.0..=1.0).contains(&value);
    let good = (0.0..=MAX_SECONDS).contains(&note.at)
        && text.chars().count() <= MAX_TEXT
        && matches!((points.len(), text.is_empty()), (0, false) | (2 | 3, _))
        && points.iter().all(|(x, y)| share(*x) && share(*y));
    good.then(|| Note { at: note.at, text: text.to_string(), points })
}

/// The video as it is kept, whatever set it is of.
fn checked(clip: SetClip) -> Result<Clip, Failure> {
    // It becomes the name of a file.
    let allowed = |c: char| c.is_ascii_alphanumeric() || "-_.".contains(c);
    if clip.file.is_empty()
        || clip.file.len() > 160
        || clip.file.starts_with('.')
        || !clip.file.chars().all(allowed)
    {
        return Err(bad(format!("{:?} is not the name of a file", clip.file)));
    }
    if !(clip.bytes >= 1.0 && clip.bytes.is_finite()) {
        return Err(bad("a video without a size"));
    }
    if !(clip.seconds > 0.0 && clip.seconds <= MAX_SECONDS) {
        return Err(bad(format!("a video of {} seconds", clip.seconds)));
    }
    if !(0.05..=20.0).contains(&clip.aspect) {
        return Err(bad(format!("a picture {} times as wide as high", clip.aspect)));
    }
    let part = clip.from.zip(clip.to);
    let fits = |(from, to): (f64, f64)| 0.0 <= from && from < to && to <= clip.seconds;
    if clip.from.is_some() != clip.to.is_some() || part.is_some_and(|part| !fits(part)) {
        return Err(bad("a part that is not in the video"));
    }
    let count = clip.notes.len();
    let mut notes: Vec<Note> = clip.notes.into_iter().map_while(kept).collect();
    if count > MAX_NOTES || notes.len() < count {
        return Err(bad("a note that says nothing, or is not in the video"));
    }
    notes.sort_by(|a, b| a.at.total_cmp(&b.at));
    Ok(Clip {
        id: clip.id,
        workout: clip.workout,
        set: clip.set,
        at: core_ms(clip.at)?,
        file: clip.file,
        bytes: clip.bytes as u64,
        seconds: clip.seconds,
        aspect: clip.aspect,
        notes,
        part,
    })
}

fn head(clip: Clip) -> Result<ClipHead, Failure> {
    let end = clip.file.rsplit('.').next();
    let kind = KINDS.iter().find(|(kind, _)| Some(*kind) == end).unwrap_or(&KINDS[0]);
    let ms = |note: &Note| (note.at * 1000.0).round() as u32;
    let written = clip.notes.iter().filter(|note| !note.text.is_empty());
    let drawn = clip.notes.iter().filter(|note| !note.points.is_empty());
    let mark = |note: &Note| serde_json::to_string(&Mark { ms: ms(note), xy: note.points.clone() });
    let head = Head {
        mime: kind.1.into(),
        notes: written.map(|note| format!("{}\t{}", ms(note), note.text)).collect(),
        marks: drawn.map(mark).collect::<Result<_, _>>().map_err(|error| bad(error.to_string()))?,
        bytes: Some(clip.bytes),
        fittin: Some(Own {
            id: clip.id,
            workout: clip.workout,
            set: clip.set,
            at: clip.at,
            seconds: clip.seconds,
            aspect: clip.aspect,
            part: clip.part,
        }),
    };
    let text = serde_json::to_string(&head).map_err(|error| bad(error.to_string()))?;
    Ok(ClipHead { file: clip.file, bytes: clip.bytes as f64, text })
}

/// The video of a file, without a name of its own when 1.7 wrote it.
fn of_head(text: &str, now: i64) -> Option<SetClip> {
    let head: Head = serde_json::from_str(text).ok()?;
    let mut notes = Vec::new();
    for note in &head.notes {
        let (ms, text) = note.split_once('\t')?;
        let at = f64::from(ms.parse::<u32>().ok()?) / 1000.0;
        notes.push(ClipNote { at, text: text.into(), points: Vec::new(), angle: None });
    }
    for mark in &head.marks {
        let mark: Mark = serde_json::from_str(mark).ok()?;
        let at = f64::from(mark.ms) / 1000.0;
        let points = mark.xy.into_iter().map(|(x, y)| ClipPoint { x, y }).collect();
        // What was written and drawn at one moment is one note.
        match notes.iter_mut().find(|note| note.at == at && note.points.is_empty()) {
            Some(note) => note.points = points,
            None => notes.push(ClipNote { at, text: String::new(), points, angle: None }),
        }
    }
    let kind = KINDS.iter().find(|(_, mime)| *mime == head.mime).unwrap_or(&KINDS[0]);
    let old = Own {
        id: String::new(),
        workout: String::new(),
        set: String::new(),
        at: now,
        seconds: 0.0,
        aspect: 0.0,
        part: None,
    };
    let own = head.fittin.unwrap_or(old);
    Some(SetClip {
        file: format!("{}.{}", own.id, kind.0),
        id: own.id,
        workout: own.workout,
        set: own.set,
        at: ms(own.at),
        bytes: head.bytes.unwrap_or(0) as f64,
        seconds: own.seconds,
        from: own.part.map(|(from, _)| from),
        to: own.part.map(|(_, to)| to),
        aspect: own.aspect,
        notes,
    })
}

impl Core {
    pub(crate) fn set_clips(&self, workout: &str) -> Result<Vec<SetClip>, Failure> {
        Ok(self.store.clips(Some(workout))?.into_iter().map(shown).collect())
    }

    /// Whether the workout is there and has the set, and whether it is over.
    fn has_set(&self, workout: &str, set: &str) -> Result<Option<(bool, bool)>, Failure> {
        Ok(self.store.workout(workout)?.map(|record| {
            let workout = record.replay().workout;
            let sets = workout.entries.iter().flat_map(|entry| &entry.sets);
            (sets.into_iter().any(|one| one.id == set), workout.status() != Status::Open)
        }))
    }

    pub(crate) fn save_set_clip(&mut self, clip: SetClip) -> Result<Vec<SetClip>, Failure> {
        new_id(&clip.id)?;
        if !self.has_set(&clip.workout, &clip.set)?.is_some_and(|(there, _)| there) {
            return Err(bad(format!("there is no set {} in {}", clip.set, clip.workout)));
        }
        let others = self.store.clips(Some(&clip.workout))?;
        if others.iter().any(|other| other.set == clip.set && other.id != clip.id) {
            return Err(bad(format!("{} has a video already", clip.set)));
        }
        if self.store.clip(&clip.id)?.is_some_and(|there| there.workout != clip.workout) {
            return Err(bad(format!("{} is the video of another workout", clip.id)));
        }
        let clip = checked(clip)?;
        self.store.save_clip(&clip)?;
        self.set_clips(&clip.workout)
    }

    pub(crate) fn delete_set_clip(&mut self, id: &str) -> Result<Vec<SetClip>, Failure> {
        let clip = self.store.clip(id)?.ok_or_else(|| bad(format!("there is no video {id}")))?;
        self.store.delete_clip(id)?;
        self.set_clips(&clip.workout)
    }

    /// Forgets the videos of what the lifter deleted, and says which files the app can delete.
    /// The set of an open workout may come back with an undo, so its video waits.
    pub(crate) fn loose_clips(&mut self) -> Result<Vec<String>, Failure> {
        let mut files = Vec::new();
        for clip in self.store.clips(None)? {
            let loose = match self.has_set(&clip.workout, &clip.set)? {
                Some((there, over)) => !there && over,
                None => self.store.is_workout_deleted(&clip.workout)?,
            };
            if loose {
                self.store.delete_clip(&clip.id)?;
                files.push(clip.file);
            }
        }
        Ok(files)
    }

    pub(crate) fn clip_heads(&self, id: Option<&str>) -> Result<Vec<ClipHead>, Failure> {
        let clips = match id {
            Some(id) => {
                vec![self.store.clip(id)?.ok_or_else(|| bad(format!("there is no video {id}")))?]
            }
            None => self.store.clips(None)?,
        };
        clips.into_iter().map(head).collect()
    }

    pub(crate) fn find_clips(
        &self,
        heads: &[String],
        into: Option<&ClipPlace>,
        id: &str,
    ) -> Result<Vec<FoundClip>, Failure> {
        new_id(id)?;
        let into = into.filter(|_| heads.len() == 1);
        let mut found: Vec<FoundClip> = Vec::new();
        for text in heads {
            let Some(mut clip) = of_head(text, self.now_ms()) else {
                found.push(FoundClip { found: ClipFound::Unreadable, clip: None });
                continue;
            };
            if let Some(place) = into {
                clip.workout.clone_from(&place.workout);
                clip.set.clone_from(&place.set);
                if clip.id.is_empty() || self.store.clip(&clip.id)?.is_some() {
                    clip.file = clip.file.replacen(&clip.id, id, 1);
                    clip.id = id.into();
                }
            }
            let what = self.what_of(&clip, &found)?;
            found.push(FoundClip { found: what, clip: (what == ClipFound::Fresh).then_some(clip) });
        }
        Ok(found)
    }

    /// `before`: those of the same file.
    fn what_of(&self, clip: &SetClip, before: &[FoundClip]) -> Result<ClipFound, Failure> {
        if clip.workout.is_empty() {
            return Ok(ClipFound::NoSet);
        }
        // What the app finds out by itself is no reason to refuse it.
        let known = SetClip {
            bytes: clip.bytes.max(1.0),
            seconds: if clip.seconds == 0.0 { 1.0 } else { clip.seconds },
            aspect: if clip.aspect == 0.0 { 1.0 } else { clip.aspect },
            ..clip.clone()
        };
        if new_id(&clip.id).is_err() || checked(known).is_err() {
            return Ok(ClipFound::Unreadable);
        }
        let same = |id: &str, workout: &str, set: &str| {
            id == clip.id || (workout == clip.workout && set == clip.set)
        };
        let others = self.store.clips(Some(&clip.workout))?;
        if self.store.clip(&clip.id)?.is_some()
            || others.iter().any(|other| same(&other.id, &other.workout, &other.set))
            || before
                .iter()
                .filter_map(|found| found.clip.as_ref())
                .any(|other| same(&other.id, &other.workout, &other.set))
        {
            return Ok(ClipFound::There);
        }
        let there = self.has_set(&clip.workout, &clip.set)?.is_some_and(|(there, _)| there);
        Ok(if there { ClipFound::Fresh } else { ClipFound::NoSet })
    }
}
