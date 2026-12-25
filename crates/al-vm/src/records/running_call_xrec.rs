//! The xRec of a procedure of a table or of one of its table extensions called on a record while a trigger of the same record
//! runs, by code that holds no xRec of it (`Session::running_call_xrec`, by `table_proc_xrec` in `nested_validate.rs`): the
//! running trigger's xRec in the chains of calls the corpus measured, else a blank xRec marked `XREC_OF_RUNNING_CALL` whose
//! read refuses. While a table extension's insert or delete trigger runs on the record, the blank xRec carries that trigger's
//! mark instead (`ext_trigger_xrec.rs`, not measured), checked before every chain.
//!
//! The chains a field OnValidate of the record starts, ending in a codeunit procedure that has the record as a `var` parameter
//! and calls the procedure on it (al-runner issues 8189 and 8284), the trigger's xRec shared:
//! - through a procedure of the table that is no trigger (`through_own_procedure`), on the buffers and Validate call sites
//!   `validate_of_own_procedure_chain` lists (corpus:"XTC XRec Through Cu Tests");
//! - straight from the trigger (`straight_from_trigger`), or from the subscriber of an integration event the trigger raises
//!   (`through_subscriber`), corpus:"XRS Tests". Under a Validate the table's own code nested,
//!   BC keeps one xRec for both Validates; this runner does too in the nests `nested_validate_xrec` shares. Where the inner
//!   Validate kept its own copy, the xRec is shared only while neither was assigned or filtered (`nested_xrecs_untouched`),
//!   and for reading only (`ProcXrec::SharedReadOnly`, `XREC_CHANGED_UNDER_NESTED_VALIDATE`).
//!
//! Every such chain also needs the facts its cells share (`cell_facts`); the Validate called by other code than a test
//! procedure, and an event with two subscribers, run through assumption `xrec-table-proc-callers-subscribers`
//! (`callers_assumed`, `subscribers_measured`). A record changed after its OnBeforeValidateEvent returned on the two chains of
//! al-runner issue 8284 runs through assumption `xrec-table-proc-routes` (al-runner issue 8974), as do the other combinations of
//! record state and callers `xrec_route_cells.rs` lists (al-runner issue 9498).
//!
//! Under a write trigger of `write_trigger_below` (the table's OnInsert, OnModify or OnDelete, or a table extension's
//! OnBeforeModify, corpus:"XTC XRec Through Cu Tests"), through a codeunit (`through_write_trigger`) and as
//! `Rec.Proc()` from the table's own code (`write_trigger_own_call_xrec`): a copy of the trigger's xRec values
//! (`ProcXrec::PlainWith`), so an assignment or a filter stays in the procedure as on a plain call, and the trigger keeps its
//! own xRec. Only while the trigger and the code it called ran no record method on the record and left its fields as the
//! trigger found them (`WriteTriggerRun`, pushed by `Session::run_trigger`, noted by `Session::note_record_touch`). A
//! procedure the shared one calls on Rec: `shared_xrec_of_own_procedure`.

use super::nested_validate::{ProcXrec, ValidateRun, ValidateSite, XREC_OF_RUNNING_CALL};
use super::xrec_route_cells::{CellChain, CodeunitValidate, RecordSince, Subscribers, measured_cell};
use crate::records::Rec;
use crate::{Frame, Session};
use al_builtins::assumptions::{self, Assumption};
use al_builtins::value::{RecordState, RtType, Value};
use al_ir::{ObjKind, Routine};
use std::rc::Rc;

/// How many procedures of the table corpus:"XRS Tests" measured between the trigger that nests a
/// Validate and the Validate (none, one, two and three: `Subscriber_VarRec_NestedValidateInTrigger` corpus:"XRS Tests"/Subscriber_VarRec_NestedValidateInTrigger,
/// `..._NestedValidateInFirstTableProcedure` corpus:"XRS Tests"/Subscriber_VarRec_NestedValidateInFirstTableProcedure, `..._NestedValidateInTableProcedure` corpus:"XRS Tests"/Subscriber_VarRec_NestedValidateInTableProcedure,
/// `..._NestedValidateInThirdTableProcedure` corpus:"XRS Tests"/Subscriber_VarRec_NestedValidateInThirdTableProcedure).
pub(super) const NESTING_PROCEDURES_MEASURED: usize = 3;

/// The refusal when a procedure that shared the trigger's xRec under a Validate the table's own code nested (`nested_by_own_code`)
/// changed it: real BC keeps one xRec for both Validates, so an assignment shows to the trigger of the outer Validate too
/// (record/validate/XRecTableProcThroughSubscriber.al:750 `I after x=0/SET/I1`) and a filter in both triggers (:1078
/// `I filters=Series: F`), where this runner keeps the two triggers' xRecs apart: in every shape `nested_validate_xrec` does not
/// share.
pub(crate) const XREC_CHANGED_UNDER_NESTED_VALIDATE: &str = "a change to xRec (an assignment, a filter or another view of it) in a table procedure called through an event subscriber under a Validate that the table's own code nested: real BC shows it to the outer Validate's trigger too, which this runner keeps apart";

/// The facts of a buffer's origin `origin_facts` reads: own write, read in the write transaction, lock rule, own Modify, Find of a
/// committed version, the read.
pub(super) type OriginFacts = (bool, bool, bool, bool, bool, al_builtins::value::ReadBy);

/// The origin of a Get of a row the open transaction wrote (`AfterGet`, corpus:"XTC XRec Through Cu Tests"/AfterGet).
pub(super) const AFTER_GET: OriginFacts = (true, true, false, false, false, al_builtins::value::ReadBy::Get);

/// The chain of calls `measured_chain` found below a procedure call: the object whose running trigger's xRec the procedure
/// shares (the table, or the table extension whose trigger runs); when a Validate the table's own code nested runs, that
/// Validate's xRec; whether the procedure shares the xRec for reading only, or gets a copy of its values; whether a fact of the
/// chain is only measured by the open probe of assumption `xrec-table-proc-callers-subscribers` (`cell_facts`,
/// `subscribers_measured`), and whether the record changed since its Validate started, only by assumption
/// `xrec-table-proc-routes` (`cell_facts`).
struct Chain {
    trigger_object: usize,
    nested: Option<Rec>,
    /// Under the nested Validate, when its two xRecs are two copies (`nested_validate_xrec` gave the inner Validate its own): the
    /// procedure shares the xRec for reading only.
    read_only: bool,
    /// Under a write trigger (`through_write_trigger`): the procedure gets a copy of the xRec's values.
    copy: bool,
    assumed: bool,
    routes: bool,
    /// The record reached the event through more transfers than the pinned cell's single raise from the trigger: only measured
    /// by the open probe of assumption `xrec-sites-composed`.
    composed: bool,
    /// A nested trigger wrote the row since the Validate started (`after_nested_write`): only measured by the open probe of
    /// assumption `xrec-after-nested-write`.
    nested_write: bool,
    /// A subscriber of the event declares only the leading part of its parameters (`Declared::Leading`): only measured by the
    /// open probe of assumption `xrec-subscriber-leading-params`.
    leading: bool,
}

/// How a subscriber declares the parameters of its event (`Session::declared_params`).
#[derive(Clone, Copy, PartialEq, Eq)]
enum Declared {
    /// All of them, with their `var` marks (record/validate/XRecTableProcThroughSubscriber.al:528-576).
    All,
    /// The leading ones, with their names and `var` marks; the trailing ones left out (assumption
    /// `xrec-subscriber-leading-params`).
    Leading,
}

impl Chain {
    /// A chain of pinned facts only, sharing the running trigger's xRec of `trigger_object` for reading and writing.
    fn pinned(trigger_object: usize) -> Chain {
        Chain {
            trigger_object,
            nested: None,
            read_only: false,
            copy: false,
            assumed: false,
            routes: false,
            composed: false,
            leading: false,
            nested_write: false,
        }
    }

    /// Notes the assumptions the chain runs through (always true, for a match guard).
    fn hit_assumptions(&self) -> bool {
        [
            (self.assumed, Assumption::XrecTableProcCallersSubscribers),
            (self.routes, Assumption::XrecTableProcRoutes),
            (self.composed, Assumption::XrecSitesComposed),
            (self.leading, Assumption::XrecSubscriberLeadingParams),
            (self.nested_write, Assumption::XrecAfterNestedWrite),
        ]
        .into_iter()
        .for_each(|(on, a)| {
            if on {
                assumptions::assume(a);
            }
        });
        true
    }
}

/// A trigger of `write_trigger_below` running on a record (`Session::write_trigger_runs`, pushed by `Session::run_trigger`): the
/// record's handle, the depth of `call_stack` the trigger runs at, the record's fields when it started, and whether a record
/// method or a write of a whole record ran on the record since (`Session::note_write_trigger_touch`).
pub(crate) struct WriteTriggerRun {
    handle: usize,
    depth: usize,
    entered: Vec<Value>,
    touched: bool,
}

/// The names of the triggers of `write_trigger_below`: the table's OnInsert, OnModify and OnDelete, a table extension's
/// OnBeforeModify.
const WRITE_TRIGGERS: [&str; 4] = ["OnInsert", "OnModify", "OnDelete", "OnBeforeModify"];

impl Session {
    /// Notes the trigger `routine` of `object` starting on `rec` when it is one of `WRITE_TRIGGERS` (no field trigger): pushes
    /// its `WriteTriggerRun`. Whether it pushed one, for `Session::run_trigger` to pop when the trigger ends.
    pub(crate) fn write_trigger_starts(&mut self, object: usize, routine: usize, rec: &Rec) -> bool {
        let r = &self.engine.program.objects[object].routines[routine];
        let measured =
            r.is_trigger && r.field.is_none() && WRITE_TRIGGERS.iter().any(|n| r.name.eq_ignore_ascii_case(n));
        if measured {
            self.write_trigger_runs.push(WriteTriggerRun {
                handle: Rc::as_ptr(rec) as usize,
                depth: self.call_stack.len(),
                entered: rec.borrow().fields.to_vec(),
                touched: false,
            });
        }
        measured
    }

    /// Notes that record method `method` ran on `rec` (`Session::record_op`), or a whole record or another record's filter was
    /// written into it (`None`: `Session::replace_record_fields`, `CopyFilter` in `recmeta.rs`), to the two watches of a running
    /// trigger: `Session::note_ext_before_touch` (ext_trigger_xrec.rs) and `Session::note_write_trigger_touch`; and to the
    /// record's `codeunit_read` mark (`Session::end_codeunit_read`, codeunit_read.rs).
    #[inline]
    pub(crate) fn note_record_touch(
        &mut self,
        method: Option<al_builtins::record_op::RecordOp>,
        rec: &Rec,
        args: &[Value],
    ) {
        self.end_codeunit_read(method, rec, args);
        if !self.ext_before_watch.borrow().is_empty() {
            self.note_ext_before_touch(method, rec);
        }
        if !self.write_trigger_runs.is_empty() {
            self.note_write_trigger_touch(rec);
        }
    }

