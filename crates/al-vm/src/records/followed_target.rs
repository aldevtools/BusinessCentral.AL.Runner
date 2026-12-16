//! A Modify after a failed guarded Insert whose target row was sent in one insert batch with a later row (al-runner issue 10598).
//! Entry: `Session::followed_target`, asked first by `version_entry.rs` `version_after_table_write`. Which rows those are is
//! known to `insert_buffer.rs` alone (`FollowedBatch`).
//!
//! The target is the row that has the buffer's key at the Modify. With a buffer whose row version is below the target's the rule is, in
//! this order:
//! 1. the transaction holds a LockTable of the table in the session's company at the Modify: written. A Commit ends the lock;
//! 2. the target was sent in one batch with a later row, and not changed since: DB:RecordChanged. A ModifyAll that BC runs as one
//!    statement and a Modify that changes nothing are no change; a Modify, a Rename and a trigger's Modify are one;
//! 3. otherwise the rule of `version_entry.rs`, also for step 1 when the target is no such row.
//!
//! How the version came to the buffer, how many Inserts failed before and what ran since the failure does not matter. Corpus PRs 2275, 2285,
//! 2293, 2314, 2315, 2316 and 2325 (aldevtools/BusinessCentral.AL.Language.Tests, open; record/crud/FailedInsert*.al, "the cells") measure
//! it. The rule is served through the assumption `failed-insert-target-batched`, but for the shapes that [`Unserved`] lists.

use super::insert_buffer::FollowedBatch;
use super::*;
use crate::state::UnpinnedLock;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::failed_insert::FailedInsert;
use al_builtins::value::{HeldVersion, VersionHow, VersionVia};
use al_data::Store;

/// Every shape that refuses: no cell has it, and it could change the answer for the reason given.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum Unserved {
    // BC may not have sent the rows as the batch that the queue here sends.
    /// The platform's own Insert may end the batch or be a row of it.
    PlatformInsert,
    /// A read of SystemRowVersion by the variable sends the waiting rows (corpus PR 1831); one by a FieldRef may not.
    VersionRead,
    // The target may not be as it was sent.
    /// A ModifyAll row by row, or the Rename of a row that the target relates to, may count as a change of the target, or not.
    TargetRewritten,
    /// A trigger or subscriber of the Modify changed the target, and no cell has the buffer or the kind of change.
    TriggerChange,
    /// What BC holds of the batches of an earlier session is not known. A test cannot show it.
    EarlierSession,
    // The buffer is not one of the cells.
    /// A RecordRef read the source row.
    Source,
    /// The buffer's own write may have sent or changed rows.
    OwnWrite,
    /// The buffer has the rows of another company.
    OtherCompany,
    /// With the source row's own key the target is that row, rewritten since.
    KeyKept,
    // The lock or the table is not one of the cells.
    /// Whether such a lock lets the Modify through is not known.
    OtherLock,
    /// The global trigger may change how BC sends the rows.
    GlobalTrigger,
}

impl Unserved {
    fn text(self) -> &'static str {
        match self {
            Unserved::PlatformInsert => "with an Insert of the platform while the batch waited",
            Unserved::VersionRead => "with a read of SystemRowVersion through a FieldRef while the batch waited",
            Unserved::TargetRewritten => {
                "after a ModifyAll that runs triggers or subscribers, or a Rename of a related row, rewrote the row"
            }
            Unserved::TriggerChange => "which a trigger of this Modify changed in a shape that no test has",
            Unserved::EarlierSession => "with a row from before the session",
            Unserved::Source => "through a buffer whose row a RecordRef read",
            Unserved::OwnWrite => "through a buffer that the variable wrote itself",
            Unserved::OtherCompany => "through a buffer of another company",
            Unserved::KeyKept => "with the key of the row that was read",
            Unserved::OtherLock => "under a locking ReadIsolation of a RecordRef or another lock that no test measures",
            Unserved::GlobalTrigger => "with a global trigger",
        }
    }
}

impl Session {
    /// The Modify of `rec` after its failed Insert `failed`, with a row version below `theirs`, the version that the stored row had
    /// before the triggers of the Modify ran. `Ok(false)`: the target is no followed row, or no read or write of the buffer gave it its
    /// version; the rule of `version_after_table_write` decides. `Ok(true)`: written. An error: raised, or refused.
    pub(crate) fn followed_target(
        &mut self,
        t: &TableDef,
        rec: &Rec,
        failed: &FailedInsert,
        theirs: i64,
    ) -> Result<bool, Signal> {
        let company = rec.borrow().company.clone();
        let Some(target) = self.tx.followed.of(t.object, &company, theirs) else {
            return Ok(false);
        };
        let Some(held) = held_version(rec, failed.version) else {
            return Ok(false);
        };
        // The buffer of an Insert of the same batch shows the version of the batch's last row after the send
        // (session-system/row-version-writes/RowVersionBulkFlush.al:26 of corpus PR 1831), so on BC it is not below the target's.
        // With a doubt it is not certain that it was one batch.
        let own_insert = (held.source.how, held.via) == (VersionHow::OwnInsert, VersionVia::Own);
        if target.doubt.is_none() && failed.version >= target.first && own_insert {
            return Ok(false);
        }
        let now = self.stored_row_version(t, rec)?;
        let why = if now == Some(theirs) {
            self.unserved(t, rec, &held, &target)?
        } else if self.written_after_trigger_change(t, rec, &held, now)? {
            assume(Assumption::FailedInsertTargetBatched);
            return Ok(true);
        } else {
            Some(Unserved::TriggerChange)
        };
        if let Some(why) = why {
            return unsupported(format!(
                "Modify after a failed Insert of a {} buffer older than the row, which was inserted in one batch with a later row, {} (not measured)",
                t.name,
                why.text()
            ));
        }
        assume(Assumption::FailedInsertTargetBatched);
        if self.holds_lock_table(t) {
            return Ok(true);
        }
        Err(Self::row_just_updated())
    }

