//! The BC server class `Microsoft.Dynamics.Nav.ImageProcessing.ImageHandler` behind Base Application's "Image Handler
//! Management" (GetImageSize, GetImageSizeBlob, ScaleDown, ScaleDownFromBlob), served here (ADR-038, amendment
//! 2026-12-05: the real class draws with GDI+, which the sidecar cannot load off Windows). Measured by corpus PR 1848 (merged, not in the pin yet;
//! assumption `image-handler-measured-images`), the same on BC 27.5, 28.5 and 29.0, in
//! tests/al-language/session-system/system-application/lt-image-handler/:
//!
//! - The constructor takes an InStream at its start and reads the size from the header: PNG, JPEG, GIF and BMP of the
//!   probe's shapes ([`measured_size`]) give their width and height; empty input, plain text, zero bytes, TIFF, ICO and WebP
//!   give 1 x 1 (ImageHandlerGetSize.al:48-192, ImageHandlerErrors.al:59-140). A PNG with only its signature and header, one
//!   without its end and one with a wrong header checksum give the header's size (ImageHandlerErrors.al:101-140). The AL
//!   stream stays at its start (`position` 1, `eos` No, ImageHandlerGetSize.al:48-192), and a second handler on it reads the
//!   same size (:194). An InStream never created raises `NavInStream variable not initialized.` (NotInitialized, :361).
//! - `Width` and `Height` answer that size.
//! - `ResizeImage(Width, Height, Quality)`: a width of 0 or less, then a height of 0 or less, raise ArgumentOutOfRange
//!   naming the parameter and its value, with the quality valid (ImageHandlerScale.al:217-276); a quality outside 1..100 with
//!   both sides valid raises ArgumentOutOfRange naming `imageQuality` (:364-418, 1 and 100 resize).
//!
//! Refused, because the probe does not measure it: the bytes of a resized image (the probe sees only that they are a PNG
//! of a size it reads back, so every successful `ResizeImage` refuses); a stream that does not stand at its start (the
//! size is measured, :225, the position afterwards is not); a cleared stream; a header outside [`measured_size`]; any
//! other argument kind; and both a side and the quality out of range in one call.

use super::registry::{MemberKind, Pin, RegistryMember, RegistryType};
use crate::Session;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::dotnet_sigs::IMAGE_HANDLER;
use al_builtins::native::{Signal, raise, unsupported};
use al_builtins::value::{DotNetKind, DotNetObject, LibraryValue, Value};
use std::cell::RefCell;
use std::rc::Rc;

const DIR: &str = "tests/al-language/session-system/system-application/lt-image-handler";

/// The width and height the handler reads from `bytes`, for the shapes corpus PR 1848 measured; `None` for any other.
/// ImageHandlerImages.al holds the inputs: PNG of bit depth 8, colour type 2 (RGB) or 6 (RGBA), no interlace, with the
/// whole header chunk (33 bytes; its checksum is not read, ImageHandlerErrors.al:129); JPEG of a JFIF APP0 and
/// quantization tables before a baseline frame of precision 8 and 3 components; GIF87a with a global colour table whose
/// first image fills the screen from 0,0; BMP with a 40-byte header, 24 bits, no compression and positive sides; and the
/// inputs that give 1 x 1: none, plain ASCII text, zero bytes, and the TIFF (`II*\0`), ICO (`00 00 01 00`) and WebP
/// (`RIFF....WEBP`) signatures. A PNG, JPEG, GIF or BMP signature with another header is not measured.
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
    let one = b.is_empty()
        || b.iter().all(|&c| c == 0)
        || b.iter().all(|&c| (0x20..=0x7E).contains(&c))
        || b.starts_with(b"II*\0")
        || b.starts_with(&[0, 0, 1, 0])
        || (b.starts_with(b"RIFF") && b.get(8..12) == Some(b"WEBP"));
    one.then_some((1, 1))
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
    let kind = b.get(24..29)? == [8, 2, 0, 0, 0] || b.get(24..29)? == [8, 6, 0, 0, 0];
    (header && kind).then_some((be32(b, 16)?, be32(b, 20)?))
}

fn jpeg(b: &[u8]) -> Option<(i32, i32)> {
    let mut at = 2;
    loop {
        let marker = *b.get(at..at + 2)?.get(1).filter(|_| b[at] == 0xFF)?;
        match marker {
            0xE0 | 0xDB => at += 2 + usize::try_from(be16(b, at + 2)?).ok()?,
            0xC0 if b.get(at + 4) == Some(&8) && b.get(at + 9) == Some(&3) => {
                return Some((be16(b, at + 7)?, be16(b, at + 5)?));
            }
            _ => return None,
        }
    }
}

fn gif(b: &[u8]) -> Option<(i32, i32)> {
    let (width, height, flags) = (le16(b, 6)?, le16(b, 8)?, *b.get(10)?);
    if !b.starts_with(b"GIF87a") || flags & 0x80 == 0 {
        return None;
    }
    let image = 13 + 3 * (2usize << (flags & 7));
    let fills = b.get(image) == Some(&b',')
        && le16(b, image + 1)? == 0
        && le16(b, image + 3)? == 0
        && le16(b, image + 5)? == width
        && le16(b, image + 7)? == height;
    fills.then_some((width, height))
}

fn bmp(b: &[u8]) -> Option<(i32, i32)> {
    let (header, width, height) = (le32(b, 14)?, le32(b, 18)?, le32(b, 22)?);
    let kind = header == 40 && le16(b, 28)? == 24 && le32(b, 30)? == 0;
    (kind && width > 0 && height > 0).then_some((width, height))
}

fn construct(_: &mut Session, _: Option<&Rc<DotNetObject>>, args: &[Value]) -> Result<Value, Signal> {
    let [Value::Library(_, h)] = args else {
        return unsupported(format!(
            "DotNet new {IMAGE_HANDLER} with an argument other than one InStream (not measured)"
        ));
    };
    let bytes = match &*h.borrow() {
        LibraryValue::Empty => {
            assume(Assumption::ImageHandlerMeasuredImages);
            return Err(al_builtins::xml::uninitialized("InStream"));
        }
        LibraryValue::InStream(st) if st.pos == 0 => st.rest(),
        LibraryValue::InStream(_) => {
            return unsupported(format!(
                "DotNet new {IMAGE_HANDLER} of an InStream that does not stand at its start (the position afterwards is not measured)"
            ));
        }
        _ => {
            return unsupported(format!(
                "DotNet new {IMAGE_HANDLER} of a stream that is not open (not measured)"
            ));
        }
    };
    let Some((width, height)) = measured_size(&bytes) else {
        return unsupported(format!(
            "DotNet new {IMAGE_HANDLER} of an image header corpus PR 1848 does not measure"
        ));
    };
    assume(Assumption::ImageHandlerMeasuredImages);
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
            "{DIR}/{file_line} (corpus PR 1848, merged, not in the pin; assumption image-handler-measured-images)"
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
    use super::measured_size;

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
        assert_eq!(measured_size(b"MM\0*\0\0\0\x08"), None, "big-endian TIFF");
        assert_eq!(measured_size(&[0x01, 0x02, 0x03]), None, "other binary bytes");
        assert_eq!(measured_size(b"GIF89a\x08\0\x04\0\x84\0\0"), None);
        assert_eq!(measured_size(b"BMW is a car"), None, "text with a BMP signature");
        assert_eq!(measured_size(b"some text"), Some((1, 1)));
        assert_eq!(measured_size(&[0; 40]), Some((1, 1)));
        assert_eq!(measured_size(b""), Some((1, 1)));
    }
}
