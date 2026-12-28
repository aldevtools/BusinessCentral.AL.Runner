// Neighbors of the close errors after a handler error: a close trigger error, or a handler error, whose code is not Dialog.
// BC's cells raise Error on both sides only, so every test here keeps main's refusal.
codeunit 72250 "N10580 Bad Mode"
{
    SingleInstance = true;

    var
        Query: Text;
        Close: Text;
        Handler: Text;
        Entries: Text;
        Queries: Integer;

    procedure Set(NewQuery: Text; NewClose: Text; NewHandler: Text)
    begin
        Query := NewQuery;
        Close := NewClose;
        Handler := NewHandler;
        Entries := '';
        Queries := 0;
    end;

    // The second query of an 'ok-veto' handler answers false instead of raising.
    procedure VetoesNow(): Boolean
    begin
        Queries += 1;
        exit((Queries = 2) and (CopyStr(Handler, 1, 7) = 'ok-veto'));
    end;

    procedure Add(Entry: Text)
    begin
        Entries += Entry;
    end;

    procedure Log(): Text
    begin
        exit(Entries);
    end;

    procedure HandlerMode(): Text
    begin
        exit(Handler);
    end;

    procedure QueryTrigger()
    begin
        Add('q;');
        Fail(Query);
    end;

    procedure CloseTrigger()
    begin
        Add('c;');
        Fail(Close);
    end;

    procedure HandlerEnd()
    begin
        Fail(Handler);
    end;

    local procedure Fail(How: Text)
    var
        Row: Record "N10580 Row";
    begin
        case How of
            'error':
                Error('bad boom');
            'testfield':
                begin
                    Row.Id := 1;
                    Row.TestField(Id, 2);
                end;
            'database':
                Row.Get(99);
            'confirm':
                if Confirm('bad confirm') then;
        end;
    end;
}

report 72251 "N10580 Bad Close"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "N10580 Row") { } }
    requestpage
    {
        layout { area(Content) { field(F1; Opt) { ApplicationArea = All; } } }
        trigger OnQueryClosePage(CloseAction: Action): Boolean
        begin
            Mode.QueryTrigger();
            exit(true);
        end;

        trigger OnClosePage()
        begin
            Mode.CloseTrigger();
        end;
    }

    trigger OnPreReport()
    begin
        Mode.Add('pre;');
    end;

    var
        Mode: Codeunit "N10580 Bad Mode";
        Opt: Boolean;
}

report 72252 "N10580 Bad Ext Base"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "N10580 Row") { } }
    requestpage
    {
        layout { area(Content) { field(F1; Opt) { ApplicationArea = All; } } }
    }

    var
        Opt: Boolean;
}

reportextension 72253 "N10580 Bad Ext" extends "N10580 Bad Ext Base"
{
    requestpage
    {
        trigger OnQueryClosePage(CloseAction: Action): Boolean
        begin
            if Mode.VetoesNow() then
                exit(false);
            Mode.QueryTrigger();
            exit(true);
        end;

        trigger OnClosePage()
        begin
            Mode.CloseTrigger();
        end;
    }

    trigger OnPreReport()
    begin
        Mode.Add('pre;');
    end;

    var
        Mode: Codeunit "N10580 Bad Mode";
}

