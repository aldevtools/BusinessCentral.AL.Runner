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
//! A test that only took Nexts on a sequence keeps them, in any test of the codeunit ([`next_kept`], assumption
//! `runner-function-next-kept`): corpus PR 1884 SeqCompanyChain.al (chains over four tests), SeqCompanyBoundaryFunction.al and
//! SqCommitKindFunction.al (commit kinds after the Nexts and before the first Next, [`measured_commits`]), and the Next cells of
//! corpus PR 1749 (N1-N3, T1, C1, D1, D2; main's count of Commit() statements, [`main_count`]) and PR 1841 (SqNextThree.al T1,
//! T4-T6).
//!
//! Every other test of draws (Next, Range) and AL Commit() statements keeps them too: [`statements_kept`], assumption
//! `runner-function-range-commit`. Entry points: `Log`, `left`, `TestEnd`.

use crate::sessionops::Sequence;
use al_builtins::assumptions::Assumption;
use std::collections::{BTreeSet, HashMap};

type Key = (String, String);

/// Every assumption a served sequence carries for the next test only; the marks end with that test
/// (`Session::end_next_test_marks`). A sequence [`next_kept`] serves keeps its marks until the codeunit ends.
pub(crate) const NEXT_TEST_MARKS: [Assumption; 3] = [
    Assumption::RunnerFunctionStorage,
    Assumption::RunnerFunctionNoCommit,
    Assumption::VersionInheritsNearestMeasured,
];

/// The assumptions of [`statements_kept`] that a test between the draws and a read can end: one that did a step no cell has, or
/// failed, unless it only read the kept sequences ([`Log::note_ended`], `Session::restore_storage_checkpoint`). A test there that only reads, or
/// reads and takes a Next, keeps the draws in every cell; so does one that also traps an error or runs a codeunit (corpus PR
/// 2379, SqBesideShapesFunction.al, "LT SQBS M7 C" to "M12 F") and one that reads and then fails ("M1 C", "M1 F", "M4 F").
/// The same holds for the draws beside a report. `runner-function-codeunit-run` and `runner-function-trapped-error` serve later
/// tests too and no test ends them, as on main: after a page or another step no cell has, main serves the later read through
/// them, a flagged pass.
/// The marks of the forms of [`Log::form_cells`] end too: each stands beside the mark of the rule.
pub(crate) const RULE_MARKS: [Assumption; 5] = [
    Assumption::RunnerFunctionRangeCommit,
    Assumption::RunnerFunctionReportRun,
    Assumption::RunnerFunctionFailedTest,
    Assumption::RunnerFunctionReportSteps,
    Assumption::RunnerFunctionAutoRollbackRow,
];

/// What a stretch did but write rows ([`Log::done`]).
pub(crate) type Done = (usize, u32, u32, bool);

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

/// What committed, as the log counts it: an AL `Commit()` statement; a guarded or unguarded `Codeunit.Run` or an
/// isolated event's subscriber (`Session::commit_as`); the end of a transaction world a report run, an XMLport import or a
/// TestPage operation began (`Session::commit_world`).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum Committed {
    Statement,
    Run,
    World,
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

/// What a test did beyond draws, AL Commit() statements and rows, as far as the cells of [`statements_kept`] have it. Each
/// one names the assumption of the cells that have it ([`Beyond::assumption`]), and includes those before it.
#[derive(Debug, Default, Clone, Copy, PartialEq, Eq, PartialOrd, Ord)]
pub(crate) enum Beyond {
    #[default]
    Nothing,
    /// A Codeunit.Run, however it ended: one that failed ends the test or is a trapped error too.
    Run,
    /// An error trapped by asserterror or by a guarded Codeunit.Run (`Session::runner_log_trapped`).
    TrappedError,
    /// A report run that ended without an error ([`Log::report_begins`]).
    Report,
}

impl Beyond {
    fn assumption(self) -> Assumption {
        match self {
            Beyond::Nothing => Assumption::RunnerFunctionRangeCommit,
            Beyond::Run => Assumption::RunnerFunctionCodeunitRun,
            Beyond::TrappedError => Assumption::RunnerFunctionTrappedError,
            Beyond::Report => Assumption::RunnerFunctionReportRun,
        }
    }
}

/// Why the rule does not keep a sequence's draws for the later tests: the first shape it found that no cell has. The steps
/// are noted where they run ([`Log::other_step`]); the rest are the checks of [`statements_kept`]. The refusal of a later
/// test names it (al-testrun `isolation.rs`): al-runner's own diagnostic (ADR-009), no AL error text.
#[derive(Debug, Clone, PartialEq, Eq)]
pub(crate) enum NotKept {
    IsolatedEvent,
    /// A report in OnRun, or between the draws and a read.
    Report,
    /// A report run that shows a request page, or that a `[ReportHandler]` answers.
    ReportPage,
    ReportFailed,
    /// A report run that no measured call started (`storage_checkpoint::measured_report_call`).
    ReportRoute,
    ReportInTryFunction,
    /// A Commit(), a Codeunit.Run, a trapped error or a report while a report ran.
    InsideReport,
    XmlPort,
    PageOperation,
    SessionStart,
    RunWithoutOnRun,
    TestRunnerRun,
    RunInTryFunction,
    TransactionModel,
    /// A draw with [`Log::rolled_back_row`].
    DrawAfterRolledBackRow,
    /// A draw from a sequence with a negative increment.
    Descending,
    /// A Commit() that raised an error, whatever trapped it.
    CommitRaised,
    /// An asserterror that trapped an error while a Codeunit.Run, an XMLport or a page ran (its transaction world).
    TrapInsideRun,
    TrapInTryFunction,
    TrapInArguments,
    RunFailedAtCommit,
    FailedDraw,
    /// A call that changes the sequence or a key, other than Next and Range.
    Change(Kind, &'static str),
    TestFailed,
    /// A test that failed and did this step ([`Stretch::failed_steps`]).
    FailedBeside(Beyond),
    EarlierTest(String, Box<NotKept>),
    OnRun,
    OtherCompany,
    IsolatedStorage,
    /// The sequence is gone after the test, or there after its Delete.
    Presence,
    /// A change the log did not see: the test made no call that changes the sequence.
    Unseen,
    /// The run has no BC version.
    NoTarget,
    /// The BC version of the run has no measurement of the rule.
    NotMeasured,
    /// The test runner is none the cells ran (al-testrun `after_test` passes no end).
    OtherRunner,
    /// No log: the tests that run do not start with the codeunit's first one, or leave one out
    /// ([`Session::begin_runner_log`](crate::Session::begin_runner_log)).
    NotFromFirstTest,
    /// A test after the next one, which the cells of a served sequence do not read.
    LaterTest,
    /// The test after the one that drew failed or did a step no cell has, before a read: the cells of the second assumption of
    /// [`Left::KeptOn`] have only tests that passed and read there ([`RULE_MARKS`]).
    OtherBetween,
}

impl NotKept {
    /// Why a sequence is not kept when the rule did not run on it: no end of the test (`end_known` false), no log, or no
    /// target.
    pub(crate) fn outside(end_known: bool, logged: bool, target: bool) -> NotKept {
        match (end_known, logged, target) {
            (false, _, _) => NotKept::OtherRunner,
            (true, false, _) => NotKept::NotFromFirstTest,
            (true, true, false) => NotKept::NoTarget,
            (true, true, true) => NotKept::Unseen,
        }
    }
}

impl std::fmt::Display for NotKept {
    /// The shape, to follow "no cell has" in the refusal.
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        let text = match self {
            NotKept::IsolatedEvent => "an isolated event's subscriber",
            NotKept::Report => "a report run",
            NotKept::ReportPage => "a report run that shows a request page or that a handler answers",
            NotKept::ReportFailed => "a report that raised an error",
            NotKept::ReportRoute => {
                "a report run by another call than Report.Run, Report.RunModal or a Report.SaveAs of the report's number \
                 without parameters as Xml or Pdf"
            }
            NotKept::ReportInTryFunction => "a report run inside a TryFunction whose result is used",
            NotKept::InsideReport => "a Commit(), a Codeunit.Run, a trapped error or another report inside a report",
            NotKept::XmlPort => "an XMLport run",
            NotKept::PageOperation => "a page or TestPage operation",
            NotKept::SessionStart => "a session start",
            NotKept::RunWithoutOnRun => "a Codeunit.Run of a codeunit without an OnRun",
            NotKept::TestRunnerRun => "a Codeunit.Run of a test runner codeunit",
            NotKept::RunInTryFunction => "a Codeunit.Run inside a TryFunction whose result is used",
            NotKept::TransactionModel => "a step under a TransactionModel other than AutoCommit",
            NotKept::DrawAfterRolledBackRow => {
                "a draw without a Commit() before it, after a test under TransactionModel::AutoRollback that wrote a row"
            }
            NotKept::Descending => "a draw from a sequence with a negative increment",
            NotKept::CommitRaised => "a Commit() that raised an error",
            NotKept::TrapInsideRun => "an asserterror inside a Codeunit.Run, an XMLport or a page",
            NotKept::TrapInTryFunction => "an error trapped inside a TryFunction whose result is used",
            NotKept::TrapInArguments => "an error in the arguments of a TryFunction call",
            NotKept::RunFailedAtCommit => "a guarded Codeunit.Run that failed at its commit",
            NotKept::FailedDraw => "a Next or Range that took no number",
            NotKept::Change(Kind::Sequence, method) => return write!(f, "a NumberSequence.{method}"),
            NotKept::Change(Kind::Storage, method) => return write!(f, "an IsolatedStorage change ({method})"),
            NotKept::TestFailed => "a test that did not pass",
            NotKept::FailedBeside(Beyond::Nothing) => "a test that did not pass",
            NotKept::FailedBeside(Beyond::Run) => {
                "a failed test with a Codeunit.Run, but one run that ended well and only wrote rows, without a Commit() in the test"
            }
            NotKept::FailedBeside(Beyond::TrappedError) => {
                "a failed test with a trapped error, but a test that draws and has one asserterror, no row and no Commit()"
            }
            NotKept::FailedBeside(Beyond::Report) => {
                "a failed test with a report run, but a test that draws and has one report that only reads, no row and no Commit()"
            }
            NotKept::EarlierTest(test, why) => return write!(f, "{why}, in an earlier test, {test}"),
            NotKept::OnRun => "an OnRun that did more than read",
            NotKept::OtherCompany => "a sequence of another company",
            NotKept::IsolatedStorage => "an isolated storage key",
            NotKept::Presence => "a sequence that is gone after the test, or there after its Delete",
            NotKept::Unseen => "a change that the test made by no call of its own",
            NotKept::NoTarget => "a run without a BC version",
            NotKept::NotMeasured => "a BC version without a measurement",
            NotKept::OtherRunner => "this test runner",
            NotKept::NotFromFirstTest => "a run that does not start with the codeunit's first test, or leaves one out",
            NotKept::LaterTest => "a test after the next one",
            NotKept::OtherBetween => "a test that did not pass or did another step between the draws and a read",
        };
        f.write_str(text)
    }
}

