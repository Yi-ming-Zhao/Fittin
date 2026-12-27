//! `program::from_v1`: the built-in 1.x plans as 2.0 programs.
//!
//! Each converted program is written out as an outline and compared with the one stored in
//! `tests/snapshots/from_v1/`, so every change in the conversion shows up in review as a
//! changed line of a training plan. To update the outlines:
//!
//! ```sh
//! FITTIN_WRITE_SNAPSHOTS=1 cargo test -p fittin-plan --test from_v1
//! ```

use std::fmt::Write as _;
use std::path::PathBuf;

use fittin_core::{Kind, Ratio};
use serde_json::{Value, json};

use fittin_plan::program::from_v1::{Converted, convert};
use fittin_plan::program::sets::print;
use fittin_plan::program::{
    AtEnd, Exercise, MaxKind, MaxSource, Program, Rule, Slot, Start, Then, Week, WeekKind, When,
    check,
};
use fittin_plan::{DropSegment, PlanTemplate, builtin, decode};

fn when(when: &When) -> String {
    match when {
        When::AllSetsDone => "all sets done".into(),
        When::AnySetMissed => "a set missed".into(),
        When::TopOfRange => "top of the range".into(),
        When::LastSetReps { at_least } => format!("last set {at_least}+ reps"),
        When::RpeAtMost(rpe) => format!("RPE at most {rpe}"),
        When::RpeAsPlanned => "no set harder than planned".into(),
        When::TotalRepsDone => "total reps done".into(),
        When::Always => "otherwise".into(),
        When::All(parts) => parts.iter().map(self::when).collect::<Vec<_>>().join(" and "),
    }
}

fn then(then: &Then) -> String {
    match then {
        Then::Add(by) => format!("+{by}"),
        Then::Subtract(by) => format!("-{by}"),
        Then::Scale(share) => format!("x{share}"),
        Then::TakeLifted(share) => format!("take {share} of what was lifted"),
        Then::GoToStage(stage) => format!("go to {stage}"),
        Then::RaiseMax { lift, by } => format!("propose {lift} max +{by}"),
    }
}

fn rules(rules: &[Rule]) -> String {
    let one = |rule: &Rule| {
        let then = match rule.then.is_empty() {
            true => "nothing".to_string(),
            false => rule.then.iter().map(then).collect::<Vec<_>>().join(", "),
        };
        format!("{}: {then}", when(&rule.when))
    };
    rules.iter().map(one).collect::<Vec<_>>().join("; ")
}

fn slot(slot: &Slot) -> String {
    let name = &slot.exercise.name;
    let (en, zh) = (name.in_language("en"), name.in_language("zh"));
    let mut line = format!("{} \"{en}\" / {zh}", slot.exercise.id);
    if let Some(equipment) = slot.exercise.equipment {
        write!(line, " ({equipment:?})").unwrap();
    }
    if let Some(tier) = &slot.tier {
        write!(line, " {tier}").unwrap();
    }
    if let Some(lift) = &slot.lift {
        write!(line, " lift={lift}").unwrap();
    }
    if let Some(track) = &slot.track {
        write!(line, " track={track}").unwrap();
    }
    if let Some(rest) = slot.rest_seconds {
        write!(line, " rest={rest}s").unwrap();
    }
    if !slot.sets.is_empty() {
        write!(line, " | {}", print(&slot.sets)).unwrap();
    }
    if !slot.rules.is_empty() {
        write!(line, " | {}", rules(&slot.rules)).unwrap();
    }
    if !slot.note.is_empty() {
        write!(line, " | note: {} ({} translations)", slot.note.text, slot.note.translations.len())
            .unwrap();
    }
    line
}

fn week(week: &Week) -> String {
    let mut out = String::new();
    for (index, day) in week.days.iter().enumerate() {
        write!(out, "    day {} \"{}\"", index + 1, day.name.text).unwrap();
        if let Some(minutes) = day.minutes {
            write!(out, ", {minutes} minutes").unwrap();
        }
        writeln!(out).unwrap();
        for slot in &day.slots {
            writeln!(out, "      {}", self::slot(slot)).unwrap();
        }
    }
    out
}

