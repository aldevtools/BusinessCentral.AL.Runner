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
//!   counted, sends nothing and raises nothing here. Its duplicate key stays pending as before the queue (an XmlPort import:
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
//!   SQL-range kind at a read or a Commit, and every body of corpus:"LT SD Floor 1753" ends in Error(). Whether the
//!   leave of the body sends it, so that the asserterror catches it, is not known: refused (`refuse_pending_at_assert_end`).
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
//! column cannot hold (`DeferredInsert`, `DeferredKind`, held in `TxState::deferred_insert`). Refuses
//! a valid row that sends the queue while a duplicate is pending, the end of an `asserterror` body
//! without an error while an Insert error is deferred: a duplicate key, or a Date or DateTime its SQL
//! column cannot hold from `records/sql_range.rs` (al-runner issue 8267;
//! corpus:"LT SD Floor 1753"), and the reads no case measures while one is deferred:
//! GetBySystemId, CountApprox, a Query, a FlowField (al-runner issue 8288). One list of the methods
//! that send the queue (`sends_queue`, also read by `record_op_inner`). Entry points:
//! `record_op_of_al`, `defer_insert`, `insert_is_queued`, `note_insert_buffer`,
//! `refuse_pending_at_assert_end` (from `exec/run.rs` `op_assert`),
//! `refuse_unmeasured_read_while_deferred` (from `recmeta.rs` `get_by_system_id`, `permissions.rs`
//! `count_approx`, `flowfields.rs` `calc_value_inner`, `queries.rs`
//! `refuse_query_read_while_deferred`, for the instance and the static Query.SaveAs forms). A leave
//! of an `asserterror` body by exit, break or continue is refused where it runs: al-sema
//! `lower/stmt.rs` `refuse_assert_error_leaves` turns it into `Expr::Refused`, and `op_assert`
//! refuses an `exit` with a value (al-runner issue 8289, `al_ir::ASSERT_ERROR_LEAVE`).
//!
//! The queue is also the one owner of which rows BC sent in one batch with a later row (`FollowedBatch`, al-runner issue 10598): a
//! Modify after a failed Insert of such a row has a rule of its own (`followed_target.rs`).

use super::*;
use crate::state::WriteOfAl;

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
    /// A read outside the record methods sent the queue last (`note_indirect_read_of_queue`), so its count of five started
    /// again there. What a worker sees after that is measured (:708); a duplicate that the count then raises or leaves pending
    /// is not, and runs through the assumption (`note_insert_buffer`).
    sent_by_indirect_read: bool,
    /// The lowest and the highest row version of the waiting rows.
    versions: Option<(i64, i64)>,
    /// How many Inserts of the transaction went into the queue, sent or not.
    queued: usize,
    /// The transaction wrote nothing to the table but the Inserts a cell of corpus PR 2275 has.
    inserts_only: bool,
    /// Every waiting row came from a plain `Insert()` of a Record variable, and nothing no cell has sent or split the batch.
    plain: bool,
}

impl InsertQueue {
    fn new(table: u32, company: Option<String>) -> InsertQueue {
        InsertQueue {
            table,
            company,
            keys: Vec::new(),
            hidden: Vec::new(),
            sent_by_indirect_read: false,
            versions: None,
            queued: 0,
            inserts_only: true,
            plain: true,
        }
    }

    /// The queue is sent: its rows reach the database as one batch, other sessions see them, and the count of five starts
    /// again. Every row but the last goes to `followed`; `at` is the session's Commits and noted writes now.
    fn send(&mut self, followed: &mut FollowedRows, at: (u64, [u64; 3])) {
        self.seal(followed, at);
        self.keys.clear();
        self.hidden.clear();
        self.versions = None;
        self.sent_by_indirect_read = false;
        self.plain = true;
    }

    /// Puts the waiting rows but the last into `followed`.
    fn seal(&self, followed: &mut FollowedRows, at: (u64, [u64; 3])) {
        if let Some((first, last)) = self.versions.filter(|(first, last)| first < last) {
            followed.tables.entry(self.table, &self.company).add(FollowedBatch {
                first,
                last,
                measured: self.inserts_only && self.plain && self.queued <= MEASURED_ROWS,
                commits: at.0,
                writes: at.1,
            });
        }
    }

