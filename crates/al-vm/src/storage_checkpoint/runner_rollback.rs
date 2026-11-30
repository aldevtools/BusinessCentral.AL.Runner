//! What the rollback of a test runner codeunit with TestIsolation = Function leaves of an isolated storage key or a
//! number sequence that was there before a test and that the test changed ([`left`]), from the calls the codeunit's OnRun
//! and the running test made on it ([`Log`]).
//!
//! Corpus PR 1624 (merged, not in the pin; assumption `runner-function-storage`), tests/al-language-isolation-probe/src/
//! SqNextFunction.al, read on the corpus's Windows nightly on BC 28.4 under runner 61300. In each cell test a is the
//! codeunit's first test (served only then: [`Facts::first_test`]); OnRun only read it; test a runs one AL Commit()
//! (Initialize) and then its one write; test b, the next test, reads it. The helper argument `CompanyWide` is NumberSequence's
//! CompanySpecific: `false` (every company) in E1, E3, E4, E5, F1, F4, O1, `true` (the company) in E2, O2. Kept: a `Next`
//! on a sequence of every company (E1 :127; E3 :259 with a Commit() after it; F1 :655 where test a fails) or of the
//! company (E2 :193). Put back: a `Restart` (E4 :326; F4 :722 fails) or `Delete` (E5 :392) of a sequence of every company,
//! a `Next` on a sequence OnRun deleted and inserted again (O1 :525, O2 :590), an `IsolatedStorage.Set` of a Text (K1 :789;
//! K3 :905 fails) and `Delete` (K2 :847) of a key with DataScope Module set with a plain Set. Every other shape is
//! [`Left::Unmeasured`]. Entry points: `Log`, `left`, `TestEnd`.

use crate::sessionops::Sequence;
use std::collections::HashMap;

type Key = (String, String);

/// How the test that just ended ended, for [`left`]; `None` where it is passed: the runner is not one the probe ran.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum TestEnd {
    Passed,
    /// It failed with an error its body raised, and the failure is trusted.
    FailedTrusted,
    /// Anything else (refused before or while it ran, a failure judged not trusted).
    Other,
}

/// A key's kind: a number sequence (company or '' for every company, name) or an isolated storage slot (scope, key).
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub(crate) enum Kind {
    Sequence,
    Storage,
}

/// One call on a key: the method, and how many AL `Commit()` statements the same stretch (OnRun, or the test) ran before it.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) struct Call {
    pub method: &'static str,
    pub commits_before: u32,
}

/// The calls of OnRun or of one test, by kind and key (the name without trailing spaces, in lower case).
#[derive(Debug, Default)]
pub(crate) struct Stretch {
    calls: HashMap<(Kind, Key), Vec<Call>>,
    pub(crate) commits: u32,
}

impl Stretch {
    /// A stretch whose only calls are `calls` on `key`, with `commits` AL Commit() statements in all.
    #[cfg(test)]
    pub(crate) fn of(kind: Kind, key: Key, calls: Vec<Call>, commits: u32) -> Stretch {
        Stretch {
            calls: HashMap::from([((kind, key), calls)]),
            commits,
        }
    }

    /// The calls on `key` that change it, in order.
    pub(crate) fn writes(&self, kind: Kind, key: &Key) -> Vec<Call> {
        let calls = self.calls.get(&(kind, key.clone()));
        calls
            .into_iter()
            .flatten()
            .copied()
            .filter(|c| writes(kind, c.method))
            .collect()
    }
}

/// The methods that change a sequence or a slot (`SetNotText`, `SetEncryptedNotText`: an `IsolatedStorage.Set` or
/// `SetEncrypted` of a value that is not a Text, as the log names it); every other call (Exists, Current, Contains, Get)
/// reads.
pub(crate) fn writes(kind: Kind, method: &str) -> bool {
    match kind {
        Kind::Sequence => matches!(method, "Insert" | "Next" | "Range" | "Restart" | "Delete"),
        Kind::Storage => matches!(
            method,
            "Set" | "SetNotText" | "SetEncrypted" | "SetEncryptedNotText" | "Delete"
        ),
    }
}

/// The calls of a test codeunit under a runner codeunit's Function isolation: its OnRun's, the running test's, how many
/// tests of the codeunit ended, and the sequences an earlier test kept.
#[derive(Debug, Default)]
pub(crate) struct Log {
    on_run: Stretch,
    test: Stretch,
    in_tests: bool,
    /// The tests of the codeunit that ended, whatever their end left.
    tests_ended: u32,
    /// The sequences an earlier test kept, by exact key: their state as kept and at the checkpoint.
    kept_values: HashMap<Key, (Sequence, Sequence)>,
}

