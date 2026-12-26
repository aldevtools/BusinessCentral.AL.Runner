//! Where a buffer's row version came from, for the Modify after a failed guarded Insert (al-runner issue 8721;
//! `RecordState::version_entry`). A version enters a buffer at a load, at the variable's own Insert, Modify or Rename,
//! and by `:=`, Record.Copy, a by-value parameter or RecordRef.GetTable. Each stamps what the open transaction had
//! written or locked of the table then (`OpenTx::table_writes`, kept as writes are noted, so a load scans nothing).
//!
//! BC judges the version when it reaches the buffer (corpus PR 1523, aldevtools/BusinessCentral.AL.Language.Tests#1523,
//! tests/al-language/record/crud/TestRecordFailedInsertMovedKey.al; "the probe file" below). A version read before any
//! write or lock of its table raises DB:RecordChanged: P1 :169, P2 :190, P3 :215, P4 :240, P5 :261, P7 :315, P8 :338,
//! and Q3 :454 (only another table written). A version that reached the buffer after one is written. The cells are
//! listed at [`Session::measured_after_table_write`]. A version TransferFields copied with the key is neither read nor
//! written by the buffer, so it has no entry and raises (R8 :844, `recmeta.rs` `transfer_fields`).

use crate::Session;
use crate::globaltriggers::GlobalOp;
use crate::records::same_key;
use crate::state::TxWriteKind;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::{FieldFilter, FilterExpr};
use al_builtins::native::Signal;
use al_builtins::value::{
    DatabaseHookEffect, HeldVersion, RecordState, TableWritten, Value, VersionEntry, VersionHow, VersionSource,
    VersionVia,
};
use al_data::TableDef;
use std::cell::RefCell;
use std::rc::Rc;

type Rec = Rc<RefCell<RecordState>>;

pub(crate) enum FailedInsertModify {
    RecordChanged,
    Allowed,
    WithDatabaseHooks,
}

/// Whether a noted write of kind `kind` after a version reached a buffer is one no cell measures there. Measured
/// through a Record variable: an Insert, a Modify and a Delete (S6 :1146, S8 :1195, R6 :784, Q8 :1225, Q9 :1250), and a plain Rename,
/// which is noted as an unknown write first (`note_own_rename`).
pub(crate) fn unmeasured_after(kind: TxWriteKind, through_recordref: bool) -> bool {
    through_recordref || !matches!(kind, TxWriteKind::Insert | TxWriteKind::Modify | TxWriteKind::Delete)
}

/// What a noted write of kind `kind` does to its table's verdict. A cell measures these as a write before the read
/// through a Record variable: an Insert (Q1a :393, Q2 :432), a Modify (Q5 :503), a Delete (R4 :712), and a DeleteAll or
/// ModifyAll that changed a row (R5a :736, R5b :760; `note_bulk_changed` at its end). One that matched no row is
/// measured only beside another write (Q1a's seed). A Rename, a Truncate and any write through a RecordRef are not
/// measured.
pub(crate) fn write_verdict(kind: TxWriteKind, through_recordref: bool) -> TableWritten {
    match kind {
        _ if through_recordref => TableWritten::Unmeasured,
        TxWriteKind::Insert | TxWriteKind::Modify | TxWriteKind::Delete => TableWritten::Written,
        TxWriteKind::DeleteAll | TxWriteKind::ModifyAll => TableWritten::EmptyBulk,
        _ => TableWritten::Unmeasured,
    }
}

/// A DeleteAll or ModifyAll of `table` in `company` ended having changed the store (`write_verdict`).
pub(crate) fn note_bulk_changed(writes: &mut crate::state::TableWrites, table: u32, company: &Option<String>) {
    writes.note(table, company, TableWritten::Written);
}

/// The ModifyAll just noted writes row by row, with triggers or for subscribers: for a version read before it, it counts as a Modify of
/// each row (G2 and G7 of corpus PR 2327, open, record/crud/FailedInsertOtherBuffers.al). One that runs as one statement stays unmeasured.
pub(crate) fn note_modify_all_by_row(counts: &mut crate::state::WriteCounts) {
    counts.unmeasured -= 1;
}