    /// Another record's filters were written into `rec` (`CopyFilter` in `recmeta.rs`, after the write): a touch for the
    /// watches of [`Self::note_record_touch`] and for the calls of `write_call_xrec.rs` (`Session::note_write_call_touch`).
    pub(crate) fn note_filters_copied_in(&mut self, rec: &Rec) {
        self.note_record_touch(None, rec, &[]);
        self.note_write_call_touch(None, rec);
    }

    /// Each running `WriteTriggerRun` of `rec` counts as touched (`Session::note_record_touch`). Every method counts: the
    /// cells' trigger and codeunit run none on the record before the call (record/validate/XRecTableProcThroughCodeunit.al:104-119
    /// `RunWriteTrigger`, :294-297 `XTC Mover.Handle`).
    fn note_write_trigger_touch(&mut self, rec: &Rec) {
        let handle = Rc::as_ptr(rec) as usize;
        for w in self.write_trigger_runs.iter_mut().filter(|w| w.handle == handle) {
            w.touched = true;
        }
    }

    /// Whether the `WriteTriggerRun` of the trigger in frame `t` on `rc` (its fields `fields`) finds the record as the trigger
    /// found it: no record method and no whole-record write ran on it since, and its fields are the same.
    fn write_trigger_untouched(&self, rc: &Rec, fields: &[Value], t: usize) -> bool {
        let handle = Rc::as_ptr(rc) as usize;
        self.write_trigger_runs
            .iter()
            .any(|w| w.handle == handle && w.depth == t && !w.touched && Self::same_values(fields, &w.entered))
    }

    /// A procedure of table `object` (or of one of its table extensions) called on `rc` by code that holds no xRec of it (frame
    /// `f`, no case of `frame_xrec`).
    /// - Called from the code of the record's table or of one of its table extensions (a trigger or procedure of any of them): a
    ///   plain call, as `table_proc_xrec` lists (corpus:"PW Table Globals Probe"/XRecPlainProc_ChangedInMemory_NotModified, corpus:"PW Table Globals Probe"/XRecPlainProc_AfterGet, corpus:"PW Table Globals Probe"/XRecPlainProc_AfterModify, corpus:"PW Table Globals Probe"/XRecPlainProc_GlobalsSetThroughXRecStayVisible, corpus:"PW Table Globals Probe"/Rename_OnRenameSeesTheVariablesGlobals; al-test-cli suite `xrec_proc_call_scope.rs`),
    ///   unless the caller shares a running call's xRec (`shared_xrec_of_own_procedure`).
    /// - Called from other code while triggers or procedures on the same record run further up: the instances of the record
    ///   variable (ADR-021) of its table and of its table extensions that hold `rc` as Rec, and those calls' xRecs
    ///   (`running_xrecs`); while a validate event of `rc` is raised, also the xRec it hands its subscribers
    ///   (`raised_validate_event_xrec`, records/validate_event_xrec.rs).
    /// - A chain the corpus measured (`measured_chain`): the xRec of the call running on the table's own instance (the field
    ///   trigger's), shared, so an assignment to it shows in the trigger after the call
    ///   (corpus:"XTC XRec Through Cu Tests" `Way3_ProcAssignsXRec_TriggerReadsAfter`,
    ///   corpus:"XRS Tests"/Subscriber_ExtProcAssignsXRec_TriggerReadsAfter, corpus:"XRS Tests"/Subscriber_ExtProcAssignsXRec_Nested_TriggersReadAfter, corpus:"XRS Tests"/Codeunit_ExtProcAssignsXRec_TriggerReadsAfter).
    /// - Any other shape, when one of those xRecs holds other values than the blank record a plain call gets: the blank xRec
    ///   marked `XREC_OF_RUNNING_CALL`, so a read of it refuses.
    /// - Else, and when no call on the record runs: a plain call (corpus:"PW Table Globals Probe"/XRecPlainProc_ChangedInMemory_NotModified, corpus:"PW Table Globals Probe"/XRecPlainProc_AfterGet, corpus:"PW Table Globals Probe"/XRecPlainProc_AfterModify, corpus:"PW Table Globals Probe"/XRecPlainProc_GlobalsSetThroughXRecStayVisible, corpus:"PW Table Globals Probe"/Rename_OnRenameSeesTheVariablesGlobals XRecPlainProc_*).
    pub(super) fn running_call_xrec(&mut self, object: usize, rc: &Rec, f: &Frame) -> ProcXrec {
        let table = rc.borrow().table as usize;
        let ext_trigger = self.ext_trigger_xrec_running(table, rc);
        // No xRec of a CRM table's write trigger is measured (`crm/triggers.rs`), whatever the chain.
        if let Some(mark @ crate::crm::XREC_OF_CRM_TRIGGER) = ext_trigger {
            return ProcXrec::PlainUnpinned(mark);
        }
        let own = self.table_or_its_extension(f.object, table);
        // The pinned chains of record/validate/XRecTableProcThroughCodeunit.al answer first, as on main.
        if own
            && ext_trigger.is_none()
            && let Some(x) = self.write_trigger_own_call_xrec(object, table, rc, f)
        {
            return ProcXrec::PlainWith(x.borrow().fields.clone());
        }
        // Called from a trigger of a measured Insert, Delete, Modify or Rename call on the record, or from the subscriber chain
        // of an Insert or Delete (`write_call_xrec.rs`).
        if let Some((call, place)) = self.write_call_proc_xrec(object, rc, f) {
            return ProcXrec::OfWriteCall(call, place);
        }
        // The chain from an extension's OnAfterInsert or OnAfterDelete through a codeunit (`write_call_xrec/ext_trigger_chain.rs`).
        // Or the extension's own call on Rec in its insert trigger, a list part inserting the row (`page_insert_xrec.rs`).
        let chain = self.ext_trigger_chain_xrec(object, rc, f);
        if let Some(x) = chain.or_else(|| self.part_insert_proc_xrec(object, rc, f)) {
            return x;
        }
        // A table extension's insert or delete trigger runs on the record: its xRec is not measured, nor is the procedure's.
        if let Some(mark) = ext_trigger {
            return ProcXrec::PlainUnpinned(mark);
        }
        if own {
            let Some(x) = self.shared_xrec_of_own_procedure(rc, f) else {
                return ProcXrec::Plain;
            };
            let blank = self.initial_fields(table);
            return if Self::same_values(&x.borrow().fields, &blank) {
                ProcXrec::Plain
            } else {
                ProcXrec::PlainUnpinned(XREC_OF_RUNNING_CALL)
            };
        }
        let blank = self.initial_fields(table);
        let not_blank = |x: &Rec| !Self::same_values(&x.borrow().fields, &blank);
        let running = self.running_xrecs(table, rc);
        let event = self.raised_validate_event_xrec(rc);
        if !running.iter().any(|(_, x)| not_blank(x)) && !event.as_ref().is_some_and(not_blank) {
            return ProcXrec::Plain;
        }
        if let Some(chain) = self.measured_chain(object, table, rc, f)
            && let Some((_, x)) = running.iter().find(|(o, _)| *o == chain.trigger_object)
            && not_blank(x)
            && chain.nested.as_ref().is_none_or(|inner| Rc::ptr_eq(inner, x))
            && chain.hit_assumptions()
        {
            return match (chain.copy, chain.read_only) {
                (true, _) => ProcXrec::PlainWith(x.borrow().fields.clone()),
                (false, true) => ProcXrec::SharedReadOnly(x.clone()),
                (false, false) => ProcXrec::Shared(x.clone()),
            };
        }
        ProcXrec::PlainUnpinned(XREC_OF_RUNNING_CALL)
    }

    /// The xRec of the procedure in frame `f`, of the table or of one of its table extensions, when it runs on `rc` with an xRec
    /// it shares with its caller or a running call (`shared_proc_xrec`; not a trigger, nor a procedure the table's own trigger
    /// calls unqualified, whose instance holds the trigger's xRec). A procedure
    /// it calls on `rc` (`Rec.OtherProc()`) refuses a read of xRec when that xRec holds other values than a blank record
    /// (`running_call_xrec`): BC gives the unqualified call the caller's xRec, as here (both run on one instance); the call on
    /// Rec from such a procedure is not measured.
    fn shared_xrec_of_own_procedure(&self, rc: &Rec, f: &Frame) -> Option<Rec> {
        if self.engine.program.objects[f.object].routines[f.routine].is_trigger {
            return None;
        }
        let (_, r, x) = self.instance_rec_xrec(f)?;
        (Rc::ptr_eq(&r, rc) && self.shared_proc_xrec.iter().any(|p| Rc::ptr_eq(p, &x))).then_some(x)
    }

    /// The object of the instance of frame `f` (ADR-021), and the Rec and xRec its slots hold.
    pub(super) fn instance_rec_xrec(&self, f: &Frame) -> Option<(usize, Rec, Rec)> {
        let fi = f.instance.borrow();
        let o = &self.engine.program.objects[fi.object as usize];
        let slot = |s: Option<usize>| s.and_then(|s| fi.globals.get(s));
        match (slot(o.rec_slot), slot(o.xrec_slot)) {
            (Some(Value::Record(r)), Some(Value::Record(x))) => Some((fi.object as usize, r.clone(), x.clone())),
            _ => None,
        }
    }

    /// The xRecs of the calls running on the record variable `rc` of table `table`: of each instance (ADR-021) of the table
    /// and of its table extensions whose Rec slot holds `rc` (`enter_record` fills it while the call runs, `leave_record`
    /// empties it), with the instance's object.
    pub(super) fn running_xrecs(&self, table: usize, rc: &Rec) -> Vec<(usize, Rec)> {
        let instances = rc.borrow().globals.instances();
        let objects = &self.engine.program.objects;
        let mut running = Vec::new();
        for (object, inst) in instances {
            let object = object as usize;
            if !self.table_or_its_extension(object, table) {
                continue;
            }
            let o = &objects[object];
            let (Some(rs), Some(xs)) = (o.rec_slot, o.xrec_slot) else {
                continue;
            };
            let i = inst.borrow();
            if let (Value::Record(r), Value::Record(x)) = (&i.globals[rs], &i.globals[xs])
                && Rc::ptr_eq(r, rc)
            {
                running.push((object, x.clone()));
            }
        }
        running
    }

