//! Which writes a report of TransactionType = Snapshot refuses, and which of them rest on the assumption
//! `transaction-type-read-only-writes` (al-vm `transaction_type.rs`, al-runner issue 10987).

use al_sema::workspace::AppSource;
use al_testrun::Outcome;
use al_testrun::runtime::{CorpusRuntime, RunOptions, SuiteRun};

const OBJECTS: &str = r#"
table 50790 "SR Row" { fields { field(1; Id; Integer) { } field(2; Note; Text[10]) { } } keys { key(PK; Id) { } } }
report 50791 "SR Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    TransactionType = Snapshot;
    dataset
    {
        dataitem(Loop; "SR Row")
        {
            trigger OnAfterGetRecord()
            var
                Row: Record "SR Row";
            begin
                Row.Id := 1;
                case Form.Get() of
                    'insert':
                        begin
                            Row.Id := 30;
                            Row.Insert();
                        end;
                    'if-insert':
                        begin
                            Row.Id := 30;
                            if not Row.Insert() then
                                Error('not inserted');
                        end;
                    'modify':
                        begin
                            Row.Note := 'x';
                            Row.Modify();
                        end;
                    'delete':
                        Row.Delete();
                end;
            end;
        }
    }
    var
        Form: Codeunit "SR Form";
}
codeunit 50792 "SR Form"
{
    SingleInstance = true;
    var
        Value: Text;
    procedure Set(NewValue: Text) begin Value := NewValue; end;
    procedure Get(): Text begin exit(Value); end;
    procedure Write(Id: Integer)
    var
        Row: Record "SR Row";
    begin
        Row.Id := Id;
        Row.Insert();
    end;
}
codeunit 50796 "SR Writer"
{
    trigger OnRun()
    var
        Form: Codeunit "SR Form";
    begin
        Form.Write(2);
    end;
}
report 50794 "SR Init Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    TransactionType = Snapshot;
    dataset
    {
        dataitem(Loop; "SR Row")
        {
            DataItemTableView = where(Id = const(1));
            trigger OnAfterGetRecord()
            begin
                if Place.Get() = 'open+data' then
                    Place.Write(3);
            end;
        }
    }
    var
        Place: Codeunit "SR Form";
    trigger OnInitReport()
    begin
        if Place.Get() = 'init' then
            Place.Write(2);
    end;
}
report 50795 "SR Page Report"
{
    ProcessingOnly = true;
    TransactionType = Snapshot;
    dataset
    {
        dataitem(Loop; "SR Row")
        {
            DataItemTableView = where(Id = const(1));
            trigger OnAfterGetRecord()
            begin
                if Place.Get() = 'open+data' then
                    Place.Write(3);
            end;
        }
    }
    requestpage
    {
        layout
        {
            area(Content)
            {
                field(Entry; Entry)
                {
                    trigger OnValidate() begin WriteAt('validate'); end;
                }
            }
        }
        trigger OnOpenPage()
        begin
            if Place.Get() in ['open', 'open+data'] then
                Place.Write(2);
        end;
        trigger OnQueryClosePage(CloseAction: Action): Boolean begin WriteAt('query'); exit(true); end;
        trigger OnClosePage() begin WriteAt('close'); end;
    }
    var
        Place: Codeunit "SR Form";
        Entry: Text;
    local procedure WriteAt(Here: Text)
    begin
        if Place.Get() = Here then
            Place.Write(2);
    end;
    trigger OnInitReport()
    begin
        WriteAt('init');
    end;
}
codeunit 50793 "SR Tests"
{
    Subtype = Test;

    local procedure Refused(NewForm: Text)
    var
        Row: Record "SR Row";
        Form: Codeunit "SR Form";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        Form.Set(NewForm);
        asserterror Report.Run(Report::"SR Report");
        if GetLastErrorCode() <> 'DB:TransActionIsReadOnly' then
            Error('%1: %2', GetLastErrorCode(), GetLastErrorText());
        if (Row.Count() <> 1) or not Row.Get(1) or (Row.Note <> '') then
            Error('the rows changed');
    end;

    local procedure At(Place: Text; ReportId: Integer; Want: Text)
    var
        Row: Record "SR Row";
        Form: Codeunit "SR Form";
        Got: Text;
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        ClearLastError();
        Form.Set(Place);
        if Place = 'pending' then
            Form.Write(2);
        if Want.StartsWith(':') then
            Report.Run(ReportId)
        else
            asserterror Report.Run(ReportId);
        Got := GetLastErrorCode() + ':';
        if Row.FindSet() then
            repeat
                Got += Format(Row.Id);
            until Row.Next() = 0;
        if Got <> Want then
            Error('got %1, expected %2', Got, Want);
    end;

    [Test] procedure InitReport() begin At('init', Report::"SR Init Report", 'DB:Ok:1'); end;
    [Test] procedure PendingInCaller() begin At('pending', Report::"SR Init Report", 'DB:Ok:1'); end;
    [Test] [HandlerFunctions('PageOk')] procedure OpenPage() begin At('open', Report::"SR Page Report", ':12'); end;
    [Test] [HandlerFunctions('PageOk')] procedure OpenPageThenData() begin At('open+data', Report::"SR Page Report", 'DB:TransActionIsReadOnly:12'); end;
    [Test] [HandlerFunctions('PageOk')] procedure Handler() begin At('handler', Report::"SR Page Report", 'DB:BWTMissing:1'); end;
    [Test] [HandlerFunctions('PageOk')] procedure HandlerSetsField() begin At('validate', Report::"SR Page Report", ':12'); end;
    [Test] [HandlerFunctions('PageOk')] procedure HandlerClosesQuery() begin At('query', Report::"SR Page Report", ':12'); end;
    [Test] [HandlerFunctions('PageOk')] procedure HandlerCloses() begin At('close', Report::"SR Page Report", ':12'); end;
    [Test] [HandlerFunctions('PageOk')] procedure HandlerRuns() begin At('run', Report::"SR Page Report", ':12'); end;
    [Test] [HandlerFunctions('PageOk')] procedure HandlerRunsUsed() begin At('run used', Report::"SR Page Report", ':12'); end;
    [Test] [HandlerFunctions('PageOk')] procedure HandlerRunsThenWrites() begin At('run+write', Report::"SR Page Report", 'DB:BWTMissing:12'); end;
    [Test] [HandlerFunctions('PageOk')] procedure HandlerTries()
    begin
        At('try', Report::"SR Page Report", 'TryFunctionWrite:1');
        if GetLastErrorText() <> 'Call to the function ''INSERT'' is not allowed inside the call to ''Report 50795 - SR Page Report'' when it is used as a TryFunction.' then
            Error(GetLastErrorText());
    end;

    // Only for a run that allows writes in a TryFunction: it catches the error and the row is not there.
    [Test] [HandlerFunctions('PageOk')] procedure HandlerTriesAllowed()
    var
        Row: Record "SR Row";
        Form: Codeunit "SR Form";
    begin
        Row.DeleteAll();
        Commit();
        ClearLastError();
        Form.Set('try');
        Report.Run(Report::"SR Page Report");
        if (GetLastErrorCode() <> 'DB:BWTMissing') or not Row.IsEmpty() then
            Error('%1 %2', GetLastErrorCode(), Row.Count());
    end;

    [TryFunction]
    local procedure TryWrite()
    var
        Row: Record "SR Row";
    begin
        Row.Id := 2;
        Row.Insert();
    end;

    [RequestPageHandler]
    procedure PageOk(var Page: TestRequestPage "SR Page Report")
    var
        Form: Codeunit "SR Form";
    begin
        case Form.Get() of
            'handler':
                Form.Write(2);
            'validate':
                Page.Entry.SetValue('x');
            'run':
                Codeunit.Run(Codeunit::"SR Writer");
            'run used':
                if not Codeunit.Run(Codeunit::"SR Writer") then
                    Error('the run failed: %1', GetLastErrorText());
            'run+write':
                begin
                    Codeunit.Run(Codeunit::"SR Writer");
                    Form.Write(3);
                end;
            'try':
                if TryWrite() then;
        end;
        Page.OK().Invoke();
    end;

    [Test] procedure Insert() begin Refused('insert'); end;
    [Test] procedure IfInsert() begin Refused('if-insert'); end;
    [Test] procedure Modify() begin Refused('modify'); end;
    [Test] procedure Delete() begin Refused('delete'); end;
}
"#;

