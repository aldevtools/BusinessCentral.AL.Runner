// The commits that are no Commit() statement in an isolated event's subscriber that fails (al-runner issue 10987): a used Codeunit.Run and a
// used Xmlport.Import. The cells of corpus PR 2455, "TxB Run Commit Tests". The answer is the last error, then the rows beside the caller's.
table 77108 "NB IsoRun Row"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Source; Text[30]) { }
    }
    keys { key(PK; "Entry No.") { } }
}

table 77109 "NB IsoRun Payload"
{
    fields { field(1; Id; Integer) { } field(2; Data; Blob) { } }
    keys { key(PK; Id) { } }
}

codeunit 77110 "NB IsoRun Publisher"
{
    procedure Raise(Scenario: Code[10])
    begin
        OnRunCell(Scenario);
    end;

    [IntegrationEvent(false, false, true)]
    local procedure OnRunCell(Scenario: Code[10])
    begin
    end;
}

codeunit 77111 "NB IsoRun Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB IsoRun Publisher", 'OnRunCell', '', false, false)]
    local procedure OnRunCell(Scenario: Code[10])
    begin
        if Scenario in ['R3', 'R4', 'R6', 'K3', 'XI2'] then begin
            Put(10, 'subscriber');
            Commit();
        end;
        case Scenario of
            'R1', 'R3', 'K1', 'K3':
                if Codeunit.Run(Codeunit::"NB IsoRun X30") then;
            'R2', 'R4':
                if Codeunit.Run(Codeunit::"NB IsoRun Nothing") then;
            'R5', 'R6':
                if Codeunit.Run(Codeunit::"NB IsoRun X30 Fail") then;
            'R7':
                begin
                    if Codeunit.Run(Codeunit::"NB IsoRun X30") then;
                    if Codeunit.Run(Codeunit::"NB IsoRun X31") then;
                end;
            'R8':
                if Codeunit.Run(Codeunit::"NB IsoRun Commits") then;
            'R9':
                OneDown();
            'R10':
                Codeunit.Run(Codeunit::"NB IsoRun X30");
            'R11':
                begin
                    Put(10, 'subscriber');
                    Codeunit.Run(Codeunit::"NB IsoRun X30");
                end;
            'XI1', 'XI2', 'XI3', 'XI4', 'XK1':
                Import(Scenario);
        end;
        if Scenario in ['R2', 'R3', 'R4', 'R5', 'R6', 'K3', 'XI1', 'XI2', 'XI4', 'XK1'] then
            Put(20, 'subscriber');
        if not (Scenario in ['K1', 'K3', 'XK1']) then
            Error('fails');
    end;

    local procedure OneDown()
    begin
        TwoDown();
    end;

    local procedure TwoDown()
    begin
        if Codeunit.Run(Codeunit::"NB IsoRun X30") then;
    end;

    // XI3 as a statement; XI4 fails at its second row.
    local procedure Import(Scenario: Code[10])
    var
        Payload: Record "NB IsoRun Payload" temporary;
        InStr: InStream;
        OutStr: OutStream;
    begin
        Payload.Data.CreateOutStream(OutStr);
        OutStr.WriteText('<?xml version="1.0" encoding="UTF-8"?><Rows><Row><EntryNo>30</EntryNo><Source>import</Source></Row>');
        if Scenario = 'XI4' then
            OutStr.WriteText('<Row><EntryNo>NotAnInteger</EntryNo><Source>import</Source></Row>');
        OutStr.WriteText('</Rows>');
        Payload.Data.CreateInStream(InStr);
        if Scenario = 'XI3' then
            Xmlport.Import(Xmlport::"NB IsoRun Import", InStr)
        else
            if Xmlport.Import(Xmlport::"NB IsoRun Import", InStr) then;
    end;

    procedure Put(EntryNo: Integer; Source: Text[30])
    var
        Row: Record "NB IsoRun Row";
    begin
        Row."Entry No." := EntryNo;
        Row.Source := Source;
        Row.Insert();
    end;
}

codeunit 77112 "NB IsoRun X30"
{
    trigger OnRun()
    var
        Subscriber: Codeunit "NB IsoRun Subscriber";
    begin
        Subscriber.Put(30, 'run');
    end;
}

codeunit 77113 "NB IsoRun X31"
{
    trigger OnRun()
    var
        Subscriber: Codeunit "NB IsoRun Subscriber";
    begin
        Subscriber.Put(31, 'run');
    end;
}

