//! What a guarded `Codeunit.Run` did with record variables that never set, released or marked again a mark, after a mark
//! was set inside it: the record methods and field writes the cells of corpus PR 1709 (errors/ConsistentGuardedRunPreviewArgs.al
//! at 9f6ebb6c3, codeunit 88480 "GRV OV Steps" :1350, cells `OV_<Path>_<Category>_<Table>_<Arm>` :3082-:6138) run on such a
//! variable between the marks and after the last `Consistent` (`GuardedBody::other_use`). `preview_args.rs` serves a run with
//! such uses only on the two paths the cells measure, and only when every use is one they measure.
//!
//! Entry points: `Session::note_other_method`, `note_other_write` (by `set_site.rs`), `note_stream_write` (by the builtin
//! prologue, `exec/run.rs`).

use crate::Session;
use crate::records::Rec;
use al_builtins::record_op::RecordOp;
use al_builtins::value::{RecordState, RtType, Value};
use std::cell::RefCell;
use std::collections::HashMap;
use std::rc::Weak;

/// What the variables that never mark did after the run's first mark, in rising order: a later variant outranks an earlier one.
#[derive(Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Debug, Default)]
pub(crate) enum OtherUse {
    /// Nothing.
    #[default]
    None,
    /// Only uses the cells measure.
    Measured,
    /// A use no cell measures.
    Unmeasured,
    /// A use of a kind the text of `guarded-run-consistent-preview-purchase` does not name, because it is not a record method
    /// or a field assignment: a write to an OutStream (it reaches a Blob buffer no cell measures), a record assignment,
    /// `RecordRef.SetTable`, `Evaluate` and a `var` argument's write-back (`BufferWrite`), a use a variable that sets or
    /// marks again a mark of a run that lifts by setter made before its own `Consistent(false)`: any use, or any but `Init()`
    /// for a mark of a table other than the lifted one (`OtherUses::of`, `OtherUses::only_init`), and a release of such a
    /// run's mark by another variable (`ConsistentMark::kept_unreleased`). The purchase entries refuse
    /// it on every path (`preview_args.rs`, `other_uses_served`); elsewhere it counts as `Unmeasured`.
    Unnamed,
}

impl OtherUse {
    fn and(self, next: OtherUse) -> OtherUse {
        self.max(next)
    }
}

/// The uses a guarded run noted, per variable: a variable that marks later in the run may have run record methods before its
/// first mark, which `Setters::of` judges when the run's marks pass through it (`OtherUses::except`).
#[derive(Clone, Debug, Default)]
pub(crate) struct OtherUses {
    /// Uses of no variable (a stream write).
    unnamed: OtherUse,
    /// By the address of the variable; the `Weak` keeps the allocation, so the address names no later variable.
    named: HashMap<usize, NamedUse>,
    /// A use of a kind the purchase text does not name (`OtherUse::Unnamed`: Evaluate, a record assignment, SetTable, a
    /// write-back) on the run's own record argument, whose other uses `arg_facts.rs` judges. Read only by the purchase
    /// entries (`preview_args.rs`); every other entry keeps main's answer, which leaves the argument's uses out.
    argument_unnamed: bool,
    /// A record method of a variable that never marks that neither the cells of corpus PR 1709 nor the write kinds of corpus
    /// PR 2125 (`probed_method`) run. Read only by the Post entry of `guarded-run-consistent-write-db` (`preview_args.rs`).
    unprobed: bool,
}

/// What one variable did: the highest kind, and whether every use was `Init()` (`OtherUses::only_init`).
#[derive(Clone, Debug)]
struct NamedUse {
    var: Weak<RefCell<RecordState>>,
    use_: OtherUse,
    only_init: bool,
}

impl OtherUses {
    fn note(&mut self, rec: Option<&Rec>, use_: OtherUse, init: bool, probed: bool) {
        self.unprobed |= !probed;
        match rec {
            None => self.unnamed = self.unnamed.and(use_),
            Some(rec) => {
                let entry = self
                    .named
                    .entry(std::rc::Rc::as_ptr(rec) as usize)
                    .or_insert_with(|| NamedUse {
                        var: std::rc::Rc::downgrade(rec),
                        use_: OtherUse::None,
                        only_init: true,
                    });
                entry.use_ = entry.use_.and(use_);
                entry.only_init &= init;
            }
        }
    }

