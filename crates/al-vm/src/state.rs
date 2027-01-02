//! Sub-states of a [`Session`] (ADR-037 item 3): fields that belong together, so `Session` stays readable.
//!
//! Sub-states of `Session`: `TxState` (what ends with the open transaction is `OpenTx`, which a
//! Commit and a rollback reset in one step, `Session::end_open_transaction`; its locks are `TxLocks`;
//! how far the transaction has started is `transactions::TxPhase`), `UiState`, `PageClients`,
//! `EventState`, `CoverageState`, `ReportState` (the .NET host state is `dotnet::DotNetState`).

use super::*;
use al_builtins::value::TableWritten;

/// Which duplicate-key errors are raised at once (`TxState::immediate_errors`).
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(crate) enum ImmediateErrors {
    No,
    /// Those of every Insert that runs, also one of a trigger.
    All,
    /// Only that of the page's own Insert, made with this many frames on the call stack.
    OwnInsert(usize),
}

/// Transactions: the depth of transaction-beginning constructs, and where the open transaction stands.
pub(crate) struct TxState {
    /// Nesting depth of constructs that begin a transaction of their own (`Codeunit.Run`,
    /// a TestPage operation); a `TransactionModel::None` test may write inside them.
    pub(crate) tx_world: usize,
    /// The `[CommitBehavior]` of the innermost procedure that declares one.
    pub(crate) commit_behavior: transactions::CommitBehavior,
    /// How far the transaction has started since the test method began or the last `Commit()`: nothing yet, a read call or a
    /// write call (also a DeleteAll that finds no row). `CurrentTransactionType` depends on it (`transactions.rs`). A Commit or
    /// a rollback ends a write phase (`Session::end_open_transaction`); a read phase stays.
    pub(crate) phase: transactions::TxPhase,
    /// What ran since the last Commit statement or the test method's start (`transaction_type.rs`).
    pub(crate) steps: crate::transaction_type::TxSteps,
    /// `steps` where the outermost asserterror that runs, or ended last, began.
    pub(crate) assert_entry_steps: crate::transaction_type::TxSteps,
    /// A report of any kind ran in this test codeunit (`Session::note_type_at_report`).
    pub(crate) report_ran: bool,
    /// What the report that starts now does to the type.
    pub(crate) after_report: crate::transaction_type::AfterReport,
    /// `Database.CurrentTransactionType`: a member index of the TransactionType option. A session starts at 0, UpdateNoLocks,
    /// and so does the first test method of a codeunit; a later test method starts with the type the one before it left
    /// (`start_test_method`), and a Commit keeps it.
    pub(crate) transaction_type: i32,
    /// What `transaction_type` rests on when no corpus case pins it (`Session::transaction_type_seen`): the assumptions it
    /// went through (a Commit kept it, al-runner issue 8605; a test method before left it, 8606). A set that takes effect
    /// clears it.
    pub(crate) type_origin: crate::transaction_type::TypeOrigin,
    /// The type the last test method under TransactionModel None left, and what it rests on: such tests have a type of their
    /// own (`Session::carried_type_under`).
    pub(crate) none_type: (i32, crate::transaction_type::TypeOrigin),
    /// The type when all test methods shared one and no report changed it: where `transaction_type` is the same UpdateNoLocks,
    /// it rests on no assumption (`Session::mark_carried_type`).
    pub(crate) one_type: i32,
    /// How the test method that ends now ended, until `Session::test_method_ended`.
    pub(crate) left: crate::transaction_type::TypeLeft,
    /// A test method of this codeunit has ended (`Session::test_method_ended`): the next one starts with the type it left.
    pub(crate) test_ended: bool,
    /// The rollback of an asserterror in the code of the test ended the test runner's transaction in a codeunit's first test
    /// method (`OpenTx::runner_tx`) in another state than the cells (`Session::first_test_rollback_pinned`), and no Commit came
    /// after it: a set of the type then rests on
    /// `first-test-rollback-ends-runner-transaction`.
    pub(crate) runner_tx_rolled_back: bool,
    /// `Database.LockTimeout`: whether a lock wait ends in a timeout error.
    pub(crate) lock_timeout: bool,
    /// `Database.LockTimeoutDuration` in milliseconds.
    pub(crate) lock_timeout_duration: i64,
    /// The highest rowversion handed out when the last `Commit` ran: rows at or below it are durable.
    pub(crate) committed_row_version: i64,
    /// The row versions (first, last) each one-statement ModifyAll handed out (`Session::note_set_versions`). A Commit keeps
    /// them; after a rollback no row has the undone ones.
    pub(crate) set_versions: Vec<(i64, i64)>,
    /// The database store's change counter when the last Commit or rollback ran: with `writes` it tells whether every write
    /// since was a Record Insert, Modify or Delete (`Session::stale_verdict`, al-runner issue 6028).
    pub(crate) commit_counter: u64,
    /// The Record writes noted in the whole session, never reset (`version_entry.rs`).
    pub(crate) write_counts: WriteCounts,
    /// The rows BC sent in one insert batch with a later row (`records/insert_buffer.rs`, their one owner): a Commit keeps them.
    pub(crate) followed: crate::records::FollowedRows,
    /// How many open transactions have ended, at a Commit or a rollback (`Session::end_open_transaction`): a position in
    /// `open.writes` holds only while this is unchanged (`WriteLogMark`).
    pub(crate) ended: u64,
    /// Who watches what is written to a table, also across a Commit (`table_watch.rs`).
    pub(crate) watches: Vec<std::rc::Weak<crate::table_watch::TableWatch>>,
    /// A rollback ran since the last Commit.
    pub(crate) rolled_back: bool,
    /// Why a rollback since the last Commit is not one the stale-buffer rule knows (`Session::note_rollback_for_stale_rule`);
    /// `None` without a rollback or after rollbacks the rule knows only.
    pub(crate) rollback_unpinned: Option<&'static str>,
    /// What trapped the rollbacks since the last Commit, while they are all of one kind the stale-buffer rule knows
    /// (`Session::trapped_error_rollback`).
    pub(crate) rollback_kind: Option<crate::records::TrappedRollback>,
    /// The last `Commit` made writes durable (the transaction it ended had written): `MinimumActiveRowVersion` is then not pinned.
    pub(crate) last_commit_wrote: bool,
    /// The Record writes the last Commit made durable, and what committed (`Session::commit_logged`); read only by the SaveAs
    /// gate that tells a Commit inside a report trigger from none (`save_trigger_error.rs`). Valid while `ended` is its `ended`.
    pub(crate) last_commit: Option<LastCommit>,
    /// What ends with the open transaction: a Commit and a rollback put it back to its default (`Session::end_open_transaction`).
    pub(crate) open: OpenTx,
    /// The record of the last Rename that raised the SQL range error of its new key (`records/sql_range.rs`): what it holds
    /// afterwards is not measured, so catching that error while the record still lives is refused (`catch_error`).
    pub(crate) failed_sql_rename: Option<std::rc::Weak<std::cell::RefCell<al_builtins::value::RecordState>>>,
    /// Set by an Insert that AL code calls on a Record or a RecordRef, taken by the record method it starts
    /// (`Session::record_op_unprofiled`): only such an Insert goes into the insert queue. The platform's own inserts (an XmlPort
    /// import, a page's new row, a FlowField's row, a record link) stay out of it.
    pub(crate) insert_from_al: bool,
    /// Set by the save of an XmlPort import, taken where `insert_from_al` is: its row is one of the batch that waits
    /// (`InsertKind::Import`).
    pub(crate) insert_from_import: bool,
    /// Set by a Rename that AL code calls on a Record or a RecordRef, taken by the Rename arm of `record_op_inner`: only such
    /// a Rename is in a measured cell of `rename_blank_key.rs`. The page client's rename at close clears it.
    pub(crate) rename_from_al: bool,
    /// Set by a Get that AL code calls on a Record variable (not a RecordRef), taken by the load it starts
    /// (`Session::rolled_read_of_load`) and cleared when the call returns.
    pub(crate) get_from_al: bool,
    /// Which write statement of AL code on a Record variable (not a RecordRef) is starting: set by `record_op_of_al`, and by
    /// ModifyAll(.., true) of such a statement for each row it modifies; taken by the arm it starts (`Session::take_write_of_al`)
    /// and cleared when the call returns. Only such a write is in the measured cells of `records/sql_range.rs`. A page's save
    /// and the platform's own writes do not set it.
    pub(crate) write_of_al: Option<WriteOfAl>,
    /// The record (its address) whose Insert was the last to leave a duplicate key pending: the insert queue asks whether the
    /// Insert that sends it was itself a duplicate (`Session::note_row_version_buffer`).
    pub(crate) deferred_by: Option<usize>,
    /// The record (its address) whose queued Insert runs now, until it writes the store (`Session::queue_stored_row`).
    pub(crate) queue_pending: Option<usize>,
    /// The records (their addresses) whose queued Insert put its row into the queue at the store write, before its After
    /// event ran; taken by `Session::note_insert_buffer`.
    pub(crate) queue_counted: Vec<usize>,
    /// How many deferred duplicate-key Inserts have come out so far (a TestPage action wraps the code of one its own
    /// Insert left, `action_invoke`).
    pub(crate) deferred_raised: u32,
    /// Set while the page client or an XmlPort import writes a record: their duplicate-key
    /// errors are raised at once (their own tests pin it), not deferred like an AL `Insert`.
    pub(crate) immediate_errors: ImmediateErrors,
    /// Try functions on the call stack (Truncate is refused inside them).
    pub(crate) try_depth: usize,
    /// The `asserterror` statements whose body is running, innermost last: each holds the call stack's length where it opened
    /// (its routine's frame is the last one then).
    pub(crate) assert_frames: Vec<usize>,
    /// The TryFunction calls on the call stack whose result is used, innermost last: a write inside one fails with
    /// TryFunctionWrite (`transactions::try_write_error`).
    pub(crate) used_tries: Vec<transactions::UsedTry>,
    /// How many of them `Session::outside_used_tries` set aside for the call running (`Session::used_try_running`).
    pub(crate) set_aside_tries: usize,
    /// For each guarded `Codeunit.Run` running: the call stack depth of its OnRun frame.
    pub(crate) guarded_runs: Vec<usize>,
    /// Whether the last Codeunit.Run was the static one with the id alone.
    pub(crate) static_run: bool,
    /// For each guarded `Codeunit.Run` running: how far its body got along the pinned steps (`records/guarded_run_body.rs`).
    pub(crate) guarded_bodies: Vec<crate::records::GuardedBody>,
    /// The transaction world of an XmlPort export started inside a TryFunction whose result is used: its triggers' Insert and
    /// Modify are not writes of the try (corpus:"LT Y XmlPort Tests"/RS_XmlPortRequestPageRec_Export); other writes there are refused.
    pub(crate) xp_export_try_world: Option<usize>,
}

