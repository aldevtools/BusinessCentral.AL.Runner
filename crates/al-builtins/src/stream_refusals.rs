//! The refusal of a look at a marked buffer: one message per mark of [`crate::stream`].

use crate::native::Signal;
use crate::stream::{
    DOTNET_BRIDGE_OVERWRITTEN, DOTNET_WRITE_AFTER_CLOSE, LAYOUT_FILE_GENERATED, MEDIA_DOCX_REZIPPED,
    MEDIA_JPG_HOLDING_PNG, MEDIA_LOGO_ICON_UNMEASURED, MEDIA_PNG_STORED_REENCODED, MEDIA_REENCODED,
    MEDIA_SET_FILE_REENCODED, PACKAGE_CARRIED, QUERY_METADATA, SAVED_OPTION_DATA, TENANT_LAYOUT_STORED,
    UNLOADED_THEN_LOADED, UNLOADED_WRITE, WORKBOOK_OPEN,
};

/// The refusal for a look at the output of a report that was run for its effects only (ADR-040).
pub fn render_pending_error(report: &str) -> Signal {
    if crate::placeholder_output::is_placeholder(report) {
        return crate::placeholder_output::refusal(report);
    }
    if report == UNLOADED_WRITE {
        return Signal::Unsupported(
            "a Blob written through a stream after the record was read without CalcFields, shorter than its stored content \
             (whether the stored bytes stay after the new ones is not pinned)"
                .into(),
        );
    }
    if report == UNLOADED_THEN_LOADED {
        return Signal::Unsupported(
            "a Blob written through a stream created before CalcFields loaded it, after a read without CalcFields \
             (whether the write replaces the content is not pinned)"
                .into(),
        );
    }
    if report == PACKAGE_CARRIED {
        return Signal::Unsupported(
            "a file .NET saved with content carried unread in it (a re-encoded or re-zipped media whose bytes are not pinned)".into(),
        );
    }
    if report == MEDIA_SET_FILE_REENCODED {
        return Signal::Unsupported(
            "a file MediaSet.ExportFile wrote for an item BC re-encodes (its bytes are not pinned)".into(),
        );
    }
    if report == MEDIA_REENCODED {
        return Signal::Unsupported(
            "the bytes Media.ExportStream gives on a major that re-encodes an imported PNG (not pinned)".into(),
        );
    }
    if report == MEDIA_PNG_STORED_REENCODED {
        return Signal::Unsupported(
            "the stored Tenant Media content of an imported PNG (BC re-encodes it; UsAppLogo.al and W7Media.al do not pin the bytes)"
                .into(),
        );
    }
    if report == MEDIA_JPG_HOLDING_PNG {
        return Signal::Unsupported(
            "the stored content of a .jpg file holding a PNG that Media.ImportFile read (BC re-encodes it; ReMediaJpgHoldingPng.al:108 \
             does not pin the bytes)"
                .into(),
        );
    }
    if report == MEDIA_LOGO_ICON_UNMEASURED {
        return Signal::Unsupported(
            "the Tenant Media row of an icon imported from an app logo of a shape whose icon is not measured \
             (UsAppLogoJpegSizes.al measures five JPEG logos on the 27 and 29 series)"
                .into(),
        );
    }
    if report == WORKBOOK_OPEN {
        return Signal::Unsupported(
            "a file a DotNet WorkbookWriter created by its name, before the writer is closed (what the file holds then is not \
             pinned)"
                .into(),
        );
    }
    if report == DOTNET_BRIDGE_OVERWRITTEN {
        return Signal::Unsupported(
            "a Blob whose bytes a DotNet call wrote over after it had handed them back (the call succeeds; what the Blob holds \
             then is not pinned)"
                .into(),
        );
    }
    if report == DOTNET_WRITE_AFTER_CLOSE {
        return Signal::Unsupported(
            "a Blob a DotNet System.IO.Stream wrote to after Close or Dispose (the write succeeds; what the Blob holds then is not \
             pinned)"
                .into(),
        );
    }
    if report == QUERY_METADATA {
        return Signal::Unsupported(
            "the bytes of the Metadata Blob of Application Object Metadata (not pinned; only QueryMetadataReader.FromStream \
             reads it)"
                .into(),
        );
    }
    if report == TENANT_LAYOUT_STORED {
        return Signal::Unsupported(
            "the stored layout bytes of a Tenant Report Layout row (BC rewrites them; not pinned)".into(),
        );
    }
    if report == MEDIA_DOCX_REZIPPED {
        return Signal::Unsupported(
            "the Tenant Media row and the exported bytes of a Word package (.docx, .dotx, .docm) imported into a Media or MediaSet \
             (BC stores a re-zipped package whose bytes depend on the host: corpus PR 1469, MediaDocxRezip.al)"
                .into(),
        );
    }
    if report == SAVED_OPTION_DATA {
        return Signal::Unsupported(
            "the Option Data of the Object Options row a SaveValues request page's OK wrote (only that it holds the value is \
             pinned, not its text)"
                .into(),
        );
    }
    if report.starts_with(LAYOUT_FILE_GENERATED) {
        return Signal::Unsupported(
            "the bytes of a report layout file the AL compiler generates (the app does not hold the file; not pinned)"
                .into(),
        );
    }
    // ADR-044 uses the same mark for the picture a `System.Drawing.Bitmap` was asked to save: the name is the .NET type.
    if report.starts_with("System.Drawing.") {
        return Signal::unsupported(format!("picture drawn by {report} is not produced"));
    }
    Signal::unsupported(format!("rendered output of report {report} is not produced"))
}