    /// The uses of the variables at `vars` (`Weak::as_ptr` of a mark's setter) before their own marks, as the run noted them.
    pub(crate) fn of(&self, vars: &[*const RefCell<RecordState>]) -> OtherUse {
        self.named
            .values()
            .filter(|n| vars.contains(&n.var.as_ptr()))
            .fold(OtherUse::None, |u, n| u.and(n.use_))
    }

    /// Whether every use of the variables at `vars` before their own marks was `Init()` without an argument.
    pub(crate) fn only_init(&self, vars: &[*const RefCell<RecordState>]) -> bool {
        self.named
            .values()
            .filter(|n| vars.contains(&n.var.as_ptr()))
            .all(|n| n.only_init)
    }

    /// Whether a variable that never marks ran a record method no probe measured (`unprobed`).
    pub(crate) fn unprobed(&self) -> bool {
        self.unprobed
    }

    /// Whether the run's own record argument had a use of a kind the purchase text does not name (`argument_unnamed`).
    pub(crate) fn argument_unnamed(&self) -> bool {
        self.argument_unnamed
    }

    /// Every use, but those of the variables at `judged` (`Weak::as_ptr` of a mark's setter, or of its marker again).
    pub(crate) fn except(&self, judged: &[*const RefCell<RecordState>]) -> OtherUse {
        self.named
            .values()
            .filter(|n| !judged.contains(&n.var.as_ptr()))
            .fold(self.unnamed, |u, n| u.and(n.use_))
    }
}

/// How AL code wrote a field of a record buffer (`Session::note_write_after_consistent`).
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum BufferWrite {
    /// `Rec.Field := value` (`Store::Assign`), as the write, bulk and OnValidate steps do (`OpV` :1414-:1440,
    /// `GRV V` Name OnValidate `Upper := UpperCase(Name)` :328).
    FieldAssign,
    /// `Rec := OtherRec`: the buffer written whole by a record assignment.
    RecordAssign,
    /// A compound assignment, a `var` argument's write-back, `Evaluate` or `RecordRef.SetTable`.
    Other,
}

/// Whether the cells run `method` with these arguments on a variable that never marks (`OpV`, `OpU` :1379-:1910, `ofe-v`,
/// `ofe-u` :1357-:1366): read `Get`, `FindFirst`, `FindLast`, `Find('-')`, `FindSet()`, `Next()`, `IsEmpty`, `Count`;
/// filter `SetRange` with one or two values, `SetFilter`, `SetCurrentKey`, `FilterGroup(n)`, `Reset`; write `Init`,
/// `Insert(RunTrigger)`, `Insert()`, `Modify(RunTrigger)`, `Delete(RunTrigger)`; bulk `ModifyAll(Field, Value, RunTrigger)`,
/// `DeleteAll(RunTrigger)`; `Validate(Field, Value)`; `TestField(Field[, Value])`; `LockTable()`; `Copy(Rec)`,
/// `TransferFields(Rec)`; the RecordRef's `Modify()`; `FieldError(Field)`.
fn measured_method(method: RecordOp, args: &[Value]) -> bool {
    use RecordOp as R;
    let n = args.len();
    match method {
        R::Get => true,
        R::FindFirst | R::FindLast | R::FindSet | R::Next | R::IsEmpty | R::Count | R::Reset | R::Init => n == 0,
        R::LockTable => n == 0,
        R::Find => matches!(args, [Value::Text(t)] if t.as_str() == "-"),
        R::SetRange => n == 2 || n == 3,
        R::SetFilter => n >= 2,
        R::SetCurrentKey | R::FieldError | R::Copy | R::TransferFields | R::Delete | R::DeleteAll => n == 1,
        R::FilterGroup => n == 1,
        R::Insert | R::Modify => n <= 1,
        R::ModifyAll => n == 3,
        R::Validate => n == 2,
        R::TestField => n == 1 || n == 2,
        _ => false,
    }
}

