//! The xRec of a procedure of a table or of one of its table extensions called on a record variable, one rule: the xRec of
//! the innermost operation (Validate, Insert, Modify, Delete, Rename) that runs on that variable, whatever code calls the
//! procedure and however deep (assumption `xrec-innermost-operation`, corpus PR 2671, open; al-runner issue 6924). A variable
//! is its record handle: a by-value copy is another one, so no operation runs on it and it reads the blank xRec. The
//! procedure shares the xRec, so what it writes there stays for later reads and for the running trigger. No list of callers,
//! frames, subscribers or record states: the cells show none of them is a fact.
//!
//! Two operations on one variable: a Validate that the table's or an extension's own code nests has the outer xRec; one that
//! a codeunit or a subscriber nests, and every nested Modify, has its own. Not measured, a read refuses: a nested Insert,
//! Delete or Rename, a Validate nested by the code of an extension field's OnValidate, three operations.
//!
//! The operations are the two lists that exist: `Session::validate_sites` and `Session::running_ops`. A write operation's xRec
//! is the handle its newest trigger or event got ([`Session::note_operation_xrec`]), the buffer at the call before that.
//! Entry points: [`Session::innermost_operation_xrec`] (by `table_proc_xrec`), `enter_shared_proc` and `leave_shared_proc` (by
//! `call_site` in `interp.rs`).

use super::nested_validate::{ProcXrec, XREC_OF_RUNNING_CALL};
use crate::Session;
use crate::records::Rec;
use al_builtins::assumptions::Assumption;
use al_builtins::record_fields::Fields;
use al_builtins::record_op::RecordOp;
use al_ir::ObjKind;
use std::rc::Rc;

/// An xRec a running table procedure shares (`Session::shared_proc_xrec`), with the fields it held at the call when a read of it
/// is flagged for the length of the call.
pub(crate) struct SharedProc {
    pub(crate) x: Rec,
    before: Option<Fields>,
    /// The mark of the xRec, off while a pinned step reads it.
    suspended: Option<Assumption>,
}

/// An operation running on a record variable: the frame depth of its triggers, its xRec, and the method.
struct Operation {
    depth: usize,
    xrec: Rec,
    method: RecordOp,
}

impl Session {
    /// The operations running on `rc`, innermost last; a Validate that got the outer Validate's own handle
    /// (`nested_validate_xrec`) is one with it. `None`: the xRec of one of them is not known (a `DeleteAll`, or a table whose
    /// code never names xRec).
    fn operations_on(&self, rc: &Rec) -> Option<Vec<Operation>> {
        let handle = Rc::as_ptr(rc) as usize;
        let mut on: Vec<Operation> = Vec::new();
        for op in self.running_ops.borrow().iter().filter(|o| o.handle() == handle) {
            on.push(Operation {
                depth: op.depth,
                xrec: op.xrec.borrow().clone()?,
                method: op.facts.method,
            });
        }
        on.extend(self.validate_sites.iter().filter(|v| v.handle == handle).map(|v| Operation {
            depth: v.depth,
            xrec: v.xrec.clone(),
            method: RecordOp::Validate,
        }));
        on.sort_by_key(|o| o.depth);
        on.dedup_by(|inner, outer| Rc::ptr_eq(&inner.xrec, &outer.xrec));
        Some(on)
    }

