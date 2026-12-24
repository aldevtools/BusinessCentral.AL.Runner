//! A data item's `DataItemTableView`: the filters it gives the item's record in filter group [`ITEM_VIEW_GROUP`], and the
//! questions about them other modules ask. A record handed by value from its data item's `OnAfterGetRecord` while
//! it still holds those filters (`Session::own_item_view_handed`, by `records/by_value_view.rs`) is the shape
//! corpus PR 1450 measured: BC hands the copy none of them (record/filters/ByValueRecordView.al codeunit 78731
//! `ByValue_ReportProcedure_DataItemView` :1675 and `_DataItemViewToCodeunit` :1690), also read descending, on a child data
//! item that also holds its DataItemLink, and to another instance of the report (corpus PR 1544,
//! record/filters/ByValueDataItemView.al:220-261 and :476-517, al-runner issue 8838). A filter
//! that a SetTableView or code sets in that group and a copy of the record are not that shape, so the question needs this
//! record of what the run set, not the group number. A copy keeps the note of the filters it took over
//! (`RecordState::item_view`), because no cell measures whether BC treats them as filters that code set.
//!
//! Entry points: `apply_item_view` (by `report_prepare`), `own_item_view_handed` (by
//! `records/by_value_view.rs` `by_value_view` and `item_row_handed`), `item_view_key` (by `item_row_handed`),
//! `item_view_apart` (by every gate that names filter group 2 and can get a data item's record), `item_view_gave` (by
//! `pages/request.rs` `parameter_view`).

use super::*;
use al_builtins::filter::FieldFilter;
use al_builtins::value::RecordState;
use std::rc::Weak;

/// The filter group of the filters a `DataItemTableView` gives its item, beside a filter a SetTableView set there on another
/// field: `item` reads `g2={Blocked: No}` in
/// corpus:"BTS Scope Page Tests"/Report_Run_Plain and
/// `2:Status: Open, Amount: >15, Flag: Yes` in corpus:"BVH Hand On Tests"/B_ReportSender_HandOn_Group2AndKey. They stay in
/// force next to the link filter (group `LINK_GROUP`), on the link field too: the child shows the rows that satisfy both
/// (corpus:"LT F3 Report Probes"/LinkFilter_InItemView, corpus:"LT F3 Report Probes"/LinkFilter_CallerViewOverItemView).
const ITEM_VIEW_GROUP: i32 = 2;

/// The number that stands for the view where BC's treatment of it is not measured, as before al-runner issue 9960. Two uses:
/// - The view filters a field on which the item already holds a filter in [`ITEM_VIEW_GROUP`] (a SetTableView or a procedure
///   of the report set it). Whether BC keeps one of the two or both is not measured: the view stands in this group, both
///   count, and only the item's own filter shows in group 2.
/// - The gates that name filter group 2 and read a data item's record see the view in this group
///   ([`item_view_apart`]), so that a cell measured for a filter that code or a page set in group 2 does not serve
///   the view.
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
    /// The key the record held when the view was put in force (`item_view_key`).
    key: usize,
}

/// Whether `f` is one of `filters`: field, group and expression.
fn is_one_of(f: &FieldFilter, filters: &[FieldFilter]) -> bool {
    filters
        .iter()
        .any(|g| f.field == g.field && f.group == g.group && f.expr.identical(&g.expr))
}

/// Whether `f`, a filter of `r`, is one a `DataItemTableView` gave it or the record it took its filters from
/// ([`RecordState::item_view`]).
pub(crate) fn item_view_gave(r: &RecordState, f: &FieldFilter) -> bool {
    // Group 5 is the view's here whoever set the filter, as before al-runner issue 9960.
    f.group == ITEM_VIEW_APART_GROUP || r.item_view.as_ref().is_some_and(|v| is_one_of(f, v))
}

/// The state `r` with the filters a `DataItemTableView` gave it moved to [`ITEM_VIEW_APART_GROUP`]; `None` for a record that
/// holds none of them.
pub(crate) fn item_view_apart(r: &RecordState) -> Option<RecordState> {
    let view = r.item_view.as_ref()?;
    if !r.filters.iter().any(|f| is_one_of(f, view)) {
        return None;
    }
    let mut s = r.clone();
    for f in s.filters.iter_mut().filter(|f| is_one_of(f, view)) {
        f.group = ITEM_VIEW_APART_GROUP;
    }
    Some(s)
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
        // A view that only sorts leaves the filters a SetTableView gave the item in force
        // (reports/TestReportRuntimeContracts.al:393-410).
        let kept = rec.borrow().filters.clone();
        let clauses = crate::views::view_clauses(&view);
        // A view that only filters keeps the key and direction a SetTableView gave the item (corpus
        // corpus:"LT P163 Report View"/P163_SetTableView_OverWhere_KeyOfTheView: key Txt, 4|3|2).
        let kept_order = {
            let r = rec.borrow();
            (r.key, r.adhoc.clone(), r.ascending, r.field_descending)
        };
        // The filters of a DataItemTableView are the report's, not the record's: GetFilters does not show them, in
        // OnPostReport either (corpus:"PA Report Contracts"/TriggerOrder_NestedAndSecondItem).
        self.set_view_in(&rec, &t, &view, Some(ITEM_VIEW_GROUP), false, false, false)?;
        if !clauses.sorting {
            let mut r = rec.borrow_mut();
            (r.key, r.adhoc, r.ascending, r.field_descending) = kept_order;
        }
        let mut view_filters = Vec::new();
        if clauses.filters {
            let set = rec.borrow().filters.clone();
            view_filters.extend(set.iter().filter(|f| f.group == ITEM_VIEW_GROUP).cloned());
        }
        // A view that filters adds its own filters to the ones a SetTableView gave the item. An instance that runs again
        // still holds the ones its earlier run added.
        let earlier = self.item_view_of(&rec).map_or(&[][..], |v| &v.filters);
        let mut filters: Vec<FieldFilter> = kept.iter().filter(|f| !is_one_of(f, earlier)).cloned().collect();
        let clash = |v: &FieldFilter| filters.iter().any(|f| f.group == ITEM_VIEW_GROUP && f.field == v.field);
        if view_filters.iter().any(clash) {
            for f in &mut view_filters {
                f.group = ITEM_VIEW_APART_GROUP;
            }
        }
        filters.extend(view_filters.iter().cloned());
        {
            // The view of another data item that a SetTableView handed over stays noted beside the item's own.
            let mut r = rec.borrow_mut();
            let handed = r.item_view.iter().flat_map(|v| v.iter());
            let mut held: Vec<FieldFilter> = handed.filter(|f| is_one_of(f, &filters)).cloned().collect();
            for f in &view_filters {
                if !is_one_of(f, &held) {
                    held.push(f.clone());
                }
            }
            r.item_view = (!held.is_empty()).then(|| Rc::new(held));
            r.filters = filters.into();
        }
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
            filters: view_filters,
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

    /// The key the record `rec` of a data item held when the run put its `DataItemTableView` in force
    /// (the key that view sorts by, or the one a SetTableView gave it); `None` for any other record.
    pub(crate) fn item_view_key(&self, rec: &Rec) -> Option<usize> {
        self.item_view_of(rec).map(|v| v.key)
    }
}
