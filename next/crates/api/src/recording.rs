//! Recording an activity: what happens is kept in the core and written every few seconds.

use fittin_cardio::{
    Activity, Clocks, Event, Fix, Metric, Metrics, Phase, Record, Recorder, Route, Source, What,
};
use fittin_store::cardio::RecordingStart;

use crate::Core;
use crate::body::new_id;
use crate::cardio::{Activities, filled, laps, per_km, problems};
use crate::convert::{bad, core_ms, ms, same_words};
use crate::wire::{
    CardioForm, Failure, RecordingCard, RecordingEvent, RecordingPhase, RecordingView, Response,
};

/// Positions are written this often. Everything else is written at once.
const WRITE_MS: i64 = 5000;

/// A recording in memory, with what is not written yet.
#[derive(Debug)]
pub(crate) struct Live {
    start: RecordingStart,
    recorder: Recorder,
    /// `None` until the app says the time: after a restart nobody knows what its clock showed.
    clocks: Option<Clocks>,
    unsaved: Vec<Event>,
    saved_at: i64,
}

impl Live {
    fn new(start: RecordingStart, events: &[Event]) -> Self {
        let recorder = Recorder::replay(start.activity.sport, start.auto_pause, events);
        let saved_at = recorder.elapsed();
        Self { start, recorder, clocks: None, unsaved: Vec::new(), saved_at }
    }

    /// One that was read after the app was closed. Nobody saw where the lifter went since then.
    /// A clock alone goes on: how long it takes does not need the app.
    fn found(start: RecordingStart, events: &[Event]) -> Self {
        let mut live = Self::new(start, events);
        let going = matches!(live.recorder.phase(), Phase::Recording | Phase::AutoPaused);
        if going && live.start.activity.sport.is_some() {
            live.happened(live.recorder.elapsed(), What::Interrupt);
        }
        live
    }

    pub(crate) fn happened(&mut self, elapsed: i64, what: What) {
        let event = Event { elapsed, what };
        self.recorder.apply(&event);
        self.unsaved.push(event);
    }

    /// The milliseconds since the start by the clocks of the app.
    fn elapsed(&mut self, at: i64, ticks: f64) -> i64 {
        let before = self.recorder.elapsed();
        match &mut self.clocks {
            Some(clocks) => before + clocks.step(at, ticks),
            None => {
                self.clocks = Some(Clocks::new(at, ticks));
                before.max(at - self.start.at)
            }
        }
    }

    fn is_over(&self) -> bool {
        self.recorder.phase() == Phase::Finished
    }

    /// The record it makes.
    fn record(&self, activities: &Activities) -> Record {
        let activity = &self.start.activity;
        let mut metrics =
            Metrics::from([(Metric::Duration, self.recorder.moving() as f64 / 1000.0)]);
        if self.recorder.metres() > 0.0 {
            metrics.insert(Metric::Distance, self.recorder.metres());
        }
        let elapsed = self.recorder.elapsed();
        Record {
            id: self.start.id.clone(),
            activity: activity.id.clone(),
            name: activities.name(activity).to_string(),
            at: self.start.at,
            metrics,
            elapsed: (elapsed > self.recorder.moving()).then_some(elapsed as f64 / 1000.0),
            note: String::new(),
            source: if activity.sport.is_some() { Source::Device } else { Source::Timer },
            file: None,
        }
    }

    fn card(&self, activities: &Activities) -> RecordingCard {
        let activity = &self.start.activity;
        RecordingCard {
            id: self.start.id.clone(),
            activity: activity.id.clone(),
            name: activities.name(activity).to_string(),
            icon: activity.icon.into(),
            phase: self.recorder.phase().into(),
            started_at: ms(self.start.at),
            seconds: self.recorder.moving() as f64 / 1000.0,
            km: self.km(),
        }
    }

    /// `None` while no position came: 0 would say that the lifter has not moved.
    fn km(&self) -> Option<f64> {
        (!self.recorder.route().is_empty()).then(|| self.recorder.metres() / 1000.0)
    }

