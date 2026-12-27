//! Cardio: the activities, the records and their routes, and the first page.

use std::cmp::Reverse;
use std::collections::{BTreeSet, HashMap};

use fittin_analytics::Day;
use fittin_cardio::{
    self as cardio, Activity, Icon, Lap, Metric, Metrics, Names, Record, RecordWrong, Route,
    Source, Sport, built_in, drawing, gpx, map,
};
use fittin_store::Kept;

use crate::Core;
use crate::body::new_id;
use crate::convert::{bad, core_ms, ms, same_words};
use crate::numbers::offset_ms;
use crate::progress::wire_date;
use crate::training::VOLUME_WEEKS;
use crate::wire::{
    CardioActivityForm, CardioActivityProblem, CardioActivityView, CardioCard, CardioForm,
    CardioHub, CardioIcon, CardioMetric, CardioProblem, CardioRecordView, CardioSource, CardioWeek,
    CardioWeekView, Failure, LapView, MetricField, MetricValue, Response, RouteCard, RouteFile,
    RouteMapView, RouteMark, RoutePlace, RouteView, Tempo,
};

/// What the ids of the lifter's own activities start with.
const OWN: &str = "user-cardio:";
const DAY_MS: i64 = 86_400_000;
const RECENT: usize = 5;
const QUICK: usize = 4;
/// What a lifter does most often, for the places nothing was done for yet.
const COMMON: [&str; QUICK] =
    ["cardio:incline-walking", "cardio:indoor-cycling", "cardio:running", "cardio:rowing"];

/// The Monday of the week of a day, both counted from 1970-01-01, which was a Thursday.
fn monday_of(day: i64) -> i64 {
    day - (day + 3).rem_euclid(7)
}

fn total(week: &[&Record]) -> CardioWeek {
    let far: Vec<f64> = week.iter().filter_map(|record| record.metres()).collect();
    CardioWeek {
        activities: week.len() as u32,
        seconds: week.iter().map(|record| record.seconds()).sum(),
        km: (!far.is_empty()).then(|| far.iter().sum::<f64>() / 1000.0),
    }
}

/// The activities there are, in the language of the app.
pub(crate) struct Activities {
    /// The lifter's own first; then the built-in ones. With whether it was deleted.
    all: Vec<Kept<Activity>>,
    language: String,
}

impl Activities {
    pub(crate) fn find(&self, id: &str) -> Option<&Kept<Activity>> {
        self.all.iter().find(|kept| kept.doc.id == id)
    }

    /// One that can be done now.
    pub(crate) fn there(&self, id: &str) -> Result<&Activity, Failure> {
        let found = self.find(id).filter(|kept| !kept.deleted);
        found.map(|kept| &kept.doc).ok_or_else(|| bad(format!("there is no activity {id}")))
    }

    pub(crate) fn name<'a>(&'a self, activity: &'a Activity) -> &'a str {
        activity.names.in_language(&self.language)
    }

    /// The activity of a record. One that is not known, as from another device, has only
    /// the name in the record.
    pub(crate) fn of(&self, record: &Record) -> Activity {
        let known = self.find(&record.activity).map(|kept| kept.doc.clone());
        let mut activity = known.unwrap_or_else(|| Activity {
            id: record.activity.clone(),
            names: Names::new(&record.name, ""),
            icon: Icon::Generic,
            sport: None,
            required: vec![Metric::Duration],
            optional: Vec::new(),
        });
        // What the record says stays a part of it when its activity no longer asks for it.
        let more = record.metrics.keys().filter(|metric| !activity.allows(**metric));
        let more: Vec<Metric> = more.copied().collect();
        activity.optional.extend(more);
        activity
    }

    pub(crate) fn card(&self, record: &Record) -> CardioCard {
        let activity = self.of(record);
        let shown = record.shown();
        CardioCard {
            id: record.id.clone(),
            activity: activity.id.clone(),
            name: self.name(&activity).to_string(),
            icon: activity.icon.into(),
            tempo: activity.tempo().into(),
            at: ms(record.at),
            seconds: record.seconds(),
            km: record.metres().filter(|metres| *metres > 0.0).map(|metres| metres / 1000.0),
            pace: shown.get(&Metric::Pace).map(|pace| pace * per_km(activity.tempo())),
            speed: shown.get(&Metric::Speed).map(|speed| speed * 3.6),
            source: record.source.into(),
        }
    }

