//! What the assistant reads and proposes about the body, and the hard sets of each muscle.

use std::collections::BTreeMap;

use fittin_agent::tools::{BodyArgs, DeleteMeasurementArgs, MeasurementArgs, VolumeArgs};
use fittin_body::Measurement;
use serde_json::{Value, json};

use super::changes::{Proposed, Undo, row};
use super::reads::{Read, put, snake, text, unit};
use super::show::Shown;
use super::{No, dates, no};
use crate::Core;
use crate::convert::ms;
use crate::numbers::offset_ms;
use crate::wire::{
    AgentChange, BodyValue, ChangeLabel, ChangeValue, Date, Failure, Length, LengthUnit, LiftGroup,
    MeasurementForm, MeasurementProblem, Muscle, MuscleSets, Response, VolumeBy, VolumeWeek,
    Weight, Work,
};

const USUAL_VOLUME_WEEKS: u32 = 4;
/// As many as the page of the weekly volume has.
pub(super) const MOST_VOLUME_WEEKS: u32 = 12;
const USUAL_BODY_DAYS: u32 = 90;
/// Measurements that are told one by one.
const MOST_MEASUREMENTS: usize = 30;
/// Muscles a lifter trains on purpose. When one of them got nothing, the model is told.
const MAIN: [Muscle; 12] = [
    Muscle::Chest,
    Muscle::AnteriorDeltoids,
    Muscle::LateralDeltoids,
    Muscle::RearDeltoids,
    Muscle::Triceps,
    Muscle::Biceps,
    Muscle::Lats,
    Muscle::UpperBack,
    Muscle::LowerBack,
    Muscle::Glutes,
    Muscle::Quadriceps,
    Muscle::Hamstrings,
];

fn name(muscle: Muscle) -> String {
    snake(&format!("{muscle:?}"))
}

fn date(date: Date) -> String {
    format!("{:04}-{:02}-{:02}", date.year, date.month, date.day)
}

/// To the tenth.
fn short(value: f64) -> f64 {
    (value * 10.0).round() / 10.0
}

fn length_unit(unit: LengthUnit) -> &'static str {
    match unit {
        LengthUnit::Cm => "cm",
        LengthUnit::Inch => "in",
    }
}

fn work(work: Work) -> Value {
    json!({ "hard_sets": work.hard_sets, "volume": text(work.volume) })
}

fn week(week: &VolumeWeek) -> Value {
    let mut told =
        json!({ "from": date(week.first), "to": date(week.last), "all": work(week.all) });
    if week.current {
        told["not_over_yet"] = json!(true);
    }
    for (group, of) in [
        (LiftGroup::Squat, week.squat),
        (LiftGroup::Bench, week.bench),
        (LiftGroup::Deadlift, week.deadlift),
        (LiftGroup::Other, week.other),
    ] {
        if of.hard_sets > 0 {
            told[format!("{group:?}").to_lowercase()] = work(of);
        }
    }
    told
}

fn muscle(load: &MuscleSets) -> Value {
    let most = load.exercises.iter().take(3).map(|part| part.exercise.name.as_str());
    json!({
        "muscle": name(load.muscle),
        "hard_sets_a_week": short(load.sets_a_week),
        "most_from": most.collect::<Vec<_>>(),
    })
}

/// One value of the body: the last one, how it moves, and the average of each week.
fn value(of: &BodyValue, offset: i64) -> Option<Value> {
    let (latest, at) = (of.latest?, of.at?);
    let on = |at: f64| dates::iso(dates::day(at as i64, offset));
    let mut told = json!({ "latest": latest, "on": on(at) });
    put(&mut told, "since_the_one_before", of.change);
    put(&mut told, "average_of_7_days", of.average);
    put(&mut told, "than_the_7_days_before", of.week_change);
    // The points are in the order of time, so the last of a week stays.
    let weeks: BTreeMap<String, f64> = of
        .points
        .iter()
        .map(|point| (dates::monday(dates::day(point.at as i64, offset)), short(point.average)))
        .map(|(monday, average)| (dates::iso(monday), average))
        .collect();
    if weeks.len() > 1 {
        told["average_by_week_of"] = json!(weeks);
    }
    Some(told)
}

