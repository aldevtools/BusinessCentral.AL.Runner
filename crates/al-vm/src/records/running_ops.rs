//! Every `Insert`, `Delete`, `Modify`, `Rename` and `DeleteAll` row of a table that runs now, recorded once at the operation,
//! whether or not `write_call_xrec.rs` admitted it as a call. The nested statement gate
//! (`write_call_xrec.rs` `Session::nested_statement_miss`) reads this list to know that an operation of its table runs;
//! nothing is inferred from frames except a field's `OnValidate`, which is no operation.
//!
//! An operation with no admitted call (a filter, a whole write, a temporary record, an unmeasured frame) keeps main's answer,
//! and so does a statement of its table that runs inside it: an outer operation no call admitted has no cell for the
//! statement in its subscribers or triggers. The facts of an operation (`OpFacts`) are recorded once, here, at the entry; the
//! rules that change a statement's answer (a row written during the statement, a pending duplicate Insert, the key's error
//! before the SystemId's) fire only for what the store write of a nested statement, served from a trigger of a table that a
//! table extension extends, itself produced (`Produced`): the row and version it stored, the Insert error the store gave it.
//! Each is noted in the arm of that store write, never at the statement's return: its triggers and subscribers run in between. A write by any other code keeps main's answer, and so do a table without an extension and an event subscriber.

use crate::Session;
use crate::records::Rec;
use crate::records::insert_delete_xrec::CallKind;
use crate::records::write_call_xrec::outer_record_miss;
use crate::state::WriteOfAl;
use al_builtins::native::Signal;
use al_builtins::record_op::RecordOp;
use al_builtins::value::{RecordState, Value};
use al_data::TableDef;
use std::cell::RefCell;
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
    /// An `Insert` or `Delete` statement of AL code on a RecordRef.
    pub(crate) of_recordref: bool,
    /// The `Insert` of a row by an XmlPort import (`WriteOfAl::ImportInsert`).
    pub(crate) of_import: bool,
    /// The `Modify` by which a page saves a changed row, on a page whose extension trigger cells name it
    /// (`pages/modify_record_xrec.rs` `SavedRowXRec::read_on_rec`).
    pub(crate) of_page_save: bool,
    /// The statement's return value is used (`if not R.Modify(true)`): no cell has an outer statement of that form.
    pub(crate) guarded: bool,
    /// The record is a normal one in the shape the cells run: no filter form, whole write, temporary or marked record
    /// ([`outer_record_miss`]).
    pub(crate) record_ok: bool,
    /// No TryFunction runs when the statement begins (`TxState::try_depth == 0`): no cell has an outer statement inside one, and
    /// a nested statement in one runs below its outer statement's own gate.
    pub(crate) outside_try: bool,
}

impl OpFacts {
    /// A statement of AL code on an ordinary record, `Insert`, `Modify`, `Delete` or `Rename`, whose result nobody reads, with
    /// either RunTrigger value: the nested statements of the key-first cells (corpus PR 2401, `EI_R1V_InsOther_NoTrig`).
    pub(crate) fn nested_shape(&self) -> bool {
        self.record_ok && self.plain_statement()
    }

    /// A single `Insert(true)`, `Modify(true)`, `Delete(true)` or `Rename` statement of AL code, whatever ran on its record
    /// before: the outer operations of `innermost_operation.rs` `Session::beside_operations`.
    pub(crate) fn al_statement(&self) -> bool {
        self.plain_statement() && self.run_trigger
    }

    /// Whether the operation's xRec is Rec at the call for the rule of `innermost_operation.rs`: an insert by a page, which no
    /// statement of AL code makes, keeps the answers it has without the rule: BC gives it the page's own xRec (0 at a new record). An
    /// XmlPort import gives Rec at the call (42 in the before and after events and in OnInsert; both standalone apps, BC 28.5).
    pub(crate) fn xrec_at_call(&self) -> bool {
        self.of_al || self.of_recordref || self.of_import || !matches!(self.method, RecordOp::Insert | RecordOp::Delete)
    }

    fn plain_statement(&self) -> bool {
        self.of_al
            && self.outside_try
            && !self.guarded
            && matches!(
                self.method,
                RecordOp::Insert | RecordOp::Modify | RecordOp::Delete | RecordOp::Rename
            )
    }

    /// A single `Insert(true)`, `Modify(true)`, `Delete(true)` or `Rename` statement of that shape, the outer operations of the
    /// nested cells (corpus PR 2401, `XRecVarTransferObjects.al:621-:641`).
    pub(crate) fn statement(&self) -> bool {
        self.nested_shape() && self.run_trigger
    }
}

