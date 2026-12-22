//! The log of what code touched while one step of a run ran: every table object the store was accessed on (a read or a
//! write), whether the whole store or the session's last error was read, and the keys of other state the caller noted beside it
//! ([`MemStore::note_other`]). One recording place for every route to the rows: `MemStore::seen` and `MemStore::seen_all`
//! are what each of them passes (Get, Find, Count, IsEmpty, FlowFields, Query, RecordRef, a trigger or a subscriber it
//! raises, `Codeunit.Run`), so no caller names a table. Off, it costs one `Option` test per access. The one reader is
//! al-testrun `company_open_marks.rs` (which steps of a company open can see each other's changes).

use super::MemStore;
use std::collections::BTreeSet;

/// What was touched since [`MemStore::access_log_begin`].
#[derive(Debug, Default, Clone, PartialEq, Eq)]
pub struct AccessLog {
    /// The table objects (in any company) the store was accessed on.
    pub tables: BTreeSet<u32>,
    /// The whole store was read (every table counts as touched).
    pub whole_store: bool,
    /// The session's last error was read (al-vm `Ctx::last_error`).
    pub last_error_read: bool,
    /// The keys the caller noted ([`MemStore::note_other`]).
    pub other: BTreeSet<usize>,
}

impl MemStore {
    /// Starts a log of every access to the store from now on, replacing one that runs.
    pub fn access_log_begin(&mut self) {
        self.access_log = Some(Default::default());
    }

    /// Ends the log of [`MemStore::access_log_begin`]: what was touched since. Empty when none ran.
    pub fn access_log_end(&mut self) -> AccessLog {
        (self.access_log.take()).map(|l| l.borrow().clone()).unwrap_or_default()
    }

    /// Notes `key` of state kept beside the store (a SingleInstance codeunit's object index) as touched; nothing when no log
    /// runs.
    pub fn note_other(&self, key: usize) {
        if let Some(l) = &self.access_log {
            l.borrow_mut().other.insert(key);
        }
    }

    /// Notes a read of the session's last error for the log.
    pub fn log_last_error_read(&self) {
        if let Some(l) = &self.access_log {
            l.borrow_mut().last_error_read = true;
        }
    }

    /// Notes an access to table `object` for the log.
    pub(super) fn log_access(&self, object: u32) {
        if let Some(l) = &self.access_log {
            l.borrow_mut().tables.insert(object);
        }
    }

    /// Notes a read of the whole store for the log: the store's own, and a caller's read of a value every write to any table
    /// moves (al-vm `Session::last_used_row_version`).
    pub fn log_whole_store(&self) {
        if let Some(l) = &self.access_log {
            l.borrow_mut().whole_store = true;
        }
    }
}
