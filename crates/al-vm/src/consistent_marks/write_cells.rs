//! Whether a guarded `Codeunit.Run` used variables that never mark only as the database write cells of corpus PR 2125 do
//! (errors/ConsistentGuardedRunWriteDb.al, codeunit "GWM Tests", `WM_Post_<kind>_<holder><table>_HeldErr`, the steps of
//! "GWM Ops L" and "GWM Deep"), from the start of the run to its end: the cells write before the first mark too (step `p`).
//! Read only by the Post entry of `guarded-run-consistent-write-db` (`preview_args.rs`).
//!
//! Entry points: `Session::note_write_cell_method` (every record method AL code calls, by `record_op_of_al`),
//! `note_write_cell_use` (a buffer write of such a variable, by `other_vars.rs`), `Session::note_outside_write_cells` (every other use no cell runs), `WriteCells::only`.

use super::ConsistentMark;
use super::other_vars::{plain_procedure, table_slots};
use crate::Session;
use crate::records::{Rec, declared_view};
use al_builtins::record_op::RecordOp;
use al_builtins::value::{RecordState, Value};
use std::cell::RefCell;
use std::collections::HashMap;
use std::rc::{Rc, Weak};

/// What a guarded run's variables that had not marked did, against the cells.
#[derive(Debug, Default)]
pub(crate) struct WriteCells {
    /// A use no cell runs.
    outside: bool,
    /// The variables that ran a method of the cells, by address; the `Weak` keeps the allocation, so the address names no
    /// later variable. Empty once `outside` is set.
    users: HashMap<usize, Weak<RefCell<RecordState>>>,
}

impl WriteCells {
    fn leave(&mut self) {
        self.outside = true;
        self.users = HashMap::new();
    }

    /// Every use was one the cells run, and none was made by a variable that set one of `marks` later: the variable that
    /// marks in the cells ("GWM GL Post".Mark) runs nothing but `Consistent`.
    pub(crate) fn only(&self, marks: &[ConsistentMark]) -> bool {
        let marker_used = |m: &ConsistentMark| m.markers().any(|at| self.users.contains_key(&(at as usize)));
        !self.outside && !marks.iter().any(marker_used)
    }
}

/// Whether the cells of the kinds `mall`, `mallt`, `mallu`, `dall`, `dallt` and `dallu` run `method` with these argument
/// shapes, or `Get` with a key value (the kinds `ren` and `imd`, whose other steps the entry does not serve). The cells
/// filter on the primary key, `key` (the position of its one field).
fn cell_method(method: RecordOp, args: &[Value], key: Option<usize>) -> bool {
    use RecordOp as R;
    match method {
        R::Reset | R::FindFirst => args.is_empty(),
        R::Get => args.len() == 1,
        R::SetRange => matches!(args, [Value::Integer(f), _] if usize::try_from(*f).ok() == key && key.is_some()),
        R::DeleteAll => matches!(args, [] | [Value::Boolean(true)]),
        R::ModifyAll => matches!(args, [_, _] | [_, _, Value::Boolean(true)]),
        _ => false,
    }
}

impl Session {
    /// AL code calls the record method `method` of `rec` (`record_op_of_al`; the Modify the runner does for each row of a
    /// ModifyAll is no call of AL). `Consistent` is judged by the marks, not here.
    #[inline]
    pub(crate) fn note_write_cell_method(&mut self, method: RecordOp, rec: &Rec, args: &[Value]) {
        if !self.tx.guarded_bodies.is_empty() && method != RecordOp::Consistent {
            self.judge_write_cell_method(method, rec, args);
        }
    }

    #[cold]
    fn judge_write_cell_method(&mut self, method: RecordOp, rec: &Rec, args: &[Value]) {
        let (table, temporary) = {
            let r = rec.borrow();
            (r.table, r.temporary)
        };
        // Every cell counts the argument's rows through a RecordRef ("GWM Mode".Describe, which "GWM Inner Post" calls) and
        // the rows of a holder's variable: `Count()` writes no row and no buffer, so who counts is no fact of the cells.
        if method == RecordOp::Count && args.is_empty() && !temporary {
            return;
        }
        let key = match self.table(rec) {
            Ok(t) => match t.keys.first().map(Vec::as_slice) {
                Some(&[field]) => Some(field),
                _ => None,
            },
            Err(_) => None,
        };
        // The written tables of the cells have a one-field primary key.
        let in_cells = cell_method(method, args, key) && key.is_some() && !temporary && self.cell_holder(table);
        self.note_write_cell_use(rec, in_cells);
    }