impl Log {
    /// The stretch that runs now: OnRun until the checkpoint, then the running test.
    fn running(&mut self) -> &mut Stretch {
        if self.in_tests {
            &mut self.test
        } else {
            &mut self.on_run
        }
    }

    pub(crate) fn call(&mut self, kind: Kind, method: &'static str, key: Key) {
        let stretch = self.running();
        let commits_before = stretch.commits;
        stretch
            .calls
            .entry((kind, key))
            .or_default()
            .push(Call { method, commits_before });
    }

    pub(crate) fn commit(&mut self) {
        self.running().commits += 1;
    }

    /// The checkpoint after OnRun is taken: the tests begin.
    pub(crate) fn begin_tests(&mut self) {
        self.in_tests = true;
        self.test = Stretch::default();
    }

    /// The running test ended: its calls, and the next test begins.
    pub(crate) fn end_test(&mut self) -> Stretch {
        std::mem::take(&mut self.test)
    }

    /// A test of the codeunit ended: the tests after it are not the codeunit's first.
    pub(crate) fn note_ended(&mut self) {
        self.tests_ended += 1;
    }

    pub(crate) fn on_run(&self) -> &Stretch {
        &self.on_run
    }

    /// The test that ends now is the codeunit's first: no test ended before it ([`Log::note_ended`]), and the log is kept
    /// only when the tests that run start with the codeunit's first `[Test]` method, none left out between them
    /// ([`Session::begin_runner_log`](crate::Session::begin_runner_log)).
    pub(crate) fn first_test(&self) -> bool {
        self.tests_ended == 0
    }

    /// `key` is kept as `now`; `then`: its state at the checkpoint.
    pub(crate) fn keep(&mut self, key: Key, now: Sequence, then: Sequence) {
        match self.kept_values.get_mut(&key) {
            Some(kept) => kept.0 = now,
            None => {
                self.kept_values.insert(key, (now, then));
            }
        }
    }

    /// The kept sequences: exact key, state as kept, state at the checkpoint.
    pub(crate) fn kept_values(&self) -> impl Iterator<Item = (&Key, &Sequence, &Sequence)> {
        self.kept_values.iter().map(|(k, (now, then))| (k, now, then))
    }
}

/// What the rollback leaves of a key the checkpoint held and the test changed.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum Left {
    /// As the test left it.
    Kept,
    /// As at the checkpoint after OnRun.
    Restored,
    /// No cell measures it.
    Unmeasured,
}

/// The facts of one key [`left`] reads.
pub(crate) struct Facts<'a> {
    pub kind: Kind,
    /// The key as [`Log`] holds it (loose).
    pub key: &'a Key,
    /// The session's company.
    pub company: &'a str,
    /// For a slot: its data scope is Module, and the checkpoint holds a plain value (set with Set, not SetEncrypted or as
    /// a SecretText).
    pub module_scope: bool,
    pub plain: bool,
    /// The test that ended is the codeunit's first ([`Log::first_test`]), as test a of every cell.
    pub first_test: bool,
    pub end: TestEnd,
}

