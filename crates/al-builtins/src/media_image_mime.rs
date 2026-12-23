//! The picture check of `Media.ImportStream` and `MediaSet.ImportStream` with three arguments (al-runner issue 10777).
//!
//! On major 27 and 28 a MIME type that is one of the picture types makes BC load the bytes as a picture, and bytes that are none
//! raise "The media object could not be loaded because it is not a valid image type, such as JPEG, GIF, or PNG." (code
//! `ImageLoadError:Argument`) before any media, Tenant Media row or set is made. The bytes decide, not the type
//! (corpus-pr2216:"LT MV Import Mime", open corpus PR 2216, tests/al-language/streams/media/MediaImportMimeValidation.al,
//! `Media_ImportStream_ImageMime_NotAPicture_Raises` and `MediaSet_ImportStream_ImageMime_NotAPicture_Raises`, `#if not BC29PLUS`;
//! assumption `media-image-mime-validated`; the signature, source and state cells are in open corpus PR 2531,
//! MediaImportMimeSignatures.al). Every other call keeps the import `media::import_object` makes.
//!
//! Entry point: `check`.

use crate::assumptions::{Assumption, assume};
use crate::native::{Ctx, Signal, raise};

/// The text and code BC gives (MediaImportMimeValidation.al `NotAnImage`; corpus:"LT Y48 Tenant Media Rows"/Suspect_TM_RowOfOwnImport_ImageMimeOnText).
const NOT_AN_IMAGE: &str =
    "The media object could not be loaded because it is not a valid image type, such as JPEG, GIF, or PNG.";
const NOT_AN_IMAGE_CODE: &str = "ImageLoadError:Argument";

/// The MIME types the probe measured as picture types (every one of its `image/*` cells but `image/svg+xml`, which loads no picture),
/// each by equality; `IMAGE/PNG` is the one upper-case spelling measured.
const MEASURED_PICTURE_MIMES: [&str; 8] = [
    "image/png",
    "image/jpeg",
    "image/gif",
    "image/bmp",
    "image/tiff",
    "image/webp",
    "image/x-icon",
    "IMAGE/PNG",
];

/// The leading bytes under which BC loaded a picture: PNG, JPEG, `GIF8`, BMP, TIFF of both byte orders, icon, EMF and a
/// placeable WMF. BC loads on the signature alone for some of these (`BMW is a car maker`, `FF D8` and junk).
const PICTURE_SIGNATURES: [&[u8]; 9] = [
    &[0x89, 0x50, 0x4E, 0x47],
    &[0xFF, 0xD8],
    b"GIF8",
    b"BM",
    &[0x49, 0x49, 0x2A, 0x00],
    &[0x4D, 0x4D, 0x00, 0x2A],
    &[0x00, 0x00, 0x01, 0x00],
    &[0x01, 0x00, 0x00, 0x00],
    &[0xD7, 0xCD, 0xC6, 0x9A],
];

/// Bytes that start with a signature and BC does not load, each by equality.
const SIGNATURE_ONLY_NOT_A_PICTURE: [&[u8]; 3] = [&[0xFF, 0xD8, 0xFF], b"BM", b"GIF89a"];

/// The bytes BC did not load as a picture: none of [`PICTURE_SIGNATURES`] starts them, or they are one of
/// [`SIGNATURE_ONLY_NOT_A_PICTURE`]. Two or more bytes that are the start of a longer signature (`89 50`) are not measured
/// and stay with `import_object`, as does an empty stream.
fn measured_not_a_picture(bytes: &[u8]) -> bool {
    let signed = PICTURE_SIGNATURES.iter().any(|s| bytes.starts_with(s));
    let cut = bytes.len() > 1 && PICTURE_SIGNATURES.iter().any(|s| s.starts_with(bytes));
    !bytes.is_empty() && (SIGNATURE_ONLY_NOT_A_PICTURE.contains(&bytes) || (!signed && !cut))
}

/// Whether the import goes on: `false` for bytes that are no picture under a picture MIME type, on a major that validates
/// (3 arguments are the caller's check), when the call's result is used. BC then raises nothing, answers the null Guid and keeps
/// the error text (corpus:"LT Y51 DotNet Builtin Args"/DotNetMemoryStream_MediaImportStream_Png). Without the result it raises.
pub(crate) fn check(c: &mut dyn Ctx, bytes: &[u8], mime: &str) -> Result<bool, Signal> {
    if MEASURED_PICTURE_MIMES.contains(&mime) && measured_not_a_picture(bytes) && c.media_image_mime_validated() {
        assume(Assumption::MediaImageMimeValidated);
        return match raise(NOT_AN_IMAGE, NOT_AN_IMAGE_CODE) {
            Err(Signal::Error(e)) if c.ret_used() => {
                c.set_last_error(*e);
                Ok(false)
            }
            other => other,
        };
    }
    Ok(true)
}
