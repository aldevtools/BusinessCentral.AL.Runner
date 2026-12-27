//! A data item's `DataItemTableView`: the filters it gives the item's record in filter group [`ITEM_VIEW_GROUP`], and the
//! questions about them other modules ask. A record handed by value from its data item's `OnAfterGetRecord` while
//! it still holds those filters (`Session::own_item_view_handed`, by `records/by_value_view.rs`) is the shape
//! corpus PR 1450 measured: BC hands the copy none of them (record/filters/ByValueRecordView.al codeunit 78731
//! `ByValue_ReportProcedure_DataItemView` :1675 and `_DataItemViewToCodeunit` :1690), also read descending, on a child data
//! item that also holds its DataItemLink, and to another instance of the report (corpus PR 1544,
//! record/filters/ByValueDataItemView.al:220-261 and :476-517, al-runner issue 8838). A filter
//! that a SetTableView or code sets in that group and a copy of the record are not that shape, so the question needs this
//! record of what the run set, not the group number. A copy keeps the note of the filters it took over
//! (`FilterSet::note_item_view`), because no cell measures whether BC treats them as filters that code set. `SetRange`,
//! `SetFilter`, `CopyFilter` and `Reset` end it.
//!
//! Also tells the filters a procedure set on a data item from those of a `SetTableView` (`without_procedure_filters`).
//! Entry points: `apply_item_view` (by `report_prepare`), `hide_procedure_filters` (by `reports.rs`, before a page or a run),
//! `own_item_view_handed` (by `records/by_value_view.rs` `by_value_view` and `item_row_handed`), `item_view_key` (by
//! `item_row_handed`), `item_view_apart` (by every gate that names filter group 2 and can get a data item's record),
//! `item_view_gave` (by `pages/request.rs` `parameter_view`).

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::FieldFilter;
use al_builtins::filter_set::FilterSet;
use al_builtins::value::RecordState;
use std::rc::Weak;

/// The filter group of the filters a `DataItemTableView` gives its item, beside a filter a SetTableView set there on another
/// field: `item` reads `g2={Blocked: No}` in
/// corpus:"BTS Scope Page Tests"/Report_Run_Plain and
/// `2:Status: Open, Amount: >15, Flag: Yes` in corpus:"BVH Hand On Tests"/B_ReportSender_HandOn_Group2AndKey. They stay in
/// force next to the link filter (group `LINK_GROUP`), on the link field too: the child shows the rows that satisfy both
/// (corpus:"LT F3 Report Probes"/LinkFilter_InItemView, corpus:"LT F3 Report Probes"/LinkFilter_CallerViewOverItemView).
const ITEM_VIEW_GROUP: i32 = 2;

/// The group in which the gates that name filter group 2 see the view of a data item's record ([`item_view_apart`]), as before
/// al-runner issue 9960: a cell measured for a filter that code or a page set in group 2 does not serve the view.
pub(crate) const ITEM_VIEW_APART_GROUP: i32 = 5;

/// The `DataItemTableView` filters one run gave the record of a data item (`ReportState::item_views`).
pub(crate) struct ItemView {
    rec: Weak<RefCell<RecordState>>,
    /// The instance of the report the run executes: the record holds the view only while that run is the innermost one.
    report: Weak<RefCell<Instance>>,
    /// The report's object index and the data item's `OnAfterGetRecord`, the one caller the cells measure; `None` for a data
    /// item a reportextension adds, which no cell measures.
    object: usize,
    on_after_get: Option<usize>,
    filters: Vec<FieldFilter>,
    /// [`StartFilters::changed`] and [`StartFilters::changed_of_code`], of this start or an earlier one ([`ItemView::carried`]).
    changed: bool,
    changed_of_code: bool,
    /// The key the record held when the view was put in force (`item_view_key`).
    key: usize,
}

impl ItemView {
    /// What an earlier start changed on the same record, `(changed, changed_of_code)`. A cancelled request page keeps the
    /// instance, and its start already took the filters of code away, so the next start cannot see them. Code that replaced or
    /// cleared the view since then (`now`: the record's filters) starts over, as a SetTableView does (`forget_changes`).
    fn carried(&self, now: &FilterSet) -> (bool, bool) {
        let held = self.filters.iter().all(|f| now.is_item_view(f) && is_one_of(f, now));
        (held && self.changed, held && self.changed_of_code)
    }

