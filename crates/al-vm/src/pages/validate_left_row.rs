//! `CurrPage.Update` in a control's OnValidate on a list whose filter, set in that OnValidate, leaves the row the page stands on
//! (al-runner issue 6924): the cell that says which row the page settles on, and what it reads. The row is the next row of the
//! new view, else the one before it (`Session::settled_row`, the one owner of that choice).
//!
//! The cell: a List with only OnAfterGetCurrRecord and DelayedInsert, over a table, opened with OpenEdit or OpenView; the OnValidate
//! of a control bound to a page variable calls `CurrPage.SaveRecord()` then `CurrPage.Update(false)` and sets one single-value
//! filter in filter group 0 or 2, before or after the Update. The page settles after the trigger on a row, with one
//! OnAfterGetCurrRecord (corpus testpage/RzUpdateFromValidate.al, RZG_Edit_G0Before_B_G1_DropsRow `A:start B;A:updated B;A:done B;C:C`,
//! RZG_Edit_G0Before_F_G1_DropsRow the last row settles on the one before it `C:E`, RZG_Edit_G2After_A_G2_DropsRow the first row
//! `C:B`, RZG_View_G0Before_B_G1_DropsRow under OpenView), or on none when the filter leaves no row (`refresh_left_row_empty`).
//! Which of the eight Edit and View cells with the filter before or after the Update, in group 0 or 2, are pinned is
//! `left_row_cell`'s table. The rest of the eight, the row settled on being the first of the view, the empty view in the other
//! cells and the page shapes of the sales-prices probe (OnInit, OnOpenPage, Editable, Visible, DelayedInsert false, one page
//! extension, subscribers to OnOpenPage and OnAfterGetCurrRecord) run through assumption `list-left-row-settle-widened`
//! (`LeftRow::assumed`): the settle rule is the same there. Every other set of filters on stored fields in filter groups 0 and
//! 2, earlier SetValue calls of controls bound to page variables, earlier Last and Next calls and the other control properties
//! run through assumption `list-left-row-settle-any-view` (`LeftRow::any_view`, the SQ cells of corpus pull request 2568); in
//! those cells a row that stays in the changed view has its rows read again too (`kept_row_window`).
//!
//! One gate, `left_row_cell`: a new measured shape is a new fact of `LeftRow` set there, never a second predicate.
//!
//! A page with OnAfterGetRecord does not come here: `refresh_after_validate_filter` (actions.rs) owns its refresh, and
//! `reads_view_after_validate_filter` below says on which pages (both row triggers: pinned; OnAfterGetRecord only: assumption
//! `list-validate-filter-get-record-only`, the WR cells of corpus pull request 2571).
//!
//! Entry points: `left_row_cell` (the predicate), `settles_left_row` (the gate of `run_refresh`), `refresh_left_row_empty` (a
//! filter that leaves no row), `kept_row_window` (the row stays) and `window_at_settled_row` (the rows the client holds after
//! each).

use super::pinned_shape::PLAIN_PROPERTIES;
use super::refresh_new_line::EarlierCalls;
use super::*;
use crate::pages::state::{CurrPageSave, LookupKind, OpenEditable, ValidateStart};
use al_builtins::filter::{FieldFilter, FilterExpr};
use al_builtins::record_op::RecordOp;

/// The cell a page is in, and whether the cell pins the view left without rows.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(super) struct LeftRow {
    /// The cells that measure the two ends of the view: the filter leaves no row (RZG_Edit_G2After_B_G9_EmptyView,
    /// RZG_View_G0Before_B_G9_EmptyView, RZG_View_G2After_B_G9_EmptyView) and the row settled on is the first of the view
    /// (RZG_Edit_G2After_A_G2_DropsRow, RZG_View_G0Before_A_G2_DropsRow, RZG_View_G2After_A_G2_DropsRow). The same three cells.
    ends_pinned: bool,
    /// A fact of the cell is outside what the corpus pins and inside what assumption `list-left-row-settle-widened` measured.
    assumed: bool,
    /// A fact of the cell is outside both and inside what assumption `list-left-row-settle-any-view` measured (`any_view_cell`).
    any_view: bool,
    /// The test wrote controls bound to page variables, or called Last or Next, before the running SetValue
    /// (`EarlierCalls::LeftRowAfterVarWrites`); always an `any_view` cell.
    after_var_writes: bool,
}