    /// The chain of calls below a call of a procedure of `object` on `rc` (a record of table `table`) from frame `f`, when it is
    /// one the corpus measured, every fact by equality; `None` for any other chain. The innermost frame `f` runs a procedure of a
    /// codeunit, called directly, that has `rc` as a `var` parameter.
    fn measured_chain(&self, object: usize, table: usize, rc: &Rec, f: &Frame) -> Option<Chain> {
        let n = self.frames.len();
        if n < 2 || self.call_stack.len() != n {
            return None;
        }
        let objects = &self.engine.program.objects;
        let (cu, cu_frame) = (self.frames[n - 1], self.call_stack[n - 1]);
        if cu != f.object || cu_frame.routine != f.routine || cu_frame.event || objects[cu].kind != ObjKind::Codeunit {
            return None;
        }
        let callee = &objects[cu].routines[cu_frame.routine];
        let subscriber = callee
            .attributes
            .iter()
            .any(|a| a.name.eq_ignore_ascii_case("EventSubscriber"));
        if subscriber && let Some(chain) = self.through_subscriber(object, table, rc, f) {
            return Some(chain);
        }
        let var_param = (0..callee.params).any(|i| {
            callee.by_var.get(i) == Some(&true)
                && matches!(f.locals.get(i), Some(Value::Record(p)) if Rc::ptr_eq(p, rc))
        });
        let on_run = !var_param && self.on_run_of_record(f, rc);
        if !var_param && !on_run {
            return None;
        }
        if var_param {
            // A subscriber of a table event right above the trigger (a Modify in the trigger) is not the codeunit called from it.
            if let Some(attributed) = self.through_own_procedure(object, table, rc) {
                return Some(Chain {
                    assumed: attributed,
                    ..Chain::pinned(table)
                });
            }
            if subscriber {
                return None;
            }
            if let Some((trigger_object, attributed)) = self.through_write_trigger(object, table, rc) {
                return Some(Chain {
                    copy: true,
                    assumed: attributed,
                    ..Chain::pinned(trigger_object)
                });
            }
        } else if subscriber {
            return None;
        }
        // The pinned cells call a plain codeunit procedure or, from the test, a TryFunction with the record by `var`
        // (corpus:"XRS Tests"/Codeunit_TryFunctionCallsTableExtensionProcedure); the OnRun of `Codeunit.Run(Rec)` is a transfer corpus PR
        // 1885 measured (`measured_transfers_between`), composed.
        let try_function = Self::has_attribute(callee, "TryFunction");
        let frame = (on_run, usize::from(try_function));
        self.straight_from_trigger(object, table, rc, frame)
    }

    /// Whether frame `f` runs the `OnRun` of a codeunit that is no test codeunit, whose Rec (its TableNo record) is `rc`: the
    /// record `Codeunit.Run(Rec)` handed it by reference (`codeunit_run` in transactions.rs). Corpus PR 1885
    /// record/validate/XRecFramesToRaise.al:308 (`Get_CodeunitRun`), :343 (`Committed_CodeunitRunUsed`): the OnRun and the
    /// table procedures it calls on Rec read the field trigger's xRec.
    fn on_run_of_record(&self, f: &Frame, rc: &Rec) -> bool {
        let ob = &self.engine.program.objects[f.object];
        let r = &ob.routines[f.routine];
        self.measured_codeunit(f.object)
            && r.is_trigger
            && r.name.eq_ignore_ascii_case("OnRun")
            && ob.rec_slot.is_some_and(
                |s| matches!(f.instance.borrow().globals.get(s), Some(Value::Record(own)) if Rc::ptr_eq(own, rc)),
            )
    }

    /// The chain record/validate/XRecTableProcThroughCodeunit.al pins (`Way3_*` and `Way4_*`, :365-414): `object` is the table
    /// itself; below the codeunit procedure (plain or reached through an interface, as on main also a subscriber of a table event
    /// the procedure raised; `XTC Mover.Handle` :294-296, `XTC Iface Mover.Handle` :322-324), a procedure of the table that is no
    /// trigger (`CallPlain` :141-145, `CallIface` :148-154), then the table's field OnValidate (:46-58); the Validate is
    /// `validate_of_own_procedure_chain`. `Some(attributed)` when the chain is one of those, `attributed`: its test method
    /// carries attributes beyond `[Test]` (`attributed_test_code`).
    fn through_own_procedure(&self, object: usize, table: usize, rc: &Rec) -> Option<bool> {
        let n = self.frames.len();
        if n < 3 {
            return None;
        }
        let (proc_o, proc_frame) = (self.frames[n - 2], self.call_stack[n - 2]);
        let proc = &self.engine.program.objects[proc_o].routines[proc_frame.routine];
        let shape = object == table
            && proc_o == table
            && !proc_frame.event
            && !proc.is_trigger
            && self.field_on_validate_at(table, n - 3);
        if !shape {
            return None;
        }
        self.validate_of_own_procedure_chain(rc, n - 3)
    }

    /// The Validate whose trigger runs in frame `trigger`, in the chain `through_own_procedure` (record/validate/
    /// XRecTableProcThroughCodeunit.al), is the one Validate of `rc` that runs, and one the file measured:
    /// - `Record.Validate` from AL code (:358), on a buffer of `measured_buffer`;
    /// - `FieldRef.Validate(Value)` straight from the test procedure, on the RecordRef `GetTable` filled from the buffer `AfterGet`
    ///   (`Way3_FieldRefValidate` :469-486): no read of the RecordRef's own since (`RecordState::dirty_base` `None`, which
    ///   `RecordRef.Open`, `Get` and the Finds set), so a RecordRef that read the row itself keeps main's refusal;
    /// - `SetValue` of a TestPage control straight from the test procedure, on the Card that `OpenEdit` and `GoToKey` positioned on
    ///   the row `AfterInsert` inserted (`Way3_TestPageSetValue` :447-467; the site's `after_go_to_key_on_card`).
    fn validate_of_own_procedure_chain(&self, rc: &Rec, trigger: usize) -> Option<bool> {
        let run = self.sole_validate_run(Rc::as_ptr(rc) as usize)?;
        let skip = self.frames.len() - trigger;
        let from_test = || run.depth == trigger && run.with_value && self.xrec_test_codeunit_frames(0, skip);
        let attributed = self.attributed_test_code(0, skip);
        let r = rc.borrow();
        let measured = match run.site {
            // No caller is checked on this branch, as on main, and no handler mark is set (`then_some(false)`).
            Some(ValidateSite::AlRecordValidate) => {
                return self.measured_buffer(&r, Rc::as_ptr(rc) as usize).then_some(false);
            }
            Some(ValidateSite::FieldRef) => from_test() && self.buffer_after_get(&r) && r.dirty_base.is_none(),
            Some(ValidateSite::TestPageControl {
                new_line_of_trapped_static_card: false,
                after_go_to_key_on_card: true,
                trapped_multi_part_card_new_edit: false,
                trapped_static_list_line: false,
            }) => from_test() && self.buffer_of_test_page(&r),
            _ => false,
        };
        measured.then_some(attributed)
    }

    /// The codeunit procedure, no event subscriber and not reached through an interface (`iface_frames`), called straight from the
    /// table's field OnValidate calls a procedure of the table or of one of its table extensions: the trigger's xRec, the
    /// Validate being the one `Record.Validate` AL code called on the record, whose trigger is that
    /// frame, on a buffer of `straight_chain_buffer` (corpus:"XTC XRec Through Cu Tests"
    /// `CodeunitFromTriggerDirectly_AfterGet`, `BaseField_Codeunit_ExtProc`; corpus:"XRS Tests"/Codeunit_ExtProc_BufferDiffersFromRow,
    /// corpus:"XRS Tests"/Codeunit_BaseProc_AfterInsert, corpus:"XRS Tests"/Codeunit_ExtProcAssignsXRec_TriggerReadsAfter). Which facts are
    /// only assumed (`cell_facts`). Or the OnValidate of a field of a table extension calls the codeunit, which calls a
    /// procedure of the table, the facts all pinned (`ExtField_Codeunit_BaseProc` corpus:"XRS Tests"/Subscriber_VarRec_NestedValidateInTrigger, `ValidateExtAndObserve` corpus:"XRS Tests"/Codeunit_ExtProc_BufferDiffersFromRow): the
    /// extension's xRec. `frame`: whether the codeunit frame is a composed transfer (an OnRun, from a base field only), and
    /// how many TryFunction frames run above the trigger; a TryFunction under assumed callers is composed too (corpus PR 1885
    /// record/validate/XRecFramesToRaise.al:369, :391: the pinned TryFunction cell :1176 runs from the test). The object whose
    /// trigger runs, which facts are only assumed, and whether composed (`cell_facts`, or the frame). On a base field, a buffer
    /// that was `AfterGet` when the Validate started and that one write of a nested trigger changed (`after_nested_write`) runs
    /// through assumption `xrec-after-nested-write`, on the composed steps only.
    fn straight_from_trigger(
        &self,
        object: usize,
        table: usize,
        rc: &Rec,
        (frame_composed, tries_above): (bool, usize),
    ) -> Option<Chain> {
        let n = self.frames.len();
        let trigger_object = self.frames[n - 2];
        let ext_field = object == table && self.ext_field_on_validate_at(table, n - 2);
        let shape = self.table_or_its_extension(object, table)
            && !self.iface_frames.contains(&(n - 1))
            && (self.field_on_validate_at(table, n - 2) || ext_field)
            && self.sole_validate_from_al_at(Rc::as_ptr(rc) as usize, n - 2);
        let nested_write = shape && !ext_field && self.after_nested_write(rc, n - 2, n - 1);
        if !shape || !(nested_write || self.straight_chain_buffer(&rc.borrow(), ext_field)) {
            return None;
        }
        let (assumed, routes, steps) =
            self.cell_facts(rc, self.frames[n - 1], (n - 2, n - 2, tries_above), CellChain::Straight)?;
        let composed = steps || frame_composed || (assumed && tries_above > 0);
        if (ext_field && (assumed || routes || composed)) || (nested_write && !steps) {
            return None;
        }
        Some(Chain {
            assumed,
            routes,
            composed,
            nested_write,
            ..Chain::pinned(trigger_object)
        })
    }

    /// Whether frame `i` runs the OnValidate trigger of a field of a table extension of table `table`, not as an event.
    fn ext_field_on_validate_at(&self, table: usize, i: usize) -> bool {
        self.on_validate_at(i, |o| self.objects_extension_of(o, table))
    }

    /// The chains record/validate/XRecTableProcThroughCodeunit.al pins with a write trigger running on the record
    /// (`write_trigger_below`) in which the trigger calls a codeunit procedure (not SingleInstance, called directly) with the
    /// record as `var`, which calls a procedure of the table on it: through two procedures of the table that are no triggers
    /// from the table's OnInsert, OnModify or OnDelete (`RunWriteTrigger` :108, `CallPlain` :141; `OnInsert_Codeunit` :567,
    /// `OnModify_Codeunit` :597, `OnDelete_Codeunit` :627), straight from a table extension's OnBeforeModify (:197-213,
    /// `ExtOnBeforeModify_Codeunit` :712). The procedure reads the trigger's xRec values; the cells only read it, so a copy keeps
    /// main's answer for an assignment or a filter (the trigger reads its own xRec). The object whose trigger runs, and whether the
    /// test method carries attributes beyond `[Test]` (`attributed_test_code`).
    fn through_write_trigger(&self, object: usize, table: usize, rc: &Rec) -> Option<(usize, bool)> {
        let n = self.frames.len();
        let cu = self.frames[n - 1];
        if object != table || self.engine.object_facts[cu].single_instance || self.iface_frames.contains(&(n - 1)) {
            return None;
        }
        self.write_trigger_below(table, rc, n - 1, [2, 0])
    }

