//! The one rule for a write through a stale record buffer (al-runner issues 7657 and 6924).
//!
//! A buffer is stale when the last Commit left its row newer than the buffer. Measured on BC 27.5, 28.5 and 29.0
//! (record/crud/StaleRuleMatrix.al, 133 cells, the same on all three) together with the earlier pins
//! (corpus:"Test Record Stale Buffer Write", corpus:"LT SB Stale Own Modify", corpus:"LT Y27 Stale Other Var", corpus:"LT Y27B Stale Insert More",
//! corpus:"LT Y76 Stale Buffers", corpus:"REC Stale2C Probe", record/stale-find/Y89StaleFind.al):
//! 1. A buffer that read an already committed version is refused, whatever the open transaction did.
//! 2. The open transaction starts at the last Commit, the last return of `if Codeunit.Run` (which commits) or the last rollback;
//!    only what happened after that point counts. The number of Commits since the buffer's write does not matter.
//! 3. Row contact (the row modified through any variable, or read by Get under LockTable): written, the stale buffer winning.
//! 4. Table contact (LockTable on the table in the record's own company, or an Insert, Modify, Delete, Rename, ModifyAll or
//!    DeleteAll that wrote another row of the table): written. A LockTable of the table only in the other of two companies,
//!    one of them the session's, is no contact (assumption `stale-buffer-lock-other-company`,
//!    `OpenTx::table_locked_elsewhere_only`); one in a third company is contact, as on main. A RecordRef.LockTable counts as a
//!    Record.LockTable (assumption `recordref-lock-as-record-lock`). The buffer that only got TransferFields from a record is
//!    outside this
//!    company rule: a lock in any company is contact for it, as on main (`stale_verdict`).
//! 5. Otherwise refused with DB:RecordChanged (`Session::record_changed`); Modify(true) runs OnModify first
//!    (`Session::stale_own_insert_modify_refused`).
//!
//! A buffer the last Commit did not leave behind is written, but for one case: a read without a lock gave it a committed row
//! before the open transaction wrote or locked the table (`RecordState::free_read`), and another variable changed the row
//! since. That write raises DB:RecordChanged (`changed_since_free_read`, assumption `stale-write-after-free-read`). It is
//! written when a Modify that changed nothing ran through the buffer after the read (`note_rewritten`).
//! A Modify raises it at the SQL write, after the events and triggers before it (`refuse_changed_modify`); after a one-statement
//! ModifyAll the text is "Sorry, we just updated this page" (`swept_since`). The save of a Card at its Close over such a row
//! raises too (`plain_card_saves`). All of this is BC's page runner. In a codeunit BC runs on the TestRunnerHub such a write
//! is written, as for every buffer the last Commit did not leave behind (`newer_than_committed_buffer`, the one gate).
//!
//! Every input the measured cells did not cover is refused (`OpenTxShape::unknown`), never decided by the rule.
//! A locking ReadIsolation read in the open transaction changes nothing for the measured reads (`locking_reads.rs`) and in one
//! shape of reads of other tables (`read_of_others_only`).
//!
//! the one rule for a write through a stale buffer (al-runner issue 7657;
//! corpus:"REC StaleMx Probe"): committed-read refused, row contact or table contact written,
//! otherwise DB:RecordChanged; every input no cell measured refused. Also the rollback note it reads.
//! Entry points: `stale_verdict`, `open_tx_contact`, `trapped_error_rollback`.

use super::*;
use crate::permission_bulk_no_match::RecordCaller;
use crate::state::{ReadSource, TxWrite, TxWriteKind, WriteLogMark};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::value::{FreeRead, ReadBy, RowOrigin};

/// Whether `r` is a Get of the row `pk` of `t` in `company`.
fn is_get_of(r: &crate::state::OpenRead, t: &TableDef, company: &Option<String>, pk: &[Value]) -> bool {
    r.table == t.object && r.company == *company && r.key.as_deref().is_some_and(|k| same_key(k, pk))
}

/// Whether two primary keys hold the same values.
pub(crate) fn same_key(a: &[Value], b: &[Value]) -> bool {
    a.len() == b.len()
        && a.iter()
            .zip(b)
            .all(|(x, y)| al_builtins::ops::compare(x, y).is_ok_and(|o| o == std::cmp::Ordering::Equal))
}

/// What trapped an error whose rollback the rule knows (`Session::trapped_error_rollback`).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum TrappedRollback {
    /// `asserterror` (corpus:"REC StaleMx Ops"/Step Rollback).
    AssertError,
    /// A failed `if Codeunit.Run` whose rollback undid no write (corpus:"CRT Codeunit Run Tests"/Guarded_ModifyCommitError_ThenHandler, corpus:"CRT Codeunit Run Tests"/Guarded_ModifyCommitError_ThenModify).
    GuardedRun,
}

/// Why the rule has no cell for the open transaction, with the text the refusal gives.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum NoCell {
    /// A one-statement or row-by-row ModifyAll or DeleteAll alone: it matched no row or included the row, which the bulk
    /// rule's cells measure (`records/bulk_written_stale.rs`).
    BulkWrite(&'static str),
    Other(&'static str),
}

impl NoCell {
    pub(crate) fn text(self) -> &'static str {
        match self {
            Self::BulkWrite(why) | Self::Other(why) => why,
        }
    }
}

/// What the open transaction did to a stale buffer's row and table, as the rule reads it.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum Contact {
    /// Rule step 3.
    Row,
    /// Rule step 4.
    Table,
    /// Rule step 5.
    Nothing,
}

