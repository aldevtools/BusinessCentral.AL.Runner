//! Transaction ends in the record events (`CaptureConfig::events`, ADR-030 amendment 2026-12-19, al-runner issue 10894
//! part 3): one event per commit and per rollback that AL code reached in the test, with its `seq` in the one count of the
//! writes, the statement that ended the transaction and, for a rollback, the `seq` of the writes it undid. Tooling output
//! (ADR-009), so no corpus test pins the events; which transaction ends there are, and what each one undoes, is what the
//! runtime does, and the corpus pins that (each test cites its pin).
//!
//! The runner's own ends (the commit or rollback at the end of a test, the restore of `TestIsolation = Function`) and a
//! background session's ends are not reported (maintainer, issue 10894, 2026-12-19, answers 2 and 7).

use super::install_subscriber_by_id::app;
use al_sema::AppKind;
use al_testrun::Outcome;
use al_testrun::isolation::TestIsolation;
use al_testrun::runtime::{CorpusRuntime, RunOptions, SuiteRun, TestResult};
use al_vm::{CaptureConfig, ClosedBy, MAX_RECORD_EVENTS, RecordEvents, TxEndBy, TxEndEvent, TxEndOp, WriteEvent};

const EVENTS: CaptureConfig = CaptureConfig {
    values: false,
    loops: false,
    events: true,
};

/// The table the tests write. It has no Blob, so a duplicate Insert in its statement form is deferred
/// (`records/insert_buffer.rs`).
const TABLES: &str = r#"
table 50200 Box
{
    fields { field(1; Id; Integer) { } field(2; Note; Text[20]) { } }
    keys { key(PK; Id) { } }
}
"#;

/// Every result of a run of `objects` (with `TABLES`) with the record events: the `OnRun` of codeunit `Sender` with
/// `execute`, else the test codeunits.
fn run_all(objects: &str, execute: bool, opts: RunOptions) -> Vec<TestResult> {
    let opts = RunOptions {
        capture: EVENTS,
        ..opts
    };
    run_capturing(objects, execute, opts)
}

/// Every result of a run of `objects` (with `TABLES`) with the capture `opts` names.
pub(super) fn run_capturing(objects: &str, execute: bool, opts: RunOptions) -> Vec<TestResult> {
    let code = [TABLES, objects].concat();
    let rt = CorpusRuntime::try_run_suites_with(
        vec![app("a", &[], code)],
        vec![AppKind::Workspace],
        &[Default::default()],
        &Default::default(),
        None,
        Default::default(),
        &[SuiteRun {
            name: String::new(),
            apps: Some(vec![0]),
            runner: None,
            driver: None,
        }],
        &RunOptions { execute, ..opts },
    )
    .expect("the run starts");
    rt.results().to_vec()
}

/// The values, the loops and the record events.
pub(super) const ALL: CaptureConfig = CaptureConfig {
    values: true,
    loops: true,
    events: true,
};

/// A codeunit `Sender` whose `OnRun` has the variables `vars` and the statements `body`, each line of `body` on its own line.
pub(super) fn sender(vars: &str, body: &str) -> String {
    format!("codeunit 50200 Sender\n{{\n    trigger OnRun()\n    var {vars}\n    begin\n{body}\n    end;\n}}\n")
}

/// The result of the `OnRun` of `Sender` in `objects`.
pub(super) fn run_on_run(objects: &str) -> TestResult {
    let mut r = run_all(objects, true, RunOptions::default());
    assert_eq!(r.len(), 1, "{r:?}");
    r.remove(0)
}

/// The result of the test `name` of the test codeunits in `objects`.
fn run_test(objects: &str, name: &str, opts: RunOptions) -> TestResult {
    let r = run_all(objects, false, opts);
    let found = r.iter().find(|t| t.test == name).cloned();
    found.unwrap_or_else(|| panic!("no test {name}: {r:?}"))
}

pub(super) fn events_of(r: &TestResult) -> &RecordEvents {
    let c = r.captured.as_ref().expect("a capture");
    c.events.as_ref().expect("record events")
}

fn write_line(w: &WriteEvent) -> String {
    let key: Vec<String> = w.key.iter().map(|k| format!("{:?}", k.value)).collect();
    let failed = if w.ok { "" } else { " failed" };
    format!("{:?} {}[{}]{failed}", w.operation, w.table_name, key.join(","))
}

/// `Commit Statement`, `Rollback AssertError undone=[0, 2]`; ` incomplete` when the cap dropped some of the undone writes.
fn end_line(t: &TxEndEvent) -> String {
    let mut s = format!("{:?} {:?}", t.operation, t.by);
    if t.operation == TxEndOp::Rollback || !t.undone.is_empty() {
        s += &format!(" undone={:?}", t.undone);
    }
    if t.undone_incomplete {
        s += " incomplete";
    }
    s
}