    pub(crate) fn record_view(
        &self,
        record: &Record,
        route: Option<&Route>,
        deleted: bool,
    ) -> CardioRecordView {
        let activity = self.of(record);
        let mut metrics = record.shown();
        // When both follow from the rest they say the same.
        let other = match activity.tempo() {
            cardio::Tempo::Speed => Metric::Pace,
            cardio::Tempo::Pace(_) => Metric::Speed,
        };
        if !record.metrics.contains_key(&other) {
            metrics.remove(&other);
        }
        let fields = fields(&activity);
        let asked = fields.iter().filter_map(|field| {
            let value = *record.metrics.get(&field.metric.into())?;
            Some(value_of(field.metric.into(), value))
        });
        let form = CardioForm {
            activity: activity.id.clone(),
            at: ms(record.at),
            metrics: asked.collect(),
            elapsed: record.elapsed,
            note: record.note.clone(),
        };
        let shown = |(metric, value): (&Metric, &f64)| {
            let scale = if *metric == Metric::Pace { per_km(activity.tempo()) } else { 1.0 };
            value_of(*metric, value * scale)
        };
        CardioRecordView {
            card: self.card(record),
            elapsed: record.elapsed,
            metrics: metrics.iter().map(shown).collect(),
            note: record.note.clone(),
            laps: route.map_or_else(Vec::new, |route| laps(&route.laps, activity.tempo())),
            route: route.is_some_and(|route| !route.is_empty()),
            fields,
            form,
            deleted,
        }
    }
}

/// The share of a kilometre a pace is for.
pub(crate) fn per_km(tempo: cardio::Tempo) -> f64 {
    match tempo {
        cardio::Tempo::Speed => 1.0,
        cardio::Tempo::Pace(metres) => f64::from(metres) / 1000.0,
    }
}

/// A value in the unit it crosses in.
fn value_of(metric: Metric, value: f64) -> MetricValue {
    MetricValue { metric: metric.into(), value: value * scale(metric) }
}

/// How many of the unit that crosses are in one of the unit that is kept.
fn scale(metric: Metric) -> f64 {
    match metric {
        Metric::Distance => 0.001,
        Metric::Speed => 3.6,
        _ => 1.0,
    }
}

/// The other way: 5.1 km are 5100 m, without the dust of the multiplication.
fn kept_value(metric: Metric, value: f64) -> f64 {
    let kept = value / scale(metric);
    let round = (kept * 1000.0).round() / 1000.0;
    if metric == Metric::Distance && round.is_finite() { round } else { kept }
}

fn fields(activity: &Activity) -> Vec<MetricField> {
    let field = |(metric, required): (Metric, bool)| {
        let (least, most) = metric.limits();
        MetricField {
            metric: metric.into(),
            required,
            least: value_of(metric, least).value,
            most: value_of(metric, most).value,
        }
    };
    activity.fields().into_iter().map(field).collect()
}

fn lap_view(number: usize, lap: &Lap, tempo: cardio::Tempo, share: f64) -> LapView {
    let seconds = lap.ms as f64 / 1000.0;
    let km = (lap.metres > 0.0).then(|| lap.metres / 1000.0);
    let moving = km.filter(|_| seconds > 0.0);
    LapView {
        number: number as u32,
        km,
        seconds,
        pace: moving.map(|km| seconds / km * per_km(tempo)),
        speed: moving.map(|km| km / seconds * 3600.0),
        automatic: lap.automatic,
        share,
    }
}

/// The laps with their bars: the fastest is full, or without distances the longest.
pub(crate) fn laps(laps: &[Lap], tempo: cardio::Tempo) -> Vec<LapView> {
    let far = laps.iter().any(|lap| lap.metres > 0.0);
    let measure = |lap: &Lap| match (far, lap.ms > 0) {
        (_, false) => 0.0,
        (true, true) => lap.metres / lap.ms as f64,
        (false, true) => lap.ms as f64,
    };
    let most = laps.iter().map(measure).fold(0.0, f64::max);
    let share = |lap: &Lap| if most > 0.0 { measure(lap) / most } else { 0.0 };
    let numbered = laps.iter().enumerate();
    numbered.map(|(at, lap)| lap_view(at + 1, lap, tempo, share(lap))).collect()
}

