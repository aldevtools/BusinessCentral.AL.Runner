//! The view a data item starts with: each start of an item, a nested one's start for every row of its parent included, gives the
//! item's record the view it had before OnPreReport. What another item's trigger, or the item's own trigger in its last start, set on
//! the view is gone (assumption `report-item-view-each-start`). That view is the one a SetTableView gave, or none, under the
//! DataItemTableView and what the request page filters: what OnInitReport or a procedure of the report set is gone too.
//! Entry points: `start_from_given_views` and `code_views_showed` (by `report_prepare`), `keep_item_views` and `item_views_after_pre_report` (by `report_triggers_and_items`), `restart_item_view` and
//! `left_view_showed` (by `report_item`).

use super::*;
use crate::records::{View, has_filter};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::FieldFilter;
use al_data::TableDef;

/// The view of one data item before OnPreReport (`Run::start_views`).
pub(crate) struct StartView {
    item: ItemRef,
    rec: Rec,
    view: View,
}

/// What a start of a data item took from its record: the view the record held, and the one it started with.
pub(super) struct LeftView {
    left: View,
    start: View,
}

/// How a report starts, for what its own code set on the data items before the start.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) enum ItemStart {
    /// Run, RunModal or an Execute without parameters: the loss of the filters is pinned
    /// (corpus:"LT Y86 Filter Tests" Y86_ProcedureFilter_*).
    Run,
    /// SaveAs or RunRequestPage without parameters.
    Unpinned,
    /// A start with parameters, which put views of their own on the items.
    Parameters,
}

impl ItemStart {
    /// The start of a SaveAs or RunRequestPage, which gets parameters or not.
    pub(super) fn unpinned(parameters: bool) -> Self {
        if parameters { Self::Parameters } else { Self::Unpinned }
    }
}

impl Session {
    /// Gives each own data item of report `inst`, which starts now, the view its SetTableView gave it, or none: what OnInitReport or a
    /// procedure of the report set on it is gone, for Run, RunModal, Execute, SaveAs and RunRequestPage
    /// (corpus-pr3194:"QCL Item View Tests"/Plain_Caller, corpus-pr3194:"QCL Item View Tests"/Caller_Execute,
    /// corpus-pr3194:"QCL Item View Tests"/SaveAs_CallerKey, corpus-pr3194:"QCL Item View Tests"/Caller_ParametersOk,
    /// corpus-pr3194:"QCL Start View Tests"/ViewReset_Plain, corpus-pr3194:"QCL Start View Tests"/InitKey_Plain). Not measured,
    /// and so as they are: the items of an extension and a start with parameters. A SaveValues report has an owner of its own
    /// (`start_item_views`). Returns what it took and no pin covers, for `code_views_showed`.
    pub(super) fn start_from_given_views(
        &mut self,
        inst: &Inst,
        how: ItemStart,
    ) -> Result<Vec<(Rec, LeftView)>, Signal> {
        let object = inst.borrow().object as usize;
        let mut taken = Vec::new();
        if how == ItemStart::Parameters || self.object_saves_values(object) {
            return Ok(taken);
        }
        for (slot, rec) in self.own_item_records(inst) {
            let start = self.report.view_given_to(&rec).cloned().unwrap_or_else(View::first);
            let t = self.table(&rec)?;
            let mut left = View::of(&rec.borrow());
            if unchanged(&left, &start, &t) {
                continue;
            }
            start.clone().put(&mut rec.borrow_mut());
            if how == ItemStart::Run {
                left.filters.retain(|f| f.group != 0 || holds(&start.filters, f));
            }
            // A DataItemTableView that sorts goes over the order, whoever set it.
            if self.item_view_sorts(object, slot) {
                (left.key, left.adhoc) = (start.key, start.adhoc.clone());
                (left.ascending, left.field_descending) = (start.ascending, start.field_descending);
            }
            taken.push((rec, LeftView { left, start }));
        }
        Ok(taken)
    }

    /// Passes the run through the assumption when a view `start_from_given_views` took away would have shown: the
    /// `DataItemTableView`s are in force now.
    pub(super) fn code_views_showed(&self, taken: Vec<(Rec, LeftView)>) {
        for (rec, left) in taken {
            self.left_view_showed(Some(left), &rec);
        }
    }

    /// Notes the view of each data item of `run` before OnPreReport.
    pub(super) fn keep_item_views(&self, run: &Run) -> Result<(), Signal> {
        let mut kept = Vec::new();
        for item in run.all_items() {
            let rec = self.report_item_record(run, item)?;
            let view = View::of(&rec.borrow());
            kept.push(StartView { item, rec, view });
        }
        *run.start_views.borrow_mut() = kept;
        Ok(())
    }

