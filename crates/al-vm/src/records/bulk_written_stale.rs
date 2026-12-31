//! A Modify or Delete through a buffer older than its row, where a ModifyAll or DeleteAll of the table decides (al-runner
//! issues 12659 and 12662). One rule over four facts, each stored where it arises:
//! - held: the buffer's version was uncommitted when it got it (`RowOrigin::own_write`), or a Get under a lock gave it
//!   (`RowOrigin::locked`: LockTable or the variable's own UpdLock; any other ReadIsolation lock has no cell). Copies and
//!   a Commit keep it.
//! - the open transaction has the table: it wrote a row of it, locked it with LockTable, or ran a one-statement ModifyAll or
//!   DeleteAll over it, also one that matched no row.
//! - the row's last write was a one-statement ModifyAll: its row version is in `TxState::set_versions`.
//! - LockTable is in effect on the table now.
//!
//! | last write of the row | buffer | answer |
//! |---|---|---|
//! | one-statement ModifyAll | not held; or held, a Modify, no LockTable now | "Sorry, we just updated this page" |
//! | any other, or held | held, the transaction has the table | writes |
//! | any other, or held | else | DB:RecordChanged |
//!
//! corpus PR 3137 (open), "Test Bulk Write By Row".
//!
//! Entry points: `Session::bulk_stale_verdict`, asked by `stale_verdict`; `Session::note_set_versions`, by `ModifyAll`.

use super::*;
use crate::state::TxWriteKind;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::record_op::RecordOp;
use al_builtins::value::{ReadBy, RowOrigin};

/// The buffer and the stored row a write meets: `mine` is the buffer's row version, `theirs` the stored one, `committed` the
/// one the last Commit left (`None`: the open transaction inserted the row).
pub(super) struct StaleRow<'a> {
    pub(super) company: &'a Option<String>,
    pub(super) mine: i64,
    pub(super) theirs: i64,
    pub(super) committed: Option<i64>,
    pub(super) origin: Option<RowOrigin>,
}

impl Session {
    /// A one-statement ModifyAll handed out the row versions above `before`.
    pub(crate) fn note_set_versions(&mut self, before: i64) {
        if self.next_row_version > before {
            self.tx.set_versions.push((before + 1, self.next_row_version));
        }
    }

    /// Whether a one-statement ModifyAll handed out the row version `v`. The ranges are in ascending order.
    pub(super) fn set_version(&self, v: i64) -> bool {
        let ranges = &self.tx.set_versions;
        let at = ranges.partition_point(|(_, last)| *last < v);
        ranges.get(at).is_some_and(|(first, _)| *first <= v)
    }

    /// The rule's answer for `write` through the buffer of `row` (module comment). `None`, the caller's own answer: no bulk
    /// write is involved, or the shape has no cell (a buffer from a Find, a version another variable's Modify wrote before the
    /// Get, a failed Insert, a rollback, a route not known).
    pub(super) fn bulk_stale_verdict(
        &self,
        t: &TableDef,
        rec: &Rec,
        row: &StaleRow<'_>,
        write: StaleWrite,
    ) -> Result<Option<StaleVerdict>, Signal> {
        let Some(o) = row.origin.filter(|o| o.version == row.mine) else {
            return Ok(None);
        };
        let modified_by_other =
            o.read_in_write_tx && !o.own_modified && o.commits == self.commits && row.committed.is_some();
        if row.mine >= row.theirs
            || o.from_find
            || o.lock_only
            || !matches!(o.read_by, ReadBy::NoRead | ReadBy::Get)
            || modified_by_other
            || self.tx.rolled_back
            || !self.stale_writes_noted()
            || (rec.borrow().failed_insert.as_ref()).is_some_and(|f| f.version == row.mine)
        {
            return Ok(None);
        }
        let by_set = self.set_version(row.theirs);
        // Beside a RecordRef lock of the open transaction the cells have one shape: the Get under it, then a ModifyAll over the
        // buffer's row (corpus-pr3137:"Test Bulk Write Held Buffer"/RecordRefLock_Modify_Plain_Writes).
        if !self.tx.open.locks.recordref_locks.is_empty() && !(by_set && o.locked == Some(true)) {
            return Ok(None);
        }
        let Some((bulk, written)) = self.bulk_and_written(t, row.company) else {
            return Ok(None);
        };
        if !by_set && !bulk {
            return Ok(None);
        }
        let held = match o.locked {
            _ if o.own_write => true,
            Some(locked) => locked,
            None => return Ok(None),
        };
        let locked_now = self.tx.open.table_lock_is_contact(t.object, row.company);
        // Without a later version from the last Commit the caller writes, so a write needs no answer from here.
        let left_behind = row.committed.is_some_and(|c| row.mine < c);
        let (delete, method, run_trigger) = match write {
            StaleWrite::Modify { run_trigger } => (false, RecordOp::ModifyAll, run_trigger),
            StaleWrite::Delete { run_trigger } => (true, RecordOp::DeleteAll, run_trigger),
        };
        // The events and triggers of the write run before either error. `refuse_stale_modify` does that for the Modify that
        // raises DB:RecordChanged; for the others, where there is code to run, the caller's answer stays.
        let runs_code = self.bulk_route_known(t, method, run_trigger) != Some(false);
        if by_set && !(held && (delete || locked_now)) {
            if runs_code {
                return Ok(None);
            }
            assume(Assumption::BulkWriteRouteStaleBuffer);
            return Err(Self::row_just_updated());
        }
        let writes = held && (written || locked_now);
        if !left_behind && (writes || (delete && runs_code)) {
            return Ok(None);
        }
        assume(Assumption::BulkWriteRouteStaleBuffer);
        Ok(Some(if writes {
            StaleVerdict::Written
        } else {
            StaleVerdict::Refused
        }))
    }

    /// Whether the open transaction ran a ModifyAll or DeleteAll of `t`, and whether it wrote the table: a row of it, or a bulk
    /// write as one statement. `None`: the route of one that matched no row is not known.
    fn bulk_and_written(&self, t: &TableDef, company: &Option<String>) -> Option<(bool, bool)> {
        let (mut bulk, mut written) = (false, false);
        for w in &self.tx.open.writes {
            if w.table != t.object || w.company != *company {
                continue;
            }
            let method = match w.kind {
                TxWriteKind::ModifyAll => RecordOp::ModifyAll,
                TxWriteKind::DeleteAll => RecordOp::DeleteAll,
                _ => {
                    written = true;
                    continue;
                }
            };
            bulk = true;
            written |= w.bulk?.counter != w.before || !self.bulk_route_known(t, method, w.by?.run_trigger)?;
        }
        Some((bulk, written))
    }
}