fn run(options: &RunOptions) -> CorpusRuntime {
    CorpusRuntime::run_suites_with(
        vec![AppSource {
            id: "a".into(),
            name: "a".into(),
            dependencies: vec![],
            files: vec![("main.al".into(), OBJECTS.to_string())],
        }],
        vec![al_sema::AppKind::Workspace],
        &[],
        &Default::default(),
        None,
        Default::default(),
        &[SuiteRun::everything()],
        options,
    )
}

/// Clean: corpus:"W3 Tx Probe"/TransactionTypeSnapshot_ReportThatWrites, whose Insert is a condition. Assumed: the statements, corpus PR 2466
/// (IsolatedSubscriberMoreCommits.al Q1, Q5 and Q6).
#[test]
fn issue_10987_a_snapshot_report_refuses_its_writes_and_only_the_pinned_form_is_clean() {
    let rt = run(&RunOptions::default());
    let assumed = Some("transaction-type-read-only-writes");
    let handler = Some("request-page-handler-no-transaction");
    let mut wrong = Vec::new();
    for (test, id) in [
        ("Insert", assumed),
        ("IfInsert", None),
        ("Modify", assumed),
        ("Delete", assumed),
        // Corpus PR 2472, ReportSnapshotWritePlaces.al: the places outside the report's own triggers.
        ("InitReport", assumed),
        ("PendingInCaller", assumed),
        ("OpenPage", assumed),
        ("OpenPageThenData", assumed),
        ("Handler", handler),
        // The handler's own code only: a page trigger and a Codeunit.Run it sets off write (Snapshot_Handler_* there).
        ("HandlerSetsField", assumed),
        ("HandlerClosesQuery", assumed),
        ("HandlerCloses", assumed),
        ("HandlerRuns", handler),
        ("HandlerRunsUsed", None),
        ("HandlerRunsThenWrites", handler),
        ("HandlerTries", handler),
    ] {
        let results = rt.results();
        let r = results.iter().find(|r| r.test == test).expect(test);
        let ids: Vec<&str> = r.assumptions.iter().map(|a| a.info().id).collect();
        if !matches!(r.outcome, Outcome::Pass) || ids != id.into_iter().collect::<Vec<_>>() {
            wrong.push(format!("{test}: {:?} {ids:?}", r.outcome));
        }
    }
    assert!(wrong.is_empty(), "{}", wrong.join("\n"));
}

/// With writes in a TryFunction allowed the gate of `gate_used_try_write` is off, so the handler's own write finds no transaction there
/// as anywhere else.
#[test]
fn issue_10987_a_try_function_of_the_handler_finds_no_transaction_when_writes_in_it_are_allowed() {
    let rt = run(&RunOptions {
        allow_write_in_try_functions: true,
        ..RunOptions::default()
    });
    let results = rt.results();
    let r = (results.iter().find(|r| r.test == "HandlerTriesAllowed")).expect("the test");
    assert!(matches!(r.outcome, Outcome::Pass), "{:?}", r.outcome);
}
