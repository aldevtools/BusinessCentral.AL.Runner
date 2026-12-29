//! A Worksheet over a temporary or a stored table that was empty at the open and that a control's OnValidate filled (al-runner
//! issues 12186, 12355, 12411): the page shows the row Rec is on, a tree its first row. Entry points: `reread_refill_of_page_empty_at_open`
//! (the first fill), `reread_next_refill` (a later one), `read_client_row_of_refilled_page` (Close and SetValue after a fill).

use super::state::ValidateStart;
use super::state::client_arrival::{Step, StoredFill};
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::{PageMethod, PageRecv};

impl Session {
    /// The client reads from Rec's row to the end of the window, that row again when it moved, the rows before it, then the row
    /// twice and runs OnAfterGetCurrRecord, without that trigger it ends before the two reads
    /// (corpus-pr2947:"PGWR Empty BOTH Tests" E_Fld_Edit_BOTH_N2_First_UpdF `R101;R102;R101;R101;C101;`,
    /// E_Fld_Edit_BOTH_N3_Get102_UpdF; corpus-pr2947:"PGWR Empty AGR Tests" E_Fld_Edit_AGR_N2_Last_UpdF `R102;R101;`;
    /// the same for OpenView, `Update(true)` and one row). A stored table, assumption `stored-worksheet-header-fill`:
    /// corpus-pr3060:"PGWF SF Both Tests"/More, and a tree corpus-pr3060:"PGWF Tree None Tests"/N5_A_First.
    /// On a page `plain_refill_page` accepts, by the first call after the open. `by_update`: the OnValidate ran
    /// `CurrPage.Update`. Returns whether it handled the refresh.
    pub(super) fn reread_refill_of_page_empty_at_open(&mut self, st: &St, by_update: bool) -> Result<bool, Signal> {
        {
            let s = st.borrow();
            if !s.client_arrival.opened_without_rows
                || !s.opened_by_test
                || s.client_arrival.step != Step::SetFromOpen
                || s.cursor != Cursor::None
                || s.draft
                || !s.window.is_empty()
            {
                return Ok(false);
            }
        }
        if !self.has_source(st) || !self.builds_moves_after_refill(st, by_update)? {
            return Ok(false);
        }
        self.read_refilled_view(st, None, by_update)
    }

    /// A header field's refill of a page whose stored rows a header field filled before (`ClientArrival::stored_fill`):
    /// the client keeps its row when its key is in the view again, else it goes to Rec's row. Built without
    /// OnAfterGetCurrRecord and for a view the OnValidate left as it was. A third fill is built with OnAfterGetRecord or on a
    /// tree; on a flat or indented page without row triggers it is not measured (assumption `stored-worksheet-header-fill`:
    /// corpus-pr3060:"PGWF SF None Tests"/Other, corpus-pr3060:"PGWF SF Agr Tests"/Fewer,
    /// corpus-pr3060:"PGWF SF Tree Agr Tests"/More, corpus-pr3060:"PGWF SF Ind Tests"/Same). With OnAfterGetRecord, a fill
    /// that ran `CurrPage.Update(true)` is measured on a flat page only, not on an indented page or a tree.
    pub(super) fn reread_next_refill(&mut self, st: &St, start: &ValidateStart, by_update: bool) -> Result<(), Signal> {
        let get = self.declares(st, "onaftergetrecord");
        let third = matches!(st.borrow().client_arrival.stored_fill, StoredFill::Later { .. })
            && !get
            && !self.has_tree_repeater(st);
        let saved_indented = get && Self::saved_fill(st, by_update) && self.has_indented_repeater(st);
        if !third
            && !saved_indented
            && st.borrow().cursor == Cursor::Row
            && !self.declares(st, "onaftergetcurrrecord")
            && self.same_view_as_at_validate(st, start)
            && self.read_refilled_view(st, Some(start), by_update)?
        {
            return Ok(());
        }
        self.refuse_row_after_update()
    }

