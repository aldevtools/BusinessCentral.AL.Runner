//! Which row a list page shows after an action or `CurrPage.Update`: the owner of that question. Two branches, split by the row
//! triggers the page declares (`row_branch`), each pinned for its own shape:
//!
//! - `RowBranch::MovedOther`: the action put another row (another primary key) into Rec on a list with OnAfterGetRecord and
//!   OnAfterGetCurrRecord (corpus:"LT PnG Refresh" QL_RecAssign_*, see `moved_other_row`). Main's path, moved here unchanged.
//! - `RowBranch::Measured`: the action changed Rec's filters or key fields and called `CurrPage.Update` on a page without
//!   OnAfterGetRecord (corpus PR 2096, assumption `row-after-update`).
//!
//! `row_branch` is the one place that decides. The corpus (PR 2096 R9, RowUpdateWholePlain.al) found the fact behind it: only
//! a whole-row copy (the SystemId of Rec changed, `Rec := Other`) moves the page; another key leaves it on its row, with
//! OpenView or OpenEdit, with or without row triggers. `moved_other_row` therefore serves the pinned list only for a
//! whole-row copy; the measured branch serves the pages without OnAfterGetRecord (whole-row only on a page with no row trigger).
//! Entry points: `moved_other_row`, `refuse_moved_other_unpinned`, `settle_moved_other` (called by `action_invoke_body`).

use super::post_left_new_line::PostStart;
use super::*;
use al_builtins::record_op::RecordOp;

/// What the action left in Rec, as `moved_other_row` read it.
pub(super) struct MovedOther {
    /// Rec holds another primary key than the row the page showed before the action.
    pub moved: bool,
    /// The pinned list shape (`RowBranch::MovedOther`).
    pub pinned: bool,
    /// Rec left by CurrPage.Update(false) on a key no row has (page 5510 Post): see `rec_moved_other`.
    pub to_unstored_by_update_false: bool,
}

#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) enum RowBranch {
    MovedOther,
    Measured,
}

/// The id of the virtual Field table (the page source of the measured cells over virtual tables).
const FIELD_TABLE: u32 = 2_000_000_041;

impl Session {
    /// The branch for this page. The only decision between the branches (see the open question in the header).
    fn row_branch(&self, st: &St) -> Option<RowBranch> {
        // The measured pages declare exactly {}, {OnOpenPage} or {OnOpenPage, OnAfterGetCurrRecord} (corpus PR 2096,
        // RowUpdateWholeObjects.al page 91010, RowUpdateRowNavOpen.al page 91004 and RowUpdateRowTrigger.al pages: no OnAfterGetRecord).
        let measured = {
            let engine = self.engine();
            let mut names: Vec<&str> = page_of(&engine, st).triggers.iter().map(|(n, _)| n.as_str()).collect();
            names.sort_unstable();
            names.is_empty() || names == ["onopenpage"] || names == ["onaftergetcurrrecord", "onopenpage"]
        };
        if measured {
            return Some(RowBranch::Measured);
        }
        (self.is_list(st)
            && st.borrow().host.is_none()
            && self.declares(st, "onaftergetrecord")
            && self.declares(st, "onaftergetcurrrecord")
            && !self.declares(st, "onfindrecord")
            && !self.declares(st, "onnextrecord"))
        .then_some(RowBranch::MovedOther)
    }

