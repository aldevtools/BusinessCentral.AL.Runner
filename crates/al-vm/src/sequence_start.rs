//! The number sequences as a test codeunit under TestIsolation = Codeunit found them, and what a failed test of it
//! takes back (al-testrun `isolation::after_test`).
//!
//! the number sequences as a test codeunit's tests found them (`SequenceStart`), what a failed test
//! takes back, and what a test reached of the table data (`DataAccess`: the store's reads and writes,
//! al-data `MemStore::accesses` and `writes`, the part of them inside table calls from AL code,
//! `al_table_call` for Record calls in `ctx.rs` and `counted_ref_op` for the RecordRef, FieldRef and
//! KeyRef methods of `measured_ref_method`, CompanyName calls, and other RecordRef, Query and session
//! builtin calls other than NumberSequence, `note_session_call`) with the point of the transaction log at each
//! `NumberSequence.Insert` (for `tx_changes.rs`), for al-testrun `isolation/failed_test.rs` and the model of
//! `sequence_tx.rs`. Entry points: `SequenceStart`, `DataAccess`, `data_access`.

use crate::Session;
use crate::isolated_carry::OneChange;
use crate::recmeta::{ISOLATION_READ_UNCOMMITTED, ISOLATION_UPDLOCK};
use crate::sessionops::Sequence;
use crate::storage_checkpoint::runner_rollback::Committed;
use crate::storage_kind::{StorageKind, StorageKinds};
use al_builtins::native::Signal;
use al_builtins::value::{LibraryValue, Value};
use std::collections::{HashMap, HashSet};

mod interval;
mod tx_changes;
pub use interval::{Interval, Reached};
pub(crate) use tx_changes::{RollbackBy, SequenceStep};

type Key = (String, String);

/// What a test reached of the table data, counted from the session's start ([`Session::data_access`]): two values compared
/// say what a test between them read or wrote (al-testrun `isolation/failed_test.rs`).
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub struct DataAccess {
    /// Reads and writes of the database's tables, by any caller.
    pub store: u64,
    /// The part of `store` that ran inside a table call from AL code: a method of a Record variable, or a RecordRef, FieldRef or
    /// KeyRef method [`measured_ref_method`] names (the outermost such call, so a trigger, subscriber or handler it runs
    /// counts with it).
    pub table_store: u64,
    /// The writes of `table_store`.
    pub table_writes: u64,
    /// The part of `table_store` whose outermost call was a RecordRef, FieldRef or KeyRef method.
    pub ref_store: u64,
    /// The part of `table_store` whose outermost call was Record.FindLast.
    pub find_last_store: u64,
    /// Outermost Record.FindLast calls from AL code.
    pub find_last_calls: u64,
    /// The calls of `find_last_calls` that failed.
    pub find_last_failures: u64,
    /// Outermost Record.SetRange calls from AL code.
    pub set_range_calls: u64,
    /// The part of `table_store` whose outermost call was Record.FindFirst.
    pub find_first_store: u64,
    /// Outermost Record.FindFirst calls from AL code.
    pub find_first_calls: u64,
    /// Outermost Record.ReadIsolation calls from AL code that set IsolationLevel::UpdLock.
    pub upd_lock_calls: u64,
    /// Outermost Record.SetFilter calls from AL code.
    pub set_filter_calls: u64,
    /// Calls of a method of a Record variable from AL code, a temporary one too.
    pub record_calls: u64,
    /// Outermost calls of a method of a temporary Record variable from AL code (one that a trigger or subscriber of a table
    /// call makes counts with that call).
    pub temporary_record_calls: u64,
    /// The Record.Init and Record.Insert calls of `temporary_record_calls`.
    pub temporary_insert_calls: u64,
    /// Calls of a RecordRef, FieldRef or KeyRef method [`measured_ref_method`] names from AL code.
    pub ref_calls: u64,
    /// The RecordRef.Open and RecordRef.Close calls of `ref_calls`.
    pub ref_open_close_calls: u64,
    /// The RecordRef.Close calls of `ref_open_close_calls`.
    pub ref_close_calls: u64,
    /// The RecordRef.FindFirst calls of `other_calls` from AL code outside a table call, on a RecordRef of the session's
    /// company that is not temporary, that did not fail (cells RC5 and RC29-RC30 of corpus PRs 1827 and 1833).
    pub ref_find_first_calls: u64,
    /// The reads of `store` inside the calls of `ref_find_first_calls`.
    pub ref_find_first_store: u64,
    /// Calls of the session builtin CompanyName from AL code outside a table call.
    pub company_name_calls: u64,
    /// The RecordRef calls of `other_calls` that the helper of corpus PR 1572 makes (GetLastEntryNoFromTable,
    /// SqFailedSeqFixture.al:189), on a RecordRef of the session's company that is not temporary and that did not fail:
    /// [`RefLoads`].
    pub ref_loads: RefLoads,
    /// Calls of a Page or TestPage method from AL code (counted in no other field).
    pub page_calls: u64,
    /// Calls from AL code of any other RecordRef, FieldRef or KeyRef method, of one on a temporary RecordRef or one of
    /// another company, of a Query method, and of a session builtin other than NumberSequence and CompanyName
    /// (IsolatedStorage, CompanyProperty, UserId, ...).
    pub other_calls: u64,
}