impl Session {
    /// Whether the Modify or Delete `write` through `rec` of the stored row `pk` (whose row version is now `theirs`) may write. See the
    /// module comment for the rule. A buffer newer than the row (a rollback to the last Commit after the buffer's own Modify, as an
    /// asserterror does) is not stale (corpus:"LT P98 StaleBuffer" P98_Stale_AfterAsserterror_SameBuffer,
    /// P98_Stale_CommitThenErrorThenModify_Rec).
    pub(crate) fn stale_verdict(
        &mut self,
        t: &TableDef,
        rec: &Rec,
        cx: &al_data::AccessContext,
        pk: &[Value],
        theirs: i64,
        write: StaleWrite,
    ) -> Result<StaleVerdict, Signal> {
        let Some(i) = t.fields.iter().position(|f| f.id == 2_000_000_005) else {
            return Ok(StaleVerdict::Fresh);
        };
        let (mine, origin, temporary, company) = {
            let r = rec.borrow();
            let v = if let Value::BigInteger(n) = &r.fields[i] { *n } else { 0 };
            (v, r.row_origin, r.temporary, r.company.clone())
        };
        if temporary || mine == 0 {
            return Ok(StaleVerdict::Fresh);
        }
        if Self::other_company_modify_refused(rec, mine, theirs, write) {
            return Ok(StaleVerdict::Refused);
        }
        let committed = self
            .store_for(rec)?
            .committed_get(cx, t, pk)
            .and_then(|row| match row.get(i) {
                Some(Value::BigInteger(n)) => Some(*n),
                _ => None,
            });
        let row = super::bulk_written_stale::StaleRow {
            company: &company,
            pk,
            mine,
            theirs,
            committed,
            origin,
        };
        // A buffer that the last Commit left behind, and that no lock or one-statement ModifyAll concerns, keeps the rule
        // below; `bulk_stale_verdict` answers only where that one refuses.
        let left_behind = committed.is_some_and(|c| mine < c);
        if (!left_behind || self.set_version(theirs) || origin.is_some_and(|o| o.locked == Some(true)))
            && let Some(verdict) = self.bulk_stale_verdict(t, rec, &row, write)?
        {
            return Ok(verdict);
        }
        // Stale: the row changed since the buffer was read, and the last Commit already held a newer row than the buffer.
        if mine >= theirs || !left_behind {
            // A Modify answers at its SQL write, after the code that runs before it (`refuse_changed_modify`).
            if let StaleWrite::Delete { run_trigger } = write
                && self.bulk_route_known(t, RecordOp::DeleteAll, run_trigger) == Some(false)
                && self.changed_since_free_read(t, rec, pk, (mine, theirs, committed), self.tx.open.writes.len())
            {
                return Ok(StaleVerdict::ChangedSinceFreeRead);
            }
            return Ok(StaleVerdict::Fresh);
        }
        match origin.filter(|o| o.version == mine) {
            // A buffer that only got TransferFields from a record (corpus:"LT Y76 Stale Buffers" Y76_Part1_Copy_TransferFromRecord).
            // Outside the company rule of `stale-buffer-lock-other-company`: a lock in any company is contact here, as on main.
            Some(o) if o.own_write && o.lock_only => {
                let touched = self.row_touched(t, &company, pk);
                let contact = touched
                    || self.tx.rolled_back
                    || self.tx.open.locks.any()
                    || self.store_for(rec)?.written_since_commit(cx, t);
                self.stale_lock_only_verdict(t, &company, pk, o.commits, touched, contact)
            }
            // Rule steps 2 to 5: the variable's own Insert, its own Modify or Rename after its Insert or Get in that transaction
            // (SbStaleOwnModify.al:132-448), or a Get or Find of a row written in the transaction then open
            // (SbStaleOwnModify.al:467-640; corpus:"REC StaleMx Probe" GetUncommitted_2C, GetThenOwnModify_2C).
            Some(o) if o.own_write => match self.open_tx_contact(t, &company, pk, o, theirs, write) {
                Ok(Contact::Row | Contact::Table) => Ok(StaleVerdict::Written),
                Ok(Contact::Nothing) => Ok(StaleVerdict::Refused),
                Err(why) => {
                    // The bulk rule answers only for the reasons its cells measure.
                    if matches!(why, NoCell::BulkWrite(_))
                        && let Some(verdict) = self.bulk_stale_verdict(t, rec, &row, write)?
                    {
                        return Ok(verdict);
                    }
                    unsupported(format!(
                        "a stale {} buffer from its own write, {} (not pinned)",
                        t.name,
                        why.text()
                    ))
                }
            },
            // Rule step 1 is measured without a rollback since the last Commit only (corpus:"REC StaleMx Probe" Rollback has own-write
            // buffers only).
            Some(_) if self.tx.rolled_back => unsupported(format!(
                "a stale committed-read {} buffer after a rollback (not pinned)",
                t.name
            )),
            // Rule step 1 (corpus:"Test Record Stale Buffer Write"/RU_Stale_GetBuffer_OtherGetModifyUnchanged, corpus:"Test Record Stale Buffer Write"/RU_Stale_GetBuffer_OtherLockTableGet, corpus:"Test Record Stale Buffer Write"/RU_Stale_GetBuffer_OtherGetChangeModify; corpus:"REC StaleMx Probe" CommittedRead_1C, _2C, _More).
            Some(_) => Ok(StaleVerdict::Refused),
            // Not pinned; Microsoft's tests need it (assumption stale-buffer-other-origin-written): the last writer wins, as
            // before any of this was probed.
            None if theirs > self.tx.committed_row_version => {
                assume(Assumption::StaleBufferOtherOriginWritten);
                Ok(StaleVerdict::Written)
            }
            None => Ok(StaleVerdict::Refused),
        }
    }

    /// `RecordState::free_read` of a load into `rec` that read `version`: the committed version, when the read took no lock
    /// (no level or ReadUncommitted on the variable, no FindSet(true) through it, no LockTable of the table) and the open
    /// transaction had not written the table (corpus PR 3180, "LT SW Tests" Source_*, Next_*, State_*). What another variable
    /// locked by its own level or its FindSet(true) does not matter (State_OtherVariable*). `by_find`: a
    /// Find or a Next. AL code called it on the variable or through a RecordRef; the row the platform reads for a page is
    /// [`Self::plain_card_saves`]. A read for a report, under another company or lock, or after a rollback, has no cell.
    pub(crate) fn free_read_of_load(
        &self,
        t: &TableDef,
        rec: &Rec,
        version: Option<&Value>,
        [by_get, by_sysid, by_find]: [bool; 3],
    ) -> Result<Option<FreeRead>, Signal> {
        let Some(Value::BigInteger(v)) = version else {
            return Ok(None);
        };
        let free = FreeRead {
            version: *v,
            rewritten: false,
        };
        if rec.borrow().temporary {
            // The row a buffer with the fact went into, read back (Moved_ThroughTemporary).
            let held = rec.borrow().free_read;
            return Ok(held.filter(|f| (by_get || by_sysid) && f.version == *v).map(|_| free));
        }
        // Only AL code calls GetBySystemId; a RecordRef's runs without `through_recordref`.
        if !(by_sysid || self.by_al(rec) && (by_get || by_find)) {
            return Ok(None);
        }
        Ok(self.is_free_read(t, rec, *v)?.then_some(free))
    }

    /// Whether the record operation that runs now on `rec` is AL code's, on the variable or through a RecordRef, and not the
    /// platform's own (a page's).
    fn by_al(&self, rec: &Rec) -> bool {
        self.through_recordref || self.al_record_call.is_some_and(|(r, _)| r == Rc::as_ptr(rec) as usize)
    }

    /// Whether AL code writes through `rec`, whose buffer has the version `v` from a free read. A write by the platform (a
    /// page's save) of a Rec that got such a buffer is not measured to raise: only [`Self::plain_card_saves`] decides there
    /// (the cells on a Card with code and a List, corpus PR 3204, are writes by AL code).
    fn al_writes_free_read(&self, rec: &Rec, v: i64) -> bool {
        self.by_al(rec) && rec.borrow().free_read.is_some_and(|f| f.version == v)
    }

    /// A Modify that changed nothing ran through `rec`: a later write through this buffer, or a copy of it, over a row another
    /// variable changed is accepted (corpus PR 3276, "LT SWO Own Write Tests" Row_ModifySame_*; Row_CopyModifySame_* and
    /// Row_RefModifySame_* raise, because there another buffer ran it). An Insert into a temporary table ends it (`rewritten`
    /// false): the buffer writes again as the free read left it. Only a buffer [`Self::holds_row_read_in_full`] holds for gets it.
    pub(super) fn note_rewritten(rec: &Rec, rewritten: bool) {
        let mut r = rec.borrow_mut();
        let whole = Self::holds_row_read_in_full(&r);
        if let Some(f) = &mut r.free_read {
            f.rewritten = rewritten && whole;
        }
    }

    /// Whether `r` holds a row that a read without a load list gave it. Not a buffer that read nothing or was cleared, and
    /// not one a read with a load list filled, whatever became of that list since: BC leaves the fields it left out
    /// unloaded after the unchanged Modify and the runner loaded them there, so the two differ in later reads and writes
    /// (al-runner issue 12998).
    fn holds_row_read_in_full(r: &al_builtins::value::RecordState) -> bool {
        !r.load.partial
            && r.load
                .buffer
                .as_ref()
                .is_some_and(|b| !b.cleared && b.fetched.0.is_none())
    }

    /// Whether `target` holds a row as a free read gave it, the same row as the source's or another one. TransferFields with the
    /// key into such a buffer hands the fact of [`Self::note_rewritten`] on. Into a buffer that holds no row it does not: the
    /// write raises (corpus PR 3297, "LT UMM Unchanged Modify Tests" TransferRead_* and TransferFresh_*). A target that is
    /// not [`Self::holds_row_read_in_full`], or a temporary one, has no cell and does not get it.
    pub(crate) fn holds_free_read_row(t: &TableDef, target: &al_builtins::value::RecordState) -> bool {
        let version = crate::version_entry::row_version(t, &target.fields);
        !target.temporary
            && Self::holds_row_read_in_full(target)
            && target.free_read.is_some_and(|f| f.version == version)
    }

