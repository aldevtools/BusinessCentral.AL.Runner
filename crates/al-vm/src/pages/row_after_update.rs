//! Which row a list page shows after an action or `CurrPage.Update`: the owner of that question. Two branches, split by the row
//! triggers the page declares (`row_branch`), each pinned for its own shape:
//!
//! - `RowBranch::MovedOther`: the action put another row (another primary key) into Rec on a list with OnAfterGetRecord and
//!   OnAfterGetCurrRecord (corpus:"LT PnG Refresh" QL_RecAssign_*, see `moved_other_row`). Main's path, moved here unchanged.
//! - `RowBranch::Measured`: the action changed Rec's filters or key fields and called `CurrPage.Update` on a page without
//!   OnAfterGetRecord (corpus PR 2096, assumption `row-after-update`).
//!
//! OPEN QUESTION (corpus PR 2096 cells being added): which fact separates the two branches (whole-row assignment against key
//! fields only, OpenEdit against OpenView, or the row triggers). Until it is measured `row_branch` is the one place to merge
//! them: it is the only function that decides.
//! Entry points: `moved_other_row`, `refuse_moved_other_unpinned`, `settle_moved_other` (called by `action_invoke_body`).

use super::post_left_new_line::PostStart;
use super::*;

/// What the action left in Rec, as `moved_other_row` read it.
pub(super) struct MovedOther {
    /// Rec holds another primary key than the row the page showed before the action.
    pub moved: bool,
    /// The pinned list shape (`RowBranch::MovedOther`).
    pub pinned: bool,
    /// Rec left by CurrPage.Update(false) on a key no row has (page 5510 Post): see `rec_moved_other`.
    pub to_unstored_by_update_false: bool,
}

#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) enum RowBranch {
    MovedOther,
}

impl Session {
    /// The branch for this page. The only decision between the branches (see the open question in the header).
    fn row_branch(&self, st: &St) -> Option<RowBranch> {
        (self.is_list(st)
            && st.borrow().host.is_none()
            && self.declares(st, "onaftergetrecord")
            && self.declares(st, "onaftergetcurrrecord")
            && !self.declares(st, "onfindrecord")
            && !self.declares(st, "onnextrecord"))
        .then_some(RowBranch::MovedOther)
    }

    /// An action that put another row (another primary key) into Rec on a list: the client saves nothing, now, on Next or
    /// on Close (no OnModifyRecord, no OnModify), reads the list again from that row with its stored values, and the next
    /// OnAfterGetCurrRecord sees the row shown before as xRec (corpus:"LT PnG Refresh"/QL_RecAssign_OtherChanged_ThenClose
    /// QL_RecAssign_OtherChanged_ThenClose, corpus:"LT PnG Refresh"/QL_RecAssign_OtherChangedUpdate_ThenClose _OtherChangedUpdate_ThenClose with CurrPage.Update(false), corpus:"LT PnG Refresh"/QL_RecAssign_TempChanged_ThenClose
    /// _TempChanged_ThenClose from a temporary record, corpus:"LT PnG Refresh"/QL_RecAssign_OtherChanged_StaysOpen_Next _OtherChanged_StaysOpen_Next, corpus:"LT PnG Refresh"/QL_RecAssign_TempChanged_StaysOpen_Next _TempChanged_StaysOpen_Next).
    /// Pinned for a top-level list with OnAfterGetRecord and OnAfterGetCurrRecord and without OnFindRecord/OnNextRecord;
    /// another page keeps the refusal of `refuse_moved_other_unpinned`.
    pub(super) fn moved_other_row(&mut self, st: &St, before: Option<&[Value]>) -> Result<MovedOther, Signal> {
        let moved = match before {
            Some(before) if st.borrow().cursor == Cursor::Row && !st.borrow().draft && st.borrow().open => {
                let rec = self.page_rec(st);
                let table = self.table(&rec)?;
                !Self::same_key(&table.primary_key(&rec.borrow().fields), &table.primary_key(before))
            }
            _ => false,
        };
        let pinned = moved && self.row_branch(st) == Some(RowBranch::MovedOther);
        if pinned {
            st.borrow_mut().rec_moved_other = true;
        }
        let to_unstored_by_update_false =
            pinned && st.borrow().refresh.asked() && st.borrow().refresh.update_false() && {
                let rec = self.page_rec(st);
                self.stored_row(&rec)?.is_none()
            };
        Ok(MovedOther { moved, pinned, to_unstored_by_update_false })
    }

    /// Another row in Rec saves nothing on the pinned list (Tests-ERM 134918 Apply Customer Entries' Post Application
    /// `Rec := TempApplyingCustLedgEntry`). On another page that is not pinned.
    pub(super) fn refuse_moved_other_unpinned(&self, moved: &MovedOther) -> Result<(), Signal> {
        if moved.pinned {
            return Ok(());
        }
        unsupported("an action left another row (another primary key) in Rec with changes to save (not pinned)")
    }

    /// After the refresh: the rows the pinned list reads when the action left Rec on another row.
    pub(super) fn settle_moved_other(
        &mut self,
        st: &St,
        moved: &MovedOther,
        held_before: Option<&[Vec<Value>]>,
        new_line_start: Option<PostStart>,
    ) -> Result<(), Signal> {
        if !std::mem::take(&mut st.borrow_mut().rec_moved_other) {
            return Ok(());
        }
        // An action that emptied the view and left Rec on a key no row has (`post_left_new_line.rs` says what is pinned).
        let settled = match moved.to_unstored_by_update_false {
            true => self.post_left_other_key_settled(st, held_before, new_line_start)?,
            false => None,
        };
        let Some(more) = settled else {
            return unsupported(
                "an action left another row (another primary key) in Rec on a list that is not read again from that row (not pinned)",
            );
        };
        for _ in 0..more {
            self.page_trigger(st, "onnewrecord", vec![Value::Boolean(true)])?;
            self.page_event(st, "onnewrecordevent", None, Some(true))?;
            self.page_trigger(st, "onaftergetcurrrecord", vec![])?;
            self.page_event(st, "onaftergetcurrrecordevent", None, None)?;
        }
        Ok(())
    }
}