/// Where a `NumberSequence.Insert` and the Commit statement that kept it ran ([`Session::insert_committed`]).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum SequenceSite {
    /// The test codeunit's OnRun trigger.
    OnRun,
    /// A test method body.
    TestBody,
}

/// The counts behind [`DataAccess`] and when each number sequence was inserted (`tx_changes.rs`).
#[derive(Debug, Default)]
pub(crate) struct Notes {
    access: DataAccess,
    /// How many table calls from AL code are running ([`Session::al_table_call`]).
    table_depth: u32,
    /// Where in `tx_log` each number sequence was last inserted while the log was kept.
    inserted_at: HashMap<Key, usize>,
    /// The sequences inserted in the open transaction, each with where the Insert ran.
    inserts_open: Vec<(Key, SequenceSite)>,
    /// The sequences whose last Insert a Commit statement kept, with where both ran ([`Session::insert_committed`]).
    inserts_committed: HashMap<Key, SequenceSite>,
    /// Where the running code is ([`Session::at_sequence_site`]); `None`: in neither.
    pub(crate) site: Option<SequenceSite>,
    /// The sequences the session's baseline holds as a test method of an earlier codeunit inserted them
    /// (`Baseline::sequences_from_tests`), by their loose key.
    pub(crate) from_tests: HashSet<Key>,
    /// Per isolated storage slot changed since the last baseline: its one change, `None` when it is not followed
    /// (`isolated_carry.rs`).
    pub(crate) isolated_one_change: HashMap<(String, String), Option<OneChange>>,
    /// The isolated storage changes that no test method body made, or that a data source did (`isolated_carry.rs`); only
    /// grows.
    pub(crate) isolated_outside_tests: u64,
    /// A data source method is running ([`Session::in_data_source`]).
    pub(crate) in_data_source: bool,
    /// The isolated storage slots the session's baseline holds as followed changes of an earlier codeunit
    /// (`Baseline::isolated_from_disabled`).
    pub(crate) isolated_from_disabled: crate::IsoScope,
    /// What the next commit is the commit of ([`Session::commit_as`]).
    pub(crate) commit_by: Option<CommitBy>,
    /// The transaction ends and test method bodies since [`Session::note_tx_ends`]; `None` while not noted.
    tx_log: Option<Vec<TxPoint>>,
    /// The runner is one al-testrun `failed_test_runner_measured` names ([`Session::note_tx_ends`]).
    measured: bool,
    /// The Restarts and Deletes of number sequences in the open transaction (`tx_changes.rs`).
    tx_changes: HashMap<Key, tx_changes::TxChange>,
    /// What the next rollback inside a run is the rollback of ([`Session::note_rollback_by`]).
    rollback_by: Option<RollbackBy>,
    /// Per sequence with a step since the last baseline ([`Session::note_sequence_call`]): whether every step was a
    /// Restart and no rollback came after one. The one history `own_restart_pinned` runs clean.
    pub(crate) only_restarted: HashMap<Key, bool>,
    /// Sequences whose step an asserterror kept, until the next commit or rollback outside a run.
    held: HashSet<Key>,
    /// Sequences whose Delete an asserterror undid, until al-testrun reads them at the test's end
    /// ([`Session::take_deletes_undone`]).
    deletes_undone: Vec<Key>,
    /// The sequences `Next` or `Range` took numbers from since [`Session::take_numbers_taken`] (al-testrun
    /// `order_hint.rs`, ADR-070 decision 3).
    taken: std::collections::BTreeSet<Key>,
    /// The kinds of NumberSequence and IsolatedStorage calls since [`Session::start_counting_storage_calls`].
    storage_calls: StorageKinds,
    /// The sequences (company, name) those NumberSequence calls named ([`Session::sequence_calls`]).
    sequence_calls: std::collections::BTreeSet<Key>,
    /// The isolated storage slots those IsolatedStorage calls named ([`Session::isolated_calls`]).
    isolated_calls: crate::IsoScope,
    /// [`crate::StorageCalls::isolated_looked`] of those calls.
    isolated_looked: bool,
    /// [`crate::StorageCalls::isolated_read`] of those calls.
    isolated_read: crate::IsoScope,
    /// One of those calls named a followed key after an undone company open ([`crate::StorageCalls::unknown_key`]).
    pub(crate) isolated_unknown_key: bool,
    /// The runner-step depth up to which a call counts ([`Session::in_counted_runner_step`]).
    storage_counted_steps: u32,
}

/// Calls of the RecordRef methods the helper of corpus PR 1572 makes beside the measured ones ([`DataAccess::ref_loads`]).
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub struct RefLoads {
    /// RecordRef.ReadIsolation(IsolationLevel::ReadUncommitted).
    pub read_uncommitted: u64,
    /// RecordRef.ReadIsolation(IsolationLevel::UpdLock).
    pub upd_lock: u64,
    /// RecordRef.ReadIsolation with any other level.
    pub other_isolation: u64,
    /// RecordRef.SetLoadFields.
    pub set_load_fields: u64,
}

/// A point of a test codeunit's run that [`Session::note_tx_ends`] notes (al-testrun `isolation/failed_test.rs`).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct TxPoint {
    pub kind: TxPointKind,
    /// [`Session::data_access`] then.
    pub access: DataAccess,
}

