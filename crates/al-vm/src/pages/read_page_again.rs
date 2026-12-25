//! The reads of an action that did not call `CurrPage.Update` (`read_page_again`).

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::record_op::RecordOp;

impl Session {
    /// The reads of the row before the trigger of an action that reads rows. `true`: the row was gone and was read
    /// (`gone_row_before_action`), so the refresh after the action starts from it.
    pub(super) fn read_row_before_action(&mut self, st: &St, read_after_goto: bool) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        if self.stored_row(&rec)?.is_some() {
            // A GoToKey that moved a list without OnAfterGetCurrRecord: the row is read once more first
            // (corpus:"LT AI List Update Order"/Keep_Nav, corpus:"LT AI List Update Order"/Keep_Plain, corpus:"LT AI List Update Order"/DropCurrent_RowsAfter_FindOnly, corpus:"LT AI List Update Order"/DropCurrent_RowsAfter_Plain `R:R1002;R:R1002;A:...`; corpus:"LT QG GoToKey Next Call").
            if read_after_goto {
                self.read_after_goto_move(st, false)?;
            }
            self.populate_current(st)?;
            return Ok(false);
        }
        let gone = self.gone_row_before_action(st)?;
        if gone {
            assume(Assumption::ListValidateFilterGetRecordOnly);
            self.populate_current(st)?;
        }
        Ok(gone)
    }

    /// The reads of an action that did not call `CurrPage.Update`, before the refresh's own (see
    /// `action_invoke`).
    pub(super) fn read_page_again(&mut self, st: &St) -> Result<(), Signal> {
        if !st.borrow().open || st.borrow().cursor != Cursor::Row || st.borrow().draft {
            return Ok(());
        }
        let rec = self.page_rec(st);
        if self.stored_row(&rec)?.is_none() {
            return Ok(());
        }
        if !self.is_list(st) {
            self.populate_current(st)?;
            return self.start_row_before_update(st, &rec);
        }
        let key = self.row_key(&rec)?;
        // A list part with one row, without OnAfterGetCurrRecord: the row is read once more before the refresh's own read (misc/
        // corpus:"LT PnG New Record"/PartPendingNewRowSavedBeforeAction: `Part.AGR` twice after the action). More rows are not pinned.
        if st.borrow().host.is_some() && !self.declares(st, "onaftergetcurrrecord") {
            let alone = {
                self.ret_used = true;
                let after = matches!(self.record_op(RecordOp::Next, &rec, &mut [Value::Integer(1)])?, Value::Integer(n) if n != 0);
                let mut pk = key.clone();
                self.ret_used = true;
                self.record_op(RecordOp::Get, &rec, &mut pk)?;
                self.ret_used = true;
                let before = matches!(self.record_op(RecordOp::Next, &rec, &mut [Value::Integer(-1)])?, Value::Integer(n) if n != 0);
                let mut pk = key.clone();
                self.ret_used = true;
                self.record_op(RecordOp::Get, &rec, &mut pk)?;
                !after && !before
            };
            if alone {
                return self.populate_current(st);
            }
            return Ok(());
        }
        if self.declares(st, "onaftergetcurrrecord") && self.declares(st, "onaftergetrecord") {
            return self.read_list_again_from_row(st, &rec, &key);
        }
        if !self.stands_on_first_of_view(st, &rec, &key)?
            || (self.view_row_count(st)? > 1 || self.get_record_only_has_start_row(st, &rec)?)
                && self.get_record_only_rereads(st)?
        {
            return self.read_list_again_from_row(st, &rec, &key);
        }
        st.borrow_mut().landing_first = true;
        let r = self.populate_window(st);
        st.borrow_mut().landing_first = false;
        r?;
        st.borrow_mut().window.from_start = true;
        Ok(())
    }
}
