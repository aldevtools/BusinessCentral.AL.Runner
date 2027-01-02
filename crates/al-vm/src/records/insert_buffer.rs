//! The insert queue of a table: a duplicate-key Insert that is pending raises when the queue is sent (al-runner issue 7407).
//!
//! BC queues the statement-form Inserts AL code makes into a table without a Blob or AutoIncrement field and sends the queue with
//! its 5th row, with a Commit and with the next access to the table. A duplicate key shows when the queue is sent. Measured on BC 27.5, 28.5 and
//! 29.0 and pinned by corpus:"LT DB Duplicate Buffer" (corpus:"LT DB Duplicate Buffer"): a duplicate that is the 5th insert after
//! 4 queued rows raises at that Insert (Dup_5thInsert_OfFirstRow); a duplicate that is the 6th insert after 5 inserts, the 7th
//! after 6, and one right after a Commit is pending until the next access (Dup_6thInsert_*, Dup_7thInsert_*,
//! Dup_5thInsert_OfCommittedRow_CommitAfter4, Dup_6thInsert_OfCommittedRow_CommitAfter3); four inserts, then the same four keys
//! again, raise inside the asserterror at the first of the second four (Report_FourRowsTwice_NoRead), five and five at the
//! last of the second five (Report_FiveRowsTwice_NoRead), and four, a Commit and the same four keys raise nothing before the next
//! read (Report_FourRowsTwice_CommitBetween).
//!
//! Not measured, and so outside the queue or refused:
//! - an Insert the platform makes itself (an XmlPort import, the row of a page, of a FlowField, a record link): it is not
//!   counted, sends nothing and raises nothing here. The row of an XmlPort import goes into the batch of the rows that wait (Q4 and Q5
//!   of corpus PR 2327, open, record/crud/FailedInsertOtherBuffers.al). Its duplicate key stays pending as before the queue (an XmlPort import:
//!   corpus:"LT XpT Import Basic" Import_DuplicateKeyExisting, Import_DuplicateKeyWithinInput);
//! - a valid row that sends the queue while a duplicate is pending (`K1, K2, K1, K3, K4`): in every measured cell the Insert
//!   that sends the queue is itself a duplicate. Whether the valid row stays written is not known: refused;
//! - a unique secondary key that a statement-form Insert into such a table breaks (al-runner issue 8287): refused at the Insert;
//! - GetBySystemId, CountApprox, a Query (Open, Read, SaveAsXml, SaveAsJson, SaveAsCsv, also the static Query.SaveAsXml and
//!   Query.SaveAsCsv) and a FlowField that read a table whose Insert error is deferred (al-runner issue 8288): refused
//!   (`refuse_unmeasured_read_while_deferred`). The TableRelation check of a Validate that reads such a table raises nothing, as
//!   on main (not measured); like the other reads outside the record methods it sends the queue, and a page background task's
//!   worker's check while the queue holds rows is refused (`note_indirect_read_of_queue`);
//! - an `asserterror` body that ends without an error while an Insert error is deferred (al-runner issue 8267); one left by
//!   exit, break or continue is refused where the leave runs (al-runner issue 8289). The slot holds a duplicate key or a Date or DateTime its SQL column cannot hold
//!   (`sql_range.rs` `insert_sql_range`). In every measured cell the deferred error comes out inside the body: a duplicate at a
//!   read of the table (corpus:"LT DB Duplicate Buffer"/DuplicateAfter, corpus:"LT DB Duplicate Buffer"/EnumKey_2ndInsert_Dup_ThenRead) or at the Insert that sends the queue (corpus:"LT DB Duplicate Buffer"/Report_FourRowsTwice_NoRead, corpus:"LT DB Duplicate Buffer"/Report_FiveRowsTwice_NoRead); the
//!   SQL-range kind at a read or a Commit, and every body of corpus:"LT SD Floor 1753" ends in Error(). The leave of a
//!   body that is one statement `Insert(true)` sends nothing: the asserterror raises its own error (assumption
//!   `asserterror-end-queued-insert-error`, al-runner issue 11188); every other body is refused (`pending_at_assert_end`).
//!
//! `send_queue_at_write`: a Modify, Delete or Rename sends the queue again at its write, after the triggers (assumption
//! `insert-queue-sent-at-write`).
//!
//! the insert queue of a table (al-runner issue 7407; record/duplicate-
//! corpus:"LT DB Duplicate Buffer"): which statement-form Inserts are queued, the 5th row,
//! Commit and the next access that send it, and where a pending duplicate-key Insert raises. A page
//! background task's worker does not see the rows the queue holds, and its methods send nothing (al-
//! runner issue 8491, assumption `bg-task-insert-queue`, corpus pull request 1459, merged, not pinned
//! yet: `hide_queued_from_worker` and `show_queued_to_test_session` around every record method of a
//! worker, from `record_op`, `hide_queued_in_view` around a worker's FlowField in `flowfields.rs`,
//! and `hide_queued_from_query` around a worker's Query in `queries.rs` `query_rows`, each on a view
//! of the store without the queued rows, al-data `MemStore::without_rows`; a queued Insert puts its
//! row into the queue at its store write, `queue_stored_row` from `record_op_inner`; a test-session
//! read outside the record methods sends the queue of its table and company, and a worker's
//! TableRelation check of such a table is refused, `note_indirect_read_of_queue`; a worker's Get runs
//! past a deferred Insert error of the measured kinds, `worker_get_past_deferred`, also read by
//! `record_op_inner`). The deferred Insert error and its kind, a duplicate key or a value its SQL
//! column cannot hold (`deferred_insert.rs`, held in `OpenTx::deferred_insert`). Refuses
//! a valid row that sends the queue while a duplicate is pending, the end of an `asserterror` body
//! without an error while an Insert error is deferred: a duplicate key, or a Date or DateTime its SQL
//! column cannot hold from `records/sql_range.rs` (al-runner issue 8267;
//! corpus:"LT SD Floor 1753"), and the reads no case measures while one is deferred:
//! GetBySystemId, CountApprox, a Query, a FlowField (al-runner issue 8288). One list of the methods
//! that send the queue (`sends_queue`, also read by `record_op_inner`). Entry points:
//! `record_op_of_al`, `defer_insert`, `insert_is_queued`, `note_insert_buffer`,
//! `pending_at_assert_end` (from `exec/run.rs` `op_assert`), `lone_insert` (from `exec/mod.rs` `LoneBody::of`),
//! `refuse_unmeasured_read_while_deferred` (from `recmeta.rs` `get_by_system_id`, `permissions.rs`
//! `count_approx`, `flowfields.rs` `calc_value_inner`, `queries.rs`
//! `refuse_query_read_while_deferred`, for the instance and the static Query.SaveAs forms). A leave
//! of an `asserterror` body by exit, break or continue is refused where it runs: al-sema
//! `lower/stmt.rs` `refuse_assert_error_leaves` turns it into `Expr::Refused`, and `op_assert`
//! refuses an `exit` with a value (al-runner issue 8289, `al_ir::ASSERT_ERROR_LEAVE`).
//!
//! The queue is also the one owner of which rows BC sent in one batch with a later row (`FollowedBatch`, al-runner issue 10598): a
//! Modify after a failed Insert of such a row has a rule of its own (`followed_target.rs`).

use super::deferred_insert::DeferredInsert;
use super::*;
use crate::pages::key_spelling::KeySpelling;
use crate::state::{ImmediateErrors, WriteOfAl};
use al_builtins::assumptions::{Assumption, assume};

/// Rows the queue holds when it is sent.
const SEND_AT: usize = 5;