/// What happened at a [`TxPoint`].
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum TxPointKind {
    /// A test method body began ([`Session::note_body`]).
    BodyStart,
    /// A test method body ended.
    BodyEnd,
    /// A transaction was committed, by this.
    Commit(CommitBy),
    /// A transaction was rolled back.
    Rollback,
}

/// What committed a transaction ([`TxPointKind::Commit`]).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum CommitBy {
    /// An AL `Commit()` statement.
    Statement,
    /// A guarded `Codeunit.Run`, which commits the run's own transaction.
    GuardedRun,
    /// The subscriber of an isolated event, which commits its own transaction.
    IsolatedEvent,
    /// Anything else (the runner, a TestIsolation boundary, an unguarded run).
    Other,
}

/// The number sequences when a test codeunit's tests begin (after its OnRun), and which of them the session had
/// restarted or deleted by then ([`Session::sequences_at_start`]).
#[derive(Debug, Clone, Default)]
pub struct SequenceStart {
    sequences: HashMap<Key, Sequence>,
    changed: HashMap<Key, (bool, bool)>,
}

impl SequenceStart {
    /// Whether the sequence `key` (company, name) was there.
    pub fn holds(&self, key: &Key) -> bool {
        self.sequences.contains_key(key)
    }

    /// [`Session::unkept_sequences_since`] as it was when `self` was taken.
    pub fn unkept_since(&self, start: &SequenceStart) -> Vec<Key> {
        unkept(start, &self.sequences, &self.changed)
    }
}

/// The sequences of `start` that `now` (with its restart and delete flags `flags`) holds restarted, deleted or otherwise
/// changed, sorted. Numbers taken by `Next` count as kept (the file header of corpus:"LT Y56 D1 Deletes").
fn unkept(start: &SequenceStart, now: &HashMap<Key, Sequence>, flags: &HashMap<Key, (bool, bool)>) -> Vec<Key> {
    let mut unkept: Vec<Key> = start
        .sequences
        .iter()
        .filter(|&(k, then)| {
            let untouched = flags.get(k) == start.changed.get(k);
            !(untouched
                && now.get(k).is_some_and(|now| {
                    now == then
                        || (now.seed == then.seed
                            && now.increment == then.increment
                            && now.last.is_some()
                            && now.last != then.last)
                }))
        })
        .map(|(k, _)| k.clone())
        .collect();
    unkept.sort();
    unkept
}

/// The RecordRef, FieldRef and KeyRef methods the cells of corpus PR 1468 call in a failed test (codeunit 76240 "LT SQ Ref Access",
/// SqRecordRefFail.al:44-160: GetNewRecNo, GetNewLineNo, LastLineByRef, InsertByRef, OpenOnly, MockInsert), by catalog id.
pub(crate) fn measured_ref_method(id: &str) -> bool {
    // `FieldRef.SetRange` keeps its catalog id whichever way lowering wrote its arguments (`setrange_convert`).
    let (id, _) = crate::setrange_convert::catalog_id(id);
    matches!(
        id.split('#').next(),
        Some(
            "RecordRef.Open"
                | "RecordRef.Close"
                | "RecordRef.GetTable"
                | "RecordRef.GetTableVariant"
                | "RecordRef.Number"
                | "RecordRef.KeyIndex"
                | "RecordRef.Field"
                | "RecordRef.FindLast"
                | "RecordRef.Insert"
                | "KeyRef.FieldCount"
                | "KeyRef.FieldIndex"
                | "FieldRef.Number"
                | "FieldRef.Value"
                | "FieldRef.SetRange"
        )
    )
}

/// A table call from AL code ([`Session::al_table_call`]).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum TableCall<'a> {
    /// A method of a Record variable: `op`, which one as far as [`DataAccess`] counts it; `temporary`, the record is
    /// temporary.
    Record { op: RecordCall, temporary: bool },
    /// A RecordRef, FieldRef or KeyRef method [`measured_ref_method`] names, by catalog id.
    Ref(&'a str),
}

/// A Record method as [`DataAccess`] counts it ([`TableCall::Record`]).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum RecordCall {
    FindLast,
    FindFirst,
    SetRange,
    SetFilter,
    /// Record.ReadIsolation setting IsolationLevel::UpdLock.
    UpdLock,
    /// Record.Init or Record.Insert, counted only on a temporary Record (`DataAccess::temporary_insert_calls`).
    InitOrInsert,
    Other,
}

impl RecordCall {
    /// The Record method `method` called with `args`.
    pub(crate) fn of(method: al_builtins::record_op::RecordOp, args: &[Value]) -> RecordCall {
        use al_builtins::record_op::RecordOp;
        match method {
            RecordOp::FindLast => RecordCall::FindLast,
            RecordOp::FindFirst => RecordCall::FindFirst,
            RecordOp::SetRange => RecordCall::SetRange,
            RecordOp::SetFilter => RecordCall::SetFilter,
            RecordOp::ReadIsolation if is_level(args, ISOLATION_UPDLOCK) => RecordCall::UpdLock,
            RecordOp::Init | RecordOp::Insert => RecordCall::InitOrInsert,
            _ => RecordCall::Other,
        }
    }
}

