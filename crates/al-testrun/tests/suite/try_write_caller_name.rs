//! The name in a TryFunctionWrite text (al-vm `used_try_name.rs`, assumption `try-function-write-caller-name`) and the further
//! handlers a request page handler reaches (al-vm `reports/request_handler.rs`). Al-runner issue 11124.

use al_sema::workspace::AppSource;
use al_testrun::Outcome;
use al_testrun::runtime::{CorpusRuntime, RunOptions, SuiteRun};

const APP: &str = include_str!("../../../../tests/neighbors/request-handler-transaction-11124/src/TryNames.al");

/// Corpus PR 2523, ReportHandlerTryNames.al, codeunit "RPT HTN Tests": S1 to S9, H1, H3 and H4. A caller of another kind keeps the refusal
/// of `main`.
#[test]
fn issue_11124_the_try_write_text_names_the_caller_of_the_procedure_that_uses_the_try() {
    let rt = CorpusRuntime::run_suites_with(
        vec![AppSource {
            id: "a".into(),
            name: "a".into(),
            dependencies: vec![],
            files: vec![("main.al".into(), APP.to_string())],
        }],
        vec![al_sema::AppKind::Workspace],
        &[],
        &Default::default(),
        None,
        Default::default(),
        &[SuiteRun::everything()],
        &RunOptions::default(),
    );
    let (name, handler) = ("try-function-write-caller-name", "request-page-handler-no-transaction");
    let mut wrong = Vec::new();
    for (test, want) in [
        ("Handler_TwoDeep", vec![handler, name]),
        ("Handler_ThreeDeep", vec![handler, name]),
        ("Handler_OtherCodeunit", vec![handler, name]),
        ("Handler_Subscriber", vec![handler, name]),
        ("Handler_IsolatedSubscriber", vec![name]),
        ("Handler_MessageHandler", vec![handler, name]),
        ("Test_TwoDeep", vec![name]),
        ("Test_CodeunitRun", vec![name]),
        ("Test_FieldTrigger", vec![name]),
        ("Database_InsertByTestMethod", vec![name]),
        ("Database_InsertByHelper", vec![name]),
        ("Database_ValidateByTestMethod", vec![name]),
        ("Database_BeforeModify", vec![name]),
        ("Database_BeforeDelete", vec![name]),
        ("Database_BeforeRename", vec![name]),
        ("Database_BeforeValidate", vec![name]),
        ("Page_BeforeValidate", vec![name]),
        ("Page_AfterValidate", vec![name]),
        ("Database_Modify", vec![name]),
        ("Database_Delete", vec![name]),
        ("Database_Rename", vec![name]),
        ("Test_MessageHandler", vec![name]),
        ("Database_InsertByHandler", vec![handler, name]),
        ("Handler_ConfirmHandler", vec![handler, name]),
        ("Test_ConfirmHandler", vec![name]),
        ("Unread_TwoDeep", vec![]),
        ("Unread_GuardedRun", vec![name]),
        ("Handler_FilterPage", vec![handler]),
        ("Handler_SessionSettings", vec![handler]),
        ("Handler_ReportHandler", vec![handler]),
    ] {
        let results = rt.results();
        let r = results.iter().find(|r| r.test == test).expect(test);
        let mut ids: Vec<&str> = r.assumptions.iter().map(|a| a.info().id).collect();
        ids.sort_unstable();
        if !matches!(r.outcome, Outcome::Pass) || ids != want {
            wrong.push(format!("{test}: {:?} {ids:?}", r.outcome));
        }
    }
    let results = rt.results();
    let r = results
        .iter()
        .find(|r| r.test == "Unmeasured_TableTrigger")
        .expect("Unmeasured_TableTrigger");
    if matches!(r.outcome, Outcome::Pass | Outcome::Fail(_)) {
        wrong.push(format!("Unmeasured_TableTrigger: {:?}", r.outcome));
    }
    assert!(wrong.is_empty(), "{}", wrong.join("\n"));
}

/// Shapes without a name keep the refusal to read the text: for the OnOpenPageEvent BC raises another error (corpus PR 2532, D11), and no
/// cell runs in a session that a test starts.
const UNMEASURED: &str = r#"
table 50830 "UN Row" { fields { field(1; Id; Integer) { } field(2; Tag; Text[30]) { } } keys { key(PK; Id) { } } }
table 50831 "UN Source" { fields { field(1; Id; Integer) { } field(2; Tag; Text[30]) { } } keys { key(PK; Id) { } } }
page 50830 "UN Card"
{
    SourceTable = "UN Source";
    layout { area(Content) { field(Tag; Rec.Tag) { } } }
}
codeunit 50830 "UN Writer"
{
    [TryFunction] procedure TryWrite() var Row: Record "UN Row"; begin Row.Id := 2; Row.Insert(); end;
}
codeunit 50831 "UN Subscriber"
{
    [EventSubscriber(ObjectType::Page, Page::"UN Card", 'OnOpenPageEvent', '', false, false)]
    local procedure OpenCard(var Rec: Record "UN Source")
    var Writer: Codeunit "UN Writer";
    begin if Writer.TryWrite() then; end;

    [EventSubscriber(ObjectType::Table, Database::"UN Source", 'OnAfterInsertEvent', '', false, false)]
    local procedure AfterInsert(var Rec: Record "UN Source")
    var Writer: Codeunit "UN Writer";
    begin if Writer.TryWrite() then; end;
}
codeunit 50832 "UN Insert" { trigger OnRun() var Source: Record "UN Source"; begin Source.Insert(); end; }
codeunit 50833 "UN Session" { trigger OnRun()
    var Row: Record "UN Row";
    begin
        if Codeunit.Run(Codeunit::"UN Insert") then;
        Row.Id := 9; Row.Tag := CopyStr(GetLastErrorCode(), 1, 30); Row.Insert();
    end;
}
codeunit 50834 "UN Tests"
{
    Subtype = Test;

    [Test]
    procedure PageOpen()
    var Card: TestPage "UN Card";
    begin
        asserterror Card.OpenNew();
        Error(GetLastErrorText());
    end;

    [Test]
    procedure InSession()
    var Row: Record "UN Row"; Id: Integer;
    begin StartSession(Id, Codeunit::"UN Session"); if Row.Get(9) then Error('read: ' + Row.Tag); Error('no row'); end;
}
"#;

#[test]
fn issue_11124_an_opened_page_and_a_session_without_a_test_keep_the_refusal() {
    let opts = RunOptions {
        isolation: Some(al_testrun::isolation::TestIsolation::Disabled),
        ..Default::default()
    };
    let rt = CorpusRuntime::run_suites_with(
        vec![AppSource {
            id: "a".into(),
            name: "a".into(),
            dependencies: vec![],
            files: vec![("main.al".into(), UNMEASURED.to_string())],
        }],
        vec![al_sema::AppKind::Workspace],
        &[],
        &Default::default(),
        None,
        Default::default(),
        &[SuiteRun::everything()],
        &opts,
    );
    let wrong: Vec<String> = (rt.results().iter())
        .filter(|r| !matches!(&r.outcome, Outcome::NotRun(why) if why.contains("scope name")))
        .map(|r| format!("{}: {:?} {:?}", r.test, r.outcome, r.assumptions))
        .collect();
    assert!(wrong.is_empty(), "{}", wrong.join("\n"));
}
