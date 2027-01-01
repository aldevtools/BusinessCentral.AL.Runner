//! Reads under a locking ReadIsolation in the open transaction, and whether a write through a stale own-write buffer may be
//! decided beside them (al-runner issues 7795 and 12180).
//!
//! A locking read changes nothing: steps 3 to 5 of `stale_rule.rs` decide as without it (measured on BC 27.5, 28.5 and 29.0,
//! corpus PR 2938 RECStaleMxOps.Codeunit.al `StaleMx_LockingRead_*`; corpus PR 2864 StaleOtherRowLocksElsewhere.al). Only
//! the measured kinds of read run (`measured_step`). Entry points: `note_locking_read` (after each record operation,
//! `records.rs`), `locking_reads_change_nothing` and `assume_measured_locking_reads` (by `stale_verdict`).

use super::*;
use crate::recmeta::{ISOLATION_REPEATABLE_READ, ISOLATION_UPDLOCK};
use crate::state::TxWriteKind;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::FilterExpr;
use al_builtins::value::RowOrigin;

/// The write through a stale buffer that asks for a verdict (`Session::stale_verdict`).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum StaleWrite {
    /// `Modify(RunTrigger)`.
    Modify { run_trigger: bool },
    /// `Delete(RunTrigger)`.
    Delete { run_trigger: bool },
}

/// The form of a database read under a locking ReadIsolation.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum LockingRead {
    Get,
    /// `Find()` or `Find('=')`.
    Find,
    /// `Find('-')`.
    FindDash,
    FindSet,
    FindFirst,
    FindLast,
    /// Any other read: another Find, Next, Count, IsEmpty, CalcFields, CalcSums, GetBySystemId.
    Other,
}

/// A database `FindSet(true)` without a locking ReadIsolation since the last Commit or rollback (`TxLocks::find_for_updates`).
/// It changes nothing beside the locking reads (corpus PR 3018 StaleFindSetTrueLockingReads.Codeunit.al; corpus PR 3019
/// StaleFindSetForms.Codeunit.al: on the buffer's table or another, with or without a row found, also `FindSet(true, true)`
/// and `FindSet(true, false)`).
#[derive(Debug, Clone, PartialEq, Eq)]
pub(crate) enum ForUpdateRead {
    /// `FindSet(true)`, `(true, true)` or `(true, false)` of a Record with no level assigned and no MarkedOnly, in this company.
    Measured(Option<String>),
    /// Through a RecordRef, with MarkedOnly, or with a level that does not lock assigned: no cell has it.
    Unmeasured,
}

/// One database read under RepeatableRead or UpdLock since the last Commit or rollback (`TxLocks::locking_reads`).
#[derive(Debug, Clone)]
pub(crate) struct LockingReadNote {
    table: u32,
    company: Option<String>,
    /// `ISOLATION_REPEATABLE_READ` or `ISOLATION_UPDLOCK`.
    level: i32,
    form: LockingRead,
    /// The primary key of the one row the read names, taken from the record it filled, so that a Get by RecordId, in another
    /// case or with key values left out is classed by the row it searched: a Get, or a FindSet or FindFirst whose only
    /// filter is a `SetRange(Field, Value)` on the table's one primary key field. None when it found no row.
    key: Option<Vec<Value>>,
    /// The arguments a Get was given. [`Session::pinned_shape`] classes a Get by these, so that one written as a RecordId, in
    /// another case or with a key value left out keeps the clean answer the pinned "other row" case gives it. BC answers a
    /// Get of the buffer's own row in these forms with the same error (corpus PR 2995).
    asked: Option<Vec<Value>>,
    /// The record had no filter and no MarkedOnly.
    unfiltered: bool,
    marked_only: bool,
    /// The read found a row.
    found: bool,
    /// The read was `FindSet(true)`.
    for_update: bool,
    /// The store's change counter after the read: no write of the open transaction followed it while it still holds.
    counter: u64,
    /// The record's level was assigned in the open transaction, and the write transaction was open at the read. The record
    /// carries the transaction of its assignment with the level (`ReadIsolation::assigned_in`): a var parameter is the same
    /// record, and Copy, a by-value copy that keeps the level, GetTable and SetTable move both, so none of them makes an
    /// isolation of an ended transaction count as new. A read through a RecordRef counts as a RecordRef lock instead.
    in_open_tx: bool,
}

