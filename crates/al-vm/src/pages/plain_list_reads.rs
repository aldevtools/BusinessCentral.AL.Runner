//! The rows a List reads around an action and after the test sets its order (al-runner issue 11547; assumption
//! `plain-list-reads`, corpus PR 2807 tests/al-language/testpage/list-read-order/ListReadOrderTests.al, cited here by test
//! name). A plain List is a top-level page of type List with OnAfterGetRecord and without OnAfterGetCurrRecord that serves its
//! rows from the table.

use super::*;
use crate::pages::state::HeldRows;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

impl Session {
    /// A top-level List page without parts, page extension or page event subscriber, over a stored table with a repeater and
    /// OnAfterGetRecord, without OnFindRecord and OnNextRecord, no SourceTableView, no filter or mark filter on Rec, and two
    /// rows or more that end inside one load: what the cells measure.
    fn has_measured_shape(&self, st: &St) -> bool {
        let object = st.borrow().object;
        // The lines `filter_new_line.rs` serves read by its rules: their last read is the server's row, not the page's.
        if st.borrow().filter_line.is_some()
            || st.borrow().host.is_some()
            || !st.borrow().parts.is_empty()
            || self.engine.object_facts[object as usize].page_type != Some(al_ir::PageType::List)
            || !self.is_list(st)
            || !self.unextended_unsubscribed(st)
            || !self.declares(st, "onaftergetrecord")
            || self.declares(st, "onfindrecord")
            || self.declares(st, "onnextrecord")
            || self.object_property(object as usize, "SourceTableView").is_some()
            || st.borrow().window.len() < 2
            || fills_a_load(st.borrow().window.len())
        {
            return false;
        }
        let rec = self.page_rec(st);
        let r = rec.borrow();
        r.filters.is_empty()
            && r.field_descending == 0
            && !r.marked_only
            && !r.temporary
            && self
                .engine
                .tables
                .get(r.table as usize)
                .and_then(Option::as_ref)
                .is_some_and(|t| !self.store.is_virtual(t))
    }

    /// `has_measured_shape` in the order the cells start from: the primary key ascending, or one the test set
    /// (`note_sort_refill`). A List the page's own code put in another order is not measured.
    fn is_table_list(&self, st: &St) -> bool {
        (st.borrow().test_sorted || self.order_of(st) == (0, true)) && self.has_measured_shape(st)
    }

    fn order_of(&self, st: &St) -> (usize, bool) {
        let rec = self.page_rec(st);
        let r = rec.borrow();
        (r.key, r.ascending)
    }

    /// A plain List: such a page without OnAfterGetCurrRecord.
    pub(super) fn is_plain_list(&self, st: &St) -> bool {
        self.is_table_list(st) && !self.declares(st, "onaftergetcurrrecord")
    }

    /// A SetValue or a filter of the test, or a failed action, reads in ways this module does not serve: the row read last
    /// is unknown, and the calls after it read as on main until a read.
    pub(super) fn forget_read_row(st: &St) {
        st.borrow_mut().read_unknown = true;
    }

    /// The key of the row the page read last, when that read is still current: no SetValue, filter or failed action since,
    /// and no write of the table. No cell covers the other states.
    fn current_read(&self, st: &St) -> Option<Vec<Value>> {
        let writes = self.source_table_writes(st);
        let s = st.borrow();
        if s.read_unknown || s.read_writes != writes {
            return None;
        }
        s.marked_action.read_last.clone()
    }

    /// The test set the key or the order (`before`: the ones the page had): how the rows read again differ from an open. A
    /// plain List does not read its first row again after them (TestPageListReads_Agr_SortDesc_View `step1`, `step2`,
    /// TestPageListReads_Agr_DescOnly_View). A List with OnAfterGetCurrRecord in another key than the primary key reads the
    /// row once more (TestPageListReads_Both_SortDesc_View against TestPageListReads_Both_DescOnly_View).
    pub(super) fn note_sort_refill(&self, st: &St, before: (usize, bool)) {
        let measured = (st.borrow().test_sorted || before == (0, true)) && self.has_measured_shape(st);
        if !measured {
            st.borrow_mut().test_sorted = false;
            return;
        }
        let now = self.order_of(st);
        let plain = !self.declares(st, "onaftergetcurrrecord");
        // A list that already reads each row once more in this key does so in the refill itself.
        let more = !plain && now != before && now.0 != 0 && st.borrow().reads_once_more_in != Some(now);
        if plain || more {
            assume(Assumption::PlainListReads);
        }
        let mut s = st.borrow_mut();
        s.test_sorted = true;
        s.sort_refill = plain;
        s.sort_reads_more = more;
    }

