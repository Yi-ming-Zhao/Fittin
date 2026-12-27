//! Dumbbells, weight stacks and machines: the weight to use must be the one that trying
//! every weight there is gives.

use fittin_core::equipment::MAX_LISTED;
use fittin_core::{
    Equipment, Listed, ListedError, Loaded, Loads, Mass, NoStep, Pick, PlateStock, Rack, Row,
    Sides, Steps, Weight, WeightUnit,
};

fn kg(value: f64) -> Weight {
    Weight::kg(value).unwrap()
}

fn lb(value: f64) -> Weight {
    Weight::lbs(value).unwrap()
}

fn listed(weights: &[Weight]) -> Listed {
    Listed::new(weights.to_vec()).unwrap()
}

fn steps(step: Weight) -> Steps {
    Steps::new(step).unwrap()
}

/// A small generator with a fixed seed, so failures repeat.
struct Random(u64);

impl Random {
    fn below(&mut self, limit: u64) -> u64 {
        self.0 =
            self.0.wrapping_mul(6_364_136_223_846_793_005).wrapping_add(1_442_695_040_888_963_407);
        (self.0 >> 33) % limit
    }
}

/// The weight to pick, by looking at every weight there is. Exactly between two, the
/// lighter one.
fn expected(weights: &[Mass], wanted: Mass, pick: Pick) -> Option<Mass> {
    let allowed = weights.iter().copied().filter(|&weight| match pick {
        Pick::Nearest => true,
        Pick::Heavier => weight > wanted,
        Pick::Lighter => weight < wanted,
    });
    allowed.min_by_key(|&weight| ((weight - wanted).nanograms().abs(), weight))
}

/// Weights to ask for: each weight there is, halfway between two (ties), a little off,
/// and beyond both ends.
fn wanted_around(weights: &[Mass]) -> Vec<Mass> {
    let ng = Mass::from_nanograms;
    let mut wanted = vec![Mass::ZERO, ng(-1), ng(-5_000_000_000_000)];
    for pair in weights.windows(2) {
        let middle = (pair[0].nanograms() + pair[1].nanograms()) / 2;
        wanted.extend([ng(middle - 1), ng(middle), ng(middle + 1)]);
    }
    for &weight in weights {
        wanted.extend([weight, ng(weight.nanograms() - 1), ng(weight.nanograms() + 1)]);
    }
    let last = weights.last().unwrap().nanograms();
    wanted.extend([ng(last + 1_000_000_000_000), ng(last * 3)]);
    wanted
}

#[test]
fn a_list_needs_real_weights_each_once() {
    assert_eq!(Listed::new(vec![]), Err(ListedError::Empty));
    assert_eq!(Listed::new(vec![kg(0.0)]), Err(ListedError::Weightless));
    assert_eq!(Listed::new(vec![kg(5.0), lb(0.0)]), Err(ListedError::Weightless));
    assert_eq!(Listed::new(vec![kg(5.0), kg(5.0)]), Err(ListedError::Duplicate));
    // Also when the two are not next to each other as given.
    assert_eq!(Listed::new(vec![kg(5.0), kg(10.0), kg(5.0)]), Err(ListedError::Duplicate));
    // A kilogram weight and a pound weight never have the same mass, apart from zero:
    // 1 kg and 2.205 lb are two weights.
    let close = listed(&[kg(1.0), lb(2.205), lb(2.204)]);
    assert_eq!(close.weights(), [lb(2.204), kg(1.0), lb(2.205)]);
    // At most 400.
    let many = |count: u32| (1..=count).map(|i| kg(f64::from(i))).collect::<Vec<_>>();
    assert_eq!(MAX_LISTED, 400);
    assert_eq!(Listed::new(many(400)).map(|list| list.weights().len()), Ok(400));
    assert_eq!(Listed::new(many(401)), Err(ListedError::TooMany));
    // Too many is said before a weightless or a doubled weight.
    let mut bad = many(401);
    bad.extend([kg(0.0), kg(1.0)]);
    assert_eq!(Listed::new(bad), Err(ListedError::TooMany));
    assert_eq!(ListedError::Empty.to_string(), "a list of weights needs a weight");
    assert_eq!(ListedError::Weightless.to_string(), "a listed weight must weigh something");
    assert_eq!(ListedError::Duplicate.to_string(), "the same weight is listed twice");
    assert_eq!(ListedError::TooMany.to_string(), "at most 400 weights in a list");
}

