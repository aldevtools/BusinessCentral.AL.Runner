//! The xRec cells of corpus PR 1864 (record/xrec-whole/XRecWholeTests.al, open; assumption `xrec-one-per-operation`) that
//! main's xRec code refuses or answers with the blank xRec. Each served shape is one allowlist predicate here; every other
//! shape keeps main's answer. Main's gates (`insert_delete_xrec.rs`, `ext_trigger_xrec.rs`, `running_call_xrec.rs`) keep
//! their answers: this module only adds answers where they refuse or give the blank xRec of a plain call.
//!
//! (1) `RecordRef.GetTable` of a Variant that holds the xRec of a table extension's insert or delete trigger that main serves
//! ([`XREC_OF_INSERT_DELETE_CALL`], `insert_delete_xrec.rs`). 1864 reads every xRec this way: `Log.Add(Site, Rec, xRec)` hands
//! xRec to a Variant parameter, and `Fmt` reads `RecRef.Number`, `RecRef.Field(n)` and `Format(FieldRef.Value)`
//! (XRecWholeObjects.al:1268-1333). The cells call `Insert(true)` and `Delete(true)` on a record with no filters, no marks,
//! the primary key in ascending order and filter group 0 (Row_Fresh_InsertTrue :192, Row_Fresh_DeleteTrue :304). Served
//! when the xRec's view is that view ([`view_of_1864`]) and every measured call that runs is one `Insert` or `Delete`
//! statement (1864 has no `DeleteAll(true)` cell; `Session::only_statement_calls_run`): the RecordRef takes the xRec's fields and the mark
//! [`XREC_OPERATION_REF`], under which only `Number`, `Field` and a FieldRef's `Value` run ([`ref_method_measured`]).
//!
//! (2) A procedure of the table called on the record variable in the statement right after its `Rename` (Row_Get_Rename
//! :660-686, `R.Rename('K9'); R.ReadX();` gives `P.X ... x=K1/OA/1/NC/OE`; Row_Mutate_TableProcInRename: a table procedure
//! that assigned xRec in the OnRename trigger leaves that image). Main gives the procedure the blank xRec of a plain call.
//! Served ([`Session::rename_rest_xrec`]) when the `Rename` was a statement of a `[Test]` method on a table outside
//! Microsoft's apps, and the call runs in the expression statement right after it in the same statement list of the same
//! call ([`next_statement`]), with no record method on the variable between:
//! the procedure's xRec holds the field values of the Rename's xRec as the operation left it. Every other call after a
//! Rename keeps main's blank xRec.
//!
//! Entry points: `refs.rs` `variant_record_into_ref` ([`Session::gettable_xrec_copy`]), `records/by_value_view.rs`
//! `by_value_ref_runs` ([`ref_method_measured`]), the Rename arm of `op_inner.rs` ([`Session::renamed`]),
//! `nested_validate.rs` `table_proc_xrec` ([`Session::rename_rest_xrec`]).

use super::insert_delete_xrec::XREC_OF_INSERT_DELETE_CALL;
use crate::Session;
use crate::records::Rec;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::Signal;
use al_builtins::record_fields::Fields;
use al_builtins::value::{RecordState, Value};
use al_ir::Stmt;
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

/// What a `Rename` statement left for clause (2): the record handle, the call (serial) the `Rename` ran in, the position
/// of the statement after it in the same statement list, and the Rename's xRec.
pub(crate) struct RenameRest {
    handle: usize,
    serial: u64,
    next: u32,
    xrec: Rec,
}