    /// Whether the Modify of `rec` is written after its own trigger or subscriber gave the target the version `now` (`None`: it has no
    /// row any more). Measured for a Modify of the target and a source row read after the first Insert (T6 of corpus PR 2314, E6 and E12
    /// of corpus PR 2325). A change that leaves the row followed (`FollowedTable::rewritten`) is another one.
    fn written_after_trigger_change(
        &mut self,
        t: &TableDef,
        rec: &Rec,
        held: &HeldVersion,
        now: Option<i64>,
    ) -> Result<bool, Signal> {
        let (company, key) = {
            let r = rec.borrow();
            (r.company.clone(), t.primary_key(&r.fields))
        };
        let modified = now.is_some_and(|now| self.tx.followed.of(t.object, &company, now).is_none());
        let read = matches!(held.source.how, VersionHow::Get | VersionHow::Find);
        let moved = !same_key(&held.source.key, &key);
        Ok(modified && read && moved && self.measured_after_table_write(t, held, moved, &company)?)
    }

    /// Whether a Modify(true) after a failed Insert through a Find buffer of a committed row goes on to
    /// `version_after_table_write`: with a followed target, and with one that was the last row of its batch when the table has no
    /// triggers, the transaction holds no lock, and nothing was written or committed between the read and the failed Insert (I2,
    /// I5, L2). `theirs`: the stored row's version.
    pub(crate) fn serves_committed_find(
        &mut self,
        t: &TableDef,
        rec: &Rec,
        failed: &FailedInsert,
        theirs: i64,
    ) -> Result<bool, Signal> {
        let company = rec.borrow().company.clone();
        let Some(target) = self.tx.followed.batch(t.object, &company, theirs) else {
            return Ok(false);
        };
        let Some(held) = held_version(rec, failed.version) else {
            return Ok(false);
        };
        let last = theirs == target.last;
        let at_read = (held.source.commits, held.source.writes[0]);
        if last && (self.holds_lock_table(t) || at_read != (failed.commits, failed.writes) || self.write_hooks(t)?) {
            return Ok(false);
        }
        if self.unserved(t, rec, &held, &target)?.is_some() {
            return Ok(false);
        }
        if last {
            assume(Assumption::FailedInsertTargetBatched);
        }
        Ok(true)
    }

    /// Whether the open transaction holds a LockTable of `t` in the session's company, through a Record or a RecordRef (F2 of corpus PR
    /// 2315). One of another table or in another company does not count (Z5, Z5b, Z6, Z6b and Z6r of corpus PR 2325).
    fn holds_lock_table(&self, t: &TableDef) -> bool {
        (self.tx.open.locked_tables.iter()).any(|l| l.table == t.object && l.company.is_none())
    }

    /// The row version of the stored row that has the key of `rec`, `None` without one.
    fn stored_row_version(&self, t: &TableDef, rec: &Rec) -> Result<Option<i64>, Signal> {
        let cx = self.cx_for(rec, t)?;
        let key = Self::sql_key(rec, t, &rec.borrow().fields);
        let row = (self.store.get(&cx, t, &key)).map_err(|e| Signal::unsupported(format!("{e}")))?;
        Ok(row.map(|row| crate::version_entry::row_version(t, &row)))
    }

    /// Why the Modify of `rec`, whose row version `held` describes, is not served, with a target of the batch `target`.
    fn unserved(
        &mut self,
        t: &TableDef,
        rec: &Rec,
        held: &HeldVersion,
        target: &FollowedBatch,
    ) -> Result<Option<Unserved>, Signal> {
        if target.doubt.is_some() {
            return Ok(target.doubt);
        }
        let (company, key) = {
            let r = rec.borrow();
            (r.company.clone(), t.primary_key(&r.fields))
        };
        let source = &held.source;
        let read = matches!(
            source.how,
            VersionHow::Get | VersionHow::Find | VersionHow::GetBySystemId
        );
        let other_lock = matches!(self.tx.open.locks.lock_unpinned, Some(UnpinnedLock::Other(_)));
        let checks = [
            (source.how == VersionHow::OtherRead, Unserved::Source),
            (!read || held.deleted, Unserved::OwnWrite),
            (source.company.is_some() || company.is_some(), Unserved::OtherCompany),
            (same_key(&source.key, &key), Unserved::KeyKept),
            (other_lock && !self.holds_lock_table(t), Unserved::OtherLock),
            (self.global_write_trigger(t)?, Unserved::GlobalTrigger),
        ];
        Ok(checks.into_iter().find_map(|(unserved, why)| unserved.then_some(why)))
    }
}

/// What `rec` holds of the row version `mine`, when a read or write of the buffer, or of the one it was copied from, gave it.
fn held_version(rec: &Rec, mine: i64) -> Option<HeldVersion> {
    let r = rec.borrow();
    (r.version_entry.0.clone()).filter(|h| h.source.version == mine)
}
