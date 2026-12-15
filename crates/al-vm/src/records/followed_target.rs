//! A Modify after a failed guarded Insert whose target row was sent in one insert batch with a later row (al-runner issue 10598).
//! Entry: `Session::followed_target`, asked first by `version_entry.rs` `version_after_table_write`. Which rows those are is
//! known to `insert_buffer.rs` alone (`FollowedBatch`).
//!
//! With a buffer whose row version is below the target's the rule is, in this order:
//! 1. the transaction of the Modify holds a LockTable of the table: written, wherever the source row was read (M11, M14, M16)
//!    and by whatever variable (M18, M19). A Commit ends the lock, also for a source row read under it (M12, M15, M17);
//! 2. the target was sent in one batch with a later row, and not modified since: DB:RecordChanged, whatever was written before
//!    the source row was read;
//! 3. otherwise the rule of `version_entry.rs`, also for step 1 when the target is no such row.
//!
//! Corpus PRs 2275 and 2285 (aldevtools/BusinessCentral.AL.Language.Tests, open; record/crud/FailedInsertTargetNotLast.al and
//! FailedInsertTargetNotLastLock.al, "the cells") measure it on BC 27.5, 28.5 and 29.0. Served is what a cell has, through the assumption
//! `failed-insert-target-batched`; every other Modify whose target is such a row refuses.

use super::insert_buffer::FollowedBatch;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::value::{TableWritten, VersionHow, VersionVia};

/// The most Commits (L3) and writes of the table (D4 to D8, L1) after the batch was sent in a cell that raises.
const COMMITS_AFTER: u64 = 2;
const WRITES_AFTER: u64 = 1;

impl Session {
    /// The Modify of `rec` after a failed Insert, with the row version `mine` below `theirs`, the stored row's. `Ok(false)`: the
    /// target is no followed row, the rule of `version_after_table_write` decides. `Ok(true)`: written. An error: raised, or
    /// refused.
    pub(crate) fn followed_target(&mut self, t: &TableDef, rec: &Rec, mine: i64, theirs: i64) -> Result<bool, Signal> {
        let company = rec.borrow().company.clone();
        let Some(target) = self.tx.followed.of(t.object, &company, theirs) else {
            return Ok(false);
        };
        // The buffer of an Insert of the same batch shows the version of the batch's last row after the send
        // (session-system/row-version-writes/RowVersionBulkFlush.al:26 of corpus PR 1831), so on BC it is not below the target's.
        if mine >= target.first && own_insert_buffer(rec, mine) {
            return Ok(false);
        }
        let shape = self.copy_of_a_cell(t, rec, mine)? && self.stale_writes_noted();
        if shape && self.raises_as_a_cell(t, rec, &target) {
            assume(Assumption::FailedInsertTargetBatched);
            return Err(Self::row_just_updated());
        }
        if shape && self.written_under_a_lock(t, rec, &target) {
            assume(Assumption::FailedInsertTargetBatched);
            return Ok(true);
        }
        unsupported(format!(
            "Modify after a failed Insert of a {} buffer older than the row, which was inserted in one batch with a later row, in a shape no test measures",
            t.name
        ))
    }

    /// What every cell with a read buffer has: the source row read by Get or FindSet into another variable, taken by `:=`, its
    /// key moved, one failed Insert, TransferFields, and a Modify whose result is not used, in the test that read the row, with
    /// no rollback. The table has one key and no trigger or subscriber of its Insert and Modify.
    pub(crate) fn copy_of_a_cell(&mut self, t: &TableDef, rec: &Rec, mine: i64) -> Result<bool, Signal> {
        let held = {
            let r = rec.borrow();
            let Some(h) = r.version_entry.0.as_ref().filter(|h| h.source.version == mine) else {
                return Ok(false);
            };
            let source = &h.source;
            matches!(source.how, VersionHow::Get | VersionHow::FindSet)
                && (h.via, h.carried_from) == (VersionVia::Assigned, Some(VersionVia::Own))
                && (h.failed_inserts, h.failed_insert_before_copy) == (1, false)
                && (h.fields_replaced, h.deleted) == (true, false)
                && (source.company.is_none(), r.company.is_none()) == (true, true)
                && (source.tests, source.rollbacks) == (self.pages.test_methods_started, self.rollbacks)
                && !same_key(&source.key, &t.primary_key(&r.fields))
                && r.load.list.request().is_none()
                // The source row was read in full: `:=` hands on the buffer of a read with SetLoadFields, not its list.
                && r.load.buffer.as_ref().is_none_or(|b| b.fetched.0.is_none())
        };
        let called = (self.ret_used, self.through_recordref, self.tx.rolled_back) == (false, false, false);
        let plain_table = t.keys.len() == 1
            && ["OnDelete", "OnRename"]
                .iter()
                .all(|n| self.table_trigger(t, n).is_none());
        Ok(held && called && plain_table && !self.write_hooks(t)?)
    }

