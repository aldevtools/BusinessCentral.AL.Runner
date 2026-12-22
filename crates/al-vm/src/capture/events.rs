//! The record events of a test (`CaptureConfig::events`, ADR-030 amendment 2026-12-16, al-runner issue 10894): every write of a
//! record, in the order the rows reached the store, with the values the store got.
//!
//! Two kinds of hooks feed it:
//! * **The call.** `Session::record_op` opens a write (`cap_write_open`) and closes it with its result (`cap_write_close`);
//!   `record_op_of_al` says before that the call is one of AL code (`cap_al_write`).
//! * **The row.** `records/store_write.rs`, where the record methods write their rows, hands over the row as it was and as it is
//!   now (`cap_row_stored`), or the count of a delete in one step (`cap_rows_deleted`). `rename.rs` hands over the rows that
//!   follow a Rename (`cap_related_row`), `defer_insert` an Insert whose error comes later (`cap_write_deferred`).
//!
//! An event gets its number (`seq`) when its row reaches the store: a write in OnModify comes before the Modify it runs in, one in
//! OnAfterModify after it. A ModifyAll, a DeleteAll and a Truncate get theirs when the call starts, a write without a row in the
//! store when the call ends. A successful call that handed over no row is an event all the same, marked `incomplete`: a
//! path this module does not know shows itself.
//!
//! **Loads** (ADR-030 amendment 2026-12-22, al-runner issue 10894 part 2): `events/loads.rs`.
//!
//! **Transaction ends** (ADR-030 amendment 2026-12-19, al-runner issue 10894 part 3): `cap_tx_end` hears every commit and
//! rollback, takes the writes whose rows reached the session's store since the end before (`Recorder::reached`, fed
//! where the row reaches the store), and keeps an event for each end that AL code reached, with the `seq` of those
//! writes when it is a rollback.
//!
//! The recorder only looks: it changes no value, no outcome, no count of the store and nothing its watch sees
//! (`al_data::memory::MemStore::read_silently`).

mod loads;

pub use loads::LoadEvent;
use loads::loads;

use super::{Capture, Place, Rendered};
use crate::Session;
use crate::records::Rec;
use al_builtins::filter::FieldFilter;
use al_builtins::native::Signal;
use al_builtins::ops;
use al_builtins::record_op::RecordOp;
use al_builtins::value::Value;
use al_data::{AccessContext, Store, TableDef};
use al_ir as ir;
use std::collections::HashMap;
use std::rc::Rc;

/// The most writes a test keeps, the most loads and the most transaction ends: each list has this bound of its own
/// (maintainer, al-runner issue 10894, the bound: proposal (a)). Past it an event is dropped, a flag of `RecordEvents` says so,
/// and the dropped event still uses up its `seq` (`room`).
pub const MAX_RECORD_EVENTS: usize = 50_000;

/// Whether `kept` has room for one more event under `MAX_RECORD_EVENTS`. When it has none, `missing` is set: the
/// line says that events of the list are missing. The caller has taken the event's `seq` before.
fn room<T>(kept: &[T], missing: &mut bool) -> bool {
    let room = kept.len() < MAX_RECORD_EVENTS;
    *missing |= !room;
    room
}

/// A field of a record with its value.
#[derive(Debug, Clone, PartialEq)]
pub struct FieldValue {
    /// The field number, as `Record.FieldNo` gives it.
    pub id: i32,
    pub name: String,
    pub value: Rendered,
}

/// A field a write changed: `before` is `None` for an inserted row, `after` for a deleted one.
#[derive(Debug, Clone, PartialEq)]
pub struct FieldChange {
    pub id: i32,
    pub name: String,
    pub before: Option<Rendered>,
    pub after: Option<Rendered>,
}

