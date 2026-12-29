//! The edit of a list row that Next left and an OnModifyRecord No kept out of the store: Previous back onto that row shows the
//! typed values, not the stored ones (corpus PR 3020, `Modify_VetoedOnList_PreviousShowsTheTypedRow` and
//! `Modify_VetoedOnListPart_PreviousShowsTheTypedRow`). A Card shows the stored row
//! (`Modify_VetoedOnCard_PreviousShowsTheStoredRow`).
//!
//! Entry points: `note_vetoed_edit` (from the save), `show_vetoed_edit` (after a move) and `refuse_after_shown_edit` (from a
//! page call and a control call).

use super::vetoed_insert::Column;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

/// The typed row of a vetoed modify (`PageState::vetoed_edit`).
#[derive(Debug, Clone)]
pub struct VetoedEdit {
    typed: Vec<Value>,
    /// Previous landed on the row: the page shows `typed`.
    shown: bool,
    /// The trigger has an `exit` statement, so its No is not the measured one: coming back onto the row stays refused.
    has_exit: bool,
}

impl Session {
    /// A No just vetoed the modify of `rec`, the edited row of `st`: kept when the test's Next leaves the row of a list and
    /// the No is the page's own named return value, the measured one. After an `exit(false)` or an extension's No the page
    /// shows the stored row, as before (not measured). The measured trigger assigns the name and runs to its end; main
    /// refused every other named No, a bare `exit;` included, so Previous back onto such a row keeps that refusal.
    pub(super) fn note_vetoed_edit(&mut self, st: &St, rec: &Rec) {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let has_exit = page_of(&engine, st)
            .triggers
            .iter()
            .any(|(n, r)| n == "onmodifyrecord" && super::has_exit(&engine.program.objects[object].routines[*r].body));
        let next = Self::root_page(st).borrow().tree_calls.last().map(|c| c.call);
        let measured = matches!(next, Some(pinned_shape::TestCall::Page(PageMethod::Next)))
            && matches!(self.measured_write_column(st), Some(Column::List | Column::Part))
            && !rec.borrow().temporary
            && !self.pages.own_exited
            && !self.pages.ext_vetoed;
        st.borrow_mut().vetoed_edit = measured.then(|| VetoedEdit {
            typed: rec.borrow().fields.to_vec(),
            shown: false,
            has_exit,
        });
    }

    /// `st` moved with `how`: when it stands on the row of a vetoed edit, it shows the typed values.
    pub(super) fn show_vetoed_edit(&mut self, st: &St, how: PageMethod) -> Result<(), Signal> {
        let Some(edit) = st.borrow().vetoed_edit.clone() else {
            return Ok(());
        };
        let rec = self.page_rec(st);
        let typed_key = self.table(&rec)?.primary_key(&edit.typed);
        if st.borrow().cursor != Cursor::Row || !Self::same_key(&typed_key, &self.row_key(&rec)?) {
            if let Some(e) = &mut st.borrow_mut().vetoed_edit {
                e.shown = false;
            }
            return Ok(());
        }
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
        if row_code || how != PageMethod::Previous {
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
        let Some(edit) = st.borrow().vetoed_edit.clone() else {
            return Ok(());
        };
        if matches!(m, First | Last | Next | Previous | Close) || m == Value && reads || m == SetValue && !edit.shown {
            return Ok(());
        }
        if edit.shown {
            return unsupported("a call on a list row that shows an edit OnModifyRecord vetoed (not pinned)");
        }
        st.borrow_mut().vetoed_edit = None;
        Ok(())
    }
}
