//! A Modify after a failed guarded Insert whose target row was sent in one insert batch with a later row (al-runner issue 10598).
//! Entry: `Session::followed_target`, asked first by `version_entry.rs` `version_after_table_write`. Which rows those are is
//! known to `insert_buffer.rs` alone (`FollowedBatch`).
//!
//! With a buffer whose row version is below the target's the rule is, in this order:
//! 1. the transaction holds a LockTable of the table in the session's company at the Modify: written. A Commit ends the lock;
//! 2. the target was sent in one batch with a later row, and not modified since: DB:RecordChanged;
//! 3. otherwise the rule of `version_entry.rs`, also for step 1 when the target is no such row.
//!
//! Corpus PRs 2275, 2285 and 2293 (aldevtools/BusinessCentral.AL.Language.Tests, open; record/crud/FailedInsertTargetNotLast.al,
//! FailedInsertTargetNotLastLock.al, FailedInsertTargetNotLastShapes.al and FailedInsertTargetNotLastKeys.al, "the cells") measure it.
//! The rule is served through the assumption `failed-insert-target-batched`, but for the shapes that [`Unserved`] lists.

use super::insert_buffer::FollowedBatch;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::failed_insert::FailedInsert;
use al_builtins::value::{VersionHow, VersionVia};

/// Every shape that refuses: no cell has it, and it could change the answer for the reason given.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum Unserved {
    // BC may not have sent the rows as the batch that the queue here sends.
    /// BC may send a row with a given SystemId on its own.
    OwnSystemId,
    /// BC may send a row that a RecordRef inserts on its own.
    InsertByRecordRef,
    /// The platform's own Insert may end the batch or be a row of it.
    PlatformInsert,
    /// The read sends the waiting rows on BC, and here it does not.
    VersionRead,
    /// The access sends the waiting rows on BC, and here it does not.
    OtherCompany,
    /// A read that finds no row, or a ModifyAll or DeleteAll that matches none, may leave the rows waiting.
    ReadFoundNothing,
    /// A read through a RecordRef may leave the rows waiting.
    SentByRecordRef,
    /// The read may have found no row, and it is not known here whether it did.
    SentByOtherRead,
    /// BC may read marked rows one by one, and no cell has a descending read. For a read that sends the batch, and for the source's.
    OtherView,
    // The target may not be as it was sent.
    /// The write may count as a change of the target, or not.
    TargetKept,
    /// What BC keeps of a batch over a rollback or between tests is not known.
    EarlierRow,
    // The buffer is not the one of the cells.
    /// The read that gave the buffer its version is not known, or one no cell has.
    Source,
    /// The buffer's own write may have sent or changed rows.
    OwnWrite,
    /// The row that BC compares with may be the one whose fields were taken.
    ForeignFields,
    /// The route may hand on another version than `:=` does.
    Route,
    /// The read was in another transaction state: another test or company, or before a rollback.
    EarlierRead,
    // The failure is not the one of the cells.
    /// The second failure may give the buffer another version than the first.
    SecondFailure,
    /// What BC keeps of the writes of a trigger whose Insert fails is not known.
    InsertTriggerWrote,
    /// The Modify reaches another row than the one that the Insert found.
    KeyChanged,
    /// With the source row's own key the target is a row deleted and inserted again.
    KeyKept,
    /// A write or Commit after the failed Insert may renew what BC holds of the row.
    StepAfterFailure,
    // The lock or the table is not the one of the cells.
    /// Whether such a lock lets the Modify through is not known.
    OtherLock,
    /// A subscriber, a table extension's trigger or the global trigger may change how BC sends the rows.
    Listeners,
    /// The writes since the read are not all known here.
    WritesUnknown,
}

impl Unserved {
    fn text(self) -> &'static str {
        match self {
            Unserved::OwnSystemId => "with a row of the batch that has a given SystemId",
            Unserved::InsertByRecordRef => "with a row of the batch that a RecordRef inserted",
            Unserved::PlatformInsert => "with an Insert of the platform while the batch waited",
            Unserved::VersionRead => "with a read of SystemRowVersion while the batch waited",
            Unserved::OtherCompany => "with an access of another company while the batch waited",
            Unserved::ReadFoundNothing => "with a read that found no row while the batch waited",
            Unserved::SentByRecordRef => "with a read through a RecordRef while the batch waited",
            Unserved::SentByOtherRead => "with a read by a FlowField, a Query or CountApprox while the batch waited",
            Unserved::OtherView => "with a read through marks or in descending order",
            Unserved::TargetKept => "after a ModifyAll, a Rename or an unchanged Modify of the row",
            Unserved::EarlierRow => "with a row from before a rollback or the test",
            Unserved::Source => "through a buffer of another read than Get or a Find method",
            Unserved::OwnWrite => "through a buffer that the variable wrote itself",
            Unserved::ForeignFields => "with the fields of another record than the one that was read",
            Unserved::Route => "through a copy other than an assignment",
            Unserved::EarlierRead => "through a buffer of another test, of another company or from before a rollback",
            Unserved::SecondFailure => "after a second failed Insert",
            Unserved::InsertTriggerWrote => "after an OnInsert trigger of the failed Insert that wrote or committed",
            Unserved::KeyChanged => "with another key than the failed Insert",
            Unserved::KeyKept => "with the key of the row that was read",
            Unserved::StepAfterFailure => "after a write or a Commit that followed the failed Insert",
            Unserved::OtherLock => "under a LockTable through a RecordRef, of another table or in another company",
            Unserved::Listeners => "with a subscriber, a table extension trigger or a global trigger",
            Unserved::WritesUnknown => "after writes that are not all noted",
        }
    }
}

