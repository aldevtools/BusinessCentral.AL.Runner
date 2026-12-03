//! The xRec cells of corpus PR 1864 (record/xrec-whole/XRecWholeTests.al, open; assumption `xrec-one-per-operation`) that
//! main's xRec code refuses or answers with the blank xRec. Each served shape is one allowlist predicate here; every other
//! shape keeps main's answer. Main's gates (`insert_delete_xrec.rs`, `ext_trigger_xrec.rs`, `running_call_xrec.rs`) are not
//! changed: this module only adds answers where they refuse or give the blank xRec of a plain call.
//!
//! (1) `RecordRef.GetTable` of a Variant that holds the xRec of a table extension's insert or delete trigger that main serves
//! ([`XREC_OF_INSERT_DELETE_CALL`], `insert_delete_xrec.rs`). 1864 reads every xRec this way: `Log.Add(Site, Rec, xRec)` hands
//! xRec to a Variant parameter, and `Fmt` reads `RecRef.Number`, `RecRef.Field(n)` and `Format(FieldRef.Value)`
//! (XRecWholeObjects.al:1268-1333). The cells call `Insert(true)` and `Delete(true)` on a record with no filters, no marks,
//! the primary key in ascending order and filter group 0 (Row_Fresh_InsertTrue :177, Row_Fresh_DeleteTrue :284). Served
//! when the xRec's view is that view ([`view_of_1864`]): the RecordRef takes the xRec's fields and the mark
//! [`XREC_OPERATION_REF`], under which only `Number`, `Field` and a FieldRef's `Value` run ([`ref_method_measured`]).
//!
//! (2) A procedure of the table called on the record variable in the statement right after its `Rename` (Row_Get_Rename
//! :660-686, `R.Rename('K9'); R.ReadX();` gives `P.X ... x=K1/OA/1/NC/OE`; Row_Mutate_TableProcInRename: a table procedure
//! that assigned xRec in the OnRename trigger leaves that image). Main gives the procedure the blank xRec of a plain call.
//! Served ([`Session::rename_rest_xrec`]) when the `Rename` was a statement of a `[Test]` method on a table outside
//! Microsoft's apps, and the call is the next statement of the same frame with no record method on the variable between:
//! the procedure's xRec holds the field values of the Rename's xRec as the operation left it. Every other call after a
//! Rename keeps main's blank xRec.
//!
//! Entry points: `refs.rs` `variant_record_into_ref` ([`gettable_xrec_copy`]), `records/by_value_view.rs`
//! `by_value_ref_runs` ([`ref_method_measured`]), the Rename arm of `op_inner.rs` ([`Session::renamed`]),
//! `nested_validate.rs` `table_proc_xrec` ([`Session::rename_rest_xrec`]).

use super::insert_delete_xrec::XREC_OF_INSERT_DELETE_CALL;
use crate::Session;
use crate::records::Rec;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::Signal;
use al_builtins::record_fields::Fields;
use al_builtins::value::{RecordState, Value};
use std::rc::Rc;

/// The `RecordState::unpinned_buffer` reason of a RecordRef that took a served extension trigger's xRec through a Variant
/// (clause (1) above).
pub(crate) const XREC_OPERATION_REF: &str = "a RecordRef that took the xRec of a table extension's insert or delete trigger: only RecordRef.Number, RecordRef.Field and FieldRef.Value are measured";

/// The views the insert and delete cells of 1864 call on: no filters (Row_Fresh_InsertTrue :177) or a `SetRange` with both
/// ends in filter group 0 (Row_FindSet_InsertTrue :802-816, main's filter facts `filters_as_measured`), no marks, not
/// MarkedOnly, the primary key, ascending, no field in descending order, the session company.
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

/// The copy `RecordRef.GetTable` of a Variant takes of `src` when `src` is a served extension trigger's xRec in the view of
/// [`view_of_1864`] (clause (1)), marked [`XREC_OPERATION_REF`]; `None` for every other record (main's answer). The read
/// passes flagged: the xRec's fields are main's served ones (`xrec-insert-delete-call`), their read through a RecordRef is
/// 1864's (`xrec-one-per-operation`).
pub(crate) fn gettable_xrec_copy(src: &Rec) -> Option<RecordState> {
    let s = src.borrow();
    if s.unpinned_buffer != Some(XREC_OF_INSERT_DELETE_CALL) || !view_of_1864(&s) {
        return None;
    }
    let mut copy = al_builtins::record_into_recordref::recordref_copy(&s);
    copy.version_entry.now_via(al_builtins::value::VersionVia::GetTable);
    copy.unpinned_buffer = Some(XREC_OPERATION_REF);
    super::insert_delete_xrec::served_xrec_read();
    assume(Assumption::XrecOnePerOperation);
    Some(copy)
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

/// What a `Rename` statement left for clause (2): the record handle, the frame depth and statement position of the
/// `Rename`, and the Rename's xRec.
pub(crate) struct RenameRest {
    handle: usize,
    depth: usize,
    pos: u32,
    xrec: Rec,
}

impl Session {
    /// The end of a successful `Rename` of `rec` (the Rename arm of `op_inner.rs`): keeps the Rename's xRec for the table
    /// procedure the next statement may call (clause (2)) when the Rename was a statement of AL code (`statement`) of a
    /// `[Test]` method on a table outside Microsoft's apps; else clears it. Answers what the arm returns.
    pub(crate) fn renamed(&mut self, rec: &Rec, xrec: &Rec, table: usize, statement: bool) -> Result<Value, Signal> {
        let objects = &self.engine.program.objects;
        let test_frame = self
            .frames
            .last()
            .zip(self.call_stack.last())
            .is_some_and(|(&o, f)| !f.event && self.is_test_method(o, f.routine));
        let own_table = !self.of_microsoft_app(objects[table].app);
        self.rename_rest = (statement && test_frame && own_table).then(|| RenameRest {
            handle: Rc::as_ptr(rec) as usize,
            depth: self.call_stack.len(),
            pos: self.call_stack.last().map_or(0, |f| f.pos),
            xrec: xrec.clone(),
        });
        Ok(Value::Boolean(true))
    }

    /// A record method other than the `Rename` itself on the record a `Rename` left its xRec on: the next statement no longer
    /// calls the procedure right after the Rename (clause (2)).
    pub(crate) fn note_rename_rest_method(&mut self, rec: &Rec) {
        if self
            .rename_rest
            .as_ref()
            .is_some_and(|r| r.handle == Rc::as_ptr(rec) as usize)
        {
            self.rename_rest = None;
        }
    }

    /// The field values a procedure of table `object` called on `rc` gets as its xRec under clause (2): the Rename's xRec when
    /// the call stands in the statement after the `Rename` of `rc` in the same frame. The statement positions of a routine
    /// are numbered in source order, so the next statement has the Rename's position plus one. `None`: main's answer.
    pub(crate) fn rename_rest_xrec(&mut self, object: usize, rc: &Rec) -> Option<Fields> {
        let rest = self.rename_rest.take()?;
        let next = self.call_stack.len() == rest.depth
            && self.call_stack.last().is_some_and(|f| f.pos == rest.pos + 1)
            && rest.handle == Rc::as_ptr(rc) as usize
            && rest.xrec.borrow().table as usize == object;
        if !next {
            return None;
        }
        assume(Assumption::XrecOnePerOperation);
        let fields = rest.xrec.borrow().fields.clone();
        Some(fields)
    }
}
