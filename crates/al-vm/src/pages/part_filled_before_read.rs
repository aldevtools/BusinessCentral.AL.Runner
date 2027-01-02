//! A ListPart that its host's OnAfterGetRecord or OnAfterGetCurrRecord filled before its first read (al-runner issues 12634 and
//! 12695). Where that left Rec past the first row, the open read steps back to the first row (`rows.rs` `read_rows_before_the_first`); this module owns
//! what tells the served shape apart and what the page does afterwards. Pinned by corpus PR 3127 (merged, not at the pin yet),
//! pages/parts/PartHostFilledOpenTests.al, codeunit 68822 "PHF Part Open Tests" (the close cells: corpus PRs 3146, 3179 and 3234), assumption `part-open-rows-before-first`.

use super::*;
use crate::ui::UiKind;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::value::RecordState;

impl Session {
    /// The only kind of part served (corpus PR 3127): a ListPart with both OnFindRecord and OnNextRecord.
    pub(super) fn is_find_and_next_list_part(&self, st: &St) -> bool {
        self.page_type(st) == Some(&al_ir::PageType::Other("listpart".into()))
            && self.declares(st, "onfindrecord")
            && self.declares(st, "onnextrecord")
    }

    /// Notes that a window read starts. On the first of a part whose Rec its host positioned, answers the view it starts in:
    /// the walk forward and the walk back must hold one view.
    pub(super) fn first_read_of_a_filled_part(&mut self, st: &St) -> Option<RecordState> {
        let mut s = st.borrow_mut();
        s.filled_part_reread |= std::mem::take(&mut s.filled_part_read);
        s.filled_on_first_row = false;
        let first = !std::mem::replace(&mut s.window_was_read, true);
        if !first || s.positioned_at_part_open || s.open_reads_above {
            return None;
        }
        (s.stood_before_first_find.as_ref())
            .and_then(Option::as_ref)
            .map(RecordState::working_copy)
    }

    /// The end of an open read that stepped back over no row: a part its host filled on the first row of the view. Its close
    /// reads the cursor row after a move off that row (Card_PartFilledOnRowOne_AsksOnePreviousAnswerZero `close` `R3;`) and
    /// nothing with no move (Card_PartFilledOnRowOne_CloseReadsNothing).
    pub(super) fn note_filled_on_first_row(
        &mut self,
        st: &St,
        view: Option<RecordState>,
        rows: &[crate::pages::WindowRow],
    ) {
        let (Some(view), Some(first)) = (view, rows.first()) else {
            return;
        };
        // The cells' view ends inside the first window; a longer one reads nothing at the close, as before.
        if !view.ascending
            || fills_a_load(rows.len())
            || st.borrow().host.is_none()
            || !self.filled_part_is_measured(st)
        {
            return;
        }
        let rec = self.page_rec(st);
        let start = self.table(&rec).map(|t| t.primary_key(&view.fields));
        if start.is_ok_and(|k| Self::same_key(&k, &first.key)) && Self::same_view(&rec.borrow(), &view) {
            let mut s = st.borrow_mut();
            s.filled_on_first_row = true;
            s.filled_cursor_key = first.key.clone();
        }
    }

    /// Whether the part and its host are of the measured kinds. Every cell's part declares OnAfterGetRecord and none
    /// OnAfterGetCurrRecord; no cell has a page extension with triggers on either page.
    pub(super) fn filled_part_is_measured(&self, st: &St) -> bool {
        self.is_find_and_next_list_part(st)
            && self.declares(st, "onaftergetrecord")
            && !self.declares(st, "onaftergetcurrrecord")
            && !self.extension_declares_triggers(st)
            && self.part_host_is_measured(st)
    }

    fn extension_declares_triggers(&self, st: &St) -> bool {
        let engine = self.engine();
        !page_of(&engine, st).ext_triggers.is_empty()
    }

