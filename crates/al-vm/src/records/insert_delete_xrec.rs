//! xRec of an `Insert(true)` or `Delete(true)` statement on a table with one or two table extensions, in the shape corpus PR 1794
//! measures (assumption `xrec-insert-delete-call`, table-objects/extensions/xrec-insert-delete/XRecInsDelTests.al and
//! XRecInsDelTwoTests.al, not yet pinned): in the table's `OnInsert` or `OnDelete`, in every extension's `OnBefore...`, `On...` and
//! `OnAfter...` trigger, and in a procedure of the table those call, xRec holds the record as it was at the call (the caller's
//! buffer, not the stored row; `SystemId` as `insert_xrec` gives it) with Rec's filters, marks and key. A write of an `OnBefore...`
//! trigger or event subscriber to Rec does not reach it (XRecInsDelTests.al:694, :1217; XRecInsDelTwoTests.al:199).
//!
//! The call shape is one allowlist predicate (`Session::insert_delete_call`), every fact by equality: among them, each extension
//! is in the app under test and declares the six insert and delete triggers, the record had no `Record.Copy` into it, and the
//! call stands in a test method or procedures without attributes it called (no handler). Every other shape keeps main's
//! xRec: the blank marked xRec of `ext_trigger_xrec.rs` in the extension's triggers, and the table's own xRec of the insert or
//! delete arm (with the rule of corpus PR 1611 there, `Session::xrec_after_ext_before`).
//!
//! In an extension's trigger the xRec carries [`XREC_OF_INSERT_DELETE_CALL`]: its fields and `Format` read, and only the record
//! methods the probe runs on it (`GetFilters`, `MarkedOnly`, `CurrentKey`, `Count`, `Get`, `xRec := Rec`, :240-306) run; a field
//! write, a copy from it and every other method refuse (`records.rs` `served_xrec_op`). The table's own trigger gets an unmarked
//! xRec, as on main. A trigger's xRec is measured only while no record method but `SetRange`, `SetCurrentKey`, `GetFilters`,
//! `MarkedOnly`, `CurrentKey` and `Count` ran on Rec since the call (`ext_trigger_xrec.rs` `note_ext_before_touch`), Rec's view
//! is the view at the call, and no earlier trigger changed the xRec it got ([`LiveCall::changed`]).
//!
//! A procedure of the table called on Rec (`running_call_xrec.rs`): from a local procedure of the extension that the extension's
//! trigger called (`LogTrigger` -> `ReadXRec`, XRecInsDelObjects.al:103-110) it shares the trigger's xRec; from a procedure of an
//! `OnBefore/OnAfter Insert/DeleteEvent` subscriber's codeunit that the subscriber called with Rec (`RowLog` -> `Rec.ReadXRec()`,
//! XRecInsDelObjects.al:552-562) it gets the fields at the call ([`Session::insert_delete_proc_xrec`]).
//!
//! Entry points: `Session::insert_delete_call`, `Session::run_insert_delete_ext_trigger`, `Session::insert_delete_table_xrec`,
//! `Session::insert_delete_proc_xrec`.

use super::ext_trigger_xrec::{AtCall, ExtBeforeWatch, WatchedBy, XREC_OF_EXT_INSERT_DELETE_TRIGGER};
use super::nested_validate::ProcXrec;
use crate::records::{Rec, XrecView};
use crate::{Frame, Session};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::FilterExpr;
use al_builtins::native::Signal;
use al_builtins::record_op::RecordOp;
use al_builtins::value::{RecordState, Value};
use al_data::TableDef;
use std::cell::{Cell, RefCell};
use std::rc::Rc;

/// The `RecordState::unpinned_buffer` reason of xRec in a table extension's insert or delete trigger of a measured call.
pub(crate) const XREC_OF_INSERT_DELETE_CALL: &str = "xRec in a table extension's insert or delete trigger: only its fields, Format, GetFilters, MarkedOnly, CurrentKey, Count, Get and an assignment of Rec into it are measured";

/// The table extension triggers every extension of XRecInsDelObjects.al declares.
const INSERT_DELETE_TRIGGERS: [&str; 6] = [
    "OnBeforeInsert",
    "OnInsert",
    "OnAfterInsert",
    "OnBeforeDelete",
    "OnDelete",
    "OnAfterDelete",
];

