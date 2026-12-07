//! The BC server class `Microsoft.Dynamics.Nav.ImageProcessing.ImageHandler` behind Base Application's "Image Handler
//! Management" (GetImageSize, GetImageSizeBlob, ScaleDown, ScaleDownFromBlob), served here (ADR-038, amendment
//! 2026-12-05: the real class draws with GDI+, which the sidecar cannot load off Windows). Measured by corpus PR 1848 (merged, not in the pin yet)
//! and corpus PR 1978 (open; assumption `image-handler-measured-images`), the same on BC 27.5, 28.5 and 29.0, in
//! tests/al-language/session-system/system-application/lt-image-handler/:
//!
//! - The constructor reads the whole content of an InStream whatever its position, and leaves the AL stream where it was
//!   (`position` 1, `eos` No; ImageHandlerGetSize.al:48-192, GetImageSize_Png_StreamNotAtStart, GetImageSize_Png_ReadSecondTime,
//!   ImageHandlerStreamStates.al GetImageSize_HttpContentReadAs: 8x4 and position unchanged). The size comes from the header
//!   ([`measured_size`]): PNG, JPEG, GIF and BMP of the probe's shapes give their width and height; empty input, plain text,
//!   zero bytes and the JPEG, BMP and GIF files cut where the probe cut them give the sizes of ImageHandlerInputs.al. A PNG with
//!   only its signature and header, one without its end and one with a wrong header checksum give the header's size
//!   (ImageHandlerErrors.al:101-140). An InStream never created, and one a Report layout call left uncreated, raises
//!   `NavInStream variable not initialized.` (NotInitialized; ImageHandlerGetSize.al:361, ImageHandlerStreamStates.al
//!   GetImageSize_NeverCreatedStream, GetImageSize_AfterRdlcLayoutOfProcessingOnlyReport). The stream readers
//!   ([`al_builtins::stream::peek_whole`]) serve the streams after `HttpContent.WriteFrom`, `ToBase64(InStream, true)` and
//!   `HttpContent.ReadAs` too (ImageHandlerStreamStates.al).
//! - `Width` and `Height` answer that size.
//! - `ResizeImage(Width, Height, Quality)`: a width of 0 or less, then a height of 0 or less, raise ArgumentOutOfRange
//!   naming the parameter and its value, with the quality valid (ImageHandlerScale.al:217-276); a quality outside 1..100 with
//!   both sides valid raises ArgumentOutOfRange naming `imageQuality` (:364-418, 1 and 100 resize).
//!
//! Refused, because the probe does not measure it, or measured it on a host that may differ from Windows: the bytes of a
//! resized image (the probe sees only that they are a PNG of a size it reads back, so every successful `ResizeImage` refuses); a
//! header outside [`measured_size`]; the TIFF, ICO and WebP signatures and the OS/2 BMP header ([`windows_check_open`]: the
//! local BC on Linux gave 1 x 1 for valid TIFF, ICO and WebP files and read the 12-byte BMP core header as the 40-byte one; the
//! Windows nightly has not confirmed either); a stream on a Blob a stored row did not load or whose owner went out of
//! scope; any other argument kind; and both a side and the quality out of range in one call.

use super::registry::{MemberKind, Pin, RegistryMember, RegistryType};
use crate::Session;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::dotnet_sigs::IMAGE_HANDLER;
use al_builtins::native::{Signal, raise, unsupported};
use al_builtins::stream::Made;
use al_builtins::value::{DotNetKind, DotNetObject, Value};
use std::cell::RefCell;
use std::rc::Rc;

const DIR: &str = "tests/al-language/session-system/system-application/lt-image-handler";