/// `args` is the IsolationLevel member of index `level` (`recmeta::ISOLATION_*`).
fn is_level(args: &[Value], level: i32) -> bool {
    matches!(args.first(), Some(Value::Option(i, _)) if *i == level)
}

impl Session {
    /// What AL code reached of the table data so far.
    pub fn data_access(&self) -> DataAccess {
        DataAccess {
            store: self.store.accesses(),
            ..self.access_notes.access
        }
    }

    /// Runs `call`, the table call `kind` from AL code, and counts it with what it read and wrote ([`DataAccess`]).
    pub(crate) fn al_table_call<V>(
        &mut self,
        kind: TableCall,
        call: impl FnOnce(&mut Session) -> Result<V, Signal>,
    ) -> Result<V, Signal> {
        let outermost = self.access_notes.table_depth == 0;
        let access = &mut self.access_notes.access;
        match kind {
            TableCall::Record { op, temporary } => {
                access.record_calls += 1;
                access.temporary_record_calls += u64::from(temporary && outermost);
                access.temporary_insert_calls += u64::from(temporary && outermost && op == RecordCall::InitOrInsert);
                access.find_last_calls += u64::from(op == RecordCall::FindLast && outermost);
                access.find_first_calls += u64::from(op == RecordCall::FindFirst && outermost);
                access.set_range_calls += u64::from(op == RecordCall::SetRange && outermost);
                access.upd_lock_calls += u64::from(op == RecordCall::UpdLock && outermost);
                access.set_filter_calls += u64::from(op == RecordCall::SetFilter && outermost);
            }
            TableCall::Ref(id) => {
                access.ref_calls += 1;
                // The calls of OpenOnly (SqRecordRefFail.al:141), the one cell of corpus PR 1468 whose RecordRef calls read no table.
                let method = id.split('#').next();
                access.ref_open_close_calls += u64::from(matches!(method, Some("RecordRef.Open" | "RecordRef.Close")));
                access.ref_close_calls += u64::from(method == Some("RecordRef.Close"));
            }
        }
        let (store, writes) = (self.store.accesses(), self.store.writes());
        self.access_notes.table_depth += 1;
        let out = call(self);
        self.access_notes.table_depth -= 1;
        if self.access_notes.table_depth == 0
            && matches!(
                kind,
                TableCall::Record {
                    op: RecordCall::FindLast,
                    ..
                }
            )
        {
            self.access_notes.access.find_last_failures += u64::from(out.is_err());
        }
        if self.access_notes.table_depth == 0 {
            let read = self.store.accesses().saturating_sub(store);
            let access = &mut self.access_notes.access;
            access.table_store += read;
            access.table_writes += self.store.writes().saturating_sub(writes);
            match kind {
                TableCall::Ref(_) => access.ref_store += read,
                TableCall::Record {
                    op: RecordCall::FindLast,
                    ..
                } => access.find_last_store += read,
                TableCall::Record {
                    op: RecordCall::FindFirst,
                    ..
                } => access.find_first_store += read,
                TableCall::Record { .. } => {}
            }
        }
        out
    }

    /// A RecordRef, FieldRef or KeyRef method called from AL code: a table call when [`measured_ref_method`] names it and its
    /// RecordRef is neither temporary nor of another company than the session's; other access too when it is not, or when
    /// the call failed, which no cell of corpus PR 1468 does ([`DataAccess`]).
    pub(crate) fn counted_ref_op(
        &mut self,
        id: &str,
        mut receiver: Option<&mut Value>,
        args: &mut [Value],
    ) -> Result<Value, Signal> {
        if !measured_ref_method(id) {
            self.note_other_access();
            // The RecordRef calls of the helper of corpus PR 1572 beside the measured ones (GetLastEntryNoFromTable,
            // SqFailedSeqFixture.al:189), told apart by the isolation level they set.
            let load: Option<fn(&mut RefLoads) -> &mut u64> =
                match crate::setrange_convert::catalog_id(id).0.split('#').next() {
                    Some("RecordRef.SetLoadFields") => Some(|l| &mut l.set_load_fields),
                    Some("RecordRef.ReadIsolation") if is_level(args, ISOLATION_READ_UNCOMMITTED) => {
                        Some(|l| &mut l.read_uncommitted)
                    }
                    Some("RecordRef.ReadIsolation") if is_level(args, ISOLATION_UPDLOCK) => Some(|l| &mut l.upd_lock),
                    Some("RecordRef.ReadIsolation") => Some(|l| &mut l.other_isolation),
                    _ => None,
                };
            let (outermost, store) = (self.access_notes.table_depth == 0, self.store.accesses());
            let out = self.ref_op(id, receiver.as_deref_mut(), args);
            if crate::setrange_convert::catalog_id(id).0.split('#').next() == Some("RecordRef.FindFirst")
                && outermost
                && out.is_ok()
                && self.ref_of_session_table(receiver.as_deref())
            {
                let access = &mut self.access_notes.access;
                access.ref_find_first_calls += 1;
                access.ref_find_first_store += self.store.accesses().saturating_sub(store);
            }
            if let Some(count) = load.filter(|_| out.is_ok() && self.ref_of_session_table(receiver.as_deref())) {
                *count(&mut self.access_notes.access.ref_loads) += 1;
            }
            return out;
        }
        let out = self.al_table_call(TableCall::Ref(id), |s| s.ref_op(id, receiver.as_deref_mut(), args));
        if out.is_err() || !self.ref_of_session_table(receiver.as_deref()) {
            self.note_other_access();
        }
        out
    }

