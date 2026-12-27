//! The rack must find the same load as trying every combination of plates.

use fittin_core::{Loaded, Mass, Pick, PlateStock, Rack, RackError, Sides, Weight, WeightUnit};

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

/// A dip belt, a landmine, a loading pin: all plates in one place.
fn one_sided(bar: Weight, collar: Weight, plates: &[(Weight, u32)]) -> Rack {
    let plates = plates.iter().map(|&(plate, pairs)| PlateStock { plate, pairs }).collect();
    Rack::with_sides(Sides::One, bar, collar, plates).unwrap()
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

/// How many places take plates, and how many plates of a size fit on one of them.
fn places(rack: &Rack, pairs: u32) -> (i64, u32) {
    match rack.sides() {
        // One plate of each pair on each side.
        Sides::Both => (2, pairs),
        // Both plates of each pair on the only place.
        Sides::One => (1, 2 * pairs),
    }
}

/// Every load of a rack by plain enumeration: (total, plates per side). Of two ways to
/// make the same total, only the one with fewer plates is kept.
fn every_load(rack: &Rack) -> Vec<(Mass, u32)> {
    let (sides, _) = places(rack, 0);
    let empty = rack.bar().mass() + rack.collar_each().mass() * sides;
    let mut loads = vec![(empty, 0)];
    for stock in rack.plates() {
        let before = loads.clone();
        for used in 1..=places(rack, stock.pairs).1 {
            let added = stock.plate.mass() * (sides * i64::from(used));
            loads.extend(before.iter().map(|&(total, plates)| (total + added, plates + used)));
        }
        loads.sort();
        loads.dedup_by_key(|(total, _)| *total);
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
    let mut one_sided_checked = 0;
    for round in 0..90 {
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
        // A bar, or a machine where only the plates count.
        let bar = [kg(20.0), lb(45.0), kg(0.0), lb(0.0)][random.below(4) as usize];
        let collar = [kg(0.0), kg(2.5), lb(0.5)][random.below(3) as usize];
        // Every third rack has one place for all plates.
        let rack = if round % 3 == 2 {
            one_sided(bar, collar, &plates)
        } else {
            rack(bar, collar, &plates)
        };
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
                    let mut total = loads[0].0;
                    for (plate, count) in &loaded.per_side {
                        let stock = rack.plates().iter().find(|s| s.plate == *plate).unwrap();
                        let (sides, most) = places(&rack, stock.pairs);
                        assert!(*count >= 1 && *count <= most, "{}", text(&loaded));
                        total = total + plate.mass() * (sides * i64::from(*count));
                    }
                    assert_eq!(total, loaded.total, "{}", text(&loaded));
                    assert!(loaded.per_side.windows(2).all(|w| w[0].0.mass() > w[1].0.mass()));
                    // Said in the unit of the bar, even when the bar weighs nothing.
                    assert_eq!(loaded.unit, bar.unit());
                    assert_eq!(loaded.weight(), loaded.total.to_weight(bar.unit()));
                    checked += 1;
                    if rack.sides() == Sides::One {
                        one_sided_checked += 1;
                    }
                }
            }
        }
    }
    assert!(checked > 6_500, "only {checked} loads were checked");
    assert!(one_sided_checked > 2_000, "only {one_sided_checked} one-sided loads were checked");
}