    /// Whether `target` holds the same row as `source`, as its own free read gave it. RecordRef.SetTable hands the fact of
    /// [`Self::note_rewritten`] only into such a variable (corpus PR 3297, "LT UMM Unchanged Modify Tests", which sets the
    /// RecordRef back into the variable that read the row). Into one that read nothing or another row no case is published.
    pub(crate) fn holds_same_free_read_row(
        t: &TableDef,
        target: &al_builtins::value::RecordState,
        source: &al_builtins::value::RecordState,
    ) -> bool {
        Self::holds_free_read_row(t, target)
            && target.free_read.map(|f| f.version) == source.free_read.map(|f| f.version)
    }

    /// Whether the buffer of `rec` has the fact of [`Self::note_rewritten`], for a write this function makes accepted.
    fn accepts_as_rewritten(rec: &Rec) -> bool {
        let rewritten = rec.borrow().free_read.is_some_and(|f| f.rewritten);
        if rewritten {
            assume(Assumption::StaleWriteAfterFreeRead);
        }
        rewritten
    }

    /// Whether a Rename through `rec` writes over a row another variable changed, because of [`Self::note_rewritten`]
    /// (corpus PR 3276, "LT SWO Own Write Tests" Row_ModifySame_Var_Rename_Accepted). Arguments: [`Self::row_changed_since`].
    pub(crate) fn rewritten_rename_writes(
        &self,
        t: &TableDef,
        rec: &Rec,
        pk: &[Value],
        versions: (i64, i64, Option<i64>),
        written: usize,
    ) -> bool {
        self.al_writes_free_read(rec, versions.0)
            && self.row_changed_since(t, rec, pk, versions, written)
            && Self::accepts_as_rewritten(rec)
    }

    /// Whether the read by AL code that gave `rec` the version `v` of a row of the database table `t` is a free read
    /// ([`Self::free_read_of_load`]).
    fn is_free_read(&self, t: &TableDef, rec: &Rec, v: i64) -> Result<bool, Signal> {
        let open = &self.tx.open;
        let free = {
            let r = rec.borrow();
            r.company.is_none()
                && matches!(
                    r.read_isolation.assigned(),
                    0 | crate::recmeta::ISOLATION_READ_UNCOMMITTED
                )
                && !r.read_isolation.found_for_update()
        };
        let unlocked = !open.table_locked(t.object)
            && matches!(
                open.locks.lock_unpinned,
                None | Some(crate::state::UnpinnedLock::LockingRead | crate::state::UnpinnedLock::RecordRefLockTable)
            );
        if !free
            || !unlocked
            || v > self.tx.committed_row_version
            || self.tx.rolled_back
            || open.table_writes.any_of(t.object)
        {
            return Ok(false);
        }
        Ok(!self.store.written_since_commit(&self.cx_for(rec, t)?, t) && self.free_read_measured(t, rec))
    }

    /// Whether the read that runs now on `rec` is one the cells of [`Self::free_read_of_load`] have; every other read leaves the
    /// record without the fact, so its write keeps main's answer:
    /// - code of a test method runs it: not install, upgrade, login, company-open or test runner event code;
    /// - `rec` is no page's Rec or xRec, also when the page's own code reads through it;
    /// - no write of the table runs, in whose trigger or subscriber the read would stand (a ModifyAll or DeleteAll is in the
    ///   write log already).
    fn free_read_measured(&self, t: &TableDef, rec: &Rec) -> bool {
        let base = self.test_frame_base();
        let of_test = matches!((self.frames.get(base), self.call_stack.get(base)),
            (Some(&o), Some(f)) if !f.event && self.is_test_method(o, f.routine));
        of_test
            && !self.running_ops.borrow().iter().any(|o| o.table == t.object)
            && self.every_page_holding_image(rec, true, |_| false)
    }

    /// The check of a Modify of the row `pk` at its SQL write: the error when the row changed since the read that gave the buffer
    /// its version. It comes after OnBeforeModifyEvent, the OnModify triggers and OnDatabaseModify, and nothing runs after it.
    /// `stored`: the row when the Modify began. A buffer that was not stale then, or that this code read again, keeps main's
    /// answer. The error of a page's save has the code TestWrapped (corpus PR 3180, "LT SW Loop Tests" CommittedRow_Page_Raises).
    pub(crate) fn refuse_changed_modify(
        &mut self,
        t: &TableDef,
        rec: &Rec,
        pk: &[Value],
        stored: Option<&[Value]>,
    ) -> Result<(), Signal> {
        let Some(at_call) = stored else {
            return Ok(());
        };
        let version = |row: &[Value]| crate::version_entry::row_version(t, row);
        let mine = version(&rec.borrow().fields);
        if rec.borrow().temporary || mine == 0 || mine >= version(at_call) {
            return Ok(());
        }
        let cx = self.cx_for(rec, t)?;
        let store = self.store_for(rec)?;
        let now = (store.get(&cx, t, pk)).map_err(|e| Signal::unsupported(format!("{e}")))?;
        let Some(theirs) = now.map(|row| version(&row)) else {
            return Ok(());
        };
        let committed = store.committed_get(&cx, t, pk).map(|row| version(&row));
        let versions = (mine, theirs, committed);
        let free = self.al_writes_free_read(rec, mine);
        if free && self.swept_since(t, rec, versions) {
            assume(Assumption::StaleWriteAfterFreeRead);
            return Err(Self::row_just_updated());
        }
        if !self.row_changed_since(t, rec, pk, versions, self.tx.open.writes.len())
            || !(free || self.plain_card_saves(t, rec, pk))
            || (free && Self::accepts_as_rewritten(rec))
        {
            return Ok(());
        }
        let mut raised = self.changed_since_free_read_error(t, rec)?;
        if let Signal::Error(e) = &mut raised
            && !free
        {
            e.code = "TestWrapped".into();
        }
        Err(raised)
    }

    /// DB:RecordChanged for a write [`Self::changed_since_free_read`] or [`Self::plain_card_saves`] decides. The error carries
    /// the assumption, so that a page action wraps the code of this error only (`pages/actions.rs` `action_error_code`).
    pub(crate) fn changed_since_free_read_error(&self, t: &TableDef, rec: &Rec) -> Result<Signal, Signal> {
        assume(Assumption::StaleWriteAfterFreeRead);
        let mut raised = self.record_changed(t, rec)?;
        if let Signal::Error(e) = &mut raised {
            e.code_read_hit = Some(Assumption::StaleWriteAfterFreeRead);
        }
        Ok(raised)
    }

    /// Whether the save that runs now is the measured page write of the row `pk` (corpus PR 3180, "LT SW Loop Tests"
    /// CommittedRow_Page_Raises): `TestPage.Close()` saves the Rec of a Card a test opened with OpenEdit, no code of the page or
    /// its table runs, the page has no part, no lock was taken, and the open transaction wrote no other row of the table. The
    /// page read the row before the row's first write, so it read it as a free read does. A save by moving to another row keeps
    /// main's answer: BC drops the typed value there.
    fn plain_card_saves(&self, t: &TableDef, rec: &Rec, pk: &[Value]) -> bool {
        let open = &self.tx.open;
        let by_platform = self.al_record_call.is_none() && !self.through_recordref;
        let table = t.object as usize;
        let engine = &self.engine;
        let plain_card = |s: &crate::pages::PageState| {
            let page = s.object as usize;
            engine.object_facts[page].page_type == Some(al_ir::PageType::Card)
                && s.opened_by_test
                && s.close.saving
                && s.mode == crate::pages::PageMode::Edit
                && crate::pages::listpart_own_caption::runs_no_code(engine, page, table, false)
                && (engine.program.objects[page].page.as_ref())
                    .is_some_and(|p| p.controls.iter().all(|c| c.kind != al_ir::ControlKind::Part))
        };
        by_platform
            && !open.table_locked(t.object)
            && open.locks.lock_unpinned.is_none()
            && !self.locking_read_in_tx()
            && (open.writes.iter()).all(|w| w.table != t.object || same_key(&w.pk, pk))
            // `rec` is the Rec of a page, and every such page is a plain Card.
            && !self.every_page_holding_rec(rec, |_| false)
            && self.every_page_holding_rec(rec, plain_card)
    }

