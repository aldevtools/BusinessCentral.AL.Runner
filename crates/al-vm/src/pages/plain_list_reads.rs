//! The rows a List reads around an action and after the test sets its order (al-runner issue 11547; assumption
//! `plain-list-reads`, corpus PR 2807 tests/al-language/testpage/list-read-order/ListReadOrderTests.al, cited here by test
//! name). A plain List is a top-level page of type List with OnAfterGetRecord and without OnAfterGetCurrRecord that serves its
//! rows from the table.

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

impl Session {
    /// A top-level List page without parts over a stored table with a repeater and OnAfterGetRecord, without OnFindRecord and
    /// OnNextRecord, no SourceTableView, no filter or mark filter on Rec, and two rows or more that end inside one load: what
    /// the cells measure.
    fn has_measured_shape(&self, st: &St) -> bool {
        if st.borrow().host.is_some()
            || !st.borrow().parts.is_empty()
            || self.engine.object_facts[st.borrow().object as usize].page_type != Some(al_ir::PageType::List)
            || !self.is_list(st)
            || !self.declares(st, "onaftergetrecord")
            || self.declares(st, "onfindrecord")
            || self.declares(st, "onnextrecord")
            || self.has_source_table_view(st)
            || st.borrow().window.len() < 2
            || fills_a_load(st.borrow().window.len())
        {
            return false;
        }
        let rec = self.page_rec(st);
        let r = rec.borrow();
        r.filters.is_empty() && !r.marked_only && !r.temporary
    }

    /// `has_measured_shape` in the order the cells start from: the primary key ascending, or one the test set
    /// (`note_sort_refill`). A List the page's own code put in another order is not measured.
    fn is_table_list(&self, st: &St) -> bool {
        self.has_measured_shape(st) && (st.borrow().sorted_view.is_some() || self.order_of(st) == (0, true))
    }

    fn order_of(&self, st: &St) -> (usize, bool) {
        let rec = self.page_rec(st);
        let r = rec.borrow();
        (r.key, r.ascending)
    }

    fn has_source_table_view(&self, st: &St) -> bool {
        self.engine().program.objects[st.borrow().object as usize]
            .properties
            .iter()
            .any(|(k, _)| k.eq_ignore_ascii_case("SourceTableView"))
    }

    /// A plain List: such a page without OnAfterGetCurrRecord.
    pub(super) fn is_plain_list(&self, st: &St) -> bool {
        self.is_table_list(st) && !self.declares(st, "onaftergetcurrrecord")
    }

    /// The test set the key or the order (`before`: the ones the page had): how the rows read again differ from an open. A
    /// plain List does not read its first row again after them (TestPageListReads_Agr_SortDesc_View `step1`, `step2`,
    /// TestPageListReads_Agr_DescOnly_View). A List with OnAfterGetCurrRecord in another key than the primary key reads the
    /// row once more (TestPageListReads_Both_SortDesc_View against TestPageListReads_Both_DescOnly_View). A call that changes
    /// nothing, one after a move, and one on a List the page's code put in another order read as before.
    pub(super) fn note_sort_refill(&self, st: &St, before: (usize, bool)) {
        let now = self.order_of(st);
        let serve = now != before
            && (before == (0, true) || st.borrow().sorted_view.is_some())
            && !st.borrow().sort_moved
            && st.borrow().unread_step.is_none()
            && self.has_measured_shape(st);
        let plain = serve && !self.declares(st, "onaftergetcurrrecord");
        let more = serve && !plain && now.0 != 0;
        if plain || more {
            assume(Assumption::PlainListReads);
        }
        let mut s = st.borrow_mut();
        s.sorted_view = serve.then_some(now);
        // The rows read again end on the last row of the view, not on the row the list stands on.
        s.sort_unread = plain;
        s.sort_refill = plain;
        s.sort_reads_more = more;
    }

    /// The extra read of `note_sort_refill`, before OnAfterGetCurrRecord.
    pub(super) fn read_once_more_after_sort(&mut self, st: &St) -> Result<(), Signal> {
        if std::mem::take(&mut st.borrow_mut().sort_reads_more) {
            self.populate_current(st)?;
        }
        Ok(())
    }

    /// Whether the refresh after an action reads each row once more, as on a list opened in that key: a List with
    /// OnAfterGetCurrRecord in another key the test set, with no move since (TestPageListReads_Both_MixedKey `action`).
    pub(super) fn sorted_reads_once_more(&self, st: &St) -> bool {
        let sorted = st.borrow().sorted_view;
        let measured = !st.borrow().sort_moved
            && sorted.is_some_and(|at| at.0 != 0 && at == self.order_of(st))
            && self.declares(st, "onaftergetcurrrecord")
            && self.has_measured_shape(st);
        if measured {
            assume(Assumption::PlainListReads);
        }
        measured
    }

