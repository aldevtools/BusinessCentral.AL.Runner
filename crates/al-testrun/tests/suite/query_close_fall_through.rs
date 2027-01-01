//! An OnQueryClosePage that reaches its end without giving a value lets the page close (Item Tracking Lines' ends with its
//! named return value untouched when the availability check finds nothing; assumption query-close-page-falls-through-as-true;
//! Tests-SCM TestInventoryReceiptPreviewWithSeriallyTrackedItem).

use al_builtins::assumptions::Assumption;
use al_sema::workspace::AppSource;
use al_testrun::runtime::{CorpusRuntime, RunOptions, SuiteRun};
use al_testrun::{CaseId, Outcome};

const SRC: &str = r#"
page 50400 "QCF Named" { PageType = Card; layout { area(Content) { field(F; Flag) { } } }
    trigger OnQueryClosePage(CloseAction: Action) Result: Boolean
    begin
        if Flag then begin
            Result := true;
            if Flag then exit(Confirm('go?', true));
        end;
    end;
    var Flag: Boolean; }
page 50403 "QCF Reads" { PageType = Card; layout { area(Content) { field(F; Flag) { } } }
    trigger OnQueryClosePage(CloseAction: Action) Result: Boolean
    begin
        if Result then exit(true);
    end;
    var Flag: Boolean; }
page 50404 "QCF False" { PageType = Card; layout { area(Content) { field(F; Flag) { } } }
    trigger OnQueryClosePage(CloseAction: Action) Result: Boolean
    begin
        Result := false;
    end;
    var Flag: Boolean; }
page 50401 "QCF Plain" { PageType = Card; layout { area(Content) { field(F; Flag) { } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        if Flag then exit(false);
    end;
    var Flag: Boolean; }
codeunit 50402 "T"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('OkNamed')]
    procedure NamedFallThroughCloses()
    begin
        if Page.RunModal(Page::"QCF Named") <> Action::LookupOK then Error('did not close');
    end;
    [Test]
    [HandlerFunctions('OkPlain')]
    procedure PlainFallThroughCloses()
    begin
        if Page.RunModal(Page::"QCF Plain") <> Action::LookupOK then Error('did not close');
    end;
    [Test]
    [HandlerFunctions('OkReads')]
    procedure ReadBeforeAssignReadsYes()
    begin
        if Page.RunModal(Page::"QCF Reads") <> Action::LookupOK then Error('did not close');
    end;
    [Test]
    [HandlerFunctions('OkFalse')]
    procedure AssignedFalseKeepsThePageOpen()
    begin
        if Page.RunModal(Page::"QCF False") <> Action::None then Error('closed');
    end;
    [ModalPageHandler]
    procedure OkReads(var P: TestPage "QCF Reads") begin P.OK().Invoke(); end;
    [ModalPageHandler]
    procedure OkFalse(var P: TestPage "QCF False") begin P.OK().Invoke(); end;
    [ModalPageHandler]
    procedure OkNamed(var P: TestPage "QCF Named") begin P.OK().Invoke(); end;
    [ModalPageHandler]
    procedure OkPlain(var P: TestPage "QCF Plain") begin P.OK().Invoke(); end;
}
"#;

const EXTENDED: &str = r#"
page 50410 "QCM Plain" { PageType = Card;
    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit;
    end; }
page 50411 "QCM Refused" { PageType = Card;
    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit;
    end; }
pageextension 50412 "QCM Refused Ext" extends "QCM Refused" {
    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(false);
    end; }
page 50413 "QCM Cleared" { PageType = Card; }
pageextension 50414 "QCM Cleared Ext" extends "QCM Cleared" {
    trigger OnQueryClosePage(CloseAction: Action) Result: Boolean
    begin
        Result := true;
        Clear(Result);
    end; }
page 50415 "QCM Assigned" { PageType = Card; }
pageextension 50416 "QCM Assigned Ext" extends "QCM Assigned" {
    trigger OnQueryClosePage(CloseAction: Action) Result: Boolean
    begin
        Result := false;
    end; }
report 50418 "QCM Report" { ProcessingOnly = true; }
reportextension 50419 "QCM Report Ext" extends "QCM Report" {
    requestpage {
        trigger OnQueryClosePage(CloseAction: Action) Result: Boolean
        begin
            Result := false;
        end; } }