/// The measured calls still running (`Session::insert_delete_calls`), newest last. A [`CallXRec`] removes its own entry when
/// it is dropped.
pub(crate) type InsertDeleteCalls = Rc<RefCell<Vec<Rc<LiveCall>>>>;

/// The statement a measured call runs.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(crate) enum CallKind {
    Insert,
    Delete,
}

impl CallKind {
    /// The table events the call raises (lower case), whose subscribers XRecInsDelObjects.al:504-526 measures.
    fn events(self) -> [&'static str; 2] {
        match self {
            CallKind::Insert => ["onbeforeinsertevent", "onafterinsertevent"],
            CallKind::Delete => ["onbeforedeleteevent", "onafterdeleteevent"],
        }
    }
}

/// One measured call: Rec at the call, and what may end the measured shape.
pub(crate) struct LiveCall {
    kind: CallKind,
    /// The record handle the call runs on.
    handle: usize,
    table: usize,
    /// Rec's fields at the call (for an insert, with the SystemId `insert_xrec` gives xRec).
    fields: Vec<Value>,
    /// Rec's view at the call.
    view: XrecView,
    /// `Session::call_stack` length at the call: the frames of the subscribers and triggers the call runs start there.
    depth: usize,
    /// A record method other than the measured ones ran on Rec since the call (`ext_trigger_xrec.rs` `note_ext_before_touch`).
    touched: Rc<Cell<bool>>,
    /// A trigger changed the xRec it got (fields or view): which xRec a later trigger sees is not measured.
    changed: Cell<bool>,
    /// Some code of the table or of its extensions names xRec (`table_code_names_xrec`): only then can a served xRec be read.
    xrec_named: bool,
}

impl LiveCall {
    /// Records that the call serves an unmarked xRec that may differ from main's: a test that can read it passes flagged
    /// (`xrec-insert-delete-call`). A marked xRec flags on its reads instead ([`served_xrec_read`]).
    fn serve(&self) {
        if self.xrec_named {
            assume(Assumption::XRecInsertDeleteCall);
        }
    }
}

/// A measured call while it runs; its [`LiveCall`] leaves the session's lists when this is dropped.
pub(crate) struct CallXRec {
    live: Rc<LiveCall>,
    calls: InsertDeleteCalls,
    watch: ExtBeforeWatch,
}

impl Drop for CallXRec {
    fn drop(&mut self) {
        self.calls.borrow_mut().retain(|c| !Rc::ptr_eq(c, &self.live));
        self.watch
            .borrow_mut()
            .retain(|(_, t, _)| !Rc::ptr_eq(t, &self.live.touched));
    }
}

/// A field read, `Format` or a measured method of an xRec marked [`XREC_OF_INSERT_DELETE_CALL`] (`records.rs`
/// `buffer_read_refused`, `Session::insert_delete_xrec_op`): the test reads the served xRec, so it passes flagged.
pub(crate) fn served_xrec_read() {
    assume(Assumption::XRecInsertDeleteCall);
}

/// The filters the probe sets before the call: `SetRange` with both ends, in filter group 0 (XRecInsDelTests.al:240, :788,
/// :810, :1012).
fn filters_as_measured(r: &RecordState) -> bool {
    r.filter_group == 0
        && r.filters
            .iter()
            .all(|f| f.group == 0 && matches!(f.expr, FilterExpr::Range(Some(_), Some(_))))
}

/// The record facts of the measured calls: no mark, fields of its own (no `:=`, `TransferFields`, `RecordRef.SetTable`,
/// `Page.GetRecord`, `Page.SetSelectionFilter` and no `Copy` into it since the last `Clear`), no
/// `SetLoadFields`, the session company (also after `ChangeCompany(CompanyName())`, :765, :1079), normal or temporary (:329,
/// :740, :1100), marks only with `MarkedOnly` (:856, :1055), a declared key (:881) in ascending order.
fn record_as_measured(r: &RecordState) -> bool {
    r.unpinned_buffer.is_none()
        && !r.fields_from_other
        && !r.copied_in
        && r.load.request.is_none()
        && !r.load.partial
        && r.company.is_none()
        && r.marks.is_empty() == !r.marked_only
        && r.adhoc.is_none()
        && r.ascending
        && r.field_descending == 0
        && filters_as_measured(r)
}

