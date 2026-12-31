enum 78750 "SVO Kind"
{
    value(0; Alpha) { }
    value(1; Beta) { }
}

table 78750 "SVO Line"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "No.") { } }
}

table 78751 "SVO Buffer"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Amount; Decimal) { }
        field(3; Label; Text[10]) { }
        field(4; Choice; Option) { OptionMembers = First,Second; }
        field(5; Kind; Enum "SVO Kind") { }
        field(6; Done; Boolean) { }
    }
    keys { key(PK; "No.") { } }
}

page 78750 "SVO Lines"
{
    PageType = List;
    SourceTable = "SVO Line";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            field(Plain; Buf.Amount) { ApplicationArea = All; }
            field(PlainText; Buf.Label) { ApplicationArea = All; }
            field(Choice; Buf.Choice) { ApplicationArea = All; }
            field(Kind; Buf.Kind) { ApplicationArea = All; }
            field(Done; Buf.Done) { ApplicationArea = All; }
            field(Checked; Buf.Amount)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    if Buf.Amount < 0 then
                        Error('no negative amount');
                    Seen := Buf.Amount;
                end;
            }
            field(Seen; Seen) { ApplicationArea = All; }
        }
    }

    var
        Buf: Record "SVO Buffer";
        Seen: Decimal;
}

page 78751 "SVO Host"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "SVO Lines") { ApplicationArea = All; }
        }
    }
}

codeunit 78750 "SVO Tests"
{
    Subtype = Test;

    local procedure Init()
    var
        Line: Record "SVO Line";
    begin
        Line.DeleteAll();
        Line."No." := 1;
        Line.Insert();
    end;

    [Test]
    procedure New_Decimal()
    var
        Lines: TestPage "SVO Lines";
    begin
        Init();
        Lines.OpenEdit();
        Lines.New();
        Lines."No.".SetValue(2);
        Lines.Plain.SetValue(5);
        Lines.Plain.AssertEquals(5);
    end;

    [Test]
    procedure New_AllTypes_NoRead()
    var
        Lines: TestPage "SVO Lines";
    begin
        Init();
        Lines.OpenEdit();
        Lines.New();
        Lines."No.".SetValue(2);
        Lines.PlainText.SetValue('abc');
        Lines.Choice.SetValue('Second');
        Lines.Kind.SetValue('Beta');
        Lines.Done.SetValue(true);
        Lines.OK().Invoke();
    end;

    [Test]
    procedure New_OnValidateRuns()
    var
        Lines: TestPage "SVO Lines";
    begin
        Init();
        Lines.OpenEdit();
        Lines.New();
        Lines."No.".SetValue(2);
        Lines.Checked.SetValue(7);
        Lines.Seen.AssertEquals(7);
    end;

    [Test]
    procedure New_OnValidateRaises()
    var
        Lines: TestPage "SVO Lines";
    begin
        Init();
        Lines.OpenEdit();
        Lines.New();
        Lines."No.".SetValue(2);
        asserterror Lines.Checked.SetValue(-1);
    end;

    [Test]
    procedure New_UnconvertibleEntry()
    var
        Lines: TestPage "SVO Lines";
    begin
        Init();
        Lines.OpenEdit();
        Lines.New();
        Lines."No.".SetValue(2);
        asserterror Lines.Plain.SetValue('not a number');
    end;

    [Test]
    procedure ExistingRow_Decimal()
    var
        Lines: TestPage "SVO Lines";
    begin
        Init();
        Lines.OpenEdit();
        Lines.First();
        Lines.Plain.SetValue(5);
        Lines.Plain.AssertEquals(5);
    end;

    [Test]
    procedure ExistingRow_OnValidateRaises()
    var
        Lines: TestPage "SVO Lines";
    begin
        Init();
        Lines.OpenEdit();
        Lines.First();
        Lines.Checked.SetValue(3);
        asserterror Lines.Checked.SetValue(-1);
        Lines.Checked.AssertEquals(3);
    end;

    [Test]
    procedure Part_New_Decimal()
    var
        Host: TestPage "SVO Host";
    begin
        Init();
        Host.OpenEdit();
        Host.Lines.New();
        Host.Lines."No.".SetValue(2);
        Host.Lines.Plain.SetValue(5);
        Host.Lines.Checked.SetValue(7);
        Host.Lines.Seen.AssertEquals(7);
    end;

    [Test]
    procedure Part_New_OnValidateRaises()
    var
        Host: TestPage "SVO Host";
    begin
        Init();
        Host.OpenEdit();
        Host.Lines.New();
        Host.Lines."No.".SetValue(2);
        asserterror Host.Lines.Checked.SetValue(-1);
    end;
}
