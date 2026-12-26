//! A page variable's modal page that shows no row when it is closed: what OK of a worksheet in lookup mode and
//! `SetSelectionFilter` on the variable or in its linked part after the run give. Entry points:
//! `Session::worksheet_no_row_has_no_ok` (by `lookup_ok_on_no_row`), `Session::select_after_close_on_no_row` and
//! `Session::select_in_part_after_lookup` (by `Page.SetSelectionFilter`).
//!
//! The cells (corpus PR 2677, "LT NR Lookup Tests", "LT NR Key Tests") are pages over tables with a one-field and a two-field key.

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

impl Session {
    /// Whether the open page `st`, run from its page variable after `LookupMode(true)`, is a measured worksheet on no
    /// row: it has no OK action.
    pub(super) fn worksheet_no_row_has_no_ok(&mut self, st: &St) -> Result<bool, Signal> {
        let run_from_variable = {
            let s = st.borrow();
            s.lookup_kind == LookupKind::Variable && s.modal_run == ModalRun::Variable && s.cursor == Cursor::None
        };
        let object = st.borrow().object as usize;
        if !run_from_variable
            || self.engine.object_facts[object].page_type != Some(ir::PageType::Worksheet)
            || !self.runs_measured_no_row_code(st)
            || !(flag_denied(&self.engine, object, "InsertAllowed")?
                && flag_denied(&self.engine, object, "DeleteAllowed")?)
        {
            return Ok(false);
        }
        assume(Assumption::PageVariableClosedOnNoRow);
        Ok(true)
    }

    /// `CurrPage.SetSelectionFilter(dst)` through the variable after a TestPage handler closed its modal page on no row.
    /// `false`: not a measured shape, nothing is written.
    ///
    /// `dst` ends with the filter on the key alone: the blank key, or the key of the record `SetRecord` handed the
    /// variable after the close. Filters it had are gone; its field values and MarkedOnly stay, and no row is marked.
    pub(super) fn select_after_close_on_no_row(&mut self, st: &St, dst: &Rec) -> Result<bool, Signal> {
        let (closed, set_after) = {
            let s = st.borrow();
            let closed = !s.open
                // The last run is the RunModal: a trapped `Run` or one with a Page-typed handler changes neither field.
                && s.modal_run == ModalRun::Variable
                && s.last_run_modal == Some(true)
                && !s.ran_non_modal
                && s.host.is_none()
                // Invoked by the TestPage handler, or left open by it. A Page-typed handler's page never opened.
                && matches!(s.closed_by, Some(ClosedBy::Action | ClosedBy::Platform))
                // A page that allows an insert stands on its new line when it shows no row.
                && matches!(s.cursor, Cursor::None | Cursor::NewLine);
            (closed, s.set_record.clone().filter(|_| s.set_record_after_close))
        };
        let object = st.borrow().object as usize;
        let measured_type = match &self.engine.object_facts[object].page_type {
            Some(
                ir::PageType::Worksheet
                | ir::PageType::List
                | ir::PageType::Card
                | ir::PageType::Document
                | ir::PageType::ListPlus
                | ir::PageType::StandardDialog
                | ir::PageType::NavigatePage,
            ) => true,
            Some(ir::PageType::Other(other)) => other == "listpart",
            _ => false,
        };
        // A destination with marks, or left in a filter group, has no cell.
        let measured_dst = {
            let d = dst.borrow();
            d.marks.is_empty() && d.filter_group == 0
        };
        if !(closed
            && measured_type
            && measured_dst
            && !self.page_filters_a_key_field(st)?
            && self.runs_measured_no_row_code(st))
        {
            return Ok(false);
        }
        let key_from = match set_after {
            Some(record) => record,
            None => self.page_rec(st),
        };
        assume(Assumption::PageVariableClosedOnNoRow);
        dst.borrow_mut().clear_filters();
        self.filter_on_primary_key(dst, |p| key_from.borrow().fields[p].clone())?;
        Ok(true)
    }