/// The writes and the transaction ends of a test in the order of `seq`, each with its `seq`: `0 Insert Box[Int(1)]`.
fn timeline(r: &TestResult) -> Vec<String> {
    let e = events_of(r);
    let mut all: Vec<(u32, String)> = e.writes.iter().map(|w| (w.seq, write_line(w))).collect();
    all.extend(e.ends.iter().map(|t| (t.seq, end_line(t))));
    all.sort_by_key(|(seq, _)| *seq);
    all.into_iter().map(|(seq, l)| format!("{seq} {l}")).collect()
}

/// The line of the one line of `objects` that holds `needle`, as the run numbers the lines of the app's file.
pub(super) fn line_in(objects: &str, needle: &str) -> u32 {
    let code = [TABLES, objects].concat();
    let hits: Vec<usize> = (code.lines().enumerate())
        .filter(|(_, l)| l.contains(needle))
        .map(|(i, _)| i + 1)
        .collect();
    assert_eq!(hits.len(), 1, "{needle}");
    hits[0] as u32
}

/// The line of the statement of the transaction end `t`.
fn line_of(r: &TestResult, t: &TxEndEvent) -> u32 {
    let c = r.captured.as_ref().expect("a capture");
    c.locations[&t.statement.expect("a statement")].line
}

/// corpus pin: al-language/record/TestTransactionModelAutoRollback.al:148 (Test06): a `Commit()` is a commit, the row
/// survives a later rollback. The event comes after the write and has the `Commit()` statement.
#[test]
fn a_commit_statement_is_a_commit_after_the_write() {
    let objects = sender(
        "B: Record Box;",
        "        B.Id := 1;\n        B.Insert();\n        Commit();",
    );
    let r = run_on_run(&objects);
    assert_eq!(r.outcome, Outcome::Pass);
    assert_eq!(timeline(&r), ["0 Insert Box[Int(1)]", "1 Commit Statement"]);
    let commit = &events_of(&r).ends[0];
    assert_eq!(line_of(&r, commit), line_in(&objects, "Commit();"));
    assert_eq!(commit.scope.as_deref(), Some("OnRun"));
}

/// corpus pins: al-language/errors/TestAssertErrorRollback.al:36 (a write before the asserterror) and :198 (writes inside its
/// body) are rolled back. The rollback lists both and has the `asserterror` statement, not the `Error` inside it.
#[test]
fn an_asserterror_rollback_lists_the_writes_it_undid_and_has_the_asserterror_statement() {
    let objects = sender(
        "B: Record Box;",
        "        B.Id := 1;\n        B.Insert();\n        asserterror begin\n            B.Id := 2;\n            B.Insert();\n            Error('undone');\n        end;",
    );
    let r = run_on_run(&objects);
    assert_eq!(r.outcome, Outcome::Pass);
    assert_eq!(
        timeline(&r),
        [
            "0 Insert Box[Int(1)]",
            "1 Insert Box[Int(2)]",
            "2 Rollback AssertError undone=[0, 1]",
        ]
    );
    let rollback = &events_of(&r).ends[0];
    assert_eq!(line_of(&r, rollback), line_in(&objects, "asserterror begin"));
}

/// A temporary record's rows are not in the session's store (`Session::rows_in_session_store`), which is what a rollback
/// undoes: its write is no part of the list. Corpus pin of the rollback: al-language/errors/TestAssertErrorRollback.al:36.
#[test]
fn a_rollback_does_not_list_a_write_of_a_temporary_record() {
    let objects = sender(
        "B: Record Box; T: Record Box temporary;",
        "        T.Id := 1;\n        T.Insert();\n        B.Id := 2;\n        B.Insert();\n        asserterror Error('undone');",
    );
    let r = run_on_run(&objects);
    assert_eq!(r.outcome, Outcome::Pass);
    assert_eq!(
        timeline(&r),
        [
            "0 Insert Box[Int(1)]",
            "1 Insert Box[Int(2)]",
            "2 Rollback AssertError undone=[1]",
        ]
    );
}

/// corpus pin: al-language/errors/TestAssertErrorRollback.al:72 (asserts :89-90): only the write after the last commit is
/// rolled back.
#[test]
fn a_rollback_after_a_commit_lists_only_the_writes_after_it() {
    let objects = sender(
        "B: Record Box;",
        "        B.Id := 1;\n        B.Insert();\n        Commit();\n        B.Id := 2;\n        B.Insert();\n        asserterror Error('undone');",
    );
    let r = run_on_run(&objects);
    assert_eq!(r.outcome, Outcome::Pass);
    assert_eq!(
        timeline(&r),
        [
            "0 Insert Box[Int(1)]",
            "1 Commit Statement",
            "2 Insert Box[Int(2)]",
            "3 Rollback AssertError undone=[2]",
        ]
    );
}

/// A codeunit `Failer` that inserts and raises, and `Keeper` that inserts and returns.
const RUN_TARGETS: &str = r#"
codeunit 50201 Failer { trigger OnRun() var B: Record Box; begin B.Id := 1; B.Insert(); Error('run fails'); end; }
codeunit 50202 Keeper { trigger OnRun() var B: Record Box; begin B.Id := 2; B.Insert(); end; }
"#;

