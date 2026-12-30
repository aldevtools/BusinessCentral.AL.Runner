//! A header control's filter with `CurrPage.Update` while the page stands on the row it opened on (`FilterLine::opened`):
//! the first of its view, the row a GoToKey of a List went to, or a later row a modal Worksheet opened on
//! (`opened_row_has_cell`). A List that opened on a later row keeps the answer without these rules. The page takes the
//! rules of a filter from the row of a long view (`long_view_filtered_again`): it stays on the row, else goes to the next
//! one, else to the one before. A view without rows shows the new-row line (a page that can insert), else no row
//! (`EmptyView`), and the opening view then fills from the row the page stood on (`client_refresh`, `client_after_save`).
//! Assumption `list-filter-refresh-opened-row`. Entry points: `opened_row_refresh` (by `filter_refresh_from_new_line`),
//! `opened_line_after_action` (by `action.rs`).

use super::*;
use crate::pages::lookup_editable::LookupLock;
use crate::pages::state::{OpenEditable, PageMode};

/// What a page shows for a view without rows.
#[derive(Clone, Copy, PartialEq, Eq)]
enum EmptyView {
    /// The new-row line, on a page that can insert.
    Line,
    /// No row; OnNewRecord runs once and Rec keeps the values of the filters (`InsertAllowed = false`).
    NewRecord,
    /// No row, and nothing runs (opened for view, or `Editable = false`).
    Nothing,
}

/// What `opened_row_filter` found: a page, an OnValidate and filters with cells.
#[derive(Clone, Copy)]
struct FilterShape {
    /// The filters and the page have the cells of corpus PR 3115, which also measure a later row and a second filter.
    row_rule: bool,
}

/// The filter groups with measured cells, each with the answers of group 0 (corpus PR 3099, "LT ORP Tests":
/// `Group2List03_EmptyBack`, `Group2Modal03_EmptyBack`, `Group4List03_EmptyBack`, `Group10List03_EmptyBack`).
fn header_filter_group(f: &FieldFilter) -> bool {
    matches!(f.group, 0 | 2 | 4 | 10)
}

impl FilterLine {
    /// The page stands on the row it opened on, which its filter kept: every later call answered before these rules.
    pub(super) fn kept_opened_row(&self) -> bool {
        self.opened && self.on_row() && !self.main_refuses
    }

    /// A served filter took the page off the row it opened on. Test calls go on from there only if `answered_off_row`
    /// lists them; every other one is refused.
    pub(super) fn opened_row_left(&self) -> bool {
        self.opened && self.main_refuses
    }

    /// The test calls with a cell after the page left that row: a value read, a control's property (`property_read`), an
    /// action (`invokes`) and Close (corpus PR 3099, "LT ORF Tests": Base03_Next), and on the empty view a SetValue back to
    /// the opening view (the same codeunit, Base03_Empty). No cell moves the page, starts a row or types on a row from there.
    pub(super) fn answered_off_row(&self, call: TestCall, invokes: bool, property_read: bool) -> bool {
        call == TestCall::Page(PageMethod::Close)
            || invokes
            || property_read
            || Session::call_reads_row(call)
            || (self.cursor.is_none() && matches!(call, TestCall::Write(_)))
    }
}

impl Session {
    fn empty_view_shows(&self, st: &St) -> EmptyView {
        if st.borrow().mode != PageMode::Edit || self.page_property_is(st, "Editable", "false") {
            EmptyView::Nothing
        } else if self.page_property_is(st, "InsertAllowed", "false") {
            EmptyView::NewRecord
        } else {
            EmptyView::Line
        }
    }

