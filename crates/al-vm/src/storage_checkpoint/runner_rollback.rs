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
//! [`Left::Unmeasured`]. Served on the major the probe ran on ([`Facts::e_cells`]).
//!
//! Corpus PR 1749 (open; assumption `runner-function-no-commit`), the cells of SqNextNoCommit.al without a Commit() before
//! the change ([`no_commit_cells`]), measured on BC 28.4 and BC 29 ([`Facts::no_commit_cells`]), and there the three-Next
//! cells of corpus PR 1841 SqNextThree.al (assumption `runner-function-company-three-nexts`). Entry points: `Log`,
//! `left`, `TestEnd`.

use crate::sessionops::Sequence;
use al_builtins::assumptions::Assumption;
use std::collections::HashMap;

type Key = (String, String);

/// What a stretch can change besides number sequences, counted from the session's start
/// ([`Session::runner_log_rows`](crate::Session::runner_log_rows)); two values compared say whether the code between them
/// did any of it.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub(crate) struct Rows {
    /// The writes of the session's tables (al-data `MemStore::writes`).
    pub table_writes: u64,
    /// The calls of a temporary Record from AL code (`DataAccess::temporary_record_calls`, a temporary table having a store of
    /// its own).
    pub temporary_record_calls: u64,
    /// The commits of the code under test (`Session::commits_by_code`): an AL `Commit()`, a Codeunit.Run, a report, an XMLport
    /// import, a TestPage operation, an isolated event's subscriber.
    pub commits: u64,
    /// The writes of the CRM table connections' stores.
    pub crm_writes: u64,
    /// The transaction worlds entered (`TxState::worlds_entered`: a `Codeunit.Run`, a report, an XMLport or a TestPage
    /// operation, whether it committed or not).
    pub worlds_entered: u64,
    /// The calls of a Page or TestPage method from AL code (`DataAccess::page_calls`).
    pub page_calls: u64,
}

/// The assumptions of the cells whose majors al-version `runner_function_no_commit_measured` names: a served reader on
/// a major that inherits them takes the inherited mark too (`Session::serve_measured`).
pub(crate) const NO_COMMIT_MAJORS: [Assumption; 2] = [
    Assumption::RunnerFunctionNoCommit,
    Assumption::RunnerFunctionCompanyThreeNexts,
];

/// Every assumption a served sequence carries for the next test only; the marks end with that test
/// (`Session::end_next_test_marks`).
pub(crate) const NEXT_TEST_MARKS: [Assumption; 4] = [
    Assumption::RunnerFunctionStorage,
    Assumption::RunnerFunctionNoCommit,
    Assumption::RunnerFunctionCompanyThreeNexts,
    Assumption::VersionInheritsNearestMeasured,
];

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

/// The calls of OnRun or of one test, by kind and key (the name without trailing spaces, in lower case), and what else
/// the stretch did to the transaction: its AL Commit() statements (`commits`), the rollbacks of a run that failed (a
/// guarded `Codeunit.Run`, a report, an XMLport import, a background session, an isolated event's subscriber:
/// `failed_runs`), and whether it committed, wrote a table row or a CRM row, or called a temporary Record (`changed`:
/// [`Rows`] changed).
#[derive(Debug, Default)]
pub(crate) struct Stretch {
    calls: HashMap<(Kind, Key), Vec<Call>>,
    pub(crate) commits: u32,
    failed_runs: u32,
    changed: bool,
}

impl Stretch {
    /// A stretch whose only calls are `calls` on `key`, with `commits` AL Commit() statements in all.
    #[cfg(test)]
    pub(crate) fn of(kind: Kind, key: Key, calls: Vec<Call>, commits: u32) -> Stretch {
        Stretch {
            calls: HashMap::from([((kind, key), calls)]),
            commits,
            ..Stretch::default()
        }
    }