    /// A header field's OnValidate that ran no `CurrPage.Update` on a filled page: BC shows a second fill as with it
    /// (assumption `stored-worksheet-header-fill`:
    /// corpus-pr3060:"PGWF SF None Tests"/Same_NoUpd, corpus-pr3060:"PGWF SF None Tests"/More_NoUpd,
    /// corpus-pr3060:"PGWF SF Agr Tests"/Fewer_NoUpd). One that filled no rows changes nothing, when it left the view and Rec's
    /// key. A trigger that turned MarkedOnly on or ran CurrPage.SaveRecord is not measured.
    pub(super) fn reread_later_fill_without_update(&mut self, st: &St, start: &ValidateStart) -> Result<(), Signal> {
        if matches!(
            st.borrow().client_arrival.stored_fill,
            StoredFill::None | StoredFill::FirstWithoutUpdate
        ) {
            return Ok(());
        }
        let rec = self.page_rec(st);
        if start.saves_asked != st.borrow().saves_asked || rec.borrow().marked_only {
            return self.refuse_row_after_update();
        }
        if self.refilled_rows_changed(st, start.writes)? {
            return self.reread_next_refill(st, start, false);
        }
        let then = self.table(&rec)?.primary_key(&start.fields);
        if !self.same_view_as_at_validate(st, start) || !Self::same_key(&self.row_key(&rec)?, &then) {
            return self.refuse_row_after_update();
        }
        Ok(())
    }

    /// Whether a row the client holds changed, or a row of the view was written, since the write mark `since`. The mark is
    /// global, so a write to another table is no fill. Refuses when rows were only deleted and none of these shows it.
    fn refilled_rows_changed(&mut self, st: &St, since: (i64, u64)) -> Result<bool, Signal> {
        let now = self.write_mark();
        if now == since {
            return Ok(false);
        }
        if self.held_rows_changed(st, since.0)? {
            return Ok(true);
        }
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        for row in self.view_rows(&Self::full_view(&rec), usize::MAX)? {
            let probe = Rc::new(RefCell::new(rec.borrow().clone()));
            if self.row_written_at(&probe, &table, &row)?.is_some_and(|m| m > since.0) {
                return Ok(true);
            }
        }
        if now.0 == since.0 {
            return self.refuse_row_after_update();
        }
        Ok(false)
    }

    fn same_view_as_at_validate(&self, st: &St, start: &ValidateStart) -> bool {
        let rec = self.page_rec(st);
        let mut then = rec.borrow().clone();
        then.filters = start.filters.clone().into();
        then.key = start.key;
        let then = Rc::new(RefCell::new(then));
        self.same_list_view(
            &super::actions::ListView::of(&Self::full_view(&then).borrow()),
            &super::actions::ListView::of(&Self::full_view(&rec).borrow()),
        )
    }

