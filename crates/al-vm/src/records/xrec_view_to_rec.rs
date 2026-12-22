//! Rec and its xRec have one view: a write of the view through either handle shows on the other, in both directions
//! (assumption `xrec-rec-one-view`: filters of every group, the filter group, the key, the direction, the marks and
//! MarkedOnly, measured in the table's triggers and field triggers, the triggers of a table extension, the table event
//! subscribers, a page's triggers and a procedure of the table or of an extension called on a variable).
//!
//! The runner's records hold their view by value, so the rule is a copy made at one place: [`Session::share_view`] notes
//! each (Rec, xRec) pair where code receives it (`Session::enter_record`, `Session::table_event`), and after a record
//! method that writes the view of one handle ([`view_writer`]) [`Session::shared_view_after`] copies the view to the
//! partners that had the same view before it. A partner whose view differed before the write keeps its own (main's
//! answer), and so do the pairs [`Session::share_view`] does not take: a temporary record and an operation started
//! through a RecordRef.
//!
//! The copy is flagged when the partner's view is read (`RecordState::view_assumption`), not when it is made. One shape
//! is pinned and stays clean: `xRec.SetRange(Field, Value)` and `xRec.MarkedOnly(true)` in a field OnValidate trigger of
//! a table (or in up to three procedures of the table it calls) show on Rec in the trigger and on the record variable
//! that called Validate, nested or not
//! (corpus:"XNV Tests"/Validate_NoProcInnerFilters_ReachesRec, corpus:"XNV Tests"/Validate_NoProcInnerMarkedOnly_ReachesRec,
//! corpus:"XNV Tests"/Validate_OneProcInnerFilters_ReachesRec, corpus:"XNV Tests"/Validate_OneProcInnerMarkedOnly_ReachesRec,
//! corpus:"XNV Tests"/Validate_ThreeProcsInnerFilters_ReachesRec, corpus:"XNV Tests"/Validate_ThreeProcsInnerMarkedOnly_ReachesRec,
//! corpus:"XNV Tests"/Validate_OuterOwnXRecFilter_ReachesRec, corpus:"XNV Tests"/Validate_OuterOwnXRecMarkedOnly_ReachesRec;
//! header of record/validate/XRecNestedValidateShapes.al "xRec's filters and marked-only state are Rec's").
//!
//! A Rename has its own row ([`Session::rename_view_back`]): what the code before the store step did to the view is gone
//! after it.

use super::nested_validate::{NESTED_VALIDATES_MEASURED, ValidateRun};
use crate::Session;
use crate::records::{Rec, same_filters};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::record_op::RecordOp;
use al_builtins::value::{RecordState, Value};
use std::cell::RefCell;
use std::rc::{Rc, Weak};

type Handle = Weak<RefCell<RecordState>>;

/// The (Rec, xRec) pairs handed to code ([`Session::share_view`]) and the RecordRef methods running now.
#[derive(Default)]
pub(crate) struct SharedViews {
    pairs: Vec<(Handle, Handle)>,
    ref_ops: u32,
}

impl SharedViews {
    /// No RecordRef method runs (`session_fields.rs`). The pairs hold no value of their own.
    pub(crate) fn at_rest(&self) -> bool {
        self.ref_ops == 0
    }

    /// A RecordRef method starts: the pairs of an operation it starts are not taken.
    pub(crate) fn ref_op_starts(&mut self) {
        self.ref_ops += 1;
    }

    pub(crate) fn ref_op_ends(&mut self) {
        self.ref_ops -= 1;
    }
}

/// The view of a record: what the measured cells compare.
#[derive(Clone)]
pub(crate) struct View {
    filters: al_builtins::filter_set::FilterSet,
    decimal_cut_filters: Vec<al_builtins::filter::FieldFilter>,
    filter_group: i32,
    marks: Vec<Vec<Value>>,
    marked_only: bool,
    key: usize,
    adhoc: Option<(usize, Vec<usize>)>,
    ascending: bool,
    field_descending: u32,
}

impl View {
    pub(crate) fn of(r: &RecordState) -> View {
        View {
            filters: r.filters.clone(),
            decimal_cut_filters: r.decimal_cut_filters.clone(),
            filter_group: r.filter_group,
            marks: r.marks.clone(),
            marked_only: r.marked_only,
            key: r.key,
            adhoc: r.adhoc.clone(),
            ascending: r.ascending,
            field_descending: r.field_descending,
        }
    }