/// The rows one table (object index, company) has queued since its queue was last sent.
#[derive(Clone, Debug)]
pub(crate) struct InsertQueue {
    table: u32,
    company: Option<String>,
    /// The primary keys of the Inserts queued since the queue was last sent, one per queued Insert (a duplicate's, and one of a
    /// value its SQL column cannot hold, too): the 5th sends the queue.
    keys: Vec<Vec<Value>>,
    /// The keys of the queued rows that reached the store: a page background task's worker does not see them
    /// (`hide_queued_from_worker`). A duplicate never reached the store, so the row the worker finds under its key is the one
    /// sent before (pages/background-tasks/BgTaskInsertQueue.al:830, :855); a row whose value its SQL column cannot hold never
    /// did either (:879).
    hidden: Vec<Vec<Value>>,
    /// An access that is no record method of the table in this company sent the queue last, so its count of five started again
    /// there: a read outside the record methods (`note_indirect_read_of_queue`). What a worker sees after it is measured (:708); a
    /// duplicate that the count then raises or leaves pending is not, and runs through this assumption (`note_insert_buffer`).
    restarted_by: Option<Assumption>,
    /// An access that only the cells of `followed_target.rs` show to send the queue ended the batch of the rows before it
    /// (`send_queue_assumed`) since the queue was last sent. Both counts of five, `keys` and `batched`, and what a worker sees stay as
    /// they were: on BC that access sends the rows, so where a count stands after it is not measured. Each row that joins the queue
    /// until it is sent leaves its batch in doubt (`al_row`), and a duplicate that the count raises or leaves pending runs through
    /// `failed-insert-target-batched`.
    batch_ended_unsent: bool,
    /// Whether it is not certain that the rows that wait are one batch on BC ([`FollowedBatch::doubt`]): an access that no cell
    /// measures may have sent some of them. Set by [`InsertQueue::doubt`] alone; the batch that ends takes it.
    doubt: bool,
    /// The lowest and the highest row version of the rows that wait as one batch.
    versions: Option<(i64, i64)>,
    /// The Inserts of that batch, those of `keys` and the rows of an XmlPort import: the 5th ends it (N1 to N5 of corpus PR 2331, open,
    /// record/crud/FailedInsertBatchShapes.al). The imported rows are not in `keys`: whether one brings a pending duplicate out is
    /// not measured.
    batched: usize,
    /// Set while BC's count is not certain: a read it may not send at sent the queue here (`Session::send_queue_unsure`). Every
    /// row that joins is unsure until a send that BC is measured to make (`Session::settle_queue`), or a page's row. The value
    /// is the row version of the row that joined last (0: none), which such a send gives to its variable.
    unsure: Option<i64>,
}

impl InsertQueue {
    fn new(table: u32, company: Option<String>) -> InsertQueue {
        InsertQueue {
            table,
            company,
            keys: Vec::new(),
            hidden: Vec::new(),
            restarted_by: None,
            batch_ended_unsent: false,
            doubt: false,
            versions: None,
            batched: 0,
            unsure: None,
        }
    }

    /// The queue is sent: its rows reach the database as one batch, other sessions see them, and the count of five starts
    /// again. They go to `followed`.
    fn send(&mut self, followed: &mut FollowedRows) {
        self.end_batch(followed);
        self.restart();
        self.batch_ended_unsent = false;
    }

    /// The count of five starts again. The rows that wait as a batch stay: with imported rows among them it ends elsewhere.
    fn restart(&mut self) {
        self.keys.clear();
        self.hidden.clear();
        self.restarted_by = None;
    }

    /// The waiting rows are a batch: they go to `followed`, and the next row starts another.
    fn end_batch(&mut self, followed: &mut FollowedRows) {
        self.batched = 0;
        self.close_batch(followed);
    }

    /// The waiting rows go to `followed` as one batch; the count of the batch stays.
    fn close_batch(&mut self, followed: &mut FollowedRows) {
        let doubt = std::mem::take(&mut self.doubt);
        if let Some((first, last)) = self.versions.take().filter(|(first, last)| first < last) {
            (followed.tables.entry(self.table, &self.company)).add(FollowedBatch { first, last, doubt });
        }
    }

    /// The rows that wait may not be one batch on BC: a target among them keeps the older rule (`followed_target.rs`
    /// `followed_without_cell`). The one place that sets [`InsertQueue::doubt`].
    fn doubt(&mut self) {
        if self.versions.is_some() {
            self.doubt = true;
        }
    }

    /// The 5th Insert of a batch ends it.
    fn end_full_batch(&mut self, followed: &mut FollowedRows) {
        if self.batched >= SEND_AT {
            self.end_batch(followed);
        }
    }

    /// A queued Insert of the row with the primary key `key` is counted.
    fn queue_key(&mut self, key: Vec<Value>) {
        self.keys.push(key);
        self.batched += 1;
    }

    /// Whether a row waits, queued by AL code or imported.
    fn waits(&self) -> bool {
        !self.keys.is_empty() || self.versions.is_some()
    }

    /// AL code or an import inserted the row with the row version `version`, the newest but in a nested Insert of the same table.
    fn al_row(&mut self, version: i64, spelling: &mut KeySpelling) {
        if let Some(last) = &mut self.unsure {
            *last = version.max(*last);
            spelling.note_unsure(version);
        }
        self.versions = Some(
            self.versions
                .map_or((version, version), |(a, b)| (a.min(version), b.max(version))),
        );
        // No cell has where BC's batches end after an access that only `followed_target.rs` shows to send the queue (al-runner issue
        // 10598).
        if self.batch_ended_unsent {
            self.doubt();
        }
    }

    /// The platform inserted the row with the row version `version`. The row of an XmlPort import is one of the batch, also its first
    /// (Q4 to Q6 of corpus PR 2327). The row of a page ends the batch and is none of it (Q7, and P1 of corpus PR 2331).
    fn platform_row(&mut self, version: i64, import: bool, followed: &mut FollowedRows, spelling: &mut KeySpelling) {
        if import {
            self.al_row(version, spelling);
            self.batched += 1;
            self.end_full_batch(followed);
        } else {
            self.unsure = None;
            self.end_batch(followed);
        }
    }

    /// Whether a waiting row can have the row version `version`.
    fn holds(&self, table: u32, company: &Option<String>, version: i64) -> bool {
        (self.table, &self.company) == (table, company)
            && (self.versions).is_some_and(|(first, last)| first <= version && version <= last)
    }
}

/// Rows of a table that BC sent in one batch with a row inserted after them, and that nothing wrote since. The entry names them by
/// their row versions: a write gives a row a new one, which is above every version handed out before, and a rollback that
/// brings the version back brings the fact back. Between the first and the last version of a batch only its own rows have one:
/// a read or write of the table sends what waits. The platform's own Inserts do not (`InsertQueue::platform_row`).
#[derive(Clone, Copy, Debug)]
pub(crate) struct FollowedBatch {
    /// The row version of the first row.
    pub(crate) first: i64,
    /// The row version of the batch's last row, which is not followed.
    pub(crate) last: i64,
    /// Whether it is not certain that BC sent the batch so, or that nothing changed its rows since.
    pub(crate) doubt: bool,
}

/// The [`FollowedBatch`]es of the session, per table and company. Kept until the session's data is replaced.
#[derive(Clone, Debug, Default)]
pub(crate) struct FollowedRows {
    tables: crate::state::ByTableCompany<FollowedTable>,
    /// The followed rows the session started with.
    restored: std::sync::Arc<RestoredBatches>,
}

/// The followed rows a baseline holds (`Baseline::followed`): per table and company, sorted, the first and the last row version of
/// each batch, ascending.
pub(crate) type RestoredBatches = Vec<((u32, Option<String>), Vec<(i64, i64)>)>;

#[derive(Clone, Debug, Default)]
struct FollowedTable {
    /// Ascending; two share at most a row, the last of the one and the first of the other.
    batches: Vec<FollowedBatch>,
    /// The followed rows that a write gave a new row version and left followed (`Session::note_followed_row_kept`): ascending
    /// ranges of versions with both ends, and the doubt of each. A range is no batch: the version after it is of another row. A
    /// ModifyAll adds one range. A Commit and the end of a test keep them, as they keep the batches; a rollback drops those above
    /// the last Commit.
    rewritten: Vec<(i64, i64, bool)>,
}

impl FollowedTable {
    /// Adds `batch`, whose rows are newer than those of every batch before it.
    fn add(&mut self, mut batch: FollowedBatch) {
        batch.first = batch.first.max(self.batches.last().map_or(i64::MIN, |b| b.last));
        if batch.first < batch.last {
            self.batches.push(batch);
        }
    }

    /// Notes that a followed row has the row version `version`, the newest one, after a write of [`FollowedTable::rewritten`].
    fn rewrite(&mut self, version: i64, doubt: bool) {
        match self.rewritten.last_mut() {
            Some((_, to, why)) if (*to + 1, *why) == (version, doubt) => *to = version,
            _ => self.rewritten.push((version, version, doubt)),
        }
    }

