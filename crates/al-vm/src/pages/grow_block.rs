//! The loads that grow the one block of rows the client holds (`state/row_block.rs`): a move onto the last row held reads
//! that row again and up to a load of rows after it, `Last` reads on to the end of the view in one load, `New()` reads one
//! load when only one is held. Whether the end of the view is known is the block's own flag, set by the open and by a load.
//! Entry points: `grows_one_block` (the shape measured), `note_end_at_full_open`, `assume_end_kept`, `grow_block_last`, `grow_block_at_new`,
//! and `load_after_last_held` (the reads, also of a GoToKey scan).

use super::pinned_shape::PinnedCode;
use super::*;
use al_builtins::assumptions::{Assumption, assume};

impl Session {
    /// Whether Next, Previous, Last and New on this page are measured to move in one growing block (assumption
    /// `list-moves-grow-one-block`, corpus PR 2470): a page of that shape (`page_grows_one_block`) standing on a stored row
    /// with nothing typed, the block read from the first row of the view on, a load of rows or more held (a shorter view
    /// keeps the earlier moves).
    pub(super) fn grows_one_block(&mut self, st: &St) -> Result<bool, Signal> {
        let stands = {
            let s = st.borrow();
            s.cursor == Cursor::Row
                && !s.draft
                && !s.dirty
                && !s.stale
                && s.window.from_start
                && s.window.holds_a_load()
        };
        Ok(stands && self.page_grows_one_block(st)?)
    }

    /// The part of `grows_one_block` that no move changes. Every fact is one the cells have, and all of them are required:
    /// - the page: PageType List or ListPart; no property but its source table; its only code the page triggers
    ///   OnAfterGetRecord and OnAfterGetCurrRecord, with or without OnNewRecord; a repeater of fields of Rec; no part, no
    ///   action, no page extension, no subscriber; not a tree; on its own, not a part of a host; a stored table without
    ///   code, in its primary key, ascending, no filter, no marks;
    /// - how it opened: `TestPage.OpenEdit`, so it shows the blank line;
    /// - the version: one that stays after a move onto a gone row (`stays_after_gone_move`). The block's moves onto gone
    ///   rows are measured there only, so every other version keeps the earlier moves for the whole list.
    fn page_grows_one_block(&mut self, st: &St) -> Result<bool, Signal> {
        const CODE: PinnedCode = PinnedCode {
            triggers: &["onaftergetrecord", "onaftergetcurrrecord"],
            control_triggers: &[],
            properties: &[],
            action_props: None,
            part_props: None,
            table_triggers: &[],
            action_groups: false,
        };
        const WITH_NEW_RECORD: PinnedCode = PinnedCode {
            triggers: &["onaftergetrecord", "onaftergetcurrrecord", "onnewrecord"],
            ..CODE
        };
        let opened = {
            let s = st.borrow();
            s.opened_by_test
                && s.mode == PageMode::Edit
                && !s.modal
                && !s.lookup
                && s.modal_run == ModalRun::Other
                && s.editable_preset.is_none()
                && s.new_line
        };
        let list_or_list_part = match &self.engine.object_facts[st.borrow().object as usize].page_type {
            Some(al_ir::PageType::List) => true,
            Some(al_ir::PageType::Other(t)) => t == "listpart",
            _ => false,
        };
        Ok(opened
            && self.stays_after_gone_move()
            && list_or_list_part
            && self.tree_indentation(st).is_none()
            && st.borrow().host.is_none()
            && !self.page_rec(st).borrow().temporary
            && self.rec_view_is(st, 0)
            && (self.page_code_is(st, &CODE)? || self.page_code_is(st, &WITH_NEW_RECORD)?))
    }

