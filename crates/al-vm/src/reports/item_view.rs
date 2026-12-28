//! A data item's `DataItemTableView`: the filters it gives the item's record in filter group [`ITEM_VIEW_GROUP`], and the
//! one question about them another module asks. A record handed by value from its data item's `OnAfterGetRecord` while
//! it still holds exactly those filters (`Session::own_item_view_handed`, by `records/by_value_view.rs`) is the shape
//! corpus PR 1450 measured: BC hands the copy none of them (record/filters/ByValueRecordView.al codeunit 78731
//! `ByValue_ReportProcedure_DataItemView` :1675 and `_DataItemViewToCodeunit` :1690), also read descending, on a child data
//! item that also holds its DataItemLink, and to another instance of the report (corpus PR 1544,
//! record/filters/ByValueDataItemView.al:220-261 and :476-517, al-runner issue 8838). A filter
//! that code sets in that group by number, the view of an XmlPort (the same group number) and a copy of the record are not
//! that shape, so the question needs this record of what the run set, not the group number.
//!
//! a data item's `DataItemTableView`: puts it in force on the item's record in filter group
//! `ITEM_VIEW_GROUP` and notes the filters it gave a data item of the report's own
//! (`ReportState::item_views`); answers whether a record handed by value is that data item, handed
//! from its own `OnAfterGetRecord` while its run is the innermost one, with exactly those filters
//! (al-runner issue 8838; a filter code sets in that group, an XmlPort view and a copy are not).
//! Also tells the filters a procedure set on a data item from those of a `SetTableView` (`without_procedure_filters`).
//! Entry points: `apply_item_view` (by `report_prepare`), `hide_procedure_filters` (by `reports.rs`, before a page or a run), `own_item_view_handed` (by
//! `records/by_value_view.rs` `by_value_view` and `item_row_handed`), `item_view_key` (by `item_row_handed`).

use super::*;
use al_builtins::filter::FieldFilter;
use al_builtins::filter_set::FilterSet;
use al_builtins::value::RecordState;
use std::rc::Weak;

/// The `DataItemTableView` filters one run gave the record of one of the report's own data items
/// (`ReportState::item_views`).
pub(crate) struct ItemView {
    rec: Weak<RefCell<RecordState>>,
    /// The instance of the report the run executes: the record holds the view only while that run is the innermost one.
    report: Weak<RefCell<Instance>>,
    /// The report's object index and the data item's `OnAfterGetRecord`, the one caller the cells measure.
    object: usize,
    on_after_get: Option<usize>,
    filters: Vec<FieldFilter>,
    /// The key the record held when the view was put in force (`item_view_key`).
    key: usize,
}

/// Whether `a` and `b` are the same filters, in order: field, group and expression.
fn same_filters<'a>(a: impl Iterator<Item = &'a FieldFilter>, b: &[FieldFilter]) -> bool {
    let a: Vec<&FieldFilter> = a.collect();
    a.len() == b.len()
        && a.iter()
            .zip(b)
            .all(|(x, y)| x.field == y.field && x.group == y.group && x.expr.identical(&y.expr))
}

