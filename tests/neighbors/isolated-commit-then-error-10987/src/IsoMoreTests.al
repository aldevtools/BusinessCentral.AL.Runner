// More commits in an isolated event's subscriber that fails (al-runner issue 10987): an instance import, reports, and what runs under
// TransactionModel::None. The cells of corpus PR 2466, "TxB Ic Tests". The answer is the last error, then the rows beside the caller's.
codeunit 77120 "NB IsoMore Publisher"
{
    procedure Raise(Scenario: Code[10])
    begin
        OnCell(Scenario);
    end;

    [IntegrationEvent(false, false, true)]
    local procedure OnCell(Scenario: Code[10])
    begin
    end;
}

codeunit 77121 "NB IsoMore Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB IsoMore Publisher", 'OnCell', '', false, false)]
    local procedure OnCell(Scenario: Code[10])
    var
        Subscriber: Codeunit "NB IsoRun Subscriber";
        Card: TestPage "NB IsoMore Card";
        Kind: Code[10];
    begin
        Kind := DelChr(Scenario, '<', 'K');
        case Kind of
            'I1', 'I2', 'N2':
                Import(Kind);
            'Q1':
                Report.Run(Report::"NB IsoMore Snapshot");
            'Q5':
                Report.Run(Report::"NB IsoMore Snapshot Modify");
            'Q6':
                Report.Run(Report::"NB IsoMore Snapshot Delete");
            'Q3':
                Report.Run(Report::"NB IsoMore Req");
            'Q4':
                Report.Run(Report::"NB IsoMore Req Update");
            'N1':
                Codeunit.Run(Codeunit::"NB IsoRun X30");
            'N3':
                begin
                    Card.OpenView();
                    Card.WriteRow.Invoke();
                    Card.Close();
                end;
            'N4':
                Report.Run(Report::"NB IsoMore Plain");
            'N6':
                if Codeunit.Run(Codeunit::"NB IsoRun X30") then;
        end;
        Subscriber.Put(20, 'subscriber');
        if Kind = 'N7' then begin
            Commit();
            Subscriber.Put(21, 'subscriber');
        end;
        if Kind = Scenario then
            Error('fails');
    end;

    local procedure Import(Kind: Code[10])
    var
        Payload: Record "NB IsoRun Payload" temporary;
        Rows: XmlPort "NB IsoRun Import";
        InStr: InStream;
        OutStr: OutStream;
    begin
        Payload.Data.CreateOutStream(OutStr);
        OutStr.WriteText('<?xml version="1.0" encoding="UTF-8"?><Rows><Row><EntryNo>30</EntryNo><Source>import</Source></Row></Rows>');
        Payload.Data.CreateInStream(InStr);
        if Kind = 'N2' then begin
            Xmlport.Import(Xmlport::"NB IsoRun Import", InStr);
            exit;
        end;
        Rows.SetSource(InStr);
        if Kind = 'I2' then
            Rows.Import()
        else
            if Rows.Import() then;
    end;
}

// The caller's rows, in a used Codeunit.Run: the body of a test under TransactionModel::None cannot write.
codeunit 77122 "NB IsoMore Seeder"
{
    trigger OnRun()
    var
        Row: Record "NB IsoRun Row";
        Subscriber: Codeunit "NB IsoRun Subscriber";
        i: Integer;
    begin
        Row.DeleteAll();
        for i := 1 to 3 do
            Subscriber.Put(i, 'caller');
    end;
}

page 77123 "NB IsoMore Card"
{
    PageType = Card;

    actions
    {
        area(Processing)
        {
            action(WriteRow)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Subscriber: Codeunit "NB IsoRun Subscriber";
                begin
                    Subscriber.Put(30, 'page');
                end;
            }
        }
    }
}

report 77124 "NB IsoMore Snapshot"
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
            var
                Subscriber: Codeunit "NB IsoRun Subscriber";
            begin
                Subscriber.Put(30, 'report');
            end;
        }
    }
}

report 77125 "NB IsoMore Plain"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Loop; Integer)
        {
            DataItemTableView = sorting(Number) where(Number = const(1));

            trigger OnAfterGetRecord()
            var
                Subscriber: Codeunit "NB IsoRun Subscriber";
            begin
                Subscriber.Put(30, 'report');
            end;
        }
    }
}

report 77126 "NB IsoMore Req"
{
    ProcessingOnly = true;

    dataset
    {
        dataitem(Loop; Integer)
        {
            DataItemTableView = sorting(Number) where(Number = const(1));

            trigger OnAfterGetRecord()
            var
                Subscriber: Codeunit "NB IsoRun Subscriber";
            begin
                Subscriber.Put(30, 'report');
            end;
        }
    }
}

report 77127 "NB IsoMore Req Update"
{
    ProcessingOnly = true;
    TransactionType = Update;

    dataset
    {
        dataitem(Loop; Integer)
        {
            DataItemTableView = sorting(Number) where(Number = const(1));

            trigger OnAfterGetRecord()
            var
                Subscriber: Codeunit "NB IsoRun Subscriber";
            begin
                Subscriber.Put(30, 'report');
            end;
        }
    }
}

report 77129 "NB IsoMore Snapshot Modify"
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
            var
                Row: Record "NB IsoRun Row";
            begin
                Row.Get(1);
                Row.Source := 'report';
                Row.Modify();
            end;
        }
    }
}