    /// The xRec a procedure of the table gets when the code of the table or of a table extension calls it on Rec (`Rec.Proc()`)
    /// while a write trigger of `write_trigger_below` runs, in the chains record/validate/XRecTableProcThroughCodeunit.al
    /// pins: from a procedure of the table the table's OnInsert, OnModify or OnDelete called unqualified (`RunWriteTrigger`
    /// :108-124; `OnInsert_RecProc` :577, `OnModify_RecProc` :607, `OnDelete_RecProc` :637, and the procedure validating a field
    /// whose trigger reads xRec, :587, :617, :647), and straight from a table extension's OnBeforeModify (:197-213;
    /// `ExtOnBeforeModify_RecProc` :722, :732): the trigger's xRec, which the caller's instance holds. `running_call_xrec` hands
    /// the procedure a copy of its values.
    fn write_trigger_own_call_xrec(&self, object: usize, table: usize, rc: &Rec, f: &Frame) -> Option<Rec> {
        let n = self.frames.len();
        if object != table || n == 0 || self.frames[n - 1] != f.object || self.call_stack[n - 1].routine != f.routine {
            return None;
        }
        let (trigger_object, attributed) = self.write_trigger_below(table, rc, n, [1, 0])?;
        let (o, r, x) = self.instance_rec_xrec(f)?;
        let shared = (o == trigger_object && Rc::ptr_eq(&r, rc)).then_some(x)?;
        Self::mark_attributed_test(attributed);
        Some(shared)
    }

    /// The write trigger record/validate/XRecTableProcThroughCodeunit.al measured running on `rc` (a record of table `table`)
    /// below frame `end`, with `procedures[0]` procedures of the table that are no triggers between it and `end` when it is the
    /// table's own trigger, `procedures[1]` when it is a table extension's: AL code of the test codeunit (`InsertWith` :527,
    /// `ModifyWith` :542, `DeleteWith` :554, called from the test procedure) called `Insert(true)` on a record never inserted,
    /// or `Modify(true)` or `Delete(true)` on the buffer `AfterGet`; its trigger is the table's OnInsert, OnModify or OnDelete,
    /// or a table extension's OnBeforeModify. The trigger and the code it called ran no record method on `rc` and left its fields
    /// as the trigger found them (`write_trigger_untouched`; the cells' `RunWriteTrigger` :104-119 and `XTC Mover.Handle`
    /// :294-297 touch nothing). The object whose trigger runs, and whether the test method carries attributes beyond `[Test]` (`attributed_test_code`).
    fn write_trigger_below(&self, table: usize, rc: &Rec, end: usize, procedures: [usize; 2]) -> Option<(usize, bool)> {
        use al_builtins::record_op::RecordOp;
        let r = rc.borrow();
        let after_get = self.buffer_after_get(&r);
        // (procedures between, the trigger's object is the table, its name, the write, the buffer)
        let measured = [
            (
                procedures[0],
                true,
                "OnInsert",
                RecordOp::Insert,
                self.never_read_record(&r),
            ),
            (procedures[0], true, "OnModify", RecordOp::Modify, after_get),
            (procedures[0], true, "OnDelete", RecordOp::Delete, after_get),
            (procedures[1], false, "OnBeforeModify", RecordOp::Modify, after_get),
        ];
        measured.into_iter().find_map(|(between, own, name, op, buffer)| {
            let t = end.checked_sub(between + 1)?;
            let (trigger_object, routine) = (self.frames[t], self.routine_at(t).1);
            let object_ok = if own {
                trigger_object == table
            } else {
                self.objects_extension_of(trigger_object, table)
            };
            let shape = object_ok
                && buffer
                && !self.call_stack[t].event
                && routine.is_trigger
                && routine.field.is_none()
                && routine.name.eq_ignore_ascii_case(name)
                && self.is_al_record_call(op, rc)
                && self.write_trigger_untouched(rc, &r.fields, t)
                && self.own_procedures_between(table, t, end)
                && self.xrec_test_codeunit_frames(0, self.frames.len() - t);
            shape.then(|| (trigger_object, self.attributed_test_code(0, self.frames.len() - t)))
        })
    }

    /// The facts every cell of the two chains of al-runner issue 8284 shares beyond its frames (review of PR 8304, 2026-11-20):
    /// - the codeunit in `cu` (the subscriber's or the one the trigger calls) is not SingleInstance;
    /// - what happened to the record since the Validate whose trigger runs in frame `trigger` started (`record_since`), and who
    ///   called the outermost Validate, whose trigger runs in frame `caller` (`validate_callers`), are a combination
    ///   `measured_cell` lists (records/xrec_route_cells.rs): the record untouched from a test codeunit's own procedures, as
    ///   every pinned cell (`ValidateModeAndObserve` and the like), or from the callers `callers_assumed` lists (assumed); the
    ///   other combinations through assumption `xrec-table-proc-routes` (record/validate/XRecTableProcRoutes.al, corpus PR
    ///   1583).
    ///
    /// Whether a fact is only assumed by `xrec-table-proc-callers-subscribers`, whether by `xrec-table-proc-routes`, and whether
    /// the record went through composed steps (`CodeunitValidate::Steps`, `xrec-sites-composed`).
    fn cell_facts(
        &self,
        rc: &Rec,
        cu: usize,
        (trigger, caller, tries_above): (usize, usize, usize),
        chain: CellChain,
    ) -> Option<(bool, bool, bool)> {
        let handle = Rc::as_ptr(rc) as usize;
        let run = self
            .validate_sites
            .iter()
            .find(|v| v.handle == handle && v.depth == trigger)?;
        if self.engine.object_facts[cu].single_instance || caller == 0 {
            return None;
        }
        let table = rc.borrow().table as usize;
        let subscriber = matches!(chain, CellChain::Subscriber(_));
        let callers = self.validate_callers(caller, subscriber, table, tries_above)?;
        let nest = self.outer_nest(run, caller);
        let steps = RecordSince::ValidatedByCodeunit(CodeunitValidate::Steps);
        // The pinned answer first; where no cell has the record's state for these callers, the composed steps.
        if let Some(since) = self.record_since(run, rc, trigger, caller, chain)
            && let Some((assumed, routes)) = measured_cell(chain, since, callers, nest)
        {
            return Some((assumed, routes, since == steps));
        }
        let (assumed, routes) = (self.validated_by_codeunit_steps(run, rc, trigger, caller, chain))
            .then(|| measured_cell(chain, steps, callers, nest))??;
        Some((assumed, routes, true))
    }

    /// Whether the frames below frame `caller` (the outermost Validate's trigger) are the callers record/validate/
    /// XRecTableProcCallers.al measured (corpus PR 1482, merged at 5ad2970e, not pinned yet; assumption `xrec-table-proc-callers-subscribers`): from the test
    /// procedure (`[Test]`, also naming handlers, `TwoSubscribers_MaintainLineFromReport_TestWithHandler`, also carrying
    /// `[Scope('OnPrem')]`, `scope_on_prem`) through procedures of
    /// its test codeunit and procedures of other codeunits (`Sub_FromCodeunitProcedure`, `Codeunit_FromCodeunitProcedure`),
    /// every codeunit not SingleInstance, called directly (not through an event or an interface). For the subscriber chain
    /// (`subscriber`) also a `[TryFunction]`, its result used or not (`Sub_FromTryFunction`, `Sub_FromTryFunctionAsStatement`;
    /// no other try scope runs: the try depth counts only those), a
    /// codeunit's OnRun as a statement (`Sub_FromCodeunitRun`, `Nested_FromCodeunitRun`) and a report's OnAfterGetRecord that
    /// runs one, as a statement or guarded (`Sub_FromReportThroughCodeunitRun`, `Sub_FromReportThroughGuardedCodeunitRun`,
    /// `Nested_MaintainLineFromReportThroughGuardedCodeunitRun`).
    /// `tries_above`: the TryFunction frames above `caller` that the caller's chain admitted as measured transfers
    /// (`measured_transfers_between`, `measured_chain`); the try depth counts them too.
    pub(super) fn callers_assumed(&self, caller: usize, subscriber: bool, tries_above: usize) -> bool {
        let base = self.test_frame_base();
        if caller <= base || caller > self.frames.len() || self.call_stack.len() != self.frames.len() {
            return false;
        }
        let objects = &self.engine.program.objects;
        let tries = self.try_frames(base..caller);
        Self::is_test_codeunit(&objects[self.frames[base]])
            && self.tx.try_depth == tries + tries_above
            && (base..caller).all(|i| self.caller_frame_measured(i, base, caller, subscriber))
    }

    /// Whether frame `i`, between the test procedure in frame `base` and the outermost Validate's trigger in frame `caller`, is
    /// one `callers_assumed` lists.
    fn caller_frame_measured(&self, i: usize, base: usize, caller: usize, subscriber: bool) -> bool {
        let objects = &self.engine.program.objects;
        let (o, cf) = (self.frames[i], self.call_stack[i]);
        let r = &objects[o].routines[cf.routine];
        let only = |names: &[&str]| r.attributes.iter().all(|a| Self::attribute_named(a, names));
        if cf.event || self.iface_frames.contains(&i) {
            return false;
        }
        if i == base {
            return Self::xrec_test_method(r);
        }
        if o == self.frames[base] {
            return !r.is_trigger && r.attributes.is_empty();
        }
        let trigger_at = |j: usize, kind: ObjKind, name: &str| {
            j < caller && {
                let (ob, t) = self.routine_at(j);
                ob.kind == kind && !self.call_stack[j].event && t.is_trigger && t.name.eq_ignore_ascii_case(name)
            }
        };
        match objects[o].kind {
            ObjKind::Codeunit
                if !Self::is_test_codeunit(&objects[o]) && !self.engine.object_facts[o].single_instance =>
            {
                if r.is_trigger {
                    let guarded = self.tx.guarded_runs.contains(&i);
                    subscriber
                        && r.name.eq_ignore_ascii_case("OnRun")
                        && (!guarded || trigger_at(i - 1, ObjKind::Report, "OnAfterGetRecord"))
                } else {
                    only(&[]) || (subscriber && only(&["TryFunction"]))
                }
            }
            ObjKind::Report => {
                subscriber
                    && trigger_at(i, ObjKind::Report, "OnAfterGetRecord")
                    && trigger_at(i + 1, ObjKind::Codeunit, "OnRun")
            }
            _ => false,
        }
    }

    /// `[Scope('OnPrem')]` on the test procedure (record/validate/XRecTableProcRoutes.al, corpus PR 1583, merged on 2026-11-26,
    /// not pinned yet: `Caller_ScopeOnPremTest_IntegrationEvent`, `Caller_ScopeOnPremTestWithHandler_Nested`).
    pub(crate) fn scope_on_prem(a: &al_ir::Attribute) -> bool {
        a.name.eq_ignore_ascii_case("Scope") && a.args == [al_ir::Const::Text("OnPrem".to_string())]
    }