impl Session {
    /// The Modify of `rec` after its failed Insert `failed`, with a row version below `theirs`, the stored row's. `Ok(false)`: the
    /// target is no followed row, the rule of `version_after_table_write` decides. `Ok(true)`: written. An error: raised, or
    /// refused.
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
        // The buffer of an Insert of the same batch shows the version of the batch's last row after the send
        // (session-system/row-version-writes/RowVersionBulkFlush.al:26 of corpus PR 1831), so on BC it is not below the target's.
        // With a doubt it is not certain that it was one batch.
        if target.doubt.is_none() && failed.version >= target.first && own_insert_buffer(rec, failed.version) {
            return Ok(false);
        }
        if let Some(why) = self.unserved(t, rec, failed, &target)? {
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

    /// Whether a Modify(true) after a failed Insert through a Find buffer of a committed row goes on to
    /// `version_after_table_write`: with a followed target, and with one that was the last row of its batch when the transaction
    /// holds no lock and nothing was written or committed between the read and the failed Insert (I2, I5, L2). `theirs`: the stored row's version.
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
        let last = theirs == target.last;
        if (last && (self.holds_lock_table(t) || !failed_right_after_read(rec, failed)))
            || self.unserved(t, rec, failed, &target)?.is_some()
        {
            return Ok(false);
        }
        if last {
            assume(Assumption::FailedInsertTargetBatched);
        }
        Ok(true)
    }

    /// Whether the open transaction holds a `Record.LockTable` of `t` in the session's company.
    fn holds_lock_table(&self, t: &TableDef) -> bool {
        let locks = &self.tx.open.locked_tables;
        (locks.iter()).any(|l| l.table == t.object && l.company.is_none() && !l.through_recordref)
    }

    /// Why the Modify of `rec` after its failed Insert `failed` is not served, with a target of the batch `target`.
    fn unserved(
        &mut self,
        t: &TableDef,
        rec: &Rec,
        failed: &FailedInsert,
        target: &FollowedBatch,
    ) -> Result<Option<Unserved>, Signal> {
        if target.doubt.is_some() {
            return Ok(target.doubt);
        }
        let r = rec.borrow();
        let key = t.primary_key(&r.fields);
        let Some(h) = r
            .version_entry
            .0
            .as_ref()
            .filter(|h| h.source.version == failed.version)
        else {
            return Ok(Some(Unserved::Source));
        };
        let source = &h.source;
        let locks = &self.tx.open.locks;
        let other_lock = !self.tx.open.locked_tables.is_empty()
            || locks.recref_lock_tx
            || (locks.lock_unpinned).is_some_and(|l| l != crate::state::UnpinnedLock::LockingRead);
        let checks = [
            (source.how == VersionHow::OtherRead, Unserved::Source),
            (
                !matches!(source.how, VersionHow::Get | VersionHow::Find),
                Unserved::OwnWrite,
            ),
            (h.deleted, Unserved::OwnWrite),
            (source.other_view, Unserved::OtherView),
            (h.foreign_fields, Unserved::ForeignFields),
            (
                !matches!(
                    (h.via, h.carried_from),
                    (VersionVia::Own, None) | (VersionVia::Assigned, Some(VersionVia::Own))
                ) || self.through_recordref,
                Unserved::Route,
            ),
            (
                source.company.is_some()
                    || r.company.is_some()
                    || (source.tests, source.rollbacks) != (self.pages.test_methods_started, self.rollbacks),
                Unserved::EarlierRead,
            ),
            (
                (h.failed_inserts, h.failed_insert_before_copy) != (1, false),
                Unserved::SecondFailure,
            ),
            (failed.trigger_wrote, Unserved::InsertTriggerWrote),
            (
                (failed.commits, failed.writes) != (self.commits, self.tx.write_counts.all),
                Unserved::StepAfterFailure,
            ),
            (!same_key(&failed.key, &key), Unserved::KeyChanged),
            (same_key(&source.key, &key), Unserved::KeyKept),
            (!self.holds_lock_table(t) && other_lock, Unserved::OtherLock),
            (!self.stale_writes_noted(), Unserved::WritesUnknown),
        ];
        let why = checks.into_iter().find_map(|(unserved, why)| unserved.then_some(why));
        drop(r);
        if why.is_none() && self.write_listeners(t)? {
            return Ok(Some(Unserved::Listeners));
        }
        Ok(why)
    }
}

/// Whether nothing was written or committed between the read of `rec`'s version and its failed Insert.
fn failed_right_after_read(rec: &Rec, failed: &FailedInsert) -> bool {
    let r = rec.borrow();
    let source = r
        .version_entry
        .0
        .as_ref()
        .map(|h| (h.source.commits, h.source.writes[0]));
    source == Some((failed.commits, failed.writes))
}

/// Whether `rec` holds the version of its own Insert.
fn own_insert_buffer(rec: &Rec, mine: i64) -> bool {
    let r = rec.borrow();
    let held = r.version_entry.0.as_ref().filter(|h| h.source.version == mine);
    held.is_some_and(|h| (h.source.how, h.via) == (VersionHow::OwnInsert, VersionVia::Own))
}