    fn same(a: &RecordState, b: &RecordState) -> bool {
        a.filter_group == b.filter_group
            && a.marked_only == b.marked_only
            && a.key == b.key
            && a.adhoc == b.adhoc
            && a.ascending == b.ascending
            && a.field_descending == b.field_descending
            && same_filters(&a.filters, &b.filters)
            && a.marks.len() == b.marks.len()
            && (a.marks.iter().zip(&b.marks)).all(|(x, y)| Session::same_values(x, y))
    }

    /// Gives `r` this view; its filters count as written (`RecordState::filter_generation`).
    fn put(self, r: &mut RecordState) {
        r.filters = self.filters;
        r.filter_generation.bump();
        r.decimal_cut_filters = self.decimal_cut_filters;
        r.filter_group = self.filter_group;
        r.marks = self.marks;
        r.marked_only = self.marked_only;
        r.key = self.key;
        r.adhoc = self.adhoc;
        r.ascending = self.ascending;
        r.field_descending = self.field_descending;
    }
}

/// The record methods whose write of the view the cells measure through Rec and through xRec.
fn view_writer(method: RecordOp) -> bool {
    matches!(
        method,
        RecordOp::SetRange
            | RecordOp::SetFilter
            | RecordOp::FilterGroup
            | RecordOp::SetCurrentKey
            | RecordOp::Ascending
            | RecordOp::Mark
            | RecordOp::MarkedOnly
            | RecordOp::Reset
    )
}

/// Whether `why` marks an xRec whose view the cells measure as Rec's: the xRec of a table extension's insert or delete
/// trigger, at a statement and under a card's insert.
fn one_view_mark(why: &str) -> bool {
    why == super::insert_delete_xrec::XREC_OF_INSERT_DELETE_CALL || why == super::page_insert_xrec::XREC_OF_PAGE_INSERT
}

/// A record method on an xRec marked `why` that the cells run on it: the writers of the view and the reads of the dump
/// (`GetFilters`, `CurrentKey`, `HasFilter`, `GetPosition`; `Ascending`, `FilterGroup`, `Mark` and `MarkedOnly` read too).
/// It runs with the mark kept and flags the test.
pub(crate) fn one_view_method_served(why: &str, method: RecordOp) -> bool {
    let served = one_view_mark(why)
        && (view_writer(method)
            || matches!(
                method,
                RecordOp::GetFilters | RecordOp::CurrentKey | RecordOp::HasFilter | RecordOp::GetPosition
            ));
    if served {
        assume(Assumption::XRecRecOneView);
    }
    served
}

/// `Copy` from an xRec marked `why`: the copy takes its fields and the one view, and flags the test.
pub(crate) fn one_view_copy_served(why: &str, method: RecordOp) -> bool {
    let served = one_view_mark(why) && method == RecordOp::Copy;
    if served {
        assume(Assumption::XRecRecOneView);
    }
    served
}

/// A read of `r`'s view flags the shared view. A record that already holds another assumption for its view flags now.
fn flag_at_read(r: &mut RecordState) {
    match r.view_assumption {
        None => r.view_assumption = Some(Assumption::XRecRecOneView),
        Some(Assumption::XRecRecOneView) => {}
        Some(_) => assume(Assumption::XRecRecOneView),
    }
}

impl Session {
    /// Code receives `rec` as its Rec and `x` as its xRec: the two have one view from here on. Not taken, with main's
    /// answer: a temporary record, and a pair of an operation a RecordRef method started.
    pub(crate) fn share_view(&mut self, rec: &Rec, x: &Rec) {
        let measured =
            self.shared_views.ref_ops == 0 && !Rc::ptr_eq(rec, x) && !rec.borrow().temporary && !x.borrow().temporary;
        if !measured {
            return;
        }
        let pairs = &mut self.shared_views.pairs;
        pairs.retain(|(r, x)| r.strong_count() > 0 && x.strong_count() > 0);
        if !pairs.iter().any(|(r, y)| std::ptr::eq(r.as_ptr(), Rc::as_ptr(rec)) && std::ptr::eq(y.as_ptr(), Rc::as_ptr(x))) {
            pairs.push((Rc::downgrade(rec), Rc::downgrade(x)));
        }
    }

