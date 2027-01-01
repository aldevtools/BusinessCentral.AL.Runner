//! The frozen page: it refused a move off its changed row ([`Session::holds_refused_row`]). One rule: the page exchanges nothing
//! with its data until an update that its own code asked for is done. A step of the test gets its answer from the held row, and
//! `CurrPage.Close` does nothing. What the code of a control trigger asks for:
//! - `SaveRecord`, `Update()` and `Update(true)` store the row at once, whether it changed or not;
//! - every `Update` also asks for a read of the row. That read waits for the next step of the test, which still gets the answer
//!   of the frozen page; after the read the page is a normal page again.

use super::*;
use crate::pages::filter::field_arg;
use al_builtins::builtin_id::{BuiltinId, ids};
use al_builtins::record_op::RecordOp;

const SAVES: [BuiltinId; 2] = [ids::PAGE_SAVERECORD_1, ids::PAGE_UPDATE_1];

/// A routine and the place that is the page's Rec in it: (object, routine, place).
type RecIn = (usize, usize, ir::Place);

/// Whether `body`, the routine `at`, sets an order on Rec, or hands Rec to code that this does not follow (`Run`,
/// `RecordRef.SetTable`). The routines that get Rec by `var` or run on it are added to `next`.
fn sets_order_or_hands_on(objects: &ir::Objects, body: &[ir::Stmt], at: &RecIn, next: &mut Vec<RecIn>) -> bool {
    const ORDERS: [BuiltinId; 4] = [
        ids::RECORD_SETCURRENTKEY_1,
        ids::RECORD_ASCENDING_1,
        ids::RECORD_SETVIEW_1,
        ids::RECORD_COPY_1,
    ];
    let place = &at.2;
    let is_rec = |a: &ir::Arg| matches!(a, ir::Arg::Ref(p) | ir::Arg::Value(ir::Expr::Load(p)) if p == place);
    let hand_on = |o: usize, r: usize, args: &[ir::Arg], next: &mut Vec<RecIn>| {
        let by_var = (0..args.len()).filter(|&i| matches!(&args[i], ir::Arg::Ref(p) if p == place));
        next.extend(by_var.map(|i| (o, r, ir::Place::Local(i))));
    };
    let mut found = false;
    al_ir::types::for_each_expr_post(body, &mut |e| match e {
        ir::Expr::Builtin { id, receiver, args, .. } => {
            found |= ORDERS.contains(id) && receiver.as_deref().is_some_and(is_rec);
            found |= matches!(id.method(), "Run" | "RunModal" | "SetTable") && args.iter().any(is_rec);
        }
        ir::Expr::Call {
            object,
            routine,
            instance,
            args,
            ..
        } => {
            // A procedure of the table: on Rec, or on the running record in code of the table.
            let on_rec = match instance.as_deref() {
                Some(ir::Expr::Load(p)) => p == place,
                None => objects[at.0].kind != ir::ObjKind::Page && matches!(place, ir::Place::Global(_)),
                _ => false,
            };
            if let Some(slot) = objects[*object].rec_slot.filter(|_| on_rec) {
                next.push((*object, *routine, ir::Place::Global(slot)));
            }
            hand_on(*object, *routine, args, next);
        }
        ir::Expr::InterfaceCall { targets, args, .. } => {
            targets.iter().for_each(|&(o, r)| hand_on(o, r, args, next));
        }
        _ => {}
    });
    found
}