/// The width and height the handler reads from `bytes`, for the shapes the probes measured; `None` for any other.
/// ImageHandlerImages.al and ImageHandlerMoreImages.al hold the inputs: PNG of bit depth 8, colour type 2 (RGB) or 6 (RGBA), no
/// interlace, with the whole header chunk (33 bytes; its checksum is not read, ImageHandlerErrors.al:129); JPEG: SOI alone and
/// SOI with the whole first JFIF segment give 1 x 1, a frame header cut after its 6th byte gives 1 x 1, a whole baseline frame
/// header (precision 8, 3 components) after JFIF and quantization segments gives its size whatever follows it (cut before the
/// scan, in the scan, whole), a whole progressive file the same (ImageHandlerInputs.al GetImageSize_Jpeg_Part1/2); GIF87a or
/// GIF89a of 13 bytes or more with a global colour table (flags 0x84 or 0x87) gives the screen size, not the image's (20 x 10 for an
/// 8 x 4 image), the signature alone gives 1 x 1; BMP with a 40-byte header, 24 bits, no compression and a positive width gives its
/// width and the height without its sign (a top-down bitmap), from the 54 bytes of the headers on, and the 14-byte file header alone
/// gives 1 x 1; and the inputs that give 1 x 1: none, zero bytes, and plain text (printable ASCII and line feeds: a single-line
/// SVG, an SVG with a prolog, PBM and PGM text). A PNG, JPEG, GIF or BMP signature with another header is not measured.
pub(crate) fn measured_size(b: &[u8]) -> Option<(i32, i32)> {
    const PNG: &[u8] = b"\x89PNG\r\n\x1a\n";
    if b.starts_with(PNG) {
        return png(b);
    }
    if b.starts_with(&[0xFF, 0xD8]) {
        return jpeg(b);
    }
    if b.starts_with(b"GIF8") {
        return gif(b);
    }
    if b.starts_with(b"BM") {
        return bmp(b);
    }
    let one = b.iter().all(|&c| c == 0) || b.iter().all(|&c| (0x20..=0x7E).contains(&c) || c == b'\n');
    one.then_some((1, 1))
}

/// The size of a resource or report layout stream (a text, a binary file, a Word document, an RDLC layout): 1 x 1 for a stream that
/// holds no image, `None` for one that starts as an image file. ImageHandlerResourceStreams.al measured a text, a binary file, a
/// Word document and the two layouts of a report on each major; a PNG resource is measured only standalone (8 x 4), not by the
/// corpus, so a resource that is an image refuses.
fn not_an_image(b: &[u8]) -> Option<(i32, i32)> {
    let image = b.starts_with(b"\x89PNG")
        || b.starts_with(&[0xFF, 0xD8])
        || b.starts_with(b"GIF8")
        || b.starts_with(b"BM")
        || b.starts_with(b"II*\0")
        || b.starts_with(b"MM\0*")
        || b.starts_with(&[0, 0, 1, 0])
        || (b.starts_with(b"RIFF") && b.get(8..12) == Some(b"WEBP"));
    (!image).then_some((1, 1))
}

/// The signatures that gave 1 x 1 or a misread size on the Linux host that measured them (ImageHandlerInputs.al: TIFF, ICO and
/// WebP of valid files; bmpOs2Core8x4: 262152 x 1572865). Whether Windows answers the same is the open Windows nightly check.
fn windows_check_open(b: &[u8]) -> bool {
    b.starts_with(b"II*\0")
        || b.starts_with(b"MM\0*")
        || b.starts_with(&[0, 0, 1, 0])
        || (b.starts_with(b"RIFF") && b.get(8..12) == Some(b"WEBP"))
        || (b.starts_with(b"BM") && le32(b, 14) == Some(12))
}

fn be32(b: &[u8], at: usize) -> Option<i32> {
    i32::try_from(u32::from_be_bytes(b.get(at..at + 4)?.try_into().ok()?)).ok()
}

fn be16(b: &[u8], at: usize) -> Option<i32> {
    Some(u16::from_be_bytes(b.get(at..at + 2)?.try_into().ok()?).into())
}

fn le16(b: &[u8], at: usize) -> Option<i32> {
    Some(u16::from_le_bytes(b.get(at..at + 2)?.try_into().ok()?).into())
}

fn le32(b: &[u8], at: usize) -> Option<i32> {
    Some(i32::from_le_bytes(b.get(at..at + 4)?.try_into().ok()?))
}

fn png(b: &[u8]) -> Option<(i32, i32)> {
    let header = b.len() >= 33 && b[8..16] == *b"\0\0\0\x0dIHDR";
    let kind = matches!(b.get(24..29)?, [8, 2 | 6, 0, 0, 0]);
    (header && kind).then_some((be32(b, 16)?, be32(b, 20)?))
}

