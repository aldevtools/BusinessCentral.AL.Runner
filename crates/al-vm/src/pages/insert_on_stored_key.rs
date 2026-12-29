//! The page's own insert of a new row fails because a row with its key is stored, also one the OnInsertRecord body just
//! stored: corpus PR 3020 `OwnInsertThenYesAlreadyExistsOnPage`, `OwnInsertThenYesAlreadyExistsOnExtension` and
//! `YesInsertOnExistingKeyFailsOnPage`, and the standalone cells of that probe (Card, List and ListPart; OpenNew, and New()
//! after OpenEdit).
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

impl Session {
    /// The error of a SetValue on `st` whose insert failed with `e` on a stored row. The value is not written, as before: what
    /// a field shows after it is not measured. `None`: not a measured page, `e` goes on as it is.
    pub(super) fn set_value_insert_on_stored_key(&mut self, st: &St, e: &AlError) -> Result<Option<Signal>, Signal> {
        let root = Self::tree_root(st).0;
        if !self.new_row_of_test_page(st, &root) || !self.fails_on_stored_key(st, e)? {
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
            && self.new_row_of_test_page(st, st);
        if !measured || !self.fails_on_stored_key(st, e)? {
            return Ok(None);
        }
        assume(Assumption::PageTriggerAnswerStartsYes);
        Ok(Some(error_code(&e.message, "TestWrapped")))
    }

    /// `st` holds a new row, and `root`, its page or its host, was opened by the test: a Card or List without a part, or a
    /// ListPart, on a stored table, with an OnInsertRecord of its own or of an extension.
    pub(super) fn new_row_of_test_page(&self, st: &St, root: &St) -> bool {
        let page_type = |p: &St| self.engine.object_facts[p.borrow().object as usize].page_type_lower();
        let shape = if Rc::ptr_eq(st, root) {
            matches!(page_type(st), "card" | "list") && st.borrow().parts.is_empty()
        } else {
            page_type(st) == "listpart" && page_type(root) == "card"
        };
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
        let fields = rec.borrow().fields.to_vec();
        let identification = self.identification(&table, &fields)?;
        Ok(*e.message
            == *format!(
                "The record in table {} already exists. Identification fields and values: {identification}",
                self.caption(&table)
            ))
    }
}
