//! The xRec cells of corpus PRs 1864 (record/xrec-whole/XRecWholeTests.al, open) and 1876 (record/xrec-whole/XRecGapsTests.al,
//! open) that main's xRec code refuses or answers with the blank xRec (assumption `xrec-one-per-operation`). Each served
//! shape is one allowlist predicate here; every other shape keeps main's answer. Main's gates (`insert_delete_xrec.rs`,
//! `ext_trigger_xrec.rs`, `running_call_xrec.rs`) keep their answers: this module only adds answers where they refuse or give
//! the blank xRec of a plain call.
//!
//! (1) `RecordRef.GetTable` of a Variant that holds the xRec of a table extension's insert or delete trigger that main serves
//! ([`XREC_OF_INSERT_DELETE_CALL`], `insert_delete_xrec.rs`). 1864 reads every xRec this way: `Log.Add(Site, Rec, xRec)` hands
//! xRec to a Variant parameter, and `Fmt` reads `RecRef.Number`, `RecRef.Field(n)` and `Format(FieldRef.Value)`
//! (XRecWholeObjects.al:1268-1333). The cells call `Insert(true)` and `Delete(true)` on a record with no filters, no marks,
//! the primary key in ascending order and filter group 0 (Row_Fresh_InsertTrue :192, Row_Fresh_DeleteTrue :304). A Variant
//! that keeps the xRec is a copy taken when it is kept: it reads the same values at every later site of the operation, after
//! the operation, and during and after a later `Insert`, `Modify`, `Delete(true)` or `Rename` of another row (1876
//! Kept_Insert_AtEBI :157 to Kept_Delete_ThenRename :1363; this runner's Variant holds a copy, `variant_copy.rs`). Served when
//! the xRec's view is that view ([`view_of_1864`]) and no `DeleteAll(true)` row got a served xRec in the session (neither
//! file has a `DeleteAll(true)` cell; [`XrecOperation::note_delete_all_row_xrec`]): the RecordRef takes the xRec's fields
//! and the mark [`XREC_OPERATION_REF`], under which only `Number`, `Field` and a FieldRef's `Value` run
//! ([`ref_method_measured`]).
//!
//! (2) The xRec a `Rename` leaves on its record variable. BC keeps the Rename's xRec (the old key with every write made during
//! the Rename) on the record variable until its next Rename, and every procedure of the table called on that variable reads
//! it (1864 Row_Get_Rename :660-686, Row_Mutate_TableProcInRename; 1876 RenameWrite_Row_NoWrite :1743 to
//! RenameWrite_Tmp_ExtAfter :2427, in the eight layouts RenameLayout_* :3234-3657). Nothing else clears it: field writes,
//! other statements, `if`, Modify, Validate, Get, Find*, Next, Init, Clear, Delete, Insert, SetRange, Reset, Count, IsEmpty,
//! SetCurrentKey, SetLoadFields, TestField (RenameRest_* :2463-3214, RenamePlain_* :4351-5305, RenameMore_*_SetRange :5623
//! to RenameMore_*_DeleteFalse :6833), and another record put into the variable (`R := O`, `R.Copy(O)`,
//! `R.TransferFields(O)`, `RecordRef.SetTable(R)`: RenameMore_Row_AssignFromOther :5331 to SetTableFromOther :5448, the
//! Tmp twins :6160-6280). It belongs to the variable, wherever the Rename ran (in an `if`, a local procedure or a codeunit
//! that got the record by var: RenameMore_*_RenameInIf :6062, RenameInLocalProc :6095, RenameInCodeunit :6127, Tmp
//! :6895-6960). A procedure or codeunit that gets the variable by var reads it (RenameMore_*_CodeunitByVar :5489,
//! LocalProcByVar :5557); one that gets it by value, and another variable that took its value (`O := R`, `O.Copy(R)`,
//! `O.TransferFields(R)`) does not: they read the blank xRec, as on main (CodeunitByValue :5523, LocalProcByValue :5590,
//! RenamePlain_*_AssignToOther :4762, CopyToOther :4788, TransferFieldsToOther :4814). What a served procedure writes to
//! xRec stays for the next call (RenameMore_*_ProcWritesXRec :6030, :6863). In this runner a variable is its record handle:
//! by var shares it, by value and `:=` into another variable make another one. The slot is kept by that handle
//! ([`RenameSlot`], a weak reference, so a dropped variable's handle never matches a new one). Served
//! ([`Session::rename_rest_xrec`]) for a Rename called from AL code on a table outside Microsoft's apps (Base Application
//! tables are not measured); a call on any other variable keeps main's blank xRec. A served call that changes the view of
//! its xRec (a filter, a key) ends the slot: not measured, main's blank xRec after it.
//!
//! (3) One xRec per operation (corpus PR 2109, record/xrec-whole/XRecOwnWritesTests.al, `Insert_TI_*` :98 to `Delete_EAD_*`
//! :11534; rules in its header; corpus PR 2356 XRecOpBufferTests.al, groups G1 :127 to G8 :22148). Served for a single `Insert(true)` or
//! `Delete(true)` statement that `xrec-insert-delete-call` serves, and for a `Rename`, on normal and temporary records. The
//! xRec of the statement is one handle ([`OpXrec`], `insert_delete_xrec.rs` `LiveCall::xrec`), handed unchanged to the table's
//! trigger, every extension trigger, a table procedure a trigger calls on Rec and a codeunit that got it by var: what any of
//! them does to it shows at every later site and never at an earlier one, and Rec and the stored row keep their values. Which
//! methods run on it is one table, `xrec_methods.rs` [`admit`]; a write of the view on a stored record is Rec's too
//! (`insert_delete_xrec.rs` `xrec_view_write`), on a temporary one xRec's only (not served: the variable's later xRec would show it).
//! The view writes on the xRec of a Rename keep main's answer. A table procedure shares the xRec of a
//! Rename (`running_call_xrec.rs` `ProcXrec::Shared`, `write_call_xrec.rs` `rename_trigger_xrec`).
//!
//! Refused (each is a test of `tests/neighbors/fix-10147-xrec-trigger-writes`): every method `admit` has no row for, on the
//! xRec of an Insert or Delete; a stream write to a Blob or Media field of xRec
//! (`xrec_blobs.rs`). The caller-filter shapes of Insert and Delete (the caller's record has a filter or a current key) keep
//! main's refusal.
//!
//! Entry points: `refs.rs` `variant_record_into_ref` ([`Session::gettable_xrec_copy`]), `records/by_value_view.rs`
//! `by_value_ref_runs` ([`ref_method_measured`]), `insert_delete_xrec.rs` `run_insert_delete_ext_trigger`
//! ([`XrecOperation::note_delete_all_row_xrec`]), the Rename arm of `op_inner.rs` ([`Session::renamed`]),
//! `nested_validate.rs` `table_proc_xrec` ([`Session::rename_rest_xrec`]), `interp.rs` after a plain table procedure call
//! ([`Session::left_rename_rest_call`]).