    /// `CurrPage.SetSelectionFilter(dst)` in a procedure of the linked ListPart `st`, called after its ListPlus host, which ran
    /// modal as a lookup, closed. `false`: not a measured shape, nothing is written.
    ///
    /// `dst` ends with one filter for each primary key field and keeps its own field values. On no row the filter's value is the
    /// one the SubPageLink or a filter of the test sets, else what Rec holds; a link field outside the primary key gets none
    /// (corpus-pr2906:"LT SFL Tests" Page_SetSelectionFilter_NoCurr_Open_ShptNoRow_InvRow `Key1: 1, Key2: '', Key3: 0`,
    /// _BaseShape_Open_ShptNoRow_InvRow `Doc: '', Line No.: 0`). A record without filters keeps its blank fields on a row too
    /// ("LT SLT P5850 Tests" Page_SetSelectionFilter_Trg_P5850_OneRow_OK `selection 0//0|1|Doc: S2, Line No.: 1`).
    pub(super) fn select_in_part_after_lookup(&mut self, st: &St, src: &Rec, dst: &Rec) -> Result<bool, Signal> {
        let on_row = match st.borrow().cursor {
            Cursor::Row => true,
            Cursor::None => false,
            _ => return Ok(false),
        };
        let host = st.borrow().host.as_ref().and_then(|(h, i)| Some((h.upgrade()?, *i)));
        let Some((host, control)) = host.filter(|_| !Rc::ptr_eq(src, dst)) else {
            return Ok(false);
        };
        let measured_dst = {
            let (d, s) = (dst.borrow(), src.borrow());
            let fresh = d.filters.is_empty();
            let copy_of_rec = || crate::records::same_filters(&d.filters, &s.filters);
            !s.temporary
                && !d.temporary
                && d.marks.is_empty()
                && !d.marked_only
                && (fresh || (!on_row && copy_of_rec()))
        };
        if !(measured_dst
            && !host.borrow().open
            && self.page_type(&host) == Some(&ir::PageType::ListPlus)
            && self.linked_by_fields_only(&host, control)
            && self.lookup_closed_as_measured(&host))
        {
            return Ok(false);
        }
        assume(Assumption::PartSelectionAfterLookup);
        let set = if on_row { Vec::new() } else { self.filter_stamps(st)?.1 };
        dst.borrow_mut().clear_filters();
        self.filter_on_primary_key(dst, |p| {
            let set = set.iter().find(|(field, _)| *field == p);
            set.map_or_else(|| src.borrow().fields[p].clone(), |(_, value)| value.clone())
        })?;
        if on_row {
            let selected = self.table(dst)?.primary_key(&src.borrow().fields);
            dst.borrow_mut().marks = vec![selected];
        }
        Ok(true)
    }

    /// Whether the lookup `host` closed as in the cells of corpus-pr2906:"LT SFL Tests" and "LT SLT P5850 Tests": by
    /// `OK().Invoke()`, by `Cancel().Invoke()` or as the handler ended, after the calls of `calls_of_lookup_cells`. Main's answer
    /// stays for a part with OnAfterGetCurrRecord, whose reads differ from BC's (runner issue 11574), for an action of the host
    /// before the close, after which BC reads the parts once, and for a filter on a part with OnFindRecord that landed in
    /// another shape (`part_filter_unmeasured`).
    fn lookup_closed_as_measured(&self, host: &St) -> bool {
        use super::pinned_shape::TestCall::{Other, Page};
        let h = host.borrow();
        let (before, answer) = match &h.tree_calls[..] {
            [before @ .., button, invoke]
                if invoke.call == Other(PageMethod::Invoke) && button.part.is_none() && invoke.part.is_none() =>
            {
                match button.call {
                    Page(PageMethod::OK) => (before, "LookupOK"),
                    Page(PageMethod::Cancel) => (before, "LookupCancel"),
                    _ => return false,
                }
            }
            calls => (calls, "LookupCancel"),
        };
        Self::calls_of_lookup_cells(page_of(&self.engine(), host), before)
            && !h.tree_calls_unknown
            && !h.part_filter_unmeasured
            && h.result.as_deref() == Some(answer)
            && matches!(h.closed_by, Some(ClosedBy::Action | ClosedBy::Platform))
            && !self.any_part_declares(host, "onaftergetcurrrecord")
    }

    /// Whether the page's Rec holds a filter on a primary key field, from any source. BC keeps a single value of such a
    /// filter in the selection (`No: V` for SourceTableView, SetTableView and OnOpenPage) and the blank key for a
    /// wildcard; the runner answers the blank key, so neither is served (corpus PR 2677, "LT NR Key Tests"). The variable's
    /// view is not read: a `SetTableView` after the close leaves the selection as it was (corpus PR 2677, "LT NR AF Tests").
    fn page_filters_a_key_field(&mut self, st: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        let filtered = rec.borrow().filters.iter().any(|f| table.keys[0].contains(&f.field));
        Ok(filtered)
    }

    /// Whether the page's code leaves a close on no row as the cells measure it. BC differs from the runner for:
    /// - OnAfterGetCurrRecord, which BC runs for the blank record after calls on no row (corpus PR 2571, "LT WR Lines C",
    ///   WR_C_Lookup_OrdNone);
    /// - OnFindRecord that finds nothing: the worksheet has no OK action, and BC asks for other `Which` strings;
    /// - `CurrPage.LookupMode(true)` in OnOpenPage: the page has an OK action and RunModal returns `OK`.
    fn runs_measured_no_row_code(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        !st.borrow().lookup_set_in_open
            && !self.declares_or_ext_declares(st, "onaftergetcurrrecord")
            && !self.declares_or_ext_declares(st, "onfindrecord")
            && !self.engine.events.is_subscribed(object, "onaftergetcurrrecordevent")
    }
}