codeunit 72254 "N10580 Bad Close Refusals"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Mode: Codeunit "N10580 Bad Mode";

    local procedure Run(ReportId: Integer; Query: Text; Close: Text; Handler: Text)
    begin
        Mode.Set(Query, Close, Handler);
        asserterror Report.RunModal(ReportId);
    end;

    [Test]
    [HandlerFunctions('BadHandler')]
    procedure OnClosePage_TestField()
    begin
        Run(Report::"N10580 Bad Close", '', 'testfield', 'error');
    end;

    [Test]
    [HandlerFunctions('BadHandler')]
    procedure OnClosePage_DatabaseError()
    begin
        Run(Report::"N10580 Bad Close", '', 'database', 'error');
    end;

    [Test]
    [HandlerFunctions('BadHandler')]
    procedure OnClosePage_ConfirmWithoutHandler()
    begin
        Run(Report::"N10580 Bad Close", '', 'confirm', 'error');
    end;

    [Test]
    [HandlerFunctions('BadHandler,MessageHandler')]
    procedure OnQueryClosePage_TestField()
    begin
        Run(Report::"N10580 Bad Close", 'testfield', '', 'error');
    end;

    [Test]
    [HandlerFunctions('BadHandler,MessageHandler')]
    procedure OnQueryClosePage_DatabaseError()
    begin
        Run(Report::"N10580 Bad Close", 'database', '', 'error');
    end;

    [Test]
    [HandlerFunctions('BadHandler,MessageHandler')]
    procedure OnQueryClosePage_ConfirmWithoutHandler()
    begin
        Run(Report::"N10580 Bad Close", 'confirm', '', 'error');
    end;

    [Test]
    [HandlerFunctions('BadHandler')]
    procedure HandlerTestField_OnClosePageError()
    begin
        Run(Report::"N10580 Bad Close", '', 'error', 'testfield');
    end;

    [Test]
    [HandlerFunctions('BadHandler,MessageHandler')]
    procedure HandlerTestField_OnQueryClosePageError()
    begin
        Run(Report::"N10580 Bad Close", 'error', '', 'testfield');
    end;

    [Test]
    [HandlerFunctions('BadExtHandler')]
    procedure ExtOnClosePage_TestField()
    begin
        Run(Report::"N10580 Bad Ext Base", '', 'testfield', 'error');
    end;

    [Test]
    [HandlerFunctions('BadExtHandler')]
    procedure HandlerTestField_ExtOnClosePageError()
    begin
        Run(Report::"N10580 Bad Ext Base", '', 'error', 'testfield');
    end;

    [Test]
    [HandlerFunctions('BadExtHandler,MessageHandler')]
    procedure ExtOnQueryClosePage_TestFieldAtHandlerOk()
    begin
        Run(Report::"N10580 Bad Ext Base", 'testfield', '', 'ok');
    end;

    [RequestPageHandler]
    procedure BadHandler(var RP: TestRequestPage "N10580 Bad Close")
    begin
        Mode.HandlerEnd();
    end;

    [RequestPageHandler]
    procedure BadExtHandler(var RP: TestRequestPage "N10580 Bad Ext Base")
    begin
        Mode.HandlerEnd();
        RP.OK().Invoke();
    end;

    [MessageHandler]
    procedure MessageHandler(Message: Text[1024])
    begin
    end;
}

