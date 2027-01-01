//! A Worksheet over a temporary source that empties and refills Rec from a filter field's OnValidate or from an action, the
//! shape of page 5530 "Item Availability by Event" (corpus:"LT RM Refill Tests", al-runner issues 5779
//! and 5780): what the client reads afterwards and which row it shows.

use super::page_run_close::PageRunCall;
use super::part_load::{PagesUp, PartLoad};
use super::state::client_arrival::RowRoute;
use super::*;
use crate::pages::WindowRow;
use al_builtins::record_op::RecordOp;

impl Session {
    /// The pinned shape: a top-level Worksheet over a temporary source in its primary key without filters, with OnAfterGetRecord
    /// and OnAfterGetCurrRecord and without OnFindRecord or OnNextRecord, standing on a stored row.
    pub(super) fn temp_refill_shape(&mut self, st: &St) -> bool {
        self.declares(st, "onaftergetcurrrecord") && self.temp_refill_shape_any_current(st)
    }

    /// `temp_refill_shape`, or the same shape on a tree page whose only filter on Rec is the tree's cut (`apply_tree_cut`): a
    /// filter field's OnValidate that refills a collapsed tree is read as on the flat page (al-runner issue 6550).
    pub(super) fn temp_refill_shape_or_tree(&mut self, st: &St) -> bool {
        if !self.declares(st, "onaftergetcurrrecord") || !self.has_source(st) || st.borrow().instance.is_none() {
            return false;
        }
        let rec = self.page_rec(st);
        let cut: Vec<_> = rec
            .borrow()
            .filters
            .iter()
            .filter(|f| f.group == super::open::TREE_GROUP)
            .cloned()
            .collect();
        if cut.is_empty() {
            return self.temp_refill_shape_any_current(st);
        }
        rec.borrow_mut().filters.retain(|f| f.group != super::open::TREE_GROUP);
        let shape = self.temp_refill_shape_any_current(st);
        rec.borrow_mut().filters.extend(cut);
        shape
    }

    /// `temp_refill_shape`, with or without OnAfterGetCurrRecord.
    pub(super) fn temp_refill_shape_any_current(&mut self, st: &St) -> bool {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        if (engine.object_facts[object].page_type != Some(al_ir::PageType::Worksheet)
            && !self.temp_list_without_writes(st))
            || st.borrow().cursor != Cursor::Row
            || !self.declares(st, "onaftergetrecord")
        {
            return false;
        }
        self.temp_refill_source(st)
    }

    /// A top-level open list over a temporary source in its primary key without filters, without OnFindRecord or OnNextRecord.
    pub(super) fn temp_refill_source(&mut self, st: &St) -> bool {
        if !self.has_source(st)
            || !self.is_list(st)
            || st.borrow().host.is_some()
            || !st.borrow().open
            || st.borrow().draft
            || self.declares(st, "onfindrecord")
            || self.declares(st, "onnextrecord")
        {
            return false;
        }
        let rec = self.page_rec(st);
        let r = rec.borrow();
        r.temporary && r.key == 0 && r.ascending && r.filters.is_empty()
    }

