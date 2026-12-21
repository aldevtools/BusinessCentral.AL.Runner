//! What each test of a codeunit read of what an earlier codeunit left, so that a codeunit after a carry is refused per
//! test and not whole (`carry_after.rs` `After::refused`): the NumberSequence and IsolatedStorage calls of the test and
//! the tables of the carry it read or wrote. What the codeunit's `OnRun` and its counted runner steps read is kept
//! apart (`PerTest::before`): it reaches every test. Entry points: `PerTest::note_before`, `PerTest::note_test`.

use std::collections::BTreeSet;

/// What a stretch of a run read of what the carry left.
#[derive(Debug, Clone, Default)]
pub(super) struct Reads {
    /// The NumberSequence and IsolatedStorage calls it made (`al_vm::Session::take_storage_calls`).
    pub calls: al_vm::StorageCalls,
    /// The tables of the carry it read or wrote (`Scratch::leak`).
    pub tables: BTreeSet<u32>,
}

impl Reads {
    fn merge(&mut self, other: &Reads) {
        self.calls.merge(&other.calls);
        self.tables.extend(other.tables.iter().copied());
    }
}

/// The reads of a codeunit's run: before its first test, and of each test in the order it ran.
#[derive(Debug, Clone, Default)]
pub(super) struct PerTest {
    before: Reads,
    tests: Vec<(String, Reads)>,
}

impl PerTest {
    /// Notes what the run read before its first test (its `OnRun`, the counted runner steps).
    pub(super) fn note_before(&mut self, reads: Reads) {
        self.before = reads;
    }

    /// Notes what test `name` read; the cases of a data-driven test (one name) add up.
    pub(super) fn note_test(&mut self, name: &str, reads: Reads) {
        match self.tests.iter_mut().find(|(n, _)| n == name) {
            Some((_, r)) => r.merge(&reads),
            None => self.tests.push((name.to_string(), reads)),
        }
    }

    /// Notes what the run read before its first test, taken from `session`'s counted calls (which stay counted) and
    /// `leak_hits`: the OnRun trigger and the counted runner steps reach every test.
    pub(super) fn note_before_tests(&mut self, session: &mut al_vm::Session, leak_hits: &BTreeSet<u32>) {
        let calls = session.take_storage_calls();
        session.add_storage_calls(&calls);
        self.note_before(Reads {
            calls,
            tables: leak_hits.clone(),
        });
    }

    /// Ends the counting of test `name`: its own calls are taken from `session` and noted with `tables` (the tables of the
    /// carry it read or wrote), and the calls of the earlier tests (`earlier_calls`) and its own are counted again.
    pub(super) fn note_test_calls(
        &mut self,
        session: &mut al_vm::Session,
        name: &str,
        earlier_calls: &al_vm::StorageCalls,
        tables: BTreeSet<u32>,
    ) {
        let calls = session.take_storage_calls();
        session.add_storage_calls(earlier_calls);
        session.add_storage_calls(&calls);
        self.note_test(name, Reads { calls, tables });
    }

    /// What the run read before its first test.
    pub(super) fn before(&self) -> &Reads {
        &self.before
    }

    /// What each test read.
    pub(super) fn tests(&self) -> &[(String, Reads)] {
        &self.tests
    }
}