    /// Whether the refresh after an action reads from the row the list stands on: not on the first row of the view, or a plain
    /// List whose action left the view alone (TestPageListReads_Agr_Plain_View).
    pub(super) fn refresh_reads_from_row(&mut self, st: &St, rec: &Rec, key: &[Value]) -> Result<bool, Signal> {
        if !self.stands_on_first_of_view(st, rec, key)? {
            return Ok(true);
        }
        let plain = self.is_plain_list(st) && !self.view_changed_by_action(st);
        if plain {
            assume(Assumption::PlainListReads);
        }
        Ok(plain)
    }

    /// Notes a move of the test client. BC reads the row before an action when the page's last read was of another row
    /// (`validate_view_refresh.rs` `validate_view_read_row` is the same rule on its pages). On a plain List that is the case
    /// after a Last or Next that ran no trigger (TestPageListReads_Agr_Last_View, TestPageListReads_Agr_Next). Another move
    /// ends that. A move after the test set the order is not measured: it and what follows read as before.
    pub(super) fn note_step_move(&mut self, st: &St, method: PageMethod, triggers_before: u64) {
        let quiet = st.borrow().triggers_run == triggers_before;
        if st.borrow().sorted_view.is_some() {
            let mut s = st.borrow_mut();
            s.sort_moved = true;
            s.sort_unread = false;
            s.unread_step = None;
            return;
        }
        let step = matches!(method, PageMethod::Last | PageMethod::Next);
        let unread = step && quiet && self.is_plain_list(st);
        st.borrow_mut().unread_step = unread.then_some(None);
    }

    /// A SetValue or a filter of the test between a move or a sort and the action is not measured: the page reads as before.
    pub(super) fn forget_unread_row(st: &St) {
        let mut s = st.borrow_mut();
        s.sorted_view = None;
        s.sort_unread = false;
        s.unread_step = None;
    }

    /// Whether the action reads the row once more first: the row a Last or Next left the list on is not the first of the view,
    /// which the open and every refresh read last, or the rows were read again for a sort.
    pub(super) fn action_reads_step_row(&mut self, st: &St) -> Result<bool, Signal> {
        let sorted = st.borrow().sorted_view.is_some();
        let unread = std::mem::take(&mut st.borrow_mut().sort_unread);
        if !(sorted || st.borrow().unread_step.is_some()) || !self.is_plain_list(st) {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        let key = self.row_key(&rec)?;
        if sorted {
            st.borrow_mut().sort_action_row = Some(key);
        } else if self.step_row_unread(st)? {
            st.borrow_mut().unread_step = Some(Some(key));
        } else {
            return Ok(false);
        }
        if unread || !sorted {
            assume(Assumption::PlainListReads);
        }
        Ok(unread || !sorted)
    }

    /// Close reads that row too once an action ran on it and left the list on it (TestPageListReads_TwiceLast_SamePageAgain
    /// `first-close`). Close without an action, or after an action that moved the list or filtered it, is not measured and
    /// reads as before.
    pub(super) fn close_reads_step_row(&mut self, st: &St, method: PageMethod, client: bool) -> Result<(), Signal> {
        if method != PageMethod::Close || !client || !st.borrow().open {
            return Ok(());
        }
        let Some(Some(acted)) = st.borrow().unread_step.clone() else {
            return Ok(());
        };
        if self.is_plain_list(st) && self.gate_read(|this| this.step_row_unread(st))? {
            let rec = self.page_rec(st);
            if Self::same_key(&acted, &self.row_key(&rec)?) {
                assume(Assumption::PlainListReads);
                self.populate_current(st)?;
            }
        }
        Ok(())
    }

    /// After an action on a plain List in another key than the primary key, set by the test, the row is read once more before
    /// the rows are read again (TestPageListReads_Agr_SortDesc_View `action`, `action2`, TestPageListReads_Agr_MixedKey; not
    /// so after Ascending alone, TestPageListReads_Agr_DescOnly_View). An action that left the list on another row is not
    /// measured.
    pub(super) fn read_sorted_row_after_action(&mut self, st: &St) -> Result<(), Signal> {
        let Some(row) = st.borrow_mut().sort_action_row.take() else {
            return Ok(());
        };
        let sorted = st.borrow().sorted_view;
        if st.borrow().sort_moved || !sorted.is_some_and(|at| at.0 != 0 && at == self.order_of(st)) {
            return Ok(());
        }
        let rec = self.page_rec(st);
        if Self::same_key(&row, &self.row_key(&rec)?) && self.is_plain_list(st) {
            assume(Assumption::PlainListReads);
            self.populate_current(st)?;
        }
        Ok(())
    }

    fn step_row_unread(&mut self, st: &St) -> Result<bool, Signal> {
        if st.borrow().cursor != Cursor::Row {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        if self.stored_row(&rec)?.is_none() {
            return Ok(false);
        }
        let key = self.row_key(&rec)?;
        Ok(!self.stands_on_first_of_view(st, &rec, &key)?)
    }
}
