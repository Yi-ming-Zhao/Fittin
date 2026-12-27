//! The cards of the programs, the page of a whole program, and how long a day takes.

mod common;

use common::*;
use fittin_api::Core;
use fittin_api::wire::{
    Action, BlockView, Change, Condition, DayView, DoneSet, EquipmentKind, ExerciseName, GroupView,
    MaxKind, MaxView, PatternForm, PlanLoad, ProgramCard, ProgramView, Reps, Request, Response,
    Role, RuleView, SlotView, StageView, TrackStart, TrackView, WeekKind, WeekView,
};
use fittin_core::Ratio;
use fittin_plan::program::{
    AtEnd, Block, Day, Exercise, Lift, MaxSource, Program, Rule, Slot, Stage, Start, Text, Then,
    Track, Week, When,
};

fn view(core: &mut Core, id: &str) -> ProgramView {
    match core.answer(Request::Program { id: id.into() }) {
        Response::Program(view) => view,
        other => panic!("{other:?}"),
    }
}

fn card_of(core: &mut Core, id: &str) -> ProgramCard {
    programs(core).into_iter().find(|card| card.id == id).unwrap()
}

#[test]
fn a_card_says_what_a_program_is_and_whether_it_is_being_run() {
    let mut core = core();
    let cards = programs(&mut core);
    assert!(cards.iter().all(|card| card.builtin && !card.active), "{cards:?}");
    let gzclp = card_of(&mut core, GZCLP);
    assert_eq!(gzclp.day_names, ["Squat Focus", "Bench Focus", "Deadlift Focus", "Press Focus"]);
    assert_eq!(gzclp.exercises, 13);
    let shape = |card: &ProgramCard| (card.day_names.len(), card.exercises);
    let shapes: Vec<_> = cards.iter().map(shape).collect();
    // Powerbuilding, GZCLP, Jacked & Tan, TSA, the five-day split: the distinct exercise
    // ids in the files of the plans.
    assert_eq!(shapes, [(4, 15), (4, 13), (4, 20), (4, 16), (5, 24)]);

    start_run(&mut core, "r", GZCLP, None);
    let active: Vec<_> = programs(&mut core).into_iter().filter(|card| card.active).collect();
    assert_eq!(active, [ProgramCard { active: true, ..gzclp.clone() }]);
    assert_eq!(setup(&mut core, GZCLP).program, active[0]);
    assert!(!setup(&mut core, TSA).program.active);
    core.answer(Request::EndRun { run: "r".into() });
    assert_eq!(card_of(&mut core, GZCLP), gzclp);

    core.answer(Request::SetLanguage { language: "zh".into() });
    assert_eq!(
        card_of(&mut core, GZCLP).day_names,
        ["深蹲主项日", "卧推主项日", "硬拉主项日", "推举主项日"]
    );
}

#[test]
fn a_program_needs_only_the_maxes_it_takes_weights_from() {
    let mut core = core();
    let mut needed = |id| -> Vec<String> {
        let maxes = view(&mut core, id).maxes.into_iter();
        maxes.filter(|max| max.needed).map(|max| max.lift).collect()
    };
    let four = ["squat", "bench", "deadlift", "overhead_press"];
    assert_eq!(needed(GZCLP), four);
    assert_eq!(needed(POWERBUILDING), four[..3]);
    assert_eq!(needed(JACKED), four);
    assert_eq!(needed(TSA), four[..3]);
    assert_eq!(needed(SHENSHI), [""; 0]);
}

#[test]
fn a_plan_the_lifter_made_is_not_built_in() {
    let dir = TempDir::new("own-plan");
    set_clock(START);
    let path = dir.file("fittin.db");
    drop(Core::open(&path, clock).unwrap());
    let store = fittin_store::Store::open(&path).unwrap();
    let mut mine = fittin_plan::builtin::all().unwrap().remove(1);
    mine.id = "mine".into();
    mine.name = "Mine".into();
    store.save_template(&mine, false, START as i64).unwrap();
    drop(store);
    let mut core = Core::open(&path, clock).unwrap();
    let cards = programs(&mut core);
    assert_eq!(cards.len(), 6);
    assert_eq!((cards[5].id.as_str(), cards[5].builtin), ("mine", false));
    assert_eq!(view(&mut core, "mine").program, cards[5]);
}