/// What the rollback leaves of a key, by the cells of corpus PR 1624 (module header). `on_run` and `test`: the calls of
/// the codeunit's OnRun and of the test that ended.
pub(crate) fn left(f: &Facts, on_run: &Stretch, test: &Stretch) -> Left {
    let on_run_writes: Vec<&str> = on_run.writes(f.kind, f.key).iter().map(|c| c.method).collect();
    let test_writes = test.writes(f.kind, f.key);
    // The one write of the test, and the AL Commit() statements of the test before and after it.
    let ([only], true) = (test_writes.as_slice(), f.first_test) else {
        return Left::Unmeasured;
    };
    let (before, after) = (only.commits_before, test.commits - only.commits_before);
    let (passed, failed) = (f.end == TestEnd::Passed, f.end == TestEnd::FailedTrusted);
    let (every, company) = (f.key.0.is_empty(), f.key.0 == f.company);
    // The E, F and K cells: OnRun read it at most and committed nothing ('found' path); test a ran one Commit()
    // (Initialize) before its write.
    let e_shape = on_run_writes.is_empty() && on_run.commits == 0 && before == 1;
    // The O cells: OnRun deleted the sequence and inserted it again without a Commit(); test a ran no Commit().
    let o_shape = on_run_writes == ["Delete", "Insert"] && on_run.commits == 0 && test.commits == 0;
    match (f.kind, only.method) {
        // E1 (every company), F1 (every company, test a fails), E3 (every company, a Commit() after it), E2 (the company).
        (Kind::Sequence, "Next")
            if e_shape
                && ((every && after == 0 && (passed || failed))
                    || (every && after == 1 && passed)
                    || (company && after == 0 && passed)) =>
        {
            Left::Kept
        }
        // E4, F4 (test a fails): every company, put back.
        (Kind::Sequence, "Restart") if e_shape && every && after == 0 && (passed || failed) => Left::Restored,
        // E5: every company, put back.
        (Kind::Sequence, "Delete") if e_shape && every && after == 0 && passed => Left::Restored,
        // O1 (every company), O2 (the company): put back.
        (Kind::Sequence, "Next") if o_shape && (every || company) && passed => Left::Restored,
        // K1, K3 (test a fails): put back.
        (Kind::Storage, "Set") if e_shape && f.module_scope && f.plain && after == 0 && (passed || failed) => {
            Left::Restored
        }
        // K2: put back.
        (Kind::Storage, "Delete") if e_shape && f.module_scope && f.plain && after == 0 && passed => Left::Restored,
        _ => Left::Unmeasured,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn key(company: &str) -> Key {
        (company.into(), "s".into())
    }

    /// A stretch whose calls on `key` are `calls` (method, AL Commit() statements before it), with `commits` in all.
    fn stretch(kind: Kind, k: &Key, calls: &[(&'static str, u32)], commits: u32) -> Stretch {
        let mut s = Stretch::default();
        let list = calls
            .iter()
            .map(|&(method, commits_before)| Call { method, commits_before })
            .collect();
        s.calls.insert((kind, k.clone()), list);
        s.commits = commits;
        s
    }

    fn facts<'a>(kind: Kind, k: &'a Key, end: TestEnd) -> Facts<'a> {
        Facts {
            kind,
            key: k,
            company: "c",
            module_scope: true,
            plain: true,
            first_test: true,
            end,
        }
    }

    fn unmeasured(f: &Facts, on_run: &Stretch, test: &Stretch) {
        assert_eq!(left(f, on_run, test), Left::Unmeasured);
    }

    #[test]
    fn the_next_cells_and_one_fact_flipped_each() {
        let seq = Kind::Sequence;
        let (all, own) = (key(""), key("c"));
        let found = |k: &Key| stretch(seq, k, &[("Exists", 0)], 0);
        let next = |k: &Key, commits| stretch(seq, k, &[("Exists", 1), ("Current", 1), ("Next", 1)], commits);
        let (p, f) = (TestEnd::Passed, TestEnd::FailedTrusted);
        // E1, F1, E3 (every company), E2 (the company): kept.
        assert_eq!(left(&facts(seq, &all, p), &found(&all), &next(&all, 1)), Left::Kept);
        assert_eq!(left(&facts(seq, &all, f), &found(&all), &next(&all, 1)), Left::Kept);
        assert_eq!(left(&facts(seq, &all, p), &found(&all), &next(&all, 2)), Left::Kept);
        assert_eq!(left(&facts(seq, &own, p), &found(&own), &next(&own, 1)), Left::Kept);
        // Flipped: F1, E3 of the company; F1 with a Commit() after; another company; no Commit() before; two before;
        // two Nexts; a Range; not the codeunit's first test; OnRun took a Next; OnRun committed; a test refused.
        unmeasured(&facts(seq, &own, f), &found(&own), &next(&own, 1));
        unmeasured(&facts(seq, &own, p), &found(&own), &next(&own, 2));
        unmeasured(&facts(seq, &all, f), &found(&all), &next(&all, 2));
        let other = key("d");
        unmeasured(&facts(seq, &other, p), &found(&other), &next(&other, 1));
        unmeasured(
            &facts(seq, &all, p),
            &found(&all),
            &stretch(seq, &all, &[("Next", 0)], 0),
        );
        unmeasured(
            &facts(seq, &all, p),
            &found(&all),
            &stretch(seq, &all, &[("Next", 2)], 2),
        );
        unmeasured(
            &facts(seq, &all, p),
            &found(&all),
            &stretch(seq, &all, &[("Next", 1), ("Next", 1)], 1),
        );
        unmeasured(
            &facts(seq, &all, p),
            &found(&all),
            &stretch(seq, &all, &[("Range", 1)], 1),
        );
        let later = Facts {
            first_test: false,
            ..facts(seq, &all, p)
        };
        unmeasured(&later, &found(&all), &next(&all, 1));
        unmeasured(
            &facts(seq, &all, p),
            &stretch(seq, &all, &[("Next", 0)], 0),
            &next(&all, 1),
        );
        unmeasured(&facts(seq, &all, p), &stretch(seq, &all, &[], 1), &next(&all, 1));
        unmeasured(&facts(seq, &all, TestEnd::Other), &found(&all), &next(&all, 1));
    }

    #[test]
    fn the_restart_delete_and_onrun_cells_and_one_fact_flipped_each() {
        let seq = Kind::Sequence;
        let (all, own) = (key(""), key("c"));
        let found = |k: &Key| stretch(seq, k, &[("Exists", 0)], 0);
        let (p, f) = (TestEnd::Passed, TestEnd::FailedTrusted);
        // E4, F4, E5 (every company): put back. Flipped: the company; a failed Delete; a Commit() after; not the first test.
        let restart = |k: &Key| stretch(seq, k, &[("Restart", 1)], 1);
        let delete = |k: &Key| stretch(seq, k, &[("Delete", 1)], 1);
        assert_eq!(left(&facts(seq, &all, p), &found(&all), &restart(&all)), Left::Restored);
        assert_eq!(left(&facts(seq, &all, f), &found(&all), &restart(&all)), Left::Restored);
        assert_eq!(left(&facts(seq, &all, p), &found(&all), &delete(&all)), Left::Restored);
        unmeasured(&facts(seq, &own, p), &found(&own), &restart(&own));
        unmeasured(&facts(seq, &own, f), &found(&own), &restart(&own));
        unmeasured(&facts(seq, &own, p), &found(&own), &delete(&own));
        unmeasured(&facts(seq, &all, f), &found(&all), &delete(&all));
        unmeasured(
            &facts(seq, &all, p),
            &found(&all),
            &stretch(seq, &all, &[("Restart", 1)], 2),
        );
        let later = Facts {
            first_test: false,
            ..facts(seq, &all, p)
        };
        unmeasured(&later, &found(&all), &restart(&all));
        // O1 (every company), O2 (the company): put back. Flipped: a Commit() in the test; OnRun's Insert alone; a failed
        // test.
        let fresh = |k: &Key| stretch(seq, k, &[("Exists", 0), ("Delete", 0), ("Insert", 0)], 0);
        let next_o = |k: &Key| stretch(seq, k, &[("Next", 0)], 0);
        assert_eq!(left(&facts(seq, &all, p), &fresh(&all), &next_o(&all)), Left::Restored);
        assert_eq!(left(&facts(seq, &own, p), &fresh(&own), &next_o(&own)), Left::Restored);
        unmeasured(
            &facts(seq, &all, p),
            &fresh(&all),
            &stretch(seq, &all, &[("Next", 0)], 1),
        );
        unmeasured(
            &facts(seq, &all, p),
            &stretch(seq, &all, &[("Insert", 0)], 0),
            &next_o(&all),
        );
        unmeasured(&facts(seq, &all, f), &fresh(&all), &next_o(&all));
    }

    #[test]
    fn the_key_cells_and_one_fact_flipped_each() {
        let k = ("app1".to_string(), "k".to_string());
        let st = Kind::Storage;
        let found = stretch(st, &k, &[("Contains", 0), ("Get", 0)], 0);
        let set = stretch(st, &k, &[("Contains", 1), ("Set", 1)], 1);
        let delete = stretch(st, &k, &[("Delete", 1)], 1);
        let (p, f) = (TestEnd::Passed, TestEnd::FailedTrusted);
        // K1, K3, K2.
        assert_eq!(left(&facts(st, &k, p), &found, &set), Left::Restored);
        assert_eq!(left(&facts(st, &k, f), &found, &set), Left::Restored);
        assert_eq!(left(&facts(st, &k, p), &found, &delete), Left::Restored);
        // Flipped: a failed Delete; another scope; an encrypted or secret value at the checkpoint; SetEncrypted; a Set of
        // a value that is not a Text; no Commit() before; a Commit() after; OnRun set it; not the codeunit's first test.
        unmeasured(&facts(st, &k, f), &found, &delete);
        let flip = |module_scope, plain, first_test| Facts {
            module_scope,
            plain,
            first_test,
            ..facts(st, &k, p)
        };
        unmeasured(&flip(false, true, true), &found, &set);
        unmeasured(&flip(true, false, true), &found, &set);
        unmeasured(&flip(true, false, true), &found, &delete);
        unmeasured(&flip(true, true, false), &found, &set);
        unmeasured(&facts(st, &k, p), &found, &stretch(st, &k, &[("SetEncrypted", 1)], 1));
        unmeasured(&facts(st, &k, p), &found, &stretch(st, &k, &[("SetNotText", 1)], 1));
        unmeasured(&facts(st, &k, p), &found, &stretch(st, &k, &[("Set", 0)], 0));
        unmeasured(&facts(st, &k, p), &found, &stretch(st, &k, &[("Set", 1)], 2));
        unmeasured(&facts(st, &k, p), &stretch(st, &k, &[("Set", 0)], 0), &set);
    }

    #[test]
    fn only_the_test_before_any_ended_test_is_the_first() {
        let mut log = Log::default();
        log.begin_tests();
        assert!(log.first_test());
        // A test that only read a sequence ended: the next test is not the first.
        log.call(Kind::Sequence, "Current", key(""));
        log.end_test();
        log.note_ended();
        assert!(!log.first_test());
    }
}