/// Whether a record method is one the cells of corpus PR 2125 (errors/ConsistentGuardedRunWriteDb.al, codeunit "GWM Tests",
/// `WM_Post_<kind>_<holder><table>_HeldErr`, the steps of "GWM Ops L") run on a variable that never marks, with the argument
/// shape they run it: the kinds `None`, `mall`, `mallt`, `mallu`, `dall`, `dallt`, `dallu`, `imd` and `tmp`. `Rename` (`ren`,
/// `tmp`) is not named: its key write reaches the buffer as a write-back (`BufferWrite::Other`), a use no cell of the Post
/// arm is served for. A method only `measured_method` names is pinned on another run end, so the Post arm refuses it.
fn probed_method(method: RecordOp, args: &[Value]) -> bool {
    use RecordOp as R;
    let trigger = matches!(args, [Value::Boolean(true)]);
    match method {
        R::Reset | R::Count | R::FindFirst | R::FindSet | R::Next | R::Init => args.is_empty(),
        R::Get => args.len() == 1,
        R::SetRange => args.len() == 2,
        R::Insert | R::Modify | R::Delete => trigger,
        R::DeleteAll => args.is_empty() || trigger,
        R::ModifyAll => args.len() == 2 || matches!(args, [_, _, Value::Boolean(true)]),
        _ => false,
    }
}

/// A routine's parameter slots and its declared locals (`Routine::locals` holds the parameters first).
fn params_and_locals(routine: &al_ir::Routine) -> (&[al_ir::Slot], &[al_ir::Slot]) {
    routine.locals.split_at(routine.params.min(routine.locals.len()))
}

impl Session {
    /// The record method `method` of `rec`, a variable that set, released and marked again no mark, ended inside a guarded
    /// run (`note_method_after_consistent`).
    pub(super) fn note_other_method(&mut self, method: RecordOp, rec: &Rec, args: &[Value]) {
        let measured = measured_method(method, args);
        self.note_other_use(
            rec,
            measured,
            method == RecordOp::Init && args.is_empty(),
            probed_method(method, args),
        );
    }

    /// AL code wrote the buffer of `rec`, a variable that set, released and marked again no mark, inside a guarded run
    /// (`note_write_after_consistent`).
    pub(super) fn note_other_write(&mut self, rec: &Rec, write: BufferWrite) {
        match write {
            // A buffer write that reaches no database row: no cell of the Post arm runs it after the first mark.
            BufferWrite::FieldAssign => self.note_other_use(rec, true, false, false),
            // Write kinds the text of `guarded-run-consistent-preview-purchase` does not name: no cell measures them.
            BufferWrite::RecordAssign | BufferWrite::Other => {
                self.note_use_in_window(Some(rec), OtherUse::Unnamed, false, false)
            }
        }
    }

    /// A builtin with an OutStream operand (`OutStream.Write`, `WriteText`, `CopyStream` and every other) runs inside a guarded
    /// run: a stream write reaches a Blob buffer whose record no cell measures (a stream made on a Blob field before a mark
    /// writes that field after it with no write site of the record), so after the run's first mark it is a use no cell
    /// measures (`OtherUse::Unnamed`).
    #[inline]
    pub(crate) fn note_stream_write(&mut self, recv: Option<&Value>, values: &[Value]) {
        if self.tx.guarded_bodies.is_empty() {
            return;
        }
        let stream = |v: &Value| matches!(v, Value::Library(al_builtins::library_kind::LibraryKind::OutStream, _));
        if recv.is_some_and(stream) || values.iter().any(stream) {
            self.note_use_in_window(None, OtherUse::Unnamed, false, false);
        }
    }

    /// A use no cell of corpus PR 2125 runs on a variable: an IsolatedStorage write (`Set`, `SetEncrypted`, `Delete`), a
    /// NumberSequence write (`Insert`, `Next`, `Range`, `Restart`, `Delete`) or a RecordRef's record method. It marks every
    /// running guarded run `unprobed`, also before its first mark, so the Post entry of `guarded-run-consistent-write-db`
    /// refuses it; every other entry keeps main's answer.
    pub(crate) fn note_unprobed_use(&mut self) {
        for body in &mut self.tx.guarded_bodies {
            body.other_uses.unprobed = true;
        }
    }

