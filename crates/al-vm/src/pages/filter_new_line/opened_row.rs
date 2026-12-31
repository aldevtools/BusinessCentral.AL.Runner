//! A header control's filter with `CurrPage.Update` while the page stands on the row it opened on (`FilterLine::opened`):
//! with the pages and filters of `FilterShape::row_rule` any row of its view, also one a GoToKey went to, else the first
//! (`opened_row_has_cell`). Other pages that opened on a later row keep the answer without these rules, and so does a page
//! that shows the right rows without them (`current_alone_moves`, `sheet_needs_rules`). The page takes the rules of a filter from the row of a long view (`long_view_filtered_again`): it stays on the row, else goes to the next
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

/// The row triggers a page runs, in the order of `ROW_TRIGGERS`: OnAfterGetCurrRecord, OnAfterGetRecord, OnNewRecord.
const RUNS_NONE: [bool; 3] = [false; 3];
const RUNS_NEW: [bool; 3] = [false, false, true];
const READS_ROWS: [bool; 3] = [false, true, false];
const READS_AND_NEW: [bool; 3] = [false, true, true];
const READS_AND_CURRENT: [bool; 3] = [true, true, false];
const RUNS_CURRENT: [bool; 3] = [true, false, false];
const RUNS_ALL: [bool; 3] = [true; 3];

/// What `opened_row_filter` found: a page, an OnValidate and filters with cells.
#[derive(Clone, Copy)]
struct FilterShape {
    /// The filters and the page have the cells of corpus PR 3115, which measure every row the page can stand on: the open, a
    /// GoToKey ("LT ORQ Tests") and a second filter ("LT ORZ Tests").
    row_rule: bool,
    /// The filters and the page have the cells of corpus PR 3099 (`FilterLine::value_changes`); both can hold.
    value_changes: bool,
    /// The row triggers the page runs, in the order of `ROW_TRIGGERS`.
    runs: [bool; 3],
    /// The OnValidate removed the filter of a field.
    removes: bool,
    /// The modal Worksheet with all three triggers (`sheet_needs_rules`).
    sheet_with_line: bool,
}

impl FilterShape {
    /// A page of `row_rule` that does not run OnAfterGetRecord.
    fn without_reads(self) -> bool {
        self.row_rule && !self.runs[1]
    }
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

    /// The test calls with a cell after the page left that row: a value read, a control's property (`property_read`), Close
    /// (corpus PR 3099, "LT ORF Tests": Base03_Next), and a call `runs_code`: an action (the same test) or a SetValue of a
    /// control bound to a page variable (corpus PR 3115, "LT ORZ Tests": `H_dt_next_*`, `M_L_next`, `M_L_prev`); on the empty
    /// view every SetValue (Base03_Empty). No cell moves the page, starts a row or types on a row from there.
    pub(super) fn answered_off_row(&self, call: TestCall, runs_code: bool, property_read: bool) -> bool {
        call == TestCall::Page(PageMethod::Close)
            || runs_code
            || property_read
            || Session::call_reads_row(call)
            || (self.cursor.is_none() && matches!(call, TestCall::Write(_)))
    }
}

impl Session {
    /// `CurrPage.Editable := false` in OnOpenPage is as `Editable = false` (corpus PR 3115, "LT ORQ Tests").
    fn empty_view_shows(&self, st: &St) -> EmptyView {
        if st.borrow().mode != PageMode::Edit
            || st.borrow().open_editable == OpenEditable::InOpenPage(false)
            || self.page_property_is(st, "Editable", "false")
        {
            EmptyView::Nothing
        } else if self.page_property_is(st, "InsertAllowed", "false") {
            EmptyView::NewRecord
        } else {
            EmptyView::Line
        }
    }

    fn declares_property(&self, st: &St, name: &str) -> bool {
        self.engine().program.objects[st.borrow().object as usize]
            .properties
            .iter()
            .any(|(k, _)| k.eq_ignore_ascii_case(name))
    }