    /// The cells' pages: `Editable` absent or a literal, nothing at run time that makes the page read-only, and no lookup lock.
    fn editable_has_cell(&self, st: &St) -> bool {
        let property = !self.engine().program.objects[st.borrow().object as usize]
            .properties
            .iter()
            .any(|(k, _)| k.eq_ignore_ascii_case("Editable"))
            || ["true", "false"]
                .iter()
                .any(|v| self.page_property_is(st, "Editable", v));
        let s = st.borrow();
        let untouched = (!s.editable_off || s.open_editable == OpenEditable::InOpenPage(false))
            // `CurrPage.Editable := ` a value in OnOpenPage, and `P.Editable(true)` before RunModal, change nothing (corpus PR 3115,
            // "LT ORW Tests": the cells ending in _m1, _m2, _m3 and _p). A view without rows has no cell with false.
            && matches!(s.open_editable, OpenEditable::Unset | OpenEditable::InOpenPage(_))
            && !s.editable_set_after_open
            && s.editable_set_later.is_none()
            && (s.editable_preset.is_none() || s.modal && s.editable_preset == Some(true));
        drop(s);
        property && untouched && matches!(self.lookup_lock(st), Some(LookupLock::Nothing) | None)
    }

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
        let Some(shape) = self.opened_row_filter(st, start) else {
            return Ok(false);
        };
        // A second filter on a row has a rule while the view is the opening one (the same value again, or back). A different
        // one after a filter that kept the row: the modal Worksheet alone (corpus PR 3115, "LT ORW Tests": the `W_dt` and
        // `W_td` cells).
        let sheet = shape.row_rule && self.is_modal_sheet(st);
        let moved = |l: &FilterLine| {
            l.on_row()
                && !crate::records::same_filters(&l.opening_filters, &start.filters)
                && !(sheet && l.kept_opened_row())
        };
        if earlier.as_ref().is_some_and(moved) {
            return Ok(false);
        }
        let mut line = match earlier.clone() {
            Some(line) => line,
            None if self.opened_row_has_cell(st, start, shape)? => self.opened_line(st, start)?,
            None => return Ok(false),
        };
        let rows = self.view_row_count(st)?;
        if rows == 0 && st.borrow().open_editable == OpenEditable::InOpenPage(false) {
            return Ok(false);
        }
        // The way back from a view without rows is measured to the opening view alone.
        let back =
            line.on_row() || crate::records::same_filters(&line.opening_filters, &self.page_rec(st).borrow().filters);
        if rows > 0 && !back {
            return Ok(false);
        }
        let shows = self.empty_view_shows(st);
        if rows > 0 && !line.on_row() && shows != EmptyView::Line && st.borrow().mode == PageMode::Edit {
            // The page reads its view from the key Rec holds, as from a row that left the view.
            let key = self.table(&self.page_rec(st))?.primary_key(&start.fields);
            line.cursor = Some(key);
        }
        if rows == 0 {
            assume(Assumption::ListFilterRefreshOpenedRow);
            st.borrow_mut().filter_line = None;
            let shown = self.opened_row_gone(st);
            self.torn_down_on_error(st, shown)?;
            (line.cursor, line.server, line.list) = (None, None, None);
            line.main_refuses = true;
        } else if line.on_row() {
            let (from, refused) = (line.cursor.clone(), line.main_refuses);
            line.back_from_line = false;
            st.borrow_mut().filter_line = Some(line);
            let served = self.long_view_filtered_again(st);
            if !self.torn_down_on_error(st, served)? {
                st.borrow_mut().filter_line = earlier;
                return Ok(false);
            }
            assume(Assumption::ListFilterRefreshOpenedRow);
            if let Some(line) = &mut st.borrow_mut().filter_line {
                // A page that kept its row answered every later call before these rules.
                line.main_refuses =
                    refused || !matches!((&from, &line.cursor), (Some(a), Some(b)) if Self::same_key(a, b));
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
            line.back_from_line = shows == EmptyView::Line && line.on_row();
        }
        line.long_view = line.on_row();
        line.running = false;
        line.at_call = None;
        line.writes = self.tx.write_log_mark();
        st.borrow_mut().refresh.cancel();
        st.borrow_mut().filter_line = Some(line);
        Ok(true)
    }