use super::XrecView;
use super::insert_delete_xrec::XREC_OF_INSERT_DELETE_CALL;
use crate::Session;
use crate::records::Rec;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::Signal;
use al_builtins::record_fields::Fields;
use al_builtins::value::{RecordState, Value};
use std::cell::RefCell;
use std::rc::{Rc, Weak};

/// The `RecordState::unpinned_buffer` reason of a RecordRef that took a served extension trigger's xRec through a Variant
/// (clause (1) above).
pub(crate) const XREC_OPERATION_REF: &str = "a RecordRef that took the xRec of a table extension's insert or delete trigger: only RecordRef.Number, RecordRef.Field and FieldRef.Value are measured";

/// The views the insert and delete cells of 1864 call on: no filters (Row_Fresh_InsertTrue :192) or a `SetRange` with both
/// ends in filter group 0 (Row_FindSet_InsertTrue :802-816, main's filter facts `filters_as_measured`), no marks, not
/// MarkedOnly, the primary key, ascending, no field in descending order, the session company; normal and temporary
/// records (the `Tmp_*` cells). Not `ext_trigger_xrec.rs` `view_as_measured`, which excludes temporary records.
fn view_of_1864(r: &RecordState) -> bool {
    super::insert_delete_xrec::filters_as_measured(r, false)
        && r.marks.is_empty()
        && !r.marked_only
        && r.key == 0
        && r.adhoc.is_none()
        && r.ascending
        && r.field_descending == 0
        && r.company.is_none()
}

/// Whether RecordRef or FieldRef method `method` (`kind`) runs on a RecordRef marked [`XREC_OPERATION_REF`]: the reads of
/// XRecWholeObjects.al:1293-1333 (`RecRef.Number`, `RecRef.Field(n)`, `FieldRef.Value`). Every other method refuses.
pub(crate) fn ref_method_measured(kind: &str, method: &str) -> Result<(), Signal> {
    if matches!(
        (kind, method),
        ("RecordRef", "Number" | "Field") | ("FieldRef", "Value")
    ) {
        return Ok(());
    }
    Err(Signal::unsupported(format!(
        "{kind}.{method}() of {XREC_OPERATION_REF}"
    )))
}

/// The xRec a `Rename` left on a record variable (clause (2)): the variable's handle (weak: it never keeps the record alive,
/// and while the entry lives no other record can take its address), the table, the Rename's xRec field values as the
/// Rename and later served calls left them, and the depths of the served calls running now (`Session::plain_proc_xrec`).
pub(crate) struct RenameSlot {
    rec: Weak<RefCell<RecordState>>,
    table: usize,
    fields: Vec<Value>,
    served: Vec<usize>,
}

