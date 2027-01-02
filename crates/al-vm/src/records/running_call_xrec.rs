//! What the xRec of a procedure of a table or of one of its table extensions called on a record needs to know about the
//! triggers that run on that record. The value is the one rule of `innermost_operation.rs`; the facts here say whether a pinned
//! test has the step ([`Session::pinned_step`]), or serve another xRec:
//! - what the insert, modify and delete triggers' code did to the record (`WriteTriggerRun`, pushed by `Session::run_trigger`,
//!   noted by `Session::note_record_touch`);
//! - which routine a frame runs, and whether it is a field OnValidate, test code or a measured event;
//! - the view of an xRec (`XrecView`).

use crate::Session;
use crate::records::Rec;
use al_builtins::value::{RecordState, Value};
use al_ir::{ObjKind, Routine};
use std::rc::Rc;

/// How many procedures of the table corpus:"XRS Tests" measured between the trigger that nests a
/// Validate and the Validate (none, one, two and three: `Subscriber_VarRec_NestedValidateInTrigger` corpus:"XRS Tests"/Subscriber_VarRec_NestedValidateInTrigger,
/// `..._NestedValidateInFirstTableProcedure` corpus:"XRS Tests"/Subscriber_VarRec_NestedValidateInFirstTableProcedure, `..._NestedValidateInTableProcedure` corpus:"XRS Tests"/Subscriber_VarRec_NestedValidateInTableProcedure,
/// `..._NestedValidateInThirdTableProcedure` corpus:"XRS Tests"/Subscriber_VarRec_NestedValidateInThirdTableProcedure).
pub(super) const NESTING_PROCEDURES_MEASURED: usize = 3;

/// The facts of a buffer's origin `origin_facts` reads: own write, read in the write transaction, lock rule, own Modify, Find of a
/// committed version, the read.
pub(super) type OriginFacts = (bool, bool, bool, bool, bool, al_builtins::value::ReadBy);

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

    /// Whether subscriber `sub` declares a parameter `name` (they bind by name).
    pub(super) fn declares_param(sub: &Routine, name: &str) -> bool {
        (sub.locals.iter().take(sub.params)).any(|p| p.name.eq_ignore_ascii_case(name))
    }

    /// Whether subscriber `sub` leaves out a parameter of its event `publisher` and declares a later one (they bind by name).
    pub(super) fn leaves_out_middle_param(sub: &Routine, publisher: &Routine) -> bool {
        let declared = |i: usize| Self::declares_param(sub, &publisher.locals[i].name);
        let leading = (0..publisher.params).take_while(|i| declared(*i)).count();
        (leading..publisher.params).any(declared)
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
