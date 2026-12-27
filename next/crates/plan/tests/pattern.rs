//! How a weight moves, as a choice from a list: what each choice writes, and that it is read
//! back as the same choice.

use fittin_core::{Ratio, Rpe, Weight};
use fittin_plan::program::sets::{parse, print};
use fittin_plan::program::{
    Exercise, Pattern, Rule, Slot, Stage, Start, StepBack, Text, Then, Track, When,
};

fn pct(percent: f64) -> Ratio {
    Ratio::percent(percent).unwrap()
}

fn kg(value: f64) -> Weight {
    Weight::kg(value).unwrap()
}

fn slot(sets: &str) -> Slot {
    Slot {
        exercise: Exercise::named("squat", "Squat"),
        lift: Some("squat".into()),
        track: None,
        sets: if sets.is_empty() { vec![] } else { parse(sets).unwrap() },
        rest_seconds: Some(180),
        note: Text::plain("Brace"),
        rules: vec![],
        superset: Some("A".into()),
        tier: Some("T1".into()),
    }
}

fn stage(id: &str, sets: &str, rules: Vec<Rule>) -> Stage {
    let groups = if sets.is_empty() { vec![] } else { parse(sets).unwrap() };
    Stage { id: id.into(), name: String::new(), translations: Default::default(), groups, rules }
}

fn rule(when: When, then: Vec<Then>) -> Rule {
    Rule { when, then }
}

fn made(pattern: Pattern, slot: &Slot, track: Option<&Track>) -> (Slot, Option<Track>) {
    let (made, on) = pattern.apply(slot, track, "new");
    // What has nothing to do with the weight stays.
    assert_eq!((&made.exercise, &made.note, &made.tier), (&slot.exercise, &slot.note, &slot.tier));
    assert_eq!((made.rest_seconds, &made.superset), (slot.rest_seconds, &slot.superset));
    assert_eq!(made.track.as_deref(), on.as_ref().map(|track| track.id.as_str()));
    assert_eq!(Pattern::of(&made, on.as_ref()), Some(pattern), "{made:?} {on:?}");
    // Choosing it again changes nothing.
    assert_eq!(pattern.apply(&made, on.as_ref(), "other"), (made.clone(), on.clone()));
    (made, on)
}

fn go(stage: &str) -> Then {
    Then::GoToStage(stage.into())
}

fn done(then: Vec<Then>) -> Rule {
    rule(When::AllSetsDone, then)
}

fn missed(then: Vec<Then>) -> Rule {
    rule(When::AnySetMissed, then)
}

const NONE: Option<&Track> = None;

#[test]
fn an_exercise_gets_a_working_weight() {
    let add = Pattern::AddWeight { add: kg(2.5), back: None };
    let (on, track) = made(add, &slot("wu 1x5, 3x5, 1x5+ @9"), NONE);
    // A warm-up the lifter chooses stays that way.
    assert_eq!(print(&on.sets), "wu 1x5, 3x5 w, 1x5+ w @9");
    let track = track.unwrap();
    assert_eq!((track.id.as_str(), &track.start), ("new", &Start::Ask));
    assert_eq!(track.stages, [stage("sets", "", vec![done(vec![Then::Add(kg(2.5))])])]);

    // Without a rule it stays.
    let (_, stays) = made(Pattern::Stay, &on, Some(&track));
    assert_eq!(stays.unwrap().stages, [stage("sets", "", vec![])]);
}

#[test]
fn the_first_weight_is_the_one_the_sets_had() {
    let add = Pattern::AddWeight { add: kg(2.5), back: None };
    let (on, track) = made(add, &slot("wu 1x5 50%, 1x5 80%, 2x5 70%, 1x5 -10%"), NONE);
    assert_eq!(print(&on.sets), "wu 1x5 62.5%w, 1x5 w, 2x5 87.5%w, 1x5 -10%");
    let of_max = Start::OfMax { lift: "squat".into(), share: pct(80.0) };
    assert_eq!(track.unwrap().start, of_max);

    let (on, track) = made(add, &slot("wu 1x5 20kg, 3x5 100kg, 1x8 80kg"), NONE);
    assert_eq!(print(&on.sets), "wu 1x5 20%w, 3x5 w, 1x8 80%w");
    assert_eq!(track.unwrap().start, Start::Weight(kg(100.0)));

    // A share of a max nobody named is nothing to start from.
    let no_lift = Slot { lift: None, ..slot("3x5 80%") };
    assert_eq!(made(add, &no_lift, NONE).1.unwrap().start, Start::Ask);
}

