//! Rec and its xRec have one view: a write of the view through either handle shows on the other, in both directions
//! (assumption `xrec-rec-one-view`: filters of every group, the filter group, the key, the direction, the marks and
//! MarkedOnly, measured in the table's triggers and field triggers, the triggers of a table extension, the table event
//! subscribers, a page's code and a procedure of the table or of an extension called on a variable).
//!
//! The runner's records hold their view by value, so the rule is a copy made at one place: [`Session::share_view`] notes
//! each (Rec, xRec) pair where code receives it (`Session::enter_record`, `Session::table_event`), and after a record
//! method that writes the view of one handle ([`view_writer`]) [`Session::shared_view_after`] copies the view to the
//! partners that had the same view before it. A partner whose view differed before the write keeps its own (main's
//! answer), and so do the pairs [`Session::share_view`] does not take: a temporary record, an operation started
//! through a RecordRef, everything inside a `DeleteAll` or a `ModifyAll`, everything while a page's OnInit runs
//! ([`SharedViews::page_trigger_starts`]), and a page's own pair in the triggers of [`PAGE_TRIGGERS_OWN_VIEWS`].
//!
//! Main's answer includes the pinned write of the next paragraph. Where the one-view copy does not reach the nest's
//! record, for any reason, the record takes that write alone ([`Session::shared_view_before`] decides).
//!
//! The copy is flagged when the partner's view is read (`RecordState::view_assumptions`), not when it is made. One shape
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
use crate::records::{Rec, ValidateSite, same_filters};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::record_op::RecordOp;
use al_builtins::value::{RecordState, Value};
use std::cell::{Cell, RefCell};
use std::rc::{Rc, Weak};

type Handle = Weak<RefCell<RecordState>>;

/// The page triggers in which the page's Rec and xRec keep their own views (main's answer); in all other code a page
/// runs (`pages.rs` `page_call`) the two have one view. OnDeleteRecord: a TestPage cannot delete a row, so no cell
/// reaches it. OnInit: BC has one view inside it and drops what it wrote before OnOpenPage; the runner does not drop it
/// (`run_oninit`), so a write through xRec there must not reach the Rec the page opens with. That holds for every pair
/// of the code OnInit starts, so no pair at all is shared while an OnInit runs (`SharedViews::on_inits`).
/// The text of assumption `xrec-rec-one-view` names the same two.
pub(crate) const PAGE_TRIGGERS_OWN_VIEWS: [&str; 2] = ["ondeleterecord", ON_INIT];
const ON_INIT: &str = "oninit";

/// The page's own pair while a trigger of [`PAGE_TRIGGERS_OWN_VIEWS`] runs, with the two views at its start.
pub(crate) struct OwnViews {
    pair: (Handle, Handle),
    before: (View, View),
}

/// The (Rec, xRec) pairs handed to code ([`Session::share_view`]) and the RecordRef methods running now.
#[derive(Default)]
pub(crate) struct SharedViews {
    pairs: Vec<(Handle, Handle)>,
    ref_ops: u32,
    /// The `DeleteAll` and `ModifyAll` calls running now: the pairs of their rows are not made equal when handed out.
    bulk_ops: u32,
    /// The pages' own pairs that are not shared now, as (Rec, xRec) (main's answer): a trigger of
    /// [`PAGE_TRIGGERS_OWN_VIEWS`] runs, or the page's OnInit wrote a view and left the two different.
    apart: Vec<(Handle, Handle)>,
    /// The OnInit triggers of pages and request pages running now. While one runs no pair is made one and no write is
    /// copied, in its own code and in the table code it starts (main's answer: the pinned write of the module header
    /// alone).
    on_inits: u32,
}

impl SharedViews {
    /// No RecordRef method, `DeleteAll`, `ModifyAll` or page OnInit runs: the one-view rule applies only then. Also the
    /// state between two tests (`session_fields.rs`); the pairs hold no value of their own.
    pub(crate) fn at_rest(&self) -> bool {
        self.ref_ops == 0 && self.bulk_ops == 0 && self.on_inits == 0
    }