/// One write of a record.
#[derive(Debug, Clone, PartialEq)]
pub struct WriteEvent {
    pub seq: u32,
    pub operation: RecordOp,
    pub ok: bool,
    /// The row never arrived, and BC raises the error later (the insert queue, `records/insert_buffer.rs`).
    pub error_deferred: bool,
    /// The write succeeded and the recorder saw no row of it: `key` is the variable's, and there are no `fields`.
    pub incomplete: bool,
    /// The RunTrigger argument; `None` for a method without one.
    pub run_trigger: Option<bool>,
    pub table_id: Option<u32>,
    pub table_name: String,
    pub temporary: bool,
    /// No AL code called the method: a page that saves its row, an XMLport, a row that follows a Rename.
    pub by_platform: bool,
    /// The innermost running routine belongs to a dependency: the place is the statement of the app under test that led there.
    pub in_dependency: bool,
    /// The primary key; of a Rename, the old one. Empty for a write of many rows.
    pub key: Vec<FieldValue>,
    /// `None`: no row reached the store.
    pub fields: Option<Vec<FieldChange>>,
    /// The rows a ModifyAll, DeleteAll or Truncate wrote.
    pub rows: Option<usize>,
    pub scope: Option<String>,
    /// The variable the statement calls the method on.
    pub variable: Option<String>,
    /// The statement: its position id.
    pub statement: Option<u32>,
    pub loop_id: Option<u32>,
    pub iteration: Option<u32>,
}

/// How a transaction ended.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum TxEndOp {
    Commit,
    Rollback,
}

/// What ended a transaction: the note of `Session::note_tx_end` (`CommitBy`, `RollbackBy`), or the failing isolated
/// subscriber (`Session::undo_isolated_subscriber`).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum TxEndBy {
    /// An AL `Commit()`.
    Statement,
    /// A guarded `Codeunit.Run`: its commit, or its rollback when its run raised.
    GuardedRun,
    /// A guarded `Codeunit.Run` that failed at its own commit (a deferred duplicate Insert).
    FailedCommit,
    /// The commit of an isolated event's subscriber.
    IsolatedEvent,
    /// The rollback of an isolated event's subscriber that raised.
    IsolatedSubscriber,
    /// An `asserterror` whose body raised.
    AssertError,
    /// A report, XMLport or TestPage transaction, or an unguarded run that began one.
    Run,
}

/// A commit or a rollback that AL code reached (ADR-030 amendment 2026-12-19, al-runner issue 10894 part 3).
#[derive(Debug, Clone, PartialEq)]
pub struct TxEndEvent {
    pub seq: u32,
    pub operation: TxEndOp,
    pub by: TxEndBy,
    /// Of a rollback: the `seq` of the kept writes it undid, in `seq` order: those a row of which reached the session's
    /// store since the end before, whatever their `ok`.
    pub undone: Vec<u32>,
    /// The bound dropped writes the rollback undid: `undone` names only those that were kept.
    pub undone_incomplete: bool,
    pub scope: Option<String>,
    /// The statement that ended the transaction: its position id.
    pub statement: Option<u32>,
    pub loop_id: Option<u32>,
    pub iteration: Option<u32>,
}

/// The record events of a test, with the numbers of what `Captured` holds.
#[derive(Debug, Clone, Default, PartialEq)]
pub struct RecordEvents {
    /// In the order of `seq`.
    pub writes: Vec<WriteEvent>,
    /// In the order of `seq`.
    pub loads: Vec<LoadEvent>,
    /// The transaction ends, in the order of `seq`.
    pub ends: Vec<TxEndEvent>,
    /// The `seq` of `Captured::values`, one per record.
    pub value_seq: Vec<u32>,
    /// The `seq` of `Captured::messages`, one per message.
    pub message_seq: Vec<u32>,
    /// Writes were dropped because `MAX_RECORD_EVENTS` was reached.
    pub truncated: bool,
    /// Loads were dropped because their own `MAX_RECORD_EVENTS` was reached.
    pub loads_truncated: bool,
    /// Transaction ends were dropped because their own `MAX_RECORD_EVENTS` was reached.
    pub ends_truncated: bool,
}