    /// The stretch committed nothing (no commit of the session at all), no run in it failed, and it wrote no table row or CRM
    /// row and called no temporary Record: test a of cells T1, T4, T5 and T6 of corpus PR 1841 and their OnRun, which only
    /// read the sequence.
    fn quiet(&self) -> bool {
        (self.commits, self.failed_runs, self.changed) == (0, 0, false)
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
    /// The [`Rows`] when the running stretch began.
    rows_at: Rows,
    /// The tests of the codeunit that ended, whatever their end left.
    tests_ended: u32,
    /// The sequences an earlier test kept, by exact key: their state as kept and at the checkpoint.
    kept_values: HashMap<Key, (Sequence, Sequence)>,
    /// The calls of the codeunit's first test, once it ended.
    first: Option<Stretch>,
    /// Only IsolatedStorage calls are kept: the log of the hub's Function isolation (`hub_rollback.rs`), which keeps its own
    /// log of NumberSequence calls (`hub_sequences.rs`).
    storage_only: bool,
}

impl Log {
    /// A log of IsolatedStorage calls only.
    pub(crate) fn storage_only() -> Log {
        Log {
            storage_only: true,
            ..Log::default()
        }
    }

    /// The stretch that runs now: OnRun until the checkpoint, then the running test.
    fn running(&mut self) -> &mut Stretch {
        if self.in_tests {
            &mut self.test
        } else {
            &mut self.on_run
        }
    }

    pub(crate) fn call(&mut self, kind: Kind, method: &'static str, key: Key) {
        if self.storage_only && kind != Kind::Storage {
            return;
        }
        let stretch = self.running();
        let commits_before = stretch.commits;
        stretch
            .calls
            .entry((kind, key))
            .or_default()
            .push(Call { method, commits_before });
    }

    /// An AL `Commit()` statement ran (every other commit shows in [`Rows`]).
    pub(crate) fn commit(&mut self) {
        self.running().commits += 1;
    }

    /// The rollback of a run that failed.
    pub(crate) fn failed_run(&mut self) {
        self.running().failed_runs += 1;
    }

    /// The log begins, at `rows`.
    pub(crate) fn begin(mut self, rows: Rows) -> Log {
        self.rows_at = rows;
        self
    }

    /// The checkpoint after OnRun is taken, at `rows`: the tests begin.
    pub(crate) fn begin_tests(&mut self, rows: Rows) {
        self.on_run.changed = rows != self.rows_at;
        self.rows_at = rows;
        self.in_tests = true;
        self.test = Stretch::default();
    }

    /// The running test ended, at `rows`: its calls, and the next test begins.
    pub(crate) fn end_test(&mut self, rows: Rows) -> Stretch {
        self.test.changed = rows != self.rows_at;
        self.rows_at = rows;
        std::mem::take(&mut self.test)
    }

    /// A test of the codeunit ended, with its calls `test`: the tests after it are not the codeunit's first.
    pub(crate) fn note_ended(&mut self, test: Option<Stretch>) {
        if self.tests_ended == 0 {
            self.first = test;
        }
        self.tests_ended += 1;
    }

    /// The position of the test that ends now in the codeunit (the first is 1): the tests that ended before it, and it.
    pub(crate) fn position(&self) -> u32 {
        self.tests_ended + 1
    }

    /// The calls of the codeunit's first test, when the test that ends now is its second.
    pub(crate) fn first_when_second(&self) -> Option<&Stretch> {
        self.first.as_ref().filter(|_| self.tests_ended == 1)
    }

