//! The body page as the app sees it: weigh-ins, their trend, photos.

mod common;

use common::*;
use fittin_api::Core;
use fittin_api::wire::{
    BodyView, Length, LengthUnit, MeasurementForm, MeasurementProblem, MeasurementView, PhotoCard,
    Request, Response, Weight, WeightUnit,
};

fn form(weight: Weight) -> MeasurementForm {
    let note = String::new();
    MeasurementForm { at: clock(), weight: Some(weight), body_fat: None, waist: None, note }
}

fn body_since(core: &mut Core, days: Option<u32>) -> BodyView {
    match core.answer(Request::Body { offset_minutes: 0, days }) {
        Response::Body(body) => body,
        other => panic!("{other:?}"),
    }
}

fn body(core: &mut Core) -> BodyView {
    body_since(core, None)
}

fn measured(response: Response) -> MeasurementView {
    match response {
        Response::Measurement(view) => view,
        other => panic!("{other:?}"),
    }
}

fn save(core: &mut Core, id: &str, form: MeasurementForm) -> MeasurementView {
    measured(core.answer(Request::SaveMeasurement { id: id.into(), form }))
}

fn delete(core: &mut Core, id: &str, deleted: bool) -> MeasurementView {
    measured(core.answer(Request::DeleteMeasurement { id: id.into(), deleted }))
}

#[test]
fn the_page_is_empty_before_the_first_weigh_in() {
    let mut core = core();
    let body = body(&mut core);
    assert_eq!((body.unit, body.waist_unit), (WeightUnit::Kg, LengthUnit::Cm));
    assert_eq!((body.log.len(), body.near.len()), (0, 0));
    for value in [body.weight, body.body_fat, body.waist] {
        assert_eq!((value.latest, value.at, value.change, value.average), (None, None, None, None));
        assert_eq!((value.days, value.points.len()), (0, 0));
    }
}

#[test]
fn a_week_of_weigh_ins_shows_where_the_weight_goes() {
    let mut core = core();
    // Two weeks: up and down, and a kilogram less in the second.
    for (day, kg_now) in [82.4, 81.8, 82.6, 81.2, 81.8, 80.9].into_iter().enumerate() {
        save(&mut core, &format!("m{day}"), form(kg(kg_now)));
        wait(if day == 2 { 5.0 * DAY } else { DAY });
    }
    let body = body(&mut core);
    let weight = body.weight;
    assert_eq!((weight.latest, weight.change), (Some(80.9), Some(-0.9)));
    assert_eq!(weight.at.unwrap() - weight.before_at.unwrap(), DAY);
    // (81.2 + 81.8 + 80.9) / 3 against (82.4 + 81.8 + 82.6) / 3, both as they are shown.
    assert_eq!((weight.average, weight.days), (Some(81.3), 3));
    assert_eq!(weight.week_change, Some(-1.0));
    assert_eq!(weight.points.len(), 6);
    assert_eq!(weight.points[0].value, 82.4);
    assert!((weight.points[1].average - 82.1).abs() < 1e-9);
    // Points stand at noon.
    assert_eq!(weight.points[0].at % DAY, DAY / 2.0);
    assert_eq!(body.near, [80.5, 80.7, 80.9, 81.1, 81.3]);
    let changes: Vec<_> = body.log.iter().map(|one| one.weight_change).collect();
    assert_eq!(changes[..2], [Some(-0.9), Some(0.6)]);
    assert_eq!(changes[5], None);
    assert_eq!(body.log[0].id, "m5");
}

