//! From a max to the bar: `fittin_core::load` (design D4 of openspec/changes/fittin-2-0).

use fittin_core::load::chart;
use fittin_core::{
    Mass, OneRepMax, OutsideChart, Rack, Ratio, Rpe, TrainingMax, Weight, WeightUnit, Why,
    WorkingLoad, rpe_load_fraction,
};

fn kg(value: f64) -> Weight {
    Weight::kg(value).unwrap()
}

fn lbs(value: f64) -> Weight {
    Weight::lbs(value).unwrap()
}

fn pct(percent: f64) -> Ratio {
    Ratio::percent(percent).unwrap()
}

fn rpe(value: f64) -> Rpe {
    Rpe::new(value).unwrap()
}

#[test]
fn a_ratio_is_exact_to_a_millionth_and_refuses_what_is_not_a_share() {
    assert_eq!(pct(92.5).millionths(), 925_000);
    assert_eq!(pct(0.0).millionths(), 0);
    assert_eq!(pct(1000.0).millionths(), 10_000_000);
    assert_eq!(pct(100.0), Ratio::ONE);
    assert_eq!(Ratio::fraction(0.7), Some(pct(70.0)));
    assert_eq!(Ratio::fraction(0.925), Some(pct(92.5)));
    assert_eq!(pct(33.33333).millionths(), 333_333);
    assert_eq!(pct(92.5).as_percent(), 92.5);
    for bad in [f64::NAN, f64::INFINITY, -0.001, 1000.001, -50.0] {
        assert_eq!(Ratio::percent(bad), None, "{bad}");
    }
    assert_eq!(Ratio::fraction(10.001), None);
    assert!(pct(80.0) < pct(80.5));

    assert_eq!(Ratio::from_millionths(925_000), Some(pct(92.5)));
    assert_eq!(Ratio::from_millionths(10_000_000), Some(pct(1000.0)));
    assert_eq!(Ratio::from_millionths(10_000_001), None);
    assert_eq!(pct(90.0).rest(), Some(pct(10.0)));
    assert_eq!(pct(100.0).rest(), Some(pct(0.0)));
    assert_eq!(pct(0.0).rest(), Some(Ratio::ONE));
    assert_eq!(pct(100.0001).rest(), None);
}

#[test]
fn a_ratio_prints_without_needless_zeros() {
    let printed = [(92.5, "92.5%"), (100.0, "100%"), (0.0, "0%"), (33.3333, "33.3333%")];
    for (percent, text) in printed {
        assert_eq!(pct(percent).to_string(), text);
    }
    assert_eq!(pct(0.0001).to_string(), "0.0001%");
    assert_eq!(pct(7.05).to_string(), "7.05%");
    assert_eq!(pct(120.0).to_string(), "120%");
}

#[test]
fn a_share_of_a_mass_rounds_to_the_nearest_nanogram() {
    let ng = Mass::from_nanograms;
    assert_eq!(Ratio::ONE.of(ng(123_456_789)), ng(123_456_789));
    assert_eq!(pct(0.0).of(ng(123_456_789)), Mass::ZERO);
    assert_eq!(pct(50.0).of(ng(3)), ng(2), "1.5 rounds away from zero");
    assert_eq!(pct(50.0).of(ng(1)), ng(1), "0.5 rounds away from zero");
    assert_eq!(pct(0.0001).of(ng(1_499_999)), ng(1));
    assert_eq!(pct(0.0001).of(ng(1_500_000)), ng(2));
    assert_eq!(pct(50.0).of(ng(-3)), ng(-2));
    assert_eq!(pct(92.5).of(kg(200.0).mass()), kg(185.0).mass());
    // The heaviest weight times the largest share still fits.
    assert_eq!(pct(1000.0).of(kg(10_000.0).mass()).nanograms(), 100_000_000_000_000_000);
}

