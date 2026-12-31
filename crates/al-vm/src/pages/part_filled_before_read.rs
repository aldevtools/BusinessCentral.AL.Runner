//! A ListPart that its host's OnAfterGetRecord or OnAfterGetCurrRecord filled before its first read, leaving Rec past the first row
//! (al-runner issue 12634). The open read steps back to the first row (`rows.rs` `read_rows_before_the_first`); this module owns
//! what tells the served shape apart and what the page does afterwards. Pinned by corpus PR 3127 (open),
//! pages/parts/PartHostFilledOpenTests.al, codeunit 68822 "PHF Part Open Tests", assumption `part-open-rows-before-first`.

use super::*;
use al_builtins::assumptions::{Assumption, assume};

impl Session {
    /// Notes, as `child` has run its OnOpenPage (the host's OnOpenPage ran before), whether Rec already stands on a row: a part
    /// positioned by then is not the measured shape (BC asks `=>` for it, not `=><`;
    /// Card_PartFilledInHostOnOpenPage_AsksFindEqualOrNextThenReadsBack).
    pub(super) fn note_part_positioned_at_open(&mut self, child: &St) -> Result<(), Signal> {
        if !child.borrow().open || !self.has_source(child) {
            return Ok(());
        }
        let rec = self.page_rec(child);
        let positioned = !self.on_blank_key(&rec)? && self.row_exists(&rec)?;
        child.borrow_mut().positioned_at_part_open = positioned;
        Ok(())
    }

    /// Notes, before the part's first OnFindRecord, whether Rec already stands on a row: the host filled it
    /// (Card_PartFilledOnRowThree_ReadsBackToRowOneAndStaysOnThree `filled@3` before `F=><`). A row OnFindRecord itself
    /// positions is not the measured shape.
    pub(super) fn note_part_rec_before_find(&mut self, st: &St) -> Result<(), Signal> {
        if st.borrow().host.is_none() || st.borrow().stood_before_first_find.is_some() {
            return Ok(());
        }
        let rec = self.page_rec(st);
        let stood = !self.on_blank_key(&rec)? && self.row_exists(&rec)?;
        st.borrow_mut().stood_before_first_find = Some(stood);
        Ok(())
    }

    /// Previous on the first row of a part served as filled answers false and reads nothing
    /// (Card_PartFilledOnRowThree_PreviousWalksToRowOne `Previous=false:1[]`).
    pub(super) fn previous_above_filled_part(&mut self, st: &St) -> Result<bool, Signal> {
        if !st.borrow().filled_part_read {
            return Ok(false);
        }
        let key = self.row_key(&self.page_rec(st))?;
        Ok(st.borrow().window.first().is_some_and(|w| Self::same_key(&w.key, &key)))
    }

    /// The close of a host reads the cursor row of each part served as filled: the test's `Close()`, and the end of a modal
    /// handler (Card_PartFilledOnRowThree_CloseReadsRowThree `close` `R3;`, Card_ModalPartFilledOnRowThree_ReadsBackToRowOne).
    pub(super) fn filled_parts_read_at_close(
        &mut self,
        st: &St,
        test_close: bool,
        via_action: bool,
    ) -> Result<(), Signal> {
        if !test_close && (via_action || !st.borrow().modal) {
            return Ok(());
        }
        let parts = st.borrow().parts.clone();
        for (_, child) in parts {
            if child.borrow().filled_part_read && child.borrow().cursor == Cursor::Row {
                assume(Assumption::PartOpenRowsBeforeFirst);
                self.populate_current(&child)?;
            }
        }
        Ok(())
    }
}