impl RenameSlot {
    fn of(&self, rec: &Rec) -> bool {
        std::ptr::eq(self.rec.as_ptr(), Rc::as_ptr(rec))
    }
}

/// The one xRec of an `Insert` or `Delete` statement, made at its first trigger (clause (3)): every site of the operation
/// (the table's trigger, each extension's triggers, a table procedure a trigger calls on Rec, a codeunit that got it by var)
/// gets this handle, so what any of them does to it shows at the later sites and never at an earlier one. Rec's handle is held
/// weak: the operation never keeps the caller's record alive.
pub(crate) struct OpXrec {
    x: Rec,
    rec: Weak<RefCell<RecordState>>,
    /// The mark the handle was made with: the table's own trigger runs with it (an extension's trigger sets its own).
    plain_mark: Option<&'static str>,
    /// xRec's view as the admitted view writes left it (`xrec_methods.rs`); a trigger that left another view ended the shape.
    view: RefCell<XrecView>,
}

impl OpXrec {
    pub(super) fn new(x: &Rec, rec: &Rec, view: XrecView) -> Self {
        Self {
            x: x.clone(),
            rec: Rc::downgrade(rec),
            plain_mark: x.borrow().unpinned_buffer,
            view: RefCell::new(view),
        }
    }

    /// The handle, with the mark it was made with.
    pub(super) fn handle(&self) -> Rec {
        self.x.borrow_mut().unpinned_buffer = self.plain_mark;
        self.x.clone()
    }

    pub(super) fn is(&self, x: &Rec) -> bool {
        Rc::ptr_eq(&self.x, x)
    }

    pub(super) fn rec(&self) -> Option<Rec> {
        self.rec.upgrade()
    }

    pub(super) fn view(&self) -> XrecView {
        self.view.borrow().clone()
    }

    pub(super) fn view_written(&self, view: XrecView) {
        *self.view.borrow_mut() = view;
    }
}

/// The state of this module in a session.
#[derive(Default)]
pub(crate) struct XrecOperation {
    rename_slots: Vec<RenameSlot>,
    /// A `DeleteAll(true)` row got a served xRec (clause (1) serves no GetTable from then on in the session).
    delete_all_row_xrec: bool,
    /// The xRecs (addresses) of the triggers of a `Rename` that opened no call (`write_call_xrec` answered `None`: the caller's
    /// view is not measured), while they run: a view method on one refuses (`Session::xrec_view_write`).
    unmeasured_rename_xrecs: Vec<usize>,
}

impl XrecOperation {
    /// Whether `x` is the xRec of a running `Rename` that opened no call.
    pub(crate) fn of_unmeasured_rename(&self, x: &super::Rec) -> bool {
        self.unmeasured_rename_xrecs
            .contains(&(std::rc::Rc::as_ptr(x) as usize))
    }

    /// The triggers of a `Rename` that opened no call (`start`) run with `x`, or return.
    pub(crate) fn unmeasured_rename_runs(&mut self, x: &super::Rec, start: bool) {
        let at = std::rc::Rc::as_ptr(x) as usize;
        if start {
            self.unmeasured_rename_xrecs.push(at);
        } else {
            self.unmeasured_rename_xrecs.retain(|p| *p != at);
        }
    }

    /// A table extension trigger of a row of a `DeleteAll(true)` got a served xRec (`insert_delete_xrec.rs`): neither 1864
    /// nor 1876 measures a Variant that keeps it, so clause (1) keeps main's refusal for the rest of the session.
    pub(crate) fn note_delete_all_row_xrec(&mut self) {
        self.delete_all_row_xrec = true;
    }
}

impl Session {
    /// The copy `RecordRef.GetTable` of a Variant takes of `src` when `src` is a served extension trigger's xRec in the view
    /// of [`view_of_1864`] and no `DeleteAll(true)` row got a served xRec in the session, marked [`XREC_OPERATION_REF`]
    /// (clause (1)); `None` for every other record (main's answer). The read passes flagged: the xRec's fields are main's
    /// served ones (`xrec-insert-delete-call`), their read through a kept Variant and a RecordRef is 1864's and 1876's
    /// (`xrec-one-per-operation`).
    pub(crate) fn gettable_xrec_copy(&self, src: &Rec) -> Option<RecordState> {
        let s = src.borrow();
        let served = s.unpinned_buffer == Some(XREC_OF_INSERT_DELETE_CALL) && view_of_1864(&s);
        if !served || self.xrec_operation.delete_all_row_xrec {
            return None;
        }
        let mut copy = al_builtins::record_into_recordref::recordref_copy(&s);
        copy.version_entry.now_via(al_builtins::value::VersionVia::GetTable);
        copy.unpinned_buffer = Some(XREC_OPERATION_REF);
        super::insert_delete_xrec::served_xrec_read();
        assume(Assumption::XrecOnePerOperation);
        Some(copy)
    }

