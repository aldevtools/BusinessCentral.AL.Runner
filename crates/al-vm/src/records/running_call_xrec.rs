//! What the xRec of a procedure of a table or of one of its table extensions called on a record needs to know about the
//! triggers that run on that record. The value is the one rule of `innermost_operation.rs`; the facts here say whether a pinned
//! test has the step ([`Session::pinned_step`]), or serve another xRec:
//! - what the insert, modify and delete triggers' code did to the record (`WriteTriggerRun`, pushed by `Session::run_trigger`,
//!   noted by `Session::note_record_touch`);
//! - which routine a frame runs, and whether it is a field OnValidate, test code or a measured event;
//! - the xRec a nested field OnValidate trigger has after its own Rename (`Session::rename_in_nested_trigger`);
//! - the view of an xRec (`XrecView`).

use super::nested_validate::{Touch, ValidateSite};
use crate::Session;
use crate::records::Rec;
use al_builtins::assumptions::{self, Assumption};
use al_builtins::record_op::RecordOp;
use al_builtins::value::{RecordState, Value};
use al_ir::{ObjKind, Routine};
use std::rc::Rc;

/// How many procedures of the table corpus:"XRS Tests" measured between the trigger that nests a
/// Validate and the Validate (none, one, two and three: `Subscriber_VarRec_NestedValidateInTrigger` corpus:"XRS Tests"/Subscriber_VarRec_NestedValidateInTrigger,
/// `..._NestedValidateInFirstTableProcedure` corpus:"XRS Tests"/Subscriber_VarRec_NestedValidateInFirstTableProcedure, `..._NestedValidateInTableProcedure` corpus:"XRS Tests"/Subscriber_VarRec_NestedValidateInTableProcedure,
/// `..._NestedValidateInThirdTableProcedure` corpus:"XRS Tests"/Subscriber_VarRec_NestedValidateInThirdTableProcedure).
pub(super) const NESTING_PROCEDURES_MEASURED: usize = 3;

/// The refusal when a procedure that shared the trigger's xRec under a Validate the table's own code nested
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

/// An insert, modify or delete trigger running on a record (`Session::write_trigger_runs`, pushed by `Session::run_trigger`): the
/// record's handle, the depth of `call_stack` the trigger runs at, the record's fields when it started, and whether a record
/// method or a write of a whole record ran on the record since (`Session::note_write_trigger_touch`).
pub(crate) struct WriteTriggerRun {
    handle: usize,
    depth: usize,
    entered: Vec<Value>,
    touched: bool,
}