codeunit 77114 "NB IsoRun X30 Fail"
{
    trigger OnRun()
    var
        Subscriber: Codeunit "NB IsoRun Subscriber";
    begin
        Subscriber.Put(30, 'run');
        Error('run fails');
    end;
}

codeunit 77115 "NB IsoRun Commits"
{
    trigger OnRun()
    var
        Subscriber: Codeunit "NB IsoRun Subscriber";
    begin
        Subscriber.Put(30, 'run');
        Commit();
        Subscriber.Put(31, 'run');
    end;
}

codeunit 77116 "NB IsoRun Nothing"
{
    trigger OnRun()
    begin
    end;
}

xmlport 77117 "NB IsoRun Import"
{
    Direction = Import;
    Format = Xml;
    UseRequestPage = false;

    schema
    {
        textelement(Rows)
        {
            tableelement(Row; "NB IsoRun Row")
            {
                fieldelement(EntryNo; Row."Entry No.") { }
                fieldelement(Source; Row.Source) { }
            }
        }
    }
}

codeunit 77118 "NB IsoRun Tests"
{
    Subtype = Test;

    local procedure Rows(Scenario: Code[10]): Text
    var
        Row: Record "NB IsoRun Row";
        Publisher: Codeunit "NB IsoRun Publisher";
        Subscriber: Codeunit "NB IsoRun Subscriber";
        Listed: Text;
        i: Integer;
    begin
        Row.DeleteAll();
        for i := 1 to 3 do
            Subscriber.Put(i, 'caller');
        Commit();
        ClearLastError();
        Publisher.Raise(Scenario);
        Listed := GetLastErrorText() + ':';
        if Row.FindSet() then
            repeat
                if Row."Entry No." > 3 then
                    Listed += ' ' + Format(Row."Entry No.") + '=' + Row.Source;
            until Row.Next() = 0;
        exit(Listed);
    end;

    local procedure Check(Scenario: Code[10]; Expected: Text)
    var
        Got: Text;
    begin
        Got := Rows(Scenario);
        if Got <> Expected then
            Error('expected %1, got %2', Expected, Got);
    end;

    // R1
    [Test]
    procedure UsedRunStays()
    begin
        Check('R1', 'fails: 30=run');
    end;

    // R2
    [Test]
    procedure UsedRunThatWritesNothingKeepsNothing()
    begin
        Check('R2', 'fails:');
    end;

    // R3
    [Test]
    procedure CommitThenUsedRunBothStay()
    begin
        Check('R3', 'fails: 10=subscriber 30=run');
    end;

    // R4
    [Test]
    procedure CommitThenUsedRunThatWritesNothing()
    begin
        Check('R4', 'fails: 10=subscriber');
    end;

    // R5
    [Test]
    procedure UsedRunThatFails()
    begin
        Check('R5', 'fails:');
    end;

    // R6
    [Test]
    procedure CommitThenUsedRunThatFails()
    begin
        Check('R6', 'fails: 10=subscriber');
    end;

    // R7
    [Test]
    procedure TwoUsedRunsStay()
    begin
        Check('R7', 'fails: 30=run 31=run');
    end;

    // R8
    [Test]
    procedure CommitInsideAUsedRun()
    begin
        Check('R8', 'fails: 30=run 31=run');
    end;

    // R9
    [Test]
    procedure UsedRunTwoHelpersDownStays()
    begin
        Check('R9', 'fails: 30=run');
    end;

    // R10
    [Test]
    procedure StatementRunIsUndone()
    begin
        Check('R10', 'fails:');
    end;

    // R11
    [Test]
    procedure InsertThenStatementRunIsUndone()
    begin
        Check('R11', 'fails:');
    end;

    // K1
    [Test]
    procedure UsedRunWithoutError()
    begin
        Check('K1', ': 30=run');
    end;

    // K3
    [Test]
    procedure CommitThenUsedRunWithoutError()
    begin
        Check('K3', ': 10=subscriber 20=subscriber 30=run');
    end;

    // XI1
    [Test]
    procedure UsedImportStays()
    begin
        Check('XI1', 'fails: 30=import');
    end;

    // XI2
    [Test]
    procedure CommitThenUsedImportBothStay()
    begin
        Check('XI2', 'fails: 10=subscriber 30=import');
    end;

    // XI3
    [Test]
    procedure StatementImportIsUndone()
    begin
        Check('XI3', 'fails:');
    end;

    // XI4
    [Test]
    procedure UsedImportThatFails()
    begin
        Check('XI4', 'fails:');
    end;

    // XK1
    [Test]
    procedure UsedImportWithoutError()
    begin
        Check('XK1', ': 20=subscriber 30=import');
    end;
}
