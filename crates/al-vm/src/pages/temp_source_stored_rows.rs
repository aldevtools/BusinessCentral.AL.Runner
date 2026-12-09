//! A page with `SourceTableTemporary = true` that AL code handed a database record shows the stored rows of that record's
//! view (corpus PR 2058 at fa3b55c6, tests/al-language/testpage/filters/HandedFilterPageFacts.al:2377 PT_Reads: the handed
//! `Flag = true` shows rows 2 and 4, `<>true` rows 1 and 3, `false..true` all four; opened without a record it shows none).
//! The runner's page holds its own temporary table, which nothing filled (al-runner issue 10166). A move of the TestPage over
//! such a page (First, Next, Previous, Last, the finds that walk, GoToKey and GoToRecord) while that table holds no row and
//! the stored view holds one is refused, so it does not answer with no rows where BC shows them. Every other page keeps
//! main's moves.
//!
//! The mark is `PageState::temp_source_handed_stored`, set at the end of the open and cleared at the next open and at the
//! close. Entry points: `note_temp_source_handed` (by `note_opened`), `refuse_unheld_stored_rows` (by `page_move` and
//! `page_go_to_key`).

use super::*;
use al_builtins::record_op::RecordOp;

impl Session {
    /// The open of page `st` ended; `record`, the record AL code handed to it.
    pub(super) fn note_temp_source_handed(&self, st: &St, has_source: bool, record: Option<&Rec>) {
        let marked =
            has_source && self.page_rec(st).borrow().temporary && record.is_some_and(|r| !r.borrow().temporary);
        st.borrow_mut().temp_source_handed_stored = marked;
    }

    /// Refuses a move over a marked page whose temporary table holds no row while the stored rows of its view hold one.
    pub(super) fn refuse_unheld_stored_rows(&mut self, st: &St) -> Result<(), Signal> {
        if !st.borrow().temp_source_handed_stored || self.page_table_has_rows_in(st, false) != Some(false) {
            return Ok(());
        }
        let probe = self.page_rec_probe(st, true);
        self.ret_used = true;
        if matches!(
            self.record_op(RecordOp::FindFirst, &probe, &mut [])?,
            Value::Boolean(true)
        ) {
            return unsupported(
                "a move over a SourceTableTemporary page that was handed a database record whose view holds rows (BC shows the stored rows; al-runner issue 10166)",
            );
        }
        Ok(())
    }
}