pub(crate) fn problems(wrong: BTreeSet<RecordWrong>) -> Result<Vec<CardioProblem>, Failure> {
    let problem = |wrong| match wrong {
        RecordWrong::Missing(metric) => Ok(CardioProblem::Missing { metric: metric.into() }),
        RecordWrong::Range(metric) => Ok(CardioProblem::Range { metric: metric.into() }),
        // The app only sends what the form asks for.
        RecordWrong::Unknown(metric) => Err(bad(format!("{metric:?} was not asked for"))),
        RecordWrong::HeartRates => Ok(CardioProblem::HeartRates),
        RecordWrong::Elapsed => Ok(CardioProblem::Elapsed),
        RecordWrong::Note => Ok(CardioProblem::Note),
        RecordWrong::Future => Ok(CardioProblem::Future),
    };
    wrong.into_iter().map(problem).collect()
}

/// The record a form makes. `before`: what it was, which keeps where it came from.
pub(crate) fn filled(
    activities: &Activities,
    form: CardioForm,
    before: Record,
) -> Result<(Record, Activity), Failure> {
    let same = form.activity == before.activity;
    // A deleted activity can stay on the records that have it.
    let activity =
        if same { activities.of(&before) } else { activities.there(&form.activity)?.clone() };
    let mut metrics = Metrics::new();
    for MetricValue { metric, value } in form.metrics {
        let metric = metric.into();
        metrics.insert(metric, kept_value(metric, value));
    }
    // A measured pace is not asked for when there is a distance. It holds as long as the
    // time and the distance do.
    let basis = |metrics: &Metrics| {
        [Metric::Duration, Metric::Distance].map(|metric| metrics.get(&metric).copied())
    };
    if same && basis(&metrics) == basis(&before.metrics) {
        let asked: Vec<Metric> = activity.fields().iter().map(|(metric, _)| *metric).collect();
        let hidden = before.metrics.iter().filter(|(metric, _)| !asked.contains(metric));
        metrics.extend(hidden.map(|(metric, value)| (*metric, *value)));
    }
    let record = Record {
        activity: activity.id.clone(),
        name: activities.name(&activity).to_string(),
        at: core_ms(form.at)?,
        metrics,
        elapsed: form.elapsed,
        note: form.note,
        ..before
    };
    Ok((record, activity))
}

pub(crate) fn route_view(route: &Route) -> Result<RouteView, Failure> {
    let drawing = drawing(route).ok_or_else(|| bad("there is no route"))?;
    Ok(RouteView {
        width: drawing.width,
        height: drawing.height,
        lines: lines(&drawing.lines),
        start: place(&drawing.start),
        finish: place(&drawing.finish),
        kilometres: drawing
            .kilometres
            .iter()
            .map(|(km, at)| RouteMark { km: *km, place: place(at) })
            .collect(),
    })
}

fn place((x, y): &cardio::Place) -> RoutePlace {
    RoutePlace { x: *x, y: *y }
}

fn lines(lines: &[Vec<cardio::Place>]) -> Vec<Vec<RoutePlace>> {
    lines.iter().map(|line| line.iter().map(place).collect()).collect()
}

impl Core {
    pub(crate) fn activities(&self) -> Result<Activities, Failure> {
        let mut all = self.store.cardio_activities()?;
        all.extend(built_in().into_iter().map(|doc| Kept { doc, deleted: false }));
        Ok(Activities { all, language: self.language()? })
    }

    /// When each activity was last done.
    fn last_done(&self, records: &[Kept<Record>]) -> HashMap<String, i64> {
        let mut last = HashMap::new();
        for record in records.iter().filter(|kept| !kept.deleted).map(|kept| &kept.doc) {
            last.entry(record.activity.clone()).or_insert(record.at);
        }
        last
    }