fn group(role: Role, sets: u32, reps: Reps, load: PlanLoad) -> GroupView {
    GroupView { role, sets, until_rpe: false, reps, rpe: None, load, rated: None, drops: vec![] }
}

fn fixed(reps: u32) -> Reps {
    Reps::Fixed { reps }
}

fn rule(when: Vec<Condition>, then: Vec<Action>) -> RuleView {
    RuleView { when, then }
}

#[test]
fn a_built_in_program_is_shown_whole_without_a_run() {
    let mut core = core();
    let gzclp = view(&mut core, GZCLP);
    assert_eq!(gzclp.program, card_of(&mut core, GZCLP));
    let weeks: Vec<(usize, WeekKind)> = gzclp
        .blocks
        .iter()
        .flat_map(|block| &block.weeks)
        .map(|week| (week.days.len(), week.kind))
        .collect();
    assert_eq!(weeks.len(), 13);
    assert_eq!(weeks[0], (4, WeekKind::Normal));
    assert_eq!(weeks[12], (4, WeekKind::Test));

    // The squat takes its sets from the first stage of its track.
    let first = &gzclp.blocks[0].weeks[0].days[0];
    assert_eq!((first.name.as_str(), first.minutes), ("Squat Focus", 55));
    let working = |share| PlanLoad::OfWorking { share };
    let warm_ups = [0.6, 0.7, 0.85].map(|share| group(Role::Warmup, 1, fixed(5), working(share)));
    let mut groups = warm_ups.to_vec();
    groups.push(group(Role::Work, 2, fixed(5), working(1.0)));
    groups.push(group(Role::Work, 1, Reps::Amrap { min: 5, cap: None }, working(1.0)));
    assert_eq!(
        first.slots[0],
        SlotView {
            exercise: ExerciseName { id: "squat".into(), name: "Squat".into() },
            equipment: Some(EquipmentKind::Barbell),
            per_hand: false,
            rest_seconds: Some(180),
            note: String::new(),
            superset: None,
            tier: Some("T1".into()),
            track: Some("day1-squat".into()),
            stage: Some("3x5+".into()),
            groups: groups.clone(),
            rules: vec![],
        }
    );
    // Its track starts at 85% of the five-rep max, and moves by its rules.
    let squat = &gzclp.tracks[0];
    assert_eq!((squat.id.as_str(), squat.name.as_str()), ("day1-squat", "Squat"));
    assert_eq!(
        squat.start,
        TrackStart::OfMax { share: 0.85, lift: "Squat".into(), kind: MaxKind::FiveRepMax }
    );
    let names: Vec<&str> = squat.stages.iter().map(|stage| stage.name.as_str()).collect();
    assert_eq!(names, ["3x5+", "4x3+", "5x2+", "5RM"]);
    assert_eq!(
        squat.stages[0],
        StageView {
            id: "t1-3x5".into(),
            name: "3x5+".into(),
            groups,
            rules: vec![
                rule(vec![Condition::TotalRepsDone], vec![Action::Add { weight: kg(5.0) }]),
                rule(vec![Condition::Always], vec![Action::GoToStage { stage: "4x3+".into() }]),
            ],
        }
    );
    assert_eq!(gzclp.tracks[1].start, TrackStart::Ask);
    // The retest week writes its own sets and rules.
    let retest = &gzclp.blocks[1].weeks[0].days[0];
    assert_eq!(retest.minutes, 5);
    assert_eq!(
        (retest.slots[0].stage.clone(), &retest.slots[0].groups[..], &retest.slots[0].rules[..]),
        (
            None,
            &[group(Role::Work, 1, fixed(5), PlanLoad::Open)][..],
            &[
                rule(
                    vec![Condition::TotalRepsDone],
                    vec![
                        Action::TakeLifted { share: 0.85 },
                        Action::GoToStage { stage: "3x5+".into() }
                    ]
                ),
                rule(vec![Condition::Always], vec![Action::GoToStage { stage: "5RM".into() }]),
            ][..]
        )
    );
    // The maxes it needs, not entered: no run is of it.
    let maxes: Vec<(&str, MaxKind, Option<fittin_api::Weight>)> =
        gzclp.maxes.iter().map(|max| (max.lift.as_str(), max.kind, max.max)).collect();
    assert_eq!(maxes[0], ("squat", MaxKind::FiveRepMax, None));
    assert_eq!(maxes.len(), 4);

    // Once it is run, with the run's maxes.
    start_with(&mut core, "r", GZCLP, &[("squat", 100.0)]);
    let run = view(&mut core, GZCLP);
    assert!(run.program.active);
    assert_eq!(run.maxes[0].max, Some(kg(100.0)));
    assert_eq!(run.blocks, gzclp.blocks);
    assert!(view(&mut core, TSA).maxes.iter().all(|max| max.max.is_none()));

    for wrong in ["nope", ""] {
        let detail = refused(core.answer(Request::Program { id: wrong.into() }));
        assert!(detail.contains("no program"), "{detail}");
    }
    core.answer(Request::SetLanguage { language: "zh".into() });
    assert_eq!(view(&mut core, GZCLP).blocks[0].weeks[0].days[0].slots[0].exercise.name, "深蹲");
}