/// The whole program as text a lifter could check against the plan's source.
fn outline(converted: &Converted) -> String {
    let program = &converted.program;
    let mut out = String::new();
    let end = match program.at_end {
        AtEnd::Finish => "finishes",
        AtEnd::Repeat => "repeats",
    };
    writeln!(out, "{} \"{}\", {end} after the last week", program.id, program.name.text).unwrap();
    writeln!(
        out,
        "name in {} languages, description in {}",
        program.name.translations.len(),
        program.description.translations.len()
    )
    .unwrap();
    writeln!(out, "\nlifts").unwrap();
    for lift in &program.lifts {
        let max = match &lift.max {
            MaxSource::Own(MaxKind::TrainingMax) => "training max".to_string(),
            MaxSource::Own(MaxKind::OneRepMax) => "one-rep max".to_string(),
            MaxSource::Own(MaxKind::FiveRepMax) => "five-rep max".to_string(),
            MaxSource::OfLift { lift, share } => format!("{share} of {lift}"),
        };
        let (en, zh) = (lift.name.in_language("en"), lift.name.in_language("zh"));
        writeln!(out, "  {}: {max}, named {en} / {zh}", lift.id).unwrap();
    }
    writeln!(out, "\ntracks").unwrap();
    for track in &program.tracks {
        let start = match &track.start {
            Start::Ask => "the weight the lifter enters".to_string(),
            Start::Weight(weight) => weight.to_string(),
            Start::OfMax { lift, share } => format!("{share} of {lift}"),
            Start::OfTrack { track, share } => format!("{share} of track {track}"),
        };
        writeln!(out, "  {}: starts at {start}", track.id).unwrap();
        for stage in &track.stages {
            let mut line = format!("    {}", stage.id);
            let (en, zh) = (stage.title("en"), stage.title("zh"));
            if en != stage.id {
                write!(line, " \"{en}\"").unwrap();
            }
            if zh != en {
                write!(line, " / {zh}").unwrap();
            }
            if !stage.groups.is_empty() {
                write!(line, " | {}", print(&stage.groups)).unwrap();
            }
            if !stage.rules.is_empty() {
                write!(line, " | {}", rules(&stage.rules)).unwrap();
            }
            writeln!(out, "{line}").unwrap();
        }
    }
    for (b, block) in program.blocks.iter().enumerate() {
        writeln!(out, "\nblock {} \"{}\", {} weeks", b + 1, block.name.text, block.weeks.len())
            .unwrap();
        let mut seen: Vec<(usize, String)> = Vec::new();
        for (w, this) in block.weeks.iter().enumerate() {
            let text = week(this);
            match seen.iter().find(|(_, other)| *other == text) {
                Some((same, _)) => {
                    writeln!(out, "  week {} ({:?}): same as week {}", w + 1, this.kind, same + 1)
                        .unwrap();
                }
                None => {
                    write!(out, "  week {} ({:?})\n{text}", w + 1, this.kind).unwrap();
                    seen.push((w, text));
                }
            }
        }
    }
    writeln!(out, "\nnotes").unwrap();
    for note in &converted.notes {
        writeln!(out, "  {}: {}", note.at, note.what).unwrap();
    }
    out
}

fn snapshot(id: &str) -> PathBuf {
    PathBuf::from(env!("CARGO_MANIFEST_DIR"))
        .join("tests/snapshots/from_v1")
        .join(format!("{id}.txt"))
}

/// Compares the outline of a converted plan with the stored one.
fn matches_snapshot(name: &str, converted: &Converted) {
    let outline = outline(converted);
    let path = snapshot(name);
    if std::env::var_os("FITTIN_WRITE_SNAPSHOTS").is_some() {
        std::fs::write(&path, &outline).unwrap();
    }
    // A checkout on Windows may have turned the line ends into "\r\n".
    let stored = std::fs::read_to_string(&path).unwrap_or_default().replace("\r\n", "\n");
    assert!(
        stored == outline,
        "{} is out of date; run: FITTIN_WRITE_SNAPSHOTS=1 cargo test -p fittin-plan --test from_v1\n{outline}",
        path.display()
    );
}

#[test]
fn every_built_in_plan_converts_to_a_program_without_problems() {
    let templates = builtin::all().unwrap();
    assert_eq!(templates.len(), 5);
    for template in &templates {
        let converted = convert(template);
        let problems = check(&converted.program);
        assert!(problems.is_empty(), "{}: {problems:?}", template.id);

        // It can be stored and read back.
        let json = serde_json::to_string(&converted.program).unwrap();
        assert_eq!(serde_json::from_str::<Program>(&json).unwrap(), converted.program);

        matches_snapshot(&template.id, &converted);
    }
}

