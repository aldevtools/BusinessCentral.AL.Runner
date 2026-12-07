//! The xRec of a procedure of a table or of one of its table extensions that a subscriber of the OnBeforeValidateEvent or
//! OnAfterValidateEvent of a Validate calls on its Rec (al-runner issue 8306): the xRec the Validate hands the event, shared
//! with the subscriber's xRec parameter. No trigger of the record runs at that moment, so `running_call_xrec` finds no call
//! whose xRec it could share. `validate_events` notes the event while its subscribers run (`validate_event`, by
//! `validate_hooks` in `records.rs`); `validate_event_xrec` takes it (by `table_proc_xrec` in `nested_validate.rs`).
//!
//! The xRec of a procedure of a table or of its table extensions that a subscriber of the
//! OnBeforeValidateEvent or OnAfterValidateEvent of a Validate calls on its Rec: the xRec the
//! Validate hands the event, shared in the facts the pinned cells share (the subscriber, the field,
//! the Validate's caller, the record untouched since the Validate started: `ValidateRun::touched`,
//! noted by `record_op`) (al-runner issue 8306, corpus:"XRS Tests");
//! any other procedure called on the record while the event is raised refuses a read of xRec. Entry
//! points: `validate_event` (by `validate_hooks` in `records.rs`, notes `Session::validate_events`),
//! `validate_event_xrec` (by `table_proc_xrec`), `raised_validate_event_xrec` (by
//! `running_call_xrec`).

use super::running_call_xrec::ValidateState;
use crate::records::{Rec, ValidateRun, ValidateSite};
use crate::{Frame, Session};
use al_builtins::assumptions::{self, Assumption};
use al_builtins::native::Signal;
use al_builtins::value::{RtType, Value};
use al_data::TableDef;
use al_ir::ObjKind;
use std::rc::Rc;

/// An OnBeforeValidateEvent or OnAfterValidateEvent being raised (`Session::validate_events`).
pub(crate) struct ValidateEvent {
    /// The record's handle.
    handle: usize,
    /// The xRec the Validate hands the event.
    xrec: Rec,
    /// The `call_stack` index of its subscribers' frames; the code that called the Validate runs right below.
    depth: usize,
    /// Which of the measured kinds the field is; `None` for any other field.
    field: Option<FieldKind>,
    /// The event is the OnAfterValidateEvent.
    after: bool,
    /// The event has one subscriber for the field, as the probe's OnAfterValidateEvent of Mode (assumption
    /// `xrec-table-proc-routes`; review of PR 9063, 2026-11-25: a second subscriber is a writer no cell measures).
    sole_subscriber: bool,
}

/// The kinds of field whose validate events a cell measured. Each has no OnBeforeValidate or OnAfterValidate of a table
/// extension (review of PR 9063, 2026-11-25: writers no cell measures).
#[derive(Clone, Copy, PartialEq, Eq)]
enum FieldKind {
    /// A field with its own OnValidate trigger in the base table, as the probe's Mode field
    /// (record/validate/XRecTableProcThroughSubscriber.al).
    BaseTriggered,
    /// A field the base table declares without an OnValidate trigger (assumption `xrec-validate-event-field-kinds`: corpus
    /// PR 1870, XRecRouteMatrixValidateEvent.al:840 FieldWithoutOnValidate).
    BaseUntriggered,
    /// A field a table extension of the table declares with its own OnValidate trigger (the same assumption: corpus PR 1870,
    /// XRecRouteMatrixValidateEvent.al:856 TableExtensionField; corpus PR 2020, XRecEventFromTableProcHandOn.al:666).
    ExtTriggered,
    /// A field a table extension of the table declares without an OnValidate trigger (assumption
    /// `xrec-validate-event-ext-field-no-trigger`: corpus PR 2020, XRecEventFromTableProcHandOn.al:568-:650).
    ExtUntriggered,
}

/// The callers of a Validate whose subscriber calls a table procedure that the cells measured (`Session::validate_caller`).
#[derive(Clone, Copy, PartialEq, Eq)]
enum ValidateCaller {
    /// `Record.Validate(Field)` or `Record.Validate(Field, Value)` from a test codeunit's own procedures.
    TestRecordValidate,
    /// `Record.Validate` in the OnAction of a page action.
    PageAction,
    /// `Record.Validate` in a subscriber of the OnAfterModifyEvent of the table.
    AfterModifySubscriber,
    /// `FieldRef.Validate` from a test codeunit's own procedures.
    FieldRef,
    /// The write of a TestPage control.
    TestPageControl,
}