fn plan_kg_lb(value: f64) -> fittin_core::Weight {
    fittin_core::Weight::lbs(value).unwrap()
}

fn share(percent: f64) -> Ratio {
    Ratio::percent(percent).unwrap()
}

fn sets(text: &str) -> Vec<fittin_plan::program::SetGroup> {
    fittin_plan::program::sets::parse(text).unwrap()
}

fn stage(id: &str, name: &str, groups: &str, rules: Vec<Rule>) -> Stage {
    Stage {
        id: id.into(),
        name: name.into(),
        translations: Default::default(),
        groups: sets(groups),
        rules,
    }
}

fn track(id: &str, start: Start, stages: Vec<Stage>) -> Track {
    Track { id: id.into(), start, stages }
}

fn on(exercise: &str, name: &str, lift: Option<&str>, track: Option<&str>, groups: &str) -> Slot {
    Slot {
        exercise: Exercise::named(exercise, name),
        lift: lift.map(str::to_string),
        track: track.map(str::to_string),
        sets: if groups.is_empty() { vec![] } else { sets(groups) },
        rest_seconds: None,
        note: Text::default(),
        rules: vec![],
        superset: None,
        tier: None,
    }
}

fn then(when: When, then: Vec<Then>) -> Rule {
    Rule { when, then }
}

