//! The FactBoxes of a Worksheet over a temporary table that the test opened with OpenEdit or OpenView, and when they read the
//! row of the page: each time the row the page shows changes, and at no other time. One owner of that page shape
//! (`temp_sheet`), asked by each site that decides whether such a FactBox reads; every other page keeps the general rules.
//! Entry points: `sheet_opens_without_row` (`list_factbox_new_line.rs`),
//! `sheet_filled_by_action` (`actions.rs` `show_row_page_code_positioned`), `sheet_stay_measured` (`filter_stayed` and `first_last_stayed`, `first_last_stays.rs`),
//! `sheet_walk_measured` (`walk_parts.rs`), `sheet_step_read` (First: `pageops.rs`, Next: `list_factbox_new_line.rs`), and for the
//! blank record of a part without a row `sheet_reads_blank` (`list_factbox_new_line.rs`) and `sheet_blank_stamps`
//! (`card_part_new_host.rs`); `note_part_open_filters` and `sheet_drop_open_filters` (`parts.rs`) for the filter group 0
//! filters of a FactBox's OnOpenPage.
//! Assumption `filter-stay-parts`.

use super::first_last_stays::{PartMoves, RowChange, StayBefore, StayHost};
use super::parts::LINK_GROUP;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::FilterExpr;
use al_builtins::page_op::PageMethod;

