//! Where a Card stands after one of its actions set filters the row Rec stands on at the action's end does not pass: on the
//! row `Find('=><')` finds from there (the next matching row, else the one before), and with no matching row the Card closes
//! and the TestPage is not open any more. Measured by corpus PR 2058 at 096da62d1 (`HCL`:
//! tests/al-language/testpage/filters/HandedFilterCardLanding.al, `HPF`: HandedFilterPageFacts.al):
//! - Rec's position at the action's end decides, not the start row (HCL fact 1 and 2): SetRange alone :820 and with
//!   CurrPage.Update(false) :868 land rows 1/2/3/4 on 2/2/4/4; FindFirst :836 on 2, FindLast :852 on 4, Get(2) and Get(1)
//!   :916 on 2 from every row; Next :940 on 2/4/4/4; Modify of another field :884 shows the passing row with its new value and
//!   lands a failing one on the next match; a Modify that makes the row pass :900 stays on it.
//! - No row after it: the one before (HPF:2713 `row 4, IdThree` lands on 3); no row at all closes the Card ("The TestPage is
//!   not open." on the next read, Next and Close, HPF:2713 `row 2, IdNine`).
//! - The Cards of the cells: every action body above on a plain Card opened with OpenView (fields and actions, HCL:820-:940,
//!   HPF:2713; OnOpenPage, HandedFilterSources.al:1529 `action`). Only the SetRange body, which leaves Rec's row as it was and
//!   calls no CurrPage.Update, on the variants: OpenEdit :956, a ListPart linked by SubPageLink :972 (the part follows the
//!   landed row), field triggers :988 (none runs), Editable = false :1004 and :1036, OnAfterGetRecord and
//!   OnAfterGetCurrRecord :1020 (log `R<end row> R<landed> R<landed> C<landed>`).
//!
//! Every cell starts the action on Rec with no filter, no MarkedOnly and the primary key ascending, on a stored row with no
//! unsaved edit, and ends it with Rec equal to its stored row. Every other page, route and state keeps main's row: a page
//! extension trigger, a subscriber, another page trigger, a variant after an action that moved or changed Rec or called
//! CurrPage.Update. Assumption card-action-filtered-row-lands. Entry points: `card_action_start` and
//! `card_lands_after_action` (by `run_action_body`).

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::record_op::RecordOp;

impl Session {
    /// Before the body of an action on page `st`: Rec's fields when it has the view of every cell (no filter, no MarkedOnly,
    /// the primary key ascending: HCL:820 `start ... flag filter=`, HandedFilterSources.al:1529 `start=-`), else `None`.
    pub(super) fn card_action_start(&self, st: &St) -> Option<Vec<Value>> {
        if !self.has_source(st) {
            return None;
        }
        let rec = self.page_rec(st);
        let r = rec.borrow();
        (r.filters.is_empty() && !r.marked_only && r.key == 0 && r.ascending).then(|| r.fields.to_vec())
    }

    /// After the body of an action on page `st`: a measured Card whose Rec no longer passes its own filters moves to the row
    /// `Find('=><')` finds, or closes when there is none (module header). `start`: `card_action_start` before the body.
    pub(super) fn card_lands_after_action(&mut self, st: &St, start: Option<Vec<Value>>) -> Result<(), Signal> {
        let Some(start) = start else {
            return Ok(());
        };
        if !self.card_landing_page(st, &start) {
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

    /// The Card of the cells (module header): PageType Card over a stored table, opened by the test's OpenView or OpenEdit,
    /// at the top level, still as it opened, on a stored row with no edit, no page extension trigger, no subscriber. The
    /// plain Card of every action body (HCL:820-:940): opened with OpenView, with field controls without triggers, no part,
    /// no Editable property and no page trigger but OnOpenPage. The variants (OpenEdit :956, a part :972, field triggers
    /// :988, Editable = false :1004 and :1036, OnAfterGetRecord / OnAfterGetCurrRecord :1020) are measured with the SetRange
    /// body only: they land when the action left Rec's row as it was (`start`) and did not call CurrPage.Update.
    fn card_landing_page(&self, st: &St, start: &[Value]) -> bool {
        let object = st.borrow().object as usize;
        let engine = self.engine();
        let page = page_of(&engine, st);
        let s = st.borrow();
        let rec = self.page_rec(st);
        let row_as_it_was = Self::same_values(&rec.borrow().fields, start) && !s.refresh.asked_by_update();
        let only = |names: &[&str]| page.triggers.iter().all(|(n, _)| names.contains(&n.as_str()));
        let plain = s.mode == PageMode::View
            && page.controls.iter().all(|c| match c.kind {
                al_ir::ControlKind::Part => false,
                al_ir::ControlKind::Field => c.triggers.is_empty(),
                _ => true,
            })
            && self.object_property(object, "Editable").is_none()
            && only(&["onopenpage"]);
        let variant = row_as_it_was && only(&["onopenpage", "onaftergetrecord", "onaftergetcurrrecord"]);
        engine.object_facts[object].page_type == Some(al_ir::PageType::Card)
            && s.opened_by_test
            && matches!(s.mode, PageMode::View | PageMode::Edit)
            && !s.modal
            && s.host.is_none()
            && s.still_as_opened()
            && s.cursor == Cursor::Row
            && !s.draft
            && !s.dirty
            && (plain || variant)
            && page.ext_triggers.is_empty()
            && !engine.events.any_subscriber_of(object)
            && !rec.borrow().temporary
    }
}
