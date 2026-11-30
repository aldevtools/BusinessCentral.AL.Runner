//! Writing new values into columns of one stored row that no AL write made: the row version a row takes when BC sends it
//! (al-vm `records/row_version_send.rs`). Entry point: `MemStore::restamp`. Unit tests: `memory/tests/restamp_tests.rs`.
//!
//! Such a write is no change of the table by code: the change counter, which readers compare to tell whether code wrote
//! (`MemStore::change_counter`), the write count and the tables changed since a counter (`write_stamp`) stay. The table's stamp moves, so every read that keeps a result per
//! table stamp (a scan's rows, a query's result) reads again, and so does every cached order on a restamped column.

use super::{Key, MemStore, Slot, next_stamp, slot};
use crate::{AccessContext, TableDef, Value};

impl MemStore {
    /// Sets the columns `cols` of the stored row of `t` with primary key `pk` to `value`. Returns whether the row is there
    /// (a virtual table's row never is).
    pub fn restamp(&mut self, cx: &AccessContext, t: &TableDef, pk: &[Value], cols: &[usize], value: &Value) -> bool {
        let _fp = self.footprint_note(cx, t, Some(pk), super::footprint::Touch::Modify);
        let k = Key::of(t, pk.to_vec());
        if self.virtual_of(t).is_some() || !self.table(cx, t).is_some_and(|m| m.contains_key(&k)) {
            return false;
        }
        let Some(row) = self.table_mut(cx, t).get_mut(&k) else {
            return false;
        };
        for &i in cols {
            if let Some(v) = row.get_mut(i) {
                *v = value.clone();
            }
        }
        let sl = slot(cx, t);
        let stamp = next_stamp();
        for j in self.orders_on(&sl, cols) {
            self.moves.insert((sl.clone(), j), stamp);
        }
        let before = self.write_stamp(&sl, self.stamp_of(&sl, &self.versions));
        self.restamped.insert(sl.clone(), (stamp, before));
        self.versions.insert(sl, stamp);
        true
    }

    /// The stamp of the last write of table `sl` whose `versions` stamp is `v`: the stamp before the restamps that gave it
    /// `v`, so the tables changed since a change counter (`tables_changed_since`, `tables_rolled_back_since`) leave a
    /// restamp out.
    pub(super) fn write_stamp(&self, sl: &Slot, v: u64) -> u64 {
        match self.restamped.get(sl) {
            Some(&(given, before)) if given == v => before,
            _ => v,
        }
    }

    /// The key indexes of table `sl` with a cached order on one of the columns `cols`.
    fn orders_on(&self, sl: &Slot, cols: &[usize]) -> Vec<usize> {
        self.order_cache
            .borrow()
            .iter()
            .filter(|((s, _), kept)| s == sl && kept.iter().any(|e| e.fields.iter().any(|f| cols.contains(f))))
            .map(|((_, j), _)| *j)
            .collect()
    }
}
