//! QR codes. The app draws the squares; which of them are dark is worked out here.

use qrcodegen::{QrCode as Code, QrCodeEcc};

use crate::convert::bad;
use crate::wire::{Failure, QrCode};

/// The QR code of a text, refused when it is longer than a QR code can hold.
pub(crate) fn qr_code(text: &str) -> Result<QrCode, Failure> {
    // The lowest level gives the largest squares, and a screen is never dirty or torn. The
    // library takes a higher level by itself when that costs no larger code.
    let code = Code::encode_text(text, QrCodeEcc::Low).map_err(|error| bad(error.to_string()))?;
    let size = code.size();
    let dark = (0..size).flat_map(|y| (0..size).map(move |x| (x, y)));
    Ok(QrCode { size: size as u32, dark: dark.map(|(x, y)| code.get_module(x, y)).collect() })
}