    /// Whether a write through `rec` of the row `pk` raises DB:RecordChanged because the row changed since a free read gave the
    /// buffer its version ([`Session::free_read_of_load`]; corpus PR 3180, "LT SW Tests"). How the read reached the row does not
    /// matter: any number and size of Next steps ("LT SW Loop Tests" FindSet_Row60_AfterReach, FindSet_Next2_Row03_AfterReach,
    /// Get_Next_Row03_AfterReach). The arguments are those of [`Session::row_changed_since`].
    pub(crate) fn changed_since_free_read(
        &self,
        t: &TableDef,
        rec: &Rec,
        pk: &[Value],
        versions: (i64, i64, Option<i64>),
        written: usize,
    ) -> bool {
        self.al_writes_free_read(rec, versions.0)
            && self.row_changed_since(t, rec, pk, versions, written)
            && !Self::accepts_as_rewritten(rec)
    }

    /// Whether the open transaction changed the row `pk` since `rec` got its committed version. `versions`: the buffer's, the
    /// stored row's and the last committed one; `written`: how many entries of the write log come before the write's own.
    /// The row's writes are the measured ones (OtherWrite_*): a Modify, a Delete, or an Insert or a Rename through a Record. Any
    /// other write of the table, a write through a variable with a ReadIsolation, a rollback and another LockTimeout keep
    /// main's answer.
    fn row_changed_since(
        &self,
        t: &TableDef,
        rec: &Rec,
        pk: &[Value],
        versions: (i64, i64, Option<i64>),
        written: usize,
    ) -> bool {
        let tx = &self.tx;
        if !self.newer_than_committed_buffer(rec, versions) || self.set_version(versions.1) {
            return false;
        }
        let mut changes = false;
        for w in tx.open.writes.iter().take(written).filter(|w| w.table == t.object) {
            let of_row = w.company.is_none() && same_key(&w.pk, pk);
            match w.kind {
                _ if w.by_level => return false,
                TxWriteKind::Modify | TxWriteKind::Delete => changes |= of_row,
                TxWriteKind::Insert if !of_row => {}
                // The log holds the old key: a Rename of another row may have made this one.
                TxWriteKind::Insert | TxWriteKind::Rename if !w.through_recordref => changes = true,
                _ => return false,
            }
        }
        changes
    }

    /// Whether the stored row is newer than the buffer `rec`, which holds the last committed version, in the state of the session
    /// the cells have: no rollback, another LockTimeout or company. Never on the TestRunnerHub: BC accepts some of these writes
    /// there and raises others (al-runner issue 12942), so every one keeps the answer of a buffer no Commit left behind. Each
    /// raise of a write over a changed committed row asks this function.
    fn newer_than_committed_buffer(&self, rec: &Rec, (mine, theirs, committed): (i64, i64, Option<i64>)) -> bool {
        let r = rec.borrow();
        !self.on_test_runner_hub
            && mine < theirs
            && committed == Some(mine)
            && !r.failed_insert.as_ref().is_some_and(|f| f.version == mine)
            && r.company.is_none()
            && !self.tx.rolled_back
            && self.tx.lock_timeout
    }

    /// Whether a one-statement ModifyAll through another Record changed the row since a free read gave `rec` its version: the
    /// open transaction holds no other write of the table, and no lock of the row.
    fn swept_since(&self, t: &TableDef, rec: &Rec, versions: (i64, i64, Option<i64>)) -> bool {
        self.set_version(versions.1)
            && self.newer_than_committed_buffer(rec, versions)
            && self.tx.open.locks.recordref_locks.is_empty()
            && self.locks_on_row(t, &None, rec) == Some(false)
            && self.only_swept(t)
    }

    /// Whether every write of `t` in the open transaction is a ModifyAll sent as one statement, or the note of a row of one.
    fn only_swept(&self, t: &TableDef) -> bool {
        let mut writes = self.tx.open.writes.iter();
        while let Some(w) = writes.next() {
            if w.table != t.object {
                continue;
            }
            let one_statement = w.kind == TxWriteKind::ModifyAll
                && w.company.is_none()
                && !w.by_level
                && !w.through_recordref
                && w.by
                    .is_some_and(|by| self.bulk_route_known(t, RecordOp::ModifyAll, by.run_trigger) == Some(false));
            let Some(bulk) = w.bulk.filter(|_| one_statement) else {
                return false;
            };
            // The notes of its rows follow it.
            if bulk.entries > 0 {
                writes.nth(bulk.entries - 1);
            }
        }
        true
    }

    /// Whether the open transaction holds a lock of a locking ReadIsolation read.
    pub(crate) fn locking_read_in_tx(&self) -> bool {
        let tx = &self.tx;
        tx.open.locks.isolation_lock
            || tx.open.locks.lock_unpinned == Some(crate::state::UnpinnedLock::LockingRead)
            || !tx.open.locks.isolation_lock_tables.is_empty()
    }

    /// Whether the open transaction modified the row `pk` of `t` through any Record variable or read it by Get under LockTable.
    fn row_touched(&self, t: &TableDef, company: &Option<String>, pk: &[Value]) -> bool {
        self.tx
            .open
            .rows_touched
            .iter()
            .any(|(o, c, k)| *o == t.object && c == company && same_key(k, pk))
    }

    /// Rule steps 2 to 5 for the `write` through a buffer of origin `o`. `Err` names an input no measured cell covers.
    pub(crate) fn open_tx_contact(
        &self,
        t: &TableDef,
        company: &Option<String>,
        pk: &[Value],
        o: RowOrigin,
        theirs: i64,
        write: StaleWrite,
    ) -> Result<Contact, NoCell> {
        let table_written = self.table_writes_known((t, company, pk), o.read_at)?;
        self.contact_beside_writes((t, company, pk), (o, theirs, write), table_written)
            .map_err(NoCell::Other)
    }

