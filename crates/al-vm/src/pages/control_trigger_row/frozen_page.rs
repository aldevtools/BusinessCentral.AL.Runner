//! The frozen page: it refused a move off its changed row ([`Session::holds_refused_row`]). One rule: the page exchanges nothing
//! with its data until an update that its own code asked for is done. A step of the test gets its answer from the held row, and
//! `CurrPage.Close` does nothing. What the code of a control trigger asks for:
//! - `SaveRecord`, `Update()` and `Update(true)` store the row at once, whether it changed or not;
//! - every `Update` also asks for a read of the row. That read waits for the next step of the test, which still gets the answer
//!   of the frozen page; after the read the page is a normal page again.

use super::*;
use al_builtins::record_op::RecordOp;

impl Session {
    /// `CurrPage.SaveRecord` and `CurrPage.Update` in the code of a frozen page.
    pub(in crate::pages) fn save_or_update_on_frozen_page(
        &mut self,
        st: &St,
        op: PageOp,
        save: bool,
    ) -> Result<Value, Signal> {
        assume(Assumption::PageKeepsRowOfControlTrigger);
        if save {
            self.save_frozen_row(st)?;
        }
        if let Some(h) = st.borrow_mut().changed_row.as_mut() {
            h.page_saved |= save;
            h.update_asked |= op != PageOp::PageSaveRecord;
        }
        Ok(Value::Null)
    }