/// The variable's own Delete of `rec`. Its version keeps its source for the own-Modify rule (al-runner issue 7798,
/// which reads no Delete fact); no cell of the assumption measures a version whose row the variable deleted.
pub(crate) fn note_own_delete(rec: &Rec) {
    if let Some(e) = rec.borrow_mut().version_entry.0.as_mut() {
        e.deleted = true;
    }
}

/// The SystemRowVersion in the fields of a row of `t`; 0 without one.
pub(crate) fn row_version(t: &TableDef, fields: &[Value]) -> i64 {
    let i = t.fields.iter().position(|f| f.id == 2_000_000_005);
    match i.map(|i| &fields[i]) {
        Some(Value::BigInteger(v)) => *v,
        _ => 0,
    }
}

/// The SystemId `row` of table `t` holds, `None` for the null Guid.
pub(crate) fn system_id_of(t: &TableDef, row: &[Value]) -> Option<[u8; 16]> {
    let slot = t.fields.iter().position(|f| f.id == 2_000_000_000)?;
    match row[slot] {
        Value::Guid(g) => (g != [0; 16]).then_some(g),
        _ => None,
    }
}

/// [`RecordState::row_id`] of a buffer that just read or wrote `row` of table `t`: `None` for a row without a row version,
/// which a temporary table holds after the Insert of a buffer that never held one (corpus PR 2555, not yet pinned:
/// `TmpIns` holds none, `TmpGet` holds the version `:=` brought into the temporary record).
pub(crate) fn held_row(t: &TableDef, row: &[Value]) -> Option<(i64, [u8; 16])> {
    let version = row_version(t, row);
    system_id_of(t, row).filter(|_| version != 0).map(|id| (version, id))
}

impl Session {
    /// A LockTable of `table` through `rec` counts as a write of the table (R1 :621, R1b :643; through a Record
    /// variable).
    pub(crate) fn note_table_locked(&mut self, rec: &Rec, table: u32) {
        let verdict = if self.through_recordref {
            TableWritten::Unmeasured
        } else {
            TableWritten::Written
        };
        let company = rec.borrow().company.clone();
        self.tx.open.table_writes.note(table, &company, verdict);
    }

    /// A RecordRef.LockTable of `rec`'s table: no cell measures it (R1 and R1b lock through a Record variable).
    pub(crate) fn note_recordref_lock(&mut self, rec: &Rec, t: &TableDef) {
        let r = rec.borrow();
        if !r.temporary {
            self.tx
                .open
                .table_writes
                .note(t.object, &r.company, TableWritten::Unmeasured);
        }
    }

    /// At a Commit: a transaction that held a store write nothing noted counts as an unmeasured write (no stamp before
    /// it then passes), and the session's write count is kept, so a Commit after a write that followed a stamp is
    /// told apart from one before it (Q4 :481 and Q6 :528 commit before the TARGET Insert).
    pub(crate) fn note_commit_for_version_entries(&mut self) {
        if !self.stale_writes_noted() {
            self.tx.write_counts.note_unnoted();
        }
        self.tx.write_counts.at_commit = self.tx.write_counts.all;
    }

    /// A stamp of the open transaction for a version `version` of the row `key` of `table`, reached by `how`.
    fn stamp(
        &self,
        table: u32,
        company: &Option<String>,
        (version, key): (i64, Rc<[Value]>),
        how: VersionHow,
        table_written: TableWritten,
    ) -> VersionSource {
        VersionSource {
            version,
            key,
            how,
            table_written,
            company: company.clone(),
            tests: self.pages.test_methods_started,
            commits: self.commits,
            rollbacks: self.rollbacks,
            writes: self.tx.write_counts.now(table, company),
            log: self.tx.open.writes.len(),
        }
    }

    /// Only the unfiltered primary-key FindSet used by the database-hook probes needs its own provenance.
    pub(crate) fn find_version_how(&self, rec: &Rec, default_find_set: bool) -> VersionHow {
        if default_find_set && self.tx.try_depth == 0 && Self::plain_version_scan(&rec.borrow()) {
            VersionHow::FindSet
        } else {
            VersionHow::Find
        }
    }

