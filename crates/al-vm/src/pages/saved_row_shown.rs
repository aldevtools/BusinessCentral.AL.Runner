//! What the client shows for a list row that a move saved, when a later move comes back to it.
//!
//! On a list or a list part without OnAfterGetCurrRecord the client keeps the rows it holds and runs no trigger when the cursor
//! moves onto one. A row the test edited and left is held as the save stored
//! it, with the values OnModifyRecord and OnModify gave it and its FlowFields calculated after the save, not as it was read
//! before the edit. Entry points: `note_row_saved_on_leave` (by `page_move` and GoToKey), `saved_row_shown` (by the ways that show a held row without a read) and
//! `arrive_on_saved_row` (by `arrive`). A refresh replaces the held rows, so the row then shows what the refresh read.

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
        // A view of marked rows has its own rule (`marked_row_saved`).
        if !self.is_list(st) || self.declares(st, "onaftergetcurrrecord") || Self::shows_marked_view(st) {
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
        let saved = rec.borrow().fields.clone();
        self.calc_row_flowfields(st)?;
        let held = std::mem::replace(&mut rec.borrow_mut().fields, saved);
        let mut s = st.borrow_mut();
        s.window[at].shown = held.to_vec();
        s.rows_saved_on_leave.retain(|(k, _)| !Self::same_key(k, &key));
        s.rows_saved_on_leave.push((key, held.into_vec()));
        Ok(())
    }

    /// The cursor moves onto row `target` and shows it as the client holds it: marks a row `note_row_saved_on_leave` changed.
    pub(super) fn saved_row_shown(&self, st: &St, target: usize) {
        let key = st.borrow().window[target].key.clone();
        if Self::was_saved_on_leave(st, &key) {
            assume(Assumption::ListRowSavedOnLeaveShown);
        }
    }

    /// Whether the window still holds row `key` as a move saved it. A read that shows other values ends that.
    fn was_saved_on_leave(st: &St, key: &[Value]) -> bool {
        let s = st.borrow();
        let Some(at) = s.window.at(key) else {
            return false;
        };
        let shown = &s.window[at].shown;
        (s.rows_saved_on_leave.iter())
            .any(|(k, held)| Self::same_key(k, key) && held.iter().zip(shown).all(|(x, y)| same_value(x, y)))
    }

    /// The cursor arrives on the row `key` by the way that reads the stored row (`arrive`): a row a move saved shows what the
    /// client holds instead, also after other code changed the stored row. False for any other row.
    pub(super) fn arrive_on_saved_row(&mut self, st: &St, key: &[Value]) -> bool {
        if !Self::was_saved_on_leave(st, key) {
            return false;
        }
        let Some(held) = st
            .borrow()
            .window
            .at(key)
            .map(|at| st.borrow().window[at].shown.clone())
        else {
            return false;
        };
        assume(Assumption::ListRowSavedOnLeaveShown);
        self.page_rec(st).borrow_mut().fields = held.into();
        self.set_xrec(st);
        true
    }
}