#[test]
fn rpe_takes_whole_and_half_steps_from_1_to_10_only() {
    for halves in 2..=20 {
        let value = f64::from(halves) / 2.0;
        assert_eq!(Rpe::new(value).map(Rpe::value), Some(value));
    }
    for bad in [0.0, 0.5, 10.5, 11.0, 8.2, 8.25, 9.99, -8.0, f64::NAN, f64::INFINITY] {
        assert_eq!(Rpe::new(bad), None, "{bad}");
    }
    assert_eq!(Rpe::MAX, rpe(10.0));
    assert!(rpe(8.5) > rpe(8.0));
    assert_eq!(
        [rpe(8.0), rpe(8.5), rpe(10.0), rpe(1.0)].map(|r| r.to_string()),
        ["8", "8.5", "10", "1"]
    );
}

#[test]
fn inside_the_printed_chart_every_value_is_the_one_1_x_used() {
    let mut checked = 0;
    for reps in 1..=12 {
        for halves in 13..=20 {
            let value = f64::from(halves) / 2.0;
            let old = (rpe_load_fraction(i64::from(reps), value) * 1_000_000.0).round() as u32;
            assert_eq!(
                chart(reps, rpe(value)).map(Ratio::millionths),
                Some(old),
                "{reps} @ {value}"
            );
            checked += 1;
        }
    }
    assert_eq!(checked, 96);
}

#[test]
fn outside_the_printed_chart_reps_left_count_like_reps_done() {
    // 5 reps with 4 left is as heavy as 9 reps with none left.
    assert_eq!(chart(5, rpe(6.0)), chart(9, rpe(10.0)));
    assert_eq!(chart(5, rpe(6.0)), Some(pct(76.2)));
    // 14 reps to failure is as heavy as 12 reps with 2 left.
    assert_eq!(chart(14, rpe(10.0)), chart(12, rpe(8.0)));
    assert_eq!(chart(14, rpe(10.0)), Some(pct(62.6)));
    assert_eq!(chart(1, rpe(1.0)), chart(10, rpe(10.0)));
    assert_eq!(chart(1, rpe(10.0)), Some(Ratio::ONE));
}

#[test]
fn beyond_the_chart_there_is_no_answer_instead_of_the_edge_value() {
    assert_eq!(chart(15, rpe(9.5)), Some(pct(58.6)), "the last value");
    assert_eq!(chart(16, rpe(10.0)), None);
    assert_eq!(chart(15, rpe(9.0)), None);
    assert_eq!(chart(12, rpe(6.0)), None);
    assert_eq!(chart(0, rpe(10.0)), None);
    assert_eq!(chart(0, rpe(1.0)), None);
    assert_eq!(chart(u32::MAX, rpe(10.0)), None);
    assert_eq!(chart(u32::MAX / 2 + 1, rpe(1.0)), None);

    let max = OneRepMax::new(kg(200.0));
    let refused = max.at_rpe(20, rpe(10.0)).unwrap_err();
    assert_eq!(refused, OutsideChart { reps: 20, rpe: rpe(10.0) });
    assert_eq!(refused.to_string(), "the RPE chart does not cover 20 reps at RPE 10");
}

#[test]
fn more_reps_or_more_left_in_the_tank_always_means_lighter() {
    for reps in 1..=15 {
        for halves in 2..=20 {
            let here = chart(reps, Rpe::new(f64::from(halves) / 2.0).unwrap());
            let more_reps = chart(reps + 1, Rpe::new(f64::from(halves) / 2.0).unwrap());
            if let (Some(here), Some(more)) = (here, more_reps) {
                assert!(more < here, "{reps} reps, {halves} halves");
            }
            if halves > 2 {
                let easier = chart(reps, Rpe::new(f64::from(halves - 1) / 2.0).unwrap());
                if let (Some(here), Some(easier)) = (here, easier) {
                    assert!(easier < here, "{reps} reps, {halves} halves");
                }
            }
        }
    }
}

