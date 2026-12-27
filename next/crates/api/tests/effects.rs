//! What a finished workout does to the program, the questions about maxes, and the
//! lifter's answers.

mod common;

use common::*;
use fittin_api::Core;
use fittin_api::wire::{
    Change, DoneSet, Effect, Load, MaxKind, ProposalView, Request, Response, Role, Target,
    WorkoutView,
};
use fittin_plan::program::{AtEnd, Then, When};

fn done(weight: f64, reps: u32) -> DoneSet {
    DoneSet { weight: Some(kg(weight)), reps, rpe: None }
}

/// The first load the program itself has for the first day.
fn first_load(core: &mut Core) -> Load {
    let first = day(core, 0);
    match &of_the_program(&first.slots[0])[0].target {
        Target::Load(load) => load.clone(),
        other => panic!("{other:?}"),
    }
}

#[test]
fn a_good_day_of_gzclp_moves_its_weights_and_a_missed_one_its_stage() {
    let mut core = core();
    start_with(&mut core, "r", GZCLP, &[("squat", 100.0), ("bench", 100.0)]);
    let good = train(&mut core, "w0", 0);
    // The squat goes from its start, 85% of 100 kg, up by 5 kg; the tracks the lifter
    // chose 40 kg for go up by 2.5 kg from there.
    let working = |name: &str, from: Option<f64>, to: f64| Effect::Working {
        name: name.into(),
        from: from.map(kg),
        to: kg(to),
    };
    assert_eq!(
        good.effects,
        [
            working("Squat", Some(85.0), 90.0),
            working("Barbell Row", Some(40.0), 42.5),
            working("Lat Pulldown", Some(40.0), 42.5),
            // Curls go up only after 18 reps on the last set.
            working("Biceps Curl", Some(40.0), 40.0),
        ]
    );
    // The bench day: three of five reps on every work set of the bench.
    let started = start_workout(&mut core, "w1", Some(1));
    let bench: Vec<Change> = started.entries[0]
        .sets
        .iter()
        .map(|set| Change::Record { set: set.id.clone(), done: done(85.0, 3) })
        .chain([Change::Finish])
        .collect();
    let missed = send(&mut core, "w1", "c1", bench);
    let stage =
        Effect::Stage { name: "Bench Press".into(), from: "3x5+".into(), to: "4x3+".into() };
    assert_eq!(missed.effects, [stage]);
    // Next time on that track: four sets of three at the same 85 kg, after the warm-ups.
    for day in 2..4 {
        train(&mut core, &format!("w{day}"), day);
    }
    let bench = &day(&mut core, 1).slots[0];
    let work: Vec<_> = bench.sets.iter().filter(|set| set.role == Role::Work).collect();
    assert_eq!(work.len(), 4);
    let Target::Load(load) = &work[0].target else { panic!() };
    assert_eq!(load.weight, kg(85.0));
    // What the first day did is still what it did then.
    train(&mut core, "w4", 0);
    assert_eq!(workout(&mut core, "w0").effects, good.effects);
}