impl Session {
    /// `CurrPage.SaveRecord` and `CurrPage.Update` in the code of a frozen page; `None`: no frozen page.
    pub(in crate::pages) fn save_or_update_on_frozen_page(
        &mut self,
        st: &St,
        op: PageOp,
        save: bool,
    ) -> Result<Option<Value>, Signal> {
        if !Self::holds_refused_row(st) {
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

    /// The one question before a page freezes: whether the cells have the page. Rows in the primary key, ascending, and no code
    /// that sets an order later ([`Self::code_sets_order`]). When code of the page or of an extension can save or update a
    /// frozen page, only a page without an extension over temporary rows, with OnAfterGetRecord and without
    /// OnAfterGetCurrRecord and OnInsertRecord: a Card (corpus-pr3253:"LT FZU Tests"/A_Z_U_N) or a List
    /// (corpus-pr3253:"LT FZU Tests"/G_Z_U_N). Every other page takes the path of a page without this rule.
    pub(super) fn freeze_measured(&self, st: &St) -> bool {
        let rec = self.page_rec(st);
        let temporary = rec.borrow().temporary;
        Self::in_primary_key_ascending(&rec.borrow())
            && (!self.page_code_calls(st, &SAVES)
                || temporary
                    && self.declares(st, "onaftergetrecord")
                    && !self.declares(st, "onaftergetcurrrecord")
                    && !self.declares(st, "oninsertrecord")
                    && page_of(&self.engine(), st).extensions.is_empty())
            && !self.code_sets_order(st)
    }

    /// Whether a routine of the page or of an extension of it calls one of `wanted`.
    fn page_code_calls(&self, st: &St, wanted: &[BuiltinId]) -> bool {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let extensions = page_of(&engine, st).extensions.iter().copied();
        std::iter::once(object)
            .chain(extensions)
            .any(|o| (0..engine.program.objects[o].routines.len()).any(|r| Self::routine_calls(&engine, o, r, wanted)))
    }

    /// Whether code that runs after the page opened can set an order on Rec: a routine of the page or of an extension, a trigger
    /// of the table or of an extension of it, or a procedure that gets Rec from one of them by `var` or runs on it, at any
    /// depth. An order on another record does not count. Not followed: subscribers of the database and page events.
    fn code_sets_order(&self, st: &St) -> bool {
        let engine = self.engine();
        let objects = &engine.program.objects;
        let page = st.borrow().object as usize;
        let Some(rec) = objects[page].rec_slot else {
            return false;
        };
        let mut next: Vec<RecIn> = Vec::new();
        let mut start = |o: usize, place: ir::Place, runs: &dyn Fn(&ir::Routine) -> bool| {
            let routines = objects[o].routines.iter().enumerate().filter(|(_, r)| runs(r));
            next.extend(routines.map(|(r, _)| (o, r, place.clone())));
        };
        // The order that OnOpenPage leaves is on Rec when this is asked.
        let after_open = |r: &ir::Routine| !r.name.eq_ignore_ascii_case("OnOpenPage");
        start(page, ir::Place::Global(rec), &after_open);
        for &o in &page_of(&engine, st).extensions {
            start(o, ir::Place::BaseGlobal(rec), &after_open);
        }
        let table = self.page_rec(st).borrow().table as usize;
        if let Some(table) = &engine.tables[table] {
            let table = table.object as usize;
            let extensions = objects[table].table.iter().flat_map(|t| t.extensions.iter().copied());
            for o in std::iter::once(table).chain(extensions) {
                if let Some(slot) = objects[o].rec_slot {
                    start(o, ir::Place::Global(slot), &|r| r.is_trigger);
                }
            }
        }
        let mut seen = Vec::new();
        while let Some(at) = next.pop() {
            // An interface default body (`walk::DEFAULT_BODY`) has no routine of its own: not followed.
            let Some(routine) = objects[at.0].routines.get(at.1).filter(|_| !seen.contains(&at)) else {
                continue;
            };
            // An event that gets Rec: its subscribers are not followed, so it counts as an order.
            let event = matches!(at.2, ir::Place::Local(_))
                && routine.attributes.iter().any(|a| ir::is_event_attribute(&a.name));
            if event || sets_order_or_hands_on(objects, routine.body.stmts(), &at, &mut next) {
                return true;
            }
            seen.push(at);
        }
        false
    }

    /// Whether the test sets a key other than the primary one, which no cell has on a frozen page (the primary key:
    /// corpus-pr3198:"LT CRN Tests"/AR_Ref_Key). The row is let go and the step runs as without this rule.
    fn test_sets_another_key(&self, st: &St, m: PageMethod, args: &[Value]) -> Result<bool, Signal> {
        if m != PageMethod::SetCurrentKey || args.is_empty() {
            return Ok(false);
        }
        let table = self.table(&self.page_rec(st))?;
        let wanted = (0..args.len())
            .map(|i| field_arg(args, i))
            .collect::<Result<Vec<_>, _>>()?;
        Ok(self.first_key_starting_with(table.object, &table.keys, &wanted) != Some(0))
    }

    /// Stores the row and runs OnModifyRecord of the page and its extensions, although ModifyAllowed is false. A row that the
    /// trigger deleted is inserted again.
    fn save_frozen_row(&mut self, st: &St) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        st.borrow_mut().dirty = false;
        const INSERT: &str = "oninsertrecord";
        if self.stored_row(&rec)?.is_none() {
            // OnInsertRecord of the page or an extension; BelowxRec is Yes on a List. After No nothing is stored.
            let below = Value::Boolean(self.is_list_page(st));
            if self.page_trigger_answer(st, INSERT, vec![below])? != Some(false) {
                self.record_op(RecordOp::Insert, &rec, &mut [Value::Boolean(true)])?;
            }
            return Ok(());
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
        if self.test_sets_another_key(st, m, args)? {
            if (st.borrow().changed_row.as_ref()).is_some_and(|h| h.refuses_other_steps) {
                return unsupported(modify_denied::DRILL_DOWN_UNSAVED);
            }
            Self::forget_changed_row(st);
            return Ok(None);
        }
        let asked = (st.borrow().changed_row.as_ref()).is_some_and(|h| h.update_asked);
        if !asked {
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
            s.changed_row = None;
            s.save_aborted = false;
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
            s.changed_row = None;
            s.save_aborted = false;
            s.dirty = false;
            s.client_arrival.frozen_list_read = list_read;
        }
        self.populate_current(st)
    }

    /// The read that `CurrPage.Update` asked for: the page is a normal page after it. A Card does not see what another
    /// variable stored.
    fn read_frozen_row(&mut self, st: &St) -> Result<(), Signal> {
        assume(Assumption::PageKeepsRowOfControlTrigger);
        let rec = self.page_rec(st);
        let now = self.stored_row(&rec)?;
        let then = (st.borrow().changed_row.as_ref()).and_then(|h| h.stored.clone());
        // The row is gone: the page goes to the row after it.
        if now.is_none()
            && let Some(near) = self.nearest_row(&rec)?
        {
            rec.borrow_mut().fields = near.borrow().fields.clone();
        }
        {
            let mut s = st.borrow_mut();
            s.changed_row = None;
            s.save_aborted = false;
            s.dirty = false;
            s.refresh.ask_by_update(false);
        }
        // A list with OnAfterGetRecord alone reads the rows from the held one on, then those before it.
        if self.is_list_with_get_record_alone(st) && self.stored_row(&rec)?.is_some() {
            let key = self.row_key(&rec)?;
            st.borrow_mut().client_arrival.frozen_list_read = true;
            self.read_list_again_from_row_in_view(st, &rec, &key, false)?;
        }
        self.run_refresh(st)?;
        if let (Some(now), Some(then)) = (now, then)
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
