//! The first weights of a program, for the lifter to look at before the start.

mod common;

use common::*;
use fittin_api::Core;
use fittin_api::wire::{
    Change, DoneSet, EquipmentKind, ExerciseName, FirstWeight, FirstWeightSource, LiftMax,
    NoSuggestion, Reps, Request, Response, Role, Suggestion, SuggestionBasis, Sureness,
    TrackWeight, Weight,
};
use fittin_core::Ratio;
use fittin_plan::program::{AtEnd, MaxKind, MaxSource, Program, Slot, Stage, Start, Track, sets};
use fittin_store::Store;

fn pct(percent: f64) -> Ratio {
    Ratio::percent(percent).unwrap()
}

/// A program of one day in which each exercise has a track of the same name.
fn tracks(of: Vec<(&str, Start, &str)>) -> Program {
    let on = |(id, _, _): &(&str, Start, &str)| Slot {
        lift: None,
        track: Some(id.to_string()),
        sets: vec![],
        ..slot(id, id, "squat", "1x1", vec![])
    };
    let mut program = program(
        "p",
        vec![block("b", vec![vec![vec![slot("squat", "Squat", "squat", "1x1", vec![])]]], &[])],
        AtEnd::Finish,
    );
    program.blocks[0].weeks[0].days[0].slots = of.iter().map(on).collect();
    program.tracks = of
        .into_iter()
        .map(|(id, start, text)| Track {
            id: id.to_string(),
            start,
            stages: vec![Stage {
                id: "only".into(),
                name: String::new(),
                translations: Default::default(),
                groups: sets::parse(text).unwrap(),
                rules: vec![],
            }],
        })
        .collect();
    assert_eq!(fittin_plan::program::check(&program), vec![]);
    program
}

/// A core that has `program`, with no run.
fn core_of(dir: &TempDir, program: &Program) -> Core {
    let mut core = core_with(dir, program, &[]);
    core.answer(Request::EndRun { run: "r".into() });
    core
}

#[test]
fn only_a_max_of_the_same_kind_is_taken_over_from_the_last_run() {
    let dir = TempDir::new("other-kind");
    let bench = slot("bench_press", "Bench Press", "bench", "3x5 80%", vec![]);
    let days = vec![vec![slot("squat", "Squat", "squat", "3x5 80%", vec![]), bench]];
    let mut program = program("p", vec![block("b", vec![days], &[])], AtEnd::Repeat);
    let mut core = core_with(&dir, &program, &[("squat", 140.0), ("bench", 100.0)]);
    let maxes = |core: &mut Core| setup(core, "p").maxes.into_iter().map(|max| max.max);
    assert_eq!(maxes(&mut core).collect::<Vec<_>>(), [Some(kg(140.0)), Some(kg(100.0))]);
    program.lifts[0].max = MaxSource::Own(MaxKind::OneRepMax);
    let mut store = Store::open(dir.file("fittin.db")).unwrap();
    store.save_program(&program, START as i64 + 1).unwrap();
    assert_eq!(maxes(&mut core).collect::<Vec<_>>(), [None, Some(kg(100.0))]);
}

fn review(core: &mut Core, maxes: Vec<LiftMax>, weights: Vec<TrackWeight>) -> Vec<FirstWeight> {
    match core.answer(Request::StartReview { program: "p".into(), maxes, weights }) {
        Response::StartReview(review) => review,
        other => panic!("{other:?}"),
    }
}

fn asked(core: &mut Core) -> Vec<(String, Option<Weight>, FirstWeightSource)> {
    let review = review(core, vec![], vec![]);
    review.into_iter().map(|first| (first.track, first.weight, first.source)).collect()
}

fn suggested(source: &FirstWeightSource) -> &Suggestion {
    match source {
        FirstWeightSource::Suggested(suggestion) => suggestion,
        other => panic!("{other:?}"),
    }
}

/// A workout of these sets of one exercise: weight, reps and RPE.
fn lift(core: &mut Core, id: &str, exercise: &str, sets: &[(Weight, u32, Option<f64>)]) {
    wait(DAY);
    start_workout(core, id, None);
    let exercise = ExerciseName { id: exercise.into(), name: exercise.into() };
    let mut changes = vec![Change::AddEntry { entry: "a".into(), after: None, exercise }];
    for (at, (weight, reps, rpe)) in sets.iter().enumerate() {
        changes.push(Change::AddSet {
            entry: "a".into(),
            set: format!("a{at}"),
            after: None,
            role: Role::Work,
            weight: None,
            reps: None,
        });
        let done = DoneSet { weight: Some(*weight), reps: *reps, rpe: *rpe };
        changes.push(Change::Record { set: format!("a{at}"), done });
    }
    changes.push(Change::Finish);
    let view = send(core, id, "c", changes);
    assert_eq!(view.ignored, []);
}

