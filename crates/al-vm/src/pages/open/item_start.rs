//! The view each data item of a SaveValues report starts a run with (corpus pull request 2736, "RPT SVS Item Start Tests";
//! assumption `report-ext-save-values`).
//!
//! A run starts a data item from what OnInitReport left on it, with the stored view put over it at the first use, or from the
//! caller's `SetTableView`. What a procedure of the report sets on it between the first use and the run never counts. So the first
//! use keeps a copy of each view (`Taken::items`), `SetTableView` renews it, and the start puts it back. A report without
//! SaveValues (issue 11879) and the data items a reportextension adds are not measured and stay out.
//! Entry points: `start_item_views` (by `values.rs`), `ItemViewCopy` (also by `reports.rs`, around OnPreReport).

use super::values::{Saved, Taken, user_filters};
use super::*;
use al_builtins::assumptions::Assumption;
use al_builtins::filter::FieldFilter;
use al_builtins::filter_set::FilterSet;
use al_builtins::value::{Instance, RecordState};
use al_data::TableDef;

/// What the record of a data item holds of a view, without its row.
#[derive(Clone)]
pub(crate) struct ItemViewCopy {
    filters: FilterSet,
    decimal_cut_filters: Vec<FieldFilter>,
    filter_group: i32,
    key: usize,
    adhoc: Option<(usize, Vec<usize>)>,
    ascending: bool,
    field_descending: u32,
    marks: Vec<Vec<Value>>,
    marked_only: bool,
}

impl ItemViewCopy {
    pub(crate) fn of(r: &RecordState) -> Self {
        Self {
            filters: r.filters.clone(),
            decimal_cut_filters: r.decimal_cut_filters.clone(),
            filter_group: r.filter_group,
            key: r.key,
            adhoc: r.adhoc.clone(),
            ascending: r.ascending,
            field_descending: r.field_descending,
            marks: r.marks.clone(),
            marked_only: r.marked_only,
        }
    }

    pub(crate) fn put(self, r: &mut RecordState) {
        r.filters = self.filters;
        r.decimal_cut_filters = self.decimal_cut_filters;
        r.filter_group = self.filter_group;
        r.key = self.key;
        r.adhoc = self.adhoc;
        r.ascending = self.ascending;
        r.field_descending = self.field_descending;
        r.marks = self.marks;
        r.marked_only = self.marked_only;
    }