    /// The open has read a full load, which ends on the row `last`: whether a row follows it is settled now, not from the
    /// rows that exist later (corpus PR 3115, "LT ORX Tests": `Opened20_FilterRemoved_InsertAfterView`,
    /// `Opened20_FilterRemoved_InsertAtTableEnd`, `Opened21_FilterRemoved_NoInsert_NoDownLoad`). On a page of the shape the
    /// block knows its end by it (corpus PR 2470: a view of 20 rows never loads again, one of 21 does even after a row
    /// was deleted). Reads that row without a trigger and leaves Rec as it was.
    pub(super) fn note_end_at_full_open(&mut self, st: &St, last: &[Value]) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        let grows = self.page_grows_one_block(st)?;
        let followed = if grows {
            let held = rec.borrow().fields.clone();
            let more = self.nav_next(st, 1);
            rec.borrow_mut().fields = held;
            more?
        } else {
            let probe = Rc::new(RefCell::new(rec.borrow().working_copy()));
            probe.borrow_mut().fields = last.to_vec().into();
            self.rows_from(&probe, 1, 2)?.len() == 2
        };
        let window = &mut st.borrow_mut().window;
        if grows && !followed {
            window.mark_end_known();
        }
        window.note_later_load(followed);
        Ok(())
    }

    /// `Next` on the last row of a block whose end is known answers from the block. Where the table holds a row after that one
    /// by now, only the measured rule of the block gives that answer (corpus PR 2470: a view of 20 rows at the open never
    /// loads again), so the run is flagged then. No trigger runs and Rec is left as it was.
    pub(super) fn assume_end_kept(&mut self, st: &St) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        let Some(last) = st.borrow().window.last().map(|w| w.stored.clone()) else {
            return Ok(());
        };
        let held = rec.borrow().fields.clone();
        rec.borrow_mut().fields = last.into();
        let more = self.nav_next(st, 1);
        rec.borrow_mut().fields = held;
        if more? {
            assume(Assumption::ListMovesGrowOneBlock);
        }
        Ok(())
    }

    /// The last row of the view as the table holds it now; no trigger runs and Rec is left as it was.
    pub(in crate::pages) fn last_row_of_view(&mut self, st: &St) -> Result<Option<Vec<Value>>, Signal> {
        let rec = self.page_rec(st);
        let held = rec.borrow().fields.clone();
        let found = self.nav_find(st, "+");
        let last = rec.borrow().fields.to_vec();
        rec.borrow_mut().fields = held;
        Ok(found?.then_some(last))
    }

    /// `Last` on a page `grows_one_block` holds for (corpus PR 2470): with the end of the view not known the client reads
    /// the last row held again and every row after it in one load; then it visits the blank line, where OnNewRecord sees the
    /// last row of the view as xRec, and reads the last row held that the table still has, with the row it left as the xRec
    /// of OnAfterGetCurrRecord. Right after another `Last` (`by_last`) the blank line is visited once more, measured on a
    /// page without OnNewRecord only.
    pub(super) fn grow_block_last(&mut self, st: &St, by_last: bool) -> Result<(), Signal> {
        assume(Assumption::ListMovesGrowOneBlock);
        let left = self.xrec_before_move(st);
        // The gone rows the move dropped from the end of the block, and whether it read any row before the blank line.
        let (mut gone, mut read) = (Vec::new(), false);
        if !st.borrow().window.eof {
            match self.cursor_before_one_gone_last(st)? {
                Some(at) => {
                    let last = st.borrow().window.len() - 1;
                    for idx in at + 1..last {
                        self.hold_row(st, idx)?;
                        self.populate_current(st)?;
                    }
                    read = self.load_past_last_held(st, LoadRows::ToEnd)? > 0 || at + 1 < last;
                    gone.push(st.borrow().window[last].stored.clone());
                    st.borrow_mut().window.drop_gone(last);
                }
                None => read = self.load_after_last_held(st, LoadRows::ToEnd)? > 0,
            }
        }
        while st.borrow().window.len() > 1 {
            let last = st.borrow().window.len() - 1;
            if self.held_row_alive(st, last)? {
                break;
            }
            gone.push(st.borrow().window[last].stored.clone());
            st.borrow_mut().window.pop();
        }
        if self.declares(st, "onnewrecord") {
            if let Some(last) = self.last_row_of_view(st)? {
                self.set_xrec_fields(st, last);
            }
        } else if by_last {
            self.land_on_new_line(st)?;
        }
        self.land_on_new_line(st)?;
        {
            let mut s = st.borrow_mut();
            s.draft = false;
            s.cursor = Cursor::Row;
            // The reads after the blank line start over: OnAfterGetRecord sees a blank row as xRec.
            s.agr_xrec = None;
        }
        self.set_xrec(st);
        // With no row read on the way, OnAfterGetCurrRecord sees the one gone row as xRec, not the row left.
        let before = match (read, gone.as_slice()) {
            (false, [row]) => Some(row.clone()),
            _ => left,
        };
        let target = st.borrow().window.len() - 1;
        self.read_client_row_from(st, target, false, before)?;
        st.borrow_mut().window.by_last = true;
        Ok(())
    }

    /// Where the cursor row stands when exactly the last row held is gone and every row between the two is there: the
    /// shape whose `Last` is measured (assumption `list-moves-grow-one-block`).
    fn cursor_before_one_gone_last(&mut self, st: &St) -> Result<Option<usize>, Signal> {
        let len = st.borrow().window.len();
        if len < 2 || self.held_row_alive(st, len - 1)? {
            return Ok(None);
        }
        let rec = self.page_rec(st);
        let key = self.row_key(&rec)?;
        let Some(at) = st.borrow().window.iter().position(|w| Self::same_key(&w.key, &key)) else {
            return Ok(None);
        };
        if at + 1 >= len {
            return Ok(None);
        }
        for idx in at..len - 1 {
            if !self.held_row_alive(st, idx)? {
                return Ok(None);
            }
        }
        Ok(Some(at))
    }

    /// `New()` on a page `grows_one_block` holds for (corpus PR 2470): with exactly one load held and the end of the view
    /// not known the client reads one load on, never further. Answers the row OnNewRecord sees as xRec, the last of the
    /// view, on a page that declares it.
    pub(super) fn grow_block_at_new(&mut self, st: &St) -> Result<Option<Vec<Value>>, Signal> {
        assume(Assumption::ListMovesGrowOneBlock);
        if st.borrow().window.one_load_from_start() {
            self.load_after_last_held(st, LoadRows::ALoad)?;
        }
        if self.declares(st, "onnewrecord") {
            return self.last_row_of_view(st);
        }
        Ok(None)
    }

    /// One load that starts again at the last row the client holds: that row is read, then the rows after it, one call each,
    /// as far as `rows` says. Fewer new rows than a load reads show the end of the view; a full load leaves it open. Pinned for
    /// a GoToKey scan by testpage/ListRowsWindow.al:GoToKeyLastThenRow2_Both41Rows, _Both60Rows (the probe read `G60` at the end
    /// of a full load) and _Both61Rows, and by corpus:"W1 Nav Tests"/GoToKey_List_FiftyRows_RowsReadByAFarJump.
    ///
    /// Answers how many rows were new.
    pub(super) fn load_after_last_held(&mut self, st: &St, rows: LoadRows) -> Result<usize, Signal> {
        let Some(last) = st.borrow().window.last().map(|w| w.stored.clone()) else {
            return Ok(0);
        };
        self.page_rec(st).borrow_mut().fields = last.into();
        self.populate_current(st)?;
        self.load_past_last_held(st, rows)
    }

    /// The rows of `load_after_last_held` without the read of the last row held, for one the table no longer has.
    pub(super) fn load_past_last_held(&mut self, st: &St, rows: LoadRows) -> Result<usize, Signal> {
        let rec = self.page_rec(st);
        let Some(last) = st.borrow().window.last().map(|w| w.stored.clone()) else {
            return Ok(0);
        };
        rec.borrow_mut().fields = last.into();
        let mut new_rows = 0;
        while rows.reads_on(new_rows) && self.nav_next(st, 1)? {
            let key = self.row_key(&rec)?;
            let stored = rec.borrow().fields.to_vec();
            self.populate_current(st)?;
            let shown = rec.borrow().fields.to_vec();
            st.borrow_mut()
                .window
                .push(crate::pages::WindowRow { key, stored, shown });
            new_rows += 1;
        }
        let shown_end = rows.shows_the_end(new_rows);
        let window = &mut st.borrow_mut().window;
        // BC: 60 rows, GoToKey 40, then 1 and a filter reads no load down (the load from row 40 was a full one).
        window.note_later_load(!shown_end);
        if shown_end {
            window.mark_end_known();
        }
        Ok(new_rows)
    }
}