    /// An action that put another row (another primary key) into Rec on a list: the client saves nothing, now, on Next or
    /// on Close (no OnModifyRecord, no OnModify), reads the list again from that row with its stored values, and the next
    /// OnAfterGetCurrRecord sees the row shown before as xRec (corpus:"LT PnG Refresh"/QL_RecAssign_OtherChanged_ThenClose
    /// QL_RecAssign_OtherChanged_ThenClose, corpus:"LT PnG Refresh"/QL_RecAssign_OtherChangedUpdate_ThenClose _OtherChangedUpdate_ThenClose with CurrPage.Update(false), corpus:"LT PnG Refresh"/QL_RecAssign_TempChanged_ThenClose
    /// _TempChanged_ThenClose from a temporary record, corpus:"LT PnG Refresh"/QL_RecAssign_OtherChanged_StaysOpen_Next _OtherChanged_StaysOpen_Next, corpus:"LT PnG Refresh"/QL_RecAssign_TempChanged_StaysOpen_Next _TempChanged_StaysOpen_Next).
    /// Pinned for a top-level list with OnAfterGetRecord and OnAfterGetCurrRecord and without OnFindRecord/OnNextRecord;
    /// another page keeps the refusal of `refuse_moved_other_unpinned`.
    pub(super) fn moved_other_row(&mut self, st: &St, before: Option<&[Value]>) -> Result<MovedOther, Signal> {
        let moved = match before {
            Some(before) if st.borrow().cursor == Cursor::Row && !st.borrow().draft && st.borrow().open => {
                let rec = self.page_rec(st);
                let table = self.table(&rec)?;
                !Self::same_key(&table.primary_key(&rec.borrow().fields), &table.primary_key(before))
            }
            _ => false,
        };
        // R9: only a whole-row copy moves the page; another key alone leaves it on its row, which this branch does not serve.
        let whole = match before {
            Some(before) if moved => self.whole_row(&self.page_rec(st), before)?,
            _ => false,
        };
        let pinned = moved && whole && self.row_branch(st) == Some(RowBranch::MovedOther);
        if pinned {
            st.borrow_mut().rec_moved_other = true;
        }
        let to_unstored_by_update_false =
            pinned && st.borrow().refresh.asked() && st.borrow().refresh.update_false() && {
                let rec = self.page_rec(st);
                self.stored_row(&rec)?.is_none()
            };
        Ok(MovedOther {
            moved,
            pinned,
            to_unstored_by_update_false,
        })
    }

    /// Another row in Rec saves nothing on the pinned list (Tests-ERM 134918 Apply Customer Entries' Post Application
    /// `Rec := TempApplyingCustLedgEntry`). On another page that is not pinned.
    pub(super) fn refuse_moved_other_unpinned(&self, moved: &MovedOther) -> Result<(), Signal> {
        if moved.pinned {
            return Ok(());
        }
        unsupported("an action left another row (another primary key) in Rec with changes to save (not pinned)")
    }

    /// After the refresh: the rows the pinned list reads when the action left Rec on another row.
    pub(super) fn settle_moved_other(
        &mut self,
        st: &St,
        moved: &MovedOther,
        held_before: Option<&[Vec<Value>]>,
        new_line_start: Option<PostStart>,
    ) -> Result<(), Signal> {
        if !std::mem::take(&mut st.borrow_mut().rec_moved_other) {
            return Ok(());
        }
        // An action that emptied the view and left Rec on a key no row has (`post_left_new_line.rs` says what is pinned).
        let settled = match moved.to_unstored_by_update_false {
            true => self.post_left_other_key_settled(st, held_before, new_line_start)?,
            false => None,
        };
        let Some(more) = settled else {
            return unsupported(
                "an action left another row (another primary key) in Rec on a list that is not read again from that row (not pinned)",
            );
        };
        for _ in 0..more {
            self.page_trigger(st, "onnewrecord", vec![Value::Boolean(true)])?;
            self.page_event(st, "onnewrecordevent", None, Some(true))?;
            self.page_trigger(st, "onaftergetcurrrecord", vec![])?;
            self.page_event(st, "onaftergetcurrrecordevent", None, None)?;
        }
        Ok(())
    }

