//! The rows the test client holds selected in a linked ListPart of a lookup, and the selection they give once the lookup closed.
//!
//! The client selects the row a test filter lands on (`PageState::selected_rows`). `Next()` and `Last()` move the current row and
//! leave the selection. `GoToKey` selects its row alone, but on a row the test typed in it adds its row to the one selected
//! before. With two rows selected SetSelectionFilter gives both, with one the row the part stands on. BC 28.5, the matrix of
//! runner PR 12109, round 4: two rows after `Next()` or `Last()`, a SetValue and `GoToKey` onto the last row
//! (BP1E/F_NEXT_PSET_GTK_OK_2 `sel{2~Marked: Yes, Doc: S1}`, F_LAST_PSET_GTK_CA_3) and after `GoToKey`, a SetValue and `GoToKey`
//! onto another row (F_GTK_PSET_GTK1_OK_3); one row when the row is the selected one (F_NEXT_PSET_GTK1_OK_2,
//! F_GTK_PSET_GTK_OK_2). After any other call no cell says what is selected: the selection is the row the part stands on.

use super::pinned_shape::TestCall;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod as M;

impl Session {
    /// A test filter landed the part `st` on its row.
    pub(super) fn select_row_landed_on(&mut self, st: &St) -> Result<(), Signal> {
        let row = self.row_key(&self.page_rec(st))?;
        st.borrow_mut().selected_rows = vec![row];
        Ok(())
    }

    /// The test's call `call` on the page of `st` starts: every call but those of the matrix forgets what is selected.
    pub(super) fn selection_before_call(st: &St, call: TestCall, closes: bool) {
        let (host, _) = Self::tree_root(st);
        let h = host.borrow();
        for (_, part) in h.parts.iter().chain(h.hidden_parts.iter()) {
            let held = part.borrow().selected_rows.len();
            let kept = match call {
                TestCall::Read | TestCall::Page(M::Filter | M::OK | M::Cancel) => true,
                TestCall::Other(M::Invoke) => closes,
                TestCall::Write(_) | TestCall::Page(M::Next | M::Last | M::GoToKey) => {
                    held == 1 && Rc::ptr_eq(part, st)
                }
                _ => false,
            };
            if held > 0 && !kept {
                part.borrow_mut().selected_rows.clear();
            }
        }
    }

    /// `GoToKey` of the test on `st`, with the rows it leaves selected.
    pub(super) fn go_to_key_selecting(&mut self, st: &St, key: &mut [Value]) -> Result<Value, Signal> {
        let typed = st.borrow().dirty;
        let found = self.page_go_to_key_captions(st, key)?;
        let mut selected = std::mem::take(&mut st.borrow_mut().selected_rows);
        if matches!(found, Value::Boolean(true)) && self.is_landed_part(st)? {
            let row = self.row_key(&self.page_rec(st))?;
            if !typed {
                selected = vec![row];
            } else if selected.iter().any(|k| !Self::same_key(k, &row)) {
                selected.push(row);
            }
            st.borrow_mut().selected_rows = selected;
        }
        Ok(found)
    }

    /// SetSelectionFilter of the part `st` of a closed lookup into a record `dst` without filters or marks, with more than one row
    /// selected: the filters of the part and the selected rows marked. False when it is another page or another record.
    pub(super) fn selection_of_selected_rows(&mut self, st: &St, dst: &Rec) -> Result<bool, Signal> {
        let rows = match &*st.borrow() {
            s if !s.open && s.selected_rows.len() > 1 => s.selected_rows.clone(),
            _ => return Ok(false),
        };
        let rec = self.page_rec(st);
        if Rc::ptr_eq(&rec, dst) || !Self::takes_a_marked_set(&rec, dst) {
            return Ok(false);
        }
        assume(Assumption::LinkedPartFilterLanding);
        Self::hand_marked_set(&rec, dst, rows);
        Ok(true)
    }

    /// Whether `dst` is a record of the table of `rec` without filters or marks.
    pub(super) fn takes_a_marked_set(rec: &Rec, dst: &Rec) -> bool {
        let d = dst.borrow();
        d.filters.is_empty() && d.marks.is_empty() && !d.marked_only && d.table == rec.borrow().table
    }

    /// `dst` gets the filters of `rec` and `marks`, with MarkedOnly on.
    pub(super) fn hand_marked_set(rec: &Rec, dst: &Rec, marks: Vec<Vec<Value>>) {
        let mut d = dst.borrow_mut();
        d.filters.assign(rec.borrow().filters.clone());
        d.filter_generation.bump();
        d.marks = marks;
        d.marked_only = true;
    }
}
