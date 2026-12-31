//! The store writes of the record methods: one row inserted, modified, renamed or deleted, and the rows of a delete in one step.
//!
//! Each marks the row as `row_writes.rs` asks, writes it, and hands it to the recorder of record events (`capture/events.rs`),
//! which wants nothing while no request asks for them. What a write means for transactions, locks and buffers is the caller's
//! (`op_inner.rs`, `Session::delete_row`, `delete_all.rs`, `autoinc.rs`). Entry points: `Session::store_insert`,
//! `store_modify`, `store_rename`, `store_delete`, `store_delete_all`.

use super::*;
use crate::bgsession::BgWrite;
use crate::pages::key_spelling::respelled;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::value::VersionHow;
use al_data::memory::RowMark;
use al_data::{AccessContext, StoreError};

fn refused(e: StoreError) -> Signal {
    Signal::unsupported(format!("{e}"))
}

impl Session {
    /// Inserts `row` into the table `t` of `rec`. The second answer is al-data `MemStore::insert_appending`'s for `appends`.
    pub(super) fn store_insert(
        &mut self,
        rec: &Rec,
        cx: &AccessContext,
        t: &TableDef,
        row: Vec<Value>,
        mark: Option<RowMark>,
        appends: bool,
    ) -> Result<(InsertOutcome, bool), Signal> {
        let after = self.cap_row_copy(&row);
        self.bg_store_write(BgWrite::Insert, rec, t);
        let store = self.store_used(rec, RowUse::ByAnswer)?;
        store.mark_next_write(mark);
        let done = store.insert_appending(cx, t, row, appends).map_err(refused)?;
        self.bg_write_done();
        if matches!(done.0, InsertOutcome::Inserted) {
            self.cap_row_stored(t, None, after);
            if self.ret_used {
                self.note_inserts_sent(rec, t);
            }
        } else {
            crate::variant_copy::note_row_shown(rec);
        }
        Ok(done)
    }

    /// What a Modify of a database row leaves of the stored row `old` in `stored`, the row it writes: a rolled time
    /// (`sqltime::keep_rolled`), and the spelling of a Code or Text of the primary key when `rec` holds the current version of
    /// the row (`holds_current_version`). Every other Modify writes the buffer's spelling, and so does a temporary table
    /// (corpus-pr3114:"Write Collation Pairs"/KeptSpellingByArrival, KeptSpellingTrailingBlank).
    pub(super) fn keep_stored_parts(
        &mut self,
        rec: &Rec,
        t: &TableDef,
        old: &[Value],
        stored: &mut [Value],
        read_rolled: bool,
        stamped_over: Option<&(usize, Value)>,
    ) -> Result<(), Signal> {
        crate::sqltime::keep_rolled(old, stored, read_rolled)?;
        if !self.pages.spelling.writes_new(rec)
            && t.keys[0].iter().any(|&i| respelled(&old[i], &stored[i]))
            && self.holds_current_version(rec, t, old, stamped_over)
        {
            assume(Assumption::LatinAccentOrder);
            let key = t.keys[0].iter().map(|&i| stored[i].clone()).collect();
            self.pages.spelling.note_kept(rec, key);
            for &i in &t.keys[0] {
                stored[i] = old[i].clone();
            }
        }
        Ok(())
    }

    /// Whether the variable `rec` got the version the stored row `old` has now from a read or from its own write
    /// ([`al_builtins::value::RecordState::row_id`]): filters, Reset, Init and a failed Get leave it, Clear and a write by
    /// another variable end it (corpus-pr3114:"Write Collation Pairs"/KeptSpellingByStepAfterGet). The version of an Insert,
    /// in the variable and in every copy of it, counts once the row is sent (`insert_unsent`). A version a RecordRef read
    /// counts, also at a Modify through the RecordRef (corpus-pr3114:"Write Collation Routes"/ModifyAfterARecordRefRead), and
    /// one that went through a temporary table (ModifyAfterATemporaryVariable, `note_temporary_write`). A version that came
    /// with TransferFields counts only when LockTable is all the variable ran after it (KeptSpellingByArrival).
    ///
    /// `stamped_over` is the version the Modify replaced in the buffer, `None` when it left the buffer's version.
    fn holds_current_version(
        &self,
        rec: &Rec,
        t: &TableDef,
        old: &[Value],
        stamped_over: Option<&(usize, Value)>,
    ) -> bool {
        let r = rec.borrow();
        let version = crate::version_entry::row_version(t, old);
        if version == 0 {
            return false;
        }
        if r.row_id != crate::version_entry::held_row(t, old) {
            let ran = |ops: &[RecordOp]| r.methods.others_are(ops);
            let buffer = match stamped_over {
                Some((_, Value::BigInteger(v))) => *v,
                _ => crate::version_entry::row_version(t, &r.fields),
            };
            return buffer == version
                && (ran(&[RecordOp::TransferFields, RecordOp::LockTable])
                    || ran(&[RecordOp::Clear, RecordOp::TransferFields, RecordOp::LockTable]));
        }
        self.entry_counts(t, &r, version)
            .unwrap_or_else(|| self.pages.spelling.went_through_temporary(version))
    }

    /// Whether the read or write that gave the buffer `r` the row version `version` gave it to BC's variable too: every one
    /// but an Insert BC has not sent yet. `None`: the buffer has no entry of that version.
    fn entry_counts(&self, t: &TableDef, r: &RecordState, version: i64) -> Option<bool> {
        let entry = (r.version_entry.0.as_ref()).filter(|e| e.source.version == version)?;
        let inserted = matches!(entry.source.how, VersionHow::OwnInsert | VersionHow::OtherInsert);
        Some(!inserted || !self.insert_unsent(t, &r.company, version))
    }

