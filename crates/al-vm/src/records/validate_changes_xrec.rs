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

use super::nested_validate::{Changes, FieldsFrom, TouchKind, ValidateRun, ValidateSite};
use super::validate_event_xrec::ValidateEvent;
use crate::events::Subscriber;
use crate::records::Rec;
use crate::{Frame, Session};
use al_builtins::assumptions::{self, Assumption};
use al_builtins::record_op::RecordOp;
use al_builtins::value::{RtType, Value};
use al_data::TableDef;
use al_ir::{ObjKind, Routine};
use std::rc::Rc;

/// The change sequences cells measure, each as the exact order of its touches (`orders`), and whether a nested Validate of the
/// run's own field is measured, as the only change.
struct MeasuredSequences {
    orders: &'static [&'static [TouchKind]],
    nested_same: bool,
}

impl MeasuredSequences {
    /// No touch, or a measured order; a nested Validate of the run's own field counts only as the only change (`nested-same`).
    fn measure(&self, changes: &Changes) -> bool {
        let seq = changes.sequence.as_slice();
        match seq {
            [] => true,
            [AL_VALIDATE] if changes.same_field_validate => self.nested_same,
            _ => !changes.same_field_validate && self.orders.contains(&seq),
        }
    }
}

const INIT: TouchKind = TouchKind::Op(RecordOp::Init);
const MODIFY: TouchKind = TouchKind::Op(RecordOp::Modify);
const GET: TouchKind = TouchKind::Op(RecordOp::Get);
const TRANSFER: TouchKind = TouchKind::Op(RecordOp::TransferFields);
const INSERT: TouchKind = TouchKind::Op(RecordOp::Insert);
const DELETE: TouchKind = TouchKind::Op(RecordOp::Delete);
const RENAME: TouchKind = TouchKind::Op(RecordOp::Rename);
const ASSIGNED: TouchKind = TouchKind::Fields(FieldsFrom::Assignment);

/// By code of the test app on table "XAV Line" (XRecTableProcAfterValidateChanges.al, `XAV Changer.Apply`, each in the
/// field's trigger, the subscriber and the helper), one order per cell; `V` is a `Record.Validate` with a value and the
/// `validate-chain` change is two of them (the trigger of Prio validates Qty, :82-90):
/// - one change: `Init`, `Modify` (`modify`, `modify-true`), `Get`, `TransferFields`, a record assignment (`copy`), `Rename`,
///   `Insert` (`Fresh_*_Insert`), `V` (`validate-other`, `nested-same`), `V V` (`validate-chain`); no touch for `none`,
///   `assign`, `other-modify`, `modifyall`;
/// - `Delete Insert` (`delete-insert`);
/// - the `Seq_*` cells of corpus PR 1855 commit 941c1af96: `V V V V` (`Seq_*_ValidateThree`), six `V` (`ValidateFour`),
///   `Init Modify V` (`InitModifyValidate`), `Get TransferFields V` (`GetTransferValidate`), `Init Modify Get V`
///   (`InitModifyGetValidate`), `Get TransferFields Modify V` (`GetTransferModifyValidate`), `V Init Modify V V`
///   (`ValidateInitModifyChain`), `V Modify Get` (`AssignValidateModifyGet`), and the `Seq_Fresh_*` cells `Init V`
///   (`InitAssignValidate`) and `Init V Insert` (`InitAssignValidateInsert`).
///
/// Every other order keeps main's refusal, also one of the same touches (`Init Modify`, `Modify Init V`, three `V`).
const XAV_SEQUENCES: MeasuredSequences = MeasuredSequences {
    orders: &[
        &[INIT],
        &[MODIFY],
        &[GET],
        &[TRANSFER],
        &[ASSIGNED],
        &[RENAME],
        &[INSERT],
        &[AL_VALIDATE],
        &[AL_VALIDATE, AL_VALIDATE],
        &[DELETE, INSERT],
        &[AL_VALIDATE, AL_VALIDATE, AL_VALIDATE, AL_VALIDATE],
        &[AL_VALIDATE; 6],
        &[INIT, MODIFY, AL_VALIDATE],
        &[GET, TRANSFER, AL_VALIDATE],
        &[INIT, MODIFY, GET, AL_VALIDATE],
        &[GET, TRANSFER, MODIFY, AL_VALIDATE],
        &[AL_VALIDATE, INIT, MODIFY, AL_VALIDATE, AL_VALIDATE],
        &[AL_VALIDATE, MODIFY, GET],
        &[INIT, AL_VALIDATE],
        &[INIT, AL_VALIDATE, INSERT],
    ],
    nested_same: true,
};