    fn activity_view(
        &self,
        activities: &Activities,
        kept: &Kept<Activity>,
        last: &HashMap<String, i64>,
    ) -> CardioActivityView {
        let activity = &kept.doc;
        let metrics = |metrics: &[Metric]| metrics.iter().map(|metric| (*metric).into()).collect();
        CardioActivityView {
            id: activity.id.clone(),
            name: activities.name(activity).to_string(),
            icon: activity.icon.into(),
            gps: activity.sport.is_some(),
            tempo: activity.tempo().into(),
            own: activity.id.starts_with(OWN),
            deleted: kept.deleted,
            fields: fields(activity),
            form: CardioActivityForm {
                name_en: activity.names.en.clone(),
                name_zh: activity.names.zh.clone(),
                icon: activity.icon.into(),
                gps: activity.sport.is_some(),
                required: metrics(&activity.required),
                optional: metrics(&activity.optional),
            },
            last_at: last.get(&activity.id).map(|at| ms(*at)),
        }
    }

    pub(crate) fn cardio_activities(&self) -> Result<Vec<CardioActivityView>, Failure> {
        let activities = self.activities()?;
        let last = self.last_done(&self.store.cardio_records()?);
        let there = activities.all.iter().filter(|kept| !kept.deleted);
        Ok(there.map(|kept| self.activity_view(&activities, kept, &last)).collect())
    }

    fn cardio_activity(&self, id: &str) -> Result<CardioActivityView, Failure> {
        let activities = self.activities()?;
        let last = self.last_done(&self.store.cardio_records()?);
        let kept = activities.find(id).ok_or_else(|| bad(format!("there is no activity {id}")))?;
        Ok(self.activity_view(&activities, kept, &last))
    }

    pub(crate) fn save_cardio_activity(
        &mut self,
        id: &str,
        form: CardioActivityForm,
    ) -> Result<Response, Failure> {
        new_id(id)?;
        if id.strip_prefix(OWN).is_none_or(str::is_empty) {
            return Err(bad(format!("{id:?} is not the id of an activity of the lifter")));
        }
        let icon = form.icon.into();
        let metrics = |metrics: Vec<CardioMetric>| metrics.into_iter().map(Into::into).collect();
        let activity = Activity {
            id: id.to_string(),
            names: Names::new(&form.name_en, &form.name_zh),
            icon,
            // How fast it can be goes by its drawing.
            sport: form.gps.then_some(match icon {
                Icon::Bike => Sport::Cycling,
                Icon::Incline => Sport::Hiking,
                _ => Sport::Running,
            }),
            required: metrics(form.required),
            optional: metrics(form.optional),
        };
        match activity.check() {
            Ok(activity) => {
                let now = self.now_ms();
                self.store.save_cardio_activity(&activity, now)?;
                Ok(Response::CardioActivity(self.cardio_activity(id)?))
            }
            Err(wrong) => {
                Ok(Response::CardioActivityProblems(wrong.into_iter().map(Into::into).collect()))
            }
        }
    }

    pub(crate) fn delete_cardio_activity(
        &mut self,
        id: &str,
        deleted: bool,
    ) -> Result<CardioActivityView, Failure> {
        if !id.starts_with(OWN) {
            return Err(bad(format!("{id:?} is not an activity of the lifter")));
        }
        let now = self.now_ms();
        self.store.delete_cardio_activity(id, deleted, now)?;
        self.cardio_activity(id)
    }