/// The callers and buffers the cells of the field kinds of assumptions `xrec-validate-event-field-kinds` and
/// `xrec-validate-event-ext-field-no-trigger` hold (corpus PR 1870, record/validate/XRecRouteMatrixFieldKindsCallersStates.al:
/// the Validate from a test codeunit on the buffers of `State_*`; `Caller_*` for each other caller; corpus PR 2020,
/// XRecEventFromTableProcHandOn.al:568-:633 the Validate from a test codeunit after Insert, Get and fresh). Every other
/// caller or buffer keeps the refusal.
fn measured_caller_state(caller: ValidateCaller, state: ValidateState, with_value: bool, after: bool) -> bool {
    use {ValidateCaller::*, ValidateState::*};
    // The one-argument `Validate(Field)` after an assignment (`Caller_*_OneArgument`) and the OnBeforeValidateEvent (:650) are
    // measured after Insert only; every other cell is an OnAfterValidateEvent with the value handed.
    let after_insert = (caller, state) == (TestRecordValidate, OwnInsert);
    (matches!((with_value, after), (true, true))
        || (after_insert && matches!((with_value, after), (true, false) | (false, true))))
        && matches!(
            (caller, state),
            (
                TestRecordValidate,
                OwnInsert | OwnRename | Get | Fresh | Temporary | TemporaryRenamed | TemporaryModified | FindFirst
            ) | (FieldRef, OwnInsert)
                | (TestPageControl | PageAction, PageRead)
                | (AfterModifySubscriber, OwnModify)
        )
}

/// How the subscriber of a validate event declares its parameters and its codeunit, as a cell measured it.
#[derive(Clone, Copy, PartialEq, Eq)]
enum SubscriberForm {
    /// A codeunit that is not SingleInstance; `(var Rec)` or `(var Rec; var xRec; CurrFieldNo)`
    /// (record/validate/XRecTableProcThroughSubscriber.al:997, :633).
    Pinned,
    /// A SingleInstance codeunit; `(var Rec; var xRec)` (corpus PR 1870, XRecRouteMatrixValidateEvent.al:247, :259).
    SingleInstanceRecAndXRec,
}

/// The assumption a subscriber of form `form` runs through when it calls a table procedure directly from the event
/// (`after`: the OnAfterValidateEvent) of a field of kind `kind`: `Some(None)` for the pinned cells, `None` for a
/// combination no cell measures. The pinned form on the other kinds is the pinned step (the subscriber's declaration,
/// :997 and :633) after the kind's own step; every 2020 cell uses its three-parameter variant.
fn direct_call_shape(kind: FieldKind, form: SubscriberForm, after: bool) -> Option<Option<Assumption>> {
    use {FieldKind::*, SubscriberForm::*};
    match (kind, form, after) {
        (BaseTriggered, Pinned, _) => Some(None),
        // :840 and :856 of corpus PR 1870 (the SingleInstance subscribers), :666 of corpus PR 2020.
        (BaseUntriggered, SingleInstanceRecAndXRec, true) | (ExtTriggered, _, true) => {
            Some(Some(Assumption::XrecValidateEventFieldKinds))
        }
        // :568, :584, :602, :617, :633 (OnAfterValidateEvent) and :650 (OnBeforeValidateEvent) of corpus PR 2020.
        (ExtUntriggered, Pinned, _) => Some(Some(Assumption::XrecValidateEventExtFieldNoTrigger)),
        _ => None,
    }
}

impl Session {
    /// Whether a table extension declares an OnBeforeValidate or OnAfterValidate for `field`: writers no cell measures (review of
    /// PR 9063, 2026-11-25), the one place of that rule.
    fn has_ext_validate_trigger(field: &al_ir::Field) -> bool {
        !(field.ext_before_validate.is_empty() && field.ext_after_validate.is_empty())
    }