#[test]
fn every_exercise_of_a_built_in_program_has_a_name_in_english_and_in_chinese() {
    // Exercises that have the same name in both languages, such as a brand: none so far.
    const SAME: [&str; 0] = [];
    let chinese = |text: &str| text.chars().any(|c| ('\u{4e00}'..='\u{9fff}').contains(&c));
    for template in builtin::all().unwrap() {
        let program = convert(&template).program;
        let days = program.blocks.iter().flat_map(|b| &b.weeks).flat_map(|week| &week.days);
        let slots = days.flat_map(|day| &day.slots).map(|slot| &slot.exercise.name);
        for name in slots.chain(program.lifts.iter().map(|lift| &lift.name)) {
            if !SAME.contains(&name.text.as_str()) {
                let (en, zh) = (name.in_language("en"), name.in_language("zh"));
                assert!(!chinese(en) && chinese(zh), "{}: {en} / {zh}", template.id);
            }
        }
    }
}

#[test]
fn a_name_the_lifter_wrote_or_translated_stays() {
    let named = |name: &str, localized: Value| {
        let sets = json!([stage("s", json!({}), sets(1, 5, 1.0), json!([]))]);
        // The id is that of an exercise that has a name in both languages.
        let mut exercise = exercise("bench_press", json!({ "localizedName": localized }), sets);
        exercise["name"] = json!(name);
        let days = json!([workout("a", json!([exercise]))]);
        let program = convert(&plan("names", json!({}), days)).program;
        let name = program.blocks[0].weeks[0].days[0].slots[0].exercise.name.clone();
        (name.in_language("en").to_string(), name.in_language("zh").to_string())
    };
    let pair = |en: &str, zh: &str| (en.to_string(), zh.to_string());
    assert_eq!(named("Bench", json!({})), pair("Bench", "卧推"));
    assert_eq!(named("腿屈伸", json!({})), pair("Leg Extension", "腿屈伸"));
    assert_eq!(named("腿屈伸", json!({ "en": "腿屈伸", "zh": "腿屈伸" })).0, "Leg Extension");
    assert_eq!(named("Bench", json!({ "zh": "我的卧推" })), pair("Bench", "我的卧推"));
    assert_eq!(named("My bench", json!({})), pair("My bench", "My bench"));
}

#[test]
fn the_equipment_is_kept_when_the_plan_says_what_it_is() {
    let equipment = |id: &str, written: &str| {
        let sets = json!([stage("s", json!({}), sets(1, 5, 1.0), json!([]))]);
        let days = json!([workout("a", json!([exercise(id, json!({}), sets)]))]);
        let mut template = plan("equipment", json!({}), days);
        let exercise = &mut template.phases[0].workouts[0].exercises[0];
        exercise.equipment_type = fittin_plan::EquipmentType::from_wire(written);
        convert(&template).program.blocks[0].weeks[0].days[0].slots[0].exercise.equipment
    };
    assert_eq!(equipment("curl", "barbell"), Some(Kind::Barbell));
    assert_eq!(equipment("curl", "dumbbell"), Some(Kind::Dumbbell));
    assert_eq!(equipment("curl", "machine"), Some(Kind::Machine));
    assert_eq!(equipment("curl", "cable"), Some(Kind::Cable));
    assert_eq!(equipment("curl", "bodyweight"), Some(Kind::Bodyweight));
    assert_eq!(equipment("curl", "general"), None);
    assert_eq!(equipment("curl", "chain"), None);
    // Marked as a barbell lift by 1.x for the word "squat".
    assert_eq!(equipment("leg_press_or_hack_squat", "barbell"), None);
    assert_eq!(equipment("leg_press", "machine"), Some(Kind::Machine));
}

#[test]
fn tiers_are_kept_when_they_tell_the_exercises_apart() {
    let tiers = |second: &str| -> Vec<Option<String>> {
        let one = |id: &str, tier: &str| {
            let sets = json!([stage("s", json!({}), sets(1, 5, 1.0), json!([]))]);
            exercise(id, json!({ "tier": tier }), sets)
        };
        let days = json!([workout("a", json!([one("x", "T2"), one("y", second)]))]);
        let program = convert(&plan("tiers", json!({}), days)).program;
        program.blocks[0].weeks[0].days[0].slots.iter().map(|slot| slot.tier.clone()).collect()
    };
    assert_eq!(tiers("T1"), [Some("T2".to_string()), Some("T1".to_string())]);
    assert_eq!(tiers("T2"), [None, None]);
}