    /// Gives each data item the view it had before OnPreReport (`after_pre_report`).
    pub(super) fn item_views_after_pre_report(&mut self, run: &Run) -> Result<(), Signal> {
        for s in run.start_views.borrow().iter() {
            self.after_pre_report(&run.base, &s.rec, s.view.clone(), matches!(s.item, ItemRef::Base(_)))?;
        }
        Ok(())
    }

    /// Gives data item `r`, which starts now, the view it had before OnPreReport: an earlier item's trigger, a trigger of its
    /// parent and its own triggers in an earlier start set nothing that lasts
    /// (corpus-pr3194:"QCL View Tests"/Nested_Range_Item, corpus-pr3194:"QCL Item View Tests"/Plain_APre,
    /// corpus-pr3194:"QCL Item View Tests"/Plain_BRow, corpus-pr3194:"QCL Item View Tests"/Plain_BNPre). `None` when the
    /// record holds that view already. A record a `ClearAll` put in the variable is not the one the view was noted of: it stays.
    pub(super) fn restart_item_view(&self, run: &Run, r: ItemRef, rec: &Rec) -> Result<Option<LeftView>, Signal> {
        let views = run.start_views.borrow();
        let Some(kept) = views.iter().find(|s| s.item == r && Rc::ptr_eq(&s.rec, rec)) else {
            return Ok(None);
        };
        let t = self.table(rec)?;
        let mut left = View::of(&rec.borrow());
        // The item's own link filters of its last start are set again right after this.
        let link = &run.item(r).link;
        left.filters
            .retain(|f| f.group != LINK_GROUP || !link.iter().any(|&(own, _)| own == f.field));
        // The filters of the DataItemTableView count too: a Reset or Clear takes them away
        // (corpus-pr3194:"QCL Item View Tests"/A_Reset, corpus-pr3194:"QCL Item View Tests"/A_Clear).
        if unchanged(&left, &kept.view, &t) {
            return Ok(None);
        }
        kept.view.clone().put(&mut rec.borrow_mut());
        Ok(Some(LeftView {
            left,
            start: kept.view.clone(),
        }))
    }

    /// Passes the run through the assumption when the view `restart_item_view` took away would have shown: `rec` has passed its
    /// OnPreDataItem triggers, and a part of the view they did not set again is another one than it would have been.
    pub(super) fn left_view_showed(&self, taken: Option<LeftView>, rec: &Rec) {
        if taken.is_some_and(|t| t.shows_in(&View::of(&rec.borrow()))) {
            assume(Assumption::ReportItemViewEachStart);
        }
    }
}

impl LeftView {
    /// Whether `now` has a part of the view as the start gave it that the left view had otherwise.
    fn shows_in(&self, now: &View) -> bool {
        let (left, start) = (&self.left, &self.start);
        let order = |v: &View| (v.key, v.adhoc.clone(), v.ascending, v.field_descending);
        let marks = |v: &View| (v.marked_only, v.marks.len());
        (order(left) != order(start) && order(now) == order(start))
            || (marks(left) != marks(start) && marks(now) == marks(start))
            || (left.filter_group != start.filter_group && now.filter_group == start.filter_group)
            || (left.filters.iter().filter(|f| !holds(&start.filters, f)))
                .chain(start.filters.iter().filter(|f| !holds(&left.filters, f)))
                .any(|f| same_on_field(&now.filters, &start.filters, f))
    }
}

/// Whether `left` is the view `start` itself.
fn unchanged(left: &View, start: &View, t: &TableDef) -> bool {
    left.same_beside_filters(start, t)
        && left.filters.len() == start.filters.len()
        && left.filters.iter().zip(start.filters.iter()).all(|(a, b)| a.identical(b))
}

/// `has_filter`, also for a filter it never finds equal to itself, as `@` alone.
fn holds(list: &[FieldFilter], f: &FieldFilter) -> bool {
    list.iter().any(|g| g.identical(f)) || has_filter(list, f)
}

/// Whether `a` and `b` filter the field and group of `f` alike.
fn same_on_field(a: &[FieldFilter], b: &[FieldFilter], f: &FieldFilter) -> bool {
    let within = |list: &[FieldFilter], other: &[FieldFilter]| {
        (list.iter().filter(|g| g.field == f.field && g.group == f.group)).all(|g| holds(other, g))
    };
    within(a, b) && within(b, a)
}
