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
//! Corpus PR 1749 (open; assumption `runner-function-no-commit`), the Range and key cells of SqNextNoCommit.al without a
//! Commit() before the change ([`no_commit_cells`]), measured on BC 28.4 and BC 29 ([`Facts::no_commit_cells`]).
//!
//! A test whose only writes on a sequence are draws (Next, Range) keeps them, in any test of the codeunit ([`draws_kept`]).
//! Nexts alone with no AL Commit() before them, assumption `runner-function-next-kept`: corpus PR 1884 SeqCompanyChain.al
//! (chains over four tests), SeqCompanyBoundaryFunction.al and SqCommitKindFunction.al (commit kinds after the Nexts and
//! before the first Next, [`measured_commits`]), and the Next cells of corpus PR 1749 (N1-N3, T1, C1, D1, D2; main's count
//! of Commit() statements, [`main_count`]) and PR 1841 (SqNextThree.al T1, T4-T6). A Range, or a draw after an AL Commit()
//! ([`beside_draws`]), assumption `runner-function-range-commit`: open corpus PRs 2260 (SqRangeCommitFunction.al) and
//! 2242 (SeqRangeCommitFunction.al); its first-test cells R1 and E1 to E3 keep the assumption of corpus PRs 1749 and 1624 ([`cells`]). Entry points: `Log`, `left`, `TestEnd`.

use crate::sessionops::Sequence;
use al_builtins::assumptions::Assumption;
use al_builtins::page_op::{PageMethod, PageOp, PageRecv};
use std::collections::HashMap;

type Key = (String, String);

/// Every assumption a served sequence may carry for the next test only ([`Left::Kept`], [`Left::Restored`]); the marks end with that test
/// (`Session::end_next_test_marks`). A sequence
/// [`Left::KeptOn`] serves keeps its marks until the codeunit ends.
pub(crate) const NEXT_TEST_MARKS: [Assumption; 3] = [
    Assumption::RunnerFunctionStorage,
    Assumption::RunnerFunctionNoCommit,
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

/// What committed, as the log counts it: an AL `Commit()` statement; a guarded `Codeunit.Run` or an isolated event's
/// subscriber; an unguarded `Codeunit.Run` that began a transaction of its own (all three `Session::commit_as`); the end of a
/// transaction world a report run, an XMLport import or a page operation began (`Session::commit_world`).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum Committed {
    Statement,
    Run,
    UnguardedRun,
    World(WorldEnd),
}

/// The operation whose transaction world ended: a TestPage's `OpenView`, `OpenEdit` or `OpenNew`, its `Close`, a run of a
/// report with TransactionType = Update or a guarded XMLport import (`Object`, outside TransactionModel::None), or another.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum WorldEnd {
    PageOpen,
    PageClose,
    Object,
    Other,
}

/// An operation the log counts when it begins, with or without a transaction of its own: a TestPage's `OpenView`,
/// `OpenEdit` or `OpenNew`; a report's `Run` or `RunModal`; a static XMLport `Import` or `Export`; and one no cell of
/// [`draws_kept`] has (a page's `Run` or `RunModal`, another way to run a report or an XMLport).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum Operation {
    TestPage,
    Report,
    XmlImport,
    XmlExport,
    Other,
}

impl Operation {
    /// A report run: `Run` or `RunModal` (`run`), or another way to run it.
    pub(crate) fn of_report(run: bool) -> Operation {
        if run { Operation::Report } else { Operation::Other }
    }

    /// The operation page operation `method` begins, if it is one.
    pub(crate) fn of_page(method: PageOp) -> Option<Operation> {
        match method.method() {
            _ if WorldEnd::of_page(method) == WorldEnd::PageOpen => Some(Operation::TestPage),
            PageMethod::Run | PageMethod::RunModal | PageMethod::RunStatic | PageMethod::RunModalStatic => {
                Some(Operation::Other)
            }
            _ => None,
        }
    }
}

impl WorldEnd {
    /// The end of the transaction world of page operation `method`.
    pub(crate) fn of_page(method: PageOp) -> WorldEnd {
        match (method.recv(), method.method()) {
            (PageRecv::TestPage, PageMethod::OpenView | PageMethod::OpenEdit | PageMethod::OpenNew) => {
                WorldEnd::PageOpen
            }
            (PageRecv::TestPage, PageMethod::Close) => WorldEnd::PageClose,
            _ => WorldEnd::Other,
        }
    }
}

/// One call on a key: the method, and how many AL `Commit()` statements (`commits_before`), commits of any kind
/// (`all_commits_before`) and ends of a transaction world (`world_commits_before`, [`Stretch`]) the same stretch (OnRun,
/// or the test) made before it.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) struct Call {
    pub method: &'static str,
    pub commits_before: u32,
    pub all_commits_before: u32,
    pub world_commits_before: u32,
}

/// The calls of OnRun or of one test, by kind and key (the name without trailing spaces, in lower case), its AL Commit()
/// statements (`commits`, what the cells of corpus PRs 1624 and 1749 and of `hub_rollback.rs` count) and its commits of
/// any kind (`all_commits`): every commit its AL code reached (`Session::commit_as`: an AL Commit(), the end of a guarded
/// or unguarded Codeunit.Run, of an isolated event's subscriber, of a report run, an XMLport import or a TestPage
/// operation that began a transaction world), `world_ends` the last kind in order ([`Committed::World`]),
/// `run_commits` those of a guarded Codeunit.Run or of an isolated event's subscriber ([`Committed::Run`]).
/// `subscriber_commits`: the commits of any kind made while an isolated event's subscriber ran (its own Commit() or a run
/// it made), before the commit of the subscriber's transaction. `unguarded_runs`: every unguarded Codeunit.Run its AL code
/// began, and `operations`: every [`Operation`] in order, also those that began no transaction and so commit nothing.
#[derive(Debug, Default)]
pub(crate) struct Stretch {
    calls: HashMap<(Kind, Key), Vec<Call>>,
    pub(crate) commits: u32,
    pub(crate) all_commits: u32,
    pub(crate) world_ends: Vec<WorldEnd>,
    pub(crate) subscriber_commits: u32,
    pub(crate) run_commits: u32,
    pub(crate) unguarded_runs: u32,
    pub(crate) operations: Vec<Operation>,
}

