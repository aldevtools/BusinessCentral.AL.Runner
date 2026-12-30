//! An action on the line of `filter_new_line.rs`: what runs before its trigger and what the page does after it, by what the
//! trigger's code did to Rec and `CurrPage`. An action that assigns fields of Rec is `assigned.rs`.

use super::*;
use crate::pages::action_save::ActionStart;

impl Session {
    /// After an action on the line whose code moved Rec onto a stored row of the view, by record calls alone: the page reads
    /// that row once, fills from it and stays on it (corpus-pr2937:"NLA RecCall Tests": FindFirst, FindLast, Get, Next, Previous
    /// and a position). A FlowField the code calculated there still has its value for that read (BC 28.5,
    /// corpus-pr2937:"NLF FlowField Tests", B_FindCalc). `false`, before anything ran: no rule.
    fn client_moved_row(&mut self, st: &St, line: &mut FilterLine, start: &CallStart) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        let now = rec.borrow().fields.to_vec();
        let key = table.primary_key(&now);
        if !Self::on_untyped_new_line(st)
            || Self::same_key(&table.primary_key(&start.fields), &key)
            || !crate::records::same_filters(&start.filters, &rec.borrow().filters)
            || self.other_table_writes_since(line.writes, table.object).is_none()
            || !self.rec_as_stored(&rec)?
        {
            return Ok(false);
        }
        let Some(row) = self.row_in_view(&rec, &key)? else {
            return Ok(false);
        };
        self.client_stays_on(st, line, &row, Some(now))?;
        Ok(true)
    }

    /// The start of an action on the line, for the case that no rule serves it (`AfterFilterLine::OnRow`): the row the page
    /// stood on before these rules, compared with the store before the trigger as for an action that begins on that row.
    /// Also of one on the opened row a filter kept (`long_view_after_action`).
    pub(in crate::pages) fn filter_line_row_start(&mut self, st: &St) -> Result<Option<ActionStart>, Signal> {
        let kept = st
            .borrow()
            .filter_line
            .as_ref()
            .is_some_and(FilterLine::kept_opened_row);
        if kept {
            return self.action_start_on(&self.page_rec(st), false).map(Some);
        }
        let row = match &st.borrow().filter_line {
            Some(FilterLine {
                stood: Stood::Row(row),
                cursor: None,
                ..
            }) => row.clone(),
            _ => return Ok(None),
        };
        // The line holds no typed value (`on_filter_line`).
        self.action_start_on(&row.rec, false).map(Some)
    }

    /// Before the trigger of an action on the line: a page that holds rows reads the blank Rec once (corpus pull request
    /// 2830, RecNew_Edit_FromNewLine_ThreeRows_Nothing `R:;A:;a:;...`). `false` for a page that holds none:
    /// `empty_page_before_action` has that line. On a row: `long_view_before_action`.
    pub(in crate::pages) fn filter_line_before_action(&mut self, st: &St) -> Result<bool, Signal> {
        if Self::on_long_view_call(st) {
            self.long_view_before_action(st)?;
            return Ok(true);
        }
        let held = !st.borrow().window.is_empty();
        if held {
            assume(Assumption::ListHeaderFilterNewLine);
            self.calc_row_flowfields(st)?;
            self.populate_expressions(st)?;
            self.page_trigger(st, "onaftergetrecord", vec![])?;
        }
        let rec = self.page_rec(st);
        let table = self.table(&rec)?.object;
        let start = CallStart {
            watch: Some(self.watch_table(table, &rec)),
            ..CallStart::of(&rec)
        };
        if let Some(line) = &mut st.borrow_mut().filter_line {
            line.at_call = Some(start);
        }
        Ok(held)
    }

    /// After that trigger, from the store as it left it (the `Del*`, `Mod*`, `Add*`, `DelIns` and `Rename` cells of
    /// `list-header-filter-new-line`), by what its code did to the page. Rec and its filters as before the trigger:
    /// - nothing, or `CurrPage.Update(false)`: the refresh from the line (`client_refresh`);
    /// - `CurrPage.Update(true)`, or SaveRecord then `Update(false)`: the refresh after a save (`client_after_save`);
    /// - SaveRecord alone: the page stays on the line and runs nothing.
    ///
    /// An action that stored the line (`assigned.rs`) and that no rule serves is refused.
    ///
    /// Rec on a stored row, without a call of `CurrPage` or with `Update(false)`: `client_moved_row`. After any other action a
    /// page that holds rows goes back to the row it stood on before these rules (`leave_filter_line`), so the action goes on
    /// as one on that row. A page that held no row stays on the line.
    pub(in crate::pages) fn filter_line_after_action(&mut self, st: &St) -> Result<AfterFilterLine, Signal> {
        use CurrPageSave::{SaveRecord, Update};
        if !st.borrow().open {
            return Ok(AfterFilterLine::OnLine);
        }
        let Some(mut line) = st.borrow_mut().filter_line.take() else {
            return Ok(AfterFilterLine::OnLine);
        };
        if line.on_row() {
            return self.long_view_after_action(st, line);
        }
        let Some(start) = line.at_call.take() else {
            no_rule(&line)?;
            return Ok(AfterFilterLine::OnLine);
        };
        let shown = self.opened_line_after_action(st, &mut line, &start);
        if self.torn_down_on_error(st, shown)? {
            line.running = false;
            line.writes = self.tx.write_log_mark();
            st.borrow_mut().filter_line = Some(line);
            return Ok(AfterFilterLine::Served);
        }
        let rec = self.page_rec(st);
        let as_before = self.line_as_before_call(st, &start)?;
        let held = !st.borrow().window.is_empty();
        let now = self.view_row_count(st)?;
        // One row on a line that held none: `empty_page_after_action` reads as measured, except where OnAfterGetRecord runs
        // without OnAfterGetCurrRecord or in a key other than the primary key (the `*_NoRow_AddFirst` cells).
        let one_row = now == 1
            && self.runs_row_trigger(st, "onaftergetrecord")
            && (!self.runs_row_trigger(st, "onaftergetcurrrecord") || rec.borrow().key != 0);
        let served = match start.saves.as_slice() {
            // Something else than `CurrPage.Update` asked for a refresh.
            _ if st.borrow().refresh.asked() && !st.borrow().refresh.asked_by_update() => Ok(false),
            saves if as_before && saves.iter().all(|s| *s == Update(false)) => {
                if held || now > 1 || one_row {
                    self.client_refresh(st, &mut line, true)
                } else {
                    Ok(false)
                }
            }
            [SaveRecord] if as_before && held => Ok(true),
            [SaveRecord, Update(false)] | [Update(true)] if as_before && held => self.client_after_save(st, &mut line),
            [] | [Update(false)] if held => match self.client_moved_row(st, &mut line, &start) {
                Ok(false) => self.assigned_line_after_action(st, &mut line, &start),
                moved => moved,
            },
            _ if held => self.assigned_line_after_action(st, &mut line, &start),
            _ => Ok(false),
        };
        if self.torn_down_on_error(st, served)? {
            self.id_or_owed(st, &mut line);
            line.running = false;
            st.borrow_mut().filter_line = Some(line);
            return Ok(AfterFilterLine::Served);
        }
        // The action stored the line and then did something no rule serves (SaveRecord, then a second assignment): every
        // other row the page could go to already shows a result Business Central cannot give.
        if start.stored.is_some() {
            return unsupported(UPDATE_ON_NO_ROW);
        }
        if held && line.below_rows() {
            line.at_call = Some(start);
            st.borrow_mut().filter_line = Some(line);
            self.leave_filter_line(st)?;
            return Ok(AfterFilterLine::OnRow);
        }
        no_rule(&line)?;
        if line.bookmark.is_some() && now == 0 {
            self.empty_view_after_action(st, &rec)?;
        }
        Ok(AfterFilterLine::OnLine)
    }
}
