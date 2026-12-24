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
    /// In a pinned step ([`Session::pinned_step`]).
    pinned: bool,
    /// The mark this module set on the xRec, off while a pinned step reads it.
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
        on.extend(
            self.validate_sites
                .iter()
                .filter(|v| v.handle == handle)
                .map(|v| Operation {
                    depth: v.depth,
                    xrec: v.xrec.clone(),
                    method: RecordOp::Validate,
                }),
        );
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
    /// The facts, each with the test that has it:
    /// - `Record.Validate` from a bare `[Test]`'s own codeunit, alone or nested in others, no record method on Rec since the
    ///   innermost one started (corpus:"XRS Tests"/Subscriber_VarRec_AfterInsert, corpus:"XRS Tests"/Subscriber_VarRec_NestedValidateInTrigger;
    ///   an assigned field is no touch, corpus:"XRR Tests"/AfterEvent_TriggerAssigns_TableProc), or at another site ([`Self::pinned_site`]);
    /// - one `Insert(true)`, `Modify(true)` or `Delete(true)` from there, in the triggers of [`Self::pinned_host`], Rec as the
    ///   trigger found it (corpus:"XTC XRec Through Cu Tests"/OnInsert_RecProc), or with fields assigned, in the subscriber of an
    ///   event the table's OnInsert or OnDelete itself raises, with or without xRec as a parameter
    ///   (events/xrec-manual-binding/XRecManualBindTrigInsTests.al:50, :171, XRecManualBindTrigDelTests.al:48,
    ///   XRecManualBindTrigSITests.al:372, :695);
    /// - the frames from the trigger to the caller: [`Self::pinned_hop`].
    pub(super) fn pinned_step(&self, rc: &Rec) -> bool {
        let (handle, table, top) = (Rc::as_ptr(rc) as usize, rc.borrow().table as usize, self.frames.len());
        let from_test = |depth: usize| self.only_test_codeunit_frames(0, top.saturating_sub(depth));
        let hops = |from: usize, to: usize, write: bool| (from + 1..to).all(|d| self.pinned_hop(d, table, write));
        let writes = self.running_ops.borrow();
        let writes: Vec<_> = writes.iter().filter(|o| o.handle() == handle).collect();
        let validates: Vec<_> = self.validate_sites.iter().filter(|v| v.handle == handle).collect();
        match (writes.as_slice(), validates.as_slice()) {
            ([], [v]) => {
                let from_al = self.al_validates_at(handle, v.depth).is_some() && !v.touched() && from_test(v.depth);
                (from_al || self.pinned_site(v, rc, table))
                    && self.pinned_host(v.depth, table, RecordOp::Validate)
                    && hops(v.depth, top, false)
            }
            ([], [outer, .., inner]) => {
                self.al_validates_at(handle, inner.depth).is_some()
                    && !inner.touched()
                    && from_test(outer.depth)
                    && validates
                        .iter()
                        .all(|v| self.pinned_host(v.depth, table, RecordOp::Validate))
                    && validates.windows(2).all(|v| hops(v[0].depth, v[1].depth, false))
                    && hops(inner.depth, top, false)
            }
            ([op], []) => {
                op.facts.statement()
                    && from_test(op.depth)
                    && self.pinned_host(op.depth, table, op.facts.method)
                    && hops(op.depth, top, true)
                    && (self.write_trigger_untouched(rc, &rc.borrow().fields, op.depth)
                        || (matches!(op.facts.method, RecordOp::Insert | RecordOp::Delete)
                            && self.write_trigger_only_assigned(rc, op.depth)
                            && self.integration_event_raiser(table) == Some(op.depth)))
            }
            _ => false,
        }
    }

    /// Whether the one Validate `v` on `rc` runs at a site other than `Record.Validate` in test code that the pinned corpus
    /// measures, Rec as the Validate found it: the subscriber of its validate event calls the procedure itself, at the sites of
    /// `measured_validate_caller` (record/validate/XRecTableProcThroughSubscriber.al:1192, :1215, :1257, :1294); or a codeunit
    /// calls it that the table's own field OnValidate reaches, from a TestPage's SetValue or a FieldRef.Validate in test code
    /// (record/validate/XRecTableProcThroughCodeunit.al:447, :469).
    fn pinned_site(&self, v: &super::ValidateRun, rc: &Rec, table: usize) -> bool {
        let top = self.frames.len();
        let codeunit = |d: usize| self.engine.program.objects[self.frames[d]].kind == ObjKind::Codeunit;
        let direct = codeunit(v.depth) && top == v.depth + 1;
        let through_codeunit = self.frames[v.depth] == table
            && codeunit(top - 1)
            && matches!(
                v.site,
                Some(super::ValidateSite::FieldRef | super::ValidateSite::TestPageControl { .. })
            );
        (direct || through_codeunit)
            && self.untouched_since(v, rc)
            && self.measured_validate_caller(v.handle, v.depth, table)
    }

    /// Whether frame `d` is a trigger or subscriber of an operation `method` in which a pinned test reads the xRec of a table
    /// procedure: a Validate's field OnValidate of the table or an extension, an extension's OnAfterValidate
    /// (corpus:"XTP XRec Table Proc Tests"/Stored) or a validate event's subscriber, neither bound manually nor in a
    /// SingleInstance codeunit (record/validate/XRecTableProcThroughSubscriber.al:633); the table's OnInsert, OnModify and OnDelete
    /// and an extension's OnBeforeModify (record/validate/XRecTableProcThroughCodeunit.al:567-:732). The other extension triggers
    /// of a write get the copy of `write_call_xrec.rs`; no test reads it in OnBeforeValidate.
    fn pinned_host(&self, d: usize, table: usize, method: RecordOp) -> bool {
        let (o, r) = (self.frames[d], self.routine_at(d).1);
        let named = |name: &str| r.is_trigger && r.name.eq_ignore_ascii_case(name);
        let extension = self.objects_extension_of(o, table);
        match method {
            RecordOp::Validate if self.engine.program.objects[o].kind == ObjKind::Codeunit => {
                let facts = &self.engine.object_facts[o];
                !r.is_trigger && !facts.manual_subscriber && !facts.single_instance
            }
            RecordOp::Validate => {
                ((o == table || extension) && r.field.is_some() && named("OnValidate"))
                    || (extension && named("OnAfterValidate"))
            }
            RecordOp::Insert => o == table && named("OnInsert"),
            RecordOp::Modify => (o == table && named("OnModify")) || (extension && named("OnBeforeModify")),
            RecordOp::Delete => o == table && named("OnDelete"),
            _ => false,
        }
    }

    /// Whether frame `d`, between the trigger of an operation and the caller of the procedure, is a step a pinned test has: a
    /// procedure of the table or an extension, an `[IntegrationEvent(false, false)]` publisher and its subscriber (bound
    /// manually or not, SingleInstance or not: codeunit 78170), a procedure of a codeunit that is neither SingleInstance nor a
    /// test codeunit (no pinned test has one that is); in a Validate (`!write`) also such a procedure called through an
    /// interface (corpus:"XTC XRec Through Cu Tests"/Way4_Interface_AfterInsert), a TryFunction and the OnRun of `Codeunit.Run`
    /// (record/validate/XRecFramesToRaise.al:275, codeunit 50316; codeunit 78165).
    fn pinned_hop(&self, d: usize, table: usize, write: bool) -> bool {
        let (o, r, frame) = (self.frames[d], self.routine_at(d).1, self.call_stack[d]);
        let ob = &self.engine.program.objects[o];
        let codeunit = ob.kind == ObjKind::Codeunit;
        let subscriber = codeunit && self.call_stack[d - 1].event;
        let unpinned_codeunit = || self.engine.object_facts[o].single_instance || Self::is_test_codeunit(ob);
        if (write && self.iface_frames.contains(&d))
            || !(codeunit || self.table_or_its_extension(o, table))
            || (codeunit && !subscriber && unpinned_codeunit())
        {
            return false;
        }
        if frame.event {
            return Self::integration_event_measured(r);
        }
        if r.is_trigger {
            return codeunit && !write && r.name.eq_ignore_ascii_case("OnRun");
        }
        subscriber || r.attributes.is_empty() || (codeunit && !write && Self::has_attribute(r, "TryFunction"))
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
        let suspended =
            (x.borrow_mut().buffer_assumption).take_if(|a| pinned && *a == Assumption::XrecInnermostOperation);
        let xs = x.borrow();
        let flagged = xs.buffer_assumption == Some(Assumption::XrecInnermostOperation);
        self.shared_proc_xrec.push(SharedProc {
            x: x.clone(),
            before: flagged.then(|| xs.fields.clone()),
            pinned,
            suspended,
        });
    }

    /// Whether the newest procedure that shares an xRec runs in a pinned step and shares the one of a write operation on `rec`: a
    /// Validate it starts has main's before-image, the same values (record/validate/XRecTableProcThroughCodeunit.al:587, :617, :647).
    pub(super) fn in_pinned_write_proc(&self, rec: &Rec) -> bool {
        let handle = Rc::as_ptr(rec) as usize;
        self.shared_proc_xrec.last().is_some_and(|p| {
            p.pinned
                && (self.running_ops.borrow().iter())
                    .any(|o| o.handle() == handle && o.xrec.borrow().as_ref().is_some_and(|x| Rc::ptr_eq(x, &p.x)))
        })
    }

    /// The newest procedure that shares an xRec returned: a read of the xRec is no longer flagged once no other such procedure
    /// runs, unless the procedure changed it.
    pub(crate) fn leave_shared_proc(&mut self) {
        let Some(SharedProc {
            x, before, suspended, ..
        }) = self.shared_proc_xrec.pop()
        else {
            return;
        };
        if suspended.is_some() {
            x.borrow_mut().buffer_assumption = suspended;
        }
        let Some(before) = before else { return };
        let still_shared = self
            .shared_proc_xrec
            .iter()
            .any(|p| p.before.is_some() && Rc::ptr_eq(&p.x, &x));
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