    /// The measured kind of `field` of table `t`, if it is one ([`FieldKind`]).
    fn field_kind(&self, t: &TableDef, field: &al_ir::Field) -> Option<FieldKind> {
        let own = t.object as usize;
        let trigger = field.on_validate.map(|(o, _)| o);
        if Self::has_ext_validate_trigger(field) {
            return None;
        }
        if trigger == Some(own) {
            return Some(FieldKind::BaseTriggered);
        }
        let declared = field.declared_in.map(|o| o as usize)?;
        match trigger {
            None if declared == own => Some(FieldKind::BaseUntriggered),
            None if self.objects_extension_of(declared, own) => Some(FieldKind::ExtUntriggered),
            Some(o) if o == declared && self.objects_extension_of(declared, own) => Some(FieldKind::ExtTriggered),
            _ => None,
        }
    }

    /// Raises the OnBeforeValidateEvent or OnAfterValidateEvent (`event`) of a Validate of `rec` that hands `xrec` as xRec,
    /// with the event noted in `validate_events` while its subscribers run.
    pub(super) fn validate_event(
        &mut self,
        t: &TableDef,
        event: &str,
        rec: &Rec,
        xrec: &Rec,
        field: &al_ir::Field,
    ) -> Result<(), Signal> {
        let before = event == "onbeforevalidateevent";
        let handle = Rc::as_ptr(rec) as usize;
        // The probe's validated fields have no table extension OnBeforeValidate or OnAfterValidate, writers no cell measures
        // (review of PR 9063, 2026-11-25).
        let no_ext_validate = !Self::has_ext_validate_trigger(field);
        if !self.listened(t, event, Some(&field.name))? {
            if before {
                self.note_kept_by_before_event(handle, no_ext_validate);
            }
            return self.table_event(t, event, rec, Some(xrec), false, Some(&field.name));
        }
        let kind = self.field_kind(t, field);
        let sole_subscriber = self
            .engine
            .events
            .subscribers_at(t.object as usize, event)
            .is_some_and(|subs| {
                subs.iter()
                    .filter(|s| s.element.eq_ignore_ascii_case(&field.name))
                    .count()
                    == 1
            });
        self.validate_events.push(ValidateEvent {
            handle,
            xrec: xrec.clone(),
            depth: self.call_stack.len(),
            field: kind,
            after: !before,
            sole_subscriber,
        });
        let r = self.table_event(t, event, rec, Some(xrec), false, Some(&field.name));
        self.validate_events.pop();
        if before && r.is_ok() {
            // The innermost Validate of the record: a nested one too (`cell_facts` in `running_call_xrec.rs` reads it).
            let kept = no_ext_validate
                && self
                    .validate_sites
                    .iter()
                    .rev()
                    .find(|v| v.handle == handle)
                    .is_some_and(|run| Self::same_values(&rec.borrow().fields, &run.entered));
            self.note_kept_by_before_event(handle, kept);
        }
        r
    }

    /// Notes on the innermost Validate of the record at `handle` whether its OnBeforeValidateEvent returned with the fields
    /// the Validate started with and the field has no table extension validate trigger (`ValidateRun::kept_by_before_event`).
    fn note_kept_by_before_event(&mut self, handle: usize, kept: bool) {
        if let Some(run) = self.validate_sites.iter_mut().rev().find(|v| v.handle == handle) {
            run.kept_by_before_event = kept;
        }
    }