/// corpus pin: al-language/codeunits/TestCodeunitRunGuard.al:91: a failed guarded run (instance form) rolls back its own
/// write. The rollback has the `Run` statement, and no commit follows.
#[test]
fn a_failed_guarded_run_is_a_rollback_at_the_run() {
    let objects = [
        RUN_TARGETS,
        &sender("F: Codeunit Failer; Ok: Boolean;", "        Ok := F.Run();"),
    ]
    .concat();
    let r = run_on_run(&objects);
    assert_eq!(r.outcome, Outcome::Pass);
    assert_eq!(
        timeline(&r),
        ["0 Insert Box[Int(1)]", "1 Rollback GuardedRun undone=[0]"]
    );
    assert_eq!(line_of(&r, &events_of(&r).ends[0]), line_in(&objects, "Ok := F.Run();"));
}

/// corpus pin: al-language/codeunits/TestCodeunitRunWriteTransaction.al:156: a successful guarded run commits its own
/// transaction, so a later rollback in the caller undoes nothing of it: its list is empty.
#[test]
fn a_successful_guarded_run_is_a_commit_and_a_later_rollback_undoes_nothing_of_it() {
    let objects = [
        RUN_TARGETS,
        &sender(
            "Ok: Boolean;",
            "        Ok := Codeunit.Run(Codeunit::Keeper);\n        asserterror Error('rollback trigger');",
        ),
    ]
    .concat();
    let r = run_on_run(&objects);
    assert_eq!(r.outcome, Outcome::Pass);
    assert_eq!(
        timeline(&r),
        [
            "0 Insert Box[Int(2)]",
            "1 Commit GuardedRun",
            "2 Rollback AssertError undone=[]",
        ]
    );
    let ends = &events_of(&r).ends;
    assert_eq!(
        line_of(&r, &ends[0]),
        line_in(&objects, "Ok := Codeunit.Run(Codeunit::Keeper);")
    );
}

/// corpus pin: al-language/record/TestTransactionModelAutoRollback.al:175 (Test07, asserted :186-187): an ignored `Commit()`
/// commits nothing, so it is no event, and the later asserterror undoes the Insert.
#[test]
fn an_ignored_commit_is_no_event() {
    let objects = r#"
codeunit 50203 "Ignored Commit"
{
    Subtype = Test;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure IgnoredCommit()
    begin
        InsertAndCommit();
        asserterror Error('unrelated');
    end;

    [CommitBehavior(CommitBehavior::Ignore)]
    local procedure InsertAndCommit()
    var B: Record Box;
    begin
        B.Id := 1;
        B.Insert();
        Commit();
    end;
}
"#;
    let r = run_test(objects, "IgnoredCommit", RunOptions::default());
    assert_eq!(r.outcome, Outcome::Pass);
    assert_eq!(
        timeline(&r),
        ["0 Insert Box[Int(1)]", "1 Rollback AssertError undone=[0]"]
    );
}

/// corpus pin: al-language/record/TestTransactionModelAutoRollback.al:120 (Test04): under AutoRollback a `Commit()` raises
/// before it commits; the asserterror around it rolls back. No commit event.
#[test]
fn a_commit_that_raises_is_no_commit_and_its_asserterror_rolls_back() {
    let objects = r#"
codeunit 50204 "Refused Commit"
{
    Subtype = Test;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure RefusedCommit()
    var B: Record Box;
    begin
        B.Id := 1;
        B.Insert();
        asserterror Commit();
    end;
}
"#;
    let r = run_test(objects, "RefusedCommit", RunOptions::default());
    assert_eq!(r.outcome, Outcome::Pass);
    assert_eq!(
        timeline(&r),
        ["0 Insert Box[Int(1)]", "1 Rollback AssertError undone=[0]"]
    );
}

/// `Sender` raises an isolated event; `body` is the body of its one subscriber.
fn isolated_event(body: &str) -> String {
    format!(
        r#"
codeunit 50200 Sender
{{
    trigger OnRun()
    begin
        OnWork();
    end;

    [IntegrationEvent(false, false, true)]
    local procedure OnWork()
    begin
    end;
}}
codeunit 50205 Worker
{{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::Sender, 'OnWork', '', false, false)]
    local procedure DoWork()
    var B: Record Box;
    begin
        {body}
    end;
}}
"#
    )
}

/// corpus pin: al-language/codeunits/TestIsolatedEventSubscriberError.al:47 (asserted :56): the writes of an isolated
/// subscriber that raised are rolled back. The runtime puts back a copy of the store (`dispatch.rs`), not through
/// `rollback_transaction`; the event comes all the same, at the statement that raised the event.
#[test]
fn a_failing_isolated_subscriber_is_a_rollback_of_its_writes() {
    let objects = isolated_event("B.Id := 1; B.Insert(); Error('subscriber fails');");
    let r = run_on_run(&objects);
    assert_eq!(r.outcome, Outcome::Pass);
    assert_eq!(
        timeline(&r),
        ["0 Insert Box[Int(1)]", "1 Rollback IsolatedSubscriber undone=[0]"]
    );
    assert_eq!(line_of(&r, &events_of(&r).ends[0]), line_in(&objects, "OnWork();"));
}