/// The calls of OnRun or of one test, by kind and key (the name without trailing spaces, in lower case), its AL Commit()
/// statements (`commits`, what the cells of corpus PRs 1624 and 1749 and of `hub_rollback.rs` count) and its commits of
/// any kind (`all_commits`): every commit its AL code reached (`Session::commit_as`: an AL Commit(), the end of a guarded
/// or unguarded Codeunit.Run, of an isolated event's subscriber, of a report run, an XMLport import or a TestPage
/// operation that began a transaction world), `world_commits` the last kind ([`Committed::World`]).
/// `subscriber_commits`: the commits of any kind made while an isolated event's subscriber ran (its own Commit() or a run
/// it made), before the commit of the subscriber's transaction.
/// `open_draws`: the Next and Range calls, on any sequence, that took no number. `beyond`: what it did
/// beyond draws, Commit() statements and rows ([`Beyond`]). `other`: the first step no cell of
/// [`statements_kept`] has ([`Log::other_step`]). `wrote`: it wrote a row to the database ([`Log::on_run_wrote`],
/// [`Log::note_rows`]).
#[derive(Debug, Default)]
pub(crate) struct Stretch {
    calls: HashMap<(Kind, Key), Vec<Call>>,
    pub(crate) commits: u32,
    pub(crate) all_commits: u32,
    pub(crate) world_commits: u32,
    pub(crate) subscriber_commits: u32,
    open_draws: u32,
    beyond: Beyond,
    /// How often it went beyond ([`Log::went_beyond`]), and how many of these steps are as in a cell with a failed test
    /// ([`Log::cell_step`]).
    beyond_steps: u32,
    cell_steps: u32,
    other: Option<NotKept>,
    wrote: bool,
    /// It runs under TransactionModel::AutoRollback ([`Log::begins_auto_rollback`]).
    auto_rollback: bool,
    /// The forms of [`Log::form_cells`] it has, by the assumption of each: a later reader passes through it.
    pub(crate) shapes: BTreeSet<Assumption>,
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

    /// It changed nothing but by draws that took their numbers (Next, Range), AL Commit() statements, rows of its own, and
    /// the steps of [`Beyond`], which did nothing else either. A test that only reads, or is empty, is one of these.
    /// Every commit that is no statement is then the end of a guarded run or of a report: the steps that commit otherwise are
    /// noted ([`Log::other_step`]). `Err`: the first shape that is none of these.
    fn only_draws_and_rows(&self) -> Result<(), NotKept> {
        let measured_row = self.shapes.contains(&Assumption::RunnerFunctionAutoRollbackRow);
        if self.auto_rollback && !self.idle() && !measured_row {
            return Err(NotKept::TransactionModel);
        }
        if let Some(why) = &self.other {
            return Err(why.clone());
        }
        if self.open_draws > 0 {
            return Err(NotKept::FailedDraw);
        }
        match self.changes().find(|(_, method)| !matches!(*method, "Next" | "Range")) {
            Some((kind, method)) => Err(NotKept::Change(kind, method)),
            None => Ok(()),
        }
    }

    /// What a test that failed may have done for its draws to stay, and those of the tests after it: draws that took their numbers,
    /// AL Commit() statements, rows and reads, or, without a Commit(), one step ([`Log::cell_step`]). Corpus PR 3105,
    /// SqFailedTestFunction.al, "LT SQFT <cell>" (assumption `runner-function-failed-test`):
    /// - a Codeunit.Run that ended well and only wrote rows (X7 C, X7U F, X7A C, X7B F, X7W C);
    /// - beside a draw and without a row: an asserterror (X8 C), or a report that only reads (X9 C, X9S F).
    ///
    /// A test that fails beside another step or under AutoRollback is not served.
    fn failed_steps(&self) -> Result<(), NotKept> {
        if self.auto_rollback {
            return Err(NotKept::TransactionModel);
        }
        self.only_draws_and_rows()?;
        match self.beyond {
            Beyond::Nothing => Ok(()),
            step => {
                let one_step = (self.beyond_steps, self.cell_steps, self.commits) == (1, 1, 0);
                let beside_draw_only = !self.wrote && self.changes().next().is_some();
                match one_step && (step == Beyond::Run || beside_draw_only) {
                    true => Ok(()),
                    false => Err(NotKept::FailedBeside(step)),
                }
            }
        }
    }

    /// It did nothing the log sees: no call on a sequence or an isolated storage key, no row in the database (temporary records do
    /// not count), no commit and no step.
    fn idle(&self) -> bool {
        self.only_rows() && !self.wrote
    }

    /// It did nothing the log sees but write rows, or not even that.
    fn only_rows(&self) -> bool {
        self.calls.is_empty() && self.all_commits == 0 && self.beyond == Beyond::Nothing && self.other.is_none()
    }

    /// It only read: no number sequence, no row, no isolated storage key changed, no commit and no step of [`Beyond`] (no cell
    /// has one in OnRun, also no run that does nothing).
    fn only_read(&self) -> bool {
        self.only_draws_and_rows().is_ok()
            && self.all_commits == 0
            && self.beyond == Beyond::Nothing
            && !self.wrote
            && self.changes().next().is_none()
    }

