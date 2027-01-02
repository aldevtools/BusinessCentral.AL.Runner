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
    /// The slots the [`PerTest::note_loose`] calls read: a data source's `Get` can be a test's.
    loose_read: al_vm::IsoScope,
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

    /// Notes what the run read before its first test, taken from `session`'s counted calls and `leak_hits`: the OnRun
    /// trigger and the counted runner steps reach every test.
    pub(super) fn note_before_tests(&mut self, session: &mut al_vm::Session, leak_hits: &BTreeSet<u32>) {
        self.note_before(Reads {
            calls: session.take_storage_calls(),
            tables: leak_hits.clone(),
        });
    }

    /// Notes the counted calls that no test owns (taken from the session: the cases a data-driven source lists, the runner
    /// steps between tests, the handlers after the last test): they reach every test, as the calls before the first one do.
    /// Every counted call belongs to someone, so no call a later call site adds goes unjudged.
    pub(super) fn note_loose(&mut self, calls: &al_vm::StorageCalls) {
        self.before.calls.merge(calls);
        self.loose_read.merge(&calls.isolated_read);
    }

    /// Whether a test, or a call that no test owns after OnRun ([`PerTest::note_loose`]), read a slot of `slots`.
    pub(super) fn tests_read(&self, slots: &al_vm::IsoScope) -> bool {
        let mut tests = self.tests.iter().map(|(_, test)| &test.calls.isolated_read);
        slots.reads_scope(&self.loose_read) || tests.any(|read| slots.reads_scope(read))
    }

    /// Ends the counting of test `name`: its own calls are taken from `session` and noted with `tables` (the tables of the
    /// carry it read or wrote).
    pub(super) fn note_test_calls(&mut self, session: &mut al_vm::Session, name: &str, tables: BTreeSet<u32>) {
        let calls = session.take_storage_calls();
        self.note_test(name, Reads { calls, tables });
    }

    /// Takes the reads of the tests `names` from `second`, a second run of the codeunit; what either run read outside its
    /// tests adds up.
    pub(super) fn take_tests(&mut self, second: PerTest, names: &BTreeSet<String>) {
        self.before.merge(&second.before);
        self.loose_read.merge(&second.loose_read);
        super::onrun::take_rows(&mut self.tests, second.tests, names);
    }

    /// Every call the run made: before its first test, in each test and the loose ones ([`PerTest::note_loose`]).
    pub(super) fn all_calls(&self) -> al_vm::StorageCalls {
        let mut all = self.before.calls.clone();
        for (_, reads) in &self.tests {
            all.merge(&reads.calls);
        }
        all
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