    /// Stores the row and runs OnModifyRecord of the page and its extensions, although ModifyAllowed is false. A temporary row
    /// that the trigger deleted is inserted again. A database row that the trigger renamed is not stored: the page goes back
    /// to the row it held.
    fn save_frozen_row(&mut self, st: &St) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        st.borrow_mut().dirty = false;
        let held = (st.borrow().changed_row.as_ref()).map(|h| h.fields.clone());
        let temporary = rec.borrow().temporary;
        if let Some(held) = held.filter(|_| !temporary) {
            let table = self.table(&rec)?;
            if !Self::same_key(&table.primary_key(&held), &self.row_key(&rec)?) {
                rec.borrow_mut().fields = held.into();
                return Ok(());
            }
        }
        const INSERT: &str = "oninsertrecord";
        if temporary
            && self.stored_row(&rec)?.is_none()
            && !self.declares(st, INSERT)
            && !self.ext_declares(st, &[INSERT])
        {
            self.record_op(RecordOp::Insert, &rec, &mut [Value::Boolean(true)])?;
            return Ok(());
        }
        let has_parts = !st.borrow().parts.is_empty() || !st.borrow().hidden_parts.is_empty();
        if has_parts
            && let Some(stored) = self.gate_read(|s| s.stored_row(&rec))?
            && let Some(h) = st.borrow_mut().changed_row.as_mut()
            && (h.stored.as_ref()).is_some_and(|then| Self::same_but_unwritten_blobs(then, &stored))
        {
            h.moves_unmeasured |= !Self::same_but_unwritten_blobs(&stored, &rec.borrow().fields);
        }
        let keep = self.with_modify_record_xrec(st, |s| s.page_trigger_answer(st, MODIFY, vec![]))?;
        if keep != Some(false) {
            self.reset_table_globals(&rec)?;
            self.modify_page_row(st, &rec, false)?;
        }
        st.borrow_mut().dirty = false;
        Ok(())
    }

    /// The control trigger of `m` ended on a frozen page. OnAssistEdit that saved and OnLookup that updated read the row now;
    /// any other trigger leaves the page frozen.
    pub(super) fn trigger_ended_on_frozen_page(
        &mut self,
        st: &St,
        own_modify: bool,
        m: PageMethod,
    ) -> Result<bool, Signal> {
        let Some((saved, asked)) = (st.borrow().changed_row.as_ref()).map(|h| (h.page_saved, h.update_asked)) else {
            return Ok(false);
        };
        let stored = match own_modify || saved {
            true => Some(self.stored_row(&self.page_rec(st))?),
            false => None,
        };
        if let Some(h) = st.borrow_mut().changed_row.as_mut() {
            h.page_saved = false;
            if let Some(stored) = stored {
                h.stored = stored;
            }
        }
        if m == PageMethod::AssistEdit && saved || m == PageMethod::Lookup && asked {
            self.read_frozen_row(st)?;
        }
        Ok(Self::holds_refused_row(st))
    }

    /// A step of the test on a frozen page: its answer, and then the read that an `Update` asked for. A control trigger runs
    /// after that read. `Ascending` with the value it has already reads nothing.
    pub(super) fn step_on_frozen_page(
        &mut self,
        st: &St,
        op: PageOp,
        recv: Option<&Value>,
        args: &[Value],
    ) -> Result<Option<Value>, Signal> {
        let m = op.method();
        let (asked, unmeasured) =
            (st.borrow().changed_row.as_ref()).map_or((false, false), |h| (h.update_asked, h.moves_unmeasured));
        // After such a save BC reads the row of a page with parts again, and how often is not measured: main's refusal stays.
        if unmeasured && matches!(m, PageMethod::First | PageMethod::Last | PageMethod::Previous) {
            st.borrow_mut().save_aborted = true;
            return self.move_after_refused_save(st, m);
        }
        if !asked {
            return self.step_on_refused_row(st, op, recv, args);
        }
        // A control trigger, an action, OK and SetFilter run on the page after the read; New leaves the read waiting.
        let on_page = match recv {
            Some(Value::TestControl(c)) => match (&control_of(c).target, m) {
                (_, PageMethod::DrillDown | PageMethod::AssistEdit | PageMethod::Lookup | PageMethod::SetFilter)
                | (state::ControlTarget::Control(_), PageMethod::Invoke) => true,
                (state::ControlTarget::BuiltIn(name), PageMethod::Invoke) => name.as_str() == "OK",
                _ => false,
            },
            _ => false,
        };
        if m == PageMethod::New {
            return self.step_on_refused_row(st, op, recv, args);
        }
        if on_page {
            self.read_frozen_row(st)?;
            return Ok(None);
        }
        let rec = self.page_rec(st);
        let ascending = rec.borrow().ascending;
        let answer = self.step_on_refused_row(st, op, recv, args);
        let reads = match &answer {
            Ok(Some(_)) => m != PageMethod::Ascending || rec.borrow().ascending != ascending,
            Ok(None) => false,
            Err(_) => true,
        };
        if reads {
            self.read_frozen_row(st)?;
        }
        answer
    }

    /// The read that `CurrPage.Update` asked for: the page is a normal page after it. A database row that the trigger deleted is
    /// not read, and the page stays frozen. A Card over temporary rows does not see what another variable stored.
    fn read_frozen_row(&mut self, st: &St) -> Result<(), Signal> {
        assume(Assumption::PageKeepsRowOfControlTrigger);
        let rec = self.page_rec(st);
        let now = self.stored_row(&rec)?;
        let temporary = rec.borrow().temporary;
        let then = (st.borrow().changed_row.as_ref()).and_then(|h| h.stored.clone());
        if !temporary && now.is_none() && then.is_some() {
            return Ok(());
        }
        // The row is gone: the page goes to the row after it.
        if now.is_none()
            && let Some(near) = self.nearest_row(&rec)?
        {
            rec.borrow_mut().fields = near.borrow().fields.clone();
        }
        {
            let mut s = st.borrow_mut();
            s.save_aborted = s.changed_row.take().is_some_and(|h| h.moves_unmeasured);
            s.dirty = false;
            s.refresh.ask_by_update(false);
        }
        self.run_refresh(st)?;
        if let (Some(now), Some(then)) = (now, then)
            && temporary
            && !self.is_list_page(st)
            && Self::same_key(
                &self.table(&rec)?.primary_key(&now),
                &self.table(&rec)?.primary_key(&then),
            )
            && !Self::same_but_unwritten_blobs(&now, &then)
        {
            rec.borrow_mut().fields = then.into();
        }
        Ok(())
    }
}