    /// One use of `rec`, measured by its kind (`kind_measured`) when the variable is a database record that is a local of
    /// a codeunit procedure, handed on only through `var` parameters of codeunit procedures and the triggers of its table
    /// (`local_variable`).
    fn note_other_use(&mut self, rec: &Rec, kind_measured: bool, init: bool, probed: bool) {
        let use_ = {
            let r = rec.borrow();
            if kind_measured && !r.temporary && self.local_variable(r.table) {
                OtherUse::Measured
            } else {
                OtherUse::Unmeasured
            }
        };
        self.note_use_in_window(Some(rec), use_, init, probed);
    }

    /// Every running guarded run in which a mark was set (a mark of the open transaction, or one it saw lifted) notes `use_`
    /// and who made it (`note_use_frames`); a use of the run's own record argument (`at`) is left to `arg_facts.rs`, which
    /// judges what the use did to the argument, not who made it: only the frames are noted, and a use of a kind the purchase
    /// text does not name (`OtherUses::argument_unnamed`).
    fn note_use_in_window(&mut self, rec: Option<&Rec>, use_: OtherUse, init: bool, probed: bool) {
        let marked = !self.tx.open.inconsistent.is_empty();
        let at = rec.map(|r| std::rc::Rc::as_ptr(r) as usize);
        let mut noted = false;
        for body in &mut self.tx.guarded_bodies {
            let argument = at.is_some() && at == body.arg_address();
            if !argument {
                // `unprobed` reads the whole run, before its first mark too (the cells write there, step `p`); a variable of
                // the argument's own table is in no cell.
                let own_table = rec.is_some_and(|r| body.arg_table() == Some(r.borrow().table));
                body.other_uses.unprobed |= !probed || own_table;
            }
            if marked || !body.lifted.is_empty() {
                if !argument {
                    body.other_uses.note(rec, use_, init, probed);
                } else if use_ == OtherUse::Unnamed {
                    body.other_uses.argument_unnamed = true;
                }
                noted = true;
            }
        }
        if noted {
            self.note_use_frames();
        }
    }