// Which query error the close goes by: a MessageHandler changes or clears the last error, and the handler raises on its own.
// The served rows are the chains of corpus PR 2966 `*QueryCloseError*` and corpus PR 2391 `N1_Err_Ext1_ErrorQuery_*`; every
// other row keeps main's refusal.
codeunit 72255 "N10580 Query Code Cells"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Mode: Codeunit "N10580 Bad Mode";

    local procedure Run(ReportId: Integer; Query: Text; How: Text)
    begin
        Mode.Set(Query, '', How);
        ClearLastError();
        Report.RunModal(ReportId);
    end;

    // Expected: whether the run succeeded, the last error's text and code, and the log of the triggers.
    local procedure Check(ReportId: Integer; Query: Text; How: Text; Expected: Text)
    var
        Ok: Boolean;
        Got: Text;
    begin
        Mode.Set(Query, '', How);
        ClearLastError();
        Ok := TryRun(ReportId);
        Got := StrSubstNo('%1|%2|%3|%4', Ok, GetLastErrorText(), GetLastErrorCode(), Mode.Log());
        if Got <> Expected then
            Error('got %1', Got);
    end;

    [TryFunction]
    local procedure TryRun(ReportId: Integer)
    begin
        Report.RunModal(ReportId);
    end;

    [Test]
    [HandlerFunctions('PlainHandler')]
    procedure Plain_Error_LeftOpen_NoMsg()
    begin
        Run(Report::"N10580 Bad Close", 'error', 'leave');
    end;

    [Test]
    [HandlerFunctions('PlainHandler,MessageHandler')]
    procedure Plain_Error_LeftOpen_Msg()
    begin
        Check(Report::"N10580 Bad Close", 'error', 'leave', 'Yes|bad boom|Dialog|q;m;pre;');
    end;

    [Test]
    [HandlerFunctions('PlainHandler,ClearingMessageHandler')]
    procedure Plain_Error_LeftOpen_Clear()
    begin
        Check(Report::"N10580 Bad Close", 'error', 'leave', 'Yes|||q;m;pre;');
    end;

    [Test]
    [HandlerFunctions('PlainHandler,CatchingMessageHandler')]
    procedure Plain_Error_LeftOpen_Caught()
    begin
        Check(Report::"N10580 Bad Close", 'error', 'leave', 'Yes|caught boom|Dialog|q;m;pre;');
    end;

    [Test]
    [HandlerFunctions('PlainHandler,MessageHandler')]
    procedure Plain_TestField_LeftOpen_Msg()
    begin
        Run(Report::"N10580 Bad Close", 'testfield', 'leave');
    end;

    [Test]
    [HandlerFunctions('PlainHandler,ClearingMessageHandler')]
    procedure Plain_TestField_LeftOpen_Clear()
    begin
        Run(Report::"N10580 Bad Close", 'testfield', 'leave');
    end;

    [Test]
    [HandlerFunctions('PlainHandler,CatchingMessageHandler')]
    procedure Plain_TestField_LeftOpen_Caught()
    begin
        Run(Report::"N10580 Bad Close", 'testfield', 'leave');
    end;

    [Test]
    [HandlerFunctions('PlainHandler,MessageHandler')]
    procedure Plain_Error_Ok_Msg()
    begin
        Check(Report::"N10580 Bad Close", 'error', 'ok', 'Yes|bad boom|Dialog|q;m;q;m;pre;');
    end;

    [Test]
    [HandlerFunctions('PlainHandler,MessageHandler')]
    procedure Plain_TestField_Ok_Msg()
    begin
        Run(Report::"N10580 Bad Close", 'testfield', 'ok');
    end;

    [Test]
    [HandlerFunctions('PlainHandler')]
    procedure Plain_TestField_Ok_NoMsg()
    begin
        Run(Report::"N10580 Bad Close", 'testfield', 'ok');
    end;

    [Test]
    [HandlerFunctions('PlainHandler,MessageHandler')]
    procedure Plain_Error_Ok_Msg_ThenError()
    begin
        Run(Report::"N10580 Bad Close", 'error', 'okraise');
    end;

    [Test]
    [HandlerFunctions('PlainHandler,MessageHandler')]
    procedure Plain_TestField_Ok_Msg_ThenError()
    begin
        Run(Report::"N10580 Bad Close", 'testfield', 'okraise');
    end;

    [Test]
    [HandlerFunctions('ExtHandler,MessageHandler')]
    procedure Ext_Error_LeftOpen_Msg()
    begin
        Check(Report::"N10580 Bad Ext Base", 'error', 'leave', 'Yes|bad boom|Dialog|q;m;pre;');
    end;

    [Test]
    [HandlerFunctions('ExtHandler,ClearingMessageHandler')]
    procedure Ext_Error_LeftOpen_Clear()
    begin
        Check(Report::"N10580 Bad Ext Base", 'error', 'leave', 'Yes|||q;m;pre;');
    end;

    [Test]
    [HandlerFunctions('ExtHandler,CatchingMessageHandler')]
    procedure Ext_Error_LeftOpen_Caught()
    begin
        Check(Report::"N10580 Bad Ext Base", 'error', 'leave', 'Yes|caught boom|Dialog|q;m;pre;');
    end;

    [Test]
    [HandlerFunctions('ExtHandler,CatchingMessageHandler')]
    procedure Ext_TestField_LeftOpen_Caught()
    begin
        Run(Report::"N10580 Bad Ext Base", 'testfield', 'leave');
    end;

    [Test]
    [HandlerFunctions('ExtHandler,MessageHandler')]
    procedure Ext_Error_Ok_Msg()
    begin
        Check(Report::"N10580 Bad Ext Base", 'error', 'ok', 'Yes|bad boom|Dialog|q;m;q;m;pre;');
    end;

    [Test]
    [HandlerFunctions('ExtHandler,MessageHandler')]
    procedure Ext_TestField_Ok_Msg()
    begin
        Run(Report::"N10580 Bad Ext Base", 'testfield', 'ok');
    end;

    [Test]
    [HandlerFunctions('ExtHandler')]
    procedure Ext_Error_Ok_NoMsg()
    begin
        Check(Report::"N10580 Bad Ext Base", 'error', 'ok', 'No|Unhandled UI: Message bad boom|TestWrapped:MissingUIHandler|q;');
    end;

    [Test]
    [HandlerFunctions('ExtHandler')]
    procedure Ext_Error_Cancel_NoMsg()
    begin
        Check(Report::"N10580 Bad Ext Base", 'error', 'cancel', 'No|Unhandled UI: Message bad boom|TestWrapped:MissingUIHandler|q;');
    end;

    [Test]
    [HandlerFunctions('ExtHandler')]
    procedure Ext_TestField_Ok_NoMsg()
    begin
        Run(Report::"N10580 Bad Ext Base", 'testfield', 'ok');
    end;

    [Test]
    [HandlerFunctions('ExtHandler,MessageHandler')]
    procedure Ext_Error_Ok_Msg_ThenError()
    begin
        Run(Report::"N10580 Bad Ext Base", 'error', 'okraise');
    end;

    [Test]
    [HandlerFunctions('ExtHandler,MessageHandler')]
    procedure Ext_TestField_Ok_Msg_ThenError()
    begin
        Run(Report::"N10580 Bad Ext Base", 'testfield', 'okraise');
    end;

    [RequestPageHandler]
    procedure PlainHandler(var RP: TestRequestPage "N10580 Bad Close")
    begin
        case Mode.HandlerMode() of
            'ok':
                RP.OK().Invoke();
            'okraise':
                begin
                    RP.OK().Invoke();
                    Error('handler boom');
                end;
        end;
    end;

    [RequestPageHandler]
    procedure ExtHandler(var RP: TestRequestPage "N10580 Bad Ext Base")
    begin
        case Mode.HandlerMode() of
            'ok':
                RP.OK().Invoke();
            'cancel':
                RP.Cancel().Invoke();
            'okraise':
                begin
                    RP.OK().Invoke();
                    Error('handler boom');
                end;
        end;
    end;

    [MessageHandler]
    procedure MessageHandler(Message: Text[1024])
    begin
        Mode.Add('m;');
    end;

    [MessageHandler]
    procedure ClearingMessageHandler(Message: Text[1024])
    begin
        Mode.Add('m;');
        ClearLastError();
    end;

    [MessageHandler]
    procedure CatchingMessageHandler(Message: Text[1024])
    begin
        Mode.Add('m;');
        if TryRaise() then;
    end;

    [TryFunction]
    local procedure TryRaise()
    begin
        Error('caught boom');
    end;
}