/// What a nested statement, which `Session::nested_statement_miss` admitted while the operations above it ran, may leave on
/// them; decided at its entry ([`Session::serving_of`]), read at its own store write ([`Session::note_row_written`],
/// [`Session::note_insert_deferred`]).
#[derive(Clone, Copy, Default)]
struct Serving {
    /// Admitted as a statement with RunTrigger true, standing in a trigger of a table extension's table: the row version it
    /// writes and the Insert error it leaves pending are its product.
    statement: bool,
    /// Admitted with a record method outside the measured acts allowed to have touched Rec (the statement's own `Insert` or
    /// `Rename` on Rec does), and the operation above is an `Insert` or a `Delete`: the triggers of those two, the table's own and the
    /// extension's before, on and after triggers, are the hosts of the cells that read xRec after a Rename of Rec
    /// (`TI_`, `EBI_`, `EI_`, `EAI_`, `TD_`, `EBD_`, `ED_` and `EAD_R1V_RenOther`, corpus PR 2401 at 9a3e70ef7). The triggers of a
    /// Modify or a Rename keep main's xRec after a Rename.
    rename: bool,
}

/// What the store write of a served nested statement itself produced, kept on the operations above it. The rules that change a statement's
/// answer ([`Session::before_row_write`]) fire for these and for no other write.
#[derive(Clone)]
pub(crate) enum Produced {
    /// The version a `Modify(true)` wrote to the row with this primary key: a later `Modify` or `Delete` of that row through a
    /// buffer that does not hold it raises DB:RecordChanged (`EM_L1V_ModSame`).
    Version(Vec<Value>, i64),
    /// The Insert error the statement left pending, with `TxState::deferred_raised` as it stood: the write sends it
    /// (`EM_L1V_InsSame`) while it is still the one pending.
    Pending(u32),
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
    /// The xRec its newest trigger or event got (`Session::note_operation_xrec`), before that the buffer at the call; `None` for
    /// a `DeleteAll` and for a table whose code never names xRec. Read by `innermost_operation.rs`.
    pub(crate) xrec: RefCell<Option<Rec>>,
    serving: Serving,
    produced: RefCell<Vec<Produced>>,
}