/// The position of the statement right after statement `pos` in the same statement list of `body`, when both are
/// expression statements: the IR of a block is `[Pos(a), Expr(..), Pos(b), Expr(..), ..]`, one `Pos` before each
/// statement in source order (al-sema `lower/stmt.rs` `stmts_of` lowers a block's statements in order, and `stmt` gives
/// each one `[Pos, statement]`). `None` for every other layout (a compound statement on either side, the end of a list,
/// an `Assume` or `TddMark` between): main's answer.
fn next_statement(body: &[Stmt], pos: u32) -> Option<u32> {
    if let Some(i) = body.iter().position(|s| *s == Stmt::Pos(pos)) {
        return match body.get(i + 1..i + 4)? {
            [Stmt::Expr(_), Stmt::Pos(next), Stmt::Expr(_)] => Some(*next),
            _ => None,
        };
    }
    body.iter().find_map(|s| match s {
        Stmt::If(_, a, b) => next_statement(a, pos).or_else(|| next_statement(b, pos)),
        Stmt::While(_, b) | Stmt::Repeat(b, _) | Stmt::AssertError(b) => next_statement(b, pos),
        Stmt::For { body, .. } | Stmt::Foreach { body, .. } => next_statement(body, pos),
        Stmt::Case {
            branches, otherwise, ..
        } => branches
            .iter()
            .find_map(|(_, b)| next_statement(b, pos))
            .or_else(|| next_statement(otherwise, pos)),
        _ => None,
    })
}

impl Session {
    /// The copy `RecordRef.GetTable` of a Variant takes of `src` when `src` is a served extension trigger's xRec in the view
    /// of [`view_of_1864`] while only single `Insert` and `Delete` statements run (`only_statement_calls_run`: 1864 has no
    /// `DeleteAll(true)` cell, its one `DeleteAll` at XRecWholeTests.al:65-82 runs no trigger), marked
    /// [`XREC_OPERATION_REF`] (clause (1)); `None` for every other record (main's answer). The read passes flagged: the
    /// xRec's fields are main's served ones (`xrec-insert-delete-call`), their read through a RecordRef is 1864's
    /// (`xrec-one-per-operation`).
    pub(crate) fn gettable_xrec_copy(&self, src: &Rec) -> Option<RecordState> {
        let s = src.borrow();
        let served = s.unpinned_buffer == Some(XREC_OF_INSERT_DELETE_CALL) && view_of_1864(&s);
        if !(served && self.only_statement_calls_run()) {
            return None;
        }
        let mut copy = al_builtins::record_into_recordref::recordref_copy(&s);
        copy.version_entry.now_via(al_builtins::value::VersionVia::GetTable);
        copy.unpinned_buffer = Some(XREC_OPERATION_REF);
        super::insert_delete_xrec::served_xrec_read();
        assume(Assumption::XrecOnePerOperation);
        Some(copy)
    }

    /// The end of a successful `Rename` of `rec` (the Rename arm of `op_inner.rs`): keeps the Rename's xRec for the table
    /// procedure the next statement may call (clause (2)) when the Rename was a statement of AL code (`statement`) of a
    /// `[Test]` method on a table outside Microsoft's apps; else clears it. Answers what the arm returns.
    pub(crate) fn renamed(&mut self, rec: &Rec, xrec: &Rec, table: usize, statement: bool) -> Result<Value, Signal> {
        let objects = &self.engine.program.objects;
        let frame = self.frames.last().zip(self.call_stack.last());
        let test_frame = frame.filter(|&(&o, f)| !f.event && self.is_test_method(o, f.routine));
        let own_table = !self.of_microsoft_app(objects[table].app);
        let next = test_frame.filter(|_| statement && own_table).and_then(|(&o, f)| {
            Some((
                f.serial,
                next_statement(objects[o].routines[f.routine].body.stmts(), f.pos)?,
            ))
        });
        self.rename_rest = next.map(|(serial, next)| RenameRest {
            handle: Rc::as_ptr(rec) as usize,
            serial,
            next,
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
    /// the call runs in the statement [`next_statement`] found after the `Rename` of `rc`, in the same call (serial).
    /// `None`: main's answer.
    pub(crate) fn rename_rest_xrec(&mut self, object: usize, rc: &Rec) -> Option<Fields> {
        let rest = self.rename_rest.take()?;
        let next = self
            .call_stack
            .last()
            .is_some_and(|f| f.serial == rest.serial && f.pos == rest.next)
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