    /// Reads the rows of the view and leaves the client on its row: the first fill (`next` is `None`) or a later one. False, and
    /// nothing read, in a shape that is not built.
    fn read_refilled_view(&mut self, st: &St, next: Option<&ValidateStart>, by_update: bool) -> Result<bool, Signal> {
        if !self.plain_refill_page(st)? || !self.is_worksheet(st) || !self.top_level_refill_list(st) {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        if !rec.borrow().ascending || rec.borrow().adhoc.is_some() {
            return Ok(false);
        }
        let level = if self.has_tree_repeater(st) {
            let level = self.tree_level_field(st)?;
            if level.is_none() {
                return Ok(false);
            }
            level
        } else {
            None
        };
        // With a row trigger measured up to a load with Rec on the first, a middle and the last row
        // (corpus-pr2971:"PGWR Action Reads Tests" W_ZoneFillMidCur_Edit_H0_S1_None_N20, W_ZoneFillLast_Edit_H0_S1_None_N19).
        // Past a load the walk after the open reads rows again that the runner does not
        // (corpus-pr2971:"PGWR Action Reads Tests" W_ZoneFill_Edit_H0_S1_None_N21).
        let triggers = self.declares(st, "onaftergetrecord") || self.declares(st, "onaftergetcurrrecord");
        let limit = if triggers || rec.borrow().temporary {
            load_size() + 1
        } else {
            usize::MAX
        };
        let rows = self.view_rows(&Self::full_view(&rec), limit)?;
        if rows.is_empty() || (limit != usize::MAX && exceeds_a_load(rows.len())) {
            return Ok(false);
        }
        let table = self.table(&rec)?;
        let row_of = |key: &[Value]| rows.iter().position(|r| Self::same_key(&table.primary_key(r), key));
        let now = self.row_key(&rec)?;
        let on_rec = match row_of(&now) {
            Some(at) => at,
            // The OnValidate filled the table through another record: Rec is blank and the client reads from the first row.
            None if next.is_none() && !rec.borrow().temporary && Self::blank_row_key(&now)? => 0,
            None => return Ok(false),
        };
        let saved = Self::saved_fill(st, by_update);
        // The row the reads start on, the row the client stands on after them, and whether it reads its row once more first.
        // With Rec on another row it does, but not after `CurrPage.Update(true)` (assumption `stored-worksheet-header-fill`:
        // corpus-pr3067:"PGFF UpdT Agr Tests"/E_More_UpdT, corpus-pr3067:"PGFF UpdT Agr Tests"/E_Fewer_UpdT,
        // corpus-pr3067:"PGFF UpdT Agr Tests"/E_Same_UpdT).
        let (from, stands, again) = match next.and_then(|start| row_of(&table.primary_key(&start.fields))) {
            Some(client) => (client, client, on_rec != client && !saved),
            None if level.is_none() => (on_rec, on_rec, false),
            None if next.is_none() || on_rec == 0 => (on_rec, 0, false),
            None => return Ok(false),
        };
        let expanded = next.map(|start| start.expanded.clone()).unwrap_or_default();
        if let Some(level) = level {
            let shown = Self::tree_visible(&self.tree_rows(&rec, level)?, &expanded);
            let key = table.primary_key(&rows[stands]);
            if !shown.iter().any(|k| Self::same_key(k, &key)) {
                return Ok(false);
            }
        }
        assume(if rec.borrow().temporary {
            Assumption::TempWorksheetRefillReadOrder
        } else {
            Assumption::StoredWorksheetHeaderFill
        });
        if level.is_some() {
            rec.borrow_mut().filters = Self::full_view(&rec).borrow().filters.clone();
        }
        self.read_rows_after_empty_open(st, &rows, from, again)?;
        if level.is_some() {
            let row = st.borrow().window[stands].shown.clone();
            rec.borrow_mut().fields = row.into();
            {
                let mut s = st.borrow_mut();
                s.expanded = expanded;
                s.tree_hidden.clear();
            }
            self.apply_tree_cut(st)?;
            self.split_tree_window(st, level);
        }
        let temporary = rec.borrow().temporary;
        let mut s = st.borrow_mut();
        s.client_arrival.step = Step::Other;
        s.client_arrival.stored_fill = match next {
            _ if temporary => StoredFill::None,
            None if !by_update => StoredFill::FirstWithoutUpdate,
            None => StoredFill::First { saved },
            Some(_) => StoredFill::Later { saved },
        };
        Ok(true)
    }

    /// The OnValidate ran `CurrPage.Update` and it saves the record.
    fn saved_fill(st: &St, by_update: bool) -> bool {
        by_update && !st.borrow().refresh.update_false()
    }

    fn blank_row_key(key: &[Value]) -> Result<bool, Signal> {
        for v in key {
            if !crate::recmeta::is_blank(v)? {
                return Ok(false);
            }
        }
        Ok(true)
    }

    /// Whether the runner makes BC's reads in the moves and the close after the first fill. A temporary table: the shape measured
    /// first, a flat list, no filter and the primary key. A stored table: a page without row triggers or with OnAfterGetRecord
    /// only, flat or a tree over a field, or a flat page with both in the primary key and fewer rows than a load. Not built: a third
    /// read per move by another key, `Last` on the last row of a full load, a page with OnAfterGetCurrRecord only and a tree with it.
    /// Without `CurrPage.Update` a stored table is built for the flat page with both triggers only.
    fn builds_moves_after_refill(&mut self, st: &St, by_update: bool) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let tree = self.has_tree_repeater(st);
        if rec.borrow().temporary {
            return Ok(!tree && self.temp_refill_source(st));
        }
        let get = self.declares(st, "onaftergetrecord");
        if !self.declares(st, "onaftergetcurrrecord") {
            return Ok(by_update);
        }
        Ok(get && !tree && rec.borrow().key == 0 && self.view_row_count(st)? < load_size() as i32)
    }

    /// Whether `st` is a page whose stored rows a header field filled and whose OnAfterGetRecord is its only row trigger.
    fn refilled_get_record_only(&self, st: &St) -> bool {
        st.borrow().client_arrival.stored_fill != StoredFill::None
            && st.borrow().cursor == Cursor::Row
            && self.declares(st, "onaftergetrecord")
            && !self.declares(st, "onaftergetcurrrecord")
    }

