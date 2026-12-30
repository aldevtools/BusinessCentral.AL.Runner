//! A header control's filter with `CurrPage.Update` while the page stands on the row it opened on, the first of its view
//! (`FilterLine::opened`). A later row, and one the test went to with GoToKey, keep the answer without these rules: BC runs
//! the row triggers there in another order. The page takes the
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
        let untouched = !s.editable_off
            // `CurrPage.Editable := true` in OnOpenPage, and `P.Editable(true)` before RunModal, change nothing (corpus PR 3115,
            // "LT ORW Tests": the cells ending in _m1, _m2 and _m1_p).
            && matches!(s.open_editable, OpenEditable::Unset | OpenEditable::InOpenPage(true))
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
        // A second filter on a row has a rule while the view is the opening one (the same value again, or back).
        let moved = |l: &FilterLine| l.on_row() && !crate::records::same_filters(&l.opening_filters, &start.filters);
        if earlier.as_ref().is_some_and(moved) || !self.opened_row_filter(st, start) {
            return Ok(false);
        }
        let mut line = match earlier.clone() {
            Some(line) => line,
            None if self.stands_where_opened(st) && self.opened_on_first_row(st, start)? => {
                self.opened_line(st, start)?
            }
            None => return Ok(false),
        };
        let rows = self.view_row_count(st)?;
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
    fn opened_row_filter(&self, st: &St, start: &ValidateStart) -> bool {
        use CurrPageSave::{SaveRecord, Update};
        let Some(ran) = start.ran.as_ref() else {
            return false;
        };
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
        let key = self.table(&rec).map(|t| (t.keys[0].clone(), t.object));
        let Ok((key, table)) = key else {
            return false;
        };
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
        let modal_sheet = modal
            && matches!(page_type, Some(al_ir::PageType::Worksheet))
            && st.borrow().mode == PageMode::Edit
            && self.page_property_is(st, "InsertAllowed", "false")
            && !self.page_property_is(st, "Editable", "false")
            && r.temporary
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
        page_ok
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
            && same_places
            && (modal_sheet || (!modal && !r.filters.is_empty() && r.filters.iter().all(one_of)))
            && Self::same_values(&start.fields, &r.fields)
    }

    /// The test read values at most since the page opened, and now sets the control.
    fn stands_where_opened(&self, st: &St) -> bool {
        st.borrow().cursor == Cursor::Row
            && !st.borrow().draft
            && self.var_control_written_after(st, false, MoreCalls::OtherTableDeleted)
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
                Self::same_values(&start.fields, &rec.borrow().fields)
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