    /// The cells that raise: A3 to D8, E1 to E3, F3, G1, G3, H2, I1, I3, I6, I7, K2, K3, L1, L3, M5 to M7, M12, M15, M17 and N3. The
    /// transaction of the Modify holds no lock.
    fn raises_as_a_cell(&self, t: &TableDef, rec: &Rec, target: &FollowedBatch) -> bool {
        let [_, unmeasured, of_table] = self.tx.write_counts.now(t.object, &None);
        let before = rec.borrow().version_entry.0.as_ref().map(|h| h.source.table_written);
        target.measured
            && matches!(before, Some(TableWritten::No | TableWritten::Written))
            && self.commits - target.commits <= COMMITS_AFTER
            && of_table - target.writes[2] <= WRITES_AFTER
            && unmeasured == target.writes[1]
            && self.no_lock()
    }

    /// The cells that are written though the target is a followed row: M4, M10, M11, M13, M14, M16 and M18 to M20. The
    /// transaction's only lock is a LockTable of the table, before or after the FindSet of the source row; after the send came at
    /// most one Commit, before that read.
    fn written_under_a_lock(&self, t: &TableDef, rec: &Rec, target: &FollowedBatch) -> bool {
        target.measured
            && self.commits - target.commits <= 1
            && target.writes == self.tx.write_counts.now(t.object, &None)
            && self.one_lock_table() == Some(&(t.object, None))
            && self.findset_just_before(t, rec, TableWritten::Written)
    }

    /// Whether `rec`'s version came from a FindSet with only reads after it, when the open transaction had `before` of the table.
    fn findset_just_before(&self, t: &TableDef, rec: &Rec, before: TableWritten) -> bool {
        let now = self.tx.write_counts.now(t.object, &None);
        let r = rec.borrow();
        (r.version_entry.0.as_ref()).is_some_and(|h| {
            let s = &h.source;
            (s.how, s.table_written, s.commits, s.writes) == (VersionHow::FindSet, before, self.commits, now)
        })
    }

    /// A Modify(true) after a failed Insert through a FindSet buffer of a committed row: the cells with a Commit before the read
    /// (I1, I2, I5, L1 to L3, M12 and, with a lock and a followed target, M13), where nothing but reads came after the source row
    /// was read. `versions`: the buffer's, the stored row's. `version_after_table_write` then decides.
    pub(crate) fn committed_find_of_a_cell(
        &mut self,
        t: &TableDef,
        rec: &Rec,
        (mine, theirs): (i64, i64),
    ) -> Result<bool, Signal> {
        if !self.copy_of_a_cell(t, rec, mine)? {
            return Ok(false);
        }
        let cell = if self.one_lock_table() == Some(&(t.object, None)) {
            self.tx.followed.of(t.object, &None, theirs).is_some()
                && self.findset_just_before(t, rec, TableWritten::Written)
        } else {
            self.no_lock()
                && [TableWritten::No, TableWritten::Written]
                    .iter()
                    .any(|w| self.findset_just_before(t, rec, *w))
        };
        if cell {
            assume(Assumption::FailedInsertTargetBatched);
        }
        Ok(cell)
    }
}

/// Whether `rec` holds the version of its own Insert.
fn own_insert_buffer(rec: &Rec, mine: i64) -> bool {
    let r = rec.borrow();
    let held = r.version_entry.0.as_ref().filter(|h| h.source.version == mine);
    held.is_some_and(|h| (h.source.how, h.via) == (VersionHow::OwnInsert, VersionVia::Own))
}