    /// The RecordRef of `receiver` (a RecordRef, a FieldRef or KeyRef into one, or a closed RecordRef) is not temporary and
    /// opened in the session's company, as the RecordRefs of corpus PR 1468 are.
    fn ref_of_session_table(&self, receiver: Option<&Value>) -> bool {
        let Some(Value::Library(_, lib)) = receiver else {
            return false;
        };
        match &*lib.borrow() {
            LibraryValue::RecordRef(rec)
            | LibraryValue::FieldRef(rec, _)
            | LibraryValue::KeyFieldRef(rec, _)
            | LibraryValue::KeyRef(rec, _) => {
                let rec = rec.borrow();
                !rec.temporary && rec.company.as_deref().is_none_or(|c| c == &*self.cx.company)
            }
            LibraryValue::ClosedRecordRef(_) => true,
            _ => false,
        }
    }

    /// AL code called a RecordRef, FieldRef, KeyRef or Query method, or a session builtin other than NumberSequence
    /// ([`DataAccess::other_calls`]). A call that code of Microsoft's apps makes while a Record call from AL code runs counts
    /// with that Record call instead: the Record writes of corpus PR 1465 ran on BC with Microsoft's apps, whose global
    /// triggers run under a table's first insert (the System Application's, which call CurrentDateTime and CompanyName).
    pub(crate) fn note_other_access(&mut self) {
        if self.access_notes.table_depth > 0 && self.running_microsoft_code() {
            return;
        }
        self.access_notes.access.other_calls += 1;
    }

    /// AL code called the session builtin `id`: NumberSequence methods are not counted, CompanyName has its own count
    /// (Library - Utility.GetNewLineNo passes it to RecordRef.Open, SqRecordRefFail.al:80), any other is other access.
    /// A CompanyName call made while a table call runs counts with that table call, in any app's code: the first write
    /// of cell X3 of corpus PR 2429 (SeqLaterCodeunitCodeunit.al:67 Seed) runs the GetDatabaseTableTriggerSetup subscribers
    /// of the corpus app's dependency (LmXaLoginCaches.al), which call it (assumption `disabled-delete-outlives-asserterror`).
    pub(crate) fn note_session_call(&mut self, id: al_ir::BuiltinId) {
        if crate::sessionops::number_sequence_method(id).is_some() {
            return;
        }
        if id != al_builtins::builtin_id::ids::DATABASE_COMPANYNAME_1 {
            return self.note_other_access();
        }
        if self.access_notes.table_depth == 0 {
            self.access_notes.access.company_name_calls += 1;
        }
    }

    /// The rollback about to run is that of an asserterror or of a failed guarded `Codeunit.Run`.
    pub(crate) fn rollback_by_trapped_error(&self) -> bool {
        matches!(
            self.access_notes.rollback_by,
            Some(RollbackBy::AssertError { .. } | RollbackBy::GuardedRun)
        )
    }

    /// The rollback about to run is a failed run's ([`RollbackBy::GuardedRun`], [`RollbackBy::OtherInRun`],
    /// [`RollbackBy::FailedCommit`]), not an asserterror's or the runner's.
    pub(crate) fn rollback_by_failed_run(&self) -> bool {
        matches!(
            self.access_notes.rollback_by,
            Some(RollbackBy::GuardedRun | RollbackBy::OtherInRun | RollbackBy::FailedCommit)
        )
    }

    /// AL code called a Page or TestPage method ([`DataAccess::page_calls`]).
    pub(crate) fn note_page_call(&mut self) {
        self.access_notes.access.page_calls += 1;
    }

    /// The innermost running frame is code of Microsoft's apps ([`Session::of_microsoft_app`]).
    fn running_microsoft_code(&self) -> bool {
        self.frames
            .last()
            .is_some_and(|o| self.of_microsoft_app(self.engine.program.objects[*o].app))
    }

    /// `NumberSequence.Insert` makes the sequence `key`, and notes where in the transaction log.
    pub(crate) fn insert_sequence(&mut self, key: Key, sequence: Sequence) {
        if let Some(log) = &self.access_notes.tx_log {
            self.access_notes.inserted_at.insert(key.clone(), log.len());
        }
        self.access_notes.inserts_committed.remove(&key);
        if let Some(site) = self.access_notes.site {
            self.access_notes.inserts_open.push((key.clone(), site));
        }
        self.sequences.insert(key, sequence);
    }

    /// Where the last `NumberSequence.Insert` of `key` and the Commit statement that ended its transaction both ran: in
    /// the codeunit's OnRun trigger, as the Commit of "SQFI Setup F" does (corpus:"SQFI F CM C A"/A_DrawThenCommitKind), or
    /// in one test method body (corpus-pr2492:"SQDN R W2", assumption `disabled-test-sequence-next-codeunit`). `None`:
    /// another commit (a test's end, a run's), a rollback, an Insert and a Commit at two sites, or code that is neither.
    pub(crate) fn insert_committed(&self, key: &Key) -> Option<SequenceSite> {
        self.access_notes.inserts_committed.get(key).copied()
    }

