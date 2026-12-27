//! Recording an activity: positions and a clock, what survives a restart, and saving it.

mod common;

use common::*;
use fittin_api::Core;
use fittin_api::wire::{
    CardioActivityForm, CardioForm, CardioHub, CardioIcon, CardioMetric, CardioProblem,
    CardioRecordView, CardioSource, MetricValue, RecordingEvent, RecordingPhase, RecordingView,
    Request, Response, RouteView,
};
use fittin_store::Store;

/// Metres to the east of a point on the equator, in degrees.
fn east(metres: f64) -> f64 {
    metres / 111_195.08
}

fn view(response: Response) -> RecordingView {
    match response {
        Response::Recording(view) => view,
        other => panic!("{other:?}"),
    }
}

/// The app's part: it sends what its clocks say.
struct App {
    core: Core,
    /// What the clock of the app is ahead of the time that is set.
    booted: f64,
}

impl App {
    fn new() -> Self {
        Self { core: core(), booted: START }
    }

    /// Records an activity that the lifter made, with this picture.
    fn with_an_own_activity(icon: CardioIcon) -> Self {
        let mut app = Self::new();
        let form = CardioActivityForm {
            name_en: "Mine".into(),
            name_zh: String::new(),
            icon,
            gps: true,
            required: vec![],
            optional: vec![CardioMetric::Distance],
        };
        let id = "user-cardio:1";
        app.core.answer(Request::SaveCardioActivity { id: id.into(), form });
        app.start("run", id, false);
        app
    }

    fn ticks(&self) -> f64 {
        clock() - self.booted
    }

    fn start(&mut self, id: &str, activity: &str, auto_pause: bool) -> Response {
        let (at, ticks) = (clock(), self.ticks());
        self.core.answer(Request::StartRecording {
            id: id.into(),
            activity: activity.into(),
            at,
            ticks,
            auto_pause,
        })
    }

    fn send(&mut self, id: &str, events: Vec<RecordingEvent>) -> RecordingView {
        let (at, ticks) = (clock(), self.ticks());
        view(self.core.answer(Request::Record { id: id.into(), at, ticks, events, save: false }))
    }

    fn fix(&mut self, metres: f64) -> RecordingView {
        let (lon, at) = (east(metres), clock());
        self.send(
            "run",
            vec![RecordingEvent::Fix { lat: 0.0, lon, at, accuracy: 4.0, altitude: Some(10.0) }],
        )
    }

    /// Runs so many metres at 4 m/s, a position every second.
    fn run(&mut self, from: f64, to: f64) -> RecordingView {
        let mut metres = from;
        let mut last = self.fix(metres);
        while metres < to {
            wait(1000.0);
            metres += 4.0;
            last = self.fix(metres);
        }
        last
    }

    fn look(&mut self, id: &str) -> RecordingView {
        view(self.core.answer(Request::Recording { id: id.into() }))
    }

    fn save(&mut self, id: &str, form: Option<CardioForm>) -> Response {
        self.core.answer(Request::SaveRecording { id: id.into(), form })
    }

    fn hub(&mut self) -> CardioHub {
        match self.core.answer(Request::Cardio { offset_minutes: 0 }) {
            Response::Cardio(hub) => hub,
            other => panic!("{other:?}"),
        }
    }

    fn route(&mut self, id: &str) -> RouteView {
        match self.core.answer(Request::Route { id: id.into() }) {
            Response::Route(route) => route,
            other => panic!("{other:?}"),
        }
    }
}

fn record(response: Response) -> CardioRecordView {
    match response {
        Response::CardioRecord(view) => view,
        other => panic!("{other:?}"),
    }
}

fn close(value: Option<f64>, expected: f64) {
    let value = value.expect("a number");
    assert!((value - expected).abs() < expected * 0.001, "{value} is not {expected}");
}