/// By code of the test app on Base Application's Sales Line after its "No." trigger ran (`XAV Sales Helper.Run`,
/// `SalesLineNo_*` and `SalesLineNo_HelperValidate*Three*` of commit 941c1af96), one order per cell: `Init`, `Modify`, `V`,
/// `V V V` (`validate-three`, `validate-quantity-three`, `validate-three-assign`), `V V V Modify` (`validate-three-modify`).
const SALES_LINE_SEQUENCES: MeasuredSequences = MeasuredSequences {
    orders: &[
        &[INIT],
        &[MODIFY],
        &[AL_VALIDATE],
        &[AL_VALIDATE, AL_VALIDATE, AL_VALIDATE],
        &[AL_VALIDATE, AL_VALIDATE, AL_VALIDATE, MODIFY],
    ],
    nested_same: false,
};

/// A `Record.Validate` with a value that AL code calls.
const AL_VALIDATE: TouchKind = TouchKind::Validate(Some(ValidateSite::AlRecordValidate), true);

/// Base Application's Sales Line table and its field "No." (the `SalesLineNo_*` cells).
const SALES_LINE_NO: (u32, u32) = (37, 6);

impl Session {
    /// The xRec of a procedure of table `object` (or of one of its table extensions) that frame `f` calls on `rc`, in the shape
    /// of XRecTableProcAfterValidateChanges.al and of the reporter's repro (issue 9498), every fact by equality:
    /// - the innermost validate event being raised is the OnAfterValidateEvent of `rc` (`ValidateEvent::after`), of a field of
    ///   the base table with its own OnValidate and no table extension validate trigger, with one subscriber for the field, or
    ///   Base Application's Sales Line "No." with Base Application's subscribers beside the one of the route;
    /// - its subscriber, an event subscriber of a codeunit neither bound manually nor SingleInstance, declares `var Rec`,
    ///   `var xRec` (records of the table) and CurrFieldNo, and calls one helper: a procedure of a codeunit neither bound
    ///   manually nor SingleInstance, no trigger and without attributes, called directly, whose two parameters are `var` records
    ///   of the table holding the subscriber's Rec and xRec (`XAV Helper.Run` :271, the reporter's `Helper`); `f` is the helper;
    /// - the Validate is a `Record.Validate` with a value from a test codeunit's own procedures; or, the event being that of a
    ///   `Record.Validate` with a value of the same field nested in it by other code than the table's (`nested-same`, :237), the
    ///   nested one, with no touch of its own;
    /// - the touches of the record since the outermost Validate started are a sequence of `measured_sequences`, and the
    ///   OnBeforeValidateEvent of each Validate returned with the fields the Validate started with;
    /// - no trigger or procedure of the record's table runs on it, but the outer field trigger under the nested Validate.
    pub(super) fn validate_changes_xrec(&self, object: usize, rc: &Rec, f: &Frame) -> Option<Rec> {
        let ev = self.validate_events.last()?;
        let handle = Rc::as_ptr(rc) as usize;
        let table = rc.borrow().table as usize;
        let n = self.frames.len();
        if ev.handle != handle
            || !ev.after
            || !ev.field_measured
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
            || (ev.sole_subscriber
                && run.site == from_al
                && run.with_value
                && run.field == outer.field
                && run.changes.sequence.is_empty()
                && !run.changes.by_base_application
                && !Rc::ptr_eq(&run.xrec, &outer.xrec));
        let running = self.running_xrecs(table, rc);
        let running_measured =
            running.is_empty() || (nested && running.iter().all(|(o, x)| *o == table && Rc::ptr_eq(x, &outer.xrec)));
        let measured = Rc::ptr_eq(&run.xrec, &ev.xrec)
            && self
                .measured_sequences(ev, outer)
                .is_some_and(|m| m.measure(&outer.changes))
            && nest_measured
            && outer.site == from_al
            && outer.with_value
            && self.only_test_codeunit_frames(0, n - outer.depth)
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

    /// The change sequences the cells measure for the event `ev` and the outermost Validate `outer`: [`XAV_SEQUENCES`] when the
    /// field's sole subscriber runs and no code of Base Application touched the record; [`SALES_LINE_SEQUENCES`] when the
    /// event is that of Base Application's Sales Line "No." (`ValidateEvent::sales_line_partner`), its one subscriber outside
    /// Base Application runs and code of Base Application touched the record (its own "No." trigger).
    fn measured_sequences(&self, ev: &ValidateEvent, outer: &ValidateRun) -> Option<&'static MeasuredSequences> {
        let running = (self.frames[ev.depth], self.call_stack[ev.depth].routine);
        match (
            ev.sole_subscriber,
            ev.sales_line_partner,
            outer.changes.by_base_application,
        ) {
            (true, _, false) => Some(&XAV_SEQUENCES),
            (false, Some(partner), true) if partner == running => Some(&SALES_LINE_SEQUENCES),
            _ => None,
        }
    }

