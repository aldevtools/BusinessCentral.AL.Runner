//! The xRec of a procedure of a table or of one of its table extensions called on a record variable, one rule: the xRec of
//! the innermost operation (Validate, Insert, Modify, Delete, Rename) that runs on that variable, whatever code calls the
//! procedure and however deep (assumption `xrec-innermost-operation`, corpus PR 2671, open; al-runner issue 6924). A variable
//! is its record handle: a by-value copy is another one, so no operation runs on it and it reads the blank xRec. The
//! procedure shares the xRec, so what it writes there stays for later reads and for the running trigger. No list of callers,
//! frames, subscribers or record states: the cells show none of them is a fact.
//!
//! Several operations on one variable, however many: the innermost one, and when it returns the one around it again. A Validate
//! that code running on that same variable nests has the xRec of the operation around it; one that other code nests (a codeunit,
//! a subscriber, the table's code on another variable), and every nested Insert, Modify, Delete and Rename, has its own. After a
//! nested Rename the xRec directly around it holds the Rename's values ([`Session::rename_into_outer`]). A row of a
//! `DeleteAll(true)` is a Delete on the row's record ([`Session::begin_delete_all_row`]). The cells: corpus-pr2671:"LT XMX Tests" (`Nest_*`, `Ext_*`, `All_*`, `Hop_*`).
//!
//! The operations are the two lists that exist: `Session::validate_sites` and `Session::running_ops`. A write operation's xRec
//! is the handle its newest trigger or event got ([`Session::note_operation_xrec`]), the buffer at the call before that, and
//! that buffer stays, flagged, where the trigger's own reads refuse for a fact that is none of this rule. An insert or delete
//! that no statement of AL code makes is not answered, except the insert of an XmlPort import (`running_ops.rs`
//! `OpFacts::xrec_at_call`).
//! Entry points: [`Session::innermost_operation_xrec`] (by `table_proc_xrec`), `nested_validate_xrec` and
//! `enter_nested_validate` (by the Validate in `op_inner.rs`), `enter_shared_proc` and `leave_shared_xrec` (by `call_site` in `interp.rs`).

use super::ext_trigger_xrec::ExtXrecMiss;
use super::insert_delete_xrec::XREC_OF_INSERT_DELETE_CALL;
use super::nested_validate::ProcXrec;
use super::page_insert_xrec::XREC_OF_PAGE_INSERT;
use crate::Session;
use crate::records::Rec;
use al_builtins::assumptions::Assumption;
use al_builtins::record_fields::Fields;
use al_builtins::record_op::RecordOp;
use al_builtins::value::{BufferAssumption, ReadBy, RecordState, RtType, Value};
use al_ir::{ObjKind, Routine};
use std::cell::RefCell;
use std::rc::Rc;

/// A use of an operation's xRec by a running table procedure or by a Validate nested in the operation (`Session::shared_xrecs`).
pub(crate) struct SharedXrec {
    pub(crate) x: Rec,
    /// The fields at the start, when this use answers for the flag of assumption `xrec-innermost-operation` on the xRec.
    before: Option<Fields>,
    /// A Validate nested in a row of a `DeleteAll(true)`: the row's xRec and the fields of its copy `x` at the start.
    row: Option<(Rec, Fields)>,
    /// The mark and the assumption the xRec of an extension's insert or delete trigger had before this use changed them: its
    /// end puts both back.
    trigger_mark: Option<(Option<&'static str>, Option<BufferAssumption>)>,
}

/// An operation running on a record variable: the frame depth of its triggers, its xRec, and the method.
struct Operation {
    depth: usize,
    xrec: Rec,
    method: RecordOp,
    /// [`OpFacts::xrec_at_call`]; a Validate always answers.
    ///
    /// [`OpFacts::xrec_at_call`]: super::running_ops::OpFacts::xrec_at_call
    answers: bool,
    /// [`OpFacts::of_page_save`].
    ///
    /// [`OpFacts::of_page_save`]: super::running_ops::OpFacts::of_page_save
    of_page_save: bool,
}

impl Session {
    /// The operations running on `rc`, innermost last; a Validate that got the handle of the operation around it
    /// ([`Self::nested_validate_xrec`]) is one with it. The statement of a `DeleteAll` is none (its rows are), and neither is a
    /// write of a table whose code never names xRec.
    fn operations_on(&self, rc: &Rec) -> Vec<Operation> {
        let handle = Rc::as_ptr(rc) as usize;
        let writes = self.running_ops.borrow();
        let writes = writes.iter().filter(|o| o.handle() == handle).filter_map(|o| {
            Some(Operation {
                depth: o.depth,
                xrec: o.xrec.borrow().clone()?,
                method: o.facts.method,
                answers: o.facts.xrec_at_call(),
                of_page_save: o.facts.of_page_save,
            })
        });
        let validates = self.validate_sites.iter().filter(|v| v.handle == handle);
        let validates = validates.map(|v| Operation {
            depth: v.depth,
            xrec: v.xrec.clone(),
            method: RecordOp::Validate,
            answers: true,
            of_page_save: false,
        });
        let mut on: Vec<Operation> = writes.chain(validates).collect();
        on.sort_by_key(|o| o.depth);
        on.dedup_by(|inner, outer| Rc::ptr_eq(&inner.xrec, &outer.xrec));
        on
    }

