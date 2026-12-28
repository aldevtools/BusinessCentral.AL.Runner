//! What a page shows when the client comes back to a row whose modify its OnModifyRecord vetoed (corpus PR 3020).
//!
//! The client of a List or ListPart keeps the row as typed, a Card reads the stored row again; the table row never changes.
//! Entry points: `note_vetoed_modify` (from the veto in `save_row_outcome`), `forget_vetoed_row` (once a save stored the
//! row) and `show_vetoed_row` (after every call of the test on the page, `stay_answer_or_move`).
//!
//! Measured: `Previous` back onto the row, on a List or ListPart without row triggers (`keeps_typed_row`). Elsewhere an
//! `exit(false)` keeps the stored row main shows; a named return value set to false, which main refused or saved, is refused.

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

/// A row whose modify was vetoed, as `PageState::vetoed_rows` holds it.
#[derive(Debug, Clone)]
pub struct VetoedRow {
    key: Vec<Value>,
    /// Rec with the values the test typed.
    typed: Vec<Value>,
    /// The table's row at the veto.
    stored: Vec<Value>,
    /// The page is of the measured shape and its trigger left Rec as typed.
    measured: bool,
    /// A trigger vetoed by its named return value, not by `exit(false)` alone.
    named: bool,
}

impl Session {
    /// Notes the veto of the modify of Rec, which held `typed` before the triggers ran.
    pub(super) fn note_vetoed_modify(&mut self, st: &St, typed: Vec<Value>) -> Result<(), Signal> {
        self.pages.modify_answered_no = true;
        if self.is_card(st) {
            return Ok(());
        }
        let rec = self.page_rec(st);
        let key = self.row_key(&rec)?;
        let Some(stored) = self.stored_row(&rec)? else {
            return Ok(());
        };
        let row = VetoedRow {
            measured: Self::same_values(&rec.borrow().fields, &typed) && self.keeps_typed_row(st),
            named: self.pages.named_vetoed,
            key,
            typed,
            stored,
        };
        self.forget_vetoed_row(st, &row.key);
        st.borrow_mut().vetoed_rows.push(row);
        Ok(())
    }

    /// The edit a Next() tried to save and a No vetoed is gone, also when there is no next row to move to: the close
    /// runs no trigger again. corpus PR 3020 (the last row, a named return value; 28 series container).
    pub(super) fn vetoed_edit_ends_at_next(&mut self, st: &St, how: PageMethod) {
        if how == PageMethod::Next && self.pages.modify_answered_no {
            st.borrow_mut().dirty = false;
        }
    }

    pub(super) fn forget_vetoed_row(&self, st: &St, key: &[Value]) {
        st.borrow_mut().vetoed_rows.retain(|r| !Self::same_key(&r.key, key));
    }

    /// The page of the cells: a List or ListPart over a stored table in its primary key, opened for editing and not modal,
    /// with fields of Rec only and no trigger that reads rows.
    fn keeps_typed_row(&self, st: &St) -> bool {
        let list = match &self.engine.object_facts[st.borrow().object as usize].page_type {
            Some(al_ir::PageType::List) => true,
            Some(al_ir::PageType::Other(t)) => t == "listpart",
            _ => false,
        };
        let state = {
            let s = st.borrow();
            s.mode == PageMode::Edit && !s.modal && !s.lookup
        };
        let rec = self.page_rec(st);
        let source = {
            let r = rec.borrow();
            !r.temporary && r.key == 0
        };
        list && state
            && source
            && self.controls_are_rec_fields(st, false)
            && ![
                "onaftergetrecord",
                "onaftergetcurrrecord",
                "onfindrecord",
                "onnextrecord",
            ]
            .iter()
            .any(|t| self.declares_or_ext_declares(st, t))
    }

    /// After the test's call `method` on `st`, which answered `answer`: when the page read a vetoed row again, Rec gets the
    /// values BC's client kept for it. xRec stays the stored row.
    pub(super) fn show_vetoed_row(&mut self, st: &St, method: PageMethod, answer: &Value) -> Result<(), Signal> {
        {
            let s = st.borrow();
            if s.vetoed_rows.is_empty() || !s.open || s.cursor != Cursor::Row || s.draft || s.dirty {
                return Ok(());
            }
        }
        let rec = self.page_rec(st);
        let key = self.row_key(&rec)?;
        let Some(row) = st
            .borrow()
            .vetoed_rows
            .iter()
            .find(|r| Self::same_key(&r.key, &key))
            .cloned()
        else {
            return Ok(());
        };
        if Self::same_values(&rec.borrow().fields, &row.typed) {
            return Ok(());
        }
        // corpus PR 3020, the cells `E nb X P`: List and ListPart show `1/b`, for each form of No.
        if row.measured
            && method == PageMethod::Previous
            && matches!(answer, Value::Boolean(true))
            && Self::same_values(&rec.borrow().fields, &row.stored)
        {
            assume(Assumption::PageTriggerAnswerStartsYes);
            rec.borrow_mut().fields = row.typed.into();
            return Ok(());
        }
        if row.named {
            return unsupported(
                "a page back on a row whose modify its OnModifyRecord vetoed with a named return value (not pinned)",
            );
        }
        Ok(())
    }
}