/// What ends with the open transaction: every field goes back to its default at a Commit and at a rollback
/// (`Session::end_open_transaction`). A field that must outlive one of them does not belong here.
#[derive(Default)]
pub(crate) struct OpenTx {
    /// A read that starts the transaction ran while the test session opens the company
    /// (`Session::note_company_open_read`).
    pub(crate) read_started: bool,
    /// The rows (table object, company, primary key) a Record Modify wrote, or a Get read while its table was locked by
    /// `LockTable`, since the last Commit or rollback: a stale buffer from the Insert of the transaction before may then be
    /// written (corpus:"Test Record Stale Buffer Write"/RU_Stale_InsertBuffer_OtherGetModifyUnchanged, corpus:"Test Record Stale Buffer Write"/RU_Stale_InsertBuffer_WriterModifiesAgainUnchanged, corpus:"Test Record Stale Buffer Write"/RU_Stale_InsertBuffer_OtherLockTableGet, corpus:"Test Record Stale Buffer Write"/RU_Stale_InsertBuffer_OtherGetOnly, corpus:"Test Record Stale Buffer Write"/RU_Stale_InsertBuffer_OtherGetChangeModify, `Session::stale_verdict`).
    pub(crate) rows_touched: Vec<(u32, Option<String>, Vec<Value>)>,
    /// The tables (table object, company) a Record Insert wrote a row of since the last Commit or rollback (`Session::stale_verdict`).
    pub(crate) tables_inserted: Vec<(u32, Option<String>)>,
    /// The tables a LockTable locked since the last Commit or rollback.
    pub(crate) locked_tables: Vec<LockedTable>,
    /// The Record writes to the database store since the last Commit or rollback, in order (`Session::stale_verdict`).
    pub(crate) writes: Vec<TxWrite>,
    /// A page of the page-with-code shape saved its new line in this transaction (`Session::code_inserted_saved`): from then on
    /// a Modify keeps its record in `TxWrite::writer_ref`, for `extra_coded_other_row_modified`. Every other write keeps none.
    pub(crate) writers_kept: bool,
    /// Per table and company, what those writes and LockTable did to it, kept as each is noted, so a load reads it
    /// without a scan of `writes` (`Session::load_version_entry`).
    pub(crate) table_writes: TableWrites,
    /// The database reads of the open transaction, as a summary of fixed size (al-vm `records/stale_rule.rs` notes them):
    /// what a stale write after a rollback (`after_rollback`) and beside a RecordRef lock (`recordref_chain_elsewhere_measured`) reads.
    pub(crate) reads: OpenReads,
    /// A duplicate-key Insert into a table without a Blob field does not fail where it is
    /// called: the table (object index) and the error come out at the next access to the table
    /// or at Commit (corpus:"Probe Record Texts":
    /// Record_Insert_DuplicateKey_WithoutBlobField_IsDeferred_AndSurfacesAtTheNextAccess). An Insert of a Date or DateTime its
    /// SQL column cannot hold is deferred the same way (`records/sql_range.rs`).
    pub(crate) deferred_insert: Option<crate::records::DeferredInsert>,
    /// The rows each table's insert queue holds since it was last sent (`Session::note_row_version_buffer`).
    pub(crate) insert_buffer: Vec<crate::records::InsertQueue>,
    /// What `Database.LastUsedRowVersion` reports inside the open transaction (`Session::last_used_row_version`): the
    /// database tables an Insert wrote rows of that nothing has sent to the database yet (table, company, highest row
    /// version), the highest row version a sent write holds, how many database row versions were handed out and how
    /// many of them an Insert or Modify accounts for, and why the value is not pinned.
    pub(crate) row_versions: RowVersionTx,
    /// The tables (object indexes) `Consistent(false)` marked in the open transaction: `Commit` fails while one is marked.
    pub(crate) inconsistent: Vec<crate::consistent_marks::ConsistentMark>,
    /// The locks the open transaction holds and the locking reads it ran; a test method also starts without them
    /// (`Session::start_test_method`).
    pub(crate) locks: TxLocks,
    /// Where the open transaction began (the test method's start, an AL Commit) and which measured steps ran in it since: the
    /// moments the TransactionType term of an Update report is measured at (`reports/transaction_world.rs`). Set by
    /// `Session::start_test_method` and the AL Commit of test code; a database call (`records/op_inner.rs`) and a
    /// CurrentTransactionType set (`transactions.rs`) are noted in it or end it, a Codeunit.Run (`transactions.rs`) and a
    /// report run end it, and so does the end of the transaction.
    pub(crate) moment: Option<crate::reports::transaction_world::Moment>,
    /// The open transaction may be one the test runner started before the first test method of the codeunit: whether a
    /// CurrentTransactionType set to another type takes effect there depends on the runner and on what ran before (the
    /// description of corpus pull request 1520), so such a set is refused. A Commit and the rollback of an asserterror in the
    /// code of the test end it (`transaction_type.rs`); every other rollback keeps it.
    pub(crate) runner_tx: bool,
    /// Which database calls ran in it, for a CurrentTransactionType set after them (`transaction_type.rs`).
    pub(crate) calls: crate::transaction_type::TxCalls,
    /// Which record calls the test wrote itself (`transaction_type.rs`).
    pub(crate) own_calls: crate::transaction_type::OwnCalls,
    /// The count of store operations where it began, while nothing ran that may have started it beside a store operation
    /// (`Session::later_report_sets_type`). `None`: something did, or its start was not seen.
    pub(crate) quiet_since: Option<u64>,
}

/// The locks of the open transaction (`OpenTx::locks`).
#[derive(Default)]
pub(crate) struct TxLocks {
    /// A lock started the open write transaction: `LockTable` on a database table, `ReadIsolation := UpdLock`, or a FindFirst
    /// under RepeatableRead or UpdLock (corpus:"Test Codeunit Run Write Tx"/RN_LockTable_WriteTransactionState, corpus:"Test Codeunit Run Write Tx"/RN_LockTable_Temporary_WriteTransactionState, corpus:"Test Codeunit Run Write Tx"/RN_ReadIsolation_WriteTransactionState). A Commit ends it.
    pub(crate) lock_tx: bool,
    /// A lock whose effect on the write transaction is not pinned ran since the last Commit (a RecordRef.LockTable, a
    /// RepeatableRead set without a read, another read than FindFirst under a locking ReadIsolation): while no pinned write
    /// or lock opened the transaction, what depends on it is refused (`Session::in_write_transaction`).
    pub(crate) lock_unpinned: Option<UnpinnedLock>,
    /// A `RecordRef.LockTable` on a database table ran since the last Commit: the write transaction is open
    /// (corpus:"LT WC RecordRef Lock Table"/WC_RecordRef_LockTable_WriteTransaction), while what else it changes stays refused through `lock_unpinned`.
    pub(crate) recref_lock_tx: bool,
    /// A locking ReadIsolation (a FindFirst under RepeatableRead or UpdLock) set `lock_tx` in the open transaction.
    pub(crate) isolation_lock: bool,
    /// The tables (object index, company) a locking ReadIsolation locked since the last Commit: UpdLock set on a database
    /// table, or a read under RepeatableRead or UpdLock.
    pub(crate) isolation_lock_tables: Vec<(u32, Option<String>)>,
    /// Who holds each of those locks (`records/bulk_written_stale.rs`).
    pub(crate) isolation_holders: crate::records::bulk_written_stale::IsolationHolders,
    /// The database reads under a locking ReadIsolation since the last Commit or rollback (`records/locking_reads.rs`).
    pub(crate) locking_reads: Vec<crate::records::LockingReadNote>,
    /// The database `FindSet(true)` reads without a locking ReadIsolation since the last Commit or rollback, each kind once.
    pub(crate) find_for_updates: Vec<crate::records::ForUpdateRead>,
    /// How many database reads (record methods that read a table that is not temporary) ran since the last Commit or rollback.
    pub(crate) db_reads: u32,
    /// The one read seen while classifying a failed-Insert database callback, absent outside that callback.
    pub(crate) failed_insert_hook_get: Option<crate::stale_own_modify::HookGet>,
    /// A read under UpdLock or RepeatableRead whose effect on the write transaction is not pinned ran since the last Commit
    /// (a FindFirst, FindSet, FindLast or another Find under an isolation set in an earlier transaction): `lock_unpinned`
    /// then refuses IsInWriteTransaction. Without it, the pinned reads that set `lock_unpinned` open no write transaction.
    pub(crate) locking_read_tx_unpinned: bool,
    /// The `RecordRef.LockTable` calls on database tables since the last Commit, in order (al-vm `records/stale_rule.rs`
    /// `recordref_lock_shape` reads them against the shapes of corpus PR 2335).
    pub(crate) recordref_locks: Vec<RecordRefLock>,
}

/// One `RecordRef.LockTable` on a database table (`TxLocks::recordref_locks`).
#[derive(Debug)]
pub(crate) struct RecordRefLock {
    pub(crate) table: u32,
    pub(crate) company: Option<String>,
    /// Its place in `OpenTx::locked_tables`, which holds the Record and the RecordRef locks in order.
    pub(crate) at: usize,
}

/// Why a lock's effect on the write transaction is not pinned (`TxLocks::lock_unpinned`).
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum UnpinnedLock {
    /// A FindFirst, FindSet, FindLast or another Find under a ReadIsolation RepeatableRead or UpdLock set in an earlier transaction.
    LockingRead,
    /// A `RecordRef.LockTable`, the first lock of its transaction.
    RecordRefLockTable,
    /// A locking `RecordRef.ReadIsolation`, the first lock of its transaction.
    RecordRefReadIsolation,
    /// Any other cause, by its refusal text.
    Other(&'static str),
}

impl UnpinnedLock {
    /// The cause, as refusal texts name it.
    pub(crate) fn text(self) -> &'static str {
        match self {
            UnpinnedLock::LockingRead => crate::records::UNPINNED_LOCKING_READ,
            UnpinnedLock::RecordRefLockTable => "a RecordRef.LockTable",
            UnpinnedLock::RecordRefReadIsolation => "a locking RecordRef.ReadIsolation",
            UnpinnedLock::Other(what) => what,
        }
    }
}

impl TxLocks {
    /// Whether `why` is the first cause noted, alone or beside others (`note_unpinned`).
    pub(crate) fn first_unpinned_is(&self, why: UnpinnedLock) -> bool {
        self.lock_unpinned == Some(why) || self.lock_unpinned == Some(UnpinnedLock::Other(why.text()))
    }

    /// Notes the cause `why`. Beside another cause it is [`UnpinnedLock::Other`], under the text of the first but for a locking read's:
    /// a rule that serves one cause alone does not see the two as that one.
    pub(crate) fn note_unpinned(&mut self, why: UnpinnedLock) {
        self.lock_unpinned = Some(match self.lock_unpinned {
            None => why,
            Some(first) if first == why => why,
            Some(UnpinnedLock::LockingRead) => UnpinnedLock::Other(why.text()),
            Some(first) => UnpinnedLock::Other(first.text()),
        });
    }
}

/// A write statement of AL code on a Record variable (`TxState::write_of_al`).
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum WriteOfAl {
    Insert,
    Modify,
    /// The Modify statement of AL code on a RecordRef.
    RecordRefModify,
    ModifyAll,
    /// Taken by `Session::delete_row` (records.rs) for `records/insert_delete_xrec.rs`.
    Delete,
    /// The Insert or Delete statement of AL code on a RecordRef. Taken by `Session::begin_operation_of` (records/running_ops.rs).
    RecordRefWrite,
    /// No statement: the save of an XmlPort import that inserts its row (`xmlports/import_record.rs`). Taken where `RecordRefWrite` is.
    ImportInsert,
    /// Taken by `Session::delete_all` (records/delete_all.rs), which hands each row's `delete_row` the caller's record
    /// (`insert_delete_xrec.rs`).
    DeleteAll,
    /// The Modify of one row by ModifyAll(.., true) of such a statement.
    ModifyAllRow,
}

/// What kind of Record write a [`TxWrite`] was.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(crate) enum TxWriteKind {
    Insert,
    Modify,
    Delete,
    /// A Rename of a row to another key, with no trigger write before it and no field that relates to the table (`pk` is the
    /// old key).
    Rename,
    /// A ModifyAll: the Modifies of its rows follow it in `OpenTx::writes` (`TxWrite::bulk`).
    ModifyAll,
    /// A DeleteAll: the Deletes of its rows follow it, or the store deleted them in one step (`TxWrite::bulk`).
    DeleteAll,
    /// A Truncate.
    Truncate,
    /// A Rename that also rewrote related rows, or one with a trigger write before it: its own writes are not told apart.
    Other,
}

/// How a ModifyAll or DeleteAll ended (`TxWrite::bulk`).
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(crate) struct BulkEnd {
    /// How many entries of `OpenTx::writes` its rows (and the triggers they ran) added after it.
    pub(crate) entries: usize,
    /// The store's change counter when it ended.
    pub(crate) counter: u64,
}

/// The Record buffer an Insert ran on (`RowVersionTx::insert_buffers`).
pub(crate) type InsertBuffer = std::rc::Weak<std::cell::RefCell<al_builtins::value::RecordState>>;

/// What raised `RowVersionTx::sent` in the open transaction. Only `Modify` is the send corpus PR 1613 measures
/// (RowVersionReReadShapes.al `Run`: one Modify of the row the other table's Insert wrote, which sends that row).
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub(crate) enum SentBy {
    /// Nothing raised it.
    #[default]
    Nothing,
    /// That one Modify raised it, and no Insert followed it.
    Modify,
    /// Anything else raised it, or a second raise or an Insert followed that Modify. Kept until the transaction ends.
    Other,
}

impl SentBy {
    /// A raise of `sent`; `measured_modify` when it is the Modify `SentBy::Modify` names. Only the first raise can be it.
    pub(crate) fn raise(&mut self, measured_modify: bool) {
        *self = if (*self, measured_modify) == (SentBy::Nothing, true) {
            SentBy::Modify
        } else {
            SentBy::Other
        };
    }

    /// An Insert that hands out a row version: after the measured Modify, the shape is no longer the measured one.
    pub(crate) fn insert(&mut self) {
        if *self == SentBy::Modify {
            *self = SentBy::Other;
        }
    }
}

/// The row versions of the open transaction as `Database.LastUsedRowVersion` sees them (`OpenTx::row_versions`).
#[derive(Clone, Debug, Default)]
pub(crate) struct RowVersionTx {
    /// (table, company, first, last): the row versions the Inserts of rows of that table that nothing sent yet handed out.
    pub(crate) pending_inserts: Vec<(u32, Option<String>, i64, i64)>,
    pub(crate) sent: i64,
    /// What raised `sent` in the open transaction (`Session::note_row_versions`, `RestampedRows::insert_value_read`).
    pub(crate) sent_by: SentBy,
    /// (table, company, row version, buffer): the Record buffer whose Insert handed out the row version of an entry of
    /// `pending_inserts` that holds one row (`Session::note_row_version_buffer`), until that entry is sent.
    pub(crate) insert_buffers: Vec<(u32, Option<String>, i64, InsertBuffer)>,
    /// (table, company, row version): SystemRowVersion read in the buffer of `insert_buffers` of a row of `pending_inserts`
    /// while no row version sent before it was at or above it (`Session::note_insert_value_read`,
    /// `RestampedRows::insert_value_read`).
    pub(crate) insert_values_read: Vec<(u32, Option<String>, i64)>,
    pub(crate) handed_out: u64,
    pub(crate) accounted: u64,
    pub(crate) last: i64,
    pub(crate) unpinned: Option<&'static str>,
    /// A Rename (`TxWriteKind::Other`) whose row version counts when it ends as a plain one (`Session::end_row_version_write`), or
    /// a ModifyAll whose first modified row ends it (`Session::note_row_versions`). Set: `last_used_row_version` refuses.
    pub(crate) write_sends: Option<(u32, Option<String>, TxWriteKind)>,
    /// The value moved by a write after an Insert through the assumption `row-version-write-after-insert`
    /// (`Session::note_row_versions`); `Session::last_used_row_version` marks the answer.
    pub(crate) assumed_write: bool,
}