    /// `Ascending` with the order the list already has reads no row on a plain List
    /// (TestPageListReads_DescTwice `step2`, TestPageListReads_AscNoChange `step1`). A second `SetCurrentKey` with the
    /// same key reads them again (TestPageListReads_SortTwice).
    /// The cells stand on the first row of the view with nothing to save; any other state reads as on main.
    pub(super) fn keeps_rows_at_same_order(&mut self, st: &St, before: (usize, bool)) -> Result<bool, Signal> {
        let still = {
            let s = st.borrow();
            s.cursor == Cursor::Row && !s.draft && !s.dirty
        };
        if !still || self.order_of(st) != before || !self.is_plain_list(st) {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        let key = self.row_key(&rec)?;
        let keeps = self.current_read(st).is_some() && self.stands_on_first_of_view(st, &rec, &key)?;
        if keeps {
            assume(Assumption::PlainListReads);
        }
        Ok(keeps)
    }

    /// Whether a GoToKey came back to the row the page read last: the action then reads it once and Close reads nothing for
    /// that GoToKey (TestPageListReads_GoToCGoToA `step3`, `close`), also when the action failed or modified a row, or the test
    /// modified a row after it (corpus PR 2954, `TestPageCloseAfterGoToKey_<cell>_CloseReadsNoRow` for the cells Fail, PeekFail,
    /// ModifyOwn, ModifyOther, AssignOnly, UpdateFalse, PeekWriteOwn and PeekWriteOther; corpus PR 2969 for UpdateTrue, SaveRecord,
    /// AssignUpdateTrue, AssignSaveRecord and AssignUpdateFalse).
    pub(super) fn back_on_read_row(&mut self, st: &St) -> Result<bool, Signal> {
        if !self.has_source(st) || st.borrow().cursor != Cursor::Row || !self.is_plain_list(st) {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        let key = self.row_key(&rec)?;
        let back = self.current_read(st).is_some_and(|read| Self::same_key(&read, &key));
        if back {
            let held = self.held_rows(st)?;
            st.borrow_mut().close_quiet_rows = Some(held);
            st.borrow_mut().after_goto.no_read_at_close();
            assume(Assumption::PlainListReads);
        }
        Ok(back)
    }

    fn held_rows(&mut self, st: &St) -> Result<HeldRows, Signal> {
        let probe = Rc::new(RefCell::new(self.page_rec(st).borrow().working_copy()));
        let rows = self.gate_read(|this| this.record_op(al_builtins::record_op::RecordOp::Count, &probe, &mut []))?;
        let Value::Integer(count) = rows else {
            return unsupported("Record.Count that is not an Integer");
        };
        Ok(HeldRows {
            keys: st.borrow().window.iter().map(|row| row.key.clone()).collect(),
            order: self.order_of(st),
            count,
        })
    }

    /// Close after that action reads nothing while the list still stands on the row read last, in the primary key
    /// ascending, with the rows it held then, at any count below a load (corpus PR 2969, `TestPageCloseAfterGoToKey_<cell>`
    /// for the cells Rows2, Rows4 and Rows19 `close`; their actions and test writes only modify). A row inserted,
    /// deleted or renamed, another row count or order, a moved Rec or another view reads as on main.
    pub(super) fn close_reads_nothing(&mut self, st: &St) -> Result<bool, Signal> {
        let Some(then) = st.borrow().close_quiet_rows.clone() else {
            return Ok(false);
        };
        let Some(read) = st.borrow().marked_action.read_last.clone() else {
            return Ok(false);
        };
        if st.borrow().cursor != Cursor::Row || !self.is_plain_list(st) {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        if then.order != (0, true) || fills_a_load(then.count as usize) || !Self::same_key(&read, &self.row_key(&rec)?)
        {
            return Ok(false);
        }
        let now = self.held_rows(st)?;
        let held = now.count == then.count
            && now.order == then.order
            && now.keys.len() == then.keys.len()
            && now.keys.iter().zip(&then.keys).all(|(a, b)| Self::same_key(a, b));
        Ok(held && self.all_keys_stored(&rec, &then.keys)?)
    }

    /// Every row of `keys` is still in the table: the test's rename or delete does not show in the rows the page holds.
    fn all_keys_stored(&mut self, rec: &Rec, keys: &[Vec<Value>]) -> Result<bool, Signal> {
        for key in keys {
            let probe = Rc::new(RefCell::new(rec.borrow().working_copy()));
            let mut key = key.clone();
            self.ret_used = true;
            let found =
                self.gate_read(|this| this.record_op(al_builtins::record_op::RecordOp::Get, &probe, &mut key))?;
            if !ops::truthy(&found)? {
                return Ok(false);
            }
        }
        Ok(true)
    }

    /// Whether this window read lands on the first row as an open does, and whether it reads the rows again because the
    /// test set the key or the order of a plain List (`note_sort_refill`), which is no open.
    pub(super) fn take_refill_marks(st: &St) -> (bool, bool) {
        let mut s = st.borrow_mut();
        let sorted = std::mem::take(&mut s.sort_refill);
        (std::mem::take(&mut s.landing_first) && !sorted, sorted)
    }

    /// The extra read of `note_sort_refill`, before OnAfterGetCurrRecord.
    pub(super) fn read_once_more_after_sort(&mut self, st: &St) -> Result<(), Signal> {
        if std::mem::take(&mut st.borrow_mut().sort_reads_more) {
            self.populate_current(st)?;
        }
        Ok(())
    }

    /// Whether the refresh after an action reads each row once more, as on a list opened in that key: a List with
    /// OnAfterGetCurrRecord in another key the test set (TestPageListReads_Both_MixedKey `action`).
    pub(super) fn sorted_reads_once_more(&self, st: &St) -> bool {
        let measured = st.borrow().test_sorted
            && self.order_of(st).0 != 0
            && self.declares(st, "onaftergetcurrrecord")
            && self.has_measured_shape(st);
        if measured {
            assume(Assumption::PlainListReads);
        }
        measured
    }

    /// Whether the refresh after an action reads from the row the list stands on: not on the first row of the view, or a plain
    /// List whose action left the view, the source table and Rec alone (TestPageListReads_Agr_Plain_View).
    pub(super) fn refresh_reads_from_row(&mut self, st: &St, rec: &Rec, key: &[Value]) -> Result<bool, Signal> {
        if self.view_changed_by_action(st) {
            st.borrow_mut().test_sorted = false;
        }
        if !self.stands_on_first_of_view(st, rec, key)? {
            return Ok(true);
        }
        let plain = self.is_plain_list(st)
            && st.borrow().action_read_current
            && !self.view_changed_by_action(st)
            && self.action_wrote_nothing(st)
            && self.rec_has_stored_values(rec)?;
        if plain {
            assume(Assumption::PlainListReads);
        }
        Ok(plain)
    }

    /// Rec holds every value of its stored row: an action that assigned it without a write is not measured. A FlowField that
    /// differs counts here, unlike `rec_as_stored`: no cell of these reads has one.
    fn rec_has_stored_values(&mut self, rec: &Rec) -> Result<bool, Signal> {
        let stored = self.stored_row(rec)?;
        Ok(stored.is_some_and(|row| Self::same_values(&rec.borrow().fields, &row)))
    }

    pub(super) fn source_table_writes(&self, st: &St) -> u64 {
        let table = self.page_rec(st).borrow().table;
        self.tx.write_counts.of_tables(&[table])
    }

    pub(super) fn note_action_start(&mut self, st: &St) {
        if self.has_source(st) {
            let writes = self.source_table_writes(st);
            let current = self.current_read(st).is_some();
            let mut s = st.borrow_mut();
            s.action_writes = Some(writes);
            s.action_read_current = current;
        }
    }

    /// Also after an action that raised an error, which leaves no current read: BC reads the rows again there
    /// (TestPageListReads_LastFail `step3`), which is not served.
    pub(super) fn note_action_end(&mut self, st: &St, failed: bool) {
        if failed {
            Self::forget_read_row(st);
        }
        let start = st.borrow_mut().action_writes.take();
        if let Some(start) = start {
            let wrote = start != self.source_table_writes(st);
            st.borrow_mut().action_wrote = wrote;
        }
    }

    /// The running action wrote no row of the page's table: the cells' actions write none of it.
    fn action_wrote_nothing(&self, st: &St) -> bool {
        let at_start = st.borrow().action_writes;
        at_start.is_none_or(|writes| writes == self.source_table_writes(st))
    }

    /// Whether the page stands on a stored row other than the one it read last. BC reads that row once more before an action
    /// and at Close (`validate_view_refresh.rs` `validate_view_read_row` is the same rule on its pages): after a Last or Next
    /// that ran no trigger (TestPageListReads_Agr_Last_View, TestPageListReads_Agr_Next), after the rows were read again for a
    /// sort (TestPageListReads_Agr_SortDesc_View `action`), and not where a refresh ended on the row
    /// (TestPageListReads_Agr_SortDesc_View `action2`).
    fn stands_on_unread_row(&mut self, st: &St, read: Option<Vec<Value>>) -> Result<bool, Signal> {
        if st.borrow().cursor != Cursor::Row || st.borrow().draft || !self.is_plain_list(st) {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        if self.stored_row(&rec)?.is_none() {
            return Ok(false);
        }
        let key = self.row_key(&rec)?;
        Ok(read.is_some_and(|read| !Self::same_key(&read, &key)))
    }

    /// Whether the action reads the row once more first.
    pub(super) fn action_reads_step_row(&mut self, st: &St) -> Result<bool, Signal> {
        if !self.has_source(st) {
            return Ok(false);
        }
        if st.borrow().test_sorted && self.is_plain_list(st) {
            st.borrow_mut().sort_action_row = true;
        }
        let read = self.current_read(st);
        let unread = self.stands_on_unread_row(st, read)?;
        if unread {
            assume(Assumption::PlainListReads);
        }
        Ok(unread)
    }

    /// Close reads that row too (TestPageListReads_TwiceLast_SamePageAgain `first-close`), also after the test wrote the
    /// table (TestPageListReads_CloseOtherWrite, TestPageListReads_CloseOwnWrite).
    pub(super) fn close_reads_step_row(&mut self, st: &St, method: PageMethod, client: bool) -> Result<(), Signal> {
        if method != PageMethod::Close || !client || !st.borrow().open || !self.has_source(st) {
            return Ok(());
        }
        let read = {
            let s = st.borrow();
            (!s.read_unknown).then(|| s.marked_action.read_last.clone()).flatten()
        };
        if !st.borrow().action_wrote && self.gate_read(|this| this.stands_on_unread_row(st, read))? {
            assume(Assumption::PlainListReads);
            self.refetch_written_row(st)?;
            self.populate_current(st)?;
        }
        Ok(())
    }

    /// The row as stored now, when the table was written after the page read it (TestPageListReads_CloseOwnWrite).
    fn refetch_written_row(&mut self, st: &St) -> Result<(), Signal> {
        if st.borrow().read_writes != self.source_table_writes(st) {
            let rec = self.page_rec(st);
            let mut pk = self.row_key(&rec)?;
            self.ret_used = true;
            self.gate_read(|this| this.record_op(al_builtins::record_op::RecordOp::Get, &rec, &mut pk))?;
        }
        Ok(())
    }

    /// After an action on a plain List in another key than the primary key, set by the test, the row the list stands on is
    /// read once more before the rows are read again, also one the action moved to (TestPageListReads_Agr_SortDesc_View
    /// `action`, `action2`, TestPageListReads_Agr_MixedKey, TestPageListReads_SortJump `step2`; not so after Ascending alone,
    /// TestPageListReads_Agr_DescOnly_View). An action that left Rec holding other values than the stored row is not measured.
    pub(super) fn read_sorted_row_after_action(&mut self, st: &St) -> Result<(), Signal> {
        if !std::mem::take(&mut st.borrow_mut().sort_action_row)
            || !st.borrow().test_sorted
            || !st.borrow().action_read_current
            || self.order_of(st).0 == 0
            || !self.action_wrote_nothing(st)
        {
            return Ok(());
        }
        let rec = self.page_rec(st);
        if self.is_plain_list(st) && self.rec_has_stored_values(&rec)? {
            assume(Assumption::PlainListReads);
            self.populate_current(st)?;
        }
        Ok(())
    }
}