    /// Close and SetValue of a header field first read the client's row when OnAfterGetRecord ran for another row last
    /// (`PageState::agr_row`), on a page `refilled_get_record_only` accepts.
    pub(in crate::pages) fn read_client_row_of_refilled_page(&mut self, st: &St) -> Result<(), Signal> {
        if !self.refilled_get_record_only(st) {
            return Ok(());
        }
        let key = self.row_key(&self.page_rec(st))?;
        let at = {
            let s = st.borrow();
            if s.agr_row.as_ref().is_some_and(|k| Self::same_key(k, &key)) {
                return Ok(());
            }
            s.window.iter().position(|w| Self::same_key(&w.key, &key))
        };
        let Some(at) = at else {
            return self.refuse_row_after_update();
        };
        assume(Assumption::StoredWorksheetHeaderFill);
        self.read_held_row(st, at)
    }

    /// An action on a page whose stored rows a header field filled. With OnAfterGetRecord BC reads the client's row twice before
    /// the trigger and the view again after it; on a tree the rows after an action that fills it again differ. Neither is built,
    /// nor an action after `Update(true)`, with OnAfterGetCurrRecord, or on an indented page after the first fill. Served
    /// (assumption `stored-worksheet-header-fill`): the flat page after a fill, corpus-pr3060:"PGWF Act Tests"/F1_Read, and
    /// the indented one after a second fill, corpus-pr3060:"PGWF SF Ind Tests"/Same.
    pub(super) fn refuse_action_on_refilled_page(&mut self, st: &St) -> Result<(), Signal> {
        let (first, saved) = match st.borrow().client_arrival.stored_fill {
            StoredFill::None | StoredFill::FirstWithoutUpdate => return Ok(()),
            StoredFill::First { saved } => (true, saved),
            StoredFill::Later { saved } => (false, saved),
        };
        if saved
            || self.has_tree_repeater(st)
            || self.declares(st, "onaftergetrecord")
            || self.declares(st, "onaftergetcurrrecord")
            || (first && self.has_indented_repeater(st))
        {
            return self.refuse_row_after_update();
        }
        let mark = self.write_mark();
        st.borrow_mut().client_arrival.action_writes = Some(mark);
        Ok(())
    }

    fn has_indented_repeater(&self, st: &St) -> bool {
        let engine = self.engine();
        page_of(&engine, st)
            .controls
            .iter()
            .any(|c| c.kind == ir::ControlKind::Repeater && c.prop("indentationcolumn").is_some())
    }

    /// Only actions that read, move Rec or do nothing are measured on a filled page: one that asked for `CurrPage.Update` or
    /// changed the rows is refused.
    pub(super) fn refuse_action_that_changed_refill(&mut self, st: &St, refresh_asked: bool) -> Result<(), Signal> {
        let Some(since) = st.borrow_mut().client_arrival.action_writes.take() else {
            return Ok(());
        };
        if refresh_asked || self.refilled_rows_changed(st, since)? {
            return self.refuse_row_after_update();
        }
        Ok(())
    }

    /// A call of the test on a page `refilled_get_record_only` accepts. Measured: the moves, `GoToKey`, `Expand`, `IsExpanded`,
    /// `Close` and `OK`; a filter ends BC's reads on the last row and not on the client's, which is not built.
    pub(super) fn refuse_unbuilt_call_on_refilled_page(
        &self,
        st: &St,
        recv: PageRecv,
        call: PageMethod,
    ) -> Result<(), Signal> {
        // The page's own calls (`CurrPage.Update`) are not the test's.
        let built = recv == PageRecv::Page
            || matches!(
                call,
                PageMethod::First
                    | PageMethod::Next
                    | PageMethod::Previous
                    | PageMethod::Last
                    | PageMethod::GoToKey
                    | PageMethod::Expand
                    | PageMethod::IsExpanded
                    | PageMethod::Close
                    | PageMethod::OK
                    | PageMethod::Filter
                    | PageMethod::Caption
                    | PageMethod::Editable
            );
        if !built && self.refilled_get_record_only(st) {
            return self.refuse_row_after_update();
        }
        Ok(())
    }

    /// The page shows no row while its view has rows, or a header field refills the stored rows once more
    /// (`ClientArrival::stored_fill`) in a shape `reread_next_refill` does not build.
    pub(super) fn refuse_row_after_update<T>(&self) -> Result<T, Signal> {
        unsupported(super::filter_new_line::UPDATE_ON_NO_ROW)
    }
}
