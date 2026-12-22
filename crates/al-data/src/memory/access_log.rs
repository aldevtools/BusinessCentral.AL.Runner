//! The log of what code read and called beside the store while one step of a run ran: whether the session's last error was
//! read, and the keys of other state the caller noted ([`MemStore::note_other`]). The one reader is al-testrun
//! `company_open_marks.rs` (which steps of a company open can see each other's changes).

use super::MemStore;
use std::collections::BTreeSet;

/// What was noted since [`MemStore::access_log_begin`].
#[derive(Debug, Default, Clone, PartialEq, Eq)]
pub struct AccessLog {
    /// The session's last error was read (al-vm `Ctx::last_error`).
    pub last_error_read: bool,
    /// The keys the caller noted ([`MemStore::note_other`]).
    pub other: BTreeSet<usize>,
}

impl MemStore {
    /// Starts a log from now on, replacing one that runs.
    pub fn access_log_begin(&mut self) {
        self.access_log = Some(Default::default());
    }

    /// Ends the log of [`MemStore::access_log_begin`]: what was noted since. Empty when none ran.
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
}