/// Corpus PR 2400 (merged, not pinned yet), TransactionEndShapes.al CommitThenError_RowsAfterTheEvent, through the assumption
/// `isolated-subscriber-commit-kept`: the row an isolated subscriber committed stays, and its error undoes only the write
/// after the Commit.
#[test]
fn a_failing_isolated_subscriber_keeps_what_it_committed() {
    let body = "B.Id := 1; B.Insert(); Commit(); B.Id := 2; B.Insert(); Error('subscriber fails');";
    let objects = isolated_event(body).replacen(
        "begin\n        OnWork();",
        "var Kept: Record Box;\n    begin\n        OnWork(); if not Kept.Get(1) then Error('row 1 is gone'); if Kept.Get(2) then Error('row 2 is there');",
        1,
    );
    let r = run_on_run(&objects);
    assert_eq!(r.outcome, Outcome::Pass);
    assert_eq!(
        timeline(&r),
        [
            "0 Insert Box[Int(1)]",
            "1 Commit Statement",
            "2 Insert Box[Int(2)]",
            "3 Rollback IsolatedSubscriber undone=[2]",
        ]
    );
}

/// corpus pin: al-language/codeunits/TestIsolatedEventSubscriberError.al:60 (asserted :69-71): an isolated subscriber that
/// returns keeps its write: its own transaction commits.
#[test]
fn a_succeeding_isolated_subscriber_is_a_commit() {
    let r = run_on_run(&isolated_event("B.Id := 2; B.Insert();"));
    assert_eq!(r.outcome, Outcome::Pass);
    assert_eq!(timeline(&r), ["0 Insert Box[Int(2)]", "1 Commit IsolatedEvent"]);
}

/// corpus pin: al-language/record/TestTxModelReportRun.al:253 (Test12): a report with a request page that raises in its
/// world commits nothing (the corpus writes in `OnAfterGetRecord` of an Integer data item; this run has no Integer table, so
/// `OnPreReport` writes, inside the same world); the asserterror around the run rolls back after it. Both rollbacks happen, so both are events;
/// the second undoes nothing new (maintainer, issue 10894, answer 6).
#[test]
fn a_report_that_raises_under_asserterror_is_two_rollbacks() {
    let objects = r#"
report 50200 "Box Marker"
{
    ProcessingOnly = true;
    dataset { dataitem(Loop; Box) { } }
    trigger OnPreReport()
    var B: Record Box;
    begin
        B.Id := 1;
        B.Insert();
        Error('report fails');
    end;
    requestpage
    {
        layout { area(Content) { group(Options) { field(Echo; Echo) { ApplicationArea = All; } } } }
    }
    var Echo: Text;
}
codeunit 50206 "Report Tests"
{
    Subtype = Test;

    [Test]
    [HandlerFunctions('OkHandler')]
    procedure FailingReport()
    var Marker: Report "Box Marker";
    begin
        asserterror
            Marker.Run();
    end;

    [RequestPageHandler]
    procedure OkHandler(var RP: TestRequestPage "Box Marker")
    begin
        RP.OK().Invoke();
    end;
}
"#;
    let r = run_test(objects, "FailingReport", RunOptions::default());
    assert_eq!(r.outcome, Outcome::Pass);
    assert_eq!(
        timeline(&r),
        [
            "0 Insert Box[Int(1)]",
            "1 Rollback Run undone=[0]",
            "2 Rollback AssertError undone=[]",
        ]
    );
    let ends = &events_of(&r).ends;
    assert_eq!(line_of(&r, &ends[0]), line_in(objects, "Marker.Run();"));
    assert_eq!(line_of(&r, &ends[1]), line_in(objects, "asserterror"));
}

/// corpus pin: al-language/xmlports/import/XpTImportBasic.al:587: a guarded run whose duplicate Insert was deferred fails at
/// its own commit and rolls back. The rollback is its own kind (`RollbackBy::FailedCommit`), not that of a report, and
/// lists the run's write that had reached the store; the deferred Insert never did.
#[test]
fn a_guarded_run_that_fails_at_its_commit_is_a_failed_commit_rollback() {
    let objects = [
        "codeunit 50207 Doubler { trigger OnRun() var B: Record Box; begin B.Id := 2; B.Insert(); B.Id := 1; B.Insert(); end; }\n",
        &sender(
            "B: Record Box; Ok: Boolean;",
            "        B.Id := 1;\n        B.Insert();\n        Commit();\n        Ok := Codeunit.Run(Codeunit::Doubler);",
        ),
    ]
    .concat();
    let r = run_on_run(&objects);
    assert_eq!(r.outcome, Outcome::Pass);
    assert_eq!(
        timeline(&r),
        [
            "0 Insert Box[Int(1)]",
            "1 Commit Statement",
            "2 Insert Box[Int(2)]",
            "3 Insert Box[Int(1)] failed",
            "4 Rollback FailedCommit undone=[2]",
        ]
    );
}