    /// For the Validate of field `field` of table `t` raising `event`: the subscriber (object, routine) of the field outside
    /// Base Application when `t` is Base Application's Sales Line, `field` its "No." ([`SALES_LINE_NO`]), `event` the
    /// OnAfterValidateEvent, and every other subscriber of the field is of Base Application (publisher and app id), as in the
    /// `SalesLineNo_*` cells on BC 27.5, 28.5 and 29.0 (Base Application's own subscriber of the event runs there).
    pub(super) fn sales_line_no_partner(
        &self,
        t: &TableDef,
        field: &al_ir::Field,
        event: &str,
    ) -> Option<(usize, usize)> {
        let table = &self.engine.program.objects[t.object as usize];
        let measured = (table.id, field.id) == (Some(SALES_LINE_NO.0), SALES_LINE_NO.1)
            && event == "onaftervalidateevent"
            && self.object_of_base_application(t.object as usize);
        if !measured {
            return None;
        }
        let subs = self.engine.events.subscribers_at(t.object as usize, event)?;
        let (base, partners): (Vec<&Subscriber>, Vec<&Subscriber>) = subs
            .iter()
            .filter(|s| s.element.eq_ignore_ascii_case(&field.name))
            .partition(|s| self.object_of_base_application(s.object));
        match (partners.as_slice(), base.is_empty()) {
            ([p], false) => Some((p.object, p.routine)),
            _ => None,
        }
    }

    /// Whether object `o` is of Base Application: its app has Base Application's id, name and publisher Microsoft.
    fn object_of_base_application(&self, o: usize) -> bool {
        let program = &self.engine.program;
        program
            .objects
            .get(o)
            .and_then(|obj| program.apps.get(obj.app as usize))
            .is_some_and(|a| {
                a.id.eq_ignore_ascii_case(al_ir::BASE_APPLICATION_APP_ID)
                    && a.name == "Base Application"
                    && a.publisher == "Microsoft"
            })
    }

    /// Whether the innermost frame runs code of Base Application (`Changes::by_base_application`).
    pub(super) fn code_of_base_application_runs(&self) -> bool {
        self.frames.last().is_some_and(|&o| self.object_of_base_application(o))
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