    /// A SetTableView gives `rec` its filters anew.
    pub(crate) fn forget_changes(&mut self, rec: &Rec) {
        if std::ptr::eq(self.rec.as_ptr(), Rc::as_ptr(rec)) {
            (self.changed, self.changed_of_code) = (false, false);
        }
    }
}

/// Whether `f` is one of `filters`: field, group and expression.
fn is_one_of(f: &FieldFilter, filters: &[FieldFilter]) -> bool {
    filters
        .iter()
        .any(|g| f.field == g.field && f.group == g.group && f.expr.identical(&g.expr))
}

/// Whether `f`, a filter of `r`, is one a `DataItemTableView` gave it or the record it took its filters from
/// (`FilterSet::note_item_view`).
pub(crate) fn item_view_gave(r: &RecordState, f: &FieldFilter) -> bool {
    // Group 5 is the view's here whoever set the filter, as before al-runner issue 9960.
    f.group == ITEM_VIEW_APART_GROUP || r.filters.is_item_view(f)
}

/// The state `r` with the filters a `DataItemTableView` gave it moved to [`ITEM_VIEW_APART_GROUP`]; `None` for a record that
/// holds none of them.
pub(crate) fn item_view_apart(r: &RecordState) -> Option<RecordState> {
    if !r.filters.iter().any(|f| r.filters.is_item_view(f)) {
        return None;
    }
    let mut s = r.clone();
    for f in s.filters.iter_mut().filter(|f| r.filters.is_item_view(f)) {
        f.group = ITEM_VIEW_APART_GROUP;
    }
    Some(s)
}

/// Record method `method` on `r`. It rests on assumption `report-item-view-filters` where `r` holds the view of a temporary data item
/// or of one a report extension adds (`FilterSet::note_unpinned_item_view`) and works in the filter group that holds the view, or in
/// the one that held it before al-runner issue 9960. In every other group the view selects the same rows and does not show.
pub(crate) fn mark_item_view_read(method: RecordOp, r: &RecordState) {
    let in_group = matches!(r.filter_group, ITEM_VIEW_GROUP | ITEM_VIEW_APART_GROUP);
    if in_group && r.filters.holds_unpinned_item_view() && shows_the_group(method) {
        assume(Assumption::ReportItemViewFilters);
    }
}

/// Whether `method` shows or changes the filters of the active group, or gives a result that depends on them.
fn shows_the_group(method: RecordOp) -> bool {
    !crate::records::reads_no_view(method)
        && !matches!(method, RecordOp::FilterGroup | RecordOp::Reset | RecordOp::Clear)
}

/// The filters a data item holds when its run starts, for a `DataItemTableView` that filters.
struct StartFilters {
    filters: FilterSet,
    /// Those of the `DataItemTableView`.
    view: Vec<FieldFilter>,
    /// A filter that a SetTableView or code put in [`ITEM_VIEW_GROUP`] is not among them, or one that code took off is back.
    changed: bool,
    /// The same without the filters of another data item's view that a SetTableView handed over.
    changed_of_code: bool,
}

impl StartFilters {
    /// `kept`: the item's filters before; `handed`: those of the last SetTableView; `set`: the item's after its view was set. In
    /// [`ITEM_VIEW_GROUP`] the item holds the SetTableView's filters on the fields the view does not filter, then the view's,
    /// and nothing that code or an earlier run left there. The filters of the other groups stay.
    fn of(kept: &FilterSet, handed: &FilterSet, set: &FilterSet) -> StartFilters {
        let in_group = StartFilters::in_group;
        let view = in_group(set);
        let mut beside = in_group(handed);
        beside.retain(|f| view.iter().all(|v| v.field != f.field));
        let mut filters = kept.clone();
        filters.retain(|f| f.group != ITEM_VIEW_GROUP);
        filters.extend(beside.iter().chain(&view).cloned());
        // The view of another data item that a SetTableView handed over stays noted beside the item's own.
        filters.note_item_view(|f| is_one_of(f, &view) || handed.is_item_view(f));
        let gone = |set: &FilterSet, exempt: &dyn Fn(&FieldFilter) -> bool| {
            in_group(set).iter().any(|f| !is_one_of(f, &beside) && !exempt(f))
        };
        let back = beside.iter().any(|f| !is_one_of(f, kept));
        // The item's own view, of an earlier run or handed over by a SetTableView, makes way for the same view.
        let same = |set: &FilterSet, f: &FieldFilter| set.is_item_view(f) && is_one_of(f, &view);
        StartFilters {
            changed: back || gone(kept, &|f| same(kept, f)) || gone(handed, &|f| same(handed, f)),
            changed_of_code: back || gone(kept, &|f| kept.is_item_view(f)) || gone(handed, &|f| handed.is_item_view(f)),
            filters,
            view,
        }
    }

