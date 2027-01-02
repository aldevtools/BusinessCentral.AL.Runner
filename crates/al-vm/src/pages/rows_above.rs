//! The rows above the row a list opened on (`read_rows_above_the_moved_rec`, `fill_temp_list_from_rec`).

use super::pinned_shape::TestCall;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;
use al_builtins::record_op::RecordOp;
use std::cell::Cell;

impl Session {
    /// The open read of a plain list (no OnFindRecord or OnNextRecord) that opens on the row its OnOpenPage left Rec on, after the
    /// rows from it on are read: the client steps back from that row and reads each row above it up to the first of the view,
    /// then reads the row again; the rows it holds then start at the first row of the view (corpus
    /// pages/onopenpage-moves-rec/QrMovedTests.al:292 QR_List_OpenView_Get `O:C;R:C;R:D;R:C;R:B;R:A;R:C;R:C;C:C;`, :305
    /// _FindLast `O:D;R:D;R:C;R:B;R:A;R:D;R:D;C:D;`, :318 _FindFirstNext `O:B;R:B;R:C;R:D;R:B;R:A;R:B;R:B;C:B;`, :331
    /// _SetRangeFindLast `O:D;R:D;R:C;R:B;R:D;R:D;C:D;`, :370 _GetThenFilterExcludes `O:C;R:B;R:A;R:B;R:B;C:B;`): the row is read
    /// again before the step back only when rows followed it. Pinned for a view that ends inside the window, with rows above
    /// the row, on a page of its own; more rows than a window holds are refused.
    ///
    /// With more rows the client reads at most a window of 20 rows from the row on, and steps back over at most 20 rows above
    /// it (pages/long-list-open/Y37LongListTests.al:101 Get(25) of 30 `R:25..R:30;R:25;R:24..R:5;R:25;R:25;C:25`, :141
    /// FindLast, :180 a temporary list, :241 Get(5) `R:5..R:24;R:5;R:4..R:1;...`, :281 and :304 21 rows); `First` and `Last`
    /// then read on from the edge of the rows it holds (`PageState::moved_rec_open_partial`).
    pub(super) fn read_rows_above_the_moved_rec(
        &mut self,
        st: &St,
        start: Vec<Value>,
        end_reached: bool,
    ) -> Result<(), Signal> {
        if st.borrow().host.is_some() && !st.borrow().part_on_host_row {
            return unsupported("the open read of a part on the row its OnOpenPage left Rec on (not pinned)");
        }
        let rec = self.page_rec(st);
        if st.borrow().lookup_left.next_plain() {
            // The first row of the window once more, with no function control (Y26_ThreeLinkPlain_LookupRefresh `next log`).
            self.page_trigger_skipping_fn(st)?;
        }
        let mut above = Vec::new();
        let mut top_unread = false;
        while self.nav_next(st, -1)? {
            if is_a_load(above.len()) {
                top_unread = true;
                break;
            }
            let key = self.row_key(&rec)?;
            let stored = rec.borrow().fields.to_vec();
            self.populate_current(st)?;
            above.push(crate::pages::WindowRow {
                key,
                stored,
                shown: rec.borrow().fields.to_vec(),
            });
        }
        if above.is_empty() {
            return unsupported(
                "the open read of a list on the row its OnOpenPage left Rec on, which is the first of the view (not pinned)",
            );
        }
        self.ret_used = true;
        self.record_op(RecordOp::Get, &rec, &mut start.clone())?;
        let stored = rec.borrow().fields.clone();
        // The move back onto the row is the client's two reads of a row it holds: the first runs no function control
        // (Y15LookupThreeFieldLink.al:337 Y26_ThreeLinkCurr_LookupRefresh `next log`). A host without OnAfterGetCurrRecord
        // reads nothing here (:467 Y26_ThreeLinkPlain_LookupRefresh).
        if st.borrow().lookup_left.next_plain() {
            self.record_op(RecordOp::Get, &rec, &mut start.clone())?;
        } else if st.borrow().part_row_read_deferred {
            // A part on the row its OnOpenPage left Rec on: the read of the row after the rows above comes at its next
            // read or its host's close (probe PR 2119 pages/parts/PartOpenOnGetRowShapes.al
            // `OpenEdit_ListPlus_NoAsk_PlainPartGetDay2` `open` ends `P2;P1;`, `close` `P2;`).
        } else {
            self.populate_current_pair_first(st)?;
        }
        let shown = rec.borrow().fields.clone();
        above.reverse();
        let mut s = st.borrow_mut();
        if let Some(row) = s.window.first_mut() {
            row.stored = stored.into_vec();
            row.shown = shown.into_vec();
        }
        let forward = s.window.take();
        above.extend(forward);
        s.window.set_rows(above);
        s.moved_rec_open_partial = (s.window.holds_over_a_load()).then_some(UnreadEdges {
            above: top_unread,
            below: !end_reached,
            stood_first: false,
            above_read: false,
            go_to_record: false,
            row_one: false,
        });
        drop(s);
        Ok(())
    }

