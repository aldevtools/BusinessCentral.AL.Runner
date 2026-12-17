//! The errors a row of the save table answers with (`cell::ErrorId`), each with its corpus line.

use super::Format;
use super::cell::ErrorId;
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
        ErrorId::NoValidLayout => error(no_layout(), "Dialog"),
        ErrorId::NoLayout => error(no_layout(), "ReportNoLayout"),
        // corpus:"Probe Report SaveAs Dataset"/SaveAs_Html_WithAnRdlcLayout_IsRefused, corpus:"LT CI Report Run Leads"/TargetFormat_PageNo_WordDefaultLayout, corpus:"LT CI Report Run Leads"/SaveAs_FormatsWithoutMatchingLayout, corpus:"LT CI Report Run Leads"/ExcelOnly_Run_RunModal_Execute_Print_SaveAs.
        ErrorId::UnsupportedFormat => error(
            format!(
                "The {} output format is not supported by the current report layout format.",
                format.name()
            ),
            "ReportUnsupportedFormat",
        ),
        ErrorId::NoDataItem => unreachable!("the text names a table: `Session::report_no_data_item` makes it"),
        // corpus pull request 2328 (open), RXRvwRaiseTests.al:203 FanLegacy_StatementRecord_StoredRdlcCompany_NoLayout.
        ErrorId::NoRdlcLayout => error(
            format!("Report {report_id} does not have a layout of type Rdlc."),
            "ReportNoLayout",
        ),
        // corpus:"RX Layout Selection Tests"/NoRow_WordLayout_Pdf `used err|text` and `used err|code` (corpus pull request 1371).
        ErrorId::ResultEmpty => error(
            "The report couldn\u{2019}t be generated, because it was empty. Adjust your filters and try again.".into(),
            "ReportResultEmpty",
        ),
    }
}