/// The rows of `table` whose SystemRowVersion lies in (`from`, `to`], in any company: the open transaction inserted them, and a row
/// version sent before them was at or above theirs (`Session::send_pending_insert`). BC gives them their row version when it
/// sends them (RowVersionWrites.al:392 of corpus PR 1509, merged, not pinned: InsertTwoTables `row/other` greater); this
/// runtime keeps the Insert's, so what shows it is refused (`records/restamped.rs`). Kept until the session's data is replaced.
#[derive(Clone, Debug, PartialEq, Eq)]
pub(crate) struct RestampedRows {
    pub(crate) table: u32,
    pub(crate) from: i64,
    pub(crate) to: i64,
    /// The shape the assumption `restamped-row-version-insert-value` measures (corpus PR 1613): one row, whose Insert buffer's
    /// SystemRowVersion was read before a Modify sent the higher row version, sent by a Commit or a measured read
    /// (`Session::send_pending_insert`). A read of its SystemRowVersion gives the Insert's value.
    pub(crate) insert_value_read: bool,
    /// The send handed the row's Insert alone (one row in the pending entry): only then is a find that starts at the place of
    /// the row's own Insert buffer served (assumption `restamped-committed-find`).
    pub(crate) alone: bool,
    /// `Database.LastUsedRowVersion()` after the Commit that made the row durable (`Session::note_restamped_committed`), 0 while
    /// the row's transaction is open. BC's row version of the row lies at most there (corpus PR 2355, `mark1 at least R`).
    pub(crate) committed_at: i64,
}

/// A value per table and company ([`TableWrites`], [`WriteCounts`]), found by a hash of the table and a scan of its
/// companies (almost always one): a row load looks its table up in both, so the lookup must not grow with the tables the
/// transaction or the session wrote (al-runner issue 8721). No reader depends on the order.
#[derive(Debug, Clone)]
pub(crate) struct ByTableCompany<V>(al_ir::sym::FxMap<u32, Vec<(Option<String>, V)>>);

impl<V> Default for ByTableCompany<V> {
    fn default() -> Self {
        Self(Default::default())
    }
}

impl<V: Default> ByTableCompany<V> {
    /// The value of `table` in `company`, if one was noted.
    pub(crate) fn get(&self, table: u32, company: &Option<String>) -> Option<&V> {
        let companies = self.0.get(&table)?;
        companies.iter().find(|(c, _)| c == company).map(|(_, v)| v)
    }

    /// The value of `table` in `company`, `V::default()` put in first when there is none.
    pub(crate) fn entry(&mut self, table: u32, company: &Option<String>) -> &mut V {
        let companies = self.0.entry(table).or_default();
        let i = match companies.iter().position(|(c, _)| c == company) {
            Some(i) => i,
            None => {
                companies.push((company.clone(), V::default()));
                companies.len() - 1
            }
        };
        &mut companies[i].1
    }

    /// Every table and company that holds a value, with the value.
    pub(crate) fn iter(&self) -> impl Iterator<Item = (u32, &Option<String>, &V)> {
        (self.0.iter()).flat_map(|(t, companies)| companies.iter().map(|(c, v)| (*t, c, v)))
    }

    /// [`ByTableCompany::iter`], to change the values.
    pub(crate) fn iter_mut(&mut self) -> impl Iterator<Item = (u32, &Option<String>, &mut V)> {
        (self.0.iter_mut()).flat_map(|(t, companies)| companies.iter_mut().map(|(c, v)| (*t, &*c, v)))
    }

    /// How many tables and companies hold a value.
    #[cfg(test)]
    pub(crate) fn len(&self) -> usize {
        self.0.values().map(Vec::len).sum()
    }

    /// Whether no table holds a value (`entry` never leaves a table without a company).
    pub(crate) fn is_empty(&self) -> bool {
        self.0.is_empty()
    }
}

/// [`OpenTx::table_writes`]: one entry per table and company the open transaction wrote or locked.
#[derive(Debug, Default)]
pub(crate) struct TableWrites(pub(crate) ByTableCompany<TableWritten>);

impl TableWrites {
    /// Notes a write or lock of `table` in `company` of kind `w`; the verdict only grows (`TableWritten` order, whose
    /// least value `No` is the default).
    pub(crate) fn note(&mut self, table: u32, company: &Option<String>, w: TableWritten) {
        let v = self.0.entry(table, company);
        *v = (*v).max(w);
    }

    /// What the open transaction wrote or locked of `table` in `company`.
    pub(crate) fn of(&self, table: u32, company: &Option<String>) -> TableWritten {
        self.0.get(table, company).copied().unwrap_or(TableWritten::No)
    }

    /// Whether the open transaction wrote or locked `table` in any company.
    pub(crate) fn any_of(&self, table: u32) -> bool {
        self.0.iter().any(|(t, _, _)| t == table)
    }
}

/// [`TxState::write_counts`]: how many writes the session noted, how many of them of a kind no cell of the
/// failed-Insert check measures after the read (`version_entry::unmeasured_after`), and how many per table and company.
#[derive(Debug, Default, Clone)]
pub(crate) struct WriteCounts {
    pub(crate) all: u64,
    pub(crate) unmeasured: u64,
    pub(crate) tables: ByTableCompany<u64>,
    /// `all` at the last Commit.
    pub(crate) at_commit: u64,
}

impl WriteCounts {
    /// Counts one write of `table` in `company`; `unmeasured` when its kind is not measured.
    pub(crate) fn note(&mut self, table: u32, company: &Option<String>, unmeasured: bool) {
        self.all += 1;
        self.unmeasured += u64::from(unmeasured);
        *self.tables.entry(table, company) += 1;
    }

    /// Counts one write that is not a Record write (IsolatedStorage), or a Commit whose transaction held a store write
    /// nothing noted: unmeasured.
    pub(crate) fn note_unmeasured(&mut self) {
        self.all += 1;
        self.unmeasured += 1;
    }

    /// The writes of `tables` in every company, so far.
    pub(crate) fn of_tables(&self, tables: &[u32]) -> u64 {
        self.tables
            .iter()
            .filter(|(t, _, _)| tables.contains(t))
            .map(|(_, _, n)| *n)
            .sum()
    }

    /// All writes, the unmeasured ones, and those of `table` in `company`, so far.
    pub(crate) fn now(&self, table: u32, company: &Option<String>) -> [u64; 3] {
        let of = self.tables.get(table, company).copied().unwrap_or(0);
        [self.all, self.unmeasured, of]
    }
}

pub use al_builtins::value::WriteLogMark;

impl TxState {
    /// The end of the write log now.
    pub(crate) fn write_log_mark(&self) -> WriteLogMark {
        WriteLogMark::new(self.ended, self.open.writes.len())
    }

    /// The Record writes noted since `mark`; `None` when the transaction `mark` was taken in has ended since (a Commit or a
    /// rollback emptied the log, so the writes since then are not all in it).
    pub(crate) fn writes_since(&self, mark: WriteLogMark) -> Option<&[TxWrite]> {
        let (ended, len) = mark.parts();
        if ended == self.ended {
            self.open.writes.get(len..)
        } else {
            None
        }
    }
}

/// The transaction the last Commit ended ([`TxState::last_commit`]).
#[derive(Debug, Default)]
pub(crate) struct LastCommit {
    /// `TxState::ended` after that Commit: the record is stale once another transaction ended.
    pub(crate) ended: u64,
    /// An AL `Commit()` statement committed it (`CommitBy::Statement`), not an isolated event or a guarded run.
    pub(crate) statement: bool,
    pub(crate) writes: Vec<TxWrite>,
}

/// One Record write to the database store: the store's change counter before and after it.
#[derive(Clone, Debug)]
pub(crate) struct TxWrite {
    pub(crate) table: u32,
    pub(crate) company: Option<String>,
    pub(crate) kind: TxWriteKind,
    pub(crate) pk: Vec<Value>,
    pub(crate) before: u64,
    pub(crate) after: u64,
    /// A ModifyAll or DeleteAll that ended: what it wrote (`Session::note_bulk_end`). `None` for other writes and for one that
    /// stopped with an error.
    pub(crate) bulk: Option<BulkEnd>,
    /// The write ran through a RecordRef (`Session::through_recordref`).
    pub(crate) through_recordref: bool,
    /// AL code had set a ReadIsolation on the variable that wrote. Read only by `Session::changed_since_free_read`.
    pub(crate) by_level: bool,
    /// Source row version of a measured failed-Insert Modify with database hooks.
    pub(crate) failed_insert_source_version: Option<i64>,
    /// The record facts of a bulk Record write (`Session::note_bulk_write`); all false for other writes.
    pub(crate) bulk_shape: BulkShape,
    /// A single-row Insert or Modify, or a DeleteAll, of a Record: the variable that wrote and its RunTrigger argument. `None`
    /// for other writes.
    pub(crate) by: Option<WriteBy>,
    /// A single-row Modify of a Record after a page-with-code save (`OpenTx::writers_kept`): the record variable that wrote
    /// (`Session::note_write`). `WriteBy::writer` is its address, which a later variable may take once it is gone; while this
    /// Weak lives the allocation stays, so `Weak::ptr_eq` of two entries tells two variables from one
    /// (`extra_coded_other_row_modified`). `None` for other writes.
    pub(crate) writer_ref: Option<InsertBuffer>,
}

/// Who wrote a Record Insert, Modify or DeleteAll ([`TxWrite::by`]).
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(crate) struct WriteBy {
    /// The record variable that wrote (`Rc::as_ptr` of its state).
    pub(crate) writer: usize,
    /// The write's RunTrigger argument.
    pub(crate) run_trigger: bool,
}

/// What a bulk Record write's record carried when it wrote (`Session::note_bulk_write`).
#[derive(Clone, Copy, Debug, Default)]
pub(crate) struct BulkShape {
    /// The record had a record filter.
    pub(crate) filtered: bool,
    /// `MarkedOnly` was set on the record.
    pub(crate) marked_only: bool,
    /// The Truncate call had an argument, true or false (`Session::note_truncate_write`); the cells call `Truncate()` alone.
    pub(crate) argument: bool,
}

impl TxState {
    /// The transaction state of a session that has just started: no transaction, nothing locked.
    pub(crate) fn fresh() -> TxState {
        TxState {
            tx_world: 0,
            commit_behavior: Default::default(),
            phase: crate::transactions::TxPhase::Fresh,
            steps: Default::default(),
            assert_entry_steps: Default::default(),
            report_ran: false,
            after_report: Default::default(),
            transaction_type: 0,
            type_origin: Default::default(),
            none_type: Default::default(),
            one_type: 0,
            left: Default::default(),
            test_ended: false,
            runner_tx_rolled_back: false,
            lock_timeout: true,
            lock_timeout_duration: 10,
            committed_row_version: 0,
            set_versions: Vec::new(),
            commit_counter: 0,
            write_counts: WriteCounts::default(),
            followed: Default::default(),
            ended: 0,
            watches: Vec::new(),
            rolled_back: false,
            rollback_unpinned: None,
            rollback_kind: None,
            last_commit_wrote: false,
            last_commit: None,
            open: OpenTx::default(),
            failed_sql_rename: None,
            insert_from_al: false,
            insert_from_import: false,
            rename_from_al: false,
            get_from_al: false,
            write_of_al: None,
            deferred_by: None,
            queue_pending: None,
            queue_counted: Vec::new(),
            deferred_raised: 0,
            immediate_errors: ImmediateErrors::No,
            try_depth: 0,
            assert_frames: Vec::new(),
            used_tries: Vec::new(),
            set_aside_tries: 0,
            guarded_runs: Vec::new(),
            static_run: false,
            guarded_bodies: Vec::new(),
            xp_export_try_world: None,
        }
    }
}

/// Handler functions and notifications of the running test method.
#[derive(Default)]
pub(crate) struct UiState {
    /// Handler functions bound to the running test method (None outside one).
    pub(crate) scope: Option<ui::UiScope>,
    /// Page handler functions running right now (`[PageHandler]`, `[ModalPageHandler]`).
    pub(crate) page_handler_depth: usize,
    /// Handler functions of any kind running now, counted where the runtime starts one (`Session::call_as`), so that a
    /// new handler path cannot miss the count as it can a mark per kind.
    pub(crate) handler_depth: usize,
    /// Ids of the notifications a `[SendNotificationHandler]` took in this session.
    pub(crate) sent_notifications: Vec<[u8; 16]>,
    /// `--dev-endpoint-ui` (al-runner issue 3697).
    pub(crate) dev_endpoint: crate::dev_endpoint_ui::DevEndpointUi,
    /// The whole test session is a session without a client (`--no-client`, `Session::set_clientless_session`).
    pub(crate) clientless: bool,
    /// The login code that sets WorkDate did not run because of `clientless` (`clientless.rs`).
    pub(crate) clientless_login_skipped: bool,
    /// The OnRun trigger of a test codeunit the bc-linux websocket runner runs is executing (`Session::in_test_onrun`).
    pub(crate) in_test_onrun: bool,
}