/// corpus pin: al-language-trywrite-allowed/TryWriteAllowed.al:115: with writes in tries allowed, an error after the write
/// makes the TryFunction return false and the write stays. A TryFunction never ends a transaction, so there is no event.
#[test]
fn a_try_function_is_no_transaction_end() {
    let objects = r#"
codeunit 50200 Sender
{
    trigger OnRun()
    begin
        if not TryInsert() then;
    end;

    [TryFunction]
    local procedure TryInsert()
    var B: Record Box;
    begin
        B.Id := 1;
        B.Insert();
        Error('after the write');
    end;
}
"#;
    let opts = RunOptions {
        allow_write_in_try_functions: true,
        ..RunOptions::default()
    };
    let mut r = run_all(objects, true, opts);
    let r = r.remove(0);
    assert_eq!(r.outcome, Outcome::Pass);
    assert_eq!(timeline(&r), ["0 Insert Box[Int(1)]"]);
}

/// The runner's own ends are not reported: the commit after a passing `OnRun` and the rollback after a failing one. Their
/// rule: corpus codeunits/TestWriteTxTestBoundary.al:26 (cited at al-testrun runtime/run.rs:1280).
#[test]
fn the_runners_commit_or_rollback_at_the_end_is_no_event() {
    let passing = run_on_run(&sender("B: Record Box;", "        B.Id := 1;\n        B.Insert();"));
    assert_eq!(passing.outcome, Outcome::Pass);
    assert_eq!(timeline(&passing), ["0 Insert Box[Int(1)]"]);
    let failing = run_on_run(&sender(
        "B: Record Box;",
        "        B.Id := 1;\n        B.Insert();\n        Error('the test fails');",
    ));
    assert!(matches!(failing.outcome, Outcome::Fail(_)), "{:?}", failing.outcome);
    assert_eq!(timeline(&failing), ["0 Insert Box[Int(1)]"]);
}

/// The rollback at the end of an AutoRollback test (corpus al-language/record/TestTransactionModelAutoRollback.al:54, Test01)
/// and the restore of `TestIsolation = Function`, which undoes the test's commits too
/// (corpus al-language-isolation-probe/src/IsolProbeCommit.Codeunit.al:37), are not reported; the test's own `Commit()` is.
#[test]
fn the_end_of_an_auto_rollback_test_and_a_function_restore_are_no_events() {
    let objects = r#"
codeunit 50208 "Runner Ends"
{
    Subtype = Test;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure RolledBackByTheRunner()
    var B: Record Box;
    begin
        B.Id := 1;
        B.Insert();
    end;

    [Test]
    procedure CommitsUnderFunction()
    var B: Record Box;
    begin
        B.Id := 2;
        B.Insert();
        Commit();
    end;
}
"#;
    let r = run_test(objects, "RolledBackByTheRunner", RunOptions::default());
    assert_eq!(r.outcome, Outcome::Pass);
    assert_eq!(timeline(&r), ["0 Insert Box[Int(1)]"]);
    let function = RunOptions {
        isolation: Some(TestIsolation::Function),
        ..RunOptions::default()
    };
    let r = run_test(objects, "CommitsUnderFunction", function);
    assert_eq!(r.outcome, Outcome::Pass);
    assert_eq!(timeline(&r), ["0 Insert Box[Int(2)]", "1 Commit Statement"]);
}

/// A background session's own commit is not reported (maintainer, issue 10894, answer 7); the guarded run that starts it is.
/// The session runs and its committed row is seen: corpus:"LT SD Isol StartSession"/S2_StartSessionInATest, under a
/// Disabled runner (al-testrun tests/suite/runner_isolation.rs).
#[test]
fn a_background_sessions_commit_is_no_event() {
    let objects = r#"
codeunit 50209 "Session Writer" { trigger OnRun() var B: Record Box; begin B.Id := 1; if B.Insert() then; end; }
codeunit 50210 Starter
{
    var Id: Integer;
    trigger OnRun() begin Session.StartSession(Id, Codeunit::"Session Writer"); end;
}
codeunit 50211 "Session Tests"
{
    Subtype = Test;

    [Test]
    procedure StartsASession()
    var S: Codeunit Starter;
    begin
        if not S.Run() then Error('%1', GetLastErrorText());
    end;
}
"#;
    let disabled = RunOptions {
        isolation: Some(TestIsolation::Disabled),
        ..RunOptions::default()
    };
    let r = run_test(objects, "StartsASession", disabled);
    assert_eq!(r.outcome, Outcome::Pass);
    assert_eq!(timeline(&r), ["0 Insert Box[Int(1)]", "1 Commit GuardedRun"]);
    assert_eq!(
        line_of(&r, &events_of(&r).ends[0]),
        line_in(objects, "if not S.Run() then")
    );
}

