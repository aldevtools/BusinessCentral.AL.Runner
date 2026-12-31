//! A header field's OnValidate that refills the rows of a temporary Worksheet the client holds (al-runner issue 12455):
//! which rows the client reads after it, and the read of the client's row before it. Entry points: `start_header_refill`,
//! `header_refill_reads_after_update`, `read_header_refill`. Every shape they do not admit is read as before.

use super::state::client_arrival::Step;
use super::*;

/// What a measured header refill was before its OnValidate ran.
#[derive(Debug, Clone)]
pub struct HeaderRefill {
    /// The control the SetValue writes.
    idx: usize,
    /// The row the client stood on is read once more before the OnValidate.
    pre_read: bool,
    /// Renames of the session when the OnValidate began.
    renames: u64,
    /// The keys of the rows the client held: the whole view.
    held: Vec<Vec<Value>>,
    /// The row the client stood on, as an index into `held`.
    at: usize,
    /// The write mark and `saves_asked` when the OnValidate began.
    writes: i64,
    saves: u32,
    /// The trigger's `CurrPage.Update` that was dropped, `true` for `Update(true)`: the reads follow also on a page with
    /// OnAfterGetCurrRecord.
    dropped_update: Option<bool>,
}

/// The new view, and the row of it a client that keeps its row reads from (`None`: every held row was replaced).
type RefilledRows = (Vec<Vec<Value>>, Option<usize>);

impl Session {
    /// Before a SetValue: notes in `PageState::header_refill` a header field (a page variable outside the repeater) on a
    /// plain temporary Worksheet the test opened, holding its whole view, up to a load, with no move or after `Next` alone
    /// (corpus-pr3044:"PGWR Gone AGR Tests" G_Fld_Edit_AGR_H1_S1_All2_First_UpdF_Shows101Of2Rows,
    /// G_Fld_Edit_AGR_H20_S2_All3_First_UpdF_Shows101Of3Rows). On a later row of a page without OnAfterGetCurrRecord the
    /// server first reads that row once more (G_Fld_Edit_AGR_H3_S3_All2_First_UpdF_Shows101Of2Rows).
    pub(super) fn start_header_refill(&mut self, st: &St, idx: usize) -> Result<(), Signal> {
        st.borrow_mut().header_refill = None;
        let engine = self.engine();
        let ctl = &page_of(&engine, st).controls[idx];
        if !matches!(ctl.binding, ir::Binding::Var(_) | ir::Binding::BaseVar(_))
            || ctl.trigger("onvalidate").is_none()
            || self.in_repeater(st, idx)
            || self.has_tree_repeater(st)
            || !client_writable(page_of(&engine, st), idx)
            || !self.page_writable(st)
        {
            return Ok(());
        }
        let step = st.borrow().client_arrival.step;
        let arrived = match step {
            Step::SetFromOpen | Step::SetFromUnreadNext => true,
            Step::SetFromReadNext => self.declares(st, "onaftergetcurrrecord"),
            _ => false,
        };
        if !arrived
            || st.borrow().client_arrival.first_called
            || !st.borrow().opened_by_test
            || !self.is_plain_refill_worksheet(st)?
        {
            return Ok(());
        }
        let rec = self.page_rec(st);
        let held: Vec<Vec<Value>> = st.borrow().window.iter().map(|w| w.key.clone()).collect();
        let rows = self.view_rows(&rec, load_size() + 1)?;
        let table = self.table(&rec)?;
        if held.is_empty()
            || exceeds_a_load(rows.len())
            || rows.len() != held.len()
            || !rows
                .iter()
                .zip(&held)
                .all(|(r, k)| Self::same_key(&table.primary_key(r), k))
        {
            return Ok(());
        }
        let now = self.row_key(&rec)?;
        let Some(at) = held.iter().position(|k| Self::same_key(k, &now)) else {
            return Ok(());
        };
        // Measured places: the first or second row, or the third of three
        // (corpus-pr3044:"PGWR Gone AGR Tests" G_Fld_Edit_AGR_H3_S3_All2_First_UpdF_Shows101Of2Rows). With no test move the
        // client stands on the first: a row OnOpenPage left Rec on is not measured.
        let measured = at == 0 || (step != Step::SetFromOpen && (at == 1 || (at == 2 && held.len() == 3)));
        if !measured {
            return Ok(());
        }
        let pre_read = step == Step::SetFromUnreadNext
            && at > 0
            && !self.declares(st, "onaftergetcurrrecord")
            && !self.stands_on_first_held_row(st)?;
        let start = HeaderRefill {
            idx,
            pre_read,
            renames: 0,
            held,
            at,
            writes: 0,
            saves: 0,
            dropped_update: None,
        };
        st.borrow_mut().header_refill = Some(start);
        Ok(())
    }