#[test]
fn the_next_weight_of_the_summary_is_the_one_the_next_workout_asks_for() {
    use std::collections::BTreeMap;
    let mut compared = BTreeMap::new();
    for template in fittin_plan::builtin::all().unwrap() {
        let program = fittin_plan::program::from_v1::convert(&template).program;
        // A track is called by the first exercise of the program that uses it.
        let days = program.blocks.iter().flat_map(|block| &block.weeks).flat_map(|week| &week.days);
        let all: Vec<_> = days.flat_map(|day| &day.slots).collect();
        let mut core = core();
        let Response::Program(view) = core.answer(Request::Program { id: program.id.clone() })
        else {
            panic!()
        };
        let days = view.blocks.iter().flat_map(|block| &block.weeks).flat_map(|week| &week.days);
        let names: Vec<&str> =
            days.flat_map(|day| &day.slots).map(|slot| slot.exercise.name.as_str()).collect();
        let named = |slot: &fittin_plan::program::Slot| {
            let first = all.iter().position(|other| other.track == slot.track).unwrap();
            names[first]
        };
        start_run(&mut core, "r", &program.id, Some(114.5));
        let mut announced: BTreeMap<String, fittin_api::wire::Weight> = BTreeMap::new();
        for number in 0..32 {
            let now = run(&mut core);
            let Some(at) = now.next_day else { break };
            let week = &program.blocks[now.block as usize].weeks[now.week as usize];
            let slots = &week.days[at as usize].slots;
            wait(DAY);
            let id = format!("w{number}");
            let started = start_workout(&mut core, &id, Some(at));

            // The heaviest work set the program asks for, by track.
            let mut asked = BTreeMap::new();
            for (slot, entry) in slots.iter().zip(&started.entries) {
                let Some(track) = &slot.track else { continue };
                let work = entry.sets.iter().filter(|set| set.role == Role::Work);
                let weights = work.filter_map(|set| match &set.planned.as_ref()?.target {
                    Target::Load(load) => Some(load.weight),
                    _ => None,
                });
                let top: &mut Option<fittin_api::wire::Weight> =
                    asked.entry(track.clone()).or_default();
                *top = weights.chain(*top).max_by(|a, b| a.value.total_cmp(&b.value));
            }
            for (track, top) in &asked {
                if let Some(said) = announced.remove(track) {
                    assert_eq!(Some(said), *top, "{} {id} {track}", program.id);
                    *compared.entry(program.id.clone()).or_insert(0) += 1;
                }
            }

            // Good days, days with a rep missing everywhere, and days with many more reps.
            let mut changes = as_planned(&started);
            for change in &mut changes {
                let Change::Record { done, .. } = change else { continue };
                done.reps = [done.reps, done.reps, done.reps - 1, done.reps + 6][number % 4];
            }
            changes.push(Change::Finish);
            let effects = send(&mut core, &id, "done", changes).effects;
            let mut tracks: Vec<_> = slots.iter().filter(|slot| slot.track.is_some()).collect();
            for effect in effects {
                let Effect::Working { name, from, to } = effect else { continue };
                // Two tracks of a day may have the same name; their effects are in order.
                let at = tracks.iter().position(|slot| named(slot) == name).unwrap();
                let track = tracks.remove(at).track.clone().unwrap();
                assert_eq!(from, Some(asked[&track].unwrap_or(kg(40.0))), "{id} {track}");
                announced.insert(track, to);
            }
        }
    }
    // The other two only ask about maxes: they have no weight that moves by itself.
    let compared: Vec<_> = compared.iter().map(|(id, count)| (id.as_str(), *count)).collect();
    let expected = [(GZCLP, 79), ("shenshi-five-day-split", 111), (TSA, 7)];
    assert_eq!(compared, expected);
}

#[test]
fn the_last_day_of_a_week_moves_on_and_the_last_week_ends_the_program() {
    let mut core = core();
    start_run(&mut core, "r", JACKED, Some(100.0));
    let mut number = 0;
    for week in 0..6 {
        for day in 0..4 {
            let view = skip(&mut core, &format!("w{number}"), day);
            number += 1;
            let expected = match (week, day) {
                (5, 3) => vec![Effect::ProgramDone],
                (_, 3) => vec![Effect::WeekDone],
                _ => vec![],
            };
            assert_eq!(view.effects, expected, "week {week} day {day}");
            let now = run(&mut core);
            assert_eq!(
                now.next_day,
                if (week, day) == (5, 3) { None } else { Some((day + 1) % 4) }
            );
        }
    }
    let end = run(&mut core);
    assert_eq!((end.week, end.finished, end.next_day), (5, true, None));
    assert!(end.days.iter().all(|day| day.done));
    // A workout of a program that is over moves nothing.
    assert_eq!(skip(&mut core, "after", 0).effects, []);
}

/// A squat day whose single for three or more asks for 2.5 kg more, and a bench day that
/// ends the block; its review asks for more on both. A second block of one squat day.
fn questions(dir: &TempDir) -> Core {
    core_with(dir, &questions_program(), &[("squat", 150.0), ("bench", 100.0)])
}

fn questions_program() -> fittin_plan::program::Program {
    let raise = Then::RaiseMax { lift: "squat".into(), by: plan_kg(2.5) };
    let single =
        fittin_plan::program::Rule { when: When::LastSetReps { at_least: 3 }, then: vec![raise] };
    let squat = slot("squat", "Squat", "squat", "1x5 80%, 1x1+ 90%", vec![single]);
    let bench = slot("bench_press", "Bench Press", "bench", "3x5 75%", vec![]);
    let first =
        block("first", vec![vec![vec![squat], vec![bench]]], &[("squat", 5.0), ("bench", 2.5)]);
    let last =
        block("last", vec![vec![vec![slot("squat", "Squat", "squat", "3x5 80%", vec![])]]], &[]);
    program("questions", vec![first, last], AtEnd::Finish)
}

fn question(key: &str, lift: &str, add: f64, from: f64) -> ProposalView {
    ProposalView {
        key: key.into(),
        lift: lift.into(),
        kind: MaxKind::TrainingMax,
        add: kg(add),
        from: Some(kg(from)),
        to: Some(kg(from + add)),
    }
}

const SINGLE: &str = r#"{"slot_rule":{"workout":"w1","slot":0,"lift":"squat"}}"#;
const SQUAT_REVIEW: &str = r#"{"review":{"round":0,"block":0,"lift":"squat"}}"#;
const BENCH_REVIEW: &str = r#"{"review":{"round":0,"block":0,"lift":"bench"}}"#;