    /// Whether the variable of the table with object index `table` that a record method or a write just reached is, as in
    /// the cells, a declared local of a codeunit procedure (`GRV Steps.DoSteps` :704-:721, its `ferr` step :766-:770) or
    /// such a local handed on by `var` parameters of codeunit procedures (`GRV OV Steps.DoStep` :1352 to `OpV` :1379), the
    /// innermost frame possibly a trigger of that table on its own Rec (Name OnValidate, OnInsert, OnModify, OnDelete of
    /// `GRV V` :324-:362): from the innermost frame down, a trigger of the table declaring no variable of it, then
    /// codeunit procedures (not triggers, of codeunits without a TableNo Rec) declaring parameters of the table and no local
    /// of it, then one declaring locals of it and no parameter of it; none of those objects declares a global or an array of
    /// the table. A global of a codeunit (a posting codeunit's entry record, a holder's `W`) and every other path is not.
    fn local_variable(&self, table: u32) -> bool {
        if self.call_stack.len() != self.frames.len() {
            return false;
        }
        let objects = &self.engine.program.objects;
        let is_table = |s: &al_ir::Slot| matches!(s.ty, RtType::Record(t, _) if t == table);
        let is_array =
            |s: &al_ir::Slot| matches!(&s.ty, RtType::Array(_, e) if matches!(**e, RtType::Record(t, _) if t == table));
        let count = |slots: &[al_ir::Slot], is: &dyn Fn(&al_ir::Slot) -> bool| slots.iter().filter(|s| is(s)).count();
        for (depth, (&object_at, call)) in self.frames.iter().zip(&self.call_stack).enumerate().rev() {
            let object = &objects[object_at];
            let routine = &object.routines[call.routine];
            let (params, locals) = params_and_locals(routine);
            let own_rec = |i: usize| object.rec_slot == Some(i);
            let globals = object
                .globals
                .iter()
                .enumerate()
                .filter(|(i, s)| !own_rec(*i) && is_table(s))
                .count();
            let arrays = count(&routine.locals, &is_array) + count(&object.globals, &is_array);
            if call.event || globals + arrays > 0 {
                return false;
            }
            let (p, l) = (count(params, &is_table), count(locals, &is_table));
            let procedure = object.kind == al_ir::ObjKind::Codeunit && !routine.is_trigger && object.rec_slot.is_none();
            let own_trigger = object.kind == al_ir::ObjKind::Table
                && object_at == table as usize
                && routine.is_trigger
                && depth + 1 == self.frames.len();
            match (procedure, own_trigger, p, l) {
                (true, _, 0, 1..) => return true,
                (true, _, 1.., 0) | (_, true, 0, 0) => continue,
                _ => return false,
            }
        }
        false
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_use_no_cell_measures_outranks_a_measured_one() {
        let u = OtherUse::None.and(OtherUse::Measured);
        assert_eq!(u, OtherUse::Measured);
        assert_eq!(u.and(OtherUse::Unmeasured), OtherUse::Unmeasured);
        assert_eq!(OtherUse::Unmeasured.and(OtherUse::Measured), OtherUse::Unmeasured);
        assert_eq!(OtherUse::Unmeasured.and(OtherUse::Unnamed), OtherUse::Unnamed);
        assert_eq!(OtherUse::Unnamed.and(OtherUse::Unmeasured), OtherUse::Unnamed);
    }

    #[test]
    fn only_the_argument_shapes_of_the_cells_are_measured() {
        let t = |s: &str| Value::Text(s.into());
        assert!(measured_method(RecordOp::Find, &[t("-")]));
        assert!(!measured_method(RecordOp::Find, &[t("=")]));
        assert!(measured_method(RecordOp::FindSet, &[]));
        assert!(!measured_method(RecordOp::FindSet, &[Value::Boolean(true)]));
        assert!(!measured_method(RecordOp::SetRange, &[Value::Integer(1)]));
        assert!(!measured_method(RecordOp::CalcFields, &[Value::Integer(1)]));
        assert!(!measured_method(RecordOp::SetLoadFields, &[Value::Integer(1)]));
        assert!(!measured_method(RecordOp::Rename, &[Value::Integer(1)]));
        assert!(!measured_method(RecordOp::Delete, &[]));
    }

    #[test]
    fn the_write_kinds_of_corpus_pr_2125_are_probed_and_the_rest_is_not() {
        let t = |s: &str| Value::Text(s.into());
        assert!(probed_method(RecordOp::ModifyAll, &[Value::Integer(1), t("x")]));
        assert!(probed_method(RecordOp::DeleteAll, &[]));
        assert!(!probed_method(RecordOp::Rename, &[Value::Integer(1)]));
        assert!(!probed_method(RecordOp::CalcFields, &[Value::Integer(1)]));
        assert!(!probed_method(RecordOp::ModifyAll, &[Value::Integer(1)]));
        assert!(probed_method(RecordOp::Insert, &[Value::Boolean(true)]));
        assert!(!probed_method(RecordOp::Insert, &[]));
        assert!(!probed_method(RecordOp::Modify, &[Value::Boolean(false)]));
        // Measured on another run end (corpus PR 1709), by no cell of corpus PR 2125.
        assert!(!probed_method(RecordOp::Validate, &[Value::Integer(1), t("x")]));
        assert!(!probed_method(RecordOp::TransferFields, &[Value::Null]));
        assert!(!probed_method(RecordOp::SetFilter, &[Value::Integer(1), t("x")]));
    }

    #[test]
    fn a_use_the_cells_do_not_run_marks_the_run_unprobed() {
        let mut uses = OtherUses::default();
        uses.note(None, OtherUse::Measured, false, true);
        assert!(!uses.unprobed());
        uses.note(None, OtherUse::Measured, false, false);
        assert!(uses.unprobed());
    }
}
