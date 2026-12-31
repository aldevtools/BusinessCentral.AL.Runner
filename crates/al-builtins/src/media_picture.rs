//! One content check for the app logo pictures BC loads besides PNG (any JPEG, GIF, BMP), and what the Guided Experience
//! icon of one holds: assumption `app-logo-picture-formats`. BC judges the content, never the file name, and keeps the
//! file's bytes (corpus PR 2282, `LTUSAppLogoMatrixRead`). PNG stays with `media::png_size`.

use crate::media::{jfif_header_of_measured_logos, windows_stored_icon_bytes};

/// A picture format of [`picture`].
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Format {
    Jpeg,
    Gif,
    Bmp,
}

/// What [`picture`] reads from a file.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Picture {
    pub format: Format,
    /// Width and height of the pixel frame; no EXIF orientation or DPI applies.
    pub size: (i32, i32),
}

impl Picture {
    /// The Media row's Mime Type. JPEG is `image/jpeg` on every version; GIF and BMP have their own type from BC 29
    /// (`from_29`) and `image/png` before it.
    pub fn mime(self, from_29: bool) -> &'static str {
        match self.format {
            Format::Jpeg => "image/jpeg",
            Format::Gif if from_29 => "image/gif",
            Format::Bmp if from_29 => "image/bmp",
            Format::Gif | Format::Bmp => "image/png",
        }
    }
}

/// The picture a JPEG, GIF or BMP file holds by its framing; the image data is not read. `None` for every other file, one
/// that fails the framing checks of [`jpeg`], [`gif`] or [`bmp`] included.
pub fn picture(b: &[u8]) -> Option<Picture> {
    let (format, size) = match b {
        [0xFF, 0xD8, ..] => (Format::Jpeg, jpeg(b)?),
        [b'G', b'I', b'F', b'8', b'7' | b'9', b'a', ..] => (Format::Gif, gif(b)?),
        [b'B', b'M', ..] => (Format::Bmp, bmp(b)?),
        _ => return None,
    };
    (size.0 >= 1 && size.1 >= 1).then_some(Picture { format, size })
}

/// The frame of a baseline (`FF C0`) or progressive (`FF C2`) JPEG of precision 8 and 1, 3 or 4 components whose scans end
/// in `FF D9`; bytes after that marker do not count. Every other frame type is not measured.
fn jpeg(b: &[u8]) -> Option<(i32, i32)> {
    let mut i = 2;
    let mut size = None;
    loop {
        let head = b.get(i..i + 4)?;
        let (marker, len) = (head[1], usize::from(u16::from_be_bytes([head[2], head[3]])));
        if head[0] != 0xFF || len < 2 {
            return None;
        }
        match marker {
            0xC0 | 0xC2 => {
                let f = b.get(i + 4..i + 10)?;
                if size.is_some() || f[0] != 8 || !matches!(f[5], 1 | 3 | 4) {
                    return None;
                }
                let (h, w) = (u16::from_be_bytes([f[1], f[2]]), u16::from_be_bytes([f[3], f[4]]));
                size = Some((i32::from(w), i32::from(h)));
            }
            0xC1 | 0xC3 | 0xC5..=0xC7 | 0xC9..=0xCB | 0xCD..=0xCF => return None,
            0xDA => {
                let scans = b.get(i + 2 + len..)?;
                // At least one byte of coded data stands before the end marker.
                return size.filter(|_| scans.windows(2).skip(1).any(|w| w == [0xFF, 0xD9]));
            }
            _ => {}
        }
        i += 2 + len;
    }
}

/// The logical screen of a GIF that ends in its trailer byte.
fn gif(b: &[u8]) -> Option<(i32, i32)> {
    let le = |at: usize| Some(i32::from(u16::from_le_bytes(b.get(at..at + 2)?.try_into().ok()?)));
    (b.len() > 13 && b.last() == Some(&0x3B)).then_some((le(6)?, le(8)?))
}

/// The size of a BMP with a 40-byte info header, stored bottom-up, whose file size field is the file's length.
fn bmp(b: &[u8]) -> Option<(i32, i32)> {
    let le = |at: usize| Some(i32::from_le_bytes(b.get(at..at + 4)?.try_into().ok()?));
    let complete = le(2)? == i32::try_from(b.len()).ok()? && le(14)? == 40;
    complete.then_some((le(18)?, le(22)?))
}

/// What the icon's stored content holds.
#[derive(Debug, PartialEq, Eq)]
pub enum IconBytes {
    File,
    Rewritten(Vec<u8>),
}

/// A JFIF 1.`minor` APP0 segment without a thumbnail, X and Y density both `density`.
const fn jfif_segment(minor: u8, units: u8, density: u16) -> [u8; 18] {
    let [hi, lo] = density.to_be_bytes();
    [
        0xFF, 0xE0, 0, 16, b'J', b'F', b'I', b'F', 0, 1, minor, units, hi, lo, hi, lo, 0, 0,
    ]
}

