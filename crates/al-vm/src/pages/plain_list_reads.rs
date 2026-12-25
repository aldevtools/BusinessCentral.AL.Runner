//! The rows a List reads around an action and after the test sets its order (al-runner issue 11547; assumption
//! `plain-list-reads`, corpus PR 2807 tests/al-language/testpage/list-read-order/ListReadOrderTests.al, cited here by test
//! name). A plain List is a top-level page of type List with OnAfterGetRecord and without OnAfterGetCurrRecord that serves its
//! rows from the table.

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

impl Session {
    /// A top-level List page over a stored table with a repeater and OnAfterGetRecord, without OnFindRecord and OnNextRecord,
    /// no SourceTableView, no filter on Rec, and two rows or more that end inside one load: what the cells measure.
    fn is_table_list(&self, st: &St) -> bool {
        st.borrow().host.is_none()
            && self.engine.object_facts[st.borrow().object as usize].page_type == Some(al_ir::PageType::List)
            && self.is_list(st)
            && self.declares(st, "onaftergetrecord")
            && !self.declares(st, "onfindrecord")
            && !self.declares(st, "onnextrecord")
            && self.page_rec(st).borrow().filters.is_empty()
            && !self.page_rec(st).borrow().temporary
            && !self.has_source_table_view(st)
            && st.borrow().window.len() > 1
            && !fills_a_load(st.borrow().window.len())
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

    /// The test set the key or the order: how the rows read again differ from an open. A plain List does not read its first
    /// row again after them (TestPageListReads_Agr_SortDesc_View `step1`, `step2`,
    /// TestPageListReads_Agr_DescOnly_View). A List with OnAfterGetCurrRecord left in another key than the primary key reads
    /// each row once more there, as one opened in that key does (`reads_once_more_in_its_key`;
    /// TestPageListReads_Both_SortDesc_View against TestPageListReads_Both_DescOnly_View).
    pub(super) fn note_sort_refill(&self, st: &St) {
        let plain = self.is_plain_list(st);
        let more = !plain && self.is_table_list(st) && self.page_rec(st).borrow().key != 0;
        let sorted = plain.then(|| {
            let rec = self.page_rec(st);
            let r = rec.borrow();
            (r.key, r.ascending)
        });
        if plain || more {
            assume(Assumption::PlainListReads);
        }
        let mut s = st.borrow_mut();
        s.sorted_view = sorted;
        // The rows read again end on the last row of the view, not on the row the list stands on.
        s.sort_unread = plain;
        s.sort_refill = plain;
        s.sort_reads_more = more;
        if more {
            s.reads_once_more_in = None;
        }
    }

    /// The extra read of `note_sort_refill`, before OnAfterGetCurrRecord.
    pub(super) fn read_once_more_after_sort(&mut self, st: &St) -> Result<(), Signal> {
        if std::mem::take(&mut st.borrow_mut().sort_reads_more) {
            self.populate_current(st)?;
            let rec = self.page_rec(st);
            let at = (rec.borrow().key, rec.borrow().ascending);
            st.borrow_mut().reads_once_more_in = Some(at);
        }
        Ok(())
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
    /// after a Last or Next that ran no trigger (TestPageListReads_Agr_Last_View,
    /// TestPageListReads_Agr_Next). Another move ends that.
    pub(super) fn note_step_move(&mut self, st: &St, method: PageMethod, triggers_before: u64) {
        let quiet = st.borrow().triggers_run == triggers_before;
        // A move after the test set the order is not measured: it reads as before, and so does what follows it.
        let sorted = st.borrow().sorted_view.is_some();
        Self::forget_sort(st);
        match method {
            PageMethod::Last | PageMethod::Next => {
                let unread = quiet && !sorted && self.is_plain_list(st);
                st.borrow_mut().unread_step = unread.then_some(None);
            }
            PageMethod::First | PageMethod::Previous | PageMethod::GoToKey | PageMethod::GoToRecord => {
                st.borrow_mut().unread_step = None;
            }
            _ => {}
        }
    }

    fn forget_sort(st: &St) {
        let mut s = st.borrow_mut();
        s.sorted_view = None;
        s.sort_unread = false;
    }

    /// A SetValue or a filter of the test between a move or a sort and the action is not measured: the page reads as before.
    pub(super) fn forget_unread_row(st: &St) {
        Self::forget_sort(st);
        st.borrow_mut().unread_step = None;
    }

    /// Whether the action reads the row once more first: the row a Last or Next left the list on is not the first of the view,
    /// which the open and every refresh read last.
    pub(super) fn action_reads_step_row(&mut self, st: &St) -> Result<bool, Signal> {
        if std::mem::take(&mut st.borrow_mut().sort_unread) {
            assume(Assumption::PlainListReads);
            return Ok(true);
        }
        if st.borrow().unread_step.is_none() || !self.step_row_unread(st)? {
            return Ok(false);
        }
        assume(Assumption::PlainListReads);
        let rec = self.page_rec(st);
        let key = self.row_key(&rec)?;
        st.borrow_mut().unread_step = Some(Some(key));
        Ok(true)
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
        if self.is_plain_list(st) && self.step_row_unread(st)? {
            let rec = self.page_rec(st);
            if Self::same_key(&acted, &self.row_key(&rec)?) {
                assume(Assumption::PlainListReads);
                self.populate_current(st)?;
            }
        }
        Ok(())
    }

    /// After an action on a plain List in another key than the primary key, set by the test, the row is read once more before
    /// the rows are read again (TestPageListReads_Agr_SortDesc_View `action`, `action2`,
    /// TestPageListReads_Agr_MixedKey; not so after Ascending alone, TestPageListReads_Agr_DescOnly_View).
    pub(super) fn read_sorted_row_after_action(&mut self, st: &St) -> Result<(), Signal> {
        let Some(sorted) = st.borrow().sorted_view else {
            return Ok(());
        };
        let rec = self.page_rec(st);
        let at = (rec.borrow().key, rec.borrow().ascending);
        if at == sorted && at.0 != 0 && self.is_plain_list(st) {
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