    /// The cells' pages: `Editable` absent or a literal, nothing at run time that makes the page read-only, and no lookup lock.
    fn editable_has_cell(&self, st: &St, row_rule: bool) -> bool {
        let property = !self.declares_property(st, "Editable")
            || ["true", "false"]
                .iter()
                .any(|v| self.page_property_is(st, "Editable", v));
        let runs = ROW_TRIGGERS.map(|t| self.runs_row_trigger(st, t));
        let s = st.borrow();
        // `CurrPage.Editable := ` a value in OnOpenPage, and `P.Editable(true)` before RunModal, change nothing (corpus PR 3115,
        // "LT ORW Tests": the cells ending in _m1, _m2, _m3 and _p). With the filters of `row_rule` both values in OnOpenPage
        // have cells for every trigger set ("LT ORQ Tests").
        let off = row_rule && s.open_editable == OpenEditable::InOpenPage(false);
        let untouched = (!s.editable_off || off)
            && (off
                || s.open_editable == OpenEditable::Unset
                || s.open_editable == OpenEditable::InOpenPage(true)
                    && (row_rule
                        || [RUNS_NONE, RUNS_NEW, READS_ROWS, READS_AND_NEW, READS_AND_CURRENT].contains(&runs)))
            && !s.editable_set_after_open
            && s.editable_set_later.is_none()
            && (s.editable_preset.is_none() || s.modal && runs == READS_ROWS && s.editable_preset == Some(true));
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
        if earlier.is_none() && shape.sheet_with_line && !self.sheet_needs_rules(st, start)? {
            return Ok(false);
        }
        if earlier.is_none() && shape.row_rule && self.opened_without_rows(st)? {
            assume(Assumption::ListFilterRefreshOpenedRow);
            self.show_new_line_of_empty_view(st, true, false)?;
            return Ok(true);
        }
        // A second filter on a row has a rule while the view is the opening one (the same value again, or back). A different
        // one, and a filter that goes away, have the cells of `row_rule` (corpus PR 3115, "LT ORZ Tests": the `H_`, `K_` and
        // `M_` cells).
        let moved = |l: &FilterLine| l.on_row() && !crate::records::same_filters(&l.opening_filters, &start.filters);
        if !shape.row_rule && (shape.removes || earlier.as_ref().is_some_and(moved)) {
            return Ok(false);
        }
        let mut line = match earlier.clone() {
            Some(line) => line,
            None if self.opened_row_has_cell(st, start, shape)? => self.opened_line(st, start)?,
            None => return Ok(false),
        };
        line.value_changes = shape.value_changes
            && match &earlier {
                Some(l) => l.value_changes && !moved(l),
                None => {
                    self.stands_where_opened(st, MoreCalls::OtherTableDeleted) && self.opened_on_first_row(st, start)?
                }
            };
        let rows = self.view_row_count(st)?;
        // No cell: back from the view without rows after `CurrPage.Editable := false`. Main answers it on the modal Worksheet
        // with all three triggers, with the calls of the way back below, so that page keeps running.
        let read_only = st.borrow().open_editable == OpenEditable::InOpenPage(false);
        if rows > 0 && !line.on_row() && read_only && !shape.sheet_with_line {
            return Ok(false);
        }
        // From a view without rows: back to the opening view, and with the cells of `row_rule` to any other one (corpus PR
        // 3115, "LT ORZ Tests": `K_L_from_empty`, `K_W_from_empty`).
        let back = line.on_row()
            || shape.row_rule
            || crate::records::same_filters(&line.opening_filters, &self.page_rec(st).borrow().filters);
        if rows > 0 && (!back || shape.without_reads() && !self.current_alone_moves(st, shape, &line, &earlier)?) {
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
            let served = self.long_view_filtered_again(st, &start.filters);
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

    /// The modal Worksheet with all three triggers shows the right rows without these rules (corpus PR 3115, "LT ORQ Tests":
    /// the cells `8.*`, `E8.*`, `L8.25.A`, `L8.25.C` and `L8.41.A`), but for a view of more rows than one load, for a view of
    /// exactly one load whose first row the page goes to ("LT ORB Tests": `F6_20`, the next1 row; its other rows need no
    /// rule), and for a view without rows after `CurrPage.Editable := false` (`E8.2.E`).
    fn sheet_needs_rules(&mut self, st: &St, start: &ValidateStart) -> Result<bool, Signal> {
        let rows = self.view_row_count(st)? as usize;
        if rows == load_size() {
            let rec = self.page_rec(st);
            let key = self.table(&rec)?.primary_key(&start.fields);
            return Ok(match self.row_to_stand_on(&rec, &key)? {
                Some((row, false)) => self.client_view(&row)?.at == 0,
                _ => false,
            });
        }
        Ok(rows > load_size() || rows == 0 && self.empty_view_shows(st) == EmptyView::Nothing)
    }

    /// A page of `without_reads` whose view has rows shows the right one without these rules (corpus PR 3115, "LT ORZ Tests":
    /// `J_Plain_*`, `J_Edit_*`, `J_N_*`), but for OnAfterGetCurrRecord alone when the filter takes the page off its row, and
    /// after that ("LT ORQ Tests").
    fn current_alone_moves(
        &mut self,
        st: &St,
        shape: FilterShape,
        line: &FilterLine,
        earlier: &Option<FilterLine>,
    ) -> Result<bool, Signal> {
        let Some(key) = line.cursor.as_ref().filter(|_| shape.runs == RUNS_CURRENT) else {
            return Ok(false);
        };
        let rec = self.page_rec(st);
        Ok(earlier.is_some() || self.row_to_stand_on(&rec, key)?.is_some_and(|(_, kept)| !kept))
    }

    /// The page and the OnValidate of the cells, `None` for any other. Two sets of conditions, because neither probe measures
    /// the other's pages: `values_changed` (corpus PR 3099) takes filters that only change their value, on normal fields
    /// outside the primary key (or the one key filter of the modal temporary Worksheet), with several trigger sets and every
    /// save call. `row_rule` (corpus PR 3115, "LT ORZ Tests" and "LT ORQ Tests") takes every filter change, on the pages
    /// `page_measured` lists.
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
        // Corpus PR 3115, "LT ORW Tests" and "LT ORZ Tests": a filter of any form set, changed or removed on a field outside the
        // key or in the middle of it, or no filter at all. A filter on the last field of the key is measured where it stays
        // (`D_added_*`). A filter that changes its group has no cell.
        let field_ok = |f: &FieldFilter| {
            header_filter_group(f)
                && facts[f.field].class == al_ir::FieldClass::Normal
                && ![key.first(), key.last()].contains(&Some(&f.field))
        };
        let stays = |f: &FieldFilter, others: &[FieldFilter]| {
            header_filter_group(f)
                && key.last() == Some(&f.field)
                && key.len() > 1
                && crate::records::has_filter(others, f)
        };
        let measured = |f: &FieldFilter, others: &[FieldFilter]| field_ok(f) || stays(f, others);
        let group_kept =
            |a: &FieldFilter| same_places || !start.filters.iter().any(|b| a.field == b.field && a.group != b.group);
        let list = !modal && matches!(page_type, Some(al_ir::PageType::List));
        // The pages: the List and the modal Worksheet with OnAfterGetRecord alone and `CurrPage.Update(false)`; the List also
        // with the two other save calls (`E_update_*`, `E_save_*`), and opened for edit with every other trigger set but
        // OnNewRecord with OnAfterGetCurrRecord ("LT ORQ Tests"); the Worksheet that can insert with all three triggers
        // (`sheet_needs_rules`).
        let sheet_with_line = self.is_sheet_with_line(st);
        let update_only = matches!(ran.saves.as_slice(), [Update(false)]);
        // Without the new-row line `refresh_after_validate_filter` owns it (corpus:"LT RZ Update From Validate"/RZ_PlainList_B_G1).
        let no_line = !st.borrow().new_line && st.borrow().open_editable == OpenEditable::Unset;
        let page_measured = match runs {
            READS_ROWS => list || sheet && update_only,
            RUNS_ALL if modal => sheet_with_line && update_only,
            READS_AND_CURRENT | RUNS_ALL if no_line => false,
            RUNS_NONE | RUNS_NEW | RUNS_CURRENT | READS_AND_NEW | READS_AND_CURRENT | RUNS_ALL => {
                list && update_only && st.borrow().mode == PageMode::Edit
            }
            _ => false,
        };
        let row_rule = page_measured
            && r.filters.iter().all(|f| measured(f, &start.filters) && group_kept(f))
            && start.filters.iter().all(|f| measured(f, &r.filters));
        let served = page_ok
            && self.editable_has_cell(st, row_rule)
            && matches!(page_type, Some(al_ir::PageType::List | al_ir::PageType::Worksheet))
            && self.has_source(st)
            && !engine.object_facts[object].has_source_table_view
            && !self.page_property_true(st, "AutoSplitKey")
            && (row_rule || matches!(runs, [_, true, true] | [true, false, true] | READS_ROWS))
            && !["onfindrecord", "onnextrecord"]
                .iter()
                .any(|t| self.declares_or_ext_declares(st, t))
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
            && Self::rec_untouched(&start.fields, &r.fields, row_rule, runs == READS_ROWS && update_only);
        let removes = !start
            .filters
            .iter()
            .all(|b| r.filters.iter().any(|a| a.field == b.field));
        let value_changes = values_changed
            && matches!(runs, [_, true, true] | [true, false, true] | READS_ROWS)
            && self.editable_has_cell(st, false)
            && Self::rec_untouched(&start.fields, &r.fields, false, false);
        served.then_some(FilterShape {
            row_rule,
            value_changes,
            runs,
            removes,
            sheet_with_line,
        })
    }

    /// The code left the values of Rec alone. A Blob has cells with `row_rule` where no stream wrote it (corpus PR 3115, "LT ORZ
    /// Tests": the `E_` cells); with `blob_writes` also where the OnValidate wrote it without Modify, which changes nothing
    /// (the same codeunit: the `F_` cells).
    fn rec_untouched(before: &[Value], now: &[Value], row_rule: bool, blob_writes: bool) -> bool {
        let but_blobs = || {
            before.len() == now.len()
                && before.iter().zip(now).all(|(x, y)| {
                    matches!((x, y), (Value::Blob(_), Value::Blob(_)))
                        || Self::same_values(std::slice::from_ref(x), std::slice::from_ref(y))
                })
        };
        match (row_rule, blob_writes) {
            (true, true) => but_blobs(),
            (true, false) => Self::same_but_unwritten_blobs(now, before),
            (false, _) => Self::same_values(before, now),
        }
    }

    /// The modal Worksheet with all three triggers of the cells: `is_modal_temporary_sheet`, without an InsertAllowed property.
    pub(super) fn is_sheet_with_line(&self, st: &St) -> bool {
        ROW_TRIGGERS.map(|t| self.runs_row_trigger(st, t)) == RUNS_ALL
            && self.is_modal_temporary_sheet(st)
            && !self.declares_property(st, "InsertAllowed")
    }

    /// The modal Worksheet with OnAfterGetRecord alone of the cells: `is_modal_temporary_sheet`, without inserts.
    fn is_modal_sheet(&self, st: &St) -> bool {
        self.is_modal_temporary_sheet(st) && self.page_property_is(st, "InsertAllowed", "false")
    }

    /// A Worksheet run modal for edit over a temporary table, without `Editable = false`.
    fn is_modal_temporary_sheet(&self, st: &St) -> bool {
        let s = st.borrow();
        let runs_modal = s.modal && s.mode == PageMode::Edit;
        let object = s.object as usize;
        drop(s);
        runs_modal
            && matches!(
                self.engine().object_facts[object].page_type,
                Some(al_ir::PageType::Worksheet)
            )
            && !self.page_property_is(st, "Editable", "false")
            && self.page_rec(st).borrow().temporary
    }

    /// The row the page stands on has cells for a filter of `shape`: with `row_rule` every row the page opened on or a GoToKey
    /// went to (corpus PR 3115, "LT ORQ Tests"), else the first of the opening view. The other pages keep the answer without
    /// these rules on a later row: BC reads the rows of that open in another order (al-runner issue 12563).
    fn opened_row_has_cell(&mut self, st: &St, start: &ValidateStart, shape: FilterShape) -> Result<bool, Signal> {
        if !shape.row_rule {
            return Ok(
                self.stands_where_opened(st, MoreCalls::OtherTableDeleted) && self.opened_on_first_row(st, start)?
            );
        }
        let calls = match shape.without_reads() {
            true => MoreCalls::VarWrites,
            false => MoreCalls::GoToKey,
        };
        Ok(self.stands_where_opened(st, calls))
    }

    /// An action starts on a row a served filter kept or went to: `long_view_before_action` reads that row when the server
    /// stands on another one, so no other owner of that read does (corpus PR 3115, "LT ORW Tests": W_t_kept_21 `R11;R11;A11x11`).
    pub(in crate::pages) fn opened_row_read_at_action(st: &St) -> bool {
        Self::on_long_view_call(st) && Self::opened_row_filtered(st)
    }

    /// The platform closes the modal Worksheet its handler left open: the page reads the row it stands on when the reads after
    /// an action, the last call but for value reads, ended on another row (corpus PR 3115, "LT ORB Tests": `F2_25`, `F3_WI_G15`). A
    /// close trigger and a close right after a filter have no cell: no read, as without these rules.
    pub(in crate::pages) fn opened_row_read_at_close(&mut self, st: &St) -> Result<(), Signal> {
        let object = st.borrow().object as usize;
        let close_code = |name: &str| {
            self.declares_or_ext_declares(st, name)
                || self.engine().events.is_subscribed(object, &format!("{name}event"))
        };
        let after_action = {
            let s = st.borrow();
            let last = s.tree_calls.iter().rev().find(|c| c.call != TestCall::Read);
            let acted = last.is_some_and(|c| {
                c.call == TestCall::Other(PageMethod::Invoke) && c.control.is_some() && c.part.is_none() && !c.failed
            });
            let row = |l: &FilterLine| l.opened && l.long_view && !l.ran_object && l.on_row() && !l.server_on_cursor();
            s.open && !s.dirty && acted && s.filter_line.as_ref().is_some_and(row)
        };
        if after_action
            && self.is_modal_sheet(st)
            && ROW_TRIGGERS.map(|t| self.runs_row_trigger(st, t)) == READS_ROWS
            && !close_code("onqueryclosepage")
            && !close_code("onclosepage")
        {
            // The shortest view with a cell (`F3_WI_G15`, the filter `..14`).
            const FEWEST_ROWS: i64 = 14;
            if i64::from(self.view_row_count(st)?) >= FEWEST_ROWS {
                assume(Assumption::ListFilterRefreshOpenedRow);
                self.long_view_server_to_row(st)?;
            }
        }
        Ok(())
    }

    /// The page stands where a filter these rules served left it.
    pub(in crate::pages) fn opened_row_filtered(st: &St) -> bool {
        st.borrow().filter_line.as_ref().is_some_and(|l| l.opened)
    }

    /// The test made only the calls of `more` and read values since the page opened, and now sets the control.
    fn stands_where_opened(&self, st: &St, more: MoreCalls) -> bool {
        st.borrow().cursor == Cursor::Row && !st.borrow().draft && self.var_control_written_after(st, false, more)
    }

    /// `SetSelectionFilter` of that Worksheet, or of a List on its new-row line or opened for view, after a served filter left
    /// the view without rows selects no row (corpus PR 3115, "LT ORW Tests": the cells with `empty`, `sel=;`; "LT ORZ Tests":
    /// `D_*_none`, and `I_*_none` for the filters of the destination, after each save call).
    pub(in crate::pages) fn selection_after_opened_row_left(&self, st: &St) -> bool {
        let left = (st.borrow().filter_line.as_ref()).is_some_and(|l| l.opened_row_left() && !l.on_row());
        let object = st.borrow().object as usize;
        let list = matches!(
            self.engine().object_facts[object].page_type,
            Some(al_ir::PageType::List)
        );
        let served = left
            && ROW_TRIGGERS.map(|t| self.runs_row_trigger(st, t)) == READS_ROWS
            && (self.is_modal_sheet(st)
                || list
                    && !st.borrow().modal
                    && (st.borrow().mode == PageMode::View || self.empty_view_shows(st) == EmptyView::Line));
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
        // xRec holds no row either (corpus PR 3115, "LT ORZ Tests": `D_first_none`, `E_view_none` `A0x0`).
        self.set_xrec(st);
        Ok(())
    }

    /// A List that runs OnNewRecord and opened on a table without rows: the refresh shows the new-row line again (corpus PR
    /// 3115, "LT ORZ Tests": `J_N_empty`, `J_NG_empty`, `J_NGEdit_empty` `V0x0;v0x0;N;N;`). With DelayedInsert
    /// `filter_line_refresh` owns that (`J_Lic_empty`).
    fn opened_without_rows(&mut self, st: &St) -> Result<bool, Signal> {
        let runs = ROW_TRIGGERS.map(|t| self.runs_row_trigger(st, t));
        let on_line = {
            let s = st.borrow();
            s.cursor == Cursor::NewLine && s.placeholder_line && s.new_line && !s.modal
        };
        if !on_line
            || ![RUNS_NEW, READS_AND_NEW].contains(&runs)
            || self.page_property_true(st, "DelayedInsert")
            || self.empty_view_shows(st) != EmptyView::Line
            || !self.var_control_written_after(st, false, MoreCalls::VarWrites)
        {
            return Ok(false);
        }
        let mut table = self.page_rec(st).borrow().clone();
        table.filters = Vec::new().into();
        Ok(self.view_rows(&Rc::new(RefCell::new(table)), 1)?.is_empty())
    }

    /// The modal Worksheet with OnAfterGetRecord alone reads one load above its row at every refresh: on the last row of the
    /// view (corpus PR 3115, "LT ORZ Tests": `G_W60_prev`) and with one or two rows after it ("LT ORB Tests": `F2_25`,
    /// `F2_60`, the next and skip rows).
    pub(super) fn reads_one_load_above(&self, st: &St, line: &FilterLine, view: &ClientView) -> bool {
        const MOST_AFTER: usize = 2;
        line.opened && !line.back_from_line && view.rows.len() - view.at - 1 <= MOST_AFTER && self.reads_only_sheet(st)
    }

    fn reads_only_sheet(&self, st: &St) -> bool {
        self.is_modal_sheet(st) && ROW_TRIGGERS.map(|t| self.runs_row_trigger(st, t)) == READS_ROWS
    }

    /// What a filter reads around the row it leaves the page on, `view.at`. `None`: the shape has no cell, and the page
    /// answers as without these rules. A filter that `FilterLine::value_changes` covers then reads two loads above.
    ///
    /// The one owner of the read rule (corpus PR 3115, "LT ORB Tests"). It holds on the last row of the view, where the place
    /// of the row Rec holds in the view with the filters `before` decides: one load above when a full load of rows followed
    /// it (`F7_18` to `F7_63`), else two from the first row of that view and three from any other (`F1_25` to `F1_60`).
    pub(super) fn filter_fill(
        &mut self,
        st: &St,
        line: &FilterLine,
        before: &[FieldFilter],
        kept: bool,
        view: &ClientView,
    ) -> Result<Option<FilterFill>, Signal> {
        let two_loads = FilterFill {
            ends: self.loads_end_above(st, line, view),
            loads_all: false,
        };
        if !line.opened || line.back_from_line {
            return Ok(Some(two_loads));
        }
        let no_cell = line.value_changes.then_some(two_loads);
        if self.held_to_end_without_cell(st, view) {
            return Ok(None);
        }
        // Up to one load of rows above, every number of loads reads the same rows.
        if two_loads.ends.is_some() || view.at <= load_size() {
            return Ok(Some(two_loads));
        }
        let one_load = FilterFill {
            ends: Some(EndsAbove::FirstWithLastRow),
            loads_all: false,
        };
        if self.reads_one_load_above(st, line, view) {
            return Ok(Some(one_load));
        }
        if view.at + 1 != view.rows.len() || self.reads_only_sheet(st) {
            return Ok(no_cell);
        }
        let mut left = self.page_rec(st).borrow().clone();
        left.filters = before.to_vec().into();
        let left = Rc::new(RefCell::new(left));
        // Both counts hold the row itself.
        if self.rows_from(&left, 1, load_size() + 1)?.len() > load_size() {
            // A view that was filtered has these cells on the List with OnAfterGetRecord alone (`F7_18` to `F7_63`, the vprev
            // and vskip rows).
            let reads_only_list =
                !st.borrow().modal && ROW_TRIGGERS.map(|t| self.runs_row_trigger(st, t)) == READS_ROWS;
            let measured = !kept && (before.is_empty() || reads_only_list);
            return Ok(if measured { Some(one_load) } else { no_cell });
        }
        let on_first = self.rows_from(&left, -1, 2)?.len() == 1;
        Ok(match (on_first, kept, before.is_empty()) {
            (true, false, _) => Some(two_loads),
            (false, _, true) => Some(FilterFill {
                loads_all: true,
                ..two_loads
            }),
            _ => no_cell,
        })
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
                Self::same_but_unwritten_blobs(&rec.borrow().fields, &start.fields)
                    && crate::records::same_filters(&start.filters, &rec.borrow().filters)
            }
        };
        if !line.opened
            || !kept
            // The line exists only after the filter passed this check with its own `row_rule`.
            || !self.editable_has_cell(st, true)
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