impl Session {
    /// The measured call of statement `kind` on `rec` (table `t`), taken before the `OnBefore...Event` subscribers run, or `None`
    /// (main's xRec everywhere). `Insert(true)` and `Delete(true)` (:69, :513) as `Insert(false)` and `Delete(false)`, which run
    /// no trigger but the events, where a subscriber's `Rec.ReadXRec()` reads Rec at the call too (XRecInsDelTwoTests.al:179,
    /// :482). `of_al`: the statement of AL code on a Record variable (not RecordRef, a page, a report or an
    /// XmlPort). xRec gets Rec's fields as they are now (for an insert, before `assign_system_id`).
    pub(crate) fn insert_delete_call(
        &mut self,
        t: &TableDef,
        kind: CallKind,
        of_al: bool,
        rec: &Rec,
    ) -> Option<CallXRec> {
        let table = t.object as usize;
        let objects = &self.engine.program.objects;
        let exts = objects[table].table.as_ref().map_or(&[][..], |s| &s.extensions[..]);
        // XRecInsDelObjects.al: one extension (76381, and 76384 of a table in another app, issue 8986) or two (76386, 76389),
        // each in the app under test, the table in a known app outside Microsoft's (the app under test or XApp A).
        let apps_measured = (exts.len() == 1 || exts.len() == 2)
            && self.engine.program.apps.get(objects[table].app as usize).is_some()
            && !self.of_microsoft_app(objects[table].app)
            && exts.iter().all(|&e| self.of_app_under_test(objects[e].app));
        let measured = of_al
            && apps_measured
            && self.tx.try_depth == 0
            && self.no_trigger_frame()
            && record_as_measured(&rec.borrow())
            && self.each_ext_declares_all_six(t, exts);
        if !measured {
            return None;
        }
        let xrec_named = self.table_code_names_xrec(table);
        let touched = Rc::new(Cell::new(false));
        let handle = Rc::as_ptr(rec) as usize;
        self.ext_before_watch
            .borrow_mut()
            .push((handle, touched.clone(), WatchedBy::InsertDeleteCall));
        let live = Rc::new(LiveCall {
            kind,
            handle,
            table,
            fields: rec.borrow().fields.to_vec(),
            view: XrecView::of(&rec.borrow()),
            depth: self.call_stack.len(),
            touched,
            changed: Cell::new(false),
            xrec_named,
        });
        self.insert_delete_calls.borrow_mut().push(live.clone());
        Some(CallXRec {
            live,
            calls: self.insert_delete_calls.clone(),
            watch: self.ext_before_watch.clone(),
        })
    }

    /// Every extension of the table declares the six insert and delete triggers, as each extension of XRecInsDelObjects.al does
    /// (76381 :61-94, 76384 :187-213, 76386 :274-307, 76389 :330-363): `ext_triggers` finds each extension once per trigger.
    fn each_ext_declares_all_six(&self, t: &TableDef, exts: &[usize]) -> bool {
        INSERT_DELETE_TRIGGERS.iter().all(|name| {
            let found = self.ext_triggers(t, name);
            found.len() == exts.len() && exts.iter().all(|e| found.iter().any(|(o, _)| o == e))
        })
    }

    /// The call runs in a `[Test]` method or in procedures it called: from the newest `[Test]` method frame up, every frame runs a
    /// procedure that is neither a trigger nor an event subscriber and declares no attribute (no handler the platform calls),
    /// and none is an event publisher's frame (the probe's statements stand in test methods and their callees, which declare
    /// none; the test runner's frames below the test method are not the call's). An insert or delete started from a trigger,
    /// a subscriber or a handler is not measured.
    fn no_trigger_frame(&self) -> bool {
        let objects = &self.engine.program.objects;
        let Some(test) = (0..self.frames.len())
            .rev()
            .find(|&i| !self.call_stack[i].event && self.is_test_method(self.frames[i], self.call_stack[i].routine))
        else {
            return false;
        };
        (test..self.frames.len()).all(|i| {
            let (o, f) = (self.frames[i], &self.call_stack[i]);
            let routine = &objects[o].routines[f.routine];
            !f.event
                && !routine.is_trigger
                && (i == test || routine.attributes.is_empty())
                && self.engine.events.subscriptions_of(o, f.routine).is_empty()
        })
    }