#[test]
fn a_list_is_kept_lightest_first_and_each_weight_keeps_its_unit() {
    let mixed = listed(&[kg(10.0), lb(5.0), kg(2.5), lb(25.0)]);
    // 5 lb is 2.268 kg, 25 lb is 11.34 kg.
    assert_eq!(mixed.weights(), [lb(5.0), kg(2.5), kg(10.0), lb(25.0)]);
    assert_eq!(mixed, listed(&[lb(25.0), kg(2.5), lb(5.0), kg(10.0)]));
    assert_ne!(mixed, listed(&[kg(2.5), kg(10.0)]));
}

#[test]
fn a_range_is_every_step_from_the_first_to_the_last() {
    let dumbbells = Listed::range(kg(2.5), kg(50.0), kg(2.5)).unwrap();
    let expected: Vec<_> = (1..=20).map(|i| kg(2.5 * f64::from(i))).collect();
    assert_eq!(dumbbells.weights(), expected);
    // The last step that is not past `last`.
    assert_eq!(Listed::range(kg(2.5), kg(51.0), kg(2.5)).unwrap(), dumbbells);
    assert_eq!(Listed::range(kg(2.5), kg(52.4), kg(2.5)).unwrap(), dumbbells);
    assert_eq!(Listed::range(kg(5.0), kg(5.0), kg(1.0)).unwrap().weights(), [kg(5.0)]);
    let stack = Listed::range(lb(10.0), lb(200.0), lb(10.0)).unwrap();
    assert_eq!(stack.weights().len(), 20);
    assert!(stack.weights().iter().all(|weight| weight.unit() == WeightUnit::Lbs));
    assert_eq!((stack.weights()[0], stack.weights()[19]), (lb(10.0), lb(200.0)));
    // Nothing: a step of nothing, last lighter than first, or units that differ.
    assert_eq!(Listed::range(kg(2.5), kg(50.0), kg(0.0)), Err(ListedError::Empty));
    assert_eq!(Listed::range(kg(2.5), kg(2.4), kg(1.0)), Err(ListedError::Empty));
    assert_eq!(Listed::range(kg(2.5), lb(50.0), kg(2.5)), Err(ListedError::Empty));
    assert_eq!(Listed::range(kg(2.5), kg(50.0), lb(5.0)), Err(ListedError::Empty));
    assert_eq!(Listed::range(lb(5.0), kg(50.0), kg(2.5)), Err(ListedError::Empty));
    // From nothing: the first weight weighs nothing.
    assert_eq!(Listed::range(kg(0.0), kg(10.0), kg(5.0)), Err(ListedError::Weightless));
    // At most 400, and a long range stops early.
    assert_eq!(Listed::range(kg(1.0), kg(400.0), kg(1.0)).unwrap().weights().len(), 400);
    assert_eq!(Listed::range(kg(1.0), kg(401.0), kg(1.0)), Err(ListedError::TooMany));
    assert_eq!(Listed::range(kg(0.001), kg(10_000.0), kg(0.001)), Err(ListedError::TooMany));
}