    /// The host kinds the cells open the part on: Card, Document, ListPlus and List
    /// (Document_/ListPlus_PartFilledOnRowThree_ReadsBackToRowOne,
    /// List_FactBoxPartFilledOnRowThree_FilledTwiceReadsBackToRowOne). No cell opens the host new or in lookup mode.
    fn part_host_is_measured(&self, st: &St) -> bool {
        let Some((host, _)) = st.borrow().host.as_ref().and_then(|(h, i)| Some((h.upgrade()?, *i))) else {
            return false;
        };
        use al_ir::PageType::{Card, Document, List, ListPlus};
        // A Card shown as a part fails in BC with "Server page is already open.": only a top-level host is measured.
        if self.extension_declares_triggers(&host) {
            return false;
        }
        let plain = {
            let h = host.borrow();
            h.mode != PageMode::New && !h.lookup && h.host.is_none()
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

    /// Notes, before the part's first OnFindRecord, whether Rec already stands on a row (the host filled it) and the view it has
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
        let view = stood.then(|| rec.borrow().working_copy());
        st.borrow_mut().stood_before_first_find = Some(view);
        Ok(())
    }

    /// Previous on the first row of a part served as filled answers false and reads nothing
    /// (Card_PartFilledOnRowThree_PreviousWalksToRowOne `Previous=false:1[]`).
    pub(super) fn previous_above_filled_part(&mut self, st: &St) -> Result<bool, Signal> {
        if !st.borrow().filled_part_read {
            return Ok(false);
        }
        let s = st.borrow();
        Ok(s.window
            .first()
            .is_some_and(|w| Self::same_key(&w.key, &s.filled_cursor_key)))
    }

    /// The close of a host reads the cursor row of each part served as filled, before the close triggers, the last part first
    /// (ThreeParts_CloseReadsTheLastPartFirst, CloseTriggers_PartRowIsReadBeforeTheCloseTriggers, TwoParts_CloseReadsTheSecondPartFirst). Measured: the test's
    /// `Close()` on a page that is not modal, the end of a handler that left the page open, and OK
    /// (Card_PartFilledOnRowThree_CloseReadsRowThree, Run_HandlerLeavesOpen_CloseReadsThePartRow, Card_OkReadsThePartRow,
    /// Modal_HandlerInvokesOk_ReadsThePartRowInTheHandlerOnly). `Close()` on a modal page raises in BC
    /// (Modal_HandlerCallsClose_ReadsTheRowAndRunModalFails) and is refused here, as is every other shape: among them a `Close()`
    /// or a non-modal OK inside a handler (but for a `Close()` in a Confirm or Message handler, corpus PR 3234), a cursor on the first row, and a part read again since it was served.
    pub(super) fn filled_parts_read_at_close(
        &mut self,
        st: &St,
        action: &str,
        test_close: bool,
        via_action: bool,
        handler_end: bool,
    ) -> Result<(), Signal> {
        let served = |c: &St| c.borrow().filled_part_read || c.borrow().filled_part_reread;
        // A part filled on the first row that a test moved off it. Where its read at close is not measured, the close goes on
        // as for any other part: nothing is read.
        let moved_off_first = |c: &St| {
            let s = c.borrow();
            let first = s.window.first();
            s.filled_on_first_row && first.is_some_and(|w| !Self::same_key(&w.key, &s.filled_cursor_key))
        };
        let (parts, hidden, modal) = {
            let s = st.borrow();
            let parts = s.parts.iter().filter(|(_, c)| served(c) || moved_off_first(c));
            let parts: Vec<(usize, St)> = parts.cloned().collect();
            (parts, s.hidden_parts.iter().any(|(_, c)| served(c)), s.modal)
        };
        // A part hidden after the open stays in `parts`: its visibility now is what counts.
        let mut hidden = hidden;
        let mut seen = Vec::new();
        for (control, child) in &parts {
            match (self.control_visible(st, *control)?, served(child)) {
                (true, _) => seen.push(child.clone()),
                (false, was_served) => hidden |= was_served,
            }
        }
        if hidden {
            return unsupported("closing a page whose hidden part was filled before its first read (not pinned)");
        }
        if seen.is_empty() {
            return Ok(());
        }
        // A page handler does not set the dialog scope's `in_handler`: it raises `page_handler_depth`.
        let in_handler = self.ui_state.page_handler_depth > 0;
        // A request page handler raises `page_handler_depth` too: no cell closes a page inside one.
        let pages = self.ui_state.page_handler_depth - self.ui_state.request_handler_depth;
        // Handler functions running other than the page handlers: a dialog handler, a report handler, any other kind.
        // Measured among them is only a test `Close()` in a Confirm or Message handler (corpus PR 3234).
        let other_handlers = self.ui_state.handler_depth.saturating_sub(pages);
        let dialog = (self.ui_state.scope.as_ref())
            .filter(|s| s.in_handler)
            .and_then(|s| s.handling);
        let closes_in_dialog = other_handlers == 1
            && pages == 0
            && test_close
            && !via_action
            && matches!(dialog, Some(UiKind::Confirm | UiKind::Message));
        let measured = if via_action {
            action == "OK" && (modal || !in_handler)
        } else {
            handler_end || (test_close && !modal && !in_handler)
        } && (other_handlers == 0 || closes_in_dialog);
        if !measured && seen.iter().any(served) {
            return unsupported(
                "closing a page whose part was filled before its first read, other than by OK, a handler end or Close() on a page that is not modal, outside any handler function but a page handler, or (Close() only) in a Confirm or Message handler (not pinned)",
            );
        }
        for child in seen.iter().rev().filter(|_| measured) {
            let refusal = self.filled_part_close_refusal(child)?;
            if let Some(why) = refusal {
                if served(child) {
                    return unsupported(why);
                }
                continue;
            }
            assume(Assumption::PartOpenRowsBeforeFirst);
            self.populate_current(child)?;
            // A close that is vetoed and tried again is not measured: one close read per part.
            let mut c = child.borrow_mut();
            c.filled_part_reread |= c.filled_part_read;
            c.filled_on_first_row = false;
        }
        Ok(())
    }

    /// Why the cursor row of `child` is not read at the close, or None where that read is the measured one.
    fn filled_part_close_refusal(&mut self, child: &St) -> Result<Option<&'static str>, Signal> {
        let (changed, reread, on_row, on_first) = {
            let c = child.borrow();
            let first = c
                .window
                .first()
                .is_some_and(|w| Self::same_key(&w.key, &c.filled_cursor_key));
            (
                c.dirty || c.draft || c.stale,
                c.filled_part_reread,
                c.cursor == Cursor::Row,
                first,
            )
        };
        Ok(if reread {
            Some("closing a page whose filled part was read again or closed before (not pinned)")
        } else if changed {
            Some("closing a page with a changed row in a part that was filled before its first read (not pinned)")
        } else if !on_row || on_first {
            Some("closing a page whose filled part has its cursor on the first row or off a row (not pinned)")
        } else if !Self::same_key(&self.row_key(&self.page_rec(child))?, &child.borrow().filled_cursor_key) {
            Some("closing a page whose filled part has its Rec moved off the cursor row by AL (not pinned)")
        } else {
            None
        })
    }