/// A write call that runs.
struct OpenWrite {
    operation: RecordOp,
    run_trigger: Option<bool>,
    table: u32,
    temporary: bool,
    by_platform: bool,
    /// Its rows are in the session's store, which a commit and a rollback end (`Session::rows_in_session_store`).
    in_session_store: bool,
    /// The length of `Capture::frames` when the call started.
    depth: usize,
    /// The Modify of one row of the ModifyAll under it: it counts as a row there.
    row_of_bulk: bool,
    deferred: bool,
    /// The rows written so far, of a write of many rows.
    rows: usize,
    /// Its event was made (and perhaps dropped).
    made: bool,
    /// Its event in `RecordEvents::writes`.
    event: Option<usize>,
    /// A row of it reached the store since the last transaction end (`Recorder::row_reached`; `Session::cap_end`
    /// clears it).
    reached: bool,
}

/// A write of many rows, which is one event with a count.
fn of_many_rows(op: RecordOp) -> bool {
    matches!(op, RecordOp::ModifyAll | RecordOp::DeleteAll | RecordOp::Truncate)
}

/// What an event says beside its call and its place.
#[derive(Default)]
struct Parts {
    ok: bool,
    deferred: bool,
    incomplete: bool,
    key: Vec<FieldValue>,
    fields: Option<Vec<FieldChange>>,
}

/// The call an event is of.
struct Call {
    operation: RecordOp,
    run_trigger: Option<bool>,
    table: u32,
    temporary: bool,
    by_platform: bool,
}

impl OpenWrite {
    fn call(&self) -> Call {
        Call {
            operation: self.operation,
            run_trigger: self.run_trigger,
            table: self.table,
            temporary: self.temporary,
            by_platform: self.by_platform,
        }
    }
}

#[derive(Default)]
pub(super) struct Recorder {
    out: RecordEvents,
    /// The number the next value, message or event gets.
    next: u32,
    /// The write calls that run, innermost last.
    open: Vec<OpenWrite>,
    /// The record a method of AL code is about to write (`cap_al_write`), by address.
    al_write: Option<usize>,
    /// The variable each statement asked about so far calls a method of a kind on, by position id.
    variables: HashMap<(u32, Called), Option<String>>,
    /// The kept writes whose rows reached the session's store since the last transaction end, by index in
    /// `RecordEvents::writes`: what a rollback undoes.
    tx_writes: Vec<usize>,
    /// The bound dropped a write whose rows reached the session's store since the last transaction end.
    tx_dropped: bool,
}

impl Recorder {
    /// A row of the write whose event is `event` reached the store; `in_store`: the session's store, which a rollback
    /// ends. `None`: its event was dropped. The one place that says a write is one a rollback undoes.
    fn reached(&mut self, event: Option<usize>, in_store: bool) {
        match (in_store, event) {
            (true, Some(i)) => self.tx_writes.push(i),
            (true, None) => self.tx_dropped = true,
            (false, _) => {}
        }
    }

    /// A row of the open write at `at` (an index in `open`) reached the store: its first row since the last
    /// transaction end makes it a write the next rollback undoes, also when the call fails afterwards.
    fn row_reached(&mut self, at: usize) {
        let Some(w) = self.open.get_mut(at) else { return };
        if std::mem::replace(&mut w.reached, true) {
            return;
        }
        let (event, in_store) = (w.event, w.in_session_store);
        self.reached(event, in_store);
    }

    /// The variable the statement at `here` calls a method of the kind `called` on.
    fn variable_at(&mut self, engine: &crate::Engine, here: &Here, called: Called) -> Option<String> {
        let (Some(pos), Some((object, routine))) = (here.statement, here.routine) else {
            return None;
        };
        (self.variables.entry((pos, called)))
            .or_insert_with(|| {
                let o = engine.program.objects.get(object)?;
                let code = o.routines.get(routine)?;
                let slot = match called_variable(statement_at(&code.body, pos)?, called)? {
                    Variable::Local(i) => code.locals.get(i)?,
                    Variable::Global(i) => o.globals.get(i)?,
                };
                Some(slot.name.clone())
            })
            .clone()
    }

    fn number(&mut self) -> u32 {
        let n = self.next;
        self.next += 1;
        n
    }

    /// `n` values were kept in `Captured::values`.
    pub(super) fn values_kept(&mut self, n: usize) {
        for _ in 0..n {
            let seq = self.number();
            self.out.value_seq.push(seq);
        }
    }

    /// A message was kept in `Captured::messages`.
    pub(super) fn message_kept(&mut self) {
        let seq = self.number();
        self.out.message_seq.push(seq);
    }
}