#[test]
fn a_list_agrees_with_trying_every_weight() {
    let mut random = Random(20261220);
    let mut checked = 0;
    for _ in 0..200 {
        let mut weights = Vec::new();
        for _ in 0..1 + random.below(12) {
            // Steps of 0.5 kg or 1 lb, so ties and near ties are common.
            let weight = if random.below(3) == 0 {
                lb(f64::from(1 + random.below(120) as u32))
            } else {
                kg(0.5 * f64::from(1 + random.below(120) as u32))
            };
            if !weights.iter().any(|known: &Weight| known.mass() == weight.mass()) {
                weights.push(weight);
            }
        }
        let list = listed(&weights);
        let mut masses: Vec<Mass> = weights.iter().map(|weight| weight.mass()).collect();
        masses.sort();
        for wanted in wanted_around(&masses) {
            for pick in [Pick::Nearest, Pick::Heavier, Pick::Lighter] {
                let found = list.load(wanted, pick);
                let total = found.as_ref().map(|loaded| loaded.total);
                assert_eq!(total, expected(&masses, wanted, pick), "{pick:?} {wanted:?} {list:?}");
                if let Some(loaded) = found {
                    // The weight shown is one of the list, in its own unit.
                    let weight = weights.iter().find(|w| w.mass() == loaded.total).unwrap();
                    assert_eq!(loaded.unit, weight.unit());
                    assert_eq!(loaded.weight(), *weight);
                    assert_eq!(loaded.per_side, []);
                    checked += 1;
                }
            }
        }
    }
    assert!(checked > 20_000, "only {checked} weights were checked");
}

#[test]
fn dumbbells_round_to_the_nearest_pair_and_stop_at_both_ends() {
    let dumbbells = Listed::range(kg(2.5), kg(50.0), kg(2.5)).unwrap();
    let pick = |wanted: f64, pick| dumbbells.load(kg(wanted).mass(), pick).map(|l| l.weight());
    assert_eq!(dumbbells.nearest(kg(23.0).mass()).weight(), kg(22.5));
    assert_eq!(dumbbells.nearest(kg(24.0).mass()).weight(), kg(25.0));
    // Exactly between two: the lighter one.
    assert_eq!(dumbbells.nearest(kg(23.75).mass()).weight(), kg(22.5));
    assert_eq!(pick(22.5, Pick::Heavier), Some(kg(25.0)));
    assert_eq!(pick(22.5, Pick::Lighter), Some(kg(20.0)));
    assert_eq!(pick(23.0, Pick::Heavier), Some(kg(25.0)));
    assert_eq!(pick(23.0, Pick::Lighter), Some(kg(22.5)));
    // Below the lightest and above the heaviest.
    assert_eq!(dumbbells.nearest(kg(0.0).mass()).weight(), kg(2.5));
    assert_eq!(pick(2.5, Pick::Lighter), None);
    assert_eq!(pick(1.0, Pick::Heavier), Some(kg(2.5)));
    assert_eq!(dumbbells.nearest(kg(80.0).mass()).weight(), kg(50.0));
    assert_eq!(pick(50.0, Pick::Heavier), None);
    assert_eq!(pick(80.0, Pick::Lighter), Some(kg(50.0)));
    // One dumbbell only.
    let one = listed(&[lb(25.0)]);
    assert_eq!(one.nearest(kg(100.0).mass()).weight(), lb(25.0));
    assert_eq!(one.nearest(Mass::ZERO).weight(), lb(25.0));
    assert_eq!(one.load(lb(25.0).mass(), Pick::Heavier), None);
    assert_eq!(one.load(lb(25.0).mass(), Pick::Lighter), None);
}

#[test]
fn a_mixed_list_says_each_weight_in_its_own_unit() {
    let mixed = listed(&[kg(10.0), lb(25.0), kg(12.5)]);
    let near = |wanted: f64| mixed.nearest(kg(wanted).mass());
    assert_eq!((near(10.4).weight(), near(10.4).unit), (kg(10.0), WeightUnit::Kg));
    // 25 lb is 11.34 kg.
    assert_eq!((near(11.3).weight(), near(11.3).unit), (lb(25.0), WeightUnit::Lbs));
    assert_eq!(near(11.3).total, lb(25.0).mass());
    assert_eq!(near(12.0).weight(), kg(12.5));
}

