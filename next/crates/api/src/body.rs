//! The body page: weight, body fat and waist over time, and the progress photos.

use fittin_body::{self as body, Day, Length, LengthUnit, Measurement, by_day, local_day};
use fittin_core::Weight;

use crate::convert::{bad, core_ms, core_unit, core_weight, ms, same_words, weight, wire_unit};
use crate::numbers::offset_ms;
use crate::wire::{
    self, BodyPoint, BodyValue, BodyView, ConflictShows, Failure, MeasurementForm,
    MeasurementProblem, MeasurementView, PhotoCard, Response, WeightUnit,
};
use crate::{Core, unit_text};

const BODY_UNIT: &str = "body_unit";
const DAY_MS: i64 = 86_400_000;
pub(crate) const MAX_ID: usize = 120;
/// How many days a weight says something about a photo.
const NEAR_DAYS: i64 = 3;
/// Steps from the last weight to those on quick keys, in tenths.
const STEPS: [f64; 5] = [-4.0, -2.0, 0.0, 2.0, 4.0];

/// Units of the body page.
#[derive(Clone, Copy)]
struct Units {
    weight: fittin_core::WeightUnit,
    waist: LengthUnit,
}

fn tenth(value: f64) -> f64 {
    (value * 10.0).round() / 10.0
}

/// A difference of two values that are shown, without the dust of the subtraction.
fn difference(after: f64, before: f64) -> f64 {
    ((after - before) * 100.0).round() / 100.0
}

impl Units {
    /// As it was entered, or else to the nearest tenth.
    fn weight(self, weight: Weight) -> f64 {
        if weight.unit() == self.weight {
            weight.value()
        } else {
            tenth(weight.mass().in_unit(self.weight))
        }
    }

    fn waist(self, waist: Length) -> f64 {
        if waist.unit == self.waist { waist.value } else { tenth(waist.in_unit(self.waist)) }
    }
}

/// Checks an id the app made.
pub(crate) fn new_id(id: &str) -> Result<(), Failure> {
    if id.trim().is_empty() || id.len() > MAX_ID {
        return Err(bad(format!("{id:?} is not an id")));
    }
    Ok(())
}

fn measurement(id: &str, form: MeasurementForm) -> Result<Measurement, Failure> {
    Ok(Measurement {
        id: id.to_string(),
        at: core_ms(form.at)?,
        weight: form.weight.map(core_weight).transpose()?,
        body_fat: form.body_fat,
        waist: form.waist.map(|waist| Length { value: waist.value, unit: waist.unit.into() }),
        note: form.note,
    })
}

fn form(measurement: &Measurement) -> MeasurementForm {
    MeasurementForm {
        at: ms(measurement.at),
        weight: measurement.weight.map(weight),
        body_fat: measurement.body_fat,
        waist: measurement
            .waist
            .map(|waist| wire::Length { value: waist.value, unit: waist.unit.into() }),
        note: measurement.note.clone(),
    }
}

fn view(
    measurement: &Measurement,
    before: Option<f64>,
    units: Units,
    deleted: bool,
) -> MeasurementView {
    let weight = measurement.weight.map(|weight| units.weight(weight));
    MeasurementView {
        id: measurement.id.clone(),
        at: ms(measurement.at),
        weight,
        weight_change: weight.zip(before).map(|(now, before)| difference(now, before)),
        body_fat: measurement.body_fat,
        waist: measurement.waist.map(|waist| units.waist(waist)),
        note: measurement.note.clone(),
        form: form(measurement),
        deleted,
    }
}

/// How one value goes. `values`: when it was measured and what it was, newest first. `since`:
/// the first day in the chart.
fn over_time(values: &[(i64, f64)], offset: i64, since: Option<i64>) -> BodyValue {
    let days: Vec<Day> = by_day(values.iter().map(|(at, value)| (local_day(*at, offset), *value)));
    let week = body::week(&days);
    let average = week.map(|week| tenth(week.average));
    let before = week.and_then(|week| week.before).map(tenth);
    let point = |day: &Day| BodyPoint {
        at: ms(day.day * DAY_MS - offset + DAY_MS / 2),
        value: day.value,
        average: day.average,
    };
    let (last, before_last) = (values.first(), values.get(1));
    BodyValue {
        latest: last.map(|(_, value)| *value),
        at: last.map(|(at, _)| ms(*at)),
        change: last.zip(before_last).map(|(last, before)| difference(last.1, before.1)),
        before_at: before_last.map(|(at, _)| ms(*at)),
        average,
        days: week.map_or(0, |week| week.days),
        week_change: average.zip(before).map(|(now, before)| difference(now, before)),
        points: days
            .iter()
            .filter(|day| since.is_none_or(|since| day.day >= since))
            .map(point)
            .collect(),
    }
}

impl Core {
    fn body_units(&self) -> Result<Units, Failure> {
        let weight = match self.store.setting(BODY_UNIT)?.as_deref() {
            Some("kg") => fittin_core::WeightUnit::Kg,
            Some("lbs") => fittin_core::WeightUnit::Lbs,
            _ => core_unit(self.settings()?.unit),
        };
        let waist = match weight {
            fittin_core::WeightUnit::Kg => LengthUnit::Cm,
            fittin_core::WeightUnit::Lbs => LengthUnit::Inch,
        };
        Ok(Units { weight, waist })
    }

    pub(crate) fn set_body_unit(&mut self, unit: WeightUnit) -> Result<(), Failure> {
        let now = self.now_ms();
        self.store.set_setting(BODY_UNIT, unit_text(unit), now)?;
        Ok(())
    }

