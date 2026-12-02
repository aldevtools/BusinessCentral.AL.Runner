//! Whether a stored row was written since a point in time, read from its hidden write mark (al-data `row_writes.rs`,
//! al-runner issue 10020), not from its SystemRowVersion.
//!
//! Every write that stamps a row gives it a mark ([`StampedWrite`]): the Insert, the Modify that hands out a row
//! version, the Rename and the Rename of a related row (`records/op_inner.rs`, `rename.rs`). The mark is the session's
//! write clock (al-data `WriteClock`, moved where the write stamps the row), so a point in time is a value of that clock
//! (`Session::write_mark`), not a SystemRowVersion. A write that stamps nothing (a Modify that changes nothing, a
//! temporary table that never stamps, a table without a row version, a platform row the runtime writes) leaves the mark
//! as it was; a write that puts a new row on a key (an Insert, a Rename) clears it first, in the store. Page code that asks whether a row was
//! written reads the mark ([`Session::row_written_at`], [`Session::db_row_written_at`]); page code that reads the
//! SystemRowVersion as a value reads the field.

use crate::Session;
use crate::records::Rec;
use al_builtins::native::Signal;
use al_builtins::value::Value;
use al_data::memory::MemStore;
use al_data::{AccessContext, TableDef};

/// The write mark a write that stamped `row` gives the row once the store took it: the write clock's `mark` of the stamp,
/// under the row's primary key (`None` for a write that stamped nothing). Taken before the write, which consumes the row.
pub(crate) struct StampedWrite {
    pk: Vec<Value>,
    mark: i64,
}

impl StampedWrite {
    pub(crate) fn of(t: &TableDef, row: &[Value], mark: Option<i64>) -> Option<StampedWrite> {
        Some(StampedWrite {
            mark: mark?,
            pk: t.primary_key(row),
        })
    }

    /// After the store took the row: its write mark becomes the stamp's.
    pub(crate) fn note(self, store: &mut MemStore, cx: &AccessContext, t: &TableDef) {
        store.note_row_write(cx, t, &self.pk, self.mark);
    }
}

impl Session {
    /// Runs the row version bump `bump` and gives its result with the write clock's mark of the stamp it gave (`None` when it
    /// gave none): taken right after the bump, before any other write can move the clock.
    pub(crate) fn marked<T>(&mut self, bump: impl FnOnce(&mut Self) -> Option<T>) -> (Option<T>, Option<i64>) {
        let bumped = bump(self);
        let mark = bumped.as_ref().map(|_| self.writes.mark().0);
        (bumped, mark)
    }

    /// After the store took a row a stamping write wrote (`marked`, `None` for a write that stamped nothing): the row's
    /// write mark becomes the stamp's.
    pub(crate) fn note_stamped(
        &mut self,
        rec: &Rec,
        cx: &AccessContext,
        t: &TableDef,
        marked: Option<StampedWrite>,
    ) -> Result<(), Signal> {
        if let Some(m) = marked {
            m.note(self.store_for(rec)?, cx, t);
        }
        Ok(())
    }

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
    t.fields.iter().any(|f| f.id == crate::hostvalues::SYSTEM_ROW_VERSION)
}

#[cfg(test)]
mod tests;