#[test]
fn a_run_is_recorded_reviewed_and_saved() {
    let mut app = App::new();
    let started = view(app.start("run", "cardio:running", true));
    assert_eq!((started.card.phase, started.gps), (RecordingPhase::Recording, true));
    assert_eq!((started.card.km, started.accuracy, started.pace), (None, None, None));
    assert!(started.auto_pause && started.laps.is_empty() && started.record.is_none());

    let running = app.run(0.0, 1200.0);
    close(running.card.km, 1.2);
    close(running.pace, 250.0);
    close(running.speed, 14.4);
    close(running.pace_now, 250.0);
    close(running.speed_now, 14.4);
    assert_eq!((running.card.seconds, running.elapsed), (300.0, 300.0));
    assert_eq!(running.accuracy, Some(4.0));
    assert_eq!(running.laps.len(), 1);
    assert_eq!((running.laps[0].number, running.laps[0].automatic), (1, true));
    close(running.laps[0].pace, 250.0);
    assert_eq!(running.lap.number, 2);
    close(running.lap.km, 0.2);
    assert!((running.lap.share - 1.0).abs() < 0.01);

    let paused = app.send("run", vec![RecordingEvent::Pause]);
    assert_eq!(paused.card.phase, RecordingPhase::Paused);
    wait(60_000.0);
    let resumed = app.send("run", vec![RecordingEvent::Resume]);
    assert_eq!((resumed.card.seconds, resumed.elapsed), (300.0, 360.0));
    app.run(1200.0, 1600.0);
    let unsaved = app.save("run", None);
    refused(unsaved);
    let over = app.send("run", vec![RecordingEvent::Finish]);
    assert_eq!(over.card.phase, RecordingPhase::Finished);
    let look = over.record.expect("what it will be");
    assert_eq!((look.card.seconds, look.elapsed), (400.0, Some(460.0)));
    assert_eq!((look.card.source, look.route, look.laps.len()), (CardioSource::Device, true, 2));
    assert_eq!(app.hub().open.len(), 1);
    assert_eq!(app.route("run").lines.len(), 2, "the pause is a gap");

    let saved = record(app.save("run", None));
    close(saved.card.km, 1.6);
    assert_eq!((saved.laps.len(), saved.route, saved.card.at), (2, true, START));
    assert_eq!(saved.card.id, "run");
    let page = app.hub();
    assert_eq!((page.open.len(), page.records), (0, 1));
    assert_eq!(app.route("run").kilometres.len(), 1);
    // Asked again, as after a lost answer.
    assert_eq!(record(app.save("run", None)), saved);
    refused(app.start("run", "cardio:running", true));
}

#[test]
fn the_route_can_be_exported_drawn_on_a_map_and_deleted() {
    let mut app = App::new();
    app.start("run", "cardio:running", false);
    app.run(0.0, 40.0);
    app.send("run", vec![RecordingEvent::Finish]);
    record(app.save("run", None));
    let id = || "run".to_string();
    let Response::RouteFile(file) = app.core.answer(Request::ExportRoute { id: id() }) else {
        panic!()
    };
    assert_eq!(file.name, "fittin-running-202512171933.gpx");
    assert_eq!(file.text.matches("<trkpt").count(), 11);
    let Response::RouteMap(map) = app.core.answer(Request::RouteMap { id: id(), zoom: None })
    else {
        panic!()
    };
    assert_eq!((map.zoom, map.least_zoom, map.most_zoom), (17, 3, 17));
    assert_eq!((map.width, map.height, map.lines.len()), (600.0, 360.0, 1));
    let Response::Routes(routes) = app.core.answer(Request::Routes) else { panic!() };
    assert_eq!(routes[0].record.id, "run");
    assert!(routes[0].bytes > 100.0);
    let left = record(app.core.answer(Request::DeleteRoute { id: id() }));
    assert_eq!((left.route, left.laps.len()), (false, 0));
    close(left.card.km, 0.04);
    refused(app.core.answer(Request::Route { id: id() }));
}