/// A program with every kind of set, load, start, condition and action.
fn everything() -> Program {
    use fittin_plan::program::MaxKind as Kind;
    let lift = |id: &str, name: &str, max| Lift { id: id.into(), name: Text::plain(name), max };
    let only = |groups: &str| vec![stage("only", "", groups, vec![])];
    let mut squat =
        on("squat", "Squat", Some("squat"), None, "wu 2x5 50%, 1x3 @8, <=3x3 @9, 3x5 -10%");
    squat.rest_seconds = Some(180);
    squat.note = Text::plain("Brace");
    let mut bench = on(
        "bench_press",
        "Bench Press",
        Some("bench"),
        None,
        "wu 1x5 50%, 1x5+ 85%, 1x5-10+ 225lb",
    );
    bench.rules = vec![then(
        When::TotalRepsDone,
        vec![Then::RaiseMax { lift: "bench".into(), by: plan_kg(2.5) }],
    )];
    let mut row = on("barbell_row", "Row", None, Some("row"), "");
    row.rest_seconds = Some(90);
    row.superset = Some("A".into());
    let mut curl = on("barbell_curl", "Curl", None, Some("curl"), "");
    curl.superset = Some("A".into());
    curl.rules = vec![then(When::TotalRepsDone, vec![Then::GoToStage("only".into())])];
    let mut plank = on("plank", "Plank", None, None, "3x30s");
    plank.rest_seconds = Some(60);
    let day = Day {
        minutes: None,
        name: Text::plain("A"),
        slots: vec![
            squat,
            on("pause_squat", "Pause Squat", Some("pause"), None, "3x5 80%"),
            bench,
            row,
            curl,
            on("pull_up", "Pull-up", None, Some("pull"), ""),
            plank,
            on("dip", "Dip", None, Some("dip"), ""),
            on("front_squat", "Front Squat", Some("pause"), Some("front"), ""),
        ],
    };
    let light = Day {
        minutes: Some(25),
        name: Text::plain("A"),
        slots: vec![on("squat", "Squat", Some("squat"), None, "3x5 70%")],
    };
    Program {
        id: "everything".into(),
        name: Text::plain("Everything"),
        description: Text::plain("All of it"),
        lifts: vec![
            lift("squat", "Squat", MaxSource::Own(Kind::OneRepMax)),
            lift(
                "pause",
                "Pause Squat",
                MaxSource::OfLift { lift: "squat".into(), share: share(90.0) },
            ),
            lift("bench", "Bench", MaxSource::Own(Kind::FiveRepMax)),
            lift("press", "Press", MaxSource::Own(Kind::TrainingMax)),
        ],
        tracks: vec![
            track(
                "row",
                Start::Weight(plan_kg(60.0)),
                vec![
                    stage(
                        "a",
                        "",
                        "3x8-12 w",
                        vec![
                            then(
                                When::All(vec![
                                    When::AllSetsDone,
                                    When::All(vec![When::RpeAtMost(
                                        fittin_core::Rpe::new(8.0).unwrap(),
                                    )]),
                                ]),
                                vec![Then::Add(plan_kg(2.5))],
                            ),
                            then(When::TopOfRange, vec![Then::Scale(share(110.0))]),
                            then(When::Always, vec![Then::GoToStage("b".into())]),
                        ],
                    ),
                    stage(
                        "b",
                        "Heavy",
                        "5x5 w",
                        vec![
                            then(When::AnySetMissed, vec![Then::Subtract(plan_kg_lb(10.0))]),
                            then(
                                When::LastSetReps { at_least: 8 },
                                vec![Then::TakeLifted(share(90.0)), Then::GoToStage("a".into())],
                            ),
                            then(When::RpeAsPlanned, vec![]),
                        ],
                    ),
                ],
            ),
            track(
                "curl",
                Start::OfTrack { track: "row".into(), share: share(50.0) },
                only("3x10 w"),
            ),
            track("pull", Start::OfMax { lift: "bench".into(), share: share(50.0) }, only("3x5 w")),
            track("dip", Start::Ask, only("3x8 w")),
            track("front", Start::Ask, only("3x5 70%")),
        ],
        blocks: vec![Block {
            name: Text::plain("Base"),
            weeks: vec![
                Week {
                    name: Text::plain("Intro"),
                    kind: fittin_plan::program::WeekKind::Normal,
                    days: vec![day],
                },
                Week {
                    name: Text::default(),
                    kind: fittin_plan::program::WeekKind::Deload,
                    days: vec![light],
                },
            ],
            review: vec![],
        }],
        at_end: AtEnd::Finish,
    }
}