#[test]
fn the_minutes_of_a_day_are_kept_when_they_can_be_true() {
    let minutes = |minutes: i64| {
        let sets = json!([stage("s", json!({}), sets(1, 5, 1.0), json!([]))]);
        let mut workout = workout("a", json!([exercise("x", json!({}), sets)]));
        workout["estimatedDurationMinutes"] = json!(minutes);
        convert(&plan("minutes", json!({}), json!([workout]))).program.blocks[0].weeks[0].days[0]
            .minutes
    };
    assert_eq!([1, 50, 1440].map(minutes), [Some(1), Some(50), Some(1440)]);
    assert_eq!([-5, 0, 1441, i64::MAX].map(minutes), [None; 4]);
}

// Plans a lifter wrote in 1.x can hold anything the editor or a file import let through.
// The plans below have one of each odd thing; their outlines are stored like the others.

fn plan(id: &str, fields: Value, workouts: Value) -> PlanTemplate {
    let mut value = json!({ "id": id, "name": id, "description": "",
        "phases": [{ "id": "p", "name": "P", "workouts": workouts }] });
    value.as_object_mut().unwrap().extend(fields.as_object().unwrap().clone());
    decode(&value.to_string()).expect("the test plan decodes")
}

fn workout(id: &str, exercises: Value) -> Value {
    json!({ "id": id, "name": id, "exercises": exercises })
}

fn exercise(id: &str, fields: Value, stages: Value) -> Value {
    let mut value = json!({ "id": id, "exerciseId": id, "name": id, "stages": stages });
    value.as_object_mut().unwrap().extend(fields.as_object().unwrap().clone());
    value
}

fn stage(id: &str, fields: Value, sets: Value, rules: Value) -> Value {
    let mut value = json!({ "id": id, "name": id, "sets": sets, "rules": rules });
    value.as_object_mut().unwrap().extend(fields.as_object().unwrap().clone());
    value
}

fn sets(count: usize, reps: i64, intensity: f64) -> Value {
    Value::Array(vec![json!({ "targetReps": reps, "intensity": intensity }); count])
}

fn at_rpe(count: usize, reps: i64, intensity: f64, rpe: f64) -> Value {
    let set = json!({ "targetReps": reps, "intensity": intensity, "targetRpe": rpe });
    Value::Array(vec![set; count])
}

fn rule(condition: &str, actions: Value) -> Value {
    json!({ "condition": condition, "actions": actions })
}

fn add(amount: f64) -> Value {
    json!({ "type": "ADD_WEIGHT", "amount": amount })
}

fn times(multiplier: f64) -> Value {
    json!({ "type": "MULTIPLY_WEIGHT", "multiplier": multiplier })
}

fn jump(stage: &str) -> Value {
    json!({ "type": "JUMP_TO_STAGE", "targetStageId": stage })
}

/// A program made from a lifter's own plan may name things the check does not accept
/// only if the plan itself was broken; these are not.
fn converts_cleanly(name: &str, template: &PlanTemplate) -> Converted {
    let converted = convert(template);
    let problems = check(&converted.program);
    assert!(problems.is_empty(), "{name}: {problems:?}");
    matches_snapshot(name, &converted);
    converted
}