    /// The position of the batch that has a row of the row version `version`.
    fn position(&self, version: i64) -> Option<usize> {
        let i = self.batches.partition_point(|b| b.first <= version).checked_sub(1)?;
        (version <= self.batches[i].last).then_some(i)
    }

    /// Whether `version` is one of [`FollowedTable::rewritten`].
    fn kept(&self, version: i64) -> bool {
        self.rewritten_at(version).is_some()
    }

    /// The range of [`FollowedTable::rewritten`] that has `version`.
    fn rewritten_at(&self, version: i64) -> Option<&(i64, i64, bool)> {
        let at = self.rewritten.partition_point(|(_, to, _)| *to < version);
        self.rewritten.get(at).filter(|(from, _, _)| *from <= version)
    }

    /// The batch of the row whose row version is `version`. A rewritten row is followed, with a version of no batch.
    fn batch(&self, version: i64) -> Option<FollowedBatch> {
        match self.rewritten_at(version) {
            Some((_, _, doubt)) => Some(FollowedBatch {
                first: version,
                last: version + 1,
                doubt: *doubt,
            }),
            None => self.position(version).map(|i| self.batches[i]),
        }
    }

    /// The batches and the rewritten rows as a baseline keeps them: the rows of a range are followed, but for the last one.
    fn ranges(&self) -> Vec<(i64, i64)> {
        let rewritten = self.rewritten.iter().map(|(from, to, _)| (*from, to + 1));
        let mut all: Vec<_> = (self.batches.iter().map(|b| (b.first, b.last)))
            .chain(rewritten)
            .collect();
        all.sort_unstable();
        all.dedup_by(|next, kept| {
            let inside = next.0 < kept.1;
            if inside {
                kept.1 = kept.1.max(next.1);
            }
            inside
        });
        all
    }
}

impl FollowedRows {
    /// Table 7 with a batch from 5 to 9 and a rewritten row 12 in doubt, for the test of the login image.
    #[cfg(test)]
    pub(crate) fn with_a_rewritten_row() -> Self {
        let mut rows = Self::default();
        let t = rows.tables.entry(7, &None);
        t.add(FollowedBatch {
            first: 5,
            last: 9,
            doubt: false,
        });
        t.rewrite(12, true);
        rows
    }

    /// The batch of the followed row of `table` in `company` whose row version is `version`.
    pub(crate) fn of(&self, table: u32, company: &Option<String>, version: i64) -> Option<FollowedBatch> {
        self.batch(table, company, version).filter(|b| version < b.last)
    }

    /// Whether the row of `table` in `company` with the row version `version` got it from a write that left it followed
    /// ([`Session::note_followed_row_kept`]).
    pub(crate) fn kept(&self, table: u32, company: &Option<String>, version: i64) -> bool {
        (self.tables.get(table, company)).is_some_and(|t| t.kept(version))
    }

    /// The batch of the row of `table` in `company` whose row version is `version`, also when it is the last one.
    pub(crate) fn batch(&self, table: u32, company: &Option<String>, version: i64) -> Option<FollowedBatch> {
        (self.tables.get(table, company))
            .and_then(|t| t.batch(version))
            .or_else(|| self.restored_batch(table, company, version))
    }

    fn restored_batch(&self, table: u32, company: &Option<String>, version: i64) -> Option<FollowedBatch> {
        let i = (self.restored).binary_search_by(|((t, c), _)| (t, c).cmp(&(&table, company)));
        let batches = &self.restored[i.ok()?].1;
        let (first, last) = batches[batches.partition_point(|b| b.0 <= version).checked_sub(1)?];
        (version <= last).then_some(FollowedBatch {
            first,
            last,
            doubt: true,
        })
    }

    /// The followed rows as a baseline keeps them, the rewritten ones among them: each refuses there, as a row from before the
    /// session. A login image keeps this value as it is.
    pub(crate) fn for_baseline(&self) -> std::sync::Arc<RestoredBatches> {
        if self.tables.iter().all(|(_, _, t)| t.batches.is_empty()) {
            return std::sync::Arc::clone(&self.restored);
        }
        let mut all: std::collections::BTreeMap<_, Vec<_>> = self.restored.iter().cloned().collect();
        for (table, company, t) in self.tables.iter() {
            // A session hands out row versions above those it started with.
            (all.entry((table, company.clone())).or_default()).extend(t.ranges());
        }
        std::sync::Arc::new(all.into_iter().collect())
    }

    /// The followed rows of a session that starts from a baseline.
    pub(crate) fn restored(restored: &std::sync::Arc<RestoredBatches>) -> Self {
        Self {
            restored: std::sync::Arc::clone(restored),
            ..Self::default()
        }
    }

    /// A rollback to the last Commit, whose highest row version is `committed`: no row above it comes back. Those below it are what they
    /// were (RB1 to RB4 of corpus PR 2325), also in a later test (ET1).
    pub(crate) fn rolled_back(&mut self, committed: i64) {
        for (_, _, t) in self.tables.iter_mut() {
            t.batches.truncate(t.batches.partition_point(|b| b.first <= committed));
            t.rewritten
                .truncate(t.rewritten.partition_point(|(from, _, _)| *from <= committed));
        }
    }
}

/// An `asserterror` body that is one `Insert(true)` on a Record variable in its statement form and nothing else, as the cells
/// `A_S_*` of corpus PR 2478 write it (`asserterror U.Insert(true);`, assumption `asserterror-end-queued-insert-error`).
pub(crate) fn lone_insert(body: &[crate::ir::Stmt]) -> bool {
    use crate::ir::{Arg, Const, Expr, Stmt};
    matches!(
        crate::fieldref_value_into::sole_statement(body),
        Some(Stmt::Expr(Expr::Builtin { id, args, ret_used: false, .. }))
            if *id == al_builtins::builtin_id::ids::RECORD_INSERT_2
                && matches!(args.as_slice(), [Arg::Value(Expr::Const(Const::Boolean(true)))])
    )
}

/// What an Insert is to the insert queue (`Session::note_insert_buffer`).
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum InsertKind {
    /// A statement-form Insert of AL code into a table BC queues.
    Queued,
    /// The Insert of an XmlPort import: not counted, but a row of the batch.
    Import,
    /// Another Insert the platform makes itself: outside the queue.
    Platform,
    /// Every other record method, and an Insert of AL code that is not queued (its result is used, a temporary or CRM
    /// record, a table with a Blob or AutoIncrement field, the page client).
    Other,
}

/// The record methods of a page background task's worker that run on a view without the rows the test session's insert queue
/// holds (pages/background-tasks/BgTaskInsertQueue.al:234-481, :587-657): the reads that send the queue in the test session, and
/// GetBySystemId (:624). A write raises the read-only error of the worker's session first (`bg_refuse_write`).
fn worker_hides(method: RecordOp) -> bool {
    (sends_queue(method) && !method.writes()) || method == RecordOp::GetBySystemId
}

/// The methods that read or write the table and so send its queue (the ones that also raise a deferred duplicate, `record_op_inner`).
pub(super) fn sends_queue(method: RecordOp) -> bool {
    matches!(
        method,
        RecordOp::Modify
            | RecordOp::Delete
            | RecordOp::DeleteAll
            | RecordOp::ModifyAll
            | RecordOp::Rename
            | RecordOp::Truncate
            | RecordOp::Get
            | RecordOp::LoadFields
            | RecordOp::Find
            | RecordOp::FindFirst
            | RecordOp::FindLast
            | RecordOp::FindSet
            | RecordOp::Next
            | RecordOp::Count
            | RecordOp::IsEmpty
            | RecordOp::CalcFields
            | RecordOp::CalcSums
    )
}

impl Session {
    /// Whether an Insert error still deferred is of a duplicate key, for the test runner at the end of a test.
    pub fn deferred_insert_is_duplicate_key(&self) -> bool {
        self.tx.open.deferred_insert.has(DeferredKind::DuplicateKey)
    }

    /// Whether an Insert error still deferred is the range error of a Decimal, for the test runner at the end of a test.
    pub fn deferred_insert_is_decimal_range(&self) -> bool {
        self.tx.open.deferred_insert.has(DeferredKind::DecimalRange)
    }