#[test]
fn a_percentage_of_a_training_max_explains_itself() {
    let max = TrainingMax::new(kg(200.0));
    assert_eq!(max.weight(), kg(200.0));
    let load = max.percent(pct(92.5));
    assert_eq!(load.exact(), kg(185.0).mass());
    assert_eq!(load.unit(), WeightUnit::Kg);
    assert_eq!(load.why(), Why::PercentOfTrainingMax { share: pct(92.5), max: kg(200.0) });

    let suggestion = load.on(&Rack::standard_kg());
    assert_eq!(suggestion.total(), kg(185.0));
    assert_eq!(suggestion.rounding(), Mass::ZERO);
    assert_eq!(suggestion.to_string(), "92.5% of 200 kg training max = 185 kg");
}

#[test]
fn a_percentage_of_a_one_rep_max_is_rounded_once_at_the_rack() {
    let max = OneRepMax::new(kg(137.5));
    assert_eq!(max.weight(), kg(137.5));
    let load = max.percent(pct(85.0));
    assert_eq!(load.exact(), kg(116.875).mass());
    assert_eq!(load.why(), Why::PercentOfOneRepMax { share: pct(85.0), max: kg(137.5) });
    let suggestion = load.on(&Rack::standard_kg());
    assert_eq!(suggestion.total(), kg(117.5));
    assert_eq!(suggestion.rounding(), kg(0.625).mass());
    assert_eq!(
        suggestion.to_string(),
        "85% of 137.5 kg one-rep max = 116.875 kg, loaded as 117.5 kg"
    );
}

/// Audit B9: 1.x rounded the training max and then the load. 60 kg x 85% x 80% is 40.8 kg.
#[test]
fn a_chain_of_percentages_keeps_full_precision_until_the_rack() {
    let training_max = OneRepMax::new(kg(60.0)).training_max(pct(85.0));
    assert_eq!(training_max, TrainingMax::new(kg(51.0)));
    let suggestion = training_max.percent(pct(80.0)).on(&Rack::standard_kg());
    assert_eq!(suggestion.load.exact(), kg(40.8).mass());
    assert_eq!(suggestion.total(), kg(40.0));
    assert_eq!(suggestion.rounding(), Mass::ZERO - kg(0.8).mass());
    assert_eq!(suggestion.to_string(), "80% of 51 kg training max = 40.8 kg, loaded as 40 kg");

    assert_eq!(OneRepMax::new(kg(187.5)).training_max(pct(90.0)).weight(), kg(168.75));
    assert_eq!(OneRepMax::new(lbs(315.0)).training_max(pct(90.0)).weight(), lbs(283.5));
    // To the thousandth of the max's own unit.
    assert_eq!(OneRepMax::new(lbs(100.0)).training_max(pct(33.3333)).weight(), lbs(33.333));
}

/// Audit B3: a load that came from an RPE has no way to take an RPE again.
#[test]
fn an_rpe_turns_a_one_rep_max_into_a_working_load() {
    let max = OneRepMax::new(kg(100.0));
    let load = max.at_rpe(8, rpe(8.0)).unwrap();
    assert_eq!(load.exact(), kg(73.9).mass());
    assert_eq!(load.why(), Why::Rpe { reps: 8, rpe: rpe(8.0), share: pct(73.9), max: kg(100.0) });
    let suggestion = load.on(&Rack::standard_kg());
    assert_eq!(suggestion.total(), kg(75.0));
    assert_eq!(
        suggestion.to_string(),
        "8 reps at RPE 8 is 73.9% of 100 kg one-rep max = 73.9 kg, loaded as 75 kg"
    );
    assert_eq!(max.at_rpe(1, rpe(10.0)).unwrap().exact(), kg(100.0).mass());
    assert_eq!(max.at_rpe(3, rpe(8.5)).unwrap().exact(), kg(87.8).mass());
}