codeunit 50417 "M"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('OkReport')]
    procedure ReportExtensionAssignsFalse()
    begin
        Report.RunModal(Report::"QCM Report", true);
    end;
    [RequestPageHandler]
    procedure OkReport(var R: TestRequestPage "QCM Report") begin R.OK().Invoke(); end;
    [Test]
    [HandlerFunctions('OkPlain')]
    procedure PlainExitDecides()
    begin
        if Page.RunModal(Page::"QCM Plain") <> Action::LookupOK then Error('did not close');
    end;
    [Test]
    [HandlerFunctions('OkRefused')]
    procedure ExtensionRefusesAnyway()
    begin
        if Page.RunModal(Page::"QCM Refused") <> Action::None then Error('closed');
    end;
    [Test]
    [HandlerFunctions('OkCleared')]
    procedure ClearedAfterAssignment()
    begin
        Page.RunModal(Page::"QCM Cleared");
    end;
    [Test]
    [HandlerFunctions('OkAssigned')]
    procedure ExtensionAssignsFalse()
    begin
        if Page.RunModal(Page::"QCM Assigned") <> Action::None then Error('closed');
    end;
    [ModalPageHandler]
    procedure OkPlain(var P: TestPage "QCM Plain") begin P.OK().Invoke(); end;
    [ModalPageHandler]
    procedure OkRefused(var P: TestPage "QCM Refused") begin P.OK().Invoke(); end;
    [ModalPageHandler]
    procedure OkCleared(var P: TestPage "QCM Cleared") begin P.OK().Invoke(); end;
    [ModalPageHandler]
    procedure OkAssigned(var P: TestPage "QCM Assigned") begin P.OK().Invoke(); end;
}
"#;

fn run(src: &str) -> CorpusRuntime {
    CorpusRuntime::run_suites_with(
        vec![AppSource {
            id: "main".into(),
            name: "main".into(),
            dependencies: vec![],
            files: vec![("main.al".into(), src.into())],
        }],
        vec![al_sema::AppKind::Workspace],
        &[],
        &Default::default(),
        None,
        Default::default(),
        &[SuiteRun::everything()],
        &RunOptions::default(),
    )
}

#[test]
fn a_plain_exit_carries_the_mark_only_where_it_decides_the_close() {
    let rt = run(EXTENDED);
    let marked = |name: &str| {
        let r = rt.results().iter().find(|r| r.test == name).expect(name);
        assert_eq!(r.outcome, Outcome::Pass, "{name}");
        r.assumptions.contains(&Assumption::QueryCloseAnswerStartsYes)
    };
    assert!(marked("PlainExitDecides"));
    assert!(!marked("ExtensionRefusesAnyway"));
}

#[test]
fn a_page_extension_that_ends_with_its_assigned_answer_false_is_refused() {
    let rt = run(EXTENDED);
    let outcome = |name: &str| {
        rt.first_outcome(&CaseId {
            codeunit: 50417,
            name: name.into(),
        })
    };
    for name in [
        "ClearedAfterAssignment",
        "ExtensionAssignsFalse",
        "ReportExtensionAssignsFalse",
    ] {
        let got = outcome(name);
        assert!(
            matches!(&got, Outcome::NotRun(why) if why.contains("named return value set to false")),
            "{name}: {got:?}"
        );
    }
}

#[test]
fn a_query_close_page_that_falls_through_lets_the_page_close() {
    let rt = run(SRC);
    // A read of the named return value before it has one gives Yes, and an assigned false at the end of the trigger refuses
    // the close: RunModal answers None (corpus:"LT QCR Named Tests"/OnQueryClosePage_NamedReadsResultFirstHandlerOk_Observed, corpus:"LT QCR Named Tests"/OnQueryClosePage_NamedReadsResultFirstHandlerCancel_Observed, corpus:"LT QCR Named Tests"/OnQueryClosePage_NamedFalseThenFallThroughHandlerOk_Observed, corpus:"LT QCR Named Tests"/OnQueryClosePage_NamedFalseThenFallThroughHandlerCancel_Observed).
    for name in [
        "NamedFallThroughCloses",
        "PlainFallThroughCloses",
        "ReadBeforeAssignReadsYes",
        "AssignedFalseKeepsThePageOpen",
    ] {
        let o = rt.first_outcome(&CaseId {
            codeunit: 50402,
            name: name.into(),
        });
        assert_eq!(o, Outcome::Pass, "{name}");
    }
}
