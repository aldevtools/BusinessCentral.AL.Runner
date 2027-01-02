//! The view each data item of a SaveValues report starts a run with (corpus pull request 2736, "RPT SVS Item Start Tests";
//! assumption `report-ext-save-values`).
//!
//! A run starts a data item from what OnInitReport left on it, with the stored view put over it at the first use, or from the
//! caller's `SetTableView`. What a procedure of the report sets on it between the first use and the run never counts. So the first
//! use keeps a copy of each view (`Taken::items`), `SetTableView` renews it, and the start puts it back. A report without
//! SaveValues (issue 11879) and the data items a reportextension adds stay out of that. What OnPreReport does to a view is gone at
//! OnPreDataItem for every report and every data item (`after_pre_report`).
//! Entry points: `start_item_views` (by `values.rs`), `after_pre_report` (by `reports.rs`).

use super::values::{BodyLeft, Saved, user_filters};
use super::*;
use crate::hostvalues::same_value;
use crate::records::View;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::FieldFilter;
use al_builtins::value::{Instance, RecordState};
use al_data::TableDef;

impl View {
    /// The view of a record nothing touched.
    pub(crate) fn first() -> Self {
        Self {
            filters: Vec::new().into(),
            decimal_cut_filters: Vec::new(),
            filter_group: 0,
            key: 0,
            adhoc: None,
            ascending: true,
            field_descending: 0,
            marks: Vec::new(),
            marked_only: false,
        }
    }

    /// Whether this is the view of a record nothing touched.
    pub(crate) fn is_first(&self) -> bool {
        self.filters.is_empty() && self.only_filters()
    }

    /// Whether nothing but filters was set on this view.
    pub(crate) fn only_filters(&self) -> bool {
        (self.filter_group, self.key, self.ascending, self.field_descending) == (0, 0, true, 0)
            && self.adhoc.is_none()
            && !self.marked_only
            && self.marks.is_empty()
    }

    /// Whether a run on this view and one on `other` show the same: `selects_as`, with the same filter group active.
    fn runs_as(&self, other: &Self, t: &TableDef) -> bool {
        self.filter_group == other.filter_group && self.selects_as(other, t)
    }

    /// Whether this view and `other` are the same but for their filters: sorting, marks and active filter group.
    pub(crate) fn same_beside_filters(&self, other: &Self, t: &TableDef) -> bool {
        self.filter_group == other.filter_group && self.sorts_and_marks_as(other, t)
    }

    /// Whether this view and `other` have the same filters, sorting and marks. The active filter group does not count.
    fn selects_as(&self, other: &Self, t: &TableDef) -> bool {
        crate::records::same_filters(&user_filters(&self.filters), &user_filters(&other.filters))
            && same_order(&self.filters, &other.filters)
            && self.sorts_and_marks_as(other, t)
    }

    fn sorts_and_marks_as(&self, other: &Self, t: &TableDef) -> bool {
        (self.key, &self.adhoc, self.descends(t)) == (other.key, &other.adhoc, other.descends(t))
            && self.marked_only == other.marked_only
            && self.marks.len() == other.marks.len()
            && (self.marks.iter().zip(&other.marks))
                .all(|(a, b)| a.len() == b.len() && a.iter().zip(b).all(|(a, b)| same_value(a, b)))
    }

    /// The fields of the sorting that run descending, as bits of `RecordState::field_descending`.
    fn descends(&self, t: &TableDef) -> u32 {
        // `t` holds the ad hoc key of the record it was looked up for, which is not always this view's.
        let key = match &self.adhoc {
            Some((at, fields)) if *at == self.key => fields,
            _ => &t.keys[self.key],
        };
        let all = crate::records::field_direction::sorting_bits(key, &t.keys[0]);
        if self.ascending {
            self.field_descending & all
        } else {
            all
        }
    }
}

/// Whether the filters of each field stand in the same order, that of its `DataItemTableView` included: the request page shows the
/// first one of a field (Init_G2_GF_P).
fn same_order(a: &[FieldFilter], b: &[FieldFilter]) -> bool {
    let groups = |of: &[FieldFilter], field: usize| -> Vec<i32> {
        (of.iter().filter(|f| f.field == field)).map(|f| f.group).collect()
    };
    a.iter().all(|f| groups(a, f.field) == groups(b, f.field))
}

