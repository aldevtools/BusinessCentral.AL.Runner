//! What `ImportStream` makes of a source that holds bytes and has none left: it imports 0 bytes, and a MIME type whose content
//! BC loads (a picture, an Office document) fails on them. The type is the MIME argument, whatever a file name says; a blank one
//! with a file name takes it from the name's extension, and a call with neither loads no content. Every value was read on a local
//! BC of major 28 (corpus PR 2771, assumption `media-import-nothing-left`; a source without bytes is `media::empty_import`'s).
//!
//! Entry point: `check`.

use crate::assumptions::{Assumption, assume};
use crate::native::{Ctx, Signal};

/// The Office types whose load fails, each with the extensions a file name takes it from. A type that is not listed imports,
/// also one that reads like an Office type (`application/vnd.ms-nothing`, `application/vnd.ms-officetheme`).
const OFFICE: [(&str, &[&str]); 22] = [
    ("application/msword", &["doc", "dot"]),
    (
        "application/vnd.openxmlformats-officedocument.wordprocessingml.document",
        &["docx"],
    ),
    (
        "application/vnd.openxmlformats-officedocument.wordprocessingml.template",
        &["dotx"],
    ),
    ("application/vnd.ms-word.document.macroEnabled.12", &["docm"]),
    ("application/vnd.ms-word.template.macroEnabled.12", &["dotm"]),
    ("application/vnd.ms-excel", &["xls", "xlt", "xla"]),
    (
        "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
        &["xlsx"],
    ),
    (
        "application/vnd.openxmlformats-officedocument.spreadsheetml.template",
        &["xltx"],
    ),
    ("application/vnd.ms-excel.sheet.macroEnabled.12", &["xlsm"]),
    ("application/vnd.ms-excel.sheet.binary.macroEnabled.12", &["xlsb"]),
    ("application/vnd.ms-excel.template.macroEnabled.12", &["xltm"]),
    ("application/vnd.ms-excel.addin.macroEnabled.12", &["xlam"]),
    ("application/vnd.ms-powerpoint", &["ppt", "pot", "pps"]),
    (
        "application/vnd.openxmlformats-officedocument.presentationml.presentation",
        &["pptx"],
    ),
    (
        "application/vnd.openxmlformats-officedocument.presentationml.slideshow",
        &["ppsx"],
    ),
    (
        "application/vnd.openxmlformats-officedocument.presentationml.template",
        &["potx"],
    ),
    (
        "application/vnd.openxmlformats-officedocument.presentationml.slide",
        &["sldx"],
    ),
    ("application/vnd.ms-powerpoint.presentation.macroEnabled.12", &["pptm"]),
    ("application/vnd.ms-powerpoint.slideshow.macroEnabled.12", &["ppsm"]),
    ("application/vnd.ms-powerpoint.template.macroEnabled.12", &["potm"]),
    ("application/vnd.ms-powerpoint.addin.macroEnabled.12", &["ppam"]),
    ("application/vnd.ms-powerpoint.slide.macroEnabled.12", &["sldm"]),
];

/// Whether the import of no bytes goes on: `false` when the load fails and the call's result is used (without it, it raises).
pub(crate) fn check(c: &mut dyn Ctx, mime: &str, file_name: &str) -> Result<bool, Signal> {
    assume(Assumption::MediaImportNothingLeft);
    let by_name = mime.is_empty() && !file_name.is_empty();
    let extension = file_name.rsplit_once('.').map_or("", |(_, e)| e);
    // The error names the MIME type as the call wrote it, or the listed one of the extension.
    let office = OFFICE.iter().find_map(|(office, extensions)| {
        if by_name {
            extensions
                .iter()
                .any(|e| e.eq_ignore_ascii_case(extension))
                .then_some(*office)
        } else {
            office.eq_ignore_ascii_case(mime).then_some(mime)
        }
    });
    if let Some(office) = office {
        let message = crate::media_word_package::corrupt_header(office);
        return crate::media_image_mime::fail_load(c, &message, crate::media_word_package::UNSUPPORTED_FORMAT);
    }
    // Every `image/` type in any spelling, with or without a parameter, but exactly `image/svg+xml`.
    let picture = if by_name {
        crate::media_image_mime::has_picture_extension(file_name) || extension.eq_ignore_ascii_case("avif")
    } else {
        mime.get(..6).is_some_and(|p| p.eq_ignore_ascii_case("image/")) && mime != "image/svg+xml"
    };
    if picture && c.media_image_mime_validated() {
        return crate::media_image_mime::fail_not_a_picture(c);
    }
    Ok(true)
}