    /// The xRec a procedure of table `object` (or of one of its table extensions) runs with when the subscriber in frame `f`
    /// of the validate event being raised calls it on `rc`: the Validate's xRec, shared, so an assignment to it shows in the
    /// subscriber's xRec parameter and in the trigger (corpus:"XRS Tests"/AfterValidateEventSubscriber_RecProcs_AfterInsert
    /// OnAfterValidateEvent after Insert, corpus:"XRS Tests"/AfterValidateEventSubscriber_RecProcs_AfterGet after Get, corpus:"XRS Tests"/AfterValidateEventSubscriber_RecProcs_FreshRecord on a fresh record, corpus:"XRS Tests"/AfterValidateEventSubscriber_RecProcs_TemporaryRecord on a temporary record, corpus:"XRS Tests"/AfterValidateEventSubscriber_RecProcs_ReadByFindFirst after
    /// FindFirst, corpus:"XRS Tests"/AfterValidateEventSubscriber_ExtProcAssignsXRec_SubscriberReadsAfter the assignment, corpus:"XRS Tests"/BeforeValidateEventSubscriber_RecProcs_AfterInsert OnBeforeValidateEvent, corpus:"XRS Tests"/BeforeValidateEvent_ProcedureAssignsXRecTriggerReads its assignment the trigger reads, corpus:"XRS Tests"/AfterValidateEventSubscriberWithoutXRec_RecProcs_AfterInsert, corpus:"XRS Tests"/BeforeValidateEvent_RecOnly a
    /// subscriber that does not declare xRec), pinned at corpus 8fcde9a6. Every fact by equality:
    /// - the innermost event being raised is a validate event of `rc`, and the subscriber's frame is the one the event put
    ///   right above the code that called the Validate (table events put no frame of their own between them); `f` is that
    ///   frame, or, through assumption `xrec-table-proc-routes`, one helper procedure of its codeunit right above it
    ///   (`through_helper`; the subscriber then declares xRec);
    /// - the subscriber runs an event subscriber of a codeunit that is neither bound manually nor SingleInstance; it declares
    ///   Rec by `var`, holding `rc`, alone or with xRec by `var` and CurrFieldNo, as the probe's subscribers do
    ///   (`SubscriberForm::Pinned`);
    /// - the validated field is one of the base table with its own OnValidate trigger (`FieldKind::BaseTriggered`);
    /// - or, through assumptions `xrec-validate-event-field-kinds` and `xrec-validate-event-ext-field-no-trigger`, the field
    ///   is of another measured kind and the subscriber calls the procedure itself on a record untouched since the Validate
    ///   started (`direct_call_shape` lists each kind with the events and subscriber forms its cells hold);
    /// - the Validate is the one Validate of the record that runs, called by the code the cells measured (`validate_caller`);
    ///   for the assumed field kinds the caller and the buffer are a row of `measured_caller_state`;
    /// - no record method ran on the record since the Validate started and its fields are as they were then
    ///   (`ValidateRun::touched`, `ValidateRun::entered`), and its buffer came from no TransferFields: the cells hold a record
    ///   after Insert (:633), Get (:935), FindFirst (:1025), its own Modify (:1294), fresh (:952) and temporary (:1011). Or,
    ///   through assumption `xrec-table-proc-routes`, in an OnAfterValidateEvent, the fields changed only after the
    ///   OnBeforeValidateEvent returned, by no record method (`changed_after_before_event`);
    /// - on the routes of that assumption (a changed record or the helper), also: the event has one subscriber for the field
    ///   (`ValidateEvent::sole_subscriber`) and the Validate is a `Record.Validate` from a test codeunit's own procedures, as
    ///   in every cell of record/validate/XRecTableProcRoutes.al (corpus PR 1583);
    /// - no trigger or procedure of the record's table or of its table extensions runs on the record (`running_xrecs`): the
    ///   Validate called from one of them was not measured.
    ///
    /// `None` for any other call; `running_call_xrec` then refuses a read of xRec while a validate event of `rc` is raised
    /// (`raised_validate_event_xrec`).
    pub(super) fn validate_event_xrec(&self, object: usize, rc: &Rec, f: &Frame) -> Option<Rec> {
        let ev = self.validate_events.last()?;
        let ValidateEvent {
            handle,
            xrec,
            depth,
            field,
            ..
        } = ev;
        let table = rc.borrow().table as usize;
        let n = self.frames.len();
        let frame = self.call_stack.last()?;
        let (sub_o, sub_frame) = (*self.frames.get(*depth)?, *self.call_stack.get(*depth)?);
        let objects = &self.engine.program.objects;
        let sub = &objects[sub_o].routines[sub_frame.routine];
        // Parameters bind by name: the second of three is xRec only when it is a record of the table (review of PR 8307,
        // 2026-11-22: `(var Rec; var CurrFieldNo: Integer; xRec)` is not measured).
        let xrec_second = sub.by_var.get(1) == Some(&true)
            && matches!(sub.locals.get(1).map(|l| &l.ty), Some(RtType::Record(t, _)) if *t as usize == table);
        let declares_xrec = sub.params == 3 && xrec_second;
        let form = match (self.engine.object_facts[sub_o].single_instance, sub.params) {
            (false, 1) => Some(SubscriberForm::Pinned),
            (false, 3) if xrec_second => Some(SubscriberForm::Pinned),
            (true, 2) if xrec_second => Some(SubscriberForm::SingleInstanceRecAndXRec),
            _ => None,
        };
        // The subscriber calls the procedure itself (`n == depth + 1`, frame `f` is the subscriber's), or, from an
        // OnAfterValidateEvent, through one helper procedure of its codeunit (`through_helper`, assumed).
        // `shape`: the assumption of the field's kind and the subscriber's form, `Some(None)` for the pinned ones.
        let (shape, helper) = match n.checked_sub(*depth) {
            Some(1) => (
                field
                    .zip(form)
                    .and_then(|(kind, form)| direct_call_shape(kind, form, ev.after))
                    .filter(|_| matches!(f.locals.first(), Some(Value::Record(p)) if Rc::ptr_eq(p, rc))),
                false,
            ),
            Some(2) => {
                let pinned = *field == Some(FieldKind::BaseTriggered) && form == Some(SubscriberForm::Pinned);
                let through = pinned && ev.after && declares_xrec && self.through_helper(sub_o, rc, xrec, table, f);
                (through.then_some(None), true)
            }
            _ => return None,
        };
        let assumed = shape.flatten();
        let run = self.sole_validate_run(*handle)?;
        let untouched = self.untouched_since(run, rc);
        let caller = self.validate_caller(*handle, *depth, table);
        // The assumed kinds hold exactly the cells' callers on the cells' buffers (`measured_caller_state`).
        let cell = assumed.is_none()
            || caller
                .zip(self.measured_validate_state(&rc.borrow()))
                .is_some_and(|(c, s)| measured_caller_state(c, s, run.with_value, ev.after));
        let measured = *handle == Rc::as_ptr(rc) as usize
            && self.frames[n - 1] == f.object
            && frame.routine == f.routine
            && !sub_frame.event
            && objects[sub_o].kind == ObjKind::Codeunit
            && !self.engine.object_facts[sub_o].manual_subscriber
            && shape.is_some()
            && sub
                .attributes
                .iter()
                .any(|a| a.name.eq_ignore_ascii_case("EventSubscriber"))
            && sub.by_var.first() == Some(&true)
            && self.table_or_its_extension(object, table)
            && (untouched || (ev.after && self.changed_after_before_event(run, rc)))
            && caller.is_some()
            && cell
            && self.running_xrecs(table, rc).is_empty();
        // Every cell of assumption `xrec-table-proc-routes` validates by `Record.Validate` from its test codeunit's own
        // procedures, with one subscriber of the event (review of PR 9063, 2026-11-25).
        let routes = helper || !untouched;
        let routes_measured = ev.sole_subscriber
            && run.site == Some(ValidateSite::AlRecordValidate)
            && self.xrec_test_codeunit_frames(0, n - run.depth);
        // The cells of the assumed field kinds hold a record untouched since the Validate started.
        let measured = measured && (untouched && !helper || assumed.is_none() && routes_measured);
        if measured && routes {
            assumptions::assume(Assumption::XrecTableProcRoutes);
        }
        if let Some(a) = assumed.filter(|_| measured) {
            assumptions::assume(a);
        }
        // The pinned cells have the bare `[Test]` method (`attributed_test_code`).
        if measured {
            Self::mark_attributed_test(self.attributed_test_code(0, n - depth));
        }
        measured.then(|| xrec.clone())
    }