    fn view(&self, activities: &Activities) -> RecordingView {
        let recorder = &self.recorder;
        let tempo = self.start.activity.tempo();
        let pace = |speed: Option<f64>| speed.map(|speed| 1000.0 / speed * per_km(tempo));
        let speed = |speed: Option<f64>| speed.map(|speed| speed * 3.6);
        // The lap that goes on is measured with those that are done.
        let route = recorder.route();
        let mut all = laps(&[&route.laps[..], &[recorder.since_lap()]].concat(), tempo);
        let lap = all.pop().expect("one was just put in");
        RecordingView {
            card: self.card(activities),
            gps: self.start.activity.sport.is_some(),
            tempo: tempo.into(),
            auto_pause: recorder.auto_pause(),
            elapsed: recorder.elapsed() as f64 / 1000.0,
            pace: pace(recorder.speed()),
            speed: speed(recorder.speed()),
            pace_now: pace(recorder.speed_now()),
            speed_now: speed(recorder.speed_now()),
            accuracy: recorder.accuracy(),
            laps: all,
            lap,
            record: self
                .is_over()
                .then(|| activities.record_view(&self.record(activities), Some(route), false))
                .map(Box::new),
        }
    }
}

fn what(event: RecordingEvent) -> Result<What, Failure> {
    Ok(match event {
        RecordingEvent::Fix { lat, lon, at, accuracy, altitude } => {
            // What is no number cannot be written, and the whole recording would be lost with
            // it. An accuracy below 0 says the same: there is a receiver, but no position.
            let known = [lat, lon, accuracy].iter().all(|number| number.is_finite());
            let (lat, lon, accuracy) = if known { (lat, lon, accuracy) } else { (0.0, 0.0, -1.0) };
            let altitude = altitude.filter(|metres| metres.is_finite());
            What::Fix(Fix { lat, lon, at: core_ms(at)?, accuracy, altitude })
        }
        RecordingEvent::Pause => What::Pause,
        RecordingEvent::Resume => What::Resume,
        RecordingEvent::Interrupt => What::Interrupt,
        RecordingEvent::Lap => What::Lap,
        RecordingEvent::AutoPause { on } => What::AutoPause(on),
        RecordingEvent::Finish => What::Finish,
    })
}

impl Core {
    fn is_live(&self, id: &str) -> bool {
        self.live.as_ref().is_some_and(|live| live.start.id == id)
    }

    /// The recording as the database has it.
    fn stored(&self, id: &str) -> Result<Live, Failure> {
        let found = self.store.recording(id)?;
        let (start, events) = found.ok_or_else(|| bad(format!("there is no recording {id}")))?;
        Ok(Live::found(start, &events))
    }

    /// Looks at a recording without touching it.
    fn look<T>(&self, id: &str, at: impl FnOnce(&Live) -> T) -> Result<T, Failure> {
        match &self.live {
            Some(live) if live.start.id == id => Ok(at(live)),
            _ => Ok(at(&self.stored(id)?)),
        }
    }

    /// Writes what is not written yet. When that fails it is still there for the next time.
    pub(crate) fn write_live(&mut self) -> Result<(), Failure> {
        let Some(live) = &mut self.live else { return Ok(()) };
        self.store.add_events(&live.start.id, &live.unsaved)?;
        live.unsaved.clear();
        live.saved_at = live.recorder.elapsed();
        Ok(())
    }

    /// Everything that is not saved as a record, newest first.
    pub(crate) fn open_recordings(
        &self,
        activities: &Activities,
    ) -> Result<Vec<RecordingCard>, Failure> {
        let now = self.now_ms();
        let card = |live: &Live| {
            let mut card = live.card(activities);
            if live.recorder.phase() == Phase::Recording {
                // The clock goes on between two looks of the app.
                let since = (now - live.start.at - live.recorder.elapsed()).max(0);
                card.seconds += since as f64 / 1000.0;
            }
            card
        };
        self.store.recordings()?.iter().map(|id| self.look(id, card)).collect()
    }

