//! The xRec of a procedure of a table or of one of its table extensions that the helper of an OnAfterValidateEvent subscriber
//! calls on its Rec after the record changed during the running Validate (al-runner issue 9498; corpus PR 1855,
//! record/validate/XRecTableProcAfterValidateChanges.al, not pinned yet: assumption `xrec-validate-changes`). BC hands the
//! procedure the before-image of the running Validate, the xRec it hands the event (`ValidateEvent::xrec`), whatever record
//! methods ran on the record before, with two exceptions the cells measure:
//! - a Validate of the same field nested in the change: inside it, the nested Validate's own xRec (its event is the innermost
//!   one); after it returned, the outer one again;
//! - `Rename`: the record as it was before the rename (`renamed_under_validate`), also in the subscriber's xRec parameter.
//!
//! Entry points: `validate_changes_xrec` (by `table_proc_xrec` in `nested_validate.rs`, after `validate_event_xrec`, so a
//! shape that route serves keeps its answer), `renamed_under_validate` (by `record_op` in `records.rs`).

use super::nested_validate::{FieldsFrom, TouchKind, ValidateRun, ValidateSite};
use crate::records::Rec;
use crate::{Frame, Session};
use al_builtins::assumptions::{self, Assumption};
use al_builtins::record_op::RecordOp;
use al_builtins::value::{RtType, Value};
use al_ir::{ObjKind, Routine};
use std::rc::Rc;

/// Whether the cells ran a touch of kind `k` on the record during the Validate (XRecTableProcAfterValidateChanges.al
/// `XAV Changer.Apply` :196-268, in the field's trigger, the subscriber and the helper, and the Sales Line cells :1017-1061):
/// `Init`, `Modify` (also with `true`), `Get`, `TransferFields`, `Rename`, `Delete`, `Insert`, a `Record.Validate` with a value,
/// and a record assignment `:=`.
fn kind_measured(k: &TouchKind) -> bool {
    use RecordOp::*;
    match k {
        TouchKind::Op(op) => matches!(op, Init | Modify | Get | TransferFields | Rename | Delete | Insert),
        TouchKind::Validate(site, with_value) => *site == Some(ValidateSite::AlRecordValidate) && *with_value,
        TouchKind::Fields(by) => *by == FieldsFrom::Assignment,
        TouchKind::FieldWrite => false,
    }
}

impl Session {
    /// The xRec of a procedure of table `object` (or of one of its table extensions) that frame `f` calls on `rc`, in the shape
    /// of XRecTableProcAfterValidateChanges.al and of the reporter's repro (issue 9498), every fact by equality:
    /// - the innermost validate event being raised is the OnAfterValidateEvent of `rc` (`ValidateEvent::after`), of a field of
    ///   the base table with its own OnValidate and no table extension validate trigger, with one subscriber for the field;
    /// - its subscriber, an event subscriber of a codeunit neither bound manually nor SingleInstance, declares `var Rec`,
    ///   `var xRec` (records of the table) and CurrFieldNo, and calls one helper: a procedure of a codeunit neither bound
    ///   manually nor SingleInstance, no trigger and without attributes, called directly, whose two parameters are `var` records
    ///   of the table holding the subscriber's Rec and xRec (`XAV Helper.Run` :271, the reporter's `Helper`); `f` is the helper;
    /// - the Validate is a `Record.Validate` with a value from a test codeunit's own procedures; or, the event being that of a
    ///   `Record.Validate` with a value of the same field nested in it by other code than the table's (`nested-same`, :237), the
    ///   nested one, with no touch of its own;
    /// - every touch of the record since the outermost Validate started is of a kind `kind_measured` lists, and the
    ///   OnBeforeValidateEvent of each returned with the fields the Validate started with;
    /// - no trigger or procedure of the record's table runs on it, but the outer field trigger under the nested Validate.
    pub(super) fn validate_changes_xrec(&self, object: usize, rc: &Rec, f: &Frame) -> Option<Rec> {
        let ev = self.validate_events.last()?;
        let handle = Rc::as_ptr(rc) as usize;
        let table = rc.borrow().table as usize;
        let n = self.frames.len();
        if ev.handle != handle
            || !ev.after
            || !ev.field_measured
            || !ev.sole_subscriber
            || n != ev.depth + 2
            || self.call_stack.len() != n
            || !self.table_or_its_extension(object, table)
        {
            return None;
        }
        let runs: Vec<&ValidateRun> = self.validate_sites.iter().filter(|v| v.handle == handle).collect();
        let (outer, run) = match runs.as_slice() {
            [run] => (*run, *run),
            [outer, inner] => (*outer, *inner),
            _ => return None,
        };
        let from_al = Some(ValidateSite::AlRecordValidate);
        let nested = !std::ptr::eq(outer, run);
        let nest_measured = !nested
            || (run.site == from_al
                && run.with_value
                && run.field == outer.field
                && run.kinds.is_empty()
                && !Rc::ptr_eq(&run.xrec, &outer.xrec));
        let running = self.running_xrecs(table, rc);
        let running_measured = running.is_empty()
            || (nested && running.iter().all(|(o, x)| *o == table && Rc::ptr_eq(x, &outer.xrec)));
        let measured = Rc::ptr_eq(&run.xrec, &ev.xrec)
            && nest_measured
            && outer.site == from_al
            && outer.with_value
            && self.only_test_codeunit_frames(0, n - outer.depth)
            && outer.kinds.iter().all(kind_measured)
            && outer.kept_by_before_event
            && run.kept_by_before_event
            && running_measured
            && rc.borrow().row_origin.is_none_or(|o| !o.lock_only)
            && self.after_event_subscriber_at(ev.depth, table)
            && self.measured_helper(f, rc, &ev.xrec, table);
        if !measured {
            return None;
        }
        assumptions::assume(Assumption::XrecValidateChanges);
        Some(ev.xrec.clone())
    }

