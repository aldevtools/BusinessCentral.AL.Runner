//! Which writes a `[RequestPageHandler]` may make: its own code finds no transaction, what it starts has one of its own
//! (al-vm `reports/request_handler.rs`, assumption `request-page-handler-no-transaction`, al-runner issue 11124).

use al_sema::workspace::AppSource;
use al_testrun::Outcome;
use al_testrun::isolation::TestIsolation;
use al_testrun::runtime::{CorpusRuntime, RunOptions, SuiteRun};

const OBJECTS: &str = r#"
table 50800 "RH Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Note; Text[10])
        {
            trigger OnValidate()
            var
                Place: Codeunit "RH Place";
            begin
                Place.Write(2);
            end;
        }
    }
    keys { key(PK; Id) { } }
}
codeunit 50801 "RH Place"
{
    SingleInstance = true;
    var
        Value: Text;
    procedure Set(NewValue: Text) begin Value := NewValue; end;
    procedure Get(): Text begin exit(Value); end;
    procedure Write(Id: Integer)
    var
        Row: Record "RH Row";
    begin
        Row.Id := Id;
        Row.Insert();
    end;
    procedure Raise() begin OnRaised(); end;
    [IntegrationEvent(false, false)]
    local procedure OnRaised() begin end;
    procedure RaiseIsolated() begin OnRaisedIsolated(); end;
    [IntegrationEvent(false, false, true)]
    local procedure OnRaisedIsolated() begin end;
}
codeunit 50802 "RH Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"RH Place", 'OnRaised', '', false, false)]
    local procedure OnRaised()
    var
        Place: Codeunit "RH Place";
    begin
        Place.Write(2);
    end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"RH Place", 'OnRaisedIsolated', '', false, false)]
    local procedure OnRaisedIsolated()
    var
        Row: Record "RH Row";
        Place: Codeunit "RH Place";
    begin
        if Place.Get() = 'try modify' then begin
            Row.Get(1);
            Row.Note := 'changed';
            Row.Modify();
            exit;
        end;
        Place.Write(2);
    end;
}
codeunit 50803 "RH Writer"
{
    trigger OnRun()
    var
        Place: Codeunit "RH Place";
    begin
        Place.Write(2);
    end;
}
report 50804 "RH Inner"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    dataset { dataitem(Loop; "RH Row") { DataItemTableView = where(Id = const(1)); } }
    trigger OnPreReport()
    var
        Place: Codeunit "RH Place";
    begin
        Place.Write(2);
    end;
}
report 50805 "RH Report"
{
    ProcessingOnly = true;
    dataset { dataitem(Loop; "RH Row") { DataItemTableView = where(Id = const(1)); } }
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
        trigger OnClosePage() begin WriteAt('close'); end;
    }
    var
        Place: Codeunit "RH Place";
        Entry: Text;
    local procedure WriteAt(Here: Text)
    begin
        if Place.Get() = Here then
            Place.Write(2);
    end;
}
report 50807 "RH Update Report"
{
    ProcessingOnly = true;
    TransactionType = Update;
    dataset { dataitem(Loop; "RH Row") { DataItemTableView = where(Id = const(1)); } }
    requestpage { layout { area(Content) { } } }
}
report 50809 "RH Snapshot Report"
{
    ProcessingOnly = true;
    TransactionType = Snapshot;
    dataset { dataitem(Loop; "RH Row") { DataItemTableView = where(Id = const(1)); } }
    requestpage { layout { area(Content) { } } }
}
page 50808 "RH Card"
{
    PageType = Card;
    SourceTable = "RH Row";
    layout { area(Content) { field(Id; Rec.Id) { ApplicationArea = All; } } }
}
codeunit 50806 "RH Tests"
{
    Subtype = Test;

    local procedure At(NewPlace: Text; RequestPageOnly: Boolean; Want: Text)
    var
        Row: Record "RH Row";
        Place: Codeunit "RH Place";
        Got: Text;
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        ClearLastError();
        Place.Set(NewPlace);
        if Want.StartsWith(':') then
            Call(RequestPageOnly)
        else
            asserterror Call(RequestPageOnly);
        Got := GetLastErrorCode() + ':';
        if Row.FindSet() then
            repeat
                Got += Format(Row.Id);
            until Row.Next() = 0;
        if Got <> Want then
            Error('got %1, expected %2', Got, Want);
    end;

    local procedure Call(RequestPageOnly: Boolean)
    var
        Parameters: Text;
    begin
        if RequestPageOnly then
            Parameters := Report.RunRequestPage(Report::"RH Report")
        else
            Report.Run(Report::"RH Report");
    end;

    // The TryFunction is the test's, around the run: it is not the handler's.
    local procedure TryAt(NewPlace: Text)
    var
        Place: Codeunit "RH Place";
    begin
        Commit();
        ClearLastError();
        Place.Set(NewPlace);
        if TryCall() then
            Error('the run succeeded');
        if GetLastErrorCode() <> 'DB:BWTMissing' then
            Error('%1: %2', GetLastErrorCode(), GetLastErrorText());
    end;

    [TryFunction]
    local procedure TryCall() begin Call(false); end;

    local procedure CheckTryText()
    begin
        if GetLastErrorText() <> 'Call to the function ''INSERT'' is not allowed inside the call to ''Report 50805 - RH Report'' when it is used as a TryFunction.' then
            Error(GetLastErrorText());
    end;

    [Test] [HandlerFunctions('PageOk')] procedure Run_Insert() begin At('insert', false, 'DB:BWTMissing:1'); end;
    [Test] [HandlerFunctions('PageOk')] procedure Run_ModifyAll() begin At('modifyall', false, 'DB:BWTMissing:1'); end;
    [Test] [HandlerFunctions('PageOk')] procedure Run_Helper() begin At('helper', false, 'DB:BWTMissing:1'); end;
    [Test] [HandlerFunctions('PageOk')] procedure Run_Subscriber() begin At('subscriber', false, 'DB:BWTMissing:1'); end;
    [Test] [HandlerFunctions('PageOk')] procedure Run_Isolated() begin At('isolated', false, ':12'); end;
    [Test] [HandlerFunctions('PageOk')] procedure Page_Isolated() begin At('isolated', true, ':12'); end;
    [Test] [HandlerFunctions('PageOk')] procedure Run_Session() begin At('session', false, ':12'); end;
    [Test] [HandlerFunctions('PageOk')] procedure Run_RecordRef() begin At('recordref', false, 'DB:BWTMissing:1'); end;
    [Test] [HandlerFunctions('PageOk')] procedure Try_Insert() begin TryAt('insert'); end;
    [Test] [HandlerFunctions('PageOk')] procedure Try_LockTable() begin TryAt('lock'); end;
    [Test] [HandlerFunctions('PageOk,MessageWrites')] procedure Run_Message() begin At('message', false, 'DB:BWTMissing:1'); end;
    [Test] [HandlerFunctions('PageOk,MessageWrites')] procedure Page_Message() begin At('message', true, 'DB:BWTMissing:1'); end;
    [Test] [HandlerFunctions('PageOk,ConfirmWrites')] procedure Run_Confirm() begin At('confirm', false, 'DB:BWTMissing:1'); end;
    [Test] [HandlerFunctions('PageOk,MenuWrites')] procedure Run_StrMenu() begin At('strmenu', false, 'DB:BWTMissing:1'); end;
    // The code the handler itself reads: Place holds it after the run.
    [Test] [HandlerFunctions('PageOk,MessageWrites')]
    procedure Run_MessageCode()
    var
        Place: Codeunit "RH Place";
    begin
        Commit();
        Place.Set('messagecode');
        Report.Run(Report::"RH Report");
        if Place.Get() <> 'DB:BWTMissing' then
            Error(Place.Get());
    end;
    [Test] [HandlerFunctions('UpdateInserts')]
    procedure Run_Update()
    begin
        Commit();
        asserterror Report.Run(Report::"RH Update Report");
        if GetLastErrorCode() <> 'DB:BWTMissing' then
            Error('%1: %2', GetLastErrorCode(), GetLastErrorText());
    end;
    [Test] [HandlerFunctions('SnapshotRaises')]
    procedure Snapshot_Isolated()
    var
        Row: Record "RH Row";
    begin
        Row.DeleteAll();
        Commit();
        Report.Run(Report::"RH Snapshot Report");
        Row.Get(2);
    end;
    [Test] [HandlerFunctions('PageOk')] procedure Run_TableTrigger() begin At('trigger', false, 'DB:BWTMissing:1'); end;
    [Test] [HandlerFunctions('PageOk')] procedure Run_LockTable() begin At('lock', false, 'DB:BWTMissing:1'); end;
    [Test] [HandlerFunctions('PageOk')] procedure Run_Try() begin At('try', false, 'TryFunctionWrite:1'); CheckTryText(); end;
    [Test] [HandlerFunctions('PageOk')] procedure Run_RunThenInsert() begin At('run+insert', false, 'DB:BWTMissing:12'); end;
    [Test] [HandlerFunctions('PageOk')] procedure Run_Temporary() begin At('temporary', false, ':1'); end;
    [Test] [HandlerFunctions('PageOk')] procedure Run_Codeunit() begin At('run', false, ':12'); end;
    [Test] [HandlerFunctions('PageOk')] procedure Run_Report() begin At('report', false, ':12'); end;
    [Test] [HandlerFunctions('PageOk')] procedure Run_Validate() begin At('validate', false, ':12'); end;
    [Test] [HandlerFunctions('PageOk')] procedure Run_Close() begin At('close', false, ':12'); end;
    [Test] [HandlerFunctions('PageOk')] procedure Page_Insert() begin At('insert', true, 'DB:BWTMissing:1'); end;
    [Test] [HandlerFunctions('PageOk')] procedure Page_Try() begin At('try', true, 'TryFunctionWrite:1'); CheckTryText(); end;
    [Test] [HandlerFunctions('PageOk')] procedure Page_Codeunit() begin At('run', true, ':12'); end;
    [Test] [HandlerFunctions('PageOk')] procedure Page_Validate() begin At('validate', true, ':12'); end;

    [Test] [HandlerFunctions('PageOk')] [TransactionModel(TransactionModel::AutoRollback)]
    procedure Rollback_Run() begin WritesUnderAutoRollback(false); end;
    [Test] [HandlerFunctions('PageOk')] [TransactionModel(TransactionModel::AutoRollback)]
    procedure Rollback_Page() begin WritesUnderAutoRollback(true); end;

    local procedure WritesUnderAutoRollback(RequestPageOnly: Boolean)
    var
        Row: Record "RH Row";
        Place: Codeunit "RH Place";
    begin
        Row.DeleteAll();
        Place.Set('insert');
        Call(RequestPageOnly);
        Row.Get(2);
    end;

    // An isolated event inside a TryFunction of the handler (corpus PR 2514, T1 to T4): the try refuses the write, the event swallows the error.
    [Test] [HandlerFunctions('PageOk')] procedure Run_TryIsolated() begin TryIsolated('try insert', false, 'INSERT'); end;
    [Test] [HandlerFunctions('PageOk')] procedure Page_TryIsolated() begin TryIsolated('try insert', true, 'INSERT'); end;
    [Test] [HandlerFunctions('PageOk')] procedure Run_TryIsolatedModify() begin TryIsolated('try modify', false, 'MODIFY'); end;
    [Test] [HandlerFunctions('PageOk')] procedure Run_PlainTryIsolated() begin At('plain try', false, ':12'); end;
    // Passes only where writes in a TryFunction are allowed.
    [Test] [HandlerFunctions('PageOk')] procedure Allowed_TryIsolated() begin At('try insert', false, ':12'); end;
    // The other handlers the handler reaches (corpus PR 2514, N1 to N6).
    [Test] [HandlerFunctions('PageOk,SendWrites')] procedure Run_Notification() begin At('send', false, 'DB:BWTMissing:1'); end;
    [Test] [HandlerFunctions('PageOk,SendWrites')] procedure Page_Notification() begin At('send', true, 'DB:BWTMissing:1'); end;
    [Test] [HandlerFunctions('PageOk,LinkWrites')] procedure Run_Hyperlink() begin At('hyperlink', false, 'DB:BWTMissing:1'); end;
    [Test] [HandlerFunctions('PageOk,SendOnly,RecallWrites')] procedure Run_Recall() begin At('recall', false, 'DB:BWTMissing:1'); end;
    [Test] [HandlerFunctions('PageOk,ModalWrites')] procedure Run_ModalPage() begin At('modal page', false, 'DB:BWTMissing:1'); end;
    [Test] [HandlerFunctions('PageOk,PageWrites')] procedure Run_Page() begin At('page', false, 'DB:BWTMissing:1'); end;

    local procedure TryIsolated(NewPlace: Text; RequestPageOnly: Boolean; Method: Text)
    var
        Row: Record "RH Row";
        Place: Codeunit "RH Place";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        Place.Set(NewPlace);
        Call(RequestPageOnly);
        if Place.Get() <> 'TryFunctionWrite:Call to the function ''' + Method + ''' is not allowed inside the call to ''PageOk'' when it is used as a TryFunction.' then
            Error(Place.Get());
        Row.FindFirst();
        if (Row.Count() <> 1) or (Row.Note <> '') then
            Error('%1 rows, %2', Row.Count(), Row.Note);
    end;

    // The TryFunctionWrite error names the caller of this procedure.
    local procedure UseTry()
    begin
        ClearLastError();
        if TryRaise() then;
    end;

    [TryFunction]
    local procedure TryRaise() var Place: Codeunit "RH Place"; begin Place.RaiseIsolated(); end;

    [SendNotificationHandler]
    procedure SendWrites(var Sent: Notification): Boolean var Place: Codeunit "RH Place"; begin Place.Write(2); exit(true); end;
    [SendNotificationHandler]
    procedure SendOnly(var Sent: Notification): Boolean begin exit(true); end;
    [RecallNotificationHandler]
    procedure RecallWrites(var Sent: Notification): Boolean var Place: Codeunit "RH Place"; begin Place.Write(2); exit(true); end;
    [HyperlinkHandler]
    procedure LinkWrites(Url: Text[1024]) var Place: Codeunit "RH Place"; begin Place.Write(2); end;
    [ModalPageHandler]
    procedure ModalWrites(var Card: TestPage "RH Card") var Place: Codeunit "RH Place"; begin Place.Write(2); Card.OK().Invoke(); end;
    [PageHandler]
    procedure PageWrites(var Card: TestPage "RH Card") var Place: Codeunit "RH Place"; begin Place.Write(2); end;

    [TryFunction]
    local procedure TryWrite()
    var
        Row: Record "RH Row";
    begin
        Row.Id := 2;
        Row.Insert();
    end;

    [MessageHandler]
    procedure MessageWrites(Text: Text[1024]) var Place: Codeunit "RH Place"; begin Place.Write(2); end;
    [ConfirmHandler]
    procedure ConfirmWrites(Question: Text[1024]; var Reply: Boolean) var Place: Codeunit "RH Place"; begin Place.Write(2); end;
    [StrMenuHandler]
    procedure MenuWrites(Options: Text[1024]; var Choice: Integer; Instruction: Text[1024]) var Place: Codeunit "RH Place"; begin Place.Write(2); end;
    [RequestPageHandler]
    procedure SnapshotRaises(var RequestPage: TestRequestPage "RH Snapshot Report") var Place: Codeunit "RH Place"; begin Place.Set('isolated'); Place.RaiseIsolated(); RequestPage.OK().Invoke(); end;
    [RequestPageHandler]
    procedure UpdateInserts(var Page: TestRequestPage "RH Update Report") var Place: Codeunit "RH Place"; begin Place.Write(2); Page.OK().Invoke(); end;

    [RequestPageHandler]
    procedure PageOk(var RequestPage: TestRequestPage "RH Report")
    var
        Row: Record "RH Row";
        TempRow: Record "RH Row" temporary;
        RowRef: RecordRef;
        Sent: Notification;
        SessionNo: Integer;
        Place: Codeunit "RH Place";
    begin
        case Place.Get() of
            'insert':
                begin
                    Row.Id := 2;
                    Row.Insert();
                end;
            'modifyall':
                Row.ModifyAll(Note, 'x');
            'helper':
                Place.Write(2);
            'subscriber':
                Place.Raise();
            'isolated':
                Place.RaiseIsolated();
            'session':
                StartSession(SessionNo, Codeunit::"RH Writer");
            'try insert', 'try modify':
                begin
                    UseTry();
                    Place.Set(GetLastErrorCode() + ':' + GetLastErrorText());
                end;
            'plain try':
                TryRaise();
            'send', 'recall':
                begin
                    Sent.Message('m');
                    Sent.Send();
                    if Place.Get() = 'recall' then
                        Sent.Recall();
                end;
            'hyperlink':
                Hyperlink('https://example.com');
            'modal page':
                Page.RunModal(Page::"RH Card");
            'page':
                Page.Run(Page::"RH Card");
            'recordref':
                begin
                    RowRef.Open(Database::"RH Row");
                    RowRef.Field(1).Value := 2;
                    RowRef.Insert();
                end;
            'message':
                Message('m');
            'messagecode':
                begin
                    asserterror Message('m');
                    Place.Set(GetLastErrorCode());
                end;
            'confirm':
                if Confirm('c') then;
            'strmenu':
                if StrMenu('a,b') = 1 then;
            'trigger':
                Row.Validate(Note, 'x');
            'lock':
                Row.LockTable();
            'try':
                if TryWrite() then;
            'run+insert':
                begin
                    Codeunit.Run(Codeunit::"RH Writer");
                    Row.Id := 3;
                    Row.Insert();
                end;
            'temporary':
                begin
                    TempRow.Id := 2;
                    TempRow.Insert();
                end;
            'run':
                Codeunit.Run(Codeunit::"RH Writer");
            'report':
                Report.Run(Report::"RH Inner");
            'validate':
                RequestPage.Entry.SetValue('x');
        end;
        RequestPage.OK().Invoke();
    end;
}
"#;

fn run(allow_write_in_try_functions: bool) -> CorpusRuntime {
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
        &RunOptions {
            // StartSession runs under this isolation only.
            isolation: Some(TestIsolation::Disabled),
            allow_write_in_try_functions,
            ..RunOptions::default()
        },
    )
}

/// Corpus PR 2494, ReportRequestHandlerWrites.al, codeunit "LT RHW Tests"; corpus PR 2514, ReportHandlerReachedWrites.al, codeunit "RPT HRW Tests". Clean in the pinned Run_Insert (corpus:"LT AZ Handler Tests"/RequestPageHandler_InsertBeforeOk) and where `main` gave the measured answer already: what
/// the handler starts, and corpus:"PA Report Contracts"/RequestPage_TableWriteInsideHandler (`Page_Insert`).
#[test]
fn issue_11124_the_own_code_of_a_request_page_handler_finds_no_transaction() {
    let rt = run(false);
    let assumed = Some("request-page-handler-no-transaction");
    // The name in the text is an assumption of its own.
    let named = Some("request-page-handler-no-transaction try-function-write-caller-name");
    let mut wrong = Vec::new();
    for (test, id) in [
        ("Run_Insert", None),
        ("Run_ModifyAll", assumed),
        ("Run_Helper", assumed),
        ("Run_Subscriber", assumed),
        ("Run_Isolated", None),
        ("Page_Isolated", assumed),
        ("Run_Session", None),
        ("Run_TryIsolated", named),
        ("Page_TryIsolated", named),
        ("Run_TryIsolatedModify", named),
        ("Run_PlainTryIsolated", None),
        ("Run_Notification", assumed),
        ("Page_Notification", assumed),
        ("Run_Hyperlink", assumed),
        ("Run_Recall", assumed),
        ("Run_ModalPage", assumed),
        ("Run_Page", assumed),
        ("Run_RecordRef", assumed),
        ("Try_Insert", None),
        ("Try_LockTable", assumed),
        ("Run_Message", assumed),
        ("Page_Message", assumed),
        ("Run_Confirm", assumed),
        ("Run_StrMenu", assumed),
        ("Run_MessageCode", assumed),
        ("Run_Update", assumed),
        ("Snapshot_Isolated", assumed),
        ("Run_TableTrigger", assumed),
        ("Run_LockTable", assumed),
        ("Run_Try", assumed),
        ("Run_RunThenInsert", assumed),
        ("Run_Temporary", None),
        ("Run_Codeunit", assumed),
        ("Run_Report", None),
        ("Run_Validate", None),
        ("Run_Close", None),
        ("Page_Insert", None),
        ("Page_Try", assumed),
        ("Page_Codeunit", assumed),
        ("Page_Validate", assumed),
        ("Rollback_Run", None),
        ("Rollback_Page", assumed),
    ] {
        let results = rt.results();
        let r = results.iter().find(|r| r.test == test).expect(test);
        let mut ids: Vec<&str> = r.assumptions.iter().map(|a| a.info().id).collect();
        ids.sort_unstable();
        if !matches!(r.outcome, Outcome::Pass) || ids.join(" ") != id.unwrap_or_default() {
            wrong.push(format!("{test}: {:?} {ids:?}", r.outcome));
        }
    }
    assert!(wrong.is_empty(), "{}", wrong.join("\n"));
}

/// Where writes in a TryFunction are allowed, the used try changes nothing: the subscriber writes in its own transaction (corpus PR 2533,
/// TryWriteEvents.al, W2).
#[test]
fn issue_11124_a_used_try_that_may_write_keeps_the_subscribers_transaction_below_a_handler() {
    let outcome = |allowed| {
        let rt = run(allowed);
        let results = rt.results();
        let r = (results.iter().find(|r| r.test == "Allowed_TryIsolated")).expect("Allowed_TryIsolated");
        r.outcome.clone()
    };
    assert_eq!(outcome(true), Outcome::Pass);
    assert_ne!(outcome(false), Outcome::Pass);
}
