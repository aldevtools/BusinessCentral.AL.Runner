//! When a host edit that the first call on a part stored needs its assumption (`store_pending_at_first_part_call`).
//!
//! The runner stored that edit later before: at the next write or action on a part, or at Close. The stored row is the same, so
//! only what looks at the database in between can tell the two apart. The save itself needs the assumption when it ran AL code,
//! failed, or served a field read of a part (`store_host_edit_flagged`). Every other save leaves a note, and the first of these
//! takes the assumption: a read or write of the host's table (`note_early_stored_access`), a call on the host other than a field
//! read or Close, a first field read on another part (`assume_early_stored`), and, when the save opened the write transaction,
//! any builtin AL code calls that is not a call on a TestPage (`note_early_stored_call`): it can ask for the transaction. The
//! note ends where the edit was stored before (`early_store_ends`); after a Commit or a rollback in between the two differ for
//! good, so its end takes the assumption too.
//!
//! A page left open whose variable is gone never stored the edit before, so there the stored row itself differs: its note stays
//! until a rollback, or the way back to the test runner's checkpoint, takes the row back (`early_stores_rolled_back`).

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::builtin_id::BuiltinId;

/// The note on one host (`PageClients::early_stored_hosts`).
#[derive(Debug, Clone)]
pub(crate) struct EarlyStoredHost {
    host: std::rc::Weak<RefCell<PageState>>,
    table: u32,
    assumption: Assumption,
    /// The write transaction the row went into (`Tx::ended`), and whether the save opened it.
    transaction: u64,
    opened: bool,
}

impl EarlyStoredHost {
    fn page_gone(&self) -> bool {
        self.host.strong_count() == 0
    }
}

/// Whether builtin `id` is a call on a TestPage, a part, a field or an action of one.
fn on_test_page(id: BuiltinId) -> bool {
    let name = id.name();
    ["TestPage.", "TestPart.", "TestField.", "TestAction."]
        .iter()
        .any(|class| name.starts_with(class))
}

impl Session {
    /// Stores the edit of the stored row of `host` at a part call whose rule needs `assumption`; `field_read`: the call reads a
    /// field of the part.
    pub(super) fn store_host_edit_flagged(
        &mut self,
        host: &St,
        assumption: Assumption,
        field_read: bool,
    ) -> Result<(), Signal> {
        let calls = self.calls_made;
        let opened = !self.in_write_transaction().is_ok_and(|open| open);
        self.save_at_part_call(host, host)?;
        let failed = host.borrow().part_save_swallowed.is_some();
        if field_read || failed || self.calls_made != calls {
            assume(assumption);
            return Ok(());
        }
        let hrec = self.page_rec(host);
        let table = self.table(&hrec)?.object;
        let transaction = self.tx.ended;
        let notes = &mut self.pages.early_stored_hosts;
        // The new note stands for one of a gone page that says the same.
        notes.retain(|n| {
            !(n.page_gone()
                && (n.table, n.assumption, n.transaction, n.opened) == (table, assumption, transaction, opened))
        });
        notes.push(EarlyStoredHost {
            host: Rc::downgrade(host),
            table,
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

    /// AL code calls builtin `id` (`None`: a DotNet member). The transaction a gone page's save opened can be asked for until it
    /// ends.
    #[inline]
    pub(super) fn note_early_stored_call(&self, id: Option<BuiltinId>) {
        for n in &self.pages.early_stored_hosts {
            let asked = n.opened && !(n.page_gone() && n.transaction != self.tx.ended);
            if asked && !id.is_some_and(on_test_page) {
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

    /// The rows written since the last Commit are taken back, with `committed` also those of earlier transactions: the edits of
    /// gone pages among them are stored no more, as before.
    pub(crate) fn early_stores_rolled_back(&mut self, committed: bool) {
        let transaction = self.tx.ended;
        (self.pages.early_stored_hosts).retain(|n| !n.page_gone() || !(committed || n.transaction == transaction));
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