    /// Whether a waiting row can have the row version `version`.
    fn holds(&self, table: u32, company: &Option<String>, version: i64) -> bool {
        (self.table, &self.company) == (table, company)
            && (self.versions).is_some_and(|(first, last)| first <= version && version <= last)
    }
}

/// The most rows of the table a transaction inserts in a cell of corpus PR 2275 (K3).
const MEASURED_ROWS: usize = 7;

/// Rows of a table that BC sent in one batch with a row inserted after them, and that nothing wrote since. The entry names them by
/// their row versions: a write gives a row a new one, which is above every version handed out before, and a rollback that
/// brings the version back brings the fact back. Between the first and the last version of a batch only its own rows have one:
/// a read or write of the table sends what waits. The platform's own Inserts do not, and leave the batch not `measured`
/// (`InsertQueue::inserts_only`).
#[derive(Clone, Copy, Debug)]
pub(crate) struct FollowedBatch {
    /// The row version of the first row.
    pub(crate) first: i64,
    /// The row version of the batch's last row, which is not followed.
    last: i64,
    /// The batch came about as in a cell of corpus PR 2275: plain `Insert()` statements, in a transaction that did nothing else to
    /// the table before the send but insert, read and lock, and nothing unmeasured since ([`FollowedRows::leave_measured`]).
    pub(crate) measured: bool,
    /// The session's Commits and noted writes (`WriteCounts::now`) when the batch was sent.
    pub(crate) commits: u64,
    pub(crate) writes: [u64; 3],
}

/// The [`FollowedBatch`]es of the session, per table and company. Kept until the session's data is replaced.
#[derive(Clone, Debug, Default)]
pub(crate) struct FollowedRows {
    tables: crate::state::ByTableCompany<FollowedTable>,
    /// The followed rows the session started with, in no measured shape.
    restored: std::sync::Arc<RestoredBatches>,
    /// No row up to this row version is `measured` ([`FollowedRows::leave_measured`]).
    unmeasured_to: i64,
}

/// The followed rows a baseline holds (`Baseline::followed`): per table and company, sorted, the first and the last row version of
/// each batch, ascending. They come from before the session that restores them, so no cell has them.
pub(crate) type RestoredBatches = Vec<((u32, Option<String>), Vec<(i64, i64)>)>;

#[derive(Clone, Debug, Default)]
struct FollowedTable {
    /// Ascending, and no two overlap.
    batches: Vec<FollowedBatch>,
    /// As [`FollowedRows::unmeasured_to`], for this table.
    unmeasured_to: i64,
}

impl FollowedTable {
    /// Adds `batch`. Where it spans batches noted before (a ModifyAll or a Rename wrote rows while others waited,
    /// `note_followed_row_kept`), only the gaps between them are new.
    fn add(&mut self, batch: FollowedBatch) {
        let from = self.batches.partition_point(|b| b.first < batch.first);
        let mut first = batch.first;
        let mut gaps = Vec::new();
        for b in &self.batches[from..] {
            if first < b.first {
                gaps.push(FollowedBatch {
                    first,
                    last: b.first,
                    ..batch
                });
            }
            first = b.last;
        }
        if first < batch.last {
            self.batches.push(FollowedBatch { first, ..batch });
        }
        if !gaps.is_empty() {
            self.batches.extend(gaps);
            self.batches.sort_by_key(|b| b.first);
        }
    }

    /// The position of the batch that has a followed row of the row version `version`.
    fn position(&self, version: i64) -> Option<usize> {
        let i = self.batches.partition_point(|b| b.first <= version).checked_sub(1)?;
        (version < self.batches[i].last).then_some(i)
    }
}

impl FollowedRows {
    /// The batch of the followed row of `table` in `company` whose row version is `version`.
    pub(crate) fn of(&self, table: u32, company: &Option<String>, version: i64) -> Option<FollowedBatch> {
        let own = self.tables.get(table, company);
        let Some((t, i)) = own.and_then(|t| Some((t, t.position(version)?))) else {
            return self.restored_batch(table, company, version);
        };
        let mut batch = t.batches[i];
        batch.measured &= version > self.unmeasured_to.max(t.unmeasured_to);
        Some(batch)
    }

