//! `program::check` finds every problem, each at its place, and nothing in a good program.

use fittin_core::{Ratio, Rpe, Weight};
use fittin_plan::program::check::MAX_SLOT_SETS;
use fittin_plan::program::sets::parse;
use fittin_plan::program::{
    AtEnd, Block, Day, Exercise, GroupProblem, Lift, MaxChange, MaxKind, MaxSource, Part, Place,
    Program, Rule, Slot, Stage, Start, Text, Then, Track, Week, WeekKind, What, When, check,
};

fn pct(percent: f64) -> Ratio {
    Ratio::percent(percent).unwrap()
}

fn kg(value: f64) -> Weight {
    Weight::kg(value).unwrap()
}

fn slot(exercise: &str, lift: Option<&str>, track: Option<&str>, sets: &str) -> Slot {
    Slot {
        exercise: Exercise::named(exercise, exercise),
        lift: lift.map(Into::into),
        track: track.map(Into::into),
        sets: if sets.is_empty() { vec![] } else { parse(sets).unwrap() },
        rest_seconds: Some(180),
        note: Text::default(),
        rules: vec![],
        superset: None,
        tier: None,
    }
}

fn stage(id: &str, groups: &str, rules: Vec<Rule>) -> Stage {
    let groups = if groups.is_empty() { vec![] } else { parse(groups).unwrap() };
    Stage { id: id.into(), name: String::new(), translations: Default::default(), groups, rules }
}

/// A small program that uses every part of the model.
fn good() -> Program {
    let ladder = Track {
        id: "squat-t1".into(),
        start: Start::OfMax { lift: "squat".into(), share: pct(85.0) },
        stages: vec![
            stage(
                "3x5",
                "wu 1x5 60%w, 2x5 w, 1x5+ w",
                vec![
                    Rule { when: When::AllSetsDone, then: vec![Then::Add(kg(5.0))] },
                    Rule { when: When::AnySetMissed, then: vec![Then::GoToStage("6x2".into())] },
                ],
            ),
            stage(
                "6x2",
                "5x2 w, 1x2+ w",
                vec![Rule {
                    when: When::AnySetMissed,
                    then: vec![Then::Scale(pct(85.0)), Then::GoToStage("3x5".into())],
                }],
            ),
        ],
    };
    let second = Track {
        id: "squat-t2".into(),
        start: Start::OfTrack { track: "squat-t1".into(), share: pct(70.0) },
        stages: vec![stage("3x10", "3x10 w", vec![])],
    };
    let rows = Track {
        id: "rows".into(),
        start: Start::Ask,
        stages: vec![stage(
            "only",
            "",
            vec![Rule {
                when: When::All(vec![When::TopOfRange, When::RpeAtMost(Rpe::new(8.0).unwrap())]),
                then: vec![
                    Then::Add(kg(2.5)),
                    Then::RaiseMax { lift: "squat".into(), by: kg(2.5) },
                ],
            }],
        )],
    };
    let curls = Track {
        id: "curls".into(),
        start: Start::Weight(kg(20.0)),
        stages: vec![stage("only", "", vec![])],
    };
    let mut row = slot("row", None, Some("rows"), "3x8-12 w @8");
    row.superset = Some("A".into());
    let mut curl = slot("curl", None, Some("curls"), "3x12 w");
    curl.superset = Some("A".into());
    // Rules of a slot, for this week only: on a track, and without one.
    curl.rules = vec![
        Rule {
            when: When::All(vec![When::TotalRepsDone, When::RpeAsPlanned]),
            then: vec![Then::Add(kg(1.0))],
        },
        Rule { when: When::Always, then: vec![Then::TakeLifted(pct(100.0))] },
    ];
    let mut pause = slot("pause_squat", Some("pause"), None, "1x1 @8, 4x3 -10%");
    pause.rules = vec![Rule {
        when: When::AllSetsDone,
        then: vec![Then::RaiseMax { lift: "squat".into(), by: kg(2.5) }],
    }];
    let day = Day {
        minutes: None,
        name: Text::plain("Day 1"),
        slots: vec![
            slot("squat", Some("squat"), Some("squat-t1"), ""),
            pause,
            slot("front_squat", Some("squat"), Some("squat-t2"), "wu 1x5 40%, 3x5 70%"),
            row,
            curl,
            slot("plank", None, None, "3x30s"),
        ],
    };
    Program {
        id: "test".into(),
        name: Text::plain("Test"),
        description: Text::default(),
        lifts: vec![
            Lift {
                id: "squat".into(),
                name: Text::plain("Squat"),
                max: MaxSource::Own(MaxKind::TrainingMax),
            },
            Lift {
                id: "pause".into(),
                name: Text::plain("Pause squat"),
                max: MaxSource::OfLift { lift: "squat".into(), share: pct(90.0) },
            },
        ],
        tracks: vec![ladder, second, rows, curls],
        blocks: vec![Block {
            name: Text::plain("Block 1"),
            weeks: vec![
                Week { name: Text::default(), kind: WeekKind::Normal, days: vec![day.clone()] },
                Week { name: Text::plain("Deload"), kind: WeekKind::Deload, days: vec![day] },
            ],
            review: vec![MaxChange { lift: "squat".into(), add: kg(5.0) }],
        }],
        at_end: AtEnd::Finish,
    }
}

