//! `fittin-look`: the palettes a lifter makes.
//!
//! * [`color`] has the few sums about colours: contrast, distance, hue.
//! * [`palette`] is a palette as it is stored (the JSON of 1.x, so old ones can be read)
//!   and its [`checks`](Palette::checks): the rules of 1.6 that keep text readable. They are
//!   only here; the app shows what they find while a palette is edited.

pub mod color;
pub mod palette;

pub use color::Color;
pub use palette::{BUILT_IN, Check, DEFAULT, MAX_NAME, NotAPalette, OWN, Palette, Part, Rule};