    /// Whether frame `f`, right above the subscriber's frame, runs one procedure of the subscriber's codeunit `sub_o` that is
    /// no trigger and has no attributes, called directly (not as an event, not through an interface), whose parameters are the
    /// record `rc` by `var`, then optionally the event's xRec `xrec` by `var` (a record of table `table`) and a Boolean by
    /// value: the reporter's `Helper(var Line; var xLine)` (al-runner issue 8974), the probe's `Helper(var Line; var xLine;
    /// Ext: Boolean)` and `HelperRecOnly(var Line)` (record/validate/XRecTableProcRoutes.al, corpus PR 1583, assumption
    /// `xrec-table-proc-routes`).
    fn through_helper(&self, sub_o: usize, rc: &Rec, xrec: &Rec, table: usize, f: &Frame) -> bool {
        let n = self.frames.len();
        let cf = self.call_stack[n - 1];
        // A frame of another codeunit is no helper of the subscriber's; its routine index is not one of `sub_o`'s routines
        // (al-runner issue 9609: indexing first panicked).
        let of_subscriber_codeunit = self.frames[n - 1] == sub_o && f.object == sub_o;
        if !of_subscriber_codeunit {
            return false;
        }
        let (_, r) = self.routine_at(n - 1);
        let is_rec = |i: usize, of: &Rec| matches!(f.locals.get(i), Some(Value::Record(p)) if Rc::ptr_eq(p, of));
        let xrec_param = || {
            r.by_var.get(1) == Some(&true)
                && matches!(r.locals.get(1).map(|l| &l.ty), Some(RtType::Record(t, _)) if *t as usize == table)
                && is_rec(1, xrec)
        };
        let params_measured = match r.params {
            1 => true,
            2 => xrec_param(),
            3 => {
                xrec_param()
                    && r.by_var.get(2) == Some(&false)
                    && matches!(r.locals.get(2).map(|l| &l.ty), Some(RtType::Boolean))
            }
            _ => false,
        };
        cf.routine == f.routine
            && !cf.event
            && !self.iface_frames.contains(&(n - 1))
            && !r.is_trigger
            && r.attributes.is_empty()
            && params_measured
            && r.by_var.first() == Some(&true)
            && is_rec(0, rc)
    }