/// The problems of `good()` after one change, as `(at, what)`.
fn broken(change: impl FnOnce(&mut Program)) -> Vec<(String, What)> {
    let mut program = good();
    change(&mut program);
    check(&program).into_iter().map(|problem| (problem.at.to_string(), problem.what)).collect()
}

fn first_slot(program: &mut Program, slot: usize) -> &mut Slot {
    &mut program.blocks[0].weeks[0].days[0].slots[slot]
}

fn at(place: &str, what: What) -> Vec<(String, What)> {
    vec![(place.to_string(), what)]
}

const SLOT: &str = "block 1, week 1, day 1, slot";

#[test]
fn a_good_program_has_no_problems_and_survives_storage() {
    let program = good();
    assert_eq!(check(&program), []);
    let stored = serde_json::to_string(&program).unwrap();
    assert_eq!(serde_json::from_str::<Program>(&stored).unwrap(), program);
    // Unset options are not written.
    assert!(!stored.contains("description"));
    assert!(!stored.contains("\"note\""));
}

#[test]
fn names_and_ids_must_be_there_and_ids_must_differ() {
    assert_eq!(broken(|p| p.id.clear()), at("program", What::Empty));
    assert_eq!(broken(|p| p.name.text.clear()), at("program", What::Empty));
    assert_eq!(broken(|p| p.lifts[1].name.text.clear()), at("lift 2", What::Empty));
    assert_eq!(
        broken(|p| p.blocks[0].weeks[1].days[0].name.text.clear()),
        at("block 1, week 2, day 1", What::Empty)
    );
    assert_eq!(
        broken(|p| p.lifts[1].id = "squat".into()),
        [
            ("lift 2".to_string(), What::Duplicate("squat".into())),
            // Its own max is now a share of itself.
            ("lift 2".to_string(), What::Circle),
            (format!("{SLOT} 2"), What::NoSuchLift("pause".into())),
            ("block 1, week 2, day 1, slot 2".to_string(), What::NoSuchLift("pause".into())),
        ]
    );
    assert_eq!(
        broken(|p| p.tracks[3].id = "rows".into())[0],
        ("track 4".to_string(), What::Duplicate("rows".into()))
    );
    assert_eq!(
        broken(|p| p.tracks[0].stages[1].id = "3x5".into())[0],
        ("track 1, stage 2".to_string(), What::Duplicate("3x5".into()))
    );
    assert_eq!(broken(|p| p.tracks[3].stages[0].id.clear()), at("track 4, stage 1", What::Empty));
    assert_eq!(
        broken(|p| first_slot(p, 5).exercise.id.clear()),
        at(&format!("{SLOT} 6"), What::Empty)
    );
    assert_eq!(
        broken(|p| first_slot(p, 5).exercise.name.text.clear()),
        at(&format!("{SLOT} 6"), What::Empty)
    );
}

