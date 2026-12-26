//! Al-runner issue 6924: a test of a codeunit the run reached never vanishes from the results. A method the test runner
//! codeunit skips (OnBeforeTestRun answers false: neither the body nor OnAfterTestRun runs, corpus:"LT RP Reader"/P1_FalseFromOnBeforeTestRun)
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
codeunit 50812 "Marking Skipping Runner"
{
    Subtype = TestRunner;
    TableNo = "Test Method Line";
    trigger OnRun()
    begin
        Codeunit.Run(Rec."Test Codeunit");
    end;
    trigger OnBeforeTestRun(CodeunitId: Integer; CodeunitName: Text; FunctionName: Text; FunctionTestPermissions: TestPermissions): Boolean
    var
        D: Decimal;
    begin
        if FunctionName <> 'B_Skipped' then
            exit(true);
        D := 79228162514264337593543950335.0;
        exit(false);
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
    run_with(50810)
}

fn run_with(runner: u32) -> CorpusRuntime {
    run_source(SRC, runner)
}

fn run_source(source: &str, runner: u32) -> CorpusRuntime {
    CorpusRuntime::run_suites_with(
        vec![AppSource {
            id: "main".into(),
            name: "main".into(),
            dependencies: vec![],
            files: vec![("main.al".into(), source.into())],
        }],
        vec![al_sema::AppKind::Workspace],
        &[],
        &Default::default(),
        None,
        Default::default(),
        &[SuiteRun::everything()],
        &RunOptions {
            test_runner: TestRunner::Codeunit(runner),
            ..RunOptions::default()
        },
    )
}

