//! A Worksheet over a temporary or a stored table that was empty at the open and that a control's OnValidate filled (al-runner
//! issues 12186, 12355, 12411). After the OnValidate, and after an action, the client loads the page again from Rec's view and goes
//! to Rec's row. Entry points: `reload_after_header_fill`, `reload_after_action_on_refilled_page`,
//! `read_client_row_of_refilled_page` (Close and SetValue after a fill).

use super::state::ValidateStart;
use super::state::client_arrival::Step;
use super::*;
use al_builtins::assumptions::{Assumption, assume};

/// What the client loads the page after.
#[derive(Clone, Copy)]
enum Load<'a> {
    /// The first fill of the page that was empty at the open.
    First,
    /// A later fill. `saved`: it ran `CurrPage.Update(true)`.
    Later {
        start: &'a ValidateStart,
        saved: bool,
    },
    Action,
}

impl Session {
    /// A header field's OnValidate ended. The client reads from Rec's row to the end of the window, that row again when it moved,
    /// the rows before it, then the row twice and runs OnAfterGetCurrRecord, without that trigger it ends before the two reads
    /// (corpus-pr2947:"PGWR Empty BOTH Tests" E_Fld_Edit_BOTH_N2_First_UpdF `R101;R102;R101;R101;C101;`,
    /// E_Fld_Edit_BOTH_N3_Get102_UpdF; corpus-pr2947:"PGWR Empty AGR Tests" E_Fld_Edit_AGR_N2_Last_UpdF `R102;R101;`;
    /// without `CurrPage.Update` the same: E_Fld_Edit_AGR_N2_First_NoUpd). A stored table, assumption
    /// `stored-worksheet-header-fill`: corpus-pr3060:"PGWF SF Both Tests"/More, and a tree
    /// corpus-pr3060:"PGWF Tree None Tests"/N5_A_First. Returns whether it handled the refresh.
    pub(super) fn reload_after_header_fill(
        &mut self,
        st: &St,
        start: &ValidateStart,
        by_update: bool,
    ) -> Result<bool, Signal> {
        if !st.borrow().client_arrival.filled {
            // A temporary table with MarkedOnly on or with `CurrPage.SaveRecord`: measured only with `CurrPage.Update`.
            let unmeasured = !by_update && self.has_source(st) && {
                let rec = self.page_rec(st);
                let r = rec.borrow();
                r.temporary && (r.marked_only || st.borrow().saves_asked != start.saves_asked)
            };
            return Ok(!unmeasured && self.first_fill_is_built(st)? && self.load_from_rec_view(st, Load::First)?);
        }
        if !self.refilled_rows_changed(st, start.writes)? {
            // An OnValidate that filled nothing: without `CurrPage.Update`, view and row as they were, the client keeps its rows.
            let rec = self.page_rec(st);
            let then = self.table(&rec)?.primary_key(&start.fields);
            if by_update || !self.same_view_as_at_validate(st, start) || !Self::same_key(&self.row_key(&rec)?, &then) {
                return self.refuse_row_after_update();
            }
            return Ok(true);
        }
        let saved = by_update && !st.borrow().refresh.update_false();
        if !self.later_fill_is_built(st, start, saved)
            || (!by_update && self.client_row_cannot_be_saved(st, start)?)
            || !self.load_from_rec_view(st, Load::Later { start, saved })?
        {
            return self.refuse_row_after_update();
        }
        Ok(true)
    }

    /// The first fill, after no test call but `First` or a SetValue that filled nothing. A temporary table: no filter and the
    /// primary key, a tree without OnAfterGetCurrRecord. A stored table: any page without OnAfterGetCurrRecord; with it a flat page
    /// with OnAfterGetRecord, in the primary key and with fewer rows than a load.
    fn first_fill_is_built(&mut self, st: &St) -> Result<bool, Signal> {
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
        if !self.has_source(st) {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        let tree = self.has_tree_repeater(st);
        let current = self.declares(st, "onaftergetcurrrecord");
        if rec.borrow().temporary {
            return Ok(!(tree && current) && self.temp_refill_source(st));
        }
        Ok(!current
            || self.declares(st, "onaftergetrecord")
                && !tree
                && rec.borrow().key == 0
                && self.view_row_count(st)? < load_size() as i32)
    }

    /// A later fill that kept the key. With `CurrPage.Update(true)` (`saved`) and OnAfterGetRecord it is measured only on a page
    /// without indentation.
    fn later_fill_is_built(&self, st: &St, start: &ValidateStart, saved: bool) -> bool {
        let kept_key = self.page_rec(st).borrow().key == start.key;
        let indented = saved && self.declares(st, "onaftergetrecord") && {
            let engine = self.engine();
            page_of(&engine, st)
                .controls
                .iter()
                .any(|c| c.kind == ir::ControlKind::Repeater && c.prop("indentationcolumn").is_some())
        };
        st.borrow().cursor == Cursor::Row && kept_key && !indented
    }

    /// Without `CurrPage.Update` the client saves its row before it loads the page: BC raises an error when the fill stored that
    /// row with other values, which is not built.
    fn client_row_cannot_be_saved(&mut self, st: &St, start: &ValidateStart) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        Ok(!rec.borrow().temporary && self.stored_with_other_values(&rec, &start.fields)?)
    }

