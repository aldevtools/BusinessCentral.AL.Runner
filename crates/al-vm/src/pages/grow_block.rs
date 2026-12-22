//! The loads that grow the one block of rows the client holds (`state/row_block.rs`): a move onto the last row held reads
//! that row again and up to a load of rows after it, `Last` reads on to the end of the view in one load, and a move onto
//! any other row held loads nothing. Entry points: `grows_one_block` (the shape the moves of a list are measured on),
//! `grow_block_at`, `grow_block_to_view_end`, and `load_after_last_held` (the reads, also of a GoToKey scan).

use super::pinned_shape::PinnedCode;
use super::*;
use al_builtins::assumptions::{Assumption, assume};

impl Session {
    /// Whether Next, Previous and Last on this page are measured to move in one growing block (assumption
    /// `list-moves-grow-one-block`, corpus PR 2470). Every fact is one the cells have, and all of them are required:
    /// - the page: PageType List or ListPart; no property but its source table; its only code the page triggers
    ///   OnAfterGetRecord and OnAfterGetCurrRecord; a repeater of fields of Rec; no part, no action, no page extension, no
    ///   subscriber; not a tree; on its own, not a part of a host; a stored table without code, in its primary key, ascending,
    ///   no filter, no marks;
    /// - how it opened: `TestPage.OpenEdit`, so it shows the blank line;
    /// - where it stands: on a stored row with nothing typed, the block read from the first row of the view on, a load of
    ///   rows or more held (a shorter view ends inside its first load and no move loads: pinned, see `move_in_client_rows`).
    pub(super) fn grows_one_block(&mut self, st: &St) -> Result<bool, Signal> {
        const CODE: PinnedCode = PinnedCode {
            triggers: &["onaftergetrecord", "onaftergetcurrrecord"],
            control_triggers: &[],
            properties: &[],
            action_props: None,
            part_props: None,
            table_triggers: &[],
            action_groups: false,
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
        let stands = {
            let s = st.borrow();
            s.cursor == Cursor::Row
                && !s.draft
                && !s.dirty
                && !s.stale
                && s.window.from_start
                && s.window.holds_a_load()
        };
        let list_or_list_part = match &self.engine.object_facts[st.borrow().object as usize].page_type {
            Some(al_ir::PageType::List) => true,
            Some(al_ir::PageType::Other(t)) => t == "listpart",
            _ => false,
        };
        Ok(opened
            && stands
            && list_or_list_part
            && self.tree_indentation(st).is_none()
            && st.borrow().host.is_none()
            && !self.page_rec(st).borrow().temporary
            && self.rec_view_is(st, 0)
            && self.page_code_is(st, &CODE)?)
    }

    /// The first load of a view of exactly one load showed its end: no later move loads (corpus PR 2470, cells `LT_OW_20`,
    /// `PT_OW_20`: Next onto row 20 of 20 reads the row only). Marks the end when the block is that load and the view has no
    /// row more; answers whether the end is known.
    fn block_end_known(&mut self, st: &St) -> Result<bool, Signal> {
        if st.borrow().window.holds_one_load() && !st.borrow().window.eof {
            let held = st.borrow().window.len();
            if usize::try_from(self.view_row_count(st)?) == Ok(held) {
                st.borrow_mut().window.mark_end_known();
            }
        }
        Ok(st.borrow().window.eof)
    }

    /// Next onto row `idx` of the block of a page `grows_one_block` holds for: on the last row held, with the end of the view
    /// not known, the client loads on from it (corpus PR 2470, cells `LT_OW_21` to `_200`: `[20]r+0..+20`, at 40 rows
    /// `[40]r+0` alone, which shows the end).
    pub(super) fn grow_block_at(&mut self, st: &St, idx: usize) -> Result<(), Signal> {
        if idx + 1 == st.borrow().window.len() && !self.block_end_known(st)? {
            assume(Assumption::ListMovesGrowOneBlock);
            self.load_after_last_held(st, LoadRows::ALoad)?;
        }
        Ok(())
    }

    /// `Last` on a page `grows_one_block` holds for: with the end of the view not known the client reads the last row held
    /// again and every row after it in one load (corpus PR 2470, cells `LT_LA_21` to `_200`: `r20..200;c0;r200;r200;c200`);
    /// with the end known it loads nothing and reads the last row as any held row (`LT_LA_20`: `c0;r20;r20;c20`).
    pub(super) fn grow_block_to_view_end(&mut self, st: &St) -> Result<(), Signal> {
        assume(Assumption::ListMovesGrowOneBlock);
        if !self.block_end_known(st)? {
            self.load_after_last_held(st, LoadRows::ToEnd)?;
        }
        Ok(())
    }

    /// One load that starts again at the last row the client holds: that row is read, then the rows after it, one call each,
    /// as far as `rows` says. Fewer new rows than a load reads show the end of the view; a full load leaves it open. Pinned for
    /// a GoToKey scan by testpage/ListRowsWindow.al:GoToKeyLastThenRow2_Both41Rows, _Both60Rows (the probe read `G60` at the end
    /// of a full load) and _Both61Rows, and by corpus:"W1 Nav Tests"/GoToKey_List_FiftyRows_RowsReadByAFarJump.
    pub(super) fn load_after_last_held(&mut self, st: &St, rows: LoadRows) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        let Some(last) = st.borrow().window.last().map(|w| w.stored.clone()) else {
            return Ok(());
        };
        rec.borrow_mut().fields = last.into();
        self.populate_current(st)?;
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
        if rows.shows_the_end(new_rows) {
            st.borrow_mut().window.mark_end_known();
        }
        Ok(())
    }
}