/// The statement whose marker is `pos`, in `body` or nested in one of its statements.
fn statement_at(body: &[ir::Stmt], pos: u32) -> Option<&ir::Stmt> {
    let mut here = false;
    for s in body {
        let nested = match s {
            ir::Stmt::Pos(p) => {
                here = *p == pos;
                continue;
            }
            ir::Stmt::Assume(_) | ir::Stmt::TddMark(_) => continue,
            _ if here => return Some(s),
            ir::Stmt::If(_, a, b) => statement_at(a, pos).or_else(|| statement_at(b, pos)),
            ir::Stmt::While(_, b) | ir::Stmt::Repeat(b, _) | ir::Stmt::AssertError(b) => statement_at(b, pos),
            ir::Stmt::For { body, .. } | ir::Stmt::Foreach { body, .. } => statement_at(body, pos),
            ir::Stmt::Case {
                branches, otherwise, ..
            } => (branches.iter())
                .find_map(|(_, b)| statement_at(b, pos))
                .or_else(|| statement_at(otherwise, pos)),
            _ => None,
        };
        if nested.is_some() {
            return nested;
        }
    }
    None
}

/// A variable of a routine or of its object.
#[derive(Clone, Copy)]
enum Variable {
    Local(usize),
    Global(usize),
}

/// What a method does that an event names the variable of.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
enum Called {
    Write,
    Load,
}

impl Called {
    fn is(self, op: RecordOp) -> bool {
        match self {
            Called::Write => op.writes(),
            Called::Load => loads(op),
        }
    }
}

/// Where the statement that runs is.
struct Here {
    in_dependency: bool,
    scope: Option<String>,
    routine: Option<(usize, usize)>,
    statement: Option<u32>,
    loop_id: Option<u32>,
    iteration: Option<u32>,
}

impl Here {
    fn of(c: &Capture) -> Here {
        let (loop_id, iteration) = c.innermost();
        let in_dependency = c.frames.last().is_some_and(|f| !f.tracked);
        let Place {
            scope,
            routine,
            statement,
        } = c.place();
        Here {
            in_dependency,
            scope,
            routine,
            statement,
            loop_id,
            iteration,
        }
    }
}

/// The record variable `s` itself (not a statement nested in it) calls a method of the kind `called` on: when it has exactly one
/// such call, and that on a whole local or global. A call on a RecordRef counts and names no variable, so its event never
/// takes the name of a Record of the same statement.
fn called_variable(s: &ir::Stmt, called: Called) -> Option<Variable> {
    let mut calls: Vec<Option<Variable>> = Vec::new();
    ir::types::stmt_roots_nested(s, &mut |root, nested| {
        if nested {
            return;
        }
        ir::types::for_each_sized(root, &mut |e, _| {
            let ir::Expr::Builtin { id, receiver, .. } = e else {
                return;
            };
            let record = id.name().starts_with("Record.");
            if (record || id.name().starts_with("RecordRef."))
                && RecordOp::from_name(id.method()).is_some_and(|op| called.is(op))
            {
                calls.push(match receiver.as_deref().filter(|_| record) {
                    Some(ir::Arg::Ref(p) | ir::Arg::Value(ir::Expr::Load(p))) => match p {
                        ir::Place::Local(i) => Some(Variable::Local(*i)),
                        ir::Place::Global(i) => Some(Variable::Global(*i)),
                        _ => None,
                    },
                    _ => None,
                });
            }
        });
    });
    match calls[..] {
        [one] => one,
        _ => None,
    }
}

impl Session {
    /// What was recorded since the last call; `None` when events are not asked for. The numbers start again.
    pub fn take_record_events(&mut self) -> Option<RecordEvents> {
        let r = self.capture.as_mut()?.events.as_mut()?;
        r.next = 0;
        r.open.clear();
        r.al_write = None;
        r.tx_writes.clear();
        r.tx_dropped = false;
        Some(std::mem::take(&mut r.out))
    }

    fn recorder(&mut self) -> Option<&mut Recorder> {
        self.capture.as_mut()?.events.as_deref_mut()
    }