    /// Whether `r` is the test method of the xRec cells (one of three definitions of "the test method": the bare `[Test]` of
    /// `only_test_codeunit_frames`, which the pinned cells and `validate_callers` use, and the one `[Test]` with one
    /// `ConfirmHandler` of `measured_test_method` in by_value_view/hand_on.rs, which that file's probes measure; this one is
    /// the widest, and its paths mark an attributed method, `attributed_test_code`): `[Test]` with `[HandlerFunctions]` and `[Scope('OnPrem')]` allowed, any
    /// other attribute not. A handler registration is no AL frame: the stack below the Validate is the test method's own, with
    /// or without handlers (the tests of issue 6924 carry `[HandlerFunctions]` and call Validate in the test method; the
    /// neighbor tests `*_HandlerTest_*`). One owner of "the test code" for every xRec check (`xrec_test_codeunit_frames`).
    pub(crate) fn xrec_test_method(r: &Routine) -> bool {
        let measured =
            |a: &al_ir::Attribute| Self::attribute_named(a, &["Test", "HandlerFunctions"]) || Self::scope_on_prem(a);
        Self::has_attribute(r, "Test") && r.attributes.iter().all(measured)
    }

    /// Whether attribute `a` is one of `names`, in any letter case.
    fn attribute_named(a: &al_ir::Attribute, names: &[&str]) -> bool {
        names.iter().any(|n| a.name.eq_ignore_ascii_case(n))
    }

    /// [`Session::only_test_codeunit_frames`] for the xRec checks: the test method is one `xrec_test_method` accepts.
    pub(crate) fn xrec_test_codeunit_frames(&self, by: usize, skip: usize) -> bool {
        self.only_test_codeunit_frames_with(by, skip, |_, r| Self::xrec_test_method(r))
    }

    /// Whether the test code below the last `skip` frames has a test method with attributes beyond the bare `[Test]` that
    /// `xrec_test_method` accepts (`[HandlerFunctions]`, `[Scope('OnPrem')]`): no pinned cell has them (they carry `[Test]`
    /// alone), the open probes of assumption `xrec-table-proc-callers-subscribers` do. A path that serves the test code of the
    /// pinned cells marks the pass with that assumption when this holds (`mark_attributed_test`); nothing is lost against main,
    /// which refused those shapes or ran them through the same assumption (review of PR 10433, 2026-12-07).
    pub(crate) fn attributed_test_code(&self, by: usize, skip: usize) -> bool {
        self.xrec_test_codeunit_frames(by, skip) && !self.only_test_codeunit_frames(by, skip)
    }

    /// Marks the pass with assumption `xrec-table-proc-callers-subscribers` when `attributed` (`attributed_test_code`).
    pub(crate) fn mark_attributed_test(attributed: bool) {
        if attributed {
            assumptions::assume(Assumption::XrecTableProcCallersSubscribers);
        }
    }

    /// The object and the routine frame `d` runs.
    pub(crate) fn routine_at(&self, d: usize) -> (&al_ir::Object, &Routine) {
        let ob = &self.engine.program.objects[self.frames[d]];
        (ob, &ob.routines[self.call_stack[d].routine])
    }

    /// Whether routine `r` carries the attribute `name`, with any arguments.
    pub(crate) fn has_attribute(r: &Routine, name: &str) -> bool {
        r.attributes.iter().any(|a| a.name.eq_ignore_ascii_case(name))
    }

    /// Whether object `o` is a codeunit with `Subtype = Test`.
    pub(crate) fn is_test_codeunit(o: &al_ir::Object) -> bool {
        o.kind == ObjKind::Codeunit
            && o.properties
                .iter()
                .any(|(k, v)| k.eq_ignore_ascii_case("Subtype") && v.trim().eq_ignore_ascii_case("Test"))
    }

    /// The subscriber of an event calls a procedure of the table or of one of its table extensions on a record the event hands it
    /// by `var` while a Validate runs on that record: the Validate's xRec. Composed of measured steps, the call stack not read:
    /// - the source, a call into a table procedure from other code on a record whose field OnValidate runs, shares that
    ///   trigger's xRec (record/validate/XRecTableProcThroughSubscriber.al:528-576, :722, :796, :886-922);
    /// - the transfer that brings the record to the subscriber: the raise of an `[IntegrationEvent(false, false)]` procedure of
    ///   the table (a platform event, such as a table event of a Modify, is a source of its own), handled by a subscriber of a
    ///   codeunit not bound manually that declares the publisher's parameters, or the leading ones (`declared_params`), with
    ///   their `var` marks, its first parameter `rc` by `var`. Pinned: the raise straight from the trigger with `pinned_event_params`. Composed, assumption
    ///   `xrec-sites-composed`: a raise from a procedure the trigger calls on the record (its own table's, or a codeunit's with
    ///   the record by `var`), or other parameters (corpus PR 1885 at 7983054f1, XRecSitesCustomerTests.al:123-377 (var Rec,
    ///   var IsHandled) and XRecSitesVendorTests.al (var Rec, var IsHandled, CurrFieldNo by value), the event raised in
    ///   procedure VATRegistrationValidation, which the OnValidate calls). A manually bound subscriber, composed, in the layout
    ///   `manual_binding_measured` reads, as the one subscriber that runs (`sole_running_subscriber`);
    /// - the Validate is the newest on the record's handle (`validate_sites`), its trigger the table's field OnValidate; either
    ///   the one `Record.Validate` AL code called on the record, or one `nested_by_own_code` nested
    ///   (record/validate/XRecTableProcThroughSubscriber.al:590-618, :663-718, :750, :813, :832, :1084, :1098, :1112, :1126) with
    ///   `nested_xrecs_untouched`.
    ///
    /// Whatever the buffer: the xRec is the record before the Validate, not the stored row, on every buffer the probes tried
    /// (here: after Insert, Get, FindFirst, FindLast, FindSet, Find('='), Next, FindLast then Init with a new key, on a fresh and
    /// on a temporary record, also never inserted; corpus:"XTC XRec Through Cu Tests", for the codeunit chain: Get
    /// of a committed row and of a row the open transaction modified).
    ///
    /// The chain, with the nested Validate's xRec in the second case.
    fn through_subscriber(&self, object: usize, table: usize, rc: &Rec, f: &Frame) -> Option<Chain> {
        let n = self.frames.len();
        if n < 2 || !self.table_or_its_extension(object, table) {
            return None;
        }
        let objects = &self.engine.program.objects;
        let (cu, sub_frame) = (self.frames[n - 1], self.call_stack[n - 1]);
        let (pub_o, pub_frame) = (self.frames[n - 2], self.call_stack[n - 2]);
        let subscriber = &objects[cu].routines[sub_frame.routine];
        let publisher = &objects[pub_o].routines[pub_frame.routine];
        let declared = self.declared_params(subscriber, publisher);
        let reads_first = subscriber.by_var.first() == Some(&true)
            && matches!(f.locals.first(), Some(Value::Record(p)) if Rc::ptr_eq(p, rc));
        let handle = Rc::as_ptr(rc) as usize;
        let trigger = self.validate_sites.iter().rev().find(|v| v.handle == handle)?.depth;
        let publisher_kind = pub_o == table || self.measured_codeunit(pub_o);
        let raised = publisher_kind && pub_frame.event && Self::integration_event_measured(publisher);
        let bound_statically = !self.engine.object_facts[cu].manual_subscriber;
        // A manually bound subscriber declares all parameters, as corpus PR 1891's do.
        let manual = !bound_statically
            && declared == Some(Declared::All)
            && object == table
            && self.manual_binding_measured((cu, pub_o), subscriber, table, rc, trigger)
            && Self::rec_params_of(publisher, table);
        if !(raised
            && (bound_statically || manual)
            && declared.is_some()
            && reads_first
            && trigger < n - 2
            && self.field_on_validate_at(table, trigger)
            && self.measured_transfers_between(table, trigger, n - 2))
        {
            return None;
        }
        // A manually bound reader: the one subscriber that runs (`sole_running_subscriber`).
        let (two_subscribers, other_leading) = match manual {
            true => (self.sole_running_subscriber(pub_o, publisher).then_some(false)?, false),
            false => self.subscribers_measured(pub_o, publisher)?,
        };
        let leading = other_leading || declared == Some(Declared::Leading);
        let tries_above = self.try_frames((trigger + 1)..(n - 2));
        // The pinned cells raise the event in the trigger itself, with `pinned_event_params`; anything else is composed.
        let composed = manual || n - 2 != trigger + 1 || pub_o != table || !Self::pinned_event_params(publisher, table);
        let chain = CellChain::Subscriber(match two_subscribers {
            false => Subscribers::One,
            true if self.routes_subscriber_set(handle, (pub_o, pub_frame.routine), (cu, sub_frame.routine)) => {
                Subscribers::TwoMeasured
            }
            true => Subscribers::Two,
        });
        if self.sole_validate_from_al_at(handle, trigger) {
            let (assumed, routes, _) = self.cell_facts(rc, cu, (trigger, trigger, tries_above), chain)?;
            return Some(Chain {
                assumed: assumed || two_subscribers,
                routes,
                composed,
                leading,
                ..Chain::pinned(table)
            });
        }
        let (outer, inner) = self.nested_by_own_code(table, handle, trigger)?;
        let (assumed, routes, _) = self.cell_facts(rc, cu, (trigger, outer.depth, tries_above), chain)?;
        // One xRec for both Validates (`nested_validate_xrec`): shared as a non-nested one is.
        let one_xrec = Rc::ptr_eq(&outer.xrec, &inner.xrec);
        (one_xrec || self.nested_xrecs_untouched(handle, &outer.xrec, &inner.xrec)).then(|| Chain {
            nested: Some(inner.xrec.clone()),
            read_only: !one_xrec,
            assumed: assumed || two_subscribers,
            routes,
            composed,
            leading,
            ..Chain::pinned(table)
        })
    }

    /// How subscriber `sub` declares the parameters of its event `publisher`: all of them with their `var` marks
    /// (`Declared::All`, the pinned cells), or at least one and fewer, each with the name and the `var` mark of the publisher's
    /// parameter in its place (`Declared::Leading`: corpus PR 2020, record/validate/XRecEventFromTableProcHandOn.al:682 one
    /// trailing parameter left out, :698 two). `None` for any other declaration, such as one that leaves out a parameter in the
    /// middle (parameters bind by name). `Declared::Leading` only where its cells are measured (`al_version::
    /// xrec_leading_params_measured`: BC 27 keeps main's refusal).
    fn declared_params(&self, sub: &Routine, publisher: &Routine) -> Option<Declared> {
        let same_var = |i: usize| sub.by_var.get(i) == publisher.by_var.get(i);
        let same_name = |i: usize| {
            (sub.locals.get(i).zip(publisher.locals.get(i))).is_some_and(|(s, p)| s.name.eq_ignore_ascii_case(&p.name))
        };
        if sub.params == publisher.params {
            return (0..publisher.params).all(same_var).then_some(Declared::All);
        }
        ((1..publisher.params).contains(&sub.params)
            && (0..sub.params).all(|i| same_var(i) && same_name(i))
            && al_version::xrec_leading_params_measured(self.engine.target.as_ref()))
        .then_some(Declared::Leading)
    }