    /// Whether the table of `rec` holds the row of `fields` with another value in a field of the table object.
    fn stored_with_other_values(&mut self, rec: &crate::records::Rec, fields: &[Value]) -> Result<bool, Signal> {
        let table = self.table(rec)?;
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        probe.borrow_mut().fields = fields.to_vec().into();
        let Some(now) = self.stored_row(&probe)? else {
            return Ok(false);
        };
        Ok(table.fields.iter().enumerate().any(|(i, f)| {
            f.stored
                && f.id < 2_000_000_000
                && !Self::same_values(std::slice::from_ref(&now[i]), std::slice::from_ref(&fields[i]))
        }))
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

    /// Reads the rows of Rec's view and leaves the client on its row. False, and nothing read, in a shape that is not built.
    fn load_from_rec_view(&mut self, st: &St, load: Load) -> Result<bool, Signal> {
        if !self.plain_refill_page(st)? || !self.is_worksheet(st) || !self.top_level_refill_list(st) {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        let action = matches!(load, Load::Action);
        if !action && (!rec.borrow().ascending || rec.borrow().adhoc.is_some()) {
            return Ok(false);
        }
        let get = self.declares(st, "onaftergetrecord");
        // BC shows a page variable as OnAfterGetRecord left it at the first read of the row, the runner as the last read did.
        if get && self.shows_row_vars(st) {
            return self.refuse_row_after_update();
        }
        let tree = self.has_tree_repeater(st);
        let level = if tree { self.tree_level_field(st)? } else { None };
        let temporary = rec.borrow().temporary;
        let rows = self.view_rows(&Self::full_view(&rec), usize::MAX)?;
        // A temporary table past a load reads rows again that the runner does not
        // (corpus-pr2971:"PGWR Action Reads Tests" W_ZoneFill_Edit_H0_S1_None_N21), a tree with a row trigger reads on.
        let current = self.declares(st, "onaftergetcurrrecord");
        let one_load = temporary || current || (tree && get);
        if rows.is_empty() || tree != level.is_some() || (one_load && exceeds_a_load(rows.len())) {
            return Ok(false);
        }
        let table = self.table(&rec)?;
        let row_of = |key: &[Value]| rows.iter().position(|r| Self::same_key(&table.primary_key(r), key));
        let now = self.row_key(&rec)?;
        let on_rec = match row_of(&now) {
            Some(at) => at,
            // The OnValidate filled the table through another record: Rec is blank and the client reads from the first row.
            None if matches!(load, Load::First) && !temporary && Self::blank_row_key(&now)? => 0,
            None => return Ok(false),
        };
        // The row the reads start on, the row the client stands on after them, and whether it reads its row once more first. A
        // later fill keeps the client's row while its key is in the view; with Rec on another row the client reads its row once
        // more, but not after `CurrPage.Update(true)` (assumption `stored-worksheet-header-fill`:
        // corpus-pr3060:"PGWF SF None Tests"/Other, corpus-pr3060:"PGWF SF Agr Tests"/Fewer,
        // corpus-pr3067:"PGFF UpdT Agr Tests"/E_More_UpdT, corpus-pr3067:"PGFF UpdT Agr Tests"/E_Fewer_UpdT). After an action the
        // client reads Rec's row before the load, in another key twice.
        let kept = match load {
            Load::Later { start, saved } => row_of(&table.primary_key(&start.fields)).map(|at| (at, saved)),
            _ => None,
        };
        let (from, stands, again) = match (load, kept) {
            (Load::Action, _) => (on_rec, on_rec, rec.borrow().key != 0),
            (_, Some((client, saved))) => (client, client, on_rec != client && !saved),
            _ if !tree => (on_rec, on_rec, false),
            (Load::Later { .. }, None) if on_rec != 0 => return Ok(false),
            _ => (on_rec, 0, false),
        };
        let expanded = match load {
            Load::First => Vec::new(),
            Load::Later { start, .. } => start.expanded.clone(),
            Load::Action => st.borrow().expanded.clone(),
        };
        if let Some(level) = level {
            let shown = Self::tree_visible(&self.tree_rows(&rec, level)?, &expanded);
            let key = table.primary_key(&rows[stands]);
            if !shown.iter().any(|k| Self::same_key(k, &key)) {
                return Ok(false);
            }
        }
        assume(Self::refill_assumption(temporary));
        if tree {
            rec.borrow_mut().filters = Self::full_view(&rec).borrow().filters.clone();
        }
        if action {
            self.populate_current(st)?;
        }
        self.read_rows_after_empty_open(st, &rows, from, again)?;
        if tree {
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
        let mut s = st.borrow_mut();
        s.client_arrival.step = Step::Other;
        // A flat page over a temporary table goes on as any list.
        if !action && (tree || !temporary) {
            s.client_arrival.filled = true;
        }
        if action {
            // The rows held are those of Rec's view, also when the action turned MarkedOnly on (`marked_only_action_ends`).
            s.marked_action.refreshed = true;
            s.marked_action.unbuilt = false;
        }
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

    /// Close and SetValue of a header field first read the client's row when OnAfterGetRecord ran for another row last
    /// (`read_unread_row`).
    pub(in crate::pages) fn read_client_row_of_refilled_page(&mut self, st: &St) -> Result<(), Signal> {
        if let Some(id) = self.refilled_get_record_only(st)
            && self.read_unread_row(st)?
        {
            assume(id);
        }
        Ok(())
    }

    /// The refilled page whose only row trigger is OnAfterGetRecord: the client's late reads, moves and test filters go as on the
    /// page of `get_record_only_cell`. Returns the assumption they run under; the caller sets it when it reads by the rule.
    pub(super) fn refilled_get_record_only(&self, st: &St) -> Option<Assumption> {
        let served = st.borrow().client_arrival.filled
            && self.declares(st, "onaftergetrecord")
            && !self.declares(st, "onaftergetcurrrecord");
        served.then(|| Self::refill_assumption(self.page_rec(st).borrow().temporary))
    }

    fn refill_assumption(temporary: bool) -> Assumption {
        if temporary {
            Assumption::TempWorksheetRefillReadOrder
        } else {
            Assumption::StoredWorksheetHeaderFill
        }
    }

    /// Refuses an action that left Rec with values its stored row does not have, on a refilled page: not measured. Asked before the
    /// client saves the row or settles on another. A temporary table keeps what it did before this rule: the runner answers it.
    pub(super) fn refuse_unsaved_row_of_refilled_page(&mut self, st: &St) -> Result<(), Signal> {
        // Every action asks this: a page without a source table has no Rec to read, and is never filled.
        if !st.borrow().client_arrival.filled {
            return Ok(());
        }
        let rec = self.page_rec(st);
        if rec.borrow().temporary {
            return Ok(());
        }
        let fields = rec.borrow().fields.to_vec();
        if self.stored_with_other_values(&rec, &fields)? {
            return self.refuse_row_after_update();
        }
        Ok(())
    }

    /// An action ended on a refilled page: the client loads it from the view the action left, on Rec's row or the next one the view
    /// holds (assumption `stored-worksheet-header-fill`: corpus-pr3060:"PGWF Act Tests"/F1_Read), also when it wrote rows, turned
    /// MarkedOnly on or ran `CurrPage.Update(false)`. Not measured: `CurrPage.Update(true)` and `CurrPage.SaveRecord`. Returns
    /// whether it handled the refresh.
    pub(super) fn reload_after_action_on_refilled_page(
        &mut self,
        st: &St,
        refresh_asked: bool,
    ) -> Result<bool, Signal> {
        if !st.borrow().client_arrival.filled || !st.borrow().open {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        if (refresh_asked && !st.borrow().refresh.update_false())
            || st.borrow().save_record_called
            || !self.settle_in_view(&rec)?
            || !self.load_from_rec_view(st, Load::Action)?
        {
            return self.refuse_row_after_update();
        }
        st.borrow_mut().refresh.cancel_update();
        Ok(true)
    }

    /// The page shows no row while its view has rows, or a refilled page is loaded again in a shape that is not built.
    pub(super) fn refuse_row_after_update<T>(&self) -> Result<T, Signal> {
        unsupported(super::filter_new_line::UPDATE_ON_NO_ROW)
    }
}
