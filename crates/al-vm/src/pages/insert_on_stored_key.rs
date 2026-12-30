//! The page's own insert of a new row fails because a row with its key is stored, also one the OnInsertRecord body just
//! stored: corpus PR 3020 `OwnInsertThenYesAlreadyExistsOnPage`, `OwnInsertThenYesAlreadyExistsOnExtension` and
//! `YesInsertOnExistingKeyFailsOnPage`, and the standalone cells of that probe (Card, List and ListPart; OpenNew, and New()
//! after OpenEdit).
//! In every cell the call just before the one that inserts typed the primary key. A row the page's code stored in an
//! earlier call, under a key no call typed, keeps the insert's own error.
//!
//! - At a SetValue outside the key the SetValue raises TestValidation, `Validation error for Field: ,  Message = '<text>'`,
//!   and Close then runs no trigger and saves nothing. Every call before that Close but a field read and Editable goes
//!   on as if the insert had only failed (`CloseOutcome::insert_on_stored_key`).
//! - At the Close of a page opened with OpenNew the error's code is TestWrapped. After OpenEdit that is
//!   `close_save_failed.rs`'s.
//!
//! Entry points: `set_value_insert_on_stored_key` (from the SetValue) and `after_opennew_insert_on_stored_key` (from Close).

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::AlError;
use pinned_shape::TestCall;

impl Session {
    /// The error of a SetValue on `st` whose insert failed with `e` on a stored row. The value is not written, as before: what
    /// a field shows after it is not measured. `None`: not a measured page, `e` goes on as it is.
    pub(super) fn set_value_insert_on_stored_key(&mut self, st: &St, e: &AlError) -> Result<Option<Signal>, Signal> {
        let root = Self::tree_root(st).0;
        let measured = self.new_row_of_test_page(st, &root) && self.key_typed_just_before(st);
        if !measured || !self.fails_on_stored_key(st, e)? {
            return Ok(None);
        }
        assume(Assumption::PageTriggerAnswerStartsYes);
        root.borrow_mut().close.insert_on_stored_key();
        Ok(Some(error_code(
            format!("Validation error for Field: ,  Message = '{}'", e.message),
            "TestValidation",
        )))
    }

    /// The outcome `r` of `TestPage.Close()` on a page opened with OpenNew whose insert failed on a stored row, with the
    /// code TestWrapped. `None`: not that page or error.
    pub(super) fn after_opennew_insert_on_stored_key(
        &mut self,
        st: &St,
        r: &Result<Value, Signal>,
    ) -> Result<Option<Signal>, Signal> {
        let Err(Signal::Error(e)) = r else { return Ok(None) };
        let measured = st.borrow().opened_in() == PageMode::New
            && self.is_card(st)
            && st.borrow().parts.is_empty()
            && self.new_row_of_test_page(st, st)
            && self.key_typed_just_before(st);
        if !measured || !self.fails_on_stored_key(st, e)? {
            return Ok(None);
        }
        assume(Assumption::PageTriggerAnswerStartsYes);
        Ok(Some(error_code(&e.message, "TestWrapped")))
    }

    /// `st` holds a new row, and `root`, its page or its host, was opened by the test: a Card or List without a part, or a
    /// ListPart, on a stored table, with an OnInsertRecord of its own or of an extension.
    pub(super) fn new_row_of_test_page(&self, st: &St, root: &St) -> bool {
        let shape = self.measured_column(st).is_some();
        let opened = {
            let r = root.borrow();
            r.opened_by_test && !r.modal && !r.lookup && matches!(r.opened_in(), PageMode::Edit | PageMode::New)
        };
        // Without an OnInsertRecord the page keeps the insert's own error (corpus:"IPF Tests" pins its text only).
        let engine = self.engine();
        let page = page_of(&engine, st);
        let mut names = page.triggers.iter().map(|(n, _)| n);
        let mut ext_names = page.ext_triggers.iter().map(|(n, _, _)| n);
        let answered = names.any(|n| n.eq_ignore_ascii_case("oninsertrecord"))
            || ext_names.any(|n| n.eq_ignore_ascii_case("oninsertrecord"));
        shape && opened && answered && st.borrow().draft && !self.page_rec(st).borrow().temporary
    }

    /// The call before the one running now typed into a primary key control of `st` without an error.
    fn key_typed_just_before(&self, st: &St) -> bool {
        let (root, part) = Self::tree_root(st);
        let root = root.borrow();
        let [.., before, _running] = root.tree_calls.as_slice() else {
            return false;
        };
        before.part == part
            && !before.failed
            && matches!(before.call, TestCall::Write(idx) if self.draft_key_type(st, idx).is_some())
    }

    /// `e` is the platform's error that the row of `st` is stored already, not one of a trigger about another row.
    fn fails_on_stored_key(&mut self, st: &St, e: &AlError) -> Result<bool, Signal> {
        if e.code != "DB:RecordExists" {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        if self.stored_row(&rec)?.is_none() {
            return Ok(false);
        }
        let table = self.table(&rec)?;
        // No cell has a blank key (`measured_save.rs`).
        if Self::key_is_blank(&rec, &table)? {
            return Ok(false);
        }
        let fields = rec.borrow().fields.to_vec();
        let identification = self.identification(&table, &fields)?;
        Ok(*e.message
            == *format!(
                "The record in table {} already exists. Identification fields and values: {identification}",
                self.caption(&table)
            ))
    }
}