    fn plain_version_scan(rec: &RecordState) -> bool {
        rec.key == 0 && rec.ascending && rec.filters.is_empty() && !rec.marked_only
    }

    /// The read that an argument-free Next performs on its own forward FindSet buffer.
    pub(crate) fn next_version_how(&self, rec: &Rec, table: &TableDef, forward_default: bool) -> VersionHow {
        let r = rec.borrow();
        let Some(held) = r.version_entry.0.as_ref() else {
            return VersionHow::Find;
        };
        let e = &held.source;
        if !forward_default
            || self.tx.try_depth != 0
            || !Self::plain_version_scan(&r)
            || held.via != VersionVia::Own
            || held.fields_replaced
            || !same_key(&e.key, &table.primary_key(&r.fields))
            || e.company != r.company
            || e.commits != self.commits
            || e.rollbacks != self.rollbacks
        {
            return VersionHow::Find;
        }
        let since_read = self.tx.open.writes.get(e.log..);
        match (e.how, since_read) {
            (VersionHow::FindSet, Some([])) => VersionHow::FindSetNext,
            (VersionHow::FindSet, Some([w]))
                if w.kind == TxWriteKind::Modify
                    && !w.through_recordref
                    && w.table == table.object
                    && w.company == r.company
                    && w.failed_insert_source_version == Some(e.version) =>
            {
                VersionHow::FindSetNextAfterModify
            }
            _ => VersionHow::Find,
        }
    }

    /// The entry of the version a load into `rec` just read.
    /// `read` identifies Get, GetBySystemId, or a particular Find.
    pub(crate) fn load_version_entry(
        &self,
        t: &TableDef,
        rec: &Rec,
        version: Option<&Value>,
        read: (bool, bool, Option<VersionHow>),
        pk: &Rc<[Value]>,
    ) -> VersionEntry {
        let r = rec.borrow();
        let Some(Value::BigInteger(v)) = version else {
            return VersionEntry::default();
        };
        if r.temporary {
            return VersionEntry::default();
        }
        let how = match read {
            _ if self.through_recordref => VersionHow::OtherRead,
            (true, false, None) => VersionHow::Get,
            (false, false, Some(how)) => how,
            (_, true, None) => VersionHow::GetBySystemId,
            _ => VersionHow::OtherRead,
        };
        let written = self.tx.open.table_writes.of(t.object, &r.company);
        VersionEntry::own(self.stamp(t.object, &r.company, (*v, Rc::clone(pk)), how, written))
    }

    /// Stamps the version the variable's own write `how` just gave `rec`. `before`: the table's verdict before the
    /// write, when the write itself was noted as something else (a Rename is noted as an unknown write first).
    pub(crate) fn stamp_own_write(&self, t: &TableDef, rec: &Rec, how: VersionHow, before: Option<TableWritten>) {
        let Some(i) = t.fields.iter().position(|f| f.id == 2_000_000_005) else {
            return;
        };
        let mut r = rec.borrow_mut();
        r.row_id = held_row(t, &r.fields);
        let Value::BigInteger(v) = r.fields[i] else {
            return;
        };
        if r.temporary {
            r.version_entry = VersionEntry::default();
            return;
        }
        // Through a RecordRef only the own Modify keeps its rule (al-runner issue 7798 reads no RecordRef fact).
        let how = match how {
            VersionHow::OwnInsert | VersionHow::OwnRename if self.through_recordref => VersionHow::OtherWrite,
            h => h,
        };
        let company = r.company.clone();
        let written = match before {
            Some(b) => b.max(TableWritten::Written),
            None => self.tx.open.table_writes.of(t.object, &company),
        };
        let key = t.primary_key_shared(&r.fields);
        // The Insert puts the row there; an own Modify of it through the same buffer in the same transaction keeps that
        // fact; every other write, a later transaction, a failed guarded Insert and every copy drop it.
        let inserted_here = match how {
            VersionHow::OwnInsert => true,
            VersionHow::OwnModify => r.version_entry.0.as_ref().is_some_and(|p| {
                p.via == VersionVia::Own
                    && p.inserted_here
                    && !p.fields_replaced
                    && same_key(&p.source.key, &key)
                    && p.source.commits == self.commits
            }),
            _ => false,
        };
        let mut entry = VersionEntry::own(self.stamp(t.object, &company, (v, key), how, written));
        if let Some(h) = entry.0.as_mut() {
            h.inserted_here = inserted_here;
        }
        r.version_entry = entry;
    }

