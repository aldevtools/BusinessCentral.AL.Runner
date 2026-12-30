//! A header control's filter with `CurrPage.Update` while the page stands on the row it opened on, or on the row a GoToKey
//! went to (`FilterLine::opened`). The page takes the rules of a filter from the row of a long view
//! (`long_view_filtered_again`): it stays on the row, else goes to the next one, else to the one before. A view without rows
//! shows the new-row line, or no row where the page offers none, and the opening view then fills from the row the page
//! stood on (`client_refresh`, `client_after_save`). Assumption `list-filter-refresh-opened-row`. Entry points:
//! `opened_row_refresh` (by `filter_refresh_from_new_line`), `opened_line_after_action` (by `action.rs`).

use super::*;
use crate::pages::state::PageMode;

impl Session {
    /// The refresh of a page of `FilterLine::opened`, or of one that becomes one here. `false`, before anything ran: no rule.
    pub(super) fn opened_row_refresh(
        &mut self,
        st: &St,
        start: &ValidateStart,
        without_curr: bool,
    ) -> Result<bool, Signal> {
        let earlier = st.borrow().filter_line.clone();
        if earlier.as_ref().is_some_and(|l| !l.opened) || without_curr {
            return Ok(false);
        }
        let served = self.opened_row_served(st, start, earlier)?;
        if !served {
            // A step without a rule: the state comes off, and a page that left its row refuses as it did at that step.
            self.leave_filter_line(st)?;
        }
        Ok(served)
    }

    /// `opened_row_refresh` with a rule. `false`: the state is still `earlier`.
    fn opened_row_served(
        &mut self,
        st: &St,
        start: &ValidateStart,
        earlier: Option<FilterLine>,
    ) -> Result<bool, Signal> {
        // A second filter on a row has a rule while the view is the opening one (the same value again, or back).
        let moved = |l: &FilterLine| l.on_row() && !crate::records::same_filters(&l.opening_filters, &start.filters);
        if earlier.as_ref().is_some_and(moved) || !self.opened_row_filter(st, start) {
            return Ok(false);
        }
        let mut line = match earlier.clone() {
            Some(line) => line,
            None if self.stands_where_opened(st) => self.opened_line(st, start)?,
            None => return Ok(false),
        };
        let rows = self.view_row_count(st)?;
        // The way back from a view without rows is measured to the opening view alone, with up to 21 rows and from 41 on.
        let back =
            line.on_row() || crate::records::same_filters(&line.opening_filters, &self.page_rec(st).borrow().filters);
        if rows > 0 && !line.on_row() && (!back || (22..=40).contains(&rows)) {
            return Ok(false);
        }
        if rows == 0 {
            assume(Assumption::ListFilterRefreshOpenedRow);
            st.borrow_mut().filter_line = None;
            let shown = self.opened_row_gone(st);
            self.torn_down_on_error(st, shown)?;
            (line.cursor, line.server, line.list) = (None, None, None);
            line.main_refuses = true;
        } else if line.on_row() {
            let from = line.cursor.clone();
            st.borrow_mut().filter_line = Some(line);
            let served = self.long_view_filtered_again(st);
            if !self.torn_down_on_error(st, served)? {
                st.borrow_mut().filter_line = earlier;
                return Ok(false);
            }
            assume(Assumption::ListFilterRefreshOpenedRow);
            if let Some(line) = &mut st.borrow_mut().filter_line {
                // A page that kept its row answered every later call before these rules.
                line.main_refuses = !matches!((&from, &line.cursor), (Some(a), Some(b)) if Self::same_key(a, b));
            }
            return Ok(true);
        } else {
            assume(Assumption::ListFilterRefreshOpenedRow);
            st.borrow_mut().filter_line = None;
            let update_only = matches!(
                start.ran.as_ref().map(|r| r.saves.as_slice()),
                Some([CurrPageSave::Update(false)])
            );
            let served = match update_only && st.borrow().mode == PageMode::Edit {
                true => self.client_refresh(st, &mut line, false),
                false => self.client_after_save(st, &mut line),
            };
            if !self.torn_down_on_error(st, served)? {
                st.borrow_mut().filter_line = earlier;
                return Ok(false);
            }
        }
        line.long_view = line.on_row();
        line.running = false;
        line.at_call = None;
        line.writes = self.tx.write_log_mark();
        st.borrow_mut().refresh.cancel();
        st.borrow_mut().filter_line = Some(line);
        Ok(true)
    }

