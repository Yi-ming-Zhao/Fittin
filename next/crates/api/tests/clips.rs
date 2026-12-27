//! Videos of sets: one for a set, which part of it to play, and which files can go.

mod common;

use common::*;
use fittin_api::Core;
use fittin_api::wire::{
    Change, ClipFound, ClipHead, ClipNote, ClipPlace, ClipPoint, ExportFormat, FoundClip, Request,
    Response, SetClip, TakeHow,
};

fn started() -> Core {
    let mut core = core();
    start_with(&mut core, "r", GZCLP, &[("squat", 100.0)]);
    start_workout(&mut core, "w", Some(0));
    core
}

fn clip(id: &str, set: &str) -> SetClip {
    SetClip {
        id: id.into(),
        workout: "w".into(),
        set: set.into(),
        at: clock(),
        file: format!("{id}.mp4"),
        bytes: 4e6,
        seconds: 20.0,
        from: None,
        to: None,
        aspect: 0.5625,
        notes: Vec::new(),
    }
}

fn note(at: f64, text: &str, points: &[(f64, f64)]) -> ClipNote {
    let points = points.iter().map(|(x, y)| ClipPoint { x: *x, y: *y }).collect();
    ClipNote { at, text: text.into(), points, angle: None }
}

fn heads(core: &mut Core, id: Option<&str>) -> Vec<ClipHead> {
    match core.answer(Request::ClipHeads { id: id.map(String::from) }) {
        Response::ClipHeads(heads) => heads,
        other => panic!("{other:?}"),
    }
}

fn find(core: &mut Core, heads: &[String], into: Option<(&str, &str)>) -> Vec<FoundClip> {
    let into = into.map(|(workout, set)| ClipPlace { workout: workout.into(), set: set.into() });
    match core.answer(Request::FindClips { heads: heads.to_vec(), into, id: "new".into() }) {
        Response::FoundClips(found) => found,
        other => panic!("{other:?}"),
    }
}

fn what(found: &[FoundClip]) -> Vec<ClipFound> {
    assert!(found.iter().all(|one| one.clip.is_some() == (one.found == ClipFound::Fresh)));
    found.iter().map(|one| one.found).collect()
}

fn save(core: &mut Core, clip: SetClip) -> Response {
    core.answer(Request::SaveSetClip { clip })
}

fn clips(response: Response) -> Vec<SetClip> {
    match response {
        Response::SetClips(clips) => clips,
        other => panic!("{other:?}"),
    }
}

fn of(core: &mut Core, workout: &str) -> Vec<SetClip> {
    clips(core.answer(Request::SetClips { workout: workout.into() }))
}

fn loose(core: &mut Core) -> Vec<String> {
    match core.answer(Request::LooseClips) {
        Response::LooseClips(files) => files,
        other => panic!("{other:?}"),
    }
}

#[test]
fn a_set_has_one_video_and_a_part_of_it_can_be_chosen() {
    let mut core = started();
    assert_eq!(of(&mut core, "w"), []);
    let first = clip("a", "e1s4");
    assert_eq!(clips(save(&mut core, first.clone())), std::slice::from_ref(&first));
    refused(save(&mut core, clip("b", "e1s4")));
    wait(1000.0);
    let second = clip("b", "e1s5");
    let part = SetClip { from: Some(2.0), to: Some(12.5), ..first };
    save(&mut core, second.clone());
    assert_eq!(clips(save(&mut core, part.clone())), [part, second.clone()]);
    let left = clips(core.answer(Request::DeleteSetClip { id: "a".into() }));
    assert_eq!(left, [second]);
    refused(core.answer(Request::DeleteSetClip { id: "a".into() }));
}