fn decide(core: &mut Core, id: &str, key: &str, accept: bool) -> Response {
    core.answer(Request::Decide { id: id.into(), proposal: key.into(), accept })
}

fn maxes(core: &mut Core) -> Vec<Option<fittin_api::wire::Weight>> {
    run(core).maxes.iter().map(|max| max.max).collect()
}

#[test]
fn a_question_about_a_max_waits_for_the_lifters_answer() {
    let dir = TempDir::new("questions");
    let mut core = questions(&dir);
    let started = start_workout(&mut core, "w1", Some(0));
    let changes = vec![
        Change::Record { set: "e1s1".into(), done: done(120.0, 5) },
        Change::Record { set: started.entries[0].sets[1].id.clone(), done: done(135.0, 3) },
        Change::Finish,
    ];
    let w1 = send(&mut core, "w1", "c1", changes);
    let single = question(SINGLE, "Squat", 2.5, 150.0);
    assert_eq!(w1.effects, [Effect::Asked(single.clone())]);
    assert_eq!(run(&mut core).proposals, std::slice::from_ref(&single));

    let w2 = train(&mut core, "w2", 1);
    let (squat, bench) =
        (question(SQUAT_REVIEW, "Squat", 5.0, 150.0), question(BENCH_REVIEW, "Bench", 2.5, 100.0));
    assert_eq!(
        w2.effects,
        [Effect::Asked(squat.clone()), Effect::Asked(bench.clone()), Effect::WeekDone]
    );
    let now = run(&mut core);
    assert_eq!((now.block, now.week, now.block_name.as_str()), (1, 0, "last"));
    assert_eq!(now.proposals, [single.clone(), squat.clone(), bench.clone()]);

    // An answer counts at the time it is given: after the workout that asked.
    wait(60_000.0);
    // Yes to the single: 152.5 kg. Sent twice, it counts once.
    let Response::Home(home) = decide(&mut core, "d1", SINGLE, true) else { panic!() };
    assert_eq!(home.run.as_ref().unwrap().maxes[0].max, Some(kg(152.5)));
    assert_eq!(decide(&mut core, "d1", SINGLE, true), Response::Home(home.clone()));
    // Answered already: a new answer finds no question.
    assert_eq!(decide(&mut core, "d1b", SINGLE, true), Response::Home(home));
    assert_eq!(maxes(&mut core), [Some(kg(152.5)), Some(kg(100.0))]);
    // No to the bench: it stays.
    decide(&mut core, "d2", BENCH_REVIEW, false);
    assert_eq!(maxes(&mut core), [Some(kg(152.5)), Some(kg(100.0))]);
    // The review's question now starts from the new max.
    assert_eq!(run(&mut core).proposals, [question(SQUAT_REVIEW, "Squat", 5.0, 152.5)]);
    decide(&mut core, "d3", SQUAT_REVIEW, true);
    assert_eq!(maxes(&mut core), [Some(kg(157.5)), Some(kg(100.0))]);
    assert_eq!(run(&mut core).proposals, []);
    // 80% of 157.5 kg is 126 kg: 125 kg.
    let load = first_load(&mut core);
    assert_eq!((load.weight, load.exact), (kg(125.0), kg(126.0)));

    for wrong in ["", "nope", "{}", r#"{"review":{"round":0}}"#] {
        refused(decide(&mut core, "d4", wrong, true));
    }
    refused(decide(&mut core, "", SQUAT_REVIEW, true));

    // A max set by hand, once for its id.
    let set = |id: &str, lift: &str, max: f64| Request::SetMax {
        id: id.into(),
        lift: lift.into(),
        max: kg(max),
    };
    assert!(matches!(core.answer(set("m1", "squat", 160.0)), Response::Home(_)));
    assert!(matches!(core.answer(set("m1", "squat", 200.0)), Response::Home(_)));
    assert_eq!(maxes(&mut core), [Some(kg(160.0)), Some(kg(100.0))]);
    // A lift the program does not have is refused: nothing would change.
    refused(core.answer(set("m2", "curl", 50.0)));
    assert_eq!(maxes(&mut core), [Some(kg(160.0)), Some(kg(100.0))]);
    // 80% of 160 kg is 128 kg: 127.5 kg.
    let load = first_load(&mut core);
    assert_eq!((load.weight, load.exact), (kg(127.5), kg(128.0)));

    let w3 = train(&mut core, "w3", 0);
    assert_eq!(w3.effects, [Effect::ProgramDone]);
    assert!(run(&mut core).finished);
    // Everything survives a new opening of the file.
    drop(core);
    let mut core = Core::open(dir.file("fittin.db"), clock).unwrap();
    assert_eq!(maxes(&mut core), [Some(kg(160.0)), Some(kg(100.0))]);
    let w2_again: WorkoutView = workout(&mut core, "w2");
    assert_eq!(w2_again.effects.last(), Some(&Effect::WeekDone));
}

