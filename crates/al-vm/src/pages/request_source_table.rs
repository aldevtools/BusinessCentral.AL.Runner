//! A report's request page with a source table (assumption `request-page-source-table`, runner issue 11500): what its controls
//! over variables of the `requestpage` section show, and how the platform closes it when the handler returns with the page open.
//! What OnQueryClosePage answers is `query_close_answer.rs` of al-sema and `query_close_answer` of `pages.rs`, as on every page.
//! Entry points: `source_row_shows_variable`, `source_page_reaches_handler`, `source_page_left_open_measured`,
//! `source_page_veto_measured`. Every other shape keeps the refusals of their callers (`request_binding.rs`, `request.rs`,
//! `request_query_close.rs`).

use super::pinned_shape::TestCall;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

impl Session {
    /// Whether a control over a section variable of type `ty` shows its value on the request page `st`, which has a source table
    /// and just opened: the page opened on a row, temporary (corpus PR 2680 RowRead, RowTypedRead) or stored (StoredRowRead).
    /// A page that opened without a row shows blanks until a control is set (EmptyRead): not implemented. A page that loses its
    /// row later goes on showing the values (EmptiedDel, StoredEmptiedDel), so only the open is asked.
    pub(super) fn source_row_shows_variable(&self, st: &St, ty: &RtType) -> bool {
        let on_row = {
            let s = st.borrow();
            s.cursor == Cursor::Row && !s.draft
        };
        let shown = on_row
            && !self.save_values(st)
            && matches!(
                ty,
                RtType::Text(_) | RtType::Integer | RtType::Boolean | RtType::Date | RtType::Decimal | RtType::Time
            );
        if shown {
            assume(Assumption::RequestPageSourceTable);
        }
        shown
    }

    /// The handler takes over the page `st`. The open itself moves the write clock (OnOpenPage of a temporary source table
    /// inserts the row the page shows), so the mark `source_page_veto_measured` compares with is taken here, after it.
    pub(super) fn source_page_reaches_handler(&self, st: &St) {
        if self.has_source(st) {
            st.borrow_mut().open_writes = Some(self.write_mark());
        }
    }

    /// Whether the platform's Cancel of the page `st`, which has a source table and which the handler returned from, is measured:
    /// a processing-only report, no extension and no SaveValues, and a handler that read and set fields (corpus PR 2892,
    /// `RequestPageLeftOpen_*`; `AsBoolean()` is a read like `Value()`: test codeunit "LT Y42 Rx Request Page" of the corpus) or
    /// invoked an OK or Cancel that OnQueryClosePage refused (corpus PR 3186, `Src_*`).
    ///
    /// No fact, measured to change nothing: how the report was started, the number of rows, a filter or mark on Rec, a stored or
    /// temporary table, OnAfterGetCurrRecord, and how OnQueryClosePage comes to its answer.
    pub(super) fn source_page_left_open_measured(&self, st: &St) -> bool {
        let engine = self.engine();
        let object = &engine.program.objects[st.borrow().object as usize];
        let measured = object.report.as_ref().is_some_and(|r| r.processing_only)
            && page_of(&engine, st).extensions.is_empty()
            && !self.save_values(st)
            && !st.borrow().draft
            && self.handler_calls_measured_or(st, TestCall::Other(PageMethod::AsBoolean));
        if measured {
            assume(Assumption::RequestPageSourceTable);
        }
        measured
    }

    /// Whether the report runs after OnQueryClosePage answered false to that Cancel in a measured shape (corpus PR 2892,
    /// `RequestPageLeftOpen_*_QueryCloseFalse_*`; corpus PR 3186, `Src_*` with a false answer), asked of a page
    /// `source_page_left_open_measured` holds: every control a field over a Text, Code or Integer field of Rec or a variable of
    /// a measured type; no event subscriber; the session language 1033 (the text of the last error); and no write, of a stored
    /// or a temporary row, since the handler took over the page (`source_page_reaches_handler`). That leaves out measured cells
    /// whose handler or close triggers write a row (`DbTableCode_QueryCloseFalse_Field`): not implemented.
    pub(super) fn source_page_veto_measured(&self, st: &St) -> bool {
        let engine = self.engine();
        let controls = &page_of(&engine, st).controls;
        let fields = (0..controls.len())
            .filter(|&i| controls[i].kind != ir::ControlKind::Group)
            .all(|i| {
                let ty = self.control_type(st, i, &Value::Null);
                controls[i].kind == ir::ControlKind::Field
                    && match controls[i].binding {
                        ir::Binding::Field(_) => {
                            matches!(ty, Some(RtType::Text(_) | RtType::Code(_) | RtType::Integer))
                        }
                        ir::Binding::Var(_) => matches!(
                            ty,
                            Some(
                                RtType::Text(_)
                                    | RtType::Code(_)
                                    | RtType::Integer
                                    | RtType::Boolean
                                    | RtType::Date
                                    | RtType::Decimal
                                    | RtType::Time
                            )
                        ),
                        _ => false,
                    }
            });
        fields && self.veto_surroundings_measured(st)
    }
}
