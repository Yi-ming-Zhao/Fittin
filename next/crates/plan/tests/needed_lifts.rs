//! Only the maxes a program takes weights from are needed.

use fittin_core::Ratio;
use fittin_plan::program::sets::parse;
use fittin_plan::program::{
    AtEnd, Block, Day, Exercise, Lift, MaxKind, MaxSource, Program, Slot, Stage, Start, Text,
    Track, Week, WeekKind,
};

fn pct(percent: f64) -> Ratio {
    Ratio::percent(percent).unwrap()
}

fn slot(lift: Option<&str>, track: Option<&str>, sets: &str) -> Slot {
    Slot {
        exercise: Exercise::named("squat", "Squat"),
        lift: lift.map(Into::into),
        track: track.map(Into::into),
        sets: if sets.is_empty() { vec![] } else { parse(sets).unwrap() },
        rest_seconds: None,
        note: Text::default(),
        rules: vec![],
        superset: None,
        tier: None,
    }
}

fn track(id: &str, start: Start, sets: &str) -> Track {
    let stage = Stage {
        id: "only".into(),
        name: String::new(),
        translations: Default::default(),
        groups: parse(sets).unwrap(),
        rules: vec![],
    };
    Track { id: id.into(), start, stages: vec![stage] }
}

fn program(lifts: &[(&str, Option<&str>)], tracks: Vec<Track>, slots: Vec<Slot>) -> Program {
    let lift = |(id, of): &(&str, Option<&str>)| Lift {
        id: (*id).into(),
        name: Text::plain(*id),
        max: match of {
            Some(lift) => MaxSource::OfLift { lift: (*lift).into(), share: pct(90.0) },
            None => MaxSource::Own(MaxKind::OneRepMax),
        },
    };
    let day = Day { name: Text::plain("Day"), minutes: None, slots };
    Program {
        id: "p".into(),
        name: Text::plain("P"),
        description: Text::default(),
        lifts: lifts.iter().map(lift).collect(),
        tracks,
        blocks: vec![Block {
            name: Text::default(),
            weeks: vec![Week { name: Text::default(), kind: WeekKind::Normal, days: vec![day] }],
            review: vec![],
        }],
        at_end: AtEnd::Finish,
    }
}

fn needed(program: &Program) -> Vec<&str> {
    program.needed_lifts().into_iter().collect()
}

#[test]
fn a_max_is_needed_when_a_work_set_is_a_share_of_it() {
    let slots = |sets| program(&[("squat", None)], vec![], vec![slot(Some("squat"), None, sets)]);
    assert_eq!(needed(&slots("3x5 80%")), ["squat"]);
    assert_eq!(needed(&slots("wu 1x5 50%, 3x5 80%")), ["squat"]);
    // The lifter chooses the weight; a warm-up alone builds no program.
    assert_eq!(needed(&slots("1x1 @8, 4x3 -10%")), [""; 0]);
    assert_eq!(needed(&slots("wu 1x5 50%, 3x5 @8")), [""; 0]);
    assert_eq!(needed(&slots("3x5 100kg")), [""; 0]);
}

#[test]
fn a_max_is_needed_when_a_track_starts_from_it_or_its_stage_takes_a_share() {
    let lifts = [("squat", None), ("press", None), ("row", None)];
    let of_max = Start::OfMax { lift: "press".into(), share: pct(85.0) };
    let tracks = vec![track("a", of_max, "3x5 w"), track("b", Start::Ask, "3x5 70%")];
    let on_stage = vec![slot(Some("press"), Some("a"), ""), slot(Some("row"), Some("b"), "")];
    assert_eq!(needed(&program(&lifts, tracks.clone(), on_stage)), ["press", "row"]);
    // Sets of its own take the place of those of the stage.
    let own = vec![slot(Some("press"), Some("a"), ""), slot(Some("row"), Some("b"), "3x5 @8")];
    assert_eq!(needed(&program(&lifts, tracks, own)), ["press"]);
}

#[test]
fn a_max_is_needed_when_another_one_is_a_share_of_it() {
    let lifts = [("block", Some("pause")), ("pause", Some("pull")), ("pull", None), ("dip", None)];
    let slots = |sets| vec![slot(Some("block"), None, sets), slot(Some("dip"), None, "3x8 @8")];
    assert_eq!(needed(&program(&lifts, vec![], slots("3x3 80%"))), ["block", "pause", "pull"]);
    assert_eq!(needed(&program(&lifts, vec![], slots("3x3 @8"))), [""; 0]);
    // A circle ends.
    let circle = [("block", Some("pause")), ("pause", Some("block")), ("dip", None)];
    assert_eq!(needed(&program(&circle, vec![], slots("3x3 80%"))), ["block", "pause"]);
}