    /// Whether the call is still in its measured shape: no unmeasured method ran on Rec, its view is the view at the call, and no
    /// trigger changed its xRec.
    fn call_measured_now(live: &LiveCall, rec: &Rec) -> bool {
        !live.touched.get() && !live.changed.get() && XrecView::of(&rec.borrow()).same(&live.view)
    }

    /// The xRec of the table's own `OnInsert` or `OnDelete`. In a measured call: the fields at the call, Rec's view, unmarked
    /// (XRecInsDelTests.al:69 `T.OnInsert`, :694, :1217, :573); the call flags unless the served xRec is exactly `main`, the
    /// xRec main gives the trigger unflagged, in fields and view (it always flags where part (2) of the assumption, `at_call`,
    /// would answer). Else part (2) (`xrec_after_ext_before`) where it answers, else `main`.
    pub(crate) fn insert_delete_table_xrec(
        call: Option<&CallXRec>,
        at_call: Option<AtCall>,
        rec: &Rec,
        main: Option<Rec>,
    ) -> Option<Rec> {
        if let Some(live) = call.map(|c| &c.live).filter(|live| Self::call_measured_now(live, rec)) {
            if at_call.is_some() || !main.as_ref().is_some_and(|m| Self::xrec_as_given(live, m)) {
                live.serve();
            }
            return Some(Self::xrec_handle(rec, live.fields.clone()));
        }
        at_call.map(|at| Self::xrec_after_ext_before(at, rec)).or(main)
    }

    /// Runs the table extension trigger `name` of every extension of `t`: in a measured call each gets its own xRec of the call
    /// (marked [`XREC_OF_INSERT_DELETE_CALL`]), in the order of XRecInsDelTwoTests.al:55-154; else main's
    /// (`Session::run_ext_trigger_unmeasured_xrec`).
    pub(crate) fn run_insert_delete_ext_trigger(
        &mut self,
        t: &TableDef,
        name: &str,
        rec: &Rec,
        call: Option<&CallXRec>,
    ) -> Result<(), Signal> {
        let Some(call) = call else {
            return self.run_ext_trigger_unmeasured_xrec(t, name, rec);
        };
        let triggers = self.ext_triggers(t, name);
        self.note_same_app_ext_order(t, name, &triggers);
        let live = &call.live;
        for (o, r) in triggers {
            let measured = Self::call_measured_now(live, rec);
            let x = if measured {
                Self::xrec_handle(rec, live.fields.clone())
            } else {
                Self::xrec_handle(rec, self.initial_fields(t.object as usize).to_vec())
            };
            x.borrow_mut().unpinned_buffer = Some(if measured {
                XREC_OF_INSERT_DELETE_CALL
            } else {
                XREC_OF_EXT_INSERT_DELETE_TRIGGER
            });
            self.ext_xrec_triggers += 1;
            let ran = self.run_trigger(o, r, rec, Some(&x));
            self.ext_xrec_triggers -= 1;
            ran?;
            if measured && !Self::xrec_as_given(live, &x) {
                live.changed.set(true);
            }
        }
        Ok(())
    }