#[test]
fn a_ride_by_the_clock_goes_on_while_the_app_is_closed() {
    let dir = TempDir::new("ride");
    let path = dir.file("fittin.db");
    set_clock(START);
    let mut app = App { core: Core::open(path.clone(), clock).unwrap(), booted: START };
    let started = view(app.start("ride", "cardio:indoor-cycling", false));
    assert_eq!((started.gps, started.card.km), (false, None));
    wait(600_000.0);
    assert_eq!(app.send("ride", vec![]).card.seconds, 600.0);
    assert_eq!(app.hub().open[0].seconds, 600.0);
    drop(app);
    // Its clock is right without a line in the database for every look at it.
    let (_, written) = Store::open(&path).unwrap().recording("ride").unwrap().unwrap();
    assert_eq!(written, []);
    wait(600_000.0);
    let mut app = App { core: Core::open(path, clock).unwrap(), booted: clock() };
    let open = &app.hub().open[0];
    assert_eq!((open.phase, open.seconds), (RecordingPhase::Recording, 1200.0));
    let view = app.send("ride", vec![RecordingEvent::Lap]);
    assert_eq!((view.card.seconds, view.laps[0].seconds), (1200.0, 1200.0));
    assert_eq!((view.laps[0].km, view.laps[0].share), (None, 1.0));
    wait(300_000.0);
    app.send("ride", vec![RecordingEvent::Finish]);
    let saved = record(app.save("ride", None));
    assert_eq!((saved.card.source, saved.card.seconds), (CardioSource::Timer, 1500.0));
    assert_eq!((saved.elapsed, saved.route, saved.laps.len()), (None, false, 2));
    assert_eq!(saved.laps[1].share, 0.25);
}

#[test]
fn a_run_stops_where_the_app_was_killed_and_makes_nothing_up() {
    let dir = TempDir::new("killed");
    let path = dir.file("fittin.db");
    set_clock(START);
    let mut app = App { core: Core::open(path.clone(), clock).unwrap(), booted: START };
    app.start("run", "cardio:running", false);
    // Thirteen seconds: the last three are not written yet.
    app.run(0.0, 52.0);
    drop(app);
    wait(100_000.0);
    let mut app = App { core: Core::open(path.clone(), clock).unwrap(), booted: clock() };
    let open = app.hub().open.remove(0);
    assert_eq!((open.phase, open.seconds), (RecordingPhase::Interrupted, 10.0));
    close(open.km, 0.04);
    assert_eq!(app.look("run").card.phase, RecordingPhase::Interrupted);
    let going = app.send("run", vec![RecordingEvent::Resume]);
    assert_eq!((going.card.phase, going.card.seconds), (RecordingPhase::Recording, 10.0));
    assert_eq!(going.elapsed, 113.0);
    let later = app.run(900.0, 940.0);
    close(later.card.km, 0.08);
    drop(app);

    // Leaving the screen writes all of it.
    wait(1000.0);
    let mut app = App { core: Core::open(path.clone(), clock).unwrap(), booted: clock() };
    app.send("run", vec![RecordingEvent::Resume]);
    app.run(2000.0, 2008.0);
    let (at, ticks) = (clock(), app.ticks());
    app.core.answer(Request::Record { id: "run".into(), at, ticks, events: vec![], save: true });
    drop(app);
    let mut app = App { core: Core::open(path, clock).unwrap(), booted: clock() };
    close(app.look("run").card.km, 0.088);
}

#[test]
fn a_lap_that_took_no_time_has_no_pace() {
    let mut app = App::new();
    app.start("run", "cardio:running", false);
    // Two positions that came at once, as after the phone woke up.
    let at = clock();
    let fix = |metres: f64, at| {
        let lon = east(metres);
        RecordingEvent::Fix { lat: 0.0, lon, at, accuracy: 4.0, altitude: None }
    };
    let lap = app.send("run", vec![fix(0.0, at - 1000.0), fix(4.0, at)]).lap;
    close(lap.km, 0.004);
    assert_eq!((lap.seconds, lap.pace, lap.speed, lap.share), (0.0, None, None, 0.0));
}

#[test]
fn a_lap_says_how_fast_it_was() {
    let mut app = App::new();
    app.start("run", "cardio:running", false);
    app.run(0.0, 400.0);
    let done = app.send("run", vec![RecordingEvent::Lap]);
    let lap = &done.laps[0];
    close(lap.km, 0.4);
    close(lap.pace, 250.0);
    close(lap.speed, 14.4);

    // The pace of a swim is for 100 metres, also in its laps.
    let mut app = App::with_an_own_activity(CardioIcon::Swim);
    app.run(0.0, 400.0);
    let done = app.send("run", vec![RecordingEvent::Lap]);
    close(done.laps[0].pace, 25.0);
}