    /// Before `method` runs on `rec`: the partners of `rec` that have its view now, when the method writes the view.
    pub(crate) fn shared_view_before(&self, method: RecordOp, rec: &Rec) -> Vec<Rec> {
        if self.shared_views.pairs.is_empty() || !view_writer(method) {
            return Vec::new();
        }
        let h = Rc::as_ptr(rec);
        let r = rec.borrow();
        (self.shared_views.pairs.iter())
            .filter_map(|(a, b)| match (std::ptr::eq(a.as_ptr(), h), std::ptr::eq(b.as_ptr(), h)) {
                (true, false) => b.upgrade(),
                (false, true) => a.upgrade(),
                _ => None,
            })
            .filter(|p| p.try_borrow().is_ok_and(|p| View::same(&r, &p)))
            .collect()
    }

    /// After `method` ran on `rec`: `partners` ([`Session::shared_view_before`]) take its view. First what main already
    /// gave an xRec of a running call (`Session::pull_xrec_view`, with its own flag); a view that still differs is
    /// copied and flagged at its read, except in the pinned shape of the module header.
    pub(crate) fn shared_view_after(&self, method: RecordOp, rec: &Rec, args: &[Value], partners: Vec<Rec>) {
        for p in partners {
            self.pull_xrec_view(&p);
            let view = {
                let (r, o) = (rec.borrow(), p.borrow());
                if View::same(&r, &o) {
                    continue;
                }
                View::of(&r)
            };
            let pinned = self.pinned_nest_write(method, rec, args, &p);
            let mut o = p.borrow_mut();
            view.put(&mut o);
            if !pinned {
                flag_at_read(&mut o);
            }
        }
    }

    /// The view of `rec` before a Rename's events and triggers, for [`Session::rename_view_back`]; `None` for a record
    /// [`Session::share_view`] does not take.
    pub(crate) fn rename_view(&self, rec: &Rec) -> Option<View> {
        let r = rec.borrow();
        (self.shared_views.ref_ops == 0 && !r.temporary).then(|| View::of(&r))
    }

    /// After the store step of a Rename: Rec and xRec have the view the caller had before the Rename. What
    /// OnBeforeRenameEvent, OnBeforeRename and OnRename did to it, through Rec or through xRec, is gone; OnAfterRename,
    /// OnAfterRenameEvent and the caller read `before`.
    pub(crate) fn rename_view_back(&self, rec: &Rec, x: &Rec, before: Option<View>) {
        let Some(before) = before else {
            return;
        };
        let changed = {
            let mut probe = rec.borrow().clone();
            before.clone().put(&mut probe);
            !View::same(&probe, &rec.borrow())
        };
        if !changed {
            return;
        }
        for h in [rec, x] {
            let mut r = h.borrow_mut();
            before.clone().put(&mut r);
            flag_at_read(&mut r);
        }
    }

    /// `method` on the xRec `x` of the measured Validate nest, `SetRange` of one field or `MarkedOnly(true)`, and `p` the
    /// nest's record: the pinned shape.
    fn pinned_nest_write(&self, method: RecordOp, x: &Rec, args: &[Value], p: &Rec) -> bool {
        let pinned = match method {
            RecordOp::SetRange => x.borrow().filters.len() == 1,
            RecordOp::MarkedOnly => matches!(args, [Value::Boolean(true)]),
            _ => false,
        };
        pinned && self.measured_nest_record(x).is_some_and(|rec| Rc::ptr_eq(&rec, p))
    }

    /// The record of the Validate nest whose shared xRec is `x`, when the nest and the code running now are the measured
    /// shape (`Session::nest_shape_measured`, for the one Validate or the nested ones sharing the xRec) and the
    /// record still has the view of its Insert.
    fn measured_nest_record(&self, x: &Rec) -> Option<Rec> {
        let handle = self.validate_sites.iter().find(|v| Rc::ptr_eq(&v.xrec, x))?.handle;
        let runs: Vec<&ValidateRun> = self.validate_sites.iter().filter(|v| v.handle == handle).collect();
        let rec = runs.first()?.rec.upgrade()?;
        let (o, i) = (runs.last()?.depth, self.call_stack.len());
        let measured = o < i
            && i == self.frames.len()
            && !self.stamp_validating.contains(&handle)
            && runs.len() <= NESTED_VALIDATES_MEASURED
            && runs.iter().all(|r| Rc::ptr_eq(&r.xrec, x))
            && self.nest_shape_measured(&rec, &runs);
        measured.then_some(rec)
    }
}
