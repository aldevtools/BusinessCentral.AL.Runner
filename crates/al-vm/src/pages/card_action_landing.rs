//! Where a Card stands after one of its actions set filters the row it showed does not pass: on the row `Find('=><')` finds
//! from there (the next matching row, else the one before), and with no matching row the Card closes and the TestPage is not
//! open any more (corpus PR 2058 at fa3b55c6, tests/al-language/testpage/filters/HandedFilterPageFacts.al:2713
//! Card_ActionFiltersItsOwnRowAway: rows 1 and 2 land on 2, rows 3 and 4 on 4, `SetRange(Id, 3)` lands on 3 from row 1 and
//! from row 4, the action's own FindFirst and CurrPage.Update(false) change nothing, `SetRange(Id, 9)` closes the Card with
//! "The TestPage is not open." on the next read, Next and Close; HandedFilterSources.al:1529 Card_FiltersBySource `action`
//! `id=2`). Assumption card-action-filtered-row-lands.
//!
//! Measured on a Card over a stored table the test opened with OpenView, at the top level, with no trigger but OnOpenPage, no
//! page extension trigger and no subscriber, whose Rec had no filter, no MarkedOnly and the primary key ascending when the
//! action started (what an OnOpenPage left counts there, not its name), and whose row the action left unchanged. Every other
//! page and route keeps main's row. Entry points: `card_view_plain` and `card_lands_after_action` (by `run_action_body`).

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::record_op::RecordOp;

impl Session {
    /// Before the body of an action on page `st`: its Rec has the view of every cell (no filter, no MarkedOnly, the primary
    /// key ascending: HandedFilterPageFacts.al:2713 `start ... id filter=`, HandedFilterSources.al:1529 `start=-`).
    pub(super) fn card_view_plain(&self, st: &St) -> bool {
        if !self.has_source(st) {
            return false;
        }
        let rec = self.page_rec(st);
        let r = rec.borrow();
        r.filters.is_empty() && !r.marked_only && r.key == 0 && r.ascending
    }

    /// After the body of an action on page `st`: a measured Card whose Rec no longer passes its own filters moves to the row
    /// `Find('=><')` finds, or closes when there is none (module header). `plain_view`: `card_view_plain` before the body.
    pub(super) fn card_lands_after_action(&mut self, st: &St, plain_view: bool) -> Result<(), Signal> {
        if !plain_view || !self.card_landing_page(st) {
            return Ok(());
        }
        let rec = self.page_rec(st);
        let Some(stored) = self.stored_row(&rec)? else {
            return Ok(());
        };
        if !Self::same_values(&rec.borrow().fields, &stored) {
            return Ok(());
        }
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        self.ret_used = true;
        if matches!(
            self.record_op(RecordOp::Find, &probe, &mut [Value::Text("=".to_string().into())])?,
            Value::Boolean(true)
        ) {
            return Ok(());
        }
        assume(Assumption::CardActionFilteredRowLands);
        self.ret_used = true;
        let found = self.record_op(RecordOp::Find, &probe, &mut [Value::Text("=><".to_string().into())])?;
        if matches!(found, Value::Boolean(true)) {
            let fields = probe.borrow().fields.clone();
            rec.borrow_mut().fields = fields;
        } else {
            self.mark_closed(st);
        }
        Ok(())
    }

    /// The Card of the cells: PageType Card over a stored table, opened by the test's OpenView, at the top level, still as it
    /// opened, showing a stored row with no edit, no trigger but OnOpenPage, no page extension trigger, no subscriber
    /// (HandedFilterPageFacts.al:893, HandedFilterSources.al:181).
    fn card_landing_page(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        let engine = self.engine();
        let page = page_of(&engine, st);
        let s = st.borrow();
        engine.object_facts[object].page_type == Some(al_ir::PageType::Card)
            && s.test_open_view()
            && s.still_as_opened()
            && s.cursor == Cursor::Row
            && !s.draft
            && !s.dirty
            && page.triggers.iter().all(|(n, _)| n == "onopenpage")
            && page.ext_triggers.is_empty()
            && !engine.events.any_subscriber_of(object)
            && self.has_source(st)
            && !self.page_rec(st).borrow().temporary
    }
}