#[test]
fn what_is_no_video_of_a_set_is_refused() {
    let mut core = started();
    let good = clip("a", "e1s4");
    for bad in [
        SetClip { id: " ".into(), ..good.clone() },
        SetClip { workout: "nope".into(), ..good.clone() },
        SetClip { set: "nope".into(), ..good.clone() },
        SetClip { file: "../a.mp4".into(), ..good.clone() },
        SetClip { file: ".mp4".into(), ..good.clone() },
        SetClip { file: String::new(), ..good.clone() },
        SetClip { bytes: 0.0, ..good.clone() },
        SetClip { bytes: f64::INFINITY, ..good.clone() },
        SetClip { seconds: f64::NAN, ..good.clone() },
        SetClip { seconds: 0.0, ..good.clone() },
        SetClip { seconds: 3601.0, ..good.clone() },
        SetClip { at: f64::NAN, ..good.clone() },
        SetClip { from: Some(1.0), ..good.clone() },
        SetClip { to: Some(1.0), ..good.clone() },
        SetClip { from: Some(5.0), to: Some(5.0), ..good.clone() },
        SetClip { from: Some(-1.0), to: Some(5.0), ..good.clone() },
        SetClip { from: Some(1.0), to: Some(20.5), ..good.clone() },
        SetClip { from: Some(f64::NAN), to: Some(2.0), ..good.clone() },
        SetClip { aspect: 0.0, ..good.clone() },
        SetClip { aspect: f64::NAN, ..good.clone() },
        SetClip { notes: vec![note(1.0, " ", &[])], ..good.clone() },
        SetClip { notes: vec![note(1.0, "", &[(0.5, 0.5)])], ..good.clone() },
        SetClip { notes: vec![note(1.0, "", &[(0.5, 0.5); 4])], ..good.clone() },
        SetClip { notes: vec![note(1.0, "", &[(0.5, 0.5), (0.5, 1.1)])], ..good.clone() },
        SetClip { notes: vec![note(1.0, "", &[(-0.1, 0.5), (0.5, 1.0)])], ..good.clone() },
        SetClip { notes: vec![note(-1.0, "up", &[])], ..good.clone() },
        SetClip { notes: vec![note(f64::NAN, "up", &[])], ..good.clone() },
        SetClip { notes: vec![note(1.0, &"a".repeat(401), &[])], ..good.clone() },
        SetClip { notes: vec![note(1.0, "up", &[]); 5001], ..good.clone() },
    ] {
        refused(save(&mut core, bad));
    }
    assert_eq!(of(&mut core, "w"), []);
    let whole = SetClip { from: Some(0.0), to: Some(20.0), seconds: 20.0, ..good };
    assert_eq!(clips(save(&mut core, whole.clone())), [whole]);
}

#[test]
fn the_file_of_a_set_that_was_removed_goes_when_the_workout_is_over() {
    let mut core = started();
    save(&mut core, clip("a", "e1s4"));
    save(&mut core, clip("b", "e1s5"));
    send(&mut core, "w", "gone", vec![Change::RemoveSet { set: "e1s4".into() }]);
    assert_eq!(loose(&mut core), Vec::<String>::new(), "an undo brings the set back");
    send(&mut core, "w", "over", vec![Change::Finish]);
    assert_eq!(loose(&mut core), ["a.mp4"]);
    assert_eq!(loose(&mut core), Vec::<String>::new());
    assert_eq!(of(&mut core, "w").len(), 1);
    // One that was put away can come back, with its video.
    send(&mut core, "w", "away", vec![Change::Discard]);
    assert_eq!(loose(&mut core), Vec::<String>::new());
}

#[test]
fn moments_are_noted_and_drawn_on() {
    let mut core = started();
    let corner = [(0.5, 0.2), (0.5, 0.5), (1.0, 0.5)];
    let notes = vec![
        note(9.0, " Hips up ", &corner),
        note(3.5, "", &[(0.0, 1.0), (1.0, 0.0)]),
        note(4.0, "Knees in", &[]),
    ];
    let saved = clips(save(&mut core, SetClip { notes, ..clip("a", "e1s4") })).remove(0);
    let right = ClipNote { angle: Some(90.0), ..note(9.0, "Hips up", &corner) };
    let line = note(3.5, "", &[(0.0, 1.0), (1.0, 0.0)]);
    assert_eq!(saved.notes, [line, note(4.0, "Knees in", &[]), right]);
    assert_eq!(of(&mut core, "w"), [saved]);

    // An angle is that of the picture, not of its shares.
    let mut angle = |aspect: f64, points: &[(f64, f64)]| {
        let points = note(0.0, "", points).points;
        match core.answer(Request::ClipAngle { aspect, points }) {
            Response::ClipAngle(angle) => angle,
            other => panic!("{other:?}"),
        }
    };
    let slope = [(0.0, 0.0), (0.0, 1.0), (1.0, 0.0)];
    assert_eq!(angle(1.0, &slope), Some(45.0));
    assert_eq!(angle(0.5, &slope), Some(27.0));
    assert_eq!(angle(1.0, &[(0.0, 0.5), (0.5, 0.5), (1.0, 0.5)]), Some(180.0));
    assert_eq!(angle(1.0, &[(0.5, 0.5), (0.5, 0.5), (1.0, 0.5)]), None);
    assert_eq!(angle(1.0, &slope[..2]), None);
}

