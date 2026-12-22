//! The one owner of "what picture are these bytes, and how large": the type and the size come from the bytes, never from a
//! file name. Readers: `Media.ImportStream` and `ImportFile` (media.rs) and the app logo (al-vm `platform/apps.rs`).

use sha2::Digest;

/// The eight bytes every PNG starts with.
const PNG_SIGNATURE: [u8; 8] = [0x89, b'P', b'N', b'G', 0x0d, 0x0a, 0x1a, 0x0a];

/// A picture's type (the Mime Type BC stores for it) and its width and height.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Picture {
    pub mime: &'static str,
    pub size: (i32, i32),
}

/// The SHA-256 of the JPEG logo of the corpus's cross-app fixture E (tests/al-language-xapp-e/logo.jpg: 8 x 8, baseline,
/// 307 bytes), the one JPEG logo the pinned corpus reads (corpus:"LT US App Logo Jpeg"/UsLogo_Jpeg_AppE).
const PINNED_JPEG_LOGO: [u8; 32] = [
    0xfe, 0x4b, 0x24, 0x04, 0x52, 0x36, 0x16, 0xa3, 0x4f, 0x07, 0x8c, 0xf9, 0x3d, 0xfd, 0x7d, 0x43, 0x70, 0x16, 0xdf,
    0x51, 0xbf, 0x0c, 0x3a, 0x5a, 0xb4, 0x0d, 0x50, 0xa7, 0x0a, 0x8f, 0x7d, 0x20,
];

/// The PNG, JPEG, GIF or BMP picture `b` holds, as BC reads an app logo (open corpus PR 2282,
/// tests/al-language-onprem/app-lifecycle/app-json/LTUSAppLogoMatrixRead.Codeunit.al): JPEG with any header segments, a
/// baseline or progressive frame of 8 bits and 1, 3 or 4 components; GIF; a 24 bit BMP. PNG bytes named logo.jpg are a PNG
/// (cell x2), JPEG bytes named logo.png a JPEG (cell x1). A JPEG, GIF or BMP is read only with its image data after the
/// header (what a header alone gives is not measured). `None` for any other bytes, WebP among them (BC does not publish a
/// WebP logo).
pub fn read(b: &[u8]) -> Option<Picture> {
    let of = |mime, size: Option<(i32, i32)>| size.map(|size| Picture { mime, size });
    of("image/png", png_size(b))
        .or_else(|| of("image/jpeg", framed_jpeg_size(b)))
        .or_else(|| of("image/gif", gif_size(b)))
        .or_else(|| of("image/bmp", bmp_size(b)))
}

/// The size a PNG header gives (`IHDR` at byte 16: width and height, big endian).
pub fn png_size(b: &[u8]) -> Option<(i32, i32)> {
    if b.len() < 24 || b[..8] != PNG_SIGNATURE {
        return None;
    }
    let w = u32::from_be_bytes(b[16..20].try_into().ok()?);
    let h = u32::from_be_bytes(b[20..24].try_into().ok()?);
    Some((i32::try_from(w).ok()?, i32::try_from(h).ok()?))
}

/// The size a JPEG's start-of-frame segment gives (`FF C0`..`FF CF` but `C4`, `C8`, `CC`: height, then width, big endian).
pub(crate) fn jpeg_size(b: &[u8]) -> Option<(i32, i32)> {
    if !b.starts_with(&[0xFF, 0xD8]) {
        return None;
    }
    let mut i = 2;
    while i + 4 <= b.len() {
        if b[i] != 0xFF {
            return None;
        }
        let marker = b[i + 1];
        let len = u16::from_be_bytes([b[i + 2], b[i + 3]]) as usize;
        if is_frame(marker) {
            let h = u16::from_be_bytes([*b.get(i + 5)?, *b.get(i + 6)?]);
            let w = u16::from_be_bytes([*b.get(i + 7)?, *b.get(i + 8)?]);
            return Some((i32::from(w), i32::from(h)));
        }
        i += 2 + len;
    }
    None
}

fn is_frame(marker: u8) -> bool {
    (0xC0..=0xCF).contains(&marker) && !matches!(marker, 0xC4 | 0xC8 | 0xCC)
}

/// The marker segments of a JPEG after its `FF D8`, each whole: the marker, the bytes after the length, and the offset of
/// what follows.
fn segments(b: &[u8]) -> impl Iterator<Item = (u8, &[u8], usize)> {
    let mut i = if b.starts_with(&[0xFF, 0xD8]) { 2 } else { b.len() };
    std::iter::from_fn(move || {
        if *b.get(i)? != 0xFF {
            return None;
        }
        let marker = *b.get(i + 1)?;
        let len = usize::from(u16::from_be_bytes([*b.get(i + 2)?, *b.get(i + 3)?]));
        let data = b.get(i + 4..i + 2 + len)?;
        i += 2 + len;
        Some((marker, data, i))
    })
}