    /// Whether subscriber `sub` declares every parameter of its event `publisher` with its `var` mark ([`Declared::All`]).
    pub(super) fn declares_all_params(&self, sub: &Routine, publisher: &Routine) -> bool {
        self.declared_params(sub, publisher) == Some(Declared::All)
    }

    /// Whether every frame between frame `trigger` and frame `publisher` is a transfer of the record that corpus PR 1885's probe
    /// of review round 1 measured keeping the trigger's xRec (assumption `xrec-sites-composed`), each read at its own frame:
    /// - a procedure of the table or of one of its extensions that is no trigger, called on the record (`plain_proc_xrec`
    ///   notes a call on another record), or the frame of an `[IntegrationEvent(false, false)]` publisher of the table;
    /// - in a codeunit that is no test codeunit, not reached through an interface: a procedure with the record by `var`, a
    ///   TryFunction with it by `var` (its result used or not), the `OnRun` of `Codeunit.Run(Rec)`, a subscriber, not bound
    ///   manually, of an event raised on the way, or the frame of an `[IntegrationEvent(false, false)]` publisher.
    ///
    /// A copy of the record by value has another handle, so the raise is no longer on the Validate's record (`validate_sites`):
    /// BC gives that copy a blank xRec, and main's answer runs. Every other frame (a page, a report, an XmlPort, another
    /// trigger, an interface call) keeps main's answer.
    fn measured_transfers_between(&self, table: usize, trigger: usize, publisher: usize) -> bool {
        ((trigger + 1)..publisher).all(|d| {
            let (o, frame) = (self.frames[d], self.call_stack[d]);
            let r = self.routine_at(d).1;
            let event_frame = frame.event && Self::integration_event_measured(r);
            if self.iface_frames.contains(&d) {
                false
            } else if self.table_or_its_extension(o, table) {
                let on_the_record = !self.plain_proc_xrec.iter().any(|(_, depth, _)| *depth == d + 1);
                event_frame || (!frame.event && !r.is_trigger && on_the_record)
            } else if self.measured_codeunit(o) {
                let static_subscriber = !self.call_stack[d - 1].event || !self.engine.object_facts[o].manual_subscriber;
                event_frame
                    || (!frame.event && static_subscriber && (!r.is_trigger || r.name.eq_ignore_ascii_case("OnRun")))
            } else {
                false
            }
        })
    }

    /// Whether manually bound subscriber `sub` of codeunit `cu` (SingleInstance or not) runs in the layout corpus PR 1891's probe
    /// measured keeping the Validate's xRec, as a static subscriber does (assumption `xrec-sites-composed`;
    /// events/xrec-manual-binding/XRecManualBindTrigValTests.al:56 one instance, :108 two, XRecManualBindTrigSITests.al
    /// SingleInstance; with `Modify(false)` XRecManualBindTrigValMTests.al:57): the table outside Microsoft's apps, in the app
    /// under test with the subscriber's and the publisher's codeunits; the record not temporary; the one Validate AL code called on it (no nested one); every
    /// binding of `cu` made by a `BindSubscription` of the running test codeunit, no subscriber running; and the subscriber's
    /// record touched by procedures of the table, field writes and `Modify(false)` only.
    fn manual_binding_measured(
        &self,
        (cu, pub_o): (usize, usize),
        sub: &Routine,
        table: usize,
        rc: &Rec,
        trigger: usize,
    ) -> bool {
        let objects = &self.engine.program.objects;
        let app = objects[table].app;
        let under_test = self
            .engine
            .program
            .apps
            .get(app as usize)
            .is_some_and(|a| !a.dependency);
        let bound_here = |b: &crate::dispatch::Binding| {
            b.instance.upgrade().is_none_or(|i| i.borrow().object as usize != cu)
                || (b.outside_subscriber
                    && b.bound_in.is_some_and(|at| {
                        self.call_stack.get(at.frame).is_some_and(|c| c.serial == at.serial)
                            && Self::is_test_codeunit(&objects[self.frames[at.frame]])
                    }))
        };
        let same_app = objects[cu].app == app && objects[pub_o].app == app;
        (under_test, same_app, self.of_microsoft_app(app), rc.borrow().temporary) == (true, true, false, false)
            && self.sole_validate_from_al_at(Rc::as_ptr(rc) as usize, trigger)
            && self.events.bindings.iter().all(bound_here)
            && Self::record_touched_as_measured(sub, table)
    }

    /// Whether routine `sub` touches its first parameter only as the subscribers of corpus PR 1891 do: calls of procedures of
    /// table `table` on it, writes of its fields and `Modify(false)` (XRecManualBindTrigObjects.al, codeunit 78163).
    fn record_touched_as_measured(sub: &Routine, table: usize) -> bool {
        use al_ir::{Arg, Const, Expr};
        let first = |p: &al_ir::Place| matches!(p, al_ir::Place::Local(0));
        let first_arg = |a: &Arg| matches!(a, Arg::Ref(p) | Arg::Value(Expr::Load(p)) if first(p));
        let mut measured = true;
        al_ir::types::for_each_expr_post(sub.body.stmts(), &mut |e| match e {
            Expr::Call {
                object, instance, args, ..
            } => {
                let on_first = matches!(instance.as_deref(), Some(Expr::Load(p)) if first(p));
                measured &= (on_first && *object == table) || !args.iter().any(first_arg);
            }
            Expr::Builtin { id, receiver, args, .. } if receiver.as_deref().is_some_and(first_arg) => {
                measured &= *id == al_builtins::builtin_id::ids::RECORD_MODIFY_1
                    && matches!(args.as_slice(), [Arg::Value(Expr::Const(Const::Boolean(false)))]);
            }
            Expr::Builtin { args, .. } | Expr::InterfaceCall { args, .. } | Expr::DotNet { args, .. } => {
                measured &= !args.iter().any(first_arg);
            }
            _ => {}
        });
        measured
    }

    /// Whether event `publisher` has one or two parameters, each a record of table `table` by `var` (`(var Rec)`, or
    /// `(var Rec, var xRec)`: XRecManualBindTrigValTests.al:169).
    fn rec_params_of(publisher: &Routine, table: usize) -> bool {
        (1..=2).contains(&publisher.params) && (0..publisher.params).all(|i| {
            publisher.by_var.get(i) == Some(&true)
                && matches!(publisher.locals.get(i).map(|s| &s.ty), Some(RtType::Record(t, _)) if *t as usize == table)
        })
    }

    /// How many of the frames `depths` run a TryFunction.
    fn try_frames(&self, depths: std::ops::Range<usize>) -> usize {
        depths
            .filter(|&d| Self::has_attribute(self.routine_at(d).1, "TryFunction"))
            .count()
    }

    /// Whether object `o` is a codeunit that is no test codeunit: the codeunits of the transfers
    /// `measured_transfers_between` reads (corpus PR 1885's probe ran its procedures, subscribers and publishers in a plain
    /// codeunit).
    fn measured_codeunit(&self, o: usize) -> bool {
        let ob = &self.engine.program.objects[o];
        ob.kind == ObjKind::Codeunit && !Self::is_test_codeunit(ob)
    }

    /// Whether the parameters of event `publisher` of table `table` are the ones the cells measured
    /// (record/validate/XRecTableProcThroughSubscriber.al:528-576, :722): one or two, all `var`, the
    /// second a record of another table.
    fn pinned_event_params(publisher: &Routine, table: usize) -> bool {
        let second_is_other_table = publisher.params < 2
            || matches!(publisher.locals.get(1).map(|s| &s.ty), Some(RtType::Record(t, _)) if *t as usize != table);
        (1..=2).contains(&publisher.params)
            && (0..publisher.params).all(|i| publisher.by_var.get(i) == Some(&true))
            && second_is_other_table
    }

    /// Whether one subscriber of event `publisher` of object `publisher_o` runs: the static ones and those of a manual codeunit
    /// with a live binding (`BindSubscription`) count, a manual codeunit with no binding receives no event. Corpus PR 1891's
    /// cells raise each event to one static and two manual subscribers of which only the reader touches the record
    /// (events/xrec-manual-binding/XRecManualBindTrigObjects.al, codeunit 78163); one running subscriber composes from them
    /// (assumption `xrec-sites-composed`).
    fn sole_running_subscriber(&self, publisher_o: usize, publisher: &Routine) -> bool {
        self.subscribers_of(publisher_o, publisher)
            .is_some_and(|subs| subs.iter().filter(|s| self.subscriber_runs(s)).count() == 1)
    }

    /// Whether subscriber `s` receives the event: a static one, or one of a manual codeunit with a live binding.
    fn subscriber_runs(&self, s: &crate::events::Subscriber) -> bool {
        !self.engine.object_facts[s.object].manual_subscriber || self.is_bound_object(s.object)
    }

    /// Whether the event `publisher` of object `publisher_o` has the subscribers the cells measured: one (each event of
    /// corpus:"XRS Tests", `Some(false)`), or two, each of a codeunit neither bound manually nor
    /// SingleInstance, all its parameters `var`, declaring all of the publisher's parameters (the reading one, checked by
    /// `through_subscriber`, and the other in `TwoSubscribers_*`) or only one, a record of the table (`Wide_*`); parameters
    /// bind by name, so a subscriber that declares only another parameter is not measured (review of PR 8304, 2026-11-22).
    /// record/validate/XRecTableProcCallers.al, corpus PR 1482, merged at 5ad2970e, not pinned yet: assumed, `Some(true)`.
    /// Second: whether one of two subscribers is measured only as one that declares the leading parameters
    /// (`Declared::Leading`: corpus PR 2020's cells raise OnBeforeCheckLead to two such subscribers).
    fn subscribers_measured(&self, publisher_o: usize, publisher: &Routine) -> Option<(bool, bool)> {
        let subscribers = self.subscribers_of(publisher_o, publisher)?;
        let routine = |s: &crate::events::Subscriber| &self.engine.program.objects[s.object].routines[s.routine];
        let pinned_params = |s: &crate::events::Subscriber| {
            routine(s).params == publisher.params || self.only_the_record(s, publisher_o)
        };
        let leading = |s: &crate::events::Subscriber| {
            !pinned_params(s) && self.declared_params(routine(s), publisher) == Some(Declared::Leading)
        };
        let measured = |s: &crate::events::Subscriber| {
            let r = routine(s);
            !s.manual
                && !self.engine.object_facts[s.object].manual_subscriber
                && !self.engine.object_facts[s.object].single_instance
                && (pinned_params(s) || leading(s))
                && (0..r.params).all(|i| r.by_var.get(i) == Some(&true))
        };
        // A codeunit bound manually with no binding receives no event, so it cannot change the result of the subscribers that
        // run; corpus PR 2020's cells :682 and :698 have two such subscribers of the event next to the two that run. Counted out
        // only where a running subscriber declares only the leading parameters (`declares_leading`, the record alone too:
        // :698), for one running subscriber as for two (one running subscriber, with no unbound one, is served the same way).
        let declares_leading =
            |s: &crate::events::Subscriber| self.declared_params(routine(s), publisher) == Some(Declared::Leading);
        let running: Vec<_> = subscribers.iter().filter(|s| self.subscriber_runs(s)).collect();
        let counted_out = running.len() != subscribers.len();
        match running.len() {
            _ if counted_out && !running.iter().any(|s| declares_leading(s)) => None,
            1 => Some((false, false)),
            2 if running.iter().all(|s| measured(s)) => Some((
                true,
                running
                    .iter()
                    .any(|s| if counted_out { declares_leading(s) } else { leading(s) }),
            )),
            _ => None,
        }
    }

