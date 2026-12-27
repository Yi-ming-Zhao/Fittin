//! The text form of set groups: `1x1 @8, 4x3 -10%`.

use fittin_core::{Ratio, Rpe, Weight};
use fittin_plan::program::sets::{parse, print};
use fittin_plan::program::{
    Drop, DropLoad, GroupProblem, Load, Rated, Reps, Role, SetGroup, Sets, TextError, TextProblem,
};

fn pct(percent: f64) -> Ratio {
    Ratio::percent(percent).unwrap()
}

fn rpe(value: f64) -> Option<Rpe> {
    Some(Rpe::new(value).unwrap())
}

fn group(sets: u32, reps: Reps, load: Load, rpe: Option<Rpe>) -> SetGroup {
    SetGroup {
        role: Role::Work,
        sets: Sets::Count(sets),
        reps,
        load,
        rated: None,
        rpe,
        drops: vec![],
    }
}

fn problem(text: &str) -> (usize, TextProblem) {
    let TextError { group, problem, .. } = parse(text).unwrap_err();
    (group, problem)
}

#[test]
fn every_form_in_the_table_reads_as_written_and_prints_the_same() {
    let kg100 = Weight::kg(100.0).unwrap();
    let cases = [
        ("3x5", group(3, Reps::Fixed(5), Load::Open, None)),
        ("3x8-12", group(3, Reps::Range { min: 8, max: 12 }, Load::Open, None)),
        ("1x5+", group(1, Reps::Amrap { min: 5, cap: None }, Load::Open, None)),
        ("1x5-10+", group(1, Reps::Amrap { min: 5, cap: Some(10) }, Load::Open, None)),
        ("3x30s", group(3, Reps::Seconds(30), Load::Open, None)),
        (
            "<=6x3 @9",
            SetGroup { sets: Sets::UpTo(6), ..group(0, Reps::Fixed(3), Load::Open, rpe(9.0)) },
        ),
        ("3x5 85%", group(3, Reps::Fixed(5), Load::OfMax(pct(85.0)), None)),
        ("3x5 92.5%", group(3, Reps::Fixed(5), Load::OfMax(pct(92.5)), None)),
        ("1x1 @8", group(1, Reps::Fixed(1), Load::Open, rpe(8.0))),
        ("3x5 76% @7", group(3, Reps::Fixed(5), Load::OfMax(pct(76.0)), rpe(7.0))),
        ("4x3 -10%", group(4, Reps::Fixed(3), Load::OfTopSet(pct(90.0)), None)),
        ("4x3 -7.5% @8.5", group(4, Reps::Fixed(3), Load::OfTopSet(pct(92.5)), rpe(8.5))),
        ("3x10 w", group(3, Reps::Fixed(10), Load::OfWorking(Ratio::ONE), None)),
        ("2x5 60%w", group(2, Reps::Fixed(5), Load::OfWorking(pct(60.0)), None)),
        ("3x5 100kg", group(3, Reps::Fixed(5), Load::Fixed(kg100), None)),
        ("3x5 225lb", group(3, Reps::Fixed(5), Load::Fixed(Weight::lbs(225.0).unwrap()), None)),
        (
            "3x5 102.5kg @8",
            group(3, Reps::Fixed(5), Load::Fixed(Weight::kg(102.5).unwrap()), rpe(8.0)),
        ),
        (
            "wu 1x5 50%",
            SetGroup {
                role: Role::Warmup,
                ..group(1, Reps::Fixed(5), Load::OfMax(pct(50.0)), None)
            },
        ),
        ("99x999", group(99, Reps::Fixed(999), Load::Open, None)),
        ("1x3600s", group(1, Reps::Seconds(3600), Load::Open, None)),
        ("1x1 1000%", group(1, Reps::Fixed(1), Load::OfMax(pct(1000.0)), None)),
        ("1x1 -99.9999%", group(1, Reps::Fixed(1), Load::OfTopSet(pct(0.0001)), None)),
    ];
    for (text, expected) in cases {
        assert_eq!(parse(text), Ok(vec![expected.clone()]), "{text}");
        assert_eq!(expected.to_string(), text);
        assert_eq!(expected.problem(), None, "{text}");
    }
}