    /// Whether the recorder wants the rows of the write that runs now: not those of a write of many rows, which it only counts.
    #[inline]
    fn cap_wants_row(&self) -> bool {
        self.capture.is_some() && self.cap_records_row()
    }

    #[cold]
    #[inline(never)]
    fn cap_records_row(&self) -> bool {
        let open = self.capture.as_ref().and_then(|c| c.events.as_ref()?.open.last());
        open.is_some_and(|w| !w.row_of_bulk && !of_many_rows(w.operation))
    }

    /// AL code calls `method` on `rec` next (`Session::record_op_of_al`).
    #[inline]
    pub(crate) fn cap_al_write(&mut self, method: RecordOp, rec: &Rec) {
        if self.capture.is_some()
            && method.writes()
            && let Some(r) = self.recorder()
        {
            r.al_write = Some(Rc::as_ptr(rec) as usize);
        }
    }

    /// The call of AL code that [`Session::cap_al_write`] announced ended: a write that returned before the recorder took the
    /// address leaves none behind for a later write of the platform on the same record (review of pull request 10895, LOW 1).
    #[inline]
    pub(crate) fn cap_al_write_end(&mut self) {
        if self.capture.is_some()
            && let Some(r) = self.recorder()
        {
            r.al_write = None;
        }
    }

    /// `Session::record_op` starts `method` on `rec`. True: a write the recorder follows, which `cap_write_close` ends.
    #[inline]
    pub(crate) fn cap_write_open(&mut self, method: RecordOp, rec: &Rec, args: &[Value]) -> bool {
        self.capture.is_some() && method.writes() && self.cap_open(method, rec, args)
    }

    #[cold]
    #[inline(never)]
    fn cap_open(&mut self, method: RecordOp, rec: &Rec, args: &[Value]) -> bool {
        let (table, temporary) = {
            let r = rec.borrow();
            (r.table, r.temporary)
        };
        let in_session_store = self.rows_in_session_store(rec);
        let depth = self.capture.as_ref().map_or(0, |c| c.frames.len());
        let Some(r) = self.recorder() else { return false };
        let by_platform = r.al_write.take() != Some(Rc::as_ptr(rec) as usize);
        let row_of_bulk = by_platform
            && method == RecordOp::Modify
            && r.open
                .last()
                .is_some_and(|w| w.operation == RecordOp::ModifyAll && w.depth == depth && w.table == table);
        let run = |i: usize| Some(args.get(i).is_some_and(|v| ops::truthy(v).unwrap_or(false)));
        let write = OpenWrite {
            operation: method,
            run_trigger: match method {
                RecordOp::Rename | RecordOp::Truncate => None,
                RecordOp::ModifyAll => Some(
                    crate::records::modify_all::run_trigger_arg(args).is_some_and(|v| ops::truthy(v).unwrap_or(false)),
                ),
                _ => run(0),
            },
            table,
            temporary,
            by_platform,
            in_session_store,
            depth,
            row_of_bulk,
            deferred: false,
            rows: 0,
            made: false,
            event: None,
            reached: false,
        };
        let call = write.call();
        r.open.push(write);
        if of_many_rows(method) {
            let parts = Parts {
                ok: true,
                fields: self.cap_set_field(method, table, args),
                ..Parts::default()
            };
            let event = self.cap_event(call, parts);
            self.cap_made(event);
        }
        true
    }

    /// The fields and values of a ModifyAll, as the fields take the values.
    fn cap_set_field(&mut self, method: RecordOp, table: u32, args: &[Value]) -> Option<Vec<FieldChange>> {
        if method != RecordOp::ModifyAll {
            return None;
        }
        let t = self.engine.tables.get(table as usize)?.clone()?;
        args.chunks_exact(2)
            .map(|pair| {
                let Value::Integer(pos) = pair[0] else { return None };
                let f = t.fields.get(pos as usize)?;
                let value = ops::convert(pair[1].clone(), &f.ty).ok()?;
                Some(FieldChange {
                    id: crate::refs::al_field_no(f.id),
                    name: f.name.clone(),
                    before: None,
                    after: Some(self.field_shown(&f.ty, &value)),
                })
            })
            .collect()
    }

