//! The hidden write mark of each stored row (al-runner issue 10020): a number the runtime gives a row when it writes it,
//! which AL code never sees. The runtime reads it to tell whether a row was written since a point in time, without reading
//! the row's SystemRowVersion (an AL value whose rules are the platform's, not a write clock).
//!
//! The runtime sets the mark with the write that stamps the row ([`MemStore::note_row_write`]); the store drops it when the
//! row leaves its key (Insert, Delete, DeleteAll, Rename), so a row that a write without a mark puts there reads 0. The
//! marks are part of the transaction, like the rows: a commit keeps them, a rollback puts back the committed ones, and a
//! snapshot or clone holds them. A store built from bytes or thawed from a frozen store starts without marks: each of its
//! rows was written before the session that reads it began, so it reads 0, below any mark a reader holds.

use super::{Key, MemStore, Slot, slot};
use crate::{AccessContext, TableDef, Value};

/// The write mark of each row that has one, by table and primary key.
pub(super) type RowWrites = crate::pmap::PMap<(Slot, Key), i64>;

impl MemStore {
    /// Gives the row of `t` with primary key `pk` the write mark `mark` (al-vm `Session::note_row_write`, called by every
    /// write that stamps the row).
    pub fn note_row_write(&mut self, cx: &AccessContext, t: &TableDef, pk: &[Value], mark: i64) {
        self.row_writes.insert((slot(cx, t), Key::of(t, pk.to_vec())), mark);
    }

    /// The write mark of the row of `t` with primary key `pk`: 0 for a row no marked write wrote (and for no row).
    pub fn row_write(&self, cx: &AccessContext, t: &TableDef, pk: &[Value]) -> i64 {
        self.row_writes
            .get(&(slot(cx, t), Key::of(t, pk.to_vec())))
            .copied()
            .unwrap_or(0)
    }

    /// The row with key `k` left its place (or a new row took it): it has no mark until a marked write gives it one.
    pub(super) fn drop_row_write(&mut self, cx: &AccessContext, t: &TableDef, k: &Key) {
        if !self.row_writes.is_empty() {
            self.row_writes.remove(&(slot(cx, t), k.clone()));
        }
    }
}

#[cfg(test)]
mod tests {
    use crate::contract::{cx, row, table};
    use crate::memory::MemStore;
    use crate::{SnapshotStore, Store};
    use al_builtins::value::Value;

    fn pk(no: &str) -> Vec<Value> {
        vec![Value::Code(no.into())]
    }

    #[test]
    fn a_row_keeps_its_mark_through_a_modify_and_loses_it_when_it_leaves_its_key() {
        let (t, cx) = (table(), cx("C"));
        let mut s = MemStore::default();
        s.insert(&cx, &t, row("A", 1, 1)).unwrap();
        assert_eq!(s.row_write(&cx, &t, &pk("A")), 0);
        s.note_row_write(&cx, &t, &pk("A"), 5);
        s.modify(&cx, &t, row("A", 2, 1)).unwrap();
        assert_eq!(
            s.row_write(&cx, &t, &pk("A")),
            5,
            "a Modify without a marked write keeps the mark"
        );
        s.rename(&cx, &t, &pk("A"), row("B", 2, 1)).unwrap();
        assert_eq!((s.row_write(&cx, &t, &pk("A")), s.row_write(&cx, &t, &pk("B"))), (0, 0));
        s.note_row_write(&cx, &t, &pk("B"), 6);
        s.delete(&cx, &t, &pk("B")).unwrap();
        s.insert(&cx, &t, row("B", 1, 1)).unwrap();
        assert_eq!(
            s.row_write(&cx, &t, &pk("B")),
            0,
            "a new row on the key starts without a mark"
        );
        s.note_row_write(&cx, &t, &pk("B"), 7);
        s.delete_all(&cx, &t, &[]).unwrap();
        s.insert(&cx, &t, row("B", 1, 1)).unwrap();
        assert_eq!(s.row_write(&cx, &t, &pk("B")), 0, "DeleteAll drops the marks");
    }

    #[test]
    fn the_marks_follow_the_rows_through_commit_rollback_and_snapshot() {
        let (t, cx) = (table(), cx("C"));
        let mut s = MemStore::default();
        s.insert(&cx, &t, row("A", 1, 1)).unwrap();
        s.note_row_write(&cx, &t, &pk("A"), 3);
        s.commit();
        let snap = s.snapshot();
        s.note_row_write(&cx, &t, &pk("A"), 4);
        s.rollback();
        assert_eq!(s.row_write(&cx, &t, &pk("A")), 3);
        s.note_row_write(&cx, &t, &pk("A"), 9);
        s.restore(snap);
        assert_eq!(s.row_write(&cx, &t, &pk("A")), 3);
    }
}