    /// The same for an own data item of a SaveValues report that no SetTableView gave a view: a filter that code put in
    /// [`ITEM_VIEW_GROUP`] stays beside the view (corpus pull request 2736, "RPT SVS Item Start Tests"
    /// OnInit_Group2_StoredFilterGroup2_Page), and the view's filter replaces the one on its field
    /// (OnInit_Group2OnViewField_StoredFilterGroup2_Page). `code`: `kept` without the stored view the item took at its first use,
    /// which rests on assumption `report-ext-save-values`.
    fn over(kept: &FilterSet, code: &FilterSet, set: &FilterSet) -> StartFilters {
        let view = StartFilters::in_group(set);
        let replaced = |f: &FieldFilter| f.group == ITEM_VIEW_GROUP && view.iter().any(|v| v.field == f.field);
        let replaces_one = |held: &FilterSet| held.iter().any(|f| replaced(f) && !held.is_item_view(f));
        let mut filters = kept.clone();
        filters.retain(|f| !replaced(f));
        filters.extend(view.iter().cloned());
        filters.note_item_view(|f| is_one_of(f, &view));
        StartFilters {
            filters,
            changed: replaces_one(code),
            changed_of_code: replaces_one(kept),
            view,
        }
    }

    fn in_group(set: &FilterSet) -> Vec<FieldFilter> {
        set.iter().filter(|f| f.group == ITEM_VIEW_GROUP).cloned().collect()
    }
}

impl Session {
    /// Puts the `DataItemTableView` of data item `r` of `run` in force on its record, and notes the filters it gave
    /// ([`ItemView`]).
    pub(super) fn apply_item_view(&mut self, run: &Run, r: ItemRef, zero_date_pinned: bool) -> Result<(), Signal> {
        let Some(view) = run.item(r).view.as_deref().map(crate::views::property_view) else {
            return Ok(());
        };
        let rec = self.report_item_record(run, r)?;
        let t = self.table(&rec)?;
        let blank_dates = crate::views::blank_date_conditions(&t, &view);
        if !blank_dates.is_empty() {
            // `where(Date field = const(0D))` compiles, but the run fails before OnPreReport and before any data item
            // trigger: Evaluate of the date '' (corpus:"LT CJ Dataset Tests"/ZeroDateView_ConstZeroDate_SaveAsXml,
            // ZeroDateView_ConstZeroDate_SaveAsXml; corpus:"LT P136 Report Tests"/BN3_Report_DataItemTableViewConstZeroDate,
            // BN3_Report_DataItemTableViewConstZeroDate). Pinned for a report with no request page and no
            // OnInitReport; where the error falls against those, and `filter(0D)`, are not pinned.
            if blank_dates.iter().any(|(_, kind)| kind != "CONST") {
                return unsupported("DataItemTableView filter(0D) on a Date field (not pinned)");
            }
            if !zero_date_pinned || self.report_has_init_or_request_page(run) {
                return unsupported(
                    "DataItemTableView const(0D) on a Date field in a report with a request page or OnInitReport (where the error falls is not pinned)",
                );
            }
            self.report.zero_date_view_failed = true;
            return Err(Signal::Error(Box::new(al_builtins::native::AlError {
                message: "The format of the Date '''' does not match your device's date settings.\\\\Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the format 'yyyy-mm-dd'.".into(),
                code: "Evaluate".into(),
                ..Default::default()
            })));
        }
        let own = self.without_stored_view(&rec);
        let (filters, kept) = self.set_item_view(&rec, &t, &view)?;
        let mut start = StartFilters {
            filters: kept.clone(),
            view: Vec::new(),
            changed: false,
            changed_of_code: false,
        };
        if filters {
            let handed = self.report.handed_filters_of(&rec).cloned();
            let saves = matches!(r, ItemRef::Base(_)) && self.object_saves_values(run.object);
            start = match handed {
                None if saves => {
                    let code = own.map_or_else(|| kept.clone(), |own| own.borrow().filters.clone());
                    StartFilters::over(&kept, &code, &rec.borrow().filters)
                }
                handed => StartFilters::of(&kept, &handed.unwrap_or_default(), &rec.borrow().filters),
            };
            if let Some(earlier) = self.item_view_of(&rec) {
                let (changed, of_code) = earlier.carried(&kept);
                start.changed |= changed;
                start.changed_of_code |= of_code;
            }
            if start.changed {
                assume(Assumption::ReportItemViewFilters);
            }
            // The rows are the same whichever group holds the view, so only a read of the group rests on the assumption.
            if !matches!(r, ItemRef::Base(_)) || rec.borrow().temporary {
                start.filters.note_unpinned_item_view();
            }
        }
        rec.borrow_mut().filters = start.filters;
        let on_after_get = match r {
            ItemRef::Base(i) => run.report().items[i].on_after_get,
            _ => None,
        };
        let views = &mut self.report.item_views;
        views.retain(|v| v.rec.strong_count() > 0 && !std::ptr::eq(v.rec.as_ptr(), Rc::as_ptr(&rec)));
        views.push(ItemView {
            rec: Rc::downgrade(&rec),
            report: Rc::downgrade(&run.base),
            object: run.object,
            on_after_get,
            filters: start.view,
            changed: start.changed,
            changed_of_code: start.changed_of_code,
            key: rec.borrow().key,
        });
        Ok(())
    }