#[test]
fn the_chart_can_show_the_last_days_only() {
    let mut core = core();
    save(&mut core, "a", form(kg(84.0)));
    wait(6.0 * DAY);
    save(&mut core, "b", form(kg(82.0)));
    // Today is the first of the days that are shown.
    assert_eq!(body_since(&mut core, Some(6)).weight.points.len(), 1);
    let week = body_since(&mut core, Some(7));
    assert_eq!(week.weight.points.len(), 2);
    // Each stands at noon of its day where the lifter is.
    for (minutes, to_noon) in [(0, 12.0), (540, 3.0), (-600, 22.0)] {
        let asked = Request::Body { offset_minutes: minutes, days: None };
        let Response::Body(there) = core.answer(asked) else { panic!() };
        let local = START + f64::from(minutes) * 60_000.0;
        let noon = local - local.rem_euclid(DAY) + to_noon * HOUR;
        let at: Vec<f64> = there.weight.points.iter().map(|point| point.at).collect();
        assert_eq!(at, [noon, noon + 6.0 * DAY], "{minutes}");
    }
    // The average still knows what is not shown.
    assert_eq!(body_since(&mut core, Some(1)).weight.points[0].average, 83.0);
    assert_eq!(body_since(&mut core, Some(1)).log.len(), 2);
    refused(core.answer(Request::Body { offset_minutes: 2000, days: None }));
}

#[test]
fn everything_is_shown_in_one_unit_and_kept_as_it_was_entered() {
    let mut core = core();
    let first = MeasurementForm {
        body_fat: Some(17.25),
        waist: Some(Length { value: 84.5, unit: LengthUnit::Cm }),
        note: "  fasted ".into(),
        ..form(kg(80.55))
    };
    save(&mut core, "a", first);
    wait(DAY);
    save(&mut core, "b", form(lbs(178.0)));
    let page = body(&mut core);
    assert_eq!((page.weight.latest, page.weight.change), (Some(80.7), Some(0.15)));
    assert_eq!(page.log[1].weight, Some(80.55));
    assert_eq!((page.log[1].note.as_str(), page.log[1].waist), ("fasted", Some(84.5)));

    let chosen = core.answer(Request::SetBodyUnit { unit: WeightUnit::Lbs });
    let Response::Settings(settings) = chosen else { panic!() };
    assert_eq!(settings.unit, WeightUnit::Kg, "the gym keeps its unit");
    let page = body(&mut core);
    assert_eq!((page.unit, page.waist_unit), (WeightUnit::Lbs, LengthUnit::Inch));
    assert_eq!((page.log[0].weight, page.log[1].weight), (Some(178.0), Some(177.6)));
    assert_eq!((page.waist.latest, page.body_fat.latest), (Some(33.3), Some(17.25)));
    assert_eq!(page.log[1].form.weight, Some(kg(80.55)));
    let inches = Some(Length { value: 33.5, unit: LengthUnit::Inch });
    let waist = MeasurementForm { weight: None, waist: inches, ..form(kg(1.0)) };
    assert_eq!(save(&mut core, "c", waist).form.waist, inches);

    core.answer(Request::SetBodyUnit { unit: WeightUnit::Kg });
    assert_eq!(body(&mut core).waist.latest, Some(85.1));
}

#[test]
fn the_unit_of_the_gym_is_the_first_unit_of_the_body() {
    let mut core = core();
    core.answer(Request::SetUnit { unit: WeightUnit::Lbs });
    assert_eq!(body(&mut core).unit, WeightUnit::Lbs);
    // Once it is chosen, the gym says nothing about it any more.
    core.answer(Request::SetBodyUnit { unit: WeightUnit::Kg });
    assert_eq!(body(&mut core).unit, WeightUnit::Kg);
}

#[test]
fn a_measurement_is_corrected_deleted_and_brought_back() {
    let mut core = core();
    save(&mut core, "a", form(kg(82.0)));
    wait(DAY);
    save(&mut core, "b", form(kg(28.4)));
    let fixed = save(&mut core, "b", form(kg(82.4)));
    assert_eq!((fixed.weight, fixed.weight_change), (Some(82.4), Some(0.4)));
    assert_eq!(body(&mut core).log.len(), 2);

    let deleted = delete(&mut core, "b", true);
    assert!(deleted.deleted);
    assert_eq!(deleted.weight_change, Some(0.4), "as it was, for a message");
    assert_eq!(body(&mut core).weight.latest, Some(82.0));
    assert!(!delete(&mut core, "b", false).deleted);
    assert_eq!(body(&mut core).weight.latest, Some(82.4));
    refused(core.answer(Request::DeleteMeasurement { id: "c".into(), deleted: true }));
}

