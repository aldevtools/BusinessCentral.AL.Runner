//! The open of a ReportPreview page on BC 27 and 28 (`al_version::Gate::ReportPreviewTestPageOpensFrom29`): there a
//! TestPage's OpenEdit raises "The identifier 'ReportLayoutFormat' could not be found." before the page shows
//! (testpage/GetFieldByControlId.al:2648-2652 ReportPreview_GetFieldMissingId, page 97741 "LT GFI Report Preview" at :2338:
//! a source table, one group with one field, no trigger, no extension, no subscriber). From BC 29 the page opens as main
//! opens it (:2654). Entry point: `Session::report_preview_open`.

use super::*;

/// The measured text (GetFieldByControlId.al:2652). Its code is not measured: `GetLastErrorCode` and the other code readers
/// refuse (`al_builtins::native::UNPINNED_ERROR`).
const NOT_FOUND: &str = "The identifier 'ReportLayoutFormat' could not be found.";

impl Session {
    /// Called by `open_page_as_inner` for every open, before the page's instance is built. Only a ReportPreview page on a major
    /// before the gate is decided here: the measured open raises the measured error, every other open of such a page refuses
    /// (another open mode, Page.Run or RunModal, a part, a page with code, an extension, a subscriber or no source table).
    pub(super) fn report_preview_open(
        &self,
        st: &St,
        mode: PageMode,
        test_open: bool,
        as_part: bool,
    ) -> Result<(), Signal> {
        let report_preview = {
            let engine = self.engine();
            matches!(&engine.object_facts[st.borrow().object as usize].page_type, Some(al_ir::PageType::Other(t)) if t == "reportpreview")
        };
        if !report_preview || self.has(al_version::Gate::ReportPreviewTestPageOpensFrom29) {
            return Ok(());
        }
        let measured = test_open
            && !as_part
            && mode == PageMode::Edit
            && self.has_source(st)
            && !self.page_code_runs(st, true)
            && self.unextended_unsubscribed(st);
        if !measured {
            return unsupported(
                "an open of a ReportPreview page where its TestPage OpenEdit raises, other than that OpenEdit of a page with a source \
                 table and no code, extension or subscriber (testpage/GetFieldByControlId.al:2648 measures only that open)",
            );
        }
        Err(Signal::Error(Box::new(al_builtins::native::AlError {
            message: NOT_FOUND.into(),
            code: al_builtins::native::UNPINNED_ERROR.into(),
            ..Default::default()
        })))
    }
}