// The request page handler catches the unhandled message of the failed OnQueryClosePage, or another unhandled call ends the
// handler. BC's cells let the query's own message end the handler (codeunit 72255 Ext_Error_Ok_NoMsg and _Cancel_NoMsg), so
// every test here keeps main's refusal.
codeunit 72256 "N10580 Caught Query Refusals"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Mode: Codeunit "N10580 Bad Mode";

    local procedure Run(How: Text)
    begin
        Mode.Set('error', '', How);
        ClearLastError();
        Report.RunModal(Report::"N10580 Bad Ext Base");
    end;

    [Test]
    [HandlerFunctions('ExtHandler')]
    procedure OkCaught_ThenSameMessage()
    begin
        Run('ok-same');
    end;

    [Test]
    [HandlerFunctions('ExtHandler')]
    procedure OkCaught_ThenOtherMessage()
    begin
        Run('ok-other');
    end;

    [Test]
    [HandlerFunctions('ExtHandler')]
    procedure CancelCaught_ThenSameMessage()
    begin
        Run('cancel-same');
    end;

    [Test]
    [HandlerFunctions('ExtHandler')]
    procedure CancelCaught_ThenOtherMessage()
    begin
        Run('cancel-other');
    end;

    [Test]
    [HandlerFunctions('ExtHandler')]
    procedure OkCaughtByTryFunction_ThenSameMessage()
    begin
        Run('try-same');
    end;

    [Test]
    [HandlerFunctions('ExtHandler')]
    procedure OkCaught_ThenSecondOk()
    begin
        Run('ok-ok');
    end;

    [Test]
    [HandlerFunctions('ExtHandler')]
    procedure OkCaught_ThenHandlerReturns()
    begin
        Run('ok-return');
    end;

    // The second query answers false, so the page stays open: the error caught before it still counts.
    [Test]
    [HandlerFunctions('ExtHandler')]
    procedure OkCaught_ThenVetoedOk_ThenOk()
    begin
        Run('ok-veto-ok');
    end;

    [Test]
    [HandlerFunctions('ExtHandler')]
    procedure OkCaught_ThenVetoedOk_ThenHandlerError()
    begin
        Run('ok-veto-error');
    end;

    [Test]
    [HandlerFunctions('ExtHandler,PageRunningMessageHandler')]
    procedure Ok_MessageHandlerRunsAnUnhandledPage()
    begin
        Run('ok');
    end;

    [RequestPageHandler]
    procedure ExtHandler(var RP: TestRequestPage "N10580 Bad Ext Base")
    begin
        case Mode.HandlerMode() of
            'ok':
                RP.OK().Invoke();
            'ok-same':
                begin
                    asserterror RP.OK().Invoke();
                    Message('bad boom');
                end;
            'ok-other':
                begin
                    asserterror RP.OK().Invoke();
                    Message('other boom');
                end;
            'cancel-same':
                begin
                    asserterror RP.Cancel().Invoke();
                    Message('bad boom');
                end;
            'cancel-other':
                begin
                    asserterror RP.Cancel().Invoke();
                    Message('other boom');
                end;
            'try-same':
                begin
                    if TryOk(RP) then;
                    Message('bad boom');
                end;
            'ok-ok':
                begin
                    asserterror RP.OK().Invoke();
                    RP.OK().Invoke();
                end;
            'ok-return':
                asserterror RP.OK().Invoke();
            'ok-veto-ok':
                begin
                    asserterror RP.OK().Invoke();
                    RP.OK().Invoke();
                    RP.OK().Invoke();
                end;
            'ok-veto-error':
                begin
                    asserterror RP.OK().Invoke();
                    RP.OK().Invoke();
                    Error('own boom');
                end;
        end;
    end;

    [TryFunction]
    local procedure TryOk(var RP: TestRequestPage "N10580 Bad Ext Base")
    begin
        RP.OK().Invoke();
    end;

    [MessageHandler]
    procedure PageRunningMessageHandler(Message: Text[1024])
    begin
        Page.RunModal(Page::"N10580 Blank Page");
    end;
}

page 72257 "N10580 Blank Page"
{
    PageType = Card;
    ApplicationArea = All;
}
