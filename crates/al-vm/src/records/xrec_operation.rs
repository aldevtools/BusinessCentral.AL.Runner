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
//! Kept_Insert_AtEBI :112 to Kept_Delete_ThenRename :1338; this runner's Variant holds a copy, `variant_copy.rs`). Served when
//! the xRec's view is that view ([`view_of_1864`]) and no `DeleteAll(true)` row got a served xRec in the session (neither
//! file has a `DeleteAll(true)` cell; [`XrecOperation::note_delete_all_row_xrec`]): the RecordRef takes the xRec's fields
//! and the mark [`XREC_OPERATION_REF`], under which only `Number`, `Field` and a FieldRef's `Value` run
//! ([`ref_method_measured`]).
//!
//! (2) A procedure of the table called on a record variable after its `Rename`: its xRec holds the Rename's xRec as the
//! Rename left it, the old key with every write made during the Rename (1864 Row_Get_Rename :660-686,
//! Row_Mutate_TableProcInRename; 1876 RenameWrite_Row_NoWrite :1722 to RenameWrite_Tmp_ExtAfter :2406, in the eight layouts
//! of OnRename trigger, table extension and subscribers RenameLayout_* :3249-3672). That xRec stays on the variable for every
//! later call until the next Rename: a call in an argument, a second call, after a field assignment, other statements, an
//! `if`, a codeunit call with the record by var, Modify, Validate, Get, Find, Init, Clear, Delete(true) and Insert(true)
//! (RenameRest_ProcInArgument :2442 to RenameRest_Triggers_InsertTrue :3214). `:=`, `Copy` and `TransferFields` do not carry
//! it: the other variable reads the blank xRec, as on main (RenameRest_AssignToOther :3046, RenameRest_CopyToOther :3079,
//! RenameRest_TransferFieldsToOther :3112). Served ([`Session::rename_rest_xrec`]) when the `Rename` was a statement of a
//! `[Test]` method on a table outside Microsoft's apps, and the call runs in the same call of that method on the same
//! variable, with only those record methods on the variable between ([`rest_keeps`]), no record put into it
//! (`Session::note_fields_from_other_record`, [`Session::end_rename_rest`]) and no change of the served xRec by an earlier
//! served call ([`Session::left_rename_rest_call`]). Every other call keeps main's blank xRec.
//!
//! Entry points: `refs.rs` `variant_record_into_ref` ([`Session::gettable_xrec_copy`]), `records/by_value_view.rs`
//! `by_value_ref_runs` ([`ref_method_measured`]), `insert_delete_xrec.rs` `run_insert_delete_ext_trigger`
//! ([`XrecOperation::note_delete_all_row_xrec`]), the Rename arm of `op_inner.rs` ([`Session::renamed`]), `records.rs`
//! `record_op` ([`Session::note_rename_rest_method`]), `nested_validate.rs` `table_proc_xrec` and
//! `note_fields_from_other_record` ([`Session::rename_rest_xrec`], [`Session::end_rename_rest`]), `interp.rs` after a
//! plain table procedure call ([`Session::left_rename_rest_call`]).

use super::XrecView;
use super::insert_delete_xrec::XREC_OF_INSERT_DELETE_CALL;
use crate::Session;
use crate::records::Rec;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::Signal;
use al_builtins::record_fields::Fields;
use al_builtins::record_op::RecordOp;
use al_builtins::value::{RecordState, Value};
use std::rc::Rc;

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

/// What a `Rename` statement left on its record variable for clause (2): the record handle, the call (serial) the `Rename`
/// ran in, the table, the field values of the Rename's xRec as the Rename left it, and the served call that runs now (its
/// depth, as `Session::plain_proc_xrec` notes it, and the variable's view at the call).
pub(crate) struct RenameRest {
    handle: usize,
    serial: u64,
    table: usize,
    fields: Vec<Value>,
    served: Option<(usize, XrecView)>,
}

/// The state of this module in a session.
#[derive(Default)]
pub(crate) struct XrecOperation {
    rename_rest: Option<RenameRest>,
    /// A `DeleteAll(true)` row got a served xRec (clause (1) serves no GetTable from then on in the session).
    delete_all_row_xrec: bool,
}

impl XrecOperation {
    /// A table extension trigger of a row of a `DeleteAll(true)` got a served xRec (`insert_delete_xrec.rs`): neither 1864
    /// nor 1876 measures a Variant that keeps it, so clause (1) keeps main's refusal for the rest of the session.
    pub(crate) fn note_delete_all_row_xrec(&mut self) {
        self.delete_all_row_xrec = true;
    }
}