    /// The variable's own Modify of `rec` was written: the row it wrote (`last_modify`) and its version's entry.
    pub(crate) fn note_own_modify(&self, t: &TableDef, rec: &Rec) {
        let image = rec.borrow().fields.to_vec();
        rec.borrow_mut().last_modify = Some(image);
        self.stamp_own_write(t, rec, VersionHow::OwnModify, None);
    }

    /// Before a Rename of `rec`: the noted writes, the store's change counter and the table's verdict.
    pub(crate) fn rename_note(&self, rec: &Rec, t: &TableDef) -> (usize, u64, TableWritten) {
        let verdict = self.tx.open.table_writes.of(t.object, &rec.borrow().company);
        (self.tx.open.writes.len(), self.store.change_counter(), verdict)
    }

    /// The variable's own Rename of `rec` was written (`note` from `rename_note`): a plain one, noted as one Rename
    /// write, is measured (R7 :813); one that rewrote related rows is not.
    pub(crate) fn note_own_rename(&mut self, t: &TableDef, rec: &Rec, note: (usize, u64, TableWritten)) {
        let writes = &self.tx.open.writes;
        let plain = writes.len() == note.0 + 1 && writes.last().is_some_and(|w| w.kind == TxWriteKind::Rename);
        if plain && !self.through_recordref {
            // For a version read before it, it counts as a Modify does (M8 of corpus PR 2325).
            self.tx.write_counts.unmeasured -= 1;
        }
        let how = if plain {
            VersionHow::OwnRename
        } else {
            VersionHow::OtherWrite
        };
        self.stamp_own_write(t, rec, how, Some(note.2));
    }