#[test]
fn a_slot_is_groups_separated_by_commas() {
    let text = "wu 1x5 50%, wu 1x3 70%, 1x1 @8, 4x3 -10%";
    let groups = parse(text).unwrap();
    assert_eq!(groups.len(), 4);
    assert_eq!(groups[0].role, Role::Warmup);
    assert_eq!(groups[2], group(1, Reps::Fixed(1), Load::Open, rpe(8.0)));
    assert_eq!(groups[3].load, Load::OfTopSet(pct(90.0)));
    assert_eq!(print(&groups), text);
    assert_eq!(print(&[]), "");
}

#[test]
fn loose_spelling_is_read_and_printed_in_the_standard_one() {
    let loose = [
        ("  3X5   85%  ", "3x5 85%"),
        ("3×5 100 KG", "3x5 100kg"),
        ("3x5 225lbs", "3x5 225lb"),
        ("3x5 225 Lbs @ 8", "3x5 225lb"), // the RPE is checked below
        ("WU 2x5 60 %w", "wu 2x5 60%w"),
        ("3x5 85 %", "3x5 85%"),
        ("3x5 -10 %", "3x5 -10%"),
        ("3x5 @8 85%", "3x5 85% @8"),
        ("3x5 085.50%", "3x5 85.5%"),
        ("3x5 000000100kg", "3x5 100kg"),
        ("1x1 @8.0", "1x1 @8"),
        ("1x1 -10.0%,2x2", "1x1 -10%, 2x2"),
    ];
    for (text, standard) in loose {
        if text.contains("@ 8") {
            assert_eq!(problem(text), (1, TextProblem::NotAnRpe("@".into())));
            continue;
        }
        assert_eq!(parse(text).map(|groups| print(&groups)).as_deref(), Ok(standard), "{text}");
    }
}

