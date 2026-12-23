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

/// The last question of each table and field: the stamp of the table then, the field, the DateTime ranges, and the answer.
pub(super) type StampRanges = std::collections::HashMap<Slot, Vec<KeptRange>>;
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
        let fields = kept.entry(slot).or_default();
        if let Some((.., answer)) = fields
            .iter()
            .find(|(at, asked, of, _)| (*at, *asked, of.as_slice()) == (stamp, field, ranges))
        {
            return *answer;
        }
        let mut rows = table.rows();
        let answer = rows.any(|row| holds(row, field, ranges));
        fields.retain(|k| k.1 != field);
        fields.push((stamp, field, ranges.to_vec(), answer));
        answer
    }

    /// The kept answers of the table in `slot` that are those of the rows now: taken before a write of one row.
    pub(super) fn kept_range(&self, slot: &Slot) -> Vec<KeptRange> {
        let kept = self.stamp_ranges.borrow();
        let Some(fields) = kept.get(slot) else {
            return Vec::new();
        };
        let stamp = self.stamp_of(slot, &self.versions);
        fields.iter().filter(|k| k.0 == stamp).cloned().collect()
    }

    /// The answers `before` the write that removed the row `removed` and added the row `added` (`row_in_range`), kept for
    /// the rows now, unless only a scan tells it: the row removed held the range and the row added does not.
    pub(super) fn keep_range(&mut self, slot: Slot, before: Vec<KeptRange>, removed: Option<&Row>, added: Vec<bool>) {
        if before.is_empty() {
            return;
        }
        let stamp = self.stamp_of(&slot, &self.versions);
        let mut added = added.into_iter();
        let kept = before.into_iter().filter_map(|(_, field, ranges, found)| {
            let added = added.next().unwrap_or(false);
            let lost = !added && found && removed.is_some_and(|r| holds(r, field, &ranges));
            (!lost).then_some((stamp, field, ranges, found || added))
        });
        let kept = kept.collect();
        self.stamp_ranges.get_mut().insert(slot, kept);
    }
}

/// For each question of `kept`, whether `row` holds a DateTime it asks for.
pub(super) fn row_in_range(kept: &[KeptRange], row: &Row) -> Vec<bool> {
    kept.iter()
        .map(|(_, field, ranges, _)| holds(row, *field, ranges))
        .collect()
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
        let kept = s.stamp_ranges.borrow();
        let of_field = kept.get(&slot)?.iter().find(|k| (k.0, k.1) == (stamp, 1))?;
        Some(of_field.3)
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

    /// A read that asks about two fields in turn must not scan the table each time.
    #[test]
    fn the_answer_of_one_field_outlives_a_question_about_another() {
        let (cx, t) = (cx("A"), table());
        let mut s = MemStore::default();
        s.insert(&cx, &t, stamped("a", 15)).unwrap();
        assert!(s.holds_datetime_in(&cx, &t, 1, &RANGE));
        assert!(!s.holds_datetime_in(&cx, &t, 2, &RANGE));
        assert_eq!(kept(&s), Some(true));
        s.insert(&cx, &t, stamped("b", 2)).unwrap();
        assert_eq!(kept(&s), Some(true), "a write keeps both");
    }
}
