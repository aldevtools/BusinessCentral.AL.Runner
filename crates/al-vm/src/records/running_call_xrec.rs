//! The xRec of a procedure of a table or of one of its table extensions called on a record outside every operation of it
//! (`Session::running_call_xrec`, by `table_proc_xrec` in `nested_validate.rs`; inside one `xrec.rs` `xrec_for_table_call`
//! answers): a plain call's blank xRec, or, while a call on the record runs with an xRec that is not blank, that blank xRec
//! marked `XREC_OF_RUNNING_CALL` so a read refuses. While a table extension's insert or delete trigger runs on the record,
//! the blank xRec carries that trigger's mark instead (`ext_trigger_xrec.rs`, not measured). Also the frame and attribute
//! helpers other xRec and caller rules read (`routine_at`, `has_attribute`, `is_test_codeunit`, `scope_on_prem`,
//! `integration_event_measured`).

use super::nested_validate::{ProcXrec, XREC_OF_RUNNING_CALL};
use crate::records::Rec;
use crate::{Frame, Session};
use al_builtins::value::Value;
use al_ir::{ObjKind, Routine};
use std::rc::Rc;

impl Session {
    /// A procedure of a table (or of one of its table extensions) called on `rc` by code that holds no xRec of it and outside every
    /// operation of `rc` (`xrec_for_table_call` answers inside one).
    /// - Called from the code of the record's table or of one of its table extensions (a trigger or procedure of any of them): a
    ///   plain call, as `table_proc_xrec` lists (record/PWTableGlobals.al:196-260; al-test-cli suite `xrec_proc_call_scope.rs`),
    ///   unless the caller shares a running call's xRec that holds other values than a blank record
    ///   (`shared_xrec_of_own_procedure`): the blank xRec marked `XREC_OF_RUNNING_CALL`.
    /// - Called from other code while triggers or procedures on the same record run further up: when one of their xRecs
    ///   (`running_xrecs`) holds other values than the blank record a plain call gets, the blank xRec marked
    ///   `XREC_OF_RUNNING_CALL`, so a read of it refuses.
    /// - Else, and when no call on the record runs: a plain call (record/PWTableGlobals.al:196-260 XRecPlainProc_*).
    pub(super) fn running_call_xrec(&mut self, rc: &Rec, f: &Frame) -> ProcXrec {
        let table = rc.borrow().table as usize;
        // A table extension's insert or delete trigger runs on the record: its xRec is not measured, nor is the procedure's.
        if self.ext_trigger_xrec_running(table, rc) {
            return ProcXrec::PlainUnpinned(super::XREC_OF_EXT_INSERT_DELETE_TRIGGER);
        }
        let blank = self.initial_fields(table);
        let not_blank = |x: &Rec| !Self::same_values(&x.borrow().fields, &blank);
        let running = if self.table_or_its_extension(f.object, table) {
            self.shared_xrec_of_own_procedure(rc, f).is_some_and(|x| not_blank(&x))
        } else {
            self.running_xrecs(table, rc).iter().any(|(_, x)| not_blank(x))
        };
        if running {
            ProcXrec::PlainUnpinned(XREC_OF_RUNNING_CALL)
        } else {
            ProcXrec::Plain
        }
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

    /// `[Scope('OnPrem')]` on the test procedure (record/validate/XRecTableProcRoutes.al, corpus PR 1583, merged on 2026-11-26,
    /// not pinned yet: `Caller_ScopeOnPremTest_IntegrationEvent`, `Caller_ScopeOnPremTestWithHandler_Nested`).
    pub(crate) fn scope_on_prem(a: &al_ir::Attribute) -> bool {
        a.name.eq_ignore_ascii_case("Scope") && a.args == [al_ir::Const::Text("OnPrem".to_string())]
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

    /// Whether `publisher` is marked exactly `[IntegrationEvent(false, false)]` (no sender, not global, not isolated): the
    /// publisher record/validate/XRecTableProcThroughSubscriber.al measured, and the one of probe Subscriber_Codeunit
    /// (`missing_object.rs`). Each caller decides what the form means for it.
    pub(crate) fn integration_event_measured(publisher: &Routine) -> bool {
        use al_ir::Const::Boolean;
        publisher
            .attributes
            .iter()
            .any(|a| a.name.eq_ignore_ascii_case("IntegrationEvent") && a.args == [Boolean(false), Boolean(false)])
    }

}
