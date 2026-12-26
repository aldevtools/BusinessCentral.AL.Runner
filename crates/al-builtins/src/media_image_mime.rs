//! The picture check of `Media.ImportStream` and `MediaSet.ImportStream` (al-runner issue 10777).
//!
//! On major 27 and 28 a MIME type that is one of the picture types makes BC load the bytes as a picture, and bytes that are none
//! raise "The media object could not be loaded because it is not a valid image type, such as JPEG, GIF, or PNG." (code
//! `ImageLoadError:Argument`) before any media, Tenant Media row or set is made. The bytes decide, not the type
//! (corpus-pr2216:"LT MV Import Mime", corpus PR 2216, tests/al-language/streams/media/MediaImportMimeValidation.al,
//! `Media_ImportStream_ImageMime_NotAPicture_Raises` and `MediaSet_ImportStream_ImageMime_NotAPicture_Raises`, `#if not BC29PLUS`;
//! assumption `media-image-mime-validated`; the signature, source and state cells are in corpus PR 2531,
//! MediaImportMimeSignatures.al). The 3- and 4-argument forms check under a picture MIME type; `Media.ImportStream` with four
//! arguments and an empty MIME type takes the type from the file name's extension (corpus-pr2577:"LT MSP Position"). Every other
//! call keeps the import `media::import_object` makes.
//!
//! Entry point: `check`.

use crate::assumptions::{Assumption, HitBits, assume};
use crate::native::{AlError, Ctx, ErrorOrigin, Signal, raise};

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

/// The file name extensions under which an empty MIME type makes BC check the bytes, in any case
/// (corpus-pr2577:"LT MSP Position"). `svg`, `pdf`, a name without a dot and a name that ends in a space were measured not to.
const PICTURE_EXTENSIONS: [&str; 14] = [
    "png", "jpg", "jpeg", "jpe", "jfif", "gif", "bmp", "dib", "tif", "tiff", "webp", "ico", "emf", "wmf",
];

pub(crate) fn has_picture_extension(file_name: &str) -> bool {
    file_name
        .rsplit_once('.')
        .is_some_and(|(_, ext)| PICTURE_EXTENSIONS.iter().any(|p| p.eq_ignore_ascii_case(ext)))
}

/// The bytes BC did not load as a picture: none of [`PICTURE_SIGNATURES`] starts them, or they are one of
/// [`SIGNATURE_ONLY_NOT_A_PICTURE`]. The start of a longer signature raises too, alone or followed by other bytes
/// (MediaImportMimeSignatures.al `ImportStream_ImagePng_PartialSignature_Raises`). No bytes are none too (an import
/// without a MIME type of a source with nothing left; a picture MIME type there is `media_nothing_left`'s).
fn measured_not_a_picture(bytes: &[u8]) -> bool {
    let signed = PICTURE_SIGNATURES.iter().any(|s| bytes.starts_with(s));
    SIGNATURE_ONLY_NOT_A_PICTURE.contains(&bytes) || !signed
}

/// Leaves the picture load error as the last error of an import without a MIME type that succeeds with content that is no
/// picture, also no content at all (corpus PR 2771, assumption `media-import-not-a-picture-error`). The flag counts for a reader of the error.
pub(crate) fn note_not_a_picture(c: &mut dyn Ctx, bytes: &[u8]) {
    if measured_not_a_picture(bytes) && c.media_image_mime_validated() {
        let mut error = AlError {
            message: NOT_AN_IMAGE.into(),
            code: NOT_AN_IMAGE_CODE.into(),
            origin: ErrorOrigin::SameText,
            ..Default::default()
        };
        error.read_hits = HitBits::EMPTY.with(Assumption::MediaImportNotAPictureError);
        c.set_last_error(error);
    }
}

/// Whether the import goes on: `false` for bytes that are no picture under a picture MIME type, on a major that validates
/// (`file_name` counts only when `mime` is empty), when the call's result is used. BC then raises nothing, answers the null Guid and keeps
/// the error text (corpus:"LT Y51 DotNet Builtin Args"/DotNetMemoryStream_MediaImportStream_Png). Without the result it raises.
pub(crate) fn check(c: &mut dyn Ctx, bytes: &[u8], mime: &str, file_name: &str) -> Result<bool, Signal> {
    let picture = MEASURED_PICTURE_MIMES.contains(&mime) || (mime.is_empty() && has_picture_extension(file_name));
    if picture && measured_not_a_picture(bytes) && c.media_image_mime_validated() {
        return fail_not_a_picture(c);
    }
    Ok(true)
}

/// The load of content that is no picture, under a type BC loads as one.
pub(crate) fn fail_not_a_picture(c: &mut dyn Ctx) -> Result<bool, Signal> {
    assume(Assumption::MediaImageMimeValidated);
    fail_load(c, NOT_AN_IMAGE, NOT_AN_IMAGE_CODE)
}

/// An import whose content BC fails to load: a statement raises; a call whose result is used raises nothing, keeps the error
/// as the last one and goes no further (`false`).
pub(crate) fn fail_load(c: &mut dyn Ctx, message: &str, code: &str) -> Result<bool, Signal> {
    match raise(message, code) {
        Err(Signal::Error(e)) if c.ret_used() => {
            c.set_last_error(*e);
            Ok(false)
        }
        other => other,
    }
}