/// What the TestPage client keeps between calls.
#[derive(Default)]
pub(crate) struct PageClients {
    /// Whether the AL code that made the running TestPage call uses its result. `page_op` sets it from `ret_used`, which
    /// the page's own record operations and triggers overwrite; read this one inside a page call.
    pub(crate) result_used: bool,
    /// What the action running now did (`pages/action_tally.rs`); armed only around an action of an empty List on its new-row line.
    pub(crate) action_tally: Option<crate::pages::action_tally::ActionTally>,
    /// The TestPage variables whose `Trap()` waits for the next plain `Page.Run` of their page (ADR-012). Several wait at
    /// once, one per page: a test traps the preview page and, inside it, the entries page its action opens.
    /// The variable-bound control values each SaveValues page stored when it closed.
    pub(crate) saved_values: std::collections::HashMap<u32, crate::pages::Saved>,
    /// `saved_values` at the last commit: a rollback goes back to it (`Session::rollback_transaction`).
    pub(crate) saved_values_committed: std::collections::HashMap<u32, crate::pages::Saved>,
    /// What the end of a test under TestIsolation = Function puts back of `saved_values` (`pages/open/values_test_end.rs`).
    pub(crate) test_end_values: crate::pages::TestEndValues,
    /// For each report whose request page stored values while the program has the Object Options table: whether those
    /// values stand in a row this runtime wrote (`pages/open/saved_row.rs`). A rollback keeps it: a row is written only just
    /// before its run commits.
    pub(crate) saved_rows: std::collections::HashMap<u32, crate::pages::SavedRow>,
    /// The rows OKs of request pages ask for, until their runs return, innermost last: (report object, the transaction
    /// world of the run, the store's change counter at the save).
    pub(crate) saved_row_pending: Vec<(u32, usize, u64)>,
    pub(crate) traps: Vec<Rc<RefCell<crate::pages::PageState>>>,
    /// The calls the test client made since an admitted TableRelation lookup from a List began, with their pages
    /// (`pages/relation_lookup_close_only.rs`); `None` outside one.
    pub(crate) lookup_calls: std::cell::RefCell<Option<Vec<crate::pages::LookupCall>>>,
    /// Open TestPages in a state whose end of scope is not pinned (what BC saves when the variable goes away): a routine
    /// whose local holds the last reference to one is refused when it returns.
    pub(crate) scope_unpinned: Vec<Rc<RefCell<crate::pages::PageState>>>,
    /// The single instances of the measured unlinked parts' log codeunits that an open of such a part on a host with no row
    /// wrote into without being served: their entries may lack what BC read there for as long as they live
    /// (`pages/open/unlinked_part.rs`). They move with the instances to a later session (`take_single_instances`).
    pub(crate) unlinked_part_unserved: Vec<std::rc::Weak<RefCell<crate::Instance>>>,
    /// A page background task worker is running: its parameters and the result it set.
    pub(crate) bg_worker: Option<pages::BgWorker>,
    /// The test session's last error as a worker's end gave it back, when the worker had set one of its own: until the first
    /// read of another last error, a read of it differs from the answer before issue 8697, which gave the worker's
    /// (`Session::bg_note_last_error_read`, which ends it).
    pub(crate) bg_kept_last_error: std::cell::RefCell<Option<al_builtins::native::AlError>>,
    /// A failing worker's error left `TestPage.RunPageBackgroundTask` and has not left a routine of the test session yet: an
    /// asserterror around the call itself keeps the last error (`Session::bg_catch_keeps_last_error`).
    pub(crate) bg_task_error_unrecorded: bool,
    /// The query cache page background tasks and the test session read through (`query_cache.rs`).
    pub(crate) query_cache: crate::query_cache::QueryCache,
    /// Which dialogs and errors the CaptionClass runs in progress may raise (`Session::caption_dialog_refusal`).
    pub(crate) caption_dialogs: crate::pages::CaptionDialogs,
    /// The CaptionClass expression whose own call runs now, on a page whose open ran its empty-record runs without a pinned
    /// number (`Session::caption_write_refusal`).
    pub(crate) caption_write_guard: Option<crate::pages::CaptionWriteGuard>,
    /// The page whose enqueued background tasks run once the `EnqueueBackgroundTask` call that queued them has
    /// written its by-reference task id back (see `Session::bg_enqueue`).
    pub(crate) bg_drain_after_call: Option<Rc<RefCell<crate::pages::PageState>>>,
    /// The xRec fields the next `Modify` hands the table's triggers instead of the stored row: a
    /// page saving a row passes its own xRec (corpus
    /// corpus:"TPARPR Tests"/HostSaveAfterTheTargetEditedTheRowCarriesXRec).
    pub(crate) page_xrec: Option<crate::pages::modify_record_xrec::SavedRowXRec>,
    /// Which spelling of an equal key the saves of a page leave (`pages/key_spelling.rs`).
    pub(crate) spelling: crate::pages::key_spelling::KeySpelling,
    /// The page save that runs now, where a write of its Rec has a rule of its own.
    pub(crate) page_save: Option<crate::pages::modify_record_xrec::PageSave>,
    /// The page save that runs now, or ran last, was stopped at a request page with no row written before it
    /// (`Session::stopped_before_any_write`).
    pub(crate) stopped_before_any_write: bool,
    /// A page's save before an action of another page runs now (`Session::save_beside_action`).
    pub(crate) beside_action: bool,
    /// The parts of a list whose row is gone follow it to another row now (`Session::move_list_from_gone_row`).
    pub(crate) leaving_gone_row: bool,
    /// The insert a top-level card makes now, when its extensions' insert triggers get the page's xRec
    /// (`pages/card_insert_xrec.rs`).
    pub(crate) card_insert: Option<crate::records::page_insert_xrec::CardInsert>,
    /// The page whose OnModifyRecord runs now, innermost last: a `Rec.Validate` of its Rec in its own code takes its xRec
    /// (`pages/modify_record_xrec.rs`).
    pub(crate) modify_record_xrec: Vec<crate::pages::modify_record_xrec::ModifyRecordXRec>,
    /// Records whose `CurrFieldNo` is set (a TestPage write validating a field, or an assignment in table
    /// code), with the field's number: what `CurrFieldNo` reads. Held weakly: the entry keeps the record's
    /// allocation, so a later record cannot get the same address and inherit the number.
    pub(crate) curr_field_no: Vec<(std::rc::Weak<RefCell<RecordState>>, i32)>,
    /// The report instances that `Execute` has run: a second `Execute` on one is refused.
    /// A page opened for a `RunObject` action looks its handler up without failing when there is
    /// none (al-vm pages/runobject.rs).
    pub(crate) lenient_bind: bool,
    /// The page's own trigger (lower case) whose AL error ended the last page trigger call that failed, with the page's
    /// object; `None` after an extension's trigger failed. Read where the client turns a trigger's error into its own.
    pub(crate) failed_trigger: Option<(u32, String)>,
    /// The answers the page extensions' triggers of the last page trigger call stated (`exit(Value)`), in the order they ran.
    pub(crate) ext_answers: Vec<bool>,
    /// The last `page_trigger_answer` was a veto by a page extension's trigger.
    pub(crate) ext_vetoed: bool,
    /// The page's own trigger of the last `page_trigger` call ended by running `exit(value)`.
    pub(crate) own_exited: bool,
    /// The last `page_trigger_answer` was the page's own OnInsertRecord vetoing by its named return value
    /// (pages/record_trigger_answer.rs); taken by `insert_draft`.
    pub(crate) named_false_insert: bool,
    /// The insert `insert_draft` runs next is the one the first call on a part without a link makes
    /// (`pages/new_host_part_access.rs`): the parts read nothing again; taken by `insert_draft`.
    pub(crate) insert_keeps_parts: bool,
    /// OnInsertRecord inserted the new row itself and answered false; taken by `pages/expr_set_value.rs`.
    pub(crate) trigger_inserted_row: bool,
    /// The depth of the call stack at which the parts of a page read their rows past a waiting Insert error
    /// (`parts_read_past_waiting_insert`).
    pub(crate) parts_read_past_insert: Option<usize>,
    /// The hosts whose edit the first call on a part stored earlier than the runner did before (`pages/early_stored_host.rs`).
    pub(crate) early_stored_hosts: Vec<crate::pages::EarlyStoredHost>,
    /// The open that starts next is a TestPage's own OpenEdit, OpenView or OpenNew (taken by `open_page_as`).
    pub(crate) test_open: bool,
    /// How many page opens have started: an open that sees it move during its first-row load opened another page there
    /// (`pages/open/read_denial.rs`).
    pub(crate) opens_started: u64,
    /// The page open's read denial that is on its way out, if any (`pages/open/read_denial.rs`).
    pub(crate) read_denial: Option<crate::pages::PageOpenDenial>,
    /// How many test methods the runner started in this session (`Session::start_test_method`): a page records it at each open
    /// (`PageState::opened_in_test_method`).
    pub(crate) test_methods_started: u32,
    /// Set by a FindFirst or FindLast that found a row on Rec in the OnOpenPage of a page an action opened through
    /// RunPageLink (`records.rs`); taken by `open_page_as` into `PageState::run_page_link_open_moved`.
    pub(crate) run_page_link_open_moved: bool,
    /// How many OnOpenPage triggers of pages an action opened through RunPageLink are running now: a by-value copy of Rec taken
    /// in one is `records::RUN_PAGE_LINK_OPEN_COPY` (see `Session::record_by_value`).
    pub(crate) run_page_link_opening: u32,
    /// Rec of the page whose OnOpenPage runs, when an action's link or view filled it (`run_page_link_open/action_open.rs`).
    pub(crate) action_open: Option<crate::run_page_link_open::action_open::ActionOpen>,
    /// How many platform page events run now (`Session::page_event`, `Session::page_validate_event`): a `Record.Validate` from a
    /// subscriber has no page frame under it and no cell (`Session::validate_rec_measured`).
    pub(crate) page_events_running: u32,
    /// The close that starts next is a TestPage's own Close() (taken by `close_with`).
    pub(crate) test_close: bool,
    /// The close that starts next is the walk after a handler's error (taken by `close_with`;
    /// `modal_close_outside_lookup.rs`), and the error that walk leaves for RunModal to raise.
    pub(crate) measured_close_walk: bool,
    /// The next close is the one asked for a page its handler left open; taken by `close_with` (`pages/part_filled_before_read.rs`).
    pub(crate) closing_after_handler: bool,
    pub(crate) walk_raised: Option<al_builtins::native::AlError>,
    /// The AL Error the save of the close running now failed with (`pages/close_save_failed.rs`,
    /// `pages/modal_close_save_error.rs`).
    pub(crate) close_save_error: Option<al_builtins::native::AlError>,
    /// The error a SetValue raises once it has written its value: its insert of the new row failed
    /// (`Session::set_value_insert_hits_onopenpage_row`), or put the row outside the view (`Session::inserted_outside_view`).
    pub(crate) set_value_insert_error: Option<Signal>,
    /// The object whose routine raised `close_save_error` (`Session::error_raised_in` when the save failed).
    pub(crate) close_save_raised_in: Option<usize>,
    /// The TestPage calls running now, innermost last: the root page of the call's page tree and what the pages' own code
    /// did to that tree meanwhile (`pages/shown.rs`).
    pub(crate) shown_frames: Vec<(*const RefCell<crate::pages::PageState>, Vec<crate::pages::ShownNote>)>,
    /// Per page object, the expression controls whose value the page keeps between refreshes (`pages/shown.rs`).
    pub(crate) shown_controls: std::collections::HashMap<u32, Rc<Vec<usize>>>,
    /// The page triggers running now, innermost last, with their page and, for the OnOpenPage of a page the test opened with
    /// `TestPage.OpenView`, its page object (`pages/code_close_veto.rs`, read by
    /// `permissions/permission_probed/extension_code.rs`).
    pub(crate) trigger_kinds: Vec<crate::pages::PageTrigger>,
    /// How many pages opened in the session; each open takes the next id (`consistent_marks/page_view.rs`).
    pub(crate) page_opens: u64,
    /// The page objects with parts whose open reached the parts' read in this session, with whether every such open was the
    /// test's OpenView (`pages/part_find_again_at_open.rs`).
    pub(crate) host_objects_opened: std::collections::HashMap<u32, bool>,
    /// The calls of AL code BC's client answers while a refilled part with a page extension's OnAfterGetRecord reads
    /// (`pages/watched_calls.rs`); `None` outside such a read.
    pub(crate) watched_calls: Option<crate::pages::watched_calls::WatchedCalls>,
    /// What the page handler that runs now did (`pages/handler_statements.rs`).
    pub(crate) handler_run: Option<crate::pages::handler_statements::HandlerRun>,
    /// How many TestPage calls run now, nested (`pages/code_close_veto.rs`).
    pub(crate) client_depth: u32,
    /// Vetoed `CurrPage.Close()` calls waiting for the end of their TestPage call (`pages/code_close_veto.rs`).
    pub(crate) code_close_vetoes: Vec<crate::pages::CodeCloseVeto>,
    /// Pages whose close, requested by OnAfterGetCurrRecord at OpenView, OnQueryClosePage refused twice (`pages/code_close_veto.rs`).
    pub(crate) open_vetoed: Vec<std::rc::Weak<RefCell<crate::pages::PageState>>>,
    /// The TestPage variables a `Trap()` gave the instance of the page AL code ran (`adopt_instance`): their state is not in
    /// `EventState::pages_with_instance`. Read through `Session::page_states_with_instance`.
    pub(crate) trap_adopted: Vec<std::rc::Weak<RefCell<crate::pages::PageState>>>,
    /// The pages whose control OnValidate runs now, innermost last (`Session::run_control_onvalidate`): page code's record calls
    /// on their Rec are recorded in that OnValidate (`Session::note_page_rec_call`).
    pub(crate) onvalidate_pages: Vec<Rc<RefCell<crate::pages::PageState>>>,
    /// The stored rows the other open pages showed when the running action's trigger started, innermost action last
    /// (`pages/read_page_again.rs`).
    pub(crate) rows_beside_action: Vec<Vec<crate::pages::ShownStoredRow>>,
    /// The pages whose PageHandler or ModalPageHandler runs now, innermost last (`Session::answer_page`).
    pub(crate) pages_in_handler: Vec<std::rc::Weak<RefCell<crate::pages::PageState>>>,
    /// How many unhandled OnQueryClosePage messages got an id (`CloseOutcome::query_message_failed`): only compared.
    pub(crate) query_message_deliveries: u64,
}