    /// Runs `f` as code at `site` (al-testrun: the test codeunit's OnRun trigger, a test method body).
    pub fn at_sequence_site<V>(&mut self, site: SequenceSite, f: impl FnOnce(&mut Session) -> V) -> V {
        let before = self.access_notes.site.replace(site);
        let out = f(self);
        self.access_notes.site = before;
        out
    }

    /// `NumberSequence.Next` or `Range` took numbers from the sequence `key` ([`Session::take_numbers_taken`]).
    pub(crate) fn note_numbers_taken(&mut self, key: &Key) {
        if !self.access_notes.taken.contains(key) {
            self.access_notes.taken.insert(key.clone());
        }
    }

    /// Counts the NumberSequence and IsolatedStorage calls of this session from zero ([`Session::storage_calls`]).
    pub fn start_counting_storage_calls(&mut self) {
        self.access_notes.storage_calls = StorageKinds::NONE;
        self.access_notes.sequence_calls.clear();
        self.access_notes.isolated_calls = Default::default();
        self.access_notes.isolated_looked = false;
        self.access_notes.isolated_read = Default::default();
        self.access_notes.isolated_unknown_key = false;
    }

    /// The counted calls so far ([`Session::storage_calls`]), taken out: the count starts from zero. A caller that wants a
    /// stretch of a run apart (al-testrun `run.rs`: one test, `PerTest`) takes the calls before it and keeps them apart;
    /// it puts the union back once, with [`Session::add_storage_calls`], when the codeunit ends.
    pub fn take_storage_calls(&mut self) -> crate::StorageCalls {
        crate::StorageCalls {
            kinds: std::mem::replace(&mut self.access_notes.storage_calls, StorageKinds::NONE),
            sequences: std::mem::take(&mut self.access_notes.sequence_calls),
            isolated: std::mem::take(&mut self.access_notes.isolated_calls),
            isolated_looked: std::mem::take(&mut self.access_notes.isolated_looked),
            isolated_read: std::mem::take(&mut self.access_notes.isolated_read),
            unknown_key: std::mem::take(&mut self.access_notes.isolated_unknown_key),
        }
    }

    /// Adds `calls` to the counted ones ([`Session::take_storage_calls`]).
    pub fn add_storage_calls(&mut self, calls: &crate::StorageCalls) {
        self.access_notes.storage_calls |= calls.kinds;
        self.access_notes.sequence_calls.extend(calls.sequences.iter().cloned());
        self.access_notes.isolated_calls.merge(&calls.isolated);
        self.access_notes.isolated_looked |= calls.isolated_looked;
        self.access_notes.isolated_read.merge(&calls.isolated_read);
        self.access_notes.isolated_unknown_key |= calls.unknown_key;
    }

    /// The isolated storage slots the counted IsolatedStorage calls named ([`Session::storage_calls`]); `Any` when a call
    /// named none ([`crate::IsoScope`]).
    pub fn isolated_calls(&self) -> &crate::IsoScope {
        &self.access_notes.isolated_calls
    }

    /// The sequences (company, name) the counted NumberSequence calls named ([`Session::storage_calls`]): a call reads
    /// only the sequence it names, so a run that named none of the sequences a carry changed saw what a fresh store holds.
    pub fn sequence_calls(&self) -> &std::collections::BTreeSet<(String, String)> {
        &self.access_notes.sequence_calls
    }

    /// The kinds of NumberSequence and IsolatedStorage calls of this session since [`Session::start_counting_storage_calls`],
    /// made outside the test runner's steps ([`Session::in_runner_step`]) or in [`Session::in_counted_runner_step`].
    /// They are the only calls that read or change what a number sequence or isolated storage holds (`sessionops.rs`
    /// `session_op`), so a session with none saw nothing of it through its tests, their handlers and the counted steps
    /// (al-testrun `carry_after.rs`, the roots main's static reach walked).
    pub fn storage_calls(&self) -> StorageKinds {
        self.access_notes.storage_calls
    }

    /// Runs `f`, a step of the test runner ([`Session::in_runner_step`]) whose storage calls count as the test codeunit's
    /// own ([`Session::storage_calls`]): the codeunit's OnRun (al-testrun `run.rs`), a root of main's static reach.
    pub fn in_counted_runner_step<T>(&mut self, f: impl FnOnce(&mut Self) -> T) -> T {
        let writes = self.tx.write_counts.all;
        let r = self.in_runner_step(|s| {
            let counted = std::mem::replace(&mut s.access_notes.storage_counted_steps, s.runner_steps);
            let r = f(s);
            s.access_notes.storage_counted_steps = counted;
            r
        });
        self.runner_log_on_run(writes);
        r
    }

    /// The code that runs is the test codeunit's own, not a step of the test runner around a test.
    pub(crate) fn outside_uncounted_step(&self) -> bool {
        self.runner_steps <= self.access_notes.storage_counted_steps
    }

    /// A NumberSequence or IsolatedStorage call of `kind` begins ([`Session::storage_calls`]).
    pub(crate) fn note_storage_call(&mut self, kind: StorageKind) {
        if self.outside_uncounted_step() {
            self.access_notes.storage_calls = self.access_notes.storage_calls.with(kind);
        }
    }

