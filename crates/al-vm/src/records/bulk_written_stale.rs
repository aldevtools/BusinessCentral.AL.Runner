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
//! The rule answers only where its cells are: no other write in the log that concerns the row (`NoCell::Other`), and no
//! ReadIsolation lock of another variable and no other unpinned lock (`locks_on_row`). The writing variable's own
//! ReadIsolation, set after the Get, decides nothing at any level: a local BC of the 28 series answered each level like no
//! level, on both ModifyAll routes (standalone app, neighbor rows `BWS OwnLevel Tests`; the corpus cases are not pushed).
//!
//! | last write of the row | buffer | answer |
//! |---|---|---|
//! | one-statement ModifyAll | not held; or held, a Modify, no LockTable now | "Sorry, we just updated this page" |
//! | any other, or held | held, the transaction has the table | writes |
//! | any other, or held | else | DB:RecordChanged |
//!
//! corpus PR 3137 (open), "Test Bulk Write By Row".
//!
//! Entry points: `Session::bulk_stale_verdict`, asked by `stale_verdict`; `Session::note_set_versions`, by `ModifyAll`;
//! `IsolationHolders`, noted by `TxLocks::note_isolation_lock`.

use super::delete_all_media::media_fields;
use super::stale_rule::NoCell;
use super::*;
use crate::state::{TxWriteKind, UnpinnedLock};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::record_op::RecordOp;
use al_builtins::value::{ReadBy, RecordState, RowOrigin};

/// Which record variable took each ReadIsolation lock of `TxLocks::isolation_lock_tables`, by table and company; no holder
/// once a second variable took it. The `Weak` keeps a dropped variable's address from being reused.
#[derive(Default)]
pub(crate) struct IsolationHolders(Vec<(u32, Option<String>, Option<Holder>)>);

type Holder = std::rc::Weak<std::cell::RefCell<RecordState>>;

impl IsolationHolders {
    pub(crate) fn note(&mut self, table: u32, company: &Option<String>, rec: &Rec) {
        let same = |h: &Holder| h.as_ptr() == std::rc::Rc::as_ptr(rec);
        match self.0.iter_mut().find(|(t, c, _)| *t == table && c == company) {
            Some((_, _, holder)) => {
                if !holder.as_ref().is_some_and(same) {
                    *holder = None;
                }
            }
            None => self.0.push((table, company.clone(), Some(std::rc::Rc::downgrade(rec)))),
        }
    }

    /// Whether no variable but `rec` holds a ReadIsolation lock of the table.
    fn none_but(&self, table: u32, company: &Option<String>, rec: &Rec) -> bool {
        let of_table = self.0.iter().find(|(t, c, _)| *t == table && c == company);
        of_table.is_none_or(|(_, _, h)| h.as_ref().is_some_and(|h| h.as_ptr() == std::rc::Rc::as_ptr(rec)))
    }
}

/// The buffer and the stored row a write meets: `mine` is the buffer's row version, `theirs` the stored one, `committed` the
/// one the last Commit left (`None`: the open transaction inserted the row).
pub(super) struct StaleRow<'a> {
    pub(super) company: &'a Option<String>,
    pub(super) pk: &'a [Value],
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

    /// Which locks hold the row now, for the writing variable `rec`: whether LockTable is in effect. `None`, a lock no cell
    /// has: another variable's ReadIsolation UpdLock or RepeatableRead, taken before or after the Get, or another unpinned
    /// lock.
    pub(super) fn locks_on_row(&self, t: &TableDef, company: &Option<String>, rec: &Rec) -> Option<bool> {
        let locks = &self.tx.open.locks;
        let measured = matches!(
            locks.lock_unpinned,
            None | Some(UnpinnedLock::LockingRead | UnpinnedLock::RecordRefLockTable)
        );
        (measured && locks.isolation_holders.none_but(t.object, company, rec))
            .then(|| self.tx.open.table_lock_is_contact(t.object, company))
    }

    /// The rule's answer for `write` through the buffer of `row` (module comment). `None`, the caller's own answer: no bulk
    /// write is involved, or the shape has no cell (a buffer from a Find, a version another variable's Modify wrote before the
    /// Get, a failed Insert, a rollback, another write or lock on the row, a route not known).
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
            || (rec.borrow().failed_insert.as_ref()).is_some_and(|f| f.version == row.mine)
            || matches!(
                self.table_writes_known((t, row.company, row.pk), o.read_at),
                Err(NoCell::Other(_))
            )
        {
            return Ok(None);
        }
        let Some(locked_now) = self.locks_on_row(t, row.company, rec) else {
            return Ok(None);
        };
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
        // Without a later version from the last Commit the caller writes, so a write needs no answer from here.
        let left_behind = row.committed.is_some_and(|c| row.mine < c);
        let (delete, method, run_trigger) = match write {
            StaleWrite::Modify { run_trigger } => (false, RecordOp::ModifyAll, run_trigger),
            StaleWrite::Delete { run_trigger } => (true, RecordOp::DeleteAll, run_trigger),
        };
        // BC runs the events and triggers of the write before either error, and that order is not built: where there is code
        // to run, the caller's answer stays.
        let runs_code = self.bulk_route_known(t, method, run_trigger) != Some(false);
        if by_set && !(held && (delete || locked_now)) {
            if runs_code {
                return Ok(None);
            }
            assume(Assumption::BulkWriteRouteStaleBuffer);
            return Err(Self::row_just_updated());
        }
        let writes = held && (written || locked_now);
        // A buffer the last Commit did not leave behind is one the caller writes: with code to run it keeps doing so.
        if !left_behind && (writes || runs_code) {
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
    /// write as one statement. `None`: the route of one that matched no row is not known, or a DeleteAll of a table with
    /// media fields ran (no cell).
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
            if method == RecordOp::DeleteAll && media_fields(t) != (vec![], vec![]) {
                return None;
            }
            bulk = true;
            written |= w.bulk?.counter != w.before || !self.bulk_route_known(t, method, w.by?.run_trigger)?;
        }
        Some((bulk, written))
    }
}