const ASK: Start = Start::Ask;

#[test]
fn what_the_program_says_and_what_it_works_out_are_shown_with_their_source() {
    let dir = TempDir::new("review-program");
    let program = tracks(vec![
        ("squat", Start::OfMax { lift: "squat".into(), share: pct(85.0) }, "wu 1x5 50%w, 3x5 w"),
        ("front_squat", Start::OfTrack { track: "squat".into(), share: pct(70.0) }, "3x8-12 w"),
        ("barbell_curl", Start::Weight(plan_kg(21.0)), "2x10+ w"),
        ("barbell_row", ASK, "3x5 w"),
    ]);
    let mut core = core_of(&dir, &program);
    let max = |max| vec![LiftMax { lift: "squat".into(), max: kg(max) }];
    let found = review(&mut core, max(101.0), vec![]);
    let of_max = |max| FirstWeightSource::OfMax { lift: "Squat".into(), percent: 85.0, max };
    assert_eq!(
        found[0],
        FirstWeight {
            track: "squat".into(),
            exercise: ExerciseName { id: "squat".into(), name: "Squat".into() },
            equipment: Some(EquipmentKind::Barbell),
            per_hand: false,
            tier: None,
            reps: Some(Reps::Fixed { reps: 5 }),
            // 85.85 kg, as the gym can make it.
            weight: Some(kg(85.0)),
            source: of_max(Some(kg(101.0))),
        }
    );
    assert_eq!(
        found[1].source,
        FirstWeightSource::OfTrack { track: "Squat".into(), percent: 70.0 }
    );
    assert_eq!(
        (found[1].weight, found[1].reps),
        (Some(kg(60.0)), Some(Reps::Range { min: 8, max: 12 }))
    );
    assert_eq!((found[2].weight, &found[2].source), (Some(kg(20.0)), &FirstWeightSource::Program));
    let nothing = FirstWeightSource::Unknown { why: NoSuggestion::NothingDone };
    assert_eq!((found[3].weight, &found[3].source), (None, &nothing));

    // Without the max, and with weights the lifter entered: those are not rounded.
    let found = review(&mut core, vec![], vec![]);
    assert_eq!((found[0].weight, &found[0].source), (None, &of_max(None)));
    assert_eq!(found[1].weight, None);
    let entered = vec![
        TrackWeight { track: "squat".into(), weight: kg(81.0) },
        TrackWeight { track: "barbell_row".into(), weight: kg(47.0) },
    ];
    let found = review(&mut core, max(101.0), entered);
    let weights: Vec<_> = found.iter().map(|first| first.weight.unwrap().value).collect();
    // 70 % of 81 kg is 56.7 kg.
    assert_eq!(weights, [81.0, 57.5, 20.0, 47.0]);
    assert_eq!(found[0].source, FirstWeightSource::Entered);
    assert_eq!(found[3].source, FirstWeightSource::Entered);
    // Nothing is saved.
    assert_eq!(home(&mut core).run, None);
    let wrong = Request::StartReview { program: "nope".into(), maxes: vec![], weights: vec![] };
    refused(core.answer(wrong));
}

#[test]
fn a_built_in_program_lists_every_track_once_in_the_order_of_training() {
    let mut core = core();
    let request = Request::StartReview { program: GZCLP.into(), maxes: vec![], weights: vec![] };
    let Response::StartReview(found) = core.answer(request) else { panic!() };
    let ids: Vec<&str> = found.iter().map(|first| first.track.as_str()).collect();
    assert_eq!(ids[..3], ["day1-squat", "day1-barbell-row", "day1-lat-pulldowns"]);
    let tracks = common::forms::page(&mut core, GZCLP).tracks;
    assert_eq!(found.len(), tracks.len());
    assert_eq!((found[0].tier.as_deref(), found[1].tier.as_deref()), (Some("T1"), Some("T2")));
    let why = |track: &str| {
        let found = found.iter().find(|first| first.track == track).unwrap();
        found.source.clone()
    };
    let unknown = |why| FirstWeightSource::Unknown { why };
    assert_eq!(why("day1-barbell-row"), unknown(NoSuggestion::NothingDone));
    assert_eq!(why("day1-lat-pulldowns"), unknown(NoSuggestion::Machine));
}