    /// A NumberSequence call named the sequence `key` ([`Session::sequence_calls`]), counted as [`Session::note_storage_call`].
    pub(crate) fn note_sequence_named(&mut self, key: &Key) {
        if self.outside_uncounted_step() {
            self.access_notes.sequence_calls.insert(key.clone());
        }
    }

    /// The IsolatedStorage call `method` named the slot of `scope` and `key` ([`crate::storage_kind::iso_named`]), counted as
    /// [`Session::note_storage_call`].
    pub(crate) fn note_isolated_named(&mut self, method: &str, scope: &str, key: &str) {
        if self.outside_uncounted_step() {
            let slot = crate::storage_kind::iso_named(method, scope, key);
            let looked = matches!(method, "Contains" | "Delete");
            self.access_notes.isolated_calls.merge(&slot);
            if matches!(method, "Get" | "Contains") {
                self.access_notes.isolated_read.merge(&slot);
            }
            self.access_notes.isolated_looked |= looked;
            if let Some(track) = self.si_track.as_mut() {
                track.note_look(&crate::StorageCalls {
                    kinds: crate::StorageKinds::default().with(StorageKind::IsolatedStorage),
                    isolated: slot,
                    isolated_looked: looked,
                    ..Default::default()
                });
            }
        }
    }

    /// The sequences (company, name) the session took numbers from since the last call, and starts the next count.
    pub fn take_numbers_taken(&mut self) -> std::collections::BTreeSet<Key> {
        std::mem::take(&mut self.access_notes.taken)
    }

    /// From now on every transaction end and test method body is noted (`Notes::tx_log`), and every
    /// `NumberSequence.Insert`, until [`Session::stop_noting_tx_ends`]; `measured`: the runner is one al-testrun
    /// `failed_test_runner_measured` names.
    pub fn note_tx_ends(&mut self, measured: bool) {
        self.access_notes.tx_log = Some(Vec::new());
        self.access_notes.measured = measured;
        self.access_notes.inserted_at.clear();
    }

    /// Ends [`Session::note_tx_ends`].
    pub fn stop_noting_tx_ends(&mut self) {
        self.access_notes.tx_log = None;
        self.access_notes.measured = false;
        self.access_notes.deletes_undone.clear();
        self.access_notes.inserted_at.clear();
    }

    /// The target is BC 29: corpus PRs 1572 and 1573 measured their cells on BC 29.0 alone (the `probe` texts of the
    /// assumptions `sequence-after-failed-test` and `existing-sequence-asserterror`), so the arms only they pin answer
    /// there alone; on BC 27 and 28 those shapes refuse.
    pub fn sequence_cells_measured_major(&self) -> bool {
        self.engine.target.as_ref().map_or(29, |t| t.bc.major) == 29
    }

    /// A test method body begins (`start`) or ends: noted while [`Session::note_tx_ends`] notes.
    pub fn note_body(&mut self, start: bool) {
        self.end_body_refusals();
        self.note_tx_point(match start {
            true => TxPointKind::BodyStart,
            false => TxPointKind::BodyEnd,
        });
        self.note_sequence_tx_body(start);
    }

    /// Commits the open transaction as the commit of `by` (an AL `Commit()`, a guarded `Codeunit.Run`, an isolated
    /// event's subscriber, or the end of a transaction world an unguarded run began). Every commit AL code reaches comes
    /// here or to [`Session::commit_world`]: the runner log counts each one (`Session::runner_log_commit`).
    pub(crate) fn commit_as(&mut self, by: CommitBy) {
        let committed = match by {
            CommitBy::Statement => Committed::Statement,
            _ => Committed::Run,
        };
        self.commit_logged(by, committed);
    }

    /// Commits the open transaction at the end of a transaction world a report run, an XMLport import or a TestPage
    /// operation began (`CommitBy::Other`); the runner log counts it apart ([`Committed::World`]).
    pub(crate) fn commit_world(&mut self) {
        self.commit_logged(CommitBy::Other, Committed::World);
    }

    fn commit_logged(&mut self, by: CommitBy, committed: Committed) {
        self.runner_log_commit(committed);
        self.access_notes.commit_by = Some(by);
        self.commit_transaction();
        if let Some(c) = &mut self.tx.last_commit {
            c.statement = by == CommitBy::Statement;
        }
    }

    /// A transaction ended (`commit`: by a commit), noted while [`Session::note_tx_ends`] notes. The record events hear of
    /// it first, while the notes still say who ended it.
    pub(crate) fn note_tx_end(&mut self, commit: bool) {
        if self.capture.is_some() {
            let op = match commit {
                true => crate::TxEndOp::Commit,
                false => crate::TxEndOp::Rollback,
            };
            self.cap_tx_end(op, self.reported_tx_end(commit));
        }
        self.settle_tx_changes(commit);
        let by = self.access_notes.commit_by.take().unwrap_or(CommitBy::Other);
        let inserted = std::mem::take(&mut self.access_notes.inserts_open);
        if commit && by == CommitBy::Statement {
            let here = self.access_notes.site;
            let same = inserted.into_iter().filter(|(_, site)| Some(*site) == here);
            self.access_notes.inserts_committed.extend(same);
        }
        self.isolated_subscriber_tx_end(commit);
        self.note_tx_point(match commit {
            true => TxPointKind::Commit(by),
            false => TxPointKind::Rollback,
        });
    }