impl LeftRow {
    /// Marks the run with the assumptions the cell runs through; `end`: the row settled on is the first of the view, or the view
    /// is empty (pinned only in the `ends_pinned` cells; an `any_view` cell has its own measure of the two ends).
    fn assume(self, end: bool) {
        use al_builtins::assumptions::{Assumption, assume};
        if self.any_view {
            assume(Assumption::ListLeftRowSettleAnyView);
        }
        if self.assumed || (end && !self.ends_pinned && !self.any_view) {
            assume(Assumption::ListLeftRowSettleWidened);
        }
    }
}

/// What `settles_left_row` found: the page declares no row trigger (main's refresh), or it is in a left-row cell.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(super) enum LeftSettle {
    NoRowTriggers,
    /// `first`: the row settled on is the first of the view, so the client holds that one row (`window_at_settled_row`).
    Cell {
        first: bool,
    },
}

impl Session {
    /// The cell page `st` is in after the OnValidate that started at `start`, every fact by equality with its pin or with the
    /// probe's measure (module comment); `None` for every other page, so that main's refresh stays:
    /// - the page: PageType List (every other page type keeps main's refusal), OnAfterGetCurrRecord (own or from the extension) and none of OnAfterGetRecord, OnNewRecord,
    ///   OnFindRecord and OnNextRecord; no part; at most one page extension (`extension_in_cell`) and subscribers of the page's
    ///   app to OnOpenPage and OnAfterGetCurrRecord only (`subscribers_in_cell`); the properties of `left_row_page_props` and the run-time state of
    ///   `left_row_page_run_time_state`;
    /// - how it opened: over a stored table, by the test, with OpenEdit or OpenView;
    /// - Rec's view: the primary key ascending, no mark, not marked-only, filter group 0 (what every RZG cell reads);
    /// - the OnValidate: only a control bound to a page variable written by the test (`var_control_written_after`), calls
    ///   `[SaveRecord, Update(false)]`, no record call that moved Rec, no field of Rec assigned, nothing of the page's table
    ///   written;
    /// - the filters: none before, after it one single-value filter on a field outside the primary key, set before the Update
    ///   or after it, in group 0 or 2. The corpus pins under OpenEdit all four of them (RZG_Edit_{G0,G2}{Before,After}_*), under
    ///   OpenView group 0 before it and group 2 after it (RZG_View_G0Before_*, RZG_View_G2After_*); the other two are the
    ///   probe's (`assumed`).
    ///
    /// Not here: the row settled on being the first of the view and the empty view, which only `ends_pinned` cells pin
    /// (`settles_left_row`, `refresh_left_row_empty`; the others are `assumed`).
    pub(super) fn left_row_cell(
        &mut self,
        st: &St,
        start: &ValidateStart,
        without_curr: bool,
    ) -> Result<Option<LeftRow>, Signal> {
        let Some(onvalidate) = &start.ran else {
            return Ok(None);
        };
        let object = st.borrow().object as usize;
        if self.engine().object_facts[object].page_type != Some(al_ir::PageType::List) {
            return Ok(None);
        }
        let [curr, get, new, find, next] = [
            "onaftergetcurrrecord",
            "onaftergetrecord",
            "onnewrecord",
            "onfindrecord",
            "onnextrecord",
        ]
        .map(|t| self.declares_or_ext_declares(st, t));
        // One page extension at most, of the page's app or of another (X1 and X2: SpCrossAppTests.al:28, :141), with no property of
        // its own and no OnBeforeValidate or OnAfterValidate on a control (E6 is measured on a Code control only, which SetValue
        // refuses); subscribers of the page's app to OnOpenPage and OnAfterGetCurrRecord only (S1; none of another app is measured).
        let subscribed = self.engine().events.any_subscriber_of(object);
        if !self.extension_in_cell(st) || !self.subscribers_in_cell(object) {
            return Ok(None);
        }
        let extensions = page_of(&self.engine(), st).extensions.len();
        let rec = self.page_rec(st);
        let (open_edit, open_view) = {
            let s = st.borrow();
            let no_parts = s.parts.is_empty() && s.hidden_parts.is_empty();
            let opened = no_parts && !rec.borrow().temporary;
            (opened && s.test_open_edit(), opened && s.test_open_view())
        };
        if !open_edit && !open_view {
            return Ok(None);
        }
        let (Some((props_assumed, other_control_props)), Some(state_assumed)) = (
            self.left_row_page_props(st),
            self.left_row_page_run_time_state(st, open_edit),
        ) else {
            return Ok(None);
        };
        let page_assumed = extensions == 1 || subscribed || props_assumed || state_assumed;
        // The test's calls before the running SetValue: value reads and GoToKey, or also SetValue calls of controls bound to page
        // variables (the Sales Type and Item No. steps of every SQ cell but `Nofilt`: `any_view`).
        let reads_before = self.var_control_written_after(st, false, EarlierCalls::LeftRow);
        let calls_measured =
            reads_before || self.var_control_written_after(st, false, EarlierCalls::LeftRowAfterVarWrites);
        if !([curr, get, new, find, next] == [true, false, false, false, false]
            && matches!(
                onvalidate.saves.as_slice(),
                [CurrPageSave::SaveRecord, CurrPageSave::Update(false)]
            )
            && !without_curr
            && onvalidate.positioned.is_none()
            && Self::same_values(&start.fields, &rec.borrow().fields)
            && calls_measured)
        {
            return Ok(None);
        }
        let table = self.table(&rec)?;
        // Nothing of the page's table written since the OnValidate began (a write to another table, the log of the corpus pages, does
        // not move the view); a Commit or rollback since then emptied the log: not measured.
        let page_table = table.object;
        if !self
            .tx
            .writes_since(onvalidate.record_writes)
            .is_some_and(|w| w.iter().all(|w| w.table != page_table))
        {
            return Ok(None);
        }
        // The view the cells read: primary key ascending, no marks, filter group 0 (SetGroupFilter puts it back).
        {
            let r = rec.borrow();
            if !(r.marks.is_empty()
                && !r.marked_only
                && r.key == 0
                && r.adhoc.is_none()
                && r.ascending
                && r.field_descending == 0
                && r.filter_group == 0)
            {
                return Ok(None);
            }
        }
        let filtered_update = onvalidate.update_on_filtered_view == Some(true);
        let Some(cell) = self.left_row_filters(st, start, &rec, subscribed, open_edit, filtered_update)? else {
            return Ok(None);
        };
        Ok(Some(LeftRow {
            assumed: cell.assumed || page_assumed,
            any_view: cell.any_view || other_control_props || !reads_before,
            after_var_writes: !reads_before,
            ..cell
        }))
    }

