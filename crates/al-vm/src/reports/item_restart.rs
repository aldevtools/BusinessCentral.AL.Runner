//! The view a data item starts with: each start of an item, a nested one's start for every row of its parent included, gives the
//! item's record the view it had before OnPreReport. What another item's trigger, or the item's own trigger in its last start, set on
//! the view is gone (assumption `report-item-view-each-start`). That view is the one a SetTableView gave, or none, under the
//! DataItemTableView and what the request page filters: what OnInitReport or a procedure of the report set is gone too.
//! Entry points: `start_from_given_views` and `code_views_showed` (by `report_prepare`), `keep_item_views` and `item_views_after_pre_report` (by `report_triggers_and_items`), `restart_item_view` and
//! `left_view_showed` (by `report_item`).

use super::*;
use crate::records::{View, has_filter};
use crate::state::GivenView;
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
pub(super) enum ItemStart<'a> {
    /// Run, RunModal or an Execute without parameters: the loss of the filters is pinned
    /// (corpus:"LT Y86 Filter Tests" Y86_ProcedureFilter_*).
    Run,
    /// An Execute with these parameters, a SaveAs with these or none (an empty text), or a RunRequestPage without.
    Unpinned(&'a str),
    /// A RunRequestPage with these parameters.
    PageParameters(&'a str),
}

impl ItemStart<'_> {
    /// The data items the parameters name: each gets its view from them, over what it holds.
    fn named(&self) -> Vec<String> {
        match self {
            Self::Run => Vec::new(),
            Self::Unpinned(xml) | Self::PageParameters(xml) => {
                let views = crate::pages::request::parameter_item_views(xml);
                views.into_iter().map(|(name, _)| name).collect()
            }
        }
    }
}

impl Session {
    /// Gives each own data item of report `inst`, which starts now, the view its SetTableView gave it, or none: what OnInitReport or a
    /// procedure of the report set on it is gone, for Run, RunModal, Execute, SaveAs and RunRequestPage
    /// (corpus-pr3257:"QCL Item View Tests"/Plain_Caller, corpus-pr3257:"QCL Item View Tests"/Caller_Execute,
    /// corpus-pr3257:"QCL Item View Tests"/SaveAs_CallerKey, corpus-pr3257:"QCL Item View Tests"/Caller_ParametersOk,
    /// corpus-pr3257:"QCL Start View Tests"/ViewReset_Plain, corpus-pr3257:"QCL Start View Tests"/InitKey_Plain), and for an
    /// Execute or SaveAs with parameters that do not name the item (corpus-pr3257:"QCL Start Param Tests"/Other_Range_Execute,
    /// corpus-pr3257:"QCL Start Param Tests"/Other_ViewRange_Execute, corpus-pr3257:"QCL Start Param Tests"/Other_Init_Save). A
    /// RunRequestPage with parameters that do not name it is the other way round (`without_given`). An item the parameters
    /// name and the items of an extension stay as they are. A SaveValues report has an owner of its own (`start_item_views`).
    /// Returns what it took and no pin covers, for `code_views_showed`.
    pub(super) fn start_from_given_views(
        &mut self,
        inst: &Inst,
        how: ItemStart,
    ) -> Result<Vec<(Rec, LeftView)>, Signal> {
        let object = inst.borrow().object as usize;
        let mut taken = Vec::new();
        if self.object_saves_values(object) {
            return Ok(taken);
        }
        for (slot, rec) in self.items_not_named(inst, how) {
            let t = self.table(&rec)?;
            let mut left = View::of(&rec.borrow());
            let given = self.report.view_given_to(&rec);
            let start = match (how, given) {
                (ItemStart::PageParameters(_), None) => continue,
                (ItemStart::PageParameters(_), Some(given)) => match without_given(&left, given) {
                    Some(own) => own,
                    None => continue,
                },
                (_, Some(given)) => given.view.clone(),
                (_, None) => View::first(),
            };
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

    /// The own data items of `inst` that the parameters of the start do not name: (global slot, record).
    fn items_not_named(&self, inst: &Inst, how: ItemStart) -> Vec<(usize, Rec)> {
        let named = how.named();
        let object = inst.borrow().object as usize;
        let report = self.engine.program.objects[object].report.as_ref();
        let is_named = |slot: usize| {
            (report.iter().flat_map(|r| &r.items)).any(|i| i.slot == Some(slot) && named.contains(&i.name))
        };
        let mut items = self.own_item_records(inst);
        items.retain(|&(slot, _)| !is_named(slot));
        items
    }

    /// Refuses the run after a refused close of a RunRequestPage with `parameters` when a data item they do not name got a view from
    /// SetTableView that `without_given` does not serve: no cell measured it. Main refused every such run.
    pub(super) fn refuse_given_view_unmeasured(&self, inst: &Inst, parameters: Option<&str>) -> Result<(), Signal> {
        let Some(xml) = parameters else { return Ok(()) };
        let unmeasured = |(_, rec): &(usize, Rec)| (self.report.view_given_to(rec)).is_some_and(|g| !g.measured());
        if (self.items_not_named(inst, ItemStart::PageParameters(xml)).iter()).any(unmeasured) {
            return unsupported(
                "a refused close of a RunRequestPage with parameters, with a SetTableView of a key, a direction or marks, or over a view the item had (not pinned)",
            );
        }
        Ok(())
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
    /// (corpus-pr3257:"QCL View Tests"/Nested_Range_Item, corpus-pr3257:"QCL Item View Tests"/Plain_APre,
    /// corpus-pr3257:"QCL Item View Tests"/Plain_BRow, corpus-pr3257:"QCL Item View Tests"/Plain_BNPre), in a SaveValues
    /// report too, whose stored filters are part of that view
    /// (corpus-pr3257:"QCL Saved View Tests"/SavedKept_Earlier_NoPage,
    /// corpus-pr3257:"QCL Saved View Tests"/SavedKept_Nested_Page). `None` when the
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
        // (corpus-pr3257:"QCL Item View Tests"/A_Reset, corpus-pr3257:"QCL Item View Tests"/A_Clear).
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

impl GivenView {
    /// Whether the cells of a RunRequestPage with parameters measured it: filters of group 0, on an item that held no view.
    fn measured(&self) -> bool {
        self.over_none && self.view.only_filters() && self.view.filters.iter().all(|f| f.group == 0)
    }
}

/// The view a data item that a RunRequestPage's parameters do not name starts with: `left` without the filters SetTableView `given`
/// it. What the report's code set after that stays (corpus-pr3257:"QCL Start Param Tests"/Other_View_Leave,
/// corpus-pr3257:"QCL Start Param Tests"/Other_ViewRange_Leave, corpus-pr3257:"QCL Start Param Tests"/Other_ViewRange_Ok,
/// corpus-pr3257:"QCL Start Param Tests"/Other_ViewReset_Leave). `None` for a given view no cell measured: it stays, as before.
fn without_given(left: &View, given: &GivenView) -> Option<View> {
    given.measured().then(|| {
        let mut own = left.clone();
        own.filters.retain(|f| !holds(&given.view.filters, f));
        own
    })
}

/// Whether `left` is the view `start` itself.
fn unchanged(left: &View, start: &View, t: &TableDef) -> bool {
    left.same_beside_filters(start, t)
        && left.filters.len() == start.filters.len()
        && left
            .filters
            .iter()
            .zip(start.filters.iter())
            .all(|(a, b)| a.identical(b))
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
