//! Videos of sets. The app keeps the files; what is known about them is here.

use fittin_session::Status;
use fittin_store::clips::Clip;

use crate::Core;
use crate::body::new_id;
use crate::convert::{bad, core_ms, ms};
use crate::wire::{Failure, SetClip};

/// A longer one is no video of a set.
const MAX_SECONDS: f64 = 3600.0;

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
    }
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
        let part = clip.from.zip(clip.to);
        let fits = |(from, to): (f64, f64)| 0.0 <= from && from < to && to <= clip.seconds;
        if clip.from.is_some() != clip.to.is_some() || part.is_some_and(|part| !fits(part)) {
            return Err(bad("a part that is not in the video"));
        }
        self.store.save_clip(&Clip {
            id: clip.id,
            workout: clip.workout.clone(),
            set: clip.set,
            at: core_ms(clip.at)?,
            file: clip.file,
            bytes: clip.bytes as u64,
            seconds: clip.seconds,
            part,
        })?;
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
}
