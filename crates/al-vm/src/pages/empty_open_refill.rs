//! A temporary Worksheet that was empty at the open and that a control's OnValidate filled, with or without
//! `CurrPage.Update` (al-runner issues 12186, 12355): the page shows the row Rec is on. Entry point: `reread_refill_of_page_empty_at_open`.

use super::state::client_arrival::Step;
use super::*;

impl Session {
    /// The client reads from Rec's row to the end of the window, that row again when it moved, the rows before it, then the row
    /// twice and runs OnAfterGetCurrRecord, without that trigger it ends before the two reads
    /// (corpus-pr2947:"PGWR Empty BOTH Tests" E_Fld_Edit_BOTH_N2_First_UpdF `R101;R102;R101;R101;C101;`,
    /// E_Fld_Edit_BOTH_N3_Get102_UpdF; corpus-pr2947:"PGWR Empty AGR Tests" E_Fld_Edit_AGR_N2_Last_UpdF `R102;R101;`;
    /// the same for OpenView, `Update(true)` and one row).
    /// Pinned with no filter on Rec, in its primary key, on a page `plain_refill_page` accepts, by the first call after the open. The later moves
    /// of a view longer than a window are not built. Returns whether it
    /// handled the refresh.
    pub(super) fn reread_refill_of_page_empty_at_open(&mut self, st: &St) -> Result<bool, Signal> {
        {
            let s = st.borrow();
            if !s.client_arrival.opened_without_rows
                || !s.opened_by_test
                || s.client_arrival.step != Step::SetFromOpen
                || s.cursor != Cursor::None
                || s.draft
                || !s.window.is_empty()
            {
                return Ok(false);
            }
        }
        // A tree shows its first level-0 row, not Rec's (issue 12411's page D); not built.
        if !self.plain_refill_page(st)?
            || !self.is_worksheet(st)
            || !self.top_level_refill_list(st)
            || self.has_tree_repeater(st)
        {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        if !rec.borrow().ascending || rec.borrow().adhoc.is_some() {
            return Ok(false);
        }
        let rows = self.view_rows(&rec, load_size() + 1)?;
        let table = self.table(&rec)?;
        let now = self.row_key(&rec)?;
        let Some(at) = rows.iter().position(|r| Self::same_key(&table.primary_key(r), &now)) else {
            return Ok(false);
        };
        // Measured up to a load with Rec on the first, a middle and the last row, with and without the trigger
        // (corpus-pr2971:"PGWR Action Reads Tests" W_ZoneFillMidCur_Edit_H0_S1_None_N20, W_ZoneFillLast_Edit_H0_S1_None_N19).
        // Past a load the walk after the open reads rows again that the runner does not
        // (corpus-pr2971:"PGWR Action Reads Tests" W_ZoneFill_Edit_H0_S1_None_N21).
        if exceeds_a_load(rows.len()) || !self.builds_moves_after_refill(st, rows.len()) {
            return Ok(false);
        }
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::TempWorksheetRefillReadOrder);
        self.read_rows_after_empty_open(st, &rows, at)?;
        let temporary = rec.borrow().temporary;
        let mut s = st.borrow_mut();
        s.client_arrival.step = Step::Other;
        s.client_arrival.refilled_stored = !temporary;
        Ok(true)
    }

    /// Whether the runner makes BC's reads in the moves and the close after the refill. A temporary table: the shape measured
    /// first, no filter and the primary key. A stored table: a page without row triggers, or one with both in the primary key
    /// and fewer rows than a load. Measured on BC and not built: a third read per move by another key, the read at the close
    /// of a page with OnAfterGetRecord only, `Last` on the last row of a full load or with OnAfterGetCurrRecord only.
    fn builds_moves_after_refill(&mut self, st: &St, rows: usize) -> bool {
        let rec = self.page_rec(st);
        if rec.borrow().temporary {
            return self.temp_refill_source(st);
        }
        let get = self.declares(st, "onaftergetrecord");
        let current = self.declares(st, "onaftergetcurrrecord");
        (!get && !current) || (get && current && rec.borrow().key == 0 && rows < load_size())
    }

    /// The page shows no row while its view has rows, or a header field refills the stored rows once more
    /// (`ClientArrival::refilled_stored`): BC keeps the client on its row and reads the whole view, which is not built.
    pub(super) fn refuse_row_after_update<T>(&self) -> Result<T, Signal> {
        unsupported(
            "CurrPage.Update on a page that shows no row (empty view or new line) while its view has rows (which row it shows then is not pinned)",
        )
    }
}