    /// A record method on an xRec marked [`XREC_OF_INSERT_DELETE_CALL`] (`records.rs` `unpinned_buffer_op`): the reads the probe
    /// runs on it in code of a table extension (`GetFilters`, `MarkedOnly` and `CurrentKey` :240, :856, :881; `Count` :262; `Get`
    /// :284, all in `LogTrigger`, XRecInsDelObjects.al:112-137) and the table's metadata (`metadata`: they read neither its
    /// buffer nor its view, as on main) run with the mark kept; every other refuses, and so do those reads in other code (a
    /// table procedure that shares the xRec reads only its fields there, :110).
    pub(super) fn insert_delete_xrec_op(
        &mut self,
        method: RecordOp,
        rec: &Rec,
        args: &mut [Value],
        metadata: bool,
    ) -> Result<Value, Signal> {
        let table = rec.borrow().table as usize;
        let in_extension = self.frames.last().is_some_and(|o| {
            let objects = &self.engine.program.objects;
            objects[table].table.as_ref().is_some_and(|s| s.extensions.contains(o))
        });
        let measured = match method {
            RecordOp::GetFilters | RecordOp::MarkedOnly | RecordOp::CurrentKey | RecordOp::Count => {
                in_extension && args.is_empty()
            }
            RecordOp::Get => in_extension,
            _ => metadata,
        };
        if !measured {
            return Err(Signal::unsupported(format!(
                "Record.{}(): {XREC_OF_INSERT_DELETE_CALL}",
                method.name()
            )));
        }
        if !metadata {
            served_xrec_read();
        }
        self.record_op_unflagged(method, rec, args)
    }

    /// Whether xRec `x` holds exactly the fields (`Value::identical`, so a Blob compares too) and the view of the call.
    fn xrec_as_given(live: &LiveCall, x: &Rec) -> bool {
        let x = x.borrow();
        x.fields.len() == live.fields.len()
            && x.fields.iter().zip(&live.fields).all(|(a, b)| a.identical(b))
            && XrecView::of(&x).same(&live.view)
    }

    /// The xRec of a procedure of table `object` called on `rc` from frame `f` in a measured call, in the two chains the probe
    /// measures; `None` for every other call (main's rule, `running_call_xrec`):
    /// - `f` is a procedure of a table extension, no trigger, on the instance whose trigger runs right below it, directly under
    ///   the call, with the measured xRec it got unchanged: that xRec, shared (XRecInsDelObjects.al:103-110, 312-319, 371-378).
    /// - `f` is a procedure of the codeunit of a subscriber of the call's table events, called by that subscriber, which runs
    ///   right under the call, with `rc` as a `var` parameter: the fields at the call (XRecInsDelObjects.al:504-562).
    pub(super) fn insert_delete_proc_xrec(&self, object: usize, rc: &Rec, f: &Frame) -> Option<ProcXrec> {
        let handle = Rc::as_ptr(rc) as usize;
        let live = self
            .insert_delete_calls
            .borrow()
            .iter()
            .rev()
            .find(|c| c.handle == handle)
            .cloned()?;
        let n = self.call_stack.len();
        if object != live.table || n != live.depth + 2 || !Self::call_measured_now(&live, rc) {
            return None;
        }
        let objects = &self.engine.program.objects;
        let (below, here) = (self.call_stack[live.depth], self.call_stack[n - 1]);
        let (below_o, here_o) = (self.frames[live.depth], self.frames[n - 1]);
        let same_instance = below.instance == here.instance && below_o == here_o && f.object == here_o;
        if !same_instance || below.event || here.event || objects[here_o].routines[here.routine].is_trigger {
            return None;
        }
        let ext_of_table = objects[live.table]
            .table
            .as_ref()
            .is_some_and(|s| s.extensions.contains(&here_o));
        if ext_of_table && objects[below_o].routines[below.routine].is_trigger {
            let (_, r, x) = self.instance_rec_xrec(f)?;
            let served = x.borrow().unpinned_buffer == Some(XREC_OF_INSERT_DELETE_CALL);
            let shared = Rc::ptr_eq(&r, rc) && served && Self::xrec_as_given(&live, &x);
            return shared.then_some(ProcXrec::Shared(x));
        }
        let events = live.kind.events();
        let subscribed = self.engine.events.subscriptions_of(below_o, below.routine);
        let subscriber = matches!(subscribed.as_slice(), [(p, e)] if *p == live.table && events.contains(e));
        let routine = &objects[here_o].routines[here.routine];
        let rec_by_var = (0..routine.params).any(|i| {
            routine.by_var.get(i) == Some(&true)
                && matches!(f.locals.get(i), Some(Value::Record(p)) if Rc::ptr_eq(p, rc))
        });
        let plain = subscriber && rec_by_var && self.engine.events.subscriptions_of(here_o, here.routine).is_empty();
        plain.then(|| {
            live.serve();
            ProcXrec::PlainWith(live.fields.clone().into())
        })
    }
}