fn problem(problem: MeasurementProblem) -> &'static str {
    match problem {
        MeasurementProblem::Empty => "give a weight, a body fat or a waist",
        MeasurementProblem::Weight => "a body weight is from 20 to 500 kg",
        MeasurementProblem::BodyFat => "body fat is from 1 to 75 percent",
        MeasurementProblem::Waist => "a waist is from 30 to 250 cm",
        MeasurementProblem::Note => "the note is too long",
        MeasurementProblem::Future => "this time is still to come; say when it was measured",
    }
}

impl Core {
    pub(super) fn read_volume(&self, args: &VolumeArgs, offset_minutes: i32) -> Read {
        let offset = offset_ms(offset_minutes)?;
        let weeks = args.weeks.unwrap_or(USUAL_VOLUME_WEEKS).clamp(1, MOST_VOLUME_WEEKS);
        let all = self.volume(VolumeBy::Week, offset)?;
        if all.is_empty() {
            return no("there is no finished workout yet");
        }
        let load = self.muscle_load(weeks * 7, offset)?;
        let trained = |muscle: &Muscle| load.muscles.iter().any(|it| it.muscle == *muscle);
        let without = MAIN.iter().filter(|muscle| !trained(muscle)).map(|muscle| name(*muscle));
        let newest = all.iter().skip(all.len().saturating_sub(weeks as usize));
        let read = json!({
            "weeks_from_monday": newest.map(week).collect::<Vec<_>>(),
            "muscles": {
                "from": date(load.first),
                "to": date(load.last),
                "each": load.muscles.iter().map(muscle).collect::<Vec<_>>(),
                "without_a_set": without.collect::<Vec<_>>(),
                "sets_of_unknown_muscles": load.unknown,
            },
            "how_counted": "A hard set is a work set at RPE 6 or more, or without an RPE. It \
                counts 1 for the muscles its exercise trains first of all and 0.5 for those it \
                trains too.",
        });
        Ok((read, Shown::of("", Some(weeks as usize))))
    }

    pub(super) fn read_body(&self, args: &BodyArgs, offset_minutes: i32) -> Read {
        let offset = offset_ms(offset_minutes)?;
        let days = args.days.unwrap_or(USUAL_BODY_DAYS).max(1);
        let body = self.body(offset_minutes, Some(days))?;
        if body.log.is_empty() {
            return no("the lifter has not written down any measurement");
        }
        let first = dates::day(self.now_ms(), offset) - i64::from(days) + 1;
        let day = |at: f64| dates::day(at as i64, offset);
        let log: Vec<_> = body.log.iter().filter(|one| day(one.at) >= first).collect();
        let list = log.iter().take(MOST_MEASUREMENTS).map(|one| {
            let mut told = json!({
                "id": one.id,
                "date": dates::iso(day(one.at)),
                "time": dates::clock(one.at as i64, offset),
            });
            put(&mut told, "weight", one.weight);
            put(&mut told, "body_fat_percent", one.body_fat);
            put(&mut told, "waist", one.waist);
            put(&mut told, "note", Some(one.note.as_str()).filter(|note| !note.is_empty()));
            told
        });
        let mut read = json!({
            "weight_unit": unit(body.unit),
            "waist_unit": length_unit(body.waist_unit),
            "days_asked_for": days,
            "measurements": list.collect::<Vec<_>>(),
        });
        put(&mut read, "weight", value(&body.weight, offset));
        put(&mut read, "body_fat_percent", value(&body.body_fat, offset));
        put(&mut read, "waist", value(&body.waist, offset));
        if log.len() > MOST_MEASUREMENTS {
            read["more"] =
                json!(format!("{} older ones are not listed", log.len() - MOST_MEASUREMENTS));
        }
        Ok((read, Shown::of("", Some(log.len()))))
    }