    /// The event of the innermost write was made.
    fn cap_made(&mut self, event: Option<usize>) {
        if let Some(w) = self.recorder().and_then(|r| r.open.last_mut()) {
            w.made = true;
            w.event = event;
        }
    }

    /// The write `cap_write_open` opened on `rec` ended with `result`.
    #[cold]
    #[inline(never)]
    pub(crate) fn cap_write_close(&mut self, rec: &Rec, result: &Result<Value, Signal>) {
        let Some(r) = self.recorder() else { return };
        let Some(w) = r.open.pop() else { return };
        if w.row_of_bulk {
            return;
        }
        let failed = matches!(result, Err(_) | Ok(Value::Boolean(false)));
        if w.made {
            if let Some(e) = w.event.and_then(|i| r.out.writes.get_mut(i)) {
                // Code after the store write raised: the call failed, and its row stays in the store until a rollback
                // undoes it (`Recorder::reached`).
                e.ok &= !failed;
                e.rows = of_many_rows(w.operation).then_some(w.rows);
            }
            return;
        }
        let key = match (self.table(rec), rec.try_borrow()) {
            (Ok(t), Ok(st)) => self.cap_key(&t, &st.fields),
            _ => Vec::new(),
        };
        let ok = !failed && !w.deferred;
        let parts = Parts {
            ok,
            deferred: w.deferred && !failed,
            incomplete: ok,
            key,
            fields: None,
        };
        let event = self.cap_event(w.call(), parts);
        // A write that succeeded without a row the recorder saw put its row in the store all the same.
        if ok && let Some(r) = self.recorder() {
            r.reached(event, w.in_session_store);
        }
    }

    /// The error of the Insert that runs comes out later (`Session::defer_insert`).
    pub(crate) fn cap_write_deferred(&mut self) {
        if let Some(w) = self.recorder().and_then(|r| r.open.last_mut())
            && w.operation == RecordOp::Insert
        {
            w.deferred = true;
        }
    }

    /// A copy of `row`, which the store takes next, when the recorder wants it.
    #[inline]
    pub(crate) fn cap_row_copy(&self, row: &[Value]) -> Option<Vec<Value>> {
        self.cap_wants_row().then(|| row.to_vec())
    }

    /// The stored row of `rec`'s table under `pk`, when the recorder wants it. It counts as no operation of the store.
    #[inline]
    pub(crate) fn cap_row_before(
        &mut self,
        rec: &Rec,
        cx: &AccessContext,
        t: &TableDef,
        pk: &[Value],
    ) -> Option<Vec<Value>> {
        if !self.cap_wants_row() {
            return None;
        }
        let store = self.store_for(rec).ok()?;
        store.read_silently(|s| s.get(cx, t, pk).ok().flatten())
    }

    /// The rows of `rec`'s table that pass `filters`, when the recorder counts the rows of a delete in one step.
    #[inline]
    pub(crate) fn cap_rows_before(
        &mut self,
        rec: &Rec,
        cx: &AccessContext,
        t: &TableDef,
        filters: &[FieldFilter],
    ) -> Option<usize> {
        self.capture.as_ref()?.events.as_ref()?.open.last()?;
        let store = self.store_for(rec).ok()?;
        store.read_silently(|s| s.count(cx, t, filters).ok())
    }

    /// The store wrote the row of the write that runs: `before` is the row it replaced or deleted, `after` the one it holds now.
    #[inline]
    pub(crate) fn cap_row_stored(&mut self, t: &TableDef, before: Option<Vec<Value>>, after: Option<Vec<Value>>) {
        if self.capture.is_some() {
            self.cap_stored(t, before, after);
        }
    }