    /// The note of what a run's `DataItemTableView` gave `rec`; `None` for a record no run gave a view.
    fn item_view_of(&self, rec: &Rec) -> Option<&ItemView> {
        self.report
            .item_views
            .iter()
            .find(|v| std::ptr::eq(v.rec.as_ptr(), Rc::as_ptr(rec)))
    }

    /// Sets `view`, the `DataItemTableView` of the item of `rec`. Gives whether it filters, and the filters `rec` held before:
    /// those stay on `rec` when it does not, else `rec` holds the view's filters in [`ITEM_VIEW_GROUP`], to put together with them
    /// ([`StartFilters`]).
    fn set_item_view(&mut self, rec: &Rec, t: &al_data::TableDef, view: &str) -> Result<(bool, FilterSet), Signal> {
        let kept = rec.borrow().filters.clone();
        let clauses = crate::views::view_clauses(view);
        // A view that only filters keeps the key and direction a SetTableView gave the item (corpus
        // corpus:"LT P163 Report View"/P163_SetTableView_OverWhere_KeyOfTheView: key Txt, 4|3|2).
        let kept_order = {
            let r = rec.borrow();
            (r.key, r.adhoc.clone(), r.ascending, r.field_descending)
        };
        // In the default filter group GetFilters does not show the filters of a DataItemTableView, in OnPostReport either
        // (corpus:"PA Report Contracts"/TriggerOrder_NestedAndSecondItem); in filter group 2 it does (`ITEM_VIEW_GROUP`).
        self.set_view_in(rec, t, view, Some(ITEM_VIEW_GROUP), false, false, false)?;
        let mut r = rec.borrow_mut();
        if !clauses.sorting {
            (r.key, r.adhoc, r.ascending, r.field_descending) = kept_order;
        }
        if !clauses.filters {
            // A view that only sorts leaves the filters a SetTableView gave the item in force
            // (reports/TestReportRuntimeContracts.al:393-410).
            r.filters = kept.clone();
        }
        Ok((clauses.filters, kept))
    }

    /// The `DataItemTableView` of the data item in variable `slot` of report or reportextension `object`.
    fn item_table_view(&self, object: usize, slot: usize) -> Option<String> {
        let o = &self.engine.program.objects[object];
        let own = o.report.iter().flat_map(|r| &r.items);
        let added = o.report_ext.iter().flat_map(|r| &r.added).map(|a| &a.item);
        let item = own.chain(added).find(|i| i.slot == Some(slot))?;
        item.view.as_deref().map(crate::views::property_view)
    }

    /// Whether the `DataItemTableView` of the data item in variable `slot` of `object` names a sorting.
    pub(crate) fn item_view_sorts(&self, object: usize, slot: usize) -> bool {
        self.item_table_view(object, slot)
            .is_some_and(|view| crate::views::view_clauses(&view).sorting)
    }

    /// The record of the data item in variable `slot` of report or reportextension `object` as a first run holds it: its first
    /// value `rec` with the item's view in force ([`StartFilters::over`]). Gives whether the view replaced a filter that code set.
    pub(crate) fn first_item_record(&mut self, object: usize, slot: usize, rec: &Rec) -> Result<bool, Signal> {
        let Some(view) = self.item_table_view(object, slot) else {
            return Ok(false);
        };
        let t = self.table(rec)?;
        let (filters, kept) = self.set_item_view(rec, &t, &view)?;
        if !filters {
            return Ok(false);
        }
        let mut start = StartFilters::over(&kept, &kept, &rec.borrow().filters);
        if rec.borrow().temporary {
            start.filters.note_unpinned_item_view();
        }
        rec.borrow_mut().filters = start.filters;
        Ok(start.changed)
    }