#[test]
fn text_that_is_not_a_group_says_which_group_and_why() {
    let not_sets = |text: &str| TextProblem::NotSetsByReps(text.into());
    let not_load = |text: &str| TextProblem::NotALoad(text.into());
    let cases = [
        ("", 1, TextProblem::Empty),
        ("   ", 1, TextProblem::Empty),
        ("wu", 1, TextProblem::Empty),
        ("3x5,,2x3", 2, TextProblem::Empty),
        ("3x5, 2x3,", 3, TextProblem::Empty),
        ("5", 1, not_sets("5")),
        ("x5", 1, not_sets("x5")),
        ("-3x5", 1, not_sets("-3x5")),
        ("3.5x5", 1, not_sets("3.5x5")),
        ("1000000x5", 1, not_sets("1000000x5")),
        ("<=x5 @9", 1, not_sets("<=x5")),
        ("3x", 1, TextProblem::NotReps(String::new())),
        ("3x5.5", 1, TextProblem::NotReps("5.5".into())),
        ("3x5-", 1, TextProblem::NotReps("5-".into())),
        ("3x-5", 1, TextProblem::NotReps("-5".into())),
        ("3x5++", 1, TextProblem::NotReps("5++".into())),
        ("3xs", 1, TextProblem::NotReps("s".into())),
        ("3x1e3", 1, TextProblem::NotReps("1e3".into())),
        ("2x2, 3x5 85", 2, not_load("85")),
        ("3x5 kg", 1, not_load("kg")),
        ("3x5 -5kg", 1, not_load("-5kg")),
        ("3x5 +5%", 1, not_load("+5%")),
        ("3x5 1e2kg", 1, not_load("1e2kg")),
        ("3x5 10001kg", 1, not_load("10001kg")),
        ("3x5 1001%", 1, not_load("1001%")),
        ("3x5 -120%", 1, not_load("-120%")),
        ("3x5 1234567890.12kg", 1, not_load("1234567890.12kg")),
        ("3x5 .5kg", 1, not_load(".5kg")),
        ("3x5 5.kg", 1, not_load("5.kg")),
        ("3x5 1.2.3kg", 1, not_load("1.2.3kg")),
        ("3x5 ww", 1, not_load("ww")),
        ("3x5 @8.2", 1, TextProblem::NotAnRpe("@8.2".into())),
        ("3x5 @11", 1, TextProblem::NotAnRpe("@11".into())),
        ("3x5 @", 1, TextProblem::NotAnRpe("@".into())),
        ("3x5 80% 90%", 1, TextProblem::TooMuch("90%".into())),
        ("3x5 w 100kg", 1, TextProblem::TooMuch("100kg".into())),
        ("3x5 @8 @9", 1, TextProblem::TooMuch("@9".into())),
        ("0x5", 1, GroupProblem::Sets.into()),
        ("100x5", 1, GroupProblem::Sets.into()),
        ("999999x5", 1, GroupProblem::Sets.into()),
        ("<=0x5 @9", 1, GroupProblem::Sets.into()),
        ("<=6x3", 1, GroupProblem::UpToWithoutRpe.into()),
        ("3x0", 1, GroupProblem::Reps.into()),
        ("3x1000", 1, GroupProblem::Reps.into()),
        ("3x0+", 1, GroupProblem::Reps.into()),
        ("3x0-5", 1, GroupProblem::Reps.into()),
        ("3x5-1000", 1, GroupProblem::Reps.into()),
        ("3x12-8", 1, GroupProblem::RepRange.into()),
        ("3x8-8", 1, GroupProblem::RepRange.into()),
        ("3x8-8+", 1, GroupProblem::RepRange.into()),
        ("3x0s", 1, GroupProblem::Seconds.into()),
        ("3x3601s", 1, GroupProblem::Seconds.into()),
        ("3x5 0%", 1, GroupProblem::ZeroShare.into()),
        ("3x5 0%w", 1, GroupProblem::ZeroShare.into()),
        ("3x5 -100%", 1, GroupProblem::ZeroShare.into()),
        ("3x5 -0%", 1, GroupProblem::BackOffNotLighter.into()),
    ];
    for (text, group, expected) in cases {
        assert_eq!(problem(text), (group, expected), "{text:?}");
    }
}

#[test]
fn a_back_off_can_be_lighter_after_a_hard_top_set() {
    let rule = Rated { share: pct(90.0), hard: pct(88.0) };
    let of = |load| SetGroup { rated: Some(rule), ..group(4, Reps::Fixed(5), load, rpe(8.0)) };
    let cases = [
        ("4x5 -10%/-12% @8", Load::OfTopSet(pct(90.0))),
        ("4x5 75% r-10%/-12% @8", Load::OfMax(pct(75.0))),
        ("4x5 -5% r-10%/-12% @8", Load::OfTopSet(pct(95.0))),
        // Without the r it would weigh 90% before the top set is rated.
        ("4x5 r-10%/-12% @8", Load::Open),
    ];
    for (text, load) in cases {
        assert_eq!(parse(text), Ok(vec![of(load)]), "{text}");
        assert_eq!(print(&[of(load)]), text);
    }
    let problem = |text: &str| {
        let error = parse(text).unwrap_err();
        (error.column, error.problem)
    };
    let not_a_load = |word: &str| TextProblem::NotALoad(word.into());
    assert_eq!(problem("4x5 -10%/12%"), (5, not_a_load("-10%/12%")));
    assert_eq!(problem("4x5 10%/-12%"), (5, not_a_load("10%/-12%")));
    let much = |word: &str| TextProblem::TooMuch(word.into());
    assert_eq!(problem("4x5 75% -10%/-12%"), (9, much("-10%/-12%")));
    assert_eq!(problem("4x5 -10%/-12% 75%"), (15, much("75%")));
    assert_eq!(problem("4x5 r-10%/-12% r-10%/-12%"), (16, much("r-10%/-12%")));
    let lighter = TextProblem::Group(GroupProblem::BackOffNotLighter);
    assert_eq!(problem("4x5 -10%/-10%"), (5, lighter.clone()));
    assert_eq!(problem("4x5 75% r-0%/-10%"), (9, lighter));
    assert_eq!(problem("4x5 75% r-10%/-100%"), (9, GroupProblem::ZeroShare.into()));

    for (rating, share) in [(8.5, 90.0), (9.0, 88.0), (10.0, 88.0)] {
        assert_eq!(rule.after(Rpe::new(rating).unwrap()), pct(share), "@{rating}");
    }
}

