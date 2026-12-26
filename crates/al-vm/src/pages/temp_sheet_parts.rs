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

impl Session {
    /// `st` is a Worksheet with InsertAllowed = false over a temporary table that the test opened with OpenEdit or OpenView, one
    /// of its parts runs code (only such a part shows when it reads), each part has a measured link (`sheet_link_measured`),
    /// and the test moved no part. The one shape every site of this module asks for. The page's own triggers, and those of an
    /// extension of it, change nothing here (corpus PR 2919 "XA HXS Tests" `RowOwn_*`, `CurrOwn_*`, `RowExt_*`, `CurrExt_*`,
    /// `Both_*`, `Find_*` and `FindNext_*` beside `RowNone_*`).
    fn temp_sheet(&mut self, st: &St) -> Result<bool, Signal> {
        if !self.has_source(st)
            || !Self::opened_by_test_for_edit_or_view(&st.borrow())
            || !matches!(self.stay_host(st)?, Some(StayHost::WorksheetNoInsert))
            || !self.page_rec(st).borrow().temporary
        {
            return Ok(false);
        }
        let parts = self.kept_parts(st);
        Ok(parts.iter().any(|(_, c)| self.part_runs_code(c))
            && parts.iter().all(|(i, _)| self.sheet_link_measured(st, *i))
            && self.parts_moved(st)? == PartMoves::None)
    }

    /// The link of part control `i` of `st` is one the cells have: at least one `field(F)`, beside it any `const(..)` and
    /// `filter(..)` (`Const_*`, `Term_*`), with or without a Provider (`Prov_*`), in the content area or the
    /// FactBox area (`CardC_*`, `ListC_*`). A FlowFilter in `F` is not one: BC reads such a part at a stay too (`Flow_*`).
    fn sheet_link_measured(&self, st: &St, i: usize) -> bool {
        let engine = self.engine();
        let page = page_of(&engine, st);
        let Some(link) = page.controls[i].part_link.as_ref() else {
            return false;
        };
        let source = match link.provider {
            None => Some(st.clone()),
            Some(p) => Self::open_parts_with_hidden(st)
                .into_iter()
                .find(|(c, _)| *c == p)
                .map(|(_, c)| c),
        };
        let Some(source) = source.filter(|s| self.has_source(s)) else {
            return false;
        };
        let facts = &engine.field_facts[self.page_rec(&source).borrow().table as usize];
        link.entries.iter().any(|e| e.host_field().is_some())
            && link.entries.iter().all(|e| match e {
                ir::LinkEntry::Field(_, f) => facts[*f].class == ir::FieldClass::Normal,
                ir::LinkEntry::Filter(..) => true,
                ir::LinkEntry::FieldFilter(..) => false,
            })
    }

    /// Every part of `st` stands in the FactBox area: a part of the content area runs its triggers another number of times while
    /// the page fills (`CardC_*`, `ListC_*` steps `open` and `fill`).
    fn only_factboxes(&self, st: &St) -> bool {
        let engine = self.engine();
        let page = page_of(&engine, st);
        self.kept_parts(st).iter().all(|(i, _)| page.controls[*i].factbox)
    }

    /// The page `st` opens over an empty table with no row and no new line: each part runs OnAfterGetCurrRecord once on the
    /// blank record (corpus PR 2870 `TestFilter_SetFilter_PartOpen*` `open` `P:0;`, corpus PR 2669 `Cc_*` `open` `C:;`). A part
    /// that runs code on a new row is not measured.
    pub(super) fn sheet_opens_without_row(&mut self, st: &St) -> Result<bool, Signal> {
        if !self.temp_sheet(st)?
            || !self.only_factboxes(st)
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
        if !update_false || !self.temp_sheet(st)? || !self.only_factboxes(st) || !self.on_first_row_of_view(&rec)? {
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
        if !self.temp_sheet(st)? || before.change != RowChange::Unchanged || self.stay_unmeasured(st, before, &[], true)
        {
            return Ok(false);
        }
        // A page that finds its own rows goes to the first row of its view at a filter (corpus PR 2919 `Find_StayEmpty`): only
        // there does it stay.
        let rec = self.page_rec(st);
        if self.finds_own_rows(st) && !self.on_first_row_of_view(&rec)? {
            return Ok(false);
        }
        assume(Assumption::FilterStayParts);
        Ok(true)
    }

    /// A GoToKey of the test takes the page `st` from the row it shows (`stood_on`) to the row `want` of its view. BC walks from
    /// the first row of the view: each part reads at every row passed and at the row found, except at the row the page showed
    /// before when that is the first one (corpus PR 2870 `TestFilter_SetFilter_PartOpen*` `open` `P:2;P:3;`, corpus PR 2919
    /// `*_Go3`, `*_Go3Go5`, `*_Go3Go3`, `*_Go3Go1`). A GoToKey to the first row while the page shows it passes no row: it keeps
    /// the answer of every other page.
    pub(super) fn sheet_walk_measured(&mut self, st: &St, stood_on: &[Value], want: &[Value]) -> Result<bool, Signal> {
        let on_row = {
            let s = st.borrow();
            s.cursor == Cursor::Row && !s.draft && !s.format_procedure_goto
        };
        if !on_row || !self.temp_sheet(st)? {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        let target = Rc::new(RefCell::new(rec.borrow().clone()));
        for (&f, v) in self.table(&rec)?.keys[0].iter().zip(want) {
            target.borrow_mut().fields[f] = v.clone();
        }
        if self.row_left_view(&target)? || (Self::same_key(stood_on, want) && self.on_first_row_of_view(&target)?) {
            return Ok(false);
        }
        assume(Assumption::FilterStayParts);
        Ok(true)
    }
}
