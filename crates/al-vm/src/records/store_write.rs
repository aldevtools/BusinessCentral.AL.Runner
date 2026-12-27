//! The store writes of the record methods: one row inserted, modified, renamed or deleted, and the rows of a delete in one step.
//!
//! Each marks the row as `row_writes.rs` asks, writes it, and hands it to the recorder of record events (`capture/events.rs`),
//! which wants nothing while no request asks for them. What a write means for transactions, locks and buffers is the caller's
//! (`op_inner.rs`, `Session::delete_row`, `delete_all.rs`, `autoinc.rs`). Entry points: `Session::store_insert`,
//! `store_modify`, `store_rename`, `store_delete`, `store_delete_all`.

use super::*;
use crate::bgsession::BgWrite;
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
        let store = self.store_for(rec)?;
        store.mark_next_write(mark);
        let done = store.insert_appending(cx, t, row, appends).map_err(refused)?;
        self.bg_write_done();
        if matches!(done.0, InsertOutcome::Inserted) {
            self.cap_row_stored(t, None, after);
        }
        Ok(done)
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
        let deleted = self.store_for(rec)?.delete_all(cx, t, filters).map_err(refused)?;
        self.bg_write_done();
        self.cap_rows_deleted(rows);
        // The note of this DeleteAll is the last one of the table that has not ended.
        if !rec.borrow().temporary
            && let Some(note) = self
                .tx
                .open
                .writes
                .iter_mut()
                .rev()
                .find(|w| w.table == t.object && w.kind == crate::state::TxWriteKind::DeleteAll && w.bulk.is_none())
        {
            note.bulk_shape.one_step_rows = deleted;
        }
        Ok(())
    }
}