#[test]
fn what_cannot_be_is_not_saved() {
    let mut core = core();
    let mut problems = |form: MeasurementForm| match core
        .answer(Request::SaveMeasurement { id: "a".into(), form })
    {
        Response::MeasurementProblems(problems) => problems,
        other => panic!("{other:?}"),
    };
    use MeasurementProblem::*;
    let bad = MeasurementForm {
        at: clock() + HOUR,
        body_fat: Some(90.0),
        waist: Some(Length { value: 3.0, unit: LengthUnit::Cm }),
        note: "x".repeat(501),
        ..form(kg(8.0))
    };
    assert_eq!(problems(bad), [Weight, BodyFat, Waist, Note, Future]);
    assert_eq!(problems(MeasurementForm { weight: None, ..form(kg(1.0)) }), [Empty]);
    assert_eq!(body(&mut core).log.len(), 0);
    for id in ["", " ", &"x".repeat(121)] {
        refused(core.answer(Request::SaveMeasurement { id: id.into(), form: form(kg(80.0)) }));
    }
    save(&mut core, &"x".repeat(120), form(kg(80.0)));
    refused(core.answer(Request::SaveMeasurement { id: "a".into(), form: form(kg(f64::NAN)) }));
}

fn photo(id: &str) -> PhotoCard {
    PhotoCard {
        id: id.into(),
        at: clock(),
        bytes: 180_000.0,
        digest: "ab".repeat(32),
        width: 1200,
        height: 1600,
        weight: Some(5.0),
    }
}

fn photos(core: &mut Core, request: Request) -> Vec<PhotoCard> {
    match core.answer(request) {
        Response::Photos(photos) => photos,
        other => panic!("{other:?}"),
    }
}

#[test]
fn a_photo_says_what_the_lifter_weighed_then() {
    let mut core = core();
    assert_eq!(photos(&mut core, Request::Photos), []);
    save(&mut core, "a", form(kg(84.0)));
    wait(3.0 * DAY);
    let first = photo("p1");
    photos(&mut core, Request::SavePhoto { photo: first.clone() });
    wait(1.0);
    photos(&mut core, Request::SavePhoto { photo: photo("p2") });
    wait(DAY);
    let all = photos(&mut core, Request::Photos);
    assert_eq!(all[1], PhotoCard { weight: Some(84.0), ..first });
    // A millisecond more than three days away.
    assert_eq!((all[0].id.as_str(), all[0].weight), ("p2", None));
    // The nearest one counts, also a later one.
    save(&mut core, "b", form(kg(83.0)));
    let all = photos(&mut core, Request::Photos);
    assert_eq!((all[0].weight, all[1].weight), (Some(83.0), Some(83.0)));

    let left = photos(&mut core, Request::DeletePhoto { id: "p1".into() });
    assert_eq!(left.iter().map(|photo| photo.id.as_str()).collect::<Vec<_>>(), ["p2"]);
}

#[test]
fn a_photo_without_a_file_is_refused() {
    let mut core = core();
    for bad in [
        PhotoCard { digest: "ab".into(), ..photo("p") },
        PhotoCard { digest: "AB".repeat(32), ..photo("p") },
        PhotoCard { digest: "xy".repeat(32), ..photo("p") },
        PhotoCard { bytes: 0.0, ..photo("p") },
        PhotoCard { width: 0, ..photo("p") },
        PhotoCard { height: 0, ..photo("p") },
        photo(""),
    ] {
        refused(core.answer(Request::SavePhoto { photo: bad }));
    }
    let smallest = PhotoCard { bytes: 1.0, digest: "09af".repeat(16), ..photo("p") };
    assert_eq!(photos(&mut core, Request::SavePhoto { photo: smallest }).len(), 1);
}
