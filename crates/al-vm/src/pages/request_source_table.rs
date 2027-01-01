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
use al_builtins::record_op::RecordOp;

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
    /// a processing-only report, no extension and no SaveValues, no filter or mark on Rec, and either
    /// - the handler only read and set fields (corpus PR 2892, `RequestPageLeftOpen_*`; `AsBoolean()` is a read like `Value()`:
    ///   test codeunit "LT Y42 Rx Request Page" of the corpus, not yet pinned): a temporary table with one row
    ///   (`TempRow`, `TempVariable`) or none (`TempNoRow`), or a stored one with one row (`DbRow`, `DbTableCode`);
    ///   OnAfterGetCurrRecord only with a temporary row (`TempRowTriggers`); or
    /// - it set no field and invoked OK or Cancel, which OnQueryClosePage refused (corpus PR 3186, `Src_*` with a false answer):
    ///   a temporary table with one row and no OnAfterGetCurrRecord.
    ///
    /// How OnQueryClosePage comes to its answer is no fact (corpus PR 3186: no trigger, the end of the body, a plain `exit`,
    /// `exit(value)`, a named return value, `Src_*`).
    pub(super) fn source_page_left_open_measured(&mut self, st: &St) -> Result<bool, Signal> {
        let engine = self.engine();
        let object = &engine.program.objects[st.borrow().object as usize];
        let pressed = handler_pressed(st);
        let plain = object.report.as_ref().is_some_and(|r| r.processing_only)
            && page_of(&engine, st).extensions.is_empty()
            && !self.save_values(st)
            && !st.borrow().draft
            && self.handler_calls_measured_or(st, TestCall::Other(PageMethod::AsBoolean))
            && (!pressed || only_refused_presses(st));
        if !plain {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        let temporary = rec.borrow().temporary;
        let probe: Rec = Rc::new(RefCell::new(rec.borrow().working_copy()));
        let rows = self.record_op(RecordOp::Count, &probe, &mut [])?;
        let current_row_trigger = self.declares(st, "onaftergetcurrrecord");
        let cursor = st.borrow().cursor;
        // No cell has a filter or a mark on Rec, which would hide rows from the count.
        let unfiltered = {
            let r = rec.borrow();
            r.filters.is_empty() && r.marks.is_empty() && !r.marked_only
        };
        let measured = unfiltered
            && match (cursor, rows) {
                (Cursor::Row, Value::Integer(1)) if pressed => temporary && !current_row_trigger,
                (Cursor::Row, Value::Integer(1)) => temporary || !current_row_trigger,
                (Cursor::None, Value::Integer(0)) => temporary && !current_row_trigger && !pressed,
                _ => false,
            };
        if measured {
            assume(Assumption::RequestPageSourceTable);
        }
        Ok(measured)
    }

    /// Whether the report runs after OnQueryClosePage answered false to that Cancel in a measured shape (corpus PR 2892,
    /// `RequestPageLeftOpen_*_QueryCloseFalse_*`; corpus PR 3186, `Src_*` with a false answer), asked of a page
    /// `source_page_left_open_measured` holds: the static `Report.Run(Id)` and `Report.RunModal(Id)`, `RunModal` of a report
    /// variable, or RunRequestPage; every control a field over a Text, Code or Integer field of Rec or a Text variable; no event
    /// subscriber; the session language 1033 (the text of the last error); and no write, of a stored or a temporary row, since
    /// the handler took over the page (`source_page_reaches_handler`). That leaves out one measured cell, whose SetValue runs
    /// table triggers that write (`DbTableCode_QueryCloseFalse_Field`): not implemented.
    pub(super) fn source_page_veto_measured(&self, st: &St) -> bool {
        let engine = self.engine();
        let started = st.borrow().parameters_wanted
            || self.report.run_bare
            || (self.report.run_by_variable && self.report.run_modal);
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
                        ir::Binding::Var(_) => matches!(ty, Some(RtType::Text(_))),
                        _ => false,
                    }
            });
        started && fields && self.veto_surroundings_measured(st)
    }
}

/// Whether the handler of the page `st` invoked OK or Cancel.
pub(super) fn handler_pressed(st: &St) -> bool {
    st.borrow()
        .tree_calls
        .iter()
        .any(|c| matches!(c.call, TestCall::Page(_) | TestCall::Other(PageMethod::Invoke)))
}

/// The handler set no field, and OnQueryClosePage answered false, without an error, to each OK or Cancel it invoked.
fn only_refused_presses(st: &St) -> bool {
    let s = st.borrow();
    s.close.vetoed()
        && !s.close.query_message_delivered()
        && s.close.failed_query_code().is_none()
        && !s.tree_calls.iter().any(|c| matches!(c.call, TestCall::Write(_)))
}