#[test]
fn a_ladder_plan_keeps_its_rules_units_and_stages() {
    let none = json!({});
    let template = plan(
        "custom-ladder",
        json!({ "requiredTrainingMaxKeys": ["squat"] }),
        json!([
            workout(
                "a",
                json!([
                    // Pounds, a start weight, both kinds of rule, and a wave down on failure.
                    exercise(
                        "press",
                        json!({ "loadUnit": "lbs", "initialBaseWeight": 225.0,
                "restSeconds": 99999 }),
                        json!([
                            stage(
                                "s1",
                                none.clone(),
                                sets(3, 5, 1.0),
                                json!([
                                    rule("on_success", json!([add(5.0), { "type": "STAY_STAGE" }])),
                                    rule("on_failure", json!([times(0.9), jump("s2")])),
                                ])
                            ),
                            // Only a failure rule; a stage that is not there; things nobody knows.
                            stage(
                                "s2",
                                none.clone(),
                                sets(3, 3, 1.0),
                                json!([
                                    rule(
                                        "on_failure",
                                        json!([add(-10.0), jump("s1"), jump("s9"),
                        { "type": "DANCE" }])
                                    ),
                                    rule("when the moon is full", json!([add(1.0)])),
                                ])
                            ),
                        ])
                    ),
                    exercise(
                        "dips",
                        json!({ "loadUnit": "bodyweight" }),
                        json!([stage("s1", none.clone(), sets(3, 12, 1.0), json!([])),])
                    ),
                    exercise("nothing", none.clone(), json!([])),
                    // No rules at all, and every number that cannot be kept.
                    exercise(
                        "odd",
                        json!({ "restSeconds": -5 }),
                        json!([stage(
                            "s1",
                            none.clone(),
                            json!([
                                { "targetReps": 0, "intensity": 0.5, "kind": "warmup" },
                                { "targetReps": 5000, "intensity": 20.0 },
                                { "targetReps": 8, "intensity": 1.0, "targetRpe": 7.3 },
                                { "targetReps": 8, "intensity": 1.0, "isAmrap": true,
                                  "dropTargets": [{ "id": "d1", "kg": 20.0, "reps": 8 }] },
                            ]),
                            json!([])
                        ),])
                    ),
                    exercise(
                        "too-heavy",
                        json!({ "initialBaseWeight": 1e9 }),
                        json!([stage(
                            "s1",
                            none.clone(),
                            sets(1, 5, 1.0),
                            json!([rule("on_success", json!([add(1e9)]))])
                        ),])
                    ),
                    // A stage where the lifter enters the weight, as in a GZCLP restart.
                    exercise(
                        "row",
                        none.clone(),
                        json!([
                            stage(
                                "work",
                                none.clone(),
                                sets(3, 10, 1.0),
                                json!([
                                    rule("${failed_sets} == 0", json!([add(2.5)])),
                                    rule(
                                        "${failed_sets} > 0",
                                        json!([times(0.0), jump("restart")])
                                    ),
                                ])
                            ),
                            stage(
                                "restart",
                                json!({ "engineConfig": { "requiresEnteredLoad": true } }),
                                sets(3, 10, 1.0),
                                json!([
                                    rule("on_success", json!([times(0.85), jump("work")])),
                                    rule("on_failure", json!([times(0.0), jump("restart")])),
                                ])
                            ),
                        ])
                    ),
                    // The three ways a stage is judged.
                    exercise(
                        "curl",
                        none.clone(),
                        json!([
                            stage(
                                "total",
                                json!({ "engineConfig": { "completionMetric": "totalWorkReps" } }),
                                sets(3, 12, 1.0),
                                json!([rule("on_success", json!([add(1.0), jump("last")]))])
                            ),
                            stage(
                                "last",
                                json!({ "engineConfig":
                    { "completionMetric": "lastWorkReps", "lastWorkReps": 15 } }),
                                sets(3, 12, 1.0),
                                json!([rule("on_success", json!([add(1.0), jump("unjudged")]))])
                            ),
                            stage(
                                "unjudged",
                                json!({ "engineConfig": { "completionMetric": "lastWorkReps" } }),
                                sets(3, 12, 1.0),
                                json!([rule("on_success", json!([add(1.0)]))])
                            ),
                            stage(
                                "zero",
                                json!({ "engineConfig":
                    { "completionMetric": "lastWorkReps", "lastWorkReps": 0 } }),
                                at_rpe(3, 5, 0.0, 8.0),
                                json!([rule("on_failure", json!([times(20.0)]))])
                            ),
                        ])
                    ),
                    // Starts from a share of a max; a share that is no share starts by asking.
                    exercise(
                        "front",
                        json!({ "trainingMaxLift": "squat", "trainingMaxMultiplier": 0.5 }),
                        json!([stage("s1", none.clone(), sets(3, 5, 1.0), json!([]))])
                    ),
                    exercise(
                        "heavy",
                        json!({ "trainingMaxLift": "squat", "trainingMaxMultiplier": 20.0,
                "loadUnit": "cable_stack" }),
                        json!([stage("s1", none.clone(), sets(3, 5, 1.0), json!([]))])
                    ),
                ])
            ),
            // The same slot id again: 1.x kept one state for both, and used the first.
            workout(
                "b",
                json!([
                    exercise(
                        "press",
                        none.clone(),
                        json!([stage("other", none.clone(), sets(5, 5, 1.0), json!([]))])
                    ),
                    // Rules that add nothing, take everything away, or multiply by too much.
                    exercise(
                        "more",
                        none.clone(),
                        json!([
                            stage(
                                "s1",
                                none.clone(),
                                sets(3, 5, 1.0),
                                json!([
                                    rule("on_success", json!([add(0.0)])),
                                    rule("on_failure", json!([times(0.0)])),
                                ])
                            ),
                            stage(
                                "s2",
                                none.clone(),
                                sets(3, 5, 1.0),
                                json!([rule("on_failure", json!([times(20.0), jump("s1")])),])
                            ),
                            stage(
                                "s3",
                                json!({ "engineConfig": { "requiresEnteredLoad": true } }),
                                sets(1, 5, 1.0),
                                json!([rule(
                                    "on_success",
                                    json!([times(0.85), times(0.9), add(-2.5), jump("s1")])
                                ),])
                            ),
                        ])
                    ),
                ])
            )
        ]),
    );
    let converted = converts_cleanly("custom-ladder", &template);
    assert_eq!(converted.program.at_end, AtEnd::Repeat);
    assert_eq!(converted.program.blocks.len(), 1);
}