impl RunningOp {
    /// Whether the operation keeps the xRec its triggers and events get; a `DeleteAll(false)` does not ([`Session::begin_delete_all_row`]).
    pub(crate) fn xrec_measured(&self) -> bool {
        self.facts.method != RecordOp::DeleteAll || self.facts.run_trigger
    }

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
    pub(crate) fn begin_operation_of(&mut self, method: RecordOp, rec: &Rec, args: &[Value]) -> Option<RunningOpGuard> {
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
            let of_recordref = self.take_write_of_al(WriteOfAl::RecordRefWrite);
            let of_import = self.take_write_of_al(WriteOfAl::ImportInsert);
            let kind = match method {
                RecordOp::Insert => CallKind::Insert,
                RecordOp::Modify => CallKind::Modify,
                RecordOp::Rename => CallKind::Rename,
                _ => CallKind::Delete,
            };
            let run_trigger = method == RecordOp::Rename || matches!(args.first(), Some(Value::Boolean(true)));
            // `statement` of `outer_record_miss` means `Insert(true)` or `Delete(true)`: with RunTrigger false the copy and
            // load facts of the record keep main's answer (review of PR 11106 r2, MED 1).
            let statement = run_trigger && matches!(kind, CallKind::Insert | CallKind::Delete);
            let facts = OpFacts {
                method,
                run_trigger,
                of_al,
                of_recordref,
                of_import,
                of_page_save: method == RecordOp::Modify
                    && self.pages.page_xrec.as_ref().is_some_and(|saved| saved.read_on_rec),
                guarded: self.ret_used,
                record_ok: outer_record_miss(kind, &rec.borrow(), false, statement).is_ok(),
                outside_try: self.tx.try_depth == 0,
            };
            self.begin_operation(rec, facts)
        })
    }

    /// A row of a `DeleteAll` starts on the record `rec` that holds it: an operation on that record for `innermost_operation.rs`,
    /// with the row as read as its xRec, whatever the number of rows and also on a temporary record
    /// (corpus-pr2671:"LT XMX Tests"/All_OD_CU_4_Temp). For every other rule it is a `DeleteAll`, as its statement. `None`: `rec` is
    /// the record of a `Delete` statement, which is noted already, or RunTrigger is false: a table procedure that a subscriber of
    /// the row's events calls keeps the blank xRec (corpus:"LT XRM Cust Tests"/Insert_False_Customer, whose setup runs one).
    pub(crate) fn begin_delete_all_row(&self, rec: &Rec, run_trigger: bool) -> Option<RunningOpGuard> {
        let (handle, depth) = (Rc::as_ptr(rec) as usize, self.frames.len());
        let statement = (self.running_ops.borrow().iter())
            .any(|o| o.handle() == handle && o.depth == depth && o.facts.method == RecordOp::Delete);
        if !run_trigger || statement || !self.table_code_names_xrec(rec.borrow().table as usize) {
            return None;
        }
        let facts = OpFacts {
            method: RecordOp::DeleteAll,
            run_trigger,
            of_al: false,
            of_recordref: false,
            of_import: false,
            of_page_save: false,
            guarded: self.ret_used,
            record_ok: false,
            outside_try: self.tx.try_depth == 0,
        };
        let row = self.begin_operation(rec, facts);
        let xrec = Self::xrec_handle(rec, rec.borrow().fields.to_vec());
        *row.op.xrec.borrow_mut() = Some(xrec);
        Some(row)
    }

    /// Records the operation that now runs on `rec`, once, at the entry every `Insert`, `Modify`, `Rename`, `Delete` and
    /// `DeleteAll` passes (`record_op_inner`), before any check, event or trigger. Keep the guard until the operation ends.
    /// A statement's own gate (`write_call_xrec.rs`) skips the operations of its own depth, so it does not see itself.
    fn begin_operation(&self, rec: &Rec, facts: OpFacts) -> RunningOpGuard {
        let table = rec.borrow().table;
        let serving = if self.xrec_modify_under_delete(table, rec, &facts) {
            Serving {
                statement: true,
                ..Serving::default()
            }
        } else if facts.nested_shape() {
            self.serving_of(table, rec, &facts)
        } else {
            Serving::default()
        };
        let named = facts.method != RecordOp::DeleteAll && self.table_code_names_xrec(table as usize);
        let xrec = named.then(|| Self::xrec_handle(rec, rec.borrow().fields.to_vec()));
        let op = Rc::new(RunningOp {
            table,
            rec: Rc::downgrade(rec),
            depth: self.frames.len(),
            facts,
            xrec: RefCell::new(xrec),
            serving,
            produced: RefCell::default(),
        });
        self.running_ops.borrow_mut().push(op.clone());
        RunningOpGuard {
            op,
            ops: self.running_ops.clone(),
        }
    }

    /// What the statement `nested` on `rec` may leave on the operations of its table that run above it, when the gate admits it
    /// (`Session::nested_statement_miss`). With no such operation, nothing.
    fn serving_of(&self, table: u32, rec: &Rec, nested: &OpFacts) -> Serving {
        let depth = self.frames.len();
        let above = |o: &Rc<RunningOp>| o.depth != depth && o.table == table;
        // The nested statement's rules (a row written during the statement, a pending duplicate Insert) have cells only where
        // the trigger above the statement is a trigger of a table that a table extension extends
        // (`XRecVarTransferObjects.al`: the table's and the extension's triggers). A table without an extension has no cell: main's answer.
        let Some((host, outer)) = self
            .running_ops
            .borrow()
            .iter()
            .rev()
            .find(|o| above(o))
            .map(|o| (o.depth, o.facts.method))
        else {
            return Serving::default();
        };
        let miss = |touched_ok| {
            self.test_method_below(depth)
                .and_then(|test| self.nested_statement_miss(test, table as usize, rec, touched_ok))
                .is_ok()
        };
        let ext_host = self.extended_table_trigger_at(host);
        Serving {
            statement: ext_host && nested.run_trigger && miss(false),
            rename: ext_host && matches!(outer, RecordOp::Insert | RecordOp::Delete) && miss(true),
        }
    }

    /// A `Modify` (with either RunTrigger value: review round 3, cells `N_S1_*_7` to `N_S1_*_9`, corpus PR 2478) through the xRec of the innermost running call of its table, or a by-value copy
    /// of it, while a `Delete` of its table runs in a
    /// trigger of an extended table: the row version it writes is its product, so the delete raises DB:RecordChanged
    /// ([`Session::before_row_write`]), for an extension's and the table's own trigger, a partial and a whole record
    /// (al-runner PR 11106 review round 2, cells `C_S1_*_13`, `_14`, `C_S2_*_13`, `_14`, corpus PR 2478; assumption
    /// `row-written-during-statement`).
    fn xrec_modify_under_delete(&self, table: u32, rec: &Rec, nested: &OpFacts) -> bool {
        let depth = self.frames.len();
        nested.method == RecordOp::Modify
            && nested.of_al
            && nested.outside_try
            && !nested.guarded
            && self.xrec_of_innermost_call(rec)
            && (self.running_ops.borrow().iter().rev())
                .find(|o| o.depth != depth && o.table == table)
                .is_some_and(|o| o.facts.method == RecordOp::Delete && self.extended_table_trigger_at(o.depth))
    }

    /// The successful store write of the `Insert`, `Modify` or `Rename` that runs on `rec`, called in the arm of that write,
    /// before the triggers and subscribers after it: the row a served `Modify(true)` stored, by key and row version, is noted on every operation of
    /// its table that runs above it ([`Produced`]). Nothing is read later: a callback that writes the row again or loads another
    /// into Rec, and the body of the trigger above, supply no product.
    pub(crate) fn note_row_written(&self, rec: &Rec, t: &TableDef) {
        let Some(op) = self.op_on(rec) else { return };
        if !op.serving.statement || op.facts.method != RecordOp::Modify {
            return;
        }
        let Some(i) = t.fields.iter().position(|f| f.id == 2_000_000_005) else {
            return;
        };
        let Value::BigInteger(version) = rec.borrow().fields[i] else {
            return;
        };
        let key = Self::sql_key(rec, t, &rec.borrow().fields);
        self.leave_above(&op, &[Produced::Version(key, version)]);
    }

    /// The store refused the row of the `Insert` that runs on `rec` and its error is now the one pending (`defer_insert`, which
    /// calls this only when it set the error): noted on the operations above, as [`Self::note_row_written`] does.
    pub(crate) fn note_insert_deferred(&self, rec: &Rec) {
        if let Some(op) = self.op_on(rec)
            && op.serving.statement
            && op.facts.method == RecordOp::Insert
        {
            self.leave_above(&op, &[Produced::Pending(self.tx.deferred_raised)]);
        }
    }

    /// Whether the Rename that runs on `rec` was admitted as a nested statement of the measured route, under an Insert or a Delete ([`Serving::rename`]).
    pub(crate) fn rename_hands_xrec_on(&self, rec: &Rec) -> bool {
        self.op_on(rec).is_some_and(|op| op.serving.rename)
    }

    fn leave_above(&self, op: &RunningOp, produced: &[Produced]) {
        for above in self
            .running_ops
            .borrow()
            .iter()
            .filter(|o| o.depth != op.depth && o.table == op.table)
        {
            above.produced.borrow_mut().extend(produced.iter().cloned());
        }
    }

    /// The newest operation that runs on `rec`.
    fn op_on(&self, rec: &Rec) -> Option<Rc<RunningOp>> {
        let handle = Rc::as_ptr(rec) as usize;
        self.running_ops
            .borrow()
            .iter()
            .rev()
            .find(|o| o.handle() == handle)
            .cloned()
    }

    /// The facts and products of the newest operation that runs on `rec`.
    pub(crate) fn operation_on(&self, rec: &Rec) -> Option<(OpFacts, Vec<Produced>)> {
        let op = self.op_on(rec)?;
        Some((op.facts, op.produced.borrow().clone()))
    }

    /// The one place before the row of a `Modify`, `Delete` or `Rename` is written (after the table's triggers and events): the
    /// rules that need a nested statement fire only for a single `Modify(true)`, `Delete(true)` or `Rename` statement of AL code,
    /// and only for what a served nested statement produced ([`Produced`]); every other write keeps main's answer.
    /// - the Insert error a served nested `Insert(true)` left pending, while it is the one pending, is raised
    ///   ([`Self::send_queue_at_write`], assumption `insert-queue-sent-at-write`);
    /// - the row version a served nested `Modify(true)` wrote makes a `Modify` or `Delete` of that row through a buffer that does
    ///   not hold it raise DB:RecordChanged ([`Self::raise_if_written_since`], assumption `row-written-during-statement`).
    ///   `entry`: the row's key, its stored version and the store's change counter when the statement began; `None` for a `Rename`.
    ///
    /// A page's save before an action is no statement of AL code: the Insert error its triggers left pending is raised here too, and
    /// the row stays as it was (cells CS_T10 to LO_T10, assumption `testpage-row-reread`).
    pub(crate) fn before_row_write(
        &mut self,
        t: &TableDef,
        rec: &Rec,
        entry: Option<(&[Value], Option<&Value>, u64)>,
    ) -> Result<(), Signal> {
        self.note_write_asked(rec, t);
        if self.pages.page_save
            == Some(crate::pages::modify_record_xrec::PageSave::BeforeAction(
                Rc::as_ptr(rec) as usize,
            ))
        {
            self.raise_deferred_insert_of(t, rec)?;
        }
        let Some((facts, produced)) = self.operation_on(rec) else {
            return Ok(());
        };
        if !facts.statement() {
            return Ok(());
        }
        if produced
            .iter()
            .any(|p| matches!(p, Produced::Pending(n) if *n == self.tx.deferred_raised))
        {
            self.send_queue_at_write(t, rec)?;
        }
        if let (Some(entry), RecordOp::Modify | RecordOp::Delete) = (entry, facts.method) {
            self.raise_if_written_since(t, rec, entry, &produced)?;
        }
        Ok(())
    }
}