    fn restored_batch(&self, table: u32, company: &Option<String>, version: i64) -> Option<FollowedBatch> {
        let i = (self.restored).binary_search_by(|((t, c), _)| (t, c).cmp(&(&table, company)));
        let batches = &self.restored[i.ok()?].1;
        let (first, last) = batches[batches.partition_point(|b| b.0 <= version).checked_sub(1)?];
        (version < last).then_some(FollowedBatch {
            first,
            last,
            measured: false,
            commits: 0,
            writes: [0; 3],
        })
    }

    /// The followed rows as a baseline keeps them.
    pub(crate) fn for_baseline(&self) -> std::sync::Arc<RestoredBatches> {
        if self.tables.iter().all(|(_, _, t)| t.batches.is_empty()) {
            return std::sync::Arc::clone(&self.restored);
        }
        let mut all: std::collections::BTreeMap<_, Vec<_>> = self.restored.iter().cloned().collect();
        for (table, company, t) in self.tables.iter() {
            // A session hands out row versions above those it started with.
            (all.entry((table, company.clone())).or_default()).extend(t.batches.iter().map(|b| (b.first, b.last)));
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

    /// A rollback to the last Commit, whose highest row version is `committed`: no row above it comes back. `now` as for
    /// [`FollowedRows::leave_measured`].
    pub(crate) fn rolled_back(&mut self, committed: i64, now: i64) {
        for (_, _, t) in self.tables.iter_mut() {
            t.batches.truncate(t.batches.partition_point(|b| b.first <= committed));
        }
        self.leave_measured(now);
    }

    /// Something no cell has after a batch was sent happened in the session (a rollback, a test boundary, a Commit that is no
    /// `Commit()` statement or ends a transaction with a lock no cell has): every row sent up to the row version `now` stays
    /// followed, in no measured shape.
    pub(crate) fn leave_measured(&mut self, now: i64) {
        self.unmeasured_to = now;
    }

    /// [`FollowedRows::leave_measured`] for every table but `kept`, a table and its company.
    fn leave_measured_but(&mut self, kept: &(u32, Option<String>), now: i64) {
        for (table, company, t) in self.tables.iter_mut() {
            if (table, company) != (kept.0, &kept.1) {
                t.unmeasured_to = now;
            }
        }
    }
}

/// What the error of a deferred Insert is (`TxState::deferred_insert`).
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum DeferredKind {
    /// A duplicate key (`record_op_inner`).
    DuplicateKey,
    /// A Date or DateTime of this kind that its SQL column cannot hold (`sql_range.rs` `insert_sql_range`).
    SqlRange(crate::sqltime::BadKind),
}

/// The error of an Insert that comes out later: at the next access to the table, at a Commit or at the end of the test.
#[derive(Clone, Debug)]
pub(crate) struct DeferredInsert {
    /// The table (object index).
    pub(crate) table: usize,
    pub(crate) error: AlError,
    pub(crate) kind: DeferredKind,
}

/// What an Insert is to the insert queue (`Session::note_insert_buffer`).
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum InsertKind {
    /// A statement-form Insert of AL code into a table BC queues.
    Queued,
    /// An Insert the platform makes itself: outside the queue.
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

/// The statements that send a batch with a followed target in a cell of corpus PR 2275, besides the fifth row and a Commit: the
/// reads Get, FindSet, IsEmpty and Count, and the guarded Insert that fails (G3).
fn sends_as_a_cell(method: RecordOp, r: &Result<Value, Signal>) -> bool {
    match method {
        RecordOp::Get | RecordOp::FindSet | RecordOp::IsEmpty | RecordOp::Count => true,
        RecordOp::Insert => matches!(r, Ok(Value::Boolean(false))),
        _ => false,
    }
}

impl Session {
    /// Whether the Insert error still deferred is of a duplicate key, for the test runner at the end of a test.
    pub fn deferred_insert_is_duplicate_key(&self) -> bool {
        let kind = self.tx.open.deferred_insert.as_ref().map(|d| d.kind);
        kind == Some(DeferredKind::DuplicateKey)
    }

    /// [`Session::record_op`] for a method AL code calls on a Record or a RecordRef: its Insert may go into the insert queue
    /// (`TxState::insert_from_al`).
    pub(crate) fn record_op_of_al(&mut self, method: RecordOp, rec: &Rec, args: &mut [Value]) -> Result<Value, Signal> {
        self.tx.insert_from_al = method == RecordOp::Insert;
        self.tx.rename_from_al = method == RecordOp::Rename;
        self.tx.get_from_al = method == RecordOp::Get && !self.through_recordref;
        self.tx.write_of_al = match method {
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
        self.note_codeunit_read(method, rec, &r);
        self.unmark_al_record_read(al_read);
        self.tx.write_of_al = None;
        self.tx.get_from_al = false;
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

    /// Leaves the error `e` of an Insert of `rec` into table `object` pending, of kind `kind`, unless one is pending already, and
    /// notes which record's Insert it was (`TxState::deferred_by`).
    pub(super) fn defer_insert(&mut self, rec: &Rec, object: u32, e: AlError, kind: DeferredKind) {
        self.tx.open.deferred_insert.get_or_insert(DeferredInsert {
            table: object as usize,
            error: e,
            kind,
        });
        self.tx.deferred_by = Some(Rc::as_ptr(rec) as usize);
    }

    /// The end of an `asserterror` body without an error (`op_assert`): an Insert error still deferred here (a duplicate key,
    /// or a value its SQL column cannot hold) is refused. In every measured cell it comes out inside the body
    /// (corpus:"LT DB Duplicate Buffer"/DuplicateAfter, corpus:"LT DB Duplicate Buffer"/Report_FourRowsTwice_NoRead, corpus:"LT DB Duplicate Buffer"/Report_FiveRowsTwice_NoRead, corpus:"LT DB Duplicate Buffer"/EnumKey_2ndInsert_Dup_ThenRead; corpus:"LT SD Floor 1753", whose bodies end in Error()).
    /// No cell leaves the body with it deferred.
    pub(crate) fn refuse_pending_at_assert_end(&self) -> Result<(), Signal> {
        match &self.tx.open.deferred_insert {
            Some(d) => unsupported(format!(
                "an asserterror whose body ends without an error while the error of an Insert into {} is deferred (a duplicate key, or a value its SQL column cannot hold): whether the asserterror catches it is not pinned (docs/probes-needed.md)",
                self.engine.program.objects[d.table].name
            )),
            None => Ok(()),
        }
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
    /// that company, as its record methods do (pages/background-tasks/BgTaskInsertQueue.al:481, :708, :730, :747, :765, :783;
    /// another company's queue stays: not measured), and marks it (`InsertQueue::sent_by_indirect_read`). A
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
        let name = &self.engine.program.objects[table].name;
        for q in self
            .tx
            .open
            .insert_buffer
            .iter_mut()
            .filter(|q| q.table as usize == table && q.company.as_deref() == company && !q.keys.is_empty())
        {
            if !worker {
                q.plain = false;
                q.send(
                    &mut self.tx.followed,
                    (self.commits, self.tx.write_counts.now(q.table, &q.company)),
                );
                q.sent_by_indirect_read = true;
            } else if !view {
                return unsupported(format!(
                    "{read} of {name} by a page background task's worker while the test session's insert queue holds rows of it (not measured)"
                ));
            }
        }
        Ok(())
    }

    pub(crate) fn refuse_read_while_deferred(&self, table: usize, read: &str) -> Result<(), Signal> {
        match &self.tx.open.deferred_insert {
            Some(d) if d.table == table => unsupported(format!(
                "{read} of {} while the error of an Insert into it is deferred (a duplicate key, or a value its SQL column cannot hold): whether the read raises it is not pinned (docs/probes-needed.md)",
                self.engine.program.objects[table].name
            )),
            _ => Ok(()),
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

    /// Whether the test session's insert queue of `table` (object index) holds rows: Inserts it counts since it was last sent.
    pub(crate) fn queue_holds_rows(&self, table: u32) -> bool {
        self.tx
            .open
            .insert_buffer
            .iter()
            .any(|q| q.table == table && !q.keys.is_empty())
    }

    /// Whether an unguarded Insert of AL code into `rec`'s table is queued by the platform: a database table without a Blob or
    /// AutoIncrement field (`TableFacts::insert_unqueued`), outside the page client (which raises a duplicate at once).
    pub(super) fn insert_is_queued(&mut self, rec: &Rec) -> bool {
        let r = rec.borrow();
        !r.temporary
            && !r.crm
            && !self.tx.immediate_errors
            && !self.engine.table_facts[r.table as usize].insert_unqueued
    }

    /// The store write of a queued Insert of `rec` (`record_op_inner`): its row goes into the queue now, before the table's
    /// OnAfterInsert trigger and OnAfterInsertEvent subscribers run, so a read of the table inside them sends it, as BC does
    /// (pages/background-tasks/BgTaskInsertQueue.al:691); a subscriber that reads nothing of the table leaves it held back
    /// (:675). `note_insert_buffer` then counts it no more.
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
        let version = {
            let i = t.fields.iter().position(|f| f.id == 2_000_000_005);
            match i.map(|i| rec.borrow().fields[i].clone()) {
                Some(Value::BigInteger(v)) => v,
                _ => 0,
            }
        };
        let plain = self.tx.open.writes.last().is_some_and(|w| {
            w.kind == crate::state::TxWriteKind::Insert
                && !w.through_recordref
                && w.by.as_ref().is_some_and(|by| !by.run_trigger)
        });
        let i = self.insert_queue_of(table, company);
        let q = &mut self.tx.open.insert_buffer[i];
        q.keys.push(key.clone());
        q.hidden.push(key);
        // The version is the newest but in a nested Insert of the same table.
        q.versions = Some(
            q.versions
                .map_or((version, version), |(a, b)| (a.min(version), b.max(version))),
        );
        q.queued += 1;
        q.plain &= plain;
        self.tx.queue_counted.push(own);
    }

    /// Sends the insert queue at `i`.
    fn send_queue(&mut self, i: usize) {
        let q = &mut self.tx.open.insert_buffer[i];
        let at = (self.commits, self.tx.write_counts.now(q.table, &q.company));
        q.send(&mut self.tx.followed, at);
    }

    /// A Commit sends every queue (session-system/row-version-writes/RowVersionCommitSend.al:29 of the corpus). The rows sent
    /// before it keep a measured shape only over a `Commit()` statement that ends a transaction without a lock (corpus PR 2275,
    /// I1, I3, I6, I7, L1, L3) or with a LockTable of their table through a Record variable (M12, and M15 and M17 of corpus PR 2285).
    pub(crate) fn send_queues_at_commit(&mut self) {
        for i in 0..self.tx.open.insert_buffer.len() {
            self.send_queue(i);
        }
        let statement = self.access_notes.commit_by == Some(crate::CommitBy::Statement);
        match self.one_lock_table().cloned() {
            Some(locked) if statement => self.tx.followed.leave_measured_but(&locked, self.next_row_version),
            None if statement && self.no_lock() => {}
            _ => self.tx.followed.leave_measured(self.next_row_version),
        }
    }

    /// Whether the open transaction holds no lock of any kind.
    pub(crate) fn no_lock(&self) -> bool {
        !self.tx.open.locks.any() && !self.any_locking_read()
    }

    /// Whether the open transaction read under a locking ReadIsolation or by `FindSet(true)`.
    fn any_locking_read(&self) -> bool {
        self.locking_read_in_tx() || self.tx.open.locks.find_for_update
    }

    /// The table and company of the one LockTable through a Record variable, when that is the open transaction's only lock. A second
    /// LockTable of the same table and company adds nothing (M20 of corpus PR 2285).
    pub(crate) fn one_lock_table(&self) -> Option<&(u32, Option<String>)> {
        let locks = &self.tx.open.locks;
        let (first, more) = self.tx.open.locked_tables.split_first()?;
        (more.len() <= 1
            && more.iter().all(|t| t == first)
            && locks.lock_unpinned.is_none()
            && !locks.recref_lock_tx
            && !self.any_locking_read())
        .then_some(first)
    }

    /// Code read the SystemRowVersion `version` of a buffer of `table`. While that row waits, the read sends the queue on BC
    /// (RowVersionBulkFlush.al:24-27 of corpus PR 1831, merged, not pinned). Here the rows stay and go out in no measured shape.
    pub(crate) fn note_version_read_of_queue(&mut self, table: u32, company: &Option<String>, version: i64) {
        if let Some(q) = (self.tx.open.insert_buffer.iter_mut()).find(|q| q.holds(table, company, version)) {
            q.plain = false;
        }
    }

    /// `FieldRef.Value` read field `pos` of `rec`: whether a read of SystemRowVersion sends the queue there is not measured, so
    /// the waiting rows go out in no measured shape.
    pub(crate) fn note_fieldref_read_of_queue(&mut self, rec: &Rec, t: &TableDef, pos: usize) {
        if self.tx.open.insert_buffer.is_empty() || t.fields[pos].id != 2_000_000_005 || rec.borrow().temporary {
            return;
        }
        for q in self.tx.open.insert_buffer.iter_mut().filter(|q| q.table == t.object) {
            q.plain = false;
        }
    }

    /// A queued Insert into `company` sends the rows that wait for another company on BC, of any table, and a Get of `table` those
    /// of `table` (RowVersionBulkFlush.al:32-37 and :49-52 of corpus PR 1831, merged, not pinned); another read or write of
    /// `table` is not measured. Here the rows stay and go out in no measured shape.
    fn mark_other_companies(&mut self, queued: bool, table: u32, company: &Option<String>) {
        for q in self.tx.open.insert_buffer.iter_mut() {
            if q.company != *company && (queued || q.table == table) {
                q.plain = false;
            }
        }
    }

    /// Whether the row of `table` in `company` with the row version `version` waits in an insert queue or is a followed row.
    pub(crate) fn batched_row(&self, table: u32, company: &Option<String>, version: i64) -> bool {
        self.tx.followed.of(table, company, version).is_some()
            || (self.tx.open.insert_buffer.iter()).any(|q| q.holds(table, company, version))
    }

    /// A write gave the row of `table` with the row version `stored` the version `now`, and it was not a Modify of the row's own
    /// that changed it: a Modify that changed nothing (`now` is `stored`), a ModifyAll or a Rename. Whether BC still raises for
    /// a followed row then is not measured, so it stays followed, in no measured shape. A row can still wait here: the queue is
    /// sent after the statement (`note_insert_buffer`).
    pub(crate) fn note_followed_row_kept(&mut self, table: u32, company: &Option<String>, stored: i64, now: i64) {
        let at = (self.commits, self.tx.write_counts.now(table, company));
        let followed = &mut self.tx.followed;
        if let Some(q) = (self.tx.open.insert_buffer.iter_mut()).find(|q| q.holds(table, company, stored)) {
            q.plain = false;
            q.seal(followed, at);
            // The last waiting row stays the last; the ones before it are followed rows from here on.
            let last = q
                .versions
                .map_or(now, |(_, last)| if last == stored { now } else { last });
            q.versions = Some((last, last));
        }
        if followed.of(table, company, stored).is_none() {
            return;
        }
        let t = followed.tables.entry(table, company);
        if now == stored {
            if let Some(i) = t.position(stored) {
                t.batches[i].measured = false;
            }
            return;
        }
        t.add(FollowedBatch {
            first: now,
            last: now + 1,
            measured: false,
            commits: at.0,
            writes: at.1,
        });
    }

    /// Whether the Modify running writes a row for a ModifyAll. Scans the write log: only asked for a followed row.
    pub(crate) fn in_modify_all(&self) -> bool {
        self.bulk_modify
            || (self.tx.open.writes.iter()).any(|w| w.kind == crate::state::TxWriteKind::ModifyAll && w.bulk.is_none())
    }

    /// The position of the insert queue of table `table` (object index) and `company`, made when there is none.
    fn insert_queue_of(&mut self, table: u32, company: Option<String>) -> usize {
        let buffer = &mut self.tx.open.insert_buffer;
        match buffer.iter().position(|q| q.table == table && q.company == company) {
            Some(i) => i,
            None => {
                let mut q = InsertQueue::new(table, company);
                // What the transaction did to the table before its first queued row, whose write is noted already.
                let before = (self.tx.open.writes.iter()).filter(|w| w.table == table && w.company == q.company);
                q.inserts_only =
                    { before }.all(|w| w.kind == crate::state::TxWriteKind::Insert && !w.through_recordref);
                buffer.push(q);
                buffer.len() - 1
            }
        }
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
        if insert != InsertKind::Queued && self.tx.open.insert_buffer.is_empty() {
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
        if insert == InsertKind::Platform {
            if let Some(q) = self.tx.open.insert_buffer.iter_mut().find(|q| of_table(q)) {
                q.inserts_only = false;
            }
            return r;
        }
        self.mark_other_companies(insert == InsertKind::Queued, table, &company);
        if insert != InsertKind::Queued || r.is_err() {
            // A read or a write of the table, a guarded Insert or a failed one sends what is queued.
            if let Some(i) = self.tx.open.insert_buffer.iter().position(of_table) {
                self.tx.open.insert_buffer[i].plain &= sends_as_a_cell(method, &r);
                self.send_queue(i);
                let q = &mut self.tx.open.insert_buffer[i];
                q.inserts_only &= !method.writes() || method == RecordOp::Insert;
            }
            return r;
        }
        let i = self.insert_queue_of(table, company);
        // A duplicate key, or a value its SQL column cannot hold, never reached the store: it is counted here.
        if !counted {
            let key = self.table(rec)?.primary_key(&rec.borrow().fields);
            self.tx.open.insert_buffer[i].keys.push(key);
        }
        // Whether this Insert's own error stays pending or comes out with the 5th row hangs on a count of five that a read
        // outside the record methods started again: not measured.
        if duplicate && self.tx.open.insert_buffer[i].sent_by_indirect_read {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::BgTaskInsertQueue);
        }
        let pending = self
            .tx
            .open
            .deferred_insert
            .as_ref()
            .is_some_and(|d| d.table == table as usize);
        if self.tx.open.insert_buffer[i].keys.len() < SEND_AT {
            // A duplicate that stays pending after the queue was sent once in this transaction is the other half of the rule
            // (corpus:"LT DB Duplicate Buffer"/Dup_6thInsert_OfCommittedRow_CommitAfter3).
            return r;
        }
        self.send_queue(i);
        if !pending {
            return r;
        }
        let t = self.table(rec)?;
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
        let e = self.tx.open.deferred_insert.take().expect("checked").error;
        self.tx.deferred_raised += 1;
        Err(Signal::Error(Box::new(e)))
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
            && self.tx.open.deferred_insert.as_ref().is_some_and(|d| {
                d.table == table as usize
                    && matches!(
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
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::BgTaskInsertQueue);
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
    use super::{FollowedBatch, FollowedRows};

    fn batch(first: i64, last: i64) -> FollowedBatch {
        FollowedBatch {
            first,
            last,
            measured: true,
            commits: 0,
            writes: [0; 3],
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

    /// A batch around rows noted before (a rename cascade wrote rows while others waited) adds the gaps and keeps those.
    #[test]
    fn a_batch_around_noted_rows_keeps_them() {
        let mut rows = FollowedRows::default();
        let t = rows.tables.entry(7, &None);
        t.add(FollowedBatch {
            measured: false,
            ..batch(9, 10)
        });
        t.add(batch(7, 12));
        assert_eq!(followed(&rows, 0..20), [7, 8, 9, 10, 11]);
        assert!(t_measured(&rows, 8) && !t_measured(&rows, 9) && t_measured(&rows, 10));
    }

    fn t_measured(rows: &FollowedRows, version: i64) -> bool {
        rows.of(7, &None, version).is_some_and(|b| b.measured)
    }

    /// A rollback drops what came after the last Commit; what stays is in no measured shape.
    #[test]
    fn a_rollback_drops_the_batches_after_the_commit() {
        let mut rows = FollowedRows::default();
        let t = rows.tables.entry(7, &None);
        t.add(batch(1, 3));
        t.add(batch(5, 7));
        rows.rolled_back(4, 8);
        assert_eq!(followed(&rows, 0..20), [1, 2]);
        assert!(!t_measured(&rows, 1));
    }
}