#[test]
fn a_file_with_videos_brings_each_back_to_its_set_once() {
    let mut core = started();
    let drawn = [(0.0, 1.0), (1.0, 0.0)];
    let first = SetClip {
        from: Some(2.0),
        to: Some(12.5),
        notes: vec![note(3.034, "Knees in", &drawn), note(5.0, "Up", &[]), note(6.0, "", &drawn)],
        file: "a.mov".into(),
        ..clip("a", "e1s4")
    };
    let second = clip("b", "e1s5");
    save(&mut core, first.clone());
    save(&mut core, second.clone());
    refused(core.answer(Request::ClipHeads { id: Some("nope".into()) }));
    let one = heads(&mut core, Some("a"));
    assert_eq!((one.len(), one[0].file.as_str(), one[0].bytes), (1, "a.mov", 4e6));
    assert!(one[0].text.contains("video/quicktime"));
    let texts: Vec<String> = heads(&mut core, None).into_iter().map(|head| head.text).collect();
    assert_eq!((texts.len(), &texts[0]), (2, &one[0].text));
    assert_eq!(what(&find(&mut core, &texts, None)), [ClipFound::There; 2]);

    core.answer(Request::DeleteSetClip { id: "a".into() });
    // Of two in a file for one set the first is taken, and what is no video is said.
    let mut more = texts.clone();
    let elsewhere = texts[0].replace("e1s4", "e9s9").replace("\"id\":\"a\"", "\"id\":\"z\"");
    more.extend([texts[0].clone(), "{".into(), elsewhere]);
    let found = find(&mut core, &more, None);
    let expected = [ClipFound::Fresh, ClipFound::There, ClipFound::There, ClipFound::Unreadable];
    assert_eq!(what(&found), [&expected[..], &[ClipFound::NoSet]].concat());
    assert_eq!(found[0].clip.as_ref(), Some(&first), "with its notes and its part");
    save(&mut core, found[0].clip.clone().unwrap());
    assert_eq!(what(&find(&mut core, &texts, None)), [ClipFound::There; 2]);
    // Another video of the set is never replaced, and a set that is not here gets none.
    core.answer(Request::DeleteSetClip { id: "a".into() });
    save(&mut core, clip("c", "e1s4"));
    assert_eq!(what(&find(&mut core, &texts[..1], None)), [ClipFound::There]);
    assert_eq!(what(&find(&mut common::core(), &texts, None)), [ClipFound::NoSet; 2]);
    // The lifter can give the only one of a file to another set.
    let other = find(&mut core, &texts[1..], Some(("w", "e1s3")));
    let given = other[0].clip.clone().unwrap();
    assert_eq!((given.id.as_str(), given.file.as_str()), ("new", "new.mp4"), "b is taken");
    assert_eq!(what(&find(&mut core, &texts, Some(("w", "e1s3")))), [ClipFound::There; 2]);
}

/// As `set_clip_backup.dart` of 1.7 writes it.
#[test]
fn a_file_of_one_point_seven_goes_to_the_set_that_is_chosen() {
    let mut core = started();
    let old = r#"{"mime":"video/mp4","notes":["1500\tKnees in"],"marks":["{\"ms\":1500,\"xy\":[[0.5,0.2],[0.5,0.5]]}","{\"ms\":900,\"xy\":[[0,0],[1,1]]}"]}"#;
    let texts = [old.to_string()];
    assert_eq!(what(&find(&mut core, &texts, None)), [ClipFound::NoSet]);
    let found = find(&mut core, &texts, Some(("w", "e1s4"))).remove(0).clip.unwrap();
    assert_eq!((found.id.as_str(), found.file.as_str(), found.at), ("new", "new.mp4", clock()));
    assert_eq!((found.seconds, found.aspect, found.bytes), (0.0, 0.0, 0.0), "the app looks");
    assert_eq!(found.notes.len(), 2);
    let saved = SetClip { seconds: 20.0, aspect: 0.5625, bytes: 9.0, ..found };
    let saved = clips(save(&mut core, saved)).remove(0);
    let both = note(1.5, "Knees in", &[(0.5, 0.2), (0.5, 0.5)]);
    assert_eq!(saved.notes, [note(0.9, "", &[(0.0, 0.0), (1.0, 1.0)]), both]);
    let wrong =
        [old.replace("[1,1]", "[1,7]"), old.replace("1500\\t", "1500 "), old.replace("900", "-9")];
    for text in wrong {
        assert_eq!(what(&find(&mut core, &[text], Some(("w", "e1s5")))), [ClipFound::Unreadable]);
    }
}

#[test]
fn the_log_and_the_videos_come_to_a_new_device() {
    let mut old = started();
    save(&mut old, clip("a", "e1s4"));
    send(&mut old, "w", "over", vec![Change::Finish]);
    let videos: Vec<String> = heads(&mut old, None).into_iter().map(|head| head.text).collect();
    let export = Request::Export { format: ExportFormat::Json, offset_minutes: 0 };
    let Response::Export(log) = old.answer(export) else { panic!() };

    let mut new = core();
    // The videos alone have no sets to go to; after the log they do, and only once.
    assert_eq!(what(&find(&mut new, &videos, None)), [ClipFound::NoSet]);
    for _ in 0..2 {
        let how = TakeHow::Add;
        assert!(matches!(
            new.answer(Request::TakeFile { text: log.text.clone(), how }),
            Response::Home(_)
        ));
    }
    let found = find(&mut new, &videos, None).remove(0).clip.unwrap();
    save(&mut new, found);
    assert_eq!(what(&find(&mut new, &videos, None)), [ClipFound::There]);
    assert_eq!(of(&mut new, "w"), of(&mut old, "w"));
}
