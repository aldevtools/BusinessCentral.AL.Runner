// Which writes a [RequestPageHandler] may make (corpus PR 2494, ReportRequestHandlerWrites.al): its own code finds no transaction, what it
// starts has one of its own. The answer is the error code, then the numbers of the rows. Run_: Report.Run; Page_: Report.RunRequestPage.
table 77150 "NB RH Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Note; Text[10])
        {
            trigger OnValidate()
            var
                Place: Codeunit "NB RH Place";
            begin
                Place.Write(2);
            end;
        }
    }
    keys { key(PK; Id) { } }
}
codeunit 77151 "NB RH Place"
{
    SingleInstance = true;
    var
        Value: Text;
    procedure Set(NewValue: Text) begin Value := NewValue; end;
    procedure Get(): Text begin exit(Value); end;
    procedure Write(Id: Integer)
    var
        Row: Record "NB RH Row";
    begin
        Row.Id := Id;
        Row.Insert();
    end;
    procedure Raise() begin OnRaised(); end;
    [IntegrationEvent(false, false)]
    local procedure OnRaised() begin end;
}
codeunit 77152 "NB RH Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB RH Place", 'OnRaised', '', false, false)]
    local procedure OnRaised()
    var
        Place: Codeunit "NB RH Place";
    begin
        Place.Write(2);
    end;
}
codeunit 77153 "NB RH Writer"
{
    trigger OnRun()
    var
        Place: Codeunit "NB RH Place";
    begin
        Place.Write(2);
    end;
}
report 77154 "NB RH Inner"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    dataset { dataitem(Loop; "NB RH Row") { DataItemTableView = where(Id = const(1)); } }
    trigger OnPreReport()
    var
        Place: Codeunit "NB RH Place";
    begin
        Place.Write(2);
    end;
}
report 77155 "NB RH Report"
{
    ProcessingOnly = true;
    dataset { dataitem(Loop; "NB RH Row") { DataItemTableView = where(Id = const(1)); } }
    requestpage
    {
        layout
        {
            area(Content)
            {
                field(Entry; Entry)
                {
                    ApplicationArea = All;
                    trigger OnValidate() begin WriteAt('validate'); end;
                }
            }
        }
        trigger OnClosePage() begin WriteAt('close'); end;
    }
    var
        Place: Codeunit "NB RH Place";
        Entry: Text;
    local procedure WriteAt(Here: Text)
    begin
        if Place.Get() = Here then
            Place.Write(2);
    end;
}
codeunit 77156 "NB RH Tests"
{
    Subtype = Test;

    local procedure At(NewPlace: Text; RequestPageOnly: Boolean; Want: Text)
    var
        Row: Record "NB RH Row";
        Place: Codeunit "NB RH Place";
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
            Parameters := Report.RunRequestPage(Report::"NB RH Report")
        else
            Report.Run(Report::"NB RH Report");
    end;

    local procedure CheckTryText()
    begin
        if GetLastErrorText() <> 'Call to the function ''INSERT'' is not allowed inside the call to ''Report 77155 - NB RH Report'' when it is used as a TryFunction.' then
            Error(GetLastErrorText());
    end;

    [Test] [HandlerFunctions('PageOk')] procedure Run_Insert() begin At('insert', false, 'DB:BWTMissing:1'); end;
    [Test] [HandlerFunctions('PageOk')] procedure Run_ModifyAll() begin At('modifyall', false, 'DB:BWTMissing:1'); end;
    [Test] [HandlerFunctions('PageOk')] procedure Run_Helper() begin At('helper', false, 'DB:BWTMissing:1'); end;
    [Test] [HandlerFunctions('PageOk')] procedure Run_Subscriber() begin At('subscriber', false, 'DB:BWTMissing:1'); end;
    [Test] [HandlerFunctions('PageOk')] procedure Run_TableTrigger() begin At('trigger', false, 'DB:BWTMissing:1'); end;
    [Test] [HandlerFunctions('PageOk')] procedure Run_LockTable() begin At('lock', false, 'DB:BWTMissing:1'); end;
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

    // Last: a runner that refuses it marks every test after it.
    [Test] [HandlerFunctions('PageOk')] procedure Run_Try() begin At('try', false, 'TryFunctionWrite:1'); CheckTryText(); end;

    local procedure WritesUnderAutoRollback(RequestPageOnly: Boolean)
    var
        Row: Record "NB RH Row";
        Place: Codeunit "NB RH Place";
    begin
        Row.DeleteAll();
        Place.Set('insert');
        Call(RequestPageOnly);
        Row.Get(2);
    end;

    [TryFunction]
    local procedure TryWrite()
    var
        Row: Record "NB RH Row";
    begin
        Row.Id := 2;
        Row.Insert();
    end;

    [RequestPageHandler]
    procedure PageOk(var Page: TestRequestPage "NB RH Report")
    var
        Row: Record "NB RH Row";
        TempRow: Record "NB RH Row" temporary;
        Place: Codeunit "NB RH Place";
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
            'trigger':
                Row.Validate(Note, 'x');
            'lock':
                Row.LockTable();
            'try':
                if TryWrite() then;
            'run+insert':
                begin
                    Codeunit.Run(Codeunit::"NB RH Writer");
                    Row.Id := 3;
                    Row.Insert();
                end;
            'temporary':
                begin
                    TempRow.Id := 2;
                    TempRow.Insert();
                end;
            'run':
                Codeunit.Run(Codeunit::"NB RH Writer");
            'report':
                Report.Run(Report::"NB RH Inner");
            'validate':
                Page.Entry.SetValue('x');
        end;
        Page.OK().Invoke();
    end;
}