    /// The part of `left_row_cell` that reads the filters of `rec`, the page's record, when the OnValidate began (`start`) and
    /// now. `None` for filters no cell measures.
    /// - The corpus cells and those of assumption `list-left-row-settle-widened`: none before, or the one range filter on the
    ///   primary key that holds every row; after it one more filter, of a single value, on a field outside the primary key, in
    ///   filter group 0 or 2. `filtered_update`: the OnValidate set it before its Update.
    /// - `any_view`: every other set of filters on stored fields in filter groups 0 and 2, before and after. The SQ cells
    ///   (corpus pull request 2568, SqTestsA.al) measure six kinds, with the same result as for the single-value filter: range
    ///   and SetFilter filters in group 0 on two primary-key fields before the OnValidate (Sales Type, Item No.), then in group
    ///   2 an upper range on a primary-key field (`KStart`), `''|W..` on a field outside it (`KEnd`), both (`OnlyValid`), both
    ///   set before the Update (`KBefore`), both in group 0 (`KGroup0`), a single value (`KPrice`), and each of them taken away
    ///   again (`Off`). The settle reads the rows of the view only (`Session::settled_row`), not how a filter is written.
    fn left_row_filters(
        &mut self,
        st: &St,
        start: &ValidateStart,
        rec: &Rec,
        subscribed: bool,
        open_edit: bool,
        filtered_update: bool,
    ) -> Result<Option<LeftRow>, Signal> {
        let table = self.table(rec)?;
        // The filters when the OnValidate began: none (the corpus cells), or the one range filter on the primary key that OnOpenPage
        // of the page or its extension sets and that holds every row of the table (SetFilter("No.", 'A..F') over rows A to F:
        // SpPropertyTests1.al:254 P04, :311 P05, SpExtensionTests.al:478 E5), which leaves the view as it was. The key is one Code
        // field (the cells' "No."), the filter is still the one OnOpenPage left (`open_page_filters`: not OnInit, not a row trigger)
        // and no subscriber exists (S1 has none that sets a filter).
        let start_assumed = match start.filters.as_slice() {
            [] => Some(false),
            [k] if k.group == 0
                && !subscribed
                && table.keys[0] == [k.field]
                && matches!(table.fields[k.field].ty, RtType::Code(_))
                && table.fields[k.field].code_storage == al_data::CodeStorage::Text
                && matches!(&k.expr, FilterExpr::Range(Some(_), Some(_)))
                && st
                    .borrow()
                    .open_page_filters
                    .as_ref()
                    .is_some_and(|f| crate::records::same_filters(f, &start.filters))
                && self.filter_admits_every_row(rec, k)? =>
            {
                Some(true)
            }
            _ => None,
        };
        let r = rec.borrow();
        // The filter the OnValidate set is the one after the filters it began with.
        let set = r.filters.split_last().filter(|(f, before)| {
            before.len() == start.filters.len()
                && before
                    .iter()
                    .zip(&start.filters)
                    .all(|(a, b)| a.field == b.field && a.group == b.group)
                && matches!(f.group, 0 | 2)
                && !table.keys[0].contains(&f.field)
                && match &f.expr {
                    FilterExpr::Eq(_) => true,
                    FilterExpr::Range(Some(a), Some(b)) => {
                        Self::same_values(std::slice::from_ref(a), std::slice::from_ref(b))
                    }
                    _ => false,
                }
        });
        if let (Some(start_assumed), Some((f, _))) = (start_assumed, set) {
            // The filter group and whether the filter is set before the Update: the corpus pins these cells; the others are
            // measured by the probe of `list-left-row-settle-widened`.
            let pinned: &[(i32, bool)] = if open_edit {
                &[(0, true), (0, false), (2, true), (2, false)]
            } else {
                &[(0, true), (2, false)]
            };
            let combo = (f.group, filtered_update);
            // The two ends of the view: under OpenView in both of its cells, under OpenEdit only in the cell with the filter set
            // after the Update in filter group 2.
            return Ok(Some(LeftRow {
                ends_pinned: !open_edit || combo == (2, false),
                assumed: start_assumed || !pinned.contains(&combo),
                any_view: false,
                after_var_writes: false,
            }));
        }
        let measured = |filters: &[FieldFilter]| {
            filters
                .iter()
                .all(|f| matches!(f.group, 0 | 2) && table.fields[f.field].stored)
        };
        Ok((measured(&start.filters) && measured(&r.filters)).then_some(LeftRow {
            ends_pinned: false,
            assumed: false,
            any_view: true,
            after_var_writes: false,
        }))
    }

