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
//! 2, every call of the test before the SetValue but value reads and GoToKey (`calls_before_var_write`) and the other properties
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

use super::pinned_shape::{PLAIN_PROPERTIES, TestCall, tree_calls_all_kept};
use super::tree_gap::TreeGap;
use super::*;
use crate::pages::state::{CurrPageSave, LookupKind, OpenEditable, ValidateStart};
use al_builtins::filter::{FieldFilter, FilterExpr};
use al_builtins::page_op::PageMethod;
use al_builtins::record_op::RecordOp;

/// Properties of a page or a control that hold a text for the user, or that only the compiler reads: none decides which rows or
/// lines the list has, so none is a fact of the cell. The probe's cells with some of them give the result of the page without
/// them (C12_About and C13_SearchTerms; the pages Sales Prices and Sales Line Discounts declare ObsoleteState, ObsoleteReason and
/// ObsoleteTag). `PLAIN_PROPERTIES` and `SHOWS_TEXT` hold the ones the pinned pages declare, which add no assumption.
const TEXT_OR_COMPILER_ONLY: [&str; 16] = [
    "abouttitle",
    "abouttitleml",
    "abouttext",
    "abouttextml",
    "additionalsearchterms",
    "additionalsearchtermsml",
    "captionml",
    "tooltipml",
    "instructionaltext",
    "instructionaltextml",
    "description",
    "contextsensitivehelppage",
    "extensible",
    "obsoletestate",
    "obsoletereason",
    "obsoletetag",
];

/// Which assumption measured a page property (`LeftRow::assumed` or `LeftRow::any_view`).
enum Measure {
    Widened,
    AnyView,
}

/// The page property `name` (lower case) with `value`, when the cells measure it: the result is that of the page without it,
/// but for the triggers InsertAllowed and Editable take away (`refresh_left_row_empty`) and for Last() under OpenEdit with
/// MultipleNewLines (`left_row_cell`).
fn measured_page_property(name: &str, value: &str) -> Option<Measure> {
    let is = |wanted: &str| value.eq_ignore_ascii_case(wanted);
    match name {
        // SaveValues = true (SpPropertyTests2.al:197, SpFullTests.al:26): the moves are the plain page's; the header values a
        // fresh open shows are the runner's store of `save_values` (its own pins; the probe's `reopen` reading is not claimed).
        "datacaptionexpression" => Some(Measure::Widened),
        "savevalues" if is("true") => Some(Measure::Widened),
        "savevalues" if is("false") => Some(Measure::AnyView),
        "odatakeyfields" => Some(Measure::AnyView),
        _ if TEXT_OR_COMPILER_ONLY.contains(&name) => Some(Measure::AnyView),
        "showfilter" if is("true") || is("false") => Some(Measure::AnyView),
        "linksallowed" | "modifyallowed" | "deleteallowed" | "insertallowed" | "editable" if is("false") => {
            Some(Measure::AnyView)
        }
        "refreshonactivate" | "populateallfields" | "multiplenewlines" if is("true") => Some(Measure::AnyView),
        // Its sort order and filters are read off Rec (`left_row_cell`, `left_row_filters`).
        "sourcetableview" => Some(Measure::AnyView),
        _ => None,
    }
}

/// The cell a page is in, and whether the cell pins the view left without rows.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(super) struct LeftRow {
    /// The cells that measure the two ends of the view: the filter leaves no row (RZG_Edit_G2After_B_G9_EmptyView,
    /// RZG_View_G0Before_B_G9_EmptyView, RZG_View_G2After_B_G9_EmptyView) and the row settled on is the first of the view
    /// (RZG_Edit_G2After_A_G2_DropsRow, RZG_View_G0Before_A_G2_DropsRow, RZG_View_G2After_A_G2_DropsRow). The same three cells.
    ends_pinned: bool,
    /// A fact of the cell is outside what the corpus pins and inside what assumption `list-left-row-settle-widened` measured.
    assumed: bool,
    /// A fact of the cell is outside both and inside what assumption `list-left-row-settle-any-view` measured (`left_row_filters`).
    any_view: bool,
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

