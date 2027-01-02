//! When a row that the first call on a part stored needs its assumption (`store_pending_at_first_part_call`; beside a
//! failed link value `open/failed_link.rs`).
//!
//! The runner stored that edit later before: at the next write or action on a part, or at Close. The stored row is the same, so
//! only what looks at the database in between can tell the two apart. The save itself needs the assumption when it ran AL code,
//! failed, or served a field read of a part (`store_early_flagged`). Every other save leaves a note, and the first of these
//! takes the assumption: a read or write of the row's table (`note_early_stored_access`), a call on the host other than a field
//! read or Close, a first field read on another part (`assume_early_stored`), and, when the save opened the write transaction,
//! any builtin AL code calls that is not a call on a TestPage (`note_early_stored_call`): it can ask for the transaction. The
//! note ends where the edit was stored before (`early_store_ends`); after a Commit or a rollback in between the two differ for
//! good, so its end takes the assumption too.
//!
//! A lookup of one row by its primary key that the runner makes itself (`stored_row`) sees the noted row only when it answers
//! with that row: New() on another part of the same table asks for the new row's key.
//!
//! The edited or new row of another part leaves the same note, kept by that part: the runner stored it before at the next
//! write into another part (`save_sibling_parts`) or at Close. A call on that part other than a field read takes the assumption.
//!
//! A page left open whose variable is gone never stored the edit before, so there the stored row itself differs. The session
//! holds such a page until it ends (its instance's `CurrPage`, `page_instance` in open/page_open.rs), and its note as long.

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::builtin_id::BuiltinId;

/// The note on one host (`PageClients::early_stored_hosts`).
#[derive(Debug, Clone)]
pub(crate) struct EarlyStoredHost {
    host: std::rc::Weak<RefCell<PageState>>,
    table: u32,
    /// The primary key of the stored row.
    key: Vec<Value>,
    assumption: Assumption,
    /// The write transaction the row went into (`Tx::ended`), and whether the save opened it.
    transaction: u64,
    opened: bool,
}

/// Whether builtin `id` is a call on a TestPage, a part, a field or an action of one.
fn on_test_page(id: BuiltinId) -> bool {
    let name = id.name();
    ["TestPage.", "TestPart.", "TestField.", "TestAction."]
        .iter()
        .any(|class| name.starts_with(class))
}

impl Session {
    /// Stores the pending row of `row`, `host` or a part of it, at a part call whose rule needs `assumption`; `field_read`: the
    /// call reads a field that can show the row.
    pub(super) fn store_early_flagged(
        &mut self,
        host: &St,
        row: &St,
        assumption: Assumption,
        field_read: bool,
    ) -> Result<(), Signal> {
        let calls = self.calls_made;
        let opened = !self.in_write_transaction().is_ok_and(|open| open);
        self.save_at_part_call(host, row)?;
        let failed = host.borrow().part_save_swallowed.is_some();
        if field_read || failed || self.calls_made != calls {
            assume(assumption);
            return Ok(());
        }
        self.note_early_stored(row, assumption, opened)
    }

    /// Leaves the note on the row of `row`, which a call on a part stored; `opened`: that save opened the write transaction.
    pub(super) fn note_early_stored(&mut self, row: &St, assumption: Assumption, opened: bool) -> Result<(), Signal> {
        let rec = self.page_rec(row);
        let table = self.table(&rec)?;
        let key = table.primary_key(&rec.borrow().fields);
        let table = table.object;
        let transaction = self.tx.ended;
        self.pages.early_stored_hosts.push(EarlyStoredHost {
            host: Rc::downgrade(row),
            table,
            key,
            assumption,
            transaction,
            opened,
        });
        Ok(())
    }

    /// The rows of `table` are read or written.
    #[inline]
    pub(crate) fn note_early_stored_access(&self, table: u32) {
        for n in &self.pages.early_stored_hosts {
            if n.table == table {
                assume(n.assumption);
            }
        }
    }

    /// Runs `look`, the runner's own lookup of one row by its primary key, and takes the assumption of a noted row only when
    /// that row is the answer (`key_of` gives the primary key of an answer).
    pub(super) fn look_up_past_early_stored(
        &mut self,
        table: u32,
        look: impl FnOnce(&mut Self) -> Result<Option<Vec<Value>>, Signal>,
        key_of: impl FnOnce(&[Value]) -> Vec<Value>,
    ) -> Result<Option<Vec<Value>>, Signal> {
        // A Get runs no AL code, so no note is added meanwhile.
        let notes = std::mem::take(&mut self.pages.early_stored_hosts);
        let found = look(self);
        self.pages.early_stored_hosts = notes;
        if let Ok(Some(row)) = &found {
            let key = key_of(row);
            for n in &self.pages.early_stored_hosts {
                if n.table == table && Self::same_values(&n.key, &key) {
                    assume(n.assumption);
                }
            }
        }
        found
    }

    /// AL code calls builtin `id` (`None`: a DotNet member).
    #[inline]
    pub(super) fn note_early_stored_call(&self, id: Option<BuiltinId>) {
        for n in &self.pages.early_stored_hosts {
            if n.opened && !id.is_some_and(on_test_page) {
                assume(n.assumption);
            }
        }
    }

    /// A call on `host`, or on a part of it, whose answer can hang on the edit being stored.
    pub(super) fn assume_early_stored(&self, host: &St) {
        for n in &self.pages.early_stored_hosts {
            if n.host.as_ptr() == Rc::as_ptr(host) {
                assume(n.assumption);
            }
        }
    }

    /// The runner stored the edit of `host` here before.
    pub(super) fn early_store_ends(&mut self, host: &St) {
        let transaction = self.tx.ended;
        self.pages.early_stored_hosts.retain(|n| {
            let of_host = n.host.as_ptr() == Rc::as_ptr(host);
            if of_host && n.transaction != transaction {
                assume(n.assumption);
            }
            !of_host
        });
    }
}