    /// The view of a record nothing touched.
    pub(super) fn first() -> Self {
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

    /// Whether a run on this view and one on `other` show the same.
    fn same(&self, other: &Self, t: &TableDef) -> bool {
        crate::records::same_filters(&user_filters(&self.filters), &user_filters(&other.filters))
            && (self.key, &self.adhoc, self.descends(t)) == (other.key, &other.adhoc, other.descends(t))
            && self.marked_only == other.marked_only
            && self.marks.len() == other.marks.len()
            && (self.marks.iter().zip(&other.marks))
                .all(|(a, b)| a.len() == b.len() && a.iter().zip(b).all(|(a, b)| Session::same_value(a, b)))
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

    /// This view, which a record that took the stored view `stored` over `first` holds, without what it took: a filter list, a sort key
    /// or a direction nothing set since is that of `first` again.
    fn without_stored(mut self, first: &Self, stored: &Rc<RefCell<RecordState>>, r: &RecordState) -> Self {
        let mut took = r.clone();
        first.clone().put(&mut took);
        merge_stored(&mut took, &stored.borrow());
        if crate::records::same_filters(&user_filters(&self.filters), &user_filters(&took.filters)) {
            self.filters = first.filters.clone();
            self.decimal_cut_filters = first.decimal_cut_filters.clone();
        }
        if (self.key, &self.adhoc) == (took.key, &took.adhoc) {
            (self.key, self.adhoc) = (first.key, first.adhoc.clone());
        }
        if (self.ascending, self.field_descending) == (took.ascending, took.field_descending) {
            (self.ascending, self.field_descending) = (first.ascending, first.field_descending);
        }
        self
    }
}

/// Puts the view a request page stored over the view `r` holds: its filters replace those of group 0, also when it has none, its key
/// replaces the key, and the direction is descending when either is. The other filter groups, the marks and `MarkedOnly` of `r` stay;
/// those of the stored record are not kept. Of two filters on one field the request page shows the first: the stored filters go after
/// what OnInitReport set and before the `DataItemTableView` (Init_G2B_GF_P, Init_N_GF_P), but after both where OnInitReport set a
/// filter in group 2 (Init_G2_GF_P).
fn merge_stored(r: &mut RecordState, stored: &RecordState) {
    let of_view = |f: &&FieldFilter| f.group == crate::reports::ITEM_VIEW_GROUP;
    let over = |held: &[FieldFilter], new: &[FieldFilter]| -> Vec<FieldFilter> {
        let mut out: Vec<FieldFilter> = (held.iter().filter(|f| f.group != 0 && !of_view(f))).cloned().collect();
        let view_first = out.iter().any(|f| f.group == 2);
        let stored = new.iter().filter(|f| f.group == 0).cloned();
        let view = held.iter().filter(of_view).cloned();
        if view_first {
            out.extend(view.chain(stored));
        } else {
            out.extend(stored.chain(view));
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

/// The stored record of the report's own data item in global `slot`.
fn stored_item(stored: &Saved, slot: usize) -> Option<Rc<RefCell<RecordState>>> {
    match stored.iter().find(|(o, s, _)| o.is_none() && *s == slot) {
        Some((.., Value::Record(r))) => Some(r.clone()),
        _ => None,
    }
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
    pub(super) fn item_view_copies(&self, inst: &Rc<RefCell<Instance>>) -> Vec<ItemViewCopy> {
        let own = self.own_item_records(inst);
        own.iter().map(|(_, rec)| ItemViewCopy::of(&rec.borrow())).collect()
    }

    /// The report's own data items of `inst`: (global slot, record).
    pub(super) fn own_item_records(&self, inst: &Rc<RefCell<Instance>>) -> Vec<(usize, Rc<RefCell<RecordState>>)> {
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
    pub(crate) fn parameter_view_applied(
        &mut self,
        inst: &Rc<RefCell<Instance>>,
        rec: &Rc<RefCell<RecordState>>,
        before: ItemViewCopy,
    ) {
        let object = inst.borrow().object as usize;
        let own = self.own_item_records(inst).iter().any(|(_, r)| Rc::ptr_eq(r, rec));
        let turned = !before.ascending && rec.borrow().ascending;
        if turned && own && self.object_saves_values(object) && self.report.view_filters_of(rec).is_none() {
            rec.borrow_mut().ascending = false;
            self.rests_on_stored(inst);
        }
    }

    /// The caller gave data item `rec` of `inst` a view (`report_set_view`): the run starts from it.
    pub(crate) fn callers_item_view(&mut self, inst: &Rc<RefCell<Instance>>, rec: &Rc<RefCell<RecordState>>) {
        let Some(at) = (self.own_item_records(inst).iter()).position(|(_, own)| Rc::ptr_eq(own, rec)) else {
            return;
        };
        if let Some(t) = self.taken_of_mut(inst) {
            if let Some(copy) = t.items.get_mut(at) {
                *copy = ItemViewCopy::of(&rec.borrow());
                rec.borrow_mut()
                    .view_assumptions
                    .remove(&Assumption::ReportExtSaveValues);
            }
        }
    }

    /// Gives data item `rec` of `inst` the view `before` back that it held before OnPreReport: all of it (`whole`), which rests on
    /// assumption `report-ext-save-values` where more than the filters changed, or only the filters.
    pub(crate) fn after_pre_report(
        &mut self,
        inst: &Rc<RefCell<Instance>>,
        rec: &Rc<RefCell<RecordState>>,
        before: ItemViewCopy,
        whole: bool,
    ) -> Result<(), Signal> {
        rec.borrow_mut().filters = before.filters.clone();
        let t = self.table(rec)?;
        if whole && !ItemViewCopy::of(&rec.borrow()).same(&before, &t) {
            before.put(&mut rec.borrow_mut());
            self.rests_on_stored(inst);
        }
        Ok(())
    }

    /// Own data item `rec` of a report variable between its first use, when it took a stored view that shows
    /// (`RecordState::view_assumptions`), and its start: the instance, its global slot, the view it held before, and the stored record.
    #[allow(clippy::type_complexity)]
    fn item_on_stored(
        &self,
        rec: &Rc<RefCell<RecordState>>,
    ) -> Option<(Rc<RefCell<Instance>>, usize, &ItemViewCopy, Rc<RefCell<RecordState>>)> {
        if !(rec.borrow().view_assumptions).contains(&Assumption::ReportExtSaveValues) {
            return None;
        }
        self.report.stored_taken.iter().find_map(|t| {
            let inst = t.inst.upgrade()?;
            let items = self.own_item_records(&inst);
            let at = items.iter().position(|(_, own)| Rc::ptr_eq(own, rec))?;
            let slot = items[at].0;
            Some((inst, slot, t.items.get(at)?, stored_item(&t.stored, slot)?))
        })
    }

    /// A copy of data item `rec` that holds what a procedure set on it, but not the stored view it took at its first use; `None` for
    /// a record that holds none, or that is started.
    pub(crate) fn without_stored_view(&self, rec: &Rc<RefCell<RecordState>>) -> Option<Rc<RefCell<RecordState>>> {
        let (.., first, stored) = self.item_on_stored(rec)?;
        let mut copy = rec.borrow().clone();
        copy.view_assumptions.clear();
        (ItemViewCopy::of(&copy).without_stored(first, &stored, &rec.borrow())).put(&mut copy);
        Some(Rc::new(RefCell::new(copy)))
    }

    /// Whether data item `rec` runs descending only because its stored view does, so that `SetAscending(.., false)` on a primary key
    /// field that follows the key is accepted and changes nothing (cells Proc_SP_D_* and Proc_SPC_D_* of "RPT SVS Item Start Tests"):
    /// an own item of a SaveValues report variable between its first use and its start, whose `DataItemTableView` sorts, that
    /// OnInitReport left alone and that still holds the stored sorting.
    pub(crate) fn descends_as_stored(&self, rec: &Rc<RefCell<RecordState>>, t: &TableDef) -> bool {
        let Some((inst, slot, first, stored)) = self.item_on_stored(rec) else {
            return false;
        };
        let (s, r) = (stored.borrow(), rec.borrow());
        let as_stored = (s.ascending, r.ascending) == (false, false) && (s.key, &s.adhoc) == (r.key, &r.adhoc);
        let untouched = first.same(&ItemViewCopy::first(), t);
        let not_started = self.item_view_key(rec).is_none();
        not_started && as_stored && untouched && self.item_view_sorts(inst.borrow().object as usize, slot)
    }

    /// Puts the stored view over own data item `rec` at the first use of its report variable. Where that shows, a method that reads
    /// the view of `rec` before the start rests on assumption `report-ext-save-values` (`by_value_view_read`).
    pub(super) fn item_takes_stored(
        &self,
        rec: &Rc<RefCell<RecordState>>,
        stored: &Rc<RefCell<RecordState>>,
    ) -> Result<(), Signal> {
        let t = self.table(rec)?;
        let mut r = rec.borrow_mut();
        let before = ItemViewCopy::of(&r);
        merge_stored(&mut r, &stored.borrow());
        if !ItemViewCopy::of(&r).same(&before, &t) {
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
        let mut assumed = false;
        for (at, (slot, rec)) in self.own_item_records(inst).into_iter().enumerate() {
            let by_caller = self.report.view_filters_of(&rec).is_some();
            let t = self.table(&rec)?;
            rec.borrow_mut()
                .view_assumptions
                .remove(&Assumption::ReportExtSaveValues);
            // What a run without the assumption starts from: the item without what it took from the stored view at its first use.
            let then = taken
                .as_ref()
                .and_then(|(items, s)| Some((items.get(at)?, stored_item(s, slot)?)));
            if let Some((first, stored)) = then.filter(|_| !by_caller) {
                let mut without = ItemViewCopy::of(&rec.borrow()).without_stored(first, &stored, &rec.borrow());
                without.filters.retain(|f| f.group != crate::reports::ITEM_VIEW_GROUP);
                without.put(&mut rec.borrow_mut());
                self.first_item_record(object, slot, &rec)?;
            }
            let mut pinned = ItemViewCopy::of(&rec.borrow());
            if !matches!(
                start,
                ItemStart::Unshown { hides: false } | ItemStart::First { hides: false }
            ) {
                pinned.filters = self.without_procedure_filters(&rec)?.0;
            }
            let stored_now = now.and_then(|s| stored_item(s, slot));
            if start == ItemStart::Page && !(by_caller && !rec.borrow().filters.is_empty()) {
                if let Some(s) = &stored_now {
                    pinned = ItemViewCopy::of(&s.borrow());
                }
            }
            let (copy, stored) = match &taken {
                Some((items, stored)) => (items.get(at).cloned(), stored_item(stored, slot)),
                None => (None, stored_now),
            };
            let (copy, stored) = match start {
                ItemStart::First { .. } if !by_caller => (Some(ItemViewCopy::first()), None),
                _ => (copy, stored),
            };
            if let Some(copy) = copy {
                copy.put(&mut rec.borrow_mut());
                self.first_item_record(object, slot, &rec)?;
            }
            // A `SetAscending` of OnInitReport does not count on an item whose DataItemTableView sorts (Init_SP_N_*).
            if !by_caller && self.item_view_sorts(object, slot) {
                rec.borrow_mut().field_descending = 0;
            }
            if !by_caller {
                if let Some(stored) = stored {
                    merge_stored(&mut rec.borrow_mut(), &stored.borrow());
                }
                if start == ItemStart::Page {
                    rec.borrow_mut().field_descending = 0;
                }
            }
            assumed |= !ItemViewCopy::of(&rec.borrow()).same(&pinned, &t);
        }
        if assumed {
            self.rests_on_stored(inst);
        }
        Ok(())
    }
}