    /// A filter a procedure of the report set on a data item (`RowDi.SetFilter`) before the request page opens is not on the page: the
    /// page shows the filters of a `SetTableView` and what was stored (reports/request-page/
    /// corpus:"LT P147 SaveValues Filter"/P147_Filter_ProcedureFilterVsStored, `procedure filter B* code filter = []`; the view of
    /// P147_Filter_SetTableViewVsStored is shown). The page's own filters replace the item's user filters when it closes with OK, so what a
    /// procedure set is gone for that run (corpus:"LT Y86 Filter Tests" Y86_ProcedureFilter_*); with a cancelled page there is no run.
    /// The own data items of a SaveValues report get their views from `start_item_views` instead.
    pub(super) fn hide_procedure_filters(&mut self, run: &Run) -> Result<bool, Signal> {
        let saves = self.object_saves_values(run.object);
        let mut any = false;
        for r in run.all_items() {
            if saves && matches!(r, ItemRef::Base(_)) {
                continue;
            }
            let rec = self.report_item_record(run, r)?;
            let (kept, dropped) = self.without_procedure_filters(&rec)?;
            rec.borrow_mut().filters = kept;
            any |= dropped;
        }
        Ok(any)
    }

    /// The filters of data item `rec` without those of group 0 that no `SetTableView` gave it, and whether it held such ones.
    pub(crate) fn without_procedure_filters(&self, rec: &Rec) -> Result<(FilterSet, bool), Signal> {
        let from_view: Vec<crate::state::ViewFilterKey> = self.report.view_filters_of(rec).cloned().unwrap_or_default();
        let mut kept = Vec::new();
        let filters = rec.borrow().filters.clone();
        let all = filters.len();
        for f in &filters {
            if f.group != 0 || from_view.contains(&(f.field, f.group, self.filter_text(&f.expr)?)) {
                kept.push(f.clone());
            }
        }
        let dropped = kept.len() != all;
        let mut kept = FilterSet::from(kept);
        kept.note_item_view_of(&filters, |_| true);
        Ok((kept, dropped))
    }

    /// Whether `rec`, handed by value now, is the record of a data item of the innermost running report, handed from that
    /// item's own `OnAfterGetRecord`, and holds exactly the filters the run's
    /// `DataItemTableView` gave it. The cells hand it from there (record/filters/ByValueRecordView.al:1675 and :1690 of corpus
    /// PR 1450, record/filters/ByValueDataItemView.al:220, :234, :248, :476, :490 and :504 of corpus PR 1544).
    pub(crate) fn own_item_view_handed(&self, rec: &Rec) -> bool {
        let Some(v) = self.item_view_of(rec) else {
            return false;
        };
        let innermost = self
            .report
            .report_running
            .last()
            .is_some_and(|run| std::ptr::eq(run.inst.as_ptr(), v.report.as_ptr()) && v.report.strong_count() > 0);
        let from_trigger = self.frames.last() == Some(&v.object)
            && v.on_after_get.is_some()
            && self.call_stack.last().map(|f| f.routine) == v.on_after_get;
        let r = rec.borrow();
        let holds_all = v.filters.iter().all(|f| is_one_of(f, &r.filters));
        let holds_only = (r.filters.iter())
            .filter(|f| item_view_gave(&r, f))
            .all(|f| is_one_of(f, &v.filters));
        innermost && from_trigger && holds_all && holds_only
    }

    /// Whether the start of the run changed what SetTableView and code had left in the filter group of the `DataItemTableView` of
    /// `rec` ([`StartFilters::changed_of_code`]).
    pub(crate) fn item_view_changed_filters(&self, rec: &Rec) -> bool {
        self.item_view_of(rec).is_some_and(|v| v.changed_of_code)
    }

    /// The key the record `rec` of a data item held when the run put its `DataItemTableView` in force
    /// (the key that view sorts by, or the one a SetTableView gave it); `None` for any other record.
    pub(crate) fn item_view_key(&self, rec: &Rec) -> Option<usize> {
        self.item_view_of(rec).map(|v| v.key)
    }
}
