//! Recording an activity as it happens.
//!
//! What is kept is the list of [`Event`]s; everything shown follows from them, so a recording
//! that was cut off is there again up to its last event. The rules are those of 1.x:
//!
//! * Elapsed time is all of it, moving time is without the pauses.
//! * Distance is only counted between two positions that belong together. A pause, a poor
//!   position, more than 15 seconds without one or a jump that is faster than the sport starts
//!   a new segment, and what lies between two segments is not counted.
//! * Steps of less than 3 metres are noise. They count once they add up.
//! * With auto-pause, 10 seconds on one spot stop the clock until the next real step.
//! * Every full kilometre makes a lap, its time read off between the two positions around it.

use std::collections::VecDeque;

use serde::{Deserialize, Serialize};

use crate::activity::Sport;
use crate::route::{Lap, Point, Route};

/// A position that may be further off than this, in metres, is not used.
const POOR: f64 = 50.0;
/// Less than this, in metres, is noise.
const STEP: f64 = 3.0;
/// Longer than this without a position is a gap.
const GAP_MS: i64 = 15_000;
const STILL_MS: i64 = 10_000;
/// The speed right now is that of so much time.
const SPEED_MS: i64 = 10_000;
const KILOMETRE: f64 = 1000.0;

/// Something that happened, `elapsed` milliseconds after the start.
#[derive(Debug, Clone, Copy, PartialEq, Serialize, Deserialize)]
pub struct Event {
    #[serde(rename = "t")]
    pub elapsed: i64,
    #[serde(flatten)]
    pub what: What,
}

#[derive(Debug, Clone, Copy, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum What {
    /// Time went by.
    Tick,
    Fix(Fix),
    Pause,
    Resume,
    /// Nobody knows what happened until the next event: the app was closed, or lost the
    /// position for good.
    Interrupt,
    Lap,
    AutoPause(bool),
    Finish,
}

/// A position from the receiver. `accuracy`: it may be so many metres off.
#[derive(Debug, Clone, Copy, PartialEq, Serialize, Deserialize)]
pub struct Fix {
    pub lat: f64,
    pub lon: f64,
    pub at: i64,
    pub accuracy: f64,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub altitude: Option<f64>,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Phase {
    Recording,
    /// Standing still, with auto-pause on.
    AutoPaused,
    Paused,
    Interrupted,
    Finished,
}

/// A stretch between two positions, for the speed right now.
#[derive(Debug, Clone, Copy)]
struct Stretch {
    until: i64,
    metres: f64,
    ms: i64,
}

#[derive(Debug, Clone)]
pub struct Recorder {
    /// `None`: only the clock is recorded.
    sport: Option<Sport>,
    phase: Phase,
    auto_pause: bool,
    elapsed: i64,
    moving: i64,
    metres: f64,
    route: Route,
    /// The next position starts a new segment.
    gap: bool,
    /// The last position a step was counted from. It stays where it is while there is only
    /// noise.
    anchor: Option<Point>,
    /// The last position that could be used, near or not.
    last: Option<Point>,
    accuracy: Option<f64>,
    /// When the last usable position came, and since when there was no step.
    last_elapsed: Option<i64>,
    still_since: Option<i64>,
    moved_at: Option<i64>,
    speed: VecDeque<Stretch>,
    lap_metres: f64,
    lap_ms: i64,
    next_split: f64,
}

impl Recorder {
    /// A recording that begins now.
    pub fn new(sport: Option<Sport>, auto_pause: bool) -> Self {
        Self {
            sport,
            phase: Phase::Recording,
            auto_pause,
            elapsed: 0,
            moving: 0,
            metres: 0.0,
            route: Route::default(),
            gap: true,
            anchor: None,
            last: None,
            accuracy: None,
            last_elapsed: None,
            still_since: None,
            moved_at: None,
            speed: VecDeque::new(),
            lap_metres: 0.0,
            lap_ms: 0,
            next_split: KILOMETRE,
        }
    }

