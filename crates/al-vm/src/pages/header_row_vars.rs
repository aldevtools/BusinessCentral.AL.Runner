//! A page-variable control outside the repeater shows what the variable held when the row the page stands on was last read
//! (al-runner issues 12167 and 11905). The page reads its rows ahead: after `Next` and `Previous` no trigger runs, and the
//! variable still holds what OnAfterGetRecord left for the last row of the window. The values are the ones `row_vars` keeps
//! for the repeater; no variable is ever written.
//!
//! Entry points: `keeps_header_vars` (by `row_var_values`), `header_var_of_row` (by `control_value_read`),
//! `header_vars_call` (by `shown_client_call`).

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::{PageMethod, PageOp};

impl Session {
    /// Whether `row_vars` also holds the controls of `st` outside its repeater. Every fact is one the cells of assumption
    /// `page-header-variable-per-row` have: a Card or ListPlus over a temporary record, run modally, without parts and not a
    /// part, with OnAfterGetRecord as its only row trigger.
    pub(super) fn keeps_header_vars(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        matches!(
            self.engine.object_facts[object].page_type,
            Some(al_ir::PageType::Card | al_ir::PageType::ListPlus)
        ) && {
            let s = st.borrow();
            s.modal && s.host.is_none() && s.parts.is_empty()
        } && self.has_source(st)
            && self.page_rec(st).borrow().temporary
            && self.declares(st, "onaftergetrecord")
            && !page_of(&self.engine(), st)
                .ext_triggers
                .iter()
                .any(|(n, _, _)| n == "onaftergetrecord")
            && !["onaftergetcurrrecord", "onfindrecord", "onnextrecord"]
                .iter()
                .any(|t| self.declares_or_ext_declares(st, t))
    }

    /// Whether control `idx` is the page's own control over a whole Text variable, the type the cells measure.
    pub(super) fn is_header_var(&self, st: &St, idx: usize) -> bool {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        match Self::control_var(page_of(&engine, st), idx) {
            Some((slot, None, None)) => {
                matches!(engine.program.objects[object].globals[slot].ty, RtType::Text(_))
            }
            _ => false,
        }
    }

    /// What control `idx` outside the repeater shows for the row the page stands on, when that differs from `now`, the value
    /// its variable holds; `None` leaves the variable as it is. The variable must still hold what the last read row left in
    /// it: page code that wrote it since then shows its own value.
    pub(super) fn header_var_of_row(&self, st: &St, idx: usize, now: &Value) -> Result<Option<Value>, Signal> {
        {
            let s = st.borrow();
            if !s.header_vars_live || s.cursor != Cursor::Row || s.draft {
                return Ok(None);
            }
        }
        if self.in_repeater(st, idx) || !self.is_header_var(st, idx) || !self.keeps_header_vars(st) {
            return Ok(None);
        }
        let key = self.row_key(&self.page_rec(st))?;
        let s = st.borrow();
        let noted = |key: &[Value]| {
            let row = s.row_vars.get(key)?;
            row.iter().find(|(c, _)| *c == idx).map(|(_, v)| v)
        };
        let unchanged = |v: &Value| Self::same_values(std::slice::from_ref(v), std::slice::from_ref(now));
        let last = s.agr_row.as_deref().and_then(&noted);
        match (last, noted(&key)) {
            (Some(last), Some(held)) if unchanged(last) && !unchanged(held) => {
                assume(Assumption::PageHeaderVariablePerRow);
                Ok(Some(held.clone()))
            }
            _ => Ok(None),
        }
    }

    /// The test client's `method` starts on page `st`: any call but a move by one row and a read of a control ends what
    /// `header_var_of_row` answers, until the page reads its rows again.
    pub(super) fn header_vars_call(st: &St, method: PageOp, target: Option<&ControlTarget>) {
        let on_control = matches!(target, Some(ControlTarget::Control(_)));
        let kept = match method.method() {
            PageMethod::Next | PageMethod::Previous => target.is_none(),
            PageMethod::Value
            | PageMethod::Caption
            | PageMethod::Enabled
            | PageMethod::Editable
            | PageMethod::Visible => on_control,
            _ => false,
        };
        if !kept {
            st.borrow_mut().header_vars_live = false;
        }
    }
}
