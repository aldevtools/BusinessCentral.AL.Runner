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
//! [`Left::Unmeasured`].
//!
//! DRAFT, waits for readings under the probe runners: corpus PR 1749 (open; assumption `runner-function-no-commit`),
//! tests/al-language-isolation-probe/src/SqNextNoCommit.al ([`no_commit_cells`]). Entry points: `Log`, `left`, `TestEnd`.

use crate::sessionops::Sequence;
use al_builtins::assumptions::Assumption;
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
    commits: u32,
}

impl Stretch {
    fn writes(&self, kind: Kind, key: &Key) -> Vec<Call> {
        let calls = self.calls.get(&(kind, key.clone()));
        calls
            .into_iter()
            .flatten()
            .copied()
            .filter(|c| writes(kind, c.method))
            .collect()
    }
}

/// The methods that change a sequence or a slot (`SetNotText`: an `IsolatedStorage.Set` of a value that is not a Text, as
/// the log names it); every other call (Exists, Current, Contains, Get) reads.
pub(crate) fn writes(kind: Kind, method: &str) -> bool {
    match kind {
        Kind::Sequence => matches!(method, "Insert" | "Next" | "Range" | "Restart" | "Delete"),
        Kind::Storage => matches!(method, "Set" | "SetNotText" | "SetEncrypted" | "Delete"),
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

/// What the rollback leaves of a key the checkpoint held and the test changed, and the assumption its cell runs on.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum Left {
    /// As the test left it.
    Kept(Assumption),
    /// As at the checkpoint after OnRun.
    Restored(Assumption),
    /// No cell measures it.
    Unmeasured,
}

/// The data scope of an isolated storage slot, as [`left`] reads it.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum Scope {
    Module,
    /// DataScope::Company of the session's company.
    Company,
    /// User, CompanyAndUser, or a sequence (no scope).
    Other,
}

/// The facts of one key [`left`] reads.
pub(crate) struct Facts<'a> {
    pub kind: Kind,
    /// The key as [`Log`] holds it (loose).
    pub key: &'a Key,
    /// The session's company.
    pub company: &'a str,
    /// For a slot: its data scope, and whether the checkpoint holds a plain value (set with Set, not SetEncrypted or as
    /// a SecretText).
    pub scope: Scope,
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
    if let Some(left) = no_commit_cells(f, &on_run_writes, on_run, test) {
        return left;
    }
    // The one write of the test, and the AL Commit() statements of the test before and after it.
    let ([only], true) = (test_writes.as_slice(), f.first_test) else {
        return Left::Unmeasured;
    };
    let (before, after) = (only.commits_before, test.commits - only.commits_before);
    let (passed, failed) = (f.end == TestEnd::Passed, f.end == TestEnd::FailedTrusted);
    let (every, company) = (f.key.0.is_empty(), f.key.0 == f.company);
    let module_scope = f.scope == Scope::Module;
    let (kept, restored) = (
        Left::Kept(Assumption::RunnerFunctionStorage),
        Left::Restored(Assumption::RunnerFunctionStorage),
    );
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
            kept
        }
        // E4, F4 (test a fails): every company, put back.
        (Kind::Sequence, "Restart") if e_shape && every && after == 0 && (passed || failed) => restored,
        // E5: every company, put back.
        (Kind::Sequence, "Delete") if e_shape && every && after == 0 && passed => restored,
        // O1 (every company), O2 (the company): put back.
        (Kind::Sequence, "Next") if o_shape && (every || company) && passed => restored,
        // K1, K3 (test a fails): put back.
        (Kind::Storage, "Set") if e_shape && module_scope && f.plain && after == 0 && (passed || failed) => restored,
        // K2: put back.
        (Kind::Storage, "Delete") if e_shape && module_scope && f.plain && after == 0 && passed => restored,
        _ => Left::Unmeasured,
    }
}