impl Session {
    /// `st` is a Worksheet with InsertAllowed = false over a temporary table that the test opened with OpenEdit or OpenView, one
    /// of its parts runs code (only such a part shows when it reads), each part has a measured link (`sheet_link_measured`),
    /// and the test moved no part. The one shape every site of this module asks for. The page's own triggers, and those of an
    /// extension of it, change nothing here (corpus PR 2919 "XA HXS Tests" `RowOwn_*`, `CurrOwn_*`, `RowExt_*`, `CurrExt_*`
    /// beside `RowNone_*`; "XA HXT Tests" `Both_*`, `Find_*` and `FindNext_*` beside `Plain_*`).
    fn temp_sheet(&mut self, st: &St) -> Result<bool, Signal> {
        if !self.has_source(st)
            || !Self::opened_by_test_for_edit_or_view(&st.borrow())
            || !self.page_rec(st).borrow().temporary
            || !matches!(self.stay_host(st)?, Some(StayHost::WorksheetNoInsert))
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
        // The link replaces the filters of its group on its own fields alone: a SubPageView on another field stays.
        let linked = self.link_fields(st, i);
        probe
            .borrow_mut()
            .filters
            .retain(|f| !(f.group == LINK_GROUP && linked.contains(&f.field)));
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
    /// (`sheet_reads_blank`).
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
    /// then runs its trigger too (`sheet_reads_blank`).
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

    /// Reads the parts of `st` with `read` after the test's First or Next (`name`) moved it. On a temporary Worksheet a part
    /// that shows no row at the row reached then runs its trigger too (corpus PR 2919 `Blank_*`). No cell has a
    /// Last or a Previous: they read as on every page.
    pub(super) fn sheet_step_read(
        &mut self,
        st: &St,
        name: PageMethod,
        read: impl FnOnce(&mut Self) -> Result<(), Signal>,
    ) -> Result<(), Signal> {
        if matches!(name, PageMethod::First | PageMethod::Next) && self.temp_sheet(st)? {
            self.sheet_blank_landing(st, read)
        } else {
            read(self)
        }
    }

    /// Runs `read`, a read of the parts of the temporary Worksheet `st`, with `PageState::sheet_walk` on: each part without a
    /// row under its filters reads a blank record (`sheet_reads_blank`).
    pub(super) fn sheet_blank_landing(
        &mut self,
        st: &St,
        read: impl FnOnce(&mut Self) -> Result<(), Signal>,
    ) -> Result<(), Signal> {
        let walking = std::mem::replace(&mut st.borrow_mut().sheet_walk, true);
        let r = self.with_blank_landing(st, read);
        st.borrow_mut().sheet_walk = walking;
        r
    }

    /// Whether part `st`, which has no row under its filters, runs OnAfterGetCurrRecord on a blank record at this read of its
    /// host's parts (`with_blank_landing`): outside a temporary Worksheet always; on one at the open over an empty table, and
    /// later in the measured shape (corpus PR 2919 `ConstMiss_Go3` `P:2;P:3;`, `ConstMiss_Go3Go1` `P:1;`, `PlainIns_Read`
    /// `P:1;P:2;`). Another part reads nothing there, as on every page.
    pub(super) fn sheet_reads_blank(&self, st: &St) -> bool {
        let Some((host, control)) = Self::host_and_control(st) else {
            return false;
        };
        let (sheet, no_row) = (host.borrow().sheet_walk, host.borrow().cursor == Cursor::None);
        !sheet || no_row || (self.blank_read_measured(&host, control, st) && self.provider_shows_a_row(&host, control))
    }

    /// The fields that part `st` of a temporary Worksheet fills on the blank record it reads without a row, with their values;
    /// every other field stays as initialized. A field of the primary key, or any field when the part sets PopulateAllFields,
    /// takes the one value that the filters of every filter group except group 0 name together (`filter_stamps`). The
    /// SubPageLink replaces the other filters of its group on its own fields: SubPageView and a filter set by code in group 4.
    /// While the host shows no row the link names nothing, and those fields have no filter of that group at all (corpus PR
    /// 2919 `Blank_*`).
    pub(super) fn sheet_blank_stamps(&mut self, st: &St) -> Result<Vec<(usize, Value)>, Signal> {
        let Some((host, control)) = Self::host_and_control(st) else {
            return Ok(Vec::new());
        };
        if !host.borrow().sheet_walk || !self.blank_read_measured(&host, control, st) {
            return Ok(Vec::new());
        }
        assume(Assumption::FilterStayParts);
        let unlinked = if host.borrow().cursor == Cursor::None {
            self.link_fields(&host, control)
        } else {
            Vec::new()
        };
        let counted = Rc::new(RefCell::new(self.page_rec(st).borrow().clone()));
        counted
            .borrow_mut()
            .filters
            .retain(|f| f.group != 0 && !(f.group == LINK_GROUP && unlinked.contains(&f.field)));
        Ok(self.filter_stamps_on(st, &counted)?.1)
    }

    /// Part `child` ran its OnOpenPage as its host opened: it keeps what that left in filter group 0.
    pub(super) fn note_part_open_filters(&self, child: &St) {
        if child.borrow().open && self.has_source(child) {
            let left = Self::group_0_filters(&self.page_rec(child));
            child.borrow_mut().part_open_filters = left;
        }
    }

    /// The filters of filter group 0 of `rec` as one text, to tell whether they are still the ones noted.
    fn group_0_filters(rec: &Rec) -> String {
        rec.borrow()
            .filters
            .iter()
            .filter(|f| f.group == 0)
            .map(|f| format!("{}:{:?};", f.field, f.expr))
            .collect()
    }

    /// Part `child` (control `control` of `host`) just took the link of the host's row. On a temporary Worksheet a FactBox
    /// loses the filters its OnOpenPage set in filter group 0, when they match no row of its table: it shows the row under
    /// its link (corpus PR 2919 `Blank_*`: a BC of the 28 series, minor 5 shows that row at the fill and at First). Served
    /// without a Provider and over a table that is not temporary; filters that match a row, or that changed since, stay.
    pub(super) fn sheet_drop_open_filters(&mut self, host: &St, control: usize, child: &St) -> Result<(), Signal> {
        let noted = child.borrow().part_open_filters.clone();
        let rec = self.page_rec(child);
        if noted.is_empty()
            || rec.borrow().temporary
            || Self::group_0_filters(&rec) != noted
            || self.link_provider(host, control).is_some()
            || !self.blank_read_measured(host, control, child)
            || !self.temp_sheet(host)?
        {
            return Ok(());
        }
        let alone = Rc::new(RefCell::new(rec.borrow().clone()));
        alone.borrow_mut().filters.retain(|f| f.group == 0);
        let others = Rc::new(RefCell::new(rec.borrow().clone()));
        others.borrow_mut().filters.retain(|f| f.group != 0);
        if !self.view_rows(&alone, 1)?.is_empty() || self.view_rows(&others, 1)?.is_empty() {
            return Ok(());
        }
        assume(Assumption::FilterStayParts);
        rec.borrow_mut().filters.retain(|f| f.group != 0);
        child.borrow_mut().part_open_filters.clear();
        Ok(())
    }

    /// The host of part `st` and the part's control on it.
    fn host_and_control(st: &St) -> Option<(St, usize)> {
        st.borrow().host.as_ref().and_then(|(h, c)| Some((h.upgrade()?, *c)))
    }

    /// The fields of the part that the SubPageLink of part control `control` of `host` names.
    fn link_fields(&self, host: &St, control: usize) -> Vec<usize> {
        let engine = self.engine();
        let link = page_of(&engine, host).controls[control].part_link.as_ref();
        link.map_or(Vec::new(), |l| l.entries.iter().map(Self::link_field).collect())
    }

    /// The field of the part that the link entry `entry` filters.
    fn link_field(entry: &ir::LinkEntry) -> usize {
        match entry {
            ir::LinkEntry::Field(f, _) | ir::LinkEntry::Filter(f, _) | ir::LinkEntry::FieldFilter(f, _) => *f,
        }
    }

    /// The Provider of part control `control` of `host`, when it has one.
    fn link_provider(&self, host: &St, control: usize) -> Option<usize> {
        page_of(&self.engine(), host).controls[control]
            .part_link
            .as_ref()?
            .provider
    }

    /// The Provider of part control `control` of `host`, when it has one, stands on a row. What a part reads behind a Provider
    /// without a row is not measured.
    fn provider_shows_a_row(&self, host: &St, control: usize) -> bool {
        self.link_provider(host, control).is_none_or(|p| {
            Self::open_parts_with_hidden(host)
                .iter()
                .any(|(i, c)| *i == p && c.borrow().cursor == Cursor::Row)
        })
    }

    /// Part control `control` of `host`, with its page `part`, has the shape whose read without a row was measured: a linked
    /// FactBox without a repeater and without code on a new row.
    fn blank_read_measured(&self, host: &St, control: usize, part: &St) -> bool {
        let engine = self.engine();
        let control = &page_of(&engine, host).controls[control];
        control.factbox && control.part_link.is_some() && !self.has_repeater(part) && !self.runs_new_record_code(part)
    }

    /// Every part of `st` that shows no row at a row the GoToKey walks has the measured shape: the walk goes from the first
    /// row of the view to `want`, without the first one when the page showed it (`stood_on`). Another GoToKey reads as main did.
    fn walk_has_no_unmeasured_blank(&mut self, st: &St, stood_on: &[Value], want: &[Value]) -> Result<bool, Signal> {
        // The parts that must show a row: one of another shape itself, for one of the measured shape its Provider.
        let parts: Vec<usize> = self
            .kept_parts(st)
            .into_iter()
            .filter_map(|(i, c)| {
                if self.blank_read_measured(st, i, &c) {
                    self.link_provider(st, i)
                } else {
                    Some(i)
                }
            })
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