/// Whether record method `method` on the variable keeps the Rename's xRec on it (clause (2)): the methods 1876 runs between
/// the Rename and the call, RenameRest_ModifyFalse :2640, RenameRest_GetSameKey :2673, RenameRest_FindSame :2706,
/// RenameRest_ModifyTrue :2770, RenameRest_ValidateField :2803, RenameRest_InitRec :2874, RenameRest_ClearRec :2907,
/// RenameRest_DeleteTrue :2979, RenameRest_InsertTrueOther :3011 (Get, Find, Modify, Validate, Init, Clear, Delete, Insert).
/// Every other method ends it: main's blank xRec after it.
fn rest_keeps(method: RecordOp) -> bool {
    matches!(
        method,
        RecordOp::Get
            | RecordOp::Find
            | RecordOp::Modify
            | RecordOp::Validate
            | RecordOp::Init
            | RecordOp::Clear
            | RecordOp::Delete
            | RecordOp::Insert
    )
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

    /// The end of a successful `Rename` of `rec` (the Rename arm of `op_inner.rs`): keeps the Rename's xRec on the variable
    /// for its later table procedure calls (clause (2)) when the Rename was a statement of AL code (`statement`) of a
    /// `[Test]` method on a table outside Microsoft's apps; else clears it. Answers what the arm returns.
    pub(crate) fn renamed(&mut self, rec: &Rec, xrec: &Rec, table: usize, statement: bool) -> Result<Value, Signal> {
        let objects = &self.engine.program.objects;
        let frame = self.frames.last().zip(self.call_stack.last());
        let test_frame = frame.filter(|&(&o, f)| !f.event && self.is_test_method(o, f.routine));
        let own_table = !self.of_microsoft_app(objects[table].app);
        self.xrec_operation.rename_rest = test_frame.filter(|_| statement && own_table).map(|(_, f)| RenameRest {
            handle: Rc::as_ptr(rec) as usize,
            serial: f.serial,
            table,
            fields: xrec.borrow().fields.to_vec(),
            served: None,
        });
        Ok(Value::Boolean(true))
    }

    /// Record method `method` on `rec`: a method other than those [`rest_keeps`] lists ends the Rename's xRec on the variable
    /// (clause (2)); the `Rename` itself ends it too and [`Session::renamed`] sets the new one.
    pub(crate) fn note_rename_rest_method(&mut self, method: RecordOp, rec: &Rec) {
        if !rest_keeps(method) {
            self.end_rename_rest(rec);
        }
    }

    /// Ends the Rename's xRec on `rec`: a record method outside [`rest_keeps`], or another record's fields put into `rec`
    /// (`:=`, TransferFields, RecordRef.SetTable, Page.GetRecord; `nested_validate.rs` `note_fields_from_other_record`).
    /// 1876 does not measure the xRec after it: main's blank xRec.
    pub(crate) fn end_rename_rest(&mut self, rec: &Rec) {
        let rest = &mut self.xrec_operation.rename_rest;
        if rest.as_ref().is_some_and(|r| r.handle == Rc::as_ptr(rec) as usize) {
            *rest = None;
        }
    }

    /// The field values a procedure of table `object` called on `rc` gets as its xRec under clause (2): the Rename's xRec
    /// when the call runs in the call of the `[Test]` method (serial) that renamed `rc`. `None`: main's answer.
    pub(crate) fn rename_rest_xrec(&mut self, object: usize, rc: &Rec) -> Option<Fields> {
        let serial = self.call_stack.last().map(|f| f.serial);
        let depth = self.call_stack.len() + 1;
        let rest = self.xrec_operation.rename_rest.as_mut()?;
        let ours = Some(rest.serial) == serial && rest.handle == Rc::as_ptr(rc) as usize && rest.table == object;
        if !ours {
            return None;
        }
        rest.served = Some((depth, XrecView::of(&rc.borrow())));
        assume(Assumption::XrecOnePerOperation);
        Some(rest.fields.clone().into())
    }

    /// A plain table procedure call ended (`interp.rs`; `left`: the record handle, the depth and the xRec the call ran with):
    /// when clause (2) served it and the call changed that xRec (a field or its view), the xRec after it is not measured and
    /// the later calls keep main's blank xRec.
    pub(crate) fn left_rename_rest_call(&mut self, left: Option<(usize, usize, Rec)>) {
        let Some((handle, depth, x)) = left else {
            return;
        };
        let rest = &mut self.xrec_operation.rename_rest;
        let Some(r) = rest.as_mut().filter(|r| r.handle == handle) else {
            return;
        };
        let changed = r
            .served
            .take_if(|(d, _)| *d == depth)
            .is_some_and(|(_, view)| !super::insert_delete_xrec::holds(&x.borrow(), &r.fields, &view));
        if changed {
            *rest = None;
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
