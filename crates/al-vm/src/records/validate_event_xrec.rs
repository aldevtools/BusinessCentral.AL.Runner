//! The xRec of a procedure of a table or of one of its table extensions that a subscriber of the OnBeforeValidateEvent or
//! OnAfterValidateEvent of a Validate calls on its Rec (al-runner issue 8306): the xRec the Validate hands the event, shared
//! with the subscriber's xRec parameter. No trigger of the record runs at that moment, so `running_call_xrec` finds no call
//! whose xRec it could share. `validate_events` notes the event while its subscribers run (`validate_event`, by
//! `validate_hooks` in `records.rs`); `validate_event_xrec` takes it (by `table_proc_xrec` in `nested_validate.rs`).
//! Which fields and subscribers it serves: the base field with its own OnValidate trigger, as pinned, and every other field
//! of a measured class (`field_class_measured`), any subscriber form, on the record untouched (assumption
//! `xrec-validate-event-field-kinds`). The view the event's xRec has (`validate_xrec_view`): shared with Rec on a stored
//! record (assumption `xrec-validate-event-stored-view`), the default one on a temporary record (assumption
//! `xrec-validate-event-temporary-view`).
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

use crate::records::by_value_view::primary_view;
use crate::records::running_call_xrec::WRITE_TRIGGERS;
use crate::records::nested_validate::ValidateStart;
use crate::records::{BeforeImage, Rec, ValidateRun, ValidateSite, same_filters};
use crate::{Frame, Session};
use al_builtins::assumptions::{self, Assumption};
use al_builtins::library_kind::LibraryKind;
use al_builtins::native::Signal;
use al_builtins::value::{RecordState, RtType, Value};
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
    /// The field is one of the base table with its own OnValidate trigger (no table extension validate trigger), as the pinned cells' Mode
    /// field. It decides only whether the pass is flagged and whether the routes of `xrec-table-proc-routes` apply.
    pinned_kind: bool,
    /// The field is of a class and value type the cells measure (`Session::field_class_measured`), or the pinned field.
    class_measured: bool,
    /// The event is the OnAfterValidateEvent.
    after: bool,
    /// The event has one subscriber for the field, as the probe's OnAfterValidateEvent of Mode (assumption
    /// `xrec-table-proc-routes`; review of PR 9063, 2026-11-25: a second subscriber is a writer no cell measures).
    sole_subscriber: bool,
}

impl ValidateEvent {
    /// The event is raised on `rec`, or on the xRec it hands.
    pub(crate) fn raised_on(&self, rec: &Rec) -> bool {
        self.handle == Rc::as_ptr(rec) as usize || Rc::ptr_eq(&self.xrec, rec)
    }

    /// The field is of a class and type the cells measure.
    pub(crate) fn class_measured(&self) -> bool {
        self.class_measured
    }

    /// The event's subscribers are about to run at call stack depth `n` (the event itself, not code a subscriber called).
    pub(crate) fn depth_is(&self, n: usize) -> bool {
        self.depth == n
    }
}