    pub fn replay<'a>(
        sport: Option<Sport>,
        auto_pause: bool,
        events: impl IntoIterator<Item = &'a Event>,
    ) -> Self {
        let mut recorder = Self::new(sport, auto_pause);
        for event in events {
            recorder.apply(event);
        }
        recorder
    }

    /// An event from before the last one happens now: time does not run back.
    pub fn apply(&mut self, event: &Event) {
        if self.phase == Phase::Finished {
            return;
        }
        let elapsed = event.elapsed.max(self.elapsed);
        if self.phase == Phase::Recording {
            self.moving += elapsed - self.elapsed;
        }
        self.elapsed = elapsed;
        match event.what {
            What::Tick => {}
            What::Fix(fix) => self.fix(&fix),
            What::Pause => self.stop(Phase::Paused),
            What::Interrupt => self.stop(Phase::Interrupted),
            What::Resume => {
                if matches!(self.phase, Phase::Paused | Phase::Interrupted) {
                    self.phase = Phase::Recording;
                }
            }
            What::Lap => self.lap(self.metres, self.moving, false),
            What::AutoPause(on) => {
                self.auto_pause = on;
                if !on && self.phase == Phase::AutoPaused {
                    self.phase = Phase::Recording;
                    self.break_off();
                }
            }
            What::Finish => {
                // The rest after the last mark is a lap too. With a clock alone only when
                // there was a mark, or it would say the time twice.
                if self.sport.is_some() || !self.route.laps.is_empty() {
                    self.lap(self.metres, self.moving, false);
                }
                self.stop(Phase::Finished);
            }
        }
    }

    fn stop(&mut self, phase: Phase) {
        self.phase = phase;
        self.break_off();
    }

    /// What comes next is not joined to what was.
    fn break_off(&mut self) {
        self.gap = true;
        self.anchor = None;
        self.still_since = None;
        self.moved_at = None;
        self.speed.clear();
    }

    fn fix(&mut self, fix: &Fix) {
        let Some(sport) = self.sport else { return };
        if !matches!(self.phase, Phase::Recording | Phase::AutoPaused) {
            return;
        }
        let point = Point { lat: fix.lat, lon: fix.lon, at: fix.at, altitude: fix.altitude };
        let usable = point.is_on_earth() && (0.0..=POOR).contains(&fix.accuracy);
        self.accuracy = usable.then_some(fix.accuracy);
        if !usable {
            self.break_off();
            return;
        }
        let last = self.last;
        if last.is_some_and(|last| point.at <= last.at) {
            return;
        }
        self.last = Some(point);
        self.last_elapsed = Some(self.elapsed);
        let (Some(anchor), Some(last)) = (self.anchor, last) else {
            self.begin(point);
            return;
        };
        // How far and how long since the position before, not since the last step: someone
        // who stood still for a minute did not lose the signal, and did not walk slowly.
        let ms = point.at - last.at;
        let near = last.metres_to(&point);
        if ms > GAP_MS || !(0.0..=sport.fastest() * ms as f64).contains(&(near * 1000.0)) {
            self.break_off();
            self.begin(point);
            return;
        }
        let metres = anchor.metres_to(&point);
        let still = self.elapsed - *self.still_since.get_or_insert(self.elapsed);
        if (0.0..STEP).contains(&metres) {
            if self.auto_pause && still >= STILL_MS {
                self.phase = Phase::AutoPaused;
            }
            return;
        }
        self.still_since = None;
        if self.phase == Phase::AutoPaused {
            self.phase = Phase::Recording;
            self.break_off();
            self.begin(point);
            return;
        }
        self.moved_at = Some(self.elapsed);
        self.speed.retain(|stretch| point.at - stretch.until <= SPEED_MS);
        self.speed.push_back(Stretch { until: point.at, metres: near, ms });
        let before = self.metres;
        self.metres += metres;
        // A kilometre mark was passed after a stop, not somewhere in the minutes of the stop.
        let took = if still >= STILL_MS { ms } else { point.at - anchor.at };
        while self.metres >= self.next_split {
            let after = (self.metres - self.next_split) / (self.metres - before);
            let at = self.moving - (after * took as f64).round() as i64;
            self.lap(self.next_split, at.clamp(self.lap_ms, self.moving), true);
            self.next_split += KILOMETRE;
        }
        self.add(point);
    }