/// The view of `r`, a record that took the stored view `stored` over `first`, without what it took: a filter list, a sort key or a
/// direction nothing set since is that of `first` again.
fn without_stored(r: &RecordState, first: &View, stored: &Rec) -> View {
    let mut own = View::of(r);
    let mut took = r.working_copy();
    first.clone().put(&mut took);
    merge_stored(&mut took, &stored.borrow());
    if crate::records::same_filters(&user_filters(&own.filters), &user_filters(&took.filters)) {
        own.filters = first.filters.clone();
        own.decimal_cut_filters = first.decimal_cut_filters.clone();
    }
    if (own.key, &own.adhoc) == (took.key, &took.adhoc) {
        (own.key, own.adhoc) = (first.key, first.adhoc.clone());
    }
    if (own.ascending, own.field_descending) == (took.ascending, took.field_descending) {
        (own.ascending, own.field_descending) = (first.ascending, first.field_descending);
    }
    own
}

/// The filters of `filters` that a request page stores from an item with filter group `active` active, given as those of group 0. BC
/// holds the filters of a `DataItemTableView` in group 2, so they are stored with that group (Stored_WGF_U).
fn stored_filters(filters: &[FieldFilter], active: i32) -> Vec<FieldFilter> {
    let of_view = |f: &&FieldFilter| active == 2 && f.group == crate::reports::ITEM_VIEW_GROUP;
    (filters.iter().filter(|f| f.group == active || of_view(f)))
        .map(|f| FieldFilter { group: 0, ..f.clone() })
        .collect()
}

/// Puts the view a request page stored over the view `r` holds. It stored the filters of the filter group active on its item, and they
/// replace those of the group active on `r`, also when it stored none (Stored_IGS_U, Stored_WGF_U, Init_G_F_U, Init_G3_F_U,
/// Init_GS_V_U). Its key replaces the key, and the direction is descending when either is. The other filter groups, the marks and
/// `MarkedOnly` of `r` stay; those of the stored record are not kept. In group 2 the filters of the `DataItemTableView` replace a stored
/// filter on their field. Of two filters on one field the request page shows the first: the stored filters go after what OnInitReport set and before the `DataItemTableView` (Init_G2B_GF_P, Init_N_GF_P), but after
/// both where OnInitReport set a filter in group 2 (Init_G2_GF_P).
fn merge_stored(r: &mut RecordState, stored: &RecordState) {
    let to = r.filter_group;
    let of_view = |f: &&FieldFilter| f.group == crate::reports::ITEM_VIEW_GROUP;
    let over = |held: &[FieldFilter], new: &[FieldFilter]| -> Vec<FieldFilter> {
        let mut out: Vec<FieldFilter> = (held.iter().filter(|f| f.group != to && !of_view(f)))
            .cloned()
            .collect();
        let view_first = out.iter().any(|f| f.group == 2);
        let view: Vec<FieldFilter> = held.iter().filter(of_view).cloned().collect();
        let stored: Vec<FieldFilter> = (stored_filters(new, stored.filter_group).into_iter())
            .filter(|f| to != 2 || view.iter().all(|v| v.field != f.field))
            .map(|f| FieldFilter { group: to, ..f })
            .collect();
        if view_first {
            out.extend(view.into_iter().chain(stored));
        } else {
            out.extend(stored.into_iter().chain(view));
        }
        out
    };
    r.filters = over(&r.filters, &stored.filters).into();
    r.decimal_cut_filters = over(&r.decimal_cut_filters, &stored.decimal_cut_filters);
    if (r.key, &r.adhoc) != (stored.key, &stored.adhoc) || !stored.ascending {
        r.field_descending = 0;
    }
    (r.key, r.adhoc) = (stored.key, stored.adhoc.clone());
    r.ascending &= stored.ascending;
}

/// Whether a later start takes the same from a request page that stored the view `a` and from one that stored `b` (`merge_stored`).
fn stores_same(a: &View, b: &View) -> bool {
    crate::records::same_filters(
        &stored_filters(&a.filters, a.filter_group),
        &stored_filters(&b.filters, b.filter_group),
    ) && (a.key, &a.adhoc, a.ascending) == (b.key, &b.adhoc, b.ascending)
}