#[test]
fn a_list_is_stored_as_its_weights_and_checked_when_read() {
    let mixed = listed(&[kg(10.0), lb(5.0)]);
    let json = serde_json::to_string(&mixed).unwrap();
    assert_eq!(json, r#"[{"value":5.0,"unit":"lbs"},{"value":10.0,"unit":"kg"}]"#);
    assert_eq!(serde_json::from_str::<Listed>(&json).unwrap(), mixed);
    // Read in any order, kept lightest first.
    let unsorted = r#"[{"value":10.0,"unit":"kg"},{"value":5.0,"unit":"lbs"}]"#;
    assert_eq!(serde_json::from_str::<Listed>(unsorted).unwrap(), mixed);
    let refused = |json: &str| serde_json::from_str::<Listed>(json).unwrap_err().to_string();
    assert!(refused("[]").contains("a list of weights needs a weight"));
    assert!(refused(r#"[{"value":0,"unit":"kg"}]"#).contains("must weigh something"));
    let twice = r#"[{"value":5,"unit":"kg"},{"value":5.0,"unit":"kg"}]"#;
    assert!(refused(twice).contains("the same weight is listed twice"));
    assert!(refused(r#"{"value":5,"unit":"kg"}"#).contains("expected a sequence"));
}

/// Every multiple of the step up to the heaviest weight there is: 10,000 of its unit.
fn every_step(step: Weight) -> Vec<Mass> {
    let heaviest = Weight::new(10_000.0, step.unit()).unwrap().mass();
    (0..).map(|count| step.mass() * count).take_while(|&total| total <= heaviest).collect()
}

#[test]
fn steps_agree_with_a_list_of_every_multiple() {
    let mut random = Random(7);
    let mut checked = 0;
    // 3 kg and 7 lb do not divide 10,000.
    for step in [kg(2.5), kg(1.0), kg(3.0), kg(4.5), lb(5.0), lb(7.0), lb(2.5)] {
        let machine = steps(step);
        let multiples = every_step(step);
        let mut wanted = wanted_around(&multiples[..12]);
        wanted.extend(wanted_around(&multiples[multiples.len() - 3..]));
        for _ in 0..40 {
            // Up to 11,000 kg, to the nanogram.
            let milli = random.below(11_000_000) as i64;
            wanted.push(Mass::from_nanograms(milli * 1_000_000_000 + random.below(1 << 30) as i64));
        }
        for wanted in wanted {
            for pick in [Pick::Nearest, Pick::Heavier, Pick::Lighter] {
                let found = machine.load(wanted, pick);
                let total = found.as_ref().map(|loaded| loaded.total);
                assert_eq!(total, expected(&multiples, wanted, pick), "{pick:?} {wanted:?} {step}");
                if let Some(loaded) = found {
                    assert_eq!((loaded.unit, loaded.per_side), (step.unit(), vec![]));
                    checked += 1;
                }
            }
        }
    }
    assert!(checked > 1_000, "only {checked} weights were checked");
}

#[test]
fn steps_start_at_nothing_and_end_at_the_heaviest_weight_there_is() {
    let machine = steps(kg(2.5));
    let at = |wanted: Mass, pick| machine.load(wanted, pick).map(|loaded| loaded.weight());
    let near = |wanted: f64| machine.nearest(kg(wanted).mass()).weight();
    assert_eq!((near(101.0), near(102.0)), (kg(100.0), kg(102.5)));
    // Exactly between two: the lighter one.
    assert_eq!((near(1.25), near(3.75), near(101.25)), (kg(0.0), kg(2.5), kg(100.0)));
    assert_eq!(at(kg(100.0).mass(), Pick::Heavier), Some(kg(102.5)));
    assert_eq!(at(kg(100.0).mass(), Pick::Lighter), Some(kg(97.5)));
    assert_eq!(at(kg(101.0).mass(), Pick::Lighter), Some(kg(100.0)));
    // Nothing is the lightest weight, and there is nothing lighter.
    assert_eq!(at(Mass::ZERO, Pick::Nearest), Some(kg(0.0)));
    assert_eq!(at(Mass::ZERO, Pick::Lighter), None);
    assert_eq!(at(Mass::ZERO, Pick::Heavier), Some(kg(2.5)));
    // Below nothing, nothing is the nearest and the next heavier weight.
    for below in
        [Mass::from_nanograms(-1), Mass::ZERO - kg(2.5).mass(), Mass::ZERO - kg(30.0).mass()]
    {
        assert_eq!(at(below, Pick::Nearest), Some(kg(0.0)));
        assert_eq!(at(below, Pick::Heavier), Some(kg(0.0)));
        assert_eq!(at(below, Pick::Lighter), None);
    }
    // The heaviest is 10,000 kg. Far above it: that, and nothing heavier.
    let far = kg(10_000.0).mass() * 3;
    assert_eq!(at(far, Pick::Nearest), Some(kg(10_000.0)));
    assert_eq!(at(far, Pick::Lighter), Some(kg(10_000.0)));
    assert_eq!(at(far, Pick::Heavier), None);
    assert_eq!(at(kg(10_000.0).mass(), Pick::Heavier), None);
    assert_eq!(at(kg(10_000.0).mass(), Pick::Lighter), Some(kg(9_997.5)));
    assert_eq!(at(kg(9_999.0).mass(), Pick::Heavier), Some(kg(10_000.0)));
    // A step that does not divide 10,000: the last whole step.
    let threes = steps(kg(3.0));
    assert_eq!(threes.nearest(far).weight(), kg(9_999.0));
    assert_eq!(threes.nearest(kg(10_000.0).mass()).weight(), kg(9_999.0));
    assert_eq!(threes.load(kg(9_999.0).mass(), Pick::Heavier), None);
    assert_eq!(threes.load(kg(9_999.5).mass(), Pick::Lighter).unwrap().weight(), kg(9_999.0));
    // In pounds: 10,000 lb, and 100 kg is 220.462 lb.
    let pounds = steps(lb(5.0));
    assert_eq!(pounds.nearest(far).weight(), lb(10_000.0));
    assert_eq!(pounds.load(lb(10_000.0).mass(), Pick::Heavier), None);
    let hundred = pounds.nearest(kg(100.0).mass());
    assert_eq!((hundred.weight(), hundred.unit), (lb(220.0), WeightUnit::Lbs));
}

#[test]
fn a_step_must_weigh_something_and_is_stored_as_a_weight() {
    assert_eq!(Steps::new(kg(0.0)), Err(NoStep));
    assert_eq!(Steps::new(lb(0.0)), Err(NoStep));
    assert_eq!(NoStep.to_string(), "a step must weigh something");
    assert_eq!(steps(lb(2.5)).step(), lb(2.5));
    let json = serde_json::to_string(&steps(lb(2.5))).unwrap();
    assert_eq!(json, r#"{"value":2.5,"unit":"lbs"}"#);
    assert_eq!(serde_json::from_str::<Steps>(&json).unwrap(), steps(lb(2.5)));
    let error = serde_json::from_str::<Steps>(r#"{"value":0,"unit":"kg"}"#).unwrap_err();
    assert!(error.to_string().contains("a step must weigh something"), "{error}");
}

#[test]
fn equipment_gives_what_the_thing_inside_gives() {
    let plates =
        vec![PlateStock { plate: kg(20.0), pairs: 2 }, PlateStock { plate: lb(10.0), pairs: 1 }];
    let rack = Rack::new(kg(20.0), kg(0.0), plates.clone()).unwrap();
    let belt = Rack::with_sides(Sides::One, kg(0.0), kg(0.0), plates).unwrap();
    let dumbbells = Listed::range(kg(2.5), kg(50.0), kg(2.5)).unwrap();
    let mixed = listed(&[kg(10.0), lb(25.0)]);
    let machine = steps(lb(7.0));
    let all: [(Equipment, &dyn Loads); 5] = [
        (Equipment::Plates(rack.clone()), &rack),
        (Equipment::Plates(belt.clone()), &belt),
        (Equipment::Listed(dumbbells.clone()), &dumbbells),
        (Equipment::Listed(mixed.clone()), &mixed),
        (Equipment::Steps(machine), &machine),
    ];
    let mut differ = 0;
    for (equipment, inside) in &all {
        for wanted in (0..=40).map(|step| kg(2.4 * f64::from(step)).mass()) {
            for pick in [Pick::Nearest, Pick::Heavier, Pick::Lighter] {
                assert_eq!(
                    equipment.load(wanted, pick),
                    inside.load(wanted, pick),
                    "{equipment:?}"
                );
            }
            let nearest: Loaded = equipment.nearest(wanted);
            assert_eq!(nearest, inside.nearest(wanted), "{equipment:?}");
            // The kinds are not all the same: each gives its own answer somewhere.
            if nearest != all[0].1.nearest(wanted) {
                differ += 1;
            }
        }
    }
    assert!(differ > 100, "{differ}");
    // A rack through the trait is the rack.
    let wanted = kg(101.3).mass();
    assert_eq!(Loads::load(&rack, wanted, Pick::Heavier), rack.load(wanted, Pick::Heavier));
    assert_eq!(Loads::nearest(&rack, wanted), rack.nearest(wanted));
}

fn row(first: f64, last: f64, step: f64) -> Row {
    Row { first: kg(first), last: kg(last), step: kg(step) }
}

#[test]
fn weights_are_told_as_rows_and_the_rows_give_them_again() {
    let mut rack = Listed::range(kg(1.0), kg(10.0), kg(1.0)).unwrap().weights().to_vec();
    rack.extend(Listed::range(kg(12.5), kg(50.0), kg(2.5)).unwrap().weights());
    let rack = listed(&rack);
    assert_eq!(rack.rows(), [row(1.0, 10.0, 1.0), row(12.5, 50.0, 2.5)]);
    assert_eq!(Listed::of_rows(&rack.rows()).unwrap(), rack);
    // One missing in the middle, and one alone at the end.
    let gap = listed(&[5.0, 10.0, 20.0, 25.0, 30.0, 32.0].map(kg));
    assert_eq!(gap.rows(), [row(5.0, 10.0, 5.0), row(20.0, 30.0, 5.0), row(32.0, 32.0, 32.0)]);
    assert_eq!(Listed::of_rows(&gap.rows()).unwrap(), gap);
    // A row is in one unit: 5 kg, then 25 and 45 lb.
    let mixed = listed(&[kg(5.0), lb(25.0), lb(45.0)]);
    let pounds = Row { first: lb(25.0), last: lb(45.0), step: lb(20.0) };
    assert_eq!(mixed.rows(), [row(5.0, 5.0, 5.0), pounds]);
    assert_eq!(Listed::of_rows(&mixed.rows()).unwrap(), mixed);
}

#[test]
fn a_weight_in_two_rows_is_there_once() {
    let both = Listed::of_rows(&[row(10.0, 20.0, 2.0), row(5.0, 20.0, 5.0)]).unwrap();
    assert_eq!(both, listed(&[5.0, 10.0, 12.0, 14.0, 15.0, 16.0, 18.0, 20.0].map(kg)));
    assert_eq!(Listed::of_rows(&[]), Err(ListedError::Empty));
    assert_eq!(Listed::of_rows(&[row(10.0, 5.0, 1.0)]), Err(ListedError::Empty));
    let many = |rows: usize| Listed::of_rows(&vec![row(5.0, 10.0, 5.0); rows]);
    assert_eq!(many(40).unwrap(), listed(&[kg(5.0), kg(10.0)]));
    assert_eq!(many(41), Err(ListedError::TooMany));
}