#[test]
fn every_level_needs_at_least_one_and_has_a_limit() {
    assert_eq!(broken(|p| p.blocks.clear()), at("program", What::Count(Part::Blocks, 50)));
    assert_eq!(broken(|p| p.blocks[0].weeks.clear()), at("block 1", What::Count(Part::Weeks, 104)));
    assert_eq!(
        broken(|p| p.blocks[0].weeks[1].days.clear()),
        at("block 1, week 2", What::Count(Part::Days, 14))
    );
    assert_eq!(
        broken(|p| p.blocks[0].weeks[1].days[0].slots.clear()),
        at("block 1, week 2, day 1", What::Count(Part::Slots, 40))
    );
    assert_eq!(
        broken(|p| p.tracks[3].stages.clear())[0],
        ("track 4".into(), What::Count(Part::Stages, 20))
    );

    let repeat = |p: &mut Program, blocks: usize, weeks: usize, days: usize, slots: usize| {
        let day = &mut p.blocks[0].weeks[1].days[0];
        day.slots = vec![day.slots[5].clone(); slots];
        let day = day.clone();
        p.blocks[0].weeks[1].days = vec![day; days];
        let week = p.blocks[0].weeks[1].clone();
        p.blocks[0].weeks = vec![week; weeks];
        p.blocks = vec![p.blocks[0].clone(); blocks];
    };
    assert_eq!(broken(|p| repeat(p, 50, 1, 1, 1)), []);
    assert_eq!(broken(|p| repeat(p, 51, 1, 1, 1)), at("program", What::Count(Part::Blocks, 50)));
    assert_eq!(broken(|p| repeat(p, 1, 104, 1, 1)), []);
    assert_eq!(broken(|p| repeat(p, 1, 105, 1, 1)), at("block 1", What::Count(Part::Weeks, 104)));
    assert_eq!(broken(|p| repeat(p, 1, 1, 14, 1)), []);
    assert_eq!(
        broken(|p| repeat(p, 1, 1, 15, 1)),
        at("block 1, week 1", What::Count(Part::Days, 14))
    );
    assert_eq!(broken(|p| repeat(p, 1, 1, 1, 40)), []);
    assert_eq!(
        broken(|p| repeat(p, 1, 1, 1, 41)),
        at("block 1, week 1, day 1", What::Count(Part::Slots, 40))
    );

    let many = |count: usize| parse(&vec!["1x5"; count].join(", ")).unwrap();
    assert_eq!(broken(|p| first_slot(p, 5).sets = many(20)), []);
    assert_eq!(
        broken(|p| first_slot(p, 5).sets = many(21)),
        at(&format!("{SLOT} 6"), What::Count(Part::Groups, 20))
    );
    assert_eq!(broken(|p| p.tracks[3].stages[0].groups = many(20)), []);
    assert_eq!(
        broken(|p| p.tracks[3].stages[0].groups = many(21)),
        at("track 4, stage 1", What::Count(Part::Groups, 20))
    );
    // The sets of a slot or a stage, all groups together, "up to" groups at their most.
    let sets = |text: &str| parse(text).unwrap();
    for (text, fits) in [
        ("99x1, 1x1", true),
        ("<=99x3 @9, 1x1", true),
        ("99x1, 2x1", false),
        ("<=99x3 @9, 2x1", false),
        ("50x1, 50x1, 1x1", false),
    ] {
        let slot = if fits { vec![] } else { at(&format!("{SLOT} 6"), What::TooManySets) };
        assert_eq!(broken(|p| first_slot(p, 5).sets = sets(text)), slot, "{text}");
        let stage = if fits { vec![] } else { at("track 4, stage 1", What::TooManySets) };
        assert_eq!(broken(|p| p.tracks[3].stages[0].groups = sets(text)), stage, "{text}");
    }
    assert_eq!(MAX_SLOT_SETS, 100);
    assert_eq!(What::TooManySets.to_string(), "a slot or a stage has at most 100 sets in all");
    let stages =
        |count: usize| (0..count).map(|n| stage(&n.to_string(), "", vec![])).collect::<Vec<_>>();
    assert_eq!(broken(|p| p.tracks[3].stages = stages(20)), []);
    assert_eq!(
        broken(|p| p.tracks[3].stages = stages(21)),
        at("track 4", What::Count(Part::Stages, 20))
    );
}