    /// Whether the refresh of `refresh_after_validate_filter` reads the view of page `st` as after an action: the page declares
    /// OnAfterGetRecord and OnAfterGetCurrRecord (its pins, corpus testpage/RzUpdateFromValidate.al RZ_PlainWs_* and
    /// RZ_PlainList_*), or it is in the cell of assumption `list-validate-filter-get-record-only`: the same reads and the same
    /// row without OnAfterGetCurrRecord (the WR cells of corpus pull request 2571, WrTests.al, variants W, X, L and LX against
    /// variant C, which declares both). Every fact of that cell by equality with the probe:
    /// - the page: OnAfterGetRecord and none of OnAfterGetCurrRecord, OnNewRecord, OnFindRecord and OnNextRecord (own or from
    ///   an extension), no part, no subscriber; run modally over a temporary record;
    /// - the OnValidate: its only CurrPage call is `Update(false)`;
    /// - Rec's view: the primary key ascending, no mark, filter group 0, every filter before and after in filter group 0 on a
    ///   stored field, and no more rows in the table than one load of the client.
    ///
    /// The page type (Worksheet or List), a page extension with its own header field, LookupMode and the kind of the filter
    /// give the same result in every cell and are not read. Every other page keeps main's refresh.
    pub(super) fn reads_view_after_validate_filter(&mut self, st: &St, start: &ValidateStart) -> Result<bool, Signal> {
        let [get, curr, new, find, next] = [
            "onaftergetrecord",
            "onaftergetcurrrecord",
            "onnewrecord",
            "onfindrecord",
            "onnextrecord",
        ]
        .map(|t| self.declares_or_ext_declares(st, t));
        if self.declares(st, "onaftergetrecord") && self.declares(st, "onaftergetcurrrecord") {
            return Ok(true);
        }
        let Some(onvalidate) = &start.ran else {
            return Ok(false);
        };
        let rec = self.page_rec(st);
        let object = st.borrow().object as usize;
        let page = {
            let s = st.borrow();
            s.modal && s.host.is_none() && s.parts.is_empty() && s.hidden_parts.is_empty() && rec.borrow().temporary
        };
        let table = self.table(&rec)?;
        let view = {
            let r = rec.borrow();
            let measured =
                |filters: &[FieldFilter]| filters.iter().all(|f| f.group == 0 && table.fields[f.field].stored);
            r.marks.is_empty()
                && !r.marked_only
                && r.key == 0
                && r.adhoc.is_none()
                && r.ascending
                && r.field_descending == 0
                && r.filter_group == 0
                && measured(&start.filters)
                && measured(&r.filters)
        };
        if !([get, curr, new, find, next] == [true, false, false, false, false]
            && page
            && view
            && !self.engine().events.any_subscriber_of(object)
            && matches!(onvalidate.saves.as_slice(), [CurrPageSave::Update(false)]))
        {
            return Ok(false);
        }
        let all = Rc::new(RefCell::new(rec.borrow().clone()));
        all.borrow_mut().filters.clear();
        self.ret_used = true;
        let Value::Integer(rows) = self.record_op(RecordOp::Count, &all, &mut [])? else {
            return Ok(false);
        };
        if usize::try_from(i64::from(rows)).map_or(true, crate::pages::state::row_block::exceeds_a_load) {
            return Ok(false);
        }
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::ListValidateFilterGetRecordOnly);
        Ok(true)
    }

    /// Whether the page's extensions are the ones the cells measure: none, or one (of the page's app, E1 to E6, or of another
    /// app, X1 and X2) that sets no property of its own (no cell has one) and gives no control an OnBeforeValidate or
    /// OnAfterValidate (SetValue refuses it on a Code control; on an Enum control of a List it would reach this cell unmeasured).
    fn extension_in_cell(&self, st: &St) -> bool {
        let engine = self.engine();
        let page = page_of(&engine, st);
        page.extensions
            .iter()
            .all(|e| engine.program.objects[*e].properties.is_empty())
            && page.extensions.len() <= 1
            && page.controls.iter().all(|c| {
                c.ext_triggers
                    .iter()
                    .all(|(n, _, _)| n != "onbeforevalidate" && n != "onaftervalidate")
            })
    }

    /// Whether every subscriber of page `object` is a static one of the page's own app that listens to OnOpenPage or
    /// OnAfterGetCurrRecord (S1: SpSubscriberTests.al:26; a subscriber of another app and a manual one have no cell).
    fn subscribers_in_cell(&self, object: usize) -> bool {
        let engine = self.engine();
        let app = engine.program.objects[object].app;
        engine
            .events
            .only_subscribed_to(object, &["onopenpageevent", "onaftergetcurrrecordevent"], |s| {
                !s.manual && engine.program.objects[s.object].app == app
            })
    }

    /// The filters of the page's record before OnOpenPage runs, when there are none (a page with a source table).
    pub(super) fn no_filters_before_open(&self, st: &St) -> bool {
        self.has_source(st) && self.page_rec(st).borrow().filters.is_empty()
    }

    /// After OnOpenPage: the filters it left, kept only when none stood before it (`no_filters_before_open`), so that the key
    /// filter of `left_row_cell` is known to come from OnOpenPage and not from OnInit.
    pub(super) fn note_open_page_filters(&self, st: &St, none_before: bool) {
        let filters = none_before.then(|| self.page_rec(st).borrow().filters.to_vec());
        st.borrow_mut().open_page_filters = filters;
    }

    /// Whether `filter` alone leaves every row of the table in the view of `rec` (counted from the table).
    fn filter_admits_every_row(&mut self, rec: &Rec, filter: &FieldFilter) -> Result<bool, Signal> {
        let [all, filtered] = [false, true].map(|with| {
            let probe = Rc::new(RefCell::new(rec.borrow().clone()));
            {
                let mut p = probe.borrow_mut();
                p.filters.clear();
                p.marks.clear();
                p.marked_only = false;
                if with {
                    p.filters.push(filter.clone());
                }
            }
            probe
        });
        let mut counts = [0i64; 2];
        for (n, probe) in counts.iter_mut().zip([&all, &filtered]) {
            self.ret_used = true;
            let Value::Integer(c) = self.record_op(RecordOp::Count, probe, &mut [])? else {
                return Ok(false);
            };
            *n = c.into();
        }
        Ok(counts[0] == counts[1])
    }

    /// `None` when the page declares a property the cells do not measure; else whether it declares one outside page 88915
    /// (PageType, SourceTable, ApplicationArea, UsageCategory, DelayedInsert true, the properties of `PLAIN_PROPERTIES`) and
    /// outside the controls that only show text (`assumed`). Measured by the probe next to those: DelayedInsert false or absent,
    /// DataCaptionExpression, and on controls Editable, Visible and ShowCaption (SpPropertyTests1.al:425 to SpPropertyTests2.al:140,
    /// :254 and :311), and SaveValues = true. Not measured: SaveValues = false, Editable, InsertAllowed, ModifyAllowed,
    /// SourceTableView and every other property (the new line and blank-row reads depend on them). The value of PageType is read
    /// in `left_row_cell`.
    fn left_row_page_props(&self, st: &St) -> Option<(bool, bool)> {
        const SHOWS_TEXT: [&str; 4] = ["applicationarea", "tooltip", "caption", "usagecategory"];
        const MEASURED_CONTROL: [&str; 3] = ["editable", "visible", "showcaption"];
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let mut assumed = !self.page_property_true(st, "DelayedInsert");
        let mut other_control_props = false;
        let page_props = &engine.program.objects[object].properties;
        for (k, _) in page_props {
            let k = k.to_ascii_lowercase();
            if PLAIN_PROPERTIES.contains(&k.as_str()) || k == "delayedinsert" {
                continue;
            }
            // SaveValues = true (SpPropertyTests2.al:197, SpFullTests.al:26): the moves are the plain page's; the header values a
            // fresh open shows are the runner's store of `save_values` (its own pins; the probe's `reopen` reading is not claimed).
            let measured =
                k == "datacaptionexpression" || (k == "savevalues" && self.page_property_true(st, "SaveValues"));
            if !measured {
                return None;
            }
            assumed = true;
        }
        for c in &page_of(&engine, st).controls {
            for (k, _) in &c.props {
                let k = k.to_ascii_lowercase();
                if SHOWS_TEXT.contains(&k.as_str()) {
                    continue;
                }
                if MEASURED_CONTROL.contains(&k.as_str()) {
                    assumed = true;
                } else {
                    other_control_props = true;
                }
            }
        }
        Some((assumed, other_control_props))
    }

    /// `None` when page `st` has a run-time state the cells do not measure: `CurrPage.Editable(false)` in OnOpenPage under
    /// OpenEdit (the page then behaves as under OpenView, no blank row: SpPropertyTests2.al:368), lookup mode under OpenEdit
    /// (the runner shows no new line there, the probe's rows end with it: SpPropertyTests3.al:425, SpPropertyTests4.al:26),
    /// `CurrPage.SetTableView` (SpPropertyTests4.al:140, :197). Else whether it differs from page 88915: OnInit or OnOpenPage declared (by the page or
    /// an extension), a `CurrPage.Editable(..)` call since the page opened (`editable_off`, `open_editable`,
    /// `editable_set_after_open`, `editable_set_later`, `editable_preset`: SpPropertyTests2.al:425, SpPropertyTests3.al:26 to
    /// :368) or lookup mode on (`CurrPage.LookupMode`: SpPropertyTests3.al:425, SpPropertyTests4.al:26). What else page code can
    /// set is read where the cell reads it: Rec's key, order, marks and filters (`left_row_cell`), the caption (display text), a
    /// control's Visible, Enabled or Editable (only through a declared expression, `left_row_page_props`).
    fn left_row_page_run_time_state(&self, st: &St, open_edit: bool) -> Option<bool> {
        let s = st.borrow();
        if s.set_table_view_called
            || (open_edit && (s.editable_off_in_open || s.lookup || s.lookup_kind != LookupKind::None))
        {
            return None;
        }
        let opens_with_code = ["oninit", "onopenpage"]
            .iter()
            .any(|t| self.declares_or_ext_declares(st, t));
        let untouched = !s.editable_off
            && !s.editable_off_in_open
            && s.open_editable == OpenEditable::Unset
            && !s.editable_set_after_open
            && s.editable_set_later.is_none()
            && s.editable_preset.is_none()
            && !s.lookup
            && s.lookup_kind == LookupKind::None;
        Some(opens_with_code || !untouched)
    }

    /// Whether a list whose filters left the row it stands on settles on a neighbor row at the refresh of `CurrPage.Update`
    /// (the gate of `run_refresh`): a page that declares none of OnFindRecord, OnNextRecord, OnAfterGetRecord and
    /// OnAfterGetCurrRecord (corpus:"LT RZ Update From Validate", the file header: the same row on the Worksheet and the List without
    /// the row triggers), or the cell of this module, and for the cell the row settled on is the first of the view only in the cells
    /// that pin it (`LeftRow::ends_pinned`), else through the assumption. Any other page keeps the refusal.
    pub(super) fn settles_left_row(
        &mut self,
        st: &St,
        start: Option<&ValidateStart>,
        without_curr: bool,
        rec: &Rec,
        settled: &[Value],
    ) -> Result<Option<LeftSettle>, Signal> {
        let triggers = [
            "onfindrecord",
            "onnextrecord",
            "onaftergetrecord",
            "onaftergetcurrrecord",
        ]
        .iter()
        .any(|t| self.declares(st, t));
        if !triggers {
            return Ok(Some(LeftSettle::NoRowTriggers));
        }
        let Some(start) = start else {
            return Ok(None);
        };
        let Some(cell) = self.left_row_cell(st, start, without_curr)? else {
            return Ok(None);
        };
        let at_settled = Rc::new(RefCell::new(rec.borrow().clone()));
        at_settled.borrow_mut().fields = settled.to_vec().into();
        let first = !self.has_row_before(&at_settled)?;
        cell.assume(first);
        Ok(Some(LeftSettle::Cell { first }))
    }

    /// A list in an `after_var_writes` cell whose filters, changed in the OnValidate, still hold the row it stands on: the
    /// client reads its rows again from that row, as when the list settles on a neighbor row (`window_at_settled_row`).
    /// `Some(first)` then, `first`: no row comes before it in the view. Measured by the SQ cells of scenarios `Kept` and `Off`
    /// (corpus pull request 2568, SqTestsA.al: `first=Yes:R2:` on the first row of the view, else `first=Yes:R1:C:R1`). `None`
    /// for every other page, for filters the OnValidate left as they were, and for a test that only read values and called
    /// GoToKey before (the `KStart` `Nofilt` cells, which main serves unflagged with the rows the client held: the same result
    /// there, since the row is the first of the view): those keep the client's rows.
    pub(super) fn kept_row_window(
        &mut self,
        st: &St,
        start: Option<&ValidateStart>,
        without_curr: bool,
        rec: &Rec,
    ) -> Result<Option<bool>, Signal> {
        let Some(start) = start else {
            return Ok(None);
        };
        if crate::records::same_filters(&start.filters, &rec.borrow().filters) {
            return Ok(None);
        }
        let Some(cell) = self
            .left_row_cell(st, start, without_curr)?
            .filter(|c| c.after_var_writes)
        else {
            return Ok(None);
        };
        cell.assume(false);
        Ok(Some(!self.has_row_before(rec)?))
    }

    /// A list in the cell whose filter leaves no row at all: it shows no row and lists no new line; under OpenEdit it reads
    /// OnAfterGetCurrRecord twice on the blank row, under OpenView never (corpus:"LT RZ Update From Validate"
    /// RZG_Edit_G2After_B_G9_EmptyView `A:done B;C:;C:`, RZG_View_G2After_B_G9_EmptyView and RZG_View_G0Before_B_G9_EmptyView
    /// `A:done B`; then `current` blank, `first` `No||`, `rows` empty). `false` when the page is not in a cell.
    pub(super) fn refresh_left_row_empty(
        &mut self,
        st: &St,
        start: Option<&ValidateStart>,
        without_curr: bool,
        rec: &Rec,
    ) -> Result<bool, Signal> {
        let Some(start) = start else {
            return Ok(false);
        };
        let Some(cell) = self.left_row_cell(st, start, without_curr)? else {
            return Ok(false);
        };
        cell.assume(true);
        self.show_no_row(st, rec);
        if st.borrow().test_open_edit() {
            let r = (|| {
                for _ in 0..2 {
                    self.page_trigger(st, "onaftergetcurrrecord", vec![])?;
                    self.page_event(st, "onaftergetcurrrecordevent", None, None)?;
                }
                Ok(())
            })();
            self.torn_down_on_error(st, r)?;
        }
        st.borrow_mut().refresh.cancel();
        Ok(true)
    }

    /// The rows the client holds after the refresh settled the list on a neighbor row: that row alone when nothing comes before
    /// it in the view (a `First` on it then reads nothing, `plain_list_first_on_first_row`; corpus:"LT RZ Update From Validate"
    /// RZG_Edit_G2After_A_G2_DropsRow `first` `Yes|B|`), else no row (a `First` reads the first row, RZG_Edit_G0Before_B_G1_DropsRow
    /// `Yes|A|C:A`).
    pub(super) fn window_at_settled_row(&mut self, st: &St, rec: &Rec, first: bool) -> Result<(), Signal> {
        let row = if first {
            let fields = rec.borrow().fields.to_vec();
            Some(crate::pages::WindowRow {
                key: self.row_key(rec)?,
                stored: fields.clone(),
                shown: fields,
            })
        } else {
            None
        };
        let mut s = st.borrow_mut();
        s.window.from_start = row.is_some();
        s.window.set_rows(row.into_iter().collect());
        Ok(())
    }
}