    /// Whether the action that starts now is of the measured shape, and the row the page shows (the fields Rec holds). Every
    /// fact by equality, from corpus PR 2096 (RowUpdateRowNavOpen.al, RowUpdateFieldNavOpen.al, the Modal and Trigger files):
    /// a top-level List or NavigatePage over its own stored table or the virtual Field table, opened with any mode (R13: OpenEdit reads like OpenView),
    /// on a stored row, nothing pending, with Rec's primary key ascending and every filter in group 0.
    pub(super) fn row_update_start(
        &mut self,
        st: &St,
        before: Option<&[Value]>,
        was_dirty: bool,
    ) -> Result<Option<Vec<Value>>, Signal> {
        let Some(before) = before else { return Ok(None) };
        let page_type = self.engine.object_facts[st.borrow().object as usize].page_type.clone();
        let shape = {
            let s = st.borrow();
            s.open && s.host.is_none() && s.parts.is_empty() && s.cursor == Cursor::Row && !s.draft && !was_dirty
        };
        if !(shape
            && matches!(page_type, Some(ir::PageType::List | ir::PageType::NavigatePage))
            && self.has_source(st)
            && self.is_list(st)
            && self.unextended_unsubscribed(st)
            && self.row_branch(st) == Some(RowBranch::Measured))
        {
            return Ok(None);
        }
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        let id = self.engine.program.objects[table.object as usize].id;
        let own_table = !self.store.is_virtual(&table);
        let table_ok = if own_table {
            id.is_some()
        } else {
            id == Some(FIELD_TABLE)
        };
        let view_ok = Self::plain_view(&rec.borrow());
        Ok((table_ok && view_ok).then(|| before.to_vec()))
    }

    /// Rec's view is the measured one: primary key ascending, every filter in group 0, no ad hoc key, no marks. Read at the
    /// start of the action, at its end and at `Update(true)`: a group-2 filter or `SetCurrentKey` set inside the action
    /// is unmeasured and takes main's path.
    fn plain_view(r: &RecordState) -> bool {
        !r.temporary
            && r.key == 0
            && r.adhoc.is_none()
            && r.ascending
            && r.field_descending == 0
            && !r.marked_only
            && r.marks.is_empty()
            && r.filters.iter().all(|f| f.group == 0)
    }