#[test]
fn misses_are_counted_with_stages() {
    let back = |misses| Some(StepBack { misses, less: pct(10.0) });
    let one = Pattern::AddWeight { add: kg(2.5), back: back(1) };
    let (on, track) = made(one, &slot("3x5"), NONE);
    let add = || Then::Add(kg(2.5));
    let less = || Then::Scale(pct(90.0));
    assert_eq!(
        track.as_ref().unwrap().stages,
        [stage("sets", "", vec![done(vec![add()]), missed(vec![less()])])]
    );

    let three = Pattern::AddWeight { add: kg(2.5), back: back(3) };
    let (on, track) = made(three, &on, track.as_ref());
    let mut stages = track.as_ref().unwrap().stages.clone();
    let names: Vec<_> = stages.iter().map(|one| (one.title("en"), one.title("zh"))).collect();
    let name = |en: &str, zh: &str| (en.to_string(), zh.to_string());
    assert_eq!(names, [name("sets", "sets"), name("Try 2", "第 2 次"), name("Try 3", "第 3 次")]);
    for stage in &mut stages {
        (stage.name, stage.translations) = Default::default();
    }
    assert_eq!(
        stages,
        [
            stage("sets", "", vec![done(vec![add()]), missed(vec![go("sets-try-2")])]),
            stage(
                "sets-try-2",
                "",
                vec![done(vec![add(), go("sets")]), missed(vec![go("sets-try-3")])]
            ),
            stage(
                "sets-try-3",
                "",
                vec![done(vec![add(), go("sets")]), missed(vec![less(), go("sets")])]
            ),
        ]
    );
    // Fewer again; the sets are where they were.
    let (on, track) = made(one, &on, track.as_ref());
    assert_eq!((print(&on.sets).as_str(), track.unwrap().stages.len()), ("3x5 w", 1));

    // No more and no less than can be counted.
    for (asked, counted) in [(0, 1), (9, 5)] {
        let pattern = Pattern::AddWeight { add: kg(2.5), back: back(asked) };
        assert_eq!(pattern.apply(&on, None, "new").1.unwrap().stages.len(), counted);
    }
}

#[test]
fn reps_first_gives_the_sets_room() {
    let reps = Pattern::RepsFirst { add: kg(2.5) };
    let (on, track) = made(reps, &slot("wu 1x5, 3x5, 1x8+, 2x6-9, 1x30s"), NONE);
    assert_eq!(print(&on.sets), "wu 1x5, 3x5-7 w, 1x8-12 w, 2x6-9 w, 1x30s w");
    let top = rule(When::TopOfRange, vec![Then::Add(kg(2.5))]);
    assert_eq!(track.unwrap().stages, [stage("sets", "", vec![top])]);
}

#[test]
fn by_rpe_gives_the_sets_an_rpe_to_keep_to() {
    let (on, track) = made(Pattern::ByRpe { add: kg(2.5) }, &slot("wu 1x5, 3x5, 1x5 @9"), NONE);
    assert_eq!(print(&on.sets), "wu 1x5, 3x5 w @8, 1x5 w @9");
    let easy = When::All(vec![When::AllSetsDone, When::RpeAsPlanned]);
    let rules = vec![rule(easy, vec![Then::Add(kg(2.5))])];
    assert_eq!(track.unwrap().stages, [stage("sets", "", rules)]);
}

#[test]
fn steps_have_fewer_reps_each() {
    let steps = Pattern::Steps { add: kg(5.0), less: pct(15.0) };
    let ladder = |sets: &str| -> Vec<String> {
        let (on, track) = made(steps, &slot(sets), NONE);
        assert_eq!(on.sets, []);
        track.unwrap().stages.iter().map(|stage| print(&stage.groups)).collect()
    };
    assert_eq!(
        ladder("wu 1x5 50%w, 2x5 w, 1x5+ w"),
        ["wu 1x5 50%w, 2x5 w, 1x5+ w", "wu 1x5 50%w, 3x3 w, 1x3+ w", "wu 1x5 50%w, 4x2 w, 1x2+ w"]
    );
    assert_eq!(ladder("3x10"), ["3x10 w", "3x8 w", "3x6 w"]);
    assert_eq!(ladder("3x8-12"), ["3x8-12 w", "3x6-10 w", "3x4-8 w"]);
    // A step that would be the same as the one before is left out.
    for sets in ["5x1", "3x30s", "3x4-5"] {
        let (_, track) = steps.apply(&slot(sets), None, "new");
        assert_eq!(track.unwrap().stages.len(), 1, "{sets}");
    }

    let (_, track) = made(steps, &slot("3x5"), NONE);
    let track = track.unwrap();
    let add = || Then::Add(kg(5.0));
    let rules: Vec<_> = track.stages.iter().map(|stage| stage.rules.clone()).collect();
    assert_eq!(
        rules,
        [
            vec![done(vec![add()]), missed(vec![go("step-2")])],
            vec![done(vec![add()]), missed(vec![go("step-3")])],
            vec![done(vec![add()]), missed(vec![Then::Scale(pct(85.0)), go("step-1")])],
        ]
    );
    // A step is called what its sets are.
    let titles: Vec<_> = track.stages.iter().map(|stage| stage.title("en")).collect();
    assert_eq!(titles, ["3×5", "4×3", "5×2"]);
}