#[test]
fn one_place_for_all_plates_uses_both_plates_of_a_pair() {
    // A dip belt that weighs nothing: one pair of 20s, one of 10s, one of 5s.
    let belt = one_sided(kg(0.0), kg(0.0), &[(kg(20.0), 1), (kg(10.0), 1), (kg(5.0), 1)]);
    assert_eq!((belt.sides(), belt.empty()), (Sides::One, Mass::ZERO));
    // 45 kg is two 20s and a 5: impossible on a bar with the same plates.
    assert_eq!(text(&belt.nearest(kg(45.0).mass())), "45 kg = 2 x 20 kg + 1 x 5 kg");
    assert_eq!(belt.nearest(kg(45.0).mass()).plates_per_side(), 3);
    let bar = rack(kg(0.0), kg(0.0), &[(kg(20.0), 1), (kg(10.0), 1), (kg(5.0), 1)]);
    assert_eq!(text(&bar.nearest(kg(45.0).mass())), "40 kg = 1 x 20 kg");
    // Every 5 kg up to all six plates, then nothing heavier.
    for step in 0..=14 {
        let wanted = kg(5.0 * f64::from(step)).mass();
        assert_eq!(belt.nearest(wanted).total, wanted);
    }
    assert_eq!(belt.nearest(kg(100.0).mass()).total, kg(70.0).mass());
    assert_eq!(belt.load(kg(70.0).mass(), Pick::Heavier), None);
    // Nothing on the belt is the lightest load, and nothing is lighter.
    assert_eq!(text(&belt.nearest(kg(2.4).mass())), "0 kg = ");
    assert_eq!(belt.load(Mass::ZERO, Pick::Lighter), None);
    assert_eq!(belt.load(Mass::ZERO, Pick::Heavier).unwrap().total, kg(5.0).mass());

    // A landmine: a 20 kg bar with one collar of 2.5 kg.
    let landmine = one_sided(kg(20.0), kg(2.5), &[(kg(10.0), 2), (kg(2.5), 2)]);
    assert_eq!(landmine.empty(), kg(22.5).mass());
    assert_eq!(text(&landmine.nearest(kg(50.0).mass())), "50 kg = 2 x 10 kg + 3 x 2.5 kg");
    assert_eq!(text(&landmine.nearest(kg(80.0).mass())), "72.5 kg = 4 x 10 kg + 4 x 2.5 kg");
    // Exactly between 25 and 27.5: the lighter one.
    assert_eq!(landmine.nearest(kg(26.25).mass()).total, kg(25.0).mass());
    // The same plates loaded the other way are another rack.
    assert_ne!(landmine, rack(kg(20.0), kg(2.5), &[(kg(10.0), 2), (kg(2.5), 2)]));
    assert_eq!(landmine, landmine.clone());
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
    // Of two ways with as many plates, the heavier plates: 25 + 15, not 20 + 20; also when
    // the sizes are searched in different halves, 25 + 25 + 10 and not 20 + 20 + 20.
    let full = rack(
        kg(20.0),
        kg(0.0),
        &[(kg(25.0), 4), (kg(20.0), 4), (kg(15.0), 1), (kg(10.0), 2), (kg(1.25), 1)],
    );
    assert_eq!(text(&full.nearest(kg(100.0).mass())), "100 kg = 1 x 25 kg + 1 x 15 kg");
    assert_eq!(
        text(&full.nearest(kg(142.5).mass())),
        "142.5 kg = 2 x 25 kg + 1 x 10 kg + 1 x 1.25 kg"
    );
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
    // What carries the plates may weigh nothing: a machine where only the plates count.
    assert_eq!(new(kg(0.0), &[]), Ok(()));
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
    assert_eq!(rack.sides(), Sides::Both);
}