fn the_view_of_everything() -> ProgramView {
    use MaxKind::{FiveRepMax, OneRepMax, TrainingMax};
    let name = |id: &str, name: &str| ExerciseName { id: id.into(), name: name.into() };
    let of_max = |share, lift: &str, kind| PlanLoad::OfMax { share, lift: lift.into(), kind };
    let working = |share| PlanLoad::OfWorking { share };
    let slot = |exercise, track: Option<&str>, stage: Option<&str>, groups| SlotView {
        exercise,
        equipment: Some(EquipmentKind::Barbell),
        per_hand: false,
        rest_seconds: None,
        note: String::new(),
        superset: None,
        tier: None,
        track: track.map(str::to_string),
        stage: stage.map(str::to_string),
        groups,
        rules: vec![],
    };
    let squat_groups = vec![
        group(Role::Warmup, 2, fixed(5), of_max(0.5, "Squat", OneRepMax)),
        GroupView { rpe: Some(8.0), ..group(Role::Work, 1, fixed(3), PlanLoad::Open) },
        GroupView {
            rpe: Some(9.0),
            until_rpe: true,
            ..group(Role::Work, 3, fixed(3), PlanLoad::Open)
        },
        group(Role::Work, 3, fixed(5), PlanLoad::OfTopSet { share: 0.9 }),
    ];
    let bench_groups = vec![
        group(Role::Warmup, 1, fixed(5), of_max(0.5, "Bench", FiveRepMax)),
        group(Role::Work, 1, Reps::Amrap { min: 5, cap: None }, of_max(0.85, "Bench", FiveRepMax)),
        group(
            Role::Work,
            1,
            Reps::Amrap { min: 5, cap: Some(10) },
            PlanLoad::Fixed { weight: lbs(225.0) },
        ),
    ];
    let row_a = vec![group(Role::Work, 3, Reps::Range { min: 8, max: 12 }, working(1.0))];
    let goes_on = vec![rule(
        vec![Condition::TotalRepsDone],
        vec![Action::GoToStage { stage: "3×10".into() }],
    )];
    let front = vec![group(Role::Work, 3, fixed(5), of_max(0.7, "Pause Squat", OneRepMax))];
    let day = DayView {
        name: "A".into(),
        // 9 squat sets with 3 minutes of rest, 3 sets of pause squats, 1 warm-up and 2
        // work sets of bench, 3 rows with 90 seconds, 3 each of curls, pull-ups, dips and
        // front squats, 3 planks with a minute. Each of the 3 warm-ups has a minute. 5,250
        // seconds less the last 2 minutes of rest are 85.5 minutes.
        minutes: 90,
        slots: vec![
            SlotView {
                rest_seconds: Some(180),
                note: "Brace".into(),
                ..slot(name("squat", "Squat"), None, None, squat_groups)
            },
            SlotView {
                // The library knows no exercise with this name.
                equipment: None,
                ..slot(
                    name("pause_squat", "Pause Squat"),
                    None,
                    None,
                    vec![group(Role::Work, 3, fixed(5), of_max(0.8, "Pause Squat", OneRepMax))],
                )
            },
            SlotView {
                rules: vec![rule(
                    vec![Condition::TotalRepsDone],
                    vec![Action::RaiseMax { lift: "Bench".into(), kind: FiveRepMax, by: kg(2.5) }],
                )],
                ..slot(name("bench_press", "Bench Press"), None, None, bench_groups)
            },
            SlotView {
                rest_seconds: Some(90),
                superset: Some("A".into()),
                ..slot(name("barbell_row", "Row"), Some("row"), Some("3×8-12"), row_a.clone())
            },
            SlotView {
                superset: Some("A".into()),
                rules: goes_on,
                ..slot(
                    name("barbell_curl", "Curl"),
                    Some("curl"),
                    Some("3×10"),
                    vec![group(Role::Work, 3, fixed(10), working(1.0))],
                )
            },
            SlotView {
                equipment: Some(EquipmentKind::Bodyweight),
                ..slot(
                    name("pull_up", "Pull-Up"),
                    Some("pull"),
                    Some("3×5"),
                    vec![group(Role::Work, 3, fixed(5), working(1.0))],
                )
            },
            SlotView {
                rest_seconds: Some(60),
                equipment: Some(EquipmentKind::Bodyweight),
                ..slot(
                    name("plank", "Plank"),
                    None,
                    None,
                    vec![group(Role::Work, 3, Reps::Seconds { seconds: 30 }, PlanLoad::Open)],
                )
            },
            SlotView {
                equipment: Some(EquipmentKind::Bodyweight),
                ..slot(
                    name("dip", "Dip"),
                    Some("dip"),
                    Some("3×8"),
                    vec![group(Role::Work, 3, fixed(8), working(1.0))],
                )
            },
            slot(name("front_squat", "Front Squat"), Some("front"), Some("3×5"), front.clone()),
        ],
    };
    let light = DayView {
        name: "A".into(),
        // What the program says, though its 3 sets would take 6 minutes.
        minutes: 25,
        slots: vec![slot(
            name("squat", "Squat"),
            None,
            None,
            vec![group(Role::Work, 3, fixed(5), of_max(0.7, "Squat", OneRepMax))],
        )],
    };
    // A stage without a name is called by its sets.
    let only = |name: &str, groups| {
        vec![StageView { id: "only".into(), name: name.into(), groups, rules: vec![] }]
    };
    let track = |id: &str, name: &str, start, stages: Vec<StageView>| TrackView {
        id: id.into(),
        name: name.into(),
        start,
        weight: None,
        stage: Some(stages[0].id.clone()),
        pattern: (id != "row").then_some(PatternForm::Stay),
        stages,
    };
    ProgramView {
        program: ProgramCard {
            id: "everything".into(),
            name: "Everything".into(),
            description: "All of it".into(),
            blocks: 1,
            weeks: 2,
            days_a_week: 1,
            ends: true,
            builtin: false,
            active: true,
            day_names: vec!["A".into()],
            exercises: 9,
        },
        blocks: vec![BlockView {
            name: "Base".into(),
            weeks: vec![
                WeekView { name: "Intro".into(), kind: WeekKind::Normal, days: vec![day] },
                WeekView { name: String::new(), kind: WeekKind::Deload, days: vec![light] },
            ],
        }],
        tracks: vec![
            TrackView {
                weight: Some(kg(60.0)),
                ..track(
                    "row",
                    "Row",
                    TrackStart::Weight { weight: kg(60.0) },
                    vec![
                        StageView {
                            id: "a".into(),
                            name: "3×8-12".into(),
                            groups: row_a,
                            rules: vec![
                                rule(
                                    vec![Condition::AllSetsDone, Condition::RpeAtMost { rpe: 8.0 }],
                                    vec![Action::Add { weight: kg(2.5) }],
                                ),
                                rule(
                                    vec![Condition::TopOfRange],
                                    vec![Action::Scale { share: 1.1 }],
                                ),
                                rule(
                                    vec![Condition::Always],
                                    vec![Action::GoToStage { stage: "Heavy".into() }],
                                ),
                            ],
                        },
                        StageView {
                            id: "b".into(),
                            name: "Heavy".into(),
                            groups: vec![group(Role::Work, 5, fixed(5), working(1.0))],
                            rules: vec![
                                rule(
                                    vec![Condition::AnySetMissed],
                                    vec![Action::Subtract { weight: lbs(10.0) }],
                                ),
                                rule(
                                    vec![Condition::LastSetReps { at_least: 8 }],
                                    vec![
                                        Action::TakeLifted { share: 0.9 },
                                        Action::GoToStage { stage: "3×8-12".into() },
                                    ],
                                ),
                                rule(vec![Condition::RpeAsPlanned], vec![]),
                            ],
                        },
                    ],
                )
            },
            TrackView {
                weight: Some(kg(30.0)),
                ..track(
                    "curl",
                    "Curl",
                    TrackStart::OfTrack { share: 0.5, track: "Row".into() },
                    only("3×10", vec![group(Role::Work, 3, fixed(10), working(1.0))]),
                )
            },
            track(
                "pull",
                "Pull-Up",
                TrackStart::OfMax { share: 0.5, lift: "Bench".into(), kind: FiveRepMax },
                only("3×5", vec![group(Role::Work, 3, fixed(5), working(1.0))]),
            ),
            track(
                "dip",
                "Dip",
                TrackStart::Ask,
                only("3×8", vec![group(Role::Work, 3, fixed(8), working(1.0))]),
            ),
            // A share of a max in a stage is of the lift of the slot on the track, not of
            // the first slot.
            track("front", "Front Squat", TrackStart::Ask, only("3×5", front)),
        ],
        maxes: vec![
            MaxView {
                lift: "squat".into(),
                name: "Squat".into(),
                kind: OneRepMax,
                max: Some(kg(150.0)),
                needed: true,
            },
            MaxView {
                lift: "bench".into(),
                name: "Bench".into(),
                kind: FiveRepMax,
                max: None,
                needed: true,
            },
            MaxView {
                lift: "press".into(),
                name: "Press".into(),
                kind: TrainingMax,
                max: None,
                // No weight is a share of it.
                needed: false,
            },
        ],
        stopped: None,
    }
}