    pub(crate) fn body(&self, offset_minutes: i32, days: Option<u32>) -> Result<BodyView, Failure> {
        let offset = offset_ms(offset_minutes)?;
        let units = self.body_units()?;
        let all = self.store.measurements()?;
        let today = local_day(self.now_ms(), offset);
        let since = days.map(|days| today - i64::from(days) + 1);
        let values = |of: &dyn Fn(&Measurement) -> Option<f64>| -> Vec<(i64, f64)> {
            all.iter().filter_map(|one| Some((one.at, of(one)?))).collect()
        };
        let weights = values(&|one| one.weight.map(|weight| units.weight(weight)));
        let fat = values(&|one| one.body_fat);
        let waists = values(&|one| one.waist.map(|waist| units.waist(waist)));
        let log = all
            .iter()
            .enumerate()
            .map(|(at, one)| view(one, weight_before(&all[at + 1..], units), units, false));
        let last = weights.first().map(|(_, value)| *value);
        Ok(BodyView {
            unit: wire_unit(units.weight),
            waist_unit: units.waist.into(),
            weight: over_time(&weights, offset, since),
            body_fat: over_time(&fat, offset, since),
            waist: over_time(&waists, offset, since),
            log: log.collect(),
            near: last
                .map_or_else(Vec::new, |last| STEPS.map(|step| tenth(last + step / 10.0)).to_vec()),
        })
    }

    /// One of two versions of a measurement.
    pub(crate) fn measurement_beside(
        &self,
        measurement: &Measurement,
    ) -> Result<ConflictShows, Failure> {
        let units = self.body_units()?;
        let shown = view(measurement, None, units, false);
        Ok(ConflictShows::Measurement {
            at: shown.at,
            weight: shown.weight,
            weight_unit: wire_unit(units.weight),
            body_fat: shown.body_fat,
            waist: shown.waist,
            waist_unit: units.waist.into(),
            note: shown.note,
        })
    }

    fn measurement_view(&self, id: &str) -> Result<MeasurementView, Failure> {
        let Some(kept) = self.store.measurement(id)? else {
            return Err(bad(format!("there is no measurement {id}")));
        };
        let units = self.body_units()?;
        let mut before = self.store.measurements()?;
        before.retain(|one| one.id != id && one.at <= kept.doc.at);
        Ok(view(&kept.doc, weight_before(&before, units), units, kept.deleted))
    }

    pub(crate) fn save_measurement(
        &mut self,
        id: &str,
        form: MeasurementForm,
    ) -> Result<Response, Failure> {
        new_id(id)?;
        let now = self.now_ms();
        match body::check(measurement(id, form)?, now) {
            Ok(measurement) => {
                self.store.save_measurement(&measurement, now)?;
                Ok(Response::Measurement(self.measurement_view(id)?))
            }
            Err(wrong) => {
                Ok(Response::MeasurementProblems(wrong.into_iter().map(Into::into).collect()))
            }
        }
    }

    /// Why it could not be saved. Empty when it can.
    pub(crate) fn measurement_problems(
        &self,
        form: &MeasurementForm,
    ) -> Result<Vec<MeasurementProblem>, Failure> {
        let wrong = body::check(measurement("", form.clone())?, self.now_ms()).err();
        Ok(wrong.into_iter().flatten().map(Into::into).collect())
    }

    pub(crate) fn delete_measurement(
        &mut self,
        id: &str,
        deleted: bool,
    ) -> Result<MeasurementView, Failure> {
        let now = self.now_ms();
        self.store.delete_measurement(id, deleted, now)?;
        self.measurement_view(id)
    }

    pub(crate) fn photos(&self) -> Result<Vec<PhotoCard>, Failure> {
        let units = self.body_units()?;
        let measurements = self.store.measurements()?;
        let weighed = |at: i64| {
            let weights = measurements.iter().filter_map(|one| Some((one.at, one.weight?)));
            let (when, weight) = weights.min_by_key(|(when, _)| (when - at).abs())?;
            ((when - at).abs() <= NEAR_DAYS * DAY_MS).then(|| units.weight(weight))
        };
        let photos = self.store.photos()?.into_iter().map(|photo| PhotoCard {
            weight: weighed(photo.at),
            id: photo.id,
            at: ms(photo.at),
            bytes: photo.bytes as f64,
            digest: photo.digest,
            width: photo.width,
            height: photo.height,
        });
        Ok(photos.collect())
    }

    pub(crate) fn save_photo(&mut self, photo: PhotoCard) -> Result<(), Failure> {
        new_id(&photo.id)?;
        let hex = |c: u8| c.is_ascii_digit() || (b'a'..=b'f').contains(&c);
        if photo.digest.len() != 64 || !photo.digest.bytes().all(hex) {
            return Err(bad("a photo needs the SHA-256 of its file"));
        }
        if !(photo.bytes >= 1.0 && photo.width > 0 && photo.height > 0) {
            return Err(bad("a photo without a size"));
        }
        let now = self.now_ms();
        let photo = body::Photo {
            id: photo.id,
            at: core_ms(photo.at)?,
            bytes: photo.bytes as u64,
            digest: photo.digest,
            width: photo.width,
            height: photo.height,
        };
        self.store.save_photo(&photo, now)?;
        Ok(())
    }

    pub(crate) fn delete_photo(&mut self, id: &str) -> Result<(), Failure> {
        let now = self.now_ms();
        self.store.delete_photo(id, now)?;
        Ok(())
    }
}

/// The last weight of these, which are newest first.
fn weight_before(before: &[Measurement], units: Units) -> Option<f64> {
    before.iter().find_map(|one| one.weight).map(|weight| units.weight(weight))
}

use wire::LengthUnit as WireLengthUnit;

same_words! {
    fittin_body::LengthUnit => WireLengthUnit { Cm, Inch }
    fittin_body::Wrong => MeasurementProblem { Empty, Weight, BodyFat, Waist, Note, Future }
}