/// Event subscriptions and what the Event Subscription table reports.
#[derive(Default)]
pub(crate) struct EventState {
    /// Manual event subscriptions made by `BindSubscription`.
    pub(crate) bindings: Vec<dispatch::Binding>,
    /// Successful binding and language changes invalidate literal field caption reuse.
    pub(crate) caption_context_revision: u64,
    /// Moved only by a successful `BindSubscription` and an unbind (`Session::bound_at`), unlike `caption_context_revision`.
    pub(crate) binding_revision: u64,
    /// The bound instances of the live manual bindings when the test session's login ended (`Session::note_login_end`), as
    /// `Weak` handles so a freed instance's address is never taken by a later one; empty before it and in a session that
    /// opens no company.
    pub(crate) login_bindings: Vec<std::rc::Weak<RefCell<crate::Instance>>>,
    /// The ones a partner app's login subscriber made (`partner_bindings.rs`); none of them is in `login_bindings`.
    pub(crate) partner_bindings: crate::partner_bindings::PartnerBindings,
    /// Manual bindings whose bound instance the globals of a page reached when they were made (`page_held_bindings.rs`,
    /// al-runner issue 6924).
    pub(crate) page_held: Vec<crate::page_held_bindings::PageHeld>,
    /// The pages that have an instance and may still run code (`page_held_bindings.rs`).
    pub(crate) pages_with_instance: Vec<std::rc::Weak<RefCell<crate::pages::PageState>>>,
    /// The closed pages `pages_with_instance` dropped although a part list still holds them. Read only by
    /// `Session::only_live_page_of_its_object`, which still counts them.
    pub(crate) gone_parts: Vec<std::rc::Weak<RefCell<crate::pages::PageState>>>,
    /// The pages a Page variable's non-modal `Run` showed last (`page_held_bindings.rs`).
    pub(crate) page_var_runs: Vec<std::rc::Weak<RefCell<crate::pages::PageState>>>,
    /// What the Event Subscription table reports (calls handled, bound instances).
    pub(crate) event_stats: Rc<platform::EventStats>,
    /// `publish` is about to raise its event: the next `raise` has an event frame on the stack.
    pub(crate) publish_frame: bool,
    /// The subscribers (object, routine) the next raise reaches, when only some of them (`Session::raise_to`); the events
    /// raised inside them reach every subscriber.
    pub(crate) only_targets: Option<Vec<(usize, usize)>>,
    /// Set by `publish` for an IncludeSender event whose sender is not pinned: a subscriber that asks for it is refused with this text.
    pub(crate) sender_refused: Option<String>,
    /// Set by `finish_call` for a publisher: per argument, the global of the caller's instance a `var` argument names
    /// (instance, global slot). `publish` hands it to `raise` and the subscribers' frames alias those globals.
    pub(crate) var_origins: Vec<Option<(Rc<RefCell<crate::Instance>>, usize)>>,
    /// Set just before a subscriber is called, taken by its frame: (parameter slot, instance, global slot).
    pub(crate) next_aliases: Vec<(usize, Rc<RefCell<crate::Instance>>, usize)>,
    /// Set just before a subscriber is called, taken by its frame: the call is an event subscriber dispatch.
    pub(crate) next_is_subscriber: bool,
    /// Set by `publish` just before the raise: the publisher routine (object, routine) and the answer of
    /// `Session::raise_args` it took from `raise_args`, and whether a by-value Record argument is the
    /// record of a data item handed from its `OnAfterGetRecord` (`Session::own_item_view_handed`); taken by
    /// `raise_to_subscribers` for `Session::event_publisher`.
    pub(crate) by_value_publisher: Option<(usize, usize, crate::records::RaiseArgs, bool)>,
    /// Set by `finish_call` for a publisher call, taken by `publish`, cleared after the call: `Session::raise_args`.
    pub(crate) raise_args: crate::records::RaiseArgs,
    /// Set just before a subscriber is called, taken by its frame (`records::ByValueCall`), cleared after the call: per
    /// subscriber parameter, what `Session::event_args` says of it.
    pub(crate) next_event_args: Vec<crate::records::EventArg>,
    /// Set by `publish` for a publisher `blob_transfer::measured_publisher` names and by `table_event` for an event
    /// `blob_transfer::measured_table_event` names, just before the raise; taken by `raise_to_subscribers`.
    pub(crate) blob_publisher: Option<crate::blob_transfer::BlobEvent>,
    /// Set just before a subscriber is called, taken by its frame, cleared after the call: the raise of a `blob_publisher`
    /// event to a subscriber `blob_transfer::measured_subscriber` names (`blob_transfer::Argument::measured_call`).
    pub(crate) next_blob_event: bool,
    /// The event subscriber calls on the stack, innermost last: (publisher object, subscriber object, subscriber routine) for
    /// the shapes whose event recursion error text is pinned, `None` for another (the call-depth error names event
    /// recursion when any is on the stack).
    pub(crate) subscriber_stack: Vec<Option<(usize, usize, usize)>>,
    /// The isolated event subscribers that run, innermost last, with what an error of each puts back (`isolated_commit.rs`).
    pub(crate) isolated_subscribers: Vec<crate::isolated_commit::IsolatedFrame>,
    /// Set by `finish_call` just before the call, taken by the callee's frame (`Frame::var_lens`).
    pub(crate) next_var_lens: Vec<Option<i32>>,
    /// Set by `finish_call` just before the call, taken by the callee's frame (`Frame::var_codeunits`).
    pub(crate) next_var_codeunits: Vec<Option<crate::clear_shared_codeunit::VarCodeunit>>,
    /// Set by `finish_call` just before the call, taken by the callee's frame (`Frame::bound_fields`).
    pub(crate) next_bound_fields: Option<Box<crate::var_decimal_field::Bound>>,
    /// Set by `publish` for the raise, taken by `raise_to_subscribers` (`var_decimal_field`).
    pub(crate) publisher_bound_fields: Option<Box<crate::var_decimal_field::Bound>>,
    /// Set by `finish_call` just before the call, taken by the callee's frame (`Frame::option_hops`).
    pub(crate) next_option_hops: Vec<bool>,
    /// Set by `finish_call` just before the call, taken by the callee's frame (`Frame::option_shown`).
    pub(crate) next_option_shown: Vec<Option<crate::var_option::Shown>>,
    /// Set by `finish_call` just before the publisher runs, taken by `raise_to_subscribers`.
    pub(crate) publisher_captions: crate::var_option::Captions,
    /// The captions the subscribers that run show in place of member names, with those names, innermost raise last
    /// (`var_option::Session::show_captions`; the raise takes its own off again).
    pub(crate) captions_shown: Vec<crate::var_option::CaptionsAndNames>,
    /// Set by `finish_call` just before the call, taken by the callee's frame (`Frame::hand_on_origins`).
    pub(crate) next_hand_on_origins: Vec<bool>,
    /// Set by `finish_call` (by `raise_to_subscribers` for a subscriber) just before the call, taken by the callee's frame
    /// (`Frame::option_carried`).
    pub(crate) next_option_carried: Vec<crate::var_option::Carried>,
    /// A publisher's marks of `var_option::option_carried_of`, set by `finish_call` and taken by `publish` and
    /// `raise_to_subscribers`, under the measured event contract only.
    pub(crate) publisher_option_carried: Vec<crate::var_option::Carried>,
    /// Per parameter: `var_option::carried::carried_args` let a value that carries another list or none through to this `var`
    /// Option parameter with members, which binds it as it is. Set by `finish_call` just before the call, taken by the
    /// callee's binding (`lib.rs`), cleared after the call.
    pub(crate) next_carried_kept: Vec<bool>,
    /// The declared lengths of a publisher's `var` Text and Code arguments (`var_lens_of`), set by `finish_call` just before
    /// the publisher runs and taken by `publish`, which hands them to the subscribers that read them.
    pub(crate) publisher_var_lens: Vec<Option<i32>>,
    /// Events being raised that have no publisher routine (table, page and Global Triggers
    /// events): BC puts frames between the subscriber and its caller that are not pinned, so the
    /// live call stack is not answered while one runs.
    pub(crate) unpinned_event_depth: usize,
    /// Set while `MakeDateFilter` is raised: subscribers of dependency apps (Microsoft's Filter Tokens) are left out (filterevents.rs).
    pub(crate) skip_dependency_subscribers: bool,
    /// Apps whose subscribers do not run, because they are not installed yet (`Session::set_apps_not_installed`).
    pub(crate) not_installed_apps: Option<std::collections::BTreeSet<u32>>,
    /// While the subscribers of `GetDatabaseTableTriggerSetup` answer for one table: the number of `Session::frames` below
    /// the ask, so that the frames from there on are the ask's own (`Session::note_dotnet`). Also marks the read the
    /// subscribers make under a restricted set (permission_trigger_setup.rs).
    pub(crate) db_setup_ask: Option<usize>,
    /// While `Session::marked_uses_in` runs: the codeunits whose marked single instance had a global read or written
    /// (single_unmeasured.rs). `None`: none runs.
    pub(crate) marked_uses: Option<crate::MarkedUses>,
    /// The watch of the `Global Triggers` raises, while one runs (raise_watch.rs). `None`: none runs.
    pub(crate) raise_watch: Option<Box<crate::raise_watch::RaiseWatch>>,
    /// What the subscribers of `Global Triggers` answered, per table object (globaltriggers.rs).
    pub(crate) global_setups: std::collections::HashMap<usize, globaltriggers::GlobalSetup>,
    /// The record methods that write a database table and run now, the innermost last (delete_mask.rs).
    pub(crate) database_writes: Vec<crate::delete_mask::DatabaseWrite>,
    /// The tables whose first plain Insert's setup ask failed in the measured shape (setup_ask_cells.rs), with the marks
    /// that ask collected and the call it ran in. Only a later plain Insert in that call reads it; every other reader
    /// sees the table as not asked (main).
    pub(crate) failed_asks: std::collections::HashMap<usize, (crate::MarkedUses, crate::setup_ask_cells::AskFrame)>,
}

/// A filter of a SetTableView as (field, filter group, filter text).
pub(crate) type ViewFilterKey = (usize, i32, String);

/// Code coverage recording.
#[derive(Default)]
pub(crate) struct CoverageState {
    /// `CodeCoverageLog` is recording.
    pub(crate) code_coverage: bool,
    /// `al-runner test --coverage`: runs per statement position (`Program::positions`) since the last
    /// [`Session::take_coverage`]. `None` when coverage is off, which costs one branch per statement.
    pub(crate) coverage_counts: Option<(Vec<u32>, Vec<u32>)>,
    /// What recording noted (`platform/coverage.rs`).
    pub(crate) recorder: platform::coverage::Recorder,
    /// `al-runner impact-index build`: what the code raised and touched (`impact.rs`). `None` when off. A cell, so
    /// that the readers that take `&self` (a report's schema) can note too.
    pub(crate) impact: std::cell::RefCell<Option<crate::impact::Touches>>,
    /// `impact` is on: the one branch a note costs when it is off.
    pub(crate) impact_on: bool,
    /// The cell tap of the observer fixture (`observer_tap.rs`). `None` when off: one branch per routine call.
    pub(crate) cells: Option<Box<crate::observer_tap::Tap>>,
    /// `al-runner test --profile`: the session's call tree (`profile.rs`). `None` when off: one branch per statement,
    /// call, builtin return and record method.
    pub(crate) profiler: Option<Box<crate::profile::Profiler>>,
    /// What stopped Company Triggers of a partner app's install session left, and the watch for it (`stop_left.rs`).
    pub(crate) stop_left: crate::stop_left::StopLeft,
    /// Per table the store's access watch watches (object index), the call stack of the first record operation on it, from
    /// [`Session::arm_watch_sites`] to [`Session::take_watch_sites`]; `None` outside (`faultsite.rs`).
    pub(crate) watch_sites: Option<std::collections::BTreeMap<u32, Vec<crate::FaultFrame>>>,
}

