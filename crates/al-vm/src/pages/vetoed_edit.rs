//! The edits of list rows that a move left and an OnModifyRecord No kept out of the store: a move back onto such a row shows
//! the typed values, not the stored ones, per row (corpus PR 3020, `Modify_VetoedOnList_PreviousShowsTheTypedRow` and
//! `Modify_VetoedOnListPart_PreviousShowsTheTypedRow`). A Card shows the stored row
//! (`Modify_VetoedOnCard_PreviousShowsTheStoredRow`). A ListPart is measured for one row, left by Next, back by Previous.
//!
//! Entry points: `note_vetoed_edit` (from the save), `show_vetoed_edit` (after a move) and `refuse_after_shown_edit` (from a
//! page call and a control call).

use super::vetoed_insert::Column;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

/// The typed rows of vetoed modifies (`PageState::vetoed_edit`).
#[derive(Debug, Clone, Default)]
pub struct VetoedEdits {
    rows: Vec<VetoedEdit>,
    /// A move landed on one of the rows: the page shows its typed values.
    shown: bool,
}

#[derive(Debug, Clone)]
struct VetoedEdit {
    typed: Vec<Value>,
    /// The trigger has an `exit` statement that did not answer, so its No is not the measured one: coming back onto the row
    /// stays refused.
    has_exit: bool,
}

impl Session {
    /// A No just vetoed the modify of `rec`, the edited row of `st`: kept when the test's move leaves the row of a list and
    /// the No is the page's own named return value, by its value or by `exit(false)`. After an unnamed `exit(false)` or an
    /// extension's No the page shows the stored row, as before (not measured). Main refused every other named No, a bare
    /// `exit;` included, so a move back onto such a row keeps that refusal.
    pub(super) fn note_vetoed_edit(&mut self, st: &St, rec: &Rec) -> Result<(), Signal> {
        use PageMethod::{First, GoToKey, Last, Next, Previous};
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let page = page_of(&engine, st);
        let trigger = page.triggers.iter().find(|(n, _)| n == "onmodifyrecord");
        let routine = trigger.map(|(_, r)| &engine.program.objects[object].routines[*r]);
        let named = routine.is_some_and(|r| r.ret_local.is_some());
        let column = self.measured_column(st);
        let call = Self::root_page(st).borrow().tree_calls.last().map(|c| c.call);
        let left = match column {
            Some(Column::List) => matches!(
                call,
                Some(pinned_shape::TestCall::Page(First | Last | Next | Previous | GoToKey))
            ),
            Some(Column::Part) => matches!(call, Some(pinned_shape::TestCall::Page(Next))),
            _ => false,
        };
        let measured = left
            && !rec.borrow().temporary
            && (!self.pages.own_exited || named)
            && !self.pages.ext_vetoed;
        let has_exit = !self.pages.own_exited && routine.is_some_and(|r| super::has_exit(&r.body));
        let typed = rec.borrow().fields.to_vec();
        let table = self.table(rec)?;
        let key = table.primary_key(&typed);
        let mut edits = st.borrow_mut().vetoed_edit.take().unwrap_or_default();
        edits.rows.retain(|e| !Self::same_key(&table.primary_key(&e.typed), &key));
        edits.shown = false;
        if measured {
            if column == Some(Column::Part) && !edits.rows.is_empty() {
                return unsupported("a second list part row whose edit OnModifyRecord vetoed (not pinned)");
            }
            edits.rows.push(VetoedEdit { typed, has_exit });
        }
        st.borrow_mut().vetoed_edit = (!edits.rows.is_empty()).then_some(edits);
        Ok(())
    }

    /// `st` moved with `how`: when it stands on the row of a vetoed edit, it shows the typed values.
    pub(super) fn show_vetoed_edit(&mut self, st: &St, how: PageMethod) -> Result<(), Signal> {
        let Some(edits) = st.borrow().vetoed_edit.clone() else {
            return Ok(());
        };
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        let found = match st.borrow().cursor == Cursor::Row {
            true => {
                let at = self.row_key(&rec)?;
                edits
                    .rows
                    .into_iter()
                    .find(|e| Self::same_key(&table.primary_key(&e.typed), &at))
            }
            false => None,
        };
        let Some(edit) = found else {
            if let Some(e) = &mut st.borrow_mut().vetoed_edit {
                e.shown = false;
            }
            return Ok(());
        };
        let row_code = [
            "onaftergetrecord",
            "onaftergetcurrrecord",
            "onfindrecord",
            "onnextrecord",
        ]
        .iter()
        .any(|t| self.declares_or_ext_declares(st, t));
        if edit.has_exit {
            return unsupported(format!(
                "{how}() back onto a list row whose edit an OnModifyRecord with an exit statement vetoed (not pinned)"
            ));
        }
        if row_code || how != PageMethod::Previous && self.measured_column(st) != Some(Column::List) {
            return unsupported(format!(
                "{how}() back onto a list row whose edit OnModifyRecord vetoed (only Previous on a list without row triggers is pinned)"
            ));
        }
        assume(Assumption::PageTriggerAnswerStartsYes);
        rec.borrow_mut().fields = edit.typed.into();
        self.set_xrec(st);
        if let Some(e) = &mut st.borrow_mut().vetoed_edit {
            e.shown = true;
        }
        Ok(())
    }

    /// While the page shows the typed values of a vetoed edit, a call that is not measured is refused. Field reads, moves and
    /// Close keep the shown row.
    pub(super) fn refuse_after_shown_edit(&mut self, st: &St, m: PageMethod, reads: bool) -> Result<(), Signal> {
        use PageMethod::*;
        let Some(shown) = st.borrow().vetoed_edit.as_ref().map(|e| e.shown) else {
            return Ok(());
        };
        if matches!(m, First | Last | Next | Previous | Close) || m == Value && reads {
            return Ok(());
        }
        if shown {
            return unsupported("a call on a list row that shows an edit OnModifyRecord vetoed (not pinned)");
        }
        if !matches!(m, SetValue | GoToKey) {
            st.borrow_mut().vetoed_edit = None;
        }
        Ok(())
    }
}
