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
            // Back on the row read last it is not read for the GoToKey (`plain_list_reads.rs`).
            let read_after_goto = read_after_goto && !self.back_on_read_row(st)?;
            if read_after_goto {
                self.read_after_goto_move(st, false)?;
            } else if self.action_reads_step_row(st)? {
                self.populate_current(st)?;
            }
            self.sync_marked_row(st)?;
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

    /// Whether the page stands on a row that is no longer stored while its view still holds rows, before an action: the client
    /// reads that row once more before the action, and not after it (corpus pull request 2703, "LT WR3 H3 Ws Tests":
    /// H3_noupd_delcur_middle `all=B1:A5 S(..) B1..B5 B1 A4..A1`; H3_noupd_delcur_only, no row left: `all=:S()`).
    fn gone_row_before_action(&mut self, st: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        // A page without a repeater keeps its answer (al-runner issue 11845).
        if !self.is_list(st) || self.stored_row(&rec)?.is_some() || !self.get_record_only_cell(st)? {
            return Ok(false);
        }
        Ok(self.view_row_count(st)? > 0)
    }

    /// The refresh after that action, as after a header OnValidate that deleted the row (H3_delcur_middle): `false` when the
    /// action put the row back or left the view without rows, the caller goes on.
    pub(super) fn refresh_from_gone_row(&mut self, st: &St) -> Result<bool, Signal> {
        if !st.borrow().open || !self.gone_row_before_action(st)? {
            return Ok(false);
        }
        assume(Assumption::ListValidateFilterGetRecordOnly);
        self.reread_view_after_filter(st, false, false)?;
        Ok(true)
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
            return self.populate_current(st);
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
        self.read_sorted_row_after_action(st)?;
        if self.refresh_reads_from_row(st, &rec, &key)?
            || self.view_row_count(st)? > 1 && self.get_record_only_rereads(st)?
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