    /// The events and triggers of a `Rename` of `rec` (table `t`), in BC's order, with `xrec`; `no_call`: the Rename opened no call,
    /// so its xRec is the one xRec of the operation for a procedure the triggers call ([`XrecOperation::unmeasured_rename_runs`]).
    pub(crate) fn run_rename_triggers(
        &mut self,
        t: &al_data::TableDef,
        rec: &Rec,
        xrec: &Rec,
        no_call: bool,
    ) -> Result<(), Signal> {
        if no_call {
            self.xrec_operation.unmeasured_rename_runs(xrec, true);
        }
        let ran = (|| {
            self.table_event(t, "onbeforerenameevent", rec, Some(xrec), true, None)?;
            self.run_ext_trigger(t, "OnBeforeRename", rec, Some(xrec))?;
            if let Some(tr) = self.table_trigger(t, "OnRename") {
                self.run_trigger(t.object as usize, tr, rec, Some(xrec))?;
            }
            self.run_ext_trigger(t, "OnRename", rec, Some(xrec))
        })();
        self.xrec_operation.unmeasured_rename_runs(xrec, false);
        ran
    }

    /// The end of a successful `Rename` of `rec` (the Rename arm of `op_inner.rs`): the Rename's xRec `xrec` becomes the
    /// variable's slot (clause (2)) when AL code called the Rename (`from_al`) on a table outside Microsoft's apps; else the
    /// variable keeps no slot. Answers what the arm returns.
    pub(crate) fn renamed(&mut self, rec: &Rec, xrec: &Rec, table: usize, from_al: bool) -> Result<Value, Signal> {
        let slots = &mut self.xrec_operation.rename_slots;
        slots.retain(|s| s.rec.strong_count() > 0 && !s.of(rec));
        if from_al && !self.of_microsoft_app(self.engine.program.objects[table].app) {
            self.xrec_operation.rename_slots.push(RenameSlot {
                rec: Rc::downgrade(rec),
                table,
                fields: xrec.borrow().fields.to_vec(),
                served: Vec::new(),
            });
        }
        Ok(Value::Boolean(true))
    }

    /// The field values a procedure of table `object` called on `rc` gets as its xRec under clause (2): the slot a Rename
    /// left on `rc`. `None`: main's answer.
    pub(crate) fn rename_rest_xrec(&mut self, object: usize, rc: &Rec) -> Option<Fields> {
        let depth = self.call_stack.len() + 1;
        let slot = self
            .xrec_operation
            .rename_slots
            .iter_mut()
            .find(|s| s.of(rc) && s.table == object)?;
        slot.served.push(depth);
        assume(Assumption::XrecOnePerOperation);
        Some(slot.fields.clone().into())
    }

    /// A plain table procedure call ended (`interp.rs`; `left`: the record handle, the depth and the xRec the call ran with):
    /// when clause (2) served it, what the call left in its xRec is the slot now (RenameMore_Row_ProcWritesXRec :6030); a
    /// call that changed the view of its xRec ends the slot (not measured: main's blank xRec after it).
    pub(crate) fn left_rename_rest_call(&mut self, left: Option<(usize, usize, Rec)>) {
        let Some((handle, depth, x)) = left else {
            return;
        };
        let slots = &mut self.xrec_operation.rename_slots;
        let Some(i) = slots.iter().position(|s| s.rec.as_ptr() as usize == handle) else {
            return;
        };
        if slots[i].served.last() != Some(&depth) {
            return;
        }
        slots[i].served.pop();
        let x = x.borrow();
        if XrecView::of(&x).untouched() {
            slots[i].fields = x.fields.to_vec();
        } else {
            slots.remove(i);
        }
    }
}

#[cfg(test)]
mod tests {
    use super::{Signal, ref_method_measured};

    /// The reads of XRecWholeObjects.al:1293-1333 run on the marked RecordRef; any other method refuses.
    #[test]
    fn only_the_measured_ref_methods_run_on_the_marked_recordref() {
        assert!(ref_method_measured("RecordRef", "Number").is_ok());
        assert!(ref_method_measured("RecordRef", "Field").is_ok());
        assert!(ref_method_measured("FieldRef", "Value").is_ok());
        for (kind, method) in [
            ("RecordRef", "GetFilters"),
            ("RecordRef", "FindSet"),
            ("FieldRef", "Validate"),
        ] {
            let refused = ref_method_measured(kind, method).is_err_and(|e| matches!(e, Signal::Unsupported(_)));
            assert!(refused, "{kind}.{method}");
        }
    }
}