    /// Whether the record `rc` may hold other fields than the Validate `run` started with, changed only after its
    /// OnBeforeValidateEvent returned: that event returned with the fields the Validate started with, no record method ran on
    /// the record (CalcSums among them), CalcFields loaded no Blob field of it and no builtin wrote into a field of it (through
    /// its receiver or a by-reference operand: `ValidateRun::touched`) since the Validate started, and its buffer came from no
    /// TransferFields. The probe changed it by an assignment in the field's OnValidate trigger, in a table procedure and in a
    /// codeunit that trigger calls, and in the subscriber before the call (assumption `xrec-table-proc-routes`:
    /// record/validate/XRecTableProcRoutes.al, corpus PR 1583; al-runner issue 8974). Writers no cell measures refuse (review of PR 9063, 2026-11-25): a table extension
    /// OnBeforeValidate or OnAfterValidate of the field (`kept_by_before_event` is then false), another record's fields put into
    /// the record (`ValidateRun::whole_write`: an assignment, RecordRef.SetTable, Page.GetRecord, Page.SetSelectionFilter,
    /// TransferFields), and a change of a field that is no Normal field (CalcFields of a FlowField). Also read by `cell_facts`
    /// in `running_call_xrec.rs`.
    pub(super) fn changed_after_before_event(&self, run: &ValidateRun, rc: &Rec) -> bool {
        !run.touched() && self.changed_by_measured_writers(run, rc)
    }

    /// [`Session::changed_after_before_event`] but for the record methods that ran (`ValidateRun::touches`), which the caller
    /// checks: no other record's fields put into the record, the OnBeforeValidateEvent returned with the fields the Validate
    /// started with, the field has no table extension validate trigger, every changed field is a Normal field, and the buffer
    /// holds no lock-only read. Also read by `record_since` in `xrec_route_cells.rs`.
    pub(super) fn changed_by_measured_writers(&self, run: &ValidateRun, rc: &Rec) -> bool {
        !run.whole_write && self.fields_changed_by_assignment(run, rc)
    }

    /// [`Session::changed_by_measured_writers`] but for the writes of other records' fields (`ValidateRun::whole_write`), which
    /// the caller checks: `record_since` in `xrec_route_cells.rs` checks them on the Validate's own level only.
    pub(super) fn fields_changed_by_assignment(&self, run: &ValidateRun, rc: &Rec) -> bool {
        let r = rc.borrow();
        let facts = &self.engine.field_facts[r.table as usize];
        let normal_changes = r
            .fields
            .iter()
            .zip(run.entered.iter())
            .enumerate()
            .all(|(i, (now, then))| {
                Self::same_values(std::slice::from_ref(now), std::slice::from_ref(then))
                    || facts.get(i).is_some_and(|f| f.class == al_ir::FieldClass::Normal)
            });
        run.kept_by_before_event
            && r.fields.len() == run.entered.len()
            && normal_changes
            && r.row_origin.is_none_or(|o| !o.lock_only)
    }