/// Audit B2: a 225 lb start weight stays 225 lb, and a kg gym loads the nearest kg weight.
#[test]
fn a_fixed_weight_keeps_its_unit_and_is_loaded_in_the_units_of_the_gym() {
    let load = WorkingLoad::fixed(lbs(225.0));
    assert_eq!(
        (load.exact(), load.unit(), load.why()),
        (lbs(225.0).mass(), WeightUnit::Lbs, Why::Fixed)
    );

    let in_lb_gym = load.on(&Rack::standard_lb());
    assert_eq!(in_lb_gym.total(), lbs(225.0));
    assert_eq!(in_lb_gym.loaded.per_side, [(lbs(45.0), 2)]);
    assert_eq!(in_lb_gym.to_string(), "225 lb");

    let in_kg_gym = load.on(&Rack::standard_kg());
    assert_eq!(in_kg_gym.total(), kg(102.5));
    assert_eq!(in_kg_gym.rounding(), kg(102.5).mass() - lbs(225.0).mass());
    assert_eq!(in_kg_gym.rounding().nanograms(), 441_716_750_000);
    assert_eq!(in_kg_gym.to_string(), "225 lb, loaded as 102.5 kg");

    // The same mass in the other unit is said in both, even when nothing was rounded.
    let hundred = WorkingLoad::fixed(kg(102.5)).on(&Rack::standard_kg());
    assert_eq!(hundred.to_string(), "102.5 kg");
}

#[test]
fn a_back_off_is_a_share_of_the_top_set_lifted_today() {
    let load = WorkingLoad::percent_of_top_set(kg(182.5), pct(90.0));
    assert_eq!(load.exact(), kg(164.25).mass());
    assert_eq!(load.unit(), WeightUnit::Kg);
    assert_eq!(load.why(), Why::PercentOfTopSet { share: pct(90.0), top_set: kg(182.5) });
    let suggestion = load.on(&Rack::standard_kg());
    assert_eq!(suggestion.total(), kg(165.0));
    assert_eq!(suggestion.to_string(), "90% of the 182.5 kg top set = 164.25 kg, loaded as 165 kg");
}

#[test]
fn a_step_moves_the_last_weight_up_or_down_and_never_below_nothing() {
    let rack = Rack::standard_kg();
    let up = WorkingLoad::step(kg(100.0), kg(2.5), true);
    assert_eq!(up.exact(), kg(102.5).mass());
    assert_eq!(up.why(), Why::Step { last: kg(100.0), by: kg(2.5), heavier: true });
    assert_eq!(up.on(&rack).to_string(), "100 kg last time + 2.5 kg = 102.5 kg");

    let down = WorkingLoad::step(kg(100.0), kg(10.0), false);
    assert_eq!(down.exact(), kg(90.0).mass());
    assert_eq!(down.on(&rack).to_string(), "100 kg last time - 10 kg = 90 kg");

    let floor = WorkingLoad::step(kg(5.0), kg(10.0), false);
    assert_eq!(floor.exact(), Mass::ZERO);
    assert_eq!(floor.on(&rack).to_string(), "5 kg last time - 10 kg = 0 kg, loaded as 20 kg");

    // The step may be in another unit; the load stays in the unit of the last weight.
    let mixed = WorkingLoad::step(lbs(225.0), kg(2.5), true);
    assert_eq!(mixed.unit(), WeightUnit::Lbs);
    assert_eq!(mixed.exact(), lbs(225.0).mass() + kg(2.5).mass());
    assert_eq!(mixed.exact().to_weight(WeightUnit::Lbs), lbs(230.512));
}

