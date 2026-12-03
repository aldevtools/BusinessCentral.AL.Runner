//! The open of a ReportPreview page on BC 27 and 28 (`al_version::report_preview_open_edit_raises`): there a
//! TestPage's OpenEdit raises "The identifier 'ReportLayoutFormat' could not be found." before the page shows
//! (assumption report-preview-openedit-layout-format-error: corpus PR 1538, merged, not yet pinned,
//! testpage/GetFieldByControlId.al:2648-2652 ReportPreview_GetFieldMissingId, page 97741 "LT GFI Report Preview" at :2338:
//! a source table, one group with one field, no trigger, no extension, no subscriber). From BC 29 the page opens as main
//! opens it (:2654). Every other open keeps main's result. Entry point: `Session::report_preview_open`.

use super::*;

/// The measured text (GetFieldByControlId.al:2652). Its code is not measured: `GetLastErrorCode` and the other code readers
/// refuse (`al_builtins::native::UNPINNED_ERROR`).
const NOT_FOUND: &str = "The identifier 'ReportLayoutFormat' could not be found.";

impl Session {
    /// Called by `open_page_as_inner` for every open, before the page's instance is built. Only the measured open of a
    /// ReportPreview page on a major where it raises is decided here: it raises the measured error. Every other open (another
    /// open mode, Page.Run or RunModal, a part, a page with code, an extension, a subscriber or no source table) is not
    /// measured and opens as on main.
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
        let measured = report_preview
            && test_open
            && !as_part
            && mode == PageMode::Edit
            && self.has_source(st)
            && !self.page_code_runs(st, true)
            && self.unextended_unsubscribed(st);
        if !measured || !self.report_preview_open_edit_raises() {
            return Ok(());
        }
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::ReportPreviewOpenEditLayoutFormatError);
        Err(Signal::Error(Box::new(al_builtins::native::AlError {
            message: NOT_FOUND.into(),
            code: al_builtins::native::UNPINNED_ERROR.into(),
            ..Default::default()
        })))
    }

    /// `al_version::report_preview_open_edit_raises` on the run's target, read only for the measured open.
    fn report_preview_open_edit_raises(&self) -> bool {
        let target = self.engine.target.as_ref();
        al_builtins::assumptions::inherited_in(target, al_version::report_preview_open_edit_raises(target))
    }
}