    /// Whether the record `rc` is as the Validate `run` found it: no record method ran on it since, its fields are those it had
    /// when the Validate's triggers started, and its buffer came from no TransferFields. Also read by `cell_facts` in
    /// `running_call_xrec.rs`.
    pub(super) fn untouched_since(&self, run: &ValidateRun, rc: &Rec) -> bool {
        let r = rc.borrow();
        !run.touched() && Self::same_values(&r.fields, &run.entered) && r.row_origin.is_none_or(|o| !o.lock_only)
    }

    /// Whether the one Validate of the record at `handle` that runs now came from a caller the cells measured; the code that
    /// called it runs in the frames below `depth`:
    /// - `Record.Validate` from a test codeunit's own procedures (:633 and the other cells, :1238 with one argument), from a
    ///   page action's OnAction (:1192), or from a subscriber of the record's table's OnAfterModifyEvent (:1294);
    /// - `FieldRef.Validate` (:1257) and the write of a TestPage control (:1215 SetValue; not on the line a trapped static
    ///   card's `New()` started) from a test codeunit's own procedures.
    fn validate_caller(&self, handle: usize, depth: usize, table: usize) -> Option<ValidateCaller> {
        let test_code = || depth > 0 && self.xrec_test_codeunit_frames(0, self.frames.len() - depth);
        match self.sole_validate_site(handle) {
            Some(ValidateSite::AlRecordValidate) if test_code() => Some(ValidateCaller::TestRecordValidate),
            Some(ValidateSite::AlRecordValidate) if self.page_action_at(depth - 1) => Some(ValidateCaller::PageAction),
            Some(ValidateSite::AlRecordValidate) if self.after_modify_subscriber_at(depth - 1, table) => {
                Some(ValidateCaller::AfterModifySubscriber)
            }
            Some(ValidateSite::FieldRef) if test_code() => Some(ValidateCaller::FieldRef),
            Some(ValidateSite::TestPageControl {
                new_line_of_trapped_static_card: false,
                ..
            }) if test_code() => Some(ValidateCaller::TestPageControl),
            _ => None,
        }
    }

    /// Whether frame `i` runs the OnAction trigger of a page action.
    fn page_action_at(&self, i: usize) -> bool {
        let (o, cf) = (self.frames[i], self.call_stack[i]);
        let object = &self.engine.program.objects[o];
        let r = &object.routines[cf.routine];
        object.kind == ObjKind::Page
            && !cf.event
            && r.is_trigger
            && r.name.eq_ignore_ascii_case("OnAction")
            && r.container.as_ref().is_some_and(|(sec, _)| sec == "action")
    }

    /// Whether frame `i` runs a subscriber of the OnAfterModifyEvent of table `table`, and of nothing else, in a codeunit that is
    /// neither bound manually nor SingleInstance.
    fn after_modify_subscriber_at(&self, i: usize, table: usize) -> bool {
        let (o, cf) = (self.frames[i], self.call_stack[i]);
        let facts = &self.engine.object_facts[o];
        self.engine.program.objects[o].kind == ObjKind::Codeunit
            && !cf.event
            && !facts.manual_subscriber
            && !facts.single_instance
            && self.engine.events.subscriptions_of(o, cf.routine) == [(table, "onaftermodifyevent")]
    }

    /// The xRec the innermost validate event of `rc` being raised hands its subscribers, if one is. Every procedure called on
    /// `rc` while it is raised outside `validate_event_xrec`'s shape (through other code, from a subscriber bound manually or
    /// declaring xRec by value, a Validate called from the record's own code, at another call site) is not measured; the
    /// probe's neighbors read this xRec (corpus:"XRS Tests"/AfterValidateEvent_DescendantThroughCodeunit through a table extension
    /// procedure and a codeunit), never the blank one of a plain call.
    pub(super) fn raised_validate_event_xrec(&self, rc: &Rec) -> Option<Rec> {
        let handle = Rc::as_ptr(rc) as usize;
        self.validate_events
            .iter()
            .rev()
            .find(|e| e.handle == handle)
            .map(|e| e.xrec.clone())
    }
}