    /// Right before the OnValidate of the control `start_header_refill` noted, the typed value accepted: the read of the
    /// client's row before it, and what the page held of writes then.
    pub(super) fn begin_header_refill_trigger(&mut self, st: &St, idx: usize) -> Result<(), Signal> {
        let Some(mut start) = st.borrow().header_refill.clone().filter(|s| s.idx == idx) else {
            return Ok(());
        };
        if start.pre_read {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::TempWorksheetRefillReadOrder);
            self.populate_current(st)?;
        }
        start.writes = self.write_mark().0;
        start.saves = st.borrow().saves_asked;
        start.renames = self.xrec_operation.renames;
        st.borrow_mut().header_refill = Some(start);
        Ok(())
    }

    /// Whether the page says no `Editable = false`, by its property, a preset, a lookup lock or `CurrPage.Editable`: no
    /// header SetValue is measured on a page that does, nor after a later `CurrPage.Editable` call.
    fn page_writable(&self, st: &St) -> bool {
        self.editable_as_a_whole(st) && {
            let s = st.borrow();
            !s.editable_off && !s.editable_set_after_open
        }
    }

    fn is_plain_refill_worksheet(&mut self, st: &St) -> Result<bool, Signal> {
        Ok(self.temp_refill_shape_any_current(st)
            && self.is_worksheet(st)
            && self.plain_refill_page(st)?
            && !self.page_rec(st).borrow().marked_only)
    }

    /// The rows to read after the OnValidate, Rec left on the first of them, up to a load: every held row replaced by new
    /// keys (corpus-pr3044:"PGWR Gone AGR Tests" G_Fld_Edit_AGR_H2_S2_All20_First_UpdF_Shows101Of20Rows), or every held
    /// row written back under its key, inserted again or modified in place
    /// (G_Fld_Edit_AGR_H2_S2_Touched_First_UpdF_Shows20Of2Rows):
    /// two rows with the client on the second after any `CurrPage.Update` or none (none: not on a page with
    /// OnAfterGetCurrRecord)
    /// (G_Fld_Edit_AGR_H2_S2_Kept_First_UpdF_Shows20Of2Rows, G_Fld_Edit_AGR_H2_S2_Kept_First_NoUpd_Shows20Of2Rows,
    /// G_Fld_Edit_AGR_H2_S2_Kept_First_UpdT_Shows20Of2Rows), and with `Update(false)` also two with the client on the first
    /// or three with the client on the second (G_Fld_Edit_AGR_H2_S1_Kept_First_UpdF_Shows10Of2Rows,
    /// G_Fld_Edit_AGR_H3_S2_Kept_First_UpdF_Shows20Of3Rows). Kept rows only in Edit mode, with both row triggers too
    /// (corpus-pr3044:"PGWR Gone BOTH Tests" G_Fld_Edit_BOTH_H2_S1_Kept_First_UpdF_Shows10Of2Rows,
    /// G_Fld_Edit_BOTH_H2_S2_Kept_First_UpdT_Shows20Of2Rows, G_Fld_Edit_BOTH_H3_S2_Kept_First_UpdF_Shows20Of3Rows).
    /// A trigger that runs `CurrPage.SaveRecord` or renames a row is read as before.
    fn header_refilled_rows(&mut self, st: &St, start: &HeaderRefill) -> Result<Option<RefilledRows>, Signal> {
        // A Rename in the trigger: not measured.
        if start.saves != st.borrow().saves_asked
            || !self.page_writable(st)
            || start.renames != self.xrec_operation.renames
            || !self.is_plain_refill_worksheet(st)?
        {
            return Ok(None);
        }
        let rec = self.page_rec(st);
        let rows = self.view_rows(&rec, load_size() + 1)?;
        if rows.is_empty() || exceeds_a_load(rows.len()) {
            return Ok(None);
        }
        let table = self.table(&rec)?;
        let now = self.row_key(&rec)?;
        if !Self::same_key(&table.primary_key(&rows[0]), &now) {
            return Ok(None);
        }
        let position = |key: &[Value]| rows.iter().position(|r| Self::same_key(&table.primary_key(r), key));
        if start.held.iter().all(|k| position(k).is_none()) {
            return Ok(Some((rows, None)));
        }
        let place = (start.held.len(), start.at);
        let measured = place == (2, 1) || (start.dropped_update == Some(false) && matches!(place, (2, 0) | (3, 1)));
        let kept = measured
            && st.borrow().mode == super::state::PageMode::Edit
            && rows.len() == start.held.len()
            && start.held.iter().all(|k| position(k).is_some());
        match position(&start.held[start.at]) {
            Some(at) if kept && self.every_row_written(st, &rows, start.writes)? => Ok(Some((rows, Some(at)))),
            _ => Ok(None),
        }
    }

    /// Whether each of `rows` was written since the write mark `since` (`row_writes.rs`).
    pub(super) fn every_row_written(&mut self, st: &St, rows: &[Vec<Value>], since: i64) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        for row in rows {
            if self.row_written_at(&rec, &table, row)?.is_none_or(|m| m <= since) {
                return Ok(false);
            }
        }
        Ok(true)
    }

    /// At the OnValidate's `CurrPage.Update`: whether `read_header_refill` reads the rows, the update then dropped.
    pub(super) fn header_refill_reads_after_update(&mut self, st: &St) -> Result<bool, Signal> {
        let Some(mut start) = st.borrow().header_refill.clone() else {
            return Ok(false);
        };
        start.dropped_update = Some(!st.borrow().refresh.asked_by_update_false());
        if self.header_refilled_rows(st, &start)?.is_none() {
            // The refresh runs: nothing is read a second time after it.
            st.borrow_mut().header_refill = None;
            return Ok(false);
        }
        let mut s = st.borrow_mut();
        s.refresh.cancel();
        s.filters_before_validate = None;
        s.header_refill = Some(start);
        Ok(true)
    }

    /// After the SetValue: reads the refilled rows, and says whether it did. A page with OnAfterGetCurrRecord whose trigger
    /// asked no `CurrPage.Update` is read as before.
    pub(super) fn read_header_refill(&mut self, st: &St, start: HeaderRefill) -> Result<bool, Signal> {
        if st.borrow().refresh.asked() || (start.dropped_update.is_none() && self.declares(st, "onaftergetcurrrecord"))
        {
            return Ok(false);
        }
        let Some((rows, at)) = self.header_refilled_rows(st, &start)? else {
            return Ok(false);
        };
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::TempWorksheetRefillReadOrder);
        // Replaced rows are read as after a new row, and so are kept rows after `Update(true)`
        // (corpus-pr3044:"PGWR Gone AGR Tests" G_Fld_Edit_AGR_H2_S2_Kept_First_UpdT_Shows20Of2Rows).
        match at {
            Some(at) if start.dropped_update != Some(true) => self.read_refilled_rows(st, &rows, at)?,
            _ => self.read_part_rows_after_new_row(st, &rows, at.unwrap_or(0), "=>")?,
        }
        Ok(true)
    }
}

/// Whether neither the control nor a group around it declares `Editable`, `Enabled` or `Visible` other than `true`: a
/// SetValue the client may not do is not a measured route.
fn client_writable(page: &ir::Page, idx: usize) -> bool {
    std::iter::successors(Some(idx), |&c| page.controls[c].parent).all(|c| {
        page.controls[c].props.iter().all(|(name, value)| {
            !["editable", "enabled", "visible"]
                .iter()
                .any(|p| name.eq_ignore_ascii_case(p))
                || matches!(value, ir::PropVal::Lit(v) if v.trim().eq_ignore_ascii_case("true"))
        })
    })
}