    /// Whether the Modify after the failed Insert `failed` of `rec`, whose version is older than that of `stored`, the stored row
    /// before the triggers of the Modify, is written. A write through the measured database hooks records the source version
    /// for the next scan step.
    pub(crate) fn version_after_table_write(
        &mut self,
        t: &TableDef,
        rec: &Rec,
        failed: &al_builtins::failed_insert::FailedInsert,
        stored: &[Value],
        ret_used: bool,
        modify_hook_effect: DatabaseHookEffect,
    ) -> Result<FailedInsertModify, Signal> {
        let mine = failed.version;
        // A target sent in one insert batch with a later row has a rule of its own (al-runner issue 10598).
        if self.followed_target(t, rec, failed, stored)? {
            return Ok(FailedInsertModify::Allowed);
        }
        let (e, target_key, company) = {
            let r = rec.borrow();
            let Some(e) = r.version_entry.0.clone().filter(|e| e.source.version == mine) else {
                return Ok(FailedInsertModify::RecordChanged);
            };
            (e, t.primary_key(&r.fields), r.company.clone())
        };
        // A version from the buffer's own Modify of another row: written
        // (corpus:"CRT Upsert Two Rows Tests", al-runner issue 7798; also Q7 corpus:"CRT Stale Other Row Tests"/Cell, R9 corpus:"CRT Upsert Two Rows Tests"/InRow_Twice). As main's
        // rule read `last_modify`, which every clone of the record state carries and a Delete keeps: the variable
        // itself, a by-value copy, a RecordRef's GetTable copy and any other clone, not `:=` or Record.Copy.
        let own_modify_copy = matches!(
            e.via,
            VersionVia::Own | VersionVia::ByValue | VersionVia::GetTable | VersionVia::Cloned
        );
        if e.source.how == VersionHow::OwnModify && own_modify_copy && !same_key(&e.source.key, &target_key) {
            return Ok(FailedInsertModify::Allowed);
        }
        // Read before any write or lock of its table: raised (see the module comment). An own write always writes it.
        if e.source.table_written == TableWritten::No {
            return Ok(FailedInsertModify::RecordChanged);
        }
        if let Some(answer) =
            self.measured_after_table_write(t, &e, rec, (&target_key, &company), ret_used, modify_hook_effect)?
        {
            assume(answer);
            return Ok(if answer == Assumption::LocalFailedInsertModifyDatabaseHooks {
                FailedInsertModify::WithDatabaseHooks
            } else {
                FailedInsertModify::Allowed
            });
        }
        // Main raises after every RecordRef.SetTable. Without a cell that stays (al-runner issue 10598).
        if e.via == VersionVia::SetTable {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::FailedInsertAfterTableWrite);
            return Ok(FailedInsertModify::RecordChanged);
        }
        al_builtins::native::unsupported(format!(
            "Modify after a failed Insert of a {} buffer whose row version came after the open transaction wrote or \
             locked the table, in a shape no test measures",
            t.name
        ))
    }

    /// The written cells of the probe file, by what they vary; a shape outside them refuses.
    /// - The version: a Get (Q1a :393, Q1b :414, Q2 :432, Q4 :481, Q5 :503, R1 :621, R1b :643, R4 :712, R5a :736, R5b
    ///   :760); a FindFirst (R2 :665) or FindSet and Next (R3 :688), assigned; the buffer's own Insert (P6 :283, Q6
    ///   :528) or plain Rename (R7 :813) of another key.
    /// - The copy that holds it: `:=` (the Q and R cells), Record.Copy (S3 :1078), a by-value parameter (S4 :1100),
    ///   RecordRef.GetTable with the Modify through the ref (R10 :907), RecordRef.SetTable (these five also after a FindSet: FB1t to
    ///   FB6t of corpus PR 2325, open, FailedInsertEdgeShapes.al), or none, the key moved on the read buffer (S1a
    ///   :984, S1b :1011) or kept (R6 :784, the row changed by another variable after the read).
    /// - Before the version: an Insert, Modify, Delete, DeleteAll, ModifyAll or LockTable of the table
    ///   (`write_verdict`, `note_table_locked`), TARGET among them (S2b :1058). After it: Insert, Modify or Delete of
    ///   the table's rows (S6 :1146, S8 :1195, Q8 :1225, Q9 :1250), a plain Rename of one to the target's key (M8 of corpus PR 2325),
    ///   a ModifyAll that writes row by row (`note_modify_all_by_row`), a
    ///   LockTable (S5 :1122), one rollback of a read version (S7 :1171), one Commit before any write after the version (Q4, Q6).
    /// - Insert or Insert(true), Modify or Modify(true) (S1a, S1b), its result used or not (U3 of corpus PR 2293), with
    ///   TransferFields(Src, false) or not (S1a, R6, R10); after one failed Insert, or a second one on another key (X3 of corpus PR 2325).
    /// - A table with triggers, table extension triggers or subscribers, which write nothing (Y1 of corpus PR 2293) or change the
    ///   target (T3 of corpus PR 2314, E3 and E9 of corpus PR 2325).
    ///
    /// Measured for none of them, so refused: another company, a version carried into another test, an own write rolled
    /// back or followed by an own Delete, two rollbacks, two Commits or a Commit after a write that followed the
    /// version, a write of another table, a write that is not a Record write, or a write of a kind `unmeasured_after`
    /// names after the version, the key kept with its row deleted or inserted since, and a table with global triggers
    /// outside the cells of corpus PR 2037 (`LocalFailedInsertModifyDatabaseHooks`).
    fn measured_after_table_write(
        &mut self,
        t: &TableDef,
        held: &HeldVersion,
        rec: &Rec,
        (target_key, company): (&[Value], &Option<String>),
        ret_used: bool,
        modify_hook_effect: DatabaseHookEffect,
    ) -> Result<Option<Assumption>, Signal> {
        let e = &*held.source;
        let moved = !same_key(&e.key, target_key);
        use VersionHow::{Find, FindSet, FindSetNext, FindSetNextAfterModify, Get, OwnInsert, OwnRename};
        use VersionVia::{Assigned, ByValue, Copied, GetTable, Own, SetTable};
        let source = matches!(
            (e.how, held.via, moved),
            (Get, Own, _)
                | (
                    Get | Find | FindSet | FindSetNext | FindSetNextAfterModify,
                    Assigned | Copied | ByValue | GetTable | SetTable,
                    true
                )
                | (OwnInsert | OwnRename, Own, true)
        );
        let read = matches!(e.how, Get | Find | FindSet | FindSetNext | FindSetNextAfterModify);
        let [all, unmeasured, of_table] = self.tx.write_counts.now(t.object, company);
        // One Commit, before any write after the version (Q4, Q6); one rollback, of a read version (S7).
        let commit = self.commits == e.commits
            || (self.commits == e.commits + 1 && self.tx.write_counts.at_commit == e.writes[0]);
        let rollback = self.rollbacks == e.rollbacks || (read && self.rollbacks == e.rollbacks + 1);
        let shape = source
            && e.table_written == TableWritten::Written
            && !held.deleted
            && e.company.is_none()
            && company.is_none()
            && e.tests == self.pages.test_methods_started
            && commit
            && rollback
            && (moved || self.key_only_modified(t, e, company))
            && unmeasured == e.writes[1]
            && all - e.writes[0] == of_table - e.writes[2]
            && (held.via == GetTable) == self.through_recordref
            && self.stale_writes_noted();
        if !shape {
            return Ok(None);
        }
        let insert_hook = self.global_enabled(t, GlobalOp::Insert)?;
        let modify_hook = self.global_enabled(t, GlobalOp::Modify)?;
        if !insert_hook && !modify_hook {
            return Ok(Some(Assumption::FailedInsertAfterTableWrite));
        }
        let same_read_transaction = e.writes == [all, unmeasured, of_table]
            && e.log == self.tx.open.writes.len()
            && e.commits == self.commits
            && e.rollbacks == self.rollbacks;
        use DatabaseHookEffect::{OneReadOrFilter, Unchanged};
        let hooks = (held.failed_insert_hook, modify_hook_effect);
        let measured_hooks = hooks == (Unchanged, Unchanged)
            || (matches!(hooks, (OneReadOrFilter, Unchanged) | (Unchanged, OneReadOrFilter))
                && e.how == FindSetNext
                && matches!(self.tx.open.writes.as_slice(), [w] if w.kind == TxWriteKind::Insert));
        Ok((!ret_used
            && insert_hook
            && modify_hook
            && measured_hooks
            && self.tx.try_depth == 0
            && !self.tx.open.table_locked(t.object)
            && matches!(
                (e.how, held.via, moved),
                (FindSet | FindSetNext | FindSetNextAfterModify, Assigned, true)
            )
            && !held.fields_replaced
            && same_read_transaction
            && self.database_hook_read_after_table_write(t, rec, company, e, target_key)?)
        .then_some(Assumption::LocalFailedInsertModifyDatabaseHooks))
    }

    /// Compare the transaction's exact write sequence and keys with the cells of corpus PR 2037.
    fn database_hook_read_after_table_write(
        &mut self,
        t: &TableDef,
        rec: &Rec,
        company: &Option<String>,
        source: &VersionSource,
        target_key: &[Value],
    ) -> Result<bool, Signal> {
        use TxWriteKind::{Delete, Insert, Modify};
        let writes = self.tx.open.writes.as_slice();
        if writes.iter().any(|w| {
            w.table != t.object
                || w.company != *company
                || w.through_recordref
                || (matches!(w.kind, Insert | Modify) && !w.by.is_some_and(|by| !by.run_trigger))
        }) {
            return Ok(false);
        }
        let ([Value::Integer(src)], [Value::Integer(dst)]) = (source.key.as_ref(), target_key) else {
            return Ok(false);
        };
        if src >= dst {
            return Ok(false);
        }
        let key = |w: &crate::state::TxWrite| match w.pk.as_slice() {
            [Value::Integer(id)] => Some(*id),
            _ => None,
        };
        let row_counts: &[usize] = match (source.how, writes) {
            (VersionHow::FindSet, [w]) if w.kind == Insert && key(w).is_some_and(|id| id > *dst) => &[3],
            (VersionHow::FindSetNext, [w]) if w.kind == Insert && key(w).is_some_and(|id| id < *src) => &[3],
            (VersionHow::FindSetNext, [a, b])
                if a.kind == Delete
                    && b.kind == Insert
                    && key(a).is_some_and(|id| id > *dst)
                    && key(b).is_some_and(|id| id < *src) =>
            {
                &[3]
            }
            (VersionHow::FindSet, [a, b])
                if a.kind == Insert
                    && b.kind == Modify
                    && same_key(&a.pk, &b.pk)
                    && key(a).is_some_and(|id| id > *dst) =>
            {
                // Both the three-row test and the first save of the successive-row test start here.
                &[3, 5]
            }
            (VersionHow::FindSet, [a, b])
                if a.kind == Insert
                    && b.kind == Modify
                    && key(b) == Some(*dst)
                    && key(a).is_some_and(|id| id == *src || id > *dst) =>
            {
                &[3]
            }
            (VersionHow::FindSet, [a, b])
                if a.kind == Modify && b.kind == Modify && key(a) == Some(*src) && key(b) == Some(*dst) =>
            {
                &[2]
            }
            (VersionHow::FindSetNextAfterModify, [a, b, saved])
                if a.kind == Insert
                    && b.kind == Modify
                    && same_key(&a.pk, &b.pk)
                    && key(a).is_some_and(|id| id > *dst)
                    && saved.kind == Modify
                    && saved.failed_insert_source_version.is_some()
                    && key(saved).is_some_and(|id| *src < id && id < *dst) =>
            {
                &[5]
            }
            _ => return Ok(false),
        };
        let follows_delete = writes[0].kind == Delete;
        let inserted = key(&writes[0]);
        let cx = self.cx_for(rec, t)?;
        // An additional committed fixture row changed native BC's answer with the otherwise identical
        // Insert/FindSet/Next shape. A bounded store read keeps that shape outside the assumption.
        let rows = self
            .store_for(rec)?
            .count_up_to(&cx, t, &[], 6)
            .map_err(|e| Signal::unsupported(format!("{e}")))?;
        if !row_counts.contains(&rows) || (follows_delete && self.delete_hooks(t)?) {
            return Ok(false);
        }
        if rows == 5 && source.how == VersionHow::FindSet {
            // Require the second source between the first source and target, and the second target between
            // the first target and the inserted key. A row outside the measured order must refuse on the first save.
            let (Some(inserted), Some(after_target)) = (inserted, dst.checked_add(1)) else {
                return Ok(false);
            };
            let pk = t.keys[0][0];
            let range = |lo, hi| {
                [FieldFilter::new(
                    pk,
                    FilterExpr::Range(Some(Value::Integer(lo)), Some(Value::Integer(hi))),
                    0,
                )]
            };
            let store = self.store_for(rec)?;
            let count = |filters: &[FieldFilter], limit| {
                store
                    .count_up_to(&cx, t, filters, limit)
                    .map_err(|e| Signal::unsupported(format!("{e}")))
            };
            if count(&range(*src, inserted), 6)? != 5 || count(&range(after_target, inserted - 1), 2)? != 1 {
                return Ok(false);
            }
        }
        Ok(true)
    }

    fn delete_hooks(&mut self, t: &TableDef) -> Result<bool, Signal> {
        if self.table_trigger(t, "OnDelete").is_some()
            || ["OnBeforeDelete", "OnDelete", "OnAfterDelete"]
                .iter()
                .any(|n| !self.ext_triggers(t, n).is_empty())
        {
            return Ok(true);
        }
        Ok(self.listened(t, "onbeforedeleteevent", None)?
            || self.listened(t, "onafterdeleteevent", None)?
            || self.global_enabled(t, GlobalOp::Delete)?)
    }

    /// The key kept (R6 :784): since the version, its row was only modified, in the same transaction. R6 measures one
    /// Modify by another variable; a Delete and Insert of the row (S8 :1195 measures them for another key) is not.
    fn key_only_modified(&self, t: &TableDef, e: &VersionSource, company: &Option<String>) -> bool {
        let writes = &self.tx.open.writes;
        self.commits == e.commits
            && self.rollbacks == e.rollbacks
            && writes.len() >= e.log
            && writes[e.log..]
                .iter()
                .filter(|w| w.table == t.object && w.company == *company && same_key(&w.pk, &e.key))
                .all(|w| w.kind == TxWriteKind::Modify)
    }

    /// Whether an Insert or Modify of `t` runs code of its own: a trigger, a table extension's trigger, an event
    /// subscriber or a global trigger.
    pub(crate) fn write_hooks(&mut self, t: &TableDef) -> Result<bool, Signal> {
        if ["OnInsert", "OnModify"]
            .iter()
            .any(|n| self.table_trigger(t, n).is_some())
        {
            return Ok(true);
        }
        self.write_listeners(t)
    }

    /// [`Session::write_hooks`] without the table's own triggers.
    fn write_listeners(&mut self, t: &TableDef) -> Result<bool, Signal> {
        let ext = [
            "OnBeforeInsert",
            "OnInsert",
            "OnAfterInsert",
            "OnBeforeModify",
            "OnModify",
            "OnAfterModify",
        ];
        if ext.iter().any(|n| !self.ext_triggers(t, n).is_empty()) {
            return Ok(true);
        }
        for event in [
            "onbeforeinsertevent",
            "onafterinsertevent",
            "onbeforemodifyevent",
            "onaftermodifyevent",
        ] {
            if self.listened(t, event, None)? {
                return Ok(true);
            }
        }
        self.global_write_trigger(t)
    }

    /// Whether an Insert or Modify of `t` runs a global trigger.
    pub(crate) fn global_write_trigger(&mut self, t: &TableDef) -> Result<bool, Signal> {
        Ok(self.global_enabled(t, GlobalOp::Insert)? || self.global_enabled(t, GlobalOp::Modify)?)
    }
}