/// The stored record of the report's own data item in global `slot` that a start takes, with the request page (`page`) or without it.
/// Without it, an item the report body changed counts with the filter group the body left (`BodyLeft`).
pub(super) fn stored_item(stored: &Saved, slot: usize, page: bool) -> Option<Rec> {
    let held = match stored.iter().find(|(o, s, _)| o.is_none() && *s == slot) {
        Some((.., Value::Record(r))) => r,
        _ => return None,
    };
    match stored.body_left(slot).filter(|_| !page) {
        None => Some(held.clone()),
        Some(left) if left.changed => None,
        Some(left) => {
            let mut held = held.borrow().working_copy();
            held.filter_group = left.group;
            Some(Rc::new(RefCell::new(held)))
        }
    }
}

/// An own data item that holds the stored view it took: its report instance and global slot, the view it held before, and the stored
/// record.
struct OnStored<'a> {
    inst: Rc<RefCell<Instance>>,
    slot: usize,
    first: &'a View,
    stored: Rec,
}

/// How a run starts its data items.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) enum ItemStart {
    /// With the request page.
    Page,
    /// Without it, or with the page of `RunRequestPage`. `hides`: a start another report makes without the filters a procedure set
    /// (`hide_procedure_filters`), a Run, RunModal or Execute without parameters.
    Unshown { hides: bool },
    /// A static Execute or SaveAs: neither OnInitReport nor a stored view counts.
    First { hides: bool },
}

impl Session {
    /// The view of each of the report's own data items of `inst`, in the order of the report; empty for an object that is no report.
    pub(in crate::pages) fn item_view_copies(&self, inst: &Rc<RefCell<Instance>>) -> Vec<View> {
        let own = self.own_item_records(inst);
        own.iter().map(|(_, rec)| View::of(&rec.borrow())).collect()
    }

    /// Fills `Saved::body_left` of `saved`, the values the request page of `inst` is about to store over `before`. `page`: the views
    /// its data items had before the report body ran, where the store comes after the run (`SaveAsXml`). Each stored record gets
    /// the filter group of the page: the next request page shows the filters of that group.
    pub(super) fn note_body_views(
        &self,
        inst: &Rc<RefCell<Instance>>,
        page: Option<&[View]>,
        saved: &mut Saved,
        before: &Saved,
    ) {
        for (at, (slot, _)) in self.own_item_records(inst).into_iter().enumerate() {
            let Some(stored) = stored_item(saved, slot, true) else {
                continue;
            };
            let mut left = None;
            if let Some(page) = page.and_then(|views| views.get(at)) {
                let body = View::of(&stored.borrow());
                let changed = !stores_same(&body, page);
                if changed || body.filter_group != page.filter_group {
                    let group = body.filter_group;
                    left = Some(BodyLeft { slot, group, changed });
                    stored.borrow_mut().filter_group = page.filter_group;
                }
            }
            // The page opened with what an earlier report body left, and stores it again. The filter group that body left can hold
            // other filters now, such as one OnInitReport set.
            let now = View::of(&stored.borrow());
            let same = |held: Rec| stores_same(&now, &View::of(&held.borrow()));
            if left.is_none() && stored_item(before, slot, true).is_some_and(same) {
                left = before.body_left(slot).map(|mut left| {
                    let mut in_left = now.clone();
                    in_left.filter_group = left.group;
                    left.changed |= !stores_same(&in_left, &now);
                    left
                });
            }
            saved.body_left.extend(left);
        }
    }

    /// The report's own data items of `inst`: (global slot, record).
    pub(crate) fn own_item_records(&self, inst: &Rc<RefCell<Instance>>) -> Vec<(usize, Rec)> {
        let i = inst.borrow();
        let report = self.engine.program.objects[i.object as usize].report.as_ref();
        (report.iter().flat_map(|r| &r.items))
            .filter_map(|item| item.slot)
            .filter_map(|slot| match &i.globals[slot] {
                Value::Record(rec) => Some((slot, rec.clone())),
                _ => None,
            })
            .collect()
    }

    /// The view of a run's parameters went over data item `rec` of `inst`, which held `before`: its direction is descending when
    /// either is, as with a stored view (`merge_stored`). Only for an own item of a SaveValues report the caller gave no view.
    pub(crate) fn parameter_view_applied(&mut self, inst: &Rc<RefCell<Instance>>, rec: &Rec, before: View) {
        let object = inst.borrow().object as usize;
        let own = self.own_item_records(inst).iter().any(|(_, r)| Rc::ptr_eq(r, rec));
        let turned = !before.ascending && rec.borrow().ascending;
        if turned && own && self.object_saves_values(object) && self.report.view_filters_of(rec).is_none() {
            rec.borrow_mut().ascending = false;
            self.rests_on_stored(inst);
        }
    }

