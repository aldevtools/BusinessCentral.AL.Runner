//! The frozen page: it refused a move off its changed row ([`Session::holds_refused_row`]). One rule: the page exchanges nothing
//! with its data until an update that its own code asked for is done. A step of the test gets its answer from the held row, and
//! `CurrPage.Close` does nothing. What the code of a control trigger asks for:
//! - `SaveRecord`, `Update()` and `Update(true)` store the row at once, whether it changed or not;
//! - every `Update` also asks for a read of the row. That read waits for the next step of the test, which still gets the answer
//!   of the frozen page; after the read the page is a normal page again.

use super::*;
use al_builtins::record_op::RecordOp;

impl Session {
    /// `CurrPage.SaveRecord` and `CurrPage.Update` in the code of a frozen page; `None`: no frozen page, or an `Update` in an
    /// order that no cell has. Such an `Update` keeps the answer of a page that is not frozen.
    pub(in crate::pages) fn save_or_update_on_frozen_page(
        &mut self,
        st: &St,
        op: PageOp,
        save: bool,
    ) -> Result<Option<Value>, Signal> {
        if !Self::holds_refused_row(st) {
            return Ok(None);
        }
        if op != PageOp::PageSaveRecord && !self.order_measured(st) && !self.turned_order_measured(st) {
            let mut s = st.borrow_mut();
            s.changed_row = None;
            s.save_aborted = true;
            return Ok(None);
        }
        assume(Assumption::PageKeepsRowOfControlTrigger);
        if save {
            self.save_frozen_row(st)?;
        }
        if let Some(h) = st.borrow_mut().changed_row.as_mut() {
            h.page_saved |= save;
            h.update_asked |= op != PageOp::PageSaveRecord;
        }
        Ok(Some(Value::Null))
    }

    /// Whether the cells have the order of the rows, for the move a page refuses and for the read after an `Update`: the primary
    /// key, ascending, or another key, ascending, on a List over temporary rows whose row trigger is OnAfterGetRecord (Q_cA_U_N).
    /// The second question is needed too: the test can turn the order of a frozen page.
    pub(super) fn order_measured(&self, st: &St) -> bool {
        let rec = self.page_rec(st);
        let r = rec.borrow();
        Self::in_primary_key_ascending(&r)
            || r.temporary && r.ascending && !r.marked_only && self.is_list_with_get_record_alone(st)
    }

    /// Whether the cells have an `Update` after the test turned the order of a frozen page: the primary key, descending, over
    /// temporary rows, on a Card or on a List whose row trigger is OnAfterGetRecord
    /// (corpus-pr3253:"LT FZU Tests"/A_Z_U_N, G_Z_U_N).
    fn turned_order_measured(&self, st: &St) -> bool {
        let rec = self.page_rec(st);
        let mut turned = rec.borrow().working_copy();
        let descending = !turned.ascending;
        turned.ascending = true;
        descending
            && turned.temporary
            && Self::in_primary_key_ascending(&turned)
            && (!self.is_list_page(st) || self.is_list_with_get_record_alone(st))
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
        if temporary && self.stored_row(&rec)?.is_none() {
            // OnInsertRecord of the page or an extension; BelowxRec is Yes on a List. After No nothing is stored.
            let below = Value::Boolean(self.is_list_page(st));
            if self.page_trigger_answer(st, INSERT, vec![below])? != Some(false) {
                self.record_op(RecordOp::Insert, &rec, &mut [Value::Boolean(true)])?;
            }
            return Ok(());
        }
        let has_parts = !st.borrow().parts.is_empty() || !st.borrow().hidden_parts.is_empty();
        if has_parts
            && !temporary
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
        // corpus-pr3253:"LT FZU Tests"/G_LK_U; G_LK_S and G_AE_F read nothing here.
        if m == PageMethod::Lookup && asked {
            self.read_frozen_row(st)?;
        }
        // Only the row itself, not the other rows of a list: corpus-pr3253:"LT FZU Tests"/G_AE_S, A_AE_S.
        if m == PageMethod::AssistEdit && saved {
            self.read_frozen_row_alone(st)?;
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
            if m == PageMethod::Ascending && self.turns_database_list(st, args)? {
                Self::forget_changed_row(st);
                return Ok(None);
            }
            return self.step_on_refused_row(st, op, recv, args);
        }
        // Last on a list longer than one load reads the last rows first, in an order that is not built: main's refusal stays.
        if m == PageMethod::Last && self.is_list_with_get_record_alone(st) {
            let rec = self.page_rec(st);
            if exceeds_a_load(self.view_rows(&rec, load_size() + 1)?.len()) {
                st.borrow_mut().save_aborted = true;
                return self.move_after_refused_save(st, m);
            }
        }
        // A control trigger, an action and OK run on the page after the read; New leaves the read waiting. SetFilter sets the
        // filter before the read (`frozen_page_took_filter`).
        if m == PageMethod::SetFilter {
            return Ok(None);
        }
        let on_page = match recv {
            Some(Value::TestControl(c)) => match (&control_of(c).target, m) {
                (_, PageMethod::DrillDown | PageMethod::AssistEdit | PageMethod::Lookup)
                | (state::ControlTarget::Control(_), PageMethod::Invoke) => Some(true),
                (state::ControlTarget::BuiltIn(name), PageMethod::Invoke) if name.as_str() == "OK" => Some(false),
                _ => None,
            },
            _ => None,
        };
        if m == PageMethod::New {
            return self.step_on_refused_row(st, op, recv, args);
        }
        if let Some(declared) = on_page {
            if declared && m == PageMethod::Invoke && self.gone_row_read_by_extension(st)? {
                return unsupported(temp_list_gone_row::GONE_ROW);
            }
            self.read_frozen_row(st)?;
            self.step_after_frozen_list_read(st, op, declared)?;
            return Ok(None);
        }
        if let Some(key) = self.gate_read(|s| s.later_row_of_search(st, m, args))? {
            self.read_frozen_row(st)?;
            if self.is_list_page(st) {
                return self.page_go_to_key(st, &mut key.clone()).map(Some);
            }
            while !self.is_held_key(st, &key)? {
                if !matches!(self.page_move(st, PageMethod::Next)?, Value::Boolean(true)) {
                    return self.held_row_found(false).map(Some);
                }
            }
            return Ok(Some(Value::Boolean(true)));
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
            let missed = matches!(answer, Ok(Some(Value::Boolean(false))) | Err(_));
            if missed
                && matches!(
                    m,
                    PageMethod::GoToKey | PageMethod::GoToRecord | PageMethod::FindFirstField
                )
                && !self.is_list_page(st)
            {
                self.walk_rows_back_to_this(st)?;
            }
        }
        answer
    }