impl Stretch {
    /// A stretch whose only calls are `calls` on `key`, with `commits` AL Commit() statements in all and no other commit.
    #[cfg(test)]
    pub(crate) fn of(kind: Kind, key: Key, calls: Vec<Call>, commits: u32) -> Stretch {
        Stretch {
            calls: HashMap::from([((kind, key), calls)]),
            commits,
            all_commits: commits,
            ..Stretch::default()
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
    /// The calls of the codeunit's first test, once it ended ([`Log::first_when_second`]).
    first: Option<Stretch>,
    /// The sequences an earlier test kept, by exact key: their state as kept and at the checkpoint.
    kept_values: HashMap<Key, (Sequence, Sequence)>,
    /// The isolated event subscribers that run now, one inside the other ([`Log::isolated_subscriber`]).
    isolated_subscribers: u32,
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
        let call = Call {
            method,
            commits_before: stretch.commits,
            all_commits_before: stretch.all_commits,
            world_commits_before: stretch.world_ends.len() as u32,
        };
        stretch.calls.entry((kind, key)).or_default().push(call);
    }

    /// A commit of any kind.
    pub(crate) fn commit(&mut self, committed: Committed) {
        let in_subscriber = self.isolated_subscribers > 0;
        let stretch = self.running();
        stretch.commits += u32::from(committed == Committed::Statement);
        stretch.run_commits += u32::from(committed == Committed::Run);
        if let Committed::World(end) = committed {
            stretch.world_ends.push(end);
        }
        stretch.all_commits += 1;
        stretch.subscriber_commits += u32::from(in_subscriber);
    }

    /// An unguarded Codeunit.Run begins.
    pub(crate) fn unguarded_run(&mut self) {
        self.running().unguarded_runs += 1;
    }

    /// An operation begins.
    pub(crate) fn operation(&mut self, operation: Operation) {
        self.running().operations.push(operation);
    }

    /// An isolated event's subscriber begins (`begins`) or ends.
    pub(crate) fn isolated_subscriber(&mut self, begins: bool) {
        match begins {
            true => self.isolated_subscribers += 1,
            false => self.isolated_subscribers = self.isolated_subscribers.saturating_sub(1),
        }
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

    /// A test of the codeunit ended, with its calls `test`: the tests after it are not the codeunit's first.
    pub(crate) fn note_ended(&mut self, test: Option<Stretch>) {
        if self.tests_ended == 0 {
            self.first = test;
        }
        self.tests_ended += 1;
    }

    /// The calls of the codeunit's first test, when the test that ends now is its second.
    pub(crate) fn first_when_second(&self) -> Option<&Stretch> {
        self.first.as_ref().filter(|_| self.tests_ended == 1)
    }

    /// An earlier test of the codeunit kept sequence `key` (its exact key, as [`Log::keep`] holds it).
    pub(crate) fn kept(&self, key: &Key) -> bool {
        self.kept_values.contains_key(key)
    }

    /// The position of the test that ends now in the codeunit (the first is 1): the tests that ended before it, and it.
    pub(crate) fn position(&self) -> u32 {
        self.tests_ended + 1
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
    /// As the test left it, read in the next test only ([`NEXT_TEST_MARKS`]).
    Kept(Assumption),
    /// As the test left it, read in every later test of the codeunit.
    KeptOn(Assumption),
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
    /// The test that ended is the codeunit's first ([`Log::first_test`]), as test a of every cell of corpus PRs 1624 and
    /// 1749.
    pub first_test: bool,
    /// The calls of the codeunit's first test, when the test that ended is its second ([`Log::first_when_second`]); and
    /// whether an earlier test kept this sequence ([`Log::kept`]). Read by [`main_count`] only.
    pub first: Option<&'a Stretch>,
    pub kept_before: bool,
    pub end: TestEnd,
    /// The target has an answer of corpus PR 1624 (run on BC 28.4, al-version `runner_function_storage_measured`), one
    /// of corpus PR 1749 (run on BC 28.4 and BC 29, `runner_function_no_commit_measured`), and one of corpus PR 1884 (run
    /// on BC 27.5, 28.5 and 29.0, `runner_function_next_kept_measured`); another major inherits them.
    pub e_cells: bool,
    pub no_commit_cells: bool,
    pub next_kept_cells: bool,
    /// The target has an answer of corpus PR 2260 (run on BC 27.5, 28.5 and 29.0, `runner_function_range_commit_measured`);
    /// for a test that opens a TestPage, of corpus PR 2242's TestPage cells (BC 28.5 and 29.0, which BC 27 inherits,
    /// `runner_function_range_page_measured`).
    pub range_commit_cells: bool,
    /// The key is there after the test, and was there at the checkpoint (with the sequences earlier tests kept).
    pub now_present: bool,
    pub then_present: bool,
}

/// What the rollback leaves of a key: by the draws of a test ([`draws_kept`], first), else by the cells of corpus PR 1749
/// ([`no_commit_cells`]), else by those of corpus PR 1624 (module header). `on_run` and `test`: the calls of the codeunit's OnRun and of the test that ended. In every
/// cell the key was there at the checkpoint, and after the test it is there, but after a Delete (E5, K2): a key a test
/// removed otherwise (a Next past the BigInteger range removes the sequence, and a TryFunction can catch its error, so the
/// test passes) is no cell's shape.
pub(crate) fn left(f: &Facts, on_run: &Stretch, test: &Stretch) -> Left {
    let deleted = test.writes(f.kind, f.key).last().map(|c| c.method) == Some("Delete");
    match cells(f, on_run, test) {
        served @ (Left::Kept(_) | Left::KeptOn(_) | Left::Restored(_))
            if f.then_present && f.now_present == !deleted =>
        {
            served
        }
        _ => Left::Unmeasured,
    }
}

/// [`left`] before the presence check: the one place that picks the assumption.
fn cells(f: &Facts, on_run: &Stretch, test: &Stretch) -> Left {
    let on_run_writes: Vec<&str> = on_run.writes(f.kind, f.key).iter().map(|c| c.method).collect();
    let first_test = no_commit_cells(f, &on_run_writes, on_run, test)
        .unwrap_or_else(|| first_write_cells(f, &on_run_writes, on_run, test));
    match (draws_kept(f, &on_run_writes, on_run, test), first_test) {
        // A shape both read: the first-test cell owns it, and the draws' answer makes it last.
        (Some(_), Left::Kept(a)) => Left::KeptOn(a),
        (Some(draws), _) => draws,
        (None, first_test) => first_test,
    }
}

/// The cells of corpus PR 1624 (module header): the one write of the codeunit's first test.
fn first_write_cells(f: &Facts, on_run_writes: &[&str], on_run: &Stretch, test: &Stretch) -> Left {
    let test_writes = test.writes(f.kind, f.key);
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

/// A test that passed and whose only writes on a sequence are draws, NumberSequence.Next and Range, keeps them: the
/// sequence was there before the codeunit began, its OnRun did not write it and ran no AL Commit() ('found'), and the
/// sequence is of every company (CompanySpecific false) or of the session's company. Any test of the codeunit, any number
/// of draws. The commits of the test and the draws decide the assumption. `None`: not this shape; [`left`] reads the other
/// cells.
///
/// Nexts alone, with the commits [`measured_commits`] or else [`main_count`] reads: assumption `runner-function-next-kept`.
/// A commit of another kind inside OnRun keeps main's count of Commit() statements: a guarded run there is measured (Q15 of
/// corpus PRs 2260 and 2242), the other kinds are not (docs/probes-needed.md row "Commit kinds inside OnRun before the first Next").
/// Chains: corpus PR 1884 SeqCompanyChain.al, measured on BC 27.5, 28.5 and 29.0: tests a to d each take one Next (directly
/// or through a TryFunction, with or without a row insert beside it), seed 0 or 100, increment 1 or 10, company-specific
/// (D cells) and CompanySpecific false (F cells), and each later test reads Current = the last number taken (D0i1N
/// :250-330); readers RCUR, REX and RNX read Current, Exists and Next after two tests' Nexts (:1910-2094). One to three
/// Nexts in one test: corpus PR 1749 SqNextNoCommit.al N1b :137, N2b :211, N3b :286, T1b :446, D1b :732, D2b :839 and C1c
/// :371 (a second test's Next); corpus PR 1841 SqNextThree.al T1 :97, T4 :250, T5 :301, T6 :352.
///
/// A test with a Range, or with a Next after a Commit(): assumption `runner-function-range-commit`, when the test has what a
/// cell has beside its draws ([`beside_draws`]).
fn draws_kept(f: &Facts, on_run_writes: &[&str], on_run: &Stretch, test: &Stretch) -> Option<Left> {
    let writes = test.writes(f.kind, f.key);
    let only = |methods: &[&str]| !writes.is_empty() && writes.iter().all(|c| methods.contains(&c.method));
    let found = on_run_writes.is_empty() && on_run.commits == 0;
    let of_measured_company = f.key.0.is_empty() || f.key.0 == f.company;
    if (f.kind, found, f.end, of_measured_company) != (Kind::Sequence, true, TestEnd::Passed, true) {
        return None;
    }
    if f.next_kept_cells && only(&["Next"]) && (measured_commits(f, &writes, test) || main_count(f, &writes, test)) {
        return Some(Left::KeptOn(Assumption::RunnerFunctionNextKept));
    }
    (f.range_commit_cells && only(&["Next", "Range"]) && beside_draws(f, &writes, on_run, test))
        .then_some(Left::KeptOn(Assumption::RunnerFunctionRangeCommit))
}

/// What a test that draws has beside its draws, as the cells of two open corpus PRs have it: PR 2260 (head ce5d595c,
/// SqRangeCommitFunction.al, codeunits "LT SQRC <cell> <C|F>"), under runner codeunit 61300 (TestIsolation = Function) on
/// BC 27.5, 28.5 and 29.0, and PR 2242 (head 2b5e52ba, SeqRangeCommitFunction.al, "SQRC <cell> <C|F>"), under the
/// TestRunnerHub with RequiredTestIsolation = Function on 28.5 and 29.0; the TestPage cells in 2242 alone. C: a sequence of
/// the company, F: CompanySpecific false. Test A draws, and the tests after it read Current = the last number taken and
/// continue from it, with the rows of the test before rolled back. OnRun commits, runs and opens nothing, and no commit is
/// made inside an isolated event's subscriber. The test has AL Commit() statements alone ([`statements_around`]), or one of:
/// the commit of one guarded Codeunit.Run or isolated event ([`run_beside_range`]), one unguarded Codeunit.Run
/// ([`unguarded_beside_range`]), one [`Operation`] ([`operation_beside_range`]).
///
/// The log does not see a guarded run that fails and commits nothing (V2, V3, V6 in the first test), nor which code made a
/// draw.
fn beside_draws(f: &Facts, writes: &[Call], on_run: &Stretch, test: &Stretch) -> bool {
    let nothing_in_on_run = (on_run.all_commits, on_run.unguarded_runs, on_run.operations.len()) == (0, 0, 0)
        && test.subscriber_commits == 0;
    let other = (test.run_commits, test.unguarded_runs, test.operations.as_slice());
    nothing_in_on_run
        && match other {
            (0, 0, []) => statements_around(f, writes, test),
            (1, 0, []) => run_beside_range(f, writes, test),
            (0, 1, []) => unguarded_beside_range(f, writes, test),
            (0, 0, [operation]) => operation_beside_range(f, *operation, writes, test),
            _ => false,
        }
}

/// The test's only commits are AL Commit() statements, or it made none.
/// - Ranges: alone in the first, second and third test (R1, R5, R6; R4; Q5), with a Commit() after (R2, R12, Q7), before (R3,
///   R11) and on both sides (Q2), two of them (R7) with one between (Q1), six before (Q3). Through a TryFunction: T1 to T7.
/// - Nexts with a Commit() before the last of them: K3, P1 to P4 in the first test, P5 to P7 in the second, Q6 in the third,
///   six before (Q4).
/// - A Range and a Next: R8, R9, in the first test, C, no Commit().
/// - After a test that drew: one Range, no Commit() (R10).
///
/// More Commit() statements, more draws and later tests than the cells have are served too
/// (assumption `runner-function-range-commit`).
fn statements_around(f: &Facts, writes: &[Call], test: &Stretch) -> bool {
    let ranges = writes.iter().filter(|c| c.method == "Range").count();
    let mixed = ranges > 0 && ranges < writes.len();
    test.all_commits == test.commits
        && if f.kept_before {
            (ranges, writes.len(), test.commits) == (1, 1, 0)
        } else {
            !mixed || (f.first_test && !f.key.0.is_empty() && test.commits == 0)
        }
}

/// One commit of a guarded Codeunit.Run or of an isolated event's subscriber. After the Range: in the first test (U2, U5, U6,
/// U9) with Commit() statements after it too (V4, Q22), and in the second test without (U4, Q8), both after a test that drew
/// nothing. Before it: in the first test, C, no Commit() (U3, U7). Between two Ranges: in the first test, no Commit() (Q21).
fn run_beside_range(f: &Facts, writes: &[Call], test: &Stretch) -> bool {
    let ranges_only = writes.iter().all(|c| c.method == "Range");
    let (second_test, company) = (f.first.is_some() && !f.kept_before, !f.key.0.is_empty());
    let before: Vec<u32> = writes.iter().map(|c| c.all_commits_before).collect();
    ranges_only
        && test.all_commits == test.commits + 1
        && match (before.as_slice(), test.commits) {
            ([0], 0) => f.first_test || second_test,
            ([0], _) => f.first_test,
            ([1], 0) => f.first_test && company,
            ([0, 1], 0) => f.first_test,
            _ => false,
        }
}

/// One unguarded Codeunit.Run without a transaction of its own, after the one Range (U1) or before it (U8): in the first test,
/// C, no commit.
fn unguarded_beside_range(f: &Facts, writes: &[Call], test: &Stretch) -> bool {
    let one_range = matches!(writes, [c] if c.method == "Range");
    f.first_test && !f.key.0.is_empty() && one_range && test.all_commits == 0
}

/// One operation beside the one Range of the first test, and no commit but its own. Without a transaction of its own, after
/// the Range or before it: a report run (X1, X2), a static XMLport import (X4, X5) or export (X7, X8), a TestPage's open and
/// close (X9, X10). With one, after the Range: a run of a report with TransactionType = Update (X3), a guarded import (X6),
/// and the open and then the close of a TestPage under TransactionModel::None (X11).
fn operation_beside_range(f: &Facts, operation: Operation, writes: &[Call], test: &Stretch) -> bool {
    use Operation::{Report, TestPage, XmlExport, XmlImport};
    let one_range = matches!(writes, [c] if c.method == "Range" && c.all_commits_before == 0);
    let measured = matches!(
        (operation, test.world_ends.as_slice()),
        (Report | XmlImport | XmlExport | TestPage, [])
            | (Report | XmlImport, [WorldEnd::Object])
            | (TestPage, [WorldEnd::PageOpen, WorldEnd::PageClose])
    );
    f.first_test && one_range && measured && test.all_commits as usize == test.world_ends.len()
}

/// The commits of a test of Nexts that corpus PR 1884 measured; no commit changes a Next. No AL Commit() before a Next
/// (one Commit() before the Next of the codeunit's first test is the E cells', module header), none made while an isolated
/// event's subscriber ran, and:
/// - Any commits after the test's last Next: SeqCompanyBoundaryFunction.al, seven kinds after the Next of test a
///   (position A) or of test b (position B), company-specific (C) and CompanySpecific false (F): a row insert and Commit()
///   (CM C A :1969, C B :2031, F A :2093, F B :2155), a guarded Codeunit.Run of a codeunit that writes nothing (GE :2217,
///   :2275, :2333, :2391) or inserts a row (GW :2449, :2511, :2573, :2635), an Isolated = true event whose subscriber
///   writes nothing (IE :2697, :2755, :2813, :2871) or inserts a row (IW :2929, :2991, :3053, :3115), an unguarded
///   Codeunit.Run writing nothing (UE :3177, :3235, :3293, :3351) or a row (UW :3409, :3471, :3533, :3595), each later
///   test reads Current = the last Next and Next continues (Function isolation on BC 28.5 and 29.0, route F); the same
///   kinds and positions under a copy of runner 61300 (TestIsolation = Function) on BC 27.5, 28.5 and 29.0,
///   tests/al-language-isolation-probe/src/SqCommitKindFunction.al (A and B cells :202-2069, "LT SQK <kind> <C|F> <A|B>").
///   A report run, an XMLport import or a TestPage operation that began a transaction world ends the run's own transaction
///   as an unguarded Codeunit.Run does: served after the last Next too (corpus PRs 2260 and 2242 Y3, Y6; 2242 alone Y11).
/// - In the codeunit's first test, commits before its Nexts that are a guarded or unguarded Codeunit.Run or an isolated
///   event (not a transaction world's end, [`Committed::World`]): position P, the kind then the first Next, of
///   SeqCompanyBoundaryFunction.al (route F, Function isolation on 28.5 and 29.0: GE C P :4710 to UW F P :5390; route W
///   under runner 130450: :3782-4420) and of SqCommitKindFunction.al under the copy of runner 61300 on 27.5, 28.5 and 29.0
///   (GE C P :576 to UW F P :2116): A's Next returns the seed, B reads Current = it and Next continues.
fn measured_commits(f: &Facts, writes: &[Call], test: &Stretch) -> bool {
    let before_measured = |c: &Call| c.all_commits_before == 0 || (f.first_test && c.world_commits_before == 0);
    test.subscriber_commits == 0 && writes.iter().all(|c| c.commits_before == 0 && before_measured(c))
}

/// Main's count of the commits of a test of Nexts: AL Commit() statements only, for the shapes [`measured_commits`] does
/// not read (a transaction world's end before a Next of the first test, a commit made inside an isolated subscriber, a
/// commit of another kind before the Next of the second test); docs/probes-needed.md row "Commit kinds before a Next that no
/// cell measures" has the ones still open. Open corpus PRs 2260 (BC 27.5, 28.5 and 29.0) and 2242 (28.5 and 29.0) read a
/// report run (Q10), an XMLport import (Q11) and a subscriber's Commit() (Q12) before the Next of the first test, and a
/// guarded run before the Next of the second (Q13, Q14): no Next undone. Q13 C and Q14 are outside this count. The cells of corpus PR 1749 without a Commit() in the test: in the codeunit's first
/// test one to three Nexts on a sequence of every company (N1b :137, N2b :211, N3b :286, T1b :446) or one or two on the
/// session's company (D1b :732, D2b :839); in its second test one Next on a sequence of every company that the first test
/// kept with one Next and no Commit() (C1c :371).
fn main_count(f: &Facts, writes: &[Call], test: &Stretch) -> bool {
    let (every, company, n) = (f.key.0.is_empty(), f.key.0 == f.company, writes.len());
    let first_one_next =
        |first: &Stretch| first.writes(f.kind, f.key).iter().map(|c| c.method).eq(["Next"]) && first.commits == 0;
    let first_test_cells = f.first_test && ((every && n <= 3) || (company && n <= 2));
    let second_test_cell = every && n == 1 && f.kept_before && f.first.is_some_and(first_one_next);
    test.commits == 0 && (first_test_cells || second_test_cell)
}

/// The Range and key cells of corpus PR 1749 (open; assumption `runner-function-no-commit`), SqNextNoCommit.al, measured
/// under runner 61300 (TestIsolation = Function) on BC 28.4 and BC 29, the same on both; each reading test asserts its
/// runner's reading. In each cell the sequence or key was there before the run of the codeunit (made outside any test
/// isolation) and its OnRun only read it ('found') and made no Commit(), and test a is the codeunit's first test and passed.
/// Kept, the next test reads `b_start = a_changed`: a Range after the one Commit() of Initialize (R1b :519). Put back, test b
/// reads `v0`: an IsolatedStorage.SetEncrypted of a Module key (K4b :592) or a Set of a Text of a Company key (K5b :657),
/// each set with a plain Set at the checkpoint, after the one Commit() of Initialize. `None`: no cell of the PR; [`left`]
/// reads the cells of corpus PR 1624. Its Next cells are [`draws_kept`]'s.
fn no_commit_cells(f: &Facts, on_run_writes: &[&str], on_run: &Stretch, test: &Stretch) -> Option<Left> {
    let (kept, restored) = (
        Some(Left::Kept(Assumption::RunnerFunctionNoCommit)),
        Some(Left::Restored(Assumption::RunnerFunctionNoCommit)),
    );
    let found = on_run_writes.is_empty() && on_run.commits == 0;
    let (true, true, TestEnd::Passed, true) = (f.no_commit_cells, found, f.end, f.first_test) else {
        return None;
    };
    let writes = test.writes(f.kind, f.key);
    let methods: Vec<&str> = writes.iter().map(|c| c.method).collect();
    // The one Commit() of Initialize, before the write, and none after it.
    let after_initialize = test.commits == 1 && writes.first().map(|c| c.commits_before) == Some(1);
    match (f.kind, methods.as_slice()) {
        // R1.
        (Kind::Sequence, ["Range"]) if f.key.0.is_empty() && after_initialize => kept,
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
    const KEPT_NK: Left = Left::KeptOn(Assumption::RunnerFunctionNextKept);
    const KEPT_RC: Left = Left::KeptOn(Assumption::RunnerFunctionRangeCommit);

    fn key(company: &str) -> Key {
        (company.into(), "s".into())
    }

    /// A stretch whose calls on `key` are `calls` (method, AL Commit() statements before it), with `commits` in all.
    fn stretch(kind: Kind, k: &Key, calls: &[(&'static str, u32)], commits: u32) -> Stretch {
        let mut s = Stretch::default();
        let list = calls
            .iter()
            .map(|&(method, commits_before)| Call {
                method,
                commits_before,
                all_commits_before: commits_before,
                world_commits_before: 0,
            })
            .collect();
        s.calls.insert((kind, k.clone()), list);
        s.commits = commits;
        s.all_commits = commits;
        s
    }

    /// The facts of a cell on a target with no answer of corpus PR 2260 ([`Facts::range_commit_cells`]): [`newer_facts`] has them.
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
            next_kept_cells: true,
            range_commit_cells: false,
            now_present: true,
            then_present: true,
        }
    }

    /// [`facts`] on a target where the cells of corpus PR 2260 are served.
    fn newer_facts<'a>(k: &'a Key, first_test: bool) -> Facts<'a> {
        Facts {
            first_test,
            range_commit_cells: true,
            ..facts(Kind::Sequence, k, TestEnd::Passed)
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
        // No Commit() at all: N1 of corpus PR 1749 (draws_kept).
        assert_eq!(
            left(
                &facts(seq, &all, p),
                &found(&all),
                &stretch(seq, &all, &[("Next", 0)], 0)
            ),
            KEPT_NK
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
    fn the_no_commit_cells_and_one_fact_flipped_each() {
        let seq = Kind::Sequence;
        let all = key("");
        let found = |k: &Key| stretch(seq, k, &[("Exists", 0)], 0);
        let p = TestEnd::Passed;
        // R1: Range after Initialize's Commit().
        let range = stretch(seq, &all, &[("Range", 1)], 1);
        assert_eq!(left(&facts(seq, &all, p), &found(&all), &range), KEPT_NC);
        // Flipped: the company; not the codeunit's first test; a failed test; a Range without Initialize's Commit(); Next
        // then Range; a major corpus PR 1749 did not run on.
        let own = key("c");
        unmeasured(
            &facts(seq, &own, p),
            &found(&own),
            &stretch(seq, &own, &[("Range", 1)], 1),
        );
        let later = Facts {
            first_test: false,
            ..facts(seq, &all, p)
        };
        unmeasured(&later, &found(&all), &range);
        unmeasured(&facts(seq, &all, TestEnd::FailedTrusted), &found(&all), &range);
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
        unmeasured(&unmeasured_major, &found(&all), &range);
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
    fn a_test_of_nexts_only_keeps_them_and_one_fact_flipped_each() {
        // Corpus PR 1884 (chains over tests a to d, one Next each), PR 1749 (N1-N3, T1, D1, D2, C1) and PR 1841 (three on
        // the company): any test of the codeunit, any number of Nexts, every company or the session's company.
        let seq = Kind::Sequence;
        let (all, own) = (key(""), key("c"));
        let found = |k: &Key| stretch(seq, k, &[("Exists", 0)], 0);
        let nexts = |k: &Key, n: usize| {
            let mut calls: Vec<(&'static str, u32)> = vec![("Exists", 0), ("Current", 0)];
            calls.extend(std::iter::repeat_n(("Next", 0), n));
            stretch(seq, k, &calls, 0)
        };
        let p = TestEnd::Passed;
        let at = |k, first_test| Facts {
            first_test,
            ..facts(seq, k, p)
        };
        for k in [&all, &own] {
            for first_test in [true, false] {
                for n in [1, 2, 3, 4] {
                    assert_eq!(
                        left(&at(k, first_test), &found(k), &nexts(k, n)),
                        KEPT_NK,
                        "{k:?} {first_test} {n}"
                    );
                }
            }
        }
        // Commits of any kind after the Nexts (corpus PR 1884 SeqCompanyBoundaryFunction.al: a Commit(), a guarded or
        // unguarded run, an isolated event): kept, in any test.
        let commits_after = |k: &Key, statements: u32, others: u32| {
            let mut s = nexts(k, 2);
            (s.commits, s.all_commits) = (statements, statements + others);
            s
        };
        for (statements, others) in [(1, 0), (0, 1), (1, 1), (0, 2)] {
            for first_test in [true, false] {
                let test = commits_after(&own, statements, others);
                assert_eq!(
                    left(&at(&own, first_test), &found(&own), &test),
                    KEPT_NK,
                    "{statements} {others}"
                );
            }
        }
        // Flipped, one fact each: another company; a commit of any kind before a Next; a commit inside an isolated event's
        // subscriber; a Range, Restart, Delete or Insert beside them; no write; a failed test; a test refused; OnRun took a
        // Next; OnRun ran a Commit(); a major no probe ran on; the sequence gone after the test; not
        // there at the checkpoint.
        let other = key("d");
        unmeasured(&at(&other, false), &found(&other), &nexts(&other, 1));
        unmeasured(&at(&own, false), &found(&own), &stretch(seq, &own, &[("Next", 1)], 1));
        let mut after_other_commit = stretch(seq, &own, &[("Next", 0)], 0);
        after_other_commit.calls.get_mut(&(seq, own.clone())).unwrap()[0].all_commits_before = 1;
        after_other_commit.all_commits = 1;
        unmeasured(&at(&own, false), &found(&own), &after_other_commit);
        let mut in_subscriber = commits_after(&own, 1, 1);
        in_subscriber.subscriber_commits = 1;
        unmeasured(&at(&own, false), &found(&own), &in_subscriber);
        for other_write in ["Range", "Restart", "Delete", "Insert"] {
            let calls = stretch(seq, &own, &[("Next", 0), (other_write, 0)], 0);
            unmeasured(&at(&own, false), &found(&own), &calls);
        }
        unmeasured(
            &at(&own, false),
            &found(&own),
            &stretch(seq, &own, &[("Current", 0)], 0),
        );
        for end in [TestEnd::FailedTrusted, TestEnd::Other] {
            unmeasured(&facts(seq, &own, end), &found(&own), &nexts(&own, 1));
        }
        unmeasured(
            &at(&own, false),
            &stretch(seq, &own, &[("Next", 0)], 0),
            &nexts(&own, 1),
        );
        unmeasured(
            &at(&own, false),
            &stretch(seq, &own, &[("Exists", 0)], 1),
            &nexts(&own, 1),
        );
        // OnRun made a commit of another kind (a guarded or unguarded run, an isolated event): unmeasured, main's count of
        // AL Commit() statements only is kept (docs/probes-needed.md row), so the Nexts stay kept.
        let mut on_run_other_commit = found(&own);
        on_run_other_commit.all_commits = 1;
        assert_eq!(left(&at(&own, false), &on_run_other_commit, &nexts(&own, 1)), KEPT_NK);
        let unmeasured_major = Facts {
            e_cells: false,
            no_commit_cells: false,
            next_kept_cells: false,
            ..facts(seq, &own, p)
        };
        unmeasured(&unmeasured_major, &found(&own), &nexts(&own, 1));
        unmeasured(&gone(at(&own, false)), &found(&own), &nexts(&own, 1));
        let absent = Facts {
            then_present: false,
            ..at(&own, false)
        };
        unmeasured(&absent, &found(&own), &nexts(&own, 1));
    }

    #[test]
    fn the_log_counts_every_commit_kind_and_those_inside_an_isolated_subscriber() {
        let mut log = Log::default();
        log.begin_tests();
        log.call(Kind::Sequence, "Next", key("c"));
        // An AL Commit(), then a commit of another kind (a guarded run), then a Commit() inside an isolated subscriber and
        // the commit of the subscriber's transaction after it.
        log.commit(Committed::Statement);
        log.commit(Committed::Run);
        log.isolated_subscriber(true);
        log.commit(Committed::Statement);
        log.isolated_subscriber(false);
        log.commit(Committed::Run);
        // The end of a report run's transaction world.
        log.commit(Committed::World(WorldEnd::Object));
        // An unguarded run with a transaction of its own, one without, and the open of a TestPage that begins none.
        log.unguarded_run();
        log.commit(Committed::UnguardedRun);
        log.unguarded_run();
        log.operation(Operation::TestPage);
        log.call(Kind::Sequence, "Next", key("c"));
        let test = log.end_test();
        assert_eq!(
            (
                test.commits,
                test.all_commits,
                test.world_ends.as_slice(),
                test.subscriber_commits
            ),
            (2, 6, [WorldEnd::Object].as_slice(), 1)
        );
        assert_eq!(
            (test.run_commits, test.unguarded_runs, test.operations.as_slice()),
            (2, 2, [Operation::TestPage].as_slice())
        );
        let befores: Vec<(u32, u32, u32)> = test
            .writes(Kind::Sequence, &key("c"))
            .iter()
            .map(|c| (c.commits_before, c.all_commits_before, c.world_commits_before))
            .collect();
        assert_eq!(befores, [(0, 0, 0), (2, 6, 1)]);
    }

    #[test]
    fn only_the_test_before_any_ended_test_is_the_first() {
        let mut log = Log::default();
        log.begin_tests();
        assert!(log.first_test());
        // A test that only read a sequence ended: the next test is not the first.
        log.call(Kind::Sequence, "Current", key(""));
        let a = log.end_test();
        log.note_ended(Some(a));
        assert!(!log.first_test());
        assert!(log.first_when_second().is_some());
        let b = log.end_test();
        log.note_ended(Some(b));
        assert!(log.first_when_second().is_none());
    }

    #[test]
    fn commits_before_the_nexts_and_one_fact_flipped_each() {
        let seq = Kind::Sequence;
        let (all, own) = (key(""), key("c"));
        let found = |k: &Key| stretch(seq, k, &[("Exists", 0)], 0);
        let p = TestEnd::Passed;
        let at = |k, first_test| Facts {
            first_test,
            ..facts(seq, k, p)
        };
        // `n` Nexts after `runs` commits of a run or an isolated event, `worlds` ends of a transaction world and
        // `statements` AL Commit() statements; `after`: AL Commit() statements after the Nexts.
        let test = |k: &Key, n: usize, (runs, worlds, statements): (u32, u32, u32), after: u32| {
            let mut s = Stretch::default();
            let before = runs + worlds + statements;
            let call = Call {
                method: "Next",
                commits_before: statements,
                all_commits_before: before,
                world_commits_before: worlds,
            };
            s.calls.insert((seq, k.clone()), vec![call; n]);
            (s.commits, s.all_commits) = (statements + after, before + after);
            s.world_ends = vec![WorldEnd::Object; worlds as usize];
            s
        };
        // Position P of corpus PR 1884 (a guarded or unguarded run, an isolated event, then the first Next of the first
        // test): kept, with any number of Nexts and commits after them.
        for k in [&all, &own] {
            for (n, runs, after) in [(1, 1, 0), (4, 2, 1)] {
                assert_eq!(left(&at(k, true), &found(k), &test(k, n, (runs, 0, 0), after)), KEPT_NK);
            }
        }
        // A transaction world's end before them: main's count (corpus PR 1749 N1-N3, D1, D2), kept with no Commit() in
        // the test and one to three Nexts (every company) or one or two (the company); else unmeasured.
        assert_eq!(
            left(&at(&all, true), &found(&all), &test(&all, 3, (0, 1, 0), 0)),
            KEPT_NK
        );
        assert_eq!(
            left(&at(&own, true), &found(&own), &test(&own, 2, (0, 1, 0), 0)),
            KEPT_NK
        );
        unmeasured(&at(&own, true), &found(&own), &test(&own, 3, (0, 1, 0), 0));
        unmeasured(&at(&all, true), &found(&all), &test(&all, 1, (0, 1, 0), 1));
        // A commit inside an isolated subscriber: main's count too.
        let mut in_subscriber = test(&all, 1, (1, 0, 0), 0);
        in_subscriber.subscriber_commits = 1;
        assert_eq!(left(&at(&all, true), &found(&all), &in_subscriber), KEPT_NK);
        in_subscriber.commits = 1;
        unmeasured(&at(&all, true), &found(&all), &in_subscriber);
        // A run before the Next of a later test: unmeasured, but main's C1c (second test, every company, kept by a first
        // test of one Next without a Commit()).
        unmeasured(&at(&all, false), &found(&all), &test(&all, 1, (1, 0, 0), 0));
        let first = stretch(seq, &all, &[("Next", 0)], 0);
        let second = Facts {
            first: Some(&first),
            kept_before: true,
            ..at(&all, false)
        };
        assert_eq!(left(&second, &found(&all), &test(&all, 1, (1, 0, 0), 0)), KEPT_NK);
        unmeasured(&second, &found(&all), &test(&all, 2, (1, 0, 0), 0));
        unmeasured(
            &Facts {
                kept_before: false,
                ..second
            },
            &found(&all),
            &test(&all, 1, (1, 0, 0), 0),
        );
        let first_two = stretch(seq, &all, &[("Next", 0), ("Next", 0)], 0);
        let after_two = Facts {
            first: Some(&first_two),
            ..second
        };
        unmeasured(&after_two, &found(&all), &test(&all, 1, (1, 0, 0), 0));
        let second_own = Facts {
            first: Some(&first),
            kept_before: true,
            ..at(&own, false)
        };
        unmeasured(&second_own, &found(&own), &test(&own, 1, (1, 0, 0), 0));
        // An AL Commit() before the Next: not this entry's (the E cells take one before the first test's Next).
        assert_eq!(left(&at(&own, true), &found(&own), &test(&own, 1, (0, 0, 1), 0)), KEPT);
        unmeasured(&at(&own, true), &found(&own), &test(&own, 1, (1, 0, 2), 0));
    }

    /// The draws of the cells of corpus PRs 2260 and 2242: (method, Commit() statements before it), and the Commit() statements
    /// of the test.
    type Draws = (&'static [(&'static str, u32)], u32);
    const RANGE_COMMIT_CELLS: [(&str, Draws); 11] = [
        ("R1, R4, R5, R6, T1, T2, Q5", (&[("Range", 0)], 0)),
        ("R2, R12, Q7", (&[("Range", 0)], 1)),
        ("R3, R11", (&[("Range", 1)], 1)),
        ("Q2, T7", (&[("Range", 1)], 2)),
        ("R7", (&[("Range", 0), ("Range", 0)], 0)),
        ("P1", (&[("Next", 2)], 2)),
        ("P2", (&[("Next", 1)], 2)),
        ("P3", (&[("Next", 0), ("Next", 1)], 1)),
        ("P4, P6", (&[("Next", 1), ("Next", 2)], 3)),
        ("P7", (&[("Next", 5), ("Next", 5)], 5)),
        ("K3, P5, Q6", (&[("Next", 1)], 1)),
    ];

    /// A test after one that drew from the sequence.
    fn in_a_chain<'a>(k: &'a Key) -> Facts<'a> {
        Facts {
            kept_before: true,
            ..newer_facts(k, false)
        }
    }

    #[test]
    fn a_range_and_commit_statements_around_the_draws_are_kept_in_any_test() {
        let seq = Kind::Sequence;
        for k in [&key(""), &key("c")] {
            let found = stretch(seq, k, &[("Exists", 0)], 0);
            for (cell, (draws, commits)) in RANGE_COMMIT_CELLS {
                let test = || stretch(seq, k, draws, commits);
                for first_test in [true, false] {
                    let f = newer_facts(k, first_test);
                    let every = k.0.is_empty();
                    let expected = match draws {
                        // The first-test cells of corpus PRs 1749 (R1) and 1624 (E1, E2, E3) keep their own assumption.
                        [("Range", 1)] if first_test && every && commits == 1 => {
                            Left::KeptOn(Assumption::RunnerFunctionNoCommit)
                        }
                        [("Next", 1)] if first_test && (every || commits == 1) => {
                            Left::KeptOn(Assumption::RunnerFunctionStorage)
                        }
                        _ => KEPT_RC,
                    };
                    assert_eq!(left(&f, &found, &test()), expected, "{cell} {k:?} {first_test}");
                }
                // After a test that drew: a Range with no Commit() alone (R10).
                let in_chain = if commits == 0 && draws.len() == 1 {
                    KEPT_RC
                } else {
                    Left::Unmeasured
                };
                assert_eq!(left(&in_a_chain(k), &found, &test()), in_chain, "{cell} {k:?}");
            }
            // Nexts with no Commit() before them, and one after them (K1, K2), stay runner-function-next-kept's.
            for commits in [0, 1] {
                let test = stretch(seq, k, &[("Next", 0)], commits);
                assert_eq!(left(&newer_facts(k, false), &found, &test), KEPT_NK);
            }
        }
    }

    /// A Range and a Next in one test (R8, R9): the first test, a sequence of the company, no Commit().
    #[test]
    fn a_next_beside_a_range_is_kept_as_the_cells_have_it() {
        let seq = Kind::Sequence;
        let (every, own) = (key(""), key("c"));
        for draws in [["Next", "Range"], ["Range", "Next"]] {
            let test = |k: &Key, before, commits| stretch(seq, k, &[(draws[0], 0), (draws[1], before)], commits);
            let found = |k: &Key| stretch(seq, k, &[("Exists", 0)], 0);
            let first = newer_facts(&own, true);
            assert_eq!(left(&first, &found(&own), &test(&own, 0, 0)), KEPT_RC, "{draws:?}");
            unmeasured(&newer_facts(&every, true), &found(&every), &test(&every, 0, 0));
            unmeasured(&newer_facts(&own, false), &found(&own), &test(&own, 0, 0));
            unmeasured(&first, &found(&own), &test(&own, 0, 1));
            unmeasured(&first, &found(&own), &test(&own, 1, 1));
        }
    }

    #[test]
    fn the_range_and_commit_cells_with_one_fact_flipped_are_unmeasured() {
        let seq = Kind::Sequence;
        let (own, other) = (key("c"), key("d"));
        let found = stretch(seq, &own, &[("Exists", 0)], 0);
        for (cell, (draws, commits)) in RANGE_COMMIT_CELLS {
            let refused = |f: &Facts, on_run: &Stretch, test: &Stretch, fact: &str| {
                assert_eq!(left(f, on_run, test), Left::Unmeasured, "{cell}: {fact}");
            };
            let test = || stretch(seq, &own, draws, commits);
            let f = || newer_facts(&own, false);
            refused(&facts_later(&own), &found, &test(), "a major the probe did not run on");
            for end in [TestEnd::FailedTrusted, TestEnd::Other] {
                refused(&Facts { end, ..f() }, &found, &test(), "a test that did not pass");
            }
            refused(&gone(f()), &found, &test(), "gone after the test");
            let absent = Facts {
                then_present: false,
                ..f()
            };
            refused(&absent, &found, &test(), "not there at the checkpoint");
            let far = newer_facts(&other, false);
            let far_test = stretch(seq, &other, draws, commits);
            refused(&far, &stretch(seq, &other, &[], 0), &far_test, "another company");
            for write in ["Next", "Range", "Insert", "Restart"] {
                refused(&f(), &stretch(seq, &own, &[(write, 0)], 0), &test(), "OnRun wrote it");
            }
            refused(&f(), &stretch(seq, &own, &[], 1), &test(), "OnRun ran a Commit()");
            let mut on_run = stretch(seq, &own, &[], 0);
            on_run.all_commits = 1;
            refused(&f(), &on_run, &test(), "OnRun made another commit");
            for write in ["Restart", "Delete", "Insert"] {
                let mut calls = draws.to_vec();
                calls.push((write, commits));
                refused(&f(), &found, &stretch(seq, &own, &calls, commits), write);
            }
            // The end of a transaction world, before the draws and after them; a run's commit before the draws of a later test.
            for (before, world) in [(true, 1), (false, 1), (true, 0)] {
                let t = beside_commit(test(), before, world);
                refused(&f(), &found, &t, "a world's end, or a run's commit before a draw");
            }
            let mut t = stretch(seq, &own, draws, commits + 1);
            t.subscriber_commits = 1;
            refused(&f(), &found, &t, "a Commit() in an isolated subscriber");
        }
    }

    /// `test` with one commit of another kind than an AL Commit() before its draws (`before`) or after them: the end of a
    /// transaction world (`world` 1) or of a run or an isolated event (`world` 0).
    fn beside_commit(mut test: Stretch, before: bool, world: u32) -> Stretch {
        test.all_commits += 1;
        test.run_commits += 1 - world;
        test.world_ends.extend(vec![WorldEnd::Object; world as usize]);
        for call in test.calls.values_mut().flatten().filter(|_| before) {
            call.all_commits_before += 1;
            call.world_commits_before += world;
        }
        test
    }

    /// The commit of one guarded run or isolated event beside a Range, as the cells have it.
    #[test]
    fn one_runs_commit_beside_a_range_is_kept_as_the_cells_have_it() {
        let seq = Kind::Sequence;
        let second = |k| {
            static NO_CALLS: std::sync::LazyLock<Stretch> = std::sync::LazyLock::new(Stretch::default);
            Facts {
                first: Some(&*NO_CALLS),
                ..newer_facts(k, false)
            }
        };
        for k in [&key(""), &key("c")] {
            let found = stretch(seq, k, &[("Exists", 0)], 0);
            let range = |commits_before, commits| stretch(seq, k, &[("Range", commits_before)], commits);
            let after = |commits| beside_commit(range(0, commits), false, 0);
            let before = |commits| beside_commit(range(0, commits), true, 0);
            let company = |kept| if k.0.is_empty() { Left::Unmeasured } else { kept };
            let first = newer_facts(k, true);
            // After the Range: the first test (U2, U5, U6, U9), with Commit() too (V4, Q22), and the second (U4, Q8).
            assert_eq!(left(&first, &found, &after(0)), KEPT_RC, "{k:?}");
            assert_eq!(left(&first, &found, &after(1)), KEPT_RC, "{k:?}");
            assert_eq!(left(&second(k), &found, &after(0)), KEPT_RC, "{k:?}");
            // Before it: the first test, on a sequence of the company (U3, U7).
            assert_eq!(left(&first, &found, &before(0)), company(KEPT_RC), "{k:?}");
            // Between two (Q21): the first test.
            let between = || {
                let mut test = stretch(seq, k, &[("Range", 0), ("Range", 0)], 0);
                (test.all_commits, test.run_commits) = (1, 1);
                test.calls.values_mut().flatten().last().unwrap().all_commits_before = 1;
                test
            };
            assert_eq!(left(&first, &found, &between()), KEPT_RC, "{k:?}");
            // With Commit() in the second test; in the third; after a test that drew; before the Range in a later test or with
            // Commit(); two of them; beside two other draws.
            unmeasured(&second(k), &found, &after(1));
            unmeasured(&newer_facts(k, false), &found, &after(0));
            let chain = Facts {
                kept_before: true,
                ..second(k)
            };
            unmeasured(&chain, &found, &after(0));
            unmeasured(&second(k), &found, &before(0));
            unmeasured(&first, &found, &before(1));
            unmeasured(&second(k), &found, &between());
            unmeasured(&first, &found, &beside_commit(after(0), false, 0));
            unmeasured(&first, &found, &beside_commit(before(0), false, 0));
            for draws in [["Range", "Range"], ["Range", "Next"], ["Next", "Range"]] {
                let test = stretch(seq, k, &draws.map(|d| (d, 0)), 0);
                unmeasured(&first, &found, &beside_commit(test, false, 0));
            }
            // Mixed with a Commit() before the Range (Q16, Q17): unmeasured, but for R1 of corpus PR 1749 (every company, the
            // first test), whose count of Commit() statements does not read the run's commit: main's result.
            let r1 = if k.0.is_empty() { KEPT_NC } else { Left::Unmeasured };
            for run_first in [true, false] {
                let mixed = beside_commit(range(1, 1), run_first, 0);
                assert_eq!(left(&first, &found, &mixed), r1, "{k:?}");
                unmeasured(&second(k), &found, &mixed);
            }
            // A target without the cells.
            let older = Facts {
                range_commit_cells: false,
                ..newer_facts(k, true)
            };
            unmeasured(&older, &found, &after(0));
        }
    }

    #[test]
    fn a_transaction_worlds_end_after_the_first_tests_range_is_kept() {
        let seq = Kind::Sequence;
        for k in [&key(""), &key("c")] {
            let found = stretch(seq, k, &[("Exists", 0)], 0);
            let f = newer_facts(k, true);
            let range = |commits| stretch(seq, k, &[("Range", 0)], commits);
            // X3 and X6 (a report run, an XMLport import), X11 (the open and the close of a TestPage).
            let ends = |ends: &[WorldEnd]| {
                let mut test = range(0);
                (test.all_commits, test.world_ends) = (ends.len() as u32, ends.to_vec());
                let of_end = |e: &WorldEnd| match e {
                    WorldEnd::PageOpen => Some(Operation::TestPage),
                    WorldEnd::Object => Some(Operation::Report),
                    WorldEnd::Other | WorldEnd::PageClose => None,
                };
                test.operations = ends.iter().filter_map(of_end).collect();
                test
            };
            let cell = || ends(&[WorldEnd::Object]);
            let page = || ends(&[WorldEnd::PageOpen, WorldEnd::PageClose]);
            assert_eq!(left(&f, &found, &cell()), KEPT_RC, "{k:?}");
            assert_eq!(left(&f, &found, &page()), KEPT_RC, "{k:?}");
            // Before the Range; in a later test; with another commit of any kind; a third end; other draws; a target without
            // the cells.
            unmeasured(&f, &found, &beside_commit(range(0), true, 1));
            unmeasured(&newer_facts(k, false), &found, &cell());
            unmeasured(&f, &found, &beside_commit(range(1), false, 1));
            unmeasured(&f, &found, &beside_commit(cell(), false, 0));
            use WorldEnd::{Object, Other, PageClose, PageOpen};
            // Two report runs or imports; two ends of other page operations, or the two of X11 and one more; one page
            // operation; an unguarded run beside the report.
            let others: [&[WorldEnd]; 8] = [
                &[Object, Object],
                &[Object, PageClose],
                &[PageOpen, Object],
                &[PageOpen, Other],
                &[PageClose, PageOpen],
                &[PageOpen, PageClose, Object],
                &[PageOpen],
                &[Other],
            ];
            for other in others {
                unmeasured(&f, &found, &ends(other));
            }
            for draws in [
                &[("Range", 0), ("Range", 0)],
                &[("Next", 0), ("Range", 0)],
                &[("Range", 0), ("Next", 0)],
            ] {
                unmeasured(&f, &found, &beside_commit(stretch(seq, k, draws, 0), false, 1));
            }
            let mut on_run = stretch(seq, k, &[], 0);
            on_run.all_commits = 1;
            unmeasured(&f, &on_run, &cell());
            let older = Facts {
                range_commit_cells: false,
                ..newer_facts(k, true)
            };
            unmeasured(&older, &found, &cell());
        }
    }

    /// An operation beside a Range: one, in the first test, with one Range and no other commit (X1 to X11 of corpus PRs 2260
    /// and 2242).
    #[test]
    fn one_operation_beside_the_first_tests_range_is_kept() {
        use Operation::{Other, Report, TestPage, XmlExport, XmlImport};
        let seq = Kind::Sequence;
        for k in [&key(""), &key("c")] {
            let found = || stretch(seq, k, &[("Exists", 0)], 0);
            let beside = |operations: &[Operation], draws: &[(&'static str, u32)], commits| {
                let mut test = stretch(seq, k, draws, commits);
                test.operations = operations.to_vec();
                test
            };
            let (first, later) = (newer_facts(k, true), newer_facts(k, false));
            let range: &[(&'static str, u32)] = &[("Range", 0)];
            let next: &[(&'static str, u32)] = &[("Next", 0)];
            // A quiet operation: X1, X2 (report run), X4, X5 (import), X7, X8 (export), X9, X10 (TestPage).
            for operation in [Report, XmlImport, XmlExport, TestPage] {
                let one = [operation];
                assert_eq!(
                    left(&first, &found(), &beside(&one, range, 0)),
                    KEPT_RC,
                    "{operation:?}"
                );
                // In a later test; with a Commit() after the Range; beside two draws; two of them; inside OnRun.
                unmeasured(&later, &found(), &beside(&one, range, 0));
                unmeasured(&first, &found(), &beside(&one, range, 1));
                unmeasured(&first, &found(), &beside(&one, &[("Range", 0), ("Next", 0)], 0));
                unmeasured(&first, &found(), &beside(&[operation, operation], range, 0));
                unmeasured(&later, &found(), &beside(&one, &[("Next", 1)], 1));
                let mut unguarded = beside(&one, range, 0);
                unguarded.unguarded_runs = 1;
                unmeasured(&first, &found(), &unguarded);
                let mut on_run = found();
                on_run.operations = one.to_vec();
                for f in [&first, &later] {
                    unmeasured(f, &on_run, &stretch(seq, k, range, 0));
                    // Nexts with no Commit() before them keep main's answer and id.
                    assert_eq!(left(f, &on_run, &stretch(seq, k, next, 0)), KEPT_NK, "{operation:?}");
                    for n in [1, 2] {
                        let test = beside(&vec![operation; n], next, 0);
                        assert_eq!(left(f, &found(), &test), KEPT_NK, "{operation:?}");
                    }
                }
            }
            unmeasured(&first, &found(), &beside(&[Report, XmlImport], range, 0));
            unmeasured(&first, &found(), &beside(&[TestPage, XmlExport], range, 0));
            unmeasured(&first, &found(), &beside(&[Other], range, 0));
            // An operation with the ends of another one.
            for (operation, ends) in [
                (TestPage, vec![WorldEnd::Object]),
                (XmlExport, vec![WorldEnd::Object]),
                (Other, vec![WorldEnd::Object]),
                (Report, vec![WorldEnd::Other]),
                (XmlImport, vec![WorldEnd::Other]),
                (Report, vec![WorldEnd::PageOpen, WorldEnd::PageClose]),
            ] {
                let mut test = beside(&[operation], range, 0);
                (test.all_commits, test.world_ends) = (ends.len() as u32, ends);
                unmeasured(&first, &found(), &test);
            }
        }
    }

    /// An unguarded Codeunit.Run beside a Range: one, in the first test, on a sequence of the company, with one Range and no
    /// commit (U1, U8).
    #[test]
    fn an_unguarded_run_beside_a_range_is_kept_as_the_cells_have_it() {
        let seq = Kind::Sequence;
        for k in [&key(""), &key("c")] {
            let found = || stretch(seq, k, &[("Exists", 0)], 0);
            let beside_runs = |n, draws: &[(&'static str, u32)], commits, own_transaction: u32| {
                let mut test = stretch(seq, k, draws, commits);
                test.unguarded_runs = n;
                test.all_commits += own_transaction;
                test
            };
            let (first, later) = (newer_facts(k, true), newer_facts(k, false));
            let range: &[(&'static str, u32)] = &[("Range", 0)];
            let cell = if k.0.is_empty() { Left::Unmeasured } else { KEPT_RC };
            assert_eq!(left(&first, &found(), &beside_runs(1, range, 0, 0)), cell, "{k:?}");
            unmeasured(&first, &found(), &beside_runs(2, range, 0, 0));
            unmeasured(&first, &found(), &beside_runs(1, range, 1, 0));
            unmeasured(&first, &found(), &beside_runs(1, &[("Range", 0), ("Range", 0)], 0, 0));
            unmeasured(&later, &found(), &beside_runs(1, range, 0, 0));
            unmeasured(&later, &found(), &beside_runs(1, range, 1, 0));
            unmeasured(&later, &found(), &beside_runs(1, &[("Next", 1)], 1, 0));
            // A run with a transaction of its own (TransactionModel::None), in any test; a run inside OnRun.
            for f in [&first, &later] {
                unmeasured(f, &found(), &beside_runs(1, range, 0, 1));
                let mut on_run = found();
                on_run.unguarded_runs = 1;
                unmeasured(f, &on_run, &stretch(seq, k, range, 0));
                // Nexts with no Commit() before them keep main's answer and id.
                assert_eq!(left(f, &on_run, &stretch(seq, k, &[("Next", 0)], 0)), KEPT_NK);
                for own_transaction in [0, 1] {
                    let test = beside_runs(1, &[("Next", 0)], 0, own_transaction);
                    assert_eq!(left(f, &found(), &test), KEPT_NK, "{k:?}");
                }
            }
        }
    }

    /// [`facts`] in a later test than the codeunit's first.
    fn facts_later(k: &Key) -> Facts<'_> {
        Facts {
            first_test: false,
            ..facts(Kind::Sequence, k, TestEnd::Passed)
        }
    }

    #[test]
    fn the_older_cells_keep_what_the_range_and_commit_cells_do_not_read() {
        let seq = Kind::Sequence;
        let all = key("");
        let found = stretch(seq, &all, &[("Exists", 0)], 0);
        let f = |range_commit_cells| Facts {
            range_commit_cells,
            ..newer_facts(&all, true)
        };
        let after_initialize = |method| stretch(seq, &all, &[(method, 1)], 1);
        // R1 of corpus PR 1749 and E1 of corpus PR 1624 with and without the cells of corpus PR 2260.
        assert_eq!(left(&f(false), &found, &after_initialize("Range")), KEPT_NC);
        assert_eq!(left(&f(false), &found, &after_initialize("Next")), KEPT);
        // The same beside a run's commit, which their count of Commit() statements does not read: main's result.
        for (method, kept) in [("Range", KEPT_NC), ("Next", KEPT)] {
            let mut test = after_initialize(method);
            test.all_commits += 1;
            assert_eq!(left(&f(true), &found, &test), kept, "{method}");
        }
        // F1 of corpus PR 1624, a failed test.
        let failed = Facts {
            end: TestEnd::FailedTrusted,
            ..f(true)
        };
        assert_eq!(left(&failed, &found, &after_initialize("Next")), KEPT);
        unmeasured(&failed, &found, &after_initialize("Range"));
    }
}