    /// The first position after a gap: nothing to count yet.
    fn begin(&mut self, point: Point) {
        self.gap = true;
        self.add(point);
    }

    fn add(&mut self, point: Point) {
        self.anchor = Some(point);
        if std::mem::take(&mut self.gap) {
            self.route.segments.push(Vec::new());
        }
        self.route.segments.last_mut().expect("one was just made").push(point);
    }

    fn lap(&mut self, metres: f64, ms: i64, automatic: bool) {
        // With a clock alone a lap is a time; outdoors it is a distance too.
        let further = self.sport.is_none() || metres > self.lap_metres;
        if !further || ms <= self.lap_ms {
            return;
        }
        let lap = Lap { metres: metres - self.lap_metres, ms: ms - self.lap_ms, automatic };
        self.route.laps.push(lap);
        (self.lap_metres, self.lap_ms) = (metres, ms);
    }

    pub fn phase(&self) -> Phase {
        self.phase
    }

    pub fn auto_pause(&self) -> bool {
        self.auto_pause
    }

    /// Milliseconds since the start.
    pub fn elapsed(&self) -> i64 {
        self.elapsed
    }

    /// Of these, without the pauses.
    pub fn moving(&self) -> i64 {
        self.moving
    }

    pub fn metres(&self) -> f64 {
        self.metres
    }

    pub fn route(&self) -> &Route {
        &self.route
    }

    /// The time and the distance since the last mark.
    pub fn since_lap(&self) -> Lap {
        let (metres, ms) = (self.metres - self.lap_metres, self.moving - self.lap_ms);
        Lap { metres, ms, automatic: false }
    }

    /// How far off the last position may be, in metres. `None` when it cannot be used, or
    /// there is none for 15 seconds.
    pub fn accuracy(&self) -> Option<f64> {
        let since = self.elapsed - self.last_elapsed?;
        self.accuracy.filter(|_| since <= GAP_MS)
    }

    /// The speed of the last 10 seconds in metres per second. `None` when nothing was measured
    /// in that time.
    pub fn speed_now(&self) -> Option<f64> {
        let recent = self.elapsed - self.moved_at? <= SPEED_MS;
        let ms: i64 = self.speed.iter().map(|stretch| stretch.ms).sum();
        let metres: f64 = self.speed.iter().map(|stretch| stretch.metres).sum();
        recent.then(|| metres * 1000.0 / ms as f64)
    }

    /// The average of the moving time in metres per second.
    pub fn speed(&self) -> Option<f64> {
        (self.moving > 0 && self.metres > 0.0).then(|| self.metres * 1000.0 / self.moving as f64)
    }
}

/// Reads how much time went by off two clocks. The one that counts from the start of the
/// app stops while the phone sleeps; the one on the wall can be set. The one that went
/// further is right, unless the wall clock was set forward, which happens far less often
/// than a phone falling asleep in a pocket.
#[derive(Debug, Clone, Copy)]
pub struct Clocks {
    wall: i64,
    ticks: f64,
}

impl Clocks {
    /// `wall`: milliseconds since 1970. `ticks`: milliseconds of a clock that never runs back.
    pub fn new(wall: i64, ticks: f64) -> Self {
        Self { wall, ticks }
    }

