// Neighbors of the dropped Close relabel of the OpenNew rule for pages whose OnOpenPage inserted rows (runner PR 10327,
// review round 3): each test ends in a Close whose insert hits the row OnOpenPage inserted, and keeps main's result.

table 74850 "N3 Coded"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Code; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Label; Text[30]) { DataClassification = SystemMetadata; }
    }
    keys { key(PK; Code) { Clustered = true; } }
}

table 74851 "N3 Guided"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Guid) { DataClassification = SystemMetadata; }
        field(2; Label; Text[30]) { DataClassification = SystemMetadata; }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

page 74852 "N3 Card Temp Code"
{
    PageType = Card;
    SourceTable = "N3 Coded";
    SourceTableTemporary = true;
    layout
    {
        area(Content)
        {
            field(KeyCtl; Rec.Code) { ApplicationArea = All; }
            field(LabelCtl; Rec.Label) { ApplicationArea = All; }
        }
    }
    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.Code := 'A';
        Rec.Insert();
    end;
}

page 74853 "N3 List Temp Guid"
{
    PageType = List;
    SourceTable = "N3 Guided";
    SourceTableTemporary = true;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(LabelCtl; Rec.Label) { ApplicationArea = All; }
            }
        }
    }
    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.Insert();
    end;
}

page 74854 "N3 ListPlus Temp Code"
{
    PageType = ListPlus;
    SourceTable = "N3 Coded";
    SourceTableTemporary = true;
    layout
    {
        area(Content)
        {
            field(KeyCtl; Rec.Code) { ApplicationArea = All; }
            field(LabelCtl; Rec.Label) { ApplicationArea = All; }
        }
    }
    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.Code := 'A';
        Rec.Insert();
    end;
}

codeunit 74860 "N3 OpenNew Tests"
{
    Subtype = Test;

    [Test]
    procedure CardTempCode_NoEditThenClose()
    var
        P: TestPage "N3 Card Temp Code";
    begin
        // Control: no edit, so no insert at Close; passes on both sides.
        P.OpenNew();
        P.Close();
    end;

    [Test]
    procedure CardTempCode_KeyOnlyThenClose()
    var
        P: TestPage "N3 Card Temp Code";
    begin
        P.OpenNew();
        P.KeyCtl.SetValue('A');
        asserterror P.Close();
        Error('close=%1:%2', GetLastErrorCode(), GetLastErrorText());
    end;

    [Test]
    procedure ListTempGuid_LabelThenClose()
    var
        P: TestPage "N3 List Temp Guid";
    begin
        P.OpenNew();
        P.LabelCtl.SetValue('Draft');
        asserterror P.Close();
        Error('close=%1:%2', GetLastErrorCode(), GetLastErrorText());
    end;

    [Test]
    procedure ListPlusTempCode_KeyLabelThenClose()
    var
        P: TestPage "N3 ListPlus Temp Code";
        R: Text;
    begin
        P.OpenNew();
        P.KeyCtl.SetValue('A');
        asserterror P.LabelCtl.SetValue('Draft');
        R := 'set=' + GetLastErrorCode();
        asserterror P.Close();
        Error('%1 close=%2:%3', R, GetLastErrorCode(), GetLastErrorText());
    end;
}