    /// The measurement the model means, as it is kept.
    fn kept_measurement(&self, id: &str) -> Result<Measurement, No> {
        match self.store.measurement(id).map_err(Failure::from)? {
            Some(kept) if !kept.deleted => Ok(kept.doc),
            _ => no(format!("there is no measurement {id}; see get_body")),
        }
    }

    /// What is saved, and what it was before for a change.
    fn measured(
        &self,
        args: &MeasurementArgs,
        offset_minutes: i32,
    ) -> Result<(MeasurementForm, Option<MeasurementForm>), No> {
        let offset = offset_ms(offset_minutes)?;
        let body = self.body(offset_minutes, Some(1))?;
        let before = match args.measurement.as_deref() {
            Some(id) => {
                self.kept_measurement(id)?;
                body.log.iter().find(|one| one.id == id).map(|one| one.form.clone())
            }
            None => None,
        };
        let at = match (args.date.as_deref(), &before) {
            (Some(date), _) => ms(dates::at(date, args.time.as_deref(), offset)?),
            (None, Some(before)) if args.time.is_none() => before.at,
            _ => return no("give the date"),
        };
        let mut form = before.clone().unwrap_or(MeasurementForm {
            at,
            weight: None,
            body_fat: None,
            waist: None,
            note: String::new(),
        });
        form.at = at;
        if let Some(value) = args.weight {
            form.weight = Some(Weight { value, unit: body.unit });
        }
        if let Some(value) = args.body_fat {
            form.body_fat = Some(value);
        }
        if let Some(value) = args.waist {
            form.waist = Some(Length { value, unit: body.waist_unit });
        }
        if let Some(note) = &args.note {
            form.note = note.trim().to_string();
        }
        let wrong = self.measurement_problems(&form)?;
        if !wrong.is_empty() {
            return no(wrong.into_iter().map(problem).collect::<Vec<_>>().join("; "));
        }
        if before.as_ref() == Some(&form) {
            return no("this is how it is written down already");
        }
        Ok((form, before))
    }

    pub(super) fn propose_measurement<'a>(
        &self,
        args: &'a MeasurementArgs,
        offset_minutes: i32,
    ) -> Result<Proposed<'a>, No> {
        let (form, before) = self.measured(args, offset_minutes)?;
        let kind = match before {
            Some(_) => AgentChange::MeasurementChange,
            None => AgentChange::NewMeasurement,
        };
        let moved = before.as_ref().filter(|before| before.at != form.at);
        // Which measurement it is, also when its day stays.
        let when = row(
            ChangeLabel::Date,
            moved.map(|before| ChangeValue::Time { at: before.at }),
            Some(ChangeValue::Time { at: form.at }),
        );
        let old = before.as_ref().map(values).unwrap_or_default();
        let new = values(&form);
        let changed = LABELS.into_iter().zip(old.into_iter().zip(new));
        let changed = changed.filter(|(_, (before, after))| before != after);
        let rows = changed.map(|(label, (before, after))| row(label, before, after));
        let rows = std::iter::once(when).chain(rows).collect();
        Ok((kind, String::new(), &args.why, rows, Vec::new()))
    }

    pub(super) fn make_measurement(
        &mut self,
        args: &MeasurementArgs,
        id: &str,
        offset_minutes: i32,
    ) -> Result<Undo, Failure> {
        let (form, _) = self.measured(args, offset_minutes).map_err(super::changes::failure)?;
        let undo = match args.measurement.as_deref() {
            Some(id) => self.measurement_before(id)?,
            None => Undo::NewMeasurement { id: id.to_string() },
        };
        match self.save_measurement(args.measurement.as_deref().unwrap_or(id), form)? {
            Response::Measurement(_) => Ok(undo),
            other => Err(crate::convert::bad(format!("it was not saved: {other:?}"))),
        }
    }

    pub(super) fn measurement_before(&self, id: &str) -> Result<Undo, Failure> {
        let before = self.kept_measurement(id).map_err(super::changes::failure)?;
        Ok(Undo::Measurement { before: Box::new(before) })
    }

    pub(super) fn propose_delete_measurement<'a>(
        &self,
        args: &'a DeleteMeasurementArgs,
    ) -> Result<Proposed<'a>, No> {
        self.kept_measurement(&args.measurement)?;
        let body = self.body(0, Some(1))?;
        let Some(kept) = body.log.iter().find(|one| one.id == args.measurement) else {
            return no("this measurement is deleted already");
        };
        let when = row(ChangeLabel::Date, Some(ChangeValue::Time { at: kept.at }), None);
        let gone = LABELS.into_iter().zip(values(&kept.form));
        let gone = gone.filter_map(|(label, before)| Some(row(label, Some(before?), None)));
        let rows = std::iter::once(when).chain(gone).collect();
        Ok((AgentChange::DeleteMeasurement, String::new(), &args.why, rows, Vec::new()))
    }
}