/// The names of those triggers: the table's OnInsert, OnModify and OnDelete, a table extension's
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
    pub(super) fn write_trigger_untouched(&self, rc: &Rec, fields: &[Value], t: usize) -> bool {
        let handle = Rc::as_ptr(rc) as usize;
        self.write_trigger_runs
            .iter()
            .any(|w| w.handle == handle && w.depth == t && !w.touched && Self::same_values(fields, &w.entered))
    }

    /// Whether no record method and no whole-record write ran on `rc` since its write trigger in frame `t` started; its fields may
    /// be assigned.
    pub(super) fn write_trigger_only_assigned(&self, rc: &Rec, t: usize) -> bool {
        let handle = Rc::as_ptr(rc) as usize;
        (self.write_trigger_runs.iter()).any(|w| w.handle == handle && w.depth == t && !w.touched)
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

    /// Whether subscriber `sub` declares every parameter of its event `publisher` with its `var` mark.
    pub(super) fn declares_all_params(sub: &Routine, publisher: &Routine) -> bool {
        sub.params == publisher.params && (0..publisher.params).all(|i| sub.by_var.get(i) == publisher.by_var.get(i))
    }

    /// Whether object `o` is a codeunit that is no test codeunit, as the codeunit between the two
    /// triggers of [`Self::renamed_by_nested_trigger`].
    fn measured_codeunit(&self, o: usize) -> bool {
        let ob = &self.engine.program.objects[o];
        ob.kind == ObjKind::Codeunit && !Self::is_test_codeunit(ob)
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

    /// Whether the buffer of `rc` was `AfterGet` when the Validate whose trigger runs in frame `trigger` started, and the Rename of
    /// the nested trigger is the one write since then, as record/validate/XRecValidateSteps.al `Inner_Rename` :442 and
    /// `Inner_Rename_NoWrite` :494 have it (the table :24-93, the codeunit :218-225), each fact by equality:
    /// - at the start: not temporary, the origin `AFTER_GET`, every store write noted, the open transaction inserted the row of
    ///   the key and wrote nothing to it before the mark (`ValidateRun::at_start`); the table has one key field and the outer
    ///   field is not it;
    /// - the touches of the Validate are exactly a `Record.Validate` with a value of another field by the codeunit procedure in
    ///   frame `c`, then, called by that field's OnValidate trigger of the table (not as an event), the `Rename` of the record;
    /// - the writes since the mark are exactly that Rename, noted as one write of the row (`TxWriteKind::Rename`: nothing else
    ///   written during it), of the row of the start key.
    fn only_that_rename(&self, rc: &Rec, trigger: usize, c: usize) -> bool {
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
        let that_rename = (touch.op, touch.run_trigger, write.kind)
            == (Some(RecordOp::Rename), false, TxWriteKind::Rename)
            && write.by.is_none();
        (r.temporary, origin) == (false, Some(AFTER_GET))
            && *key_field != outer_field
            && inner_field != outer_field
            && by_inner_trigger
            && that_rename
            && (write.table, &write.company) == (t.object, &r.company)
            && super::stale_rule::same_key(&write.pk, &key)
            && self.stale_writes_noted()
            && super::write_notes::inserted_unwritten(before, t.object, &r.company, &key)
    }

    /// The field of `touch` when it is a `Record.Validate` from AL code with a value, called at `depth` by `caller`.
    fn al_validate_of(touch: &Touch, depth: usize, caller: (usize, usize, bool)) -> Option<usize> {
        let (field, site, with_value) = touch.validate?;
        let measured = touch.op == Some(RecordOp::Validate)
            && touch.depth == depth
            && touch.caller == Some(caller)
            && site == Some(ValidateSite::AlRecordValidate)
            && with_value;
        measured.then_some(field)
    }

    /// The end of a successful `Rename` of `rc`, whose xRec was `xrec` (`Session::renamed`): when the nested field OnValidate
    /// trigger in the top frame called it ([`Self::renamed_by_nested_trigger`]), that trigger reads `xrec` as its own xRec for the
    /// rest of its run (assumption `xrec-after-nested-write`, record/validate/XRecValidateSteps.al `Inner_Rename` :442 and
    /// `Inner_Rename_NoWrite` :494, `N2 x=L1/NO1/1/MID`). The nested Validate's end puts the outer trigger's xRec back
    /// (`Session::leave_record`; `P`, `S` and `T2` read `L1/OLDNO/1/MID`). Every other caller keeps main's xRec.
    pub(super) fn rename_in_nested_trigger(&mut self, rc: &Rec, xrec: &Rec) {
        let table = rc.borrow().table as usize;
        // Only a read of the xRec shows the answer: a table whose code never names xRec flags nothing (as `AtCall::xrec_named`).
        let Some(slot) = self.engine.program.objects[table]
            .xrec_slot
            .filter(|_| self.table_code_names_xrec(table))
        else {
            return;
        };
        if self.renamed_by_nested_trigger(rc, table)
            && assumptions::hit(Assumption::XrecAfterNestedWrite)
            && let Some(inst) = rc.borrow().globals.instance(table as u32)
        {
            inst.borrow_mut().globals[slot] = Value::Record(xrec.clone());
        }
    }

    /// Whether the nested field OnValidate trigger of table `table` in the top frame called the Rename of `rc` that just ended, as
    /// the two cells have it: a procedure of a codeunit (a plain one or its `OnRun`, no event subscriber, not through an
    /// interface) in the frame below validated the field, and the table's outer field OnValidate below that called it; the outer
    /// and the nested Validate are the only two of `rc`, both from AL. A table procedure or another object between the triggers is
    /// not measured.
    fn renamed_by_nested_trigger(&self, rc: &Rec, table: usize) -> bool {
        let n = self.frames.len();
        if n < 3
            || self.call_stack.len() != n
            || !self.two_validates_from_al_at(Rc::as_ptr(rc) as usize, (n - 3, n - 1))
        {
            return false;
        }
        let c = n - 2;
        let (cu, frame) = (self.frames[c], self.call_stack[c]);
        let callee = &self.engine.program.objects[cu].routines[frame.routine];
        let on_run = callee.is_trigger && callee.name.eq_ignore_ascii_case("OnRun");
        self.measured_codeunit(cu)
            && !frame.event
            && !self.iface_frames.contains(&c)
            && !Self::has_attribute(callee, "EventSubscriber")
            && callee.is_trigger == on_run
            && self.field_on_validate_at(table, c - 1)
            && self.only_that_rename(rc, c - 1, c)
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
