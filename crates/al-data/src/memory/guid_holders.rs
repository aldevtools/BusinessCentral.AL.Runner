//! How many rows of a table hold an id in a field: the answer to "does a row still hold this media?" without a scan per
//! question (al-runner issue 12828: a Delete of each of 10,000 rows with a Media asked it once per row).
//!
//! The count of a field is made at the first question and keeps the table it was counted over, which costs one pointer (the maps
//! are persistent, `pmap.rs`). The next question compares that table with the one of now and counts only the entries
//! that differ. So no write path knows of the counts, and a rollback, a snapshot put back, a copied company or
//! `replace_all` is a difference like any other.
//! Entry point: `MemStore::any_row_holds_guid`.

use super::*;
use std::collections::HashMap;

/// The counts per table and field, shared by the clones of a store: each count is compared with the table of the store
/// that asks.
pub(super) type GuidHolders = std::rc::Rc<std::cell::RefCell<HashMap<(Slot, usize), Counted>>>;

/// How many rows of `table` hold each id in one field. The empty id is not counted.
#[derive(Default)]
pub(super) struct Counted {
    table: Table,
    holders: HashMap<[u8; 16], usize>,
}

impl Counted {
    /// Brings the counts of field `pos` to the rows of `now`.
    fn follow(&mut self, now: &Table, pos: usize) {
        if now.ptr_eq(&self.table) {
            return;
        }
        let (gone, new) = now.changes_since(&self.table);
        let id = |e: &&(Key, row_writes::Stored)| match e.1.get(pos) {
            Some(Value::Guid(g)) if *g != [0; 16] => Some(*g),
            _ => None,
        };
        for g in new.iter().filter_map(id) {
            *self.holders.entry(g).or_default() += 1;
        }
        for g in gone.iter().filter_map(id) {
            if let std::collections::hash_map::Entry::Occupied(mut n) = self.holders.entry(g) {
                *n.get_mut() -= 1;
                if *n.get() == 0 {
                    n.remove();
                }
            }
        }
        self.table = now.clone();
    }
}

impl MemStore {
    /// Whether a row of `t` holds the id `id` (not the empty one) in field `pos`. One read of the table, as the `next` of a
    /// scan for it, with the refusals of that scan.
    pub fn any_row_holds_guid(
        &self,
        cx: &AccessContext,
        t: &TableDef,
        pos: usize,
        id: [u8; 16],
    ) -> Result<bool, StoreError> {
        if self.virtual_of(t).is_some() || self.unknown_cols.contains_key(&t.object) {
            let filters = [FieldFilter {
                equal_ends: None,
                lang: al_builtins::filter::filter_language(),
                field: pos,
                expr: al_builtins::filter::FilterExpr::Eq(Value::Guid(id)),
                group: 0,
            }];
            let scan = Scan {
                key: 0,
                filters: &filters,
                ascending: true,
                after: None,
            };
            return Ok(self.next(cx, t, &scan)?.is_some());
        }
        bump();
        let Some(table) = self.table(cx, t).filter(|table| !table.is_empty()) else {
            return Ok(false);
        };
        let mut kept = self.guid_holders.borrow_mut();
        let counted = kept.entry((slot(cx, t), pos)).or_default();
        counted.follow(&table, pos);
        Ok(counted.holders.contains_key(&id))
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::SnapshotStore;
    use crate::contract::{cx, table};

    fn held(s: &MemStore, company: &str, id: u8) -> bool {
        s.any_row_holds_guid(&cx(company), &table(), 1, [id; 16]).unwrap()
    }

    fn put(s: &mut MemStore, company: &str, no: &str, id: u8) {
        let row = vec![Value::Code(no.into()), Value::Guid([id; 16]), Value::Integer(1)];
        let (cx, t) = (cx(company), table());
        if s.get(&cx, &t, &row[..1]).unwrap().is_some() {
            s.modify(&cx, &t, row).unwrap();
        } else {
            s.insert(&cx, &t, row).unwrap();
        }
    }

    #[test]
    fn the_holders_follow_every_write_a_rollback_and_a_snapshot() {
        let (mut s, c, t) = (MemStore::default(), cx("A"), table());
        assert!(!held(&s, "A", 1));
        put(&mut s, "A", "1", 1);
        put(&mut s, "A", "2", 1);
        put(&mut s, "A", "3", 2);
        assert!(held(&s, "A", 1) && held(&s, "A", 2) && !held(&s, "A", 3) && !held(&s, "B", 1));
        s.commit();
        s.delete(&c, &t, &[Value::Code("1".into())]).unwrap();
        assert!(held(&s, "A", 1));
        let before = s.snapshot();
        put(&mut s, "A", "2", 3);
        assert!(!held(&s, "A", 1) && held(&s, "A", 3) && held(&before, "A", 1) && !held(&before, "A", 3));
        s.delete_all(&c, &t, &[]).unwrap();
        assert!(!held(&s, "A", 2) && !held(&s, "A", 3));
        s.restore(before);
        assert!(held(&s, "A", 1) && held(&s, "A", 2) && !held(&s, "A", 3));
        put(&mut s, "A", "1", 4);
        assert!(held(&s, "A", 4));
        s.rollback();
        assert!(held(&s, "A", 1) && !held(&s, "A", 4));
        s.copy_company("A", "B");
        assert!(held(&s, "B", 2));
    }
}
