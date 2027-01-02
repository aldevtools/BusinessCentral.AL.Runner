//! The rows above the row a list opened on (`read_rows_above_the_moved_rec`, `fill_temp_list_from_rec`).

use super::pinned_shape::TestCall;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;
use al_builtins::record_op::RecordOp;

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
            row_one: false,
            unmeasured: false,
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
            row_one: !finds && !s.window.holds_over_a_load(),
            unmeasured: false,
        });
        Ok(())
    }

    /// A list without OnFindRecord that opened on row 1 with rows left below (`UnreadEdges::row_one`) is measured for First,
    /// Last, Next, Previous, value reads, a Visible read, GoToKey, GoToRecord and an action whose body
    /// `row_one_action_measured` takes (the probe's `*_RecOnRow1_*`, `Call_*`, `Forget_*` and `Edge_*` cells). Any other
    /// test call marks it (`UnreadEdges::unmeasured`).
    pub(super) fn note_row_one_call(&self, st: &St, call: TestCall, control: Option<usize>) {
        use PageMethod as M;
        if !st.borrow().moved_rec_open_partial.is_some_and(|e| e.row_one) {
            return;
        }
        let measured = match call {
            TestCall::Read => true,
            TestCall::Write(_) => false,
            TestCall::Page(m) | TestCall::Other(m) => match m {
                M::First | M::Last | M::Next | M::Previous | M::GoToKey | M::GoToRecord | M::Visible => true,
                M::AssertEquals
                | M::AsBoolean
                | M::AsDate
                | M::AsDateTime
                | M::AsDecimal
                | M::AsInteger
                | M::AsTime => true,
                M::Invoke => control.is_some_and(|i| self.row_one_action_measured(st, i)),
                _ => false,
            },
        };
        if !measured {
            Self::mark_row_one_unmeasured(&mut st.borrow_mut());
        }
    }

    pub(super) fn mark_row_one_unmeasured(s: &mut PageState) {
        if let Some(e) = s.moved_rec_open_partial.as_mut().filter(|e| e.row_one) {
            e.unmeasured = true;
        }
    }

    /// Whether action `idx` (an actionref is read as its target) is one of the page with no RunObject and no extension trigger
    /// whose OnAction only calls codeunit variables with values and does `Rec.Get` of constants (the probe's `Noop`, `Mark`
    /// and `GetRow30`).
    fn row_one_action_measured(&self, st: &St, idx: usize) -> bool {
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
        let measured = |s: &ir::Stmt| match s {
            ir::Stmt::Pos(_) => true,
            ir::Stmt::Expr(ir::Expr::Builtin { id, receiver, args, .. }) => {
                id.name().starts_with("Record.Get#") && on_rec(receiver) && args.iter().all(constant)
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
    }

    /// GoToKey and GoToRecord on such a list are measured only with no row unread above the ones it holds (no cell has an
    /// action that leaves rows above unread before them).
    pub(super) fn refuse_row_one_goto(&mut self, st: &St) -> Result<(), Signal> {
        let first = {
            let s = st.borrow();
            let row_one = s.moved_rec_open_partial.is_some_and(|e| e.row_one);
            s.window.first().filter(|_| row_one).map(|w| w.stored.clone())
        };
        let rec = self.page_rec(st);
        if let Some(first) = first {
            if self.rows_past(&rec, first, -1)? {
                return unsupported(
                    "GoToKey or GoToRecord on a list that opened on a moved Rec, with rows left unread above (not pinned)",
                );
            }
        }
        Ok(())
    }

    /// A move of a marked list (`note_row_one_call`) past the rows it holds, on a side with rows unread: BC's reads there
    /// are not measured.
    pub(super) fn refuse_unmeasured_row_one_move(&mut self, st: &St, how: PageMethod) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        let key = self.row_key(&rec)?;
        let (edge, off, step) = {
            let s = st.borrow();
            let at = s.window.iter().position(|w| Self::same_key(&w.key, &key));
            let (off, step) = match how {
                PageMethod::First => (true, -1),
                PageMethod::Last => (true, 1),
                PageMethod::Next => (at.is_none_or(|at| at + 2 >= s.window.len()), 1),
                PageMethod::Previous => (at.is_none_or(|at| at == 0), -1),
                _ => (false, 1),
            };
            let edge = if step < 0 { s.window.first() } else { s.window.last() };
            (edge.map(|w| w.stored.clone()), off, step)
        };
        if let Some(edge) = edge.filter(|_| off) {
            if self.rows_past(&rec, edge, step)? {
                return unsupported(format!(
                    "{how}() past the rows a list that opened on a moved Rec holds, after a call no probe cell measures (not pinned)"
                ));
            }
        }
        Ok(())
    }

    /// An action on a list without OnFindRecord that opened on row 1 with rows left below (`UnreadEdges::row_one`): the row
    /// it stands on is read first when another row was read last, as a First or Last past the rows held does (the probe's
    /// `Call_*_Walked_Action*` and `Forget_*_Action*` cells). Whether it was such a list, for `row_one_list_after_action`.
    /// A GoToKey, GoToRecord or Visible read leaves its unread rows as they are (`Forget_*`). A marked list
    /// (`note_row_one_call`) runs the action as any list does, and may hold other rows after it.
    pub(super) fn row_one_list_before_action(&mut self, st: &St, idx: usize) -> Result<bool, Signal> {
        let runs_code = {
            let engine = self.engine();
            let c = &page_of(&engine, st).controls[idx];
            c.run_object.is_none() && c.trigger("onaction").is_some()
        };
        if !runs_code || !st.borrow().moved_rec_open_partial.is_some_and(|e| e.row_one) {
            return Ok(false);
        }
        if st.borrow().moved_rec_open_partial.is_some_and(|e| e.unmeasured) {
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
            row_one: true,
            unmeasured: false,
        });
        Ok(())
    }

    /// A GoToKey or GoToRecord that lands on the last row such a list holds, with rows unread below, reads on as the
    /// Next() onto that row does (the probe's `Edge_*LastHeld_Next` cells).
    pub(super) fn row_one_list_after_goto(&mut self, st: &St, key: &[Value]) -> Result<(), Signal> {
        let held = {
            let s = st.borrow();
            let reads_on = s
                .moved_rec_open_partial
                .is_some_and(|e| e.row_one && e.below && !e.unmeasured)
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
        if !st
            .borrow()
            .moved_rec_open_partial
            .is_some_and(|e| e.row_one && !e.unmeasured)
        {
            return false;
        }
        let open_view = Self::in_open_view(rec);
        if !open_view {
            st.borrow_mut().moved_rec_open_partial = None;
        }
        open_view
    }

    /// Whether `rec` is still in the view of `temp_list_opens_from_rec`: primary key order, no filter, not marked only.
    pub(super) fn in_open_view(rec: &RecordState) -> bool {
        rec.filters.is_empty() && !rec.marked_only && Self::primary_key_view(rec)
    }

    /// Whether the view of `rec` has a row `step` from the stored row `from`.
    pub(super) fn rows_past(&mut self, rec: &Rec, from: Vec<Value>, step: i32) -> Result<bool, Signal> {
        let probe = Rc::new(RefCell::new(rec.borrow().working_copy()));
        probe.borrow_mut().fields = from.into();
        self.ret_used = true;
        let mut steps = [Value::Integer(step)];
        Ok(!matches!(
            self.record_op(RecordOp::Next, &probe, &mut steps)?,
            Value::Integer(0)
        ))
    }
}