    /// Whether frame `d` runs an event subscriber of a codeunit neither bound manually nor SingleInstance, declaring `var Rec`,
    /// `var xRec` (records of table `table`) and a third parameter.
    fn after_event_subscriber_at(&self, d: usize, table: usize) -> bool {
        let (o, cf) = (self.frames[d], self.call_stack[d]);
        let r = &self.engine.program.objects[o].routines[cf.routine];
        self.measured_codeunit_frame(d)
            && Self::has_attribute(r, "EventSubscriber")
            && r.params == 3
            && Self::var_records_of(r, table)
    }

    /// Whether frame `f`, the innermost, runs a procedure of a codeunit neither bound manually nor SingleInstance, no trigger
    /// and without attributes, called directly, whose two parameters are `var` records of table `table` holding `rc` and `xrec`.
    fn measured_helper(&self, f: &Frame, rc: &Rec, xrec: &Rec, table: usize) -> bool {
        let n = self.frames.len();
        let cf = self.call_stack[n - 1];
        let r = &self.engine.program.objects[f.object].routines[f.routine];
        let holds = |i: usize, of: &Rec| matches!(f.locals.get(i), Some(Value::Record(p)) if Rc::ptr_eq(p, of));
        self.frames[n - 1] == f.object
            && cf.routine == f.routine
            && self.measured_codeunit_frame(n - 1)
            && !self.iface_frames.contains(&(n - 1))
            && !r.is_trigger
            && r.attributes.is_empty()
            && r.params == 2
            && Self::var_records_of(r, table)
            && holds(0, rc)
            && holds(1, xrec)
    }

    /// Whether frame `d` runs a routine of a codeunit neither bound manually nor SingleInstance, not as an event.
    fn measured_codeunit_frame(&self, d: usize) -> bool {
        let o = self.frames[d];
        let facts = &self.engine.object_facts[o];
        self.engine.program.objects[o].kind == ObjKind::Codeunit
            && !self.call_stack[d].event
            && !facts.manual_subscriber
            && !facts.single_instance
    }

    /// Whether the first two parameters of `r` are `var` records of table `table`.
    fn var_records_of(r: &Routine, table: usize) -> bool {
        (0..2).all(|i| {
            r.by_var.get(i) == Some(&true)
                && matches!(r.locals.get(i).map(|l| &l.ty), Some(RtType::Record(t, _)) if *t as usize == table)
        })
    }

    /// After a `Rename` of `rec` returned while one Validate of it runs, a `Record.Validate` with a value: the xRec that
    /// Validate hands its trigger and events takes `before`, the record as it was before the rename (the old key, the new
    /// value of the validated field): XRecTableProcAfterValidateChanges.al `Trigger_Rename` :489 (the subscriber's xRec and
    /// both procedures), `Subscriber_Rename` :669, `Helper_Rename` :849 (both procedures).
    pub(crate) fn renamed_under_validate(&mut self, rec: &Rec, before: Vec<Value>) {
        let Some(run) = self.sole_validate_run(Rc::as_ptr(rec) as usize) else {
            return;
        };
        if run.site != Some(ValidateSite::AlRecordValidate) || !run.with_value {
            return;
        }
        run.xrec.borrow_mut().fields = before.into();
        assumptions::assume(Assumption::XrecValidateChanges);
    }
}
