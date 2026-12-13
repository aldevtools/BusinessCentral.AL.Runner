//! The open of a ReportPreview page by `TestPage.OpenEdit` on BC 27 and 28: it raises `The identifier 'ReportLayoutFormat'
//! could not be found.` before the page runs (corpus:"LT GFI Kinds Tests"/ReportPreview_GetFieldMissingId, file
//! GetFieldByControlId.al:2648-2652, `#if BC27PLUS and not BC29PLUS`: "the open raises"); BC 29 opens it (:2653-2657,
//! gate `ProbedValuesDifferFrom29`). The error comes from the page kind, not from a control or a trigger, so it is served for
//! the page type; the corpus has one ReportPreview page, so no trigger of it is measured to run first and none runs. The
//! code of the error is not pinned (`UNPINNED_ERROR`). Only `OpenEdit` is measured; every other open mode keeps main's
//! result. Entry point: `report_preview_open_error` (by `page_open`).

use super::*;

impl Session {
    /// The error `OpenEdit` of the ReportPreview page `st` raises on BC 27 and 28, `None` for every other open.
    pub(super) fn report_preview_open_error(&self, st: &St, mode: PageMode) -> Option<Signal> {
        let object = st.borrow().object as usize;
        let preview =
            self.engine().object_facts[object].page_type == Some(al_ir::PageType::Other("reportpreview".into()));
        (preview && mode == PageMode::Edit && !self.has(al_version::Gate::ProbedValuesDifferFrom29)).then(|| {
            error_code(
                "The identifier 'ReportLayoutFormat' could not be found.",
                al_builtins::native::UNPINNED_ERROR,
            )
        })
    }
}