    /// The xRec a table procedure called on `rc` runs with while an operation runs on `rc` (module header); `None` when none does.
    pub(super) fn innermost_operation_xrec(&mut self, rc: &Rec, pinned: bool) -> Option<ProcXrec> {
        let on = self.operations_on(rc)?;
        let unmeasured = Some(ProcXrec::PlainUnpinned(XREC_OF_RUNNING_CALL));
        let (xrec, read_only) = match on.as_slice() {
            [] => return None,
            [one] => (&one.xrec, false),
            [outer, inner] => match inner.method {
                RecordOp::Modify => (&inner.xrec, false),
                RecordOp::Validate => match self.nesting_trigger(rc, outer.depth, inner.depth) {
                    // The two xRecs are two copies here, so a write would show in one of them only.
                    Some(NestingTrigger::Measured) => (&outer.xrec, true),
                    Some(NestingTrigger::ExtensionField) => return unmeasured,
                    None => (&inner.xrec, false),
                },
                _ => return unmeasured,
            },
            _ => return unmeasured,
        };
        let blank = self.initial_fields(rc.borrow().table as usize);
        let mut x = xrec.borrow_mut();
        if !pinned && x.buffer_assumption.is_none() && !Self::same_values(&x.fields, &blank) {
            x.buffer_assumption = Some(Assumption::XrecInnermostOperation);
        }
        drop(x);
        Some(match (read_only, pinned) {
            (true, _) => ProcXrec::SharedReadOnly(xrec.clone()),
            (false, true) => ProcXrec::SharedPinned(xrec.clone()),
            (false, false) => ProcXrec::Shared(xrec.clone()),
        })
    }

    /// Whether the pinned corpus measures the step, so that a read of the xRec is not flagged; the value never depends on it.
    /// Test code with a bare `[Test]` calls the statement, and Rec is as it was when the trigger started: `Record.Validate`, alone or
    /// nested in another one (corpus:"XRS Tests"/Subscriber_VarRec_AfterInsert, corpus:"XRS Tests"/Subscriber_VarRec_NestedValidateInTrigger,
    /// corpus:"XTC XRec Through Cu Tests"/Way3_PlainCodeunit_AfterInsert), or one `Insert(true)`, `Modify(true)` or `Delete(true)` in the
    /// table's own trigger or an extension's OnBeforeModify (corpus:"XTC XRec Through Cu Tests"/OnInsert_RecProc).
    pub(super) fn pinned_step(&self, rc: &Rec) -> bool {
        let handle = Rc::as_ptr(rc) as usize;
        let from_test = |depth: usize| self.only_test_codeunit_frames(0, self.frames.len().saturating_sub(depth));
        let writes = self.running_ops.borrow();
        let mut writes = writes.iter().filter(|o| o.handle() == handle);
        let mut validates = self.validate_sites.iter().filter(|v| v.handle == handle);
        match (writes.next(), writes.next(), validates.next()) {
            (None, _, Some(outer)) => {
                let inner = validates.last().unwrap_or(outer);
                self.al_validates_at(handle, inner.depth).is_some() && !inner.touched() && from_test(outer.depth)
            }
            (Some(op), None, None) => {
                op.facts.statement()
                    && self.write_trigger_untouched(rc, &rc.borrow().fields, op.depth)
                    && from_test(op.depth)
            }
            _ => false,
        }
    }

    /// Whether the xRec of the innermost operation on `rc` holds other fields than the buffer of `call`.
    pub(super) fn operation_xrec_left(&self, rc: &Rec, call: &super::write_call_xrec::WriteCall) -> bool {
        self.operations_on(rc)
            .is_some_and(|on| on.last().is_some_and(|o| !call.xrec_holds(&o.xrec.borrow().fields)))
    }

    /// Whether an `Insert(true)` or `Delete(true)` statement on `rc` runs beside the operations of its table, as the cells measure
    /// it (block O of the matrix, corpus PR 2671): `rc` is a normal record on which none of them runs and which is the xRec of
    /// none, and each of them is an `Insert(true)`, `Modify(true)`, `Delete(true)` or `Rename` statement of AL code or a Validate.
    /// Its triggers then have the buffer at its own call as xRec, and the operations around it keep theirs. The frames between
    /// (the outer trigger itself, a codeunit, a procedure of the table or of an extension, another table's trigger, a subscriber,
    /// `Codeunit.Run`, an interface, a deep chain) and the history of the outer record are no facts.
    pub(super) fn beside_operations(&self, test: usize, table: usize, rc: &Rec) -> bool {
        let r = rc.borrow();
        let (own_depth, handle) = (self.frames.len(), Rc::as_ptr(rc) as usize);
        let other = |running_on: usize, xrec: &Rec| running_on != handle && !Rc::ptr_eq(xrec, rc);
        !r.temporary
            && !r.array_element
            && (self.running_ops.borrow().iter())
                .filter(|o| o.depth != own_depth && o.table == r.table)
                .all(|o| o.facts.al_statement() && o.xrec.borrow().as_ref().is_some_and(|x| other(o.handle(), x)))
            && self.validate_sites.iter().all(|v| other(v.handle, &v.xrec))
            && self
                .field_validate_frames(test, table)
                .all(|i| self.validate_sites.iter().any(|v| v.depth == i))
    }

