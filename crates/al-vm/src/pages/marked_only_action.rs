//! An action of a list turned MarkedOnly on without `CurrPage.Update` (al-runner issue 10550): which rows the client holds
//! afterwards. It holds the marked rows the refresh after the action read (`read_list_again_from_row_as`), and a view
//! without a marked row shows no row: Rec blank, OnAfterGetCurrRecord once, no OnAfterGetRecord, no OK action
//! (corpus PR 2412, pages/marked-only-modal/MarkedOnlyModal.al, "MOM Marked Tests"; assumption `marked-only-after-action`).
//! Every other shape keeps its path: the refusal of `marked_only_by_action` (`actions.rs`) covers what is not held.
//! Entry points: `marked_only_without_update`, `holds_marked_read`, `hold_marked_first_rows`, `settle_marked_only_without_update`.

use super::*;
use al_builtins::assumptions::{Assumption, assume};

impl Session {
    /// Whether the running action turned MarkedOnly on for the measured page and asked no `CurrPage.Update`: a top-level
    /// page of type List without parts or tree, with a source table and without OnFindRecord and OnNextRecord.
    pub(super) fn marked_only_without_update(&self, st: &St) -> bool {
        let shape = {
            let s = st.borrow();
            s.open
                && s.marking_action
                && s.host.is_none()
                && s.parts.is_empty()
                && !s.refresh.asked_by_update()
                && self.engine.object_facts[s.object as usize].page_type == Some(al_ir::PageType::List)
        };
        shape
            && self.has_source(st)
            && self.tree_indentation(st).is_none()
            && !self.declares(st, "onfindrecord")
            && !self.declares(st, "onnextrecord")
            && self.page_rec(st).borrow().marked_only
    }

    /// Such an action on a list with one row trigger standing on the first row of its view: the rows the page just read
    /// again are the marked ones, and the client holds them (MarkedOnlyModal.al PageAgr_MarkedOnly_OneMark and
    /// PageAgr_MarkedOnly_OneMark_Enumerated).
    pub(super) fn hold_marked_first_rows(&mut self, st: &St) -> Result<(), Signal> {
        if !self.marked_only_without_update(st) || fills_a_load(self.view_row_count(st)? as usize) {
            return Ok(());
        }
        assume(Assumption::MarkedOnlyAfterAction);
        let mut s = st.borrow_mut();
        s.window.whole = true;
        s.marked_rows_held = true;
        Ok(())
    }

    /// Such an action whose refresh read the list again from Rec's row: it holds the `rows` it read, the marked ones, when
    /// Rec's row stayed in the view and they are fewer than one load reads, the one limit of this module (no cell holds more marked
    /// rows; MarkedOnlyModal.al PageBoth_MarkedOnly_SeveralMarks_Enumerated).
    pub(super) fn holds_marked_read(&self, st: &St, view_left: bool, rows: usize) -> bool {
        let held = !view_left && !fills_a_load(rows) && self.marked_only_without_update(st);
        if held {
            assume(Assumption::MarkedOnlyAfterAction);
        }
        held
    }

    /// Before the refresh of such an action: a view without a marked row, or a list without OnAfterGetRecord whose marked
    /// rows are fewer than one load reads. `true` when the view is empty and the page is done (no refresh follows).
    pub(super) fn settle_marked_only_without_update(&mut self, st: &St) -> Result<bool, Signal> {
        if !self.marked_only_without_update(st) {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        let rows = self.view_row_count(st)?;
        if rows == 0 {
            // MarkedOnlyModal.al PageAgr_MarkedOnly_ZeroMarks and its Plain, Agcr and Both cells: `...,act1,agcr0,h2`.
            assume(Assumption::MarkedOnlyAfterAction);
            self.show_no_row(st, &rec);
            self.page_trigger(st, "onaftergetcurrrecord", vec![])?;
            self.page_event(st, "onaftergetcurrrecordevent", None, None)?;
            st.borrow_mut().marked_rows_held = true;
            return Ok(true);
        }
        // With OnAfterGetRecord the refresh marks what it holds. With OnAfterGetCurrRecord alone the client keeps no
        // window of the old view (`drop_window_of_the_old_view`), so it holds the marked rows already
        // (MarkedOnlyModal.al PageAgcr_MarkedOnly_OneMark_Enumerated, PageAgcr_MarkedOnly_SeveralMarks_Enumerated).
        if !self.declares(st, "onaftergetrecord") && !fills_a_load(rows as usize) && !self.row_left_view(&rec)? {
            assume(Assumption::MarkedOnlyAfterAction);
            st.borrow_mut().marked_rows_held = true;
        }
        Ok(false)
    }
}