impl Session {
    /// Notes the database read `method` of `rec` that just ended with `result`, when the record reads under RepeatableRead or
    /// UpdLock (`record_op_unprofiled` calls this after every record method), or a `FindSet(true)` without such a level
    /// ([`ForUpdateRead`]).
    #[inline]
    pub(crate) fn note_locking_read(
        &mut self,
        method: RecordOp,
        rec: &Rec,
        args: &[Value],
        result: &Result<Value, Signal>,
    ) {
        if self.tx.none_test.is_some() {
            self.note_lock_in_none_test(method, rec, args);
        }
        if matches!(
            rec.borrow().read_isolation.assigned(),
            ISOLATION_REPEATABLE_READ | ISOLATION_UPDLOCK
        ) {
            self.note_locking_read_cold(method, rec, args, result);
        } else if method == RecordOp::FindSet && matches!(args.first(), Some(Value::Boolean(true))) {
            self.note_for_update_read(rec, args);
        }
    }

    fn note_for_update_read(&mut self, rec: &Rec, args: &[Value]) {
        let r = rec.borrow();
        if r.temporary {
            return;
        }
        // Each argument list a cell has.
        let measured_args = matches!(
            args,
            [Value::Boolean(true)]
                | [Value::Boolean(true), Value::Boolean(true)]
                | [Value::Boolean(true), Value::Boolean(false)]
        );
        let measured = measured_args && !self.through_recordref && !r.marked_only && r.read_isolation.assigned() == 0;
        let read = match measured {
            true => ForUpdateRead::Measured(r.company.clone()),
            false => ForUpdateRead::Unmeasured,
        };
        let noted = &mut self.tx.open.locks.find_for_updates;
        if !noted.contains(&read) {
            noted.push(read);
        }
    }

    #[cold]
    #[inline(never)]
    fn note_locking_read_cold(&mut self, method: RecordOp, rec: &Rec, args: &[Value], result: &Result<Value, Signal>) {
        let form = match method {
            RecordOp::Get => LockingRead::Get,
            RecordOp::Find if matches!(args.first(), Some(Value::Text(w)) if w.as_str() == "-") => {
                LockingRead::FindDash
            }
            RecordOp::Find if matches!(args.first(), Some(Value::Text(w)) if w.as_str() != "=") => LockingRead::Other,
            RecordOp::Find => LockingRead::Find,
            RecordOp::FindLast => LockingRead::FindLast,
            RecordOp::FindSet => LockingRead::FindSet,
            RecordOp::FindFirst => LockingRead::FindFirst,
            RecordOp::GetBySystemId
            | RecordOp::Next
            | RecordOp::Count
            | RecordOp::IsEmpty
            | RecordOp::CalcFields
            | RecordOp::CalcSums => LockingRead::Other,
            _ => return,
        };
        let r = rec.borrow();
        if r.temporary {
            return;
        }
        let Some(t) = self.engine.tables[r.table as usize].as_ref() else {
            return;
        };
        let found = !matches!(result, Err(_) | Ok(Value::Boolean(false)));
        let names_one_row = match (form, r.filters.as_slice()) {
            (LockingRead::Get, _) => true,
            (LockingRead::FindSet | LockingRead::FindFirst | LockingRead::FindDash, [f])
                if t.keys[0] == [f.field] && !r.marked_only =>
            {
                matches!(&f.expr, FilterExpr::Range(Some(a), Some(b))
                    if same_key(std::slice::from_ref(a), std::slice::from_ref(b)))
            }
            _ => false,
        };
        let key = (found && names_one_row).then(|| t.primary_key(&r.fields));
        let note = LockingReadNote {
            table: r.table,
            company: r.company.clone(),
            level: r.read_isolation.assigned(),
            form,
            key,
            asked: (form == LockingRead::Get).then(|| args.to_vec()),
            unfiltered: r.filters.is_empty() && !r.marked_only,
            marked_only: r.marked_only,
            found,
            for_update: form == LockingRead::FindSet && matches!(args, [Value::Boolean(true)]),
            counter: self.store.change_counter(),
            in_open_tx: self.tx.open.locks.lock_tx && r.read_isolation.assigned_in(self.tx.ended),
        };
        drop(r);
        self.tx.open.locks.locking_reads.push(note);
    }