    /// What the record events name the end [`Session::note_tx_end`] notes now (ADR-030 amendment 2026-12-19): an end that AL
    /// code reached in the test's own session, by the note its owner left. `None`: no note (the runner's ends, the seeding
    /// commits) or a background session's end, which no corpus test pins (maintainer, al-runner issue 10894, answers 2 and 7).
    fn reported_tx_end(&self, commit: bool) -> Option<crate::TxEndBy> {
        use crate::TxEndBy as By;
        let notes = &self.access_notes;
        match (self.background_session, commit, notes.commit_by, notes.rollback_by) {
            (false, true, Some(CommitBy::Statement), _) => Some(By::Statement),
            (false, true, Some(CommitBy::GuardedRun), _) => Some(By::GuardedRun),
            (false, true, Some(CommitBy::IsolatedEvent), _) => Some(By::IsolatedEvent),
            (false, true, Some(CommitBy::Other), _) => Some(By::Run),
            (false, false, _, Some(RollbackBy::AssertError { .. })) => Some(By::AssertError),
            (false, false, _, Some(RollbackBy::GuardedRun)) => Some(By::GuardedRun),
            (false, false, _, Some(RollbackBy::FailedCommit)) => Some(By::FailedCommit),
            (false, false, _, Some(RollbackBy::OtherInRun)) => Some(By::Run),
            _ => None,
        }
    }

    fn note_tx_point(&mut self, kind: TxPointKind) {
        if self.access_notes.tx_log.is_none() {
            return;
        }
        let access = self.data_access();
        if let Some(log) = &mut self.access_notes.tx_log {
            log.push(TxPoint { kind, access });
        }
    }

    /// The number sequences now, for [`Session::drop_sequences_inserted_since`].
    pub fn sequences_at_start(&self) -> SequenceStart {
        SequenceStart {
            sequences: self.sequences.clone(),
            changed: self.change_flags(),
        }
    }

    fn change_flags(&self) -> HashMap<Key, (bool, bool)> {
        self.sequences_changed
            .iter()
            .map(|(k, c)| (k.clone(), (c.restarted, c.deleted)))
            .collect()
    }

    /// A test of a codeunit under TestIsolation = Codeunit failed: every sequence that `start` did not hold is gone,
    /// as its `NumberSequence.Insert` is rolled back with the failed test, also when an earlier test that passed made it
    /// (corpus:"LT DJ Isol After Rollback"/S3_NextOnNumberSequence S3 inserts, S4 fails at corpus:"LT DJ Isol After Rollback"/S4_CounterRowRolledBack,
    /// and S8 corpus:"LT DJ Isol After Rollback"/S8_NumberSequenceStillExists, S9 corpus:"LT DJ Isol After Rollback"/S9_NumberSequenceNotReset find the sequence gone: oracle/28/xunit-isolation-codeunit.xml, BC 28.4, runner
    /// 61301). Without a failed test in between, a later test of the codeunit sees the new sequence
    /// (the file header of corpus:"LT Y56 D1 Deletes", under 130450).
    /// Numbers taken by `Next` from a sequence of `start` are kept, as they are when the codeunit's writes are rolled
    /// back at its end (the file header of corpus:"LT Y56 D1 Deletes"). `None`: no sequence was new. `Some(true)`: the new ones were removed.
    /// `Some(false)`: a sequence of `start` was restarted, deleted or otherwise changed since, which no probe measures;
    /// the new ones are removed, `start`'s are left as they are.
    pub fn drop_sequences_inserted_since(&mut self, start: &SequenceStart) -> Option<bool> {
        let before = self.sequences.len();
        self.sequences.retain(|k, _| start.sequences.contains_key(k));
        let dropped = self.sequences.len() != before;
        let kept = self.unkept_sequences_since(start).is_empty();
        match (dropped, kept) {
            (_, false) => Some(false),
            (true, true) => Some(true),
            (false, true) => None,
        }
    }

    /// The sequences `start` did not hold, sorted. A failed test under TestIsolation = Codeunit is undone back to its
    /// last `Commit()` (the file header of corpus:"LT SD Isol Commit Error" under runner 61301,
    /// measured for rows); what that leaves of a new sequence after a `Commit()` is not measured. Call before
    /// [`Session::drop_sequences_inserted_since`].
    pub fn sequences_inserted_since(&self, start: &SequenceStart) -> Vec<Key> {
        let mut new: Vec<Key> = self
            .sequences
            .keys()
            .filter(|k| !start.sequences.contains_key(*k))
            .cloned()
            .collect();
        new.sort();
        new
    }

    /// The sequences of `start` that were restarted, deleted or otherwise changed since, sorted: what a failed test's
    /// rollback leaves of them under TestIsolation = Codeunit is not measured. Numbers taken by `Next` count as kept
    /// (the file header of corpus:"LT Y56 D1 Deletes").
    pub fn unkept_sequences_since(&self, start: &SequenceStart) -> Vec<Key> {
        unkept(start, &self.sequences, &self.change_flags())
    }
}