#[test]
fn a_lift_that_takes_its_max_from_another_needs_that_lift_and_no_circle() {
    let of = |lift: &str, share: f64| MaxSource::OfLift { lift: lift.into(), share: pct(share) };
    assert_eq!(
        broken(|p| p.lifts[1].max = of("bench", 90.0)),
        at("lift 2", What::NoSuchLift("bench".into()))
    );
    assert_eq!(broken(|p| p.lifts[1].max = of("squat", 0.0)), at("lift 2", What::ZeroShare));
    assert_eq!(broken(|p| p.lifts[1].max = of("pause", 90.0)), at("lift 2", What::Circle));
    // squat → pause → squat: both are told. The squat's max is then not its own either.
    let circle = broken(|p| p.lifts[0].max = of("pause", 110.0));
    assert_eq!(circle[0], ("lift 1".to_string(), What::Circle));
    assert_eq!(circle[1], ("lift 2".to_string(), What::Circle));
    // A lift below a circle is not part of it.
    let below = broken(|p| {
        p.lifts[0].max = of("squat", 100.0);
    });
    assert_eq!(below[0], ("lift 1".to_string(), What::Circle));
    assert!(!below.contains(&("lift 2".to_string(), What::Circle)), "{below:?}");
}

#[test]
fn a_track_starts_from_something_that_exists() {
    let of_max = |lift: &str, share: f64| Start::OfMax { lift: lift.into(), share: pct(share) };
    let of_track =
        |track: &str, share: f64| Start::OfTrack { track: track.into(), share: pct(share) };
    assert_eq!(
        broken(|p| p.tracks[0].start = of_max("bench", 85.0)),
        at("track 1", What::NoSuchLift("bench".into()))
    );
    assert_eq!(
        broken(|p| p.tracks[0].start = of_max("squat", 0.0)),
        at("track 1", What::ZeroShare)
    );
    assert_eq!(
        broken(|p| p.tracks[1].start = of_track("squat-t9", 70.0)),
        at("track 2", What::NoSuchTrack("squat-t9".into()))
    );
    assert_eq!(
        broken(|p| p.tracks[1].start = of_track("squat-t1", 0.0)),
        at("track 2", What::ZeroShare)
    );
    assert_eq!(
        broken(|p| p.tracks[1].start = of_track("squat-t2", 70.0)),
        at("track 2", What::Circle)
    );
    assert_eq!(
        broken(|p| p.tracks[0].start = of_track("squat-t2", 100.0)),
        [("track 1".to_string(), What::Circle), ("track 2".to_string(), What::Circle)]
    );
}