#[test]
fn a_share_of_the_working_weight_says_which_weight_it_comes_from() {
    let rack = Rack::standard_kg();
    let whole = WorkingLoad::percent_of_working(kg(102.5), Ratio::ONE);
    assert_eq!(whole.exact(), kg(102.5).mass());
    assert_eq!(whole.why(), Why::PercentOfWorking { share: Ratio::ONE, working: kg(102.5) });
    assert_eq!(whole.on(&rack).to_string(), "102.5 kg working weight");

    let lighter = WorkingLoad::percent_of_working(kg(102.5), pct(60.0));
    assert_eq!(lighter.exact(), kg(61.5).mass());
    assert_eq!(lighter.unit(), WeightUnit::Kg);
    assert_eq!(
        lighter.on(&rack).to_string(),
        "60% of the 102.5 kg working weight = 61.5 kg, loaded as 62.5 kg"
    );

    // A working weight the rack cannot make is said as it is, then as it is loaded.
    let odd = WorkingLoad::percent_of_working(lbs(226.0), Ratio::ONE);
    assert_eq!(odd.unit(), WeightUnit::Lbs);
    assert_eq!(odd.on(&Rack::standard_lb()).to_string(), "226 lb working weight, loaded as 225 lb");
}

/// Small, fast and repeatable.
struct Random(u64);

impl Random {
    fn below(&mut self, limit: u64) -> u64 {
        self.0 ^= self.0 << 13;
        self.0 ^= self.0 >> 7;
        self.0 ^= self.0 << 17;
        self.0 % limit
    }
}

#[test]
fn every_suggestion_can_be_loaded_and_is_within_half_a_step_of_the_exact_load() {
    let mut random = Random(0x2545_F491_4F6C_DD1D);
    let (kg_rack, lb_rack) = (Rack::standard_kg(), Rack::standard_lb());
    for _ in 0..2_000 {
        let max = if random.below(2) == 0 {
            kg(40.0 + random.below(260_000) as f64 / 1000.0)
        } else {
            lbs(90.0 + random.below(570_000) as f64 / 1000.0)
        };
        let share = Ratio::percent(40.0 + random.below(65_0000) as f64 / 10_000.0).unwrap();
        let load = TrainingMax::new(max).percent(share);
        for (rack, half_step) in [(&kg_rack, kg(1.25)), (&lb_rack, lbs(2.5))] {
            let suggestion = load.on(rack);
            let plates: Mass = suggestion
                .loaded
                .per_side
                .iter()
                .fold(Mass::ZERO, |sum, &(plate, count)| sum + plate.mass() * i64::from(count));
            assert_eq!(rack.bar().mass() + plates * 2, suggestion.loaded.total, "{suggestion}");
            assert_eq!(suggestion.total().mass(), suggestion.loaded.total, "{suggestion}");
            assert_eq!(suggestion.total().unit(), rack.bar().unit());
            if load.exact() >= rack.bar().mass() {
                let off = suggestion.rounding().nanograms().abs();
                assert!(off <= half_step.mass().nanograms(), "{suggestion}: off by {off} ng");
            } else {
                assert_eq!(suggestion.loaded.per_side, [], "{suggestion}");
            }
        }
    }
}

#[test]
fn ratios_and_rpe_are_stored_as_plain_numbers_and_checked_when_read() {
    assert_eq!(serde_json::to_string(&pct(92.5)).unwrap(), "92.5");
    assert_eq!(serde_json::to_string(&rpe(8.5)).unwrap(), "8.5");
    assert_eq!(serde_json::from_str::<Ratio>("92.5").unwrap(), pct(92.5));
    assert_eq!(serde_json::from_str::<Rpe>("8").unwrap(), rpe(8.0));
    assert!(
        serde_json::from_str::<Ratio>("-1")
            .unwrap_err()
            .to_string()
            .contains("-1 is not a percentage")
    );
    assert!(
        serde_json::from_str::<Rpe>("8.2").unwrap_err().to_string().contains("8.2 is not an RPE")
    );
    // Every value that can be held comes back the same.
    for millionths in (0..=10_000_000).step_by(997) {
        let ratio = Ratio::percent(f64::from(millionths) / 10_000.0).unwrap();
        assert_eq!(ratio.millionths(), millionths);
        let stored = serde_json::to_string(&ratio).unwrap();
        assert_eq!(serde_json::from_str::<Ratio>(&stored).unwrap(), ratio, "{stored}");
    }
}
