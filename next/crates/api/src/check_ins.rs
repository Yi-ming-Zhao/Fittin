//! The private check-in of a day. Nothing here is part of what is synced, backed up, written
//! to a file or read by the assistant.

use fittin_analytics::Day;
use fittin_body as body;

use crate::Core;
use crate::convert::{bad, same_words};
use crate::numbers::offset_ms;
use crate::progress::{core_day, wire_date};
use crate::wire::{
    BodyPart, CheckInForm, CheckInProblem, CheckInView, Date, Failure, PrivateKind, Reading,
    ReadingSource, Response,
};

same_words! {
    body::Source => ReadingSource { Own, Device }
    body::BodyPart => BodyPart { Shoulder, Back, Elbow, Hip, Knee, Other }
    body::PrivateKind => PrivateKind { Cycle, Postpartum, Medication, Supplements }
    body::CheckInWrong => CheckInProblem { Scale, Discomfort, Words, SleepHours, HeartRate, Hrv }
}

fn core_form(form: &CheckInForm) -> body::CheckIn {
    // A number too large for the core is too large for every scale.
    let scale = |value: Option<u32>| value.map(|value| u8::try_from(value).unwrap_or(u8::MAX));
    let reading = |reading: Option<Reading>| {
        reading.map(|one| body::Reading { value: one.value, source: one.source.into() })
    };
    body::CheckIn {
        sleep_quality: scale(form.sleep_quality),
        energy: scale(form.energy),
        recovery: scale(form.recovery),
        discomfort: scale(form.discomfort),
        part: form.part.map(Into::into),
        trigger: form.trigger.clone(),
        sleep_hours: reading(form.sleep_hours),
        resting_heart_rate: reading(form.resting_heart_rate),
        hrv: reading(form.hrv),
    }
}

fn wire_form(form: body::CheckIn) -> CheckInForm {
    let reading = |reading: Option<body::Reading>| {
        reading.map(|one| Reading { value: one.value, source: one.source.into() })
    };
    CheckInForm {
        sleep_quality: form.sleep_quality.map(u32::from),
        energy: form.energy.map(u32::from),
        recovery: form.recovery.map(u32::from),
        discomfort: form.discomfort.map(u32::from),
        part: form.part.map(Into::into),
        trigger: form.trigger,
        sleep_hours: reading(form.sleep_hours),
        resting_heart_rate: reading(form.resting_heart_rate),
        hrv: reading(form.hrv),
    }
}

impl Core {
    fn check_in_view(&self, day: Day, today: Day) -> Result<CheckInView, Failure> {
        Ok(CheckInView {
            day: wire_date(day),
            form: wire_form(self.store.check_in(day.0)?.unwrap_or_default()),
            private: self.store.private_kinds(day.0)?.into_iter().map(Into::into).collect(),
            before: wire_date(Day(day.0 - 1)),
            after: (day < today).then(|| wire_date(Day(day.0 + 1))),
        })
    }

    /// The day, which must have come, and today.
    fn day_of_check_in(&self, day: Date, offset_minutes: i32) -> Result<(Day, Day), Failure> {
        let today = Day::at(self.now_ms(), offset_ms(offset_minutes)?);
        let day = core_day(day)?;
        if day > today {
            return Err(bad("that day has not come yet"));
        }
        Ok((day, today))
    }

    pub(crate) fn check_in(
        &self,
        day: Option<Date>,
        offset_minutes: i32,
    ) -> Result<CheckInView, Failure> {
        let today = Day::at(self.now_ms(), offset_ms(offset_minutes)?);
        let day = day.unwrap_or_else(|| wire_date(today));
        let (day, today) = self.day_of_check_in(day, offset_minutes)?;
        self.check_in_view(day, today)
    }

    pub(crate) fn save_check_in(
        &mut self,
        day: Date,
        form: &CheckInForm,
        offset_minutes: i32,
    ) -> Result<Response, Failure> {
        let (day, today) = self.day_of_check_in(day, offset_minutes)?;
        let form = match body::check_in(core_form(form)) {
            Ok(form) => form,
            Err(wrong) => {
                return Ok(Response::CheckInProblems(wrong.into_iter().map(Into::into).collect()));
            }
        };
        let now = self.now_ms();
        self.store.save_check_in(day.0, &form, now)?;
        Ok(Response::CheckIn(self.check_in_view(day, today)?))
    }

    pub(crate) fn private_entry(&self, day: Date, kind: PrivateKind) -> Result<String, Failure> {
        Ok(self.store.private(core_day(day)?.0, kind.into())?.unwrap_or_default())
    }

    pub(crate) fn save_private_entry(
        &mut self,
        day: Date,
        kind: PrivateKind,
        text: &str,
        adult: bool,
        offset_minutes: i32,
    ) -> Result<Response, Failure> {
        let (day, today) = self.day_of_check_in(day, offset_minutes)?;
        let Some(words) = body::words(text) else {
            return Ok(Response::CheckInProblems(vec![CheckInProblem::Words]));
        };
        let new = self.store.private(day.0, kind.into())?.is_none();
        if new && !adult && !words.is_empty() {
            return Err(bad("a new private entry needs the yes of an adult"));
        }
        let now = self.now_ms();
        self.store.save_private(day.0, kind.into(), words, now)?;
        Ok(Response::CheckIn(self.check_in_view(day, today)?))
    }

    pub(crate) fn clear_check_in(
        &mut self,
        day: Date,
        offset_minutes: i32,
    ) -> Result<CheckInView, Failure> {
        let (day, today) = self.day_of_check_in(day, offset_minutes)?;
        self.store.clear_check_in(day.0)?;
        self.check_in_view(day, today)
    }
}