#[test]
fn rules_point_at_stages_and_lifts_that_exist() {
    let rule = |when: When, then: Then| vec![Rule { when, then: vec![then] }];
    let set = |p: &mut Program, rules: Vec<Rule>| p.tracks[0].stages[0].rules = rules;
    let place = "track 1, stage 1, rule 1";
    assert_eq!(
        broken(|p| set(p, rule(When::AllSetsDone, Then::GoToStage("10x1".into())))),
        at(place, What::NoSuchStage("10x1".into()))
    );
    // A stage of another track does not count.
    assert_eq!(
        broken(|p| set(p, rule(When::AllSetsDone, Then::GoToStage("3x10".into())))),
        at(place, What::NoSuchStage("3x10".into()))
    );
    assert_eq!(
        broken(|p| set(p, rule(When::AllSetsDone, Then::Scale(pct(0.0))))),
        at(place, What::ZeroShare)
    );
    assert_eq!(broken(|p| set(p, rule(When::AllSetsDone, Then::Scale(pct(90.0))))), []);
    assert_eq!(broken(|p| set(p, rule(When::AllSetsDone, Then::Subtract(kg(5.0))))), []);
    assert_eq!(
        broken(|p| set(p, rule(When::Always, Then::TakeLifted(pct(0.0))))),
        at(place, What::ZeroShare)
    );
    assert_eq!(broken(|p| set(p, rule(When::TotalRepsDone, Then::TakeLifted(pct(85.0))))), []);
    let raise = |lift: &str| Then::RaiseMax { lift: lift.into(), by: kg(5.0) };
    assert_eq!(
        broken(|p| set(p, rule(When::AllSetsDone, raise("bench")))),
        at(place, What::NoSuchLift("bench".into()))
    );
    assert_eq!(
        broken(|p| set(p, rule(When::AllSetsDone, raise("pause")))),
        at(place, What::NotAnOwnMax("pause".into()))
    );
    assert_eq!(
        broken(|p| set(p, rule(When::LastSetReps { at_least: 0 }, Then::Add(kg(5.0))))),
        at(place, GroupProblem::Reps.into())
    );
    assert_eq!(broken(|p| set(p, rule(When::LastSetReps { at_least: 1 }, Then::Add(kg(5.0))))), []);
    assert_eq!(
        broken(|p| set(p, rule(When::All(vec![]), Then::Add(kg(5.0))))),
        at(place, What::Count(Part::Conditions, 20))
    );
    let nested =
        When::All(vec![When::TopOfRange, When::All(vec![When::LastSetReps { at_least: 0 }])]);
    assert_eq!(
        broken(|p| set(p, rule(nested, Then::Add(kg(5.0))))),
        at(place, GroupProblem::Reps.into())
    );
}

#[test]
fn rules_of_a_slot_get_the_same_checks_and_need_a_track_to_change_one() {
    let rule = |then: Then| vec![Rule { when: When::AllSetsDone, then: vec![then] }];
    let on_track = |p: &mut Program, rules: Vec<Rule>| first_slot(p, 4).rules = rules;
    let no_track = |p: &mut Program, rules: Vec<Rule>| first_slot(p, 1).rules = rules;
    let (curl, pause) = (format!("{SLOT} 5, rule 1"), format!("{SLOT} 2, rule 1"));

    // On a track: the stage must be one of that track's, shares must be above 0.
    assert_eq!(broken(|p| on_track(p, rule(Then::GoToStage("only".into())))), []);
    assert_eq!(
        broken(|p| on_track(p, rule(Then::GoToStage("3x5".into())))),
        at(&curl, What::NoSuchStage("3x5".into()))
    );
    for zero in [Then::Scale(pct(0.0)), Then::TakeLifted(pct(0.0))] {
        assert_eq!(broken(|p| on_track(p, rule(zero))), at(&curl, What::ZeroShare));
    }
    assert_eq!(broken(|p| on_track(p, rule(Then::TakeLifted(pct(85.0))))), []);
    assert_eq!(
        broken(|p| on_track(p, vec![Rule { when: When::All(vec![]), then: vec![] }])),
        at(&curl, What::Count(Part::Conditions, 20))
    );
    let raise = |lift: &str| Then::RaiseMax { lift: lift.into(), by: kg(5.0) };
    assert_eq!(
        broken(|p| on_track(p, rule(raise("pause")))),
        at(&curl, What::NotAnOwnMax("pause".into()))
    );

    // Without a track there is no working weight and no stage to change; a max can be raised.
    let needs_track = [
        Then::Add(kg(1.0)),
        Then::Subtract(kg(1.0)),
        Then::Scale(pct(90.0)),
        Then::TakeLifted(pct(90.0)),
        Then::GoToStage("only".into()),
    ];
    for then in needs_track {
        assert_eq!(broken(|p| no_track(p, rule(then))), at(&pause, What::RuleWithoutTrack));
    }
    assert_eq!(broken(|p| no_track(p, rule(raise("squat")))), []);
    assert_eq!(
        broken(|p| no_track(p, rule(raise("bench")))),
        at(&pause, What::NoSuchLift("bench".into()))
    );

    // A track that is named but missing is one problem, not one per rule.
    assert_eq!(
        broken(|p| first_slot(p, 4).track = Some("nothing".into())),
        at(&format!("{SLOT} 5"), What::NoSuchTrack("nothing".into()))
    );
}