    /// Whether the locking reads of the open transaction change nothing for a `write` through the stale own-write buffer of
    /// origin `o` on the row `pk` of `t`, which has no row contact. A shape the pinned corpus has (`pinned_shape`) passes
    /// clean; any other made of measured reads runs under `stale-buffer-beside-locking-reads`.
    pub(super) fn locking_reads_change_nothing(
        &self,
        t: &TableDef,
        company: &Option<String>,
        pk: &[Value],
        o: RowOrigin,
        write: StaleWrite,
    ) -> bool {
        self.pinned_shape(t, company, pk, o, write) || self.assume_measured_locking_reads(t, company, pk)
    }

    /// Whether every locking ReadIsolation since the last Commit, on a buffer of `company` on the row `pk` of `t`, is a
    /// read of a measured kind: every table so locked was read, no RecordRef lock, and no LockTable in another company and
    /// no `FindSet(true)` but a measured one of `company` ([`ForUpdateRead`]) beside them. When it is, the path runs under
    /// `stale-buffer-beside-locking-reads`.
    pub(super) fn assume_measured_locking_reads(&self, t: &TableDef, company: &Option<String>, pk: &[Value]) -> bool {
        let locks = &self.tx.open.locks;
        let measured = !locks.locking_reads.is_empty()
            && locks.recordref_locks.is_empty()
            && (locks.find_for_updates.iter()).all(|f| matches!(f, ForUpdateRead::Measured(c) if c == company))
            && self.tx.open.locked_tables.iter().all(|l| l.company == *company)
            && locks
                .isolation_lock_tables
                .iter()
                .all(|(ob, c)| (locks.locking_reads.iter()).any(|r| r.table == *ob && r.company == *c))
            && (locks.locking_reads.iter())
                .all(|r| r.company == *company && r.in_open_tx && measured_step(r, r.table == t.object, pk));
        if measured {
            assume(Assumption::StaleBufferBesideLockingReads);
        }
        measured
    }