/// `Language` and `FormatRegion` of a report instance.
pub(crate) struct VariableCulture {
    pub(crate) inst: std::rc::Weak<std::cell::RefCell<al_builtins::value::Instance>>,
    /// The last language the caller or a trigger assigned; `None` reads as -1.
    pub(crate) language: Option<i32>,
    /// The caller assigned `language`, no trigger.
    pub(crate) by_caller: bool,
    pub(crate) region: Option<String>,
    /// A run or a SaveAs used what the caller set: `FormatRegion` is not measured any more.
    pub(crate) spent: bool,
    /// That was a SaveAs: `Language` is not measured any more either.
    pub(crate) saved: bool,
}

/// The report being run: language, trigger flow, dataset.
#[derive(Default)]
pub(crate) struct ReportState {
    /// How many calls of a report builtin run now (`reports/excel_sheets.rs` `report_call`), from the entry to every way out.
    pub(crate) report_calls: u32,
    /// Counts the reads that found selection state for a rendering report (`Session::note_report_management_state`). Only a
    /// difference over one run or save is read.
    pub(crate) management_state_seen: u64,
    /// `Report.Run` on a variable: the variable gets a new instance when the run ends and the old one keeps its state for whoever holds it.
    pub(crate) rebind_after_run: bool,
    /// `CurrReport.Language` of the running report (`reports.rs`); `None` until a trigger sets it.
    pub(crate) curr_report_language: Option<i32>,
    /// `CurrReport.FormatRegion` of the report started by `Run` or `RunModal` (empty text until a trigger sets it).
    pub(crate) format_region: Option<String>,
    /// The instance had a `Language` when the running run started: no trigger changes the running language.
    pub(crate) language_fixed: bool,
    /// An OnInitReport of this test set `CurrReport.Language`: from there on every read of the language is assumed.
    pub(crate) init_language_set: bool,
    /// A trigger of this run set `format_region` after `CurrReport.Language`.
    pub(crate) region_after_language: bool,
    /// `Language` and `FormatRegion` set on a report variable outside a run, by variable (`reports.rs` `variable_culture`):
    /// the language, the region, and whether a SaveAs already used them.
    pub(crate) variable_culture: Vec<VariableCulture>,
    /// The language the running SaveAs got from its variable: `CurrReport.Language` reads it and `Format` follows it until a
    /// trigger sets another.
    pub(crate) run_language: Option<i32>,
    /// The running SaveAs got its `format_region` from its variable: `CurrReport.FormatRegion` reads it.
    pub(crate) variable_region: bool,
    /// The running SaveAs writes a report whose `FormatRegion` property is set: `CurrReport.FormatRegion` is not pinned there.
    pub(crate) region_property: bool,
    /// While `OnInitReport` of a report with the `FormatRegion` property runs: that region. Which culture `Format` uses there is
    /// not pinned, so a culture-dependent `Format` is refused (`FormatCtx::region_unpinned`).
    pub(crate) region_in_init: Option<String>,
    /// The call depth of the `OnInitReport` trigger being run, and whether it called
    /// `CurrReport.Quit` (al-vm reports.rs).
    pub(crate) report_init_depth: Option<usize>,
    pub(crate) report_quit: bool,
    /// The call depth of the report trigger being run and what it may ask of the report
    /// (`CurrReport.Skip`, `Break`, `Quit`), and the request it made (al-vm reports.rs).
    pub(crate) report_trigger: Option<(usize, crate::reports::TrigKind)>,
    pub(crate) report_flow: Option<crate::reports::Flow>,
    /// The report instance whose `OnPreRendering` last ran `CurrReport.Quit`.
    pub(crate) quit_at_pre_rendering: Option<std::rc::Weak<std::cell::RefCell<al_builtins::value::Instance>>>,
    /// The report trigger the error now unwinding first left, (object index, kind): what a SaveAs that failed reads to tell
    /// where its error came from (`reports/save_trigger_error.rs`). Set by the first trigger call the error leaves and kept
    /// while it unwinds through the triggers of outer reports; cleared when a trigger returns, when AL code or a SaveAs
    /// catches an error (`caught_errors.rs`) and when a SaveAs run starts.
    pub(crate) failed_trigger: Option<(usize, crate::reports::TrigKind)>,
    /// The reports that started in the session: each first initialization of a report instance, each start of a report
    /// body and each RunRequestPage counts one, except the one RunRequestPage a SaveAs run may make in its measured shape
    /// (`reports/save_trigger_error.rs` `request_page_closed`). Read only as a difference over one SaveAs run: another
    /// report that ran during it leaves the cells' shape.
    pub(crate) reports_started: u64,
    /// The SaveAs run in progress, for the RunRequestPage its trigger may run (`reports/save_trigger_error.rs` `save_run`,
    /// which sets it at the start of the run and clears it when the run ends).
    pub(crate) save_run: Option<SaveRun>,
    /// Report instances a report method ran on (`reports/excel_sheets.rs` `report_call`, after the call): an instance that is
    /// not listed had only procedure calls since it was made, the one instance fact of the measured RunRequestPage.
    pub(crate) report_methods_ran: Vec<std::rc::Weak<RefCell<Instance>>>,
    /// The report method running now (`reports/excel_sheets.rs` `report_call`) was called on a report variable that is
    /// fresh (`report_variable_fresh`). Read by the SaveAs gate at the start of its run.
    pub(crate) fresh_receiver: bool,
    /// A `CurrReport.Skip`, `Break` or `Quit` is leaving the procedures down to the report trigger at this depth.
    pub(crate) flow_unwind: Option<usize>,
    /// The `[RequestPageHandler]` that runs (`reports/request_handler.rs`).
    pub(crate) request_handler: Option<crate::reports::request_handler::RequestHandler>,
    /// The run failed on a DataItemTableView `const(0D)` (`report_prepare`): a SaveAs whose answer is used keeps that error
    /// as the last error (corpus:"LT CJ Dataset Tests"/ZeroDateView_ConstZeroDate_SaveAsXml).
    pub(crate) zero_date_view_failed: bool,
    /// A request page save raised the `MaximumDatasetSize` cancel; taken when its handler ends (`reports/dataset_limit.rs`).
    pub(crate) page_save_raised: Option<String>,
    /// What the failed column source of the run left (`reports/column_source_error.rs`), taken by the `save_trigger_error` of the
    /// SaveAs whose run set it.
    pub(crate) column_error: ColumnError,
    /// The report instances that were started, and how (`reports/running.rs`): one variable runs once.
    pub(crate) report_started: Vec<(std::rc::Weak<RefCell<Instance>>, crate::reports::running::Started)>,
    /// The parameters string of the `Execute` about to run (taken by `report_body`).
    pub(crate) execute_parameters: Option<String>,
    /// Report variables whose `UseRequestPage(false)`, as their first use, ran an OnInitReport that quit: their next Run or
    /// RunModal runs nothing (`reports/quit_in_init.rs`).
    pub(crate) report_quit_deferred: Vec<std::rc::Weak<RefCell<Instance>>>,
    /// The `ExcelLayoutMultipleDataSheets = true` admission of the running report call (`reports/excel_sheets.rs`: set and
    /// restored around each report call that runs a report or reads its layout).
    pub(crate) excel_sheets: crate::reports::ExcelSheetsAdmission,
    /// Report instances whose Run, RunModal or Execute is running now, innermost last (`RunningReport`).
    pub(crate) report_running: Vec<RunningReport>,
    /// `RequestOptionsPage.Caption` set by the code of a report outside its request page's OnOpenPage, by report instance: the
    /// getter reads it back (see `reports.rs`, `request_page_caption`).
    pub(crate) request_captions: Vec<(std::rc::Weak<RefCell<Instance>>, String, Option<String>)>,
    /// `CurrReport.PrintOnlyIfDetail` of the running processing-only report: set by its setter, cleared when a run starts.
    pub(crate) print_only_if_detail: bool,
    /// The Blob buffer the last `Query.SaveAsCsv` wrote, and its content then (see `queries.rs`, `query_save_csv`).
    pub(crate) csv_written: Option<(al_builtins::stream::BlobRef, Vec<u8>)>,
    /// Report variables a `SaveAs` was called on: a second `SaveAs` on one whose first ended before it was marked
    /// executed is refused (what BC does then is not pinned).
    pub(crate) report_save_tried: Vec<std::rc::Weak<RefCell<Instance>>>,
    /// Report variables a procedure of the caller initialized before their run (`SetParameters` and the like; `permission_gates.rs`).
    pub(crate) prepared: Vec<std::rc::Weak<RefCell<Instance>>>,
    /// Report variables that took the stored request page values at their first use (`Session::take_stored_values`).
    pub(crate) stored_taken: Vec<crate::pages::Taken>,
    /// Report variables whose values rest on assumption `report-ext-save-values` (`pages/open/values.rs` `rests_on_stored`).
    pub(crate) rests_on_stored: Vec<std::rc::Weak<RefCell<Instance>>>,
    /// The runs whose request page closed with stored values of a reportextension in play, until they end without an error
    /// (`pages/open/values.rs`).
    pub(crate) ext_closes: Vec<crate::pages::ExtClose>,
    /// Report variables whose request page OnInit ran at a procedure's first use (`Session::first_use`): the run does not
    /// run it again.
    pub(crate) rp_init_done: Vec<std::rc::Weak<RefCell<Instance>>>,
    /// The report instances whose request page OnInit ran before their `[ReportHandler]` was called: a run the handler starts
    /// does not run it again (corpus:"LT AE Report Handler Calls"/Handler_RunsReport).
    pub(crate) rp_init_by_handler: Vec<std::rc::Weak<RefCell<Instance>>>,
    /// For each report body running, innermost last: how it was started, which says what `CurrReport.Preview()` answers.
    pub(crate) report_preview_pinned: Vec<ReportStart>,
    /// For each of those bodies started by a start method, what `CurrReport.TargetFormat()` answers (`target_format.rs`).
    pub(crate) target_formats: Vec<crate::reports::target_format::RunFormat>,
    /// The report running now was started by `RunModal` (its request page's Preview and Print are not pinned).
    pub(crate) run_modal: bool,
    /// The report running now was started by the static `Report.Run` or `Report.RunModal` with the report id as its only
    /// argument and not swapped by SubstituteReport (`run_started_as`): not on a report variable, not another overload.
    pub(crate) run_bare: bool,
    /// The report running now was started by `Run` or `RunModal` on a report variable (`reports.rs`), not by a static form
    /// (`run_started_as`).
    pub(crate) run_by_variable: bool,
    /// The report running now was started with SystemPrinter `true` (`Report.Run(Id, .., true)`): a run that renders would
    /// print (`report_placeholder::run`).
    pub(crate) system_printer: bool,
    /// The filters each data item record got from a `SetTableView`: the request page shows those and not the filters a procedure
    /// of the report set on the item. Held by a `Weak` of the record and not by its address: a `Weak` keeps the allocation, so no
    /// later record can get the address of one that is gone and read its view (al-runner CI flake of reports/request-page/
    /// corpus:"LT RpT Filters"/RequestFilterFields_Handler_SetsFilters). The entries of dropped records go on each new SetTableView.
    /// The view is the whole one the record held after that call (`view_given_to`).
    pub(crate) set_view_filters: Vec<SetView>,
    /// The filters each `DataItemTableView` gave the record of a data item of the report's own, by record
    /// (`reports/item_view.rs`).
    pub(crate) item_views: Vec<crate::reports::item_view::ItemView>,
    /// The dataset a `Report.SaveAs(.., Xml, ..)` run is writing (al-vm reports.rs).
    pub(crate) dataset: Option<crate::dataset::Dataset>,
}

/// How the report running now was started: `run_modal`, `run_bare` and `run_by_variable` of [`ReportState`].
#[derive(Clone, Copy)]
pub(crate) struct RunStart {
    pub(crate) modal: bool,
    pub(crate) bare: bool,
    pub(crate) by_variable: bool,
}

impl ReportState {
    /// Sets how the report that starts now was started, and answers how the one running before it was (`end_run`).
    pub(crate) fn start_run(&mut self, start: RunStart) -> RunStart {
        self.set_start(start)
    }

    /// `start_run` for `Run` (`modal` false) or `RunModal` on a report variable (`reports.rs`).
    pub(crate) fn start_variable_run(&mut self, modal: bool) -> RunStart {
        self.start_run(RunStart {
            modal,
            bare: false,
            by_variable: true,
        })
    }

    /// Restores how the report running before a run was started (`start_run`).
    pub(crate) fn end_run(&mut self, outer: RunStart) {
        self.set_start(outer);
    }

    /// Sets `run_modal`, `run_bare` and `run_by_variable` from `start` and answers their values before.
    fn set_start(&mut self, start: RunStart) -> RunStart {
        let before = RunStart {
            modal: self.run_modal,
            bare: self.run_bare,
            by_variable: self.run_by_variable,
        };
        RunStart {
            modal: self.run_modal,
            bare: self.run_bare,
            by_variable: self.run_by_variable,
        } = start;
        before
    }

