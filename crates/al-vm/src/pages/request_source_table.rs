//! A report's request page with a source table (assumption `request-page-source-table`, runner issue 11500): what its controls
//! show with and without a row, what OK, Cancel and a handler that leaves the page open do with the typed row, and how the
//! platform closes the page. What OnQueryClosePage answers is `query_close_answer.rs` of al-sema and `query_close_answer` of
//! `pages.rs`, as on every page.
//! Entry points: `source_row_shows_variable`, `no_row_reads_blank` and `no_row_as` (reads without a row),
//! `no_row_cancel_skips_curr_record`, `request_page_renames_row`, `source_page_before_save`, `source_page_reaches_handler`,
//! `source_page_left_open_measured`, `source_page_veto_measured`, `source_page_row_error_measured`. Every other shape keeps
//! the refusals of their callers (`request_binding.rs`, `request.rs`, `request_query_close.rs`).

use super::pinned_shape::TestCall;
use super::*;
use crate::hostvalues::same_value;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

impl Session {
    /// Whether a control over a section variable of type `ty` of the request page `st`, which has a source table and just opened,
    /// is measured: on a row, temporary (corpus PR 2680 RowRead, RowTypedRead) or stored (StoredRowRead), it shows the value;
    /// on no row it reads blank first (`no_row_blanks_control`).
    pub(super) fn source_row_shows_variable(&self, st: &St, ty: &RtType) -> bool {
        let shown = !st.borrow().draft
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

    /// Whether control `idx`, over no field of Rec, reads blank because the request page `st` with a source table opened on no
    /// row: every such control, over a variable of the report or of the section or over an expression, until the handler sets
    /// one of them (corpus PR 2680 EmptyRead, EmptyProcedureSource, EmptyRunRequestPage, EmptyCancel). A caught SetValue of a
    /// field of Rec changes nothing. A page that loses its row later goes on showing the values (EmptiedDel, StoredEmptiedDel),
    /// so the open is asked. A page with SaveValues and a control of an extension are not measured: main's answer.
    fn no_row_blanks_control(&self, st: &St, idx: usize) -> bool {
        let engine = self.engine();
        let controls = &page_of(&engine, st).controls;
        let over_field = |i: usize| matches!(controls[i].binding, ir::Binding::Field(_));
        let s = st.borrow();
        s.opened_on_no_row
            && s.cursor == Cursor::None
            && controls[idx].owner.is_none()
            && !matches!(
                controls[idx].binding,
                ir::Binding::Field(_) | ir::Binding::Caption | ir::Binding::None
            )
            && s.set_controls.iter().all(|&i| over_field(i))
            && self.is_request_page(st)
            && self.has_source(st)
            && !self.save_values(st)
    }

    /// Whether a Cancel of the handler runs no OnAfterGetCurrRecord, because the request page `st` with a source table opened on
    /// no row and still has none (corpus PR 3247, `TempCurrRecRows0_Run_Cancel` and `StoredCurrRecRows0_Run_Cancel`). A page
    /// with an extension or with SaveValues is not measured: main's answer.
    pub(super) fn no_row_cancel_skips_curr_record(&self, st: &St) -> bool {
        let skips = {
            let s = st.borrow();
            s.opened_on_no_row && s.cursor == Cursor::None
        } && self.is_request_page(st)
            && self.has_source(st)
            && !self.save_values(st)
            && page_of(&self.engine(), st).extensions.is_empty()
            && self.declares(st, "onaftergetcurrrecord");
        if skips {
            assume(Assumption::RequestPageSourceTable);
        }
        skips
    }

    /// Whether `Value()` reads control `idx` as blank on a page without a row although the control is over no field of Rec: a
    /// field of another record on a list (`reads_blank_without_row`) or any such control of a request page.
    pub(super) fn control_reads_blank_without_row(&mut self, st: &St, idx: usize) -> bool {
        self.reads_blank_without_row(st, idx) || self.no_row_reads_blank(st, idx)
    }

    /// Whether OK or Cancel renames the row of the request page `st`, whose key the handler typed over (`held`: the row as the
    /// page read it): nothing but the key changed, no other row has the typed key, no table code, event or global trigger runs
    /// at a rename, and the page has no OnModifyRecord and no extension.
    pub(super) fn request_page_renames_row(
        &mut self,
        st: &St,
        table: &al_data::TableDef,
        held: &[Value],
    ) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let only_key = {
            let r = rec.borrow();
            (0..r.fields.len())
                .filter(|i| !table.keys[0].contains(i))
                .all(|i| same_value(&r.fields[i], &held[i]))
        };
        let mut code = self.table_trigger(table, "OnRename").is_some()
            || self.global_enabled(table, crate::globaltriggers::GlobalOp::Rename)?;
        for name in ["OnBeforeRename", "OnRename", "OnAfterRename"] {
            code |= !self.ext_triggers(table, name).is_empty();
        }
        for event in ["onbeforerenameevent", "onafterrenameevent"] {
            code |= self.listened(table, event, None)?;
        }
        // OnModifyRecord of the page, or an extension that may declare it.
        code |= self.declares(st, "onmodifyrecord") || !page_of(&self.engine(), st).extensions.is_empty();
        if !only_key || code || self.stored_row(&rec)?.is_some() {
            return Ok(false);
        }
        assume(Assumption::RequestPageSourceTable);
        Ok(true)
    }