#[test]
fn bad_one_sided_racks_are_refused_by_the_same_rules() {
    let plates = |list: &[(Weight, u32)]| {
        list.iter().map(|&(plate, pairs)| PlateStock { plate, pairs }).collect()
    };
    let new = |sides, list: &[(Weight, u32)]| {
        Rack::with_sides(sides, kg(0.0), kg(0.0), plates(list)).map(|_| ())
    };
    assert_eq!(new(Sides::One, &[]), Ok(()));
    assert_eq!(new(Sides::One, &[(kg(0.0), 1)]), Err(RackError::WeightlessPlate));
    assert_eq!(new(Sides::One, &[(kg(5.0), 1), (kg(5.0), 1)]), Err(RackError::DuplicatePlate));
    assert_eq!(new(Sides::One, &[(kg(5.0), 60)]), Ok(()));
    assert_eq!(new(Sides::One, &[(kg(5.0), 61)]), Err(RackError::TooManyPlates));
    // Both plates of a pair go in one place, so there are more totals to list. Plates 1, 3
    // and 5 by weight are one half; no two ways of using them make the same total. On a bar
    // that is 8 x 61 x 61 totals, in one place 15 x 121 x 121: too many.
    let spread = |heaviest| {
        [(kg(1000.0), heaviest), (kg(100.0), 1), (kg(5.0), 60), (kg(1.0), 1), (kg(0.01), 60)]
    };
    assert_eq!(new(Sides::Both, &spread(7)), Ok(()));
    assert_eq!(new(Sides::One, &spread(6)), Ok(()));
    assert_eq!(new(Sides::One, &spread(7)), Err(RackError::TooManyPlates));
    let rack = Rack::with_sides(Sides::One, kg(5.0), lb(1.0), plates(&[(kg(10.0), 2)])).unwrap();
    assert_eq!((rack.sides(), rack.bar(), rack.collar_each()), (Sides::One, kg(5.0), lb(1.0)));
    // One collar.
    assert_eq!(rack.empty(), kg(5.0).mass() + lb(1.0).mass());
    assert_eq!((Sides::Both.count(), Sides::One.count()), (2, 1));
    assert_eq!(Sides::default(), Sides::Both);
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
    // A bar that weighs nothing is fine now; a plate that weighs nothing is not.
    let weightless: Rack = serde_json::from_str(&json.replace("20.0", "0.0")).unwrap();
    assert_eq!(weightless.bar(), kg(0.0));
    let error = serde_json::from_str::<Rack>(&json.replace("45.0", "0.0")).unwrap_err();
    assert!(error.to_string().contains("a plate must weigh something"), "{error}");
    // Old racks have no `sides`: they are bars.
    assert_eq!(serde_json::from_str::<Rack>(&json).unwrap().sides(), Sides::Both);
}

#[test]
fn json_of_a_one_sided_rack_says_so() {
    // Stored heaviest first: 45 lb is 20.4 kg.
    let belt = one_sided(kg(0.0), kg(0.0), &[(kg(20.0), 1), (lb(45.0), 2)]);
    let json = serde_json::to_string(&belt).unwrap();
    assert_eq!(
        json,
        r#"{"bar":{"value":0.0,"unit":"kg"},"collarEach":{"value":0.0,"unit":"kg"},"sides":"one","plates":[{"plate":{"value":45.0,"unit":"lbs"},"pairs":2},{"plate":{"value":20.0,"unit":"kg"},"pairs":1}]}"#
    );
    let back: Rack = serde_json::from_str(&json).unwrap();
    assert_eq!(back, belt);
    assert_eq!(back.sides(), Sides::One);
    assert_eq!(back.nearest(kg(100.0).mass()), belt.nearest(kg(100.0).mass()));
    // Written out, `both` is also understood.
    let both: Rack = serde_json::from_str(&json.replace(r#""one""#, r#""both""#)).unwrap();
    assert_eq!(both.sides(), Sides::Both);
    assert_ne!(both, belt);
    let error = serde_json::from_str::<Rack>(&json.replace(r#""one""#, r#""two""#)).unwrap_err();
    assert!(error.to_string().contains("unknown variant `two`"), "{error}");
}

#[test]
fn from_one_load_to_the_next_plates_come_off_before_others_go_on() {
    let pairs = [25.0, 20.0, 15.0, 10.0, 5.0, 2.5, 1.25].map(|plate| (kg(plate), 2));
    let rack = rack(kg(20.0), kg(0.0), &pairs);
    let at = |total: f64| rack.nearest(kg(total).mass());
    let changes = |from: f64, to: f64| at(to).plate_changes(&at(from));
    assert_eq!(changes(50.0, 70.0), [(kg(15.0), -1), (kg(25.0), 1)]);
    assert_eq!(
        changes(107.5, 60.0),
        [(kg(25.0), -1), (kg(15.0), -1), (kg(2.5), -1), (kg(1.25), -1), (kg(20.0), 1)]
    );
    // Only the difference in the number of the same plate.
    assert_eq!(changes(70.0, 120.0), [(kg(25.0), 1)]);
    assert_eq!(changes(100.0, 100.0), []);
}