#[test]
fn a_program_of_every_kind_is_shown_in_parts_the_app_puts_into_words() {
    let program = everything();
    assert_eq!(fittin_plan::program::check(&program), vec![]);
    let dir = TempDir::new("everything");
    let mut core = core_with(&dir, &program, &[("squat", 150.0)]);
    assert_eq!(view(&mut core, "everything"), the_view_of_everything());
    // The day of the run takes as long as the page says.
    assert_eq!(run(&mut core).days[0].minutes, 90);
    assert_eq!(day(&mut core, 0).minutes, 90);

    // A newer version of a program that is not built in is the one shown; the run goes on
    // with its own, under the new name.
    let renamed = Program { name: Text::plain("Everything, again"), ..program };
    let mut store = fittin_store::Store::open(dir.file("fittin.db")).unwrap();
    assert_eq!(store.save_program(&renamed, START as i64).unwrap(), 2);
    drop(store);
    let again = view(&mut core, "everything");
    assert_eq!(again.program.name, "Everything, again");
    assert!(again.program.active);
    assert_eq!(run(&mut core).program, "Everything, again");
    // Without a run of it, its maxes are not known.
    core.answer(Request::EndRun { run: "r".into() });
    let ended = view(&mut core, "everything");
    assert!(!ended.program.active);
    assert_eq!(ended.maxes[0].max, None);
}

