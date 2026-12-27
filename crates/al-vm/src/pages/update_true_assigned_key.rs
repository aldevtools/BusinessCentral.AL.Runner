//! `CurrPage.Update(true)` after an action assigned a key to Rec: BC drops the assigned key (Rec is the shown row again),
//! writes nothing under it and goes on as if no key had been assigned (entry `update-true-drops-assigned-key`; rule R4 and
//! R5 of tests/al-language/datatypes/page/update/RowUpdateRowEdit.al, corpus PR 2655, not in the pinned corpus yet).

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageOp;
use al_ir::PageType;

impl Session {
    /// Puts Rec back on the row the page shows and answers true, when `method` is the measured shape; else nothing changes.
    pub(super) fn drop_assigned_key(&mut self, st: &St, method: PageOp) -> Result<bool, Signal> {
        if method != PageOp::PageUpdate || !self.assigned_key_page_measured(st) {
            return Ok(false);
        }
        let Some(xrec) = self.page_xrec_record(st) else {
            return Ok(false);
        };
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        let old = xrec.borrow().fields.to_vec();
        if rec.borrow().temporary || !differs_in_key_only(&rec.borrow().fields, &old, &table.keys[0]) {
            return Ok(false);
        }
        // The shown row is still stored as the page read it: code renamed, changed or deleted nothing of it.
        if !matches!(self.stored_row(&xrec)?, Some(stored) if Self::same_stored_images(&stored, &old)) {
            return Ok(false);
        }
        assume(Assumption::UpdateTrueDropsAssignedKey);
        rec.borrow_mut().fields = old.into();
        Ok(true)
    }

    /// The page side of the measured cells: an action of a List or NavigatePage without a host, on a stored row with nothing
    /// to save, where neither the page nor the table has code that a write of the row would run.
    fn assigned_key_page_measured(&mut self, st: &St) -> bool {
        let (object, on_row) = {
            let s = st.borrow();
            (
                s.object as usize,
                s.running_action.is_some() && s.cursor == Cursor::Row && !s.draft && !s.dirty && s.host.is_none(),
            )
        };
        if !on_row
            || !matches!(
                self.engine.object_facts[object].page_type,
                Some(PageType::List | PageType::NavigatePage)
            )
            || !self.unextended_unsubscribed(st)
            || self.declares(st, "onmodifyrecord")
        {
            return false;
        }
        let table = self.page_rec(st).borrow().table as usize;
        let engine = self.engine();
        engine.program.objects[table]
            .table
            .as_ref()
            .is_some_and(|t| t.extensions.is_empty())
            && !engine.events.any_subscriber_of(table)
            && self.no_save_trigger(st)
    }
}

/// Whether `rec` differs from `xrec` in at least one field, and only in fields of the primary key.
fn differs_in_key_only(rec: &[Value], xrec: &[Value], key: &[usize]) -> bool {
    let differing: Vec<usize> = (0..rec.len().min(xrec.len()))
        .filter(|&i| !Session::same_values(&rec[i..=i], &xrec[i..=i]))
        .collect();
    rec.len() == xrec.len() && !differing.is_empty() && differing.iter().all(|i| key.contains(i))
}
