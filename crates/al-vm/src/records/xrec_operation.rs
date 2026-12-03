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
//! (3) xRec in a table extension's insert or delete trigger after the table's own `OnInsert` or `OnDelete` wrote a field of
//! its xRec. BC hands the triggers after it the xRec as the own trigger left it (1876 Kept_Insert_ThenTriggerWrites :1630,
//! `E.I` and `E.AI x=A/NA/1/TW`; Kept_Delete_ThenTriggerWrites :1688, `E.D` and `E.AD x=A/OA/1/TW`; the write is
//! XRecGapsObjects.al:30-48 `xRec.FldC := 'TW'`). Main's rule ends the served xRec there and gives those triggers its
//! refusing blank xRec. Served ([`Session::own_trigger_write_served`]) only in the cells' shape, every fact by equality: a
//! single `Insert(true)` or `Delete(true)` statement of a `[Test]` method that `insert_delete_xrec.rs` measures, the own
//! trigger got the call's xRec, a normal record of the session company with no filters, no marks, the primary key in
//! ascending order; a table outside Microsoft's apps with one table extension in the table's app that declares the six
//! insert and delete triggers, and one bound manual subscriber on each of the call's two table events (XRecGapsObjects.al
//! :63-115, :642-680); the own trigger names xRec only in field reads, field assignments and by-value call arguments, no
//! procedure of the table names it, and the trigger left xRec's view as it got it with exactly one Code field outside the
//! primary key changed. The later extension triggers get those fields with the mark [`XREC_AFTER_OWN_TRIGGER_WRITE`], which
//! every reader treats as main's refusing mark (`ext_trigger_xrec.rs` `unmeasured_trigger_xrec`) except the cells' read:
//! `RecordRef.GetTable` of a Variant that holds it ([`Session::gettable_xrec_copy`]), while an extension trigger whose xRec
//! holds those values runs (the cells read it in `E.I`, `E.AI`, `E.D` and `E.AD`; a copy read after the operation is not
//! measured and keeps main's refusal). The served xRec ends when an extension trigger leaves it changed.
//!
//! Entry points: `refs.rs` `variant_record_into_ref` ([`Session::gettable_xrec_copy`]), `records/by_value_view.rs`
//! `by_value_ref_runs` ([`ref_method_measured`]), `insert_delete_xrec.rs` `run_insert_delete_ext_trigger`
//! ([`XrecOperation::note_delete_all_row_xrec`]), the Rename arm of `op_inner.rs` ([`Session::renamed`]),
//! `nested_validate.rs` `table_proc_xrec` ([`Session::rename_rest_xrec`]), `interp.rs` after a plain table procedure call
//! ([`Session::left_rename_rest_call`]), `insert_delete_xrec.rs` `run_insert_delete_table_trigger`
//! ([`Session::own_trigger_write_served`]).

use super::XrecView;
use super::insert_delete_xrec::XREC_OF_INSERT_DELETE_CALL;
use crate::Session;
use crate::records::Rec;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::Signal;
use al_builtins::record_fields::Fields;
use al_builtins::value::{RecordState, RtType, Value};
use al_ir::{Arg, Expr, Place};
use std::cell::RefCell;
use std::rc::{Rc, Weak};

/// The `RecordState::unpinned_buffer` reason of a RecordRef that took a served extension trigger's xRec through a Variant
/// (clause (1) above).
pub(crate) const XREC_OPERATION_REF: &str = "a RecordRef that took the xRec of a table extension's insert or delete trigger: only RecordRef.Number, RecordRef.Field and FieldRef.Value are measured";

/// The `RecordState::unpinned_buffer` reason of xRec in a table extension's insert or delete trigger after the table's own
/// trigger wrote a field of its xRec (clause (3) above). Every reader treats it as `ext_trigger_xrec.rs`
/// `XREC_OF_EXT_INSERT_DELETE_TRIGGER` but [`Session::gettable_xrec_copy`].
pub(crate) const XREC_AFTER_OWN_TRIGGER_WRITE: &str = "xRec in a table extension's insert or delete trigger after the table's own trigger wrote it: only RecordRef.GetTable of a Variant that holds it is measured";

/// The six table extension triggers the extension of 1876's Kept Row table declares among its insert and delete triggers
/// (XRecGapsObjects.al:63-115).
const KEPT_ROW_EXT_TRIGGERS: [&str; 6] = [
    "OnBeforeInsert",
    "OnInsert",
    "OnAfterInsert",
    "OnBeforeDelete",
    "OnDelete",
    "OnAfterDelete",
];

/// The facts of a measured `Insert(true)` or `Delete(true)` call (`insert_delete_xrec.rs`) at the end of the table's own
/// `OnInsert` or `OnDelete` that changed its xRec (clause (3)).
pub(super) struct OwnTriggerWrite<'a> {
    /// The table object and the routine of its trigger that ran.
    pub(super) table: usize,
    pub(super) trigger: usize,
    /// The two table events the call raises (`insert_delete_xrec.rs` `CallKind::events`).
    pub(super) events: [&'static str; 2],
    /// `Session::call_stack` length at the call.
    pub(super) depth: usize,
    /// The call is one `Insert(true)` or `Delete(true)` statement (no row of a `DeleteAll`) on a table outside Microsoft's apps,
    /// and the trigger got the call's xRec.
    pub(super) served: bool,
    /// The xRec the trigger got (its fields and view) and left, and Rec.
    pub(super) got: (&'a [Value], &'a XrecView),
    pub(super) left: &'a RecordState,
    pub(super) rec: &'a RecordState,
}