    /// The innermost operation on `rc`, when its xRec answers for the procedures and Validates it reaches. `None` also for
    /// an insert or delete that `OpFacts::xrec_at_call` does not answer, and when that xRec has the mark of a trigger whose own reads refuse
    /// for a fact without a cell ([`Self::note_operation_xrec`]): the callers go on without the rule (a Validate gets a copy of Rec).
    fn answering_operation(&self, rc: &Rec) -> Option<Operation> {
        let op = self.operations_on(rc).pop().filter(|op| op.answers)?;
        let mark = op.xrec.borrow().unpinned_buffer;
        (!mark.is_some_and(super::ext_trigger_xrec::unmeasured_trigger_xrec)).then_some(op)
    }

    /// The frame depth of the triggers and the xRec of the innermost operation on `rc`, also of one that does not answer,
    /// and whether it is a page's save of its row ([`OpFacts::of_page_save`]).
    ///
    /// [`OpFacts::of_page_save`]: super::running_ops::OpFacts::of_page_save
    pub(super) fn innermost_trigger_xrec(&self, rc: &Rec) -> Option<(usize, Rec, bool)> {
        self.operations_on(rc).pop().map(|op| (op.depth, op.xrec, op.of_page_save))
    }

    /// Whether other code than that of `rc` itself runs in an operation on `rc` that does not answer ([`Self::answering_operation`])
    /// while a Validate, a trigger or a procedure on `rc` holds an xRec that is not blank. With a blank one, and in the subscriber of
    /// a page insert's events, where none runs, the blank xRec of a plain call is BC's value (standalone app, BC 28.5).
    pub(super) fn other_code_in_unmeasured_operation(&mut self, rc: &Rec) -> bool {
        if self.own_code_runs_on(rc) || self.answering_operation(rc).is_some() {
            return false;
        }
        let Some(op) = self.operations_on(rc).pop() else {
            return false;
        };
        let table = rc.borrow().table as usize;
        let blank = self.initial_fields(table);
        let not_blank = |x: &Rec| !Self::same_values(&x.borrow().fields, &blank);
        (op.method == RecordOp::Validate && not_blank(&op.xrec))
            || self.running_xrecs(table, rc).iter().any(|(_, x)| not_blank(x))
    }