impl Session {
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
        let no_ext_validate = field.ext_before_validate.is_empty() && field.ext_after_validate.is_empty();
        if !self.listened(t, event, Some(&field.name))? {
            if before {
                self.note_kept_by_before_event(handle, true, no_ext_validate);
            }
            return self.table_event(t, event, rec, Some(xrec), false, Some(&field.name));
        }
        let pinned_kind = field.on_validate.is_some_and(|(o, _)| o == t.object as usize) && no_ext_validate;
        let class_measured = pinned_kind || Self::field_class_measured(field);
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
            pinned_kind,
            class_measured,
            after: !before,
            sole_subscriber,
        });
        let r = self.table_event(t, event, rec, Some(xrec), false, Some(&field.name));
        self.validate_events.pop();
        if before && r.is_ok() {
            // The innermost Validate of the record: a nested one too (`cell_facts` in `running_call_xrec.rs` reads it).
            let returned_entered = self
                .innermost_validate_run(handle)
                .is_some_and(|run| Self::same_as_entered(&rec.borrow().fields, &run.entered));
            self.note_kept_by_before_event(handle, returned_entered, no_ext_validate);
        }
        r
    }

    /// Whether a Validate of `field` hands its xRec to a table procedure through [`Session::validate_event_xrec`] without a
    /// trigger of the field being the pin: the field is stored or a FlowFilter (a FlowField is not: an Integer one raises after
    /// its events, a Decimal one raises inside BC), of a value type the cells measured (record/validate/XRecViewOfValidateEvent.al of
    /// corpus branch p1218-xrec-view: Code, Text, Decimal, Date, Boolean, Option, Enum, Guid, Blob, Media; the Code fields of
    /// corpus PR 1870 K and V; also BigInteger, Time and DateFormula, cells H2T_* of corpus PR 2401's
    /// sibling probe `XRecSharedXRec.al`).
    fn field_class_measured(field: &al_ir::Field) -> bool {
        // An Integer FlowField runs the events and raises FlowFieldValidation after them (`Cnt_*`, `CntOne_*`, `CntT_*`).
        (!field.stored && !field.flow_filter && field.id < 2_000_000_000 && field.ty == RtType::Integer)
            || (field.stored || field.flow_filter)
                && match &field.ty {
                    RtType::Code(_)
                    | RtType::Text(_)
                    | RtType::Decimal
                    | RtType::Date
                    | RtType::DateTime
                    | RtType::Duration
                    | RtType::BigInteger
                    | RtType::Time
                    | RtType::DateFormula
                    | RtType::Integer
                    | RtType::Boolean
                    | RtType::Option(_)
                    | RtType::Enum(_)
                    | RtType::Guid => true,
                    RtType::Library(k) => matches!(k, LibraryKind::Blob | LibraryKind::Media),
                    _ => false,
                }
    }

    /// The xRec a Validate of `field` of `rec` (called at `entry`: the record's handle and the site, handing a value when `with_value`) hands
    /// its events and trigger, with what `while_validating` notes about it: the xRec of a nesting Validate or of a running call
    /// when there is one, else one of its own from the before-image `before`, which shares its view only when it is the Validate's
    /// own (`validate_xrec_view`; the nest's and the running call's keep main's answer, no cell measures them).
    pub(super) fn validate_start(
        &mut self,
        t: &TableDef,
        rec: &Rec,
        field: &al_ir::Field,
        entry: (usize, Option<ValidateSite>),
        with_value: bool,
        before: &BeforeImage,
    ) -> Result<(Rec, ValidateStart), Signal> {
        let share = self.nested_validate_xrec(entry.0, entry.1, with_value, rec);
        let mark_if_changed_from = share
            .as_ref()
            .and_then(|n| n.marked_when_changed.then(|| before.0.clone()));
        let nested = share.map(|n| n.xrec);
        let call_xrec = if nested.is_none() {
            self.write_call_validate_xrec(rec)
        } else {
            None
        };
        let hands_own_xrec = nested.is_none() && call_xrec.is_none();
        let xrec = nested
            .or(call_xrec)
            .unwrap_or_else(|| Self::validate_xrec_handle(rec, before));
        let shares_view =
            hands_own_xrec && !self.write_runs_on(rec) && self.validate_xrec_view(t, rec, &xrec, field)?;
        let start = ValidateStart {
            entry,
            with_value,
            shares_view,
            class_measured: Self::field_class_measured(field),
            mark_if_changed_from,
        };
        Ok((xrec, start))
    }

    /// Before the events of a Validate of `field` of `rec` that hands `xrec` (a handle of its own, not the xRec of a running
    /// call): the view of that xRec for every reader of this Validate (the Before event, the table extension triggers, the
    /// field's OnValidate, the After event), whatever the caller and the subscribers' app, for the triggers of at most one table extension (record/validate/
    /// XRecViewOfValidateEvent.al of corpus branch p1218-xrec-view: `Rec_*`, `Ev_*`, `Aux_*`, `FRef_*`, `Nest_*`, `Man_*`,
    /// `Own_*`, `Page_*`, `TableTemp_*`, `Link_*`, `Chg_*` cells, identical on BC 27.5, 28.5 and 29.0). Every fact by equality;
    /// any other shape keeps the xRec as it is:
    /// - the field is of a measured class and type (`field_class_measured`);
    /// - a temporary record: xRec gets the default view (`primary_view`, no RunPageLink, no cut Decimal filter) once, and keeps
    ///   what the subscribers do to it; nothing reaches Rec. Every subscriber of the field's two events takes Rec, and xRec
    ///   when it declares it, by `var` (a by-value subscriber on a temporary record is not measured). A read of the view then
    ///   marks the assumption (`RecordState::view_assumption`, assumption `xrec-validate-event-temporary-view`);
    /// - a stored record: Rec and xRec share one view during the Validate; returns true, and `share_validate_view` writes each
    ///   change through (assumption `xrec-validate-event-stored-view`).
    ///
    /// Returns whether `xrec` shares its view with `rec`.
    pub(super) fn validate_xrec_view(
        &mut self,
        t: &TableDef,
        rec: &Rec,
        xrec: &Rec,
        field: &al_ir::Field,
    ) -> Result<bool, Signal> {
        if !Self::field_class_measured(field) {
            return Ok(false);
        }
        if !rec.borrow().temporary {
            return Ok(true);
        }
        let engine = self.engine.clone();
        for event in ["onbeforevalidateevent", "onaftervalidateevent"] {
            for s in self.event_subscribers(t.object as usize, event)? {
                let by_var = &engine.program.objects[s.object].routines[s.routine].by_var;
                if s.element.eq_ignore_ascii_case(&field.name) && !by_var.iter().take(2).all(|&b| b) {
                    return Ok(false);
                }
            }
        }
        let mut x = xrec.borrow_mut();
        let was_default = Self::view_is_default(&x);
        primary_view(&mut x);
        x.decimal_cut_filters.clear();
        x.run_page_link = None;
        if !was_default && x.view_assumption.is_none() {
            x.view_assumption = Some(Assumption::XrecValidateEventTemporaryView);
        }
        Ok(false)
    }

    /// Whether a write runs under a Validate of `rec`: an Insert, Modify, Rename or Delete call `write_call_xrec.rs` admitted on
    /// it (also while its events run), or a table-level trigger (no field trigger) of the record's table or of one of its table
    /// extensions in a running frame, whatever record variable it runs on. The second half is what the first cannot say: a call
    /// on a view `write_call_miss` does not admit (marks, MarkedOnly, another key) opens no `WriteCall`; a trigger on another
    /// variable (`Other.Validate(..)` in OnModify) is no cell's shape and keeps main's answer too. The one question of the three
    /// sites that give a Validate's xRec its measured view (`validate_start`, `validate_event_xrec`,
    /// `validate_event_by_value_view`): a Validate under such a write keeps main's xRec and view. Its rule (R6,
    /// record/validate/XRecViewValidateFromTableTrigger.al of corpus branch p1219-probe-train, corpus PR 2401, `Trg*`: the
    /// trigger's xRec, a by-value subscriber on a temporary variable counting the stored table's rows) is not built.
    pub(super) fn write_runs_on(&self, rec: &Rec) -> bool {
        if self.write_calls_on(rec) != 0 {
            return true;
        }
        let table = rec.borrow().table as usize;
        (0..self.frames.len().min(self.call_stack.len())).any(|d| {
            let (o, r) = self.routine_at(d);
            // A write trigger by name: a table extension's field trigger (`modify(X)` OnBeforeValidate) has no field either, and
            // a Validate it calls is no write's (corpus PR 2401 cells H3_*, review of PR 10963 round 3, MED 1).
            r.is_trigger
                && r.field.is_none()
                && WRITE_TRIGGERS
                    .iter()
                    .chain(&["OnRename"])
                    .any(|n| r.name.eq_ignore_ascii_case(n))
                && matches!(o.kind, ObjKind::Table | ObjKind::TableExtension)
                && self.table_or_its_extension(self.frames[d], table)
        })
    }

    /// Whether `x` has the default view: no filter, no RunPageLink filter, filter group 0, no marks, not MarkedOnly, the primary
    /// key ascending.
    fn view_is_default(x: &RecordState) -> bool {
        x.filters.is_empty()
            && x.decimal_cut_filters.is_empty()
            && x.run_page_link.is_none()
            && (x.filter_group, x.marks.len(), x.marked_only, x.key, x.adhoc.is_some()) == (0, 0, false, 0, false)
            && x.ascending
            && x.field_descending == 0
    }

    /// After a record method on `rec`: the view of Rec and of the xRec its running Validate shares it with
    /// (`ValidateRun::view_peer`) are one object in BC, so the view `rec` has now goes to the other one; the values are not
    /// shared. Rec is the caller's variable: its change stays after the Validate. The record that took a view that differs
    /// from its own marks the assumption `xrec-validate-event-stored-view`, read when code reads its view.
    pub(crate) fn share_validate_view(&self, rec: &Rec) {
        for run in &self.validate_sites {
            let Some(peer) = &run.view_peer else { continue };
            let to = if Rc::ptr_eq(rec, peer) {
                &run.xrec
            } else if Rc::ptr_eq(rec, &run.xrec) {
                peer
            } else {
                continue;
            };
            let (Ok(src), Ok(mut dst)) = (rec.try_borrow(), to.try_borrow_mut()) else {
                continue;
            };
            let same = same_filters(&src.filters, &dst.filters)
                && (
                    src.filter_group,
                    src.key,
                    src.ascending,
                    src.field_descending,
                    src.marked_only,
                ) == (
                    dst.filter_group,
                    dst.key,
                    dst.ascending,
                    dst.field_descending,
                    dst.marked_only,
                )
                && src.adhoc == dst.adhoc
                && src.marks.len() == dst.marks.len()
                && src.run_page_link.is_none() == dst.run_page_link.is_none();
            if !same {
                dst.copy_view_from(&src);
                dst.view_assumption
                    .get_or_insert(Assumption::XrecValidateEventStoredView);
            }
        }
    }

    /// Notes on the innermost Validate of the record at `handle` whether its OnBeforeValidateEvent returned with the fields
    /// the Validate started with and the field has no table extension validate trigger (`ValidateRun::kept_by_before_event`).
    fn note_kept_by_before_event(&mut self, handle: usize, returned_entered: bool, no_ext_validate: bool) {
        if let Some(run) = self.validate_sites.iter_mut().rev().find(|v| v.handle == handle) {
            run.event_returned_entered = returned_entered;
            run.kept_by_before_event = returned_entered && no_ext_validate;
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
    /// - the subscriber runs an event subscriber of a codeunit; it declares Rec by `var`, holding
    ///   `rc`, alone or with xRec by `var` (and CurrFieldNo);
    /// - the field is the pinned one (`ValidateEvent::pinned_kind`) or of a measured class (`field_class_measured`); any
    ///   other kind of field than the pinned one, the SingleInstance codeunit and the `(var Rec; var xRec)` form are served through assumption
    ///   `xrec-validate-event-field-kinds` for the record untouched, called directly (K:314, :326, :338, V:720, :735, :840,
    ///   :856 of corpus PR 1870, H:719, :787 of corpus PR 2020); the other routes below stay on the pinned field and form;
    /// - the Validate is the innermost running Validate of the record (`innermost_validate_run`);
    /// - no record method ran on the record since the Validate started and its fields are as they were then
    ///   (`ValidateRun::touched`, `ValidateRun::entered`), and its buffer came from no TransferFields: the cells hold a record
    ///   after Insert (:633), Get (:935), FindFirst (:1025), its own Modify (:1294), fresh (:952) and temporary (:1011). Or,
    ///   through assumption `xrec-table-proc-routes`, in an OnAfterValidateEvent, the fields changed only after the
    ///   OnBeforeValidateEvent returned, by no record method (`changed_after_before_event`), or by a Validate the field's
    ///   own trigger nested (`validated_by_own_trigger`);
    /// - on the routes of that assumption (a changed record or the helper), also: the event has one subscriber for the field
    ///   (`ValidateEvent::sole_subscriber`) and the Validate is a `Record.Validate` from a test codeunit's own procedures, as
    ///   in every cell of record/validate/XRecTableProcRoutes.al (corpus PR 1583).
    ///
    /// `None` for any other call; `running_call_xrec` then refuses a read of xRec while a validate event of `rc` is raised
    /// (`raised_validate_event_xrec`).
    pub(super) fn validate_event_xrec(&self, object: usize, routine: usize, rc: &Rec, f: &Frame) -> Option<Rec> {
        let ev = self.validate_events.last()?;
        let ValidateEvent {
            handle,
            xrec,
            depth,
            pinned_kind,
            class_measured,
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
        let xrec_param = sub.by_var.get(1) == Some(&true)
            && matches!(sub.locals.get(1).map(|l| &l.ty), Some(RtType::Record(t, _)) if *t as usize == table);
        let declares_xrec = sub.params == 3 && xrec_param;
        // `(var Rec; var xRec)` without CurrFieldNo (K:338, V:840, assumption `xrec-validate-event-field-kinds`).
        let rec_and_xrec = sub.params == 2 && xrec_param;
        // The subscriber calls the procedure itself (`n == depth + 1`, frame `f` is the subscriber's), or, from an
        // OnAfterValidateEvent, through one helper procedure of its codeunit (`through_helper`, assumed).
        let (calls, helper) = match n.checked_sub(*depth) {
            Some(1) => (
                (sub.params == 1 || declares_xrec || rec_and_xrec)
                    && matches!(f.locals.first(), Some(Value::Record(p)) if Rc::ptr_eq(p, rc)),
                false,
            ),
            Some(2) => (
                ev.after && declares_xrec && self.through_helper(sub_o, rc, xrec, table, f),
                true,
            ),
            _ => return None,
        };
        let run = self.innermost_validate_run(*handle)?;
        let untouched = self.untouched_since(run, rc);
        let measured = *handle == Rc::as_ptr(rc) as usize
            && self.frames[n - 1] == f.object
            && frame.routine == f.routine
            && !sub_frame.event
            && objects[sub_o].kind == ObjKind::Codeunit
            && *class_measured
            && sub
                .attributes
                .iter()
                .any(|a| a.name.eq_ignore_ascii_case("EventSubscriber"))
            && sub.by_var.first() == Some(&true)
            && calls
            && self.table_or_its_extension(object, table)
            && (untouched
                || (ev.after && (self.changed_after_before_event(run, rc) || self.validated_by_own_trigger(run, rc))));
        // Every cell of assumption `xrec-table-proc-routes` validates by `Record.Validate` from its test codeunit's own
        // procedures, with one subscriber of the event (review of PR 9063, 2026-11-25).
        let routes = helper || !untouched;
        let routes_measured = ev.sole_subscriber
            && run.site == Some(ValidateSite::AlRecordValidate)
            && self.only_test_codeunit_frames(0, n - run.depth);
        // The pinned cells' field, subscriber codeunit and parameters. The routes of `xrec-table-proc-routes` were measured on
        // that shape only; any other serves the record untouched, called directly.
        // The pin's other facts (XRecTableProcThroughSubscriber.al): the one Validate of the record that runs, called by the code
        // the cells measured, from a subscriber bound statically, and no trigger or procedure of the table running on the record.
        // Where one is not, the Validate is served through `xrec-validate-event-field-kinds` (cells Man_*, Own_*, Nest_*).
        let pinned_form = *pinned_kind
            && !rec_and_xrec
            && !self.engine.object_facts[sub_o].single_instance
            && !self.engine.object_facts[sub_o].manual_subscriber
            && self.measured_validate_caller(*handle, *depth, table)
            && self.running_xrecs(table, rc).is_empty();
        // The OnAfterValidateEvent of an outer Validate of a nest of the table's own OnValidate triggers, read after the nested
        // Validates ran: it hands the one xRec of the nest (R4, corpus PR 2398 `NestS4`..`NestS6`, three levels).
        let after_own_nest = ev.after && !helper && self.validated_by_own_trigger(run, rc);
        // A Validate under a running write keeps main's answer, except the pinned shapes main answers itself (a Validate from a
        // subscriber of OnAfterModifyEvent, XRecTableProcThroughSubscriber.al :1294): `write_runs_on`.
        let measured = measured
            && (pinned_form || !self.write_runs_on(rc))
            && (untouched && !helper || after_own_nest || pinned_form && routes_measured);
        // A blank xRec with the default view is what a plain call (main) hands too, so the read has main's value: no assumption.
        let plain = Self::view_is_default(&xrec.borrow())
            && self.is_blank_record_values(table, &xrec.borrow().fields)
            && self
                .running_xrecs(table, rc)
                .iter()
                .all(|(_, x)| self.is_blank_record_values(table, &x.borrow().fields));
        if measured && routes && !plain {
            assumptions::assume(Assumption::XrecTableProcRoutes);
        }
        // The mark only where the procedure can see the xRec: its own code or a procedure it calls names or stores it.
        if measured
            && !pinned_form
            && !plain
            && crate::pages::validate_xrec::table_routine_uses_xrec(&self.engine.program, table, object, routine)
        {
            assumptions::assume(Assumption::XrecValidateEventFieldKinds);
        }
        measured.then(|| xrec.clone())
    }

    /// Whether the one Validate of the record at `handle` that runs now came from a caller the cells measured; the code that
    /// called it runs in the frames below `depth`:
    /// - `Record.Validate` from a test codeunit's own procedures (:633 and the other cells, :1238 with one argument), from a
    ///   page action's OnAction (:1192), or from a subscriber of the record's table's OnAfterModifyEvent (:1294);
    /// - `FieldRef.Validate` (:1257) and the write of a TestPage control (:1215 SetValue; not on the line a trapped static
    ///   card's `New()` started) from a test codeunit's own procedures.
    fn measured_validate_caller(&self, handle: usize, depth: usize, table: usize) -> bool {
        let test_code = || depth > 0 && self.only_test_codeunit_frames(0, self.frames.len() - depth);
        match self.sole_validate_run(handle).and_then(|run| run.site.as_ref()) {
            Some(ValidateSite::AlRecordValidate) => {
                test_code() || self.page_action_at(depth - 1) || self.after_modify_subscriber_at(depth - 1, table)
            }
            Some(
                ValidateSite::FieldRef
                | ValidateSite::TestPageControl {
                    new_line_of_trapped_static_card: false,
                    ..
                },
            ) => test_code(),
            _ => false,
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

    /// Whether the only record methods that ran on `rc` since the Validate `run` started are Validates that a field OnValidate
    /// trigger of the record's table called (the Validate a field trigger nests), with the changes
    /// `changed_by_measured_writers` allows: the OnAfterValidateEvent of the outer Validate then hands the outer Validate's
    /// xRec, and a table procedure its subscriber calls on Rec reads it (record/validate/XRecViewOfValidateEvent.al of corpus
    /// branch p1218-xrec-view, cells Nest_* and NestAux_*, the last A and AX reads; assumption `xrec-table-proc-routes`).
    fn validated_by_own_trigger(&self, run: &ValidateRun, rc: &Rec) -> bool {
        run.touched()
            && run.only_own_trigger_validates
            && !run.whole_write
            && run.event_returned_entered
            && self.normal_field_changes(run, rc)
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
        run.kept_by_before_event && self.normal_field_changes(run, rc)
    }

    /// Every changed field of `rc` since the Validate `run` started is a Normal field, and its buffer holds no lock-only read.
    fn normal_field_changes(&self, run: &ValidateRun, rc: &Rec) -> bool {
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
        r.fields.len() == run.entered.len()
            && normal_changes
            && r.row_origin.is_none_or(|o| !o.lock_only)
    }

    /// Whether the record `rc` is as the Validate `run` found it: no record method ran on it since, its fields are those it had
    /// when the Validate's triggers started, and its buffer came from no TransferFields. Also read by `cell_facts` in
    /// `running_call_xrec.rs`.
    pub(super) fn untouched_since(&self, run: &ValidateRun, rc: &Rec) -> bool {
        let r = rc.borrow();
        !run.touched() && Self::same_as_entered(&r.fields, &run.entered) && r.row_origin.is_none_or(|o| !o.lock_only)
    }

    /// Whether a record's fields `now` are the ones its Validate started with (`ValidateRun::entered`). A Blob field is the
    /// same when it is the same Blob object: `same_values` cannot compare two Blobs, so a record that holds a Blob with content
    /// never counted as unchanged; a stream write into the object or a load of it is a touch (`ValidateRun::touches`). Every
    /// cell of record/validate/XRecViewOfValidateEvent.al (corpus branch p1218-xrec-view) on table XV Row holds such a Blob.
    fn same_as_entered(now: &[Value], entered: &[Value]) -> bool {
        now.len() == entered.len()
            && now.iter().zip(entered).all(|(a, b)| match (a, b) {
                (Value::Blob(x), Value::Blob(y)) => std::sync::Arc::ptr_eq(x, y),
                _ => Self::same_values(std::slice::from_ref(a), std::slice::from_ref(b)),
            })
    }

    /// The xRec the innermost validate event of `rc` being raised hands its subscribers, if one is. Every procedure called on
    /// `rc` while it is raised outside `validate_event_xrec`'s shape (through other code, from a subscriber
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
