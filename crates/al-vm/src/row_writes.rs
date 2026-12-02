//! Whether a stored row was written since a point in time, read from its hidden write mark (al-data `row_writes.rs`,
//! al-runner issue 10020), not from its SystemRowVersion.
//!
//! Every write that stamps a row gives it a mark ([`StampedWrite`]): the Insert, the Modify that hands out a row
//! version, the Rename and the Rename of a related row (`records/op_inner.rs`, `rename.rs`). The mark is the value the
//! write stamped, from the session's row version clock, so a point in time is a value of that clock
//! (`Session::write_mark`). A write that stamps nothing (a Modify that changes nothing, a temporary table that never
//! stamps, a table without a row version, a platform row the runtime writes) leaves the mark as it was; a write that
//! puts a new row on a key (an Insert, a Rename) clears it first, in the store. Page code that asks whether a row was
//! written reads the mark ([`Session::row_written_at`], [`Session::db_row_written_at`]); page code that reads the
//! SystemRowVersion as a value reads the field.

use crate::Session;
use crate::records::Rec;
use al_builtins::native::Signal;
use al_builtins::value::Value;
use al_data::memory::MemStore;
use al_data::{AccessContext, TableDef};

/// The write mark a write that stamped `row` gives the row once the store took it: the stamp, under the row's primary key
/// (`None` for a table without a SystemRowVersion). Taken before the write, which consumes the row.
pub(crate) struct StampedWrite {
    pk: Vec<Value>,
    stamp: i64,
}

impl StampedWrite {
    pub(crate) fn of(t: &TableDef, row: &[Value]) -> Option<StampedWrite> {
        let stamp = crate::stale_rename::row_version(t, row)?;
        Some(StampedWrite {
            pk: t.primary_key(row),
            stamp,
        })
    }

    /// After the store took the row: its write mark becomes the stamp.
    pub(crate) fn note(self, store: &mut MemStore, cx: &AccessContext, t: &TableDef) {
        store.note_row_write(cx, t, &self.pk, self.stamp);
    }
}

impl Session {
    /// The write mark of the stored row of `rec`'s table with `row`'s primary key, in `rec`'s store and company: 0 for a row
    /// no stamping write wrote; `None` for a table without a SystemRowVersion (nothing stamps its rows).
    pub(crate) fn row_written_at(&mut self, rec: &Rec, t: &TableDef, row: &[Value]) -> Result<Option<i64>, Signal> {
        if !has_row_version(t) {
            return Ok(None);
        }
        let cx = self.cx_for(rec, t)?;
        Ok(Some(self.store_for(rec)?.row_write(&cx, t, &t.primary_key(row))))
    }

    /// [`Session::row_written_at`] for a row of the database, in the access context `cx`.
    pub(crate) fn db_row_written_at(&self, cx: &AccessContext, t: &TableDef, row: &[Value]) -> Option<i64> {
        has_row_version(t).then(|| self.store.row_write(cx, t, &t.primary_key(row)))
    }
}

fn has_row_version(t: &TableDef) -> bool {
    t.fields.iter().any(|f| f.id == 2_000_000_005)
}

#[cfg(test)]
mod tests;