    /// [`Session::record_op`] for a method AL code calls on a Record or a RecordRef: its Insert may go into the insert queue
    /// (`TxState::insert_from_al`).
    pub(crate) fn record_op_of_al(&mut self, method: RecordOp, rec: &Rec, args: &mut [Value]) -> Result<Value, Signal> {
        self.cap_al_write(method, rec);
        self.tx.insert_from_al = method == RecordOp::Insert;
        self.tx.rename_from_al = method == RecordOp::Rename;
        self.tx.get_from_al = method == RecordOp::Get && !self.through_recordref;
        self.tx.write_of_al = match method {
            RecordOp::Modify if self.through_recordref => Some(WriteOfAl::RecordRefModify),
            RecordOp::Insert | RecordOp::Delete if self.through_recordref => Some(WriteOfAl::RecordRefWrite),
            _ if self.through_recordref => None,
            RecordOp::Insert => Some(WriteOfAl::Insert),
            RecordOp::Modify => Some(WriteOfAl::Modify),
            RecordOp::ModifyAll => Some(WriteOfAl::ModifyAll),
            RecordOp::Delete => Some(WriteOfAl::Delete),
            RecordOp::DeleteAll => Some(WriteOfAl::DeleteAll),
            _ => None,
        };
        let al_read = self.mark_al_record_read(method, false);
        let r = self.record_op(method, rec, args);
        super::row_source::after_method(self, &mut rec.borrow_mut(), method, args, &r);
        self.note_codeunit_read(method, rec, &r);
        self.unmark_al_record_read(al_read);
        self.cap_al_end(method, rec, args, &r);
        self.tx.write_of_al = None;
        self.tx.get_from_al = false;
        self.send_other_companies_of_table(method, rec);
        r
    }

    /// Whether the write starting now is the statement `w` of AL code on a Record variable (`TxState::write_of_al`); takes the
    /// mark only when it is.
    pub(crate) fn take_write_of_al(&mut self, w: WriteOfAl) -> bool {
        let is = self.tx.write_of_al == Some(w);
        if is {
            self.tx.write_of_al = None;
        }
        is
    }

    /// Leaves the error `e` of an Insert of `rec` into table `object` pending, of kind `kind`, unless one of that table is pending
    /// already, and notes which record's Insert it was (`TxState::deferred_by`).
    pub(super) fn defer_insert(&mut self, rec: &Rec, object: u32, e: AlError, kind: DeferredKind) {
        if self.tx.open.deferred_insert.of(object).is_none() {
            let beside_another = !self.tx.open.deferred_insert.is_empty();
            self.tx.open.deferred_insert.push(DeferredInsert {
                table: object as usize,
                error: e,
                kind,
                left_by_page: None,
                frames: self.call_stack.len(),
                beside_another,
                rows_after: Vec::new(),
            });
            self.note_insert_deferred(rec);
        }
        self.tx.deferred_by = Some(Rc::as_ptr(rec) as usize);
        self.cap_write_deferred();
    }

    /// A guarded Insert of `row` answered `r`. Of the key whose statement-form Insert is pending, it drops that pending error: a
    /// Commit or a read after it raises nothing, and GetLastErrorText gives its text (corpus:"LT Y38 DK Tests"
    /// DK_AfterEvent_Statement_ThenGuardedInsert, DK_AfterEvent_Statement_GuardedInsert_ThenCount). Another key's guarded Insert
    /// is not pinned.
    pub(super) fn guarded_insert_drops_pending(
        &mut self,
        t: &TableDef,
        row: &[Value],
        r: &Result<Value, Signal>,
    ) -> Result<(), Signal> {
        let answered_false = self.ret_used && matches!(r, Ok(Value::Boolean(false)));
        if !answered_false || self.tx.open.deferred_insert.of(t.object).is_none() {
            return Ok(());
        }
        let same_key = format!(
            "The record in table {} already exists. Identification fields and values: {}",
            self.caption(t),
            self.identification(t, row)?
        );
        // GetLastErrorText then gives the duplicate's text (`guarded`).
        if let Some(deferred) =
            (self.tx.open.deferred_insert).take_if(|d| d.table == t.object as usize && d.error.message == same_key)
        {
            self.replace_last_error(deferred.error);
        }
        Ok(())
    }

    /// The end of an `asserterror` body without an error (`op_assert`) while an Insert error is deferred (a duplicate key, or a
    /// value its SQL column cannot hold). The body's leave sends nothing: after `asserterror U.Insert(true);` whose row has a
    /// taken primary key, BC raises `An error was expected inside an ASSERTERROR statement.` (assumption
    /// `asserterror-end-queued-insert-error`, corpus PR 2478, cells `A_S_Key`, `A_S_KeyId_Set`, `A_S_KeyId_GetMod`), so
    /// `op_assert` goes on to that error, and the queued error stays where it is. Served when the body is that one statement
    /// (`lone_insert`), nothing was deferred when the body started (`pending_before`), and the error is the duplicate key that
    /// statement left, in the frame of the asserterror. Every other body is refused: in the pinned cells the error comes out
    /// inside the body (corpus:"LT DB Duplicate Buffer"/DuplicateAfter, corpus:"LT DB Duplicate Buffer"/Report_FourRowsTwice_NoRead, corpus:"LT DB Duplicate Buffer"/Report_FiveRowsTwice_NoRead, corpus:"LT DB Duplicate Buffer"/EnumKey_2ndInsert_Dup_ThenRead; corpus:"LT SD Floor 1753", whose bodies end in Error()).
    pub(crate) fn pending_at_assert_end(&self, lone_insert: bool, pending_before: bool) -> Result<(), Signal> {
        // The end of a body sends no range error of a Decimal (assumption `stored-decimal-range`, cells `end asserterror*`).
        let Some(d) = (self.tx.open.deferred_insert.iter()).find(|d| d.kind != DeferredKind::DecimalRange) else {
            return Ok(());
        };
        let measured = (true, false, DeferredKind::DuplicateKey, self.call_stack.len());
        if (lone_insert, pending_before, d.kind, d.frames) == measured {
            assume(Assumption::AssertErrorEndQueuedInsertError);
            return Ok(());
        }
        unsupported(format!(
            "an asserterror whose body ends without an error while the error of an Insert into {} is deferred (a duplicate key, or a value its SQL column cannot hold): whether the asserterror catches it is not pinned (docs/probes-needed.md)",
            self.engine.program.objects[d.table].name
        ))
    }

    /// A read of `table` (object index) in `company` that no corpus case measures while an Insert error into it is deferred
    /// (al-runner issue 8288): `read` names it. The measured reads send the queue and raise it (`sends_queue`). Refused. It is
    /// also a read outside the record methods that a page background task's worker makes on a view without the queued rows
    /// (`note_indirect_read_of_queue`).
    pub(crate) fn refuse_unmeasured_read_while_deferred(
        &mut self,
        table: usize,
        company: Option<&str>,
        read: &str,
    ) -> Result<(), Signal> {
        self.note_indirect_read_of_queue(table, company, true, read)?;
        self.refuse_read_while_deferred(table, read)
    }

    /// A read of `table` (object index) in `company` outside the record methods: a FlowField, a Query, CountApprox or
    /// GetBySystemId (`view`), or the TableRelation check of a Validate. The test session's read sends the queue of the table in
    /// that company, as its record methods do (pages/background-tasks/BgTaskInsertQueue.al:481, :708, :730, :747, :765, :783), and
    /// marks it (`InsertQueue::restarted_by`). The rows of the table that wait for other companies stay (al-testrun
    /// companies_opt_in.rs `a_read_of_the_session_company_leaves_the_queue_of_the_other_company`). A
    /// page background task's worker makes the reads of `view` on a view without the queued rows (`hide_queued_in_view`,
    /// `hide_queued_from_worker`: :465, :606, :624, :640, :657); its TableRelation check while the queue holds rows is not
    /// measured, and refused.
    pub(crate) fn note_indirect_read_of_queue(
        &mut self,
        table: usize,
        company: Option<&str>,
        view: bool,
        read: &str,
    ) -> Result<(), Signal> {
        let worker = self.pages.bg_worker.is_some();
        for i in 0..self.tx.open.insert_buffer.len() {
            let q = &self.tx.open.insert_buffer[i];
            if q.table as usize != table || q.company.as_deref() != company {
                continue;
            }
            if q.waits() {
                if !worker {
                    // BC may send nothing at a TableRelation check (`!view`).
                    if view {
                        self.tx.open.insert_buffer[i].send(&mut self.tx.followed);
                    } else {
                        self.send_queue_unsure(i);
                    }
                    let q = &mut self.tx.open.insert_buffer[i];
                    q.restarted_by = Some(Assumption::BgTaskInsertQueue);
                } else if !view && !q.keys.is_empty() {
                    let name = &self.engine.program.objects[table].name;
                    return unsupported(format!(
                        "{read} of {name} by a page background task's worker while the test session's insert queue holds rows of it (not measured)"
                    ));
                }
            }
            // A FlowField, query, CountApprox or GetBySystemId read is a send BC makes, also of a queue an earlier step sent.
            if view && !worker {
                self.settle_queue(i);
            }
        }
        // Whether such a read sends the rows of the table that wait for other companies, as a record method does (O1 and O2 of corpus
        // PR 2325), no cell has.
        if !worker {
            let company = company.map(str::to_string);
            self.doubt_other_companies(&company, |t| t as usize == table);
        }
        Ok(())
    }