#[test]
fn a_max_set_by_hand_changes_the_next_loads_of_a_built_in_program() {
    let mut core = core();
    start_with(&mut core, "r", TSA, &[("squat", 100.0)]);
    let request = Request::SetMax { id: "m1".into(), lift: "squat".into(), max: kg(120.0) };
    let Response::Home(home) = core.answer(request) else { panic!() };
    assert_eq!(home.run.unwrap().maxes[0].max, Some(kg(120.0)));
    // 80% of 120 kg is 96 kg: 95 kg.
    let load = first_load(&mut core);
    assert_eq!((load.weight, load.exact), (kg(95.0), kg(96.0)));
    // A lift that rests on another lift has no max of its own to set.
    let mut core = common::core();
    start_run(&mut core, "r", JACKED, Some(100.0));
    let before = day(&mut core, 0);
    let request =
        Request::SetMax { id: "m1".into(), lift: "jat-day1-block-pull".into(), max: kg(300.0) };
    refused(core.answer(request));
    assert_eq!(day(&mut core, 0), before);
}

#[test]
fn questions_and_corrections_name_the_kind_of_max_they_are_about() {
    use fittin_plan::program::{MaxKind as Kind, MaxSource};
    let dir = TempDir::new("kinds");
    let mut program = questions_program();
    program.lifts[0].max = MaxSource::Own(Kind::FiveRepMax);
    program.lifts[1].max = MaxSource::Own(Kind::OneRepMax);
    let mut core = core_with(&dir, &program, &[("squat", 150.0), ("bench", 100.0)]);
    let kinds = |core: &mut Core| run(core).maxes.iter().map(|max| max.kind).collect::<Vec<_>>();
    assert_eq!(kinds(&mut core), [MaxKind::FiveRepMax, MaxKind::OneRepMax]);
    let asked = |key: &str, lift: &str, kind, add: f64, from: f64| ProposalView {
        key: key.into(),
        lift: lift.into(),
        kind,
        add: kg(add),
        from: Some(kg(from)),
        to: Some(kg(from + add)),
    };
    // The single, done for three, asks too.
    let w1 = train(&mut core, "w1", 0);
    let single = asked(SINGLE, "Squat", MaxKind::FiveRepMax, 2.5, 150.0);
    assert_eq!(w1.effects, [Effect::Asked(single.clone())]);
    let w2 = train(&mut core, "w2", 1);
    let squat = asked(SQUAT_REVIEW, "Squat", MaxKind::FiveRepMax, 5.0, 150.0);
    let bench = asked(BENCH_REVIEW, "Bench", MaxKind::OneRepMax, 2.5, 100.0);
    assert_eq!(
        w2.effects,
        [Effect::Asked(squat.clone()), Effect::Asked(bench.clone()), Effect::WeekDone]
    );
    assert_eq!(run(&mut core).proposals, [single, squat, bench]);

    wait(60_000.0);
    decide(&mut core, "d1", SQUAT_REVIEW, true);
    decide(&mut core, "d2", BENCH_REVIEW, true);
    assert_eq!(maxes(&mut core), [Some(kg(155.0)), Some(kg(102.5))]);
    // Without the bench day the block never ended: no review, nothing to say yes to.
    let Response::Preview(found) =
        core.answer(Request::Preview { workout: "w2".into(), changes: vec![Change::Discard] })
    else {
        panic!()
    };
    let max = |name: &str, kind, from: f64, to: f64| fittin_api::wire::Difference::Max {
        name: name.into(),
        kind,
        from: Some(kg(from)),
        to: Some(kg(to)),
    };
    assert!(found.contains(&max("Squat", MaxKind::FiveRepMax, 155.0, 150.0)), "{found:?}");
    assert!(found.contains(&max("Bench", MaxKind::OneRepMax, 102.5, 100.0)), "{found:?}");
}

#[test]
fn the_days_of_a_finished_program_are_done_like_their_cards() {
    let dir = TempDir::new("finished-days");
    let week = vec![
        vec![slot("squat", "Squat", "squat", "3x5 70%", vec![])],
        vec![slot("bench", "Bench", "bench", "3x5 70%", vec![])],
    ];
    let program = program("short", vec![block("only", vec![week], &[])], AtEnd::Finish);
    let mut core = core_with(&dir, &program, &[("squat", 150.0), ("bench", 100.0)]);
    train(&mut core, "w0", 0);
    train(&mut core, "w1", 1);
    assert!(run(&mut core).finished);
    let cards: Vec<bool> = run(&mut core).days.iter().map(|card| card.done).collect();
    let days: Vec<bool> = (0..2).map(|number| day(&mut core, number).done).collect();
    assert_eq!((cards, days), (vec![true, true], vec![true, true]));
}
