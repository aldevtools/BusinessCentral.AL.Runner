//! Whether First or Last that finds no other row leaves the ListPart of a Card unread, because the Card holds a row that its
//! control trigger changed (`control_trigger_row.rs`).
//!
//! The one owner of that question. Entry points: `held_row_keeps_part` before the move, `held_row_kept_part` after it.
//!
//! Without this rule the step reads the part. The cells corpus-pr3198:"LT CRN Tests"/PSN_Edge_First, PSN_Edge_LastNN,
//! PXN_Edge_First and PXN_Edge_LastNN show no read. The rule serves the state these cells hold and no other:
//!
//! | fact of the cells | asked by |
//! |---|---|
//! | First with no row before, Last with no row after | `row_that_way` |
//! | the calls since the open: the drill-down and First, or Next once or more, the drill-down and Last; value reads of the host between; no call on the part | `came_as_the_cells` |
//! | the trigger stored the row with Modify of Rec | `ChangedRow::is_stored` |
//! | a Card the test opened, no subscriber | `changed_row_rule`, which held the row |
//! | the Card: temporary rows, no trigger but OnOpenPage and OnClosePage, no property but ModifyAllowed and InsertAllowed, no extension | `host_of_the_cells` |
//! | one visible ListPart, no link, view or Provider, a part control without properties | `part_of_the_cells` |
//! | the part: temporary rows, only the three triggers, fields of Rec as controls, get-record triggers that only log | `part_code_of_the_cells` |
//! | no code outside the part took its page since the open | `PageState::code_reaches` |
//! | the part stands on its first row and its rows are as the page read them | `part_rows_as_read` |
//!
//! In this state a second read of the part shows the values it shows now: the log lines of its get-record triggers are the only
//! difference the rule makes.

use super::pinned_shape::{PinnedCode, TestCall, code_stmts, field_of, log_call, props_in};
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;
use al_builtins::record_op::RecordOp;

impl Session {
    /// Before the move `how`: whether the Card holds a changed row in the state of the cells (the table above).
    pub(super) fn held_row_keeps_part(&mut self, st: &St, how: PageMethod) -> Result<bool, Signal> {
        if !matches!(how, PageMethod::First | PageMethod::Last) || st.borrow().changed_row.is_none() {
            return Ok(false);
        }
        Ok(came_as_the_cells(&st.borrow(), how)
            && self.host_of_the_cells(st)
            && self.shown_changed_row(st)?.is_some_and(|held| held.is_stored)
            && self.part_as_the_cells(st)?
            && !self.row_that_way(st, how)?)
    }

    /// After the move, `kept` being the answer of `held_row_keeps_part`: whether the part stays unread. Code that ran in the
    /// move can have reached the part or its rows, so these facts are asked again.
    pub(super) fn held_row_kept_part(&mut self, st: &St, kept: bool) -> Result<bool, Signal> {
        let kept = kept && self.part_as_the_cells(st)?;
        if kept {
            assume(Assumption::PageKeepsRowOfControlTrigger);
        }
        Ok(kept)
    }

    fn host_of_the_cells(&self, st: &St) -> bool {
        const PROPERTIES: [&str; 3] = ["sourcetabletemporary", "modifyallowed", "insertallowed"];
        !self.is_list_page(st)
            && self.page_rec(st).borrow().temporary
            && self.page_declares_within(st, &["onopenpage", "onclosepage"], &PROPERTIES)
    }

    fn part_as_the_cells(&mut self, st: &St) -> Result<bool, Signal> {
        match self.part_of_the_cells(st) {
            Some(part) if self.part_code_of_the_cells(&part) => self.part_rows_as_read(&part),
            _ => Ok(false),
        }
    }

    /// The one part of the page, when its control is that of the cells and no code outside it took its page.
    fn part_of_the_cells(&self, st: &St) -> Option<St> {
        let engine = self.engine();
        let s = st.borrow();
        let [(idx, part)] = s.parts.as_slice() else {
            return None;
        };
        let control = &page_of(&engine, st).controls[*idx];
        let as_the_cells = s.hidden_parts.is_empty()
            && self.unlinked_list_part(st, *idx, part)
            && props_in(&control.props, &["applicationarea", "caption"])
            && part.borrow().code_reaches == 0;
        as_the_cells.then(|| part.clone())
    }

    /// The code of page "LT CRN Part", over a table whose fields are all stored (a FlowField changes without a write to the
    /// part's rows).
    fn part_code_of_the_cells(&self, part: &St) -> bool {
        let code = PinnedCode {
            triggers: &["onopenpage", "onaftergetrecord", "onaftergetcurrrecord"],
            control_triggers: &[],
            properties: &["sourcetabletemporary"],
            action_props: None,
            part_props: None,
            table_triggers: &[],
            action_groups: false,
        };
        let engine = self.engine();
        let object = part.borrow().object as usize;
        let rec = self.page_rec(part);
        let rec = rec.borrow();
        let only_logs = |r: usize| {
            let o = &engine.program.objects[object];
            let rec_field = |e: &ir::Expr| o.rec_slot.is_some_and(|rec| field_of(e, rec).is_some());
            let stmts = code_stmts(&engine.program, object, r);
            matches!(stmts.as_slice(), [s] if log_call(&engine.program, &o.routines[r], s, &rec_field, &rec_field))
        };
        rec.temporary
            && self.page_own_code_is(part, &code)
            && (page_of(&engine, part).triggers.iter()).all(|(n, r)| n == "onopenpage" || only_logs(*r))
            && (engine.field_facts[rec.table as usize].iter()).all(|f| f.class == ir::FieldClass::Normal)
    }

    /// Whether the part stands on the first row of its view, and a read of the view finds the rows the page shows.
    fn part_rows_as_read(&mut self, part: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(part);
        let shown: Vec<Vec<Value>> = {
            let p = part.borrow();
            let as_stored = p.window.iter().all(|w| Self::same_values(&w.stored, &w.shown));
            if !p.open || p.cursor != Cursor::Row || !as_stored {
                return Ok(false);
            }
            p.window.iter().map(|w| w.stored.clone()).collect()
        };
        if self.has_row_before(&rec)? {
            return Ok(false);
        }
        let view = Rc::new(RefCell::new(rec.borrow().working_copy()));
        for (at, row) in shown.iter().enumerate() {
            if at > 0 && !self.has_row_after(&view)? {
                return Ok(false);
            }
            if at > 0 {
                self.ret_used = true;
                self.record_op(RecordOp::Next, &view, &mut [Value::Integer(1)])?;
            }
            match self.stored_row(&view)? {
                Some(now) if Self::same_values(&now, row) => {}
                _ => return Ok(false),
            }
        }
        Ok(!shown.is_empty() && !self.has_row_after(&view)?)
    }
}

/// Whether the test called on the page since its open what the cells call before First or Last (`how`, the running call).
fn came_as_the_cells(s: &PageState, how: PageMethod) -> bool {
    let Some((_, earlier)) = s.tree_calls.split_last() else {
        return false;
    };
    if s.tree_calls_unknown || earlier.iter().any(|c| c.part.is_some() || c.no || c.failed) {
        return false;
    }
    let steps: Vec<TestCall> = earlier
        .iter()
        .map(|c| c.call)
        .filter(|c| *c != TestCall::Read)
        .collect();
    let Some((TestCall::Other(PageMethod::DrillDown), moves)) = steps.split_last() else {
        return false;
    };
    match how {
        PageMethod::First => moves.is_empty(),
        PageMethod::Last => !moves.is_empty() && moves.iter().all(|c| *c == TestCall::Page(PageMethod::Next)),
        _ => false,
    }
}