    /// The rows that wait for other companies than `company`, of the tables `which` takes, may have been sent by an access that no cell
    /// measures ([`InsertQueue::doubt`]).
    fn doubt_other_companies(&mut self, company: &Option<String>, which: impl Fn(u32) -> bool) {
        for q in (self.tx.open.insert_buffer.iter_mut()).filter(|q| q.company != *company && which(q.table)) {
            q.doubt();
        }
    }

    /// A read of `table` while the error of an Insert into it is deferred: the range error of a Decimal comes out (assumption
    /// `stored-decimal-range`, cells `next getbysystemid`, `next countapprox`, `next query`, `next flowfield`); another error is
    /// refused, and so is the read of a page background task's worker.
    pub(crate) fn refuse_read_while_deferred(&mut self, table: usize, read: &str) -> Result<(), Signal> {
        let range = |d: &DeferredInsert| d.table == table && d.kind == DeferredKind::DecimalRange;
        if self.pages.bg_worker.is_none()
            && let Some(d) = self.tx.open.deferred_insert.take_if(range)
        {
            return Err(self.raised_deferred(d));
        }
        match self.tx.open.deferred_insert.of(table as u32) {
            Some(_) => unsupported(format!(
                "{read} of {} while the error of an Insert into it is deferred (a duplicate key, or a value its SQL column cannot hold): whether the read raises it is not pinned (docs/probes-needed.md)",
                self.engine.program.objects[table].name
            )),
            None => Ok(()),
        }
    }

    /// The keys of the rows the test session's insert queue of `table` (object index) and `company` holds that reached the store
    /// (`InsertQueue::hidden`): not in the database yet, so they hold no lock (`bg_readisolation_lock.rs`).
    pub(crate) fn queued_in_store(&self, table: u32, company: &Option<String>) -> &[Vec<Value>] {
        self.tx
            .open
            .insert_buffer
            .iter()
            .find(|q| q.table == table && q.company == *company)
            .map_or(&[], |q| q.hidden.as_slice())
    }

    /// Whether a row of `table` and `company` with the row version `version` still waits in the insert queue.
    pub(super) fn queue_holds_version(&self, table: u32, company: &Option<String>, version: i64) -> bool {
        (self.tx.open.insert_buffer.iter()).any(|q| q.holds(table, company, version))
    }

    /// Whether the test session's insert queue of `table` (object index) holds rows: Inserts it counts since it was last sent.
    pub(crate) fn queue_holds_rows(&self, table: u32) -> bool {
        self.tx
            .open
            .insert_buffer
            .iter()
            .any(|q| q.table == table && !q.keys.is_empty())
    }

    /// Whether the error of a duplicate Insert that runs now is raised at once (`TxState::immediate_errors`).
    pub(super) fn insert_error_at_once(&self) -> bool {
        match self.tx.immediate_errors {
            ImmediateErrors::No => false,
            ImmediateErrors::All => true,
            ImmediateErrors::OwnInsert(depth) => self.call_stack.len() == depth,
        }
    }

    /// Whether an unguarded Insert of AL code into `rec`'s table is queued by the platform: a database table without a Blob or
    /// AutoIncrement field (`TableFacts::insert_unqueued`), outside the page client (which raises a duplicate at once).
    pub(super) fn insert_is_queued(&mut self, rec: &Rec) -> bool {
        let r = rec.borrow();
        !r.temporary
            && !r.crm
            && !self.insert_error_at_once()
            && !self.engine.table_facts[r.table as usize].insert_unqueued
    }

    /// The store write of a queued Insert of `rec` (`record_op_inner`): its row goes into the queue now, before the table's
    /// OnAfterInsert trigger and OnAfterInsertEvent subscribers run, so a read of the table inside them sends it, as BC does
    /// (pages/background-tasks/BgTaskInsertQueue.al:691); a subscriber that reads nothing of the table leaves it held back
    /// (:675). `note_insert_buffer` then counts it no more. A RecordRef's Insert and one with a given SystemId go into the same batch
    /// (I1 to I4 of corpus PR 2325, open, record/crud/FailedInsertEdgeShapes.al).
    pub(crate) fn queue_stored_row(&mut self, rec: &Rec, t: &TableDef) {
        let own = Rc::as_ptr(rec) as usize;
        if self.tx.queue_pending != Some(own) {
            return;
        }
        self.tx.queue_pending = None;
        let (table, company, key) = {
            let r = rec.borrow();
            (r.table, r.company.clone(), t.primary_key(&r.fields))
        };
        let version = crate::version_entry::row_version(t, &rec.borrow().fields);
        let i = self.insert_queue_of(table, company);
        let q = &mut self.tx.open.insert_buffer[i];
        // A full batch that has not ended yet: this row comes from the after-insert triggers or subscribers of its 5th row, which end it
        // only when they ran (`note_insert_buffer`). Whether BC ends it before this row or after it no cell has.
        if q.batched >= SEND_AT {
            q.doubt();
        }
        q.queue_key(key.clone());
        self.tx.open.deferred_insert.row_queued(table, &q.company, &key);
        q.hidden.push(key);
        q.al_row(version, &mut self.pages.spelling);
        self.tx.queue_counted.push(own);
    }

    /// Sends the insert queue at `i` at a read that BC may serve without sending it: a `Get`, `LoadFields`, `CalcFields` or
    /// TableRelation check. With rows counted in an unfinished batch (a full one BC has sent), BC's count is then unknown: the
    /// last row and every row that joins ([`InsertQueue::unsure`]) keep main's answer at a Modify through another spelling. Which
    /// of these reads do send is al-runner issue 12707.
    fn send_queue_unsure(&mut self, i: usize) {
        let q = &mut self.tx.open.insert_buffer[i];
        if (1..SEND_AT).contains(&q.batched) {
            let last = q.versions.map(|v| v.1).or(q.unsure).unwrap_or(0);
            q.unsure = Some(last);
            self.pages.spelling.note_unsure(last);
        }
        q.send(&mut self.tx.followed);
    }

    /// Sends the insert queue at `i` at a step BC sends at.
    fn send_queue(&mut self, i: usize) {
        self.tx.open.insert_buffer[i].send(&mut self.tx.followed);
        self.settle_queue(i);
    }

    /// BC makes a send of the queue at `i`: the count is certain again, and the variable of the row that joined last has its row
    /// version (corpus PR 3114, "Write Collation Sends": CountSendsAndOnlyTheLastRowKeeps). The rows before it stay unsure.
    fn settle_queue(&mut self, i: usize) {
        if let Some(version) = self.tx.open.insert_buffer[i].unsure.take() {
            self.pages.spelling.settle(version);
        }
    }

    /// A Commit sends every queue (session-system/row-version-writes/RowVersionCommitSend.al:29 of the corpus).
    pub(crate) fn send_queues_at_commit(&mut self) {
        for i in 0..self.tx.open.insert_buffer.len() {
            self.send_queue(i);
        }
    }

    /// Code read the SystemRowVersion `version` of a buffer of `table`: while that row waits, the read sends the queue
    /// (RowVersionBulkFlush.al:24-27 of corpus PR 1831, merged, not pinned).
    pub(crate) fn note_version_read_of_queue(&mut self, table: u32, company: &Option<String>, version: i64) {
        if let Some(i) = (self.tx.open.insert_buffer.iter()).position(|q| q.holds(table, company, version)) {
            self.send_queue_assumed(i);
        }
    }

