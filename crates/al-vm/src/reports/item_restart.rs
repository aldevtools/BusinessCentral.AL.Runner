//! The view a data item starts with: each start of an item, a nested one's start for every row of its parent included, gives the
//! item's record the view it had before OnPreReport. What another item's trigger, or the item's own trigger in its last start, set on
//! the view is gone (assumption `report-item-view-each-start`).
//! Entry points: `keep_item_views` and `item_views_after_pre_report` (by `report_triggers_and_items`), `restart_item_view` and
//! `left_view_showed` (by `report_item`).

use super::*;
use crate::records::{View, has_filter};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::FieldFilter;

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

impl Session {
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
        // `runs_as` does not compare the filters of the DataItemTableView, which a Reset or Clear takes away
        // (corpus-pr3194:"QCL Item View Tests"/A_Reset, corpus-pr3194:"QCL Item View Tests"/A_Clear).
        if left.runs_as(&kept.view, &t) && crate::records::same_filters(&left.filters, &kept.view.filters) {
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
            || (left.filters.iter().filter(|f| !has_filter(&start.filters, f)))
                .chain(start.filters.iter().filter(|f| !has_filter(&left.filters, f)))
                .any(|f| same_on_field(&now.filters, &start.filters, f))
    }
}

/// Whether `a` and `b` filter the field and group of `f` alike.
fn same_on_field(a: &[FieldFilter], b: &[FieldFilter], f: &FieldFilter) -> bool {
    let on = |list: &[FieldFilter]| -> Vec<FieldFilter> {
        let own = list.iter().filter(|g| g.field == f.field && g.group == f.group);
        own.cloned().collect()
    };
    crate::records::same_filters(&on(a), &on(b))
}
