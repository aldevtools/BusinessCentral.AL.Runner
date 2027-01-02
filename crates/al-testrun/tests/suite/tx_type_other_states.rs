//! `Database.CurrentTransactionType` where no pinned corpus case reads it (session-system/transaction-type/TxTypeOtherStates.al of
//! corpus pull request 2891, al-runner issue 10765): the type of the tests under TransactionModel None, also when the test runner
//! skips one, the type after a later run of a report without a TransactionType, and the error code of a Commit that AutoRollback
//! refuses in a Message and a Confirm handler.

use al_sema::workspace::AppSource;
use al_testrun::Outcome;
use al_testrun::runtime::{CorpusRuntime, RunOptions, SuiteRun, TestRunner};

const SRC: &str = r#"
table 130450 "Test Method Line"
{
    fields
    {
        field(1; "Test Suite"; Code[10]) { }
        field(2; "Line No."; Integer) { AutoIncrement = true; }
        field(3; "Line Type"; Option) { OptionMembers = "Codeunit","Function"; }
        field(4; "Test Codeunit"; Integer) { }
        field(5; Name; Text[128]) { }
        field(6; "Function"; Text[128]) { }
        field(7; Run; Boolean) { }
        field(8; Result; Option) { OptionMembers = " ",Failure,Success,Skipped; }
        field(10; "Start Time"; DateTime) { }
        field(11; "Finish Time"; DateTime) { }
        field(12; Level; Integer) { }
    }
    keys { key(PK; "Test Suite", "Line No.") { } }
}
table 130451 "AL Test Suite"
{
    fields { field(1; Name; Code[10]) { } field(8; "Test Runner Id"; Integer) { } }
    keys { key(PK; Name) { } }
}
codeunit 130456 "Test Suite Mgt."
{
    procedure RunNextTest(var TestMethodLine: Record "Test Method Line"): Boolean
    var
        Suite: Record "AL Test Suite";
    begin
        Suite.Get(TestMethodLine."Test Suite");
        TestMethodLine.Reset();
        TestMethodLine.SetRange("Test Suite", Suite.Name);
        TestMethodLine.SetRange("Line Type", TestMethodLine."Line Type"::Codeunit);
        if not TestMethodLine.FindFirst() then
            exit(false);
        Codeunit.Run(Suite."Test Runner Id", TestMethodLine);
        exit(true);
    end;
}
codeunit 50810 "Skipping Runner"
{
    Subtype = TestRunner;
    TableNo = "Test Method Line";
    trigger OnRun()
    begin
        Codeunit.Run(Rec."Test Codeunit");
    end;
    trigger OnBeforeTestRun(CodeunitId: Integer; CodeunitName: Text; FunctionName: Text; FunctionTestPermissions: TestPermissions): Boolean
    begin
        exit(FunctionName <> 'Skip_b_None');
    end;
}
report 50800 "Plain Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;
}
report 50801 "Other Plain Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;
}
report 50803 "Early Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;
}
report 50804 "Storage Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    trigger OnPreReport()
    begin
        IsolatedStorage.Set('R8', '1');
    end;
}
report 50802 "Reading Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    dataset { dataitem(Line; "Test Method Line") { } }
}
codeunit 50800 "Check"
{
    procedure TypeIs(Expected: Text)
    begin
        if Format(CurrentTransactionType()) <> Expected then
            Error('type %1, expected %2', CurrentTransactionType(), Expected);
    end;

    procedure SetBack()
    begin
        Commit();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
    end;
}
codeunit 50811 "None Tests"
{
    Subtype = Test;
    var
        Check: Codeunit "Check";

    [Test]
    procedure First() begin end;

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure None_a_SetsUpdate()
    begin
        CurrentTransactionType(TransactionType::Update);
    end;
    [Test]
    procedure None_b_StartsAtUpdateNoLocks()
    begin
        Check.TypeIs('UpdateNoLocks');
        CurrentTransactionType(TransactionType::Browse);
    end;
    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure None_c_StartsAtTheUpdateOfA()
    begin
        Check.TypeIs('Update');
        CurrentTransactionType(TransactionType::UpdateNoLocks);
    end;
    [Test]
    procedure None_d_StartsAtUpdateNoLocks()
    begin
        Check.TypeIs('UpdateNoLocks');
    end;

    [Test]
    procedure Skip_a_SetsBrowse()
    begin
        CurrentTransactionType(TransactionType::Browse);
    end;
    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure Skip_b_None() begin end;
    [Test]
    procedure Skip_c_StartsAtBrowse()
    begin
        Check.TypeIs('Browse');
        Check.SetBack();
    end;
    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure Skip_d_StartsAtUpdateNoLocks()
    begin
        Check.TypeIs('UpdateNoLocks');
    end;
}
codeunit 50814 "Next Tests"
{
    Subtype = Test;
    var
        Check: Codeunit "Check";

    [Test]
    procedure N1_CommitThenSet()
    begin
        Commit();
        CurrentTransactionType(TransactionType::Browse);
    end;
    [Test]
    procedure N2_AfterTheCellThenOnlyCommits()
    begin
        Check.TypeIs('Browse');
        Commit();
    end;
    [Test]
    procedure N3_AfterACarriedTypeACommitKept()
    begin
        Check.TypeIs('Browse');
        CurrentTransactionType(TransactionType::Update);
    end;
    [Test]
    procedure N4_AfterASetWithoutACommit()
    begin
        Check.TypeIs('Update');
        Check.SetBack();
    end;
}
codeunit 50812 "Report Tests"
{
    Subtype = Test;
    var
        Check: Codeunit "Check";

    [Test]
    procedure R1_First()
    var
        Plain: Report "Plain Report";
        Reading: Report "Reading Report";
        Early: Report "Early Report";
    begin
        Early.Run();
        RunAtUpdate(Plain);
        Check.TypeIs('Update');
        Check.SetBack();
        Reading.Run();
    end;
    [Test]
    procedure R2_Later()
    var
        Plain: Report "Plain Report";
    begin
        Commit();
        CurrentTransactionType(TransactionType::Update);
        Plain.Run();
        Check.TypeIs('UpdateNoLocks');
        CurrentTransactionType(TransactionType::UpdateNoLocks);
    end;
    [Test]
    procedure R3_LaterStatic()
    begin
        Commit();
        CurrentTransactionType(TransactionType::Browse);
        Report.Run(Report::"Plain Report");
        Check.TypeIs('UpdateNoLocks');
        CurrentTransactionType(TransactionType::UpdateNoLocks);
    end;
    [Test]
    procedure R4_LaterButFirstOfThatReport()
    var
        Other: Report "Other Plain Report";
    begin
        Commit();
        CurrentTransactionType(TransactionType::Update);
        Other.Run();
        Check.TypeIs('Update');
        Check.SetBack();
    end;
    [Test]
    procedure R5_LaterAfterARead()
    var
        Plain: Report "Plain Report";
        Line: Record "Test Method Line";
    begin
        Commit();
        CurrentTransactionType(TransactionType::Update);
        if Line.FindFirst() then;
        Plain.Run();
        Check.TypeIs('Update');
        Check.SetBack();
    end;
    [Test]
    procedure R6_LaterThatReads()
    var
        Reading: Report "Reading Report";
    begin
        Commit();
        CurrentTransactionType(TransactionType::Update);
        Reading.Run();
        Check.TypeIs('Update');
        Check.SetBack();
    end;
    [Test]
    procedure R7_LaterAfterOneWithoutACommit()
    var
        Early: Report "Early Report";
    begin
        Commit();
        CurrentTransactionType(TransactionType::Update);
        Early.Run();
        Check.TypeIs('Update');
        Check.SetBack();
    end;
    [Test]
    procedure R8_EarlierThatWritesTheStorage()
    var
        Storing: Report "Storage Report";
    begin
        Commit();
        Storing.Run();
    end;
    [Test]
    procedure R9_LaterThatWritesTheStorage()
    var
        Storing: Report "Storage Report";
    begin
        Commit();
        CurrentTransactionType(TransactionType::Update);
        Storing.Run();
        Check.TypeIs('Update');
        Check.SetBack();
    end;
    local procedure RunAtUpdate(var Plain: Report "Plain Report")
    begin
        Commit();
        CurrentTransactionType(TransactionType::Update);
        Plain.Run();
    end;
}
codeunit 50813 "Handler Tests"
{
    Subtype = Test;

    [Test]
    [HandlerFunctions('CommitInMessage')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure H1_Message()
    begin
        asserterror Message('x');
        CodeIs('TestExplicitCommitNotAllowed');
    end;
    [Test]
    [HandlerFunctions('CommitInConfirm')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure H2_Confirm()
    begin
        asserterror if Confirm('x') then;
        CodeIs('TestExplicitCommitNotAllowed');
    end;
    local procedure CodeIs(Expected: Text)
    begin
        if GetLastErrorCode() <> Expected then
            Error('code %1, expected %2', GetLastErrorCode(), Expected);
    end;
    [MessageHandler]
    procedure CommitInMessage(Message: Text[1024])
    begin
        Commit();
    end;
    [ConfirmHandler]
    procedure CommitInConfirm(Question: Text[1024]; var Reply: Boolean)
    begin
        Commit();
    end;
}
"#;

const CARRIES: &str = "transaction-type-carries-to-next-test";
const RESETS: &str = "plain-report-resets-transaction-type";
const CODE: &str = "autorollback-commit-error-code";

/// The tests of `codeunit` under `test_runner`: each passes, with these marks.
fn passes(codeunit: u32, test_runner: TestRunner, wanted: &[(&str, &[&str])]) {
    let rt = CorpusRuntime::run_suites_with(
        vec![AppSource {
            id: "main".into(),
            name: "main".into(),
            dependencies: vec![],
            files: vec![("main.al".into(), SRC.into())],
        }],
        vec![al_sema::AppKind::Workspace],
        &[],
        &Default::default(),
        None,
        Default::default(),
        &[SuiteRun::everything()],
        &RunOptions {
            test_runner,
            ..RunOptions::default()
        },
    );
    for (name, marks) in wanted {
        let row = (rt.results().iter())
            .find(|t| t.codeunit == codeunit && t.test == *name)
            .unwrap_or_else(|| panic!("{name}: no outcome"));
        assert!(matches!(row.outcome, Outcome::Pass), "{name}: {:?}", row.outcome);
        let got: Vec<&str> = row.assumptions.iter().map(|a| a.info().id).collect();
        assert_eq!(got, *marks, "{name}");
    }
}

#[test]
fn tests_under_model_none_have_a_type_of_their_own() {
    passes(
        50811,
        TestRunner::default(),
        &[
            ("None_b_StartsAtUpdateNoLocks", &[CARRIES]),
            ("None_c_StartsAtTheUpdateOfA", &[CARRIES]),
            // One type for all test methods is UpdateNoLocks here too: as before, without a mark.
            ("None_d_StartsAtUpdateNoLocks", &[]),
        ],
    );
}

#[test]
fn a_skipped_test_under_model_none_leaves_the_types() {
    passes(
        50811,
        TestRunner::Codeunit(50810),
        &[
            ("Skip_c_StartsAtBrowse", &[CARRIES]),
            ("Skip_d_StartsAtUpdateNoLocks", &[]),
        ],
    );
}

#[test]
fn a_later_run_of_a_plain_report_leaves_update_no_locks() {
    passes(
        50812,
        TestRunner::default(),
        &[
            ("R1_First", &[]),
            ("R2_Later", &[RESETS]),
            ("R3_LaterStatic", &[RESETS]),
            ("R4_LaterButFirstOfThatReport", &[]),
            ("R5_LaterAfterARead", &[]),
            ("R6_LaterThatReads", &[]),
            ("R7_LaterAfterOneWithoutACommit", &[]),
            ("R9_LaterThatWritesTheStorage", &[]),
        ],
    );
}

#[test]
fn a_refused_commit_keeps_its_code_in_a_message_or_confirm_handler() {
    passes(
        50813,
        TestRunner::default(),
        &[("H1_Message", &[CODE]), ("H2_Confirm", &[CODE])],
    );
}

#[test]
fn a_carried_type_is_clean_only_after_a_commit_and_a_set() {
    passes(
        50814,
        TestRunner::default(),
        &[
            ("N2_AfterTheCellThenOnlyCommits", &[]),
            ("N3_AfterACarriedTypeACommitKept", &[CARRIES]),
            ("N4_AfterASetWithoutACommit", &[CARRIES]),
        ],
    );
}