    /// The caller gave data item `rec` of `inst` a view (`report_set_view`): the run starts from it.
    pub(crate) fn callers_item_view(&mut self, inst: &Rc<RefCell<Instance>>, rec: &Rec) {
        let Some(at) = (self.own_item_records(inst).iter()).position(|(_, own)| Rc::ptr_eq(own, rec)) else {
            return;
        };
        if let Some(t) = self.taken_of_mut(inst) {
            if let Some(copy) = t.items.get_mut(at) {
                *copy = View::of(&rec.borrow());
                rec.borrow_mut()
                    .view_assumptions
                    .remove(&Assumption::ReportExtSaveValues);
            }
        }
    }

    /// Gives data item `rec` of `inst` the view `before` back that it held before OnPreReport, whatever started the run: the
    /// filters (reports/TestReportRuntimeContracts.al:371-390), the key, the direction, the marks and the filter group
    /// (corpus-pr3257:"QCL View Tests"/View_Key, corpus-pr3257:"QCL View Tests"/View_Mark,
    /// corpus-pr3257:"QCL View Tests"/View_Group). Where more than the filters changed it rests on an assumption:
    /// `report-ext-save-values` for an `own` data item of a SaveValues report (corpus pull request 2736, "RPT SVS Item Start
    /// Tests"), else `report-pre-report-view-gone`.
    pub(crate) fn after_pre_report(
        &mut self,
        inst: &Rc<RefCell<Instance>>,
        rec: &Rec,
        before: View,
        own: bool,
    ) -> Result<(), Signal> {
        let t = self.table(rec)?;
        let more_than_filters = !View::of(&rec.borrow()).same_beside_filters(&before, &t);
        before.put(&mut rec.borrow_mut());
        if more_than_filters {
            let object = inst.borrow().object as usize;
            if own && self.object_saves_values(object) {
                self.rests_on_stored(inst);
            } else {
                assume(Assumption::ReportPreReportViewGone);
            }
        }
        Ok(())
    }

