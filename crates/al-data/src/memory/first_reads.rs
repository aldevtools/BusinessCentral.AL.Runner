//! Which reads a table that took its first row while the store is followed ([`MemStore::follow_first_reads`]) had since then: what
//! a server's data cache can hold of it. Every answer from before the row was made of no row, whoever asked. The one reader is
//! al-vm `started_open.rs` (`Session::read_past_cache`), which gives the numbers their meaning.

use super::{MemStore, Slot};
use std::cell::RefCell;
use std::collections::BTreeMap;

/// The number of a table some access reached that [`MemStore::set_first_reads`] did not explain after it.
const UNKNOWN: u8 = u8::MAX;

/// Per followed table (object index) the number its reader gave, 0 at the first row.
#[derive(Debug, Default)]
pub(super) struct FirstReads(RefCell<BTreeMap<u32, u8>>);

impl FirstReads {
    /// An access to `object`, or to every table.
    pub(super) fn accessed(&self, object: Option<u32>) {
        let mut tables = self.0.borrow_mut();
        match object {
            Some(object) => _ = tables.get_mut(&object).map(|n| *n = UNKNOWN),
            None => tables.values_mut().for_each(|n| *n = UNKNOWN),
        }
    }
}

impl MemStore {
    /// Follows the tables that take their first row from now on (`on`), or none. Shared by the clones made after it.
    pub fn follow_first_reads(&mut self, on: bool) {
        self.first_reads = on.then(Default::default);
    }

    /// The number of `object`. `None`: not followed, or it held a row or took a write before.
    pub fn first_reads(&self, object: u32) -> Option<u8> {
        self.first_reads.as_ref()?.0.borrow().get(&object).copied()
    }

    /// The access to `object` that ended now is explained by `number`.
    pub fn set_first_reads(&self, object: u32, number: u8) {
        if let Some(f) = &self.first_reads {
            f.0.borrow_mut().entry(object).and_modify(|n| *n = number);
        }
    }

    /// Whether an insert into `slot` now would be the first row a followed store sees of the table, in any company.
    pub(super) fn takes_first_row(&self, slot: &Slot) -> bool {
        let object = slot.1;
        let held = |s: &Slot| s.1 == object;
        self.first_reads
            .as_ref()
            .is_some_and(|f| !f.0.borrow().contains_key(&object))
            && !self.versions.contains_key(slot)
            && !self.versions.keys().any(held)
            && !self.written_stamps.contains_key(&object)
            && !self.holds_rows(object)
    }

    /// The table took its first row.
    pub(super) fn first_row_taken(&self, object: u32) {
        if let Some(f) = &self.first_reads {
            f.0.borrow_mut().insert(object, 0);
        }
    }
}
