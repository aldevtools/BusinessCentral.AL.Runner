//! A report's request page with a source table (assumption `request-page-source-table`, runner issue 11500): what its controls
//! over variables of the `requestpage` section show, and how it closes when the handler leaves it open. Entry points:
//! `source_row_shows_variable`, `source_page_left_open_measured`, `source_page_veto_measured`. Every other shape keeps the
//! refusals of their callers (`request_binding.rs`, `request.rs`, `request_query_close.rs`).

use super::pinned_shape::TestCall;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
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

    /// Whether the platform's Cancel of the page `st`, which has a source table and which the handler left open, is measured
    /// (corpus PR 2892, `RequestPageLeftOpen_*`): a processing-only report, no extension and no SaveValues, a temporary table
    /// with one row (`TempRow`, `TempVariable`) or none (`TempNoRow`), or a stored one with one row (`DbRow`, `DbTableCode`);
    /// OnAfterGetCurrRecord only with a temporary row (`TempRowTriggers`); OnQueryClosePage absent or of the measured shape
    /// (`query_close_as_measured`); a handler that only reads and sets fields.
    pub(super) fn source_page_left_open_measured(&mut self, st: &St) -> Result<bool, Signal> {
        let engine = self.engine();
        let object = &engine.program.objects[st.borrow().object as usize];
        let plain = object.report.as_ref().is_some_and(|r| r.processing_only)
            && page_of(&engine, st).extensions.is_empty()
            && !self.save_values(st)
            && !st.borrow().draft
            && query_close_as_measured(&engine, st)
            && self.handler_only_reads_and_sets(st);
        if !plain {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        let temporary = rec.borrow().temporary;
        let probe: Rec = Rc::new(RefCell::new(rec.borrow().clone()));
        let rows = self.record_op(RecordOp::Count, &probe, &mut [])?;
        let cursor = st.borrow().cursor;
        let measured = match (cursor, rows) {
            (Cursor::Row, Value::Integer(1)) => temporary || !self.declares(st, "onaftergetcurrrecord"),
            (Cursor::None, Value::Integer(0)) => temporary && !self.declares(st, "onaftergetcurrrecord"),
            _ => false,
        };
        if measured {
            assume(Assumption::RequestPageSourceTable);
        }
        Ok(measured)
    }

    /// The handler's calls on the page are reads and SetValues of fields, the calls the left-open cells make; it asked for no
    /// OK or Cancel.
    fn handler_only_reads_and_sets(&self, st: &St) -> bool {
        self.handler_calls_measured(st)
            && st
                .borrow()
                .tree_calls
                .iter()
                .all(|c| matches!(c.call, TestCall::Write(_) | TestCall::Read))
    }

    /// Whether the report runs after OnQueryClosePage answered false to that Cancel in a measured shape (corpus PR 2892,
    /// `RequestPageLeftOpen_*_QueryCloseFalse_*`), asked of a page `source_page_left_open_measured` holds: the static
    /// `Report.Run(Id)` and `Report.RunModal(Id)`, `RunModal` of a report variable, or RunRequestPage; every control a field over
    /// a Text, Code or Integer field of Rec or a Text variable; no event subscriber; the session language 1033 (the text of the
    /// last error); and a handler that wrote nothing to the store.
    pub(super) fn source_page_veto_measured(&self, st: &St) -> bool {
        let engine = self.engine();
        let object = st.borrow().object as usize;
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
        started
            && fields
            && !engine.events.any_subscriber_of(object)
            && self.global_language() == 1033
            && st.borrow().open_writes == Some(self.write_mark())
    }
}

/// Whether OnQueryClosePage of the page `st` is absent, or its one `exit` is `exit(value)` as the last statement: the two
/// shapes the left-open cells have (corpus PR 2892). A plain `exit` and a trigger that ends without `exit` have no cell on a
/// request page with a source table. The lowering ends every such body with an `exit(true)` of its own, skipped here.
fn query_close_as_measured(engine: &Engine, st: &St) -> bool {
    let object = st.borrow().object as usize;
    let page = page_of(engine, st);
    page.triggers
        .iter()
        .filter(|(name, _)| name == "onqueryclosepage")
        .all(|(_, routine)| {
            let body = &engine.program.objects[object].routines[*routine].body;
            let written = &body[..body.len().saturating_sub(1)];
            let last = written.iter().rposition(|s| !matches!(s, ir::Stmt::Pos(_)));
            last.is_some_and(|i| matches!(written[i], ir::Stmt::Exit(Some(_))) && !has_exit(&written[..i]))
        })
}
