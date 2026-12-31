//! A ListPart that its host's OnAfterGetRecord or OnAfterGetCurrRecord filled before its first read, leaving Rec past the first row
//! (al-runner issue 12634). The open read steps back to the first row (`rows.rs` `read_rows_before_the_first`); this module owns
//! what tells the served shape apart and what the page does afterwards. Pinned by corpus PR 3127 (merged, not at the pin yet),
//! pages/parts/PartHostFilledOpenTests.al, codeunit 68822 "PHF Part Open Tests", assumption `part-open-rows-before-first`.

use super::*;
use al_builtins::assumptions::{Assumption, assume};

impl Session {
    /// The only kind of part served (corpus PR 3127): a ListPart with both OnFindRecord and OnNextRecord.
    pub(super) fn is_find_and_next_list_part(&self, st: &St) -> bool {
        self.page_type(st) == Some(&al_ir::PageType::Other("listpart".into()))
            && self.declares(st, "onfindrecord")
            && self.declares(st, "onnextrecord")
    }

    /// Notes that a window read starts, and answers whether it is the first of a part whose Rec its host positioned.
    pub(super) fn first_read_of_a_filled_part(&mut self, st: &St) -> bool {
        let mut s = st.borrow_mut();
        s.filled_part_read = false;
        let first = !std::mem::replace(&mut s.window_was_read, true);
        first && s.stood_before_first_find == Some(true) && !s.positioned_at_part_open
    }

    /// Whether the part and its host are of the measured kinds. No cell's part declares OnAfterGetCurrRecord.
    pub(super) fn filled_part_is_measured(&self, st: &St) -> bool {
        self.is_find_and_next_list_part(st)
            && !self.declares(st, "onaftergetcurrrecord")
            && self.part_host_is_measured(st)
    }

    /// The host kinds the cells open the part on: Card, Document, ListPlus and List
    /// (Document_/ListPlus_PartFilledOnRowThree_ReadsBackToRowOne,
    /// List_FactBoxPartFilledOnRowThree_FilledTwiceReadsBackToRowOne). No cell opens the host new or in lookup mode.
    fn part_host_is_measured(&self, st: &St) -> bool {
        let Some((host, _)) = st.borrow().host.as_ref().and_then(|(h, i)| Some((h.upgrade()?, *i))) else {
            return false;
        };
        use al_ir::PageType::{Card, Document, List, ListPlus};
        let plain = {
            let h = host.borrow();
            h.mode != PageMode::New && !h.lookup
        };
        plain && matches!(self.page_type(&host), Some(Card | Document | List | ListPlus))
    }

    /// Notes, as `child` has run its OnOpenPage (the host's OnOpenPage ran before), whether Rec already stands on a row: a part
    /// positioned by then is not the measured shape (BC asks `=>` for it, not `=><`;
    /// Card_PartFilledInHostOnOpenPage_AsksFindEqualOrNextThenReadsBack).
    pub(super) fn note_part_positioned_at_open(&mut self, child: &St) -> Result<(), Signal> {
        if !child.borrow().open || !self.has_source(child) || !self.is_find_and_next_list_part(child) {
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
        if st.borrow().host.is_none()
            || st.borrow().stood_before_first_find.is_some()
            || !self.is_find_and_next_list_part(st)
        {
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
    /// A close by an action or another route, and a close with a changed row in the part, are not measured.
    pub(super) fn filled_parts_read_at_close(
        &mut self,
        st: &St,
        test_close: bool,
        via_action: bool,
        handler_end: bool,
    ) -> Result<(), Signal> {
        let (parts, handler_end) = {
            let s = st.borrow();
            (s.parts.clone(), handler_end && s.modal)
        };
        for (_, child) in parts {
            let (served, changed, on_row) = {
                let c = child.borrow();
                (
                    c.filled_part_read,
                    c.dirty || c.draft || c.stale,
                    c.cursor == Cursor::Row,
                )
            };
            if !served {
                continue;
            }
            if via_action || !(test_close || handler_end) {
                return unsupported(
                    "closing a page whose part was filled before its first read, other than by Close() or the end of a modal handler (not pinned)",
                );
            }
            if changed {
                return unsupported(
                    "closing a page with a changed row in a part that was filled before its first read (not pinned)",
                );
            }
            if on_row {
                assume(Assumption::PartOpenRowsBeforeFirst);
                self.populate_current(&child)?;
            }
        }
        Ok(())
    }

    /// No cell closes a page whose handler raised while a part of it was served as filled.
    pub(super) fn refuse_filled_part_after_handler_error(&self, st: &St) -> Result<(), Signal> {
        if st.borrow().parts.iter().any(|(_, c)| c.borrow().filled_part_read) {
            return unsupported(
                "the close after a page handler error of a page whose part was filled before its first read (not pinned)",
            );
        }
        Ok(())
    }
}