    #[cold]
    #[inline(never)]
    fn cap_stored(&mut self, t: &TableDef, before: Option<Vec<Value>>, after: Option<Vec<Value>>) {
        let Some(r) = self.recorder() else { return };
        let top = r.open.len().wrapping_sub(1);
        let Some(w) = r.open.last_mut() else { return };
        if of_many_rows(w.operation) {
            w.rows += 1;
            r.row_reached(top);
            return;
        }
        if w.row_of_bulk {
            let under = r.open.len().checked_sub(2);
            if let Some(i) = under
                && let Some(all) = r.open.get_mut(i)
            {
                all.rows += 1;
                r.row_reached(i);
            }
            return;
        }
        let call = w.call();
        let Some(row) = before.as_deref().or(after.as_deref()) else {
            return;
        };
        let parts = Parts {
            ok: true,
            key: self.cap_key(t, row),
            fields: Some(self.cap_changes(
                t,
                before.as_deref(),
                after.as_deref(),
                call.operation == RecordOp::Rename,
            )),
            ..Parts::default()
        };
        let event = self.cap_event(call, parts);
        self.cap_made(event);
        if let Some(r) = self.recorder() {
            r.row_reached(r.open.len().wrapping_sub(1));
        }
    }

    /// The store deleted `n` rows in one step (`cap_rows_before`) for the write that runs.
    pub(crate) fn cap_rows_deleted(&mut self, n: Option<usize>) {
        let Some(r) = self.recorder() else { return };
        let top = r.open.len().wrapping_sub(1);
        if let (Some(n), Some(w)) = (n, r.open.last_mut()) {
            w.rows += n;
            if n > 0 {
                r.row_reached(top);
            }
        }
    }

    /// The row `before` of `t`, a table that relates to the one a Rename renames, became `after` (`Session::propagate_rename`).
    /// `renamed`: its primary key changed.
    pub(crate) fn cap_related_row(&mut self, t: &TableDef, before: &[Value], after: Option<Vec<Value>>, renamed: bool) {
        let Some(after) = after else { return };
        let call = Call {
            operation: if renamed { RecordOp::Rename } else { RecordOp::Modify },
            run_trigger: None,
            table: t.object,
            temporary: false,
            by_platform: true,
        };
        let parts = Parts {
            ok: true,
            key: self.cap_key(t, before),
            fields: Some(self.cap_changes(t, Some(before), Some(&after), renamed)),
            ..Parts::default()
        };
        let event = self.cap_event(call, parts);
        // `Session::propagate_rename` writes the related rows to the session's store.
        if let Some(r) = self.recorder() {
            r.reached(event, true);
        }
    }

    /// The primary key of `row`.
    fn cap_key(&self, t: &TableDef, row: &[Value]) -> Vec<FieldValue> {
        (t.keys.first().into_iter().flatten())
            .filter_map(|&i| self.cap_field(t.fields.get(i)?, row.get(i)?))
            .collect()
    }

    /// The field `f` with `value`, as an event shows it.
    fn cap_field(&self, f: &al_data::FieldDef, value: &Value) -> Option<FieldValue> {
        Some(FieldValue {
            id: crate::refs::al_field_no(f.id),
            name: f.name.clone(),
            value: self.field_shown(&f.ty, value),
        })
    }

    /// The stored fields that differ between `before` and `after`; a missing row stands for one as `Init` gives it. Left out: the
    /// system fields, which every write stamps, and the primary key unless `with_key`, as the event has it beside them.
    fn cap_changes(
        &mut self,
        t: &TableDef,
        before: Option<&[Value]>,
        after: Option<&[Value]>,
        with_key: bool,
    ) -> Vec<FieldChange> {
        let initial = (before.is_none() || after.is_none()).then(|| self.initial_fields(t.object as usize));
        let initial = initial.as_deref().unwrap_or(&[]);
        let (old, new) = (before.unwrap_or(initial), after.unwrap_or(initial));
        (t.fields.iter().enumerate())
            .filter(|(i, f)| f.stored && f.id < 2_000_000_000 && (with_key || !t.keys[0].contains(i)))
            .filter_map(|(i, f)| {
                let (a, b) = (old.get(i)?, new.get(i)?);
                (!self.cap_same(a, b)).then(|| FieldChange {
                    id: crate::refs::al_field_no(f.id),
                    name: f.name.clone(),
                    before: before.map(|_| self.field_shown(&f.ty, a)),
                    after: after.map(|_| self.field_shown(&f.ty, b)),
                })
            })
            .collect()
    }