    /// Whether subscriber `s` declares one parameter, a record of table `table`.
    pub(super) fn only_the_record(&self, s: &crate::events::Subscriber, table: usize) -> bool {
        Self::one_record_param_of(&self.engine.program.objects[s.object].routines[s.routine], table)
    }

    /// Whether routine `r` has one parameter, a record of table `table`.
    pub(super) fn one_record_param_of(r: &Routine, table: usize) -> bool {
        r.params == 1 && matches!(r.locals.first().map(|l| &l.ty), Some(RtType::Record(t, _)) if *t as usize == table)
    }

    /// The subscribers of the event `publisher` of object `publisher_o`, in the order of `subscribers_at`.
    pub(super) fn subscribers_of(
        &self,
        publisher_o: usize,
        publisher: &Routine,
    ) -> Option<&Vec<crate::events::Subscriber>> {
        self.engine
            .events
            .subscribers_at(publisher_o, &publisher.name.to_lowercase())
    }

    /// Whether `publisher` is marked exactly `[IntegrationEvent(false, false)]` (no sender, not global, not isolated): the
    /// publisher corpus:"XRS Tests" measured, and the one of probe Subscriber_Codeunit
    /// (`missing_object.rs`). Each caller decides what the form means for it.
    pub(crate) fn integration_event_measured(publisher: &Routine) -> bool {
        use al_ir::Const::Boolean;
        publisher
            .attributes
            .iter()
            .any(|a| a.name.eq_ignore_ascii_case("IntegrationEvent") && a.args == [Boolean(false), Boolean(false)])
    }

    /// Whether frame `i` (from the outside in) runs the field OnValidate trigger of table `table`, not as an event.
    pub(crate) fn field_on_validate_at(&self, table: usize, i: usize) -> bool {
        self.on_validate_at(i, |o| o == table)
    }

    /// Whether frame `i` runs a field OnValidate trigger, not as an event, of an object `object_is` accepts.
    fn on_validate_at(&self, i: usize, object_is: impl Fn(usize) -> bool) -> bool {
        let r = self.routine_at(i).1;
        object_is(self.frames[i])
            && !self.call_stack[i].event
            && r.is_trigger
            && r.field.is_some()
            && r.name.eq_ignore_ascii_case("OnValidate")
    }

    /// The outer and the inner Validate when the Validate of the record at `handle` whose trigger runs in frame
    /// `inner` was nested by the table's own code in one other Validate of the record, the shape
    /// record/validate/XRecTableProcThroughSubscriber.al:590-618, :663-718 measured: two Validates of the record run, both
    /// `Record.Validate` from AL code (corpus:"XRS Tests"/Subscriber_VarRec_NestedOneArgumentValidate with one argument); the outer one's trigger is a field OnValidate of the table, of
    /// another field; between the two triggers run at most [`NESTING_PROCEDURES_MEASURED`] procedures of the table that are no
    /// triggers, each called on the outer trigger's own record: unqualified (corpus:"XRS Tests"/Subscriber_VarRec_NestedValidateInTableProcedure), as `Rec.Proc()` (corpus:"XRS Tests"/Subscriber_VarRec_NestedThroughRecDotProcedure) or as
    /// `this.Proc()`, which the runner does not tell apart from the two (BC gives all three forms the trigger's xRec,
    /// corpus:table:"XTP Row"; `plain_proc_xrec` notes a call on another record).
    fn nested_by_own_code(&self, table: usize, handle: usize, inner: usize) -> Option<(&ValidateRun, &ValidateRun)> {
        let mut running = self.validate_sites.iter().filter(|v| v.handle == handle);
        let (Some(outer), Some(inner_run), None) = (running.next(), running.next(), running.next()) else {
            return None;
        };
        let from_al = Some(ValidateSite::AlRecordValidate);
        let (o, i) = (outer.depth, inner_run.depth);
        if outer.site != from_al || inner_run.site != from_al || i != inner || o >= i {
            return None;
        }
        if i - o - 1 > NESTING_PROCEDURES_MEASURED || !self.field_on_validate_at(table, o) {
            return None;
        }
        let field = |d: usize| self.routine_at(d).1.field;
        (field(o) != field(i) && self.own_procedures_between(table, o, i)).then_some((outer, inner_run))
    }

    /// Whether every frame between frame `o` and frame `i` runs a procedure of `table` that is no trigger, called directly (not
    /// through an event) on the record of the frame below (`plain_proc_xrec` notes a call on another record).
    pub(super) fn own_procedures_between(&self, table: usize, o: usize, i: usize) -> bool {
        ((o + 1)..i).all(|d| {
            self.frames[d] == table
                && !self.call_stack[d].event
                && !self.routine_at(d).1.is_trigger
                && !self.plain_proc_xrec.iter().any(|(_, depth, _)| *depth == d + 1)
        })
    }

    /// Whether the two xRecs of a nested Validate (`nested_by_own_code`) still hold what the outer Validate handed its trigger:
    /// the outer Validate's before-image, and the same filters (each xRec takes the record's filters when its Validate starts).
    /// Real BC keeps one xRec for both Validates: what the outer trigger assigns before it nests shows in the inner trigger and
    /// the procedures (:1042), what the inner trigger assigns shows in the outer one (:1056), and a filter the procedure sets
    /// shows in both triggers (:1078). This runner keeps two, so a difference refuses. An assignment of the value a field
    /// already holds changes nothing either reads.
    fn nested_xrecs_untouched(&self, handle: usize, outer: &Rec, inner: &Rec) -> bool {
        let Some((_, (before, _))) = self.validating.iter().find(|(h, _)| *h == handle) else {
            return false;
        };
        let (o, i) = (outer.borrow(), inner.borrow());
        Self::same_values(&o.fields, before)
            && Self::same_values(&i.fields, before)
            && XrecView::of(&o).same(&XrecView::of(&i))
    }

    /// The buffers record/validate/XRecTableProcThroughCodeunit.al tried the chain through a procedure of the table on: every
    /// one hands on the trigger's xRec (the file's facts, :26-28). The buffers of main's rules (`AfterInsert` :337-345,
    /// `Way3_PlainCodeunit_AfterInsert` :365; `AfterGet` :348-353, `Way3_PlainCodeunit_AfterGet` :378), a record that was never
    /// read (`Way3_FreshRecord` :430), a temporary record after its own Insert (`Way3_TemporaryRecord` :743), and the buffers
    /// read after the writes of a cell of `xrec_buffer_cells.rs` (:759, :774, :790, :810). Any other buffer refuses.
    fn measured_buffer(&self, r: &RecordState, handle: usize) -> bool {
        use al_builtins::value::ReadBy::NoRead;
        let temporary_own_insert =
            (r.temporary, Self::origin_facts(r)) == (true, Some((true, false, false, false, false, NoRead)));
        Self::buffer_of_own_insert(r)
            || self.buffer_after_get(r)
            || self.never_read_record(r)
            || temporary_own_insert
            || self.pinned_buffer_cell(r, handle)
    }

    /// The buffers the chain straight from the trigger (`straight_from_trigger`) was measured on: `AfterInsert`
    /// (record/validate/XRecTableProcThroughSubscriber.al:498-507; `Codeunit_BaseProc_AfterInsert` :764) and `AfterGet`
    /// (record/validate/XRecTableProcThroughCodeunit.al `CodeunitFromTriggerDirectly_AfterGet` :417). The other buffers of
    /// `measured_buffer` were measured on the chain through a procedure of the table only. From a table extension's field
    /// OnValidate (`ext_field`): `AfterGet` only (`ExtField_Codeunit_BaseProc` :669, `ValidateExtAndObserve` :657).
    fn straight_chain_buffer(&self, r: &RecordState, ext_field: bool) -> bool {
        if ext_field {
            self.buffer_after_get(r)
        } else {
            self.buffer_after_get(r) || Self::buffer_of_own_insert(r)
        }
    }

    /// Whether the buffer of `rc` was `AfterGet` when the Validate whose trigger runs in frame `trigger` started, and since then
    /// one write of a nested trigger changed the row, as corpus PR 1885 (at 4c2b1a54a, merged as 0bab460741, not pinned;
    /// assumption `xrec-after-nested-write`) measured it in record/validate/XRecValidateSteps.al `Inner_Modify` :416,
    /// `Inner_Rename` :442, `Inner_Delete` :455, `Inner_Modify_NoWrite` :468 (the table :24-93, the codeunit :218-225), each
    /// fact by equality:
    /// - at the start: not temporary, the origin `AFTER_GET`, every store write noted, the open transaction inserted the row of
    ///   the key and wrote nothing to it before the mark (`ValidateRun::at_start`); the table has one key field and the outer
    ///   field is not it;
    /// - the touches of the Validate are exactly a `Record.Validate` with a value of another field by the codeunit procedure in
    ///   the innermost frame, then, called by that field's OnValidate trigger of the table (not as an event), `Modify(true)`,
    ///   `Delete(true)` or `Rename` of the record;
    /// - the writes since the mark are exactly that one: a Modify by the record with RunTrigger, a Delete, or a Rename noted as
    ///   one write of the row (`TxWriteKind::Rename`: nothing else written during it), of the row of the start key
    ///   (`Inner_Rename` :442, `Inner_Rename_NoWrite` :494).
    ///
    /// `c` is the frame of the codeunit procedure: the frame below the one about to be entered at the table procedure, the
    /// frame below the nested trigger at its Rename (`Session::rename_in_nested_trigger`).
    pub(super) fn after_nested_write(&self, rc: &Rec, trigger: usize, c: usize) -> bool {
        use crate::state::TxWriteKind;
        use al_builtins::record_op::RecordOp;
        let handle = Rc::as_ptr(rc) as usize;
        let r = rc.borrow();
        let (Some(run), Some(t), Some(outer_field)) = (
            self.validate_sites
                .iter()
                .find(|v| v.handle == handle && v.depth == trigger),
            self.engine.tables.get(r.table as usize).and_then(|t| t.as_deref()),
            self.routine_at(trigger).1.field,
        ) else {
            return false;
        };
        let (mark, origin) = run.at_start;
        let (Some([write]), [validate, touch], [key_field]) =
            (self.tx.writes_since(mark), run.touches.as_slice(), t.keys[0].as_slice())
        else {
            return false;
        };
        let before = &self.tx.open.writes[..self.tx.open.writes.len() - 1];
        let key = t.primary_key(&run.entered);
        let codeunit = (self.frames[c], self.call_stack[c].routine, false);
        let Some(inner_field) = Self::al_validate_of(validate, c + 1, codeunit) else {
            return false;
        };
        let by_inner_trigger = touch.depth == c + 2
            && touch.caller.is_some_and(|(o, routine, event)| {
                let r = &self.engine.program.objects[o].routines[routine];
                (o, event, r.is_trigger, r.field) == (self.frames[trigger], false, true, Some(inner_field))
                    && r.name.eq_ignore_ascii_case("OnValidate")
            });
        let by_record = write.by.map(|b| (b.writer, b.run_trigger));
        let measured_write = match (touch.op, touch.run_trigger, write.kind) {
            (Some(RecordOp::Modify), true, TxWriteKind::Modify) => by_record == Some((handle, true)),
            (Some(RecordOp::Delete), true, TxWriteKind::Delete)
            | (Some(RecordOp::Rename), false, TxWriteKind::Rename) => by_record.is_none(),
            _ => false,
        };
        (r.temporary, origin) == (false, Some(AFTER_GET))
            && *key_field != outer_field
            && inner_field != outer_field
            && by_inner_trigger
            && measured_write
            && (write.table, &write.company) == (t.object, &r.company)
            && super::stale_rule::same_key(&write.pk, &key)
            && self.stale_writes_noted()
            && super::write_notes::inserted_unwritten(before, t.object, &r.company, &key)
    }

