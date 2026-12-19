//! Every `Insert`, `Delete`, `Modify`, `Rename` and `DeleteAll` row of a table that runs now, recorded once at the operation,
//! whether or not `write_call_xrec.rs` admitted it as a call. The nested statement gate
//! (`write_call_xrec.rs` `Session::nested_statement_miss`) reads this list to know that an operation of its table runs;
//! nothing is inferred from frames except a field's `OnValidate`, which is no operation.
//!
//! An operation with no admitted call (a filter, a whole write, a temporary record, an unmeasured frame) keeps main's answer,
//! and so does a statement of its table that runs inside it: an outer operation no call admitted has no cell for the
//! statement in its subscribers or triggers. The facts of an operation (`OpFacts`) are recorded once, here, at the entry; the
//! rules that change a statement's answer (a row written during the statement, a pending duplicate Insert, the key's error
//! before the SystemId's) fire only for an operation whose nested statement was served from a trigger of a table that a table
//! extension extends (`Served`, `Session::before_row_write`): a table without an extension and an event subscriber have no cell.

use crate::Session;
use crate::records::Rec;
use crate::records::insert_delete_xrec::CallKind;
use crate::records::write_call_xrec::outer_record_miss;
use crate::state::WriteOfAl;
use al_builtins::native::Signal;
use al_builtins::record_op::RecordOp;
use al_builtins::value::{RecordState, Value};
use al_data::TableDef;
use std::cell::{Cell, RefCell};
use std::rc::{Rc, Weak};

/// The operations of [`RunningOp`] still running (`Session::running_ops`), newest last.
pub(crate) type RunningOps = Rc<RefCell<Vec<Rc<RunningOp>>>>;

/// What the entry of an operation knows about it, recorded once by [`Session::begin_operation_of`]. No rule reads anything else
/// about the operation: the rules that fire under a nested statement ask [`RunningOp::statement`].
#[derive(Clone, Copy)]
pub(crate) struct OpFacts {
    pub(crate) method: RecordOp,
    /// The RunTrigger argument (a `Rename` always runs its triggers).
    pub(crate) run_trigger: bool,
    /// A statement of AL code on a Record variable (`TxState::write_of_al`, `TxState::rename_from_al`), not a row of a
    /// `ModifyAll` or `DeleteAll`, not a call through a RecordRef or a page.
    pub(crate) of_al: bool,
    /// The statement's return value is used (`if not R.Modify(true)`): no cell has an outer statement of that form.
    pub(crate) guarded: bool,
    /// The record is a normal one in the shape the cells run: no filter form, whole write, temporary or marked record
    /// ([`outer_record_miss`]).
    pub(crate) record_ok: bool,
}

impl OpFacts {
    /// A statement of AL code on an ordinary record, `Insert`, `Modify`, `Delete` or `Rename`, whose result nobody reads, with
    /// either RunTrigger value: the nested statements of the key-first cells (corpus PR 2358, `EI_R1V_InsOther_NoTrig`).
    pub(crate) fn nested_shape(&self) -> bool {
        self.of_al
            && self.record_ok
            && !self.guarded
            && matches!(
                self.method,
                RecordOp::Insert | RecordOp::Modify | RecordOp::Delete | RecordOp::Rename
            )
    }

    /// A single `Insert(true)`, `Modify(true)`, `Delete(true)` or `Rename` statement of that shape, the outer operations of the
    /// nested cells (corpus PR 2358, `XRecVarTransferObjects.al:621-:641`).
    pub(crate) fn statement(&self) -> bool {
        self.nested_shape() && self.run_trigger
    }
}

