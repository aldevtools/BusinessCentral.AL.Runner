//! Whether a stored row was written since a point in time, read from its hidden write mark (al-data `row_writes.rs`,
//! al-runner issue 10020), not from its SystemRowVersion.
//!
//! Every write that stamps a row gives it a mark: the Insert, the Modify that hands out a row version, the Rename and the
//! Rename of a related row (`records/op_inner.rs`, `rename.rs`). The mark is the session's write clock (al-data
//! `WriteClock`, moved where the write stamps the row; `Session::marked`), handed to the store right before the write
//! (al-data `MemStore::mark_next_write`), so a point in time is a value of that clock (`Session::write_mark`), not a
//! SystemRowVersion. A row an earlier session wrote (a carried baseline, a moved temporary table) reads 0 in this one:
//! its mark holds that session's clock. A write that stamps nothing (a Modify that changes nothing, a temporary table
//! with an SQLTimestamp field, a table without a row version, a platform row the runtime writes) leaves a row's mark as it
//! was (a temporary table without an SQLTimestamp field never stamps either, but still counts a version and marks, as on main),
//! and a row it puts on a key (an Insert, a Rename) has none. Page code that asks whether a row was written reads the
//! mark ([`Session::row_written_at`], [`Session::db_row_written_at`]); page code that reads the SystemRowVersion as a
//! value reads the field.

use crate::Session;
use crate::records::Rec;
use al_builtins::native::Signal;
use al_builtins::value::Value;
use al_data::memory::RowMark;
use al_data::{AccessContext, TableDef};

impl Session {
    /// Runs the row version bump `bump` and gives its result with the write clock's mark of the stamp it gave (`None` when it
    /// gave none): taken right after the bump, before any other write can move the clock. The caller hands it to the store
    /// right before the write (`MemStore::mark_next_write`).
    pub(crate) fn marked<T>(&mut self, bump: impl FnOnce(&mut Self) -> Option<T>) -> (Option<T>, Option<RowMark>) {
        let bumped = bump(self);
        let mark = bumped.as_ref().map(|_| self.writes.stamp());
        (bumped, mark)
    }

    /// The write mark of the stored row of `rec`'s table with `row`'s primary key, in `rec`'s store and company: 0 for a row
    /// no stamping write of this session wrote; `None` for a table without a SystemRowVersion (nothing stamps its rows).
    pub(crate) fn row_written_at(&mut self, rec: &Rec, t: &TableDef, row: &[Value]) -> Result<Option<i64>, Signal> {
        if !has_row_version(t) {
            return Ok(None);
        }
        let (cx, clock) = (self.cx_for(rec, t)?, self.writes);
        Ok(Some(self.store_for(rec)?.row_write(
            &cx,
            t,
            &t.primary_key(row),
            &clock,
        )))
    }

    /// [`Session::row_written_at`] for a row of the database, in the access context `cx`.
    pub(crate) fn db_row_written_at(&mut self, cx: &AccessContext, t: &TableDef, row: &[Value]) -> Option<i64> {
        let clock = self.writes;
        has_row_version(t).then(|| self.store.row_write(cx, t, &t.primary_key(row), &clock))
    }
}

fn has_row_version(t: &TableDef) -> bool {
    t.fields.iter().any(|f| f.id == crate::hostvalues::SYSTEM_ROW_VERSION)
}

#[cfg(test)]
mod tests;