    /// A List over a temporary table that a test opens on the row OnOpenPage left Rec on (without OnFindRecord also the first of the view), after the rows from it on
    /// are read (assumption `temp-list-opens-from-rec`, al-runner issue 12438). Only the measured page shape: `Editable =
    /// false`, no SourceTableView but a `sorting` alone (that and a by-value Rec hand-on only with OnFindRecord), no tree repeater, part, page extension or event subscriber, OpenView,
    /// OnAfterGetRecord that sets neither Rec (a by-value hand-on to a codeunit procedure that only reads fields is no set) nor a header value, neither OnNextRecord nor OnAfterGetCurrRecord, primary key order and no filter.
    /// `SourceTableTemporary = true`, and an OnFindRecord only as `find_record_answers_as_find` reads it.
    pub(super) fn temp_list_opens_from_rec(&mut self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        let page = {
            let s = st.borrow();
            s.test_open_view() && s.parts.is_empty() && s.hidden_parts.is_empty() && s.host.is_none()
        } && self.engine.object_facts[object].page_type == Some(al_ir::PageType::List)
            && self.page_property_is(st, "editable", "false")
            && self.page_property_is(st, "sourcetabletemporary", "true")
            && (!self.declares(st, "onfindrecord") || self.find_record_answers_as_find(st))
            && self.source_table_view_only_sorts_by_primary_key(st)
            && self.unextended_unsubscribed(st)
            && self.declares(st, "onopenpage")
            && self.declares(st, "onaftergetrecord")
            && !self.declares(st, "onnextrecord")
            && !self.declares(st, "onaftergetcurrrecord")
            && !self.has_tree_repeater(st)
            && !self.row_trigger_sets(st, true)
            && (self.declares(st, "onfindrecord")
                || (!self.page_has_source_table_view(object) && !self.row_trigger_sets_rec_or_header_value(st)));
        let rec = self.page_rec(st);
        let r = rec.borrow();
        page && r.temporary && r.filters.is_empty() && Self::primary_key_view(&r)
    }

    /// At the open of a page of `temp_list_opens_from_rec` whose OnOpenPage left Rec on a stored row: note that row, for
    /// the open read. No later refill notes one.
    pub(super) fn note_temp_list_open(&mut self, st: &St) -> Result<bool, Signal> {
        if !self.temp_list_opens_from_rec(st) || !self.rec_on_a_stored_row(st)? {
            return Ok(false);
        }
        let key = self.row_key(&self.page_rec(st))?;
        st.borrow_mut().temp_list_open_row = Some(key);
        Ok(true)
    }

    /// Whether the open read on the row `start` is the noted one: OnFindRecord, if any, kept Rec there.
    pub(super) fn temp_list_open_read(&mut self, st: &St, start: &[Value]) -> bool {
        let noted = st.borrow_mut().temp_list_open_row.take();
        noted.is_some_and(|k| Self::same_key(&k, start)) && self.temp_list_opens_from_rec(st)
    }

