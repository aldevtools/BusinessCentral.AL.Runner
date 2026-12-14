//! The open of a ReportPreview page by `TestPage.OpenEdit` on BC 27 and 28: it raises `The identifier 'ReportLayoutFormat'
//! could not be found.` before the page runs (corpus:"LT GFI Kinds Tests"/ReportPreview_GetFieldMissingId, file
//! GetFieldByControlId.al:2648-2652, `#if BC27PLUS and not BC29PLUS`: "the open raises"); BC 29 opens it (:2653-2657,
//! gate `ProbedValuesDifferFrom29`). The pin measures one page: a source table, one field control, no page trigger, no
//! control trigger, no extension and no subscriber. Only that shape is served; a ReportPreview page with code, without a
//! source table, or opened by another mode keeps main's result until a probe measures it (docs/probes-needed.md). The code of
//! the error is not pinned (`UNPINNED_ERROR`). Entry point: `report_preview_open_error` (by `page_open`).

use super::*;

impl Session {
    /// The error `OpenEdit` of the ReportPreview page `st` raises on BC 27 and 28, `None` for every other open.
    pub(super) fn report_preview_open_error(&self, st: &St, mode: PageMode) -> Option<Signal> {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let page = page_of(&engine, st);
        let pinned_shape = engine.object_facts[object].page_type
            == Some(al_ir::PageType::Other("reportpreview".into()))
            && self.has_source(st)
            && page.triggers.is_empty()
            && page.extensions.is_empty()
            && page.ext_triggers.is_empty()
            && !engine.events.any_subscriber_of(object)
            && page.controls.iter().all(|c| c.triggers.is_empty());
        (pinned_shape && mode == PageMode::Edit && !self.has(al_version::Gate::ProbedValuesDifferFrom29)).then(|| {
            error_code(
                "The identifier 'ReportLayoutFormat' could not be found.",
                al_builtins::native::UNPINNED_ERROR,
            )
        })
    }
}