#[test]
fn a_set_with_the_wanted_reps_is_the_best_ground() {
    let dir = TempDir::new("review-same-reps");
    // Five reps, and three to spare: eight.
    let mut core = core_of(&dir, &tracks(vec![("barbell_row", ASK, "3x5 w")]));
    lift(&mut core, "w1", "barbell_row", &[(kg(100.0), 5, None), (kg(80.0), 8, None)]);
    let at = clock();
    let found = asked(&mut core).remove(0);
    let done = DoneSet { weight: Some(kg(80.0)), reps: 8, rpe: None };
    let expected = Suggestion {
        basis: SuggestionBasis::SameReps,
        sure: Sureness::High,
        less_percent: 5.0,
        done,
        done_at: at,
        max: None,
    };
    // 76 kg, and the gym makes no more than that.
    assert_eq!((found.1, &found.2), (Some(kg(75.0)), &FirstWeightSource::Suggested(expected)));

    // Reps that were left count: 6 at RPE 8 is as good as 8. At RPE 8.5 it is not.
    lift(&mut core, "w2", "barbell_row", &[(kg(90.0), 6, Some(8.0)), (kg(95.0), 6, Some(8.5))]);
    let found = asked(&mut core).remove(0);
    assert_eq!(suggested(&found.2).done.weight, Some(kg(90.0)));
    // 85.5 kg.
    assert_eq!(found.1, Some(kg(85.0)));
    // Of two that are as heavy, the last.
    lift(&mut core, "w3", "barbell_row", &[(kg(90.0), 9, None)]);
    assert_eq!(suggested(&asked(&mut core)[0].2).done_at, clock());

    // After three months nobody is sure any more.
    wait(90.0 * DAY);
    assert_eq!(suggested(&asked(&mut core)[0].2).sure, Sureness::High);
    wait(1.0);
    let found = asked(&mut core).remove(0);
    let suggestion = suggested(&found.2);
    assert_eq!((suggestion.sure, suggestion.less_percent), (Sureness::Low, 15.0));
    // 76.5 kg.
    assert_eq!(found.1, Some(kg(75.0)));
}

#[test]
fn the_target_rpe_says_how_many_reps_to_spare() {
    let dir = TempDir::new("review-rpe");
    let program =
        tracks(vec![("barbell_row", ASK, "3x5 w @9"), ("romanian_deadlift", ASK, "3x5 w @6.5")]);
    let mut core = core_of(&dir, &program);
    for (id, exercise) in [("w1", "barbell_row"), ("w2", "romanian_deadlift")] {
        let sets = [(kg(100.0), 6, None), (kg(80.0), 8, None), (kg(60.0), 9, None)];
        lift(&mut core, id, exercise, &sets);
    }
    let found = asked(&mut core);
    let rests_on = |at: usize| suggested(&found[at].2).done.reps;
    assert_eq!((rests_on(0), rests_on(1)), (6, 8));
}

#[test]
fn without_such_a_set_the_one_rep_max_is_used() {
    let dir = TempDir::new("review-max");
    let mut core = core_of(&dir, &tracks(vec![("barbell_row", ASK, "3x5 w")]));
    // 100 kg x 5 is 116.667 kg for one, and 92.105 kg for eight.
    lift(&mut core, "w1", "barbell_row", &[(kg(100.0), 5, None)]);
    let found = asked(&mut core).remove(0);
    let suggestion = suggested(&found.2);
    assert_eq!(suggestion.basis, SuggestionBasis::EstimatedMax);
    assert_eq!((suggestion.sure, suggestion.less_percent), (Sureness::Medium, 10.0));
    assert_eq!(suggestion.max, Some(kg(116.667)));
    // 82.9 kg.
    assert_eq!(found.1, Some(kg(82.5)));

    // From more than five reps the estimate is worth less: 90 kg x 7 is 111 kg for one, so
    // the first set still counts; 105 kg x 7 is 129.5 kg.
    lift(&mut core, "w2", "barbell_row", &[(kg(90.0), 7, None)]);
    assert_eq!(suggested(&asked(&mut core)[0].2).done.reps, 5);
    lift(&mut core, "w3", "barbell_row", &[(kg(105.0), 7, None)]);
    let found = asked(&mut core).remove(0);
    let suggestion = suggested(&found.2);
    assert_eq!((suggestion.done.reps, suggestion.sure), (7, Sureness::Low));
    // 102.24 kg for eight, 86.9 kg.
    assert_eq!(found.1, Some(kg(85.0)));

    // A single is a max, not an estimate.
    lift(&mut core, "w4", "barbell_row", &[(kg(140.0), 1, None)]);
    let found = asked(&mut core).remove(0);
    let suggestion = suggested(&found.2);
    assert_eq!((&suggestion.basis, suggestion.sure), (&SuggestionBasis::ActualMax, Sureness::High));
    // 110.5 kg for eight, 105 kg.
    assert_eq!(found.1, Some(kg(105.0)));
}

