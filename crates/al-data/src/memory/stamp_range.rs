//! Whether a table holds a DateTime of a range in one field, for a decision of the VM (al-vm `install_rows.rs`: did install
//! code write a row of the table?). The answer is kept until the table changes, so a loop of `Next` scans the table once.

use super::{MemStore, Slot, slot};
use crate::{AccessContext, TableDef};
use al_builtins::value::Value;

/// The last question of each table: the stamp of the table then, the field, the DateTime ranges, and the answer.
pub(super) type StampRanges = std::collections::HashMap<Slot, (u64, usize, Vec<(i64, i64)>, bool)>;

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
        let answer = rows.any(|row| {
            matches!(row.get(field), Some(Value::DateTime(v)) if ranges.iter().any(|(from, to)| (from..=to).contains(&v)))
        });
        kept.insert(slot, (stamp, field, ranges.to_vec(), answer));
        answer
    }
}
