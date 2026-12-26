//! The FactBoxes of a Worksheet over a temporary table that the test opened with OpenEdit or OpenView, and when they read the
//! row of the page: each time the row the page shows changes, and at no other time. One owner of that page shape
//! (`temp_sheet`), asked by each site that decides whether such a FactBox reads; every other page keeps the general rules.
//! Entry points: `sheet_opens_without_row` (`list_factbox_new_line.rs`),
//! `sheet_filled_by_action` (`actions.rs` `show_row_page_code_positioned`), `sheet_stay_measured` (`filter_stayed` and `first_last_stayed`, `first_last_stays.rs`),
//! `sheet_walk_measured` (`walk_parts.rs`).
//! Assumption `filter-stay-parts`.

use super::first_last_stays::{PartMoves, RowChange, StayBefore, StayHost};
use super::parts::LINK_GROUP;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::FilterExpr;

impl Session {
    /// `st` is a Worksheet with InsertAllowed = false over a temporary table that the test opened with OpenEdit or OpenView, one
    /// of its parts runs code (only such a part shows when it reads), each part has a measured link (`sheet_link_measured`),
    /// and the test moved no part. The one shape every site of this module asks for. The page's own triggers, and those of an
    /// extension of it, change nothing here (corpus PR 2919 "XA HXS Tests" `RowOwn_*`, `CurrOwn_*`, `RowExt_*`, `CurrExt_*`
    /// beside `RowNone_*`; "XA HXT Tests" `Both_*`, `Find_*` and `FindNext_*` beside `Plain_*`).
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
    /// When the table of a part lacks the row of one of the rows stored, BC reads once (`PlainIns_*`): not served.
    pub(super) fn sheet_filled_by_action(&mut self, st: &St) -> Result<bool, Signal> {
        let update_false = {
            let s = st.borrow();
            s.refresh.asked() && s.refresh.update_false()
        };
        let rec = self.page_rec(st);
        if !update_false || !self.temp_sheet(st)? || !self.only_factboxes(st) || !self.on_first_row_of_view(&rec)? {
            return Ok(false);
        }
        if !self.each_row_has_a_part_row(st)? {
            return Ok(false);
        }
        assume(Assumption::FilterStayParts);
        Ok(true)
    }

    /// Each part of `st` has a row under its link for each row of the page's view.
    fn each_row_has_a_part_row(&mut self, st: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        for row in self.view_rows(&rec, usize::MAX)? {
            for (i, _) in self.kept_parts(st) {
                if self.part_row_for(st, i, &row)?.is_none() {
                    return Ok(false);
                }
            }
        }
        Ok(true)
    }

    /// The row part control `i` of `st` shows while the page shows `host_row`: the first row under its link, whose source is
    /// that row or the row the Provider shows for it. None when it has no row. Read on a copy of the part's record.
    fn part_row_for(&mut self, st: &St, i: usize, host_row: &[Value]) -> Result<Option<Vec<Value>>, Signal> {
        let engine = self.engine();
        let page = page_of(&engine, st);
        let Some(link) = page.controls[i].part_link.as_ref() else {
            return Ok(None);
        };
        let source = match link.provider {
            None => host_row.to_vec(),
            Some(p) => match self.part_row_for(st, p, host_row)? {
                Some(row) => row,
                None => return Ok(None),
            },
        };
        let Some((_, child)) = Self::open_parts_with_hidden(st).into_iter().find(|(c, _)| *c == i) else {
            return Ok(None);
        };
        let rec = self.page_rec(&child);
        let table = self.table(&rec)?;
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        probe.borrow_mut().filters.retain(|f| f.group != LINK_GROUP);
        for entry in &link.entries {
            let filter = match entry {
                ir::LinkEntry::Field(pf, hf) => {
                    let value = ops::convert(source[*hf].clone(), &table.fields[*pf].ty)?;
                    Self::link_filter(*pf, FilterExpr::Range(Some(value.clone()), Some(value)))
                }
                ir::LinkEntry::Filter(pf, text) => self.link_term_filter(*pf, text, &table.fields[*pf].ty)?,
                ir::LinkEntry::FieldFilter(..) => return Ok(None),
            };
            probe.borrow_mut().filters.push(filter);
        }
        Ok(self.view_rows(&probe, 1)?.pop())
    }

