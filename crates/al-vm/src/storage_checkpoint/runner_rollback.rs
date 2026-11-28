//! What the rollback of a test runner codeunit with TestIsolation = Function leaves of an isolated storage key or a
//! number sequence that was there before a test and that the test changed ([`left`]), from the calls the codeunit's OnRun
//! and the running test made on it ([`Log`]).
//!
//! Corpus PR 1624 (merged, not in the pin; assumption `runner-function-storage`), tests/al-language-isolation-probe/src/
//! SqNextFunction.al, read on the corpus's Windows nightly on BC 28.4 under runner 61300: test a changes the key or the
//! sequence, test b of the same codeunit reads it. Kept: a `Next` on a sequence there before the codeunit (E1 :127, E2
//! :193, E3 :259; F1 :655 where test a fails). Put back: `Restart` (E4 :326; F4 :722 fails), `Delete` (E5 :392), a `Next`
//! on a sequence OnRun deleted and inserted again (O1 :525, O2 :590), `IsolatedStorage.Set` (K1 :789; K3 :905 fails) and
//! `Delete` (K2 :847) of a key with DataScope Module. Every other shape is [`Left::Unmeasured`]. Entry points: `Log`,
//! `left`, `TestEnd`.

use crate::sessionops::Sequence;
use std::collections::{BTreeSet, HashMap};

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
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, PartialOrd, Ord)]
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

/// The methods that change a sequence or a slot; every other call (Exists, Current, Contains, Get) reads.
pub(crate) fn writes(kind: Kind, method: &str) -> bool {
    match kind {
        Kind::Sequence => matches!(method, "Insert" | "Next" | "Range" | "Restart" | "Delete"),
        Kind::Storage => matches!(method, "Set" | "SetEncrypted" | "Delete"),
    }
}

/// The calls of a test codeunit under a runner codeunit's Function isolation: its OnRun's, the running test's, and the
/// sequences an earlier test kept.
#[derive(Debug, Default)]
pub(crate) struct Log {
    on_run: Stretch,
    test: Stretch,
    in_tests: bool,
    /// The sequences an earlier test kept: by loose key, and by exact key their state as kept and at the checkpoint.
    kept: BTreeSet<Key>,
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

    pub(crate) fn on_run(&self) -> &Stretch {
        &self.on_run
    }

    pub(crate) fn was_kept(&self, key: &Key) -> bool {
        self.kept.contains(key)
    }

    /// `key` (`loose` as the log holds it) is kept as `now`; `then`: its state at the checkpoint.
    pub(crate) fn keep(&mut self, loose: Key, key: Key, now: Sequence, then: Sequence) {
        self.kept.insert(loose);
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
    /// For a slot: its data scope is Module.
    pub module_scope: bool,
    /// An earlier test of the codeunit kept the sequence ([`Left::Kept`]).
    pub kept_before: bool,
    pub end: TestEnd,
}

/// What the rollback leaves of a key, by the cells of corpus PR 1624 (module header). `on_run` and `test`: the calls of
/// the codeunit's OnRun and of the test that ended.
pub(crate) fn left(f: &Facts, on_run: &Stretch, test: &Stretch) -> Left {
    let on_run_writes: Vec<&str> = on_run.writes(f.kind, f.key).iter().map(|c| c.method).collect();
    let test_writes = test.writes(f.kind, f.key);
    // The one write of the test, and whether an AL Commit() of the test ran before it.
    let [only] = test_writes.as_slice() else {
        return Left::Unmeasured;
    };
    let committed_before = only.commits_before >= 1;
    let ended = |ends: &[TestEnd]| ends.contains(&f.end);
    let both = [TestEnd::Passed, TestEnd::FailedTrusted];
    let own_company = f.key.0 == f.company;
    // OnRun read it at most, and committed nothing (the E and K cells: Exists, or Contains and Get, on the 'found' path).
    let untouched = on_run_writes.is_empty() && on_run.commits == 0 && !f.kept_before;
    match (f.kind, only.method) {
        // E1 (company), E2 (every company), E3 (a Commit() after it too), F1 (test a fails): kept.
        (Kind::Sequence, "Next")
            if untouched && committed_before && (own_company || f.key.0.is_empty()) && ended(&both) =>
        {
            Left::Kept
        }
        // E4, F4 (test a fails): put back.
        (Kind::Sequence, "Restart") if untouched && committed_before && own_company && ended(&both) => Left::Restored,
        // E5: put back.
        (Kind::Sequence, "Delete") if untouched && committed_before && own_company && ended(&[TestEnd::Passed]) => {
            Left::Restored
        }
        // O1 (company), O2 (every company): OnRun deleted the sequence there before and inserted it again, without a
        // Commit(); the test, without a Commit(), takes Next and passes. Put back.
        (Kind::Sequence, "Next")
            if on_run_writes == ["Delete", "Insert"]
                && on_run.commits == 0
                && !f.kept_before
                && test.commits == 0
                && (own_company || f.key.0.is_empty())
                && ended(&[TestEnd::Passed]) =>
        {
            Left::Restored
        }
        // K1, K3 (test a fails): put back.
        (Kind::Storage, "Set") if untouched && committed_before && f.module_scope && ended(&both) => Left::Restored,
        // K2: put back.
        (Kind::Storage, "Delete") if untouched && committed_before && f.module_scope && ended(&[TestEnd::Passed]) => {
            Left::Restored
        }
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
            kept_before: false,
            end,
        }
    }