    /// The open read of `temp_list_opens_from_rec`: the row is read again when rows followed it, then up to a window of
    /// rows above it, and nothing after them; the client holds them all and stands on the row (the probe's `*Open_*` cells,
    /// 1 to 30 rows).
    pub(super) fn fill_temp_list_from_rec(
        &mut self,
        st: &St,
        mut forward: Vec<crate::pages::WindowRow>,
        end_reached: bool,
    ) -> Result<(), Signal> {
        assume(Assumption::TempListOpensFromRec);
        let object = st.borrow().object as usize;
        if self.page_has_source_table_view(object) || self.row_trigger_sets_rec_or_header_value(st) {
            assume(Assumption::TestfilterFindTempListViewOrRecCopy);
        }
        let rec = self.page_rec(st);
        // A forward read that fills a block may still end on the last row of the view (the probe's
        // `*_25Rows_RecOnRow6_LastThenPrevious`: Last() reads nothing).
        let mut below = !end_reached;
        if below && let Some(last) = forward.last() {
            below = self.rows_past(&rec, last.stored.clone(), 1)?;
        }
        let mut start = self.table(&rec)?.primary_key(&forward[0].stored);
        self.ret_used = true;
        self.record_op(RecordOp::Get, &rec, &mut start)?;
        if forward.len() > 1 {
            self.populate_current(st)?;
            forward[0].shown = rec.borrow().fields.to_vec();
        }
        let mut above = Vec::new();
        let mut top_unread = false;
        while self.nav_next(st, -1)? {
            if is_a_load(above.len()) {
                top_unread = true;
                break;
            }
            let key = self.row_key(&rec)?;
            let stored = rec.borrow().fields.to_vec();
            self.populate_current(st)?;
            above.push(crate::pages::WindowRow {
                key,
                stored,
                shown: rec.borrow().fields.to_vec(),
            });
        }
        above.reverse();
        rec.borrow_mut().fields = forward[0].shown.clone().into();
        self.set_xrec_fields(st, forward[0].stored.clone());
        above.extend(forward);
        let finds = self.declares(st, "onfindrecord");
        let mut s = st.borrow_mut();
        s.window.set_rows(above);
        // From row 1 the window is one block, with rows left below (the probe's `*_45Rows_RecOnRow1_*`).
        s.moved_rec_open_partial = (below || s.window.holds_over_a_load()).then_some(UnreadEdges {
            above: top_unread,
            below,
            stood_first: true,
            above_read: false,
            go_to_record: false,
            row_one: !finds && !s.window.holds_over_a_load(),
        });
        Ok(())
    }

    /// A list without OnFindRecord that opened on row 1 with rows left below (`UnreadEdges::row_one`) is measured for First,
    /// Last, Next, Previous, value reads, the Visible, Enabled, Editable and Caption of a control, GoToKey, GoToRecord and an
    /// action of the page (the probe's `*_RecOnRow1_*`, `Call_*`, `Forget_*`, `Edge_*` and `LT TE Temp List Call Tests` cells).
    /// After any other test call the list runs as one without unread rows.
    pub(super) fn note_row_one_call(&mut self, st: &St, call: TestCall, control: Option<usize>) {
        use PageMethod as M;
        if !st.borrow().moved_rec_open_partial.is_some_and(|e| e.row_one) {
            return;
        }
        let action = match control.filter(|_| call == TestCall::Other(M::Invoke)) {
            // A read that fails leaves the action unmeasured; the action reads the same rows and raises it.
            Some(i) => self.row_one_action_measured(st, i).unwrap_or(false),
            None => false,
        };
        let mut s = st.borrow_mut();
        // Only an action that left Rec further down leaves such a list with rows unread above.
        let mut above = false;
        if let Some(e) = s.moved_rec_open_partial.as_mut() {
            e.go_to_record = call == TestCall::Page(M::GoToRecord);
            above = e.above;
        }
        let measured = match call {
            TestCall::Read => true,
            TestCall::Write(_) => false,
            TestCall::Page(m) | TestCall::Other(m) => match m {
                M::First | M::Last | M::Next | M::GoToKey | M::GoToRecord => true,
                // No cell runs Previous() over the rows such a read left unread.
                M::Previous => !above,
                M::Invoke => action,
                M::Visible | M::Enabled | M::Editable => true,
                // Right after the open a Caption read reads the next block (`A_65_Opened_Caption_*`), which is not served.
                M::Caption => s.window.holds_over_a_load(),
                M::AssertEquals
                | M::AsBoolean
                | M::AsDate
                | M::AsDateTime
                | M::AsDecimal
                | M::AsInteger
                | M::AsTime => true,
                _ => false,
            },
        };
        if !measured {
            s.moved_rec_open_partial = None;
        }
    }