    /// One use of `rec`, a variable that has not marked: one the cells run (`in_cells`), or not. The run's own record argument
    /// is left to `arg_facts.rs`; another variable of the argument's table is in no cell. At its first use in a run the
    /// variable holds no filter and the view of a declared variable (`declared_view`: no mark, filter group 0, the primary
    /// key): every cell's variable starts so, and one older than the run may hold more.
    pub(super) fn note_write_cell_use(&mut self, rec: &Rec, in_cells: bool) {
        let (table, unused) = {
            let r = rec.borrow();
            (r.table, declared_view(&r) && r.filters.is_empty())
        };
        let at = Rc::as_ptr(rec) as usize;
        for body in &mut self.tx.guarded_bodies {
            if body.arg_address() == Some(at) {
                continue;
            }
            let first_use_of_a_set_view = !unused && !body.write_cells.users.contains_key(&at);
            if !in_cells || first_use_of_a_set_view || body.arg_table() == Some(table) {
                body.write_cells.leave();
            } else if !body.write_cells.outside {
                body.write_cells.users.entry(at).or_insert_with(|| Rc::downgrade(rec));
            }
        }
    }

    /// A use no cell runs that names no variable, or whoever made it: a stream write, an IsolatedStorage or NumberSequence write, a RecordRef's record
    /// method, a record method that raised. Every running guarded run notes it; only the Post entry reads it.
    pub(crate) fn note_outside_write_cells(&mut self) {
        for body in &mut self.tx.guarded_bodies {
            body.write_cells.leave();
        }
    }

    /// Whether the innermost frame is a procedure of a codeunit without a TableNo Rec that reaches a variable of the table
    /// with object index `table` as the cells' holders do: its own local ("GWM Ops L") or a global of its codeunit ("GWM
    /// Deep"), not a parameter and not an array element. Not a `SingleInstance` codeunit: no cell has one as holder.
    fn cell_holder(&self, table: u32) -> bool {
        let (Some(&object_at), Some(call)) = (self.frames.last(), self.call_stack.last()) else {
            return false;
        };
        let object = &self.engine.program.objects[object_at];
        let routine = &object.routines[call.routine];
        let slots = table_slots(object, routine, table);
        plain_procedure(object, routine)
            && !self.engine.object_facts[object_at].single_instance
            && !call.event
            && slots.params == 0
            && slots.arrays == 0
            && slots.locals + slots.globals > 0
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn only_the_method_shapes_of_the_write_cells_are_served() {
        let (field, yes, no) = (Value::Integer(2), Value::Boolean(true), Value::Boolean(false));
        let served = |method, args: &[Value]| cell_method(method, args, Some(2));
        assert!(served(RecordOp::ModifyAll, &[field.clone(), field.clone()]));
        assert!(served(
            RecordOp::ModifyAll,
            &[field.clone(), field.clone(), yes.clone()]
        ));
        assert!(!served(
            RecordOp::ModifyAll,
            &[field.clone(), field.clone(), no.clone()]
        ));
        assert!(served(RecordOp::DeleteAll, &[]));
        assert!(served(RecordOp::DeleteAll, std::slice::from_ref(&yes)));
        assert!(!served(RecordOp::DeleteAll, std::slice::from_ref(&no)));
        // SetRange: on the one primary key field only.
        assert!(served(RecordOp::SetRange, &[field.clone(), no.clone()]));
        assert!(!served(RecordOp::SetRange, &[Value::Integer(3), no.clone()]));
        assert!(!cell_method(RecordOp::SetRange, &[field.clone(), no], None));
        // Kinds whose cells also assign fields or rename, and methods only corpus PR 1709 runs (another run end).
        for (method, args) in [
            (RecordOp::Rename, vec![field.clone()]),
            (RecordOp::Insert, vec![yes.clone()]),
            (RecordOp::Modify, vec![yes.clone()]),
            (RecordOp::Delete, vec![yes]),
            (RecordOp::Validate, vec![field.clone(), field.clone()]),
            (RecordOp::SetFilter, vec![field.clone(), field]),
        ] {
            assert!(!served(method, &args), "{method:?}");
        }
    }

    #[test]
    fn one_use_outside_the_cells_is_kept_for_the_whole_run() {
        let mut cells = WriteCells::default();
        assert!(cells.only(&[]));
        cells.leave();
        assert!(!cells.only(&[]));
    }
}
