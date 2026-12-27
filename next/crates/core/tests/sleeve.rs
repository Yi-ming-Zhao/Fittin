//! Whether the plates have room on the bar.

use fittin_core::{PlateStock, Rack, Sides, Weight};

fn kg(value: f64) -> Weight {
    Weight::kg(value).unwrap()
}

fn rack(sides: Sides, bar: f64, collar: f64, plate: f64) -> Rack {
    let plates = vec![PlateStock { plate: kg(plate), pairs: 30 }];
    Rack::with_sides(sides, kg(bar), kg(collar), plates).unwrap()
}

/// How many of a plate go on one side before it is too many.
fn most(rack: &Rack, plate: f64) -> Option<u32> {
    let empty = rack.bar().value() + 2.0 * rack.collar_each().value();
    (1..=30).find_map(|count| {
        let load = rack.nearest(kg(empty + 2.0 * plate * f64::from(count)).mass());
        assert_eq!(load.plates_per_side(), count);
        rack.over_sleeve(&load).then_some(count - 1)
    })
}

#[test]
fn as_many_plates_fit_as_the_sleeve_is_long() {
    // 415 mm: 15 plates of 27 mm, 20 of 20 mm.
    assert_eq!(most(&rack(Sides::Both, 20.0, 0.0, 25.0), 25.0), Some(15));
    assert_eq!(most(&rack(Sides::Both, 20.0, 0.0, 20.0), 20.0), Some(20));
    // The collar takes 70 mm of it when it is counted.
    assert_eq!(most(&rack(Sides::Both, 20.0, 2.5, 25.0), 25.0), Some(12));
    // 320 mm on a 15 kg bar.
    assert_eq!(most(&rack(Sides::Both, 15.0, 0.0, 25.0), 25.0), Some(11));
}

#[test]
fn a_plate_that_is_not_in_the_table_is_as_thick_as_the_next_lighter_one() {
    // 22 kg as 20 kg, 20 mm.
    assert_eq!(most(&rack(Sides::Both, 20.0, 0.0, 22.0), 22.0), Some(20));
}

#[test]
fn nothing_is_said_about_a_sleeve_nobody_knows() {
    assert_eq!(most(&rack(Sides::Both, 7.5, 0.0, 5.0), 5.0), None);
    assert_eq!(most(&rack(Sides::Both, 0.0, 0.0, 20.0), 20.0), None);
    let belt = rack(Sides::One, 20.0, 0.0, 25.0);
    assert!(!belt.over_sleeve(&belt.nearest(kg(1000.0).mass())));
}

#[test]
fn pounds_have_their_own_plates() {
    // Ten pairs of 45 lb: 205 mm. With 25 of them 512 mm.
    let plates = vec![PlateStock { plate: Weight::lbs(45.0).unwrap(), pairs: 25 }];
    let rack = Rack::new(Weight::lbs(45.0).unwrap(), Weight::lbs(0.0).unwrap(), plates).unwrap();
    let load = |pairs: f64| rack.nearest(Weight::lbs(45.0 + 90.0 * pairs).unwrap().mass());
    assert!(!rack.over_sleeve(&load(20.0)));
    assert!(rack.over_sleeve(&load(21.0)));
}