    /// `CurrPage.Update(true)` inside an action of the measured shape: the page drops the key Rec was given and keeps the
    /// shown row (R4: RowUpdateRowNavOpen.al f0k1uT, f0k2uT; Rec after the call is the shown row), and saves nothing (db
    /// unchanged in every cell). True when it did, so the caller skips its save.
    pub(super) fn row_update_true_call(&mut self, st: &St) -> Result<bool, Signal> {
        let Some(shown) = st.borrow().row_update_shown.clone() else {
            return Ok(false);
        };
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        let whole = self.whole_row(&rec, &shown)?;
        // R10: Update(true) drops the whole-row assignment too; the name stays (R11), nothing is saved.
        if !Self::plain_view(&rec.borrow()) || !self.change_measured(st, &rec, &shown, whole)? {
            return Ok(false);
        }
        let key = table.keys[0].clone();
        let unchanged = key
            .iter()
            .all(|&i| Self::same_values(&rec.borrow().fields[i..=i], &shown[i..=i]));
        if unchanged && self.store.is_virtual(&table) && !self.declares(st, "onaftergetcurrrecord") {
            // R8 (RowUpdateFieldNavOpen.al f0k0uT, f0k3uT, f1k0uT: `err=The Field table is read-only.`, the view unchanged).
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::RowAfterUpdate);
            // The filters the action set are not applied (f2k0uT, f4k0uT: next/prev read the view as before the action).
            if let Some((filters, ..)) = st.borrow().view_before_action.clone() {
                rec.borrow_mut().filters = filters;
            }
            return Err(error("The Field table is read-only."));
        }
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::RowAfterUpdate);
        for &i in &key {
            rec.borrow_mut().fields[i] = shown[i].clone();
        }
        Ok(true)
    }

    /// Rec's system fields were copied from another row (`Rec := Other`, `TransferFields(Other, true)`): its SystemId is not the
    /// shown row's (R9, corpus PR 2096 RowUpdateWholePlain.al:108 m2, :128 m3, :154 m7). Key-only and field-wise copies keep it.
    pub(super) fn whole_row(&mut self, rec: &Rec, shown: &[Value]) -> Result<bool, Signal> {
        let table = self.table(rec)?;
        Ok(table
            .fields
            .iter()
            .position(|f| f.id == 2_000_000_000)
            .is_some_and(|i| !Self::same_values(&rec.borrow().fields[i..=i], &shown[i..=i])))
    }

    /// The whole-row shape R9 measured: an own table, a page with no row trigger at all (RowUpdateWholePlain.al page 91010)
    /// and no filter on Rec. A filter with a whole-row copy, the Field table, a row trigger: unmeasured, main's path.
    fn whole_row_measured(&mut self, st: &St, rec: &Rec) -> Result<bool, Signal> {
        let table = self.table(rec)?;
        let engine = self.engine();
        let plain = page_of(&engine, st).triggers.iter().all(|(n, _)| n == "onopenpage");
        Ok(plain && !self.store.is_virtual(&table) && rec.borrow().filters.is_empty())
    }

    /// Whether the action left Rec on another primary key than the shown row.
    fn key_changed(&mut self, rec: &Rec, shown: &[Value]) -> Result<bool, Signal> {
        let table = self.table(rec)?;
        Ok(!Self::same_key(
            &table.primary_key(&rec.borrow().fields),
            &table.primary_key(shown),
        ))
    }

    /// What the action did to Rec is a shape the cells measured (R1 to R12): a whole-row copy, or another key (with or without
    /// other fields changed: m4, m6 keep the shown row and save nothing) on a plain page with no filter, or, anywhere
    /// the branch is measured, a key change with no other field changed. An edit of other fields with the key kept saves:
    /// main's path (R12).
    fn change_measured(&mut self, st: &St, rec: &Rec, shown: &[Value], whole: bool) -> Result<bool, Signal> {
        // Another record's fields went into Rec without its SystemId (TransferFields(Other, true) moves the page, R9 m7, but the
        // runtime does not copy the SystemId there): unmeasured for the page, main's path.
        if !whole && rec.borrow().fields_from_other {
            return Ok(false);
        }
        let plain = self.whole_row_measured(st, rec)?;
        Ok(match whole {
            true => plain,
            false => (plain && self.key_changed(rec, shown)?) || self.non_key_equal(rec, shown)?,
        })
    }

    /// The key kept, another field edited, on a plain page with no filter: the shape of R12.
    fn name_edit_only_view(&mut self, st: &St, rec: &Rec, shown: &[Value]) -> Result<bool, Signal> {
        Ok(self.whole_row_measured(st, rec)?
            && !rec.borrow().fields_from_other
            && !self.key_changed(rec, shown)?
            && !self.non_key_equal(rec, shown)?)
    }

    fn non_key_equal(&mut self, rec: &Rec, shown: &[Value]) -> Result<bool, Signal> {
        let table = self.table(rec)?;
        let mut now = rec.borrow().fields.to_vec();
        for &i in &table.keys[0] {
            now[i] = shown[i].clone();
        }
        Ok(Self::same_values(&now, shown))
    }

    /// Whether Rec's key (its fields as they are, or `fields`) names a row of the view; the stored row when it does.
    fn view_row_of(&mut self, rec: &Rec, fields: &[Value]) -> Result<Option<Vec<Value>>, Signal> {
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        {
            let mut p = probe.borrow_mut();
            p.position = None;
            p.fields = fields.to_vec().into();
        }
        self.ret_used = true;
        Ok(
            match self.record_op(RecordOp::Find, &probe, &mut [Value::Text("=".into())])? {
                Value::Boolean(true) => Some(probe.borrow().fields.to_vec()),
                _ => None,
            },
        )
    }

    /// After the action: the row the page shows (R1-R7, corpus PR 2096; every cell's `shown`): with `K` the key Rec ends the
    /// action with and `old` the key shown before it, the view being the rows under Rec's filters now:
    /// - no row in the view: the blank row, no OnAfterGetCurrRecord (R5);
    /// - `K` and `old` both in the view: `old` (R1); only `K` in the view: `K` (R3);
    /// - `K` not in the view: the first row after `K`, else the last row of the view (R2).
    ///   OnAfterGetCurrRecord then runs once on that row (R7) and nothing is saved. True when the page was served.
    pub(super) fn row_after_update(&mut self, st: &St) -> Result<bool, Signal> {
        let Some(shown) = st.borrow().row_update_shown.clone() else {
            return Ok(false);
        };
        {
            let s = st.borrow();
            if !(s.open && s.cursor == Cursor::Row && !s.dirty) {
                return Ok(false);
            }
        }
        let rec = self.page_rec(st);
        if !Self::plain_view(&rec.borrow()) {
            return Ok(false);
        }
        // R9: a whole-row copy moves the page to that row, with Update(false) and with no Update at all.
        let whole = self.whole_row(&rec, &shown)?;
        let asked = st.borrow().refresh.asked_by_update();
        if !asked && st.borrow().mode == PageMode::View && self.name_edit_only_view(st, &rec, &shown)? {
            // R12 (RowUpdateWholePlain.al m5un, OpenView): a field edit with the key kept and no Update saves nothing; the
            // page keeps the row it showed.
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::RowAfterUpdate);
            let Some(row) = self.view_row_of(&rec, &shown)? else {
                return Ok(false);
            };
            return self.show_row(st, &rec, row).map(|()| true);
        }
        // With no Update the page moves or stays by the same rule (R9, R1: m1un, m6un).
        if !self.change_measured(st, &rec, &shown, whole)? || !(asked || whole || self.key_changed(&rec, &shown)?) {
            return Ok(false);
        }
        if !asked && !self.whole_row_measured(st, &rec)? {
            return Ok(false);
        }
        if whole {
            let Some(target) = self.view_row_of(&rec, &rec.borrow().fields)? else {
                return Ok(false);
            };
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::RowAfterUpdate);
            st.borrow_mut().refresh.cancel_update();
            return self.show_row(st, &rec, target).map(|()| true);
        }
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::RowAfterUpdate);
        st.borrow_mut().refresh.cancel_update();
        if self.view_row_count(st)? == 0 {
            self.show_blank_row(st, &rec);
            return Ok(true);
        }
        let k_fields = rec.borrow().fields.to_vec();
        let mut old_fields = k_fields.clone();
        for &i in &self.table(&rec)?.keys[0] {
            old_fields[i] = shown[i].clone();
        }
        let at_k = self.view_row_of(&rec, &k_fields)?;
        let target = match (at_k, self.view_row_of(&rec, &old_fields)?) {
            (Some(_), Some(old)) => old,
            (Some(k), None) => k,
            (None, _) => {
                let probe = Rc::new(RefCell::new(rec.borrow().clone()));
                probe.borrow_mut().position = None;
                self.ret_used = true;
                let after = matches!(
                    self.record_op(RecordOp::Next, &probe, &mut [Value::Integer(1)])?,
                    Value::Integer(n) if n != 0
                );
                if !after {
                    self.ret_used = true;
                    self.record_op(RecordOp::FindLast, &probe, &mut [])?;
                }
                probe.borrow().fields.to_vec()
            }
        };
        self.show_row(st, &rec, target)?;
        Ok(true)
    }

    /// The page shows `row`: Rec holds it, the window is read again, OnAfterGetCurrRecord runs once (R7).
    fn show_row(&mut self, st: &St, rec: &Rec, row: Vec<Value>) -> Result<(), Signal> {
        rec.borrow_mut().fields = row.into();
        {
            let mut s = st.borrow_mut();
            s.empty_after_action = false;
            s.window = Vec::new();
        }
        self.arrive(st)
    }
}
