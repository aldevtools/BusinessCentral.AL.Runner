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
        layout
        {
            area(Content)
            {
                field(Entry; Entry)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        if Place.Get() = 'validate' then
                            Place.Write(2);
                    end;
                }
            }
        }
        trigger OnOpenPage()
        begin
            if Place.Get() in ['open', 'open+data'] then
                Place.Write(2);
        end;

        trigger OnClosePage()
        begin
            if Place.Get() = 'close' then
                Place.Write(2);
        end;
    }
    var
        Place: Codeunit "NB Snap Place";
        Entry: Text;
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

// A subscriber and two table triggers that write a row, for the handler to set off.
table 77132 "NB Snap Trigger"
{
    TableType = Temporary;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Entry; Integer)
        {
            trigger OnValidate()
            var
                Place: Codeunit "NB Snap Place";
            begin
                Place.Write(2);
            end;
        }
    }
    keys { key(PK; Id) { } }
    trigger OnInsert()
    var
        Place: Codeunit "NB Snap Place";
    begin
        Place.Write(2);
    end;
}
codeunit 77136 "NB Snap Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB Snap Tests", OnHandler, '', false, false)]
    local procedure WriteRow()
    var
        Place: Codeunit "NB Snap Place";
    begin
        Place.Write(2);
    end;
}

codeunit 77135 "NB Snap Writer"
{
    trigger OnRun()
    var
        Place: Codeunit "NB Snap Place";
    begin
        Place.Write(2);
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

    [Test]
    [HandlerFunctions('PageOk')]
    procedure HandlerSetsField()
    begin
        At('validate', Report::"NB Snap Page Report", ': 1 2');
    end;

    [Test]
    [HandlerFunctions('PageOk')]
    procedure HandlerCloses()
    begin
        At('close', Report::"NB Snap Page Report", ': 1 2');
    end;

    [Test]
    [HandlerFunctions('PageOk')]
    procedure HandlerRunsCodeunit()
    begin
        At('run', Report::"NB Snap Page Report", ': 1 2');
    end;

    [Test]
    [HandlerFunctions('PageOk')]
    procedure HandlerRunsCodeunitUsed()
    begin
        At('run used', Report::"NB Snap Page Report", ': 1 2');
    end;

    [Test]
    [HandlerFunctions('PageOk')]
    procedure HandlerRunsThenWrites()
    begin
        At('run+write', Report::"NB Snap Page Report", 'DB:BWTMissing: 1 2');
    end;

    [Test]
    [HandlerFunctions('PageOk')]
    procedure HandlerTries()
    begin
        At('try', Report::"NB Snap Page Report", 'TryFunctionWrite: 1');
    end;

    [Test]
    [HandlerFunctions('PageOk')]
    procedure HandlerWritesItself()
    begin
        At('own', Report::"NB Snap Page Report", 'DB:BWTMissing: 1');
    end;

    [Test]
    [HandlerFunctions('PageOk')]
    procedure HandlerRaisesEvent()
    begin
        At('event', Report::"NB Snap Page Report", 'DB:BWTMissing: 1');
    end;

    [Test]
    [HandlerFunctions('PageOk')]
    procedure HandlerValidates()
    begin
        At('trigger', Report::"NB Snap Page Report", 'DB:BWTMissing: 1');
    end;

    [Test]
    [HandlerFunctions('PageOk')]
    procedure HandlerInsertsTrue()
    begin
        At('insert true', Report::"NB Snap Page Report", 'DB:BWTMissing: 1');
    end;

    [Test]
    [HandlerFunctions('PageOk')]
    procedure HandlerTruncates()
    begin
        At('truncate', Report::"NB Snap Page Report", 'DB:BWTMissing: 1');
    end;

    [IntegrationEvent(false, false)]
    local procedure OnHandler()
    begin
    end;

    [TryFunction]
    local procedure TryWrite()
    var
        Row: Record "NB IsoRun Row";
    begin
        Row."Entry No." := 2;
        Row.Insert();
    end;

    [RequestPageHandler]
    procedure PageOk(var Page: TestRequestPage "NB Snap Page Report")
    var
        Row: Record "NB IsoRun Row";
        WithTriggers: Record "NB Snap Trigger";
        Place: Codeunit "NB Snap Place";
    begin
        case Place.Get() of
            'own':
                begin
                    Row."Entry No." := 2;
                    Row.Insert();
                end;
            'event':
                OnHandler();
            'trigger':
                WithTriggers.Validate(Entry, 1);
            'insert true':
                WithTriggers.Insert(true);
            'truncate':
                Row.Truncate();
            'handler':
                Place.Write(2);
            'validate':
                Page.Entry.SetValue('x');
            'run':
                Codeunit.Run(Codeunit::"NB Snap Writer");
            'run used':
                if not Codeunit.Run(Codeunit::"NB Snap Writer") then
                    Error(GetLastErrorText());
            'run+write':
                begin
                    Codeunit.Run(Codeunit::"NB Snap Writer");
                    Place.Write(3);
                end;
            'try':
                if TryWrite() then;
        end;
        Page.OK().Invoke();
    end;
}
