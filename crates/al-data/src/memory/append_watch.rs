//! Appends for the watch of [`MemStore::watch`]: an Insert whose whole key an AutoIncrement counter gave, which finds no row it
//! could meet and reads no row ([`MemStore::insert_appending`]). [`MemStore::watch_reads`] gives the watched tables
//! accessed in any other way. The one reader is al-testrun `partner_login.rs` (`PartnerLogin::test_hit`).

use super::MemStore;
use crate::{AccessContext, InsertOutcome, Row, Store, StoreError, TableDef};

impl MemStore {
    /// [`Store::insert`] of `row`; with `taken`, whose whole primary key is an AutoIncrement value the caller took from the
    /// session's counter (al-vm `counter_gave_the_key`), the watch counts it as an append, no read, when it inserted the row into a table the store
    /// holds (not a provider's, [`MemStore::virtual_of`]); any other outcome is a read of the table. The flag answers whether
    /// it counted an append to a table of [`MemStore::watch_appends`]: the key it took is then not measured (the caller marks it, al-vm
    /// `Session::mark_appended_key`).
    pub fn insert_appending(
        &mut self,
        cx: &AccessContext,
        t: &TableDef,
        row: Row,
        taken: bool,
    ) -> Result<(InsertOutcome, bool), StoreError> {
        let watch = (self.watch.clone()).filter(|_| taken && self.virtual_of(t).is_none());
        if let Some(w) = &watch {
            w.borrow_mut().appending = Some(t.object);
        }
        let out = Store::insert(self, cx, t, row);
        let mut appended = false;
        if let Some(w) = &watch {
            let mut w = w.borrow_mut();
            w.appending = None;
            if !matches!(out, Ok(InsertOutcome::Inserted)) && w.tables.contains(&t.object) {
                w.reads.insert(t.object);
            }
            appended = matches!(out, Ok(InsertOutcome::Inserted)) && w.unmeasured_keys.contains(&t.object);
        }
        out.map(|o| (o, appended))
    }

    /// Of the tables watched now, those (`tables`) whose appends [`MemStore::insert_appending`] reports as appended: the key
    /// value they took is not measured. The other watched tables (an own login's, whose counter is pinned) report none.
    pub fn watch_appends(&mut self, tables: std::collections::BTreeSet<u32>) {
        if let Some(w) = &self.watch {
            w.borrow_mut().unmeasured_keys = tables;
        }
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
