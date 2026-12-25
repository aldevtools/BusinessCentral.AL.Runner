codeunit 78630 "NB OVW Tests"
{
    // Views without rows and ConfirmationDialogs over temporary tables. The cells of each test are in corpus PR 2633
    // ("LT OVN View Tests").
    Subtype = Test;

    var
        Row: Record "NB OVW Row";

    local procedure Seed()
    begin
        Row.DeleteAll();
        Row."No." := 'B1';
        Row.Insert();
        Row."No." := 'B2';
        Row.Insert();
    end;

    local procedure Is(Got: Text; Expected: Text)
    begin
        if Got <> Expected then
            Error('got [%1], expected [%2]', Got, Expected);
    end;

    local procedure Has(Part: Text)
    begin
        if StrPos(GetLastErrorText(), Part) = 0 then
            Error('got [%1], expected [%2]', GetLastErrorText(), Part);
    end;

    [Test]
    procedure Served_ListFiltered_Text()
    var
        P: TestPage "NB OVW List";
    begin
        Seed();
        P.OpenEdit();
        P.Filter.SetFilter("No.", 'ZZ');
        P.T.SetValue('abcd');
        Is(P.T.Value(), 'abcd');
        asserterror P.Close();
        Has('The length of the string is 4');
    end;

    [Test]
    procedure Served_ListNewFiltered_Text()
    var
        P: TestPage "NB OVW List";
    begin
        Seed();
        P.OpenNew();
        P.Filter.SetFilter("No.", 'ZZ');
        P.T.SetValue('abcd');
        Is(P.T.Value(), 'abcd');
        asserterror P.Close();
        Has('The length of the string is 4');
    end;

    [Test]
    procedure Served_PartLinkEmpty_Text()
    var
        P: TestPage "NB OVW Host";
    begin
        Seed();
        P.OpenEdit();
        P.GoToKey('B1');
        P.Lines.T.SetValue('abcd');
        Is(P.Lines.T.Value(), 'abcd');
        asserterror P.Close();
        Has('The length of the string is 4');
    end;

    [Test]
    procedure Served_PartFiltered_Text()
    var
        P: TestPage "NB OVW Host";
    begin
        Seed();
        P.OpenEdit();
        P.GoToKey('B2');
        P.Lines.Filter.SetFilter(LineNo, '99');
        P.Lines.T.SetValue('abcd');
        Is(P.Lines.T.Value(), 'abcd');
        asserterror P.Close();
        Has('The length of the string is 4');
    end;

    [Test]
    procedure Served_ListFiltered_Int()
    var
        P: TestPage "NB OVW List";
    begin
        Seed();
        P.OpenEdit();
        P.Filter.SetFilter("No.", 'ZZ');
        P.C.SetValue(12345);
        Is(P.C.Value(), '12345');
        asserterror P.Close();
        Has('The length of the string is 5');
    end;

    [Test]
    procedure Served_ListNewFiltered_Int()
    var
        P: TestPage "NB OVW List";
    begin
        Seed();
        P.OpenNew();
        P.Filter.SetFilter("No.", 'ZZ');
        P.C.SetValue(12345);
        Is(P.C.Value(), '12345');
        asserterror P.Close();
        Has('The length of the string is 5');
    end;

    [Test]
    procedure Served_PartLinkEmpty_Int()
    var
        P: TestPage "NB OVW Host";
    begin
        Seed();
        P.OpenEdit();
        P.GoToKey('B1');
        P.Lines.C.SetValue(12345);
        Is(P.Lines.C.Value(), '12345');
        asserterror P.Close();
        Has('The length of the string is 5');
    end;

    [Test]
    procedure Served_PartFiltered_Int()
    var
        P: TestPage "NB OVW Host";
    begin
        Seed();
        P.OpenEdit();
        P.GoToKey('B2');
        P.Lines.Filter.SetFilter(LineNo, '99');
        P.Lines.C.SetValue(12345);
        Is(P.Lines.C.Value(), '12345');
        asserterror P.Close();
        Has('The length of the string is 5');
    end;

    [Test]
    procedure Served_TempDialog_NoRow()
    var
        P: TestPage "NB OVW Dlg Temp";
    begin
        Seed();
        P.OpenNew();
        asserterror P.T.SetValue('a');
        Has('The row does not exist on the TestPage.');
        P.Close();
    end;

    [Test]
    procedure Served_TempDialog_Row()
    var
        P: TestPage "NB OVW Dlg Temp Row";
    begin
        Seed();
        P.OpenNew();
        P.T.SetValue('abcd');
        Is(P.T.Value(), 'abcd');
        asserterror P.Close();
        Has('The length of the string is 4');
    end;

    [Test]
    procedure Served_ValidatedText_Integer()
    var
        Card: TestPage "NB OVL Card";
        OvlRow: Record "NB OVL Row";
    begin
        OvlRow."No." := 'K1';
        if OvlRow.Insert() then;
        Card.OpenEdit();
        Card.GoToKey('K1');
        asserterror Card.Trig.SetValue(12345678901L);
        Has('The length of the string is 11');
    end;
}

table 78630 "NB OVW Row"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; T; Text[2]) { }
        field(3; C; Code[2]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 78631 "NB OVW Line"
{
    fields
    {
        field(1; HNo; Code[10]) { }
        field(2; LineNo; Integer) { }
        field(3; T; Text[2]) { }
        field(4; C; Code[2]) { }
    }
    keys { key(PK; HNo, LineNo) { Clustered = true; } }
}

page 78630 "NB OVW List"
{
    PageType = List;
    SourceTable = "NB OVW Row";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            repeater(G)
            {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(T; Rec.T) { ApplicationArea = All; }
            field(C; Rec.C) { ApplicationArea = All; }
            }
        }
    }
}

page 78631 "NB OVW Lines"
{
    PageType = ListPart;
    SourceTable = "NB OVW Line";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            repeater(G)
            {
            field(LineNo; Rec.LineNo) { ApplicationArea = All; }
            field(T; Rec.T) { ApplicationArea = All; }
            field(C; Rec.C) { ApplicationArea = All; }
            }
        }
    }
}

page 78632 "NB OVW Host"
{
    PageType = Card;
    SourceTable = "NB OVW Row";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OVW Lines") { ApplicationArea = All; SubPageLink = HNo = field("No."); }
        }
    }
}

page 78633 "NB OVW Dlg Temp"
{
    PageType = ConfirmationDialog;
    SourceTable = "NB OVW Row";
    ApplicationArea = All;
    SourceTableTemporary = true;
    layout
    {
        area(Content)
        {
            field(T; Rec.T) { ApplicationArea = All; }
            field(C; Rec.C) { ApplicationArea = All; }
        }
    }
}

page 78634 "NB OVW Dlg Temp Row"
{
    PageType = ConfirmationDialog;
    SourceTable = "NB OVW Row";
    ApplicationArea = All;
    SourceTableTemporary = true;
    layout
    {
        area(Content)
        {
            field(T; Rec.T) { ApplicationArea = All; }
            field(C; Rec.C) { ApplicationArea = All; }
        }
    
    }
    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'R1';
        Rec.Insert();
    end;
}