/// A jump faster than anybody goes is a mistake of the receiver.
#[test]
fn the_picture_of_an_own_activity_says_how_fast_it_can_be() {
    let counted = |icon: CardioIcon, speed: f64| {
        let mut app = App::with_an_own_activity(icon);
        app.fix(0.0);
        wait(1000.0);
        app.fix(speed).card.km.unwrap() > 0.0
    };
    for (icon, fastest) in
        [(CardioIcon::Bike, 35.0), (CardioIcon::Incline, 7.0), (CardioIcon::Run, 12.0)]
    {
        assert!(counted(icon, fastest - 0.5) && !counted(icon, fastest + 0.5), "{icon:?}");
    }
}

#[test]
fn the_time_without_a_signal_is_written_too() {
    let dir = TempDir::new("no-signal");
    let path = dir.file("fittin.db");
    set_clock(START);
    let mut app = App { core: Core::open(path.clone(), clock).unwrap(), booted: START };
    app.start("run", "cardio:running", false);
    for _ in 0..4 {
        wait(2000.0);
        app.send("run", vec![]);
    }
    drop(app);
    // Six seconds were written at once, the two after them were not yet.
    let mut app = App { core: Core::open(path.clone(), clock).unwrap(), booted: clock() };
    let card = app.look("run").card;
    assert_eq!((card.phase, card.seconds), (RecordingPhase::Interrupted, 6.0));
    app.send("run", vec![RecordingEvent::Resume]);
    wait(3000.0);
    let (at, ticks) = (clock(), app.ticks());
    app.core.answer(Request::Record { id: "run".into(), at, ticks, events: vec![], save: true });
    drop(app);
    let mut app = App { core: Core::open(path, clock).unwrap(), booted: clock() };
    assert_eq!(app.look("run").card.seconds, 9.0, "leaving the screen writes all of it");
}

/// Some receivers say "not a number". It once made the recording unreadable afterwards.
#[test]
fn a_position_that_is_no_number_does_not_spoil_the_recording() {
    let dir = TempDir::new("no-number");
    let path = dir.file("fittin.db");
    set_clock(START);
    let mut app = App { core: Core::open(path.clone(), clock).unwrap(), booted: START };
    app.start("run", "cardio:running", false);
    app.run(0.0, 40.0);
    let nan = f64::NAN;
    for (lat, lon, accuracy) in [(nan, 0.0, 4.0), (0.0, f64::INFINITY, 4.0), (0.0, 0.0, nan)] {
        let fix = RecordingEvent::Fix { lat, lon, at: clock(), accuracy, altitude: Some(f64::NAN) };
        assert_eq!(app.send("run", vec![fix]).accuracy, None);
    }
    app.send("run", vec![RecordingEvent::Pause]);
    drop(app);
    let mut app = App { core: Core::open(path, clock).unwrap(), booted: clock() };
    close(app.look("run").card.km, 0.04);
}

#[test]
fn the_time_is_right_when_the_phone_sleeps_and_when_its_clock_is_set() {
    let mut app = App::new();
    app.start("ride", "cardio:rowing", false);
    // Asleep for a minute: the clock of the app stood still.
    wait(60_000.0);
    app.booted += 60_000.0;
    assert_eq!(app.send("ride", vec![]).card.seconds, 60.0);
    // Someone sets the clock back by an hour.
    wait(-HOUR);
    app.booted -= HOUR;
    wait(5000.0);
    app.send("ride", vec![]);
    assert_eq!(app.look("ride").card.seconds, 65.0);
    for ticks in [f64::NAN, f64::INFINITY] {
        let request =
            Request::Record { id: "ride".into(), at: clock(), ticks, events: vec![], save: false };
        refused(app.core.answer(request));
    }
}

