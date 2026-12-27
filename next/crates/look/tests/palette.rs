//! The rules of 1.6 for a palette of the lifter's own (`custom_theme_palette.dart`).

use fittin_look::palette::Brightness;
use fittin_look::{BUILT_IN, Check, Color, DEFAULT, MAX_NAME, NotAPalette, Palette, Part, Rule};

fn color(text: &str) -> Color {
    Color::parse(text).unwrap()
}

/// "Forest Chalk" of the 1.6 pictures.
fn forest() -> Palette {
    let colors = [
        "#10130F", "#191E18", "#EEF1EA", "#9DA597", "#C9A85C", "#16120A", "#E0915F", "#93A6E8",
        "#8CC37A", "#E2B64E", "#E57373",
    ];
    Palette {
        id: "user-palette:forest".into(),
        name: "Forest Chalk".into(),
        brightness: Brightness::Dark,
        colors: Part::ALL.into_iter().zip(colors.map(color)).collect(),
        base_palette_key: "oliveManuscript".into(),
    }
}

fn with(part: Part, text: &str) -> Palette {
    let mut palette = forest();
    palette.colors.insert(part, color(text));
    palette
}

fn failing(palette: &Palette) -> Vec<Check> {
    palette.checks().into_iter().filter(|check| !check.passes).collect()
}

fn near(found: f64, wanted: f64) {
    assert!((found - wanted).abs() < 0.005, "{found} is not {wanted}");
}

#[test]
fn a_colour_is_six_digits_after_a_hash() {
    assert_eq!(color("#0a1B2c"), Color { red: 10, green: 27, blue: 44 });
    assert_eq!(color("#0a1B2c").to_string(), "#0A1B2C");
    for wrong in
        ["", "#", "0A1B2C", "#0A1B2", "#0A1B2C3", "#0A1B2G", "#+A1B2C", "#é1B2C", " #0A1B2C"]
    {
        assert_eq!(Color::parse(wrong), None, "{wrong:?}");
    }
}

#[test]
fn contrast_is_that_of_wcag() {
    near(Color::WHITE.contrast(Color::BLACK), 21.0);
    near(Color::BLACK.contrast(Color::WHITE), 21.0);
    near(color("#777777").contrast(Color::WHITE), 4.48);
    near(color("#767676").contrast(Color::WHITE), 4.54);
    near(color("#FF0000").contrast(Color::WHITE), 4.0);
    near(color("#0000FF").contrast(Color::WHITE), 8.59);
    near(color("#00FF00").contrast(Color::BLACK), 15.3);
    // Very dark colours are on the straight part of the curve.
    near(color("#0A0A0A").contrast(Color::BLACK), 1.06);
    assert_eq!(color("#123456").contrast(color("#123456")), 1.0);
}

#[test]
fn distance_goes_from_nothing_to_one() {
    near(Color::BLACK.distance(Color::WHITE), 1.0);
    assert_eq!(color("#123456").distance(color("#123456")), 0.0);
    near(color("#FF0000").distance(Color::BLACK), 0.577);
    near(color("#FF0000").distance(color("#00FF00")), 0.816);
}

#[test]
fn cyan_and_teal_are_hues_from_130_to_200_that_are_not_nearly_grey() {
    for refused in
        ["#00FFFF", "#008080", "#00FF80", "#00AAFF", "#00FF2B", "#7FAFAF", "#002008", "#001820"]
    {
        assert!(color(refused).is_cyan_or_teal(), "{refused}");
    }
    let fine = [
        "#00FF00", "#00FF20", "#0095FF", "#0000FF", "#FF0000", "#FF00FF", "#FF0080", "#808080",
        "#828A8A", "#FFFFFF", "#000000", "#FFFF00",
        // Nearly black and nearly grey.
        "#1A1E1E", // A saturation of 0.12 is still grey.
        "#587070",
    ];
    for fine in fine {
        assert!(!color(fine).is_cyan_or_teal(), "{fine}");
    }
}