    pub(crate) fn cardio(&self, offset_minutes: i32) -> Result<CardioHub, Failure> {
        let offset = offset_ms(offset_minutes)?;
        let activities = self.activities()?;
        let mut records = self.store.cardio_records()?;
        let last = self.last_done(&records);
        records.retain(|kept| !kept.deleted);

        let mut lately: Vec<&Kept<Activity>> =
            activities.all.iter().filter(|kept| !kept.deleted).collect();
        lately.retain(|kept| last.contains_key(&kept.doc.id));
        lately.sort_by_key(|kept| Reverse(last[&kept.doc.id]));
        let common = COMMON.iter().filter(|id| !last.contains_key(**id));
        lately.extend(common.filter_map(|id| activities.find(id)));

        let now = self.now_ms();
        let today = (now + offset).div_euclid(DAY_MS);
        let monday = monday_of(today) * DAY_MS - offset;
        let week: Vec<&Record> = records
            .iter()
            .map(|kept| &kept.doc)
            .filter(|record| record.at >= monday && record.at <= now)
            .collect();
        Ok(CardioHub {
            open: self.open_recordings(&activities)?,
            quick: lately
                .into_iter()
                .take(QUICK)
                .map(|kept| self.activity_view(&activities, kept, &last))
                .collect(),
            week: total(&week),
            recent: records.iter().take(RECENT).map(|kept| activities.card(&kept.doc)).collect(),
            records: records.len() as u32,
        })
    }

    /// The weeks since the first record, at most as many as the volume page shows. What lies
    /// in the future, after the clock was set back, is in none of them.
    pub(crate) fn cardio_weeks(&self, offset_minutes: i32) -> Result<Vec<CardioWeekView>, Failure> {
        let offset = offset_ms(offset_minutes)?;
        let activities = self.activities()?;
        let now = self.now_ms();
        let mut records = self.store.cardio_records()?;
        records.retain(|kept| !kept.deleted && kept.doc.at <= now);
        let day = |at: i64| (at + offset).div_euclid(DAY_MS);
        let Some(oldest) = records.iter().map(|kept| kept.doc.at).min() else {
            return Ok(Vec::new());
        };
        let this = monday_of(day(now));
        let first = monday_of(day(oldest)).max(this - 7 * (VOLUME_WEEKS - 1));
        let week = |monday: i64| {
            let days = monday..monday + 7;
            let of_week: Vec<&Record> = records
                .iter()
                .map(|kept| &kept.doc)
                .filter(|record| days.contains(&day(record.at)))
                .collect();
            CardioWeekView {
                first: wire_date(Day(monday)),
                last: wire_date(Day(monday + 6)),
                current: monday == this,
                total: total(&of_week),
                cards: of_week.iter().map(|record| activities.card(record)).collect(),
            }
        };
        Ok((0..=(this - first) / 7).map(|n| week(first + 7 * n)).collect())
    }

    pub(crate) fn cardio_records(
        &self,
        before: Option<f64>,
        limit: u32,
    ) -> Result<Vec<CardioCard>, Failure> {
        let before = before.map(core_ms).transpose()?;
        let activities = self.activities()?;
        let records = self.store.cardio_records()?.into_iter().filter(|kept| !kept.deleted);
        let records = records.map(|kept| kept.doc);
        Ok(records
            .filter(|record| before.is_none_or(|before| record.at < before))
            .take(limit as usize)
            .map(|record| activities.card(&record))
            .collect())
    }

    pub(crate) fn kept_record(&self, id: &str) -> Result<Kept<Record>, Failure> {
        self.store.cardio_record(id)?.ok_or_else(|| bad(format!("there is no record {id}")))
    }

    pub(crate) fn cardio_record(&self, id: &str) -> Result<CardioRecordView, Failure> {
        let kept = self.kept_record(id)?;
        let route = self.store.cardio_route(id)?;
        Ok(self.activities()?.record_view(&kept.doc, route.as_ref(), kept.deleted))
    }

    pub(crate) fn save_cardio_record(
        &mut self,
        id: &str,
        form: CardioForm,
    ) -> Result<Response, Failure> {
        new_id(id)?;
        let activities = self.activities()?;
        let before = match self.store.cardio_record(id)? {
            Some(kept) => kept.doc,
            None => Record {
                id: id.to_string(),
                activity: String::new(),
                name: String::new(),
                at: 0,
                metrics: Metrics::new(),
                elapsed: None,
                note: String::new(),
                source: Source::Manual,
                file: None,
            },
        };
        let (record, activity) = filled(&activities, form, before)?;
        let now = self.now_ms();
        match record.check(&activity, now) {
            Ok(record) => {
                self.store.save_cardio_record(&record, now)?;
                Ok(Response::CardioRecord(self.cardio_record(id)?))
            }
            Err(wrong) => Ok(Response::CardioProblems(problems(wrong)?)),
        }
    }

