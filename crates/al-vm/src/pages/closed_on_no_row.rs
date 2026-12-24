//! A page variable's modal page that shows no row when it is closed: what OK of a worksheet in lookup mode and
//! `SetSelectionFilter` on the variable after the run give. Entry points: `Session::worksheet_no_row_has_no_ok` (by
//! `lookup_ok_on_no_row`) and `Session::selection_after_close_on_no_row` (by `Page.SetSelectionFilter`).
//!
//! Measured on a Worksheet with InsertAllowed and DeleteAllowed false after `LookupMode(true)` (temporary and database
//! source table) and a List with Editable false over a database table (corpus PR 2677, "LT NR Tests": no rows, a TestPage
//! filter, SetTableView, rows deleted by an action).

use super::*;
use al_builtins::assumptions::{Assumption, assume};

impl Session {
    /// Whether the open page `st`, run from its page variable after `LookupMode(true)`, is a measured worksheet on no
    /// row: it has no OK action.
    pub(super) fn worksheet_no_row_has_no_ok(&mut self, st: &St) -> Result<bool, Signal> {
        let run_from_variable = {
            let s = st.borrow();
            s.lookup_kind == LookupKind::Variable && s.modal_run == ModalRun::Variable && s.cursor == Cursor::None
        };
        if !run_from_variable || !self.measured_no_row_page(st, ir::PageType::Worksheet)? {
            return Ok(false);
        }
        assume(Assumption::PageVariableClosedOnNoRow);
        Ok(true)
    }

    /// Whether `st` is a page variable whose page ran modally, was closed by a TestPage handler on no row, and now hands
    /// its selection: the record takes the filter on the blank key, as for a page on the blank record.
    pub(super) fn selection_after_close_on_no_row(&mut self, st: &St) -> Result<bool, Signal> {
        let closed = {
            let s = st.borrow();
            !s.open
                && s.modal_run == ModalRun::Variable
                && s.host.is_none()
                // Invoked by the TestPage handler, or left open by it. A Page-typed handler's page never opened.
                && matches!(s.closed_by, Some(ClosedBy::Action | ClosedBy::Platform))
                && s.cursor == Cursor::None
        };
        let looked_up = {
            let s = st.borrow();
            s.lookup && s.lookup_kind == LookupKind::Variable
        };
        let measured = closed
            && (looked_up && self.measured_no_row_page(st, ir::PageType::Worksheet)?
                || self.measured_no_row_page(st, ir::PageType::List)?
                    && !self.page_property_true(st, "SourceTableTemporary"));
        if measured {
            assume(Assumption::PageVariableClosedOnNoRow);
        }
        Ok(measured)
    }

    /// Whether the page is of `kind` with the properties its cells declare, and runs no OnAfterGetCurrRecord.
    ///
    /// The cells' pages run none. On a worksheet that declares one, BC runs it for the blank record after calls on no row
    /// that the runner does not run it for (corpus PR 2571, "LT WR Lines C", WR_C_Lookup_OrdNone), so it keeps the refusal.
    fn measured_no_row_page(&mut self, st: &St, kind: ir::PageType) -> Result<bool, Signal> {
        let object = st.borrow().object as usize;
        let worksheet = matches!(kind, ir::PageType::Worksheet);
        if self.engine.object_facts[object].page_type != Some(kind)
            || self.declares_or_ext_declares(st, "onaftergetcurrrecord")
            || self.engine.events.is_subscribed(object, "onaftergetcurrrecordevent")
        {
            return Ok(false);
        }
        Ok(if worksheet {
            flag_denied(&self.engine, object, "InsertAllowed")? && flag_denied(&self.engine, object, "DeleteAllowed")?
        } else {
            flag_denied(&self.engine, object, "Editable")?
        })
    }
}