    /// Whether two values of one field are the same. Two that neither compare nor have a text count as different.
    fn cap_same(&self, a: &Value, b: &Value) -> bool {
        use al_builtins::format::format_value;
        if let (Value::Blob(a), Value::Blob(b)) = (a, b) {
            return std::sync::Arc::ptr_eq(a, b) || a.borrow().bytes == b.borrow().bytes;
        }
        match ops::compare(a, b) {
            Ok(o) => o.is_eq(),
            Err(_) => match (format_value(a, 0, 9, self), format_value(b, 0, 9, self)) {
                (Ok(a), Ok(b)) => a == b,
                _ => false,
            },
        }
    }

    /// Keeps the event of `call`, at the statement that runs. Its index in `RecordEvents::writes`; `None` past the bound.
    fn cap_event(&mut self, call: Call, parts: Parts) -> Option<usize> {
        let engine = self.engine.clone();
        let object = engine.program.objects.get(call.table as usize)?;
        let c = self.capture.as_mut()?;
        let here = Here::of(c);
        let r = c.events.as_mut()?;
        let seq = r.number();
        if !room(&r.out.writes, &mut r.out.truncated) {
            return None;
        }
        let variable = match call.by_platform || here.in_dependency {
            true => None,
            false => r.variable_at(&engine, &here, Called::Write),
        };
        r.out.writes.push(WriteEvent {
            seq,
            operation: call.operation,
            ok: parts.ok,
            error_deferred: parts.deferred,
            incomplete: parts.incomplete,
            run_trigger: call.run_trigger,
            table_id: object.id,
            table_name: object.name.clone(),
            temporary: call.temporary,
            by_platform: call.by_platform,
            in_dependency: here.in_dependency,
            key: parts.key,
            fields: parts.fields,
            rows: None,
            scope: here.scope,
            variable,
            statement: here.statement,
            loop_id: here.loop_id,
            iteration: here.iteration,
        });
        Some(r.out.writes.len() - 1)
    }

    /// A transaction ended, as `op`, by `by`: `Session::note_tx_end` (before its notes are taken) or
    /// `Session::undo_isolated_subscriber`. `None`: an end that is not reported, the runner's, the platform's or a background
    /// session's (maintainer, al-runner issue 10894, answers 2 and 7). Every end starts the writes of the next transaction.
    #[inline]
    pub(crate) fn cap_tx_end(&mut self, op: TxEndOp, by: Option<TxEndBy>) {
        if self.capture.is_some() {
            self.cap_end(op, by);
        }
    }

    #[cold]
    #[inline(never)]
    fn cap_end(&mut self, op: TxEndOp, by: Option<TxEndBy>) {
        let Some(c) = self.capture.as_mut() else { return };
        let (loop_id, iteration) = c.innermost();
        let Place { scope, statement, .. } = c.place();
        let Some(r) = c.events.as_mut() else { return };
        let written = std::mem::take(&mut r.tx_writes);
        let dropped = std::mem::replace(&mut r.tx_dropped, false);
        // A write still running when the transaction ends is one the next rollback undoes again once another of its
        // rows reaches the store (`Recorder::row_reached`).
        for w in &mut r.open {
            w.reached = false;
        }
        let Some(by) = by else { return };
        let seq = r.number();
        // The ends have a bound of their own, so an end past the bound of the writes is kept.
        if !room(&r.out.ends, &mut r.out.ends_truncated) {
            return;
        }
        let rollback = op == TxEndOp::Rollback;
        // What a rollback undid: the writes whose rows reached the session's store since the last end
        // (`Recorder::reached`), also those whose call failed after the store write.
        // A bulk write takes its `seq` when the call starts, before the writes of its triggers, and is put in the
        // list when its first row reaches the store: sort, so `undone` is in `seq` order.
        let undone = match rollback {
            true => {
                let mut seqs: Vec<u32> = (written.iter().filter_map(|&i| r.out.writes.get(i)))
                    .map(|w| w.seq)
                    .collect();
                seqs.sort_unstable();
                seqs
            }
            false => Vec::new(),
        };
        r.out.ends.push(TxEndEvent {
            seq,
            operation: op,
            by,
            undone,
            undone_incomplete: rollback && dropped,
            scope,
            statement,
            loop_id,
            iteration,
        });
    }
}