    /// `rec` as an own data item of a report variable between its first use, when it took a stored view that shows
    /// (`RecordState::view_assumptions`), and its start.
    fn item_on_stored(&self, rec: &Rec) -> Option<OnStored<'_>> {
        if !(rec.borrow().view_assumptions).contains(&Assumption::ReportExtSaveValues) {
            return None;
        }
        self.report.stored_taken.iter().find_map(|t| {
            let inst = t.inst.upgrade()?;
            let items = self.own_item_records(&inst);
            let at = items.iter().position(|(_, own)| Rc::ptr_eq(own, rec))?;
            let slot = items[at].0;
            let (first, stored) = (t.items.get(at)?, stored_item(&t.stored, slot, false)?);
            Some(OnStored {
                inst,
                slot,
                first,
                stored,
            })
        })
    }

    /// A copy of data item `rec` that holds what a procedure set on it, but not the stored view it took at its first use; `None` for
    /// a record that holds none, or that is started.
    pub(crate) fn without_stored_view(&self, rec: &Rec) -> Option<Rec> {
        let OnStored { first, stored, .. } = self.item_on_stored(rec)?;
        let mut copy = rec.borrow().working_copy();
        copy.view_assumptions.clear();
        without_stored(&rec.borrow(), first, &stored).put(&mut copy);
        Some(Rc::new(RefCell::new(copy)))
    }

    /// Whether data item `rec`, which took a stored view, shows that view to a method that reads its filters only.
    pub(crate) fn stored_filters_show(&self, rec: &Rec) -> bool {
        self.without_stored_view(rec).is_none_or(|own| {
            let (own, rec) = (own.borrow(), rec.borrow());
            !(crate::records::same_filters(&own.filters, &rec.filters) && same_order(&own.filters, &rec.filters))
        })
    }

    /// Whether data item `rec` runs descending only because its stored view does, so that `SetAscending(.., false)` on a primary key
    /// field that follows the key is accepted and changes nothing (cells Proc_SP_D_* and Proc_SPC_D_* of "RPT SVS Item Start Tests"):
    /// an own item of a SaveValues report variable between its first use and its start, whose `DataItemTableView` sorts, that
    /// OnInitReport left alone and that still holds the stored sorting.
    pub(crate) fn descends_as_stored(&self, rec: &Rec, t: &TableDef) -> bool {
        let Some(on) = self.item_on_stored(rec) else {
            return false;
        };
        let (s, r) = (on.stored.borrow(), rec.borrow());
        let as_stored = (s.ascending, r.ascending) == (false, false) && (s.key, &s.adhoc) == (r.key, &r.adhoc);
        let untouched = on.first.selects_as(&View::first(), t);
        let not_started = self.item_view_key(rec).is_none();
        not_started && as_stored && untouched && self.item_view_sorts(on.inst.borrow().object as usize, on.slot)
    }

    /// Puts the stored view over own data item `rec` at the first use of its report variable. Where that shows, a method that reads
    /// the view of `rec` before the start rests on assumption `report-ext-save-values` (`by_value_view_read`).
    pub(super) fn item_takes_stored(&self, rec: &Rec, stored: &Rec) -> Result<(), Signal> {
        let t = self.table(rec)?;
        let mut r = rec.borrow_mut();
        let before = View::of(&r);
        merge_stored(&mut r, &stored.borrow());
        if !View::of(&r).runs_as(&before, &t) {
            r.view_assumptions.insert(Assumption::ReportExtSaveValues);
        }
        Ok(())
    }

    /// Puts on the report's own data items of `inst` the views its run starts with; `now` is what is stored now, for a variable that
    /// took nothing before. The `DataItemTableView`s are in force already. The run rests on assumption `report-ext-save-values` where a
    /// view then is not the one the pins alone give: what the item holds without the filters a procedure set
    /// (`hide_procedure_filters`), or on the request page all of the stored record.
    pub(super) fn start_item_views(
        &mut self,
        inst: &Rc<RefCell<Instance>>,
        now: Option<&Saved>,
        start: ItemStart,
    ) -> Result<(), Signal> {
        let object = inst.borrow().object as usize;
        let taken = self.taken_of(inst).map(|t| (t.items.clone(), t.stored.clone()));
        let page = start == ItemStart::Page;
        let mut assumed = false;
        for (at, (slot, rec)) in self.own_item_records(inst).into_iter().enumerate() {
            let by_caller = self.report.view_filters_of(&rec).is_some();
            let t = self.table(&rec)?;
            rec.borrow_mut()
                .view_assumptions
                .remove(&Assumption::ReportExtSaveValues);
            let stored_now = now.and_then(|s| stored_item(s, slot, page));
            let (copy, stored) = match &taken {
                Some((items, stored)) => (items.get(at), stored_item(stored, slot, page)),
                None => (None, stored_now.clone()),
            };
            // What a run without the assumption starts from: the item without what it took from the stored view at its first use.
            if let (Some(first), Some(stored), false) = (copy, &stored, by_caller) {
                let mut without = without_stored(&rec.borrow(), first, stored);
                without.filters.retain(|f| f.group != crate::reports::ITEM_VIEW_GROUP);
                without.put(&mut rec.borrow_mut());
                self.first_item_record(object, slot, &rec)?;
            }
            let mut pinned = View::of(&rec.borrow());
            if !matches!(
                start,
                ItemStart::Unshown { hides: false } | ItemStart::First { hides: false }
            ) {
                pinned.filters = self.without_procedure_filters(&rec)?.0;
            }
            if page && !(by_caller && !rec.borrow().filters.is_empty()) {
                if let Some(s) = &stored_now {
                    pinned = View::of(&s.borrow());
                    if let Some(left) = now.and_then(|s| s.body_left(slot)) {
                        pinned.filter_group = left.group;
                    }
                }
            }
            let (copy, stored) = match start {
                ItemStart::First { .. } if !by_caller => (Some(View::first()), None),
                _ => (copy.cloned(), stored),
            };
            if let Some(copy) = copy {
                copy.put(&mut rec.borrow_mut());
                self.first_item_record(object, slot, &rec)?;
            }
            if !by_caller {
                // A `SetAscending` of OnInitReport does not count on an item whose DataItemTableView sorts (Init_SP_N_*).
                if self.item_view_sorts(object, slot) {
                    rec.borrow_mut().field_descending = 0;
                }
                if let Some(stored) = stored {
                    merge_stored(&mut rec.borrow_mut(), &stored.borrow());
                }
                if page {
                    rec.borrow_mut().field_descending = 0;
                }
            }
            assumed |= !View::of(&rec.borrow()).runs_as(&pinned, &t);
        }
        if assumed {
            self.rests_on_stored(inst);
        }
        Ok(())
    }
}