fn jpeg(b: &[u8]) -> Option<(i32, i32)> {
    // SOI alone, and SOI with the whole first segment (a JFIF APP0): jpegSoiOnly, jpegCutAfterApp0.
    let first_ends =
        b.get(2..4) == Some(&[0xFF, 0xE0]) && Some(4 + usize::try_from(be16(b, 4)?).ok()?) == Some(b.len());
    if b.len() == 2 || first_ends {
        return Some((1, 1));
    }
    let mut at = 2;
    loop {
        let marker = *b.get(at..at + 2)?.get(1).filter(|_| b[at] == 0xFF)?;
        match marker {
            0xE0 | 0xDB => at += 2 + usize::try_from(be16(b, at + 2)?).ok()?,
            // The frame header cut after its precision and the first byte of the height: jpegCutInSof0.
            0xC0 if b.get(at..) == Some(&[0xFF, 0xC0, 0, 0x11, 8, 0]) => return Some((1, 1)),
            0xC0 | 0xC2 => {
                let whole =
                    b.get(at + 2..at + 4) == Some(&[0, 0x11]) && b.get(at + 4) == Some(&8) && b.get(at + 9) == Some(&3);
                // Only whole progressive files are measured (jpegProgressive16x8).
                let measured = whole && b.len() >= at + 19 && (marker == 0xC0 || b.ends_with(&[0xFF, 0xD9]));
                return measured.then_some((be16(b, at + 7)?, be16(b, at + 5)?));
            }
            _ => return None,
        }
    }
}

fn gif(b: &[u8]) -> Option<(i32, i32)> {
    if b == b"GIF87a" {
        return Some((1, 1));
    }
    let signature = b.starts_with(b"GIF87a") || b.starts_with(b"GIF89a");
    // The screen descriptor gives the size, the image's own size is not read (gifScreen20x10).
    let measured = signature && b.len() >= 13 && matches!(b[10], 0x84 | 0x87);
    measured.then_some((le16(b, 6)?, le16(b, 8)?))
}

fn bmp(b: &[u8]) -> Option<(i32, i32)> {
    if b.len() == 14 {
        // bmpFileHeaderOnly: 'BM', 150 bytes, 54 as the offset of the pixels.
        return (le32(b, 10) == Some(54)).then_some((1, 1));
    }
    let (header, width, height) = (le32(b, 14)?, le32(b, 18)?, le32(b, 22)?);
    let kind = b.len() >= 54 && header == 40 && le16(b, 28)? == 24 && le32(b, 30)? == 0;
    (kind && width > 0 && height != 0).then_some((width, height.checked_abs()?))
}

fn construct(_: &mut Session, _: Option<&Rc<DotNetObject>>, args: &[Value]) -> Result<Value, Signal> {
    let [stream @ Value::Library(..)] = args else {
        return unsupported(format!(
            "DotNet new {IMAGE_HANDLER} with an argument other than one InStream (not measured)"
        ));
    };
    // The reader answers for every state of the stream (a stream the probe did not measure refuses there).
    let (bytes, made) = match al_builtins::stream::peek_whole(&mut stream.clone()) {
        Ok(peeked) => peeked,
        Err(signal) => {
            if matches!(&signal, Signal::Error(e) if e.code == "NotInitialized") {
                assume(Assumption::ImageHandlerMeasuredImages);
            }
            return Err(signal);
        }
    };
    let size = match made {
        Made::Resource | Made::ReportLayout => not_an_image(&bytes),
        _ => measured_size(&bytes),
    };
    let Some((width, height)) = size else {
        let why = if windows_check_open(&bytes) {
            "a TIFF, ICO, WebP or OS/2 BMP header: the Linux BC that measured it may differ from Windows (Windows nightly check open)"
        } else {
            "an image header the probes do not measure"
        };
        return unsupported(format!("DotNet new {IMAGE_HANDLER} of {why}"));
    };
    assume(Assumption::ImageHandlerMeasuredImages);
    al_builtins::stream_ctor_read::mark_read_at_start(stream);
    Ok(Value::DotNet(Rc::new(DotNetObject::new(DotNetKind::Internal {
        type_name: IMAGE_HANDLER.into(),
        state: RefCell::new(vec![Value::Integer(width), Value::Integer(height)]),
    }))))
}