    /// `FieldRef.Value` read field `pos` of `rec`: a read of SystemRowVersion sends the queue as one by the variable does (Q2 of corpus PR
    /// 2327, open, record/crud/FailedInsertOtherBuffers.al).
    pub(crate) fn note_fieldref_read_of_queue(&mut self, rec: &Rec, t: &TableDef, pos: usize) {
        if self.tx.open.insert_buffer.is_empty() || t.fields[pos].id != 2_000_000_005 || rec.borrow().temporary {
            return;
        }
        let (company, version) = {
            let r = rec.borrow();
            (r.company.clone(), crate::version_entry::row_version(t, &r.fields))
        };
        self.note_version_read_of_queue(t.object, &company, version);
    }

    /// Ends the batch of the rows that wait in the queue at `i` for an access that only the cells of `followed_target.rs` show to send it.
    /// While a duplicate of its table is pending it stays: no cell has the two together. Both counts of five and the rows a page
    /// background task's worker does not see stay as on a run without this send, and the rows after it are in doubt, as no cell measures
    /// them after it (`InsertQueue::batch_ended_unsent`).
    fn send_queue_assumed(&mut self, i: usize) {
        let q = &self.tx.open.insert_buffer[i];
        let pending = self.tx.open.deferred_insert.of(q.table).is_some();
        if !q.waits() || pending {
            return;
        }
        let q = &mut self.tx.open.insert_buffer[i];
        q.close_batch(&mut self.tx.followed);
        q.batch_ended_unsent = true;
    }

    /// A read or write method that AL code called on `rec` sends the rows of its table that wait for other companies (O1 and O2 of
    /// corpus PR 2325, open, record/crud/FailedInsertEdgeShapes.al). The Count that answers a CountApprox and the reads of the platform
    /// do not come here, and no cell has them.
    fn send_other_companies_of_table(&mut self, method: RecordOp, rec: &Rec) {
        let sends = method == RecordOp::Insert || sends_queue(method);
        if !sends || self.tx.open.insert_buffer.is_empty() || self.pages.bg_worker.is_some() {
            return;
        }
        let (table, company, temporary) = {
            let s = rec.borrow();
            (s.table, s.company.clone(), s.temporary)
        };
        if !temporary {
            self.send_other_companies(Some(table), &company);
        }
    }

    /// Sends the rows of `table` that wait for other companies than `company`, or without a table those of every table: a queued
    /// Insert does that (RowVersionBulkFlush.al:32-37 and :49-52 of corpus PR 1831, merged, not pinned).
    fn send_other_companies(&mut self, table: Option<u32>, company: &Option<String>) {
        for i in 0..self.tx.open.insert_buffer.len() {
            let q = &self.tx.open.insert_buffer[i];
            if q.company != *company && table.is_none_or(|t| t == q.table) {
                self.send_queue_assumed(i);
            }
        }
    }

    /// Whether the row of `table` in `company` with the row version `version` waits in an insert queue or is a followed row.
    pub(crate) fn batched_row(&self, table: u32, company: &Option<String>, version: i64) -> bool {
        self.tx.followed.of(table, company, version).is_some()
            || (self.tx.open.insert_buffer.iter()).any(|q| q.holds(table, company, version))
    }

    /// A write gave the row of `table` with the row version `stored` the version `now`, and BC still raises for it as for the
    /// row it was: a ModifyAll that runs as one statement (M1, M3 and M4 of corpus PR 2325, open, record/crud/FailedInsertEdgeShapes.al)
    /// and the Rename of a row it relates to (Q3 of corpus PR 2327, open, FailedInsertOtherBuffers.al). A row can still wait here, as the queue is sent after the statement (`note_insert_buffer`): the statement sends it.
    pub(crate) fn note_followed_row_kept(&mut self, table: u32, company: &Option<String>, (stored, now): (i64, i64)) {
        if let Some(i) = (self.tx.open.insert_buffer.iter()).position(|q| q.holds(table, company, stored)) {
            self.send_queue(i);
        }
        let followed = &mut self.tx.followed;
        if let Some(batch) = followed.of(table, company, stored) {
            (followed.tables.entry(table, company)).rewrite(now, batch.doubt);
        }
    }

    /// The position of the insert queue of table `table` (object index) and `company`, made when there is none, for a row that joins
    /// it. The queues stand in the order in which they began to wait (`take_first_deferred_insert`).
    fn insert_queue_of(&mut self, table: u32, company: Option<String>) -> usize {
        let buffer = &mut self.tx.open.insert_buffer;
        let at = buffer.iter().position(|q| q.table == table && q.company == company);
        if let Some(i) = at.filter(|&i| buffer[i].waits()) {
            return i;
        }
        let queue = at.map(|i| buffer.remove(i));
        buffer.push(queue.unwrap_or_else(|| InsertQueue::new(table, company)));
        buffer.len() - 1
    }

    /// Follows the insert queue of `rec`'s table after `method` ran (`Session::record_op`). `insert` says what an Insert is to
    /// the queue. The 5th queued row sends the queue: a duplicate-key Insert pending for the table raises here.
    pub(crate) fn note_insert_buffer(
        &mut self,
        method: RecordOp,
        rec: &Rec,
        insert: InsertKind,
        r: Result<Value, Signal>,
    ) -> Result<Value, Signal> {
        let own = Rc::as_ptr(rec) as usize;
        // Whether the Insert put its row into the queue at its store write (`queue_stored_row`).
        let counted = match self.tx.queue_counted.iter().rposition(|p| *p == own) {
            Some(i) => {
                self.tx.queue_counted.remove(i);
                true
            }
            None => false,
        };
        // A worker of a page background task runs in a session of its own: its reads send nothing of the test session's queue
        // (pages/background-tasks/BgTaskInsertQueue.al:412).
        if self.pages.bg_worker.is_some() {
            return r;
        }
        // Whether this Insert left its own duplicate key pending (`TxState::deferred_by`).
        let duplicate = method == RecordOp::Insert && self.tx.deferred_by == Some(own);
        if duplicate {
            self.tx.deferred_by = None;
        }
        // Nothing is queued in this transaction: a read or a write has nothing to send.
        if !matches!(insert, InsertKind::Queued | InsertKind::Import) && self.tx.open.insert_buffer.is_empty() {
            return r;
        }
        if rec.borrow().temporary || (method != RecordOp::Insert && !sends_queue(method)) {
            return r;
        }
        let (table, company) = {
            let s = rec.borrow();
            (s.table, s.company.clone())
        };
        let of_table = |q: &InsertQueue| q.table == table && q.company == company;
        if matches!(insert, InsertKind::Platform | InsertKind::Import) {
            let import = insert == InsertKind::Import && self.insert_is_queued(rec);
            if r.is_ok() && (import || self.tx.open.insert_buffer.iter().any(of_table)) {
                let def = self.table(rec)?;
                let version = crate::version_entry::row_version(&def, &rec.borrow().fields);
                let i = self.insert_queue_of(table, company);
                let q = &mut self.tx.open.insert_buffer[i];
                q.platform_row(version, import, &mut self.tx.followed, &mut self.pages.spelling);
            }
            return r;
        }
        if insert == InsertKind::Queued {
            self.send_other_companies(None, &company);
        } else if method == RecordOp::Insert {
            // A statement Insert sends the rows of every table that wait for other companies (RowVersionBulkFlush.al:49-52 of corpus PR
            // 1831), any Insert those of its own table (O1 and O2 of corpus PR 2325). What an Insert that is not queued does to the other
            // tables no cell has.
            self.doubt_other_companies(&company, |t| t != table);
        }
        if insert != InsertKind::Queued || r.is_err() {
            // A read or a write of the table sends what is queued, with a row or without one, through a Record or a RecordRef (corpus PR 2314
            // N1 to N6 and H1 to H7, corpus PR 2316), and so does a guarded Insert or a failed one.
            // BC may send nothing at a Get, LoadFields or CalcFields (`send_queue_unsure`).
            if let Some(i) = self.tx.open.insert_buffer.iter().position(of_table) {
                match method {
                    RecordOp::Get | RecordOp::LoadFields | RecordOp::CalcFields => self.send_queue_unsure(i),
                    _ => self.send_queue(i),
                }
            }
            return r;
        }
        let i = self.insert_queue_of(table, company);
        // A duplicate key, or a value its SQL column cannot hold, never reached the store: it is counted here.
        if !counted {
            let key = self.table(rec)?.primary_key(&rec.borrow().fields);
            self.tx.open.insert_buffer[i].queue_key(key);
        }
        self.tx.open.insert_buffer[i].end_full_batch(&mut self.tx.followed);
        // Whether this Insert's own error stays pending or comes out with the 5th row hangs on a count of five that a read
        // outside the record methods started again: not measured.
        if duplicate && let Some(assumption) = self.tx.open.insert_buffer[i].restarted_by {
            assume(assumption);
        }
        if duplicate && self.tx.open.insert_buffer[i].batch_ended_unsent {
            assume(Assumption::FailedInsertTargetBatched);
        }
        let pending = self.tx.open.deferred_insert.of(table).map(|d| d.kind);
        if self.tx.open.insert_buffer[i].keys.len() < SEND_AT {
            // A duplicate that stays pending after the queue was sent once in this transaction is the other half of the rule
            // (corpus:"LT DB Duplicate Buffer"/Dup_6thInsert_OfCommittedRow_CommitAfter3).
            return r;
        }
        self.tx.open.insert_buffer[i].restart();
        let Some(pending) = pending else {
            return r;
        };
        let t = self.table(rec)?;
        // A range error comes out with the 5th row, also when that row is valid, and the After event of its Insert ran (cells
        // `queue fifth`, `queue then four`).
        if pending == DeferredKind::DecimalRange {
            return self.raise_deferred_insert_of(&t, rec).and(r);
        }
        // In every measured cell the Insert that sends the queue is itself a duplicate (Dup_5thInsert_OfFirstRow,
        // Report_FourRowsTwice_NoRead, Report_FiveRowsTwice_NoRead). A valid row that sends it is written by now: whether BC
        // keeps it when the pending error comes out is not measured.
        if !duplicate {
            return unsupported(format!(
                "an Insert of a valid row into {} that sends the insert queue (its 5th row) while a duplicate-key Insert is pending: not pinned (docs/probes-needed.md)",
                t.name
            ));
        }
        // The After event and trigger of the Insert that sent the queue: whether they run is not measured.
        if self.listened(&t, "onafterinsertevent", None)? || !self.ext_triggers(&t, "OnAfterInsert").is_empty() {
            return unsupported(format!(
                "a duplicate-key Insert into {} sent with the 5th queued row, with an OnAfterInsert subscriber or trigger: not pinned",
                t.name
            ));
        }
        let d = self.tx.open.deferred_insert.take_of(table).expect("checked");
        Err(self.raised_deferred(d))
    }
}