    /// An earlier test of the codeunit kept sequence `key` (its exact key, as [`Log::keep`] holds it).
    pub(crate) fn kept(&self, key: &Key) -> bool {
        self.kept_values.contains_key(key)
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
    /// The calls of the codeunit's first test, when the test that ended is its second ([`Log::first_when_second`]); and
    /// whether an earlier test kept this sequence ([`Log::kept`]).
    pub first: Option<&'a Stretch>,
    pub kept_before: bool,
    pub end: TestEnd,
    /// The target has an answer of corpus PR 1624 (run on BC 28.4, al-version `runner_function_storage_measured`), and one
    /// of corpus PR 1749 (run on BC 28.4 and BC 29, `runner_function_no_commit_measured`); another major inherits them.
    pub e_cells: bool,
    pub no_commit_cells: bool,
    /// The key is there after the test, and was there at the checkpoint (with the sequences earlier tests kept).
    pub now_present: bool,
    pub then_present: bool,
}

/// What the rollback leaves of a key: by the cells of corpus PR 1749 ([`no_commit_cells`], first), else by those of corpus
/// PR 1624 (module header). `on_run` and `test`: the calls of the codeunit's OnRun and of the test that ended. In every
/// cell the key was there at the checkpoint, and after the test it is there, but after a Delete (E5, K2): a key a test
/// removed otherwise (a Next past the BigInteger range removes the sequence, and a TryFunction can catch its error, so the
/// test passes) is no cell's shape.
pub(crate) fn left(f: &Facts, on_run: &Stretch, test: &Stretch) -> Left {
    let deleted = test.writes(f.kind, f.key).last().map(|c| c.method) == Some("Delete");
    match cells(f, on_run, test) {
        served @ (Left::Kept(_) | Left::Restored(_)) if f.then_present && f.now_present == !deleted => served,
        _ => Left::Unmeasured,
    }
}

/// [`left`] before the presence check.
fn cells(f: &Facts, on_run: &Stretch, test: &Stretch) -> Left {
    let on_run_writes: Vec<&str> = on_run.writes(f.kind, f.key).iter().map(|c| c.method).collect();
    let test_writes = test.writes(f.kind, f.key);
    if let Some(left) = no_commit_cells(f, &on_run_writes, on_run, test) {
        return left;
    }
    // The one write of the test, and the AL Commit() statements of the test before and after it.
    let ([only], true, true) = (test_writes.as_slice(), f.first_test, f.e_cells) else {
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

/// The cells of corpus PR 1749 (open; assumption `runner-function-no-commit`), SqNextNoCommit.al, measured under runner 61300
/// (TestIsolation = Function) on BC 28.4 and BC 29, the same on both; each reading test asserts its runner's reading. In each
/// cell the sequence or key was there before the run of the codeunit (made outside any test isolation) and its OnRun only
/// read it ('found') and made no Commit(), and test a is the codeunit's first test and passed. Kept, the next test reads
/// `b_start = a_changed`: one, two or three Next on a sequence of every company (CompanySpecific false) with no Commit() in
/// the test (N1b :137, N2b :211, N3b :286; T1b :446, whose test a takes its two through a TryFunction); one or two Next on a
/// sequence of the company made and read with the overloads without CompanySpecific, no Commit() (D2b :839, D1b :732, both
/// through a TryFunction); a Range after the one Commit() of Initialize (R1b :519); and C1c :371: test a took one Next on a
/// sequence of every company, test b, the codeunit's second, takes one more, no Commit() in either, and test c reads it
/// kept. Put back, test b reads `v0`: an IsolatedStorage.SetEncrypted of a Module key (K4b :592) or a Set of a Text of a
/// Company key (K5b :657), each set with a plain Set at the checkpoint, after the one Commit() of Initialize. `None`: no cell
/// of the PR; [`left`] reads the cells of corpus PR 1624. Three Next on a sequence of the company, kept: corpus PR 1841
/// (assumption `runner-function-company-three-nexts`), SqNextThree.al T1 :97, T4 :250, T5 :301, T6 :352 under runner 61300.
fn no_commit_cells(f: &Facts, on_run_writes: &[&str], on_run: &Stretch, test: &Stretch) -> Option<Left> {
    let (kept, restored) = (
        Some(Left::Kept(Assumption::RunnerFunctionNoCommit)),
        Some(Left::Restored(Assumption::RunnerFunctionNoCommit)),
    );
    let found = on_run_writes.is_empty() && on_run.commits == 0;
    let (true, true, TestEnd::Passed) = (f.no_commit_cells, found, f.end) else {
        return None;
    };
    let writes = test.writes(f.kind, f.key);
    let methods: Vec<&str> = writes.iter().map(|c| c.method).collect();
    let (every, company, none) = (f.key.0.is_empty(), f.key.0 == f.company, test.commits == 0);
    // C1's test b: the first test kept the sequence with one Next and no Commit() (C1a, the N1 shape).
    if let Some(first) = f.first {
        let first_one_next = first.writes(f.kind, f.key).iter().map(|c| c.method).eq(["Next"]) && first.commits == 0;
        return match (f.kind, methods.as_slice()) {
            (Kind::Sequence, ["Next"]) if every && none && f.kept_before && first_one_next => kept,
            _ => None,
        };
    }
    let true = f.first_test else {
        return None;
    };
    // The one Commit() of Initialize, before the write, and none after it.
    let after_initialize = test.commits == 1 && writes.first().map(|c| c.commits_before) == Some(1);
    match (f.kind, methods.as_slice()) {
        // N1, N2, N3, T1, C1a.
        (Kind::Sequence, ["Next"] | ["Next", "Next"] | ["Next", "Next", "Next"]) if every && none => kept,
        // D2, D1.
        (Kind::Sequence, ["Next"] | ["Next", "Next"]) if company && none => kept,
        // Corpus PR 1841 SqNextThree.al under runner 61300: T1 :97 (a TryFunction that succeeds), T4 :250 (Error after
        // them in the TryFunction), T5 :301 (direct), T6 :352 (Error after them in asserterror); the same reading in all four.
        // In each, neither OnRun nor test a commits, runs a codeunit or writes a table row ([`Stretch::quiet`]).
        (Kind::Sequence, ["Next", "Next", "Next"]) if company && test.quiet() && on_run.quiet() => {
            Some(Left::Kept(Assumption::RunnerFunctionCompanyThreeNexts))
        }
        // R1.
        (Kind::Sequence, ["Range"]) if every && after_initialize => kept,
        // K4, K5.
        (Kind::Storage, ["SetEncrypted"]) if f.scope == Scope::Module && f.plain && after_initialize => restored,
        (Kind::Storage, ["Set"]) if f.scope == Scope::Company && f.plain && after_initialize => restored,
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
            first: None,
            kept_before: false,
            end,
            e_cells: true,
            no_commit_cells: true,
            now_present: true,
            then_present: true,
        }
    }

    /// `f` with the key gone after the test (a Delete, or a Next past the BigInteger range).
    fn gone<'a>(f: Facts<'a>) -> Facts<'a> {
        Facts {
            now_present: false,
            ..f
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
        assert_eq!(left(&gone(facts(seq, &all, p)), &found(&all), &delete(&all)), BACK);
        // E5 with the sequence still there after its Delete; E4 with the sequence gone: not the cells.
        unmeasured(&facts(seq, &all, p), &found(&all), &delete(&all));
        unmeasured(&gone(facts(seq, &all, p)), &found(&all), &restart(&all));
        unmeasured(&facts(seq, &own, p), &found(&own), &restart(&own));
        unmeasured(&facts(seq, &own, f), &found(&own), &restart(&own));
        unmeasured(&gone(facts(seq, &own, p)), &found(&own), &delete(&own));
        unmeasured(&gone(facts(seq, &all, f)), &found(&all), &delete(&all));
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
        assert_eq!(left(&gone(facts(st, &k, p)), &found, &delete), BACK);
        // Flipped: a failed Delete; another scope; an encrypted or secret value at the checkpoint; SetEncrypted; a Set of
        // a value that is not a Text; no Commit() before; a Commit() after; OnRun set it; not the codeunit's first test.
        unmeasured(&gone(facts(st, &k, f)), &found, &delete);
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
    fn three_nexts_on_the_company_and_one_fact_flipped_each() {
        // T1, T4, T5, T6 of SqNextThree.al (corpus PR 1841): three Next on a sequence of the company that
        // was there before the codeunit, OnRun only read it, no Commit(), the codeunit's first test passed: kept.
        let seq = Kind::Sequence;
        let own = key("c");
        let found = stretch(seq, &own, &[("Exists", 0)], 0);
        let three = stretch(seq, &own, &[("Next", 0), ("Next", 0), ("Next", 0)], 0);
        let kept = Left::Kept(Assumption::RunnerFunctionCompanyThreeNexts);
        let p = TestEnd::Passed;
        let passed = facts(seq, &own, p);
        assert_eq!(left(&passed, &found, &three), kept);
        // Flipped, one fact each: a Commit() before or after the Nexts; a Range or Restart after them; a failed test; not the
        // codeunit's first test; OnRun took a Next; OnRun committed; a major neither probe ran on; the sequence gone after.
        let calls = |c: &[(&'static str, u32)], commits| stretch(seq, &own, c, commits);
        let n = ("Next", 0);
        unmeasured(&passed, &found, &calls(&[n, n, n], 1));
        unmeasured(
            &facts(seq, &own, p),
            &found,
            &calls(&[("Next", 1), ("Next", 1), ("Next", 1)], 1),
        );
        unmeasured(&passed, &found, &calls(&[n, n, n, ("Range", 0)], 0));
        unmeasured(&passed, &found, &calls(&[n, n, n, ("Restart", 0)], 0));
        unmeasured(&facts(seq, &own, TestEnd::FailedTrusted), &found, &three);
        unmeasured(&facts(seq, &own, TestEnd::Other), &found, &three);
        let later = Facts {
            first_test: false,
            ..facts(seq, &own, p)
        };
        unmeasured(&later, &found, &three);
        unmeasured(&passed, &calls(&[("Next", 0)], 0), &three);
        unmeasured(&passed, &calls(&[("Exists", 0)], 1), &three);
        let unmeasured_major = Facts {
            e_cells: false,
            no_commit_cells: false,
            ..facts(seq, &own, p)
        };
        unmeasured(&unmeasured_major, &found, &three);
        unmeasured(&gone(facts(seq, &own, p)), &found, &three);
    }

    #[test]
    fn quiet_needs_every_condition() {
        let seq = Kind::Sequence;
        let all = key("");
        let quiet = stretch(seq, &all, &[("Next", 0)], 0);
        assert!(quiet.quiet());
        // One fact flipped each: an AL Commit(), a failed run, a commit, written row, CRM row or temporary Record call (one `Rows` change).
        let flipped = [
            Stretch {
                commits: 1,
                ..stretch(seq, &all, &[("Next", 0)], 0)
            },
            Stretch {
                failed_runs: 1,
                ..stretch(seq, &all, &[("Next", 0)], 0)
            },
            Stretch {
                changed: true,
                ..stretch(seq, &all, &[("Next", 0)], 0)
            },
        ];
        for s in &flipped {
            assert!(!s.quiet());
        }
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
        // N1, N2, N3, T1: one to three Nexts on every company, no Commit(); D2, D1: one or two on the company; R1: Range
        // after Initialize's Commit().
        for n in 1..=3 {
            assert_eq!(left(&facts(seq, &all, p), &found(&all), &nexts(&all, n)), KEPT_NC);
        }
        for n in 1..=2 {
            assert_eq!(left(&facts(seq, &own, p), &found(&own), &nexts(&own, n)), KEPT_NC);
        }
        let range = stretch(seq, &all, &[("Range", 1)], 1);
        assert_eq!(left(&facts(seq, &all, p), &found(&all), &range), KEPT_NC);
        // Flipped: four Nexts; four on the company; another company; a Commit() after; a failed test; not the
        // codeunit's first test; OnRun took a Next; a Range without Initialize's Commit(); Next then Range; a major corpus
        // PR 1749 did not run on.
        unmeasured(&facts(seq, &all, p), &found(&all), &nexts(&all, 4));
        unmeasured(&facts(seq, &own, p), &found(&own), &nexts(&own, 4));
        let other = key("d");
        unmeasured(&facts(seq, &other, p), &found(&other), &nexts(&other, 1));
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
        let unmeasured_major = Facts {
            e_cells: false,
            no_commit_cells: false,
            ..facts(seq, &all, p)
        };
        unmeasured(&unmeasured_major, &found(&all), &nexts(&all, 2));
        // On BC 29 (no_commit_cells alone) the cells of corpus PR 1624 are not served: E1.
        let only_1749 = Facts {
            e_cells: false,
            ..facts(seq, &all, p)
        };
        unmeasured(&only_1749, &found(&all), &stretch(seq, &all, &[("Next", 1)], 1));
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
    fn a_kept_or_put_back_key_needs_the_key_at_both_ends() {
        let seq = Kind::Sequence;
        let (all, own) = (key(""), key("c"));
        let found = |k: &Key| stretch(seq, k, &[("Exists", 0)], 0);
        let p = TestEnd::Passed;
        // N1 whose Next overflowed and removed the sequence (a TryFunction caught the error): not N1.
        let next = stretch(seq, &all, &[("Next", 0)], 0);
        unmeasured(&gone(facts(seq, &all, p)), &found(&all), &next);
        // D2 the same, R1 the same, E1 (corpus PR 1624) the same.
        let next_own = stretch(seq, &own, &[("Next", 0)], 0);
        unmeasured(&gone(facts(seq, &own, p)), &found(&own), &next_own);
        unmeasured(
            &gone(facts(seq, &all, p)),
            &found(&all),
            &stretch(seq, &all, &[("Range", 1)], 1),
        );
        unmeasured(
            &gone(facts(seq, &all, p)),
            &found(&all),
            &stretch(seq, &all, &[("Next", 1)], 1),
        );
        // Not there at the checkpoint.
        let absent = Facts {
            then_present: false,
            ..facts(seq, &all, p)
        };
        unmeasured(&absent, &found(&all), &next);
        // K4 and K5 with the key gone after the test.
        let k = ("app1".to_string(), "k".to_string());
        let st = Kind::Storage;
        let kfound = stretch(st, &k, &[("Contains", 0)], 0);
        let set_enc = stretch(st, &k, &[("SetEncrypted", 1)], 1);
        unmeasured(&gone(facts(st, &k, p)), &kfound, &set_enc);
    }

    #[test]
    fn the_chained_cell_and_one_fact_flipped_each() {
        let seq = Kind::Sequence;
        let (all, own) = (key(""), key("c"));
        let found = |k: &Key| stretch(seq, k, &[("Exists", 0)], 0);
        let one = |k: &Key| stretch(seq, k, &[("Current", 0), ("Next", 0)], 0);
        let p = TestEnd::Passed;
        // C1: test a kept the sequence with one Next, no Commit(); test b, the second, takes one more.
        let first_a = one(&all);
        let b = |k, first, kept_before| Facts {
            first_test: false,
            first: Some(first),
            kept_before,
            ..facts(seq, k, p)
        };
        assert_eq!(left(&b(&all, &first_a, true), &found(&all), &one(&all)), KEPT_NC);
        // Flipped: not kept by test a; test a took two Nexts; test b took two; a Commit() in test b; the company; test b
        // failed; a third test (no first-test calls handed over).
        unmeasured(&b(&all, &first_a, false), &found(&all), &one(&all));
        let two = stretch(seq, &all, &[("Next", 0), ("Next", 0)], 0);
        unmeasured(&b(&all, &two, true), &found(&all), &one(&all));
        unmeasured(&b(&all, &first_a, true), &found(&all), &two);
        unmeasured(
            &b(&all, &first_a, true),
            &found(&all),
            &stretch(seq, &all, &[("Next", 0)], 1),
        );
        let first_own = one(&own);
        unmeasured(&b(&own, &first_own, true), &found(&own), &one(&own));
        let failed = Facts {
            end: TestEnd::FailedTrusted,
            ..b(&all, &first_a, true)
        };
        unmeasured(&failed, &found(&all), &one(&all));
        let third = Facts {
            first_test: false,
            kept_before: true,
            ..facts(seq, &all, p)
        };
        unmeasured(&third, &found(&all), &one(&all));
    }

    #[test]
    fn a_stretch_changed_when_any_one_count_of_rows_moved() {
        let none = Rows::default();
        let moved = [
            Rows {
                table_writes: 1,
                ..none
            },
            Rows {
                temporary_record_calls: 1,
                ..none
            },
            Rows { commits: 1, ..none },
            Rows { crm_writes: 1, ..none },
            Rows {
                worlds_entered: 1,
                ..none
            },
            Rows { page_calls: 1, ..none },
        ];
        for rows in moved {
            let mut log = Log::default();
            log.begin_tests(none);
            assert!(log.end_test(rows).changed, "{rows:?}");
        }
        let mut log = Log::default();
        log.begin_tests(none);
        assert!(!log.end_test(none).changed);
    }

    #[test]
    fn only_the_second_test_sees_the_first_tests_calls() {
        let mut log = Log::default();
        log.begin_tests(Rows::default());
        log.call(Kind::Sequence, "Next", key(""));
        assert!(log.first_when_second().is_none());
        let a = log.end_test(Rows::default());
        log.note_ended(Some(a));
        assert!(log.first_when_second().is_some());
        let b = log.end_test(Rows::default());
        log.note_ended(Some(b));
        assert!(log.first_when_second().is_none());
    }

    #[test]
    fn only_the_test_before_any_ended_test_is_the_first() {
        let mut log = Log::default();
        log.begin_tests(Rows::default());
        assert!(log.first_test());
        // A test that only read a sequence ended: the next test is not the first.
        log.call(Kind::Sequence, "Current", key(""));
        let test = log.end_test(Rows::default());
        log.note_ended(Some(test));
        assert!(!log.first_test());
    }
}