    /// Whether the rows the client holds are no longer what the table has: a row gone, changed, or written since the write
    /// mark `since` (a value of `Session::write_mark`, taken before the trigger ran), also with the values it had
    /// (a DeleteAll and an Insert of the same row: al-vm `tree_refill_by_validate` tests; `row_writes.rs`).
    pub(super) fn held_rows_changed(&mut self, st: &St, since: i64) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let held: Vec<WindowRow> = st.borrow().window.to_vec();
        for w in &held {
            let probe = Rc::new(RefCell::new(rec.borrow().working_copy()));
            probe.borrow_mut().filters.clear();
            let mut pk = w.key.clone();
            self.ret_used = true;
            if !matches!(self.record_op(RecordOp::Get, &probe, &mut pk)?, Value::Boolean(true))
                || !Self::same_values(&probe.borrow().fields, &w.stored)
            {
                return Ok(true);
            }
            let table = self.table(&rec)?;
            let fields = probe.borrow().fields.to_vec();
            if self.row_written_at(&probe, &table, &fields)?.is_some_and(|m| m > since) {
                return Ok(true);
            }
        }
        Ok(false)
    }

    /// The rows of the page's view, counted on a copy of its record.
    pub(super) fn view_row_count(&mut self, st: &St) -> Result<i32, Signal> {
        let rec = self.page_rec(st);
        let probe = Rc::new(RefCell::new(rec.borrow().working_copy()));
        self.ret_used = true;
        Ok(match self.record_op(RecordOp::Count, &probe, &mut [])? {
            Value::Integer(n) => n,
            _ => 0,
        })
    }

    /// The rows of the view from its start, up to `limit` of them.
    pub(super) fn view_rows(&mut self, rec: &Rec, limit: usize) -> Result<Vec<Vec<Value>>, Signal> {
        let probe = Rc::new(RefCell::new(rec.borrow().working_copy()));
        self.ret_used = true;
        if !matches!(
            self.record_op(RecordOp::FindFirst, &probe, &mut [])?,
            Value::Boolean(true)
        ) {
            return Ok(Vec::new());
        }
        self.rows_from(&probe, 1, limit)
    }

    /// The row `rec` stands on and the rows of the view that follow it in steps of `step`, up to `limit` rows.
    pub(super) fn rows_from(&mut self, rec: &Rec, step: i32, limit: usize) -> Result<Vec<Vec<Value>>, Signal> {
        let probe = Rc::new(RefCell::new(rec.borrow().working_copy()));
        let mut rows = Vec::new();
        loop {
            rows.push(probe.borrow().fields.to_vec());
            if rows.len() >= limit {
                return Ok(rows);
            }
            self.ret_used = true;
            if !matches!(self.record_op(RecordOp::Next, &probe, &mut [Value::Integer(step)])?, Value::Integer(n) if n != 0)
            {
                return Ok(rows);
            }
        }
    }

    /// Reads row `fields` with OnAfterGetRecord and gives the row the client then holds.
    pub(super) fn read_refilled_row(&mut self, st: &St, rec: &Rec, fields: &[Value]) -> Result<WindowRow, Signal> {
        rec.borrow_mut().fields = fields.to_vec().into();
        let key = self.row_key(rec)?;
        self.populate_current(st)?;
        Ok(WindowRow {
            key,
            stored: fields.to_vec(),
            shown: rec.borrow().fields.to_vec(),
        })
    }

    /// After a filter field's OnValidate refilled the rows: the client stays on the row it stood on when the refill has its key,
    /// else on the row Rec was left on. From the first row of the view it reads the rows from there on (up to a window), then the
    /// row twice and runs OnAfterGetCurrRecord (RmTempRefill.al:215 RM_Filter_B_FromOpen `R:B1;R:B2;R:B1;R:B1;C:B1;`, :254 from
    /// row 23, :302 RM_Filter_BThenCleared `R:A1;...;R:A20;R:A1;R:A1;C:A1;` then 27 rows). From a later row of a view the window
    /// holds whole it reads the row, the rows from it on, the rows before it, then the row twice (:279 RM_Filter_B_FromRow2_Previous
    /// `R:B2;R:B2;R:B1;R:B2;R:B2;C:B2;`, shows B2). A held row that is gone while Rec stands on a row other than the first of the
    /// view, and a later row of a longer view, are not pinned.
    /// `expanded` is the rows of a tree the client had expanded before the field was validated.
    pub(super) fn reread_after_refill_by_validate(
        &mut self,
        st: &St,
        held: &[Value],
        expanded: Vec<Vec<Value>>,
    ) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        // A collapsed tree: the client reads every row of the tree as the flat page reads its view, keeps the row it stood on
        // when its key came back (else Rec's row), keeps the rows it had expanded by key, shows the parent of a kept row below the
        // top level expanded, and holds the rows the cut shows (al-runner issue 6550; corpus:"LT RM Refill Tests"
        // Y34_Tree_Fewer_AB_To_B `R:B;R:B-1;R:B-2;R:B;R:B;C:B;` rows `B`, Y34_Tree_SameKeys_AB_To_CD_FromSecondRoot
        // `R:D;R:D;R:D-1;R:D-2;R:D;R:C-2;R:C-1;R:C;R:D;R:D;C:D;` rows `C D`, Y34_Tree_ExpandedBefore_AB_To_B rows `B B-1 B-2`,
        // Y34_Tree_EndOnLastRow_A_To_AB rows `A A-1 A-2 B` (Rec's own row, B-2, does not expand B),
        // Y34_Tree_KeptKeyIsChild_AB_To_aBc_FromSecondRoot rows `a B B-1 B-2 c`). A refill to no rows is not built.
        if rec.borrow().filters.iter().any(|f| f.group == super::open::TREE_GROUP) {
            let Some(level) = self.tree_level_field(st)? else {
                return unsupported("a tree whose IndentationColumn is not an Integer field (not pinned)");
            };
            rec.borrow_mut().filters.retain(|f| f.group != super::open::TREE_GROUP);
            if self.view_rows(&rec, 1)?.is_empty() {
                return unsupported(
                    "a refill of a collapsed tree Worksheet by a field's OnValidate that left no rows (its reads are not built)",
                );
            }
            self.reread_view_after_refill_by_validate(st, held)?;
            st.borrow_mut().expanded = expanded;
            self.apply_tree_cut(st)?;
            self.split_tree_window(st, Some(level));
            return Ok(());
        }
        self.reread_view_after_refill_by_validate(st, held)
    }

    /// `reread_after_refill_by_validate` over the rows of Rec's view.
    fn reread_view_after_refill_by_validate(&mut self, st: &St, held: &[Value]) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        let rows = self.view_rows(&rec, load_size() + 1)?;
        let table = self.table(&rec)?;
        let at_key = |k: &[Value]| rows.iter().position(|r| Self::same_key(&table.primary_key(r), k));
        let at = match at_key(held) {
            Some(i) => i,
            None => {
                let now = self.row_key(&rec)?;
                match at_key(&now) {
                    Some(0) => 0,
                    _ => {
                        return unsupported(
                            "a refill of a temporary Worksheet by a field's OnValidate that left the row the client stood on gone and Rec on a row other than the first of the view (not pinned)",
                        );
                    }
                }
            }
        };
        if at > 0 && exceeds_a_load(rows.len()) {
            return unsupported(
                "a refill of a temporary Worksheet by a field's OnValidate that keeps the client on a later row of a view longer than a window (not pinned)",
            );
        }
        self.read_refilled_rows(st, &rows, at)
    }

    /// After an action that refilled the rows (or moved Rec) and left Rec on another row: after the read of the row the client
    /// stood on that comes before every action, the client reads Rec's row, then reads as from the first row of the view
    /// (RmTempRefill.al:323 RM_Action_Recalculate_FromRow23 `R:A23;R:A1;R:A1;R:A2;...;R:A20;R:A1;R:A1;C:A1;`, :367 with
    /// CurrPage.Update(false) the same, corpus:"LT RM Refill Tests"/RM_Action_Recalculate_FromRow2 from row 2 `R:A2;R:A1;...`, corpus:"LT RM Refill Tests"/RM_Action_Recalculate_AfterFilterB after filter B `R:B2;R:B1;R:B1;R:B2;R:B1;R:B1;C:B1;`).
    /// It shows Rec's row. Rec on a row other than the first of the view, and a row the client stood on that the table no longer
    /// has, are not pinned.
    pub(super) fn reread_after_refill_by_action(&mut self, st: &St, held: &[Value]) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        let rows = self.view_rows(&rec, load_size() + 1)?;
        let table = self.table(&rec)?;
        let now = self.row_key(&rec)?;
        if rows
            .first()
            .is_none_or(|r| !Self::same_key(&table.primary_key(r), &now))
        {
            return unsupported(
                "an action on a temporary Worksheet that left Rec on a row other than the first of its view (not pinned)",
            );
        }
        // A view longer than a window refilled while the client stood on its first row: the reads of a later walk differ from
        // the ones built (RmTempRefill.al:798 TD_RefillMany_WithCurrRecord_3To25 `walk log length` 444, :812 _25To22 372);
        // from another row they match (:826 _30To21_FromRow25).
        if exceeds_a_load(rows.len())
            && self.declares(st, "onaftergetcurrrecord")
            && Self::same_key(&table.primary_key(&rows[0]), held)
        {
            return unsupported(
                "an action on a temporary Worksheet that refilled it with more rows than a window while the client stood on its first row (the reads of later moves are not built)",
            );
        }
        let probe = Rc::new(RefCell::new(rec.borrow().working_copy()));
        probe.borrow_mut().filters.clear();
        let mut pk = held.to_vec();
        self.ret_used = true;
        if !matches!(self.record_op(RecordOp::Get, &probe, &mut pk)?, Value::Boolean(true)) {
            return unsupported(
                "an action on a temporary Worksheet after which the row the client stood on is gone (not pinned)",
            );
        }
        self.read_refilled_row(st, &rec, &rows[0])?;
        self.read_refilled_rows(st, &rows, 0)
    }

    /// An action that refilled the rows of a temporary Worksheet, a row the client held being gone, Rec left on the first row of
    /// the view. With one row: after the read of the row the client stood on that comes before every action, the client reads the
    /// row three times and runs OnAfterGetCurrRecord, or, without that trigger, reads it twice; it then holds that one row
    /// (corpus:"LT RM Refill Tests" SH_RefillFewer_WithCurrRecord_3To1 `R:R1;R:R1;R:R1;R:R1;C:R1;`, _25To1, _25To1_FromRow23 `R:R23;R:R1;R:R1;R:R1;C:R1;`,
    /// SH_RefillFewer_NoCurrRecord_3To1 and _25To1 `R:R1;R:R1;R:R1;`). With two rows up to a window it holds only those rows
    /// (al-runner issue 6029; corpus:"LT RM Refill Tests" TD_RefillFewer_WithCurrRecord_*, the reads below). Rec on another row of
    /// the view, more rows than a window, and without OnAfterGetCurrRecord a client on a row reached another way than by the
    /// open, `First` or `Next`, are refused.
    /// Returns whether it handled the action.
    pub(super) fn reread_after_refill_to_fewer_rows(
        &mut self,
        st: &St,
        (since, changes): (i64, u64),
    ) -> Result<bool, Signal> {
        if !self.temp_refill_shape_any_current(st) {
            return Ok(false);
        }
        // On the List shape a held row the action replaced under the same key counts as gone (corpus:"LT UJ Temp List Tests"
        // UJ_Temp_List_OneRowRebuilt `same key`: `invoke;R:1;R:1;R:1;R:1;C:1;`).
        let list = self.temp_list_without_writes(st);
        let gone = if list {
            self.held_rows_changed(st, since)?
        } else {
            self.held_row_gone(st)?
        };
        if !gone {
            return self.reread_kept_rows_after_unread_row(st);
        }
        let rec = self.page_rec(st);
        let rows = self.view_rows(&rec, load_size() + 1)?;
        if rows.is_empty() {
            return Ok(false);
        }
        // Pinned by corpus:"LT UJ Temp List Tests" (was assumption `list-action-rebuilds-rows`).
        let table = self.table(&rec)?;
        let now = self.row_key(&rec)?;
        // On the List shape Rec left on a later row of a view the window holds whole: the client reads the row, the rows from it
        // on, the rows before it, then the row twice and OnAfterGetCurrRecord, and shows it (corpus:"LT UJ Temp List Tests" UJ_Temp_List_ThreeNewRows
        // `no find` `invoke;R:1;R:23;R:23;R:22;R:21;R:23;R:23;C:23;`, cur 23).
        let at = rows.iter().position(|r| Self::same_key(&table.primary_key(r), &now));
        if list && !exceeds_a_load(rows.len()) && self.declares(st, "onaftergetcurrrecord") {
            if let Some(at) = at.filter(|a| *a > 0) {
                self.read_refilled_rows(st, &rows, at)?;
                return Ok(true);
            }
        }
        if !Self::same_key(&table.primary_key(&rows[0]), &now) {
            return unsupported(
                "an action on a temporary Worksheet that refilled it, a row the client held being gone, and left Rec on a row other than the first of its view (not pinned)",
            );
        }
        if exceeds_a_load(rows.len()) {
            return unsupported(
                "an action on a temporary Worksheet that refilled it with more rows than the client reads at once, a row the client held being gone (not pinned)",
            );
        }
        if self.declares(st, "onaftergetcurrrecord") {
            // With two rows or more the client first reads Rec's row (the first), then each row once, the first twice more, then
            // OnAfterGetCurrRecord (RmTempRefill.al:616 TD_RefillFewer_WithCurrRecord_3To2 `R:R1;R:R1;R:R1;R:R2;R:R1;R:R1;C:R1;`,
            // :629 _25To2, :642 _25To3, :681 _25To2_FromRow23 `R:R23;R:R1;R:R1;R:R2;R:R1;R:R1;C:R1;`, :694 _3To2_FromRow3).
            // With one row: each row once, the first twice more (`R:R1;R:R1;R:R1;C:R1;`).
            if rows.len() > 1 {
                self.read_refilled_row(st, &rec, &rows[0])?;
            }
            self.read_refilled_rows(st, &rows, 0)?;
            return Ok(true);
        }
        // Without OnAfterGetCurrRecord, with two rows or more: Rec's row (the first), each row once, the first once more
        // (corpus:"LT RM Refill Tests"/TD_RefillFewer_NoCurrRecord_3To2 `R:R1;R:R1;R:R1;R:R2;R:R1;`, the first of them before
        // the action; corpus:"LT RM Refill Tests"/TD_RefillFewer_NoCurrRecord_25To3). The read before the action, and whether
        // the client's route to its row is one that is pinned, are `note_client_row_at_action`'s.
        let (route, long_view) = {
            let s = st.borrow();
            (s.client_arrival.action_route, s.client_arrival.long_view)
        };
        if rows.len() > 1 {
            // Page.Run: the pins shrink the view to two or three rows and keep its first ones (the walk after 22 rows differs
            // from BC's, RmTempRefill.al TD_RefillMany_NoCurrRecord_25To22); four to nineteen rows are
            // corpus-pr3122:"LT RM Refill Tests"/TD_RefillShrink_NoCurrRecord_10To4_ReadsEachNewRowThenTheFirst.
            let kept_first = {
                let s = st.borrow();
                rows.len() < s.window.len()
                    && s.window
                        .iter()
                        .zip(&rows)
                        .all(|(w, r)| Self::same_key(&table.primary_key(r), &w.key))
            };
            let measured = rows.len() <= 3
                || route != RowRoute::Pinned
                || self.refill_of_many_rows_is_measured(st, &rows, (since, changes))?;
            if list || route == RowRoute::Unbuilt || (route == RowRoute::Pinned && !(kept_first && measured)) {
                return unsupported(
                    "an action on a temporary Worksheet without OnAfterGetCurrRecord that refilled it to two rows or more, a row the client held being gone (its reads are not built)",
                );
            }
        }
        // Up to a load of new rows is measured (W_FillMany_Edit_H2_S2_None_N19 and _N20, _S1_None_N20).
        if route == RowRoute::Assumed {
            // From a view longer than a load two new rows are measured (W_Fill_Edit_H31_S1_None, _H100_S2_None) and one is
            // read as main reads it; more are refused.
            if long_view && rows.len() > 2 {
                return unsupported(
                    "an action on a temporary Worksheet without OnAfterGetCurrRecord that refilled it to two rows or more, a row the client held being gone (its reads are not built)",
                );
            }
            // One new row is read as main reads it.
            if rows.len() > 1 {
                al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::TempWorksheetRefillReadOrder);
            }
        }
        if route == RowRoute::Pinned && rows.len() > 3 {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::TempWorksheetRefillReadOrder);
        }
        self.read_rows_from_first_again(st, &rec, &rows, true)?;
        // From a view longer than a load the client reads the two rows, and the first, once more
        // (corpus-pr2971:"PGWR Action Reads Tests" W_Fill_Edit_H31_S2_None `R101;R101;R102;R101;R101;R102;R101;`).
        if route == RowRoute::Assumed && long_view && rows.len() == 2 {
            for r in &rows {
                self.read_refilled_row(st, &rec, r)?;
            }
            self.read_refilled_row(st, &rec, &rows[0])?;
        }
        Ok(true)
    }

    /// Whether a `Page.Run` page's refill to more than three rows is the measured one (corpus pull request 3122): the page a
    /// `Trap` caught, run by its variable's `Run` alone, and an action without CurrPage.Update or SaveRecord that inserted
    /// every row again with the values the client holds. Any other keeps main's refusal.
    fn refill_of_many_rows_is_measured(
        &mut self,
        st: &St,
        rows: &[Vec<Value>],
        (since, changes): (i64, u64),
    ) -> Result<bool, Signal> {
        let held = {
            let s = st.borrow();
            let run = s.caught_by_trap && s.trapped_run == Some(PageRunCall::VariableRunOnly);
            if !run || s.refresh.asked() || s.save_record_called {
                return Ok(false);
            }
            s.window.to_vec()
        };
        let same = held.iter().zip(rows).all(|(w, r)| Self::same_values(&w.stored, r));
        // A Modify or Rename writes a row as an Insert does, so none may have run.
        Ok(same && changes == self.xrec_operation.changes() && self.every_row_written(st, rows, since)?)
    }

    /// Without OnAfterGetCurrRecord: with two rows or more the first, then each row once and the first once more (with one
    /// row: `R:R1;R:R1;`). The client then holds those rows.
    fn read_rows_from_first_again(
        &mut self,
        st: &St,
        rec: &Rec,
        rows: &[Vec<Value>],
        whole: bool,
    ) -> Result<(), Signal> {
        if rows.len() > 1 {
            self.read_refilled_row(st, rec, &rows[0])?;
        }
        let mut held = Vec::new();
        for r in rows {
            held.push(self.read_refilled_row(st, rec, r)?);
        }
        let first = self.read_refilled_row(st, rec, &rows[0])?;
        {
            let mut s = st.borrow_mut();
            held[0].shown = first.shown;
            s.window.set_rows(held);
            s.window.from_start = true;
            s.window.eof = whole;
            s.window.whole = whole;
            s.window.read_to_end = false;
            s.window_read_up = false;
            s.window_top_unread = false;
            s.read_up_from_last = ReadUpFromLast::Off;
            s.opened_on_moved_rec = false;
            s.settled_first_row = false;
            s.refresh.cancel();
            s.cursor = Cursor::Row;
        }
        Ok(())
    }

    /// After an action that read a later row once more first (`note_client_row_at_action`) and kept the rows: with Rec on the
    /// first of them the client reads that row, each row, and the first once more, as when the held row is gone (corpus PR
    /// 2971, W_MoveFirst_Edit_H2_S2 `R:R10;R:R10;R:R20;R:R10;`, W_Keep_Edit_H3_S2
    /// `R:R10;R:R10;R:R20;R:R30;R:R10;`, with or without `CurrPage.Update`, W_KeepNoUpd and W_MoveFirstUpd). With Rec left on the row it was on,
    /// the refresh main runs gives BC's reads (W_Nothing_Edit_H3_S2).
    fn reread_kept_rows_after_unread_row(&mut self, st: &St) -> Result<bool, Signal> {
        if !st.borrow().client_arrival.read_unread_row {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        let mut rows = self.view_rows(&rec, load_size() + 1)?;
        let longer = exceeds_a_load(rows.len());
        rows.truncate(load_size());
        let table = self.table(&rec)?;
        let now = self.row_key(&rec)?;
        let same = {
            let s = st.borrow();
            rows.len() == s.window.len()
                && s.window
                    .iter()
                    .zip(&rows)
                    .all(|(w, r)| Self::same_key(&table.primary_key(r), &w.key))
        };
        if !same
            || !rows
                .first()
                .is_some_and(|r| Self::same_key(&table.primary_key(r), &now))
        {
            return Ok(false);
        }
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::TempWorksheetRefillReadOrder);
        self.read_rows_from_first_again(st, &rec, &rows, !longer)?;
        Ok(true)
    }

    /// A List with InsertAllowed, ModifyAllowed and DeleteAllowed false: an action that rebuilds its temporary rows is read as on a
    /// temporary Worksheet (corpus:"LT UJ Temp List Tests" UJ_Temp_List_ThreeNewRows, UJ_Temp_List_OneRowRebuilt, corpus
    /// branch al-runtime-rs-staging-uj 1dc037a8; former assumption `list-action-rebuilds-rows` (pinned on corpus master since bump 1030) until the bump).
    fn temp_list_without_writes(&mut self, st: &St) -> bool {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        engine.object_facts[object].page_type == Some(al_ir::PageType::List)
            && ["InsertAllowed", "ModifyAllowed", "DeleteAllowed"].iter().all(|p| {
                engine.program.objects[object]
                    .properties
                    .iter()
                    .any(|(k, v)| k.eq_ignore_ascii_case(p) && v.trim().eq_ignore_ascii_case("false"))
            })
    }

    /// Whether a row the client holds is no longer in the table.
    fn held_row_gone(&mut self, st: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let held: Vec<WindowRow> = st.borrow().window.to_vec();
        for w in &held {
            let probe = Rc::new(RefCell::new(rec.borrow().working_copy()));
            probe.borrow_mut().filters.clear();
            let mut pk = w.key.clone();
            self.ret_used = true;
            if !matches!(self.record_op(RecordOp::Get, &probe, &mut pk)?, Value::Boolean(true)) {
                return Ok(true);
            }
        }
        Ok(false)
    }

    /// The reads from row `at` of `rows` (the view from its start), then OnAfterGetCurrRecord on it; the client then holds the
    /// rows it read.
    pub(super) fn read_refilled_rows(&mut self, st: &St, rows: &[Vec<Value>], at: usize) -> Result<(), Signal> {
        self.read_refilled_rows_as(st, rows, at, Walk::Plain)
    }

    /// A ListPart whose control's OnValidate ran `CurrPage.Update` (with or without `false`) on a Document host whose row did not
    /// change, standing on a later row of its view than the first: it stays on that row. It reads from the row to the end of the
    /// view, the row again when it moved, the rows before it back to the first, then the row twice and OnAfterGetCurrRecord
    /// (writer TH, corpus:"LT TH Part Update Cursor"/TH_Line2_UpdateTrue `R2 R3 R2 R1 R2 R2 C2`, corpus:"LT TH Part Update Cursor"/TH_Line2_UpdateFalse
    /// TH_Line2_UpdateFalse, corpus:"LT TH Part Update Cursor"/TH_Line3_UpdateFalse `R3 R2 R1 R3 R3 C3`, corpus:"LT TH Part Update Cursor"/TH_Walk_UpdateTrue TH_Walk_*; on branch al-runtime-rs-staging-pub-th,
    /// assumption part-keeps-row-after-update-in-validate). `rows` is the view from its start, up to a window.
    pub(super) fn read_part_rows_around(&mut self, st: &St, rows: &[Vec<Value>], at: usize) -> Result<(), Signal> {
        self.read_refilled_rows_as(st, rows, at, Walk::Part)
    }

    /// A ListPart after `CurrPage.Update` of its control on its new row, standing on row `at` (`part_new_row_update.rs`): the walk of
    /// `read_part_rows_around`, its OnFindRecord asked with `which` and its OnNextRecord called for each step. Without
    /// OnAfterGetCurrRecord the walk ends before the reads of the current row (corpus pull request 2724, `NPX R3 B * Tests` `item log`;
    /// corpus:"PG NV New Row Page Variable"/Split_NewRow_RecordFieldsThenVariableWithUpdate `... AGR 20000 | AGR 10000`).
    pub(super) fn read_part_rows_after_new_row(
        &mut self,
        st: &St,
        rows: &[Vec<Value>],
        at: usize,
        which: &'static str,
    ) -> Result<(), Signal> {
        self.read_refilled_rows_as(st, rows, at, Walk::NewRow(which))
    }

    /// A part whose host reads its row again, by its own `CurrPage.Update` (`part_host_update.rs`) or by the one of another part
    /// (`part_new_row_others.rs`): the walk of `read_part_rows_after_new_row`. Without OnAfterGetCurrRecord a part on a later row
    /// reads that row once more first (corpus pull request 2724, `NPX R3 C * Tests` `C_NoAgcr*R2_*` `item log`
    /// `O.AGR(20000 ..) O.FIND(=> true 20000) O.AGR(20000 ..)`).
    pub(super) fn read_other_part_rows_around(
        &mut self,
        st: &St,
        rows: &[Vec<Value>],
        at: usize,
    ) -> Result<(), Signal> {
        self.read_refilled_rows_as(st, rows, at, Walk::OtherPart)
    }

    /// A linked part its host reads again (`part_reload_landing.rs`): the walk of `read_other_part_rows_around` without the read
    /// of the row before it, over the rows of one load (`part_load.rs`).
    /// `kept`: the part held this row already; one in another key then reads it once more before the walk.
    pub(super) fn read_reloaded_part_rows_around(
        &mut self,
        st: &St,
        load: &PartLoad,
        kept: bool,
    ) -> Result<(), Signal> {
        let pages_up = load.pages_up;
        self.read_refilled_rows_as(st, &load.rows, load.at, Walk::Reload { kept, pages_up })?;
        let window = &mut st.borrow_mut().window;
        if load.more_above {
            window.from_start = false;
        }
        if load.shows_end {
            window.note_short_fill();
        }
        if let Some(counted) = load.counted_above {
            window.keep_count_above(load.at, counted);
        }
        window.page_above_open = load.more_above;
        Ok(())
    }

    /// Reads the rows from `next` on, the second page downward of a reload: the landed line and the last row read come first
    /// (`r701 r739..741`, corpus PR 3222 cell HXWV_1_0_50_20).
    fn read_page_down(
        &mut self,
        st: &St,
        rec: &Rec,
        rows: &[Vec<Value>],
        at: usize,
        next: usize,
    ) -> Result<Vec<WindowRow>, Signal> {
        self.read_refilled_row(st, rec, &rows[at])?;
        self.read_refilled_row(st, rec, &rows[next - 1])?;
        rows[next..]
            .iter()
            .map(|r| self.read_refilled_row(st, rec, r))
            .collect()
    }

    fn read_refilled_rows_as(&mut self, st: &St, rows: &[Vec<Value>], at: usize, walk: Walk) -> Result<(), Signal> {
        let part = walk != Walk::Plain;
        // `drives`: the walk in which OnNextRecord steps. Without OnAfterGetCurrRecord it and a `Plain` walk
        // (`header_refill.rs`) end before the two reads of the row; Rec is put back on it unread.
        let (which, drives) = match walk {
            Walk::Plain | Walk::Part => ("=>", false),
            Walk::NewRow(which) => (which, true),
            Walk::OtherPart | Walk::Reload { .. } => ("=>", true),
        };
        let steps = drives && self.declares(st, "onnextrecord");
        let ends_unread = walk != Walk::Part && !self.declares(st, "onaftergetcurrrecord");
        st.borrow_mut().reread_at_close = false;
        let rec = self.page_rec(st);
        let before = self.xrec_before_move(st);
        let window_end = rows.len().min(at + load_size());
        // A part with OnFindRecord runs it with '=>' before its first read and with '=' before its last (corpus:"PG R7099 Probe"
        // PG7099_Doc_Line2_Note `F(=>);R2;R3;R2;R1;R2;F(=);R2;C2`, _Line3_ `F(=>);R3;R2;R1;R3;F(=);R3;C3`, on Document, Card and
        // ListPlus hosts; `both_later_row` and the exact issue 7820 later-cursor cell call it with such a part).
        let find = part && self.declares(st, "onfindrecord");
        if walk == Walk::OtherPart && ends_unread && at > 0 {
            self.read_refilled_row(st, &rec, &rows[at])?;
        }
        if find {
            self.part_find_on_row(st, &rec, &rows[at], which)?;
        }
        // A part whose view is sorted by a key other than the primary key reads the row once more at the start, once more after the
        // rows below it (also on its first row) and once more before the last pair (pinned for the two shapes below). A reload
        // reads so on any place of the view; the read at the start only when the part held this row (`Walk::Reload`).
        let reload = matches!(walk, Walk::Reload { .. });
        let by_order_key = part && self.part_reads_once_more_at(st, &rec, (!reload).then_some((rows.len(), at)));
        let mut held = Vec::new();
        if (at > 0 && !part) || by_order_key && !matches!(walk, Walk::Reload { kept: false, .. }) {
            self.read_refilled_row(st, &rec, &rows[at])?;
        }
        for (n, r) in rows[at..window_end].iter().enumerate() {
            if steps && n > 0 {
                self.nav_next(st, 1)?;
            }
            held.push(self.read_refilled_row(st, &rec, r)?);
        }
        if steps && window_end == rows.len() {
            self.nav_next(st, 1)?;
        }
        if window_end > at + 1 && (at > 0 || by_order_key || ends_unread) {
            self.read_refilled_row(st, &rec, &rows[at])?;
        }
        if at > 0 || by_order_key || ends_unread {
            let mut above = Vec::new();
            for (n, r) in rows[..at].iter().rev().enumerate() {
                if steps {
                    self.nav_next(st, -1)?;
                }
                if matches!(walk, Walk::Reload { pages_up, .. } if pages_up.begins_at(n)) {
                    self.read_refilled_row(st, &rec, &rows[at])?;
                    self.read_refilled_row(st, &rec, &rows[at - n])?;
                }
                above.push(self.read_refilled_row(st, &rec, r)?);
            }
            if steps {
                self.nav_next(st, -1)?;
            }
            above.reverse();
            above.extend(held);
            held = above;
        }
        if reload && window_end < rows.len() {
            held.extend(self.read_page_down(st, &rec, rows, at, window_end)?);
        }
        // A page that finds no row reads the line and the top row, and the line once less after it (corpus PR 3222, cell
        // X_D1_A40: `r200 r120 r200 c200`).
        let empty_page = matches!(walk, Walk::Reload { pages_up, .. } if pages_up.third_finds_nothing(at));
        if empty_page {
            self.read_refilled_row(st, &rec, &rows[at])?;
            self.read_refilled_row(st, &rec, &rows[0])?;
        }
        // On its first row such a reload has one read less (corpus PR 3123: `r60 r20 r40 r10 r50 r30 r60 r60 r60 c60`).
        let one_less = part && at == 0 && (window_end == 1 || reload && by_order_key);
        if !one_less && !empty_page && !ends_unread {
            self.read_refilled_row(st, &rec, &rows[at])?;
        }
        if by_order_key {
            self.read_refilled_row(st, &rec, &rows[at])?;
        }
        if find && !ends_unread {
            self.part_find_on_row(st, &rec, &rows[at], "=")?;
        }
        let current = if ends_unread {
            let shown = held[at].shown.clone();
            rec.borrow_mut().fields = shown.into();
            held[at].clone()
        } else {
            self.read_refilled_row(st, &rec, &rows[at])?
        };
        let whole = !exceeds_a_load(rows.len()) && held.len() == rows.len();
        {
            let mut s = st.borrow_mut();
            if let Some(w) = held.get_mut(at) {
                w.shown = current.shown;
            }
            hold_refilled_rows(&mut s, held, whole);
            s.cursor = Cursor::Row;
            if reload && ends_unread {
                // The walk ends with the rows above the line, nearest first: the top row is the last one read.
                s.last_row_read = rows.first().cloned().map_or_else(Default::default, LastRowRead::Row);
            }
        }
        self.current_record_trigger(st, before)
    }

    /// A part sorted by a key other than the primary key reads its row once more (see `read_refilled_rows_as`): pinned for a view
    /// of three rows on its second row and one of two rows on its first, on a part with both row triggers and without OnFindRecord
    /// or OnNextRecord (corpus:"PG R6889 RS Probe"/PG6889RS_Step2_OrderKeyTreeAutoSplitKeyInlineRenumber PG6889RS_Step2_ and corpus:"PG R6889 RS Probe"/PG6889RS_Step2a_OrderKeySortOnly _Step2a_, rows 10000, 30000, 20000 in key
    /// order, standing on 30000: `R30;R30;R20;R30;R10;R30;R30;R30;C30` after the action's own read; corpus:"PG R6889 RS Probe"/PG6889RS_Step4_EmptyPartFilteredHostTypeResetsFields _Step4_, rows 10000,
    /// 20000 standing on 10000: `R10;R10;R20;R10;R10;R10;C10`). Another place keeps the reads of the primary key (not pinned).
    /// `place`: the number of rows and the row the part stands on; `None` for a reload, whose cells hold any place (corpus PR 3123,
    /// `SubformShownLineViewTests.al`: `r40 r40 r10 r50 r30 r40 r20 r60 r40 r40 r40 c40`).
    fn part_reads_once_more_at(&self, st: &St, rec: &Rec, place: Option<(usize, usize)>) -> bool {
        let other_key = {
            let r = rec.borrow();
            r.key != 0 || r.adhoc.is_some()
        };
        other_key
            && st.borrow().host.is_some()
            && self.is_list(st)
            && matches!(place, None | Some((3, 1) | (2, 0)))
            && !self.declares(st, "onfindrecord")
            && !self.declares(st, "onnextrecord")
            && self.declares(st, "onaftergetrecord")
            && self.declares(st, "onaftergetcurrrecord")
    }

    /// [`Self::part_reads_once_more_at`] for the row `key` the part stands on, read from the table.
    pub(super) fn part_reads_once_more(&mut self, st: &St, rec: &Rec, key: &[Value]) -> Result<bool, Signal> {
        if st.borrow().host.is_none() || rec.borrow().key == 0 && rec.borrow().adhoc.is_none() {
            return Ok(false);
        }
        let rows = self.view_rows(rec, load_size() + 1)?;
        let table = self.table(rec)?;
        let at = rows.iter().position(|r| Self::same_key(&table.primary_key(r), key));
        let once_more = at.is_some_and(|at| self.part_reads_once_more_at(st, rec, Some((rows.len(), at))));
        // A tree part in another key whose action leaves it on another place of its view (or on none: corpus:"PG R6889 RS Probe"/RunStep4
        // RunStep4 starts on an empty part and the reads of corpus:"PG R6889 RS Probe"/PG6889RS_Step4_EmptyPartFilteredHostTypeResetsFields `R20;R20;R20;R10;R20;R20;R20;C20;R10;R10;R10;C10` are a different
        // walk) is not pinned.
        if !once_more && at.is_some() && self.has_tree_repeater(st) {
            return unsupported(
                "an action of a tree part sorted by another key than the primary key, other than on the second of three rows or the first of two (the reads are not pinned)",
            );
        }
        Ok(once_more)
    }

    /// OnFindRecord(`which`) of part `st` with Rec on `row`. Pinned for a trigger that finds the row it stands on
    /// (corpus:"PG R7099 Probe": `exit(Rec.Find(Which))`); one that answers false or moves Rec to another row is refused.
    fn part_find_on_row(&mut self, st: &St, rec: &Rec, row: &[Value], which: &str) -> Result<(), Signal> {
        rec.borrow_mut().fields = row.to_vec().into();
        let held = self.row_key(rec)?;
        let found = self.nav_find(st, which)?;
        if !found || !Self::same_key(&self.row_key(rec)?, &held) {
            return unsupported(
                "a part's OnFindRecord that does not find the row the part stands on, among the reads after CurrPage.Update (not pinned)",
            );
        }
        Ok(())
    }
}

/// Which reads `read_refilled_rows_as` makes.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Walk {
    /// A page of its own.
    Plain,
    /// A part after its control's `CurrPage.Update` (`read_part_rows_around`).
    Part,
    /// A part after its control's `CurrPage.Update` on its new row (`read_part_rows_after_new_row`), with the Which its
    /// OnFindRecord gets first.
    NewRow(&'static str),
    /// A part whose host reads again (`read_other_part_rows_around`).
    OtherPart,
    /// A linked part that lands from the key it held (`read_reloaded_part_rows_around`); `kept`: on that key.
    Reload { kept: bool, pages_up: PagesUp },
}

/// The client holds `held`, read from the start of the view; `whole`: these are all its rows.
pub(super) fn hold_refilled_rows(s: &mut PageState, held: Vec<WindowRow>, whole: bool) {
    s.window.set_rows(held);
    s.window.from_start = true;
    s.window.eof = whole;
    s.window.whole = whole;
    s.window.read_to_end = false;
    s.window_read_up = false;
    s.window_top_unread = false;
    s.read_up_from_last = ReadUpFromLast::Off;
    s.opened_on_moved_rec = false;
    s.settled_first_row = false;
    s.refresh.cancel();
}
