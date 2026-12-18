//! Every `Insert`, `Delete`, `Modify`, `Rename` and `DeleteAll` row of a table that runs now, recorded once at the operation,
//! whether or not `write_call_xrec.rs` admitted it as a call. The nested statement gate
//! (`write_call_xrec.rs` `Session::nested_statement_miss`) reads this list to know that an operation of its table runs;
//! nothing is inferred from frames except a field's `OnValidate`, which is no operation.
//!
//! An operation with no admitted call (a filter, a whole write, a temporary record, an unmeasured frame) keeps main's answer,
//! and so does a statement of its table that runs inside it: an outer operation no call admitted has no cell for the
//! statement in its subscribers or triggers.

use crate::Session;
use crate::records::Rec;
use al_builtins::value::RecordState;
use std::cell::RefCell;
use std::rc::{Rc, Weak};

/// The operations of [`RunningOp`] still running (`Session::running_ops`), newest last.
pub(crate) type RunningOps = Rc<RefCell<Vec<Rc<RunningOp>>>>;

/// One running operation: the table and the record it runs on.
pub(crate) struct RunningOp {
    pub(crate) table: u32,
    pub(crate) rec: Weak<RefCell<RecordState>>,
}

impl RunningOp {
    /// The record handle the operation runs on, as `WriteCall::handle` names it.
    pub(crate) fn handle(&self) -> usize {
        self.rec.as_ptr() as usize
    }
}

/// An operation while it runs; its [`RunningOp`] leaves `Session::running_ops` when this is dropped.
pub(crate) struct RunningOpGuard {
    op: Rc<RunningOp>,
    ops: RunningOps,
}

impl Drop for RunningOpGuard {
    fn drop(&mut self) {
        self.ops.borrow_mut().retain(|o| !Rc::ptr_eq(o, &self.op));
    }
}

impl Session {
    /// Records the operation that now runs on `rec`: call it once per operation, after the gate that decides whether a call is
    /// admitted (the statement's own gate must not see itself) and keep the guard until the operation ends.
    pub(crate) fn begin_operation(&self, rec: &Rec) -> RunningOpGuard {
        let op = Rc::new(RunningOp {
            table: rec.borrow().table,
            rec: Rc::downgrade(rec),
        });
        self.running_ops.borrow_mut().push(op.clone());
        RunningOpGuard {
            op,
            ops: self.running_ops.clone(),
        }
    }
}