    #[test]
    fn the_measured_cells_and_one_fact_flipped_each() {
        let k = key("c");
        let seq = Kind::Sequence;
        let found = stretch(seq, &k, &[("Exists", 0)], 0);
        let next = stretch(seq, &k, &[("Exists", 1), ("Current", 1), ("Next", 1)], 1);
        // E1, F1: kept.
        assert_eq!(left(&facts(seq, &k, TestEnd::Passed), &found, &next), Left::Kept);
        assert_eq!(left(&facts(seq, &k, TestEnd::FailedTrusted), &found, &next), Left::Kept);
        // E2: every company.
        let all = key("");
        let next_all = stretch(seq, &all, &[("Next", 1)], 1);
        let found_all = stretch(seq, &all, &[], 0);
        assert_eq!(
            left(&facts(seq, &all, TestEnd::Passed), &found_all, &next_all),
            Left::Kept
        );
        // Flipped: no Commit() before the Next; two Nexts; a Range; another company; an earlier keep; OnRun took a
        // Next; OnRun committed; a test refused while it ran.
        let unmeasured =
            |f: &Facts, on_run: &Stretch, test: &Stretch| assert_eq!(left(f, on_run, test), Left::Unmeasured);
        unmeasured(
            &facts(seq, &k, TestEnd::Passed),
            &found,
            &stretch(seq, &k, &[("Next", 0)], 0),
        );
        unmeasured(
            &facts(seq, &k, TestEnd::Passed),
            &found,
            &stretch(seq, &k, &[("Next", 1), ("Next", 1)], 1),
        );
        unmeasured(
            &facts(seq, &k, TestEnd::Passed),
            &found,
            &stretch(seq, &k, &[("Range", 1)], 1),
        );
        let other = key("d");
        unmeasured(
            &facts(seq, &other, TestEnd::Passed),
            &found,
            &stretch(seq, &other, &[("Next", 1)], 1),
        );
        let kept = Facts {
            kept_before: true,
            ..facts(seq, &k, TestEnd::Passed)
        };
        unmeasured(&kept, &found, &next);
        unmeasured(
            &facts(seq, &k, TestEnd::Passed),
            &stretch(seq, &k, &[("Next", 0)], 0),
            &next,
        );
        unmeasured(&facts(seq, &k, TestEnd::Passed), &stretch(seq, &k, &[], 1), &next);
        unmeasured(&facts(seq, &k, TestEnd::Other), &found, &next);
        // E4, F4, E5: put back; a failed Delete is not measured.
        let restart = stretch(seq, &k, &[("Restart", 1)], 1);
        assert_eq!(left(&facts(seq, &k, TestEnd::Passed), &found, &restart), Left::Restored);
        assert_eq!(
            left(&facts(seq, &k, TestEnd::FailedTrusted), &found, &restart),
            Left::Restored
        );
        let delete = stretch(seq, &k, &[("Delete", 1)], 1);
        assert_eq!(left(&facts(seq, &k, TestEnd::Passed), &found, &delete), Left::Restored);
        unmeasured(&facts(seq, &k, TestEnd::FailedTrusted), &found, &delete);
        unmeasured(
            &facts(seq, &all, TestEnd::Passed),
            &found_all,
            &stretch(seq, &all, &[("Restart", 1)], 1),
        );
        // O1, O2: put back; with a Commit() in the test, or OnRun's Insert alone, not measured.
        let fresh = stretch(seq, &k, &[("Exists", 0), ("Delete", 0), ("Insert", 0)], 0);
        let next_o = stretch(seq, &k, &[("Next", 0)], 0);
        assert_eq!(left(&facts(seq, &k, TestEnd::Passed), &fresh, &next_o), Left::Restored);
        unmeasured(
            &facts(seq, &k, TestEnd::Passed),
            &fresh,
            &stretch(seq, &k, &[("Next", 0)], 1),
        );
        unmeasured(
            &facts(seq, &k, TestEnd::Passed),
            &stretch(seq, &k, &[("Insert", 0)], 0),
            &next_o,
        );
        unmeasured(&facts(seq, &k, TestEnd::FailedTrusted), &fresh, &next_o);
    }

    #[test]
    fn the_key_cells_and_one_fact_flipped_each() {
        let k = ("app1".to_string(), "k".to_string());
        let st = Kind::Storage;
        let found = stretch(st, &k, &[("Contains", 0), ("Get", 0)], 0);
        let set = stretch(st, &k, &[("Contains", 1), ("Set", 1)], 1);
        let delete = stretch(st, &k, &[("Delete", 1)], 1);
        // K1, K3, K2.
        assert_eq!(left(&facts(st, &k, TestEnd::Passed), &found, &set), Left::Restored);
        assert_eq!(
            left(&facts(st, &k, TestEnd::FailedTrusted), &found, &set),
            Left::Restored
        );
        assert_eq!(left(&facts(st, &k, TestEnd::Passed), &found, &delete), Left::Restored);
        // Flipped: a failed Delete; another scope; SetEncrypted; no Commit() before; OnRun set it.
        let unmeasured =
            |f: &Facts, on_run: &Stretch, test: &Stretch| assert_eq!(left(f, on_run, test), Left::Unmeasured);
        unmeasured(&facts(st, &k, TestEnd::FailedTrusted), &found, &delete);
        unmeasured(
            &Facts {
                module_scope: false,
                ..facts(st, &k, TestEnd::Passed)
            },
            &found,
            &set,
        );
        unmeasured(
            &facts(st, &k, TestEnd::Passed),
            &found,
            &stretch(st, &k, &[("SetEncrypted", 1)], 1),
        );
        unmeasured(
            &facts(st, &k, TestEnd::Passed),
            &found,
            &stretch(st, &k, &[("Set", 0)], 0),
        );
        unmeasured(
            &facts(st, &k, TestEnd::Passed),
            &stretch(st, &k, &[("Set", 0)], 0),
            &set,
        );
    }
}