#[test]
fn a_palette_of_1_6_passes_and_keeps_its_document() {
    let palette = forest();
    assert_eq!(palette.whole(), Ok(()));
    assert_eq!(failing(&palette), []);
    assert!(palette.passes());
    let text = serde_json::to_string(&palette).unwrap();
    assert!(text.contains(r##""mutedForeground":"#9DA597""##), "{text}");
    assert!(text.contains(r#""brightness":"dark""#), "{text}");
    assert!(text.contains(r#""basePaletteKey":"oliveManuscript""#), "{text}");
    assert_eq!(serde_json::from_str::<Palette>(&text).unwrap(), palette);
    // Before 1.6 the base was not saved.
    let old = text.replace(r#","basePaletteKey":"oliveManuscript""#, "");
    assert_ne!(old, text);
    assert_eq!(serde_json::from_str::<Palette>(&old).unwrap().base_palette_key, DEFAULT);
}

#[test]
fn every_rule_is_looked_at_with_what_it_needs() {
    let rules: Vec<(Rule, f64)> =
        forest().checks().iter().map(|check| (check.rule, check.needed)).collect();
    let readable = |text, on, needed| (Rule::Readable { text, on }, needed);
    use Part::*;
    assert_eq!(
        rules,
        [
            (Rule::Name, 1.0),
            readable(Foreground, Background, 4.5),
            readable(Foreground, Surface, 4.5),
            readable(MutedForeground, Background, 3.0),
            readable(AccentInk, Accent, 4.5),
            readable(Strength, Surface, 3.0),
            readable(Cardio, Surface, 3.0),
            readable(Success, Surface, 3.0),
            readable(Warning, Surface, 3.0),
            readable(Danger, Surface, 3.0),
            (Rule::Apart, 0.22),
        ]
    );
}

#[test]
fn text_that_cannot_be_read_is_named_with_the_nearest_colour_that_can() {
    let palette = with(Part::MutedForeground, "#3A403A");
    let wrong = failing(&palette);
    let [check] = wrong[..] else { panic!("{wrong:?}") };
    assert_eq!(check.rule, Rule::Readable { text: Part::MutedForeground, on: Part::Background });
    near(check.found, color("#3A403A").contrast(color("#10130F")));
    let (part, fixed) = check.fix.unwrap();
    assert_eq!(part, Part::MutedForeground);
    let contrast = fixed.contrast(color("#10130F"));
    assert!((3.0..3.3).contains(&contrast), "{fixed} has {contrast}");
    assert!(with(Part::MutedForeground, &fixed.to_string()).passes());
}

#[test]
fn on_a_light_ground_a_fix_is_darker() {
    let mut palette = with(Part::Background, "#FFFFFF");
    palette.colors.insert(Part::Surface, color("#F4F0E8"));
    palette.colors.insert(Part::Foreground, color("#999999"));
    let fixes: Vec<Color> = failing(&palette)
        .iter()
        .filter(|check| matches!(check.rule, Rule::Readable { text: Part::Foreground, .. }))
        .map(|check| check.fix.unwrap().1)
        .collect();
    assert_eq!(fixes.len(), 2);
    for fixed in fixes {
        assert!(fixed.luminance() < color("#999999").luminance(), "{fixed}");
    }
}

#[test]
fn a_fix_is_never_cyan_or_teal() {
    // With a little white this dark teal can be read on the dark surface, and is a teal
    // still. The fix goes on until it is a grey.
    let wrong = failing(&with(Part::Success, "#00402A"));
    let readable = Rule::Readable { text: Part::Success, on: Part::Surface };
    let check = wrong.iter().find(|check| check.rule == readable).unwrap();
    let (_, fixed) = check.fix.unwrap();
    assert!(!fixed.is_cyan_or_teal(), "{fixed}");
    assert!(fixed.contrast(color("#191E18")) > 4.0, "{fixed}");
}

#[test]
fn strength_and_cardio_that_look_alike_and_a_teal_are_refused() {
    let wrong = failing(&with(Part::Cardio, "#E0915F"));
    assert_eq!(wrong.len(), 1);
    assert_eq!((wrong[0].rule, wrong[0].found, wrong[0].fix), (Rule::Apart, 0.0, None));
    let wrong = failing(&with(Part::Success, "#3FBFBF"));
    assert_eq!(
        wrong.iter().map(|check| check.rule).collect::<Vec<_>>(),
        [Rule::Hue(Part::Success)]
    );
    assert!(!with(Part::Success, "#3FBFBF").passes());
}

#[test]
fn a_name_has_1_to_48_characters_on_one_line() {
    let named = |name: &str| Palette { name: name.into(), ..forest() };
    for fine in ["A", " A ", &"墨".repeat(MAX_NAME), "Forest"] {
        assert!(named(fine).passes(), "{fine:?}");
    }
    for wrong in ["", "   ", &"墨".repeat(MAX_NAME + 1), "two\nlines"] {
        assert_eq!(failing(&named(wrong)).len(), 1, "{wrong:?}");
        assert_eq!(failing(&named(wrong))[0].rule, Rule::Name);
    }
}

#[test]
fn what_the_app_fills_in_must_be_right() {
    let id = |id: &str| Palette { id: id.into(), ..forest() }.whole();
    assert_eq!(id(&format!("user-palette:{}", "x".repeat(107))), Ok(()));
    let long = format!("user-palette:{}", "x".repeat(108));
    for wrong in ["", "forest", "user-palette:", "user-palette:  ", "user-palette:x ", &long] {
        assert_eq!(id(wrong), Err(NotAPalette::Id), "{wrong:?}");
    }
    for base in BUILT_IN {
        assert_eq!(Palette { base_palette_key: base.into(), ..forest() }.whole(), Ok(()));
    }
    let strange = Palette { base_palette_key: "neon".into(), ..forest() };
    assert_eq!(strange.whole(), Err(NotAPalette::Base));
    let mut palette = forest();
    palette.colors.remove(&Part::Cardio);
    assert_eq!(palette.whole(), Err(NotAPalette::Missing(Part::Cardio)));
    assert_eq!(palette.whole().unwrap_err().to_string(), "the palette has no colour for Cardio");
    // The checks do not fall over it.
    assert!(palette.checks().iter().all(|check| check.rule != Rule::Apart));
}