report 77130 "NB IsoMore Snapshot Delete"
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
            var
                Row: Record "NB IsoRun Row";
            begin
                Row.Get(1);
                Row.Delete();
            end;
        }
    }
}

codeunit 77128 "NB IsoMore Tests"
{
    Subtype = Test;

    local procedure Check(Scenario: Code[10]; Expected: Text)
    var
        Row: Record "NB IsoRun Row";
        Publisher: Codeunit "NB IsoMore Publisher";
        Got: Text;
    begin
        if not Codeunit.Run(Codeunit::"NB IsoMore Seeder") then
            Error('not seeded: %1', GetLastErrorText());
        ClearLastError();
        Publisher.Raise(Scenario);
        Got := GetLastErrorText() + ':';
        if Row.FindSet() then
            repeat
                if Row."Entry No." > 3 then
                    Got += ' ' + Format(Row."Entry No.") + '=' + Row.Source;
            until Row.Next() = 0;
        if Got <> Expected then
            Error('expected %1, got %2', Expected, Got);
    end;

    local procedure CheckTry(Scenario: Code[10])
    var
        Row: Record "NB IsoRun Row";
    begin
        if not Codeunit.Run(Codeunit::"NB IsoMore Seeder") then
            Error('not seeded: %1', GetLastErrorText());
        if not TryRaise(Scenario) then
            Error('the TryFunction returned false');
        Row.SetFilter("Entry No.", '>3');
        if not Row.IsEmpty() then
            Error('the row is there');
    end;

    [TryFunction]
    local procedure TryRaise(Scenario: Code[10])
    var
        Publisher: Codeunit "NB IsoMore Publisher";
    begin
        Publisher.Raise(Scenario);
    end;

    // I1
    [Test]
    procedure UsedInstanceImportStays()
    begin
        Check('I1', 'fails: 30=import');
    end;

    // I2
    [Test]
    procedure StatementInstanceImportIsUndone()
    begin
        Check('I2', 'fails:');
    end;

    // Q1
    [Test]
    procedure SnapshotReportCannotWrite()
    begin
        Check('Q1', 'Write operations in the database (INSERT, DELETE, and MODIFY) are not allowed for the selected transaction type.:');
    end;

    // Q5
    [Test]
    procedure SnapshotReportCannotModify()
    begin
        Check('Q5', 'Write operations in the database (INSERT, DELETE, and MODIFY) are not allowed for the selected transaction type.:');
    end;

    // Q6
    [Test]
    procedure SnapshotReportCannotDelete()
    begin
        Check('Q6', 'Write operations in the database (INSERT, DELETE, and MODIFY) are not allowed for the selected transaction type.:');
    end;

    // Q3
    [Test]
    [HandlerFunctions('PageQ3')]
    procedure RequestPageReportStays()
    begin
        Check('Q3', 'fails: 30=report');
    end;

    // Q4
    [Test]
    [HandlerFunctions('PageQ4')]
    procedure RequestPageUpdateReportStays()
    begin
        Check('Q4', 'fails: 30=report');
    end;

    // N1
    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure None_StatementRunIsUndone()
    begin
        Check('N1', 'fails:');
    end;

    // N2
    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure None_StatementImportIsUndone()
    begin
        Check('N2', 'fails:');
    end;

    // N3
    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure None_PageActionIsUndone()
    begin
        Check('N3', 'fails:');
    end;

    // N4
    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure None_ReportIsUndone()
    begin
        Check('N4', 'fails:');
    end;

    // N5
    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure None_InsertIsUndone()
    begin
        Check('N5', 'fails:');
    end;

    // N6
    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure None_UsedRunStays()
    begin
        Check('N6', 'fails: 30=run');
    end;

    // N7
    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure None_CommittedInsertStays()
    begin
        Check('N7', 'fails: 20=subscriber');
    end;

    // KI1
    [Test]
    procedure UsedInstanceImportWithoutError()
    begin
        Check('KI1', ': 20=subscriber 30=import');
    end;

    // KN1
    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure None_StatementRunWithoutError()
    begin
        Check('KN1', ': 20=subscriber 30=run');
    end;

    // KN2
    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure None_StatementImportWithoutError()
    begin
        Check('KN2', ': 20=subscriber 30=import');
    end;

    // KN3
    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure None_PageActionWithoutError()
    begin
        Check('KN3', ': 20=subscriber 30=page');
    end;

    // KN4
    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure None_ReportWithoutError()
    begin
        Check('KN4', ': 20=subscriber 30=report');
    end;

    // KN5
    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure None_InsertWithoutError()
    begin
        Check('KN5', ': 20=subscriber');
    end;

    // T5 of corpus PR 2514 under None: a TryFunction whose result is used refuses the subscriber's write. The text of the swallowed error
    // is not read.
    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure None_UsedTryWritesNothing()
    begin
        CheckTry('KN5');
    end;

    [RequestPageHandler]
    procedure PageQ3(var RequestPage: TestRequestPage "NB IsoMore Req")
    begin
        RequestPage.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure PageQ4(var RequestPage: TestRequestPage "NB IsoMore Req Update")
    begin
        RequestPage.OK().Invoke();
    end;
}
