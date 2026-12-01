//! Al-runner issue 6924: a test of a codeunit the run reached never vanishes from the results. A method the test runner
//! codeunit skips (OnBeforeTestRun answers false: BC writes no result row for it, corpus:"LT RP Reader"/P1_FalseFromOnBeforeTestRun)
//! is reported as skipped (`Outcome::Skipped`) with that reason, not as a refusal; any other test without an outcome is reported as not run with
//! an internal-error reason.

use al_sema::workspace::AppSource;
use al_testrun::runtime::{CorpusRuntime, RunOptions, SuiteRun, TestRunner};
use al_testrun::{CaseId, Outcome};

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
        exit(FunctionName <> 'B_Skipped');
    end;
}
codeunit 50811 "Skipped Tests"
{
    Subtype = Test;
    [Test]
    procedure A_Passes()
    begin
    end;
    [Test]
    procedure B_Skipped()
    begin
        Error('B ran');
    end;
    [Test]
    procedure C_Passes()
    begin
    end;
}
"#;

fn run() -> CorpusRuntime {
    CorpusRuntime::run_suites_with(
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
            test_runner: TestRunner::Codeunit(50810),
            ..RunOptions::default()
        },
    )
}

#[test]
fn a_test_the_runner_skips_is_listed_as_not_run_and_is_not_a_refusal() {
    let rt = run();
    let row = |name: &str| rt.results().iter().find(|t| t.codeunit == 50811 && t.test == name);
    assert!(matches!(row("A_Passes").map(|t| &t.outcome), Some(Outcome::Pass)));
    assert!(matches!(row("C_Passes").map(|t| &t.outcome), Some(Outcome::Pass)));
    let b = row("B_Skipped").expect("the skipped test has a row");
    assert!(
        matches!(&b.outcome, Outcome::Skipped(m) if m.contains("OnBeforeTestRun")),
        "{:?}",
        b.outcome
    );
    assert!(!b.skipped_by_option && !b.is_refusal());
    let id = CaseId {
        codeunit: 50811,
        name: "B_Skipped".into(),
    };
    assert!(matches!(rt.first_outcome(&id), Outcome::Skipped(_)));
}