impl Session {
    /// Raises the Insert error deferred for `t`, when one is and `rec` is a database record: the next access of the table
    /// sends the queue (corpus:"LT P146 TableExt Protected"/P146_Triggers_BaseThenExtension).
    pub(crate) fn raise_deferred_insert_of(&mut self, t: &TableDef, rec: &Rec) -> Result<(), Signal> {
        let deferred = self.tx.open.deferred_insert.of(t.object).is_some();
        if rec.borrow().temporary || !deferred || self.page_reads_past_waiting_insert() {
            return Ok(());
        }
        let d = self.tx.open.deferred_insert.take_of(t.object).expect("checked");
        Err(self.raised_deferred(d))
    }

    /// The error `d` comes out at an access of its table. A TryFunction that catches it rolls nothing back, and the rows queued after
    /// it are not in the database then; every other handler's rollback removes them.
    fn raised_deferred(&mut self, d: DeferredInsert) -> Signal {
        self.tx.deferred_raised += 1;
        if d.beside_another {
            assume(Assumption::StoredDecimalRange);
        }
        // No cell has a row after the error of a date: it stays, as on main.
        if self.used_try_running() && !d.rows_after.is_empty() && !matches!(d.kind, DeferredKind::SqlRange(_)) {
            assume(Assumption::StoredDecimalRange);
            if let Err(refused) = self.drop_rows_after(&d) {
                return refused;
            }
        }
        Signal::Error(Box::new(d.error))
    }

    fn drop_rows_after(&mut self, d: &DeferredInsert) -> Result<(), Signal> {
        let t = self.engine.tables[d.table].clone().expect("a table with an Insert");
        for (company, key) in &d.rows_after {
            let cx = self.cx_in(company.as_deref(), false, &t)?;
            al_data::Store::delete(&mut self.store, &cx, &t, key).map_err(|e| Signal::unsupported(format!("{e}")))?;
        }
        Ok(())
    }

    /// Takes the deferred error that a Commit or the end of a test raises: the one of the table whose queue began to wait first, which
    /// is not always the error that came first (cells `two tables * commit`).
    pub(crate) fn take_first_deferred_insert(&mut self) -> Option<DeferredInsert> {
        let queues = &self.tx.open.insert_buffer;
        let place = |table: u32| queues.iter().position(|q| q.table == table).unwrap_or(queues.len());
        let d = self.tx.open.deferred_insert.take_first_by(place)?;
        if d.beside_another {
            assume(Assumption::StoredDecimalRange);
        }
        Some(d)
    }

    /// Whether the error of a Date or DateTime is still deferred, for the test runner at the end of a test.
    pub fn deferred_insert_has_date(&self) -> bool {
        self.tx.open.deferred_insert.has_date()
    }

    /// The write of a `Modify`, `Delete` or `Rename` is an access of its table too: an Insert error deferred since the
    /// statement began (by a statement of its triggers) comes out after the table extensions' `OnModify`, `OnDelete` or
    /// `OnRename` and before the row is written, so no `OnAfter` trigger runs (assumption `insert-queue-sent-at-write`:
    /// cells `EM_L1V_InsSame`, `ED_L1V_InsSame`, `ER_L1V_InsSame`).
    pub(crate) fn send_queue_at_write(&mut self, t: &TableDef, rec: &Rec) -> Result<(), Signal> {
        let raised = self.raise_deferred_insert_of(t, rec);
        if raised.is_err() {
            assume(Assumption::InsertQueueSentAtWrite);
        }
        raised
    }
}

impl Session {
    /// A record method of a page background task's worker on `rec`'s table while the test session's insert queue of that table
    /// holds rows: the worker does not see them (pages/background-tasks/BgTaskInsertQueue.al:234, :262, :277, :312, :361, :412,
    /// :427, :443, and a worker that page code starts, :548; they show once the queue is sent, :247, :294, :331, :393, :566). A
    /// method that reads the store (`worker_hides`) runs on a view of it without those rows (`show_queued_to_test_session`
    /// puts the store back). A Get does so also while an Insert error into the table is deferred, in the measured shapes
    /// (`worker_get_past_deferred`).
    pub(crate) fn hide_queued_from_worker(&mut self, method: RecordOp, rec: &Rec) -> Result<Option<MemStore>, Signal> {
        if self.pages.bg_worker.is_none()
            || self.tx.open.insert_buffer.is_empty()
            || !worker_hides(method)
            || rec.borrow().temporary
        {
            return Ok(None);
        }
        let t = self.table(rec)?;
        let cx = self.cx_for(rec, &t)?;
        let company = rec.borrow().company.clone();
        let deferred_measured = self.worker_get_past_deferred(method, t.object);
        self.hide_queued_in_view_of(
            &[(&t, company, cx)],
            "a read of a page background task's worker",
            deferred_measured,
        )
    }

    /// Whether `method` is a Get of a page background task's worker of `table` (object index) that runs past the deferred error
    /// of an Insert into it: the test session's queue of the table holds rows, and the error is of a duplicate key
    /// (BgTaskInsertQueue.al:800, :830, :855) or of a Date in 1753 that its SQL column cannot hold (:879). The Get raises
    /// nothing (`record_op_inner`), and the error comes out in the test session later. Another kind of error, and another
    /// method, is not measured: the read is refused (`hide_queued_in_view_of`).
    pub(super) fn worker_get_past_deferred(&self, method: RecordOp, table: u32) -> bool {
        method == RecordOp::Get
            && self.pages.bg_worker.is_some()
            && self.queue_holds_rows(table)
            && self.tx.open.deferred_insert.of(table).is_some_and(|d| {
                matches!(
                    d.kind,
                    DeferredKind::DuplicateKey | DeferredKind::SqlRange(crate::sqltime::BadKind::Date1753)
                )
            })
    }

