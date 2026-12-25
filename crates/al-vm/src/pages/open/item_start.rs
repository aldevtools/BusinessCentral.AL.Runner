//! The view each data item of a SaveValues report starts a run with (corpus pull request 2736, "RPT SVS Item Start Tests";
//! assumption `report-ext-save-values`).
//!
//! A run starts a data item from what OnInitReport left on it, with the stored view put over it at the first use, or from the
//! caller's `SetTableView`. What a procedure of the report sets on it between the first use and the run never counts. So the first
//! use keeps a copy of each view (`Taken::items`), `SetTableView` renews it, and the start puts it back. A report without
//! SaveValues (issue 11879) and the data items a reportextension adds are not measured and stay out.
//! Entry points: `start_item_views` (by `values.rs`), `ItemViewCopy` (also by `reports.rs`, around OnPreReport).

use super::values::{Saved, user_filters};
use super::*;
use al_builtins::filter::FieldFilter;
use al_builtins::filter_set::FilterSet;
use al_builtins::value::{Instance, RecordState};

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
    fn same(&self, other: &Self) -> bool {
        crate::records::same_filters(&user_filters(&self.filters), &user_filters(&other.filters))
            && (self.key, &self.adhoc, self.ascending, self.field_descending)
                == (other.key, &other.adhoc, other.ascending, other.field_descending)
            && self.marked_only == other.marked_only
            && self.marks.len() == other.marks.len()
            && (self.marks.iter().zip(&other.marks))
                .all(|(a, b)| a.len() == b.len() && a.iter().zip(b).all(|(a, b)| Session::same_value(a, b)))
    }
}

/// Puts the view a request page stored over the view `r` holds: its filters replace those of group 0, also when it has none, its
/// key replaces the key, and the direction is descending when either is. The other filter groups, the marks and `MarkedOnly` of `r`
/// stay; those of the stored record are not kept.
pub(super) fn merge_stored(r: &mut RecordState, stored: &RecordState) {
    let user = |f: &&FieldFilter| f.group == 0;
    let over = |held: &[FieldFilter], new: &[FieldFilter]| -> Vec<FieldFilter> {
        (held.iter().filter(|f| f.group != 0))
            .chain(new.iter().filter(user))
            .cloned()
            .collect()
    };
    r.filters = over(&r.filters, &stored.filters).into();
    r.decimal_cut_filters = over(&r.decimal_cut_filters, &stored.decimal_cut_filters);
    if (r.key, &r.adhoc) != (stored.key, &stored.adhoc) || !stored.ascending {
        r.field_descending = 0;
    }
    (r.key, r.adhoc) = (stored.key, stored.adhoc.clone());
    r.ascending &= stored.ascending;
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
    ) {
        rec.borrow_mut().filters = before.filters.clone();
        if whole && !ItemViewCopy::of(&rec.borrow()).same(&before) {
            before.put(&mut rec.borrow_mut());
            self.rests_on_stored(inst);
        }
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
            let of_slot = |s: &Saved| match s.iter().find(|(o, s, _)| o.is_none() && *s == slot) {
                Some((.., Value::Record(r))) => Some(r.clone()),
                _ => None,
            };
            let by_caller = self.report.view_filters_of(&rec).is_some();
            let mut pinned = ItemViewCopy::of(&rec.borrow());
            if !matches!(
                start,
                ItemStart::Unshown { hides: false } | ItemStart::First { hides: false }
            ) {
                pinned.filters = self.without_procedure_filters(&rec)?.0;
            }
            let stored_now = now.and_then(of_slot);
            if start == ItemStart::Page && !(by_caller && !rec.borrow().filters.is_empty()) {
                if let Some(s) = &stored_now {
                    pinned = ItemViewCopy::of(&s.borrow());
                }
            }
            let (copy, stored) = match &taken {
                Some((items, stored)) => (items.get(at).cloned(), of_slot(stored)),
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
            if !by_caller {
                if let Some(stored) = stored {
                    merge_stored(&mut rec.borrow_mut(), &stored.borrow());
                }
                if start == ItemStart::Page {
                    rec.borrow_mut().field_descending = 0;
                }
            }
            assumed |= !ItemViewCopy::of(&rec.borrow()).same(&pinned);
        }
        if assumed {
            self.rests_on_stored(inst);
        }
        Ok(())
    }
}