    /// The page and the OnValidate of the cells: the filters of Rec, all in filter groups 0, 2, 4 or 10, changed in their
    /// values alone, on normal fields outside the primary key, or stayed as they were; or the modal temporary Worksheet
    /// with its one filter on the key, changed in its value alone, and `CurrPage.Update(false)` alone.
    ///
    /// Two sets of conditions, because neither probe measures the other's pages: corpus PR 3099 (`values_changed`) has every
    /// row trigger set and save call but filters that only change their value, corpus PR 3115 (`row_rule`) has every filter
    /// change but OnAfterGetRecord and `CurrPage.Update(false)` alone.
    fn opened_row_filter(&self, st: &St, start: &ValidateStart) -> Option<FilterShape> {
        use CurrPageSave::{SaveRecord, Update};
        let ran = start.ran.as_ref()?;
        let page_ok = {
            let s = st.borrow();
            s.open
                && !s.dirty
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
        let (key, table) = self.table(&rec).map(|t| (t.keys[0].clone(), t.object)).ok()?;
        let facts = &engine.field_facts[table as usize];
        let one_of = |f: &FieldFilter| {
            header_filter_group(f)
                && !key.contains(&f.field)
                && facts[f.field].class == al_ir::FieldClass::Normal
                && (one_value(&f.expr) || matches!(f.expr, FilterExpr::Or(..)))
        };
        // A modal Worksheet over a temporary table that cannot insert: its one filter is on the only field of the key.
        let on_key = |f: &FieldFilter| {
            header_filter_group(f) && key == [f.field] && (one_value(&f.expr) || matches!(f.expr, FilterExpr::Gt(_)))
        };
        let modal = st.borrow().modal;
        let sheet = self.is_modal_sheet(st);
        let modal_sheet = sheet
            // After CurrPage.Update() the way back shows the last row, not the line (corpus PR 3099, "LT ORP Tests").
            && matches!(ran.saves.as_slice(), [Update(false)])
            && [&r.filters[..], &start.filters[..]]
                .iter()
                .all(|filters| filters.len() == 1 && filters.iter().all(on_key));
        // A List over a temporary table reads one row at the open that BC reads before the OnValidate (issue 12563).
        let source_ok = !r.temporary || matches!(page_type, Some(al_ir::PageType::Worksheet));
        let same_places = r.filters.len() == start.filters.len()
            && r.filters
                .iter()
                .all(|a| start.filters.iter().any(|b| a.group == b.group && a.field == b.field));
        let values_changed =
            same_places && (modal_sheet || (!modal && !r.filters.is_empty() && r.filters.iter().all(one_of)));
        // Corpus PR 3115, "LT ORW Tests": a filter set or changed on a field in or outside the key, of a List and of the modal
        // Worksheet that run OnAfterGetRecord alone, and `CurrPage.Update(false)`. A filter that changes its group has no cell.
        let measured = |f: &FieldFilter| {
            header_filter_group(f)
                && facts[f.field].class == al_ir::FieldClass::Normal
                && (one_value(&f.expr)
                    || matches!(
                        f.expr,
                        FilterExpr::Or(..) | FilterExpr::Range(..) | FilterExpr::Le(_) | FilterExpr::Ge(_) | FilterExpr::Gt(_)
                    ))
        };
        let group_kept = |a: &FieldFilter| {
            same_places || !start.filters.iter().any(|b| a.field == b.field && a.group != b.group)
        };
        let row_rule = runs == [false, true, false]
            && matches!(ran.saves.as_slice(), [Update(false)])
            && (sheet || (!modal && matches!(page_type, Some(al_ir::PageType::List))))
            && r.filters.iter().all(|f| measured(f) && group_kept(f))
            && start.filters.iter().all(measured);
        let served = page_ok
            && self.editable_has_cell(st)
            && matches!(page_type, Some(al_ir::PageType::List | al_ir::PageType::Worksheet))
            && self.has_source(st)
            && !engine.object_facts[object].has_source_table_view
            && !self.page_property_true(st, "AutoSplitKey")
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
            && source_ok
            && (values_changed || row_rule)
            && Self::same_with_blob_bytes(&start.fields, &r.fields);
        served.then_some(FilterShape { row_rule })
    }

    /// `same_values`, where two Blobs are equal when their bytes are (corpus PR 3115, "LT ORW Tests": the `B_` and `C_` cells).
    fn same_with_blob_bytes(a: &[Value], b: &[Value]) -> bool {
        a.len() == b.len()
            && a.iter().zip(b).all(|pair| match pair {
                (Value::Blob(x), Value::Blob(y)) => {
                    std::sync::Arc::ptr_eq(x, y) || x.borrow().bytes == y.borrow().bytes
                }
                (x, y) => Self::same_values(std::slice::from_ref(x), std::slice::from_ref(y)),
            })
    }

    /// The modal Worksheet of the cells: over a temporary table, editable, without inserts.
    fn is_modal_sheet(&self, st: &St) -> bool {
        let s = st.borrow();
        let runs_modal = s.modal && s.mode == PageMode::Edit;
        let object = s.object as usize;
        drop(s);
        runs_modal
            && matches!(self.engine().object_facts[object].page_type, Some(al_ir::PageType::Worksheet))
            && self.page_property_is(st, "InsertAllowed", "false")
            && !self.page_property_is(st, "Editable", "false")
            && self.page_rec(st).borrow().temporary
    }

    /// The modal Worksheet opens on a row other than the first of its view and runs OnAfterGetRecord alone: after the rows from
    /// that row on and the row itself it reads the rows above and stops; the row is read again before the first SetValue
    /// (corpus PR 3115, "LT ORW Tests": W_d_kept_3 `R2-3;R2;R1;` then `R2;V2x2`; al-runner issue 12563). `walked`: the rows read
    /// after that row. More rows above than one load have no cell. Any other page keeps its order at the open, and its header
    /// filter is refused on a later row (`opened_row_has_cell`).
    pub(in crate::pages) fn sheet_opens_on_later_row(&mut self, st: &St, walked: usize) -> Result<bool, Signal> {
        let shape = self.is_modal_sheet(st)
            && ROW_TRIGGERS.map(|t| self.runs_row_trigger(st, t)) == [false, true, false]
            && !["onfindrecord", "onnextrecord"]
                .iter()
                .any(|t| self.declares_or_ext_declares(st, t))
            && !self.others_run_row_triggers(st)
            && st.borrow().parts.is_empty()
            && self.in_plain_primary_key(st)
            && self.fn_log_controls(st).is_empty()
            // The owner of the late read: without it the page would read one row too few.
            && self.get_record_only_cell(st)?;
        let above = match shape {
            true => (self.view_row_count(st)? as usize).saturating_sub(walked + 1),
            false => 0,
        };
        let served = above > 0 && !is_a_load(above);
        if served {
            assume(Assumption::ListFilterRefreshOpenedRow);
        }
        Ok(served)
    }

    /// The row the page stands on has cells for a filter of `shape`: the first of the opening view; the row a GoToKey of a List
    /// went to; the row a modal Worksheet opened on (`sheet_opens_on_later_row`).
    fn opened_row_has_cell(&mut self, st: &St, start: &ValidateStart, shape: FilterShape) -> Result<bool, Signal> {
        let calls = match shape.row_rule && !st.borrow().modal {
            true => MoreCalls::GoToKeyFirst,
            false => MoreCalls::OtherTableDeleted,
        };
        if !self.stands_where_opened(st, calls) {
            return Ok(false);
        }
        let went = !self.stands_where_opened(st, MoreCalls::OtherTableDeleted);
        Ok(went || shape.row_rule && st.borrow().opened_row_unread || self.opened_on_first_row(st, start)?)
    }

    /// An action starts on a row a served filter kept or went to: `long_view_before_action` reads that row when the server
    /// stands on another one, so no other owner of that read does (corpus PR 3115, "LT ORW Tests": W_t_kept_21 `R11;R11;A11x11`).
    pub(in crate::pages) fn opened_row_read_at_action(st: &St) -> bool {
        Self::on_long_view_call(st) && st.borrow().filter_line.as_ref().is_some_and(|l| l.opened)
    }

    /// The test made only the calls of `more` and read values since the page opened, and now sets the control.
    fn stands_where_opened(&self, st: &St, more: MoreCalls) -> bool {
        st.borrow().cursor == Cursor::Row && !st.borrow().draft && self.var_control_written_after(st, false, more)
    }

    /// `SetSelectionFilter` of that Worksheet, or of a List on its new-row line, after a served filter left the view without
    /// rows selects no row (corpus PR 3115, "LT ORW Tests": the cells with `empty`, `sel=;`).
    pub(in crate::pages) fn selection_after_opened_row_left(&self, st: &St) -> bool {
        let left = (st.borrow().filter_line.as_ref()).is_some_and(|l| l.opened_row_left() && !l.on_row());
        let object = st.borrow().object as usize;
        let list = matches!(self.engine().object_facts[object].page_type, Some(al_ir::PageType::List));
        let served = left
            && ROW_TRIGGERS.map(|t| self.runs_row_trigger(st, t)) == [false, true, false]
            && (self.is_modal_sheet(st)
                || list && !st.borrow().modal && self.empty_view_shows(st) == EmptyView::Line);
        if served {
            assume(Assumption::ListFilterRefreshOpenedRow);
        }
        served
    }

    /// That row is the first of the opening view. From a later one BC runs the row triggers in another order (corpus PR
    /// 3099, "LT ORF Tests": `SheetOpen03_Next`; al-runner issue 12563).
    fn opened_on_first_row(&mut self, st: &St, start: &ValidateStart) -> Result<bool, Signal> {
        let mut view = self.page_rec(st).borrow().clone();
        view.filters = start.filters.clone().into();
        let first = self.view_rows(&Rc::new(RefCell::new(view)), 1)?;
        let table = self.table(&self.page_rec(st))?;
        Ok(first
            .first()
            .is_some_and(|row| Self::same_key(&table.primary_key(row), &table.primary_key(&start.fields))))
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

    /// The view has no row: what `EmptyView` says.
    fn opened_row_gone(&mut self, st: &St) -> Result<(), Signal> {
        Self::off_the_line(st);
        let shows = self.empty_view_shows(st);
        if shows != EmptyView::Nothing {
            self.show_new_line_of_empty_view(st, true, shows == EmptyView::NewRecord)?;
        }
        if shows == EmptyView::Line {
            return Ok(());
        }
        Self::leaves_line(st);
        st.borrow_mut().cursor = Cursor::None;
        if shows == EmptyView::NewRecord {
            return Ok(());
        }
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
        let kept = match self.empty_view_shows(st) == EmptyView::Line {
            true => self.line_as_before_call(st, start)?,
            false => {
                Self::same_with_blob_bytes(&start.fields, &rec.borrow().fields)
                    && crate::records::same_filters(&start.filters, &rec.borrow().filters)
            }
        };
        if !line.opened
            || !kept
            || !self.editable_has_cell(st)
            || !start.saves.is_empty()
            || self.view_row_count(st)? > 0
        {
            return Ok(false);
        }
        assume(Assumption::ListFilterRefreshOpenedRow);
        self.opened_row_gone(st)?;
        st.borrow_mut().refresh.cancel();
        Ok(true)
    }
}