/// Whether the record of a call has the view of the cells of clause (3): a normal record of the session company with no
/// filters, filter group 0, no marks, not MarkedOnly, the primary key in ascending order (Kept_Insert_ThenTriggerWrites
/// :1630-1645 `R.Init` .. `R.Insert(true)`, Kept_Delete_ThenTriggerWrites :1688-1701 `R.Get('A')` .. `R.Delete(true)`).
fn view_of_kept_cells(r: &RecordState) -> bool {
    !r.temporary && r.filters.is_empty() && view_of_1864(r)
}

/// Whether the routine `trigger` of table object `table` names its xRec only in field reads, field assignments and Variant
/// arguments by value of a call (`Log.Site('T.I', Rec, xRec)` and `xRec.FldC := 'TW'`, XRecGapsObjects.al:30-48), and calls
/// only procedures of other objects with every argument by value: no whole-record assignment, loop variable, `var` argument,
/// method receiver, other use or call of a table procedure (which would share the xRec), so a field assignment is its only
/// write.
fn writes_xrec_fields_only(program: &al_ir::Program, table: usize, trigger: usize) -> bool {
    let o = &program.objects[table];
    let Some(slot) = o.xrec_slot else {
        return false;
    };
    let whole = |p: &Place| matches!(p, Place::Global(g) if *g == slot);
    let body = o.routines[trigger].body.stmts();
    if !crate::effects::stmts_keep_local(body, &whole) {
        return false;
    }
    let (mut loads, mut by_value, mut other) = (0usize, 0usize, false);
    al_ir::types::for_each_expr_post(body, &mut |x| {
        match x {
            Expr::Load(p) if whole(p) => loads += 1,
            Expr::Load(Place::Field(p, _)) if whole(p) => {}
            Expr::Call { object, args, .. } => {
                other |= *object == table || args.iter().any(|a| matches!(a, Arg::Ref(_)));
                by_value += args
                    .iter()
                    .filter(|a| matches!(a, Arg::Value(Expr::Convert(RtType::Variant, v)) if matches!(&**v, Expr::Load(p) if whole(p))))
                    .count();
            }
            _ => {}
        }
        let read = matches!(x, Expr::Load(p) if whole(p) || matches!(p, Place::Field(q, _) if whole(q)));
        other |= !read && crate::pages::validate_xrec::expr_names_xrec(x, Some(slot), None);
    });
    !other && loads == by_value
}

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

/// The state of this module in a session.
#[derive(Default)]
pub(crate) struct XrecOperation {
    rename_slots: Vec<RenameSlot>,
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

impl Session {
    /// The copy `RecordRef.GetTable` of a Variant takes of `src` when `src` is a served extension trigger's xRec in the view
    /// of [`view_of_1864`] and no `DeleteAll(true)` row got a served xRec in the session, marked [`XREC_OPERATION_REF`]
    /// (clause (1)); `None` for every other record (main's answer). The read passes flagged: the xRec's fields are main's
    /// served ones (`xrec-insert-delete-call`), their read through a kept Variant and a RecordRef is 1864's and 1876's
    /// (`xrec-one-per-operation`).
    pub(crate) fn gettable_xrec_copy(&self, src: &Rec) -> Option<RecordState> {
        let s = src.borrow();
        let marked = match s.unpinned_buffer {
            Some(w) if w == XREC_OF_INSERT_DELETE_CALL => true,
            Some(w) if w == XREC_AFTER_OWN_TRIGGER_WRITE => self.own_write_running(&s.fields),
            _ => false,
        };
        let served = marked && view_of_1864(&s);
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

    /// Whether the table's own trigger of a measured call left the write of clause (3) on its xRec (`w`), in the cells' shape:
    /// then the extension triggers after it get `w.left`'s fields (`insert_delete_xrec.rs` `run_insert_delete_ext_trigger`).
    pub(super) fn own_trigger_write_served(&self, w: &OwnTriggerWrite<'_>) -> bool {
        let objects = &self.engine.program.objects;
        let Some(def) = objects[w.table].id.and_then(|id| self.table_def(id)) else {
            return false;
        };
        let changed: Vec<usize> = (0..def.fields.len())
            .filter(|&i| !matches!((w.left.fields.get(i), w.got.0.get(i)), (Some(a), Some(b)) if a.identical(b)))
            .collect();
        let one_code_field = matches!(changed.as_slice(), [i] if !def.keys[0].contains(i)
            && def.fields[*i].id < 2_000_000_000
            && matches!(def.fields[*i].ty, RtType::Code(_)));
        let d = w.depth;
        let from_test = d > 0
            && !self.call_stack[d - 1].event
            && self.is_test_method(self.frames[d - 1], self.call_stack[d - 1].routine);
        let exts = objects[w.table].table.as_ref().map_or(&[][..], |s| &s.extensions[..]);
        let layout = matches!(exts, [e] if objects[*e].app == objects[w.table].app
            && KEPT_ROW_EXT_TRIGGERS.iter().all(|n| objects[*e].routines.iter()
                .any(|r| r.is_trigger && r.field.is_none() && r.name.eq_ignore_ascii_case(n))));
        let subscribers = w.events.iter().all(|e| {
            matches!(self.engine.events.subscribers_at(w.table, e).map(Vec::as_slice),
                Some([s]) if s.manual && self.is_bound_object(s.object))
        });
        w.served
            && from_test
            && view_of_kept_cells(w.rec)
            && layout
            && subscribers
            && XrecView::of(w.left).same(w.got.1)
            && one_code_field
            && writes_xrec_fields_only(&self.engine.program, w.table, w.trigger)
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
