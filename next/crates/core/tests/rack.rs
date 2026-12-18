//! The rack must find the same load as trying every combination of plates.

use fittin_core::{Loaded, Mass, Pick, PlateStock, Rack, RackError, Weight, WeightUnit};

fn kg(value: f64) -> Weight {
    Weight::kg(value).unwrap()
}

fn lb(value: f64) -> Weight {
    Weight::lbs(value).unwrap()
}

fn rack(bar: Weight, collar: Weight, plates: &[(Weight, u32)]) -> Rack {
    let plates = plates.iter().map(|&(plate, pairs)| PlateStock { plate, pairs }).collect();
    Rack::new(bar, collar, plates).unwrap()
}

fn text(loaded: &Loaded) -> String {
    let plates: Vec<_> =
        loaded.per_side.iter().map(|(plate, count)| format!("{count} x {plate}")).collect();
    format!("{} = {}", loaded.total.to_weight(WeightUnit::Kg), plates.join(" + "))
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

/// Every load of a rack by plain enumeration: (total, plates per side).
fn every_load(rack: &Rack) -> Vec<(Mass, u32)> {
    let mut loads = vec![(rack.empty(), 0)];
    for stock in rack.plates() {
        let before = loads.clone();
        for used in 1..=stock.pairs {
            let added = stock.plate.mass() * (2 * i64::from(used));
            loads.extend(before.iter().map(|&(total, plates)| (total + added, plates + used)));
        }
    }
    loads
}

fn expected(loads: &[(Mass, u32)], wanted: Mass, pick: Pick) -> Option<(Mass, u32)> {
    let allowed = loads.iter().filter(|(total, _)| match pick {
        Pick::Nearest => true,
        Pick::Heavier => *total > wanted,
        Pick::Lighter => *total < wanted,
    });
    allowed
        .min_by_key(|&&(total, plates)| ((total - wanted).nanograms().abs(), total, plates))
        .copied()
}

#[test]
fn agrees_with_trying_every_combination() {
    let mut random = Random(20261218);
    let sizes_kg = [25.0, 20.0, 15.0, 10.0, 5.0, 2.5, 2.0, 1.5, 1.25, 1.0, 0.5, 0.25];
    let sizes_lb = [55.0, 45.0, 35.0, 25.0, 10.0, 5.0, 2.5, 1.25, 1.0];
    let mut checked = 0;
    for _ in 0..60 {
        let mut plates = Vec::new();
        for size in sizes_kg {
            if random.below(3) == 0 {
                plates.push((kg(size), 1 + random.below(3) as u32));
            }
        }
        for size in sizes_lb {
            if random.below(4) == 0 {
                plates.push((lb(size), 1 + random.below(3) as u32));
            }
        }
        let bar = if random.below(2) == 0 { kg(20.0) } else { lb(45.0) };
        let collar = [kg(0.0), kg(2.5), lb(0.5)][random.below(3) as usize];
        let rack = rack(bar, collar, &plates);
        let loads = every_load(&rack);
        for _ in 0..30 {
            // Half the time ask for a load that exists, to hit the ties and the edges.
            let wanted = if random.below(2) == 0 {
                loads[random.below(loads.len() as u64) as usize].0
            } else {
                Mass::from_f64(random.below(400_000) as f64 / 1000.0, WeightUnit::Kg).unwrap()
            };
            for pick in [Pick::Nearest, Pick::Heavier, Pick::Lighter] {
                let found = rack.load(wanted, pick);
                let found_as =
                    found.as_ref().map(|loaded| (loaded.total, loaded.plates_per_side()));
                assert_eq!(
                    found_as,
                    expected(&loads, wanted, pick),
                    "{pick:?} {wanted:?} on {rack:?}"
                );
                if let Some(loaded) = found {
                    // The plates shown are in stock and add up to the total shown.
                    let mut total = rack.empty();
                    for (plate, count) in &loaded.per_side {
                        let stock = rack.plates().iter().find(|s| s.plate == *plate).unwrap();
                        assert!(*count >= 1 && *count <= stock.pairs, "{}", text(&loaded));
                        total = total + plate.mass() * (2 * i64::from(*count));
                    }
                    assert_eq!(total, loaded.total, "{}", text(&loaded));
                    assert!(loaded.per_side.windows(2).all(|w| w[0].0.mass() > w[1].0.mass()));
                    checked += 1;
                }
            }
        }
    }
    assert!(checked > 4_500, "only {checked} loads were checked");
}

#[test]
fn rounds_once_to_what_the_plates_allow() {
    // The spec's example: 101.3 kg with 1.25 kg as the smallest plate.
    let standard = Rack::standard_kg();
    assert_eq!(
        text(&standard.nearest(kg(101.3).mass())),
        "102.5 kg = 1 x 25 kg + 1 x 15 kg + 1 x 1.25 kg"
    );
    assert_eq!(text(&standard.nearest(kg(101.2).mass())), "100 kg = 1 x 25 kg + 1 x 15 kg");
    // Exactly between two loads: the lighter one.
    assert_eq!(text(&standard.nearest(kg(101.25).mass())), "100 kg = 1 x 25 kg + 1 x 15 kg");
    // Audit B9. A 60 kg max at 85%, then a set at 80%: 40.8 kg, so 40 kg. 1.x rounded the
    // 51 kg in between to 50 first and prescribed 80% of that.
    let once = Mass::from_f64(60.0 * 0.85 * 0.8, WeightUnit::Kg).unwrap();
    assert_eq!(standard.nearest(once).total, kg(40.0).mass());
}

#[test]
fn fractional_plates_and_collars_count() {
    let home = rack(
        kg(20.0),
        kg(2.5),
        &[
            (kg(25.0), 4),
            (kg(10.0), 1),
            (kg(5.0), 1),
            (kg(2.5), 1),
            (kg(1.25), 1),
            (kg(0.5), 1),
            (kg(0.25), 1),
        ],
    );
    assert_eq!(home.empty(), kg(25.0).mass());
    assert_eq!(
        text(&home.nearest(kg(101.0).mass())),
        "101 kg = 1 x 25 kg + 1 x 10 kg + 1 x 2.5 kg + 1 x 0.5 kg"
    );
    assert_eq!(
        text(&home.nearest(kg(100.6).mass())),
        "100.5 kg = 1 x 25 kg + 1 x 10 kg + 1 x 2.5 kg + 1 x 0.25 kg"
    );
    // Nothing lighter than the bar with its collars.
    assert_eq!(text(&home.nearest(kg(10.0).mass())), "25 kg = ");
    assert_eq!(home.load(kg(25.0).mass(), Pick::Lighter), None);
    assert_eq!(home.load(kg(25.1).mass(), Pick::Lighter).unwrap().total, kg(25.0).mass());
}

#[test]
fn limited_stock_changes_the_answer() {
    // One pair of 20s and no 10s: 100 kg cannot be 20 + 20 per side.
    let small = rack(kg(20.0), kg(0.0), &[(kg(20.0), 1), (kg(15.0), 1), (kg(5.0), 2)]);
    assert_eq!(text(&small.nearest(kg(100.0).mass())), "100 kg = 1 x 20 kg + 1 x 15 kg + 1 x 5 kg");
    assert_eq!(text(&small.nearest(kg(106.0).mass())), "110 kg = 1 x 20 kg + 1 x 15 kg + 2 x 5 kg");
    // Exactly between 100 and 110: the lighter one.
    assert_eq!(small.nearest(kg(105.0).mass()).total, kg(100.0).mass());
    // Also when the lighter one needs more plates: 5 + 2.5 per side, not one 10.
    let tie = rack(kg(20.0), kg(0.0), &[(kg(10.0), 1), (kg(5.0), 1), (kg(2.5), 1)]);
    assert_eq!(text(&tie.nearest(kg(37.5).mass())), "35 kg = 1 x 5 kg + 1 x 2.5 kg");
    // The heaviest load is all the plates.
    assert_eq!(small.nearest(kg(500.0).mass()).total, kg(110.0).mass());
    assert_eq!(small.load(kg(110.0).mass(), Pick::Heavier), None);
    // Of two ways to make 70 kg, the one with fewer plates: 20 + 5, not 15 + 5 + 5.
    assert_eq!(text(&small.nearest(kg(70.0).mass())), "70 kg = 1 x 20 kg + 1 x 5 kg");
    // The same when both ways use plates 1 and 3 by weight, which are searched together.
    let pairs = rack(kg(20.0), kg(0.0), &[(kg(5.0), 1), (kg(4.0), 1), (kg(2.5), 2)]);
    assert_eq!(text(&pairs.nearest(kg(30.0).mass())), "30 kg = 1 x 5 kg");
}

#[test]
fn a_kilogram_bar_with_pound_plates_is_exact() {
    let mixed =
        rack(kg(20.0), kg(0.0), &[(lb(45.0), 3), (lb(25.0), 1), (lb(10.0), 1), (kg(2.5), 1)]);
    let loaded = mixed.nearest(kg(100.0).mass());
    assert_eq!(text(&loaded), "101.647 kg = 2 x 45 lb");
    assert_eq!(loaded.total.nanograms(), 101_646_626_600_000);
    assert_eq!(loaded.total.to_weight(WeightUnit::Lbs).to_string(), "224.092 lb");
    // With the 2.5 kg plates as well: 20 kg + 2 x (90 lb + 2.5 kg).
    let heavier = mixed.load(loaded.total, Pick::Heavier).unwrap();
    assert_eq!(text(&heavier), "106.647 kg = 2 x 45 lb + 1 x 2.5 kg");
}

#[test]
fn steps_go_to_the_next_real_load() {
    let standard = Rack::standard_lb();
    let up = |from: f64| {
        standard.load(lb(from).mass(), Pick::Heavier).unwrap().total.to_weight(WeightUnit::Lbs)
    };
    let down = |from: f64| {
        standard.load(lb(from).mass(), Pick::Lighter).unwrap().total.to_weight(WeightUnit::Lbs)
    };
    assert_eq!((up(225.0), down(225.0)), (lb(230.0), lb(220.0)));
    assert_eq!((up(226.0), down(226.0)), (lb(230.0), lb(225.0)));
    // Audit B14: 300 lb showed plates for 295 after a round trip through kilograms.
    let through_kg = lb(300.0).mass().to_weight(WeightUnit::Kg).mass();
    assert_eq!(standard.nearest(through_kg).total, lb(300.0).mass());
}

#[test]
fn the_standard_racks_make_every_usual_step() {
    let kg_rack = Rack::standard_kg();
    for step in 0..=243 {
        let wanted = kg(20.0 + 2.5 * f64::from(step));
        assert_eq!(kg_rack.nearest(wanted.mass()).total, wanted.mass(), "{wanted}");
    }
    assert_eq!(kg_rack.nearest(kg(700.0).mass()).total, kg(627.5).mass());
    let lb_rack = Rack::standard_lb();
    for step in 0..=215 {
        let wanted = lb(45.0 + 5.0 * f64::from(step));
        assert_eq!(lb_rack.nearest(wanted.mass()).total, wanted.mass(), "{wanted}");
    }
    assert_eq!(lb_rack.nearest(lb(2000.0).mass()).total, lb(1120.0).mass());
}

#[test]
fn bad_racks_are_refused() {
    let plates = |list: &[(Weight, u32)]| {
        list.iter().map(|&(plate, pairs)| PlateStock { plate, pairs }).collect()
    };
    let new = |bar, list: &[(Weight, u32)]| Rack::new(bar, kg(0.0), plates(list)).map(|_| ());
    assert_eq!(new(kg(0.0), &[]), Err(RackError::NoBar));
    assert_eq!(new(kg(20.0), &[(kg(0.0), 1)]), Err(RackError::WeightlessPlate));
    assert_eq!(new(kg(20.0), &[(kg(5.0), 1), (kg(5.0), 2)]), Err(RackError::DuplicatePlate));
    assert_eq!(new(kg(20.0), &[(kg(5.0), 61)]), Err(RackError::TooManyPlates));
    assert_eq!(new(kg(20.0), &[(kg(5.0), 60)]), Ok(()));
    let sizes = |n: u32| (1..=n).map(|i| (kg(f64::from(i)), 1)).collect::<Vec<_>>();
    assert_eq!(new(kg(20.0), &sizes(16)), Ok(()));
    assert_eq!(new(kg(20.0), &sizes(17)), Err(RackError::TooManyPlates));
    // Sixteen sizes with sixty pairs each are more combinations than a search should list.
    let huge: Vec<_> =
        (1..=16).map(|i| (kg(f64::from(i) + 0.001 * f64::from(i * i)), 60)).collect();
    assert_eq!(new(kg(20.0), &huge), Err(RackError::TooManyPlates));
    // The limit is 200,000 totals per half. Plates 1, 3, 5 and 7 by weight are one half:
    // 10 x 10 x 40 x 50 totals is allowed, one more pair of the lightest is not.
    let at_limit = |lightest| {
        [
            (kg(20.0), 9),
            (kg(10.0), 1),
            (kg(2.0), 9),
            (kg(1.0), 1),
            (kg(0.05), 39),
            (kg(0.01), 1),
            (kg(0.001), lightest),
        ]
    };
    assert_eq!(new(kg(20.0), &at_limit(49)), Ok(()));
    assert_eq!(new(kg(20.0), &at_limit(50)), Err(RackError::TooManyPlates));
    // A size with no pairs is simply not there.
    let rack = Rack::new(kg(20.0), kg(0.0), plates(&[(kg(5.0), 0), (kg(10.0), 2)])).unwrap();
    assert_eq!(rack.plates(), &[PlateStock { plate: kg(10.0), pairs: 2 }]);
    assert_eq!((rack.bar(), rack.collar_each()), (kg(20.0), kg(0.0)));
}

#[test]
fn json_round_trip_and_validation() {
    let mixed = rack(kg(20.0), lb(0.5), &[(lb(45.0), 3), (kg(2.5), 1)]);
    let json = serde_json::to_string(&mixed).unwrap();
    assert_eq!(
        json,
        r#"{"bar":{"value":20.0,"unit":"kg"},"collarEach":{"value":0.5,"unit":"lbs"},"plates":[{"plate":{"value":45.0,"unit":"lbs"},"pairs":3},{"plate":{"value":2.5,"unit":"kg"},"pairs":1}]}"#
    );
    let back: Rack = serde_json::from_str(&json).unwrap();
    assert_eq!(back, mixed);
    assert_eq!(back.nearest(kg(100.0).mass()), mixed.nearest(kg(100.0).mass()));
    assert_ne!(mixed, Rack::standard_kg());
    let error = serde_json::from_str::<Rack>(&json.replace("20.0", "0.0")).unwrap_err();
    assert!(error.to_string().contains("the bar must weigh something"), "{error}");
}
