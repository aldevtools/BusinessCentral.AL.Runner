//! Appends for the watch of [`MemStore::watch`]: an Insert whose key an AutoIncrement counter gave, which finds no row it
//! could meet and reads no row ([`MemStore::insert_appending`]). [`MemStore::watch_reads`] gives the watched tables
//! accessed in any other way. The one reader is al-testrun `partner_login.rs` (`PartnerLogin::test_hit`).

use super::MemStore;
use crate::{AccessContext, InsertOutcome, Row, Store, StoreError, TableDef};

impl MemStore {
    /// [`Store::insert`] of `row`; with `taken`, whose AutoIncrement key the caller took from the session's counter (al-vm
    /// `take_auto_increment`), the watch counts it as an append, no read, when it inserted the row into a table the store
    /// holds (not a provider's, [`MemStore::virtual_of`]); any other outcome is a read of the table.
    pub fn insert_appending(
        &mut self,
        cx: &AccessContext,
        t: &TableDef,
        row: Row,
        taken: bool,
    ) -> Result<InsertOutcome, StoreError> {
        let watch = (self.watch.clone()).filter(|_| taken && self.virtual_of(t).is_none());
        if let Some(w) = &watch {
            w.borrow_mut().appending = Some(t.object);
        }
        let out = Store::insert(self, cx, t, row);
        if let Some(w) = &watch {
            let mut w = w.borrow_mut();
            w.appending = None;
            if !matches!(out, Ok(InsertOutcome::Inserted)) && w.tables.contains(&t.object) {
                w.reads.insert(t.object);
            }
        }
        out
    }

    /// Every watched table that was read or written since [`MemStore::watch`] other than by
    /// [`MemStore::insert_appending`]: a subset of [`MemStore::watch_hits`].
    pub fn watch_reads(&self) -> std::collections::BTreeSet<u32> {
        self.watch
            .as_ref()
            .map(|w| w.borrow().reads.clone())
            .unwrap_or_default()
    }
}