    /// A Query of a page background task's worker reads its tables on a view without the rows the test session's insert queue
    /// holds (BgTaskInsertQueue.al:640).
    pub(crate) fn hide_queued_from_query(&mut self, def: &al_ir::Query) -> Result<Option<MemStore>, Signal> {
        if self.pages.bg_worker.is_none() || self.tx.open.insert_buffer.is_empty() {
            return Ok(None);
        }
        let engine = self.engine.clone();
        let cx = self.cx.clone();
        let tables: Vec<_> = def
            .items
            .iter()
            .filter_map(|item| engine.tables[item.table].as_ref())
            .map(|t| (&**t, None, cx.clone()))
            .collect();
        self.hide_queued_in_view(&tables, "a Query of a page background task's worker")
    }

    /// A read of `tables` (each with the company of its rows and the context they are read in) by a page background task's
    /// worker while the test session's insert queue of one of them holds rows: the read runs through the assumption, and when
    /// queued rows reached the store, the store is replaced by a view of it without them, and the store comes back
    /// (`show_queued_to_test_session`). Refused, as not measured: a read of a table whose Insert error is deferred (other than
    /// the Get of `worker_get_past_deferred`), or whose queue holds rows under another company value.
    pub(crate) fn hide_queued_in_view(
        &mut self,
        tables: &[(&TableDef, Option<String>, al_data::AccessContext)],
        read: &str,
    ) -> Result<Option<MemStore>, Signal> {
        self.hide_queued_in_view_of(tables, read, false)
    }

    /// [`Session::hide_queued_in_view`]; `deferred_measured`: the read runs also while an Insert error into the table is
    /// deferred.
    fn hide_queued_in_view_of(
        &mut self,
        tables: &[(&TableDef, Option<String>, al_data::AccessContext)],
        read: &str,
        deferred_measured: bool,
    ) -> Result<Option<MemStore>, Signal> {
        if self.pages.bg_worker.is_none() || self.tx.open.insert_buffer.is_empty() {
            return Ok(None);
        }
        let mut queued_any = false;
        let mut view: Option<MemStore> = None;
        for (t, company, cx) in tables {
            let queued: Vec<&InsertQueue> = self
                .tx
                .open
                .insert_buffer
                .iter()
                .filter(|q| q.table == t.object && !q.keys.is_empty())
                .collect();
            let hidden = match queued.as_slice() {
                [] => continue,
                [q] if q.company == *company => q.hidden.clone(),
                _ => {
                    return unsupported(format!(
                        "{read} of {} while the test session's insert queue holds rows of it under another company value (not measured)",
                        t.name
                    ));
                }
            };
            if !deferred_measured {
                self.refuse_read_while_deferred(t.object as usize, read)?;
            }
            queued_any = true;
            if hidden.is_empty() {
                continue;
            }
            let base = view.as_ref().unwrap_or(&self.store);
            view = Some(
                base.without_rows(cx, t, &hidden)
                    .map_err(|e| Signal::unsupported(format!("{e}")))?,
            );
        }
        if queued_any {
            assume(Assumption::BgTaskInsertQueue);
        }
        Ok(view.map(|view| std::mem::replace(&mut self.store, view)))
    }

    /// The read `hide_queued_in_view` ran on a view of the store without the queued rows has ended: the store is the one before
    /// it, untouched.
    pub(crate) fn show_queued_to_test_session(&mut self, hidden: Option<MemStore>) {
        if let Some(store) = hidden {
            self.store = store;
        }
    }
}

#[cfg(test)]
mod followed_tests {
    use super::{FollowedBatch, FollowedRows, InsertQueue, KeySpelling};

    fn batch(first: i64, last: i64) -> FollowedBatch {
        FollowedBatch {
            first,
            last,
            doubt: false,
        }
    }

    fn followed(rows: &FollowedRows, versions: std::ops::Range<i64>) -> Vec<i64> {
        versions.filter(|v| rows.of(7, &None, *v).is_some()).collect()
    }

    /// Every row of a batch but the last is followed, in its own table and company only.
    #[test]
    fn a_batch_follows_every_row_but_the_last() {
        let mut rows = FollowedRows::default();
        let t = rows.tables.entry(7, &None);
        t.add(batch(5, 7));
        t.add(batch(9, 10));
        assert_eq!(followed(&rows, 0..20), [5, 6, 9]);
        assert!(rows.of(8, &None, 5).is_none() && rows.of(7, &Some("B".into()), 5).is_none());
    }

    /// Q7 of corpus PR 2327 and P1 of corpus PR 2331: a page's row ends the waiting batch and is none of it.
    #[test]
    fn a_page_row_ends_the_batch() {
        let mut rows = FollowedRows::default();
        let mut q = InsertQueue::new(7, None);
        let spelling = &mut KeySpelling::default();
        q.al_row(5, spelling);
        q.al_row(6, spelling);
        q.platform_row(7, false, &mut rows, spelling);
        q.al_row(8, spelling);
        q.al_row(9, spelling);
        q.send(&mut rows);
        assert_eq!(followed(&rows, 0..20), [5, 8]);
        assert!(certain(&rows, 5) && certain(&rows, 8));
    }

    /// While the count is unknown, every row that joins is unsure, also the 5th; a page's row ends that for later rows.
    #[test]
    fn rows_behind_a_send_bc_may_not_make_are_unsure() {
        let mut rows = FollowedRows::default();
        let mut q = InsertQueue::new(7, None);
        let spelling = &mut KeySpelling::default();
        q.unsure = Some(0);
        for version in 1..=5 {
            q.al_row(version, spelling);
        }
        assert!((1..=5).all(|v| spelling.is_unsure(v)));
        assert_eq!(q.unsure, Some(5));
        q.platform_row(6, false, &mut rows, spelling);
        q.al_row(7, spelling);
        assert!(!spelling.is_unsure(7) && spelling.is_unsure(5));
    }

    /// A rewritten row is followed under the version it has now, with the doubt of its batch. The version after it belongs to no batch.
    #[test]
    fn a_rewritten_row_has_its_own_doubt() {
        let mut rows = FollowedRows::default();
        let t = rows.tables.entry(7, &None);
        t.add(batch(5, 9));
        t.rewrite(12, false);
        t.rewrite(13, false);
        t.rewrite(14, true);
        t.rewrite(16, true);
        assert_eq!(t.rewritten, [(12, 13, false), (14, 14, true), (16, 16, true)]);
        assert_eq!(followed(&rows, 0..20), [5, 6, 7, 8, 12, 13, 14, 16]);
        assert!(certain(&rows, 7) && certain(&rows, 13) && !certain(&rows, 14) && !certain(&rows, 16));
        assert!(rows.batch(7, &None, 15).is_none() && rows.batch(7, &None, 17).is_none());
    }

    /// A baseline keeps a rewritten row beside the batches. Every row of it is from an earlier session.
    #[test]
    fn a_baseline_keeps_the_rewritten_rows() {
        let mut rows = FollowedRows::default();
        let t = rows.tables.entry(7, &None);
        t.add(batch(5, 9));
        t.rewrite(12, false);
        let restored = FollowedRows::restored(&rows.for_baseline());
        assert_eq!(followed(&restored, 0..20), [5, 6, 7, 8, 12]);
        assert!((5..13).all(|v| !certain(&restored, v)));
    }

    fn certain(rows: &FollowedRows, version: i64) -> bool {
        rows.of(7, &None, version).is_some_and(|b| !b.doubt)
    }

    /// A rollback drops what came after the last Commit; what came before it is as certain as it was.
    #[test]
    fn a_rollback_drops_the_batches_after_the_commit() {
        let mut rows = FollowedRows::default();
        let t = rows.tables.entry(7, &None);
        t.add(batch(1, 3));
        t.add(batch(5, 7));
        t.rewrite(4, false);
        t.rewrite(8, false);
        rows.rolled_back(4);
        assert_eq!(followed(&rows, 0..20), [1, 2, 4]);
        assert!(certain(&rows, 1));
    }
}