#[test]
fn a_run_without_a_distance_asks_for_it() {
    let mut app = App::new();
    app.start("run", "cardio:running", false);
    wait(600_000.0);
    let over = app.send("run", vec![RecordingEvent::Finish]);
    let missing = CardioProblem::Missing { metric: CardioMetric::Distance };
    match app.save("run", None) {
        Response::CardioProblems(problems) => assert_eq!(problems, [missing]),
        other => panic!("{other:?}"),
    }
    let mut form = over.record.unwrap().form;
    form.metrics.push(MetricValue { metric: CardioMetric::Distance, value: 2.0 });
    form.note = "tunnel".into();
    let saved = record(app.save("run", Some(form)));
    assert_eq!((saved.card.km, saved.note.as_str()), (Some(2.0), "tunnel"));
    assert_eq!((saved.card.source, saved.route), (CardioSource::Device, false));
}

#[test]
fn one_activity_goes_on_at_a_time() {
    let mut app = App::new();
    app.start("run", "cardio:running", false);
    let again = view(app.start("run", "cardio:rowing", true));
    assert_eq!(again.card.name, "Running", "it began once");
    refused(app.start("ride", "cardio:rowing", false));
    refused(app.start("ride", "cardio:chess", false));
    app.fix(0.0);
    app.send("run", vec![RecordingEvent::Finish]);
    // The one that is over waits to be saved, and another can begin.
    wait(1000.0);
    view(app.start("ride", "cardio:rowing", false));
    wait(5000.0);
    let open = app.hub().open;
    let phases: Vec<_> = open.iter().map(|card| (card.id.as_str(), card.phase)).collect();
    assert_eq!(phases, [("ride", RecordingPhase::Recording), ("run", RecordingPhase::Finished)]);
    assert_eq!((open[0].seconds, open[1].seconds), (5.0, 0.0));
    let gone = view(app.core.answer(Request::DiscardRecording { id: "run".into() }));
    assert_eq!(gone.card.id, "run");
    view(app.core.answer(Request::DiscardRecording { id: "ride".into() }));
    assert_eq!(app.hub().open.len(), 0);
    refused(app.core.answer(Request::Recording { id: "ride".into() }));
    refused(app.core.answer(Request::DiscardRecording { id: "ride".into() }));
    let at = clock();
    let gone = Request::Record { id: "ride".into(), at, ticks: 0.0, events: vec![], save: false };
    refused(app.core.answer(gone));
}

#[test]
fn a_backup_brings_back_what_was_being_recorded() {
    let dir = TempDir::new("recording-backup");
    set_clock(START);
    let mut app = App { core: Core::open(dir.file("fittin.db"), clock).unwrap(), booted: START };
    app.start("run", "cardio:running", false);
    app.run(0.0, 8.0);
    app.send("run", vec![RecordingEvent::Pause]);
    let Response::Backups(backups) = app.core.answer(Request::MakeBackup) else { panic!() };
    wait(1000.0);
    app.send("run", vec![RecordingEvent::Resume, RecordingEvent::Finish]);
    wait(1000.0);
    app.core.answer(Request::RestoreBackup { name: backups[0].name.clone() });
    assert_eq!(app.look("run").card.phase, RecordingPhase::Paused);
}

#[test]
fn a_position_of_a_broken_receiver_is_refused_or_passed_over() {
    let mut app = App::new();
    app.start("run", "cardio:running", false);
    let fix =
        |at, altitude| RecordingEvent::Fix { lat: 0.0, lon: 0.0, at, accuracy: 4.0, altitude };
    let (at, ticks) = (clock(), 0.0);
    let events = vec![fix(f64::NAN, None)];
    refused(app.core.answer(Request::Record { id: "run".into(), at, ticks, events, save: false }));
    let view = app.send("run", vec![fix(at, Some(f64::NAN))]);
    assert_eq!(view.card.km, Some(0.0));
}

#[test]
fn a_rower_reads_the_time_for_500_metres() {
    let mut app = App::new();
    let form = CardioActivityForm {
        name_en: "Lake rowing".into(),
        name_zh: String::new(),
        icon: CardioIcon::Row,
        gps: true,
        required: vec![],
        optional: vec![],
    };
    let made = app.core.answer(Request::SaveCardioActivity { id: "user-cardio:lake".into(), form });
    let Response::CardioActivity(made) = made else { panic!("{made:?}") };
    view(app.start("run", &made.id, false));
    // At 4 m/s.
    close(app.run(0.0, 200.0).pace, 125.0);
}