impl Session {
    /// Puts the `DataItemTableView` of data item `r` of `run` in force on its record, and notes the filters it gave a data item
    /// of the report's own ([`ItemView`]).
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
        self.item_view_in_force(&rec, &t, &view)?;
        if let ItemRef::Base(i) = r {
            let filters = rec
                .borrow()
                .filters
                .iter()
                .filter(|f| f.group == ITEM_VIEW_GROUP)
                .cloned()
                .collect();
            let views = &mut self.report.item_views;
            views.retain(|v| v.rec.strong_count() > 0 && !std::ptr::eq(v.rec.as_ptr(), Rc::as_ptr(&rec)));
            views.push(ItemView {
                rec: Rc::downgrade(&rec),
                report: Rc::downgrade(&run.base),
                object: run.object,
                on_after_get: run.report().items[i].on_after_get,
                filters,
                key: rec.borrow().key,
            });
        }
        Ok(())
    }

    /// Puts `view`, the `DataItemTableView` of the item of `rec`, in force on the filters and the sort order `rec` has.
    fn item_view_in_force(&mut self, rec: &Rec, t: &al_data::TableDef, view: &str) -> Result<(), Signal> {
        // A view that only sorts leaves the filters a SetTableView gave the item in force
        // (reports/TestReportRuntimeContracts.al:393-410).
        let kept = Some(rec.borrow().filters.clone());
        let clauses = crate::views::view_clauses(view);
        // A view that only filters keeps the key and direction a SetTableView gave the item (corpus
        // corpus:"LT P163 Report View"/P163_SetTableView_OverWhere_KeyOfTheView: key Txt, 4|3|2).
        let kept_order = {
            let r = rec.borrow();
            (r.key, r.adhoc.clone(), r.ascending, r.field_descending)
        };
        // The filters of a DataItemTableView are the report's, not the record's: GetFilters does not show them, in
        // OnPostReport either (corpus:"PA Report Contracts"/TriggerOrder_NestedAndSecondItem).
        self.set_view_in(rec, t, view, Some(ITEM_VIEW_GROUP), false, false, false)?;
        if !clauses.sorting {
            let mut r = rec.borrow_mut();
            (r.key, r.adhoc, r.ascending, r.field_descending) = kept_order;
        }
        if let Some(mut filters) = kept {
            // A view that filters adds its own filters to the ones a SetTableView gave the item.
            if clauses.filters {
                filters.extend(
                    rec.borrow()
                        .filters
                        .iter()
                        .filter(|f| f.group == ITEM_VIEW_GROUP)
                        .cloned(),
                );
            }
            rec.borrow_mut().filters = filters;
        }
        Ok(())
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
    /// value `rec` with the item's view in force.
    pub(crate) fn first_item_record(&mut self, object: usize, slot: usize, rec: &Rec) -> Result<(), Signal> {
        let Some(view) = self.item_table_view(object, slot) else {
            return Ok(());
        };
        let t = self.table(rec)?;
        self.item_view_in_force(rec, &t, &view)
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
        for f in filters {
            if f.group != 0 || from_view.contains(&(f.field, f.group, self.filter_text(&f.expr)?)) {
                kept.push(f);
            }
        }
        let dropped = kept.len() != all;
        Ok((kept.into(), dropped))
    }

    /// The view the innermost running report gave `rec`, the record of a data item of its own, while `rec` still holds in
    /// filter group [`ITEM_VIEW_GROUP`] exactly the filters of that view; `None` for any other record or filters.
    fn held_item_view(&self, rec: &Rec) -> Option<&ItemView> {
        let v = self.kept_item_view(rec)?;
        let innermost = self
            .report
            .report_running
            .last()
            .is_some_and(|run| std::ptr::eq(run.inst.as_ptr(), v.report.as_ptr()));
        innermost.then_some(v)
    }

    /// The view a run of a report that still lives gave `rec`, while `rec` holds exactly its filters.
    fn kept_item_view(&self, rec: &Rec) -> Option<&ItemView> {
        let v = (self.report.item_views.iter()).find(|v| std::ptr::eq(v.rec.as_ptr(), Rc::as_ptr(rec)))?;
        let held = same_filters(
            rec.borrow().filters.iter().filter(|f| f.group == ITEM_VIEW_GROUP),
            &v.filters,
        );
        (v.report.strong_count() > 0 && held).then_some(v)
    }

    /// Whether `rec` holds its data item's view in the innermost report that Run, RunModal or Execute started
    /// (`ReportState::report_running`; a SaveAs is not one of them).
    pub(crate) fn item_view_of_running_report(&self, rec: &Rec) -> bool {
        self.held_item_view(rec).is_some()
    }

    /// Whether `rec` is a data item's record that holds the filters of its `where()` as the run set them
    /// ([`Session::held_item_view`]), in any trigger: a `Validate` on it hands on a copy without them (corpus PR 2962,
    /// ByValueValidateReportDataItems.al `BVX_DataItemTableView_Where` :586, `BVX_Linked_UpperPostDataItem` :476).
    pub(crate) fn holds_item_view_filters(&self, rec: &Rec) -> bool {
        self.held_item_view(rec).is_some_and(|v| !v.filters.is_empty())
    }

    /// Whether `rec`, handed by value now, holds its data item's view ([`Session::kept_item_view`]) and is handed from that
    /// item's own `OnAfterGetRecord` on the report instance of the run, however the run started: a SaveAs run is not in
    /// `report_running` (al-runner issue 12371). The cells hand it from there (record/filters/ByValueRecordView.al:1675 and
    /// :1690 of corpus PR 1450, record/filters/ByValueDataItemView.al:220, :234, :248, :476, :490 and :504 of corpus
    /// PR 1544; SaveAs: the corpus PR of the `by-value-report-procedure` entry).
    pub(crate) fn own_item_view_handed(&self, rec: &Rec) -> bool {
        self.kept_item_view(rec).is_some_and(|v| {
            self.frames.last() == Some(&v.object)
                && v.on_after_get.is_some()
                && self.call_stack.last().is_some_and(|f| {
                    Some(f.routine) == v.on_after_get && std::ptr::eq(f.instance, v.report.as_ptr())
                })
        })
    }

    /// Whether `rec` holds its data item's view and is handed by the report instance of the run while that item's
    /// `OnAfterGetRecord` is on the call stack: from the trigger itself, or from a procedure it called (cells
    /// `DataItem_NestedView` and `View_NestedView`, record/filters/ByValueRefSetTable.al of the corpus PR of the
    /// `by-value-report-procedure` entry).
    pub(crate) fn item_view_handed_below(&self, rec: &Rec) -> bool {
        self.kept_item_view(rec).is_some_and(|v| {
            let of_run = |f: &crate::CallFrame| std::ptr::eq(f.instance, v.report.as_ptr());
            self.call_stack.last().is_some_and(of_run)
                && (self.call_stack.iter().zip(&self.frames))
                    .any(|(f, &o)| o == v.object && of_run(f) && Some(f.routine) == v.on_after_get)
        })
    }

    /// The key the record `rec` of a data item of the report's own held when the run put its `DataItemTableView` in force
    /// (the key that view sorts by, or the one a SetTableView gave it); `None` for any other record.
    pub(crate) fn item_view_key(&self, rec: &Rec) -> Option<usize> {
        let found = self
            .report
            .item_views
            .iter()
            .find(|v| std::ptr::eq(v.rec.as_ptr(), Rc::as_ptr(rec)));
        found.map(|v| v.key)
    }
}
