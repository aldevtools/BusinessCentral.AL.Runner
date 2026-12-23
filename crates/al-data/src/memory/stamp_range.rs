//! Whether a table holds a DateTime of a range in one field, for a decision of the VM (al-vm `install_rows.rs`: did install
//! code write a row of the table?). The answer is kept until the table changes, so a loop of `Next` scans the table once,
//! and a write of one row carries it over where the rows written tell the answer (`insert`, `modify`, `delete`).

use super::{MemStore, Slot, slot};
use crate::Row;
use crate::{AccessContext, TableDef};
use al_builtins::value::Value;

fn holds(row: &[Value], field: usize, ranges: &[(i64, i64)]) -> bool {
    matches!(row.get(field), Some(Value::DateTime(v)) if ranges.iter().any(|(from, to)| (from..=to).contains(&v)))
}

/// The last question of each table: the stamp of the table then, the field, the DateTime ranges, and the answer.
pub(super) type StampRanges = std::collections::HashMap<Slot, KeptRange>;
pub(super) type KeptRange = (u64, usize, Vec<(i64, i64)>, bool);

impl MemStore {
    /// Whether a row of table `t` holds a DateTime of one of `ranges` in the field at `field`, read with no access counted.
    /// The rows of the backing are not looked at: only a table the store holds itself has rows a session wrote.
    pub fn holds_datetime_in(&self, cx: &AccessContext, t: &TableDef, field: usize, ranges: &[(i64, i64)]) -> bool {
        let slot = slot(cx, t);
        let Some(table) = self.tables.get(&slot) else {
            return false;
        };
        let stamp = self.stamp_of(&slot, &self.versions);
        let mut kept = self.stamp_ranges.borrow_mut();
        if let Some((at, asked, of, answer)) = kept.get(&slot)
            && (*at, *asked, of.as_slice()) == (stamp, field, ranges)
        {
            return *answer;
        }
        let mut rows = table.rows();
        let answer = rows.any(|row| holds(row, field, ranges));
        kept.insert(slot, (stamp, field, ranges.to_vec(), answer));
        answer
    }

    /// The kept answer of the table in `slot`, when it is that of the rows now: taken before a write of one row.
    pub(super) fn kept_range(&self, slot: &Slot) -> Option<KeptRange> {
        let stamp = self.stamp_of(slot, &self.versions);
        let kept = self.stamp_ranges.borrow();
        kept.get(slot).filter(|k| k.0 == stamp).cloned()
    }

    /// The answer `before` the write that removed the row `removed` and added the row `added`, kept for the rows now, unless
    /// only a scan tells it: the row removed held the range and the row added does not.
    pub(super) fn keep_range(&mut self, slot: Slot, before: Option<KeptRange>, removed: Option<&Row>, added: bool) {
        let Some((_, field, ranges, found)) = before else {
            return;
        };
        if !added && found && removed.is_some_and(|r| holds(r, field, &ranges)) {
            return;
        }
        let stamp = self.stamp_of(&slot, &self.versions);
        let answer = found || added;
        self.stamp_ranges.get_mut().insert(slot, (stamp, field, ranges, answer));
    }
}

/// Whether `row` holds a DateTime the question of `kept` asks for.
pub(super) fn row_in_range(kept: &Option<KeptRange>, row: &Row) -> bool {
    kept.as_ref()
        .is_some_and(|(_, field, ranges, _)| holds(row, *field, ranges))
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::Store;
    use crate::contract::{cx, row, table};

    const RANGE: [(i64, i64); 1] = [(10, 20)];

    fn stamped(no: &str, at: i64) -> Vec<Value> {
        let mut r = row(no, 0, 0);
        r[1] = Value::DateTime(at);
        r
    }

    /// The answer the store still holds for the table's current rows: `None` means the next question scans the table.
    fn kept(s: &MemStore) -> Option<bool> {
        let slot = slot(&cx("A"), &table());
        let stamp = s.stamp_of(&slot, &s.versions);
        s.stamp_ranges.borrow().get(&slot).filter(|k| k.0 == stamp).map(|k| k.3)
    }

    /// A loop that writes between two reads must not scan the whole table for each read.
    #[test]
    fn a_write_of_one_row_keeps_the_answer_where_the_row_tells_it() {
        let (cx, t) = (cx("A"), table());
        let mut s = MemStore::default();
        let ask = |s: &MemStore| s.holds_datetime_in(&cx, &t, 1, &RANGE);
        s.insert(&cx, &t, stamped("a", 1)).unwrap();
        assert!(!ask(&s));
        s.insert(&cx, &t, stamped("b", 2)).unwrap();
        assert_eq!(kept(&s), Some(false), "insert outside");
        s.insert(&cx, &t, stamped("c", 15)).unwrap();
        assert_eq!(kept(&s), Some(true), "insert inside");
        s.modify(&cx, &t, stamped("a", 3)).unwrap();
        assert_eq!(kept(&s), Some(true), "modify of a row outside");
        s.modify(&cx, &t, stamped("c", 16)).unwrap();
        assert_eq!(kept(&s), Some(true), "modify that stays inside");
        s.delete(&cx, &t, &t.primary_key(&stamped("b", 0))).unwrap();
        assert_eq!(kept(&s), Some(true), "delete of a row outside");
        s.modify(&cx, &t, stamped("c", 4)).unwrap();
        assert_eq!(kept(&s), None, "modify that leaves the range");
        assert!(!ask(&s));
        s.modify(&cx, &t, stamped("a", 12)).unwrap();
        assert_eq!(kept(&s), Some(true), "modify into the range");
        s.delete(&cx, &t, &t.primary_key(&stamped("a", 0))).unwrap();
        assert_eq!(kept(&s), None, "delete of a row inside");
        assert!(!ask(&s));
    }
}
