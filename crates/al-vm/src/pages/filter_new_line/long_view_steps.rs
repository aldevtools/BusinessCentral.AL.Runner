//! Calls around the row of a long view (`long_view.rs`) that do not end in its refresh after an action: an action that raised an
//! error, an action with RunObject, and a second header filter that starts from the row (assumption
//! `list-filter-refresh-long-view-calls`). Entry points: `filter_line_action_failed`, `filter_line_reload_after_error`,
//! `filter_line_run_object_begins`, `filter_line_run_object_ends`, `filter_line_runs_blank` and `long_view_filtered_again`.

use super::*;
use crate::table_watch::TableWatch;

impl Session {
    /// The trigger of an action on the line or on that row raised an error. The page keeps Rec and its place and reads nothing;
    /// the next action first reads the page again (`filter_line_reload_after_error`). That is measured for code that before the
    /// error called nothing of `CurrPage`, left Rec and its filters alone and wrote only plain writes, committed or not. After
    /// any other error the call stays without a rule, so the next call leaves the line.
    pub(in crate::pages) fn filter_line_action_failed(&mut self, st: &St) -> Result<(), Signal> {
        let Some(line) = st.borrow().filter_line.clone() else {
            return Ok(());
        };
        let Some(start) = line.at_call.as_ref().filter(|start| start.saves.is_empty()) else {
            return Ok(());
        };
        let kept = match line.on_row() {
            true => self.long_view_action_kept(st, start)?,
            false => {
                !st.borrow().window.is_empty()
                    && self.has_long_view_row_triggers(st)
                    && self.line_as_before_call(st, start)?
                    && start.watch.as_ref().is_some_and(|w| self.only_plain_writes(w))
            }
        };
        if !kept {
            return Ok(());
        }
        let rec = self.page_rec(st);
        let table = self.table(&rec)?.object;
        let watch = self.watch_table(table, &rec);
        if let Some(line) = &mut st.borrow_mut().filter_line {
            line.running = false;
            line.at_call = None;
            line.after_error = Some(watch);
        }
        Ok(())
    }

    /// Whether a call after such an error has a rule: a property read, or an action with a trigger, while nothing wrote to the
    /// page's table since the error.
    pub(super) fn call_after_error_ruled(&self, line: &FilterLine, control_call: bool) -> bool {
        let untouched = |w: &Rc<TableWatch>| Self::nothing_written(w);
        control_call && line.after_error.as_ref().is_some_and(untouched)
    }

    /// Before the next action the page reads itself again as after an action, and only then come the reads that every action
    /// on a row starts with (the AErr cells: `R1-20;R1;R20-40;` then `R1;R1;A1/1`).
    pub(in crate::pages) fn filter_line_reload_after_error(&mut self, st: &St) -> Result<(), Signal> {
        let failed = |l: &mut FilterLine| l.after_error.take().is_some();
        if !st.borrow_mut().filter_line.as_mut().is_some_and(failed) {
            return Ok(());
        }
        assume(Assumption::ListFilterRefreshLongViewCalls);
        let Some(mut line) = st.borrow_mut().filter_line.take() else {
            return Ok(());
        };
        let served = self.client_refresh(st, &mut line, true);
        if !self.torn_down_on_error(st, served)? {
            return unsupported(UPDATE_ON_NO_ROW);
        }
        st.borrow_mut().filter_line = Some(line);
        Ok(())
    }

    /// The page whose action runs an object stands on the line or on that row, and its target is measured: a page, without a
    /// link or a mode.
    fn run_object_ruled(&self, st: &St, ro: &ir::RunObject) -> bool {
        let running = st
            .borrow()
            .filter_line
            .as_ref()
            .is_some_and(|l| l.running && l.after_error.is_none() && (l.long_view || !l.on_row()));
        running
            && !st.borrow().window.is_empty()
            && self.has_long_view_row_triggers(st)
            && ro.kind == ir::RunKind::Page
            && ro.link.is_none()
            && ro.mode == ir::RunMode::Default
    }

    /// Before the object runs: a page that refuses a step without a rule refuses an unmeasured target here, so that no code of
    /// the target runs first.
    pub(in crate::pages) fn filter_line_run_object_begins(&self, st: &St, ro: &ir::RunObject) -> Result<(), Signal> {
        let refuses = st
            .borrow()
            .filter_line
            .as_ref()
            .is_some_and(|l| l.running && l.main_refuses);
        if refuses && !self.run_object_ruled(st, ro) {
            return unsupported(UPDATE_ON_NO_ROW);
        }
        Ok(())
    }

    /// After it: the page reads nothing and stays where it is, and only reads and Close have a rule
    /// (`FilterLine::ran_object`): after an error the next action showed state that no read had shown. A target that wrote to the page's table has no rule.
    pub(in crate::pages) fn filter_line_run_object_ends(&self, st: &St, ro: &ir::RunObject) -> Result<(), Signal> {
        if !self.run_object_ruled(st, ro) {
            return Ok(());
        }
        let table = self.table(&self.page_rec(st))?.object;
        let writes = st.borrow().filter_line.as_ref().map(|l| l.writes);
        if writes.is_some_and(|w| self.other_table_writes_since(w, table).is_some()) {
            assume(Assumption::ListFilterRefreshLongViewCalls);
            if let Some(line) = &mut st.borrow_mut().filter_line {
                line.running = false;
                line.ran_object = true;
            }
        }
        Ok(())
    }

    /// RunPageOnRec from the line hands no row over: the target opens as without it.
    pub(in crate::pages) fn filter_line_runs_blank(&self, st: &St, ro: &ir::RunObject) -> bool {
        self.run_object_ruled(st, ro) && st.borrow().filter_line.as_ref().is_some_and(|l| !l.on_row())
    }

    /// A second header filter from that row, to a view of 40 rows or more: the page stays on its row when the view has it, else
    /// it goes to the last row when every row of the view sorts before its own. It fills from there and does not go to the
    /// line, also when its loads reach the end of the view. `false`, before anything ran: no rule.
    pub(super) fn long_view_filtered_again(&mut self, st: &St, rows: i32) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let Some(mut line) = st.borrow().filter_line.clone() else {
            return Ok(false);
        };
        let Some(key) = line
            .cursor
            .clone()
            .filter(|_| rows >= 40 && self.in_plain_primary_key(st))
        else {
            return Ok(false);
        };
        let kept = self.row_in_view(&rec, &key)?;
        let row = match &kept {
            Some(row) => row.clone(),
            None if self.find_row(&rec, ">")?.is_none() => match self.find_row(&rec, "<")? {
                Some(row) => row,
                None => return Ok(false),
            },
            None => return Ok(false),
        };
        let mut view = self.client_view(&row)?;
        let at = view.at;
        // More rows above than two loads leave a load for later, which no cell has here.
        if at > 2 * load_size() {
            return Ok(false);
        }
        st.borrow_mut().filter_line = None;
        Self::off_the_line(st);
        if kept.is_some() {
            self.client_stand(st, &mut line, &mut view, at)?;
        }
        self.client_fill(st, &mut line, &mut view, false)?;
        self.client_current(st, &mut line, &view.rows[at])?;
        line.load_above = false;
        line.long_view = true;
        line.moved_next = false;
        line.main_refuses = true;
        line.running = false;
        line.at_call = None;
        line.writes = self.tx.write_log_mark();
        st.borrow_mut().refresh.cancel();
        st.borrow_mut().filter_line = Some(line);
        Ok(true)
    }
}