    /// It read the current number of sequence `key` (its exact key).
    fn read_current(&self, key: &Key) -> bool {
        let calls = self.calls.get(&(Kind::Sequence, super::loose(&key.0, &key.1)));
        calls.is_some_and(|calls| calls.iter().any(|c| c.method == "Current"))
    }

    /// The kind and the method of every call that changes a sequence or an isolated storage key.
    fn changes(&self) -> impl Iterator<Item = (Kind, &'static str)> + '_ {
        self.calls.iter().flat_map(|((kind, _), calls)| {
            let changes = calls.iter().filter(|c| writes(*kind, c.method));
            changes.map(|c| (*kind, c.method))
        })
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
    /// The first test that ended and did something else ([`Stretch::only_draws_and_rows`]) or did not pass: its name
    /// and what it did ([`NotKept::EarlierTest`]).
    other_before: Option<NotKept>,
    /// The name of the test that ends now ([`Log::ending_test`]).
    ending_test: String,
    /// The change counter of the database when the running test began ([`Log::begins_test`]).
    changes_before: u64,
    /// The most a test that ended did.
    beyond_before: Beyond,
    /// The sequences (loose) whose readers after the next test run on another assumption, and that one ([`Left::KeptOn`]).
    pub(crate) kept_on: HashMap<Key, Assumption>,
    /// The sequences an earlier test kept, by exact key: their state as kept and at the checkpoint.
    kept_values: HashMap<Key, (Sequence, Sequence)>,
    /// The isolated event subscribers that run now, one inside the other ([`Log::isolated_subscriber`]).
    isolated_subscribers: u32,
    /// The report runs that run now, one inside the other ([`Log::report_begins`]).
    reports_running: u32,
    /// The report call that runs now is one the cells have (`Session::runner_logged_report_call`).
    pub(crate) measured_report_call: bool,
    /// The target has the cells of a test that fails (F1, F3, F4), of steps inside a report (R) and of a row under AutoRollback (M):
    /// al-version `runner_function_forms_measured`. No number is undone in any of them (assumptions `runner-function-failed-test`,
    /// `runner-function-report-steps`, `runner-function-auto-rollback-row`).
    form_cells: bool,
    /// The report call that runs now ([`report_has`]).
    pub(crate) report_call: ReportCall,
    /// How the outermost report that runs now began, and its transaction world.
    outer_report: Option<(ReportCaller, ReportCall)>,
    report_world: usize,
    /// A test under AutoRollback wrote rows and no AL Commit() ran since: a draw now is no cell's (corpus PR 3105, "LT SQRP M1 F",
    /// draws after a Commit()).
    rolled_back_row: bool,
    /// The forms the tests that ended had ([`Stretch::shapes`]).
    shapes_before: BTreeSet<Assumption>,
    /// Only IsolatedStorage calls are kept: the log of the hub's Function isolation (`hub_rollback.rs`), which keeps its own
    /// log of NumberSequence calls (`hub_sequences.rs`).
    storage_only: bool,
}

impl Log {
    /// The log of a codeunit under a runner codeunit's Function isolation; `form_cells`: [`Log::form_cells`].
    pub(crate) fn of_runner(form_cells: bool) -> Log {
        Log {
            form_cells,
            ..Log::default()
        }
    }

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
        let draws = matches!(method, "Next" | "Range");
        if draws && self.rolled_back_row {
            self.other_step(NotKept::DrawAfterRolledBackRow);
        }
        let stretch = self.running();
        let call = Call {
            method,
            commits_before: stretch.commits,
            all_commits_before: stretch.all_commits,
            world_commits_before: stretch.world_commits,
        };
        stretch.open_draws += u32::from(draws);
        stretch.calls.entry((kind, key)).or_default().push(call);
    }

    /// The last Next or Range took its numbers.
    pub(crate) fn drew(&mut self) {
        let stretch = self.running();
        stretch.open_draws = stretch.open_draws.saturating_sub(1);
    }

    /// The test took `step`; `in_report`: directly in the code of a report that the test itself started.
    pub(crate) fn went_beyond(&mut self, step: Beyond, in_report: Option<ReportStep>) {
        self.note_inside_report(in_report);
        let stretch = self.running();
        stretch.beyond = stretch.beyond.max(step);
        stretch.beyond_steps += 1;
    }

    /// What the running stretch did but write rows: its NumberSequence and IsolatedStorage calls, its AL Commit() statements, its steps,
    /// and whether one of them is another step. A run in which this stays the same did nothing the log sees but write rows.
    pub(crate) fn done(&mut self) -> Done {
        let stretch = self.running();
        let calls = stretch.calls.values().map(Vec::len).sum();
        (calls, stretch.commits, stretch.beyond_steps, stretch.other.is_some())
    }

    /// The step that ended last is as in a cell with a failed test ([`Stretch::failed_steps`]): by [`Log::done`] it did nothing else.
    pub(crate) fn cell_step(&mut self) {
        self.running().cell_steps += 1;
    }

    /// A step runs that no cell of [`statements_kept`] has beside a draw (`why`): an isolated event's subscriber, a report,
    /// an XMLport, a page or TestPage operation, a test under a TransactionModel other than AutoCommit (noted at its
    /// entry, `Session::begin_test_model`), a draw from a sequence with a negative increment, a Commit() that raised, whatever
    /// trapped it (`Session::commit_builtin`), or a run or a trapped error [`statements_kept`] names. The first one is kept.
    pub(crate) fn other_step(&mut self, why: NotKept) {
        self.running().other.get_or_insert(why);
    }

    /// A report run begins. No cell has one in the codeunit's OnRun.
    /// `not_measured`: why no cell has this one; `caller`: where it began.
    pub(crate) fn report_begins(&mut self, not_measured: Option<NotKept>, caller: ReportCaller, world: usize) {
        if !self.in_tests {
            self.other_step(NotKept::Report);
        }
        if !self.measured_report_call {
            self.other_step(NotKept::ReportRoute);
        }
        if let Some(why) = not_measured {
            self.other_step(why);
        }
        let inner = (caller, self.report_call) == (ReportCaller::Report, ReportCall::Run);
        self.went_beyond(Beyond::Report, inner.then_some(ReportStep::Other));
        if self.reports_running == 0 {
            (self.outer_report, self.report_world) = (Some((caller, self.report_call)), world);
        }
        self.reports_running += 1;
    }

    /// The report run that began last ended, with an error when `failed`.
    pub(crate) fn report_ended(&mut self, failed: bool) {
        self.reports_running = self.reports_running.saturating_sub(1);
        if failed {
            self.other_step(NotKept::ReportFailed);
        }
    }

    /// A Commit(), a run, a trapped error or a report while a report runs: `step` directly in the outermost one, which the cells have by
    /// [`report_has`] (assumption `runner-function-report-steps`), or one deeper inside, that no cell has (`None`). Draws and rows in its triggers are measured (corpus PR 2437,
    /// "LT SQSF R1 F", "LT SQBR J5 C").
    fn note_inside_report(&mut self, step: Option<ReportStep>) {
        if self.reports_running == 0 {
            return;
        }
        let has = |step| {
            self.outer_report
                .is_some_and(|(caller, call)| report_has(caller, call, step))
        };
        if self.form_cells && step.is_some_and(has) {
            self.running().shapes.insert(Assumption::RunnerFunctionReportSteps);
        } else {
            self.other_step(NotKept::InsideReport);
        }
    }

    /// No report runs.
    pub(crate) fn outside_reports(&self) -> bool {
        self.reports_running == 0
    }

    /// One report runs, not one inside another, and the transaction world is its own: `world`.
    pub(crate) fn in_outer_report(&self, world: usize) -> bool {
        self.reports_running == 1 && self.report_world == world
    }

    /// A commit of any kind; `in_report`: directly in the code of the outermost report. In a run or a report inside that one, the step
    /// around it is noted where it begins.
    pub(crate) fn commit(&mut self, committed: Committed, in_report: bool) {
        if committed == Committed::Statement && in_report {
            self.note_inside_report(Some(ReportStep::Commit));
        }
        self.rolled_back_row &= committed != Committed::Statement;
        let in_subscriber = self.isolated_subscribers > 0;
        let stretch = self.running();
        stretch.commits += u32::from(committed == Committed::Statement);
        stretch.world_commits += u32::from(committed == Committed::World);
        stretch.all_commits += 1;
        stretch.subscriber_commits += u32::from(in_subscriber);
    }

    /// An isolated event's subscriber begins (`begins`) or ends.
    pub(crate) fn isolated_subscriber(&mut self, begins: bool) {
        match begins {
            true => {
                self.isolated_subscribers += 1;
                self.other_step(NotKept::IsolatedEvent);
            }
            false => self.isolated_subscribers = self.isolated_subscribers.saturating_sub(1),
        }
    }

    /// OnRun wrote a row.
    pub(crate) fn on_run_wrote(&mut self) {
        self.on_run.wrote = true;
    }

    /// The checkpoint after OnRun is taken: the tests begin.
    pub(crate) fn begin_tests(&mut self) {
        self.in_tests = true;
        self.test = Stretch::default();
    }

    /// A test begins, with the database's change counter at `changes`.
    pub(crate) fn begins_test(&mut self, changes: u64) {
        self.changes_before = changes;
    }

    /// The test that begins runs under TransactionModel::AutoRollback. The cells have one before the draws that is [`Stretch::idle`]
    /// (corpus PR 2437, "LT SQSF E1 F" and "E2 C"), and with [`Log::form_cells`] one that only wrote
    /// rows ([`Log::end_test`]); none that does more and none between the draws and a read.
    pub(crate) fn begins_auto_rollback(&mut self) {
        self.test.auto_rollback = true;
    }

    /// The running test ended its work with the database's change counter at `changes`: every write raises it, and no rollback
    /// takes it back.
    pub(crate) fn note_rows(&mut self, changes: u64) {
        self.test.wrote |= changes != self.changes_before;
    }

    /// The test that ends now is `name`: an earlier test that did something else is named by it.
    pub(crate) fn ending_test(&mut self, name: &str) {
        name.clone_into(&mut self.ending_test);
    }

    /// The running test ended: its calls, and the next test begins.
    pub(crate) fn end_test(&mut self) -> Stretch {
        self.reports_running = 0;
        if self.form_cells && self.test.auto_rollback && self.test.wrote && self.test.only_rows() {
            self.test.shapes.insert(Assumption::RunnerFunctionAutoRollbackRow);
            self.rolled_back_row = true;
        }
        std::mem::take(&mut self.test)
    }

    /// A test of the codeunit ended (`end`), with its calls `test`: the tests after it are not the codeunit's first. Answers
    /// what of it ends the draws that [`RULE_MARKS`] serves: the first shape that no cell has
    /// ([`Stretch::only_draws_and_rows`]), or that it failed. One that read the current number of every kept sequence, wrote
    /// nothing and then failed ends nothing (corpus PR 2379, "LT SQBS M1 C", "M1 F" and "M4 F"), but the draws of a later test
    /// are not served beside it ([`Log::other_before`]). No cell of that pull request fails without such a read, or after a row; with
    /// [`Log::form_cells`] one that changed nothing ends nothing either ([`Log::failed_unread`]), and one of [`Stretch::failed_steps`] is
    /// no other step for the draws after it. A report
    /// run is the other way round: the cells have it before the draws (corpus PR 2437, "LT SQBR H1 C" and "H2 F") and none
    /// between them and a read. So is an idle test under AutoRollback ([`Log::begins_auto_rollback`]).
    pub(crate) fn note_ended(&mut self, test: Option<Stretch>, end: Option<TestEnd>) -> Option<NotKept> {
        let why = match (end, &test) {
            // No probe ran this runner (al-testrun passes no end): nothing failed, the runner is the reason.
            (None, _) => Some(NotKept::OtherRunner),
            (Some(TestEnd::Passed), Some(test)) => test.only_draws_and_rows().err(),
            (Some(TestEnd::Passed), None) => Some(NotKept::Unseen),
            (Some(TestEnd::FailedTrusted), Some(test)) if self.form_cells => test.failed_steps().err(),
            _ => Some(NotKept::TestFailed),
        };
        if let (true, Some(why)) = (self.other_before.is_none(), &why) {
            self.other_before = Some(NotKept::EarlierTest(self.ending_test.clone(), Box::new(why.clone())));
        }
        let read_only = |t: &Stretch| t.only_read() && self.kept_values.keys().all(|key| t.read_current(key));
        let failed = end == Some(TestEnd::FailedTrusted);
        let changed_nothing =
            (failed && test.as_ref().is_some_and(read_only)) || self.failed_unread(test.as_ref(), end);
        // What the cells have before the draws only.
        let before_only = test.as_ref().and_then(|t| match t {
            t if t.beyond == Beyond::Report => Some(NotKept::Report),
            t if t.auto_rollback => Some(NotKept::TransactionModel),
            _ => None,
        });
        self.beyond_before = self
            .beyond_before
            .max(test.as_ref().map_or(Beyond::Nothing, |t| t.beyond));
        let shapes = self.shapes_of(test.as_ref(), end);
        self.shapes_before.extend(shapes);
        if self.tests_ended == 0 {
            self.first = test;
        }
        self.tests_ended += 1;
        // A failed test that is no other step for the draws after it still ends those before it, when it changed something.
        why.or(before_only)
            .or(failed.then_some(NotKept::TestFailed))
            .filter(|_| !changed_nothing)
    }

    /// The test that ends now failed and changed nothing, and did not read every kept sequence: the form F4 of [`Log::form_cells`]. The
    /// draws before it stay on assumption `runner-function-failed-test`.
    pub(crate) fn failed_unread(&self, test: Option<&Stretch>, end: Option<TestEnd>) -> bool {
        let reads_all = |t: &Stretch| self.kept_values.keys().all(|key| t.read_current(key));
        self.form_cells
            && end == Some(TestEnd::FailedTrusted)
            && test.is_some_and(|t| t.only_read() && !t.auto_rollback && !reads_all(t))
    }

    /// The forms of a test that ended, with its failure.
    fn shapes_of(&self, test: Option<&Stretch>, end: Option<TestEnd>) -> BTreeSet<Assumption> {
        let mut shapes = test.map(|t| t.shapes.clone()).unwrap_or_default();
        if self.form_cells && end == Some(TestEnd::FailedTrusted) {
            shapes.insert(Assumption::RunnerFunctionFailedTest);
        }
        shapes
    }

    /// The forms a later reader of the draws of `test` passes through, beside the assumption of the rule: those of the test and of
    /// the tests before it.
    pub(crate) fn shapes_with(&self, test: &Stretch, end: TestEnd) -> BTreeSet<Assumption> {
        let mut shapes = self.shapes_of(Some(test), Some(end));
        shapes.extend(&self.shapes_before);
        shapes
    }

    pub(crate) fn form_cells(&self) -> bool {
        self.form_cells
    }

    /// The first test that ended and did something else than draw, read, write rows and Commit(), or did not pass.
    pub(crate) fn other_before(&self) -> Option<&NotKept> {
        self.other_before.as_ref()
    }

    /// The most a test that ended did.
    pub(crate) fn beyond_before(&self) -> Beyond {
        self.beyond_before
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
    /// As the test left it.
    Kept(Assumption),
    /// As the test left it: the next test reads it on the first assumption, as [`Left::Kept`], and the tests after that one
    /// on the second ([`statements_kept`]). When the second is `runner-function-codeunit-run`, the next test reads on both:
    /// the cells of the first have no run.
    KeptOn(Assumption, Assumption),
    /// As at the checkpoint after OnRun.
    Restored(Assumption),
    /// No cell measures it.
    Unmeasured,
}

impl Left {
    /// [`statements_kept`] serves it.
    pub(crate) fn by_rule(self) -> bool {
        match self {
            Left::KeptOn(..) => true,
            Left::Kept(a) => matches!(
                a,
                Assumption::RunnerFunctionRangeCommit
                    | Assumption::RunnerFunctionCodeunitRun
                    | Assumption::RunnerFunctionTrappedError
                    | Assumption::RunnerFunctionReportRun
            ),
            Left::Restored(_) | Left::Unmeasured => false,
        }
    }
}

/// Where a report run begins, for the steps inside it ([`Log::report_begins`]).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum ReportCaller {
    /// Directly in the test.
    Test,
    /// Directly in the code of a report that the test itself started.
    Report,
    /// Directly in a codeunit that the test itself ran with an unguarded Codeunit.Run.
    UnguardedRun,
    /// Anywhere else, for example in a guarded Codeunit.Run.
    Other,
}

/// The calls of `storage_checkpoint::measured_report_call` whose report may have steps of its own ([`report_has`]).
#[derive(Debug, Default, Clone, Copy, PartialEq, Eq)]
pub(crate) enum ReportCall {
    #[default]
    Other,
    Run,
    RunModal,
    SaveAsXml,
}

/// A step directly in the code of a report.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum ReportStep {
    Commit,
    Run,
    GuardedRun,
    /// A trapped error, or another report by Report.Run.
    Other,
}