    /// [`Session::open_tx_contact`] once the writes of the log are known.
    fn contact_beside_writes(
        &self,
        (t, company, pk): (&TableDef, &Option<String>, &[Value]),
        (o, theirs, write): (RowOrigin, i64, StaleWrite),
        table_written: bool,
    ) -> Result<Contact, &'static str> {
        let tx = &self.tx;
        let row_touched = self.row_touched(t, company, pk);
        // The row written in the open transaction by something that is not a Record Modify of it (a page, a write the
        // runtime does not note): not measured.
        if theirs > tx.committed_row_version && !row_touched {
            return Err("after its row was written in the open transaction by a write that is not a Modify");
        }
        // Locks: LockTable (`locked_tables`) and a locking ReadIsolation read are measured; the other locks the runtime marks as not
        // pinned are not.
        let read_lock = self.locking_read_in_tx();
        // A RecordRef.LockTable is in `locked_tables` as a Record's is, and steps 3 to 5 read it there. As a cause it stands alone
        // (`TxLocks::note_unpinned`): beside a locking read or another unpinned lock the input stays refused.
        let recref_lock = tx.open.locks.lock_unpinned == Some(crate::state::UnpinnedLock::RecordRefLockTable);
        let other_lock = !recref_lock
            && (tx.open.locks.recref_lock_tx
                || tx
                    .open
                    .locks
                    .lock_unpinned
                    .is_some_and(|w| w != crate::state::UnpinnedLock::LockingRead)
                || (tx.open.locks.lock_tx && tx.open.locked_tables.is_empty() && !read_lock));
        if other_lock {
            return Err("after a lock other than LockTable or a ReadIsolation read in the open transaction");
        }
        self.recordref_lock_shape((t, company, pk), (o, write), table_written)?;
        if tx.rolled_back {
            return Self::after_rollback(tx, (t, company, pk), row_touched, read_lock, write);
        }
        // A lock of the table only in the other of two companies, and no contact: `stale-buffer-lock-other-company` below covers it,
        // also through a RecordRef and beside RecordRef locks of other tables (corpus PR 2325 F1 to F6 for a buffer of the
        // session's company; corpus PR 2335 OtherCompanyBuffer_ModifyFalse_SessionCompany_RecordRefLock, that lock alone, for a
        // buffer of another company).
        let locked_elsewhere = tx.open.table_locked_elsewhere_only(t.object, company);
        // Every RecordRef lock is noted, also one after a Record lock of another table, which leaves `lock_unpinned` empty (review
        // of PR 10898, round 3, MED 2).
        let recref_locked = !tx.open.locks.recordref_locks.is_empty();
        if recref_locked && (!locked_elsewhere || row_touched || table_written) {
            assume(Assumption::RecordRefLockAsRecordLock);
        }
        let read_lock_on_table = tx
            .open
            .locks
            .isolation_lock_tables
            .iter()
            .any(|(ob, c)| *ob == t.object && c == company);
        // Rule step 3, beside any other write or LockTable, also beside a ReadIsolation UpdLock read of another table
        // (corpus:"REC StaleMx Probe" RowContact_*, Beside_InsertModify_*, Beside_InsertOnly_* (rm_kr), RowReadUnderLock lg_*;
        // corpus:"REC Stale2C Probe"/Stale2C_Full_Plain, corpus:"REC Stale2C Probe"/Stale2C_InlineCommitB_Plain, corpus:"REC Stale2C Probe"/Stale2C_FinalModifyFalse_Plain; corpus:"LT Y27 Stale Other Var" Y27_2C_*, Y27_3C_*). Beside a locking
        // ReadIsolation of its own table, only with the measured reads (`locking_reads.rs`).
        if row_touched {
            if read_lock_on_table && !self.assume_measured_locking_reads(t, company, pk) {
                return Err("after a ReadIsolation read that locks its table, with contact with its row");
            }
            return Ok(Contact::Row);
        }
        // A locking read changes nothing, and steps 4 and 5 decide, for the measured reads (`locking_reads.rs`) and, whatever
        // the read, four Commits after the buffer's own write with only other tables read, locked and written
        // (corpus:"LT WB P4 Stale Buffer"/UpdLockReadOfAnotherTableFourCommitsLaterRecordChanged, al-runner issue 6287).
        if read_lock
            && (read_lock_on_table || !self.read_of_others_only(t, o))
            && !self.locking_reads_change_nothing(t, company, pk, o, write)
        {
            return Err("after a ReadIsolation read that locks, beside a read, write or lock no measured cell covers");
        }
        // Rule step 4 (corpus:"REC StaleMx Probe" TableContact_*, BulkSameTable_*, RowReadUnderLock lf_2c; corpus:"LT SB Stale Own Modify" TE_*,
        // TH_*, Y2_*; corpus:"LT Y76 Stale Buffers" Y76_Part2_*; Y89StaleFind.al Y89_Part2_*).
        if tx.open.table_lock_is_contact(t.object, company) || table_written {
            return Ok(Contact::Table);
        }
        // A LockTable of the table only in the other of two companies is no contact, whatever else the transaction did (corpus
        // PR 2325, "REC FailEd Stale Lock Tests"), also for a buffer of another company (P2).
        if tx.open.table_locked(t.object) {
            // The cells read the buffer by its own write or by Get (G3, G4); a buffer a find loaded, committed or written in the
            // open transaction, keeps main's answer, where any LockTable of the table is contact (review of PR 10874, round 1,
            // HIGH 2).
            if !matches!(o.read_by, ReadBy::NoRead | ReadBy::Get) {
                return Ok(Contact::Table);
            }
            assume(Assumption::StaleBufferLockOtherCompany);
        }
        // Rule step 5: writes and LockTable of other tables only, reads, nothing (corpus:"REC StaleMx Probe" NoContact_*,
        // GuardedRun_*, RunStatement_*; corpus:"Test Record Stale Buffer Write"/RU_Stale_InsertBuffer_NothingAfterCommit, corpus:"Test Record Stale Buffer Write"/RU_Stale_InsertBuffer_OtherGetOnly, corpus:"Test Record Stale Buffer Write"/RU_Stale_InsertBuffer_OtherGetModifyUnchanged_ThenCommit; Y27StaleOwnInsertMore.al:650).
        Ok(Contact::Nothing)
    }

    /// Beside a `RecordRef.LockTable`, the shapes corpus PR 2335 has. What the RecordRef holds when it locks (a filter, marks, a row)
    /// and the arguments it locks with do not matter, nor how often it locks (corpus PRs 3135, "REC RefLf Tests", 3139, "REC RefLs
    /// Tests", and 3148, "REC RefLx Tests"; the last also for the chains with another company). The
    /// shapes: a RecordRef lock of another table only in the buffer's company; a lock of the table outside the buffer's company
    /// only in the other of two companies ([`crate::state::OpenTx::table_locked_elsewhere_only`]; a third company keeps main's refusal), with no write of the table there, and then only in the chains of
    /// [`Session::recordref_chain_elsewhere_measured`]; no write of the table but an Insert or a Modify; at least one Commit
    /// after the buffer's write, as every cell has (one, two, three and five read alike: corpus PR 2335, run 50264884473,
    /// InsertBuffer_ThreeCommits_ModifyFalse_RecordRefLock, InsertBuffer_FiveCommits_ModifyFalse_RecordRefLock). Any other shape
    /// keeps main's refusal (review of PR 10898, round 1, HIGH 1; round 3, LOW 1).
    fn recordref_lock_shape(
        &self,
        (t, company, pk): (&TableDef, &Option<String>, &[Value]),
        (o, write): (RowOrigin, StaleWrite),
        table_written: bool,
    ) -> Result<(), &'static str> {
        let open = &self.tx.open;
        let locks = &open.locks.recordref_locks;
        if locks.is_empty() {
            return Ok(());
        }
        let locked_not_here = (open.locked_tables.iter()).any(|l| l.table == t.object && l.company != *company);
        let unmeasured_write = open.writes.iter().any(|w| {
            w.table == t.object && w.company == *company && !matches!(w.kind, TxWriteKind::Insert | TxWriteKind::Modify)
        });
        // Every cell commits after the buffer's write; the count does not matter (one to five read alike, corpus PR 2335).
        let committed = self.commits > o.commits;
        let no_cell = locks.iter().any(|l| l.table != t.object && l.company != *company)
            || (locked_not_here && (!open.table_locked_elsewhere_only(t.object, company) || table_written))
            || (locked_not_here && !self.recordref_chain_elsewhere_measured((t, company, pk), o, write))
            || unmeasured_write
            || !committed
            || self.write_heard_beyond_the_table(t, write);
        if no_cell {
            return Err("beside a RecordRef lock, in a shape no cell has");
        }
        Ok(())
    }

    /// Whether `write` runs a table extension's trigger of `t`, or an event subscriber of `t` hears it (the table events fire
    /// whether or not the trigger runs). A Delete counts its extension triggers either way: `StaleWrite` does not say whether
    /// it runs them.
    fn write_heard_beyond_the_table(&self, t: &TableDef, write: StaleWrite) -> bool {
        let (triggers, events, runs): ([&str; 3], [&str; 2], bool) = match write {
            StaleWrite::Modify { run_trigger } => (
                ["OnBeforeModify", "OnModify", "OnAfterModify"],
                ["onbeforemodifyevent", "onaftermodifyevent"],
                run_trigger,
            ),
            StaleWrite::Delete { .. } => (
                ["OnBeforeDelete", "OnDelete", "OnAfterDelete"],
                ["onbeforedeleteevent", "onafterdeleteevent"],
                true,
            ),
        };
        (runs && triggers.iter().any(|n| !self.ext_triggers(t, n).is_empty()))
            || (events.iter()).any(|e| self.engine.events.is_subscribed(t.object as usize, e))
    }

    /// Four Commits after the buffer's own write, a read under ReadIsolation UpdLock (Find, as No. Series takes a number) of
    /// another table only, beside writes of other tables only, decides as the same writes after a plain Get: DB:RecordChanged
    /// (corpus:"LT WB P4 Stale Buffer"/UpdLockReadOfAnotherTableFourCommitsLaterRecordChanged, contrast corpus:"LT WB P4 Stale Buffer"/PlainWritesOfAnotherTableFourCommitsLaterRecordChanged; al-runner
    /// issue 6287). The lock then comes from ReadIsolation alone (no LockTable), on other tables only (the caller checks that).
    fn read_of_others_only(&self, t: &TableDef, o: RowOrigin) -> bool {
        let tx = &self.tx;
        o.commits + 4 == self.commits
            && tx.open.locked_tables.is_empty()
            && tx.open.writes.iter().all(|w| w.table != t.object)
    }

    /// Whether the steps beside a lock of `t` in the other of two companies, when the open transaction holds a RecordRef lock,
    /// are one chain the cells measured: the buffer's own Insert, one Commit, then only these locks, no write, and the write
    /// Modify(false). "t" is the buffer's table, "side" another table; "elsewhere" is the other of the two companies
    /// ([`crate::state::OpenTx::table_locked_elsewhere_only`]), "here" the buffer's own. For a buffer of the session's company the
    /// chains of corpus PR 2325 (FailedInsertEdgeShapes.al:2740-2780, :2948-2986; the buffer is in the session's company, :3066):
    /// F1 RecordRef t elsewhere; F2 Record side here, RecordRef t elsewhere; F3 RecordRef t elsewhere, then a Record.Get of the
    /// row; F4 Record t elsewhere, RecordRef side here; F5 RecordRef side here, Record t elsewhere; F6 RecordRef side here,
    /// RecordRef t elsewhere. For a buffer of another company F1 alone, with the lock in the session's company (corpus PR 2335,
    /// StaleWriteRecordRefLock.al:1041). Each cell reads the Company table before a lock (`OtherCompany`,
    /// FailedInsertEdgeShapes.al:3211-3218); no other read but F3's Get. Any other chain keeps main's refusal until the cells of
    /// corpus PR 2335 in another company read (review of PR 10874, round 3, HIGH 1; round 4; review of PR 10898, round 4).
    fn recordref_chain_elsewhere_measured(
        &self,
        (t, company, pk): (&TableDef, &Option<String>, &[Value]),
        o: RowOrigin,
        write: StaleWrite,
    ) -> bool {
        let open = &self.tx.open;
        let through_recordref = |i: usize| open.locks.recordref_locks.iter().any(|l| l.at == i);
        let t_elsewhere = open.table_locked_elsewhere_only(t.object, company);
        let lock = |(i, l): (usize, &crate::state::LockedTable)| {
            let of_t_elsewhere = l.table == t.object && t_elsewhere;
            let side_here = l.table != t.object && l.company == *company;
            match (through_recordref(i), of_t_elsewhere, side_here) {
                (true, true, _) => "ref t elsewhere",
                (true, _, true) => "ref side here",
                (false, true, _) => "rec t elsewhere",
                (false, _, true) => "rec side here",
                _ => "other",
            }
        };
        let locks: Vec<&str> = open.locked_tables.iter().enumerate().map(lock).collect();
        let lone = matches!(locks.as_slice(), ["ref t elsewhere"]);
        let chain_measured = match company {
            None => matches!(
                locks.as_slice(),
                ["ref t elsewhere"]
                    | ["rec side here", "ref t elsewhere"]
                    | ["rec t elsewhere", "ref side here"]
                    | ["ref side here", "rec t elsewhere"]
                    | ["ref side here", "ref t elsewhere"]
            ),
            Some(_) => lone,
        };
        // F3: one Record.Get of the row in its own company, after the lock; the other cells read nothing but the Company table:
        // one Record.FindFirst with the filter `Name <> CompanyName()`, for a buffer of the session's company, in the step of the lock in another company,
        // directly before it (corpus PR 2325, FailedInsertEdgeShapes.al `lockother`, `reflockother`, `OtherCompany`). Any other
        // read of it keeps main's refusal until corpus PR 2335 reads it (review of PR 10874, round 5, HIGH 2).
        let reads = &open.reads;
        let company_read_measured = match reads.company_read_at {
            None => true,
            Some(n) => {
                company.is_none()
                    && reads.company_reads == 1
                    && reads.company_read_as_cells
                    && locks.get(n).is_some_and(|l| l.ends_with("t elsewhere"))
            }
        };
        let reads_measured = !reads.outside_record_methods.get()
            && company_read_measured
            && match (reads.chain.count, &reads.chain.first) {
                (0, _) => true,
                (1, Some(r)) => {
                    company.is_none()
                        && lone
                        && r.locks_before == 1
                        && r.source == ReadSource::Record
                        && is_get_of(r, t, company, pk)
                }
                _ => false,
            };
        chain_measured
            && reads_measured
            && open.writes.is_empty()
            && o.own_write
            && !o.own_modified
            && !o.read_in_write_tx
            && o.read_by == ReadBy::NoRead
            && o.commits + 1 == self.commits
            && write == StaleWrite::Modify { run_trigger: false }
    }

    /// Whether the open transaction wrote another row of `t` by a write the rule knows. `Err` for a write it does not know: one
    /// the runtime did not note, a Truncate, a Rename that rewrote related rows, an Insert, Delete or Rename of the row itself, a
    /// ModifyAll or DeleteAll of `t` that stopped, matched no row or included the row (the file header of corpus:"Test Record Stale Buffer Write" notes a
    /// Windows and Linux difference for a ModifyAll of the row itself). The text is that of the first such write; the kind is
    /// [`NoCell::BulkWrite`] only when every one is a bulk write, or an Insert of the row that the buffer was read after
    /// (`read_at`; corpus-pr3137:"Test Bulk Write Held Buffer" inserts the row, reads it, then writes it in bulk).
    pub(super) fn table_writes_known(
        &self,
        (t, company, pk): (&TableDef, &Option<String>, &[Value]),
        read_at: Option<WriteLogMark>,
    ) -> Result<bool, NoCell> {
        if !self.stale_writes_noted() {
            return Err(NoCell::Other(
                "after a write of the open transaction the runtime does not track",
            ));
        }
        let writes = &self.tx.open.writes;
        let read = (read_at.and_then(|m| self.tx.writes_since(m))).map_or(0, |after| writes.len() - after.len());
        let of_table = |w: &TxWrite| w.table == t.object && w.company == *company;
        let mut table_written = false;
        let (mut bulk, mut first) = (false, None);
        for (i, w) in writes.iter().enumerate() {
            let why = match w.kind {
                TxWriteKind::Truncate => "after a Truncate in the open transaction",
                TxWriteKind::Other => "after a Rename that rewrote related rows",
                TxWriteKind::ModifyAll | TxWriteKind::DeleteAll => {
                    let Some(end) = w.bulk else {
                        let why = "after a ModifyAll or DeleteAll that stopped with an error";
                        return Err(NoCell::Other(first.unwrap_or(why)));
                    };
                    if !of_table(w) {
                        continue;
                    }
                    let rows = &writes[i + 1..i + 1 + end.entries];
                    let why = if end.counter == w.before {
                        "after a ModifyAll or DeleteAll of its table that matched no row"
                    } else if rows.iter().any(|r| of_table(r) && same_key(&r.pk, pk)) {
                        "after a ModifyAll or DeleteAll that included its row"
                    } else {
                        // corpus:"REC StaleMx Probe" BulkSameTable_1C, BulkSameTable_2C (Linux CI).
                        table_written = true;
                        continue;
                    };
                    bulk = true;
                    first.get_or_insert(why);
                    continue;
                }
                TxWriteKind::Insert | TxWriteKind::Delete | TxWriteKind::Rename
                    if of_table(w) && same_key(&w.pk, pk) =>
                {
                    let why = "after an Insert, Delete or Rename of its row";
                    if w.kind == TxWriteKind::Insert && i < read {
                        first.get_or_insert(why);
                        continue;
                    }
                    why
                }
                _ => {
                    table_written |= of_table(w) && !same_key(&w.pk, pk);
                    continue;
                }
            };
            return Err(NoCell::Other(first.unwrap_or(why)));
        }
        match first {
            Some(why) if bulk => Err(NoCell::BulkWrite(why)),
            Some(why) => Err(NoCell::Other(why)),
            None => Ok(table_written),
        }
    }

    /// Whether every write to the database store since the last Commit or rollback is in `tx.open.writes`, a DeleteAll the store did in
    /// one step counting as its own note (`TxWrite::bulk`).
    pub(crate) fn stale_writes_noted(&self) -> bool {
        let mut at = self.tx.commit_counter;
        for w in &self.tx.open.writes {
            if w.before != at {
                return false;
            }
            at = match w.bulk {
                Some(end) if w.kind == TxWriteKind::DeleteAll && end.entries == 0 => end.counter,
                _ => w.after,
            };
        }
        at == self.store.change_counter()
    }

    /// The open transaction began at a rollback of `Error('literal')` in a transaction that held no lock; `row` is the buffer's
    /// table, company and key. Measured:
    /// - after `asserterror` (corpus:"REC StaleMx Ops"/Step Rollback): nothing after it refuses (rm_rb_1c, rm_rb_2c, om_rb_2c: contact
    ///   before the rollback does not count), a Get and Modify of the row after it writes (rm_rb_rm_2c);
    /// - after a failed guarded `Codeunit.Run` whose rollback undid no write, for the buffer's `Modify()` only: nothing after it
    ///   refuses (corpus:"CRT Codeunit Run Tests"/Guarded_ModifyCommitError_ThenModify), and so does one Get of the
    ///   row through another variable (corpus:"CRT Codeunit Run Tests"/Guarded_ModifyCommitError_ThenHandler: `stored after run` reads the row, then the
    ///   handler codeunit's `Rec.Modify()`).
    ///
    /// Any other rollback or anything else after it (a Get alone after an asserterror; after a guarded run a Delete, a
    /// Modify(true), a second Get, a Get and Modify; a Find, another read) is not measured (corpus PR 1313
    /// StaleEdge_LockThenRollback, StaleEdge_DatabaseErrorRollback; docs/probes-needed.md).
    fn after_rollback(
        tx: &crate::state::TxState,
        row: (&TableDef, &Option<String>, &[Value]),
        row_touched: bool,
        read_lock: bool,
        write: StaleWrite,
    ) -> Result<Contact, &'static str> {
        let (t, company, pk) = row;
        if let Some(why) = tx.rollback_unpinned {
            return Err(why);
        }
        let no_lock = !tx.open.locks.lock_tx && tx.open.locked_tables.is_empty() && !read_lock;
        let reads = &tx.open.reads.rollback;
        let row_got_only = reads.count == 0
            || (reads.all_gets_of_first && reads.first.as_ref().is_some_and(|r| is_get_of(r, t, company, pk)));
        let nothing_written = no_lock && tx.open.writes.is_empty() && tx.open.rows_touched.is_empty();
        let plain_modify = write == StaleWrite::Modify { run_trigger: false };
        match tx.rollback_kind {
            Some(TrappedRollback::AssertError) if nothing_written && reads.count == 0 => return Ok(Contact::Nothing),
            Some(TrappedRollback::GuardedRun)
                if plain_modify && nothing_written && reads.count <= 1 && row_got_only =>
            {
                return Ok(Contact::Nothing);
            }
            Some(TrappedRollback::AssertError) => {
                let row_modified_only = tx.open.writes.iter().all(|w| {
                    w.kind == TxWriteKind::Modify && w.table == t.object && w.company == *company && same_key(&w.pk, pk)
                });
                if no_lock && row_touched && row_modified_only && row_got_only {
                    return Ok(Contact::Row);
                }
            }
            _ => {}
        }
        Err("after a rollback, then a read, a write or a lock other than a Get and Modify of its row")
    }

    /// A rollback ends the open transaction (`rollback_transaction` calls this first): the stale-buffer rule knows it only when it
    /// is an `asserterror` or a failed `if Codeunit.Run` of an `Error` statement (`trapped_error_rollback`) and the transaction held no lock.
    pub(crate) fn note_rollback_for_stale_rule(&mut self) {
        let tx = &mut self.tx;
        let held_lock =
            tx.open.locks.lock_tx || !tx.open.locked_tables.is_empty() || tx.open.locks.lock_unpinned.is_some();
        let why = if held_lock {
            "after a rollback of a transaction that held a lock"
        } else {
            "after a rollback other than an asserterror of an Error statement"
        };
        tx.rollback_unpinned = tx.rollback_unpinned.or(Some(why));
    }

    /// The rollback of an `asserterror` whose body raised `e`, or of a failed `if Codeunit.Run` whose run raised `e`. An `Error`
    /// statement written with a literal (`ExceptionKind::Dialog`) in a transaction that held no lock is the rollback the corpus
    /// measures: after an asserterror (corpus:"REC StaleMx Ops"/Step `rb`), and after a guarded run that did Modify, Commit and
    /// `Error('literal')`, where a later Modify through the caller's stale buffer raises DB:RecordChanged
    /// (corpus:"CRT Codeunit Run Tests"/Guarded_ModifyCommitError_ThenHandler, corpus:"CRT Codeunit Run Tests"/Guarded_ModifyCommitError_ThenModify _ThenModify; al-runner issue 7795).
    /// An `Error` with a Label, a variable or StrSubstNo (`DialogComputed`) or another error is not measured (docs/probes-needed.md).
    /// A guarded run whose rollback undid a write, and rollbacks of both kinds in one transaction, are not measured.
    /// A guarded run comes here through `guarded_run_rollback` (`guarded_run_body.rs`), which knows only the run with the pinned body.
    pub(crate) fn trapped_error_rollback(
        &mut self,
        e: &al_builtins::native::AlError,
        kind: TrappedRollback,
    ) -> Result<(), Signal> {
        use al_builtins::native::ExceptionKind;
        let before = self.tx.rollback_unpinned;
        let held_lock = self.tx.open.locks.lock_tx
            || !self.tx.open.locked_tables.is_empty()
            || self.tx.open.locks.lock_unpinned.is_some();
        let undid_write = !self.tx.open.writes.is_empty() || self.store.change_counter() != self.tx.commit_counter;
        let earlier = self.tx.rollback_kind;
        let ends_runner_tx = kind == TrappedRollback::AssertError && self.asserterror_ends_runner_tx();
        self.note_rollback_by(crate::sequence_start::RollbackBy::trapped(
            e,
            kind == TrappedRollback::AssertError,
        ));
        // A rollback that did not run leaves no mark for the runner's next rollback.
        self.rollback_in_run().inspect_err(|_| self.forget_rollback_by())?;
        if ends_runner_tx {
            self.runner_tx_ended_by_asserterror();
        }
        if before.is_some() || held_lock || e.exception != ExceptionKind::Dialog {
            return Ok(());
        }
        self.tx.rollback_unpinned = if earlier.is_some_and(|k| k != kind) {
            Some("after rollbacks of an asserterror and of a failed guarded Codeunit.Run")
        } else if kind == TrappedRollback::GuardedRun && undid_write {
            Some("after a failed guarded Codeunit.Run whose rollback undid a write")
        } else {
            self.tx.rollback_kind = Some(kind);
            None
        };
        Ok(())
    }

    /// Notes the database read of the record method `method` on `rec` in the open transaction (`OpenTx::reads`): a Get with
    /// the key it named, any other read without one. A GetBySystemId notes its read where it runs, for a Record and a RecordRef
    /// alike ([`Session::note_system_id_read`]). Returns whether `method` reads: then `OpenReads::in_read_method` counts it
    /// until the caller calls [`Session::left_read_method`], and the table reads it makes are its own.
    pub(crate) fn note_open_read(&mut self, method: RecordOp, rec: &Rec, args: &[Value]) -> bool {
        if !Self::is_read_call(method) {
            return false;
        }
        self.tx.open.reads.in_read_method += 1;
        let source = if self.through_recordref {
            ReadSource::RecordRefFind
        } else {
            ReadSource::Record
        };
        let cells_find =
            matches!(method, RecordOp::FindFirst) && source == ReadSource::Record && self.not_own_company_filter(rec);
        match method {
            RecordOp::GetBySystemId => {}
            RecordOp::Get => self.push_open_read(rec, Some(args), ReadSource::Record, false),
            _ => self.push_open_read(rec, None, source, cells_find),
        }
        true
    }

    /// Whether `rec`'s one filter is the cells' `Name <> CompanyName()` on the Company table's Name field (field 1):
    /// `SetFilter(Name, '<>%1', CompanyName())` in `OtherCompany` (corpus PR 2325, FailedInsertEdgeShapes.al:3211-3218). Any
    /// other filter, and MarkedOnly, which finds no row without marks, keep main's answer (review of PR 10874, round 6, HIGH 1;
    /// round 7, LOW 1).
    fn not_own_company_filter(&self, rec: &Rec) -> bool {
        let r = rec.borrow();
        let Some(t) = self.engine.tables[r.table as usize].as_ref() else {
            return false;
        };
        match r.filters.as_slice() {
            [f] if !r.marked_only => {
                t.fields.get(f.field).is_some_and(|d| d.id == 1)
                    && matches!(&f.expr, al_builtins::filter::FilterExpr::Ne(Value::Text(s) | Value::Code(s))
                        if *s.to_string() == *self.cx.company)
            }
            _ => false,
        }
    }

    /// The load of the missing fields of partial record `rec` from its stored row (`load_missing_fields_of`), by a field
    /// read or by `LoadFields`: a read for the chains beside a RecordRef lock, which no cell has (review of PR 10874, round
    /// 5, HIGH 1). Main's rollback rule did not see it, and still does not.
    pub(crate) fn note_field_load(&mut self, rec: &Rec) {
        self.push_open_read(rec, None, ReadSource::FieldLoad, false);
    }

    /// The record method [`Session::note_open_read`] counted as reading has returned.
    pub(crate) fn left_read_method(&mut self, reading: bool) {
        if reading {
            let running = &mut self.tx.open.reads.in_read_method;
            *running = running.saturating_sub(1);
        }
    }

    /// The read of a GetBySystemId on `rec` (`get_by_system_id`), through a Record or a RecordRef (`caller`).
    pub(crate) fn note_system_id_read(&mut self, rec: &Rec, caller: RecordCaller) {
        let source = match caller {
            RecordCaller::RecordRef => ReadSource::RecordRefBySystemId,
            RecordCaller::Record | RecordCaller::Runtime => ReadSource::Record,
        };
        self.push_open_read(rec, None, source, false);
    }

    /// `RecordRef.Get(RecordId)` of the row `key` into `rec`: the Get through `record_op`, its read noted as a RecordRef's.
    /// F3's read is a Record.Get (FailedInsertEdgeShapes.al:3163-3164).
    pub(crate) fn recordref_get(&mut self, rec: &Rec, key: &mut [Value]) -> Result<Value, Signal> {
        let before = self.tx.open.reads.chain.count;
        let got = self.record_op(RecordOp::Get, rec, key);
        self.cap_load(RecordOp::Get, rec, key, &got);
        if before == 0
            && let Some(r) = &mut self.tx.open.reads.chain.first
        {
            r.source = ReadSource::RecordRefGet;
        }
        // The load does not see that AL code asked for the row (`free_read_of_load`; corpus PR 3180, "LT SW Tests"
        // Source_RecordRefGet).
        if matches!(got, Ok(Value::Boolean(true))) && !rec.borrow().temporary {
            let t = self.table(rec)?;
            let version = crate::version_entry::row_version(&t, &rec.borrow().fields);
            let free = version != 0 && self.is_free_read(&t, rec, version)?;
            rec.borrow_mut().free_read = free.then_some(FreeRead {
                version,
                rewritten: false,
            });
        }
        got
    }

    /// A read of the rows of `table` ([`Session::unseeded_read`], a Query's `query_rows`): noted for the impact report
    /// (`note_indirect_read`), and for the chains beside a RecordRef lock when no record method that reads runs
    /// (`OpenReads::outside_record_methods`).
    pub(crate) fn note_table_read(&self, table: u32) {
        self.note_indirect_read(table);
        self.note_early_stored_access(table);
        let reads = &self.tx.open.reads;
        if reads.in_read_method == 0 {
            reads.outside_record_methods.set(true);
        }
    }

    /// Notes a read of `rec` (`key` for a Get) made by `source`: for the rollback rule when main's saw it (all but a
    /// RecordRef.GetBySystemId and a field load), for the chains beside a RecordRef lock when it is not of the Company table;
    /// a read of the Company table counts, with whether the first was the cells' Record.FindFirst (`cells_find`). A
    /// temporary record's read is not noted.
    fn push_open_read(&mut self, rec: &Rec, key: Option<&[Value]>, source: ReadSource, cells_find: bool) {
        let r = rec.borrow();
        if r.temporary {
            return;
        }
        let of_company = self.is_company_object(r.table);
        let locks_before = self.tx.open.locked_tables.len();
        let written = self.tx.open.table_writes.of(r.table, &r.company) != al_builtins::value::TableWritten::No;
        let reads = &mut self.tx.open.reads;
        let plain = source == ReadSource::Record && crate::started_open_change::plain_get(&r);
        let first_get = key.filter(|_| !written && plain);
        reads.by_table.entry(r.table, &r.company).note(first_get);
        if matches!(
            source,
            ReadSource::Record | ReadSource::RecordRefGet | ReadSource::RecordRefFind
        ) {
            reads.rollback.note(r.table, &r.company, key, locks_before, source);
        }
        if of_company {
            if reads.company_read_at.is_none() {
                reads.company_read_at = Some(locks_before);
                reads.company_read_as_cells = cells_find;
            }
            reads.company_reads = reads.company_reads.saturating_add(1);
        } else {
            reads.chain.note(r.table, &r.company, key, locks_before, source);
        }
    }

    /// Whether the open transaction's only writes are Modifies of the row `pk` of `t`, with no rollback and no lock of any kind
    /// (the Delete path, corpus:"LT Y32 Stale Delete").
    pub(super) fn stale_row_modified_only(&self, t: &TableDef, company: &Option<String>, pk: &[Value]) -> bool {
        let tx = &self.tx;
        self.no_lock_no_rollback()
            && !tx.open.writes.is_empty()
            && tx.open.writes.iter().all(|w| {
                w.kind == TxWriteKind::Modify && w.table == t.object && w.company == *company && same_key(&w.pk, pk)
            })
    }

    /// Whether the open transaction's only writes are Deletes of other rows of `t`, with no rollback and no lock of any kind: a
    /// Delete through the stale buffer then runs its triggers and events as for a fresh buffer
    /// (corpus:"LT WB P5 Stale Delete"/DatabaseTriggerDeleteFalseDeleted, corpus:"LT WB P5 Stale Delete"/OnDeleteTriggerDeleteTrueDeleted, corpus:"LT WB P5 Stale Delete"/DeleteEventsDeleteFalseDeleted, al-runner issue 6286).
    pub(super) fn stale_after_other_deletes_only(&self, t: &TableDef, company: &Option<String>, pk: &[Value]) -> bool {
        let tx = &self.tx;
        self.no_lock_no_rollback()
            && !tx.open.writes.is_empty()
            && tx.open.writes.iter().all(|w| {
                w.kind == TxWriteKind::Delete && w.table == t.object && w.company == *company && !same_key(&w.pk, pk)
            })
    }

    /// No rollback, no lock of any kind and every write noted since the last Commit.
    fn no_lock_no_rollback(&self) -> bool {
        let tx = &self.tx;
        !tx.rolled_back
            && !tx.open.locks.lock_tx
            && tx.open.locks.lock_unpinned.is_none()
            && !tx.open.locks.isolation_lock
            && tx.open.locked_tables.is_empty()
            && self.writes_all_noted()
    }
}
