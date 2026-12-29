//! The page of `filter_new_line.rs` on the row where a refresh left it because the view has more rows after that row than its
//! loads reach, 40 or more (`FilterLine::long_view`). `Visible()`, `Enabled()` and `Editable()` answer there without a trigger
//! or a move, and an action runs with Rec on that row; after it the page reads the view again and stays on the row
//! (assumption `list-filter-refresh-long-view-calls`). A move ends the state: the calls after it have no cell. Entry points:
//! `on_long_view` and `long_view_action_ruled` (by `filter_line_call_begins`), `on_long_view_action` (by `empty_page_shape`),
//! `long_view_before_action` and `long_view_after_action` (by `action.rs`).

use super::*;
use crate::state::TxWriteKind;

impl Session {
    /// Whether the page stands on that row, has the row triggers of the cells, and nothing wrote to its table since the last
    /// call ended.
    pub(super) fn on_long_view(&self, st: &St, line: &FilterLine) -> Result<bool, Signal> {
        let table = self.table(&self.page_rec(st))?.object;
        Ok(line.long_view
            && line.on_row()
            && self.has_long_view_row_triggers(st)
            && self.other_table_writes_since(line.writes, table).is_some())
    }

    /// The row triggers of the pages in the cells: the page itself declares OnNewRecord and OnAfterGetRecord, with or without
    /// OnAfterGetCurrRecord, no page extension or subscriber adds one, and it has no OnFindRecord or OnNextRecord
    /// (corpus-pr3052:"HLV Action Tests", pages "HLV RecNew" and "HLV Both"). Every other set keeps the refusal.
    fn has_long_view_row_triggers(&self, st: &St) -> bool {
        ["onnewrecord", "onaftergetrecord"].iter().all(|t| self.declares(st, t))
            && !["onfindrecord", "onnextrecord"]
                .iter()
                .any(|t| self.declares_or_ext_declares(st, t))
            && !self.others_run_row_triggers(st)
    }

    /// Whether an action there has a rule. The cells read a view in the ascending primary key, without marks, and their row
    /// triggers do not read xRec.
    pub(super) fn long_view_action_ruled(&self, st: &St, line: &FilterLine) -> Result<bool, Signal> {
        Ok(self.on_long_view(st, line)? && self.in_plain_primary_key(st) && !self.row_triggers_read_xrec(st))
    }

    fn in_plain_primary_key(&self, st: &St) -> bool {
        let rec = self.page_rec(st);
        let r = rec.borrow();
        r.key == 0 && r.ascending && r.field_descending == 0 && !r.marked_only
    }

    /// An action with a rule there is running.
    pub(in crate::pages) fn on_long_view_action(st: &St) -> bool {
        st.borrow()
            .filter_line
            .as_ref()
            .is_some_and(|l| l.running && l.long_view && l.on_row())
    }

    /// Before the trigger of the action: the server goes to the row, which reads it when it stands on another one. The other
    /// read is the one before every action on a row (`read_row_before_action`) (corpus-pr3052:"HLV Action Tests": RecNew_40_ReadRec_OnFirstRow `R1;R1;A1/1`, Both_40_ReadRec_OnFirstRow
    /// `R1;A1/1`).
    pub(super) fn long_view_before_action(&mut self, st: &St) -> Result<(), Signal> {
        let Some(mut line) = st.borrow().filter_line.clone() else {
            return Ok(());
        };
        let rec = self.page_rec(st);
        let row = match &line.cursor {
            Some(key) => self.row_in_view(&rec, key)?,
            None => None,
        };
        let Some(row) = row.map(|r| r.borrow().fields.to_vec()) else {
            return unsupported(UPDATE_ON_NO_ROW);
        };
        if !line.server_on_cursor() {
            self.client_read(st, &mut line, &row)?;
        }
        line.at_call = Some(CallStart::of(&rec));
        st.borrow_mut().filter_line = Some(line);
        Ok(())
    }

    /// After that trigger, when its code left Rec and its filters as they were, called nothing of `CurrPage` but
    /// `Update(false)`, and wrote to the page's table only by `Insert` of a record variable: the page reads the row, fills from
    /// it and stays on it (the Add*, ReadRec and UpdateOnly cells of corpus-pr3052:"HLV Action Tests"). Every other action
    /// has no cell, and neither has a view that the loads now read to its end.
    pub(super) fn long_view_after_action(&mut self, st: &St, mut line: FilterLine) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        let table = self.table(&rec)?.object;
        let row = match (line.at_call.take(), &line.cursor) {
            (Some(start), Some(key)) if self.long_view_action_kept(st, &line, &start, table)? => {
                self.row_in_view(&rec, key)?
            }
            _ => None,
        };
        let Some(row) = row else {
            return unsupported(UPDATE_ON_NO_ROW);
        };
        let served = self.long_view_read_again(st, &mut line, &row);
        if !self.torn_down_on_error(st, served)? {
            return unsupported(UPDATE_ON_NO_ROW);
        }
        line.running = false;
        line.writes = self.tx.write_log_mark();
        st.borrow_mut().filter_line = Some(line);
        Ok(())
    }

    fn long_view_action_kept(&self, st: &St, line: &FilterLine, start: &CallStart, table: u32) -> Result<bool, Signal> {
        let (on_row, by_update) = {
            let s = st.borrow();
            (
                s.cursor == Cursor::Row && !s.draft && !s.dirty,
                !s.refresh.asked() || s.refresh.asked_by_update(),
            )
        };
        let inserts_only = self.tx.writes_since(line.writes).is_some_and(|writes| {
            writes
                .iter()
                .filter(|w| w.table == table)
                .all(|w| w.kind == TxWriteKind::Insert && !w.through_recordref && w.bulk.is_none())
        });
        let rec = self.page_rec(st);
        let r = rec.borrow();
        Ok(on_row
            && by_update
            && inserts_only
            && self.in_plain_primary_key(st)
            && start.saves.iter().all(|s| *s == CurrPageSave::Update(false))
            && crate::records::same_filters(&start.filters, &r.filters)
            && self.same_stored_fields(&rec, &r.fields, &start.fields)?)
    }

    /// `false`: the loads reached the end of the view.
    fn long_view_read_again(&mut self, st: &St, line: &mut FilterLine, row: &Rec) -> Result<bool, Signal> {
        let mut view = self.client_view(row)?;
        let at = view.at;
        Self::off_the_line(st);
        view.held[at] = Some(self.client_read(st, line, &view.rows[at])?);
        if self.client_fill(st, line, &mut view, true)? {
            return Ok(false);
        }
        self.client_current(st, line, &view.rows[at])?;
        st.borrow_mut().refresh.cancel();
        Ok(true)
    }
}