#[test]
fn a_retest_week_needs_a_cycle_length_and_keeps_days_without_a_test() {
    let none = json!({});
    let workouts = || {
        json!([
            // A workout without exercises is no day: the days after it move up.
            workout("rest", json!([])),
            workout(
                "a",
                json!([
                    exercise(
                        "squat",
                        none.clone(),
                        json!([
                            stage("work", none.clone(), sets(3, 5, 1.0), json!([])),
                            stage(
                                "test",
                                none.clone(),
                                sets(1, 5, 1.0),
                                json!([
                                    rule("on_success", json!([times(0.85), jump("work")])),
                                    rule("on_failure", json!([jump("work")])),
                                ])
                            ),
                        ])
                    ),
                    exercise(
                        "curl",
                        none.clone(),
                        json!([stage("work", none.clone(), sets(3, 12, 1.0), json!([])),])
                    ),
                ])
            ),
            workout(
                "b",
                json!([exercise(
                    "row",
                    none.clone(),
                    json!([stage("work", none.clone(), sets(3, 8, 1.0), json!([])),])
                )])
            ),
        ])
    };
    let with = |weeks: i64| {
        plan(
            &format!("custom-retest-{weeks}"),
            json!({ "engineConfig": { "retestWeekStage": "test", "cycleLengthWeeks": weeks } }),
            workouts(),
        )
    };
    let converted = converts_cleanly("custom-retest", &with(2));
    let blocks = &converted.program.blocks;
    assert_eq!(blocks.len(), 2);
    assert_eq!(blocks[0].weeks.len(), 2);
    assert_eq!(blocks[1].weeks[0].kind, WeekKind::Test);

    // The longest cycle 1.x could hold is two years.
    assert_eq!(convert(&with(104)).program.blocks[0].weeks.len(), 104);
    assert_eq!(convert(&with(1)).program.blocks.len(), 2);
    for weeks in [0, -3, 105] {
        let blocks = convert(&with(weeks)).program.blocks;
        assert_eq!(blocks.len(), 1, "{weeks}");
        assert_eq!(blocks[0].weeks.len(), 1);
    }
    // Without the stage's name there is no retest either.
    let no_stage = plan("x", json!({ "engineConfig": { "cycleLengthWeeks": 2 } }), workouts());
    assert_eq!(convert(&no_stage).program.blocks.len(), 1);
}