/// Whether BC keeps the file's bytes as the icon of a JPEG with this first segment: the measured ones only (local BC on
/// Linux, the 28 and 29 series, 2026-12-31). JFIF with density units 1 (version 1.01 at 72, 96 and 300; 1.02 at 96; 1.01
/// at 72 with a 1 x 1 thumbnail), an Adobe APP14, a quantization table, or an Exif APP1 followed by a quantization table
/// or by one of two JFIF segments (units 0 density 1, units 1 density 72).
fn keeps_the_file(b: &[u8]) -> bool {
    const KEPT: [[u8; 18]; 4] = [
        jfif_segment(1, 1, 72),
        jfif_segment(1, 1, 96),
        jfif_segment(1, 1, 300),
        jfif_segment(2, 1, 96),
    ];
    let first = b.get(2..).unwrap_or_default();
    if KEPT.iter().any(|h| first.starts_with(h))
        || first.starts_with(b"\xFF\xE0\0\x13JFIF\0\x01\x01\x01\0\x48\0\x48\x01\x01")
    {
        return true;
    }
    match first {
        [0xFF, 0xDB, ..] => true,
        [0xFF, 0xEE, _, _, b'A', b'd', b'o', b'b', b'e', ..] => true,
        [0xFF, 0xE1, hi, lo, b'E', b'x', b'i', b'f', 0, 0, ..] => {
            let after = 2 + usize::from(u16::from_be_bytes([*hi, *lo]));
            let next = first.get(after..).unwrap_or_default();
            next.starts_with(&[0xFF, 0xDB])
                || next.starts_with(&jfif_segment(1, 0, 1))
                || next.starts_with(&jfif_segment(1, 1, 72))
        }
        _ => false,
    }
}

/// The Guided Experience icon of the picture in `b`. `None` where the stored icon is not measured, so the import keeps the
/// answer it has without this rule: GIF and BMP before BC 29 (BC re-encodes them), and a JPEG whose header is neither the
/// measured units 0 one nor one of [`keeps_the_file`]. The units 0 header (density 1 x 1) is rewritten before BC 29. From
/// BC 29 (`from_29`) the file's bytes are served: BC on Linux keeps them, BC on Windows rewrote 3 bytes of this header in the
/// logos of corpus PR 1594, and which of the two is right for another size is open (runner issue 12717).
pub fn icon(b: &[u8], from_29: bool) -> Option<(Picture, IconBytes)> {
    let p = picture(b)?;
    if p.format != Format::Jpeg {
        return from_29.then_some((p, IconBytes::File));
    }
    if jfif_header_of_measured_logos(b) && !from_29 {
        return Some((p, IconBytes::Rewritten(windows_stored_icon_bytes(b.to_vec()))));
    }
    (jfif_header_of_measured_logos(b) || keeps_the_file(b)).then_some((p, IconBytes::File))
}

#[cfg(test)]
mod tests {
    use super::*;

    /// SOI, `head`, a frame of 16 x 8 (`sof`, 3 components), one scan and EOI.
    fn jpeg_of(head: &[u8], sof: u8) -> Vec<u8> {
        let mut b = vec![0xFF, 0xD8];
        b.extend_from_slice(head);
        b.extend_from_slice(&[0xFF, sof, 0, 17, 8, 0, 8, 0, 16, 3, 1, 0x22, 0, 2, 0x11, 1, 3, 0x11, 1]);
        b.extend_from_slice(&[0xFF, 0xDA, 0, 4, 1, 2, 7, 7, 0xFF, 0xD9]);
        b
    }

    fn jfif(units: u8, x: u8) -> [u8; 18] {
        jfif_segment(1, units, x.into())
    }

    #[test]
    fn a_cut_off_or_unmeasured_file_is_no_picture() {
        let whole = jpeg_of(&jfif(0, 1), 0xC0);
        assert_eq!(picture(&whole).map(|p| p.size), Some((16, 8)));
        assert_eq!(picture(&whole[..whole.len() - 2]), None);
        assert_eq!(picture(&jpeg_of(&jfif(0, 1), 0xC1)), None);
        assert_eq!(picture(b"GIF89a\x10\0\x08\0\0\0\0\0"), None);
        assert_eq!(picture(b"RIFF\0\0\0\0WEBP"), None);
    }

    #[test]
    fn the_jpeg_icon_is_rewritten_only_for_the_measured_header_before_29() {
        let units_0 = jpeg_of(&jfif(0, 1), 0xC2);
        let Some((_, IconBytes::Rewritten(stored))) = icon(&units_0, false) else {
            panic!("rewritten");
        };
        assert_eq!((stored[13], stored[15], stored[17]), (1, 0, 0));
        assert_eq!(icon(&units_0, true).map(|(_, b)| b), Some(IconBytes::File));
        assert_eq!(icon(&jpeg_of(&jfif(0, 72), 0xC0), false), None);
    }

    #[test]
    fn the_jpeg_icon_keeps_the_file_for_the_measured_headers_only() {
        let kept = |head: &[u8]| icon(&jpeg_of(head, 0xC0), false).map(|(_, b)| b) == Some(IconBytes::File);
        for x in [72u16, 96, 300] {
            assert!(kept(&jfif_segment(1, 1, x)), "units 1, {x}");
        }
        assert!(kept(&jfif_segment(2, 1, 96)));
        let thumbnail = *b"\xFF\xE0\0\x13JFIF\0\x01\x01\x01\0\x48\0\x48\x01\x01\xFF\0\0";
        assert!(kept(&thumbnail));
        let exif = *b"\xFF\xE1\0\x08Exif\0\0";
        for next in [&[0xFF, 0xDB, 0, 2][..], &jfif_segment(1, 0, 1), &jfif_segment(1, 1, 72)] {
            assert!(kept(&[&exif[..], next].concat()), "{next:?}");
        }
        assert!(kept(b"\xFF\xDB\0\x02"));
        assert!(kept(b"\xFF\xEE\0\x07Adobe"));

        assert!(!kept(&jfif_segment(1, 1, 150)));
        assert!(!kept(&jfif_segment(1, 2, 96)));
        assert!(!kept(&jfif_segment(2, 1, 72)));
        assert!(!kept(&[&exif[..], &jfif_segment(1, 1, 96)].concat()));
        assert!(!kept(b"\xFF\xE2\0\x02"));
    }
}