/// Which kinds of nested statement a running operation served: statements that [`OpFacts::nested_shape`] accepts and
/// `Session::nested_statement_miss` admitted while the operation ran, standing in a trigger of a table extension. The rules that change a statement's answer read it
/// ([`Session::before_row_write`]).
#[derive(Clone, Copy, Default)]
pub(crate) struct Served {
    pub(crate) insert: bool,
    pub(crate) modify: bool,
    /// A nested statement of any of the four kinds, host and record admitted but a record method outside the measured acts may
    /// have touched Rec (the statement's own `Insert` or `Rename` on Rec does): the key's error before the SystemId's
    /// (`key_first_insert`; cells `EI_R1V_RenOther`, `EI_R1V_InsOther_NoTrig`) does not read an xRec.
    pub(crate) key: bool,
}

/// One running operation: the table, the record it runs on, the frame depth it started at and its [`OpFacts`]. The row it
/// runs on is no fact: the nested statement's Rec and xRec are the buffer at its call for the same row and for another (corpus PR
/// 2358 `*_Same`, `*_Other`).
pub(crate) struct RunningOp {
    pub(crate) table: u32,
    pub(crate) rec: Weak<RefCell<RecordState>>,
    /// `Session::frames.len()` when the operation began: a statement's own gate runs at this depth, every statement of its
    /// triggers and subscribers runs deeper.
    pub(crate) depth: usize,
    pub(crate) facts: OpFacts,
    served: Cell<Served>,
}

impl RunningOp {
    /// The record handle the operation runs on, as `WriteCall::handle` names it.
    pub(crate) fn handle(&self) -> usize {
        self.rec.as_ptr() as usize
    }