    /// Whether BC still buffers the row the open transaction inserted into `t` at the row version `version`. A Commit and the
    /// reads and writes of the same table that take its rows out of `pending_inserts` (`note_row_versions`,
    /// `note_read_for_row_versions`) send it, and so do those of `note_inserts_sent`. Another plain Insert, an operation on
    /// another table and a Codeunit.Run do not (measured for corpus PR 3114). The Insert into a table with a Blob or an
    /// AutoIncrement field is sent at once (`TableFacts::insert_unqueued`).
    fn insert_unsent(&self, t: &TableDef, company: &Option<String>, version: i64) -> bool {
        if self.engine.table_facts[t.object as usize].insert_unqueued {
            return false;
        }
        let open = &self.tx.open;
        let pending = (open.row_versions.pending_inserts.iter())
            .any(|(o, c, first, last)| *o == t.object && c == company && (*first..=*last).contains(&version));
        let sent = open.inserts_sent.get(t.object, company).copied();
        pending && version > sent.unwrap_or(0)
    }

    /// The temporary record `rec` is about to be written: the row keeps the row version of `rec`, but no entry says how `rec`
    /// got it. So a version that counts is noted for the variables that take it from the temporary table
    /// (corpus-pr3114:"Write Collation Routes"/ModifyAfterATemporaryVariable).
    pub(super) fn note_temporary_write(&mut self, t: &TableDef, rec: &Rec) {
        let r = rec.borrow();
        let version = crate::version_entry::row_version(t, &r.fields);
        let respellable = |i: &usize| matches!(r.fields[*i], Value::Text(_) | Value::Code(_));
        if version != 0 && t.keys[0].iter().any(respellable) && self.entry_counts(t, &r, version) == Some(true) {
            self.pages.spelling.note_through_temporary(version);
        }
    }

    /// An Insert whose result the code uses, or a ModifyAll or DeleteAll, also one that finds no row, sent every row inserted
    /// so far into the table `t` of `rec` (`insert_unsent`). Kept apart from `pending_inserts`, which also decides
    /// `Database.LastUsedRowVersion`: what these do to that value is not measured.
    pub(super) fn note_inserts_sent(&mut self, rec: &Rec, t: &TableDef) {
        let r = rec.borrow();
        if !r.temporary {
            *self.tx.open.inserts_sent.entry(t.object, &r.company) = self.next_row_version;
        }
    }

    /// Writes `row` over the stored row with its primary key.
    pub(super) fn store_modify(
        &mut self,
        rec: &Rec,
        cx: &AccessContext,
        t: &TableDef,
        row: Vec<Value>,
        mark: Option<RowMark>,
    ) -> Result<WriteOutcome, Signal> {
        let after = self.cap_row_copy(&row);
        let before = (after.as_deref()).and_then(|r| self.cap_row_before(rec, cx, t, &t.primary_key(r)));
        self.bg_store_write(BgWrite::Modify, rec, t);
        let store = self.store_for(rec)?;
        store.mark_next_write(mark);
        let done = store.modify(cx, t, row).map_err(refused)?;
        self.bg_write_done();
        if matches!(done, WriteOutcome::Done) {
            self.cap_row_stored(t, before, after);
        }
        Ok(done)
    }

    /// Writes `row` over the stored row `old_pk`, under its own primary key. `same_key`: that is the key the row has.
    pub(super) fn store_rename(
        &mut self,
        rec: &Rec,
        cx: &AccessContext,
        t: &TableDef,
        (old_pk, same_key): (&[Value], bool),
        row: Vec<Value>,
        mark: Option<RowMark>,
    ) -> Result<RenameOutcome, Signal> {
        if same_key {
            return Ok(match self.store_modify(rec, cx, t, row, mark)? {
                WriteOutcome::Done => RenameOutcome::Renamed,
                WriteOutcome::NotFound => RenameOutcome::NotFound,
            });
        }
        let (before, after) = (self.cap_row_before(rec, cx, t, old_pk), self.cap_row_copy(&row));
        self.bg_store_write(BgWrite::Rename, rec, t);
        let store = self.store_for(rec)?;
        store.mark_next_write(mark);
        let done = store.rename(cx, t, old_pk, row).map_err(refused)?;
        self.bg_write_done();
        if matches!(done, RenameOutcome::Renamed) {
            self.cap_row_stored(t, before, after);
        }
        Ok(done)
    }

    /// Deletes the stored row `pk`.
    pub(super) fn store_delete(
        &mut self,
        rec: &Rec,
        cx: &AccessContext,
        t: &TableDef,
        pk: &[Value],
    ) -> Result<WriteOutcome, Signal> {
        let before = self.cap_row_before(rec, cx, t, pk);
        self.bg_store_write(BgWrite::Delete, rec, t);
        let done = self.store_for(rec)?.delete(cx, t, pk).map_err(refused)?;
        self.bg_write_done();
        if matches!(done, WriteOutcome::Done) {
            self.cap_row_stored(t, before, None);
        }
        Ok(done)
    }

    /// Deletes the rows of `t` that pass `filters` in one step.
    pub(crate) fn store_delete_all(
        &mut self,
        rec: &Rec,
        cx: &AccessContext,
        t: &TableDef,
        filters: &[FieldFilter],
    ) -> Result<(), Signal> {
        let rows = self.cap_rows_before(rec, cx, t, filters);
        self.bg_store_write(BgWrite::DeleteAll, rec, t);
        self.store_for(rec)?.delete_all(cx, t, filters).map_err(refused)?;
        self.bg_write_done();
        self.cap_rows_deleted(rows);
        Ok(())
    }
}
