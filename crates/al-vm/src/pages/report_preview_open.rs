//! The open of a ReportPreview page by `TestPage.OpenEdit` on BC 27 and 28: it raises `The identifier 'ReportLayoutFormat'
//! could not be found.` before the page runs (corpus:"LT GFI Kinds Tests"/ReportPreview_GetFieldMissingId, file
//! GetFieldByControlId.al:2648-2652, `#if BC27PLUS and not BC29PLUS`: "the open raises"); BC 29 opens it (:2653-2657,
//! gate `ProbedValuesDifferFrom29`). The pin measures one page: a non-temporary source table, one group holding one field control, no page trigger, no
//! control trigger, no extension and no subscriber. Only that shape is served; a ReportPreview page with code, without a
//! source table, with a temporary source, with other controls, or opened by another mode keeps main's result until a probe measures it (docs/probes-needed.md). The code of
//! the error is not pinned (`UNPINNED_ERROR`). Entry point: `report_preview_open_error` (by `page_open`).

use super::pinned_shape::PinnedCode;
use super::*;

impl Session {
    /// The error `OpenEdit` of the ReportPreview page `st` raises on BC 27 and 28, `None` for every other open.
    pub(super) fn report_preview_open_error(&self, st: &St, mode: PageMode) -> Option<Signal> {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let page = page_of(&engine, st);
        let obj = &engine.program.objects[object];
        // A source table of TableType Normal (or none declared) and no SourceTableTemporary (`page_own_code_is` allows no
        // property outside PageType, SourceTable, ApplicationArea, UsageCategory and Caption).
        let normal_source = obj
            .rec_slot
            .and_then(|s| obj.globals.get(s))
            .is_some_and(|g| match g.ty {
                al_builtins::value::RtType::Record(t, _) => {
                    matches!(
                        engine.object_facts[t as usize].table_type,
                        None | Some(al_ir::TableType::Normal)
                    )
                }
                _ => false,
            });
        // The pinned layout: one group holding one field (GetFieldByControlId.al:2340-2355).
        let controls = matches!(
            page.controls.iter().map(|c| &c.kind).collect::<Vec<_>>()[..],
            [al_ir::ControlKind::Group, al_ir::ControlKind::Field]
        );
        let pin = PinnedCode {
            triggers: &[],
            control_triggers: &[],
            properties: &[],
            control_props: None,
            action_props: None,
            part_props: None,
            table_triggers: &[],
            action_groups: false,
        };
        let pinned_shape = engine.object_facts[object].page_type
            == Some(al_ir::PageType::Other("reportpreview".into()))
            && normal_source
            && controls
            && page.action_areas.is_empty()
            && self.page_own_code_is(st, &pin);
        (pinned_shape && mode == PageMode::Edit && !self.has(al_version::Gate::ProbedValuesDifferFrom29)).then(|| {
            error_code(
                "The identifier 'ReportLayoutFormat' could not be found.",
                al_builtins::native::UNPINNED_ERROR,
            )
        })
    }
}
