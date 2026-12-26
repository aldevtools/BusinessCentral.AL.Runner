// The host edit is stored at the first call on a part, main stored it at the next write or action on a part, or at Close. Readers
// of the note this leaves (al-vm pages/early_stored_host.rs): the assumption is taken only where the earlier store can be seen.

table 62590 "ESH Host"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 62591 "ESH Line"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Doc No."; Code[10]) { }
        field(2; "Line No."; Integer) { }
        field(3; Amount; Integer) { }
    }
    keys { key(PK; "Doc No.", "Line No.") { Clustered = true; } }
}

table 62592 "ESH Stats"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; "New Hosts"; Integer) { FieldClass = FlowField; CalcFormula = count("ESH Host" where(Name = const('new'))); }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

page 62590 "ESH Lines"
{
    PageType = ListPart;
    SourceTable = "ESH Line";
    layout
    {
        area(Content) { repeater(R) { field(Amount; Rec.Amount) { ApplicationArea = All; } } }
    }
}

page 62591 "ESH Document"
{
    PageType = Document;
    SourceTable = "ESH Host";
    layout
    {
        area(Content)
        {
            field(Name; Rec.Name) { ApplicationArea = All; }
            part(Lines; "ESH Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
            part(More; "ESH Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

codeunit 62590 "ESH Tests"
{
    Subtype = Test;

    local procedure FirstCall(var P: TestPage "ESH Document"; EndTransaction: Boolean)
    var
        Host: Record "ESH Host";
        Line: Record "ESH Line";
    begin
        Host.DeleteAll();
        Line.DeleteAll();
        Host."No." := 'H1';
        Host.Name := 'old';
        Host.Insert();
        Line."Doc No." := 'H1';
        Line."Line No." := 10;
        Line.Insert();
        Line."Line No." := 20;
        Line.Insert();
        if EndTransaction then
            Commit();
        P.OpenEdit();
        P.Name.SetValue('new');
        P.Lines.GoToKey('H1', 20);
    end;

    local procedure Stored(Name: Text; Amount: Integer)
    var
        Host: Record "ESH Host";
        Line: Record "ESH Line";
    begin
        Host.Get('H1');
        Line.Get('H1', 20);
        if (Host.Name <> Name) or (Line.Amount <> Amount) then
            Error('%1/%2', Host.Name, Line.Amount);
    end;

    [Test]
    procedure PartWriteFollows()
    var
        P: TestPage "ESH Document";
    begin
        FirstCall(P, false);
        P.Lines.Amount.SetValue(22);
        P.Close();
        Stored('new', 22);
    end;

    [Test]
    procedure PartWriteFollows_AfterCommit()
    var
        P: TestPage "ESH Document";
    begin
        FirstCall(P, true);
        P.Lines.Amount.SetValue(22);
        P.Close();
        Stored('new', 22);
    end;

    [Test]
    procedure CloseFollows()
    var
        P: TestPage "ESH Document";
    begin
        FirstCall(P, false);
        P.Close();
        Stored('new', 0);
    end;

    [Test]
    procedure HostRowReadBetween()
    var
        P: TestPage "ESH Document";
    begin
        FirstCall(P, false);
        Stored('new', 0);
        P.Lines.Amount.SetValue(22);
        P.Close();
        Stored('new', 22);
    end;

    [Test]
    procedure HostRowReadByRecordRefBetween()
    var
        P: TestPage "ESH Document";
        Host: RecordRef;
        Name: Text;
    begin
        FirstCall(P, false);
        Host.Open(Database::"ESH Host");
        Host.FindFirst();
        Name := Host.Field(2).Value();
        P.Lines.Amount.SetValue(22);
        P.Close();
        if Name <> 'new' then
            Error(Name);
    end;

    [Test]
    procedure TemporaryFlowFieldReadBetween()
    var
        P: TestPage "ESH Document";
        TempStats: Record "ESH Stats" temporary;
    begin
        FirstCall(P, false);
        TempStats.CalcFields("New Hosts");
        P.Lines.Amount.SetValue(22);
        P.Close();
        if TempStats."New Hosts" <> 1 then
            Error('%1', TempStats."New Hosts");
    end;

    [Test]
    procedure HostRowsModifiedBetween()
    var
        P: TestPage "ESH Document";
        Host: Record "ESH Host";
    begin
        FirstCall(P, false);
        Host.ModifyAll(Name, 'code');
        P.Close();
        Stored('code', 0);
    end;

    [Test]
    procedure HostEditedAgainBetween()
    var
        P: TestPage "ESH Document";
    begin
        FirstCall(P, false);
        P.Name.SetValue('newer');
        P.Close();
        Stored('newer', 0);
    end;

    [Test]
    procedure OtherPartReadBetween()
    var
        P: TestPage "ESH Document";
    begin
        FirstCall(P, false);
        P.More.Amount.AssertEquals(0);
        P.Close();
        Stored('new', 0);
    end;

    [Test]
    procedure CommitBetween_ThenRollback()
    var
        P: TestPage "ESH Document";
    begin
        FirstCall(P, false);
        Commit();
        P.Lines.Amount.SetValue(22);
        asserterror Error('');
        Stored('new', 0);
    end;

    [Test]
    procedure TransactionAskedBetween()
    var
        P: TestPage "ESH Document";
        Open: Boolean;
    begin
        FirstCall(P, true);
        Open := Database.IsInWriteTransaction();
        P.Lines.Amount.SetValue(22);
        P.Close();
        if not Open then
            Error('no write transaction');
        Stored('new', 22);
    end;
}