/// Whether a report started by `call` in `caller` has `step` in the cells of corpus PR 3105, SqReportStepsFunction.al,
/// "LT SQRP <cell>".
fn report_has(caller: ReportCaller, call: ReportCall, step: ReportStep) -> bool {
    match (caller, call) {
        // R1 C to R6 F.
        (ReportCaller::Test, ReportCall::Run) => true,
        // R8 F.
        (ReportCaller::Test, ReportCall::SaveAsXml) => step == ReportStep::Run,
        // R7 C; R9 C.
        (ReportCaller::Test, ReportCall::RunModal) | (ReportCaller::UnguardedRun, ReportCall::Run) => {
            step == ReportStep::Commit
        }
        _ => false,
    }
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
    pub other_before: Option<&'a NotKept>,
    /// The most a test before did ([`Log::beyond_before`]).
    pub beyond_before: Beyond,
    pub end: TestEnd,
    /// The target has an answer of corpus PR 1624 (run on BC 28.4, al-version `runner_function_storage_measured`), one
    /// of corpus PR 1749 (run on BC 28.4 and BC 29, `runner_function_no_commit_measured`), and one of corpus PR 1884 (run
    /// on BC 27.5, 28.5 and 29.0, `runner_function_next_kept_measured`); another major inherits them.
    pub e_cells: bool,
    pub no_commit_cells: bool,
    pub next_kept_cells: bool,
    /// The target has an answer of corpus PRs 2260 and 2286 (al-version `runner_function_range_commit_measured`).
    pub range_commit_cells: bool,
    /// [`Log::form_cells`].
    pub form_cells: bool,
    /// The key is there after the test, and was there at the checkpoint (with the sequences earlier tests kept).
    pub now_present: bool,
    pub then_present: bool,
}