#[test]
fn a_set_can_go_on_with_less_weight() {
    let less = |percent: f64| DropLoad::OfBefore(pct(100.0 - percent));
    let on = |drops: &[(u32, DropLoad)]| SetGroup {
        drops: drops.iter().map(|&(reps, load)| Drop { reps, load }).collect(),
        ..group(3, Reps::Fixed(8), Load::OfWorking(Ratio::ONE), rpe(9.0))
    };
    let fixed = DropLoad::Fixed(Weight::kg(15.0).unwrap());
    let text = "3x8 w @9 > 8 -25% > 12 15kg";
    assert_eq!(parse(text), Ok(vec![on(&[(8, less(25.0)), (12, fixed)])]));
    assert_eq!(print(&parse(text).unwrap()), text);
    assert_eq!(parse("3x8 w @9>8 -25 %>12 15 KG, 1x1"), parse("3x8 w @9 > 8 -25% > 12 15kg, 1x1"));

    let word = |word: &str| TextProblem::NotADrop(word.into());
    let cases = [
        ("3x8 w > ", 9, TextProblem::Empty),
        ("3x8 w > 8", 10, TextProblem::Empty),
        ("> 8 -20%", 1, TextProblem::Empty),
        ("wu > 8 -20%", 4, TextProblem::Empty),
        ("3x8 w > 8-10 -20%", 9, word("8-10")),
        ("3x8 w > 8 80%", 11, word("80%")),
        ("3x8 w > 8 w", 11, word("w")),
        ("3x8 w > 8 -20% @9", 16, word("@9")),
        ("3x8 w > 0 -20%", 3, GroupProblem::Reps.into()),
        ("3x8 w > 1000 -20%", 3, GroupProblem::Reps.into()),
        ("3x8 w > 8 -0%", 1, GroupProblem::DropNotLighter.into()),
        ("3x8 w > 8 -100%", 5, GroupProblem::ZeroShare.into()),
    ];
    for (text, column, problem) in cases {
        let error = parse(text).unwrap_err();
        assert_eq!((error.column, error.problem), (column, problem), "{text:?}");
    }
    let many = |count: usize| format!("1x8 w{}", " > 8 -10%".repeat(count));
    assert_eq!(parse(&many(20)).unwrap()[0].drops.len(), 20);
    let error = parse(&many(21)).unwrap_err();
    assert_eq!(error.to_string(), "group 1: a set has at most 20 drops");
    assert_eq!(
        parse("3x8 w > x").unwrap_err().to_string(),
        "group 1: \"x\" is not a drop: write the reps and then -25% or 15kg after the >"
    );
    assert_eq!(
        parse("3x8 w > 8 -0%").unwrap_err().to_string(),
        "group 1: a drop must be lighter than what comes before it"
    );
}