    /// The page `st` with InsertAllowed = false stays on its unchanged row, and the test moved no part: BC runs no trigger of a
    /// part (corpus PR 2669 "WGP Tests" `*_S1_*` `set` and `first`: OnAfterGetCurrRecord, OnFindRecord, OnAfterGetRecord and a
    /// page background task; corpus PR 2870 `TestFilter_SetFilter_PartOpen*`, `TestFilter_SetFilter_All*` and corpus PR 2822
    /// `PartExt_*`: a part that another app extends). Another part reads its rows as main did. A part that shows no row runs
    /// nothing either, so this does not ask for one (corpus PR 2919 `ConstMiss_StayEqRow1`, `ConstMiss_StayFirst`,
    /// `PlainIns_Normal`, `PlainIns_First`).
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
    /// the answer of every other page. A part that shows no row reads at the same rows, so this does not ask for one
    /// (`sheet_walk_reads_blank`).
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
        if !self.walk_has_no_unmeasured_blank(st, stood_on, want)? {
            return Ok(false);
        }
        assume(Assumption::FilterStayParts);
        st.borrow_mut().sheet_walk = true;
        Ok(true)
    }

    /// Reads the parts of `st` with `read` at a row a GoToKey walks: on a temporary Worksheet a part that shows no row there
    /// then runs its trigger too (`sheet_walk_reads_blank`).
    pub(super) fn walk_part_read(
        &mut self,
        st: &St,
        read: impl FnOnce(&mut Self) -> Result<(), Signal>,
    ) -> Result<(), Signal> {
        if st.borrow().sheet_walk {
            self.with_blank_landing(st, read)
        } else {
            read(self)
        }
    }

    /// Part `st`, which shows no row at a row the GoToKey of its temporary Worksheet walks, runs OnAfterGetCurrRecord there on
    /// a blank record (corpus PR 2919 `ConstMiss_Go3` `P:2;P:3;`, `ConstMiss_Go3Go1` `P:1;`, `PlainIns_Read` `P:1;P:2;`). The
    /// cells have a card FactBox without a Provider, without a SubPageView and without code on a new row; another part reads
    /// nothing there, as before.
    pub(super) fn sheet_walk_reads_blank(&self, st: &St) -> bool {
        let Some((host, control)) = st.borrow().host.as_ref().and_then(|(h, c)| Some((h.upgrade()?, *c))) else {
            return false;
        };
        let walking = host.borrow().sheet_walk;
        walking && self.blank_read_measured(&host, control, st)
    }

    /// Which filters of part `st` put their value on the blank record it reads without a row: a field takes the single value
    /// of those filters when it is in the primary key or the part sets PopulateAllFields (`filter_stamps`). At a GoToKey
    /// the filters of the SourceTableView (group 2) and of the SubPageLink (group 4); at the open over an empty table those of
    /// the SourceTableView alone; a filter of OnOpenPage (group 0) at neither (corpus PR 2919 `Blank_*`). `None`: the record
    /// stays as initialized.
    pub(super) fn sheet_blank_filter_groups(&self, st: &St) -> Option<&'static [i32]> {
        let (host, control) = st.borrow().host.as_ref().and_then(|(h, c)| Some((h.upgrade()?, *c)))?;
        let (walking, opening) = (host.borrow().sheet_walk, host.borrow().sheet_open);
        if !(walking || opening) || !self.blank_read_measured(&host, control, st) {
            return None;
        }
        Some(if walking { &[2, 4] } else { &[2] })
    }

    /// Part control `control` of `host`, with its page `part`, has the shape whose read without a row was measured.
    fn blank_read_measured(&self, host: &St, control: usize, part: &St) -> bool {
        if self.has_repeater(part) || self.runs_new_record_code(part) {
            return false;
        }
        // A filter of another group is not measured.
        if self
            .page_rec(part)
            .borrow()
            .filters
            .iter()
            .any(|f| !matches!(f.group, 0 | 2 | 4))
        {
            return false;
        }
        let engine = self.engine();
        let control = &page_of(&engine, host).controls[control];
        control.factbox
            && control
                .part_link
                .as_ref()
                .is_some_and(|l| l.provider.is_none() && l.view.is_none())
    }

    /// Every part of `st` that shows no row at a row the GoToKey walks has the measured shape: the walk goes from the first
    /// row of the view to `want`, without the first one when the page showed it (`stood_on`). Another GoToKey reads as main did.
    fn walk_has_no_unmeasured_blank(&mut self, st: &St, stood_on: &[Value], want: &[Value]) -> Result<bool, Signal> {
        let parts: Vec<usize> = self
            .kept_parts(st)
            .into_iter()
            .filter(|(i, c)| !self.blank_read_measured(st, *i, c))
            .map(|(i, _)| i)
            .collect();
        if parts.is_empty() {
            return Ok(true);
        }
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        for (at, row) in self.view_rows(&rec, usize::MAX)?.into_iter().enumerate() {
            let key = table.primary_key(&row);
            if at > 0 || !Self::same_key(&key, stood_on) {
                for &i in &parts {
                    if self.part_row_for(st, i, &row)?.is_none() {
                        return Ok(false);
                    }
                }
            }
            if Self::same_key(&key, want) {
                break;
            }
        }
        Ok(true)
    }
}