    /// The end of a successful `Rename` of `rc`, whose xRec was `xrec` (`Session::renamed`): when the Rename is the nested write
    /// of `after_nested_write`, called by the nested field OnValidate trigger in the top frame on the chain of
    /// `straight_from_trigger` (the outer field OnValidate of the table in the frame below the codeunit procedure; the outer
    /// and the nested Validate the only two of `rc`, both from AL), that trigger reads `xrec` as its own xRec for the rest of
    /// its run (corpus PR 1885, assumption `xrec-after-nested-write`: `Inner_Rename` :442 and `Inner_Rename_NoWrite` :494,
    /// `N2 x=L1/NO1/1/MID`). The nested
    /// Validate's end puts the outer trigger's xRec back (`Session::leave_record`; `P`, `S` and `T2` read `L1/OLDNO/1/MID`).
    /// Every other caller keeps main's xRec.
    pub(super) fn rename_in_nested_trigger(&mut self, rc: &Rec, xrec: &Rec) {
        let table = rc.borrow().table as usize;
        // Only a read of the xRec shows the answer: a table whose code never names xRec flags nothing (as `AtCall::xrec_named`).
        let Some(slot) = self.engine.program.objects[table]
            .xrec_slot
            .filter(|_| self.table_code_names_xrec(table))
        else {
            return;
        };
        if self
            .nested_rename_chain(rc, table)
            .is_some_and(|chain| chain.hit_assumptions())
            && let Some(inst) = rc.borrow().globals.instance(table as u32)
        {
            inst.borrow_mut().globals[slot] = Value::Record(xrec.clone());
        }
    }

    /// The chain of `straight_from_trigger` for the nested Rename: the one predicate the table procedure's xRec runs through,
    /// asked as at the call of that procedure (the stack and the Validates cut to the codeunit procedure's frame). The nested
    /// field OnValidate trigger of the table in the top frame was called by a procedure of a codeunit (a plain one or its `OnRun`,
    /// no event subscriber, not through an interface) in frame `n - 2`, which the table's outer field OnValidate in frame `n - 3`
    /// called; the outer and the nested Validate the only two of `rc`, both from AL. A table procedure or another object in
    /// that frame is not measured.
    fn nested_rename_chain(&mut self, rc: &Rec, table: usize) -> Option<Chain> {
        let n = self.frames.len();
        if n < 3
            || self.call_stack.len() != n
            || !self.two_validates_from_al_at(Rc::as_ptr(rc) as usize, (n - 3, n - 1))
        {
            return None;
        }
        let c = n - 2;
        let (cu, frame) = (self.frames[c], self.call_stack[c]);
        let callee = &self.engine.program.objects[cu].routines[frame.routine];
        let on_run = callee.is_trigger && callee.name.eq_ignore_ascii_case("OnRun");
        if !self.measured_codeunit(cu)
            || frame.event
            || self.iface_frames.contains(&c)
            || Self::has_attribute(callee, "EventSubscriber")
            || callee.is_trigger != on_run
        {
            return None;
        }
        let tries_above = usize::from(Self::has_attribute(callee, "TryFunction"));
        self.below_frame(c, |s| s.straight_from_trigger(table, table, rc, (on_run, tries_above)))
            .filter(|chain| chain.nested_write)
    }

    /// `ask` on the session as it stood when frame `c` ran its latest statement: the frames above it and the Validates they
    /// started cut off, put back after.
    fn below_frame<T>(&mut self, c: usize, ask: impl FnOnce(&Self) -> T) -> T {
        let frames = self.frames.split_off(c + 1);
        let calls = self.call_stack.split_off(c + 1);
        let (kept, above): (Vec<_>, Vec<_>) = std::mem::take(&mut self.validate_sites)
            .into_iter()
            .partition(|v| v.depth <= c);
        self.validate_sites = kept;
        let answer = ask(self);
        self.validate_sites.extend(above);
        self.call_stack.extend(calls);
        self.frames.extend(frames);
        answer
    }

    /// The buffer `AfterGet` (corpus:"XTC XRec Through Cu Tests"/AfterGet): not temporary, a Get of the row the
    /// open transaction inserted and wrote nothing to since (`write_notes::inserted_unwritten`).
    fn buffer_after_get(&self, r: &RecordState) -> bool {
        self.read_of_unwritten_insert(r, AFTER_GET)
    }

    /// The page's record of `Way3_TestPageSetValue` (corpus:"XTC XRec Through Cu Tests"/Way3_TestPageSetValue): not temporary,
    /// the row the open transaction inserted and wrote nothing to since, read by the page (`GoToKey`).
    fn buffer_of_test_page(&self, r: &RecordState) -> bool {
        use al_builtins::value::ReadBy::OtherRead;
        self.read_of_unwritten_insert(r, (true, true, false, false, false, OtherRead))
    }

    /// A buffer that is not temporary, whose origin has the facts `origin` (`origin_facts`), of the row the open transaction
    /// inserted and wrote nothing to since (`inserted_unwritten_in_tx`).
    fn read_of_unwritten_insert(&self, r: &RecordState, origin: OriginFacts) -> bool {
        !r.temporary && Self::origin_facts(r) == Some(origin) && self.inserted_unwritten_in_tx(r)
    }

    /// A record that read and wrote no row and holds no other record's fields (`Way3_FreshRecord` :430-440: Init, then field
    /// assignments; the record the OnInsert cells :567-587 insert, `InsertWith` :527): not temporary, no row origin, no position
    /// (`RecordState::position`), no row version, and no `:=`, TransferFields or other copy of another record's fields
    /// (`RecordState::fields_from_other`).
    fn never_read_record(&self, r: &RecordState) -> bool {
        (
            r.temporary,
            r.row_origin,
            r.position.is_none(),
            r.version_entry.0.is_none(),
            r.fields_from_other,
        ) == (false, None, true, true, false)
    }

    /// Whether the open transaction inserted the row of the buffer `r` and wrote nothing to it since: every store write since
    /// the last Commit or rollback is noted (`stale_writes_noted`: a DeleteAll the store did in one step counts as its own note,
    /// and the cells' `AfterInsert` starts with `Item.DeleteAll()`, :336-345), and `write_notes::inserted_unwritten` holds.
    fn inserted_unwritten_in_tx(&self, r: &RecordState) -> bool {
        self.row_writes(r, super::write_notes::inserted_unwritten)
    }

    /// `test` on the open transaction's writes, the table object, the company and the primary key of the buffer `r`, when every
    /// store write since the last Commit or rollback is noted (`stale_writes_noted`).
    pub(super) fn row_writes(
        &self,
        r: &RecordState,
        test: impl Fn(&[crate::state::TxWrite], u32, &Option<String>, &[Value]) -> bool,
    ) -> bool {
        let Some(t) = self.engine.tables.get(r.table as usize).and_then(|t| t.as_deref()) else {
            return false;
        };
        self.stale_writes_noted() && test(&self.tx.open.writes, t.object, &r.company, &t.primary_key(&r.fields))
    }

    /// The facts of a buffer's origin that tell the measured buffers apart: own write, read in the write transaction, lock rule,
    /// own Modify, Find of a committed version, and the read (`None`: no row version).
    pub(super) fn origin_facts(r: &RecordState) -> Option<OriginFacts> {
        r.row_origin.map(|o| {
            (
                o.own_write,
                o.read_in_write_tx,
                o.lock_only,
                o.own_modified,
                o.from_find,
                o.read_by,
            )
        })
    }

    /// The buffer `AfterInsert` (corpus:"XTC XRec Through Cu Tests"/AfterInsert, corpus:"XRS Tests"/AfterInsert):
    /// a record that is not temporary, whose buffer came from its own `Insert`, with no Modify, Rename or read after it.
    pub(super) fn buffer_of_own_insert(r: &RecordState) -> bool {
        use al_builtins::value::ReadBy::NoRead;
        !r.temporary && Self::origin_facts(r) == Some((true, false, false, false, false, NoRead))
    }
}

/// What a reader can tell apart on an xRec besides its field values: filters, filter group, marks, MarkedOnly, key and sort.
/// Under a nested Validate the two xRecs this runner keeps must agree on all of it at the call, and the shared one must keep
/// it to the end of the call (`interp.rs`, `ProcXrec::SharedReadOnly`).
pub(crate) struct XrecView {
    filters: Vec<al_builtins::filter::FieldFilter>,
    filter_group: i32,
    marks: usize,
    marked_only: bool,
    key: usize,
    adhoc: bool,
    ascending: bool,
    field_descending: u32,
}

impl XrecView {
    pub(crate) fn of(r: &RecordState) -> Self {
        XrecView {
            filters: r.filters.to_vec(),
            filter_group: r.filter_group,
            marks: r.marks.len(),
            marked_only: r.marked_only,
            key: r.key,
            adhoc: r.adhoc.is_some(),
            ascending: r.ascending,
            field_descending: r.field_descending,
        }
    }

    /// The view of a record no filter, mark, key or sort was set on: what the buffer `AfterInsert` has.
    pub(crate) fn untouched(&self) -> bool {
        self.filters.is_empty()
            && (
                self.filter_group,
                self.marks,
                self.marked_only,
                self.key,
                self.adhoc,
                self.ascending,
                self.field_descending,
            ) == (0, 0, false, 0, false, true, 0)
    }

    pub(crate) fn same(&self, o: &Self) -> bool {
        crate::records::same_filters(&self.filters, &o.filters) && self.same_beside_filters(o)
    }

    /// [`Self::same`] apart from the filters, which an xRec of `write_call_xrec.rs` takes from Rec.
    pub(crate) fn same_beside_filters(&self, o: &Self) -> bool {
        (
            self.filter_group,
            self.marks,
            self.marked_only,
            self.key,
            self.adhoc,
            self.ascending,
            self.field_descending,
        ) == (
            o.filter_group,
            o.marks,
            o.marked_only,
            o.key,
            o.adhoc,
            o.ascending,
            o.field_descending,
        )
    }
}
