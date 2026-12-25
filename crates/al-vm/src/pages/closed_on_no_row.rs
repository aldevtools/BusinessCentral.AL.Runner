//! A page variable's modal page that shows no row when it is closed: what OK of a worksheet in lookup mode and
//! `SetSelectionFilter` on the variable after the run give. Entry points: `Session::worksheet_no_row_has_no_ok` (by
//! `lookup_ok_on_no_row`) and `Session::select_after_close_on_no_row` (by `Page.SetSelectionFilter`).
//!
//! The cells (corpus PR 2677, "LT NR Lookup Tests", "LT NR Key Tests") are pages over tables with a one-field and a two-field key.

use super::*;
use al_builtins::assumptions::{Assumption, assume};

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
        self.filter_on_primary_key(dst, &key_from)?;
        Ok(true)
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
