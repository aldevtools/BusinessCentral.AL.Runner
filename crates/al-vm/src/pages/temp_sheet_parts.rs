//! The FactBoxes of a Worksheet over a temporary table that the test opened with OpenEdit or OpenView, and when they read the
//! row of the page: each time the row the page shows changes, and at no other time. One owner of that page shape
//! (`temp_sheet`), asked by each site that decides whether such a FactBox reads; every other page keeps the general rules.
//! Entry points: `sheet_opens_without_row` (`list_factbox_new_line.rs`),
//! `sheet_filled_by_action` (`actions.rs` `show_row_page_code_positioned`), `sheet_stay_measured` (`filter_stayed` and `first_last_stayed`, `first_last_stays.rs`),
//! `sheet_walk_measured` (`walk_parts.rs`).
//! Assumption `filter-stay-parts`.

use super::first_last_stays::{PartMoves, RowChange, StayBefore, StayHost};
use super::*;
use al_builtins::assumptions::{Assumption, assume};

/// A temporary Worksheet whose FactBoxes the corpus measures, by whether it can show a new line.
#[derive(Clone, Copy, PartialEq)]
pub(super) enum TempSheet {
    /// InsertAllowed = false.
    NoInsert,
    /// InsertAllowed not set.
    NewLine,
}

impl Session {
    /// `st` is a Worksheet over a temporary table that the test opened with OpenEdit or OpenView, no code runs when it reads a row
    /// (`host_code_reads_rows`), each part is linked by a field of it, and a part runs code: only such a part shows when it
    /// reads.
    pub(super) fn temp_sheet(&self, st: &St) -> Result<Option<TempSheet>, Signal> {
        if !self.has_source(st) || !Self::opened_by_test_for_edit_or_view(&st.borrow()) {
            return Ok(None);
        }
        let sheet = match self.stay_host(st)? {
            Some(StayHost::WorksheetNoInsert) => TempSheet::NoInsert,
            Some(StayHost::Worksheet) => TempSheet::NewLine,
            _ => return Ok(None),
        };
        if !self.page_rec(st).borrow().temporary || self.host_code_reads_rows(st) {
            return Ok(None);
        }
        let engine = self.engine();
        let page = page_of(&engine, st);
        let parts = self.kept_parts(st);
        let linked = |i: usize| {
            let link = page.controls[i].part_link.as_ref();
            link.is_some_and(|l| l.entries.iter().any(|e| e.host_field().is_some()))
        };
        let shape = parts.iter().all(|(i, _)| linked(*i)) && parts.iter().any(|(_, c)| self.part_runs_code(c));
        Ok(shape.then_some(sheet))
    }

    /// The page `st` opens over an empty table with no row and no new line: each part runs OnAfterGetCurrRecord once on the
    /// blank record (corpus PR 2870 `TestFilter_SetFilter_PartOpen*` `open` `P:0;`, corpus PR 2669 `Cc_*` `open` `C:;`). A part
    /// that runs code on a new row is not measured.
    pub(super) fn sheet_opens_without_row(&mut self, st: &St) -> Result<bool, Signal> {
        if self.temp_sheet(st)? != Some(TempSheet::NoInsert)
            || st.borrow().cursor != Cursor::None
            || self.view_row_count(st)? != 0
            || self.kept_parts(st).iter().any(|(_, c)| self.runs_new_record_code(c))
        {
            return Ok(false);
        }
        assume(Assumption::FilterStayParts);
        Ok(true)
    }

    /// An action of the page `st`, which showed no row, left Rec on the first row of the rows it stored and called
    /// CurrPage.Update(false): each part reads as the page shows that row, and once more in the refresh that follows (corpus PR 2870
    /// `TestFilter_SetFilter_PartOpen*` `open` `P:1;P:1;`, corpus PR 2669 `Cc_*_S1_*` `open` `C:R1;C:R1;`). Another row in Rec or no
    /// Update is not measured.
    pub(super) fn sheet_filled_by_action(&mut self, st: &St) -> Result<bool, Signal> {
        let update_false = {
            let s = st.borrow();
            s.refresh.asked() && s.refresh.update_false()
        };
        let rec = self.page_rec(st);
        if !update_false || self.temp_sheet(st)? != Some(TempSheet::NoInsert) || !self.on_first_row_of_view(&rec)? {
            return Ok(false);
        }
        assume(Assumption::FilterStayParts);
        Ok(true)
    }

    /// The page `st` with InsertAllowed = false stays on its unchanged row, and the test moved no part: BC runs no trigger of a
    /// part (corpus PR 2669 "WGP Tests" `*_S1_*` `set` and `first`: OnAfterGetCurrRecord, OnFindRecord, OnAfterGetRecord and a
    /// page background task; corpus PR 2870 `TestFilter_SetFilter_PartOpen*`, `TestFilter_SetFilter_All*` and corpus PR 2822
    /// `PartExt_*`: a part that another app extends). Another part reads its rows as main did.
    pub(super) fn sheet_stay_measured(&mut self, st: &St, before: &StayBefore) -> Result<bool, Signal> {
        if self.temp_sheet(st)? != Some(TempSheet::NoInsert)
            || before.change != RowChange::Unchanged
            || self.stay_unmeasured(st, before, &[], true)
            || self.parts_moved(st)? != PartMoves::None
        {
            return Ok(false);
        }
        assume(Assumption::FilterStayParts);
        Ok(true)
    }

    /// A GoToKey of the test walks the page `st` from the first row of its view, which the page shows (`stood_on`), to the
    /// later row `want`: each part reads at every row the walk passes and at the row it finds, not at the first one again
    /// (corpus PR 2870 `TestFilter_SetFilter_PartOpen*` and `TestFilter_SetFilter_All*` `open` `P:2;P:3;`). The page's record
    /// stands on the first row here. A walk from another row or one that finds no row is not measured.
    pub(super) fn sheet_walk_measured(&mut self, st: &St, stood_on: &[Value], want: &[Value]) -> Result<bool, Signal> {
        if self.temp_sheet(st)? != Some(TempSheet::NoInsert) || st.borrow().format_procedure_goto {
            return Ok(false);
        }
        let on_row = {
            let s = st.borrow();
            s.cursor == Cursor::Row && !s.draft
        };
        let rec = self.page_rec(st);
        if !on_row || !Self::same_key(&self.row_key(&rec)?, stood_on) || self.parts_moved(st)? != PartMoves::None {
            return Ok(false);
        }
        let target = Rc::new(RefCell::new(rec.borrow().clone()));
        for (&f, v) in self.table(&rec)?.keys[0].iter().zip(want) {
            target.borrow_mut().fields[f] = v.clone();
        }
        if self.row_left_view(&target)? {
            return Ok(false);
        }
        assume(Assumption::FilterStayParts);
        Ok(true)
    }

    /// Code runs when page `st` itself reads a row: OnAfterGetRecord or OnAfterGetCurrRecord of the page or of an extension of it,
    /// or a subscriber of one of their events. No host of the measured cells has any.
    fn host_code_reads_rows(&self, st: &St) -> bool {
        const ROW_TRIGGERS: [&str; 2] = ["onaftergetrecord", "onaftergetcurrrecord"];
        let engine = self.engine();
        let object = st.borrow().object as usize;
        ROW_TRIGGERS.iter().any(|name| {
            self.declares(st, name)
                || page_of(&engine, st).ext_triggers.iter().any(|(n, ..)| n == name)
                || engine.events.is_subscribed(object, &format!("{name}event"))
        })
    }
}
