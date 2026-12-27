// Neighbors of the close errors after a handler error: a close trigger error, or a handler error, whose code is not Dialog.
// BC's cells raise Error on both sides only, so every test here keeps main's refusal.
codeunit 72250 "N10580 Bad Mode"
{
    SingleInstance = true;

    var
        Query: Text;
        Close: Text;
        Handler: Text;

    procedure Set(NewQuery: Text; NewClose: Text; NewHandler: Text)
    begin
        Query := NewQuery;
        Close := NewClose;
        Handler := NewHandler;
    end;

    procedure QueryTrigger()
    begin
        Fail(Query);
    end;

    procedure CloseTrigger()
    begin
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