#[cfg(test)]
mod tests {
    use al_builtins::value::Value;

    /// A load stamps the key of the row it read: the stamp and the record's position share the one key the load built
    /// (the read buffer's own key may move later; the stamp keeps the key at the load).
    #[test]
    fn a_load_stamps_the_key_it_built_for_the_position() {
        const SRC: &str = "table 50100 Row { fields { field(1; Code; Code[10]) { } } keys { key(PK; Code) { } } }
            codeunit 50100 Keeper { var R: Record Row; }";
        let (ws, l) = al_sema::lower::compile(
            vec![al_sema::workspace::AppSource {
                id: "a".into(),
                name: "a".into(),
                dependencies: vec![],
                files: vec![("f.al".into(), SRC.into())],
            }],
            &Default::default(),
        );
        assert!(ws.diagnostics.is_empty(), "{:?}", ws.diagnostics);
        let engine = crate::Engine::new(l.program, Vec::new());
        let at = engine.program.objects.iter().position(|o| o.name == "Keeper").unwrap();
        let mut session = crate::Session::new(engine);
        let Value::Record(rec) = session.codeunit_instance(at).borrow().globals[0].clone() else {
            panic!("a record")
        };
        let t = session.table(&rec).expect("the table");
        let mut row = rec.borrow().fields.to_vec();
        row[t.keys[0][0]] = Value::Code("A".into());
        let v = t
            .fields
            .iter()
            .position(|f| f.id == 2_000_000_005)
            .expect("SystemRowVersion");
        row[v] = Value::BigInteger(7);
        session.get_load = true;
        session.load(&rec, row).expect("the load");
        let r = rec.borrow();
        let stamped = r.version_entry.0.as_ref().expect("a stamp");
        let position = r.position.as_deref().expect("a position");
        assert!(
            matches!(position, [Value::Code(c)] if c.as_str() == "A"),
            "{position:?}"
        );
        assert_eq!(stamped.source.key.as_ptr(), position.as_ptr());
    }
}