#[test]
fn a_block_review_raises_only_maxes_the_lifter_owns() {
    let review = |lift: &str| vec![MaxChange { lift: lift.into(), add: kg(5.0) }];
    assert_eq!(
        broken(|p| p.blocks[0].review = review("bench")),
        at("block 1, review 1", What::NoSuchLift("bench".into()))
    );
    assert_eq!(
        broken(|p| p.blocks[0].review = review("pause")),
        at("block 1, review 1", What::NotAnOwnMax("pause".into()))
    );
}

#[test]
fn a_slot_names_things_that_exist_and_has_sets_from_somewhere() {
    assert_eq!(
        broken(|p| first_slot(p, 2).lift = Some("bench".into())),
        at(&format!("{SLOT} 3"), What::NoSuchLift("bench".into()))
    );
    assert_eq!(
        broken(|p| first_slot(p, 2).track = Some("nowhere".into())),
        at(&format!("{SLOT} 3"), What::NoSuchTrack("nowhere".into()))
    );
    // No sets and a missing track: the missing track is the one problem.
    assert_eq!(
        broken(|p| first_slot(p, 0).track = Some("nowhere".into())),
        at(&format!("{SLOT} 1"), What::NoSuchTrack("nowhere".into()))
    );
    assert_eq!(broken(|p| first_slot(p, 0).track = None), at(&format!("{SLOT} 1"), What::NoSets));
    // A track whose stage has no sets cannot give any.
    assert_eq!(
        broken(|p| first_slot(p, 0).track = Some("rows".into())),
        at(&format!("{SLOT} 1"), What::NoSets)
    );
    assert_eq!(
        broken(|p| p.tracks[0].stages[1].groups.clear()),
        [
            (format!("{SLOT} 1"), What::NoSets),
            ("block 1, week 2, day 1, slot 1".to_string(), What::NoSets)
        ]
    );
    assert_eq!(broken(|p| first_slot(p, 5).sets.clear()), at(&format!("{SLOT} 6"), What::NoSets));

    assert_eq!(broken(|p| first_slot(p, 5).rest_seconds = Some(3600)), []);
    assert_eq!(broken(|p| first_slot(p, 5).rest_seconds = None), []);
    assert_eq!(
        broken(|p| first_slot(p, 5).rest_seconds = Some(3601)),
        at(&format!("{SLOT} 6"), What::Rest)
    );
}

#[test]
fn a_load_needs_what_it_refers_to() {
    assert_eq!(
        broken(|p| first_slot(p, 2).lift = None),
        [
            (format!("{SLOT} 3, group 1"), What::PercentWithoutLift),
            (format!("{SLOT} 3, group 2"), What::PercentWithoutLift),
        ]
    );
    // The curl slot loses its track: its two rules and its sets each miss it.
    assert_eq!(
        broken(|p| first_slot(p, 4).track = None),
        [
            (format!("{SLOT} 5, rule 1"), What::RuleWithoutTrack),
            (format!("{SLOT} 5, rule 2"), What::RuleWithoutTrack),
            (format!("{SLOT} 5, group 1"), What::WorkingWithoutTrack),
        ]
    );
    // Sets that come from a stage are checked against the slot that uses them.
    assert_eq!(broken(|p| p.tracks[0].stages[1].groups = parse("5x2 80%").unwrap()), []);
    assert_eq!(
        broken(|p| {
            p.tracks[0].stages[1].groups = parse("5x2 80%").unwrap();
            first_slot(p, 0).lift = None;
        }),
        at(&format!("{SLOT} 1, stage 2, group 1"), What::PercentWithoutLift)
    );
    let mut zero_share = parse("3x5, 2x5 50%w").unwrap();
    zero_share[1].load = fittin_plan::program::Load::OfWorking(pct(0.0));
    assert_eq!(
        broken(|p| p.tracks[0].stages[1].groups = zero_share),
        [
            (format!("{SLOT} 1, stage 2, group 2"), GroupProblem::ZeroShare.into()),
            (
                "block 1, week 2, day 1, slot 1, stage 2, group 2".to_string(),
                GroupProblem::ZeroShare.into()
            ),
        ]
    );
}