    /// The own code of the table of `rc` or of one of its extensions that nested the operation at `inner` in the one at `outer`;
    /// `None` when other code did.
    fn nesting_trigger(&self, rc: &Rec, outer: usize, inner: usize) -> Option<NestingTrigger> {
        let caller = inner.checked_sub(1).filter(|c| *c >= outer)?;
        let table = rc.borrow().table as usize;
        if !self.table_or_its_extension(self.frames[caller], table) {
            return None;
        }
        let (o, r) = self.routine_at(self.caller_on_instance(caller, outer));
        let own_field = o.kind == ObjKind::TableExtension
            && r.field.is_some()
            && !r.container.as_ref().is_some_and(|(section, _)| section == "modify");
        Some(if own_field {
            NestingTrigger::ExtensionField
        } else {
            NestingTrigger::Measured
        })
    }

    /// A trigger or an event of the write operation that runs on `rec` at this depth gets `xrec`: it is the operation's xRec from
    /// now on. Called for every trigger and table event (`run_trigger`, `table_event`); those of a Validate have their own.
    #[inline]
    pub(crate) fn note_operation_xrec(&self, rec: &Rec, xrec: Option<&Rec>) {
        let (Some(x), handle, depth) = (xrec, Rc::as_ptr(rec) as usize, self.frames.len()) else {
            return;
        };
        let of_validate = |v: &super::ValidateRun| v.handle == handle && v.depth == depth;
        if self.validate_sites.last().is_some_and(of_validate) {
            return;
        }
        if let Some(op) = self.running_ops.borrow().last()
            && op.handle() == handle
            && op.depth == depth
        {
            *op.xrec.borrow_mut() = Some(x.clone());
        }
    }

    /// A table procedure starts that shares `x`; `pinned`: in a pinned step ([`Self::pinned_step`]).
    pub(crate) fn enter_shared_proc(&mut self, x: &Rec, pinned: bool) {
        let suspended = x.borrow_mut().buffer_assumption.take_if(|_| pinned);
        let xs = x.borrow();
        let flagged = xs.buffer_assumption == Some(Assumption::XrecInnermostOperation);
        self.shared_proc_xrec.push(SharedProc {
            x: x.clone(),
            before: flagged.then(|| xs.fields.clone()),
            suspended,
        });
    }

    /// The newest procedure that shares an xRec returned: a read of the xRec is no longer flagged once no other such procedure
    /// runs, unless the procedure changed it.
    pub(crate) fn leave_shared_proc(&mut self) {
        let Some(SharedProc { x, before, suspended }) = self.shared_proc_xrec.pop() else {
            return;
        };
        if suspended.is_some() {
            x.borrow_mut().buffer_assumption = suspended;
        }
        let Some(before) = before else { return };
        let still_shared = self.shared_proc_xrec.iter().any(|p| p.before.is_some() && Rc::ptr_eq(&p.x, &x));
        let mut xs = x.borrow_mut();
        if !still_shared && Self::same_values(&xs.fields, &before) {
            xs.buffer_assumption = None;
        }
    }
}

/// The own code that nested a Validate (`Session::nesting_trigger`).
enum NestingTrigger {
    /// A trigger of the table or a table-level or `modify` trigger of an extension, or a procedure it called.
    Measured,
    /// The OnValidate of an extension's own field: no cell.
    ExtensionField,
}