    /// The shapes the pinned corpus has (record/crud/CodeunitRunTableNoWrites.al, "CRT Stale ReadIsolation Tests" and "CRT
    /// Stale Other Row Tests"): one database read, the locking one, after every write; no LockTable; `Modify()` two Commits
    /// after the buffer's write with no write before the read, or `Modify(true)` one Commit after it, with or without the
    /// Insert and Modify of one other row before the read. The result is the rule's.
    fn pinned_shape(
        &self,
        t: &TableDef,
        company: &Option<String>,
        pk: &[Value],
        o: RowOrigin,
        write: StaleWrite,
    ) -> bool {
        let tx = &self.tx;
        let [read] = tx.open.locks.locking_reads.as_slice() else {
            return false;
        };
        let lock_of_the_read = matches!(tx.open.locks.isolation_lock_tables.as_slice(), [(ob, c)] if *ob == read.table && *c == read.company);
        if tx.open.locks.db_reads != 1
            || !read.found
            || read.counter != self.store.change_counter()
            || !lock_of_the_read
            || !tx.open.locked_tables.is_empty()
        {
            return false;
        }
        let mine = |table: u32, c: &Option<String>| table == t.object && c == company;
        let other_row = match tx.open.writes.as_slice() {
            [] => None,
            [i, m]
                if i.kind == TxWriteKind::Insert
                    && m.kind == TxWriteKind::Modify
                    && mine(i.table, &i.company)
                    && mine(m.table, &m.company)
                    && same_key(&i.pk, &m.pk)
                    && !same_key(&i.pk, pk) =>
            {
                Some(&i.pk)
            }
            _ => return false,
        };
        let another_row = |k: &[Value]| !same_key(k, pk) && other_row.is_none_or(|w| !same_key(k, w));
        let own_table = mine(read.table, &read.company);
        let read_of = match (read.form, read.asked.as_ref().or(read.key.as_ref())) {
            (LockingRead::Get, Some(k)) if own_table && same_key(k, pk) => PinnedRead::GetOwnRow,
            (LockingRead::Get, Some(k)) if own_table && another_row(k) => PinnedRead::GetOtherRow,
            (LockingRead::FindSet, Some(k)) if own_table && another_row(k) => PinnedRead::FindSetOtherRow,
            (LockingRead::FindFirst, None) if !own_table && read.unfiltered => PinnedRead::FindFirstOtherTable,
            _ => return false,
        };
        let Some(commits) = self.commits.checked_sub(o.commits) else {
            return false;
        };
        let updlock = read.level == ISOLATION_UPDLOCK;
        match (write, commits, other_row.is_some()) {
            (StaleWrite::Modify { run_trigger: false }, 2, false) => match read_of {
                PinnedRead::GetOtherRow => true,
                PinnedRead::FindSetOtherRow => updlock,
                _ => false,
            },
            (StaleWrite::Modify { run_trigger: true }, 1, written) => match read_of {
                PinnedRead::FindFirstOtherTable | PinnedRead::GetOtherRow => updlock,
                PinnedRead::GetOwnRow => updlock || written,
                _ => false,
            },
            _ => false,
        }
    }
}

/// The reads of [`Session::pinned_shape`].
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum PinnedRead {
    /// `Get` of the buffer's row.
    GetOwnRow,
    /// `Get` of another row of the buffer's table that the open transaction did not write.
    GetOtherRow,
    /// `FindSet` with `SetRange` on the primary key to such another row.
    FindSetOtherRow,
    /// `FindFirst` of another table, without a filter.
    FindFirstOtherTable,
}

/// Whether a locking read is of a kind BC was measured with, `own` being a read of the buffer's table: it found a row,
/// without MarkedOnly.
fn measured_step(r: &LockingReadNote, own: bool, pk: &[Value]) -> bool {
    if !r.found || r.marked_only {
        return false;
    }
    let updlock = r.level == ISOLATION_UPDLOCK;
    let other_row = r.key.as_deref().is_some_and(|k| !same_key(k, pk));
    match (r.form, own) {
        // Both levels, the buffer's own row included (corpus PR 2938 `rs`; corpus PR 2995 `OwnRow_*`: RepeatableRead, and
        // by RecordId, in lower case or with a short key); `ro`, `kg` and "CRT Stale Lock Elsewhere Tests" GetByKey under UpdLock, and "CRT Stale
        // ReadIsolation Tests" OwnModify_RepeatableRead_GetOtherRow.
        (LockingRead::Get, true) => true,
        (LockingRead::Get, false) => updlock,
        // `kr`, FilteredFind, `kp`: the other table, at both levels.
        (LockingRead::FindFirst, false) => true,
        // `kn`, and corpus:"LT WB P4 Stale Buffer" for Find.
        (LockingRead::FindLast | LockingRead::Find, false) => updlock,
        // Find('-') (corpus PR 3019 StaleFindSetForms.Codeunit.al `dm`), and FindSet(true) (`ds`).
        (LockingRead::FindDash, false) => updlock,
        (LockingRead::FindSet, false) => updlock && r.for_update,
        // The own table, filtered to another row by its key: FindSet (the pinned cell) and Find('-') (`rdm`).
        (LockingRead::FindSet | LockingRead::FindDash, true) => updlock && other_row,
        _ => false,
    }
}