    /// The xRec handle a Validate of `rec` hands its triggers and events when the code that starts it runs on that same record
    /// variable ([`Self::runs_on_variable`]): the handle of the operation around it, a Validate (also of an extension's field),
    /// an Insert, a Modify or a Delete, so what any of them writes there every later reader sees. In a Validate of the table's
    /// own field: corpus:"XRS Tests"/Subscriber_VarRec_NestedOuterAssignsXRecFirst,
    /// corpus:"XRS Tests"/Subscriber_VarRec_NestedInnerAssignsXRecFirst, corpus:"XNV Tests"/Validate_TwoLevelInnerAssigns_OneXRec;
    /// in the others:
    /// corpus-pr2671:"LT XNO Tests"/NE_own, /NI_own, /NM_own, /ND_own, and in a Rename corpus-pr2671:"LT XMX Tests"/Nest_Ren_Val_Own.
    /// A mark of that xRec goes with it. `None`: other code starts it, or no operation answers ([`Self::answering_operation`]).
    /// In a row of a `DeleteAll(true)` it is a copy, the row as read with Rec's view at the Validate: the one of the row's write
    /// call where that answers (corpus:"LT XOV Tests"/T0_DeleteAll_Range, /TV_DeleteAll_SetRangeInTrigger,
    /// /T0_DeleteAll_Range_Temporary, /SalesHeader_DeleteAll_SubscriberAssigns), else flagged while it differs from `main`, the
    /// values an xRec of its own has. What the Validate writes there goes back to the row ([`Self::leave_shared_xrec`]).
    pub(crate) fn nested_validate_xrec(&mut self, rec: &Rec, main: &[Value]) -> Option<Rec> {
        let table = rec.borrow().table as usize;
        if let Some(mark @ crate::crm::XREC_OF_CRM_TRIGGER) = self.ext_trigger_xrec_running(table, rec) {
            let image = (rec.borrow().fields.to_vec(), Some(mark));
            return Some(Self::validate_xrec_handle(rec, &image));
        }
        let op = self.own_code_runs_on(rec).then(|| self.answering_operation(rec))??;
        if op.method != RecordOp::DeleteAll {
            return Some(op.xrec);
        }
        self.write_call_validate_xrec(rec).or_else(|| {
            let of_row = op.xrec.borrow();
            let x = Self::validate_xrec_handle(rec, &(of_row.fields.to_vec(), of_row.unpinned_buffer));
            let mut xs = x.borrow_mut();
            xs.buffer_assumption = of_row.buffer_assumption.clone();
            xs.innermost_xrec_assumed = of_row.innermost_xrec_assumed || !Self::same_values(&of_row.fields, main);
            drop(xs);
            Some(x)
        })
    }

    /// A Validate of `rec` starts that hands `x` to its triggers; true when [`Self::leave_shared_xrec`] must end it: it is nested
    /// in the operation whose handle `x` is and a read can be flagged, or own code nests it in a row of a `DeleteAll(true)`. `main`: the values an xRec of its own has. In a pinned
    /// step of a Validate of the table's own field nothing is flagged; in the others the reads are while the values differ from
    /// `main` and from the copy a running write call hands this Validate, and after a write.
    pub(crate) fn enter_nested_validate(&mut self, rec: &Rec, x: &Rec, main: &[Value]) -> bool {
        let Some(op) = self.answering_operation(rec) else {
            return false;
        };
        if !Rc::ptr_eq(&op.xrec, x) {
            let in_row = op.method == RecordOp::DeleteAll && self.own_code_runs_on(rec);
            if in_row {
                let start = x.borrow().fields.clone();
                let (x, row) = (x.clone(), Some((op.xrec, start)));
                self.shared_xrecs.push(SharedXrec {
                    x,
                    before: None,
                    row,
                    trigger_mark: None,
                });
            }
            return in_row;
        }
        let (pinned, table) = (self.pinned_step(rec, true), rec.borrow().table as usize);
        if pinned && op.method == RecordOp::Validate && self.field_on_validate_at(table, op.depth) {
            return false;
        }
        let known = pinned
            || Self::same_values(&x.borrow().fields, main)
            || self
                .call_of_validate(rec)
                .is_some_and(|(call, _)| call.xrec_holds(&x.borrow().fields));
        self.enter_assumed_xrec(x, !known, None);
        true
    }

    /// The xRec a table procedure called on `rc` runs with while an operation runs on `rc` (module header); `None` when none
    /// answers ([`Self::answering_operation`]).
    pub(super) fn innermost_operation_xrec(&self, rc: &Rec, pinned: bool) -> Option<ProcXrec> {
        let xrec = self.answering_operation(rc)?.xrec;
        Some(if pinned {
            ProcXrec::SharedPinned(xrec)
        } else {
            ProcXrec::SharedAssumed(xrec)
        })
    }