/// Past `MAX_RECORD_EVENTS` writes are dropped and `seq` counts on. A rollback after that still comes, lists the writes the
/// line has and says that its list is incomplete (maintainer, issue 10894, answer 4). The ends have a bound of their
/// own (maintainer, issue 10894, the bound: proposal (a)), so only the writes are marked as missing, and the kept
/// end's `seq` comes after that of every kept write: a dropped write still uses up its `seq`.
#[test]
fn a_rollback_after_the_cap_says_its_list_is_incomplete() {
    let body = format!(
        "        for i := 1 to {} do begin\n            B.Id := i;\n            B.Insert();\n        end;\n        asserterror Error('undone');",
        MAX_RECORD_EVENTS + 1
    );
    let r = run_on_run(&sender("B: Record Box; i: Integer;", &body));
    assert_eq!(r.outcome, Outcome::Pass);
    let e = events_of(&r);
    assert!(e.truncated && e.writes.len() == MAX_RECORD_EVENTS);
    assert!(!e.ends_truncated);
    assert_eq!(e.ends.len(), 1, "{:?}", e.ends);
    let rollback = &e.ends[0];
    assert_eq!(
        (rollback.operation, rollback.by),
        (TxEndOp::Rollback, TxEndBy::AssertError)
    );
    assert_eq!(rollback.seq, MAX_RECORD_EVENTS as u32 + 1);
    assert!(e.writes.iter().all(|w| w.seq < rollback.seq));
    assert!(rollback.undone_incomplete);
    let kept: Vec<u32> = e.writes.iter().map(|w| w.seq).collect();
    assert_eq!(rollback.undone, kept);
}

/// More ends than `MAX_RECORD_EVENTS`: the ends past their own bound are dropped, and the events say that transaction
/// ends are missing, apart from the writes, so a client does not read "no more ends" as "nothing was rolled back"
/// (maintainer, issue 10894, the bound). A dropped end still uses up its `seq`. Each `Commit()` is a commit: corpus pin
/// al-language/record/TestTransactionModelAutoRollback.al:148 (Test06).
#[test]
fn ends_past_their_bound_are_dropped_and_said_to_be_missing() {
    let body = format!(
        "        for i := 1 to {} do\n            Commit();\n        B.Id := 1;\n        B.Insert();",
        MAX_RECORD_EVENTS + 1
    );
    let r = run_on_run(&sender("B: Record Box; i: Integer;", &body));
    assert_eq!(r.outcome, Outcome::Pass);
    let e = events_of(&r);
    assert!(e.ends_truncated && e.ends.len() == MAX_RECORD_EVENTS);
    assert!(!e.truncated && e.writes.len() == 1);
    assert_eq!(e.writes[0].seq, MAX_RECORD_EVENTS as u32 + 1);
}

/// Without the flag there is nothing; with it, the ends are in the one count with the values and messages.
#[test]
fn transaction_ends_share_the_one_count() {
    let objects = sender(
        "B: Record Box;",
        "        B.Id := 1;\n        B.Insert();\n        Message('one');\n        Commit();\n        Message('two');",
    );
    let all = RunOptions {
        capture: ALL,
        ..RunOptions::default()
    };
    let results = run_capturing(&objects, true, all);
    let r = &results[0];
    assert_eq!(r.outcome, Outcome::Pass);
    let e = events_of(r);
    let mut seqs: Vec<u32> = e.writes.iter().map(|w| w.seq).collect();
    seqs.extend(e.ends.iter().map(|t| t.seq));
    seqs.extend(&e.value_seq);
    seqs.extend(&e.message_seq);
    seqs.sort_unstable();
    assert_eq!(seqs, (0..seqs.len() as u32).collect::<Vec<_>>());
    // The commit comes between the two messages.
    assert!(
        e.message_seq[0] < e.ends[0].seq && e.ends[0].seq < e.message_seq[1],
        "{e:?}"
    );
}

/// corpus pin: al-language/events/binding-senders/DbtEvents.al:897 (`Error_AfterInsert`, asserted :916): an Insert whose
/// `OnAfterInsertEvent` subscriber raises is rolled back by the asserterror around it (count 0). The row reached the
/// store before the subscriber raised, so the write is `ok: false` and the rollback lists it all the same.
#[test]
fn a_rollback_lists_a_failed_write_whose_row_reached_the_store() {
    let objects = [
        "codeunit 50212 \"After Insert Fails\"\n{\n    [EventSubscriber(ObjectType::Table, Database::Box, 'OnAfterInsertEvent', '', false, false)]\n    local procedure Fail(var Rec: Record Box; RunTrigger: Boolean)\n    begin\n        Error('after insert fails');\n    end;\n}\n",
        &sender("B: Record Box;", "        B.Id := 1;\n        asserterror B.Insert(true);"),
    ]
    .concat();
    let r = run_on_run(&objects);
    assert_eq!(r.outcome, Outcome::Pass);
    assert_eq!(
        timeline(&r),
        ["0 Insert Box[Int(1)] failed", "1 Rollback AssertError undone=[0]"]
    );
}

