//! A Worksheet over a temporary or a stored table that was empty at the open and that a control's OnValidate filled (al-runner
//! issues 12186, 12355, 12411): the page shows the row Rec is on, a tree its first row. Entry points: `reread_refill_of_page_empty_at_open`
//! (the first fill), `reread_next_refill` (a later one), `read_client_row_of_refilled_page` (Close and SetValue after a fill).

use super::state::ValidateStart;
use super::state::client_arrival::Step;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

impl Session {
    /// The client reads from Rec's row to the end of the window, that row again when it moved, the rows before it, then the row
    /// twice and runs OnAfterGetCurrRecord, without that trigger it ends before the two reads
    /// (corpus-pr2947:"PGWR Empty BOTH Tests" E_Fld_Edit_BOTH_N2_First_UpdF `R101;R102;R101;R101;C101;`,
    /// E_Fld_Edit_BOTH_N3_Get102_UpdF; corpus-pr2947:"PGWR Empty AGR Tests" E_Fld_Edit_AGR_N2_Last_UpdF `R102;R101;`;
    /// the same for OpenView, `Update(true)` and one row).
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
        self.read_refilled_view(st, None)
    }

    /// A header field's `CurrPage.Update` on a page whose stored rows a header field filled before (`ClientArrival::refilled_stored`):
    /// the client keeps its row when its key is in the view again, else it goes to Rec's row. Built without
    /// OnAfterGetCurrRecord and for a view the OnValidate left as it was.
    pub(super) fn reread_next_refill(&mut self, st: &St, start: &ValidateStart) -> Result<(), Signal> {
        if st.borrow().cursor == Cursor::Row
            && !self.declares(st, "onaftergetcurrrecord")
            && self.same_view_as_at_validate(st, start)
            && self.read_refilled_view(st, Some(start))?
        {
            return Ok(());
        }
        self.refuse_row_after_update()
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
    fn read_refilled_view(&mut self, st: &St, next: Option<&ValidateStart>) -> Result<bool, Signal> {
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
        // The row the reads start on, the row the client stands on after them, and whether it reads its row once more first.
        let (from, stands, again) = match next.and_then(|start| row_of(&table.primary_key(&start.fields))) {
            Some(client) => (client, client, on_rec != client),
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
        assume(Assumption::TempWorksheetRefillReadOrder);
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
        s.client_arrival.refilled_stored = !temporary;
        Ok(true)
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
        st.borrow().client_arrival.refilled_stored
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
        assume(Assumption::TempWorksheetRefillReadOrder);
        self.read_held_row(st, at)
    }

    /// An action on a page whose stored rows a header field filled. With OnAfterGetRecord BC reads the client's row twice before
    /// the trigger and the view again after it; on a tree the rows after an action that fills it again differ. Neither is built.
    pub(super) fn refuse_action_on_refilled_page(&self, st: &St) -> Result<(), Signal> {
        let tree = st.borrow().client_arrival.refilled_stored && self.has_tree_repeater(st);
        if tree || self.refilled_get_record_only(st) {
            return self.refuse_row_after_update();
        }
        Ok(())
    }

    /// A call of the test on a page `refilled_get_record_only` accepts. Measured: the moves, `GoToKey`, `Expand`, `IsExpanded`,
    /// `Close` and `OK`; a filter ends BC's reads on the last row and not on the client's, which is not built.
    pub(super) fn refuse_unbuilt_call_on_refilled_page(&self, st: &St, call: PageMethod) -> Result<(), Signal> {
        let built = matches!(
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
    /// (`ClientArrival::refilled_stored`) in a shape `reread_next_refill` does not build.
    pub(super) fn refuse_row_after_update<T>(&self) -> Result<T, Signal> {
        unsupported(
            "CurrPage.Update on a page that shows no row (empty view or new line) while its view has rows (which row it shows then is not pinned)",
        )
    }
}