    /// The `SetTableView` filters of `rec`, if it got any.
    pub(crate) fn view_filters_of(&self, rec: &Rc<RefCell<RecordState>>) -> Option<&Vec<ViewFilterKey>> {
        self.set_view_of(rec).map(|(_, v, _)| v)
    }

    /// The view `rec` held right after its last `SetTableView`, if it got one.
    pub(crate) fn view_given_to(&self, rec: &Rc<RefCell<RecordState>>) -> Option<&GivenView> {
        self.set_view_of(rec).map(|(_, _, view)| view)
    }

    fn set_view_of(&self, rec: &Rc<RefCell<RecordState>>) -> Option<&SetView> {
        self.set_view_filters
            .iter()
            .find(|(w, _, _)| std::ptr::eq(w.as_ptr(), Rc::as_ptr(rec)))
    }

    /// Records that `rec` got `origin` and the view it holds now from a `SetTableView`, over the view `before`, replacing its
    /// earlier entry and dropping those of records gone.
    pub(crate) fn set_view_filters_of(
        &mut self,
        rec: &Rc<RefCell<RecordState>>,
        origin: Vec<ViewFilterKey>,
        before: &crate::records::View,
    ) {
        self.set_view_filters
            .retain(|(w, _, _)| w.strong_count() > 0 && !std::ptr::eq(w.as_ptr(), Rc::as_ptr(rec)));
        let given = GivenView {
            view: crate::records::View::of(&rec.borrow()),
            over_none: before.is_first(),
        };
        self.set_view_filters.push((Rc::downgrade(rec), origin, given));
    }
}

/// One entry of `set_view_filters`: the record, the filters and the view it was given.
pub(crate) type SetView = (std::rc::Weak<RefCell<RecordState>>, Vec<ViewFilterKey>, GivenView);

/// The view a `SetTableView` gave a data item.
pub(crate) struct GivenView {
    /// The view the item held right after the call.
    pub(crate) view: crate::records::View,
    /// Whether the item held no view before the call.
    pub(crate) over_none: bool,
}

/// A SaveAs run, for the RunRequestPage its trigger may run (corpus pull request 1687, `reports/save_trigger_error.rs`).
#[derive(Clone, Copy)]
pub(crate) struct SaveRun {
    /// The report the SaveAs runs (object index).
    pub(crate) report: usize,
    /// The count of reports started that the run expects: its own report body, and no other.
    pub(crate) expected: u64,
    /// The SaveAs was called on a fresh report variable (`ReportState::fresh_receiver`), or by number.
    pub(crate) fresh: bool,
    /// The report trigger of the SaveAs report that runs a RunRequestPage of a measured shape, until its page closes.
    pub(crate) pending: Option<crate::reports::TrigKind>,
    /// The one measured RunRequestPage the run made (`request_page_closed`).
    pub(crate) page: Option<MeasuredPage>,
}

/// The measured RunRequestPage of a SaveAs run (`reports/save_trigger_error.rs` `request_page_closed`).
#[derive(Clone, Copy)]
pub(crate) struct MeasuredPage {
    /// The report trigger of the SaveAs report that ran it: the error may only leave that trigger.
    pub(crate) trigger: crate::reports::TrigKind,
    /// Its error is the wrapped error of a SetupPrinters subscriber (`closing_error`), not a literal `Error`.
    pub(crate) wrapped: bool,
}

/// One report run in progress (`ReportState::report_running`).
pub(crate) struct RunningReport {
    pub(crate) inst: std::rc::Weak<RefCell<Instance>>,
    /// Started by Run or RunModal (not Execute): a RunModal of the instance raises ObjectHasAlreadyBeenRun (see `reports.rs`,
    /// `REPORT_RUN_1 | REPORT_RUNMODAL_1`).
    pub(crate) by_run: bool,
    /// Whether this run showed its request page: what `UseRequestPage()` answers in the run's triggers
    /// (`reports/running.rs`, `use_request_page_getter`).
    pub(crate) shows_page: bool,
    /// Whether the run's triggers answer `UseRequestPage()` with `shows_page`: not for a Print run as an Execute (not pinned).
    pub(crate) answers_getter: bool,
    /// The call depth and the number of page triggers running when the run started: a report trigger entered deeper and the
    /// one page trigger above them belong to this run (`running_page_answer`).
    pub(crate) depth: usize,
    pub(crate) page_triggers: usize,
    /// The transaction world the run entered for its TransactionType Update or Snapshot: the type decides whether a write is
    /// allowed there, whatever the session's type (`Session::gate_read_only_type`). With it `TxState::tx_world` in the report's own
    /// code: a higher one is a Codeunit.Run, an import or a report it runs.
    pub(crate) typed_world: Option<(i32, usize)>,
    /// Who has control while this run's request page is open.
    pub(crate) request_page: RequestPagePhase,
    /// The Preview (true) or Print (false) action closed this run's request page (`reports/preview_print.rs`).
    pub(crate) preview_action: Option<bool>,
}

/// [`RunningReport::request_page`].
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub(crate) enum RequestPagePhase {
    /// The page is not open: before it, after it, or a run without it.
    #[default]
    Closed,
    /// The page is open: its triggers or its `[RequestPageHandler]` run.
    Page,
}

/// The error a failed report column source left in the run of a SaveAs (`ReportState::column_error`).
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub(crate) enum ColumnError {
    #[default]
    None,
    /// Wrapped as "The SourceExpr for report control '<column>' is not valid. ..." (code ReportSourceExpression).
    Wrapped,
    /// [`ColumnError::Wrapped`], where the failing expression is a format expression of the column, not its source.
    WrappedFormat,
    /// An operator error of the column's arguments on a BC major that leaves it as it is (code AL:DivideByZero or AL:Overflow).
    Unwrapped,
}

/// How a running report body was started (`report_preview_pinned`).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum ReportStart {
    /// `Run` or `RunModal`.
    Run,
    /// `Execute`.
    Execute,
    /// `SaveAs` (to a stream or, OnPrem, to a file).
    SaveAs,
    /// `OnInitReport` of a report started by one of the methods above or by `RunRequestPage`.
    Init,
    /// `OnInitReport` run by the first call of a procedure of the report.
    FirstUse,
    /// The request page of a `RunRequestPage`, while it is open.
    RequestOnly,
}

/// The database reads of the open transaction (`OpenTx::reads`), noted by `Session::note_open_read`,
/// `Session::note_system_id_read` and `Session::note_table_read` (al-vm `records/stale_rule.rs`). A loop of reads keeps no
/// list (review of PR 10898, round 4, MED 1).
#[derive(Debug, Default)]
pub(crate) struct OpenReads {
    /// The reads main's rollback rule saw: every noted read but a RecordRef.GetBySystemId and the field load of a partial
    /// record (`after_rollback`).
    pub(crate) rollback: ReadSummary,
    /// The reads the chains beside a RecordRef lock read (`recordref_chain_elsewhere_measured`): every noted read but of the
    /// Company table.
    pub(crate) chain: ReadSummary,
    /// How many LockTable calls ran before the first read of the Company table.
    pub(crate) company_read_at: Option<usize>,
    /// How many reads of the Company table (saturating).
    pub(crate) company_reads: u32,
    /// The first read of the Company table was the cells' Record.FindFirst with the filter `Name <> CompanyName()` and without
    /// MarkedOnly. It finds a row whenever the lock in another company runs: that company is a row of the Company table, and a
    /// Delete or Rename of it is a write, which no chain has.
    pub(crate) company_read_as_cells: bool,
    /// A read of a table's rows that no record method noted (a Query, a TableRelation check): only the chains beside a
    /// RecordRef lock read it.
    pub(crate) outside_record_methods: std::cell::Cell<bool>,
    /// How many record methods that read are running (`Session::note_open_read`, `Session::left_read_method`).
    pub(crate) in_read_method: u32,
}

impl OpenReads {
    /// Nothing noted.
    pub(crate) fn is_clear(&self) -> bool {
        self.rollback.count == 0
            && self.chain.count == 0
            && self.company_read_at.is_none()
            && !self.outside_record_methods.get()
            && self.in_read_method == 0
    }
}

/// Reads of the open transaction (`OpenReads`): how many, the first, and whether every one was a Get of the first one's row.
#[derive(Debug, Default)]
pub(crate) struct ReadSummary {
    /// How many reads (saturating).
    pub(crate) count: u32,
    /// The first read.
    pub(crate) first: Option<OpenRead>,
    /// Every read was a Get with the table, company and key of `first`.
    pub(crate) all_gets_of_first: bool,
}

impl ReadSummary {
    /// Notes a read of `table` in `company`, `key` for a Get: the first one whole, a later one only as whether it is a Get
    /// of the first one's row.
    pub(crate) fn note(
        &mut self,
        table: u32,
        company: &Option<String>,
        key: Option<&[Value]>,
        locks_before: usize,
        source: ReadSource,
    ) {
        self.count = self.count.saturating_add(1);
        let same_row = self.first.as_ref().map(|f| {
            f.table == table
                && f.company == *company
                && matches!((&f.key, key), (Some(a), Some(b)) if crate::records::same_key(a, b))
        });
        match same_row {
            Some(same_row) => self.all_gets_of_first &= same_row,
            None => {
                self.first = Some(OpenRead {
                    table,
                    company: company.clone(),
                    key: key.map(<[Value]>::to_vec),
                    locks_before,
                    source,
                });
                self.all_gets_of_first = key.is_some();
            }
        }
    }
}

/// One database read of the open transaction (`ReadSummary::first`).
#[derive(Debug)]
pub(crate) struct OpenRead {
    pub(crate) table: u32,
    pub(crate) company: Option<String>,
    /// The key a Get named; `None` for any other read.
    pub(crate) key: Option<Vec<Value>>,
    /// How many LockTable calls of the open transaction ran before it (`OpenTx::locked_tables`).
    pub(crate) locks_before: usize,
    pub(crate) source: ReadSource,
}

/// What made a read of `OpenReads`.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum ReadSource {
    /// A Record method, or a RecordRef method that runs it.
    Record,
    /// `RecordRef.Get(RecordId)`.
    RecordRefGet,
    /// `RecordRef.GetBySystemId`: main's rollback rule did not see it.
    RecordRefBySystemId,
    /// The load of a partial record's missing fields, by a field read or by `LoadFields`: main's rollback rule did not see
    /// it.
    FieldLoad,
    /// A find through a RecordRef (`Session::through_recordref`): seen by main's rollback rule as a Record's; no cell reads the
    /// Company table this way (review of PR 10874, round 6, HIGH 1).
    RecordRefFind,
}

/// One LockTable of the open transaction.
#[derive(Debug)]
pub(crate) struct LockedTable {
    pub(crate) table: u32,
    pub(crate) company: Option<String>,
}

impl OpenTx {
    /// The open transaction's locks are Record.LockTable calls and nothing else.
    pub(crate) fn only_lock_table(&self) -> bool {
        let l = &self.locks;
        l.lock_tx
            && !l.isolation_lock
            && l.lock_unpinned.is_none()
            && !l.recref_lock_tx
            && !self.locked_tables.is_empty()
    }

    /// A LockTable through `r`, a Record or a RecordRef, ran.
    pub(crate) fn note_locked_table(&mut self, r: &al_builtins::value::RecordState) {
        self.locked_tables.push(LockedTable {
            table: r.table,
            company: r.company.clone(),
        });
    }

    /// Whether a LockTable of `table` holds, in any company.
    pub(crate) fn table_locked(&self, table: u32) -> bool {
        self.locked_tables.iter().any(|l| l.table == table)
    }

    /// Whether the LockTable calls of `table` all lock it in one company other than `company` (as `RecordState::company`, `None`
    /// the session's), with exactly one of the two the session's: the two companies the cells have, a buffer of the session's
    /// company and a lock in the other (corpus PR 2293 Q2, corpus PR 2325 F1 to F6, `OtherCompany` in
    /// FailedInsertEdgeShapes.al:3211-3218), or a buffer of the other and a lock in the session's (corpus PR 2325 P2; corpus PR
    /// 2335 StaleWriteRecordRefLock.al:1041). Such a lock does not count for a stale buffer (assumption
    /// `stale-buffer-lock-other-company`); a lock in a third company counts, as on main.
    pub(crate) fn table_locked_elsewhere_only(&self, table: u32, company: &Option<String>) -> bool {
        let mut of_table = self.locked_tables.iter().filter(|l| l.table == table);
        let Some(first) = of_table.next() else {
            return false;
        };
        matches!((&first.company, company), (Some(_), None) | (None, Some(_)))
            && of_table.all(|l| l.company == first.company)
    }

    /// Whether a LockTable of `table` is contact with the table for a stale buffer of `company`: any lock of it but one
    /// [`OpenTx::table_locked_elsewhere_only`] covers.
    pub(crate) fn table_lock_is_contact(&self, table: u32, company: &Option<String>) -> bool {
        self.table_locked(table) && !self.table_locked_elsewhere_only(table, company)
    }

