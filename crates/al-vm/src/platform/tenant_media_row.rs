//! The Description, Mime Type and File Name of the Tenant Media row of an imported media.

use al_builtins::media::MediaObject;

/// The three columns of `o`'s Tenant Media row, or why they are not known.
/// - A two or three argument import of content that is no PNG, with no MIME type: `application/octet-stream`
///   (corpus:"LT Y48 Tenant Media Rows"/TM_DeleteRowOfHeldMedia `tm row before` of a three argument import keeps its type; corpus:"LT Y48 Tenant Media Rows"/TMS_RowsOfMediaSetImport `item 1
///   tm row` and corpus:"LT Y48 Tenant Media Rows"/TM_DeleteRowOfHeldMedia, two argument imports into a MediaSet and a Media field). A PNG's type is
///   `image/png` (corpus:"PX Media Probe"), set by the import.
/// - A four argument import with a blank description and MIME type (Base Application's Document Attachment.ImportAttachment):
///   Description blank, File Name the given name, Mime Type from its extension: `.txt` text/plain, none
///   application/octet-stream, `.PDF` application/pdf (corpus:"LT Y48 Tenant Media Rows"/TM_RowOfFourArgImport, BC 27.5, 28.5,
///   29.0 and a SaaS sandbox), `.json` application/json, `.TXT` text/plain, `.csv` text/csv, `.xml` text/xml (corpus:"LT Y48 Tenant Media Rows"/TM_RowOfFourArgImport_MoreNames
///   TM_RowOfFourArgImport_MoreNames, writer Y57). Another extension, or a description or MIME type next to the file name, is
///   not pinned. An `.xlsx` or `.docx` name on content that is no Office document raises at the import (al-builtins `media`).
pub(super) fn columns(o: &MediaObject) -> Result<(String, String, String), String> {
    const OCTET: &str = "application/octet-stream";
    if o.file_name.is_empty() {
        let mime = if o.mime.is_empty() { OCTET } else { &o.mime };
        return Ok((o.description.clone(), mime.to_string(), String::new()));
    }
    let not_pinned = || {
        "a Tenant Media row of a media imported with a file name: its Description and Mime Type are pinned only for a blank \
         description and MIME type and a file name ending in .txt, .pdf, .json, .csv, .xml or no extension"
            .to_string()
    };
    if !o.description.is_empty() || !o.mime.is_empty() {
        return Err(not_pinned());
    }
    let extension = o.file_name.rsplit_once('.').map(|(_, e)| e.to_ascii_lowercase());
    let mime = match extension.as_deref() {
        None => OCTET,
        Some("txt") => "text/plain",
        Some("pdf") => "application/pdf",
        Some("json") => "application/json",
        Some("csv") => "text/csv",
        Some("xml") => "text/xml",
        Some(_) => return Err(not_pinned()),
    };
    Ok((String::new(), mime.to_string(), o.file_name.clone()))
}
