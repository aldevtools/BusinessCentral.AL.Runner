//! The picture check of `Media.ImportStream` and `MediaSet.ImportStream` with three arguments (al-runner issue 10777).
//!
//! On major 27 and 28 a MIME type that is one of the picture types makes BC load the bytes as a picture, and bytes that are none
//! raise "The media object could not be loaded because it is not a valid image type, such as JPEG, GIF, or PNG." (code
//! `ImageLoadError:Argument`) before any media, Tenant Media row or set is made. The bytes decide, not the type
//! (corpus-pr2216:"LT MV Import Mime", open corpus PR 2216, tests/al-language/streams/media/MediaImportMimeValidation.al,
//! `Media_ImportStream_ImageMime_NotAPicture_Raises` and `MediaSet_ImportStream_ImageMime_NotAPicture_Raises`, `#if not BC29PLUS`;
//! assumption `media-image-mime-validated`). Every other call keeps the import `media::import_object` makes.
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

/// The first byte of each picture format the probe imported (PNG `89`, JPEG `FF`, GIF `G`, BMP `B`, TIFF `I` and `M`, icon `00`).
const PICTURE_LEAD_BYTES: [u8; 7] = [0x89, 0xFF, b'G', b'B', b'I', b'M', 0x00];

/// The bytes the probe imported that BC did not load as a picture, as a class: the first three bytes of a JPEG alone (`FF D8 FF`),
/// or bytes that start with no picture format's first byte (text, an SVG file, a WebP file, 64 random bytes). Bytes that start
/// with a picture's first byte but are no picture (corrupt files, text that starts with `B`) are not measured: they stay with `import_object`.
fn measured_not_a_picture(bytes: &[u8]) -> bool {
    bytes == [0xFF, 0xD8, 0xFF] || bytes.first().is_some_and(|b| !PICTURE_LEAD_BYTES.contains(b))
}

/// Raises BC's error for bytes that are no picture under a picture MIME type, on a major that validates (3 arguments are the caller's check).
pub(crate) fn check(c: &dyn Ctx, bytes: &[u8], mime: &str) -> Result<(), Signal> {
    if MEASURED_PICTURE_MIMES.contains(&mime) && measured_not_a_picture(bytes) && c.media_image_mime_validated() {
        assume(Assumption::MediaImageMimeValidated);
        return raise(NOT_AN_IMAGE, NOT_AN_IMAGE_CODE);
    }
    Ok(())
}
