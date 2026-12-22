// Where a report of TransactionType = Snapshot may write (corpus PR 2472, ReportSnapshotWritePlaces.al): its OnInitReport, a write
// pending in the caller, its request page and the handler of that page. The answer is the error code, then the numbers of the rows.
report 77131 "NB Snap Init Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    TransactionType = Snapshot;
    dataset
    {
        dataitem(Loop; Integer)
        {
            DataItemTableView = sorting(Number) where(Number = const(1));
            trigger OnAfterGetRecord()
            begin
                if Place.Get() = 'open+data' then
                    Place.Write(3);
            end;
        }
    }
    var
        Place: Codeunit "NB Snap Place";
    trigger OnInitReport()
    begin
        if Place.Get() = 'init' then
            Place.Write(2);
    end;
}
report 77132 "NB Snap Page Report"
{
    ProcessingOnly = true;
    TransactionType = Snapshot;
    dataset
    {
        dataitem(Loop; Integer)
        {
            DataItemTableView = sorting(Number) where(Number = const(1));
            trigger OnAfterGetRecord()
            begin
                if Place.Get() = 'open+data' then
                    Place.Write(3);
            end;
        }
    }
    requestpage
    {
        trigger OnOpenPage()
        begin
            if Place.Get() in ['open', 'open+data'] then
                Place.Write(2);
        end;
    }
    var
        Place: Codeunit "NB Snap Place";
    trigger OnInitReport()
    begin
        if Place.Get() = 'init' then
            Place.Write(2);
    end;
}
codeunit 77133 "NB Snap Place"
{
    SingleInstance = true;

    var
        Value: Text;

    procedure Set(NewValue: Text)
    begin
        Value := NewValue;
    end;

    procedure Get(): Text
    begin
        exit(Value);
    end;

    procedure Write(EntryNo: Integer)
    var
        Row: Record "NB IsoRun Row";
    begin
        Row."Entry No." := EntryNo;
        Row.Insert();
    end;
}

codeunit 77134 "NB Snap Tests"
{
    Subtype = Test;

    local procedure At(NewPlace: Text; ReportId: Integer; Want: Text)
    var
        Row: Record "NB IsoRun Row";
        Place: Codeunit "NB Snap Place";
        Got: Text;
    begin
        Row.DeleteAll();
        Place.Set('');
        Place.Write(1);
        Commit();
        ClearLastError();
        Place.Set(NewPlace);
        if NewPlace = 'pending' then
            Place.Write(2);
        if Want.StartsWith(':') then
            Report.Run(ReportId)
        else
            asserterror Report.Run(ReportId);
        Got := GetLastErrorCode() + ':';
        if Row.FindSet() then
            repeat
                Got += ' ' + Format(Row."Entry No.");
            until Row.Next() = 0;
        if Got <> Want then
            Error('got %1, expected %2', Got, Want);
    end;

    [Test]
    [HandlerFunctions('PageOk')]
    procedure OnOpenPage()
    begin
        At('open', Report::"NB Snap Page Report", ': 1 2');
    end;

    [Test]
    [HandlerFunctions('PageOk')]
    procedure OnOpenPageThenData()
    begin
        At('open+data', Report::"NB Snap Page Report", 'DB:TransActionIsReadOnly: 1 2');
    end;

    [Test]
    [HandlerFunctions('PageOk')]
    procedure RequestPageHandler()
    begin
        At('handler', Report::"NB Snap Page Report", 'DB:BWTMissing: 1');
    end;

    [Test]
    procedure OnInitReport()
    begin
        At('init', Report::"NB Snap Init Report", 'DB:Ok: 1');
    end;

    [Test]
    procedure PendingInCaller()
    begin
        At('pending', Report::"NB Snap Init Report", 'DB:Ok: 1');
    end;

    [RequestPageHandler]
    procedure PageOk(var Page: TestRequestPage "NB Snap Page Report")
    var
        Place: Codeunit "NB Snap Place";
    begin
        if Place.Get() = 'handler' then
            Place.Write(2);
        Page.OK().Invoke();
    end;
}