    pub(crate) fn start_recording(
        &mut self,
        id: &str,
        activity: &str,
        (at, ticks): (f64, f64),
        auto_pause: bool,
    ) -> Result<RecordingView, Failure> {
        new_id(id)?;
        // Asked twice, it began once.
        if self.store.recording(id)?.is_none() {
            for other in self.store.recordings()? {
                if !self.look(&other, Live::is_over)? {
                    return Err(bad(format!("{other} is not finished")));
                }
            }
            if self.store.cardio_record(id)?.is_some() {
                return Err(bad(format!("{id} is a record already")));
            }
            let activity: Activity = self.activities()?.there(activity)?.clone();
            let start =
                RecordingStart { id: id.to_string(), activity, at: core_ms(at)?, auto_pause };
            self.write_live()?;
            self.store.start_recording(&start)?;
            let mut live = Live::new(start, &[]);
            live.clocks = Some(Clocks::new(core_ms(at)?, ticks));
            self.live = Some(live);
        }
        self.recording(id)
    }

    pub(crate) fn record_events(
        &mut self,
        id: &str,
        (at, ticks): (f64, f64),
        events: Vec<RecordingEvent>,
        save: bool,
    ) -> Result<RecordingView, Failure> {
        let at = core_ms(at)?;
        if !ticks.is_finite() {
            return Err(bad(format!("{ticks} is not a time")));
        }
        let events = events.into_iter().map(what).collect::<Result<Vec<_>, _>>()?;
        if !self.is_live(id) {
            let found = self.stored(id)?;
            self.write_live()?;
            self.live = Some(found);
        }
        let live = self.live.as_mut().expect("it is live now");
        let elapsed = live.elapsed(at, ticks);
        let mut now = save;
        for what in events {
            now |= !matches!(what, What::Fix(_));
            live.happened(elapsed, what);
        }
        if elapsed > live.recorder.elapsed() {
            // Shown at once, but only written when there was no position for a while: a clock
            // alone is right again after a restart without it.
            live.recorder.apply(&Event { elapsed, what: What::Tick });
            if live.start.activity.sport.is_some() && elapsed - live.saved_at >= WRITE_MS {
                live.unsaved.push(Event { elapsed, what: What::Tick });
            }
        }
        if now || elapsed - live.saved_at >= WRITE_MS {
            self.write_live()?;
        }
        self.recording(id)
    }

    pub(crate) fn recording(&self, id: &str) -> Result<RecordingView, Failure> {
        let activities = self.activities()?;
        self.look(id, |live| live.view(&activities))
    }

    /// The route of a recording that is not saved yet.
    pub(crate) fn recorded_route(&self, id: &str) -> Result<Option<Route>, Failure> {
        if self.is_live(id) || self.store.recording(id)?.is_some() {
            return Ok(Some(self.look(id, |live| live.recorder.route().clone())?));
        }
        Ok(None)
    }

    pub(crate) fn discard_recording(&mut self, id: &str) -> Result<RecordingView, Failure> {
        let view = self.recording(id)?;
        self.store.discard_recording(id)?;
        if self.is_live(id) {
            self.live = None;
        }
        Ok(view)
    }

    pub(crate) fn save_recording(
        &mut self,
        id: &str,
        form: Option<CardioForm>,
    ) -> Result<Response, Failure> {
        // Asked twice, it is saved once.
        if self.store.recording(id)?.is_none() && self.store.cardio_record(id)?.is_some() {
            return Ok(Response::CardioRecord(self.cardio_record(id)?));
        }
        let activities = self.activities()?;
        let (over, record, activity, route) = self.look(id, |live| {
            let record = live.record(&activities);
            let route = live.recorder.route().clone();
            (live.is_over(), record, live.start.activity.clone(), route)
        })?;
        if !over {
            return Err(bad(format!("{id} is not finished")));
        }
        let (record, activity) = match form {
            Some(form) => filled(&activities, form, record)?,
            None => (record, activity),
        };
        let now = self.now_ms();
        match record.check(&activity, now) {
            Ok(record) => {
                self.store.finish_recording(&record, &route, now)?;
                if self.is_live(id) {
                    self.live = None;
                }
                Ok(Response::CardioRecord(self.cardio_record(id)?))
            }
            Err(wrong) => Ok(Response::CardioProblems(problems(wrong)?)),
        }
    }
}

same_words! {
    fittin_cardio::Phase => RecordingPhase { Recording, AutoPaused, Paused, Interrupted, Finished }
}
