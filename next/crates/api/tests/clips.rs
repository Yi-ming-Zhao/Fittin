//! Videos of sets: one for a set, which part of it to play, and which files can go.

mod common;

use common::*;
use fittin_api::Core;
use fittin_api::wire::{Change, Request, Response, SetClip};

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
    }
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
    assert_eq!(clips(save(&mut core, first.clone())), [first.clone()]);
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