#[test]
fn a_problem_is_at_the_word_that_is_wrong_or_missing() {
    let cases = [
        ("", 1),
        ("   ", 4),
        ("wu", 3),
        ("3x5,,2x3", 5),
        ("3x5, 2x3,", 10),
        ("  5", 3),
        ("3x5.5", 3),
        ("2x2,  12x8-", 10),
        ("2x2, 3x5 85", 10),
        ("3x5 80%  @x", 10),
        ("3x5 100 kg  85", 13),
        ("3x5 @8 @9", 8),
        ("wu 3x5 80 % 90%", 13),
        ("0x5 @8", 1),
        ("wu <=6x3 80%", 4),
        ("3x12-8 @8", 3),
        ("3x1000", 3),
        ("12x0s", 4),
        ("3x5  0%", 6),
        ("3×5 @8 -0%", 8),
        // Characters, not bytes.
        ("３x5", 1),
        ("3x5 八 @8", 5),
        ("3x5, 3x5 八, @", 10),
    ];
    for (text, column) in cases {
        assert_eq!(parse(text).unwrap_err().column, column, "{text:?}");
    }
}

#[test]
fn problems_read_as_sentences() {
    let message = |text: &str| parse(text).unwrap_err().to_string();
    assert_eq!(
        message("2x2, 3x5 85"),
        "group 2: \"85\" is not a load: use 85%, -10%, w, 60%w, 100kg or 225lb"
    );
    assert_eq!(message("3x12-8"), "group 1: the lower number of reps must be below the upper one");
    assert_eq!(message("0x5"), "group 1: the number of sets must be from 1 to 99");
    assert_eq!(message("3x0"), "group 1: reps must be from 1 to 999");
    assert_eq!(message("3x0s"), "group 1: seconds must be from 1 to 3600");
    assert_eq!(message("<=6x3"), "group 1: sets \"until an RPE\" need the RPE");
    assert_eq!(message("3x5 -0%"), "group 1: a back-off must be lighter than the top set");
    assert_eq!(message("3x5 0%"), "group 1: a percentage must be above 0");
    assert_eq!(
        message("3x"),
        "group 1: \"\" is not a number of reps: use 5, 8-12, 5+, 5-10+ or 30s"
    );
    assert_eq!(message("x"), "group 1: \"x\" is not sets x reps, like 3x5");
    assert_eq!(message("3x5 @x"), "group 1: \"@x\" is not an RPE: use @8 or @8.5");
    assert_eq!(message(""), "group 1: nothing is written");
    assert_eq!(
        message("3x5 w w"),
        "group 1: a group has one load and one RPE, and \"w\" is one more"
    );
}

