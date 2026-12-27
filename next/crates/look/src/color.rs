//! An opaque colour and the sums about it, as Flutter does them: the app and 1.6 must
//! agree on what is readable.

use std::fmt;

use serde::{Deserialize, Serialize};

/// `#RRGGBB`.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(try_from = "String", into = "String")]
pub struct Color {
    pub red: u8,
    pub green: u8,
    pub blue: u8,
}

impl Color {
    pub const WHITE: Self = Self { red: 255, green: 255, blue: 255 };
    pub const BLACK: Self = Self { red: 0, green: 0, blue: 0 };

    /// Reads `#RRGGBB`, in capitals or not. Nothing else is a colour.
    pub fn parse(text: &str) -> Option<Self> {
        let digits = text.strip_prefix('#')?;
        if digits.len() != 6 || !digits.bytes().all(|digit| digit.is_ascii_hexdigit()) {
            return None;
        }
        let part = |at: usize| u8::from_str_radix(&digits[at..at + 2], 16).ok();
        Some(Self { red: part(0)?, green: part(2)?, blue: part(4)? })
    }

    /// Red, green and blue from 0 to 1.
    fn parts(self) -> [f64; 3] {
        [self.red, self.green, self.blue].map(|part| f64::from(part) / 255.0)
    }

    /// How bright it is, from 0 to 1 (WCAG 2).
    pub fn luminance(self) -> f64 {
        let linear = |part: f64| {
            if part <= 0.03928 { part / 12.92 } else { ((part + 0.055) / 1.055).powf(2.4) }
        };
        let [red, green, blue] = self.parts().map(linear);
        0.2126 * red + 0.7152 * green + 0.0722 * blue
    }

    /// How well one can be read on the other, from 1 to 21 (WCAG 2). Either way around.
    pub fn contrast(self, other: Self) -> f64 {
        let (one, two) = (self.luminance(), other.luminance());
        (one.max(two) + 0.05) / (one.min(two) + 0.05)
    }

    /// How different two colours are, from 0 to 1.
    pub fn distance(self, other: Self) -> f64 {
        let (one, two) = (self.parts(), other.parts());
        let sum: f64 = one.iter().zip(two).map(|(one, two)| (one - two).powi(2)).sum();
        (sum / 3.0).sqrt()
    }

    /// Hue in degrees and saturation from 0 to 1, of hue, saturation and lightness.
    fn hue_and_saturation(self) -> (f64, f64) {
        let [red, green, blue] = self.parts();
        let (most, least) = (red.max(green).max(blue), red.min(green).min(blue));
        let spread = most - least;
        if spread == 0.0 {
            return (0.0, 0.0);
        }
        let hue = if most == red {
            ((green - blue) / spread).rem_euclid(6.0)
        } else if most == green {
            (blue - red) / spread + 2.0
        } else {
            (red - green) / spread + 4.0
        };
        let saturation = spread / (1.0 - (most + least - 1.0).abs());
        (hue * 60.0, saturation)
    }

    /// The app has no cyan and no teal: they look like nothing else in it.
    pub fn is_cyan_or_teal(self) -> bool {
        let (hue, saturation) = self.hue_and_saturation();
        saturation > 0.12 && (130.0..=200.0).contains(&hue)
    }

    /// This much of the way to another colour, from 0 to 1.
    pub fn toward(self, other: Self, way: f64) -> Self {
        let part = |one: u8, two: u8| {
            (f64::from(one) + (f64::from(two) - f64::from(one)) * way).round() as u8
        };
        Self {
            red: part(self.red, other.red),
            green: part(self.green, other.green),
            blue: part(self.blue, other.blue),
        }
    }
}

impl fmt::Display for Color {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "#{:02X}{:02X}{:02X}", self.red, self.green, self.blue)
    }
}

impl From<Color> for String {
    fn from(color: Color) -> Self {
        color.to_string()
    }
}

impl TryFrom<String> for Color {
    type Error = String;
    fn try_from(text: String) -> Result<Self, String> {
        Self::parse(&text).ok_or_else(|| format!("{text:?} is not a colour like #1A2B3C"))
    }
}
