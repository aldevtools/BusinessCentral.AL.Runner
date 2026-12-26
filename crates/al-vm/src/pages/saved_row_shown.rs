//! What the client shows for a list row that a move saved, when a later move comes back to it.
//!
//! On a list or a list part with OnAfterGetRecord and without OnAfterGetCurrRecord the client keeps the rows it holds and runs no
//! trigger when the cursor moves onto one (`read_client_row_from`). A row the test edited and left is held as the save stored
//! it, with the values OnModifyRecord and OnModify gave it and its FlowFields calculated after the save, not as it was read
//! before the edit. Entry points: `note_row_saved_on_leave` (by `page_move` and GoToKey), `saved_row_shown` (by `read_client_row_from`) and
//! `arrive_on_changed_row` (by `arrive`, the lists the client asks no trigger for).

use super::*;
use crate::hostvalues::same_value;
use al_builtins::assumptions::{Assumption, assume};

impl Session {
    /// Whether the cursor stands on a stored row the test edited: a move off it saves it.
    pub(super) fn leaves_edited_row(&self, st: &St) -> bool {
        let edited = {
            let s = st.borrow();
            s.cursor == Cursor::Row && s.dirty && !s.draft
        };
        edited && !Self::same_values(&self.page_rec(st).borrow().fields, &self.page_xrec_fields(st))
    }

    /// The move that is running saved the edited row Rec stands on: the client holds the saved row from here on. A row that
    /// OnModifyRecord answered false for without storing it stays as it was read.
    pub(super) fn note_row_saved_on_leave(&mut self, st: &St) -> Result<(), Signal> {
        if !self.is_list(st) {
            return Ok(());
        }
        let rec = self.page_rec(st);
        let key = self.row_key(&rec)?;
        let Some(at) = st.borrow().window.at(&key) else {
            return Ok(());
        };
        let Some(stored) = self.stored_row(&rec)? else {
            return Ok(());
        };
        let table = self.table(&rec)?;
        let is_saved = (table.fields.iter())
            .zip(stored.iter().zip(rec.borrow().fields.iter()))
            .all(|(f, (x, y))| !f.stored || same_value(x, y));
        if !is_saved {
            return Ok(());
        }
        st.borrow_mut().rows_saved_on_leave.push(key);
        if self.declares(st, "onaftergetrecord") && !self.declares(st, "onaftergetcurrrecord") {
            let saved = rec.borrow().fields.clone();
            self.calc_row_flowfields(st)?;
            let held = std::mem::replace(&mut rec.borrow_mut().fields, saved);
            st.borrow_mut().window[at].shown = held.into_vec();
        }
        Ok(())
    }

    /// The cursor moves onto row `target` and shows it as the client holds it: marks a row `note_row_saved_on_leave` changed.
    pub(super) fn saved_row_shown(&self, st: &St, target: usize) {
        let key = st.borrow().window[target].key.clone();
        if Self::was_saved_on_leave(st, &key) {
            assume(Assumption::ListRowSavedOnLeaveShown);
        }
    }

    fn was_saved_on_leave(st: &St, key: &[Value]) -> bool {
        st.borrow().rows_saved_on_leave.iter().any(|k| Self::same_key(k, key))
    }

    /// The cursor arrives on a row stored with other values than the client read: it shows the stored row. The FlowFields of a
    /// row a move saved are calculated; of a row only other code changed they stay as they are (not measured).
    pub(super) fn arrive_on_changed_row(&mut self, st: &St) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        let key = self.row_key(&rec)?;
        if Self::was_saved_on_leave(st, &key) {
            let before = rec.borrow().fields.clone();
            self.calc_row_flowfields(st)?;
            if !Self::same_values(&before, &rec.borrow().fields) {
                assume(Assumption::ListRowSavedOnLeaveShown);
            }
        }
        self.set_xrec(st);
        Ok(())
    }
}