/// A failed attempt can have an RPE too.
#[test]
fn a_set_without_a_single_rep_shows_nothing() {
    let dir = TempDir::new("review-failed");
    let mut core = core_of(&dir, &tracks(vec![("barbell_row", ASK, "3x1 w")]));
    lift(&mut core, "w1", "barbell_row", &[(kg(60.0), 5, None), (kg(140.0), 0, Some(5.0))]);
    assert_eq!(suggested(&asked(&mut core)[0].2).done.weight, Some(kg(60.0)));
}

#[test]
fn an_estimate_for_ten_reps_is_as_sure_as_one_for_five() {
    let dir = TempDir::new("review-ten");
    // Three to spare: ten and eleven in all.
    let program = tracks(vec![("barbell_row", ASK, "3x7 w"), ("barbell_curl", ASK, "3x8 w")]);
    let mut core = core_of(&dir, &program);
    for (id, exercise) in [("w1", "barbell_row"), ("w2", "barbell_curl")] {
        lift(&mut core, id, exercise, &[(kg(60.0), 5, None)]);
    }
    let sure: Vec<_> = asked(&mut core).iter().map(|found| suggested(&found.2).sure).collect();
    assert_eq!(sure, [Sureness::Medium, Sureness::Low]);
}

#[test]
fn many_reps_are_less_sure_and_too_many_have_no_answer() {
    let dir = TempDir::new("review-many");
    let program = tracks(vec![("barbell_row", ASK, "3x12 w"), ("barbell_curl", ASK, "3x13 w")]);
    let mut core = core_of(&dir, &program);
    for (id, exercise) in [("w1", "barbell_row"), ("w2", "barbell_curl")] {
        lift(&mut core, id, exercise, &[(kg(60.0), 5, None)]);
    }
    let found = asked(&mut core);
    // Fifteen in all: 70 kg / 1.5, 15 % less.
    let suggestion = suggested(&found[0].2);
    assert_eq!((found[0].1, suggestion.sure), (Some(kg(37.5)), Sureness::Low));
    let too_many = FirstWeightSource::Unknown { why: NoSuggestion::TooManyReps };
    assert_eq!((found[1].1, &found[1].2), (None, &too_many));
    // What was done is always an answer.
    lift(&mut core, "w3", "barbell_curl", &[(kg(30.0), 20, None)]);
    assert_eq!(suggested(&asked(&mut core)[1].2).basis, SuggestionBasis::SameReps);
}

#[test]
fn an_exercise_that_was_never_done_goes_by_its_main_lift() {
    let dir = TempDir::new("review-main-lift");
    let program = tracks(vec![
        ("close_grip_bench_press", ASK, "3x5 w"),
        ("incline_dumbbell_press", ASK, "3x5 w"),
        ("goblet_squat", ASK, "3x5 w"),
    ]);
    let mut core = core_of(&dir, &program);
    let nothing = FirstWeightSource::Unknown { why: NoSuggestion::NothingDone };
    assert_eq!(asked(&mut core)[0].2, nothing);
    lift(&mut core, "w1", "bench_press", &[(kg(100.0), 1, None)]);
    let found = asked(&mut core);
    let suggestion = suggested(&found[0].2);
    let bench = ExerciseName { id: "bench_press".into(), name: "Bench Press".into() };
    assert_eq!(suggestion.basis, SuggestionBasis::MainLift { lift: bench, percent: 93.0 });
    assert_eq!((suggestion.sure, suggestion.max), (Sureness::Low, Some(kg(100.0))));
    // 93 kg for one, 73.4 kg for eight, 62.4 kg.
    assert_eq!(found[0].1, Some(kg(60.0)));
    // 40 kg for one, in each hand: 26.8 kg, and there are 25 kg dumbbells.
    assert_eq!(found[1].1, Some(kg(25.0)));
    assert_eq!(found[2].2, nothing);
}

