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
use al_builtins::record_op::RecordOp;
use al_builtins::value::{RecordState, Value};
use std::cell::RefCell;
use std::rc::{Rc, Weak};

/// The operations of [`RunningOp`] still running (`Session::running_ops`), newest last.
pub(crate) type RunningOps = Rc<RefCell<Vec<Rc<RunningOp>>>>;

/// One running operation: the table, the record it runs on, the frame depth it started at and the row it started on.
pub(crate) struct RunningOp {
    pub(crate) table: u32,
    pub(crate) rec: Weak<RefCell<RecordState>>,
    /// `Session::frames.len()` when the operation began: a statement's own gate runs at this depth, every statement of its
    /// triggers and subscribers runs deeper.
    pub(crate) depth: usize,
    /// The primary key and the company of the buffer when the operation began (an AutoIncrement key comes later and is read
    /// from the buffer); `None` for a `DeleteAll`, which has no one row.
    pub(crate) start_row: Option<(Vec<Value>, Option<String>)>,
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
    /// [`Self::begin_operation`] for `method`, which is one of the operations (`None` for any other method). The one call of
    /// `record_op_inner`, the entry every Insert, Modify, Rename, Delete and DeleteAll passes.
    pub(crate) fn begin_operation_of(&self, method: RecordOp, rec: &Rec) -> Option<RunningOpGuard> {
        matches!(
            method,
            RecordOp::Insert | RecordOp::Modify | RecordOp::Rename | RecordOp::Delete | RecordOp::DeleteAll
        )
        .then(|| self.begin_operation(rec, method != RecordOp::DeleteAll))
    }

    /// Records the operation that now runs on `rec`, once, at the entry every `Insert`, `Modify`, `Rename`, `Delete` and
    /// `DeleteAll` passes (`record_op_inner`), before any check, event or trigger. Keep the guard until the operation ends.
    /// A statement's own gate (`write_call_xrec.rs`) skips the operations of its own depth, so it does not see itself.
    fn begin_operation(&self, rec: &Rec, one_row: bool) -> RunningOpGuard {
        let table = rec.borrow().table;
        let start_row = one_row
            .then(|| {
                let def = self.engine.tables.get(table as usize)?.clone()?;
                let r = rec.try_borrow().ok()?;
                Some((def.primary_key(&r.fields), r.company.clone()))
            })
            .flatten();
        let op = Rc::new(RunningOp {
            table,
            rec: Rc::downgrade(rec),
            depth: self.frames.len(),
            start_row,
        });
        self.running_ops.borrow_mut().push(op.clone());
        RunningOpGuard {
            op,
            ops: self.running_ops.clone(),
        }
    }
}