#[test]
fn groups_built_in_code_get_the_same_checks_as_typed_ones() {
    let fine = group(3, Reps::Fixed(5), Load::Open, None);
    let checks = [
        (SetGroup { sets: Sets::Count(0), ..fine.clone() }, GroupProblem::Sets),
        (SetGroup { sets: Sets::Count(100), ..fine.clone() }, GroupProblem::Sets),
        (SetGroup { sets: Sets::UpTo(100), rpe: rpe(9.0), ..fine.clone() }, GroupProblem::Sets),
        (SetGroup { sets: Sets::UpTo(3), ..fine.clone() }, GroupProblem::UpToWithoutRpe),
        (SetGroup { reps: Reps::Fixed(0), ..fine.clone() }, GroupProblem::Reps),
        (SetGroup { reps: Reps::Fixed(1000), ..fine.clone() }, GroupProblem::Reps),
        (SetGroup { reps: Reps::Amrap { min: 0, cap: None }, ..fine.clone() }, GroupProblem::Reps),
        (
            SetGroup { reps: Reps::Amrap { min: 1000, cap: None }, ..fine.clone() },
            GroupProblem::Reps,
        ),
        (
            SetGroup { reps: Reps::Amrap { min: 5, cap: Some(1000) }, ..fine.clone() },
            GroupProblem::Reps,
        ),
        (
            SetGroup { reps: Reps::Amrap { min: 5, cap: Some(5) }, ..fine.clone() },
            GroupProblem::RepRange,
        ),
        (SetGroup { reps: Reps::Range { min: 0, max: 5 }, ..fine.clone() }, GroupProblem::Reps),
        (SetGroup { reps: Reps::Range { min: 6, max: 5 }, ..fine.clone() }, GroupProblem::RepRange),
        (SetGroup { reps: Reps::Seconds(0), ..fine.clone() }, GroupProblem::Seconds),
        (SetGroup { reps: Reps::Seconds(3601), ..fine.clone() }, GroupProblem::Seconds),
        (SetGroup { load: Load::OfMax(pct(0.0)), ..fine.clone() }, GroupProblem::ZeroShare),
        (SetGroup { load: Load::OfWorking(pct(0.0)), ..fine.clone() }, GroupProblem::ZeroShare),
        (SetGroup { load: Load::OfTopSet(pct(0.0)), ..fine.clone() }, GroupProblem::ZeroShare),
        (
            SetGroup { load: Load::OfTopSet(pct(100.0)), ..fine.clone() },
            GroupProblem::BackOffNotLighter,
        ),
        (
            SetGroup { load: Load::OfTopSet(pct(120.0)), ..fine.clone() },
            GroupProblem::BackOffNotLighter,
        ),
    ];
    for (group, expected) in checks {
        assert_eq!(group.problem(), Some(expected), "{group:?}");
    }
    let edges = [
        SetGroup { sets: Sets::Count(1), ..fine.clone() },
        SetGroup { sets: Sets::Count(99), ..fine.clone() },
        SetGroup { sets: Sets::UpTo(99), rpe: rpe(9.0), ..fine.clone() },
        SetGroup { reps: Reps::Fixed(1), ..fine.clone() },
        SetGroup { reps: Reps::Fixed(999), ..fine.clone() },
        SetGroup { reps: Reps::Range { min: 1, max: 2 }, ..fine.clone() },
        SetGroup { reps: Reps::Range { min: 998, max: 999 }, ..fine.clone() },
        SetGroup { reps: Reps::Amrap { min: 999, cap: None }, ..fine.clone() },
        SetGroup { reps: Reps::Seconds(1), ..fine.clone() },
        SetGroup { load: Load::OfMax(pct(100.0)), ..fine.clone() },
        SetGroup { load: Load::OfWorking(pct(120.0)), ..fine.clone() },
        SetGroup { load: Load::OfTopSet(pct(99.9999)), ..fine.clone() },
    ];
    for group in edges {
        assert_eq!(group.problem(), None, "{group:?}");
    }
}

/// Small, fast and repeatable.
struct Random(u64);

impl Random {
    fn below(&mut self, limit: u32) -> u32 {
        self.0 ^= self.0 << 13;
        self.0 ^= self.0 >> 7;
        self.0 ^= self.0 << 17;
        (self.0 % u64::from(limit)) as u32
    }

    fn share(&mut self, most: u32) -> Ratio {
        // Mostly round percentages, sometimes any millionth.
        let millionths = if self.below(4) == 0 {
            1 + self.below(most)
        } else {
            2500 * (1 + self.below(most / 2500))
        };
        Ratio::from_millionths(millionths).unwrap()
    }

    fn drop(&mut self) -> Drop {
        let load = match self.below(3) {
            0 => DropLoad::Fixed(Weight::kg(f64::from(self.below(10_000_001)) / 1000.0).unwrap()),
            1 => DropLoad::Fixed(Weight::lbs(f64::from(self.below(10_000_001)) / 1000.0).unwrap()),
            _ => DropLoad::OfBefore(self.share(999_999)),
        };
        Drop { reps: 1 + self.below(999), load }
    }

