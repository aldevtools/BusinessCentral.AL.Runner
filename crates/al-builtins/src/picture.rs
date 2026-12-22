//! The one owner of "what picture are these bytes, and how large": the type and the size come from the bytes, never from a
//! file name. Readers: `Media.ImportStream` and `ImportFile` (media.rs) and the app logo (al-vm `platform/apps.rs`).

/// The eight bytes every PNG starts with.
const PNG_SIGNATURE: [u8; 8] = [0x89, b'P', b'N', b'G', 0x0d, 0x0a, 0x1a, 0x0a];

/// A picture's type (the Mime Type BC stores for it) and its width and height.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Picture {
    pub mime: &'static str,
    pub size: (i32, i32),
}

/// The PNG, JPEG, GIF or BMP picture `b` holds, as BC reads an app logo (open corpus PR 2282,
/// tests/al-language-onprem/app-lifecycle/app-json/LTUSAppLogoMatrixRead.Codeunit.al): JPEG with any header segments, a
/// baseline or progressive frame of 8 bits and 1, 3 or 4 components; GIF; a 24 bit BMP. PNG bytes named logo.jpg are a PNG
/// (cell x2), JPEG bytes named logo.png a JPEG (cell x1). `None` for any other bytes, WebP among them (BC does not publish
/// a WebP logo).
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

/// The size of a JPEG whose segments are whole up to its first scan, with one baseline (`FF C0`) or progressive (`FF C2`)
/// frame before it (cells h1 to h3, r01 to r05 and e1 to e4 of open corpus PR 2282).
fn framed_jpeg_size(b: &[u8]) -> Option<(i32, i32)> {
    let mut size = None;
    for (marker, data, _) in segments(b) {
        match marker {
            0xDA => return size,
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

/// The logical screen size of a GIF, little endian (cell f1 of open corpus PR 2282).
fn gif_size(b: &[u8]) -> Option<(i32, i32)> {
    if !(b.starts_with(b"GIF87a") || b.starts_with(b"GIF89a")) {
        return None;
    }
    let side = |i| Some(i32::from(u16::from_le_bytes(b.get(i..i + 2)?.try_into().ok()?)));
    Some((side(6)?, side(8)?)).filter(|&(w, h)| w >= 1 && h >= 1)
}

/// The size of a 24 bit BMP with a `BITMAPINFOHEADER` of 40 bytes, rows bottom up (cell f2 of open corpus PR 2282).
fn bmp_size(b: &[u8]) -> Option<(i32, i32)> {
    let long = |i| Some(i32::from_le_bytes(b.get(i..i + 4)?.try_into().ok()?));
    if !b.starts_with(b"BM") || long(14)? != 40 || b.get(28..30) != Some(&[24, 0][..]) {
        return None;
    }
    Some((long(18)?, long(22)?)).filter(|&(w, h)| w >= 1 && h >= 1)
}

/// The APP0 segment of the logos of open corpus PR 1594 (tests/al-language-xapp-e, -g, -h, -j, -k/logo.jpg), from byte 2,
/// each byte by equality: length 16, "JFIF\0", version 1.01, density units 0, density 1 x 1, no thumbnail.
const MEASURED_JFIF_HEADER: [u8; 18] = [
    0xFF, 0xE0, 0x00, 0x10, b'J', b'F', b'I', b'F', 0, 1, 1, 0, 0, 1, 0, 1, 0, 0,
];

/// Whether the frame is progressive, and the size, of a JPEG built as the logos of open corpus PR 1594: their header
/// ([`MEASURED_JFIF_HEADER`]), then only quantization and Huffman tables and one baseline or progressive frame of 8 bits
/// and 3 components up to the first scan, no restart marker after it, and `FF D9` as the last two bytes.
fn measured_jfif(b: &[u8]) -> Option<(bool, (i32, i32))> {
    if b.get(2..20) != Some(&MEASURED_JFIF_HEADER[..]) {
        return None;
    }
    let mut frame = None;
    for (marker, data, next) in segments(b).skip(1) {
        match marker {
            0xDB | 0xC4 => {}
            0xC0 | 0xC2 if frame.is_none() => match frame_header(data)? {
                (size, 3) => frame = Some((marker == 0xC2, size)),
                _ => return None,
            },
            0xDA => {
                let coded = b[next..].strip_suffix(&[0xFF, 0xD9])?;
                let restarts = coded.windows(2).any(|w| w[0] == 0xFF && (0xD0..=0xD7).contains(&w[1]));
                return frame.filter(|_| !coded.is_empty() && !restarts);
            }
            _ => return None,
        }
    }
    None
}

/// Whether `b` is the JPEG logo of the corpus's cross-app fixture E (tests/al-language-xapp-e/logo.jpg: 8 x 8, baseline,
/// 307 bytes), the one JPEG logo the pinned corpus reads (corpus:"LT US App Logo Jpeg"/UsLogo_Jpeg_AppE).
pub fn is_pinned_jpeg_logo(b: &[u8]) -> bool {
    b.len() == 307 && measured_jfif(b) == Some((false, (8, 8)))
}

/// The logos whose Guided Experience icon open corpus PR 1594 measured (UsAppLogoJpegSizes.al
/// UsLogo_GuidedExperienceIcon_*): progressive or not, width and height.
const MEASURED_ICONS: [(bool, (i32, i32)); 5] = [
    (false, (8, 8)),
    (false, (535, 534)),
    (false, (16, 8)),
    (false, (400, 300)),
    (true, (535, 534)),
];

/// The size of the Guided Experience icon BC stores for the logo `b` (al-runner issue 9111), on a major open corpus PR 1594
/// measured on Windows BC ([`al_version::app_logo_jpeg_sizes_measured`]); `None` for any other file or major. A major the
/// probe did not measure inherits the nearest measured one: the caller that uses the value marks it.
pub fn measured_icon(b: &[u8], target: Option<&al_version::Target>) -> Option<al_version::Resolved<(i32, i32)>> {
    let served = al_version::app_logo_jpeg_sizes_measured(target);
    let (progressive, size) = measured_jfif(b)?;
    (served.value && MEASURED_ICONS.contains(&(progressive, size))).then(|| served.map(|_| size))
}

/// The bytes Windows BC stores for such an icon: the file with 3 bytes of its JFIF header rewritten, density units (index
/// 13) 0 -> 1 and the low bytes of the X and Y density (indexes 15 and 17) 1 -> 0. Windows BC 27.5 and 29.0 stored all 5
/// icons so (UsAppLogoJpegSizes.al:20-23; local observe of corpus PR 1594 at d030ce03: 'icon vs logo media, differing
/// bytes' = '14:1/0 16:0/1 18:0/1 count 3'); BC on Linux differs, the runner serves the Windows result. `bytes` holds the
/// header [`measured_icon`] checked.
pub(crate) fn windows_stored_icon_bytes(mut bytes: Vec<u8>) -> Vec<u8> {
    bytes[13] = 1;
    bytes[15] = 0;
    bytes[17] = 0;
    bytes
}