    /// Page trigger `name` starts, with the page's `records` (Rec, xRec): for a trigger of [`PAGE_TRIGGERS_OWN_VIEWS`] the
    /// page's own pair is not shared while it runs, and during OnInit no pair is. Ended by
    /// [`SharedViews::page_trigger_ends`] with what this returns. Every run of an OnInit goes through here: an open
    /// page's (`page_trigger`) and a request page's without its page (`request_page_on_init`).
    pub(crate) fn page_trigger_starts(&mut self, name: &str, records: &[Rec]) -> Option<OwnViews> {
        self.on_inits += u32::from(name == ON_INIT);
        let [rec, x] = records else {
            return None;
        };
        if !PAGE_TRIGGERS_OWN_VIEWS.contains(&name) {
            return None;
        }
        self.apart.retain(|(r, o)| r.strong_count() > 0 && o.strong_count() > 0);
        let pair = (Rc::downgrade(rec), Rc::downgrade(x));
        self.apart.push(pair.clone());
        Some(OwnViews {
            pair,
            before: (View::of(&rec.borrow()), View::of(&x.borrow())),
        })
    }

    /// The trigger `name` that [`SharedViews::page_trigger_starts`] noted has ended. A pair whose views OnInit wrote and
    /// left different stays apart as long as the page lives: BC has dropped what OnInit wrote when OnOpenPage starts (the
    /// OnInit cells of "XPV Kind Tests", corpus PR 2490), the runner keeps it on the handle that wrote it, as main does. A
    /// pair that differed before OnInit (the caller's filter on Rec) and that OnInit did not write is shared again.
    pub(crate) fn page_trigger_ends(&mut self, name: &str, started: Option<OwnViews>) {
        self.on_inits -= u32::from(name == ON_INIT);
        let Some(OwnViews { pair: (rec, x), before }) = started else {
            return;
        };
        let kept = name == ON_INIT
            && match (rec.upgrade(), x.upgrade()) {
                (Some(r), Some(o)) => {
                    let (r, o) = (r.borrow(), o.borrow());
                    !View::same(&r, &o) && !(before.0.is_of(&r) && before.1.is_of(&o))
                }
                _ => false,
            };
        if kept {
            return;
        }
        if let Some(at) = self.apart.iter().rposition(|(r, o)| r.ptr_eq(&rec) && o.ptr_eq(&x)) {
            self.apart.remove(at);
        }
    }

    fn kept_apart(&self, rec: &Handle, x: &Handle) -> bool {
        self.apart.iter().any(|(r, o)| r.ptr_eq(rec) && o.ptr_eq(x))
    }

    /// A RecordRef method starts: the pairs of an operation it starts are not taken.
    pub(crate) fn ref_op_starts(&mut self) {
        self.ref_ops += 1;
    }

    pub(crate) fn ref_op_ends(&mut self) {
        self.ref_ops -= 1;
    }

    /// `method` starts: whether it is a `DeleteAll` or a `ModifyAll`, for [`SharedViews::bulk_op_ends`].
    pub(crate) fn bulk_op_starts(&mut self, method: RecordOp) -> bool {
        let bulk = matches!(method, RecordOp::DeleteAll | RecordOp::ModifyAll);
        self.bulk_ops += u32::from(bulk);
        bulk
    }

    pub(crate) fn bulk_op_ends(&mut self, bulk: bool) {
        self.bulk_ops -= u32::from(bulk);
    }

    /// A record method on an xRec marked `why` that the cells run on it ([`one_view_method`]). It runs with the mark
    /// kept and flags the test.
    pub(crate) fn method_served(&self, why: &str, method: RecordOp) -> bool {
        let served = self.at_rest() && one_view_mark(why) && one_view_method(method);
        if served {
            assume(Assumption::XRecRecOneView);
        }
        served
    }

    /// `Copy` from an xRec marked `why`: the copy takes its fields and the one view, and flags the test.
    pub(crate) fn copy_served(&self, why: &str, method: RecordOp) -> bool {
        let served = self.at_rest() && one_view_mark(why) && method == RecordOp::Copy;
        if served {
            assume(Assumption::XRecRecOneView);
        }
        served
    }
}

/// Who takes a write of the view: the partners that take the whole view, and the record of the pinned Validate nest
/// (module header) when it is none of them.
#[derive(Default)]
pub(crate) struct ViewTakers {
    one_view: Vec<Rec>,
    alone: Option<Rec>,
}

