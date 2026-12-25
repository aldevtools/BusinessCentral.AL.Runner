//! When a host edit that the first call on a part stored needs its assumption (`store_pending_at_first_part_call`).
//!
//! The runner stored that edit later before: at the next write or action on a part, or at Close. The stored row is the same, so
//! only what looks at the database in between can tell the two apart. The save itself needs the assumption when it ran AL code,
//! opened the write transaction, failed, or served a field read of a part (`store_host_edit_flagged`). Every other save leaves a
//! note, and the first of these takes the assumption: a read or write of the host's table (`note_early_stored_access`), a call on
//! the host other than a field read or Close, or a first field read on another part (`assume_early_stored`). The note ends
//! where the edit was stored before (`early_store_ends`); after a rollback in between the two differ for good, so its end takes
//! the assumption too.

use super::*;
use al_builtins::assumptions::{Assumption, assume};

/// The note on one host (`PageClients::early_stored_hosts`).
#[derive(Debug, Clone)]
pub(crate) struct EarlyStoredHost {
    host: std::rc::Weak<RefCell<PageState>>,
    table: u32,
    assumption: Assumption,
    rollbacks: u64,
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
        let in_transaction = self.in_write_transaction().is_ok_and(|open| open);
        self.save_at_part_call(host, host)?;
        let failed = host.borrow().part_save_swallowed.is_some();
        if field_read || !in_transaction || failed || self.calls_made != calls {
            assume(assumption);
            return Ok(());
        }
        let hrec = self.page_rec(host);
        let table = self.table(&hrec)?.object;
        let rollbacks = self.rollbacks;
        let notes = &mut self.pages.early_stored_hosts;
        notes.retain(|n| n.host.strong_count() > 0);
        notes.push(EarlyStoredHost {
            host: Rc::downgrade(host),
            table,
            assumption,
            rollbacks,
        });
        Ok(())
    }

    /// The rows of `table` are read or written.
    #[inline]
    pub(crate) fn note_early_stored_access(&self, table: u32) {
        for n in &self.pages.early_stored_hosts {
            if n.table == table && n.host.strong_count() > 0 {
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
        let rollbacks = self.rollbacks;
        self.pages.early_stored_hosts.retain(|n| {
            let of_host = n.host.as_ptr() == Rc::as_ptr(host);
            if of_host && n.rollbacks != rollbacks {
                assume(n.assumption);
            }
            !of_host
        });
    }
}