#[test]
fn a_step_without_a_name_is_called_by_its_work_sets() {
    let title = |sets: &str| {
        let stage = Stage {
            id: "s1".into(),
            name: String::new(),
            translations: Default::default(),
            groups: parse(sets).unwrap(),
            rules: vec![],
        };
        stage.title("en")
    };
    assert_eq!(title("wu 1x5 50%, 2x5, 1x5+"), "3×5+");
    assert_eq!(title("2x5, 1x6+"), "2×5 + 1×6+");
    assert_eq!(title("1x1 @8, 4x3 -10%"), "1×1 + 4×3");
    assert_eq!(title("2x8-12, 1x8-12"), "3×8-12");
    assert_eq!(title("wu 1x5"), "s1");
}

#[test]
fn the_sets_of_a_track_stay_with_the_track() {
    let ladder = Track {
        id: "t1".into(),
        start: Start::Weight(kg(100.0)),
        stages: vec![
            stage("a", "3x5 w", vec![rule(When::Always, vec![])]),
            stage("b", "6x2 w", vec![]),
        ],
    };
    let on = Slot { track: Some("t1".into()), ..slot("") };
    assert_eq!(Pattern::of(&on, Some(&ladder)), None, "rules of the lifter's own");

    // The exercise has sets of its own this week: they stay with it.
    let (own, track) =
        made(Pattern::Stay, &Slot { sets: parse("5x3 w").unwrap(), ..on.clone() }, Some(&ladder));
    assert_eq!((print(&own.sets).as_str(), track.unwrap().stages[0].groups.len()), ("5x3 w", 0));

    // Its steps are kept as they are written.
    let steps = Pattern::Steps { add: kg(5.0), less: pct(15.0) };
    let (same, track) = made(steps, &on, Some(&ladder));
    let track = track.unwrap();
    assert_eq!((same.sets.len(), track.id.as_str()), (0, "t1"));
    let groups: Vec<_> = track.stages.iter().map(|stage| print(&stage.groups)).collect();
    assert_eq!(groups, ["3x5 w", "6x2 w"]);

    // One table for all the misses that are counted, still in the track.
    let back = Some(StepBack { misses: 2, less: pct(10.0) });
    let (same, track) = made(Pattern::AddWeight { add: kg(5.0), back }, &on, Some(&ladder));
    let track = track.unwrap();
    let groups: Vec<_> = track.stages.iter().map(|stage| print(&stage.groups)).collect();
    assert_eq!((same.sets.len(), groups), (0, vec!["3x5 w".to_string(), "3x5 w".to_string()]));
    assert_eq!(track.start, Start::Weight(kg(100.0)));
}

#[test]
fn a_track_that_only_adds_weight_gets_steps() {
    let steps = Pattern::Steps { add: kg(5.0), less: pct(15.0) };
    let back = Some(StepBack { misses: 3, less: pct(10.0) });
    for pattern in [Pattern::Stay, Pattern::AddWeight { add: kg(2.5), back }] {
        let (on, track) = made(pattern, &slot("3x5 100kg"), NONE);
        let (_, track) = made(steps, &on, track.as_ref());
        let track = track.unwrap();
        let groups: Vec<_> = track.stages.iter().map(|stage| print(&stage.groups)).collect();
        assert_eq!(groups, ["3x5 w", "4x3 w", "5x2 w"], "{pattern:?}");
        assert_eq!(track.start, Start::Weight(kg(100.0)), "the weight goes on from where it was");
    }
}

#[test]
fn an_exercise_with_a_working_weight_raises_no_max_any_more() {
    let (raises, _) = made(Pattern::OfMax { raise: Some(kg(2.5)) }, &slot("3x5 80%"), NONE);
    assert_eq!(raises.rules.len(), 1);
    let (on, _) = made(Pattern::AddWeight { add: kg(2.5), back: None }, &raises, NONE);
    assert_eq!(on.rules, []);
}