#[test]
fn a_day_takes_as_long_as_its_sets_and_rests_and_follows_the_stage_of_its_tracks() {
    let gzclp = fittin_plan::builtin::all().unwrap().into_iter().find(|plan| plan.id == GZCLP);
    let mut program = fittin_plan::program::from_v1::convert(&gzclp.unwrap()).program;
    program.id = "own".into();
    for day in program.blocks.iter_mut().flat_map(|b| &mut b.weeks).flat_map(|w| &mut w.days) {
        day.minutes = None;
    }
    let dir = TempDir::new("minutes");
    let mut core = core_with(&dir, &program, &[("squat", 100.0)]);
    // Each exercise has 3 warm-ups with a minute of rest. Squat: 3 sets with 3 minutes; row
    // and pulldowns: 3 each with 2; curls: 4 with 90 seconds. 3,340 seconds less the last
    // rest are 54.2 minutes.
    let minutes: Vec<u32> = run(&mut core).days.iter().map(|card| card.minutes).collect();
    assert_eq!(minutes, [55; 4]);
    assert_eq!(day(&mut core, 0).minutes, 55);
    // A squat day with a missed set: the squat goes on to 4 x 3, one set more.
    wait(DAY);
    let started = start_workout(&mut core, "w", Some(0));
    let squat: Vec<String> = started.entries[0].sets.iter().map(|set| set.id.clone()).collect();
    let missed = Change::Record {
        set: squat[3].clone(),
        done: DoneSet { weight: Some(kg(85.0)), reps: 1, rpe: None },
    };
    send(&mut core, "w", "c", vec![missed, Change::Finish]);
    assert_eq!(run(&mut core).days[0].minutes, 60);
    assert_eq!(day(&mut core, 0).minutes, 60);
    // The page shows the start of a run.
    assert_eq!(view(&mut core, "own").blocks[0].weeks[0].days[0].minutes, 55);
}

#[test]
fn a_day_takes_the_minutes_its_program_says() {
    let mut core = core();
    start_with(&mut core, "r", GZCLP, &[("squat", 100.0)]);
    let minutes: Vec<u32> = run(&mut core).days.iter().map(|card| card.minutes).collect();
    assert_eq!(minutes, [55, 50, 55, 45]);
    assert_eq!(day(&mut core, 1).minutes, 50);
}

#[test]
fn the_tier_of_an_exercise_is_shown_wherever_the_exercise_is() {
    let mut core = core();
    start_with(&mut core, "r", GZCLP, &[("squat", 100.0)]);
    let expected = ["T1", "T2", "T2", "T3"].map(|tier| Some(tier.to_string()));
    let slots = &view(&mut core, GZCLP).blocks[0].weeks[0].days[0].slots;
    assert_eq!(slots.iter().map(|slot| slot.tier.clone()).collect::<Vec<_>>(), expected);
    let planned = day(&mut core, 0).slots;
    assert_eq!(planned.iter().map(|slot| slot.tier.clone()).collect::<Vec<_>>(), expected);
    let started = start_workout(&mut core, "w", Some(0));
    assert_eq!(started.entries.iter().map(|e| e.tier.clone()).collect::<Vec<_>>(), expected);
}

#[test]
fn the_last_stage_of_a_gzclp_accessory_has_a_name_of_its_own_in_both_languages() {
    let mut core = core();
    let names = |core: &mut Core| -> Vec<String> {
        let tracks = view(core, GZCLP).tracks;
        let mut restarts = tracks.iter().filter(|track| track.stages.len() == 4);
        let track = restarts.next_back().unwrap();
        track.stages.iter().map(|stage| stage.name.clone()).collect()
    };
    assert_eq!(names(&mut core), ["3x10", "3x8", "3x6", "3x10 (restart)"]);
    core.answer(Request::SetLanguage { language: "zh".into() });
    assert_eq!(names(&mut core), ["3x10", "3x8", "3x6", "3x10（重新开始）"]);
}
