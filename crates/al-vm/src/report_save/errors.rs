//! The errors a row of the save table answers with (`cell::ErrorId`), each with its corpus line.

use super::Format;
use super::cell::ErrorId;
use al_builtins::assumptions::Assumption;
use al_builtins::native::AlError;

fn error(message: String, code: &str) -> AlError {
    AlError {
        message,
        code: code.into(),
        call_stack: String::new(),
        ..Default::default()
    }
}

/// The error of `id` for a save of report `report_id` as `format`.
pub(super) fn error_of(id: ErrorId, report_id: u32, format: Format) -> AlError {
    // corpus:"PR Save As Probe"/SaveAs_Formats_OfReportWithoutLayoutFile (code Dialog); corpus:"RX Layout Selection Tests"/StoredCustomLayoutUnknownCode_HtmlPdf, corpus:"RX Layout Selection Tests"/StoredCustomLayoutUnknownCode_WordExcel, corpus:"RX Layout Selection Tests"/StoredRdlcOtherCompany_HtmlPdf (code
    // ReportNoLayout, corpus pull request 1371).
    let no_layout = || {
        format!(
            "Report {report_id} does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom."
        )
    };
    match id {
        // The code is measured on BC in a standalone app only: marked when a test reads it, the text is pinned.
        ErrorId::NoValidLayout => AlError {
            code_read_hit: Some(Assumption::ReportNoLayoutFileErrorCode),
            ..error(no_layout(), "ReportNoLayout")
        },
        ErrorId::NoLayout => error(no_layout(), "ReportNoLayout"),
        // corpus:"Probe Report SaveAs Dataset"/SaveAs_Html_WithAnRdlcLayout_IsRefused, corpus:"LT CI Report Run Leads"/TargetFormat_PageNo_WordDefaultLayout, corpus:"LT CI Report Run Leads"/SaveAs_FormatsWithoutMatchingLayout, corpus:"LT CI Report Run Leads"/ExcelOnly_Run_RunModal_Execute_Print_SaveAs.
        ErrorId::UnsupportedFormat => error(
            format!(
                "The {} output format is not supported by the current report layout format.",
                format.name()
            ),
            "ReportUnsupportedFormat",
        ),
        // corpus:"RX Layout Selection Tests"/NoRow_WordLayout_Pdf `used err|text` and `used err|code` (corpus pull request 1371).
        ErrorId::ResultEmpty => error(
            "The report couldn\u{2019}t be generated, because it was empty. Adjust your filters and try again.".into(),
            "ReportResultEmpty",
        ),
    }
}

/// The error of a report whose company row selects its built-in layout of `kind` (`rdlc`, `word`) and that declares none
/// (`fact_selection::company_row_without_layout`, assumption `report-company-row-without-layout`).
pub(super) fn no_layout_of_type(report_id: u32, kind: &str) -> AlError {
    let kind = if kind == "word" { "Word" } else { "Rdlc" };
    error(
        format!("Report {report_id} does not have a layout of type {kind}."),
        "ReportNoLayout",
    )
}
