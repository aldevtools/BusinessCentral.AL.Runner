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

/// Whether two spellings of a key value differ in more than case and trailing blanks, so that the database main has finds no
/// row by the other one (`SS` for `ß`, `AE` for `Æ`).
fn other_letters(a: &Value, b: &Value) -> bool {
    let ((Value::Text(a), Value::Text(b)) | (Value::Code(a), Value::Code(b))) = (a, b) else {
        return false;
    };
    a.trim_end().to_lowercase() != b.trim_end().to_lowercase()
}

/// Whether a variable holds the row version the stored row has now.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Given {
    Yes,
    No,
    /// The rows that waited may not be one batch on BC ([`insert_buffer::FollowedBatch::doubt`]).
    Unmeasured,
}

impl Given {
    fn when(yes: bool) -> Given {
        if yes { Given::Yes } else { Given::No }
    }
}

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
        } else {
            crate::variant_copy::note_row_shown(rec);
        }
        Ok(done)
    }

    /// What a Modify of a database row leaves of the stored row `old` in `stored`, the row it writes: a rolled time
    /// (`sqltime::keep_rolled`), and the spelling of a Code or Text of the primary key when `rec` holds the current version of
    /// the row (`holds_current_version`). Every other Modify writes the buffer's spelling, and so does a temporary table
    /// (corpus-pr3114:"Write Collation Pairs"/KeptSpellingByArrival, KeptSpellingTrailingBlank).
    ///
    /// Where no cell says whether `rec` holds that version (`Given::Unmeasured`), a Modify through another spelling keeps
    /// main's answer: `false`, no such row, where the letters differ, and the buffer's spelling where only case or trailing
    /// blanks do.
    pub(super) fn keep_stored_parts(
        &mut self,
        rec: &Rec,
        t: &TableDef,
        old: &[Value],
        stored: &mut [Value],
        read_rolled: bool,
        stamped_over: Option<&(usize, Value)>,
    ) -> Result<bool, Signal> {
        crate::sqltime::keep_rolled(old, stored, read_rolled)?;
        if !self.pages.spelling.writes_new(rec) && t.keys[0].iter().any(|&i| respelled(&old[i], &stored[i])) {
            // On a table with an AutoIncrement field BC raises an error instead, which is not built (al-runner issue
            // 12682): main's answer (corpus-pr3114:"Write Collation Send Kinds"/AutoIncrementTableRefusesARespelledKey).
            let schema = self.engine.program.objects[t.object as usize].table.as_ref();
            let auto_increment = schema.is_some_and(|s| s.fields.iter().any(|f| f.auto_increment));
            let given = self.holds_current_version(rec, t, old, stamped_over);
            if given == Given::Unmeasured || auto_increment {
                return Ok(!t.keys[0].iter().any(|&i| other_letters(&old[i], &stored[i])));
            }
            if given == Given::Yes {
                assume(Assumption::LatinAccentOrder);
                let key = t.keys[0].iter().map(|&i| stored[i].clone()).collect();
                self.pages.spelling.note_kept(rec, key);
                for &i in &t.keys[0] {
                    stored[i] = old[i].clone();
                }
            }
        }
        Ok(true)
    }

    /// Whether the variable `rec` got the version the stored row `old` has now from a read or from its own write
    /// ([`al_builtins::value::RecordState::row_id`]): filters, Reset, Init and a failed Get leave it, Clear and a write by
    /// another variable end it (corpus-pr3114:"Write Collation Pairs"/KeptSpellingByStepAfterGet). The version of an Insert,
    /// in the variable and in every copy of it, counts as `insert_gave_version` says. A version a RecordRef read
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
    ) -> Given {
        let r = rec.borrow();
        let version = crate::version_entry::row_version(t, old);
        if version == 0 {
            return Given::No;
        }
        if r.row_id != crate::version_entry::held_row(t, old) {
            let ran = |ops: &[RecordOp]| r.methods.others_are(ops);
            let buffer = match stamped_over {
                Some((_, Value::BigInteger(v))) => *v,
                _ => crate::version_entry::row_version(t, &r.fields),
            };
            return Given::when(
                buffer == version
                    && (ran(&[RecordOp::TransferFields, RecordOp::LockTable])
                        || ran(&[RecordOp::Clear, RecordOp::TransferFields, RecordOp::LockTable])),
            );
        }
        self.entry_counts(t, &r, version)
            .unwrap_or_else(|| Given::when(self.pages.spelling.went_through_temporary(version)))
    }

    /// Whether the read or write that gave the buffer `r` the row version `version` gave it to BC's variable too: every one
    /// but an Insert, which `insert_gave_version` answers. `None`: the buffer has no entry of that version.
    fn entry_counts(&self, t: &TableDef, r: &RecordState, version: i64) -> Option<Given> {
        let entry = (r.version_entry.0.as_ref()).filter(|e| e.source.version == version)?;
        let inserted = matches!(entry.source.how, VersionHow::OwnInsert | VersionHow::OtherInsert);
        Some(if inserted {
            self.insert_gave_version(t.object, &r.company, version)
        } else {
            Given::Yes
        })
    }

    /// Whether the plain Insert that gave the row of `table` the version `version` gave it to the variable too. BC queues
    /// such Inserts (`insert_buffer.rs`), and a send gives the version to the last queued row only: the 5th, or the last
    /// one a step sends. A queued row has none (measured for corpus PR 3114). An Insert that is not queued is followed by
    /// no batch. While BC's count of the queue is unknown (`send_queue_unsure`), it is unmeasured, also for a row that waits.
    fn insert_gave_version(&self, table: u32, company: &Option<String>, version: i64) -> Given {
        if self.pages.spelling.is_unsure(version) {
            return Given::Unmeasured;
        }
        if self.queue_holds_version(table, company, version) {
            return Given::No;
        }
        match self.tx.followed.batch(table, company, version) {
            Some(b) if b.doubt => Given::Unmeasured,
            Some(b) if version != b.last => Given::No,
            _ => Given::Yes,
        }
    }

    /// The temporary record `rec` is about to be written: the row keeps the row version of `rec`, but no entry says how `rec`
    /// got it. So a version that counts is noted for the variables that take it from the temporary table
    /// (corpus-pr3114:"Write Collation Routes"/ModifyAfterATemporaryVariable).
    pub(super) fn note_temporary_write(&mut self, t: &TableDef, rec: &Rec) {
        let r = rec.borrow();
        let version = crate::version_entry::row_version(t, &r.fields);
        let respellable = |i: &usize| matches!(r.fields[*i], Value::Text(_) | Value::Code(_));
        if version != 0 && t.keys[0].iter().any(respellable) && self.entry_counts(t, &r, version) == Some(Given::Yes) {
            self.pages.spelling.note_through_temporary(version);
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