    /// The part `recv` names, where it was served as filled and `method` is a test's move of its cursor. A `CurrPage` call
    /// from the part's own code arrives on the same receiver and moves nothing.
    pub(super) fn filled_part_moved(recv: Option<&Value>, method: al_builtins::page_op::PageOp) -> Option<St> {
        use al_builtins::page_op::PageMethod as M;
        let moves = matches!(
            method.method(),
            M::First
                | M::Next
                | M::Previous
                | M::Last
                | M::New
                | M::GoToKey
                | M::GoToRecord
                | M::FindFirstField
                | M::FindNextField
                | M::FindPreviousField
        );
        if !moves || method.recv() == al_builtins::page_op::PageRecv::Page {
            return None;
        }
        match recv {
            Some(Value::TestPage(h)) => Some(st_of(h).clone()).filter(|st| {
                let s = st.borrow();
                s.filled_part_read || s.filled_on_first_row
            }),
            _ => None,
        }
    }

    /// The held row Rec stands on after a test's move of a served part is the client's cursor row. A Rec that shows no held
    /// row, as where a trigger wrote a key field, notes none, so the close refuses.
    pub(super) fn note_filled_part_cursor(&mut self, st: &St) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        let key = self.row_key(&rec)?;
        let held = {
            let fields = rec.borrow().fields.to_vec();
            // Identity, not AL equality: a Blob compares with nothing, and what is asked is whether the field is as it was.
            st.borrow().window.iter().any(|w| {
                Self::same_key(&w.key, &key)
                    && w.shown.len() == fields.len()
                    && w.shown.iter().zip(&fields).all(|(a, b)| a.identical(b))
            })
        };
        st.borrow_mut().filled_cursor_key = if held { key } else { Vec::new() };
        Ok(())
    }

    /// No cell closes a page whose handler raised, with a part served as filled, as the runner closes it.
    pub(super) fn refuse_filled_part_after_handler_error(&self, st: &St) -> Result<(), Signal> {
        let s = st.borrow();
        let mut parts = s.parts.iter().chain(s.hidden_parts.iter());
        if parts.any(|(_, c)| c.borrow().filled_part_read || c.borrow().filled_part_reread) {
            return unsupported(
                "the close after a page handler error of a page whose part was filled before its first read (not pinned)",
            );
        }
        Ok(())
    }
}