#[test]
fn a_periodized_plan_becomes_weeks_of_shares_of_a_max() {
    let none = json!({});
    let week = |id: &str, percent: f64, sets: Value, rules: Value| {
        stage(id, json!({ "basePercent": percent }), sets, rules)
    };
    let raise = || json!([rule("on_success", json!([add(2.5)]))]);
    let template = plan(
        "custom-periodized",
        json!({ "engineFamily": "periodized_tm" }),
        json!([
            workout(
                "a",
                json!([
                    // The lift itself: its rule raises the shared max.
                    exercise(
                        "squat",
                        json!({ "trainingMaxLift": "squat" }),
                        json!([
                            week("w1", 0.9, sets(3, 5, 0.8), raise()),
                            week(
                                "w2",
                                1.0,
                                at_rpe(1, 3, 1.0, 8.0),
                                json!([
                                    rule("on_success", json!([add(-2.5), times(1.1), jump("w1")])),
                                    rule("on_failure", json!([add(-5.0)])),
                                ])
                            ),
                            // The chart and the week's percentage together; a fixed base ignores the chart.
                            week("w3", 0.9, at_rpe(2, 5, 0.0, 8.0), json!([])),
                            stage(
                                "w4",
                                json!({ "basePercent": 0.9, "engineConfig": { "loadSource": "fixedBase" } }),
                                at_rpe(2, 5, 1.0, 8.0),
                                json!([])
                            ),
                        ])
                    ),
                    // A variation with a rule of its own, and a lift at a share with one.
                    exercise(
                        "pause_squat",
                        json!({ "trainingMaxLift": "squat" }),
                        json!([week("w1", 0.9, sets(3, 5, 0.7), raise()),])
                    ),
                    exercise(
                        "leg-press",
                        json!({ "trainingMaxLift": "squat", "trainingMaxMultiplier": 1.5 }),
                        json!([week("w1", 1.0, at_rpe(3, 10, 1.0, 8.0), raise())])
                    ),
                    // Shares of a main lift without rules stay tied to it.
                    exercise(
                        "front_squat",
                        json!({ "trainingMaxLift": "squat", "trainingMaxMultiplier": 0.8 }),
                        json!([week("w1", 1.0, sets(3, 5, 0.7), json!([]))])
                    ),
                    exercise(
                        "lunge",
                        json!({ "trainingMaxLift": "squat", "trainingMaxMultiplier": 0.4 }),
                        json!([week(
                            "w1",
                            1.0,
                            sets(3, 5, 0.7),
                            json!([rule("on_failure", json!([add(-5.0)]))])
                        )])
                    ),
                    exercise(
                        "sled",
                        json!({ "trainingMaxLift": "squat", "trainingMaxMultiplier": 50.0 }),
                        json!([week("w1", 1.0, sets(3, 5, 0.7), raise())])
                    ),
                ])
            ),
            // A workout without exercises is no day.
            workout("rest", json!([exercise("nothing", none.clone(), json!([]))])),
            workout(
                "b",
                json!([
                    // No main lift: the chart needs an estimated max; a rule raises it.
                    exercise(
                        "row",
                        json!({ "loadUnit": "lbs" }),
                        json!([
                            week("w1", 0.5, at_rpe(3, 8, 1.0, 7.5), raise()),
                            week(
                                "w2",
                                0.5,
                                sets(3, 8, 0.9),
                                json!([rule("on_success", json!([times(1.1)]))])
                            ),
                        ])
                    ),
                    // No chart either: a working weight, moved by the week's rules.
                    exercise(
                        "curl",
                        json!({ "initialBaseWeight": 20.0 }),
                        json!([
                            week(
                                "w1",
                                0.5,
                                sets(3, 12, 1.0),
                                json!([rule(
                                    "on_success",
                                    json!([add(1.0), times(1.05), times(0.0), jump("w2")])
                                ),])
                            ),
                            week(
                                "w2",
                                0.5,
                                sets(2, 12, 0.9),
                                json!([rule("on_failure", json!([add(-1.0)]))])
                            ),
                        ])
                    ),
                    exercise(
                        "raise",
                        json!({ "loadUnit": "cable_stack" }),
                        json!([week("w1", 1.0, sets(3, 15, 1.0), json!([])),])
                    ),
                    exercise(
                        "plank",
                        json!({ "loadUnit": "bodyweight" }),
                        json!([week("w1", 1.0, at_rpe(3, 60, 1.0, 8.0), json!([])),])
                    ),
                    exercise("nothing", none.clone(), json!([])),
                ])
            ),
            // Slot ids that are already taken, by another slot or by a main lift.
            workout(
                "c",
                json!([
                    // A rule that adds nothing leaves a variation with the main lift.
                    exercise(
                        "pause-zero",
                        json!({ "exerciseId": "pause_squat", "trainingMaxLift": "squat" }),
                        json!([week(
                            "w1",
                            1.0,
                            sets(1, 5, 0.6),
                            json!([rule("on_success", json!([add(0.0)]))])
                        )])
                    ),
                    exercise(
                        "row",
                        none.clone(),
                        json!([week("w1", 1.0, at_rpe(2, 6, 1.0, 8.0), json!([]))])
                    ),
                    exercise(
                        "curl",
                        none.clone(),
                        json!([week("w1", 1.0, sets(1, 20, 0.5), json!([]))])
                    ),
                    exercise(
                        "front_squat",
                        json!({ "trainingMaxLift": "squat", "trainingMaxMultiplier": 0.6 }),
                        json!([week("w1", 1.0, sets(2, 5, 0.6), json!([]))])
                    ),
                    exercise(
                        "squat",
                        json!({ "trainingMaxLift": "squat", "trainingMaxMultiplier": 0.5 }),
                        json!([week("w1", 1.0, sets(2, 5, 0.5), raise())])
                    ),
                ])
            )
        ]),
    );
    let converted = converts_cleanly("custom-periodized", &template);
    assert_eq!(converted.program.at_end, AtEnd::Finish);
}