    pub(crate) fn delete_cardio_record(
        &mut self,
        id: &str,
        deleted: bool,
    ) -> Result<CardioRecordView, Failure> {
        let now = self.now_ms();
        self.store.delete_cardio_record(id, deleted, now)?;
        self.cardio_record(id)
    }

    pub(crate) fn route_of(&self, id: &str) -> Result<Route, Failure> {
        if let Some(route) = self.recorded_route(id)? {
            return Ok(route);
        }
        self.store.cardio_route(id)?.ok_or_else(|| bad(format!("{id} has no route")))
    }

    pub(crate) fn route(&self, id: &str) -> Result<RouteView, Failure> {
        route_view(&self.route_of(id)?)
    }

    pub(crate) fn route_map(&self, id: &str, zoom: Option<u32>) -> Result<RouteMapView, Failure> {
        let route = self.route_of(id)?;
        let map = map(&route, zoom).ok_or_else(|| bad("there is no route"))?;
        Ok(RouteMapView {
            lat: map.lat,
            lon: map.lon,
            zoom: map.zoom,
            least_zoom: *cardio::ZOOMS.start(),
            most_zoom: *cardio::ZOOMS.end(),
            width: cardio::MAP_WIDTH,
            height: cardio::MAP_HEIGHT,
            lines: lines(&map.lines),
            start: place(&map.start),
            finish: place(&map.finish),
        })
    }

    pub(crate) fn export_route(&self, id: &str) -> Result<RouteFile, Failure> {
        let record = self.kept_record(id)?.doc;
        let activities = self.activities()?;
        let activity = activities.of(&record);
        let sport = match activity.sport {
            Some(Sport::Cycling) => "cycling",
            Some(Sport::Walking) => "walking",
            Some(Sport::Hiking) => "hiking",
            Some(Sport::Running) => "running",
            None => "other",
        };
        let text = gpx(&self.route_of(id)?, activities.name(&activity), sport)
            .ok_or_else(|| bad("there is no route"))?;
        // The day and the time in UTC, as in the file.
        let start = cardio::time_text(record.at);
        let stamp: String = start.chars().filter(char::is_ascii_digit).take(12).collect();
        Ok(RouteFile { name: format!("fittin-{sport}-{stamp}.gpx"), text })
    }

    pub(crate) fn delete_route(&mut self, id: &str) -> Result<CardioRecordView, Failure> {
        self.kept_record(id)?;
        self.store.delete_cardio_route(id)?;
        self.cardio_record(id)
    }

    pub(crate) fn routes(&self) -> Result<Vec<RouteCard>, Failure> {
        let activities = self.activities()?;
        let bytes: HashMap<String, i64> =
            self.store.cardio_routes()?.into_iter().map(|row| (row.record, row.bytes)).collect();
        let records = self.store.cardio_records()?.into_iter().filter(|kept| !kept.deleted);
        Ok(records
            .filter_map(|kept| {
                let bytes = *bytes.get(&kept.doc.id)? as f64;
                Some(RouteCard { record: activities.card(&kept.doc), bytes })
            })
            .collect())
    }
}

impl From<cardio::Tempo> for Tempo {
    fn from(tempo: cardio::Tempo) -> Self {
        match tempo {
            cardio::Tempo::Speed => Self::KmPerHour,
            cardio::Tempo::Pace(500) => Self::Per500m,
            cardio::Tempo::Pace(100) => Self::Per100m,
            cardio::Tempo::Pace(_) => Self::PerKm,
        }
    }
}

same_words! {
    fittin_cardio::ActivityWrong => CardioActivityProblem { NoName, Name }
    fittin_cardio::Icon => CardioIcon { Run, Incline, Bike, Row, Stairs, Swim, Elliptical, Generic }
    fittin_cardio::Metric => CardioMetric { Duration, Distance, Speed, Pace, Incline, HeartRate, MaxHeartRate, Cadence, Ascent, Calories, Steps, Strokes, PoolLength, Resistance, Power }
    fittin_cardio::Source => CardioSource { Manual, Device, Timer, Gpx, Tcx, Fit, Csv }
}