    /// Whether action `idx` (an actionref is read as its target) is one the cells ran: of the page, with no RunObject and no
    /// extension trigger, whose OnAction only assigns variables, adds to a field of Rec, calls a codeunit with constants,
    /// and does `Rec.Get` of constants or `Rec.Modify()` (the probe's `A_*`, `B_*`, `D_*` and `Forget_*` cells), run where
    /// the cells ran it: with no more rows above than one load holds (after the open, and after 20 `Next()`).
    fn row_one_action_measured(&mut self, st: &St, idx: usize) -> Result<bool, Signal> {
        if !self.row_one_action_body(st, idx) {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        let from = self.row_key(&rec)?;
        let most = load_size() as i32;
        Ok(self.steps_taken(&rec, from, -(most + 1))? <= most)
    }

    /// Whether the OnAction of action `idx` is one of those bodies.
    fn row_one_action_body(&self, st: &St, idx: usize) -> bool {
        let engine = self.engine();
        let page = page_of(&engine, st);
        let idx = match page.controls[idx].action_ref {
            Some(ir::ActionRef::Target(t)) => t,
            _ => idx,
        };
        let c = &page.controls[idx];
        let object = &engine.program.objects[st.borrow().object as usize];
        let on_rec = |r: &Option<Box<ir::Arg>>| matches!(r.as_deref(), Some(ir::Arg::Ref(ir::Place::Global(g))) if Some(*g) == object.rec_slot);
        let constant = |a: &ir::Arg| matches!(a, ir::Arg::Value(e) if matches!(e.unconverted(), ir::Expr::Const(_)));
        // A field added to and not yet written by a `Modify()`.
        let unsaved = Cell::new(false);
        let measured = |s: &ir::Stmt| match s {
            ir::Stmt::Pos(_) => true,
            ir::Stmt::Assign(ir::Place::Local(_), v) => {
                matches!(v.unconverted(), ir::Expr::Const(_))
            }
            // `Rec.Amount += 1`.
            ir::Stmt::Assign(target @ ir::Place::Field(base, _), v) if matches!(**base, ir::Place::Global(g) if Some(g) == object.rec_slot) =>
            {
                unsaved.set(true);
                matches!(v.unconverted(), ir::Expr::Binary(ir::BinOp::Add, l, r)
                    if matches!(l.unconverted(), ir::Expr::Load(p) if p == target)
                        && matches!(r.unconverted(), ir::Expr::Const(_)))
            }
            ir::Stmt::Expr(ir::Expr::Builtin { id, receiver, args, .. }) => {
                let name = id.name();
                let (get, modify) = (name.starts_with("Record.Get#"), name.starts_with("Record.Modify#"));
                if get && unsaved.get() {
                    return false;
                }
                if modify {
                    unsaved.set(false);
                }
                (get || modify) && on_rec(receiver) && args.iter().all(constant) && (get || args.is_empty())
            }
            ir::Stmt::Expr(ir::Expr::Call {
                object: o,
                instance: Some(_),
                args,
                ..
            }) => engine.program.objects[*o].is_kind(ir::ObjKind::Codeunit) && args.iter().all(constant),
            _ => false,
        };
        c.owner.is_none()
            && c.ext_triggers.is_empty()
            && c.run_object.is_none()
            && c.trigger("onaction")
                .and_then(|r| object.routines.get(r))
                .is_some_and(|r| r.body.stmts().iter().all(measured))
            && !unsaved.get()
    }

    /// A GoToKey or GoToRecord on such a list with rows unread above the ones it holds (an action left it further down) reads
    /// them first, as First does (the probe's `C_65_Get30_*` cells, which all find their row).
    pub(super) fn row_one_list_before_goto(&mut self, st: &St, want: &[Value]) -> Result<(), Signal> {
        let partial = st.borrow().moved_rec_open_partial;
        let Some(edges) = partial.filter(|e| e.row_one && e.above) else {
            return Ok(());
        };
        let rec = self.page_rec(st);
        let probe = Rc::new(RefCell::new(rec.borrow().working_copy()));
        self.ret_used = true;
        let mut key = want.to_vec();
        if matches!(self.record_op(RecordOp::Get, &probe, &mut key)?, Value::Boolean(true)) {
            self.move_after_long_moved_rec_open(st, PageMethod::First, edges)?;
        } else {
            // A miss is not measured: the list runs as one without unread rows.
            st.borrow_mut().moved_rec_open_partial = None;
        }
        Ok(())
    }

    /// An action on a list without OnFindRecord that opened on row 1 with rows left below (`UnreadEdges::row_one`): the row
    /// it stands on is read first when another row was read last, as a First or Last past the rows held does (the probe's
    /// `Call_*_Walked_Action*` and `Forget_*_Action*` cells). Whether it was such a list, for `row_one_list_after_action`.
    /// A GoToKey, GoToRecord or Visible read leaves its unread rows as they are (`Forget_*`).
    pub(super) fn row_one_list_before_action(&mut self, st: &St, idx: usize) -> Result<bool, Signal> {
        let runs_code = {
            let engine = self.engine();
            let c = &page_of(&engine, st).controls[idx];
            c.run_object.is_none() && c.trigger("onaction").is_some()
        };
        if !runs_code || !st.borrow().moved_rec_open_partial.is_some_and(|e| e.row_one) {
            return Ok(false);
        }
        let key = self.row_key(&self.page_rec(st))?;
        if st.borrow().agr_row.as_ref().is_some_and(|k| !Self::same_key(k, &key)) {
            self.populate_current(st)?;
        }
        Ok(true)
    }

    /// The action read the list again around the row it stands on, the one it left in Rec: the rows past the ones it holds
    /// are unread, and a later First, Last or Next reads on to them as after the open (the probe's `Call_*_ActionLast`,
    /// `Forget_*_ActionGet_*`). Only while the view is still the open's: primary key order and no filter.
    pub(super) fn row_one_list_after_action(&mut self, st: &St, row_one: bool) -> Result<(), Signal> {
        if !row_one {
            return Ok(());
        }
        let rec = self.page_rec(st);
        let edges = {
            let s = st.borrow();
            s.window
                .first()
                .map(|f| f.stored.clone())
                .zip(s.window.last().map(|l| l.stored.clone()))
        };
        let Some((first, last)) = edges.filter(|_| st.borrow().open && Self::in_open_view(&rec.borrow())) else {
            return Ok(());
        };
        let above = self.rows_past(&rec, first, -1)?;
        let below = self.rows_past(&rec, last, 1)?;
        st.borrow_mut().moved_rec_open_partial = (above || below).then_some(UnreadEdges {
            above,
            below,
            stood_first: true,
            above_read: false,
            go_to_record: false,
            row_one: true,
        });
        Ok(())
    }

    /// A GoToKey or GoToRecord that lands on the last row such a list holds, with rows unread below, reads on as the
    /// Next() onto that row does (the probe's `Edge_*LastHeld_Next` cells).
    pub(super) fn row_one_list_after_goto(&mut self, st: &St, key: &[Value]) -> Result<(), Signal> {
        let held = {
            let s = st.borrow();
            let reads_on = s.moved_rec_open_partial.is_some_and(|e| e.row_one && e.below)
                && s.window.last().is_some_and(|w| Self::same_key(&w.key, key));
            if !reads_on || s.window.len() < 2 {
                return Ok(());
            }
            s.window.len()
        };
        self.read_a_block(st, false, held - 2)?;
        Ok(())
    }

    /// Whether the read of the list after an action is that of a temporary list that opened on row 1: it reads one block above
    /// at most, as its open does (the probe's `Forget_*_ActionGet_*` cells: Rec.Get of row 30 reads rows 29 to 10). An action
    /// that changed the view (a filter, MarkedOnly, the key or its direction) is not measured: the list answers as one without
    /// unread rows.
    pub(super) fn row_one_list_reads_again(st: &St, rec: &RecordState) -> bool {
        if !st.borrow().moved_rec_open_partial.is_some_and(|e| e.row_one) {
            return false;
        }
        let open_view = Self::in_open_view(rec);
        if !open_view {
            st.borrow_mut().moved_rec_open_partial = None;
        }
        open_view
    }

    /// An action left Rec on a row the client did not hold: the client reads the rows from it on again, after the row it
    /// starts from when more rows follow it (the probe's `B_*_Get21_*`, `Get22`, `Get30`, `Get45`, `Get65` and `C_65_Get30_*`
    /// cells).
    pub(super) fn row_one_list_reads_block_again(
        &mut self,
        st: &St,
        rec: &Rec,
        rows: &[crate::pages::WindowRow],
    ) -> Result<(), Signal> {
        if !st.borrow().action_landed_on_new_row {
            return Ok(());
        }
        for row in rows.iter().take(usize::from(rows.len() > 1)).chain(rows) {
            rec.borrow_mut().fields = row.stored.clone().into();
            self.populate_current(st)?;
        }
        Ok(())
    }

    /// Whether `rec` is still in the view of `temp_list_opens_from_rec`: primary key order, no filter, not marked only.
    pub(super) fn in_open_view(rec: &RecordState) -> bool {
        rec.filters.is_empty() && !rec.marked_only && Self::primary_key_view(rec)
    }

    /// Whether the view of `rec` has a row `step` from the stored row `from`.
    pub(super) fn rows_past(&mut self, rec: &Rec, from: Vec<Value>, step: i32) -> Result<bool, Signal> {
        Ok(self.steps_taken(rec, from, step)? != 0)
    }

    /// How many rows of the view of `rec` a `Next(step)` from the stored row `from` goes.
    fn steps_taken(&mut self, rec: &Rec, from: Vec<Value>, step: i32) -> Result<i32, Signal> {
        let probe = Rc::new(RefCell::new(rec.borrow().working_copy()));
        probe.borrow_mut().fields = from.into();
        self.ret_used = true;
        let mut steps = [Value::Integer(step)];
        Ok(match self.record_op(RecordOp::Next, &probe, &mut steps)? {
            Value::Integer(n) => n.abs(),
            _ => 0,
        })
    }
}