#[test]
fn an_exercise_called_like_the_lift_it_follows_has_a_max_beside_it() {
    let light = exercise(
        "squat",
        json!({ "trainingMaxLift": "squat", "trainingMaxMultiplier": 0.8 }),
        json!([stage("w1", json!({ "basePercent": 1.0 }), sets(3, 5, 0.7), json!([]))]),
    );
    let days = json!([workout("a", json!([light]))]);
    let program = convert(&plan("light", json!({ "engineFamily": "periodized_tm" }), days)).program;
    assert_eq!(check(&program), []);
    let lifts: Vec<_> = program.lifts.iter().map(|lift| (lift.id.as_str(), &lift.max)).collect();
    let share = Ratio::percent(80.0).unwrap();
    assert_eq!(
        lifts,
        [
            ("squat", &MaxSource::Own(MaxKind::TrainingMax)),
            ("squat-2", &MaxSource::OfLift { lift: "squat".into(), share }),
        ]
    );
    let slot = &program.blocks[0].weeks[0].days[0].slots[0];
    assert_eq!(slot.lift.as_deref(), Some("squat-2"));
}

#[test]
fn an_exercise_is_known_by_its_name_and_its_translations() {
    let mut squat = Exercise::named("squat", "Squat");
    assert_eq!(squat.names().collect::<Vec<_>>(), ["Squat"]);
    squat.name.translations.insert("zh".into(), "深蹲".into());
    assert_eq!(squat.names().collect::<Vec<_>>(), ["Squat", "深蹲"]);
}

#[test]
fn a_drop_set_of_1_7_keeps_its_drops() {
    use fittin_plan::program::sets::print;
    let mut template = builtin::all().unwrap().remove(0);
    let before = print(&convert(&template).program.tracks[0].stages[0].groups);
    let sets = &mut template.phases[0].workouts[0].exercises[0].stages[0].sets;
    let last = sets.len() - 1;
    let drop = |id: &str, kg: f64, reps: i64| DropSegment { id: id.into(), kg, reps };
    sets[last].drop_targets = vec![drop("a", 22.5, 8), drop("b", 15.0, 12)];
    let converted = convert(&template);
    let after = print(&converted.program.tracks[0].stages[0].groups);
    assert_eq!(after, format!("{before} > 8 22.5kg > 12 15kg"));
    assert_eq!(converted.notes, convert(&builtin::all().unwrap()[0]).notes);
}

#[test]
fn the_back_offs_of_1_7_keep_their_loads_until_the_top_set_is_rated() {
    use fittin_plan::program::sets::print;
    let text = |rule: &str, sets: Value| {
        let config = json!({ "engineConfig": { "topSetBackoff": rule } });
        let stages = json!([stage("s", config, sets, json!([]))]);
        let days = json!([workout("a", json!([exercise("row", json!({}), stages)]))]);
        let converted = convert(&plan("rated", json!({}), days));
        assert_eq!(check(&converted.program), []);
        assert_eq!(converted.notes, []);
        print(&converted.program.tracks[0].stages[0].groups)
    };
    assert_eq!(text("88-90/v1", sets(5, 5, 1.0)), "1x5 w, 4x5 w r-10%/-12%");
    assert_eq!(text("88-90/v2", sets(5, 5, 1.0)), "5x5 w", "no rule of 1.7.1");
    // A warm-up has no rating that counts, and follows nothing.
    let warm_up = json!({ "targetReps": 5, "intensity": 0.5, "kind": "warmup" });
    let work = json!({ "targetReps": 5, "intensity": 0.8 });
    let lighter = json!({ "targetReps": 8, "intensity": 0.6 });
    let mixed = json!([warm_up, work, warm_up, lighter]);
    let expected = "wu 1x5 50%w, 1x5 80%w, wu 1x5 50%w, 1x8 60%w r-10%/-12%";
    assert_eq!(text("88-90/v1", mixed), expected);
}