/// A table whose OnModify trigger refuses the row with Id 2.
const REFUSING: &str = r#"
table 50201 Refusing
{
    fields { field(1; Id; Integer) { } field(2; Note; Text[20]) { } }
    keys { key(PK; Id) { } }
    trigger OnModify()
    begin
        if Id = 2 then
            Error('modify refused');
    end;
}
"#;

/// A ModifyAll that wrote row 1 and then raised in the trigger of row 2: its row reached the store, so the asserterror's
/// rollback lists it although the call failed. No corpus test pins the rollback of a ModifyAll that raises part way: the
/// nearest pins raise at the first row (al-language/events/binding-senders/DbtEvents.al:711 `ModifyAll_ErrorRollback`,
/// asserted :730; al-language/errors/error-texts/ErTTriggerErrors.al:126). The rollback of every write since the last
/// commit is pinned by al-language/errors/TestAssertErrorRollback.al:154 (two inserts, asserted :169-170).
#[test]
fn a_rollback_lists_a_modify_all_that_raised_part_way() {
    let objects = [
        REFUSING,
        &sender(
            "R: Record Refusing;",
            "        R.Id := 1;\n        R.Insert();\n        R.Id := 2;\n        R.Insert();\n        Commit();\n        asserterror R.ModifyAll(Note, 'x', true);",
        ),
    ]
    .concat();
    let r = run_on_run(&objects);
    assert_eq!(r.outcome, Outcome::Pass);
    assert_eq!(
        timeline(&r),
        [
            "0 Insert Refusing[Int(1)]",
            "1 Insert Refusing[Int(2)]",
            "2 Commit Statement",
            "3 ModifyAll Refusing[] failed",
            "4 Rollback AssertError undone=[3]",
        ]
    );
    // `writes` holds only the writes; the commit at seq 2 is in the ends, so the ModifyAll is found by its seq.
    let rows = events_of(&r).writes.iter().find(|w| w.seq == 3).map(|w| w.rows);
    assert_eq!(rows, Some(Some(1)));
}

/// A table whose OnModify and OnDelete triggers commit at the row with Id 2 and refuse the row with Id 3.
const COMMITTING: &str = r#"
table 50202 Committing
{
    fields { field(1; Id; Integer) { } field(2; Note; Text[20]) { } }
    keys { key(PK; Id) { } }
    trigger OnModify()
    begin
        if Id = 2 then
            Commit();
        if Id = 3 then
            Error('modify refused');
    end;
    trigger OnDelete()
    begin
        if Id = 2 then
            Commit();
        if Id = 3 then
            Error('delete refused');
    end;
}
"#;

/// The `OnRun` of `Sender` with rows 1 to 3 of `Committing`, a commit, and then `asserterror R.<bulk>;`.
fn bulk_over_a_commit(bulk: &str) -> TestResult {
    let body = format!(
        "        for i := 1 to 3 do begin\n            R.Id := i;\n            R.Insert();\n        end;\n        Commit();\n        asserterror R.{bulk};"
    );
    run_on_run(&[COMMITTING, &sender("R: Record Committing; i: Integer;", &body)].concat())
}

/// A ModifyAll whose rows reach the store on both sides of a commit in its trigger: the commit ends the transaction
/// of row 1, row 2 reaches the store after it, and the asserterror's rollback undoes row 2, so it lists the ModifyAll
/// again. A commit moves the rollback's boundary: corpus pin al-language/errors/TestAssertErrorRollback.al:72 (asserts
/// :89-90). No corpus test pins a commit inside the trigger of a bulk write; the nearest pins of a ModifyAll that raises
/// in its trigger raise at the first row (al-language/events/binding-senders/DbtEvents.al:711, asserted :730;
/// al-language/errors/error-texts/ErTTriggerErrors.al:126).
#[test]
fn a_rollback_lists_a_modify_all_again_after_a_commit_in_its_trigger() {
    let r = bulk_over_a_commit("ModifyAll(Note, 'x', true)");
    assert_eq!(r.outcome, Outcome::Pass);
    assert_eq!(
        timeline(&r),
        [
            "0 Insert Committing[Int(1)]",
            "1 Insert Committing[Int(2)]",
            "2 Insert Committing[Int(3)]",
            "3 Commit Statement",
            "4 ModifyAll Committing[] failed",
            "5 Commit Statement",
            "6 Rollback AssertError undone=[4]",
        ]
    );
}