    /// Whether the save of the typed row at an OK or Cancel of the handler is the first write since the handler took over the
    /// request page `st`, and no OnModifyRecord runs at it: asked before that save, for `source_page_row_saved`.
    pub(super) fn source_page_before_save(&self, st: &St) -> bool {
        self.is_request_page(st)
            && self.has_source(st)
            && st.borrow().open_writes == Some(self.write_mark())
            && !self.declares(st, "onmodifyrecord")
    }

    /// The client saved the typed row: that write is the page's own, so `source_page_veto_measured` counts from here (the
    /// saved row stays when OnQueryClosePage answers false).
    pub(super) fn source_page_row_saved(&self, st: &St, only_write: bool) {
        if only_write {
            self.source_page_reaches_handler(st);
        }
    }

    /// Whether `Value()` or `AssertEquals` reads control `idx` as blank (`no_row_blanks_control`; AssertEquals: corpus PR 2680
    /// EmptyEqualsCi5, EmptyEqualsCiBlank, EmptyEqualsCtxO0). The assumption runs only where the blank is not what the value
    /// itself shows.
    pub(super) fn no_row_reads_blank(&mut self, st: &St, idx: usize) -> bool {
        if !self.no_row_blanks_control(st, idx) {
            return false;
        }
        let value = self
            .control_value(st, idx)
            .and_then(|v| self.control_text_for(st, idx, &v, super::auto_format_writer_cell::ControlRead::Value));
        if !matches!(value, Ok(text) if text.is_empty()) {
            assume(Assumption::RequestPageSourceTable);
        }
        true
    }

    /// `As<type>` of control `idx` where it reads blank (`no_row_blanks_control`): AsBoolean answers No (corpus PR 2680
    /// EmptyAsboolCb). Another type is refused over a section variable; elsewhere `None` keeps main's answer.
    pub(super) fn no_row_as(&self, st: &St, idx: usize, to: &RtType) -> Option<Result<Value, Signal>> {
        if !self.no_row_blanks_control(st, idx) {
            return None;
        }
        if matches!(to, RtType::Boolean) {
            assume(Assumption::RequestPageSourceTable);
            return Some(Ok(Value::Boolean(false)));
        }
        self.over_section_variable(st, idx).then(|| {
            unsupported("a typed read of a request page control over a variable on a page without a row (not pinned)")
        })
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

    /// The test client's `call` on the page `st` ended with `err`: a write on a field of Rec that found no row is noted until AL
    /// code catches it (`catch_error`), so `source_page_row_error_measured` tells it from a TestRowNotFound of another call.
    pub(super) fn note_row_write_error(&mut self, st: &St, call: Option<TestCall>, err: Option<&Signal>) {
        let (Some(TestCall::Write(idx)), Some(Signal::Error(e))) = (call, err) else {
            return;
        };
        let over_field = matches!(page_of(&self.engine(), st).controls[idx].binding, ir::Binding::Field(_));
        if over_field && e.code == "TestRowNotFound" {
            self.pages.row_write_error = Some(Rc::downgrade(st));
        }
    }

    /// Whether the close of the page `st` is measured after the error `err` left the handler: the handler set a field of Rec on
    /// a page that opened on no row (`TestRowNotFound`), and no close failed before (corpus PR 3247,
    /// `TempRows0_Run_SetDescr_OK` and `TempRows0_Run_SetKey_OK`).
    /// OnQueryClosePage(Cancel) runs, its error is shown as a message, a false answer or that error skips OnClosePage, the
    /// report does not run and the handler's error is the one raised.
    pub(super) fn source_page_row_error_measured(&self, st: &St, err: &al_builtins::native::AlError) -> bool {
        let no_row = {
            let s = st.borrow();
            s.opened_on_no_row && s.cursor == Cursor::None && !s.close.error()
        };
        let own_write = self
            .pages
            .row_write_error
            .as_ref()
            .is_some_and(|w| std::ptr::eq(w.as_ptr(), Rc::as_ptr(st)));
        no_row
            && own_write
            && err.code == "TestRowNotFound"
            && self.source_page_left_open_measured(st)
            && self.source_page_veto_measured(st)
    }

    /// Whether the report runs after OnQueryClosePage answered false to that Cancel in a measured shape (corpus PR 2892,
    /// `RequestPageLeftOpen_*_QueryCloseFalse_*`; corpus PR 3186, `Src_*` with a false answer), asked of a page
    /// `source_page_left_open_measured` holds: every control a data item (corpus PR 3247, `DataitemRows1_Run_OK`) or a field over a Text, Code
    /// or Integer field of Rec or a variable of a measured type; no event subscriber; the session language 1033 (the text of the last error); and no write, of a stored
    /// or a temporary row, since the handler took over the page (`source_page_reaches_handler`). That leaves out measured cells
    /// whose handler or close triggers write a row (`DbTableCode_QueryCloseFalse_Field`): not implemented.
    pub(super) fn source_page_veto_measured(&self, st: &St) -> bool {
        let engine = self.engine();
        let controls = &page_of(&engine, st).controls;
        let fields = (0..controls.len())
            .filter(|&i| !matches!(controls[i].kind, ir::ControlKind::Group | ir::ControlKind::DataItem))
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