    /// The nested statements served while this operation runs.
    pub(crate) fn served(&self) -> Served {
        self.served.get()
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
    pub(crate) fn begin_operation_of(&self, method: RecordOp, rec: &Rec, args: &[Value]) -> Option<RunningOpGuard> {
        matches!(
            method,
            RecordOp::Insert | RecordOp::Modify | RecordOp::Rename | RecordOp::Delete | RecordOp::DeleteAll
        )
        .then(|| {
            let of_al = match method {
                RecordOp::Insert => self.tx.write_of_al == Some(WriteOfAl::Insert),
                RecordOp::Modify => self.tx.write_of_al == Some(WriteOfAl::Modify),
                RecordOp::Delete => self.tx.write_of_al == Some(WriteOfAl::Delete),
                RecordOp::Rename => self.tx.rename_from_al,
                _ => false,
            };
            let kind = match method {
                RecordOp::Insert => CallKind::Insert,
                RecordOp::Modify => CallKind::Modify,
                RecordOp::Rename => CallKind::Rename,
                _ => CallKind::Delete,
            };
            let facts = OpFacts {
                method,
                run_trigger: method == RecordOp::Rename || matches!(args.first(), Some(Value::Boolean(true))),
                of_al,
                guarded: self.ret_used,
                record_ok: outer_record_miss(
                    kind,
                    &rec.borrow(),
                    false,
                    kind == CallKind::Insert || kind == CallKind::Delete,
                )
                .is_ok(),
            };
            self.begin_operation(rec, facts)
        })
    }

    /// Records the operation that now runs on `rec`, once, at the entry every `Insert`, `Modify`, `Rename`, `Delete` and
    /// `DeleteAll` passes (`record_op_inner`), before any check, event or trigger. Keep the guard until the operation ends.
    /// A statement's own gate (`write_call_xrec.rs`) skips the operations of its own depth, so it does not see itself. A statement
    /// the gate admits under the operations of its table is noted on them ([`Served`]).
    fn begin_operation(&self, rec: &Rec, facts: OpFacts) -> RunningOpGuard {
        let table = rec.borrow().table;
        if facts.nested_shape() {
            self.serve_nested_statement(table, rec, &facts);
        }
        let op = Rc::new(RunningOp {
            table,
            rec: Rc::downgrade(rec),
            depth: self.frames.len(),
            facts,
            served: Cell::new(Served::default()),
        });
        self.running_ops.borrow_mut().push(op.clone());
        RunningOpGuard {
            op,
            ops: self.running_ops.clone(),
        }
    }

    /// Notes the statement `method` on `rec` as served on every operation of its table that runs above it, when the gate admits it
    /// (`Session::nested_statement_miss`). With no such operation there is nothing to note.
    fn serve_nested_statement(&self, table: u32, rec: &Rec, nested: &OpFacts) {
        let depth = self.frames.len();
        let above = |o: &Rc<RunningOp>| o.depth != depth && o.table == table;
        if !self.running_ops.borrow().iter().any(above) {
            return;
        }
        let miss = |touched_ok| {
            self.test_method_below(depth)
                .and_then(|test| self.nested_statement_miss(test, table as usize, rec, touched_ok))
                .is_ok()
        };
        // The nested statement's rules (a row written during the statement, a pending duplicate Insert, the key's error before the
        // SystemId's) have cells only where the trigger above the statement is a trigger of a table that a table extension extends
        // (`XRecVarTransferObjects.al`: the table's and the extension's triggers). A table without an extension has no cell: main's answer.
        let ext_host = self
            .running_ops
            .borrow()
            .iter()
            .rev()
            .find(|o| above(o))
            .is_some_and(|o| self.extended_table_trigger_at(o.depth));
        let (admitted, key) = (ext_host && miss(false), ext_host && miss(true));
        for op in self.running_ops.borrow().iter().filter(|o| above(o)) {
            let mut served = op.served.get();
            served.key |= key;
            let admitted = admitted && nested.run_trigger;
            match nested.method {
                RecordOp::Insert => served.insert |= admitted,
                RecordOp::Modify => served.modify |= admitted,
                _ => {}
            }
            op.served.set(served);
        }
    }

    /// The facts and served statements of the newest operation that runs on `rec`.
    pub(crate) fn operation_on(&self, rec: &Rec) -> Option<(OpFacts, Served)> {
        let handle = Rc::as_ptr(rec) as usize;
        let ops = self.running_ops.borrow();
        let op = ops.iter().rev().find(|o| o.handle() == handle)?;
        Some((op.facts, op.served()))
    }

    /// The one place before the row of a `Modify`, `Delete` or `Rename` is written (after the table's triggers and events): the
    /// rules that need a nested statement fire only for a single `Modify(true)`, `Delete(true)` or `Rename` statement of AL code
    /// whose nested statement of that kind was served ([`Served`]); every other write keeps main's answer.
    /// - an Insert error a served nested `Insert(true)` left pending is raised ([`Self::send_queue_at_write`], assumption
    ///   `insert-queue-sent-at-write`);
    /// - the row a served nested `Modify(true)` wrote makes a `Modify` or `Delete` through a buffer that does not hold the new
    ///   version raise DB:RecordChanged ([`Self::raise_if_written_since`], assumption `row-written-during-statement`). `entry`:
    ///   the row's key, its stored version and the store's change counter when the statement began; `None` for a `Rename`.
    pub(crate) fn before_row_write(
        &mut self,
        t: &TableDef,
        rec: &Rec,
        entry: Option<(&[Value], Option<&Value>, u64)>,
    ) -> Result<(), Signal> {
        let Some((facts, served)) = self.operation_on(rec) else {
            return Ok(());
        };
        if !facts.statement() {
            return Ok(());
        }
        if served.insert {
            self.send_queue_at_write(t, rec)?;
        }
        if let (true, Some(entry), RecordOp::Modify | RecordOp::Delete) = (served.modify, entry, facts.method) {
            self.raise_if_written_since(t, rec, entry)?;
        }
        Ok(())
    }

    /// Whether the Insert that runs on `rec` reports a row's primary key before the SystemId's unique index
    /// (`system_id_unique.rs`, assumption `insert-key-error-before-system-id`): a single `Insert(true)` statement of AL code
    /// whose nested statement was served.
    pub(crate) fn key_first_insert(&self, rec: &Rec) -> bool {
        self.operation_on(rec)
            .is_some_and(|(facts, served)| facts.statement() && facts.method == RecordOp::Insert && served.key)
    }
}