    /// Whether the pinned corpus measures the step, so that a read of the xRec is not flagged; the value never depends on it.
    /// The facts, each with the test that has it:
    /// - `Record.Validate` from a bare `[Test]`'s own codeunit, alone or nested in others, no record method on Rec since the
    ///   innermost one started (corpus:"XRS Tests"/Subscriber_VarRec_AfterInsert, corpus:"XRS Tests"/Subscriber_VarRec_NestedValidateInTrigger;
    ///   an assigned field is no touch, corpus:"XRR Tests"/AfterEvent_TriggerAssigns_TableProc), or at another site ([`Self::pinned_site`]);
    ///   no pinned test nests one through a procedure of the table running on another variable;
    ///   the outer one of a nest also from the callers of [`Self::outer_callers_measured`] (corpus:"XNV Tests");
    ///   a temporary record only with the buffer of [`Self::temporary_buffer_pinned`];
    /// - the field OnValidate of the table, or that or the OnAfterValidate of an extension, of the one `Record.Validate` of Rec calls
    ///   the procedure itself (corpus:"XTP XRec Table Proc Tests"/Stored, /Fresh, record/validate/XRecTableProcCalls.al:186-339) or
    ///   through a procedure of the table and a codeunit ([`Self::through_own_procedure`]): who called the Validate, what ran on
    ///   Rec and an operation around the Validate are no facts;
    /// - one `Insert(true)`, `Modify(true)` or `Delete(true)` from there on a record that is not temporary, in the triggers of [`Self::pinned_host`], Rec as the
    ///   trigger found it (corpus:"XTC XRec Through Cu Tests"/OnInsert_RecProc), or with fields assigned, in the subscriber of an
    ///   event the table's OnInsert or OnDelete itself raises, with or without xRec as a parameter
    ///   (events/xrec-manual-binding/XRecManualBindTrigInsTests.al:50, :171, XRecManualBindTrigDelTests.al:48,
    ///   XRecManualBindTrigSITests.al:372, :695);
    /// - the frames from the trigger to the caller: [`Self::pinned_hop`].
    ///
    /// `by_validate`: the caller is a `Record.Validate` of Rec that starts now, itself the one record method noted since.
    pub(super) fn pinned_step(&self, rc: &Rec, by_validate: bool) -> bool {
        let (handle, table, top) = (Rc::as_ptr(rc) as usize, rc.borrow().table as usize, self.frames.len());
        let from_test = |depth: usize| self.only_test_codeunit_frames(0, top.saturating_sub(depth));
        let hops = |from: usize, to: usize, write: bool| (from + 1..to).all(|d| self.pinned_hop(d, table, write));
        let untouched = |v: &super::ValidateRun| v.touches == usize::from(by_validate);
        let (temporary, buffer) = (rc.borrow().temporary, Self::temporary_buffer_pinned(&rc.borrow()));
        let writes = self.running_ops.borrow();
        let writes: Vec<_> = writes.iter().filter(|o| o.handle() == handle).collect();
        let validates: Vec<_> = self.validate_sites.iter().filter(|v| v.handle == handle).collect();
        match (writes.as_slice(), validates.as_slice()) {
            (_, [v])
                if self.sole_validate_from_al_at(handle, v.depth)
                    && ((top == v.depth + 1 && self.table_or_its_extension(self.frames[v.depth], table))
                        || (Self::own_procedure_buffer(&rc.borrow())
                            && self.through_own_procedure(v.depth, table))) =>
            {
                self.pinned_host(v.depth, table, RecordOp::Validate) && hops(v.depth, top, false)
            }
            ([op], [v]) if !temporary => {
                (op.facts.method, op.facts.statement()) == (RecordOp::Modify, true)
                    && self.after_modify_subscriber_at(v.depth - 1, table)
                    && self.pinned_site(v, rc, table)
                    && self.pinned_host(v.depth, table, RecordOp::Validate)
            }
            ([], [v]) => {
                let from_al = self.al_validates_at(handle, v.depth).is_some()
                    && buffer
                    && untouched(v)
                    && (from_test(v.depth) || (by_validate && self.outer_callers_measured(v.depth)));
                (from_al || self.pinned_site(v, rc, table))
                    && self.pinned_host(v.depth, table, RecordOp::Validate)
                    && hops(v.depth, top, false)
            }
            ([], [outer, .., inner]) => {
                self.al_validates_at(handle, inner.depth).is_some()
                    && buffer
                    && untouched(inner)
                    && (from_test(outer.depth) || self.outer_callers_measured(outer.depth))
                    && validates.iter().all(|v| self.pinned_nest_host(v.depth, table))
                    && validates.windows(2).all(|v| hops(v[0].depth, v[1].depth, false))
                    && (outer.depth + 1..inner.depth)
                        .all(|d| !self.table_or_its_extension(self.frames[d], table) || self.runs_on_variable(d, rc))
                    && hops(inner.depth, top, false)
            }
            ([op], []) if !temporary => {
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

    /// Whether the field OnValidate of table `table` in frame `depth` calls a procedure of the table, and that a codeunit's
    /// procedure (also through an interface) that is the caller now (corpus:"XTC XRec Through Cu Tests"/Way3_PlainCodeunit_AfterInsert,
    /// corpus:"XTC XRec Through Cu Tests"/Way4_Interface_AfterInsert).
    fn through_own_procedure(&self, depth: usize, table: usize) -> bool {
        self.frames.len() == depth + 3
            && self.field_on_validate_at(table, depth)
            && self.frames[depth + 1] == table
            && !self.call_stack[depth + 1].event
            && !self.routine_at(depth + 1).1.is_trigger
            && self.engine.program.objects[self.frames[depth + 2]].kind == ObjKind::Codeunit
    }

    /// Whether `r` is no temporary record, or one that holds the buffer of its own Insert, nothing written or read since
    /// (corpus:"XTC XRec Through Cu Tests"/Way3_TemporaryRecord, corpus:"XRS Tests"/Subscriber_VarRec_TemporaryRecord), or no
    /// row at all (corpus:"XRS Tests"/Subscriber_VarRec_TemporaryNeverInserted).
    fn temporary_buffer_pinned(r: &RecordState) -> bool {
        let own_insert = (true, false, false, false, false, ReadBy::NoRead);
        !r.temporary || Self::origin_facts(r).is_none_or(|o| o == own_insert)
    }

    /// Whether `r` is a buffer the pinned tests of [`Self::through_own_procedure`] run on: a temporary record as
    /// [`Self::temporary_buffer_pinned`] says, else a fresh one, the record's own Insert, a Get or a FindFirst (/Way3_FreshRecord, /Way3_PlainCodeunit_AfterInsert, /Way3_PlainCodeunit_AfterGet, /Way3_FindFirst,
    /// /Way3_GetOfCommittedRow).
    fn own_procedure_buffer(r: &RecordState) -> bool {
        if r.temporary {
            return Self::temporary_buffer_pinned(r);
        }
        let read = |by: ReadBy| Self::origin_facts(r).is_some_and(|o| o.5 == by);
        r.row_origin.is_none() || read(ReadBy::NoRead) || read(ReadBy::Get) || read(ReadBy::AlFindFirst)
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
                !r.is_trigger
                    && !facts.manual_subscriber
                    && !facts.single_instance
                    && !self.validate_event_leaves_out_xrec(d, table)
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

    /// Whether frame `d` runs a subscriber of a Validate event of table `table` that declares `Rec` and `CurrFieldNo` alone,
    /// so leaves out xRec. No pinned test has one: the step is assumed, and the value is the one BC 28.5 gives (assumption
    /// `xrec-innermost-operation`, corpus PR 2671, the XRecInsDelCallSub cells).
    fn validate_event_leaves_out_xrec(&self, d: usize, table: usize) -> bool {
        let r = self.routine_at(d).1;
        let subscriptions = (self.engine.events).subscriptions_of(self.frames[d], self.call_stack[d].routine);
        r.params == 2
            && Self::declares_param(r, "Rec")
            && Self::declares_param(r, "CurrFieldNo")
            && (subscriptions.iter())
                .any(|(t, event)| *t == table && matches!(&event[..], "onbeforevalidateevent" | "onaftervalidateevent"))
    }

    /// [`Self::pinned_host`] of a Validate in a nest: a subscriber there is one of the OnAfterValidateEvent alone. The pinned tests
    /// with an OnBeforeValidateEvent subscriber call the procedure in a single Validate
    /// (corpus:"XRS Tests"/BeforeValidateEventSubscriber_RecProcs_AfterInsert); in a nest it is assumed (al-runner issue 10591).
    fn pinned_nest_host(&self, d: usize, table: usize) -> bool {
        let o = self.frames[d];
        let after_event =
            || self.engine.events.subscriptions_of(o, self.call_stack[d].routine) == [(table, "onaftervalidateevent")];
        self.pinned_host(d, table, RecordOp::Validate)
            && (self.engine.program.objects[o].kind != ObjKind::Codeunit || after_event())
    }

    /// Whether frame `d`, between the trigger of an operation and the caller of the procedure, is a step a pinned test has: a
    /// procedure of the table or an extension, an `[IntegrationEvent(false, false)]` publisher and its subscriber (with all the
    /// parameters, [`Self::leaves_out_params`]; bound manually or not; a SingleInstance one bound manually, XRecManualBindTrigSITests), a procedure of a codeunit that is neither SingleInstance nor a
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
        let facts = &self.engine.object_facts[o];
        if subscriber && ((facts.single_instance && !facts.manual_subscriber) || self.leaves_out_params(d)) {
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

    /// Whether frame `d` runs a subscriber of an event that leaves out parameters of the event, or another subscriber that
    /// receives the event does, other than one that declares the record alone (the pinned
    /// corpus:"XRC Tests"/Wide_FirstDeclaresOnlyRecord).
    fn leaves_out_params(&self, d: usize) -> bool {
        let Some(p) = d.checked_sub(1).filter(|p| self.call_stack[*p].event) else {
            return false;
        };
        let publisher = self.routine_at(p).1;
        let all = |s: &Routine| Self::declares_all_params(s, publisher);
        let only_the_record = |s: &Routine| s.params == 1 && matches!(s.locals[0].ty, RtType::Record(..));
        let routine = |s: &crate::events::Subscriber| &self.engine.program.objects[s.object].routines[s.routine];
        let runs = |s: &crate::events::Subscriber| {
            !self.engine.object_facts[s.object].manual_subscriber || self.is_bound_object(s.object)
        };
        !all(self.routine_at(d).1)
            || (self.engine.events)
                .subscribers_at(self.frames[p], &publisher.name.to_lowercase())
                .is_some_and(|subs| {
                    subs.iter()
                        .any(|s| runs(s) && !all(routine(s)) && !only_the_record(routine(s)))
                })
    }

    /// Whether a subscriber that leaves out parameters of its event ([`Self::leaves_out_params`]) stands between the innermost
    /// operation on `rc` and the caller now, and no cell has it: a parameter that is not trailing
    /// ([`Self::leaves_out_middle_param`]), or any on a BC version for which the cells are not measured (`al_version::
    /// xrec_leading_params_measured`: the 27 series refuses, owner decision 2026-12-11).
    pub(super) fn left_out_params_unmeasured(&self, rc: &Rec) -> bool {
        let trailing = al_version::xrec_leading_params_measured(self.engine.target.as_ref());
        let left_out = |d: usize| match d.checked_sub(1).filter(|p| trailing && self.call_stack[*p].event) {
            Some(p) => Self::leaves_out_middle_param(self.routine_at(d).1, self.routine_at(p).1),
            None => !trailing && self.leaves_out_params(d),
        };
        let handle = Rc::as_ptr(rc) as usize;
        let writes = self.running_ops.borrow();
        let writes = (writes.iter()).filter(|o| o.handle() == handle && o.xrec.borrow().is_some());
        let validates = self.validate_sites.iter().filter(|v| v.handle == handle);
        let innermost = writes.map(|o| o.depth).chain(validates.map(|v| v.depth)).max();
        innermost.is_some_and(|o| (o + 1..self.frames.len()).any(left_out))
    }

    /// Whether the xRec of the innermost operation on `rc` holds other fields than the buffer of `call`.
    pub(super) fn operation_xrec_left(&self, rc: &Rec, call: &super::write_call_xrec::WriteCall) -> bool {
        (self.operations_on(rc).last()).is_some_and(|o| !call.xrec_holds(&o.xrec.borrow().fields))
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

    /// Whether frame `d` runs on the record variable `rc` itself: its instance (ADR-021) is one of that variable. Code of the same
    /// table on another variable that has `rc` as a `var` parameter does not (corpus-pr2671:"LT XNO Tests"/NV_peer: `Peer.On(Rec)`).
    pub(super) fn runs_on_variable(&self, d: usize, rc: &Rec) -> bool {
        let instance = self.call_stack[d].instance;
        (rc.borrow().globals.instances().iter()).any(|(_, i)| std::ptr::eq(Rc::as_ptr(i), instance))
    }

    /// Whether the code that runs now runs on the record variable `rc` itself ([`Self::runs_on_variable`]).
    pub(super) fn own_code_runs_on(&self, rc: &Rec) -> bool {
        (self.call_stack.len().checked_sub(1)).is_some_and(|d| self.runs_on_variable(d, rc))
    }

    /// A `Rename` of `rec`, whose xRec was `xrec`, ended well while its operation is still the innermost one: the xRec of the
    /// operation directly around it on the variable holds the Rename's xRec from now on, for the running trigger and for every
    /// other reader; one further out that has its own keeps it (corpus-pr2671:"LT XMX Tests"/Nest_Val_Ren_Own, /Nest_Val_RenOwn_Cu,
    /// /Nest_Val_Val_RenOwn_Cu; corpus-pr1885:"LT XHC Steps Tests"/Inner_Rename).
    pub(super) fn rename_into_outer(&self, rec: &Rec, xrec: &Rec) {
        let mut on = self.operations_on(rec);
        let renames = on.pop().is_some_and(|o| o.method == RecordOp::Rename);
        if let Some(outer) = on.pop().filter(|o| renames && !Rc::ptr_eq(&o.xrec, xrec)) {
            let mut x = outer.xrec.borrow_mut();
            x.fields = xrec.borrow().fields.clone();
            x.innermost_xrec_assumed = true;
        }
    }

    /// A trigger or an event of the write operation that runs on `rec` at this depth gets `xrec`: it is the operation's xRec from
    /// now on. Called for every trigger and table event (`run_trigger`, `table_event`); those of a Validate have their own.
    /// A trigger whose own reads refuse for a fact that is none of this rule ([`ExtXrecMiss::operation_measured`])
    /// leaves the operation its xRec, flagged.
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
            && op.xrec_measured()
        {
            let mark = x.borrow().unpinned_buffer;
            let keeps = mark.is_some_and(ExtXrecMiss::operation_measured);
            let mut of_op = op.xrec.borrow_mut();
            let kept = of_op.as_ref().filter(|_| keeps).map(|at_call| {
                let mut kept = at_call.borrow().clone();
                kept.innermost_xrec_assumed = true;
                Rc::new(RefCell::new(kept))
            });
            *of_op = Some(kept.unwrap_or_else(|| x.clone()));
        }
    }

    /// A table procedure starts that runs with `how`; true when it shares an operation's xRec ([`Self::leave_shared_xrec`] ends
    /// it). A pinned step ([`Self::pinned_step`]) flags no read of its own, and a value an assumed step wrote stays flagged in it;
    /// in an assumed one every read of a value is flagged.
    pub(crate) fn enter_shared_proc(&mut self, how: &ProcXrec) -> bool {
        let marked =
            |x: &Rec| x.borrow().unpinned_buffer == Some(XREC_OF_INSERT_DELETE_CALL) || self.card_trigger_xrec(x);
        let (x, assumed, under) = match how {
            ProcXrec::SharedAssumed(x) => (x, true, None),
            ProcXrec::SharedPinned(x) if marked(x) => (x, false, None),
            ProcXrec::SharedUnder(x, id) => (x, false, Some(*id)),
            _ => return false,
        };
        let blank = self.initial_fields(x.borrow().table as usize);
        let read = assumed && !Self::same_values(&x.borrow().fields, &blank);
        self.enter_assumed_xrec(x, read, under);
        true
    }

    /// A table procedure or a nested Validate starts to run on an operation's xRec; `flag`: its reads are flagged from the start.
    ///
    /// The mark of an extension's insert or delete trigger lists the record methods the trigger's own code may call on its xRec;
    /// the code that starts here calls every method, also a copy from it (corpus:"LT XRM Three Tests"/Insert_True_ThreeExt_TableProcReadsXRecView,
    /// /Delete_True_ThreeExt_TableProcReadsXRecView: `GetFilters`, `CurrentKey`, `Count`). So the mark is off while it runs, and its
    /// reads mark the step from the trigger to it, `xrec-copy-at-call`, not the trigger's own `xrec-insert-delete-call`:
    /// that one goes to the SingleInstance codeunits the trigger wrote (`xrec_written.rs`) and from them to later tests.
    ///
    /// The mark of a card's insert stays on, also when a Validate holds that xRec: only its fields and `Format` have cells
    /// (`page_insert_xrec.rs`). The step's reads mark `xrec-ext-trigger-chain-page-caller`.
    ///
    /// `under`: the reads of this use mark that assumption instead; the trigger's own reads keep what they had.
    fn enter_assumed_xrec(&mut self, x: &Rec, flag: bool, under: Option<Assumption>) {
        let of_card = self.card_trigger_xrec(x);
        let mut xs = x.borrow_mut();
        let before = (!xs.innermost_xrec_assumed).then(|| xs.fields.clone());
        xs.innermost_xrec_assumed |= flag;
        let own = (xs.unpinned_buffer, xs.buffer_assumption.clone());
        let replaced = of_card || under.is_some() || own.0 == Some(XREC_OF_INSERT_DELETE_CALL);
        let trigger_mark = replaced.then_some(own);
        if let Some(id) = under {
            xs.unpinned_buffer = None;
            xs.buffer_assumption = Some(id.into());
        } else if of_card {
            xs.unpinned_buffer = Some(XREC_OF_PAGE_INSERT);
            xs.buffer_assumption = Some(Assumption::XRecExtTriggerChainPageCaller.into());
        } else if trigger_mark.is_some() {
            xs.unpinned_buffer = None;
            xs.buffer_assumption.get_or_insert(Assumption::XrecCopyAtCall.into());
        }
        self.shared_xrecs.push(SharedXrec {
            x: x.clone(),
            before,
            row: None,
            trigger_mark,
        });
    }

    /// The newest use of an operation's xRec ended: a read of the xRec is no longer flagged, unless the use changed it. The
    /// fields a Validate nested in a row of a `DeleteAll(true)` changed in its copy go to the row's xRec, flagged: every later
    /// reader of the row has them (measured on BC 28.5, two rows, `Rec.Proc()` and a codeunit; assumption
    /// `xrec-innermost-operation`). A filter set on the copy stays in the Validate.
    pub(crate) fn leave_shared_xrec(&mut self) {
        let Some(SharedXrec {
            x,
            before,
            row,
            trigger_mark,
        }) = self.shared_xrecs.pop()
        else {
            return;
        };
        if let Some((mark, assumption)) = trigger_mark {
            let mut xs = x.borrow_mut();
            xs.unpinned_buffer = mark;
            xs.buffer_assumption = assumption;
        }
        if let Some((row, start)) = row {
            let (x, mut row) = (x.borrow(), row.borrow_mut());
            for (i, (new, old)) in x.fields.iter().zip(start.iter()).enumerate() {
                if !Self::same_values(std::slice::from_ref(new), std::slice::from_ref(old)) {
                    row.fields[i] = new.clone();
                    row.innermost_xrec_assumed = true;
                }
            }
        }
        if let Some(before) = before {
            let mut xs = x.borrow_mut();
            xs.innermost_xrec_assumed = !Self::same_values(&xs.fields, &before);
        }
    }
}