#[test]
fn a_back_off_needs_a_top_set_before_it() {
    let sets = |p: &mut Program, text: &str| first_slot(p, 1).sets = parse(text).unwrap();
    let missing =
        |group: usize| at(&format!("{SLOT} 2, group {group}"), What::BackOffWithoutTopSet);
    assert_eq!(broken(|p| sets(p, "4x3 -10%")), missing(1));
    assert_eq!(broken(|p| sets(p, "4x3 -10%, 1x1 @8")), missing(1));
    // A warm-up is not a top set, and neither is another back-off.
    assert_eq!(broken(|p| sets(p, "wu 1x5 50%, 4x3 -10%")), missing(2));
    assert_eq!(broken(|p| sets(p, "2x3 -5%, 4x3 -10%")), [missing(1), missing(2)].concat());
    assert_eq!(broken(|p| sets(p, "wu 1x5 50%, 1x1 @8, 2x3 -5%, 4x3 -10%")), []);
    // Nor a set that only follows one once that is rated.
    assert_eq!(broken(|p| sets(p, "4x3 r-10%/-12%")), missing(1));
    assert_eq!(broken(|p| sets(p, "2x3 r-10%/-12%, 4x3 -10%")), [missing(1), missing(2)].concat());
    assert_eq!(broken(|p| sets(p, "1x1 @8, 2x3 r-10%/-12%, 4x3 -10%")), []);
}

#[test]
fn a_group_that_is_wrong_on_its_own_is_reported_where_it_is() {
    let mut zero = parse("3x5").unwrap();
    zero[0].sets = fittin_plan::program::Sets::Count(0);
    assert_eq!(
        broken(|p| first_slot(p, 5).sets = zero),
        at(&format!("{SLOT} 6, group 1"), GroupProblem::Sets.into())
    );
}

#[test]
fn a_tier_is_a_short_label() {
    let tier = |tier: &str| broken(|p| first_slot(p, 5).tier = Some(tier.to_string()));
    assert_eq!(tier("Main"), []);
    assert_eq!(tier(&"主".repeat(20)), []);
    assert_eq!(tier(&"x".repeat(21)), at(&format!("{SLOT} 6"), What::LongTier));
    assert_eq!(tier(""), at(&format!("{SLOT} 6"), What::Empty));
    assert_eq!(tier(" "), at(&format!("{SLOT} 6"), What::Empty));
}

#[test]
fn the_minutes_of_a_day_are_more_than_none_and_at_most_a_day() {
    let minutes = |minutes| broken(|p| p.blocks[0].weeks[0].days[0].minutes = Some(minutes));
    assert_eq!(minutes(1), []);
    assert_eq!(minutes(1440), []);
    assert_eq!(minutes(0), at("block 1, week 1, day 1", What::Minutes));
    assert_eq!(minutes(1441), at("block 1, week 1, day 1", What::Minutes));
}