/// The view of a record, without its row: what the measured cells compare, and what a data item of a SaveValues report starts a run
/// with (`pages/open/item_start.rs`).
#[derive(Clone)]
pub(crate) struct View {
    pub(crate) filters: al_builtins::filter_set::FilterSet,
    pub(crate) decimal_cut_filters: Vec<al_builtins::filter::FieldFilter>,
    pub(crate) filter_group: i32,
    pub(crate) marks: Vec<Vec<Value>>,
    pub(crate) marked_only: bool,
    pub(crate) key: usize,
    pub(crate) adhoc: Option<(usize, Vec<usize>)>,
    pub(crate) ascending: bool,
    pub(crate) field_descending: u32,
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

    /// Whether `r` has this view.
    fn is_of(&self, r: &RecordState) -> bool {
        let mut with = r.working_copy();
        self.clone().put(&mut with);
        View::same(&with, r)
    }

    /// Gives `r` this view; its filters count as written (`RecordState::filter_generation`).
    pub(crate) fn put(self, r: &mut RecordState) {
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
            | RecordOp::SetRecFilter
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

/// The record methods the cells run on Rec and on xRec that touch only the view: its writers ([`view_writer`]) and the
/// reads of the dump (`GetFilters`, `CurrentKey`, `HasFilter`, `GetPosition`; `Ascending`, `FilterGroup`, `Mark` and
/// `MarkedOnly` read too).
fn one_view_method(method: RecordOp) -> bool {
    view_writer(method)
        || matches!(
            method,
            RecordOp::GetFilters | RecordOp::CurrentKey | RecordOp::HasFilter | RecordOp::GetPosition
        )
}

/// A read of `r`'s view flags the shared view: `r` has just taken its view under this rule. That replaces the flag of
/// the view a running call gave it before (`write_call_xrec.rs` `HandedXrec::pull`, `xrec-copy-at-call`), so a read of
/// its fields alone flags nothing (XRecVarFieldsTests.al `Ren_T_ActFilterGroup2` :2006-2012, `Ren_EB_ActSetFilter`
/// :2226-2232: the triggers after the act read the fields of xRec and Rec, no view). A record that holds any other
/// assumption for its view flags now.
fn flag_at_read(r: &mut RecordState) {
    if r.view_assumptions.iter().all(|a| *a == Assumption::XrecCopyAtCall) {
        r.view_assumptions = [Assumption::XRecRecOneView].into();
    } else if !r.view_assumptions.contains(&Assumption::XRecRecOneView) {
        assume(Assumption::XRecRecOneView);
    }
}

/// What happened to the one view of an insert or delete call since it started (`insert_delete_xrec.rs`
/// `LiveCall::view_touched`).
#[derive(Default, PartialEq, Eq)]
pub(crate) struct ViewTouch {
    /// The call is a row of a `DeleteAll`: no method is kept for the one view.
    rows: bool,
    /// The view was read or written through Rec, or written through the xRec a trigger got.
    touched: Cell<bool>,
    writers: Cell<ViewWriters>,
    /// The trigger running now cleared the xRec it got ([`ViewTouch::xrec_cleared`]).
    cleared: Cell<bool>,
}

/// The writers of the view that ran since the call.
#[derive(Clone, Copy, Default, PartialEq, Eq)]
enum ViewWriters {
    #[default]
    None,
    /// Only [`FIELDS_PINNED_ACTS`], on Rec.
    FieldsPinned,
    Other,
}

/// The acts on Rec after which the fields of the xRec of every later trigger are pinned (the fields at the call:
/// XRecVarFieldsTests.al:35-36, e.g. `Ins_T_ActSetCurrentKey` :169-175, `Ins_T_ActFilterGroup2` :191-197,
/// `Ins_T_ActSetFilter` :202-208, `Del_EB_ActReset` :994-1000; the cells read no view).
const FIELDS_PINNED_ACTS: [RecordOp; 5] = [
    RecordOp::SetCurrentKey,
    RecordOp::Reset,
    RecordOp::FilterGroup,
    RecordOp::SetRange,
    RecordOp::SetFilter,
];

impl ViewTouch {
    pub(crate) fn of_call(rows: bool) -> ViewTouch {
        ViewTouch {
            rows,
            ..ViewTouch::default()
        }
    }

    /// `method` ran on Rec; `kept` when the call stays measured without the one view. Returns whether the one view
    /// keeps it measured, never while the views are not `at_rest` ([`SharedViews::at_rest`]).
    pub(crate) fn method_on_rec(&self, method: RecordOp, kept: bool, at_rest: bool) -> bool {
        if FIELDS_PINNED_ACTS.contains(&method) {
            if self.writers.get() == ViewWriters::None {
                self.writers.set(ViewWriters::FieldsPinned);
            }
        } else if view_writer(method) {
            self.writers.set(ViewWriters::Other);
        }
        let one_view = at_rest && !self.rows && one_view_method(method);
        if one_view && !kept {
            self.touched.set(true);
        }
        one_view
    }

    /// Rec's view differs from the one at the call.
    pub(crate) fn view_changed(&self) {
        self.touched.set(true);
    }

    /// A trigger ran `Clear` on the xRec it got ([`Session::clear_of_call_xrec`]): a write of the one view through xRec.
    fn xrec_cleared(&self) {
        self.writers.set(ViewWriters::Other);
        self.touched.set(true);
        self.cleared.set(true);
    }

    /// Whether the trigger that just returned cleared its xRec; asked once per trigger.
    pub(crate) fn cleared_in_trigger(&self) -> bool {
        self.cleared.take()
    }

    /// The view of `x`, an xRec about to be handed to a trigger, for [`ViewTouch::xrec_view_after`]: taken only while
    /// that decides something.
    pub(crate) fn handed_view(&self, x: &RecordState) -> Option<View> {
        (self.writers.get() == ViewWriters::FieldsPinned).then(|| View::of(x))
    }

    /// After a trigger, the xRec `x` it got does not have the view of the call: the trigger wrote it, unless `x` still
    /// has the view it was handed with (`handed`, Rec's after an act on Rec).
    pub(crate) fn xrec_view_after(&self, x: &RecordState, handed: Option<&View>) {
        if !handed.is_some_and(|v| v.is_of(x)) {
            self.writers.set(ViewWriters::Other);
        }
        self.touched.set(true);
    }

    /// `x` is the xRec of an extension trigger, handed out with Rec's view. After a touch, a read of its view flags the
    /// shared view. A read of its fields is pinned after [`FIELDS_PINNED_ACTS`] alone; after anything else any read of
    /// `x` flags (`RecordState::buffer_assumption`; an xRec that already holds another assumption for its buffer flags
    /// now).
    pub(crate) fn flag_handed_xrec(&self, x: &mut RecordState) {
        if !self.touched.get() {
            return;
        }
        if self.writers.get() == ViewWriters::FieldsPinned {
            return flag_at_read(x);
        }
        match x.buffer_assumption {
            None => x.buffer_assumption = Some(Assumption::XRecRecOneView.into()),
            Some(_) => assume(Assumption::XRecRecOneView),
        }
    }
}

/// What a `Clear` of an xRec of an insert or delete call is ([`Session::xrec_clear`]).
pub(super) enum XrecClear {
    /// The xRec of a single statement: the `Clear` resets the one view, noted on the call's [`ViewTouch`].
    Statement(Rc<ViewTouch>),
    /// The xRec of a row of a `DeleteAll`: the row's own rule (`insert_delete_xrec.rs` `LiveCall::row_view_cleared`).
    CursorRow,
    /// No cell the runner can answer: main's refusal of the `Clear`.
    Unmeasured,
}

impl Session {
    /// Code receives `rec` as its Rec and `x` as its xRec: the two have one view from here on. Not taken, with main's
    /// answer: a temporary record, and a pair made while a RecordRef method, a `DeleteAll` or a `ModifyAll` runs.
    fn share_view(&mut self, rec: &Rec, x: &Rec) -> bool {
        let measured = self.shared_views.at_rest()
            && !self.shared_views.kept_apart(&Rc::downgrade(rec), &Rc::downgrade(x))
            && !Rc::ptr_eq(rec, x)
            && !rec.borrow().temporary
            && !x.borrow().temporary;
        if !measured {
            return false;
        }
        let pairs = &mut self.shared_views.pairs;
        pairs.retain(|(r, x)| r.strong_count() > 0 && x.strong_count() > 0);
        if !pairs
            .iter()
            .any(|(r, y)| std::ptr::eq(r.as_ptr(), Rc::as_ptr(rec)) && std::ptr::eq(y.as_ptr(), Rc::as_ptr(x)))
        {
            pairs.push((Rc::downgrade(rec), Rc::downgrade(x)));
        }
        true
    }

    /// [`Session::share_view`] where a trigger, a subscriber or a procedure receives the pair: an xRec whose view differs
    /// from Rec's takes Rec's, flagged at its read. In every measured source the two are equal when the code starts.
    pub(crate) fn share_view_now(&mut self, rec: &Rec, x: &Rec) {
        if !self.share_view(rec, x) {
            return;
        }
        self.pull_xrec_view(x);
        let view = {
            let (r, o) = (rec.borrow(), x.borrow());
            if View::same(&r, &o) {
                return;
            }
            View::of(&r)
        };
        let mut o = x.borrow_mut();
        view.put(&mut o);
        flag_at_read(&mut o);
    }

    /// Before `method` runs on `rec`, when it writes the view: who takes that write ([`Session::shared_view_after`]).
    pub(crate) fn shared_view_before(&self, method: RecordOp, rec: &Rec) -> ViewTakers {
        if !(view_writer(method) || self.clear_of_call_xrec(method, rec).is_some()) {
            return ViewTakers::default();
        }
        let one_view = self.one_view_partners(rec);
        let alone = self
            .measured_nest_record(rec)
            .filter(|p| !Rc::ptr_eq(p, rec) && !one_view.iter().any(|f| Rc::ptr_eq(f, p)));
        ViewTakers { one_view, alone }
    }

    /// `Clear` of the xRec `x` of a single `Insert(true)` or `Delete(true)` statement, in a trigger of the table or of
    /// its extension or in a procedure of the table called on it: one more writer of the one view. It resets the whole
    /// view of xRec, of Rec and of the caller's record: the filters of every group, the key, the direction, the current
    /// filter group, `MarkedOnly` and every mark; only xRec's fields are blanked (al-runner PR 11106 review round 6,
    /// cells `V_*_CLR`, `V_*_PROC`, `V_*_TWICE` of "LT XEL View Tests", corpus PR 2545, in the four trigger positions of
    /// each statement; review round 7, cells `PL_M1_*`, `PL_M3_*` of `tests/neighbors/xrec-loadfields-review-r7`: one and
    /// three marks with `MarkedOnly` at the call). The one predicate of the `Clear`: `insert_delete_xrec.rs`
    /// `Session::insert_delete_xrec_op` serves the call only where this answers a measured kind, so a served `Clear`
    /// always resets the view.
    ///
    /// [`XrecClear::Unmeasured`], with main's refusal of the `Clear`:
    /// - a temporary record, in a single statement and in a `DeleteAll` row. Single statement: BC blanks only xRec there
    ///   and Rec keeps its view (cells `TMP_*`), but the xRec of such a call has a view of its own from the call on
    ///   (`TMP_*_NONE`: no filter, the primary key), which the runner does not give it. `DeleteAll` row: not served
    ///   (`tests/neighbors/xrec-loadfields-review-r8`);
    /// - while a RecordRef method, a `DeleteAll` or a `ModifyAll` of any table or a page's OnInit runs
    ///   ([`SharedViews::at_rest`]): BC resets the one view there too (cells `MA_*`, `DA_*`, `RM_*`, `RI_*`, `RD_*`,
    ///   `PI_*`), but the runner shares no view there ([`Session::share_view`]);
    /// - every other xRec (of a call further out, or one that did not get the call's buffer): no cell.
    pub(super) fn xrec_clear(&self, x: &Rec) -> XrecClear {
        let Some(call) = self.call_of_buffer_xrec(x) else {
            return XrecClear::Unmeasured;
        };
        if x.borrow().temporary {
            return XrecClear::Unmeasured;
        }
        match call.statement_view_touch() {
            None => XrecClear::CursorRow,
            Some(touch) if self.shared_views.at_rest() => XrecClear::Statement(touch),
            Some(_) => XrecClear::Unmeasured,
        }
    }

    /// The [`ViewTouch`] of the call whose xRec `x` the `method` clears with a view reset ([`XrecClear::Statement`]).
    fn clear_of_call_xrec(&self, method: RecordOp, x: &Rec) -> Option<Rc<ViewTouch>> {
        match (method, self.xrec_clear(x)) {
            (RecordOp::Clear, XrecClear::Statement(touch)) => Some(touch),
            _ => None,
        }
    }

    /// The partners of `rec` that have its view now. None inside a `DeleteAll` or a `ModifyAll` (a pair made before it
    /// copies no write made there) and none while a page's OnInit runs.
    fn one_view_partners(&self, rec: &Rec) -> Vec<Rec> {
        let views = &self.shared_views;
        if views.on_inits != 0 || views.bulk_ops != 0 || views.pairs.is_empty() {
            return Vec::new();
        }
        // Every handle a chain of pairs links to `rec`: the xRec of a Validate and the xRec of the trigger that called it
        // are both partners of the one Rec.
        let r = rec.borrow();
        let mut found: Vec<Rec> = Vec::new();
        let mut at = vec![Rc::as_ptr(rec)];
        while let Some(h) = at.pop() {
            for (a, b) in views.pairs.iter().filter(|(a, b)| !views.kept_apart(a, b)) {
                let other = match (std::ptr::eq(a.as_ptr(), h), std::ptr::eq(b.as_ptr(), h)) {
                    (true, false) => b,
                    (false, true) => a,
                    _ => continue,
                };
                let Some(p) = other.upgrade() else { continue };
                let new = !Rc::ptr_eq(&p, rec) && !found.iter().any(|f| Rc::ptr_eq(f, &p));
                if new && p.try_borrow().is_ok_and(|p| View::same(&r, &p)) {
                    at.push(Rc::as_ptr(&p));
                    found.push(p);
                }
            }
        }
        found
    }

    /// After `method` ran on `rec`: the partners take its view. First what main already gave an xRec of a running call
    /// (`Session::pull_xrec_view`, with its own flag); a view that still differs is copied and flagged at its read,
    /// except in the pinned shape of the module header. The nest's record that is no partner takes the pinned write alone.
    pub(crate) fn shared_view_after(&self, method: RecordOp, rec: &Rec, args: &[Value], takers: ViewTakers) {
        if let Some(call) = self.clear_of_call_xrec(method, rec) {
            call.xrec_cleared();
        }
        if let Some(p) = takers.alone {
            self.pinned_write_alone(method, rec, args, &p);
        }
        for p in takers.one_view {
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
                self.flag_ref_record(&p);
            }
        }
    }

    /// `p` took a view. When it is the record of a RecordRef that a `FieldRef.Validate` runs on, the test is flagged now:
    /// the reads of a RecordRef and its FieldRefs do not look at `RecordState::view_assumptions`.
    fn flag_ref_record(&self, p: &Rec) {
        let held = self
            .validate_sites
            .iter()
            .any(|v| v.site == Some(ValidateSite::FieldRef) && std::ptr::eq(v.rec.as_ptr(), Rc::as_ptr(p)));
        if held {
            assume(Assumption::XRecRecOneView);
        }
    }

    /// The view of `rec` before a Rename's events and triggers, for [`Session::rename_view_back`]; `None` for a record
    /// [`Session::share_view`] does not take.
    pub(crate) fn rename_view(&self, rec: &Rec) -> Option<View> {
        let r = rec.borrow();
        (self.shared_views.at_rest() && !r.temporary).then(|| View::of(&r))
    }

    /// After the store step of a Rename: Rec and xRec have the view the caller had before the Rename. What
    /// OnBeforeRenameEvent, OnBeforeRename and OnRename did to it, through Rec or through xRec, is gone; OnAfterRename,
    /// OnAfterRenameEvent and the caller read `before`.
    pub(crate) fn rename_view_back(&self, rec: &Rec, x: &Rec, before: Option<View>) {
        let Some(before) = before else {
            return;
        };
        if before.is_of(&rec.borrow()) {
            return;
        }
        for h in [rec, x] {
            let mut r = h.borrow_mut();
            before.clone().put(&mut r);
            flag_at_read(&mut r);
        }
    }

    /// The pinned write of `method` on the nest's xRec `x` gives the nest's record `p` that
    /// filter or MarkedOnly state and nothing else of the view (main's answer, the pins of the module header).
    fn pinned_write_alone(&self, method: RecordOp, x: &Rec, args: &[Value], p: &Rec) {
        if !self.pinned_nest_write(method, x, args, p) {
            return;
        }
        let (xr, mut r) = (x.borrow(), p.borrow_mut());
        if method == RecordOp::SetRange {
            r.filters = xr.filters.clone();
        } else {
            r.marked_only = true;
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
            && self.link_stamp(handle).is_none()
            && runs.len() <= NESTED_VALIDATES_MEASURED
            && runs.iter().all(|r| Rc::ptr_eq(&r.xrec, x))
            && self.nest_shape_measured(&rec, &runs);
        measured.then_some(rec)
    }
}