/// What the rollback leaves of a key: by the Next chains ([`next_kept`], first), else by the cells of corpus PR 1749
/// ([`no_commit_cells`]), else by those of corpus PR 1624 (module header), else by [`statements_kept`].
/// `on_run` and `test`: the calls of the codeunit's OnRun and of the test that ended. In every
/// cell the key was there at the checkpoint, and after the test it is there, but after a Delete (E5, K2): a key a test
/// removed otherwise (a Next past the BigInteger range removes the sequence, and a TryFunction can catch its error, so the
/// test passes) is no cell's shape.
pub(crate) fn left(f: &Facts, on_run: &Stretch, test: &Stretch) -> Left {
    if present(f, test).is_err() {
        return Left::Unmeasured;
    }
    let kept_by = test.beyond.max(f.beyond_before).assumption();
    match (cells(f, on_run, test), statements_kept(f, on_run, test).is_ok()) {
        // Next alone, read in every later test already, also beside a trapped error: main reads it so.
        (kept @ Left::Kept(Assumption::RunnerFunctionNextKept), _) => kept,
        (Left::Kept(a), true) => Left::KeptOn(a, kept_by),
        (Left::Unmeasured, true) => Left::Kept(kept_by),
        (left, _) => left,
    }
}

/// A test that passed and beside its draws has only AL Commit() statements, Codeunit.Run calls and trapped errors keeps the
/// draws for every later test of the codeunit (the assumption is [`Beyond::assumption`]'s for the most that this test or one
/// before it did). Read on BC 27.5, 28.5 and 29.0 under runner codeunit 61300 (TestIsolation = Function) by corpus PR 2260
/// (SqRangeCommitFunction.al, codeunits "LT SQRC <cell> <C|F>"), corpus PR 2286 (SqRangeSpreadFunction.al, "LT SQRS <cell>
/// <C|F|T>"), corpus PR 2341 (SqCodeunitRunFunction.al, "LT SQPR <cell> <C|F>", run 49948443223) and corpus PR 2342
/// (SqTrappedErrorFunction.al, "LT SQTE <cell> <C|F>", run 49961772401); C: a sequence of the company, F: CompanySpecific
/// false. No cell undoes a draw, so the rule names what it needs and what it refuses, and lists no cell:
/// - The sequence is of every company or of the session's, and was there before the codeunit. OnRun only read (every cell).
/// - The draws are Next and Range, and each took its numbers. The count (N2 to N1000), the seed (S0, SL), a positive increment
///   (I10; a negative one is no cell's, [`Log::other_step`]), an earlier draw (D), the overload (B C, B T, B F) and a TryFunction that succeeds (T1 to T7) do not matter. A
///   test with a draw that failed refuses, however the error was trapped: a codeunit with a Range(0) in a TryFunction (run
///   49542988156) or under asserterror (run 49587019378) gives no result at all.
/// - Any number of draws and Commit() statements in any order: about 25 orders are read (R1 to R12, P1 to P7, K1 to K3, Q1
///   to Q7, Q25 to Q28, C1, C5, M2, M3, A5, Z2 to Z5, Z7, H1 to H5).
/// - Rows the test writes do not matter (W, and the witness rows of PR 2260).
/// - Each test before it passed, ran under AutoCommit and did nothing else either ([`Stretch::only_draws_and_rows`]): ten tests with a Commit() and a
///   Next each (Q27), ten with a Range each (Q26), three that mix Next, Range, rows and Commit() (H1 to H3), one that wrote a row
///   without and with a Commit() (H5, H4), one that only read (E1, E2), empty ones (Q5 to Q7, Z7).
/// - A test between the draws and a read may read and take a Next, trap an error, run a codeunit, or read and then fail: see
///   [`RULE_MARKS`], which also names what ends the rule there.
/// - A TryFunction that fails with an error that is no failed draw (SqFailedTryFunction.al of corpus PR 2286, TE, TG, TW, TI,
///   TM, TP, TD): it rolls nothing back, and a draw it took before its error is kept (TD1, TD2).
/// - A Codeunit.Run that ended without an error, guarded or not, by id or through a variable, with a record (J, P, U1 to U5, U8)
///   or without one (U9, V4, W4): what it does counts as done by the
///   test. It writes rows beside the draws (U1 to U5, U8, U9, Q21, Q22, Q29 of PR 2260; J3, J4) or in a test before (J1, J2,
///   J6), or draws and commits itself, with a guarded or unguarded run inside it, once, twice, in three tests in a row, after
///   a test that draws and before one (P1 to P6).
/// - An error trapped directly in the test, by asserterror or by a guarded Codeunit.Run that failed: before the draws, after
///   them or between them (A1 to A3), after the draws in the code that failed, a procedure or a run (A4, B5, B7), in a test
///   before (C8), in three tests in a row (C9); all but B6, C9 and D also with a Commit() before the error. It undoes the rows since
///   the last Commit(), and no draw. No count and no order of the draws beside it matters: two Ranges, a Next first, two Nexts, a
///   Range of 2 (corpus PR 2379, "LT SQBS L1 C" to "L4 F"), a Range alone (corpus PR 2437, "LT SQBR T1 C" to "T8 F"), a Commit()
///   before each of two Nexts, also with a guarded run that fails (corpus PR 2437, "LT SQSF X1 C" to "X2 F"). The errors are an Error, a TestField (D1) and a Get (D2); every other kind takes the same path
///   and is served without a cell, but a failed draw.
///
/// - An error trapped at a deeper level (corpus PR 2346, SqAssertErrorRunFunction.al, "LT SQAE <cell> <C|F>"; corpus PR 2437,
///   SqReportsAndDrawsFunction.al, "LT SQBR ..." and SqSendFormsFunction.al, "LT SQSF ..."): a guarded run that fails inside an
///   asserterror (G1 to G4, P1 to P4, B1 to B3), an asserterror inside an asserterror (N1 to N3), and a guarded run that fails
///   inside another run, which fails too (M1 to M4) or ends well (M5, D1).
/// - A report run without a request page that ended without an error (corpus PR 2437): Report.Run, RunModal and SaveAs, before
///   the draws or after them (SQBR J1 to J8), in a test before (H1, H2), with a row or a draw in its triggers (J5, J6, SQSF R1),
///   and in a guarded run that ends well (R2) or fails after it (R3).
///
/// - On the versions of [`Log::form_cells`] also a test that failed ([`Stretch::failed_steps`]), itself the one that drew or one before
///   it; a Commit(), a run, a trapped error or a report directly inside a report, as far as [`report_has`] has it; and a test under AutoRollback that only wrote rows, before a Commit() and the draws. Each has an assumption of its own.
///
/// Refused by name ([`Log::other_step`]): isolated events, XMLports and pages, a report that shows a request page, fails, or
/// has another step inside it; another TransactionModel of the
/// drawing test or of a test before it, a draw from a sequence with a negative increment, a Commit() that raised, whatever
/// trapped it, a session start; an asserterror inside a Codeunit.Run; an error trapped inside a TryFunction whose result is
/// used, or in the arguments of a TryFunction call; a run inside a TryFunction
/// whose result is used, one of a codeunit without an OnRun or of a test runner codeunit, and a guarded one that fails
/// at its commit. `Err`: the first of these that does not hold.
fn statements_kept(f: &Facts, on_run: &Stretch, test: &Stretch) -> Result<(), NotKept> {
    let check = |holds: bool, why: NotKept| if holds { Ok(()) } else { Err(why) };
    check(f.range_commit_cells, NotKept::NotMeasured)?;
    check(f.kind == Kind::Sequence, NotKept::IsolatedStorage)?;
    check(f.key.0.is_empty() || f.key.0 == f.company, NotKept::OtherCompany)?;
    match f.end {
        TestEnd::Passed => {}
        TestEnd::FailedTrusted if f.form_cells => test.failed_steps()?,
        TestEnd::FailedTrusted | TestEnd::Other => return Err(NotKept::TestFailed),
    }
    // An OnRun that did a step no cell has is named by that step (review of PR 10910, MED 1).
    if !on_run.only_read() {
        return Err(on_run.other.clone().unwrap_or(NotKept::OnRun));
    }
    check(!test.writes(f.kind, f.key).is_empty(), NotKept::Unseen)?;
    test.only_draws_and_rows()?;
    f.other_before.map_or(Ok(()), |why| Err(why.clone()))
}