/// The cells of corpus PR 1749 (open; assumption `runner-function-no-commit`), SqNextNoCommit.al: the sequence or key
/// was there before the codeunit (install codeunit 79389 :611), OnRun only read it ('found') and made no Commit(), test a
/// is the codeunit's first test and passed. Every sequence is of every company (CompanySpecific false, file header). Kept:
/// one, two or three Next with no Commit() in the test (N1 :88, N2 :153, N3 :219; T1 :364 makes its two through a
/// TryFunction), a Range after the one Commit() of Initialize (R1 :430). Put back: an IsolatedStorage.SetEncrypted of a
/// Module key (K4 :496) or a Set of a Text of a Company key (K5 :553), each set with a plain Set at the checkpoint, after
/// the one Commit() of Initialize. `None`: no cell of the PR, [`left`] reads the cells of corpus PR 1624.
/// C1 :287 (a chained third test) is not served: its test b changes a sequence an earlier test changed.
fn no_commit_cells(f: &Facts, on_run_writes: &[&str], on_run: &Stretch, test: &Stretch) -> Option<Left> {
    let by = Assumption::RunnerFunctionNoCommit;
    let found = on_run_writes.is_empty() && on_run.commits == 0;
    let (true, true, TestEnd::Passed) = (found, f.first_test, f.end) else {
        return None;
    };
    let writes = test.writes(f.kind, f.key);
    let methods: Vec<&str> = writes.iter().map(|c| c.method).collect();
    let every = f.key.0.is_empty();
    // The one Commit() of Initialize, before the write, and none after it.
    let after_initialize = test.commits == 1 && writes.first().map(|c| c.commits_before) == Some(1);
    match (f.kind, methods.as_slice()) {
        (Kind::Sequence, ["Next"] | ["Next", "Next"] | ["Next", "Next", "Next"]) if every && test.commits == 0 => {
            Some(Left::Kept(by))
        }
        (Kind::Sequence, ["Range"]) if every && after_initialize => Some(Left::Kept(by)),
        (Kind::Storage, ["SetEncrypted"]) if f.scope == Scope::Module && f.plain && after_initialize => {
            Some(Left::Restored(by))
        }
        (Kind::Storage, ["Set"]) if f.scope == Scope::Company && f.plain && after_initialize => {
            Some(Left::Restored(by))
        }
        _ => None,
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    const KEPT: Left = Left::Kept(Assumption::RunnerFunctionStorage);
    const BACK: Left = Left::Restored(Assumption::RunnerFunctionStorage);
    const KEPT_NC: Left = Left::Kept(Assumption::RunnerFunctionNoCommit);
    const BACK_NC: Left = Left::Restored(Assumption::RunnerFunctionNoCommit);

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
            scope: Scope::Module,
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
        assert_eq!(left(&facts(seq, &all, p), &found(&all), &next(&all, 1)), KEPT);
        assert_eq!(left(&facts(seq, &all, f), &found(&all), &next(&all, 1)), KEPT);
        assert_eq!(left(&facts(seq, &all, p), &found(&all), &next(&all, 2)), KEPT);
        assert_eq!(left(&facts(seq, &own, p), &found(&own), &next(&own, 1)), KEPT);
        // Flipped: F1, E3 of the company; F1 with a Commit() after; another company; no Commit() before; two before;
        // two Nexts; a Range; not the codeunit's first test; OnRun took a Next; OnRun committed; a test refused.
        unmeasured(&facts(seq, &own, f), &found(&own), &next(&own, 1));
        unmeasured(&facts(seq, &own, p), &found(&own), &next(&own, 2));
        unmeasured(&facts(seq, &all, f), &found(&all), &next(&all, 2));
        let other = key("d");
        unmeasured(&facts(seq, &other, p), &found(&other), &next(&other, 1));
        // No Commit() at all: N1 of corpus PR 1749 (no_commit_cells).
        assert_eq!(
            left(
                &facts(seq, &all, p),
                &found(&all),
                &stretch(seq, &all, &[("Next", 0)], 0)
            ),
            KEPT_NC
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
        // A Range after one Commit(): R1 of corpus PR 1749 (no_commit_cells).
        assert_eq!(
            left(
                &facts(seq, &all, p),
                &found(&all),
                &stretch(seq, &all, &[("Range", 1)], 1)
            ),
            KEPT_NC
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
        assert_eq!(left(&facts(seq, &all, p), &found(&all), &restart(&all)), BACK);
        assert_eq!(left(&facts(seq, &all, f), &found(&all), &restart(&all)), BACK);
        assert_eq!(left(&facts(seq, &all, p), &found(&all), &delete(&all)), BACK);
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
        assert_eq!(left(&facts(seq, &all, p), &fresh(&all), &next_o(&all)), BACK);
        assert_eq!(left(&facts(seq, &own, p), &fresh(&own), &next_o(&own)), BACK);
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
        assert_eq!(left(&facts(st, &k, p), &found, &set), BACK);
        assert_eq!(left(&facts(st, &k, f), &found, &set), BACK);
        assert_eq!(left(&facts(st, &k, p), &found, &delete), BACK);
        // Flipped: a failed Delete; another scope; an encrypted or secret value at the checkpoint; SetEncrypted; a Set of
        // a value that is not a Text; no Commit() before; a Commit() after; OnRun set it; not the codeunit's first test.
        unmeasured(&facts(st, &k, f), &found, &delete);
        let flip = |module_scope: bool, plain, first_test| Facts {
            scope: if module_scope { Scope::Module } else { Scope::Other },
            plain,
            first_test,
            ..facts(st, &k, p)
        };
        unmeasured(&flip(false, true, true), &found, &set);
        unmeasured(&flip(true, false, true), &found, &set);
        unmeasured(&flip(true, false, true), &found, &delete);
        unmeasured(&flip(true, true, false), &found, &set);
        // SetEncrypted after the Commit() of Initialize: K4 of corpus PR 1749 (no_commit_cells).
        assert_eq!(
            left(&facts(st, &k, p), &found, &stretch(st, &k, &[("SetEncrypted", 1)], 1)),
            BACK_NC
        );
        unmeasured(&facts(st, &k, p), &found, &stretch(st, &k, &[("SetNotText", 1)], 1));
        unmeasured(&facts(st, &k, p), &found, &stretch(st, &k, &[("Set", 0)], 0));
        unmeasured(&facts(st, &k, p), &found, &stretch(st, &k, &[("Set", 1)], 2));
        unmeasured(&facts(st, &k, p), &stretch(st, &k, &[("Set", 0)], 0), &set);
    }

    #[test]
    fn the_no_commit_cells_and_one_fact_flipped_each() {
        let seq = Kind::Sequence;
        let (all, own) = (key(""), key("c"));
        let found = |k: &Key| stretch(seq, k, &[("Exists", 0)], 0);
        let nexts = |k: &Key, n: usize| {
            let calls: Vec<(&'static str, u32)> = std::iter::repeat_n(("Next", 0), n).collect();
            stretch(seq, k, &calls, 0)
        };
        let p = TestEnd::Passed;
        // N1, N2, N3, T1: one to three Nexts, no Commit(); R1: Range after Initialize's Commit().
        for n in 1..=3 {
            assert_eq!(left(&facts(seq, &all, p), &found(&all), &nexts(&all, n)), KEPT_NC);
        }
        let range = stretch(seq, &all, &[("Range", 1)], 1);
        assert_eq!(left(&facts(seq, &all, p), &found(&all), &range), KEPT_NC);
        // Flipped: four Nexts; the company (No. Series' default overload); a Commit() after; a failed test; not the
        // codeunit's first test; OnRun took a Next; a Range without Initialize's Commit(); Next then Range.
        unmeasured(&facts(seq, &all, p), &found(&all), &nexts(&all, 4));
        unmeasured(&facts(seq, &own, p), &found(&own), &nexts(&own, 2));
        unmeasured(
            &facts(seq, &all, p),
            &found(&all),
            &stretch(seq, &all, &[("Next", 0), ("Next", 0)], 1),
        );
        unmeasured(&facts(seq, &all, TestEnd::FailedTrusted), &found(&all), &nexts(&all, 2));
        let later = Facts {
            first_test: false,
            ..facts(seq, &all, p)
        };
        unmeasured(&later, &found(&all), &nexts(&all, 2));
        unmeasured(
            &facts(seq, &all, p),
            &stretch(seq, &all, &[("Next", 0)], 0),
            &nexts(&all, 2),
        );
        unmeasured(
            &facts(seq, &all, p),
            &found(&all),
            &stretch(seq, &all, &[("Range", 0)], 0),
        );
        unmeasured(
            &facts(seq, &all, p),
            &found(&all),
            &stretch(seq, &all, &[("Next", 0), ("Range", 0)], 0),
        );
        // K4 (Module, SetEncrypted), K5 (Company, Set). Flipped: User scope; Company SetEncrypted; encrypted at the
        // checkpoint; no Commit() before.
        let k = ("app1".to_string(), "k".to_string());
        let st = Kind::Storage;
        let kfound = stretch(st, &k, &[("Contains", 0)], 0);
        let with = |scope, plain| Facts {
            scope,
            plain,
            ..facts(st, &k, p)
        };
        let set_enc = stretch(st, &k, &[("SetEncrypted", 1)], 1);
        let set = stretch(st, &k, &[("Set", 1)], 1);
        assert_eq!(left(&with(Scope::Module, true), &kfound, &set_enc), BACK_NC);
        assert_eq!(left(&with(Scope::Company, true), &kfound, &set), BACK_NC);
        unmeasured(&with(Scope::Other, true), &kfound, &set);
        unmeasured(&with(Scope::Company, true), &kfound, &set_enc);
        unmeasured(&with(Scope::Module, false), &kfound, &set_enc);
        unmeasured(&with(Scope::Company, true), &kfound, &stretch(st, &k, &[("Set", 0)], 0));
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