#[test]
fn an_exercise_gives_its_working_weight_up() {
    let track = Track {
        id: "t1".into(),
        start: Start::OfMax { lift: "squat".into(), share: pct(80.0) },
        stages: vec![stage("a", "wu 1x5 50%w, 1x5 w, 2x5 90%w, 1x5 w, 1x8 -20%", vec![])],
    };
    let on = Slot { lift: None, track: Some("t1".into()), ..slot("") };
    // The lifter chooses the top set; what was lighter is lighter than that.
    let (off, _) = made(Pattern::Choose, &on, Some(&track));
    assert_eq!(print(&off.sets), "wu 1x5, 1x5, 2x5 -10%, 1x5, 1x8 -20%");
    assert_eq!(off.track, None);

    let (off, _) = made(Pattern::OfMax { raise: None }, &on, Some(&track));
    assert_eq!(print(&off.sets), "wu 1x5 40%, 1x5 80%, 2x5 72%, 1x5 80%, 1x8 -20%");
    assert_eq!(off.lift.as_deref(), Some("squat"));

    let asks = Track { start: Start::Ask, ..track };
    let on = Slot { lift: Some("pause".into()), ..on };
    let raise = Pattern::OfMax { raise: Some(kg(2.5)) };
    let (off, _) = made(raise, &on, Some(&asks));
    assert_eq!(print(&off.sets), "wu 1x5 37.5%, 1x5 75%, 2x5 67.5%, 1x5 75%, 1x8 -20%");
    let by = Then::RaiseMax { lift: "pause".into(), by: kg(2.5) };
    assert_eq!(off.rules, [done(vec![by])]);
}

#[test]
fn sets_the_lifter_chooses_become_shares_of_a_max() {
    let of_max = Pattern::OfMax { raise: None };
    let sets = |text: &str| print(&made(of_max, &slot(text), NONE).0.sets);
    assert_eq!(sets("wu 1x5, 1x1 @8, 4x3 -10%"), "wu 1x5, 1x1 75% @8, 4x3 -10%");
    // Some are already: the others stay the lifter's choice.
    assert_eq!(sets("3x5 85%, 1x5 @9"), "3x5 85%, 1x5 @9");
    // A share of no weight at all is no share.
    let choose = |text: &str| print(&made(Pattern::Choose, &slot(text), NONE).0.sets);
    assert_eq!(choose("1x5 0kg, 2x5 20kg, 1x5 0kg"), "1x5, 2x5, 1x5");
}

#[test]
fn rules_of_another_kind_are_no_pattern() {
    let track = |stages| Track { id: "t".into(), start: Start::Ask, stages };
    let on = Slot { track: Some("t".into()), ..slot("3x5 w") };
    let add = || vec![Then::Add(kg(2.5))];
    let known = track(vec![stage("a", "", vec![done(add())])]);
    assert!(Pattern::of(&on, Some(&known)).is_some());
    // For this week only.
    let own = Slot { rules: vec![done(add())], ..on.clone() };
    assert_eq!(Pattern::of(&own, Some(&known)), None);
    let others = [
        vec![done(vec![Then::Add(kg(2.5)), Then::Scale(pct(90.0))])],
        vec![rule(When::LastSetReps { at_least: 8 }, add())],
        vec![done(add()), missed(vec![Then::Subtract(kg(5.0))])],
        vec![missed(vec![Then::Scale(pct(90.0))])],
    ];
    for rules in others {
        let track = track(vec![stage("a", "", rules)]);
        assert_eq!(Pattern::of(&on, Some(&track)), None, "{track:?}");
    }
    // Steps whose sets the exercise does not take are no steps for it.
    let steps = Pattern::Steps { add: kg(5.0), less: pct(15.0) };
    let (none, ladder) = steps.apply(&slot("3x5"), None, "t");
    assert_eq!(Pattern::of(&none, ladder.as_ref()), Some(steps));
    assert_eq!(Pattern::of(&Slot { sets: on.sets, ..none }, ladder.as_ref()), None);

    // Without a track: another lift's max, or something else after every session.
    let raises = |lift: &str| {
        let by = Then::RaiseMax { lift: lift.into(), by: kg(2.5) };
        Pattern::of(&Slot { rules: vec![done(vec![by])], ..slot("3x5 80%") }, None)
    };
    assert_eq!(raises("squat"), Some(Pattern::OfMax { raise: Some(kg(2.5)) }));
    assert_eq!(raises("bench"), None);
    assert_eq!(Pattern::of(&slot("3x5 80%"), None), Some(Pattern::OfMax { raise: None }));
    assert_eq!(Pattern::of(&slot("wu 1x5 50%, 3x5 100kg"), None), Some(Pattern::Choose));
}

#[test]
fn an_rpe_from_the_pattern_is_eight() {
    let (on, _) = Pattern::ByRpe { add: kg(1.0) }.apply(&slot("1x1"), None, "t");
    assert_eq!(on.sets[0].rpe, Rpe::new(8.0));
}
