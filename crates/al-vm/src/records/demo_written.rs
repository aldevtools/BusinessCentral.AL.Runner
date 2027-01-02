//! [`DemoWritten`]: the demo tables (`Engine::demo_tables`) the running test's own code wrote to, as the transaction
//! leaves them. A write that a rollback undoes leaves the table as it was before (al-runner issue 9277; asserterror undoes
//! the writes since the last Commit, corpus:"Test Scope Isolation Contracts"/Test04AssertErrorLocalVarChangesNotAffectCaller and codeunits/run-onrun/
//! corpus:"LT QU Codeunit A"/QU_C07_AssertErrorAroundCommit, body corpus:"LT QU Probe"/ObserveAssertErrorCommit; the failing subscriber of an Isolated event has
//! its writes undone, corpus:"Test Isolated Event Sub Error"/IsolatedEvent_FailingSubscriber_WritesAreRolledBack), so the demo-row rules of `records/op_inner.rs`
//! read it as unwritten again. Install code
//! does not mark a table here; a Count or IsEmpty of a demo table the running test has not written is refused there.

use std::collections::BTreeSet;

/// The written demo tables now and at the last commit; `Session::commit_transaction` and `Session::rollback_transaction`
/// move them, `Session::start_test_method` clears both.
#[derive(Clone, Debug, Default, PartialEq, Eq)]
pub(crate) struct DemoWritten {
    now: BTreeSet<u32>,
    committed: BTreeSet<u32>,
    /// How many demo writes were noted, a table already written included (`isolated_commit.rs`: a write during an isolated
    /// subscriber invocation).
    notes: u64,
}

impl DemoWritten {
    /// The running test's own code wrote demo table `object` (object index).
    pub(crate) fn note(&mut self, object: u32) {
        self.now.insert(object);
        self.notes += 1;
    }

    /// How many demo writes were noted so far.
    pub(crate) fn notes(&self) -> u64 {
        self.notes
    }

    /// The tables as `saved` holds them. The count of notes stays: a write that is undone happened all the same, and an isolated
    /// subscriber around the undone one asks for it.
    pub(crate) fn put_back(&mut self, saved: Self) {
        self.now = saved.now;
        self.committed = saved.committed;
    }

    /// Whether a write of demo table `object` by the running test stands.
    pub(crate) fn contains(&self, object: u32) -> bool {
        self.now.contains(&object)
    }

    /// A new session's value: no write now and none a rollback would put back.
    pub(crate) fn is_empty(&self) -> bool {
        self.now.is_empty() && self.committed.is_empty()
    }

    pub(crate) fn clear(&mut self) {
        *self = Self::default();
    }

    pub(crate) fn commit(&mut self) {
        self.committed = self.now.clone();
    }

    pub(crate) fn rollback(&mut self) {
        self.now = self.committed.clone();
    }
}