fn side(this: Option<&Rc<DotNetObject>>, args: &[Value], at: usize) -> Result<Value, Signal> {
    if let (Some(o), []) = (this, args)
        && let DotNetKind::Internal { state, .. } = &o.kind
    {
        assume(Assumption::ImageHandlerMeasuredImages);
        return Ok(state.borrow()[at].clone());
    }
    unsupported(format!(
        "DotNet {IMAGE_HANDLER} Width or Height with arguments (not measured)"
    ))
}

fn width(_: &mut Session, this: Option<&Rc<DotNetObject>>, args: &[Value]) -> Result<Value, Signal> {
    side(this, args, 0)
}

fn height(_: &mut Session, this: Option<&Rc<DotNetObject>>, args: &[Value]) -> Result<Value, Signal> {
    side(this, args, 1)
}

fn out_of_range<T>(message: &str, parameter: &str, value: i32) -> Result<T, Signal> {
    assume(Assumption::ImageHandlerMeasuredImages);
    raise(
        format!(
            "A call to {IMAGE_HANDLER}.ResizeImage failed with this message: {message} (Parameter '{parameter}')\nActual value was {value}."
        ),
        "DotNetInvoke:ArgumentOutOfRange",
    )
}

/// ImageHandlerScale.al:217-276 (sides, quality 90) and :364-418 (quality, 20 x 10).
fn resize_image(_: &mut Session, _: Option<&Rc<DotNetObject>>, args: &[Value]) -> Result<Value, Signal> {
    const SIDE: &str = "Dimension may not be less than or equal to zero.";
    let [Value::Integer(w), Value::Integer(h), Value::Integer(q)] = args else {
        return unsupported(format!(
            "DotNet {IMAGE_HANDLER}.ResizeImage with arguments other than three Integers (not measured)"
        ));
    };
    let (sides_valid, quality_valid) = (*w >= 1 && *h >= 1, (1..=100).contains(q));
    match (sides_valid, quality_valid) {
        (false, true) if *w <= 0 => out_of_range(SIDE, "width", *w),
        (false, true) => out_of_range(SIDE, "height", *h),
        (true, false) => out_of_range(
            "Image quality must be an integer in the range 1..100.",
            "imageQuality",
            *q,
        ),
        (true, true) => unsupported(format!(
            "DotNet {IMAGE_HANDLER}.ResizeImage: the bytes of a resized image are not measured (corpus PR 1848 reads only their size)"
        )),
        (false, false) => unsupported(format!(
            "DotNet {IMAGE_HANDLER}.ResizeImage with a side and the quality both out of range (which error comes first is not measured)"
        )),
    }
}

fn member(name: &str, kind: MemberKind, file_line: &str, f: super::registry::MemberFn) -> RegistryMember {
    RegistryMember {
        name: name.into(),
        kind,
        pin: Pin::Probe(format!(
            "probe {DIR}/{file_line} (corpus PR 1848, merged, not in the pin; assumption image-handler-measured-images)"
        )),
        call: f,
        call_ref: None,
    }
}

pub fn types() -> Vec<RegistryType> {
    vec![RegistryType {
        clr_name: IMAGE_HANDLER.into(),
        members: vec![
            member(
                "ImageHandler",
                MemberKind::Construct,
                "ImageHandlerGetSize.al:48",
                construct,
            ),
            member("Width", MemberKind::Get, "ImageHandlerGetSize.al:48", width),
            member("Height", MemberKind::Get, "ImageHandlerGetSize.al:48", height),
            member(
                "ResizeImage",
                MemberKind::Call,
                "ImageHandlerScale.al:217",
                resize_image,
            ),
        ],
    }]
}

#[cfg(test)]
mod tests {
    use super::{measured_size, not_an_image, windows_check_open};