    /// Whether `Ascending` turns the rows of a List over a database table that run OnAfterGetRecord. BC keeps the page frozen and
    /// its next Update reads in the turned order (corpus-pr3253:"LT FZU Tests"/D_Z_U_N, D_Z_F_N): not built, so the page does
    /// what main does from there.
    fn turns_database_list(&self, st: &St, args: &[Value]) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let r = rec.borrow();
        let turns = match args {
            [up] => ops::truthy(up)? != r.ascending,
            _ => false,
        };
        Ok(turns && !r.temporary && self.is_list_with_get_record_alone(st))
    }

    /// A temporary list whose held row is gone and whose OnAfterGetRecord only an extension has: no cell has an action there, so
    /// main's refusal stays.
    fn gone_row_read_by_extension(&mut self, st: &St) -> Result<bool, Signal> {
        const GET: &str = "onaftergetrecord";
        let rec = self.page_rec(st);
        let by_extension =
            rec.borrow().temporary && self.is_list_page(st) && !self.declares(st, GET) && self.ext_declares(st, &[GET]);
        Ok(by_extension && self.gate_read(|s| s.stored_row(&rec))?.is_none())
    }

    /// A search on a Card that finds no later row goes through every row: on to the last one, then from the first one back to
    /// the row it stands on. It answers No, also when it came past the row it looks for.
    fn walk_rows_back_to_this(&mut self, st: &St) -> Result<(), Signal> {
        let key = self.row_key(&self.page_rec(st))?;
        while matches!(self.page_move(st, PageMethod::Next)?, Value::Boolean(true)) {}
        self.page_move(st, PageMethod::First)?;
        while !self.is_held_key(st, &key)? && matches!(self.page_move(st, PageMethod::Next)?, Value::Boolean(true)) {}
        Ok(())
    }

    /// The key of the row after the held one that GoToKey, GoToRecord or FindFirstField looks for; `None`: another step, the
    /// held row, or no later row. FindFirstField compares the field the control shows.
    fn later_row_of_search(&mut self, st: &St, m: PageMethod, args: &[Value]) -> Result<Option<Vec<Value>>, Signal> {
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        let (positions, wanted) = match (m, args) {
            (PageMethod::GoToKey, key) => (None, key.to_vec()),
            (PageMethod::GoToRecord, [Value::Record(r), ..]) => (None, table.primary_key(&r.borrow().fields)),
            (PageMethod::FindFirstField, [Value::TestControl(c), wanted]) => {
                let state::ControlTarget::Control(idx) = control_of(c).target else {
                    return Ok(None);
                };
                let al_ir::Binding::Field(pos) = page_of(&self.engine(), st).controls[idx].binding else {
                    return Ok(None);
                };
                if self.shown_row_matches(st, args)? != Some(false) {
                    return Ok(None);
                }
                (Some(pos), vec![wanted.clone()])
            }
            _ => return Ok(None),
        };
        let probe = Rc::new(RefCell::new(rec.borrow().working_copy()));
        loop {
            self.ret_used = true;
            let moved = self.record_op(RecordOp::Next, &probe, &mut [Value::Integer(1)])?;
            if !matches!(moved, Value::Integer(n) if n != 0) {
                return Ok(None);
            }
            let fields = probe.borrow().fields.to_vec();
            let key = table.primary_key(&fields);
            let found = match positions {
                Some(pos) => Self::variant_matches(&fields[pos], &wanted[0]),
                None => Self::same_key(&key, &wanted),
            };
            if found {
                return Ok(Some(key));
            }
        }
    }

    /// The test set a filter while an `Update` waits for its read: the page reads its rows in the new view and stays on the held
    /// row. `false`: the new view does not hold the row, and the page lands as a normal page does.
    pub(in crate::pages) fn frozen_page_took_filter(&mut self, st: &St) -> Result<bool, Signal> {
        if !Self::holds_refused_row(st) {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        let key = self.row_key(&rec)?;
        let stored = self.gate_read(|s| s.stored_row(&rec))?.is_some();
        if stored && self.gate_read(|s| s.row_in_view(&rec, &key))?.is_none() {
            let list_read = self.is_list_with_get_record_alone(st);
            let mut s = st.borrow_mut();
            s.save_aborted = s.changed_row.take().is_some_and(|h| h.moves_unmeasured);
            s.dirty = false;
            s.client_arrival.frozen_list_read = list_read;
            return Ok(false);
        }
        self.read_frozen_row(st)?;
        Ok(true)
    }

    /// A step of the test on a list that [`Self::read_frozen_row`] read again. An action reads the current row once more first,
    /// as after a GoToKey (`PageState::after_goto`); OnDrillDown and Close do it when OnAfterGetRecord last ran for another row.
    /// That lasts over the moves, a GoToKey and the action itself, where the mark of a GoToKey ends with the next move.
    pub(super) fn step_after_frozen_list_read(&mut self, st: &St, op: PageOp, declared: bool) -> Result<(), Signal> {
        if !st.borrow().client_arrival.frozen_list_read {
            return Ok(());
        }
        st.borrow_mut().after_goto.take();
        let rec = self.page_rec(st);
        match op.method() {
            PageMethod::First | PageMethod::Last | PageMethod::Next | PageMethod::Previous | PageMethod::GoToKey => {}
            m if reads_row(m) => {}
            PageMethod::Invoke if declared => st.borrow_mut().after_goto.moved(true),
            PageMethod::Close | PageMethod::DrillDown if self.gate_read(|s| s.holds_read_row(st, &rec))? => {}
            PageMethod::Close => st.borrow_mut().after_goto.moved(true),
            PageMethod::DrillDown => self.populate_current(st)?,
            _ => st.borrow_mut().client_arrival.frozen_list_read = false,
        }
        Ok(())
    }

    /// Whether the rows of a list that is read again run OnAfterGetRecord: the page's own, and after the read of a frozen list
    /// also one that only an extension has.
    pub(in crate::pages) fn list_read_runs_get_record(&self, st: &St) -> bool {
        const GET: &str = "onaftergetrecord";
        self.declares(st, GET) || st.borrow().client_arrival.frozen_list_read && self.ext_declares(st, &[GET])
    }

    /// A list whose rows run OnAfterGetRecord, of the page or an extension, and whose page has no OnAfterGetCurrRecord.
    fn is_list_with_get_record_alone(&self, st: &St) -> bool {
        const GET: &str = "onaftergetrecord";
        self.is_list_page(st)
            && (self.declares(st, GET) || self.ext_declares(st, &[GET]))
            && !self.declares(st, "onaftergetcurrrecord")
    }

    /// The read at the end of an OnAssistEdit that saved: the stored row alone. The page is a normal page after it.
    fn read_frozen_row_alone(&mut self, st: &St) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        if !self.is_list_page(st) || self.stored_row(&rec)?.is_none() {
            return self.read_frozen_row(st);
        }
        let list_read = self.is_list_with_get_record_alone(st);
        assume(Assumption::PageKeepsRowOfControlTrigger);
        {
            let mut s = st.borrow_mut();
            s.save_aborted = s.changed_row.take().is_some_and(|h| h.moves_unmeasured);
            s.dirty = false;
            s.client_arrival.frozen_list_read = list_read;
        }
        self.populate_current(st)
    }

    /// The read that `CurrPage.Update` asked for: the page is a normal page after it. A database row that the trigger deleted is
    /// not read on a Card, and the page stays frozen (corpus-pr3253:"LT FZU Tests"/B_cD_F); a List goes to the row after it
    /// (D_cD_F). A Card over temporary rows does not see what another variable stored.
    fn read_frozen_row(&mut self, st: &St) -> Result<(), Signal> {
        assume(Assumption::PageKeepsRowOfControlTrigger);
        let rec = self.page_rec(st);
        let now = self.stored_row(&rec)?;
        let temporary = rec.borrow().temporary;
        let then = (st.borrow().changed_row.as_ref()).and_then(|h| h.stored.clone());
        if !temporary && now.is_none() && then.is_some() && !self.is_list_page(st) {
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
        // A list with OnAfterGetRecord alone reads the rows from the held one on, then those before it.
        if self.is_list_with_get_record_alone(st) && self.stored_row(&rec)?.is_some() {
            let key = self.row_key(&rec)?;
            let other_key = rec.borrow().ascending && !Self::in_primary_key_ascending(&rec.borrow());
            if other_key {
                self.populate_current(st)?;
            }
            st.borrow_mut().client_arrival.frozen_list_read = true;
            self.read_list_again_from_row_in_view(st, &rec, &key, false)?;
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