/// The width and height a frame header of 8 bit precision gives, at least 1 each, and its number of components.
fn frame_header(data: &[u8]) -> Option<((i32, i32), u8)> {
    let [8, h1, h2, w1, w2, n, components @ ..] = data else {
        return None;
    };
    let (w, h) = (u16::from_be_bytes([*w1, *w2]), u16::from_be_bytes([*h1, *h2]));
    (w >= 1 && h >= 1 && components.len() == 3 * usize::from(*n)).then_some(((i32::from(w), i32::from(h)), *n))
}

/// Whether the scan of a JPEG, from `from`, has bytes and `FF D9` ends the file.
fn has_scan_data(b: &[u8], from: usize) -> bool {
    b[from..]
        .strip_suffix(&[0xFF, 0xD9])
        .is_some_and(|coded| !coded.is_empty())
}

/// The size of a JPEG with scan data ([`has_scan_data`]) whose segments are whole up to its first scan, with one baseline (`FF C0`) or progressive (`FF C2`)
/// frame before it (cells h1 to h3, r01 to r05 and e1 to e4 of open corpus PR 2282).
fn framed_jpeg_size(b: &[u8]) -> Option<(i32, i32)> {
    let mut size = None;
    for (marker, data, next) in segments(b) {
        match marker {
            0xDA => return size.filter(|_| has_scan_data(b, next)),
            0xC0 | 0xC2 if size.is_none() => match frame_header(data) {
                Some((s, 1 | 3 | 4)) => size = Some(s),
                _ => return None,
            },
            m if is_frame(m) => return None,
            _ => {}
        }
    }
    None
}

/// The logical screen size of a GIF with image data ([`has_gif_image`]), little endian (cell f1 of open corpus PR 2282).
fn gif_size(b: &[u8]) -> Option<(i32, i32)> {
    if !(b.starts_with(b"GIF87a") || b.starts_with(b"GIF89a")) || !has_gif_image(b) {
        return None;
    }
    let side = |i| Some(i32::from(u16::from_le_bytes(b.get(i..i + 2)?.try_into().ok()?)));
    Some((side(6)?, side(8)?)).filter(|&(w, h)| w >= 1 && h >= 1)
}

/// Whether the blocks of a GIF hold an image block with data and end with the trailer, the file's last byte.
fn has_gif_image(b: &[u8]) -> bool {
    let table = |flags: u8| {
        if flags & 0x80 == 0 {
            0
        } else {
            3usize << ((flags & 7) + 1)
        }
    };
    let Some(&flags) = b.get(10) else {
        return false;
    };
    let (mut i, mut image) = (13 + table(flags), false);
    loop {
        match b.get(i) {
            Some(0x3B) => return image && i + 1 == b.len(),
            // An extension: introducer, label, sub-blocks.
            Some(0x21) => i += 2,
            // An image: descriptor, local color table, minimum code size, sub-blocks.
            Some(0x2C) => {
                let Some(&flags) = b.get(i + 9) else {
                    return false;
                };
                i += 11 + table(flags);
                image |= b.get(i).is_some_and(|&n| n > 0);
            }
            _ => return false,
        }
        loop {
            let Some(&n) = b.get(i) else {
                return false;
            };
            i += 1 + usize::from(n);
            if n == 0 {
                break;
            }
        }
    }
}

/// The size of a 24 bit BMP with a `BITMAPINFOHEADER` of 40 bytes, rows bottom up (cell f2 of open corpus PR 2282), and as
/// many pixel bytes as that size needs from the offset the header gives (rows padded to 4 bytes).
fn bmp_size(b: &[u8]) -> Option<(i32, i32)> {
    let long = |i| Some(i32::from_le_bytes(b.get(i..i + 4)?.try_into().ok()?));
    if !b.starts_with(b"BM") || long(14)? != 40 || b.get(28..30) != Some(&[24, 0][..]) {
        return None;
    }
    let (w, h) = (long(18)?, long(22)?);
    let row = (u64::try_from(w).ok()? * 3).div_ceil(4) * 4;
    let end = u64::try_from(long(10)?)
        .ok()?
        .checked_add(row.checked_mul(u64::try_from(h).ok()?)?)?;
    Some((w, h)).filter(|_| w >= 1 && h >= 1 && end <= b.len() as u64)
}

/// The APP0 segment of the logos of open corpus PR 1594 (tests/al-language-xapp-e, -g, -h, -j, -k/logo.jpg), from byte 2,
/// each byte by equality: length 16, "JFIF\0", version 1.01, density units 0, density 1 x 1, no thumbnail.
const MEASURED_JFIF_HEADER: [u8; 18] = [
    0xFF, 0xE0, 0x00, 0x10, b'J', b'F', b'I', b'F', 0, 1, 1, 0, 0, 1, 0, 1, 0, 0,
];