#[test]
fn a_test_the_runner_skips_is_listed_as_skipped_and_is_not_a_refusal() {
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

/// The skip decision ran through an assumption (here `decimal-limit-rounds-down`, in the runner's OnBeforeTestRun): the
/// Skipped row keeps its mark, as a pass would, so it is a flagged skip and not a clean one (review of PR 9898, MED-1).
#[test]
fn a_skip_decided_through_an_assumption_keeps_its_mark() {
    let rt = run_with(50812);
    let row = |name: &str| rt.results().iter().find(|t| t.codeunit == 50811 && t.test == name);
    let b = row("B_Skipped").expect("the skipped test has a row");
    assert!(matches!(&b.outcome, Outcome::Skipped(_)), "{:?}", b.outcome);
    assert!(
        b.assumptions.iter().any(|a| a.info().id == "decimal-limit-rounds-down"),
        "{:?}",
        b.assumptions
    );
    let a = row("A_Passes").expect("a row");
    assert!(a.assumptions.is_empty(), "{:?}", a.assumptions);
}

/// A codeunit whose every method the runner skips still has its impact trace: the workspace object its OnBeforeTestRun
/// entered is among what the Skipped row entered, so `--affected` does not store the codeunit as complete with no
/// dependencies (review of PR 9933).
#[test]
fn a_skipped_method_keeps_the_objects_its_skip_decision_entered() {
    const EXTRA: &str = r#"
codeunit 50820 "Skip Policy" { procedure Allowed(): Boolean begin exit(false); end; }
codeunit 50821 "Policy Runner"
{
    Subtype = TestRunner;
    TableNo = "Test Method Line";
    trigger OnRun() begin Codeunit.Run(Rec."Test Codeunit"); end;
    trigger OnBeforeTestRun(CodeunitId: Integer; CodeunitName: Text; FunctionName: Text; FunctionTestPermissions: TestPermissions): Boolean
    var P: Codeunit "Skip Policy";
    begin
        if FunctionName = '' then
            exit(true);
        exit(P.Allowed());
    end;
}
codeunit 50822 "All Skipped" { Subtype = Test; [Test] procedure A() begin end; [Test] procedure B() begin end; }
"#;
    let rt = CorpusRuntime::run_suites_with(
        vec![AppSource {
            id: "main".into(),
            name: "main".into(),
            dependencies: vec![],
            files: vec![("main.al".into(), format!("{SRC}\n{EXTRA}"))],
        }],
        vec![al_sema::AppKind::Workspace],
        &[],
        &Default::default(),
        None,
        Default::default(),
        &[SuiteRun::everything()],
        &RunOptions {
            test_runner: TestRunner::Codeunit(50821),
            object_hashes: true,
            impact_trace: true,
            ..RunOptions::default()
        },
    );
    for name in ["A", "B"] {
        let t = rt
            .results()
            .iter()
            .find(|t| t.codeunit == 50822 && t.test == name)
            .expect("a row");
        assert!(matches!(t.outcome, Outcome::Skipped(_)), "{:?}", t.outcome);
        assert!(
            t.entered.contains(&"main/codeunit 50820".to_string()),
            "{name}: {:?}",
            t.entered
        );
    }
}

/// A skip decided after a `--tdd` stub was reached keeps the stub on the Skipped row, as a test's row would: the
/// marks of the skip path are taken like those of a test (review of PR 9936).
#[test]
fn a_skip_decided_after_a_stub_was_reached_keeps_the_stub() {
    const EXTRA: &str = r#"
codeunit 50830 "Stub Policy" { procedure Allowed(): Boolean begin exit(false); end; }
codeunit 50831 "Stub Runner"
{
    Subtype = TestRunner;
    TableNo = "Test Method Line";
    trigger OnRun() begin Codeunit.Run(Rec."Test Codeunit"); end;
    trigger OnBeforeTestRun(CodeunitId: Integer; CodeunitName: Text; FunctionName: Text; FunctionTestPermissions: TestPermissions): Boolean
    var P: Codeunit "Stub Policy";
    begin
        if FunctionName = '' then
            exit(true);
        P.NotDeclared();
        exit(P.Allowed());
    end;
}
codeunit 50832 "Stub Skipped" { Subtype = Test; [Test] procedure A() begin end; }
"#;
    let rt = CorpusRuntime::run_suites_with(
        vec![AppSource {
            id: "main".into(),
            name: "main".into(),
            dependencies: vec![],
            files: vec![("main.al".into(), format!("{SRC}\n{EXTRA}"))],
        }],
        vec![al_sema::AppKind::Workspace],
        &[],
        &Default::default(),
        None,
        Default::default(),
        &[SuiteRun::everything()],
        &RunOptions {
            test_runner: TestRunner::Codeunit(50831),
            tdd: true,
            ..RunOptions::default()
        },
    );
    let t = rt
        .results()
        .iter()
        .find(|t| t.codeunit == 50832 && t.test == "A")
        .expect("a row");
    assert!(matches!(t.outcome, Outcome::Skipped(_)), "{:?}", t.outcome);
    assert!(!t.stubs.is_empty(), "{:?}", t.stubs);
}

/// Al-runner issue 9941 (review round 1 of its pull request): the time limit stops OnRun at a routine call too. The test
/// runner codeunit's OnAfterTestRun for the stopped OnRun then runs to its end, as after a stopped test method
/// (`Steps::after_on_run` clears the stop first), and the codeunit's rows keep the time-limit reason.
#[test]
fn on_after_test_run_after_a_stopped_on_run_runs_to_its_end() {
    const EXTRA: &str = r#"
codeunit 50840 "Spin OnRun" { procedure Twice(N: Integer) begin if N = 0 then exit; Twice(N - 1); Twice(N - 1); end; }
codeunit 50841 "After Log" { SingleInstance = true; var Calls: Integer; procedure Add() begin Calls += 1; end; procedure Count(): Integer begin exit(Calls); end; }
codeunit 50842 "Counting Runner"
{
    Subtype = TestRunner;
    TableNo = "Test Method Line";
    trigger OnRun() begin Codeunit.Run(Rec."Test Codeunit"); end;
    trigger OnAfterTestRun(CodeunitId: Integer; CodeunitName: Text; FunctionName: Text; FunctionTestPermissions: TestPermissions; IsSuccess: Boolean)
    var L: Codeunit "After Log";
    begin
        L.Add();
    end;
}
codeunit 50843 "Stopped OnRun"
{
    Subtype = Test;
    trigger OnRun() var S: Codeunit "Spin OnRun"; begin S.Twice(60); end;
    [Test] procedure A() begin end;
}
"#;
    let run = || {
        CorpusRuntime::run_suites_with(
            vec![AppSource {
                id: "main".into(),
                name: "main".into(),
                dependencies: vec![],
                files: vec![("main.al".into(), format!("{SRC}\n{EXTRA}"))],
            }],
            vec![al_sema::AppKind::Workspace],
            &[],
            &Default::default(),
            None,
            Default::default(),
            &[SuiteRun::everything()],
            &RunOptions {
                test_runner: TestRunner::Codeunit(50842),
                test_time_limit: Some(std::time::Duration::from_secs(1)),
                ..RunOptions::default()
            },
        )
    };
    let rt = std::thread::Builder::new()
        .stack_size(al_testrun::RUNNER_STACK)
        .spawn(run)
        .unwrap()
        .join()
        .unwrap();
    let rows: Vec<_> = rt.results().iter().filter(|t| t.codeunit == 50843).collect();
    assert!(!rows.is_empty(), "{:?}", rt.results());
    for t in rows {
        match &t.outcome {
            Outcome::NotRun(r) => assert!(r.contains("time limit"), "{}: {r}", t.test),
            o => panic!("{}: {o:?}", t.test),
        }
    }
}

/// The missing-object error of a call the test method makes itself names the object that runs the test method. The cells
/// (corpus:"MOC Missing Caller Tests"/Direct_XmlPort and the ones next to it) are measured under runner 130450 only, so under
/// a runner codeunit of the user's own the code is known and a read of the text refuses, for each kind of object.
#[test]
fn under_a_runner_of_ones_own_the_missing_object_error_names_no_guessed_caller() {
    let tests: String = [
        ("Codeunit", "Codeunit.Run(80748)"),
        ("Report", "Report.Run(80748)"),
        ("Page", "Page.Run(80748)"),
        ("Table", "Ref.Open(80748)"),
    ]
    .iter()
    .map(|(kind, call)| {
        format!(
            "[Test] procedure {kind}Code() var Ref: RecordRef; begin asserterror {call}; if GetLastErrorCode() <> 'AL:MetadataNotFound' then Error(GetLastErrorCode()); end;\n\
             [Test] procedure {kind}Text() var Ref: RecordRef; begin asserterror {call}; if GetLastErrorText() = '' then Error('no text'); end;\n"
        )
    })
    .collect();
    let source = format!("{SRC}\ncodeunit 50813 \"Caller Tests\"\n{{\nSubtype = Test;\n{tests}}}\n");
    let runtime = run_source(&source, 50810);
    for kind in ["Codeunit", "Report", "Page", "Table"] {
        let of = |test: String| {
            runtime.first_outcome(&CaseId {
                codeunit: 50813,
                name: test,
            })
        };
        assert_eq!(of(format!("{kind}Code")), Outcome::Pass, "{kind}");
        let text = of(format!("{kind}Text"));
        assert!(
            matches!(&text, Outcome::NotRun(why) if why.contains("under a test runner other than codeunit 130450")),
            "{kind}: {text:?}"
        );
    }
}