#[test]
fn a_machine_a_choice_and_the_lifters_own_weight_have_no_number_to_give() {
    let dir = TempDir::new("review-none");
    let program = tracks(vec![
        ("lat_pulldown", ASK, "3x5 w"),
        ("pull_up", ASK, "3x5 w"),
        ("band_pull_apart", ASK, "3x15 w"),
        ("abdominal_training", ASK, "3x10 w"),
        ("farmer_carry", ASK, "3x30s w"),
        ("weighted_pull_up", ASK, "3x5 w"),
        ("barbell_curl", ASK, "3x5 w"),
        ("somebodys_exercise", ASK, "3x5 w"),
    ]);
    let mut core = core_of(&dir, &program);
    lift(&mut core, "w1", "weighted_pull_up", &[(kg(20.0), 5, None)]);
    lift(&mut core, "w2", "barbell_curl", &[(kg(20.0), 8, None)]);
    let why = |core: &mut Core| -> Vec<Option<NoSuggestion>> {
        let found = asked(core);
        found
            .iter()
            .map(|(_, weight, source)| match source {
                FirstWeightSource::Unknown { why } if weight.is_none() => Some(*why),
                _ => None,
            })
            .collect()
    };
    use NoSuggestion::{Choice, Machine, NoWeight, NothingDone, TooLight};
    assert_eq!(
        why(&mut core),
        [
            Some(Machine),
            Some(NoWeight),
            Some(NoWeight),
            Some(Choice),
            Some(NoWeight),
            // 20 kg on a belt for five says nothing about eight.
            Some(NothingDone),
            // 19 kg, and the bar has 20.
            Some(TooLight),
            Some(NothingDone),
        ]
    );
    // The lifter's own sets on the machine count, with care, and so does an exercise that
    // nobody else knows.
    lift(&mut core, "w3", "lat_pulldown", &[(kg(60.0), 8, None)]);
    lift(&mut core, "w4", "weighted_pull_up", &[(kg(10.0), 8, None)]);
    lift(&mut core, "w5", "somebodys_exercise", &[(kg(40.0), 1, None)]);
    let found = asked(&mut core);
    // 51 kg, by 2.5 kg.
    assert_eq!((found[0].1, suggested(&found[0].2).sure), (Some(kg(50.0)), Sureness::Low));
    assert_eq!((found[5].1, suggested(&found[5].2).sure), (Some(kg(9.5)), Sureness::High));
    assert_eq!(suggested(&found[7].2).sure, Sureness::Medium);
}

#[test]
fn only_work_that_was_done_with_a_weight_counts() {
    let dir = TempDir::new("review-counts");
    let mut core = core_of(&dir, &tracks(vec![("barbell_row", ASK, "3x5 w")]));
    lift(&mut core, "w1", "barbell_row", &[(kg(0.0), 20, None), (kg(60.0), 0, None)]);
    let nothing = FirstWeightSource::Unknown { why: NoSuggestion::NothingDone };
    assert_eq!(asked(&mut core)[0].2, nothing);
    // A warm-up, and a workout that is not finished.
    wait(DAY);
    start_workout(&mut core, "w2", None);
    let exercise = ExerciseName { id: "barbell_row".into(), name: "Row".into() };
    let add = |set: &str, role| Change::AddSet {
        entry: "a".into(),
        set: set.into(),
        after: None,
        role,
        weight: None,
        reps: None,
    };
    let done = |weight: f64| DoneSet { weight: Some(kg(weight)), reps: 10, rpe: None };
    let changes = vec![
        Change::AddEntry { entry: "a".into(), after: None, exercise },
        add("a1", Role::Warmup),
        Change::Record { set: "a1".into(), done: done(100.0) },
        add("a2", Role::Work),
        Change::Record { set: "a2".into(), done: done(60.0) },
    ];
    send(&mut core, "w2", "c1", changes);
    assert_eq!(asked(&mut core)[0].2, nothing);
    send(&mut core, "w2", "c2", vec![Change::Finish]);
    assert_eq!(suggested(&asked(&mut core)[0].2).done.weight, Some(kg(60.0)));
}