/// Whether `b` is a JPEG built as the logos of open corpus PR 1594: their header ([`MEASURED_JFIF_HEADER`]), then only
/// quantization and Huffman tables and one baseline or progressive frame of 8 bits and 3 components up to the first scan,
/// scan data ([`has_scan_data`]) and no restart marker in it.
fn is_measured_jfif(b: &[u8]) -> bool {
    if b.get(2..20) != Some(&MEASURED_JFIF_HEADER[..]) {
        return false;
    }
    let mut frame = false;
    for (marker, data, next) in segments(b).skip(1) {
        match marker {
            0xDB | 0xC4 => {}
            0xC0 | 0xC2 if !frame && matches!(frame_header(data), Some((_, 3))) => frame = true,
            0xDA => {
                let restarts = b[next..]
                    .windows(2)
                    .any(|w| w[0] == 0xFF && (0xD0..=0xD7).contains(&w[1]));
                return frame && has_scan_data(b, next) && !restarts;
            }
            _ => return false,
        }
    }
    false
}

/// Whether `b` is the pinned JPEG logo ([`PINNED_JPEG_LOGO`]), by its bytes alone.
pub fn is_pinned_jpeg_logo(b: &[u8]) -> bool {
    sha2::Sha256::digest(b)[..] == PINNED_JPEG_LOGO
}

/// Marks a major no run measured the logo pictures on (`version-inherits-nearest-measured`) and answers whether the header
/// rewrite ([`windows_stored_bytes`]) is measured on the target's series (al-version `app_logo_windows_bytes_measured`).
pub fn windows_bytes_measured(target: Option<&al_version::Target>) -> bool {
    crate::assumptions::inherited_in(target, al_version::app_logo_windows_bytes_measured(target))
}

/// The bytes Windows BC stores when `Media.ImportStream` with a Guid description takes such a JPEG ([`is_measured_jfif`],
/// any size): 3 bytes of its JFIF header rewritten, density units (index 13) 0 -> 1 and the low bytes of the X and Y density
/// (indexes 15 and 17) 1 -> 0. `None` for any other bytes, which stay as they are. Windows BC 27.5 and 29.0 stored the icons
/// of all 5 logos of open corpus PR 1594 so (UsAppLogoJpegSizes.al:20-23; local observe of corpus PR 1594 at d030ce03: 'icon
/// vs logo media, differing bytes' = '14:1/0 16:0/1 18:0/1 count 3'); BC on Linux differs, the runner serves the Windows
/// result.
pub(crate) fn windows_stored_bytes(b: &[u8]) -> Option<Vec<u8>> {
    if !is_measured_jfif(b) {
        return None;
    }
    let mut bytes = b.to_vec();
    bytes[13] = 1;
    bytes[15] = 0;
    bytes[17] = 0;
    Some(bytes)
}

#[cfg(test)]
mod tests {
    use super::*;

    /// A picture whose header is followed by no image data is no picture here.
    #[test]
    fn a_jpeg_without_scan_bytes_or_end_marker_is_not_read() {
        let mut head = vec![0xFF, 0xD8, 0xFF, 0xC0, 0x00, 0x11, 8, 0, 8, 0, 8, 3];
        head.extend_from_slice(&[0; 9]);
        head.extend_from_slice(&[0xFF, 0xDA, 0x00, 0x02]);
        let of = |tail: &[u8]| read(&[&head[..], tail].concat()).map(|p| p.size);
        assert_eq!(of(&[0x12, 0xFF, 0xD9]), Some((8, 8)));
        assert_eq!(of(&[]), None, "cut after the scan header");
        assert_eq!(of(&[0xFF, 0xD9]), None, "no scan bytes");
        assert_eq!(of(&[0x12]), None, "no end marker");
    }

    #[test]
    fn a_gif_without_an_image_block_and_trailer_is_not_read() {
        // 9 x 6, a global color table of 2 entries, a graphic control extension.
        let head = [
            b"GIF89a".as_slice(),
            &[9, 0, 6, 0, 0x80, 0, 0],
            &[0; 6],
            &[0x21, 0xF9, 4, 0, 0, 0, 0, 0],
        ]
        .concat();
        let image: &[u8] = &[0x2C, 0, 0, 0, 0, 9, 0, 6, 0, 0, 2, 2, 0x44, 0x01, 0];
        let of = |tail: &[u8]| read(&[&head[..], tail].concat()).map(|p| p.size);
        assert_eq!(of(&[image, &[0x3B]].concat()), Some((9, 6)));
        assert_eq!(of(&[]), None, "header only");
        assert_eq!(of(&[0x3B]), None, "no image block");
        assert_eq!(of(image), None, "no trailer");
        assert_eq!(of(&[&image[..11], &[0, 0x3B]].concat()), None, "an empty image block");
        assert_eq!(of(&image[..13]), None, "cut inside the image block");
    }

    #[test]
    fn a_bmp_shorter_than_its_header_says_is_not_read() {
        // 3 x 2 at 24 bits: rows of 12 bytes from offset 54.
        let mut b = b"BM".to_vec();
        b.resize(54, 0);
        b[10] = 54;
        b[14] = 40;
        b[18] = 3;
        b[22] = 2;
        b[28] = 24;
        let of = |pixels: usize| read(&[&b[..], &vec![0; pixels]].concat()).map(|p| p.size);
        assert_eq!(of(24), Some((3, 2)));
        assert_eq!(of(23), None);
        assert_eq!(of(0), None);
    }
}