    /// Holds what a new session holds (`install_left.rs`). Every field is named: a new one does not compile here until it is
    /// decided.
    pub(crate) fn is_clear(&self) -> bool {
        let OpenTx {
            rows_touched,
            tables_inserted,
            locked_tables,
            writes,
            writers_kept,
            table_writes,
            reads,
            deferred_insert,
            insert_buffer,
            row_versions,
            inconsistent,
            locks:
                TxLocks {
                    lock_tx,
                    lock_unpinned,
                    recref_lock_tx,
                    isolation_lock,
                    isolation_lock_tables,
                    // One entry per locked table of the line above.
                    isolation_holders: _,
                    locking_reads,
                    find_for_updates,
                    db_reads,
                    failed_insert_hook_get,
                    locking_read_tx_unpinned,
                    recordref_locks,
                },
            // `Session::start_test_method` sets them before any test code runs.
            moment: _,
            runner_tx: _,
            calls: _,
            own_calls: _,
            quiet_since: _,
            read_started,
        } = self;
        !read_started
            && rows_touched.is_empty()
            && tables_inserted.is_empty()
            && locked_tables.is_empty()
            && writes.is_empty()
            && !writers_kept
            && table_writes.0.is_empty()
            && reads.is_clear()
            && deferred_insert.is_none()
            && insert_buffer.is_empty()
            && row_versions.pending_inserts.is_empty()
            && row_versions.sent == 0
            && row_versions.handed_out == 0
            && row_versions.accounted == 0
            && row_versions.last == 0
            && row_versions.unpinned.is_none()
            && inconsistent.is_empty()
            && !lock_tx
            && lock_unpinned.is_none()
            && !recref_lock_tx
            && !isolation_lock
            && isolation_lock_tables.is_empty()
            && locking_reads.is_empty()
            && find_for_updates.is_empty()
            && *db_reads == 0
            && failed_insert_hook_get.is_none()
            && !locking_read_tx_unpinned
            && recordref_locks.is_empty()
    }
}

impl TxLocks {
    /// A lock opened the write transaction, or a lock whose effect on it is not pinned ran.
    pub(crate) fn any(&self) -> bool {
        self.lock_tx || self.lock_unpinned.is_some()
    }

    /// Notes a table that a locking ReadIsolation of `rec` locked (`isolation_lock_tables`).
    pub(crate) fn note_isolation_lock(&mut self, table: u32, company: Option<String>, rec: &crate::records::Rec) {
        self.isolation_holders.note(table, &company, rec);
        let key = (table, company);
        if !self.isolation_lock_tables.contains(&key) {
            self.isolation_lock_tables.push(key);
        }
    }
}

#[cfg(test)]
mod open_tx_tests {
    use super::{TxState, UnpinnedLock};

    #[test]
    fn a_new_session_holds_no_open_transaction_and_a_reset_clears_one() {
        let mut tx = TxState::fresh();
        assert!(tx.open.is_clear());
        tx.open.locked_tables.push(super::LockedTable {
            table: 7,
            company: None,
        });
        tx.open.locks.lock_unpinned = Some(UnpinnedLock::LockingRead);
        assert!(!tx.open.is_clear());
        tx.open = Default::default();
        assert!(tx.open.is_clear());
    }

    /// The reads of an open transaction keep a summary of fixed size, not a list (review of PR 10898, round 4, MED 1): however
    /// many reads, the count, the first read, and whether every read was a Get of the first one's row.
    #[test]
    fn open_reads_keep_one_entry_however_many_reads() {
        use super::{ReadSource, ReadSummary};
        use al_builtins::value::Value;
        let (one, two) = ([Value::Integer(1)], [Value::Integer(2)]);
        let mut gets = ReadSummary::default();
        for _ in 0..1000 {
            gets.note(7, &None, Some(&one[..]), 0, ReadSource::Record);
        }
        assert_eq!(gets.count, 1000);
        assert!(gets.all_gets_of_first);
        let first = gets.first.as_ref().map(|r| (r.table, r.key.as_ref().map(Vec::len)));
        assert_eq!(first, Some((7, Some(1))));
        gets.note(7, &None, Some(&two[..]), 0, ReadSource::Record);
        assert!(!gets.all_gets_of_first);
        let mut finds = ReadSummary::default();
        for _ in 0..1000 {
            finds.note(7, &None, None, 1, ReadSource::Record);
        }
        assert_eq!(finds.count, 1000);
        assert!(!finds.all_gets_of_first);
        assert_eq!(finds.first.as_ref().map(|r| r.locks_before), Some(1));
    }

    /// A position in the write log reads the writes after it only within its transaction: once a Commit or rollback ended
    /// it, the log no longer holds the writes before that end.
    #[test]
    fn a_write_log_mark_reads_nothing_after_its_transaction_ended() {
        let mut tx = TxState::fresh();
        let mark = tx.write_log_mark();
        assert_eq!(tx.writes_since(mark).map(<[_]>::len), Some(0));
        tx.ended += 1;
        assert!(tx.writes_since(mark).is_none());
        assert_eq!(tx.writes_since(tx.write_log_mark()).map(<[_]>::len), Some(0));
    }

    /// A load reads the verdict of its table without a scan of the write log (al-runner issue 8721: 20000 Inserts and
    /// the reads after them were quadratic): however many writes are noted, the store holds one entry per table and
    /// company.
    #[test]
    fn the_table_verdicts_stay_one_entry_per_table_and_company() {
        use al_builtins::value::TableWritten;
        let mut w = super::TableWrites::default();
        for i in 0..20_000u32 {
            w.note(5 + i % 2, &None, TableWritten::Written);
        }
        w.note(5, &Some("Other".into()), TableWritten::Written);
        w.note(6, &None, TableWritten::Unmeasured);
        w.note(6, &None, TableWritten::Written);
        assert_eq!(w.0.len(), 3);
        assert_eq!(w.of(5, &None), TableWritten::Written);
        assert_eq!(w.of(6, &None), TableWritten::Unmeasured);
        assert_eq!(w.of(7, &None), TableWritten::No);
    }

    #[test]
    fn an_unpinned_lock_names_its_cause() {
        assert_eq!(UnpinnedLock::LockingRead.text(), crate::records::UNPINNED_LOCKING_READ);
        assert_eq!(UnpinnedLock::Other("a lock").text(), "a lock");
        // Two causes in either order are neither of them.
        use UnpinnedLock::{LockingRead, Other, RecordRefLockTable};
        let both = |first, second| {
            let mut locks = super::TxLocks::default();
            locks.note_unpinned(first);
            locks.note_unpinned(second);
            locks.lock_unpinned
        };
        let refused = Some(Other(RecordRefLockTable.text()));
        assert_eq!(both(LockingRead, RecordRefLockTable), refused);
        assert_eq!(both(RecordRefLockTable, LockingRead), refused);
        assert_eq!(both(RecordRefLockTable, Other("a lock")), refused);
        assert_eq!(both(Other("a lock"), RecordRefLockTable), Some(Other("a lock")));
        assert_eq!(both(RecordRefLockTable, RecordRefLockTable), Some(RecordRefLockTable));
    }
}

/// `ByTableCompany` gives the answers the linear rule it replaced gave (al-runner issue 8721: a load looked its table up
/// in every table the transaction and the session wrote). The reference below is that rule, kept for this test only.
#[cfg(test)]
mod by_table_company_tests {
    use super::{ByTableCompany, TableWrites, WriteCounts};
    use al_builtins::value::TableWritten;

    /// The linear rule as it was: find the (table, company) entry, or push one.
    #[derive(Default)]
    struct Linear {
        verdicts: Vec<(u32, Option<String>, TableWritten)>,
        counts: Vec<(u32, Option<String>, u64)>,
        all: u64,
        unmeasured: u64,
    }

    impl Linear {
        fn note_verdict(&mut self, table: u32, company: &Option<String>, w: TableWritten) {
            match self.verdicts.iter_mut().find(|(t, c, _)| *t == table && c == company) {
                Some((_, _, v)) => *v = (*v).max(w),
                None => self.verdicts.push((table, company.clone(), w)),
            }
        }

        fn of(&self, table: u32, company: &Option<String>) -> TableWritten {
            let e = self.verdicts.iter().find(|(t, c, _)| *t == table && c == company);
            e.map_or(TableWritten::No, |(_, _, v)| *v)
        }

        fn note_count(&mut self, table: u32, company: &Option<String>, unmeasured: bool) {
            self.all += 1;
            self.unmeasured += u64::from(unmeasured);
            match self.counts.iter_mut().find(|(t, c, _)| *t == table && c == company) {
                Some((_, _, n)) => *n += 1,
                None => self.counts.push((table, company.clone(), 1)),
            }
        }

        fn now(&self, table: u32, company: &Option<String>) -> [u64; 3] {
            let of = self.counts.iter().find(|(t, c, _)| *t == table && c == company);
            [self.all, self.unmeasured, of.map_or(0, |(_, _, n)| *n)]
        }
    }

    const TABLES: [u32; 5] = [0, 1, 18, 5_000, u32::MAX];
    const VERDICTS: [TableWritten; 4] = [
        TableWritten::No,
        TableWritten::EmptyBulk,
        TableWritten::Written,
        TableWritten::Unmeasured,
    ];

    fn companies() -> [Option<String>; 3] {
        [None, Some("CRONUS".into()), Some("Other".into())]
    }

    /// Every table and company of the grid, written or not, gives the reference's answer.
    fn same_answers(tw: &TableWrites, wc: &WriteCounts, r: &Linear) {
        for t in TABLES.iter().copied().chain([7, 2_000_000_005]) {
            for c in &companies() {
                assert_eq!(tw.of(t, c), r.of(t, c), "verdict of {t} {c:?}");
                assert_eq!(wc.now(t, c), r.now(t, c), "counts of {t} {c:?}");
            }
        }
        assert_eq!(tw.0.is_empty(), r.verdicts.is_empty());
        assert_eq!(tw.0.len(), r.verdicts.len());
        assert_eq!(wc.tables.len(), r.counts.len());
    }

    #[test]
    fn the_edge_cases_answer_as_the_linear_rule() {
        let (mut tw, mut wc, mut r) = (TableWrites::default(), WriteCounts::default(), Linear::default());
        let [none, cronus, other] = companies();
        // Nothing noted: the defaults `No` and 0.
        same_answers(&tw, &wc, &r);
        assert_eq!(tw.of(18, &none), TableWritten::No);
        assert_eq!(wc.now(18, &none), [0, 0, 0]);
        // A first note of `No` is an entry with the default's value.
        tw.note(18, &none, TableWritten::No);
        r.note_verdict(18, &none, TableWritten::No);
        same_answers(&tw, &wc, &r);
        // Two companies of one table, and the session's own beside them, stay apart.
        for (c, w) in [(&cronus, TableWritten::Written), (&other, TableWritten::EmptyBulk)] {
            tw.note(18, c, w);
            r.note_verdict(18, c, w);
            wc.note(18, c, false);
            r.note_count(18, c, false);
        }
        same_answers(&tw, &wc, &r);
        assert_eq!(tw.of(18, &none), TableWritten::No);
        assert_eq!(tw.of(18, &cronus), TableWritten::Written);
        // The verdict only grows: a lower one after a higher one keeps the higher.
        for w in [TableWritten::Unmeasured, TableWritten::EmptyBulk, TableWritten::No] {
            tw.note(18, &other, w);
            r.note_verdict(18, &other, w);
        }
        same_answers(&tw, &wc, &r);
        assert_eq!(tw.of(18, &other), TableWritten::Unmeasured);
        // Each write counts one; unmeasured ones and the non-Record writes count apart.
        wc.note(18, &none, true);
        r.note_count(18, &none, true);
        wc.note_unmeasured();
        r.all += 1;
        r.unmeasured += 1;
        same_answers(&tw, &wc, &r);
        assert_eq!(wc.now(18, &cronus), [4, 2, 1]);
        // A reset (a new transaction, a new session) is empty again.
        (tw, wc, r) = (TableWrites::default(), WriteCounts::default(), Linear::default());
        same_answers(&tw, &wc, &r);
    }

    #[test]
    fn a_long_generated_sequence_answers_as_the_linear_rule() {
        let (mut tw, mut wc, mut r) = (TableWrites::default(), WriteCounts::default(), Linear::default());
        let cs = companies();
        let mut x: u64 = 0x2545_f491_4f6c_dd1d;
        for step in 0..20_000 {
            x ^= x << 13;
            x ^= x >> 7;
            x ^= x << 17;
            let t = TABLES[(x % 5) as usize];
            let c = &cs[((x >> 8) % 3) as usize];
            match (x >> 16) % 13 {
                0..=4 => {
                    let w = VERDICTS[((x >> 24) % 4) as usize];
                    tw.note(t, c, w);
                    r.note_verdict(t, c, w);
                }
                5..=9 => {
                    let unmeasured = (x >> 24) % 3 == 0;
                    wc.note(t, c, unmeasured);
                    r.note_count(t, c, unmeasured);
                }
                10 => {
                    wc.note_unmeasured();
                    r.all += 1;
                    r.unmeasured += 1;
                }
                11 => {
                    // The open transaction ends: its verdicts go, the session's counts stay.
                    tw = TableWrites::default();
                    r.verdicts.clear();
                }
                _ => {
                    let copy: ByTableCompany<u64> = wc.tables.clone();
                    assert_eq!(copy.get(t, c), wc.tables.get(t, c));
                }
            }
            if step % 97 == 0 {
                same_answers(&tw, &wc, &r);
            }
        }
        same_answers(&tw, &wc, &r);
    }
}