    fn group(&mut self) -> SetGroup {
        let reps = match self.below(5) {
            0 => Reps::Fixed(1 + self.below(999)),
            1 => {
                let min = 1 + self.below(998);
                Reps::Range { min, max: min + 1 + self.below(999 - min) }
            }
            2 => Reps::Amrap { min: 1 + self.below(999), cap: None },
            3 => {
                let min = 1 + self.below(998);
                Reps::Amrap { min, cap: Some(min + 1 + self.below(999 - min)) }
            }
            _ => Reps::Seconds(1 + self.below(3600)),
        };
        let load = match self.below(6) {
            0 => Load::Open,
            1 => Load::Fixed(Weight::kg(f64::from(self.below(10_000_001)) / 1000.0).unwrap()),
            2 => Load::Fixed(Weight::lbs(f64::from(self.below(10_000_001)) / 1000.0).unwrap()),
            3 => Load::OfMax(self.share(10_000_000)),
            4 => Load::OfTopSet(self.share(999_999)),
            _ => Load::OfWorking(self.share(10_000_000)),
        };
        let rpe =
            (self.below(2) == 0).then(|| Rpe::new(f64::from(2 + self.below(19)) / 2.0).unwrap());
        let sets = match (self.below(5), rpe) {
            (0, Some(_)) => Sets::UpTo(1 + self.below(99)),
            _ => Sets::Count(1 + self.below(99)),
        };
        let role = if self.below(4) == 0 { Role::Warmup } else { Role::Work };
        let drops = match self.below(4) {
            0 => (0..1 + self.below(3)).map(|_| self.drop()).collect(),
            _ => vec![],
        };
        let rated = (self.below(4) == 0).then(|| {
            let share = self.share(999_998);
            let hard = 1 + self.below(share.millionths() - 1);
            Rated { share, hard: Ratio::percent(f64::from(hard) / 10_000.0).unwrap() }
        });
        let load = match rated {
            Some(rated) if self.below(2) == 0 => Load::OfTopSet(rated.share),
            _ => load,
        };
        SetGroup { role, sets, reps, load, rated, rpe, drops }
    }
}

#[test]
fn whatever_the_grid_can_hold_survives_being_written_and_read_again() {
    let mut random = Random(0xD1B5_4A32_D192_ED03);
    let mut seen = std::collections::HashSet::new();
    for _ in 0..20_000 {
        let groups: Vec<SetGroup> = (0..1 + random.below(4)).map(|_| random.group()).collect();
        for group in &groups {
            assert_eq!(group.problem(), None, "{group:?}");
            seen.insert(std::mem::discriminant(&group.load));
        }
        let text = print(&groups);
        assert_eq!(parse(&text), Ok(groups), "{text}");
    }
    assert_eq!(seen.len(), 5, "every kind of load was tried");
}

#[test]
fn a_group_is_stored_as_readable_json_and_checked_values_stay_checked() {
    let groups = parse("wu 1x5 50%, 1x5-10+ 100kg @8, <=4x3 -10% @9, 3x8-12 w, 2x30s").unwrap();
    let stored = serde_json::to_string(&groups).unwrap();
    assert_eq!(
        stored,
        concat!(
            r#"[{"role":"warmup","sets":{"count":1},"reps":{"fixed":5},"load":{"of_max":50.0}},"#,
            r#"{"role":"work","sets":{"count":1},"reps":{"amrap":{"min":5,"cap":10}},"#,
            r#""load":{"fixed":{"value":100.0,"unit":"kg"}},"rpe":8.0},"#,
            r#"{"role":"work","sets":{"up_to":4},"reps":{"fixed":3},"load":{"of_top_set":90.0},"rpe":9.0},"#,
            r#"{"role":"work","sets":{"count":3},"reps":{"range":{"min":8,"max":12}},"load":{"of_working":100.0}},"#,
            r#"{"role":"work","sets":{"count":2},"reps":{"seconds":30},"load":"open"}]"#
        )
    );
    assert_eq!(serde_json::from_str::<Vec<SetGroup>>(&stored).unwrap(), groups);
    // The role may be left out, and an RPE that is not one is refused.
    let short = r#"{"sets":{"count":3},"reps":{"fixed":5},"load":"open"}"#;
    assert_eq!(serde_json::from_str::<SetGroup>(short).unwrap(), parse("3x5").unwrap()[0]);
    let bad = r#"{"sets":{"count":3},"reps":{"fixed":5},"load":"open","rpe":8.2}"#;
    assert!(serde_json::from_str::<SetGroup>(bad).is_err());
}