#[test]
fn a_superset_has_at_least_two_slots() {
    assert_eq!(
        broken(|p| first_slot(p, 4).superset = None),
        at("block 1, week 1, day 1", What::LonelySuperset("A".into()))
    );
    assert_eq!(
        broken(|p| first_slot(p, 4).superset = Some("B".into())),
        [
            ("block 1, week 1, day 1".to_string(), What::LonelySuperset("A".into())),
            ("block 1, week 1, day 1".to_string(), What::LonelySuperset("B".into())),
        ]
    );
    assert_eq!(broken(|p| first_slot(p, 5).superset = Some("A".into())), []);
    assert_eq!(
        broken(|p| {
            first_slot(p, 3).superset = Some(String::new());
            first_slot(p, 4).superset = Some(String::new());
        }),
        at("block 1, week 1, day 1", What::Empty)
    );
}

#[test]
fn problems_read_as_sentences_with_their_place() {
    let mut program = good();
    first_slot(&mut program, 1).sets = parse("4x3 -10%").unwrap();
    program.tracks[0].stages[0].rules[1].then = vec![Then::GoToStage("10x1".into())];
    let said: Vec<String> = check(&program).iter().map(ToString::to_string).collect();
    assert_eq!(
        said,
        [
            "track 1, stage 1, rule 2: the stage \"10x1\" does not exist in this track",
            "block 1, week 1, day 1, slot 2, group 1: a back-off needs a work set before it that is not a back-off itself",
        ]
    );
    assert_eq!(Place::default().to_string(), "program");
    let parts = [
        Part::Blocks,
        Part::Weeks,
        Part::Days,
        Part::Slots,
        Part::Groups,
        Part::Stages,
        Part::Conditions,
    ];
    assert_eq!(
        parts.map(|part| part.to_string()),
        ["blocks", "weeks", "days", "exercises", "groups of sets", "stages", "conditions"]
    );
    let text = |what: What| what.to_string();
    assert_eq!(text(What::Empty), "a name or id is empty");
    assert_eq!(text(What::Duplicate("a".into())), "the id \"a\" is used twice");
    assert_eq!(text(What::Count(Part::Days, 14)), "there must be from 1 to 14 days");
    assert_eq!(text(What::NoSuchLift("a".into())), "the lift \"a\" does not exist");
    assert_eq!(text(What::NoSuchTrack("a".into())), "the track \"a\" does not exist");
    assert_eq!(text(What::Circle), "this refers back to itself");
    assert_eq!(text(What::ZeroShare), "a share must be above 0");
    assert_eq!(
        text(What::NotAnOwnMax("a".into())),
        "the lift \"a\" takes its max from another lift, so it cannot be raised itself"
    );
    assert_eq!(text(What::PercentWithoutLift), "a percentage of a max needs a lift on the slot");
    assert_eq!(text(What::WorkingWithoutTrack), "a working weight needs a track on the slot");
    assert_eq!(text(What::NoSets), "a slot without sets needs a track whose stages all have sets");
    assert_eq!(text(What::Rest), "rest must be at most 3600 seconds");
    assert_eq!(
        text(What::LonelySuperset("A".into())),
        "a superset needs at least two slots with the label \"A\""
    );
    assert_eq!(text(GroupProblem::Sets.into()), "the number of sets must be from 1 to 99");
}

#[test]
fn text_has_translations_and_falls_back_to_the_original() {
    let mut name = Text::plain("Squat");
    assert!(!name.is_empty());
    assert!(Text::default().is_empty());
    assert_eq!(name.in_language("zh"), "Squat");
    name.translations.insert("zh".into(), "深蹲".into());
    assert_eq!(name.in_language("zh"), "深蹲");
    assert_eq!(name.in_language("en"), "Squat");
    let only_translated = Text { text: String::new(), translations: name.translations.clone() };
    assert!(!only_translated.is_empty());
    let stored = serde_json::to_string(&name).unwrap();
    assert_eq!(stored, r#"{"text":"Squat","translations":{"zh":"深蹲"}}"#);
    assert_eq!(serde_json::to_string(&Text::plain("Squat")).unwrap(), r#"{"text":"Squat"}"#);
}