/// Why [`left`] does not keep the draws for every later test: the first shape that no cell of [`statements_kept`] has. For
/// a key [`left`] leaves [`Left::Unmeasured`], or serves for the next test only.
pub(crate) fn not_kept(f: &Facts, on_run: &Stretch, test: &Stretch) -> NotKept {
    present(f, test)
        .and_then(|()| statements_kept(f, on_run, test))
        .err()
        .unwrap_or(NotKept::LaterTest)
}

/// The key was there at the checkpoint, and is there after the test unless its last change was a Delete.
fn present(f: &Facts, test: &Stretch) -> Result<(), NotKept> {
    let deleted = test.writes(f.kind, f.key).last().map(|c| c.method) == Some("Delete");
    match f.then_present && f.now_present != deleted {
        true => Ok(()),
        false => Err(NotKept::Presence),
    }
}

/// [`left`] before the presence check.
fn cells(f: &Facts, on_run: &Stretch, test: &Stretch) -> Left {
    let on_run_writes: Vec<&str> = on_run.writes(f.kind, f.key).iter().map(|c| c.method).collect();
    let test_writes = test.writes(f.kind, f.key);
    if let Some(left) =
        next_kept(f, &on_run_writes, on_run, test).or_else(|| no_commit_cells(f, &on_run_writes, on_run, test))
    {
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

/// A test that took only NumberSequence.Next calls on a sequence keeps them (assumption `runner-function-next-kept`): the
/// sequence was there before the codeunit began, its OnRun did not write it and ran no AL Commit() ('found'; a commit of another
/// kind inside OnRun before the first Next is not measured yet and keeps main's count of Commit() statements, docs/probes-needed.md
/// row "commit kinds inside OnRun before the first Next"), the test passed, and the sequence is of every company
/// (CompanySpecific false) or of the session's company. Any test of the codeunit, any number of Nexts. The commits of the
/// test ([`measured_commits`], else [`main_count`]).
///
/// Chains: corpus PR 1884 SeqCompanyChain.al, measured on BC 27.5, 28.5 and 29.0: tests a to d each take one Next (directly
/// or through a TryFunction, with or without a row insert beside it), seed 0 or 100, increment 1 or 10, company-specific
/// (D cells) and CompanySpecific false (F cells), and each later test reads Current = the last number taken (D0i1N
/// :250-330); readers RCUR, REX and RNX read Current, Exists and Next after two tests' Nexts (:1910-2094). One to three
/// Nexts in one test: corpus PR 1749 SqNextNoCommit.al N1b :137, N2b :211, N3b :286, T1b :446, D1b :732, D2b :839 and C1c
/// :371 (a second test's Next); corpus PR 1841 SqNextThree.al T1 :97, T4 :250, T5 :301, T6 :352. `None`: not this shape;
/// [`left`] reads the other cells.
fn next_kept(f: &Facts, on_run_writes: &[&str], on_run: &Stretch, test: &Stretch) -> Option<Left> {
    let writes = test.writes(f.kind, f.key);
    let only_nexts = !writes.is_empty() && writes.iter().all(|c| c.method == "Next");
    let found = on_run_writes.is_empty() && on_run.commits == 0;
    let of_measured_company = f.key.0.is_empty() || f.key.0 == f.company;
    let commits_read = measured_commits(f, &writes, test) || main_count(f, &writes, test);
    let measured = (
        f.next_kept_cells,
        f.kind,
        found,
        f.end,
        only_nexts,
        of_measured_company,
        commits_read,
    );
    (measured == (true, Kind::Sequence, true, TestEnd::Passed, true, true, true))
        .then_some(Left::Kept(Assumption::RunnerFunctionNextKept))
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
///   as an unguarded Codeunit.Run does: served after the last Next too.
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
/// commit of another kind before the Next of the second test), until docs/probes-needed.md row "Commit kinds before a Next
/// that no cell measures" is measured. The cells of corpus PR 1749 without a Commit() in the test: in the codeunit's first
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
/// reads the cells of corpus PR 1624. Its Next cells are [`next_kept`]'s.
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
mod reasons_tests;

#[cfg(test)]
mod form_tests;

#[cfg(test)]
mod tests {
    use super::*;
    const KEPT: Left = Left::Kept(Assumption::RunnerFunctionStorage);
    const BACK: Left = Left::Restored(Assumption::RunnerFunctionStorage);
    const KEPT_NC: Left = Left::Kept(Assumption::RunnerFunctionNoCommit);
    const BACK_NC: Left = Left::Restored(Assumption::RunnerFunctionNoCommit);
    const KEPT_NK: Left = Left::Kept(Assumption::RunnerFunctionNextKept);

    pub(super) fn key(company: &str) -> Key {
        (company.into(), "s".into())
    }

    /// A stretch whose calls on `key` are `calls` (method, AL Commit() statements before it), with `commits` in all.
    pub(super) fn stretch(kind: Kind, k: &Key, calls: &[(&'static str, u32)], commits: u32) -> Stretch {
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

    pub(super) fn facts<'a>(kind: Kind, k: &'a Key, end: TestEnd) -> Facts<'a> {
        Facts {
            kind,
            key: k,
            company: "c",
            scope: Scope::Module,
            plain: true,
            first_test: true,
            first: None,
            kept_before: false,
            other_before: None,
            beyond_before: Beyond::Nothing,
            end,
            e_cells: true,
            no_commit_cells: true,
            next_kept_cells: true,
            range_commit_cells: false,
            form_cells: false,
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
        // No Commit() at all: N1 of corpus PR 1749 (next_kept).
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

    /// The cells of corpus PRs 2260 and 2286 ([`statements_kept`]): draws and AL Commit() statements in any order.
    #[test]
    fn draws_and_commit_statements_are_kept_and_one_fact_flipped_each() {
        let seq = Kind::Sequence;
        const KEPT_RC: Left = Left::Kept(Assumption::RunnerFunctionRangeCommit);
        const KEPT_RUN: Left = Left::Kept(Assumption::RunnerFunctionCodeunitRun);
        const KEPT_TRAP: Left = Left::Kept(Assumption::RunnerFunctionTrappedError);
        let (all, own, other) = (key(""), key("c"), key("d"));
        let found = |k: &Key| stretch(seq, k, &[("Exists", 0)], 0);
        static EARLIER: NotKept = NotKept::Report;
        let of = |k, other_before: bool| Facts {
            range_commit_cells: true,
            other_before: other_before.then_some(&EARLIER),
            ..facts(seq, k, TestEnd::Passed)
        };
        let quiet = |k| of(k, false);
        for k in [&all, &own] {
            // R1, R7, Z4 (Range, Commit(), Range), A5 (Next, Range), P3 (Next, Commit(), Next).
            for (calls, commits) in [
                (vec![("Range", 0)], 0),
                (vec![("Range", 0), ("Range", 0)], 0),
                (vec![("Range", 0), ("Range", 1)], 1),
                (vec![("Next", 0), ("Range", 0)], 0),
                (vec![("Next", 0), ("Next", 1)], 1),
            ] {
                let test = stretch(seq, k, &calls, commits);
                assert_eq!(left(&quiet(k), &found(k), &test), KEPT_RC, "{calls:?}");
                unmeasured(&facts(seq, k, TestEnd::Passed), &found(k), &test);
                unmeasured(&of(k, true), &found(k), &test);
            }
            // Next alone stays with its own entry.
            let next = stretch(seq, k, &[("Next", 0)], 0);
            assert_eq!(left(&quiet(k), &found(k), &next), KEPT_NK);
        }
        // E2 and R1 (one Commit(), then the draw): their own entry for the next test, this one after it.
        let next = stretch(seq, &own, &[("Next", 1)], 1);
        let range = stretch(seq, &all, &[("Range", 1)], 1);
        let (storage, no_commit) = (Assumption::RunnerFunctionStorage, Assumption::RunnerFunctionNoCommit);
        assert_eq!(
            left(&quiet(&own), &found(&own), &next),
            Left::KeptOn(storage, Assumption::RunnerFunctionRangeCommit)
        );
        assert_eq!(
            left(&quiet(&all), &found(&all), &range),
            Left::KeptOn(no_commit, Assumption::RunnerFunctionRangeCommit)
        );
        // F1, the same Next in a test that fails: the next test only.
        let failed = Facts {
            end: TestEnd::FailedTrusted,
            ..quiet(&all)
        };
        assert_eq!(
            left(&failed, &found(&all), &stretch(seq, &all, &[("Next", 1)], 1)),
            KEPT
        );

        let range = |commits| stretch(seq, &own, &[("Range", 0)], commits);
        unmeasured(
            &quiet(&other),
            &found(&other),
            &stretch(seq, &other, &[("Range", 0)], 0),
        );
        // A draw that failed, another step; a Restart; an OnRun that wrote a row.
        let flip = |f: &dyn Fn(&mut Stretch)| {
            let mut s = range(0);
            f(&mut s);
            s
        };
        unmeasured(&quiet(&own), &found(&own), &flip(&|s| s.open_draws = 1));
        unmeasured(&quiet(&own), &found(&own), &flip(&|s| s.other = Some(NotKept::Report)));
        // J6 of corpus PR 2437: a report whose end commits its row.
        let report = flip(&|s| (s.beyond, s.all_commits, s.world_commits) = (Beyond::Report, 1, 1));
        assert_eq!(
            left(&quiet(&own), &found(&own), &report),
            Left::Kept(Assumption::RunnerFunctionReportRun)
        );
        // U2, U1 (corpus PR 2260): a guarded run, whose end commits, and an unguarded one.
        for commits in [1, 0] {
            let run = flip(&|s| (s.beyond, s.all_commits) = (Beyond::Run, commits));
            assert_eq!(left(&quiet(&own), &found(&own), &run), KEPT_RUN);
        }
        // J1: the run is in a test before.
        let after_run = Facts {
            beyond_before: Beyond::Run,
            ..quiet(&own)
        };
        assert_eq!(left(&after_run, &found(&own), &range(0)), KEPT_RUN);
        // A1, also after a test with a run; C8: the trapped error is in a test before.
        let trap = flip(&|s| s.beyond = Beyond::TrappedError);
        assert_eq!(left(&quiet(&own), &found(&own), &trap), KEPT_TRAP);
        assert_eq!(left(&after_run, &found(&own), &trap), KEPT_TRAP);
        let after_trap = Facts {
            beyond_before: Beyond::TrappedError,
            ..quiet(&own)
        };
        assert_eq!(left(&after_trap, &found(&own), &range(0)), KEPT_TRAP);
        let restart = stretch(seq, &own, &[("Range", 0), ("Restart", 0)], 0);
        unmeasured(&quiet(&own), &found(&own), &restart);
        let mut on_run = found(&own);
        on_run.wrote = true;
        unmeasured(&quiet(&own), &on_run, &range(0));
        // A run or a trapped error in OnRun, also one that writes nothing and commits nothing: no cell.
        for beyond in [Beyond::Run, Beyond::TrappedError] {
            let mut on_run = found(&own);
            on_run.beyond = beyond;
            unmeasured(&quiet(&own), &on_run, &range(0));
        }
    }

    /// What a test that ended tells the tests after it ([`Log::other_before`]).
    #[test]
    fn a_test_before_may_draw_read_write_rows_and_commit_and_nothing_else() {
        let after = |end, body: &dyn Fn(&mut Log)| {
            let mut log = Log::default();
            log.begin_tests();
            body(&mut log);
            let test = log.end_test();
            log.note_ended(Some(test), Some(end));
            log.other_before().is_some()
        };
        let call = |log: &mut Log, kind, method| log.call(kind, method, key("c"));
        let passed = TestEnd::Passed;
        let range = |log: &mut Log| {
            call(log, Kind::Sequence, "Range");
            log.drew();
        };
        let commit = |log: &mut Log| log.commit(Committed::Statement, false);
        // Empty (Q5) or only rows (H5: the log does not see them), a read (E1), a Commit() (H4), a draw (Q26), both (Q27).
        assert!(!after(passed, &|_| {}));
        assert!(!after(passed, &|log| call(log, Kind::Sequence, "Current")));
        assert!(!after(passed, &commit));
        assert!(!after(passed, &range));
        assert!(!after(passed, &|log| {
            commit(log);
            range(log);
        }));
        // A step no cell has, a draw that failed, a Restart, an isolated storage key, a test that failed.
        assert!(after(passed, &|log| log.other_step(NotKept::Report)));
        assert!(after(passed, &|log| call(log, Kind::Sequence, "Range")));
        assert!(after(passed, &|log| call(log, Kind::Sequence, "Restart")));
        assert!(after(passed, &|log| call(log, Kind::Storage, "Set")));
        assert!(after(TestEnd::FailedTrusted, &range));
    }

    fn sequence() -> Sequence {
        Sequence {
            increment: 1,
            seed: 100,
            last: Some(103),
        }
    }

    /// Which failed test ends the draws served before it ([`Log::note_ended`]): M1 of corpus PR 2379 reads and then fails.
    #[test]
    fn a_failed_test_that_only_read_the_kept_sequence_ends_nothing() {
        let ends = |end, body: &dyn Fn(&mut Log)| {
            let mut log = Log::default();
            log.begin_tests();
            // Kept by its exact name, which the calls do not hold.
            let (company, name) = key("c");
            log.keep((company, name.to_uppercase() + " "), sequence(), sequence());
            log.begins_test(5);
            log.note_rows(5);
            body(&mut log);
            let test = log.end_test();
            log.note_ended(Some(test), Some(end)).is_some()
        };
        let read = |log: &mut Log| log.call(Kind::Sequence, "Current", key("c"));
        assert!(!ends(TestEnd::FailedTrusted, &read));
        assert!(ends(TestEnd::Other, &read));
        // No read, another call than Current, a read of another sequence, one kept sequence of two, and a row after the read.
        assert!(ends(TestEnd::FailedTrusted, &|_| {}));
        assert!(ends(TestEnd::FailedTrusted, &|log| log.call(
            Kind::Sequence,
            "Exists",
            key("c")
        )));
        assert!(ends(TestEnd::FailedTrusted, &|log| log.call(
            Kind::Sequence,
            "Current",
            key("d")
        )));
        assert!(ends(TestEnd::FailedTrusted, &|log| {
            read(log);
            log.keep(key("d"), sequence(), sequence());
        }));
        assert!(ends(TestEnd::FailedTrusted, &|log| {
            read(log);
            log.note_rows(6);
        }));
        for step in [
            &(|log: &mut Log| log.other_step(NotKept::PageOperation)) as &dyn Fn(&mut Log),
            &|log| log.commit(Committed::Statement, false),
            &|log| log.went_beyond(Beyond::TrappedError, None),
        ] {
            assert!(ends(TestEnd::FailedTrusted, &|log| {
                read(log);
                step(log);
            }));
        }
    }

    /// What a test with a run or a trapped error tells the tests after it: `None`, they are refused.
    #[test]
    fn a_test_before_may_have_runs_and_trapped_errors() {
        let after = |body: &dyn Fn(&mut Log)| {
            let mut log = Log::default();
            log.begin_tests();
            body(&mut log);
            let test = log.end_test();
            log.note_ended(Some(test), Some(TestEnd::Passed));
            log.other_before().is_none().then_some(log.beyond_before())
        };
        let range = |log: &mut Log| {
            log.call(Kind::Sequence, "Range", key("c"));
            log.drew();
        };
        // J1: a guarded run. P1: the draws inside a run. C9: that, then a trapped error. The order does not matter.
        let run = |log: &mut Log| {
            log.went_beyond(Beyond::Run, None);
            range(log);
            log.commit(Committed::Run, false);
        };
        let trap = |log: &mut Log| log.went_beyond(Beyond::TrappedError, None);
        assert_eq!(after(&range), Some(Beyond::Nothing));
        assert_eq!(after(&run), Some(Beyond::Run));
        assert_eq!(after(&trap), Some(Beyond::TrappedError));
        assert_eq!(after(&|log| (run(log), trap(log)).1), Some(Beyond::TrappedError));
        assert_eq!(after(&|log| (trap(log), run(log)).1), Some(Beyond::TrappedError));
        // A step no cell has and a draw that failed, beside them.
        assert_eq!(after(&|log| (run(log), log.other_step(NotKept::Report)).1), None);
        assert_eq!(
            after(&|log| (trap(log), log.call(Kind::Sequence, "Range", key("c"))).1),
            None
        );
    }

    /// H1 of corpus PR 2437 and the shapes beside it that no cell has: `Some`, what a test after one with a report passes through.
    #[test]
    fn a_report_before_the_draws_and_what_no_cell_has_in_it() {
        let ended = |body: &dyn Fn(&mut Log)| {
            let mut log = Log::default();
            log.begin_tests();
            log.measured_report_call = true;
            log.report_begins(None, ReportCaller::Test, 1);
            body(&mut log);
            let test = log.end_test();
            let ends = log.note_ended(Some(test), Some(TestEnd::Passed));
            (log.other_before().is_none().then_some(log.beyond_before()), ends)
        };
        // It is served before the draws, and ends draws made before it.
        let quiet = ended(&|log| (log.report_ended(false), log.commit(Committed::World, false)).1);
        assert_eq!(quiet, (Some(Beyond::Report), Some(NotKept::Report)));
        for body in [
            &(|log: &mut Log| log.report_ended(true)) as &dyn Fn(&mut Log),
            &|log| log.commit(Committed::Statement, true),
            &|log| log.went_beyond(Beyond::Run, None),
            &|log| log.report_begins(None, ReportCaller::Test, 1),
        ] {
            assert_eq!(ended(body).0, None);
        }
        // A report run that no measured call started, and one inside a used TryFunction.
        for (measured_report_call, not_measured) in [(false, None), (true, Some(NotKept::ReportInTryFunction))] {
            let mut log = Log {
                measured_report_call,
                ..Log::default()
            };
            log.begin_tests();
            log.report_begins(not_measured, ReportCaller::Test, 1);
            assert!(log.end_test().only_draws_and_rows().is_err());
        }
    }

    /// E1 and E2 of corpus PR 2437, and what no cell has beside them.
    #[test]
    fn an_idle_auto_rollback_test_ends_draws_but_serves_the_next_ones() {
        let ended = |body: &dyn Fn(&mut Log)| {
            let mut log = Log::default();
            log.begin_tests();
            log.begins_test(5);
            log.begins_auto_rollback();
            log.note_rows(5);
            body(&mut log);
            let test = log.end_test();
            let ends = log.note_ended(Some(test), Some(TestEnd::Passed));
            (log.other_before().is_none(), ends)
        };
        assert_eq!(ended(&|_| {}), (true, Some(NotKept::TransactionModel)));
        for body in [
            &(|log: &mut Log| log.note_rows(6)) as &dyn Fn(&mut Log),
            &|log| log.call(Kind::Sequence, "Current", key("c")),
            &|log| log.call(Kind::Storage, "Get", key("c")),
            &|log| log.commit(Committed::Run, false),
            &|log| log.went_beyond(Beyond::TrappedError, None),
            &|log| log.other_step(NotKept::PageOperation),
        ] {
            assert_eq!(ended(body), (false, Some(NotKept::TransactionModel)));
        }
    }

    #[test]
    fn the_log_counts_every_commit_kind_and_those_inside_an_isolated_subscriber() {
        let mut log = Log::default();
        log.begin_tests();
        log.call(Kind::Sequence, "Next", key("c"));
        // An AL Commit(), then a commit of another kind (a guarded run), then a Commit() inside an isolated subscriber and
        // the commit of the subscriber's transaction after it.
        log.commit(Committed::Statement, false);
        log.commit(Committed::Run, false);
        log.isolated_subscriber(true);
        log.commit(Committed::Statement, false);
        log.isolated_subscriber(false);
        log.commit(Committed::Run, false);
        // The end of a report run's transaction world.
        log.commit(Committed::World, false);
        log.call(Kind::Sequence, "Next", key("c"));
        let test = log.end_test();
        assert_eq!(
            (
                test.commits,
                test.all_commits,
                test.world_commits,
                test.subscriber_commits
            ),
            (2, 5, 1, 1)
        );
        let befores: Vec<(u32, u32, u32)> = test
            .writes(Kind::Sequence, &key("c"))
            .iter()
            .map(|c| (c.commits_before, c.all_commits_before, c.world_commits_before))
            .collect();
        assert_eq!(befores, [(0, 0, 0), (2, 5, 1)]);
    }

    #[test]
    fn only_the_test_before_any_ended_test_is_the_first() {
        let mut log = Log::default();
        log.begin_tests();
        assert!(log.first_test());
        // A test that only read a sequence ended: the next test is not the first.
        log.call(Kind::Sequence, "Current", key(""));
        let a = log.end_test();
        log.note_ended(Some(a), Some(TestEnd::Passed));
        assert!(!log.first_test());
        assert!(log.first_when_second().is_some());
        let b = log.end_test();
        log.note_ended(Some(b), Some(TestEnd::Passed));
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
            (s.commits, s.all_commits, s.world_commits) = (statements + after, before + after, worlds);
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
}