    #[test]
    fn headers_outside_the_measured_shapes_give_none() {
        let mut png = b"\x89PNG\r\n\x1a\n\0\0\0\x0dIHDR\0\0\0\x08\0\0\0\x04\x08\x02\0\0\0abcd".to_vec();
        assert_eq!(measured_size(&png), Some((8, 4)));
        png[25] = 3; // palette
        assert_eq!(measured_size(&png), None);
        png[25] = 2;
        png[28] = 1; // interlaced
        assert_eq!(measured_size(&png), None);
        assert_eq!(measured_size(&png[..29]), None, "header chunk without its checksum");
        assert_eq!(measured_size(&[0x01, 0x02, 0x03]), None, "other binary bytes");
        assert_eq!(measured_size(b"GIF89a\x08\0\x04\0\x84\0\0"), Some((8, 4)));
        assert_eq!(
            measured_size(b"GIF89a\x08\0\x04\0\x04\0\0"),
            None,
            "no global colour table"
        );
        assert_eq!(measured_size(b"GIF87a\x08\0"), None, "a cut screen descriptor");
        assert_eq!(measured_size(b"BMW is a car"), None, "text with a BMP signature");
        assert_eq!(measured_size(b"some text"), Some((1, 1)));
        assert_eq!(measured_size(b"<svg>\n</svg>\n"), Some((1, 1)), "text lines");
        assert_eq!(measured_size(&[0; 40]), Some((1, 1)));
        assert_eq!(measured_size(b""), Some((1, 1)));
    }

    #[test]
    fn jpeg_cuts_and_frames() {
        let app0 = b"\xFF\xD8\xFF\xE0\0\x10JFIF\0\x01\x01\0\0\x01\0\x01\0\0";
        assert_eq!(measured_size(&app0[..2]), Some((1, 1)));
        assert_eq!(measured_size(app0), Some((1, 1)));
        assert_eq!(measured_size(&app0[..10]), None, "cut inside the first segment");
        let mut frame = app0.to_vec();
        frame.extend_from_slice(b"\xFF\xC0\0\x11\x08\0\x04\0\x08\x03\x01\x22\0\x02\x11\x01\x03\x11\x01");
        assert_eq!(measured_size(&frame), Some((8, 4)));
        assert_eq!(
            measured_size(&frame[..frame.len() - 1]),
            None,
            "cut inside the components"
        );
        assert_eq!(
            measured_size(&frame[..app0.len() + 6]),
            Some((1, 1)),
            "cut after the height's first byte"
        );
        assert_eq!(
            measured_size(&frame[..app0.len() + 7]),
            None,
            "cut elsewhere in the frame header"
        );
        frame[app0.len() + 1] = 0xC2;
        assert_eq!(measured_size(&frame), None, "a progressive frame that is no whole file");
    }

    #[test]
    fn bmp_headers() {
        let mut bmp = b"BM\x96\0\0\0\0\0\0\0\x36\0\0\0\x28\0\0\0\x08\0\0\0\x04\0\0\0\x01\0\x18\0\0\0\0\0".to_vec();
        bmp.resize(54, 0);
        assert_eq!(measured_size(&bmp), Some((8, 4)));
        bmp[22..26].copy_from_slice(&(-4i32).to_le_bytes());
        assert_eq!(measured_size(&bmp), Some((8, 4)), "top-down");
        assert_eq!(measured_size(&bmp[..14]), Some((1, 1)), "the file header alone");
        assert_eq!(measured_size(&bmp[..30]), None);
        bmp[14] = 12; // OS/2 core header
        assert_eq!(measured_size(&bmp), None);
        assert!(windows_check_open(&bmp));
    }

    #[test]
    fn signatures_of_the_open_windows_check_give_none() {
        for b in [
            &b"II*\0\x08\0\0\0"[..],
            b"MM\0*",
            &[0, 0, 1, 0, 1, 0],
            b"RIFF\x10\0\0\0WEBPVP8L",
        ] {
            assert_eq!(measured_size(b), None);
            assert!(windows_check_open(b));
        }
    }

    #[test]
    fn not_an_image_is_1x1_for_files_and_none_for_every_image_signature() {
        for b in [
            &b"hello"[..],
            b"PK\x03\x04docx",
            &[0x00, 0xFF, 0x10],
            b"RIFF\x10\0\0\0WAVEfmt ",
            b"",
        ] {
            assert_eq!(not_an_image(b), Some((1, 1)), "{b:?}");
        }
        for b in [
            &b"\x89PNG\r\n"[..],
            &[0xFF, 0xD8, 0xFF],
            b"GIF89a",
            b"BM6\0",
            b"II*\0",
            b"MM\0*",
            &[0, 0, 1, 0],
            b"RIFF\x10\0\0\0WEBPVP8L",
        ] {
            assert_eq!(not_an_image(b), None, "{b:?}");
        }
    }
}