/// What a list shows after `refresh_left_row_empty`, by assumption `list-left-row-settle-any-view`.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub enum EmptiedList {
    /// Not that state, or opened with OpenView: every control of Rec reads blank (RP_DateEmpty_View, RD_DateEmpty_View).
    #[default]
    Off,
    /// Opened with OpenEdit: a Decimal control reads `0.00` (RP_DateEmpty_Edit, RD_DateEmpty_Edit).
    BlankLine,
    /// Opened with OpenEdit, InsertAllowed or Editable false: what a Decimal control reads is not measured.
    NoBlankLine,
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
    /// - the OnValidate: the test writes a control bound to a page variable (`calls_before_var_write`), calls
    ///   `[SaveRecord, Update(false)]`, no record call that moved Rec, no field of Rec assigned, nothing of the page's table
    ///   written;
    /// - the filters: none before, after it one single-value filter on a field outside the primary key, set before the Update
    ///   or after it, in group 0 or 2. The corpus pins under OpenEdit all four of them (RZG_Edit_{G0,G2}{Before,After}_*), under
    ///   OpenView group 0 before it and group 2 after it (RZG_View_G0Before_*, RZG_View_G2After_*); the other two are the
    ///   probe's (`assumed`). Other filters and earlier calls are served under `list-left-row-settle-any-view`
    ///   (`left_row_filters`, `calls_before_var_write`).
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
        let table = self.table(&rec)?;
        // With MultipleNewLines, BC's Last() under OpenEdit reads the empty lines below the rows too (C15_MultiNew_Edit_Last);
        // the runner's does not, so that order of calls keeps the refusal.
        if open_edit && self.page_property_true(st, "MultipleNewLines") && self.called_last_before(st) {
            return Ok(None);
        }
        let (Some((props_assumed, props_any_view)), Some(state_assumed)) = (
            self.left_row_page_props(st),
            self.left_row_page_run_time_state(st, open_edit),
        ) else {
            return Ok(None);
        };
        let page_assumed = extensions == 1 || subscribed || props_assumed || state_assumed;
        let Some(calls_pinned) = self.calls_before_var_write(st) else {
            return Ok(None);
        };
        if !([curr, get, new, find, next] == [true, false, false, false, false]
            && matches!(
                onvalidate.saves.as_slice(),
                [CurrPageSave::SaveRecord, CurrPageSave::Update(false)]
            )
            && !without_curr
            && onvalidate.positioned.is_none()
            && Self::same_values(&start.fields, &rec.borrow().fields))
        {
            return Ok(None);
        }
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
        let any_view = cell.any_view || props_any_view || !calls_pinned;
        // The `any_view` cells filter stored fields only. A single value on another field can still come from the pinned
        // branch of `left_row_filters`, which does not read it.
        if any_view && rec.borrow().filters.iter().any(|f| !table.fields[f.field].stored) {
            return Ok(None);
        }
        Ok(Some(LeftRow {
            assumed: cell.assumed || page_assumed,
            any_view,
            ..cell
        }))
    }

    /// The part of `left_row_cell` that reads the test's calls: the running one is the SetValue of a control bound to a page
    /// variable. The calls before it are no fact of the cell, whatever they were and answered: BC reads the rows again from the
    /// row the page stands on after none, Last, Next, Previous, First, GoToKey, header writes and a filter of the test, with and
    /// without one or two log clearings between them (corpus pull request 2568, SqoTests.al:544 "LT SQO Order Tests": L, N, P, F,
    /// G and X for a log clearing; SqoTests.al:1738 and :2512 the test filter; SqoTests.al:2726 the header writes; SQ_A_GX_*, SQ_A_XGX_* and
    /// SQ_A_XGWX_* vary the clearings). Only a failed call and another write to the
    /// store between two calls (`TreeGap`) are not measured: `None`. Else whether the calls are those of the pinned RZG cells,
    /// value reads and GoToKey.
    fn calls_before_var_write(&self, st: &St) -> Option<bool> {
        let engine = self.engine();
        let s = st.borrow();
        let known = !s.tree_calls_unknown || (s.tree_gap == TreeGap::DeletedOtherTable && tree_calls_all_kept(&s));
        let (running, earlier) = s.tree_calls.split_last()?;
        let var_write = matches!(running.call, TestCall::Write(i) if matches!(page_of(&engine, st).controls[i].binding, ir::Binding::Var(_)));
        (known && var_write && s.host.is_none() && earlier.iter().all(|c| !c.failed)).then(|| {
            earlier
                .iter()
                .all(|c| matches!(c.call, TestCall::Read | TestCall::Page(PageMethod::GoToKey)) && !c.no)
        })
    }

    /// Whether the test called `Last` on page `st` before the running call.
    fn called_last_before(&self, st: &St) -> bool {
        st.borrow()
            .tree_calls
            .iter()
            .any(|c| c.call == TestCall::Page(PageMethod::Last))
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
        }))
    }

    /// Whether the refresh of `refresh_after_validate_filter` reads the view of page `st` as after an action: the page declares
    /// OnAfterGetRecord and OnAfterGetCurrRecord (its pins, corpus testpage/RzUpdateFromValidate.al RZ_PlainWs_* and
    /// RZ_PlainList_*), or it is in the cell of assumption `list-validate-filter-get-record-only`: the same reads and the same
    /// row without OnAfterGetCurrRecord (the WR cells of corpus pull request 2571, WrTests.al, variants W, X, L and LX against
    /// variant C, which declares both). Every fact of that cell by equality with the probe: the page and Rec's view
    /// (`get_record_only_cell`), the OnValidate's only CurrPage call is `Update(false)`, and every filter before it stood in
    /// filter group 0 on a stored field. The kind of the filter gives the same result in every cell and is not read. Every
    /// other page keeps main's refresh.
    pub(super) fn reads_view_after_validate_filter(&mut self, st: &St, start: &ValidateStart) -> Result<bool, Signal> {
        if self.declares(st, "onaftergetrecord") && self.declares(st, "onaftergetcurrrecord") {
            return Ok(true);
        }
        let Some(onvalidate) = &start.ran else {
            return Ok(false);
        };
        if !matches!(onvalidate.saves.as_slice(), [CurrPageSave::Update(false)]) || !self.get_record_only_cell(st)? {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        if !Self::group_0_on_stored_fields(&table, &start.filters) {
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

    /// Whether the page's record holds no filter before OnOpenPage runs, for `note_open_page_filters` (a page with a source
    /// table).
    pub(super) fn filters_before_open(&self, st: &St) -> Option<bool> {
        self.has_source(st)
            .then(|| self.page_rec(st).borrow().filters.is_empty())
    }

    /// After OnOpenPage, before the page reads its first row: the filters OnOpenPage left, kept only when none stood before it,
    /// so that the key filter of `left_row_cell` is known to come from OnOpenPage.
    pub(super) fn note_open_page_filters(&self, st: &St, none_before: bool) {
        let filters = self.page_rec(st).borrow().filters.to_vec();
        st.borrow_mut().open_page_filters = none_before.then_some(filters);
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

    /// `None` when page `st` declares a property the cells do not measure; else `(assumed, any_view)`, the facts of `LeftRow`.
    /// Page properties are measured by name and value (`measured_page_property`), control properties by name. Editable = false
    /// and InsertAllowed = false are each measured alone, not together.
    fn left_row_page_props(&self, st: &St) -> Option<(bool, bool)> {
        const SHOWS_TEXT: [&str; 4] = ["applicationarea", "tooltip", "caption", "usagecategory"];
        // SpPropertyTests1.al:425 to SpPropertyTests2.al:140, :254 and :311.
        const WIDENED_CONTROL: [&str; 3] = ["editable", "visible", "showcaption"];
        // The probe of `list-left-row-settle-any-view`.
        const ANY_VIEW_CONTROL: [&str; 14] = [
            "enabled",
            "optioncaption",
            "quickentry",
            "lookup",
            "importance",
            "drilldown",
            "styleexpr",
            "style",
            "showmandatory",
            "hidevalue",
            "width",
            "decimalplaces",
            "blankzero",
            "image",
        ];
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let mut assumed = !self.page_property_true(st, "DelayedInsert");
        let mut any_view = false;
        if self.page_property_is(st, "Editable", "false") && self.page_property_is(st, "InsertAllowed", "false") {
            return None;
        }
        for (k, v) in &engine.program.objects[object].properties {
            let k = k.to_ascii_lowercase();
            if PLAIN_PROPERTIES.contains(&k.as_str()) || k == "delayedinsert" {
                continue;
            }
            match measured_page_property(&k, v.trim())? {
                Measure::Widened => assumed = true,
                Measure::AnyView => any_view = true,
            }
        }
        for c in &page_of(&engine, st).controls {
            for (k, _) in &c.props {
                let k = k.to_ascii_lowercase();
                if SHOWS_TEXT.contains(&k.as_str()) {
                    continue;
                }
                if WIDENED_CONTROL.contains(&k.as_str()) {
                    assumed = true;
                } else if ANY_VIEW_CONTROL.contains(&k.as_str()) || TEXT_OR_COMPILER_ONLY.contains(&k.as_str()) {
                    any_view = true;
                } else {
                    return None;
                }
            }
        }
        Some((assumed, any_view))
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

    /// A list in the cell whose filters, changed in the OnValidate, still hold the row it stands on, when the client's rows start at
    /// that row and it is not the first of the view, or it is and they start before it: the client reads its rows again from that
    /// row, as when the list settles on a neighbor row (`Some(first)`, `window_at_settled_row`; corpus pull request 2568, the SQ
    /// cells of scenarios `Kept` and `Off`, SqTestsA.al: `first=Yes:R2:` on the first row, else `first=Yes:R1:C:R1`). `None`
    /// for every other page, whose client keeps its rows: they give the same reads. Every cell runs it through
    /// `list-left-row-settle-any-view`.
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
        let Some(cell) = self.left_row_cell(st, start, without_curr)? else {
            return Ok(None);
        };
        let key = self.row_key(rec)?;
        let held_from_row = {
            let s = st.borrow();
            s.window.from_start && s.window.first().is_some_and(|w| Self::same_key(&w.key, &key))
        };
        let first = !self.has_row_before(rec)?;
        if first == held_from_row {
            return Ok(None);
        }
        // No merged corpus test reads the rows of a row that stays, for the pinned cells either.
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::ListLeftRowSettleAnyView);
        cell.assume(false);
        Ok(Some(first))
    }

    /// A list in the cell whose filter leaves no row at all: it shows no row and lists no new line; under OpenEdit it reads
    /// OnAfterGetCurrRecord twice on the blank row (once with InsertAllowed = false, never with Editable = false:
    /// C07_NoInsert_Edit_Empty and C10_NotEditable_Edit_Empty of `list-left-row-settle-any-view`), under OpenView never (corpus:"LT RZ Update From Validate"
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
        let open_edit = st.borrow().test_open_edit();
        let reads = match () {
            _ if !open_edit || self.page_property_is(st, "Editable", "false") => 0,
            _ if self.page_property_is(st, "InsertAllowed", "false") => 1,
            _ => 2,
        };
        cell.assume(true);
        self.show_no_row(st, rec);
        st.borrow_mut().emptied_list = match (open_edit, reads) {
            (false, _) => EmptiedList::Off,
            (true, 2) => EmptiedList::BlankLine,
            _ => EmptiedList::NoBlankLine,
        };
        if reads > 0 {
            let r = (|| {
                for _ in 0..reads {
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

    /// Whether control `idx` shows Rec's value although the page shows no row: a Decimal field on the blank line of
    /// `EmptiedList`, also after First and Next answered No. A Text or Code field is blank either way; the other types are not
    /// measured and read blank, as before.
    pub(super) fn emptied_list_shows_value(&self, st: &St, idx: usize) -> Result<bool, Signal> {
        let list = {
            let s = st.borrow();
            if s.cursor == Cursor::None {
                s.emptied_list
            } else {
                EmptiedList::Off
            }
        };
        let decimal = || {
            self.control_field(st, idx)
                .is_some_and(|f| matches!(f.ty, RtType::Decimal))
        };
        match list {
            EmptiedList::BlankLine => {
                let shows = decimal();
                if shows {
                    // No merged corpus test reads this value, for the pinned cells either (RP_DateEmpty, RD_DateEmpty).
                    al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::ListLeftRowSettleAnyView);
                }
                Ok(shows)
            }
            EmptiedList::NoBlankLine if decimal() => unsupported(
                "the value of a Decimal control on a list without a new line that a header field's filter left without rows (not pinned)",
            ),
            EmptiedList::Off | EmptiedList::NoBlankLine => Ok(false),
        }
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