    /// The page and the OnValidate of the cells: the filters of Rec changed in their values alone, on fields outside the
    /// primary key, or stayed as they were.
    fn opened_row_filter(&self, st: &St, start: &ValidateStart) -> bool {
        use CurrPageSave::{SaveRecord, Update};
        let Some(ran) = start.ran.as_ref() else {
            return false;
        };
        let page_ok = {
            let s = st.borrow();
            s.open
                && !s.dirty
                && !s.modal
                && s.host.is_none()
                && s.parts.is_empty()
                && s.hidden_parts.is_empty()
                && matches!(s.mode, PageMode::Edit | PageMode::View)
        };
        let object = st.borrow().object as usize;
        let engine = self.engine();
        let page_type = &engine.object_facts[object].page_type;
        let runs = ROW_TRIGGERS.map(|t| self.runs_row_trigger(st, t));
        let rec = self.page_rec(st);
        let r = rec.borrow();
        let key = self.table(&rec).map(|t| (t.keys[0].clone(), t.object));
        let Ok((key, table)) = key else {
            return false;
        };
        let one_of = |f: &FieldFilter| {
            f.group == 0 && !key.contains(&f.field) && (one_value(&f.expr) || matches!(f.expr, FilterExpr::Or(..)))
        };
        let same_places = r.filters.len() == start.filters.len()
            && r.filters
                .iter()
                .all(|a| start.filters.iter().any(|b| a.group == b.group && a.field == b.field));
        page_ok
            && matches!(page_type, Some(al_ir::PageType::List | al_ir::PageType::Worksheet))
            && self.has_source(st)
            && !engine.object_facts[object].has_source_table_view
            && !self.page_property_true(st, "AutoSplitKey")
            && !self.page_property_is(st, "InsertAllowed", "false")
            // [OnAfterGetCurrRecord, OnAfterGetRecord, OnNewRecord]
            && matches!(runs, [_, true, true] | [true, false, true] | [false, true, false])
            && !["onfindrecord", "onnextrecord"].iter().any(|t| self.declares_or_ext_declares(st, t))
            && !self.others_run_row_triggers(st)
            && !self.row_triggers_read_xrec(st)
            && self.in_plain_primary_key(st)
            && matches!(ran.saves.as_slice(), [Update(_)] | [SaveRecord, Update(false)])
            && ran.positioned.is_none()
            && self
                .other_table_writes_since(ran.record_writes, table)
                .is_some_and(|w| self.only_single_inserts(w, ran.changes))
            && !r.filters.is_empty()
            && same_places
            && r.filters.iter().all(one_of)
            && Self::same_values(&start.fields, &r.fields)
    }

    /// The test read values since the page opened, or went to a row with GoToKey, and now sets the control.
    fn stands_where_opened(&self, st: &St) -> bool {
        st.borrow().cursor == Cursor::Row
            && !st.borrow().draft
            && self.var_control_written_after(st, false, MoreCalls::GoToKey)
    }

    fn opened_line(&self, st: &St, start: &ValidateStart) -> Result<FilterLine, Signal> {
        let key = self.table(&self.page_rec(st))?.primary_key(&start.fields);
        Ok(FilterLine {
            opened: true,
            cursor: Some(key.clone()),
            server: Some(key.clone()),
            bookmark: Some(key),
            opening_filters: start.filters.to_vec(),
            stood: Stood::Refused,
            long_view: true,
            ..FilterLine::on_empty_view(self.tx.write_log_mark())
        })
    }

    /// The view has no row: the new-row line, and nothing on a page opened for view.
    fn opened_row_gone(&mut self, st: &St) -> Result<(), Signal> {
        Self::off_the_line(st);
        if st.borrow().mode == PageMode::Edit {
            return self.show_new_line_of_empty_view(st, true, false);
        }
        st.borrow_mut().cursor = Cursor::None;
        let rec = self.page_rec(st);
        let fresh = self.initial_fields(rec.borrow().table as usize);
        rec.borrow_mut().fields = fresh;
        Ok(())
    }

    /// After an action on that line whose code left Rec, its filters and the page's table alone: the line shows again, and a
    /// page without one runs nothing. `false`: no rule.
    pub(super) fn opened_line_after_action(
        &mut self,
        st: &St,
        line: &mut FilterLine,
        start: &CallStart,
    ) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let edit = st.borrow().mode == PageMode::Edit;
        let kept = match edit {
            true => self.line_as_before_call(st, start)?,
            false => {
                Self::same_values(&start.fields, &rec.borrow().fields)
                    && crate::records::same_filters(&start.filters, &rec.borrow().filters)
            }
        };
        if !line.opened || !kept || !start.saves.is_empty() || self.view_row_count(st)? > 0 {
            return Ok(false);
        }
        assume(Assumption::ListFilterRefreshOpenedRow);
        if edit {
            self.show_new_line_of_empty_view(st, true, false)?;
        }
        st.borrow_mut().refresh.cancel();
        Ok(true)
    }
}