/// The DeleteAll form of `a_rollback_lists_a_modify_all_again_after_a_commit_in_its_trigger`, with the same pins.
#[test]
fn a_rollback_lists_a_delete_all_again_after_a_commit_in_its_trigger() {
    let r = bulk_over_a_commit("DeleteAll(true)");
    assert_eq!(r.outcome, Outcome::Pass);
    assert_eq!(
        timeline(&r),
        [
            "0 Insert Committing[Int(1)]",
            "1 Insert Committing[Int(2)]",
            "2 Insert Committing[Int(3)]",
            "3 Commit Statement",
            "4 DeleteAll Committing[] failed",
            "5 Commit Statement",
            "6 Rollback AssertError undone=[4]",
        ]
    );
}

/// The ModifyAll of `a_rollback_lists_a_modify_all_again_after_a_commit_in_its_trigger` after the bound dropped its
/// event: the rollback after the commit in its trigger undid a dropped write, so it says its list is incomplete
/// (maintainer, issue 10894, answer 4). Same pins.
#[test]
fn a_rollback_after_a_commit_in_a_dropped_bulk_write_says_its_list_is_incomplete() {
    let body = format!(
        "        for i := 1 to 3 do begin\n            R.Id := i;\n            R.Insert();\n        end;\n        Commit();\n        for i := 1 to {} do begin\n            B.Id := i;\n            B.Insert();\n        end;\n        asserterror R.ModifyAll(Note, 'x', true);",
        MAX_RECORD_EVENTS
    );
    let objects = [
        COMMITTING,
        &sender("R: Record Committing; B: Record Box; i: Integer;", &body),
    ]
    .concat();
    let r = run_on_run(&objects);
    assert_eq!(r.outcome, Outcome::Pass);
    let e = events_of(&r);
    assert!(e.truncated && !e.ends_truncated);
    let ops: Vec<(TxEndOp, TxEndBy)> = e.ends.iter().map(|t| (t.operation, t.by)).collect();
    assert_eq!(
        ops,
        [
            (TxEndOp::Commit, TxEndBy::Statement),
            (TxEndOp::Commit, TxEndBy::Statement),
            (TxEndOp::Rollback, TxEndBy::AssertError),
        ]
    );
    let rollback = &e.ends[2];
    assert_eq!(rollback.undone, Vec::<u32>::new());
    assert!(rollback.undone_incomplete);
}

/// A table whose OnModify trigger inserts a `Box` row with its own Id.
const LOGGING: &str = r#"
table 50203 Logging
{
    fields { field(1; Id; Integer) { } field(2; Note; Text[20]) { } }
    keys { key(PK; Id) { } }
    trigger OnModify()
    var
        B: Record Box;
    begin
        B.Id := Id;
        B.Insert();
    end;
}
"#;

/// `undone` is in `seq` order: the ModifyAll takes its `seq` when the call starts, and the Insert of its trigger reaches
/// the store before the ModifyAll's own row does. corpus pin of the rollback of every write since the last commit:
/// al-language/errors/TestAssertErrorRollback.al:72 (asserts :89-90).
#[test]
fn a_rollback_lists_its_writes_in_seq_order() {
    let objects = [
        LOGGING,
        &sender(
            "L: Record Logging;",
            "        L.Id := 1;\n        L.Insert();\n        Commit();\n        asserterror begin\n            L.ModifyAll(Note, 'x', true);\n            Error('undone');\n        end;",
        ),
    ]
    .concat();
    let r = run_on_run(&objects);
    assert_eq!(r.outcome, Outcome::Pass);
    assert_eq!(
        timeline(&r),
        [
            "0 Insert Logging[Int(1)]",
            "1 Commit Statement",
            "2 ModifyAll Logging[]",
            "3 Insert Box[Int(1)]",
            "4 Rollback AssertError undone=[2, 3]",
        ]
    );
}

/// The loop an error left inside an asserterror ends there (an error went through it), before the rollback: the rollback
/// has the `asserterror` as its statement and no loop or pass of the loop inside it, and the loop is `Unfinished`, not
/// ended later with the routine. Corpus pin of the rollback: al-language/errors/TestAssertErrorRollback.al:198 (writes
/// inside the asserterror body).
#[test]
fn an_asserterror_rollback_has_no_loop_of_its_body() {
    let objects = sender(
        "B: Record Box; i: Integer;",
        "        asserterror begin\n            for i := 1 to 3 do begin\n                B.Id := i;\n                B.Insert();\n                Error('undone');\n            end;\n        end;",
    );
    let opts = RunOptions {
        capture: ALL,
        ..RunOptions::default()
    };
    let mut results = run_capturing(&objects, true, opts);
    let r = results.remove(0);
    assert_eq!(r.outcome, Outcome::Pass);
    let rollback = &events_of(&r).ends[0];
    assert_eq!(line_of(&r, rollback), line_in(&objects, "asserterror begin"));
    assert_eq!((rollback.loop_id, rollback.iteration), (None, None));
    let loops = &r.captured.as_ref().expect("a capture").captured.loops;
    assert_eq!(loops.len(), 1, "{loops:?}");
    assert_eq!(loops[0].closed_by, ClosedBy::Unfinished);
}