    /// The milliseconds since the last look.
    pub fn step(&mut self, wall: i64, ticks: f64) -> i64 {
        let before = std::mem::replace(self, Self { wall, ticks });
        (wall - before.wall).max((ticks - before.ticks) as i64).max(0)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::route::tests::east;

    const START: i64 = 1_797_741_200_000;

    /// A recording that is played by hand: the clock and the position, in seconds and metres.
    struct Run(Recorder);

    impl Run {
        fn new() -> Self {
            Self::of(Some(Sport::Running), false)
        }

        fn of(sport: Option<Sport>, auto_pause: bool) -> Self {
            Self(Recorder::new(sport, auto_pause))
        }

        fn at(&mut self, seconds: i64, what: What) -> &mut Self {
            self.0.apply(&Event { elapsed: seconds * 1000, what });
            self
        }

        fn fix(&mut self, seconds: i64, metres: f64) -> &mut Self {
            self.fix_of(seconds, metres, 5.0)
        }

        fn fix_of(&mut self, seconds: i64, metres: f64, accuracy: f64) -> &mut Self {
            let at = START + seconds * 1000;
            let Point { lat, lon, altitude, .. } = east(metres, at);
            self.at(seconds, What::Fix(Fix { lat, lon, at, accuracy, altitude }))
        }
    }

    fn close(value: f64, expected: f64) {
        assert!((value - expected).abs() < 0.01, "{value} is not {expected}");
    }

    #[test]
    fn a_run_has_a_distance_a_pace_and_a_lap_for_each_kilometre() {
        let mut run = Run::new();
        for step in 0..=110 {
            run.fix(step * 5, step as f64 * 10.0);
        }
        close(run.0.metres(), 1100.0);
        close(run.0.speed().unwrap(), 2.0);
        assert_eq!((run.0.elapsed(), run.0.moving()), (550_000, 550_000));
        assert_eq!(run.0.route().laps, [Lap { metres: 1000.0, ms: 500_000, automatic: true }]);
        close(run.0.since_lap().metres, 100.0);
        assert_eq!(run.0.since_lap().ms, 50_000);
        run.at(550, What::Finish);
        let last = run.0.route().laps[1];
        close(last.metres, 100.0);
        assert_eq!((last.ms, last.automatic), (50_000, false));
        assert_eq!(run.0.phase(), Phase::Finished);
        assert_eq!(run.0.route().segments.len(), 1);
        assert_eq!(run.0.route().segments[0].len(), 111);
        // It is over.
        run.at(9000, What::Tick).at(9000, What::Resume).at(9000, What::Lap).fix(9001, 1110.0);
        assert_eq!((run.0.elapsed(), run.0.phase()), (550_000, Phase::Finished));
        assert_eq!(run.0.route().laps.len(), 2);
    }

    #[test]
    fn every_kilometre_is_a_lap() {
        let mut run = Run::new();
        for step in 0..=310 {
            run.fix(step * 5, step as f64 * 10.0);
        }
        let laps: Vec<f64> = run.0.route().laps.iter().map(|lap| lap.metres).collect();
        assert_eq!(laps.len(), 3);
        laps.iter().for_each(|metres| close(*metres, 1000.0));
    }

    #[test]
    fn a_kilometre_after_a_stop_does_not_get_the_minutes_of_the_stop() {
        let mut run = Run::new();
        for step in 0..=99 {
            run.fix(step * 5, step as f64 * 10.0);
        }
        // A minute at the traffic lights, and 20 metres in five seconds: the mark is halfway.
        for step in 1..=12 {
            run.fix(495 + step * 5, 990.0);
        }
        run.fix(560, 1010.0);
        let lap = &run.0.route().laps[0];
        close(lap.metres, 1000.0);
        assert!((lap.ms - 557_500).abs() < 10, "{lap:?}");
    }

    #[test]
    fn without_any_time_there_is_no_speed() {
        let mut run = Run::new();
        for (at, metres) in [(START, 0.0), (START + 1000, 4.0)] {
            let Point { lat, lon, altitude, .. } = east(metres, at);
            run.at(0, What::Fix(Fix { lat, lon, at, accuracy: 5.0, altitude }));
        }
        close(run.0.metres(), 4.0);
        assert_eq!((run.0.moving(), run.0.speed()), (0, None));
        close(run.0.speed_now().unwrap(), 4.0);
    }

    #[test]
    fn a_pause_counts_no_time_and_no_distance() {
        let mut run = Run::new();
        run.fix(0, 0.0).fix(5, 10.0).at(5, What::Pause);
        assert_eq!(run.0.phase(), Phase::Paused);
        run.fix(100, 1000.0).at(100, What::Resume).fix(100, 1000.0).fix(105, 1010.0);
        assert_eq!((run.0.moving(), run.0.elapsed()), (10_000, 105_000));
        close(run.0.metres(), 20.0);
        assert_eq!(run.0.route().segments.len(), 2);
        assert_eq!(run.0.route().segments[1][0], east(1000.0, START + 100_000));
        // To resume what goes on changes nothing.
        run.at(105, What::Resume).fix(110, 1020.0);
        close(run.0.metres(), 30.0);
    }

    #[test]
    fn poor_positions_jumps_and_gaps_make_no_distance() {
        let mut run = Run::new();
        run.fix(0, 0.0).fix_of(1, 12.0, 50.1);
        assert_eq!(run.0.accuracy(), None);
        run.fix(2, 200.0);
        // A jump, and then a gap.
        run.fix(3, 10_000.0).fix(50, 10_005.0);
        assert_eq!(run.0.metres(), 0.0);
        assert_eq!(run.0.route().segments.len(), 4);
        // Fifteen seconds are no gap yet, sixteen are.
        run.fix(65, 10_015.0);
        close(run.0.metres(), 10.0);
        run.fix(81, 10_025.0);
        close(run.0.metres(), 10.0);
        // As good as it must be, and as fast as a runner can be.
        run.fix_of(82, 10_036.9, 50.0);
        close(run.0.metres(), 21.9);
        run.fix(83, 10_049.0);
        close(run.0.metres(), 21.9);
        for (sport, metres) in [(Sport::Walking, 5.0), (Sport::Hiking, 7.0), (Sport::Cycling, 35.0)]
        {
            for (more, counted) in [(-0.01, metres - 0.01), (0.01, 0.0)] {
                let mut run = Run::of(Some(sport), false);
                run.fix(0, 0.0).fix(1, metres + more);
                close(run.0.metres(), counted);
            }
        }
    }

    #[test]
    fn old_and_impossible_positions_change_nothing() {
        let mut run = Run::new();
        run.fix(5, 0.0).fix(4, 10.0).fix(5, 10.0);
        assert_eq!(run.0.metres(), 0.0);
        assert_eq!(run.0.elapsed(), 5000, "time does not run back");
        run.fix(6, 5.0);
        close(run.0.metres(), 5.0);
        let nowhere =
            Fix { lat: f64::NAN, lon: 0.0, at: START + 7000, accuracy: 5.0, altitude: None };
        run.at(7, What::Fix(nowhere)).at(7, What::Fix(Fix { lat: 0.0, accuracy: -1.0, ..nowhere }));
        run.fix(8, 10.0);
        close(run.0.metres(), 5.0);
    }

    #[test]
    fn what_was_cut_off_goes_on_without_the_part_nobody_saw() {
        let mut run = Run::new();
        run.fix(0, 0.0).fix(5, 10.0);
        let mut again = Run(run.0.clone());
        again.at(5, What::Interrupt);
        assert_eq!(again.0.phase(), Phase::Interrupted);
        again.at(300, What::Resume).fix(300, 3000.0);
        assert_eq!((again.0.moving(), again.0.elapsed()), (5000, 300_000));
        close(again.0.metres(), 10.0);
    }

    #[test]
    fn a_clock_alone_makes_up_no_distance() {
        let mut ride = Run::of(None, true);
        ride.fix(1200, 2000.0).at(1200, What::Tick);
        assert_eq!((ride.0.metres(), ride.0.speed(), ride.0.accuracy()), (0.0, None, None));
        assert_eq!(ride.0.moving(), 1_200_000);
        assert!(ride.0.route().is_empty());
        // Its laps are times.
        ride.at(1200, What::Lap).at(1200, What::Lap).at(1500, What::Lap).at(1600, What::Finish);
        let laps = &ride.0.route().laps;
        let times: Vec<i64> = laps.iter().map(|lap| lap.ms).collect();
        assert_eq!(times, [1_200_000, 300_000, 100_000]);
        assert!(laps.iter().all(|lap| lap.metres == 0.0 && !lap.automatic));
        let mut ride = Run::of(None, false);
        ride.at(60, What::Finish);
        assert!(ride.0.route().laps.is_empty(), "one lap would say the time twice");
    }

    #[test]
    fn auto_pause_stops_the_clock_on_one_spot() {
        let mut run = Run::of(Some(Sport::Running), true);
        for second in 0..=10 {
            run.fix(second, 0.0);
        }
        // Still since the second position; ten seconds of that end at the twelfth.
        assert_eq!(run.0.phase(), Phase::Recording);
        run.fix(11, 0.0);
        assert_eq!((run.0.phase(), run.0.moving()), (Phase::AutoPaused, 11_000));
        run.fix(60, 0.0);
        assert_eq!(run.0.moving(), 11_000);
        // A real step: the clock runs again, and the step itself is not counted.
        run.fix(61, 0.5).fix(62, 4.0);
        assert_eq!(
            (run.0.phase(), run.0.moving(), run.0.metres()),
            (Phase::Recording, 11_000, 0.0)
        );
        run.fix(64, 10.0);
        close(run.0.metres(), 6.0);
        assert_eq!(run.0.moving(), 13_000);

        // Without auto-pause the clock goes on.
        let mut run = Run::new();
        for second in 0..=60 {
            run.fix(second, 0.0);
        }
        assert_eq!((run.0.phase(), run.0.moving()), (Phase::Recording, 60_000));
    }

    #[test]
    fn positions_every_ten_seconds_keep_it_paused() {
        let mut run = Run::of(Some(Sport::Running), true);
        for second in (0..=60).step_by(10) {
            run.fix(second, 0.0);
        }
        assert_eq!((run.0.phase(), run.0.moving()), (Phase::AutoPaused, 20_000));
        assert_eq!(run.0.route().segments.len(), 1);
        // A gap while paused is no movement either.
        run.fix(120, 200.0);
        assert_eq!((run.0.phase(), run.0.metres()), (Phase::AutoPaused, 0.0));
        run.fix(125, 210.0);
        assert_eq!((run.0.phase(), run.0.metres()), (Phase::Recording, 0.0));
    }

    #[test]
    fn auto_pause_can_be_turned_off_while_it_holds() {
        let mut run = Run::of(Some(Sport::Running), true);
        for second in 0..=20 {
            run.fix(second, 0.0);
        }
        assert!(run.0.auto_pause());
        run.at(30, What::AutoPause(false));
        assert_eq!((run.0.phase(), run.0.auto_pause()), (Phase::Recording, false));
        run.fix(31, 0.0).at(40, What::Tick);
        assert_eq!(run.0.moving(), 11_000 + 10_000);
        run.at(40, What::AutoPause(true));
        assert!(run.0.auto_pause());
        // Paused by hand stays paused.
        run.at(40, What::Pause).at(50, What::AutoPause(false));
        assert_eq!(run.0.phase(), Phase::Paused);
    }

    #[test]
    fn a_jump_after_standing_still_is_still_a_jump() {
        let mut run = Run::new();
        for second in 0..=600 {
            run.fix(second, 0.0);
        }
        run.fix(601, 1000.0);
        assert_eq!((run.0.metres(), run.0.speed_now()), (0.0, None));
        assert!(run.0.route().laps.is_empty());
        assert_eq!(run.0.route().segments.len(), 2);
    }

    #[test]
    fn the_speed_right_now_is_of_the_last_ten_seconds() {
        let mut run = Run::new();
        for second in 0..=600 {
            run.fix(second, 0.0);
        }
        // Standing for ten minutes does not slow down the first steps after it.
        run.fix(601, 4.0).fix(602, 8.0);
        close(run.0.speed_now().unwrap(), 4.0);
        run.fix(607, 18.0);
        close(run.0.speed_now().unwrap(), 18.0 / 7.0);
        // The first two stretches are more than ten seconds old.
        run.fix(613, 30.0);
        close(run.0.speed_now().unwrap(), 22.0 / 11.0);
        run.at(623, What::Tick);
        assert!(run.0.speed_now().is_some());
        run.at(624, What::Tick);
        assert_eq!(run.0.speed_now(), None);
        run.fix(625, 45.0).fix(626, 49.0);
        close(run.0.speed_now().unwrap(), (15.0 + 4.0) / 13.0);
        run.at(626, What::Pause);
        assert_eq!(run.0.speed_now(), None);
    }

    #[test]
    fn a_kilometre_after_a_stop_is_not_dated_back_into_it() {
        let mut run = Run::new();
        for step in 0..=99 {
            run.fix(step * 5, step as f64 * 10.0);
        }
        for second in 500..=1100 {
            run.fix(second, 990.0);
        }
        // From 990 to 1001.5 in a second: 1000 is passed after 10 of the 11.5 metres.
        run.fix(1101, 1001.5);
        let lap = run.0.route().laps[0];
        assert!((lap.ms - 1_100_870).abs() <= 1, "{lap:?}");
    }

    #[test]
    fn a_slow_walk_keeps_the_time_of_its_small_steps() {
        let mut run = Run::of(Some(Sport::Walking), false);
        for second in 0..=1004 {
            run.fix(second, second as f64);
        }
        let lap = run.0.route().laps[0];
        assert!((lap.ms - 1_000_000).abs() <= 2, "{lap:?}");
        close(run.0.speed_now().unwrap(), 1.0);
    }

    #[test]
    fn a_lap_by_hand_starts_the_count_again_and_kilometres_stay_kilometres() {
        let mut run = Run::new();
        for step in 0..=70 {
            run.fix(step * 5, step as f64 * 10.0);
        }
        run.at(350, What::Lap).at(350, What::Lap);
        for step in 71..=100 {
            run.fix(step * 5, step as f64 * 10.0);
        }
        let laps: Vec<_> =
            run.0.route().laps.iter().map(|lap| (lap.metres.round(), lap.automatic)).collect();
        assert_eq!(laps, [(700.0, false), (300.0, true)]);
    }

    #[test]
    fn the_accuracy_is_that_of_the_last_position_while_there_is_one() {
        let mut run = Run::new();
        assert_eq!(run.0.accuracy(), None);
        run.fix_of(1, 0.0, 8.0).at(16, What::Tick);
        assert_eq!(run.0.accuracy(), Some(8.0));
        run.at(17, What::Tick);
        assert_eq!(run.0.accuracy(), None);
    }

    #[test]
    fn a_replay_ends_where_the_recording_did() {
        let mut events = Vec::new();
        for second in 0..200 {
            let at = START + second * 1000;
            let Point { lat, lon, .. } = east(second as f64 * 4.0, at);
            let fix = Fix { lat, lon, at, accuracy: 4.0, altitude: Some(12.0) };
            events.push(Event { elapsed: second * 1000, what: What::Fix(fix) });
        }
        events.push(Event { elapsed: 199_500, what: What::Lap });
        events.push(Event { elapsed: 200_000, what: What::AutoPause(true) });
        events.push(Event { elapsed: 200_000, what: What::Finish });
        let json = serde_json::to_string(&events).unwrap();
        assert!(
            json.contains(r#"{"t":200000,"auto_pause":true},{"t":200000,"finish":null}"#),
            "{}",
            &json[json.len() - 90..]
        );
        let read: Vec<Event> = serde_json::from_str(&json).unwrap();
        assert_eq!(read, events);
        let recorder = Recorder::replay(Some(Sport::Running), false, &read);
        close(recorder.metres(), 796.0);
        assert_eq!((recorder.phase(), recorder.route().laps.len()), (Phase::Finished, 1));
        assert_eq!(recorder.route().segments[0][3].altitude, Some(12.0));
    }

    #[test]
    fn the_clock_that_went_further_is_right() {
        let mut clocks = Clocks::new(START, 100.0);
        assert_eq!(clocks.step(START + 1000, 1100.0), 1000);
        // Asleep for a minute: only the wall clock knows.
        assert_eq!(clocks.step(START + 61_000, 1200.0), 60_000);
        // Set back by an hour: only the other one knows.
        assert_eq!(clocks.step(START - 3_600_000, 2200.0), 1000);
        // The app was started again and the wall clock set back: nobody knows.
        assert_eq!(clocks.step(START - 3_700_000, 5.0), 0);
    }
}