/// What the rows of a measurement are called, in the order of [`values`].
const LABELS: [ChangeLabel; 4] =
    [ChangeLabel::BodyWeight, ChangeLabel::BodyFat, ChangeLabel::Waist, ChangeLabel::Note];

fn values(form: &MeasurementForm) -> [Option<ChangeValue>; 4] {
    let note = Some(form.note.clone()).filter(|note| !note.is_empty());
    [
        form.weight.map(ChangeValue::Weight),
        form.body_fat.map(ChangeValue::Percent),
        form.waist.map(ChangeValue::Length),
        note.map(ChangeValue::Text),
    ]
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::wire::{BodyPoint, WeightUnit};

    #[test]
    fn a_length_has_its_unit() {
        assert_eq!([LengthUnit::Cm, LengthUnit::Inch].map(length_unit), ["cm", "in"]);
    }

    #[test]
    fn a_week_tells_only_the_lifts_that_got_a_hard_set() {
        let day = |day| Date { year: 2025, month: 12, day };
        let volume = Weight { value: 500.0, unit: WeightUnit::Kg };
        let work = |hard_sets| Work { volume, hard_sets };
        let told = week(&VolumeWeek {
            first: day(15),
            last: day(21),
            plan: None,
            current: false,
            workouts: vec![],
            all: work(1),
            squat: work(1),
            bench: work(0),
            deadlift: work(0),
            other: work(0),
            exercises: vec![],
        });
        let one = json!({ "hard_sets": 1, "volume": "500 kg" });
        let expected =
            json!({ "from": "2025-12-15", "to": "2025-12-21", "all": one, "squat": one });
        assert_eq!(told, expected);
    }

    #[test]
    fn the_average_of_each_week_is_told_when_there_are_two() {
        // Monday, 15 December 2025.
        const MONDAY: f64 = 1_765_756_800_000.0;
        const DAY: f64 = 86_400_000.0;
        let told = |points: &[(f64, f64)]| {
            let points = points.iter().map(|&(day, average)| {
                let at = MONDAY + day * DAY;
                BodyPoint { at, value: average, average }
            });
            let of = BodyValue {
                latest: Some(92.0),
                at: Some(MONDAY + 7.0 * DAY),
                change: None,
                before_at: None,
                average: None,
                days: 1,
                week_change: None,
                points: points.collect(),
            };
            value(&of, 0).unwrap()["average_by_week_of"].clone()
        };
        assert_eq!(told(&[(0.0, 92.0), (6.0, 92.5)]), Value::Null);
        // The last one of a week, to the tenth.
        let two = told(&[(0.0, 92.0), (6.0, 92.46), (7.0, 91.84)]);
        assert_eq!(two, json!({ "2025-12-15": 92.5, "2025-12-22": 91.8 }));
    }
}
