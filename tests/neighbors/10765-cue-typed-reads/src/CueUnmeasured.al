// Cues no probe test has: a page without a source table, a Worksheet, and on a page without a row a FlowField, a number format, an
// extension's control and calls between the open and the read.
table 60100 "LT CUT Row"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Plain; Integer) { }
        field(3; Name; Text[30]) { }
        field(4; Lines; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("LT CUT Row");
        }
        field(5; Amount; Decimal) { }
        field(6; Blank; Integer) { BlankZero = true; }
    }
    keys
    {
        key(PK; "No.") { }
    }
}

page 60100 "LT CUT No Source"
{
    PageType = Card;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            cuegroup(Cues)
            {
                field(VarText; TextValue) { }
                field(VarInteger; IntegerValue) { }
                field(VarLong; LongValue) { }
            }
        }
    }

    trigger OnOpenPage()
    begin
        TextValue := 'Alpha';
        IntegerValue := 7;
        LongValue := 1000;
    end;

    var
        TextValue: Text;
        IntegerValue: Integer;
        LongValue: Integer;
}

page 60101 "LT CUT Card"
{
    PageType = Card;
    SourceTable = "LT CUT Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            cuegroup(Cues)
            {
                field(Plain; Rec.Plain) { }
                field(Name; Rec.Name) { }
                field(Lines; Rec.Lines) { }
                field(BlankOnField; Rec.Blank) { }
                field(BlankZeroCue; Rec.Plain) { BlankZero = true; }
                field(Places; Rec.Amount) { DecimalPlaces = 2 : 2; }
            }
            cuegroup(WideCues)
            {
                CuegroupLayout = Wide;
                field(HiddenPlain; Rec.Plain) { HideValue = true; }
                field(HiddenName; Rec.Name) { HideValue = true; }
                field(WideBlankZero; Rec.Plain) { BlankZero = true; }
                field(WideExpression; Rec.Plain + 0) { }
            }
        }
    }
}

pageextension 60100 "LT CUT Card Ext" extends "LT CUT Card"
{
    layout
    {
        addlast(Cues)
        {
            field(ExtPlain; Rec.Plain) { ApplicationArea = All; }
        }
    }
}

page 60102 "LT CUT Worksheet"
{
    PageType = Worksheet;
    SourceTable = "LT CUT Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            cuegroup(Cues)
            {
                field(Plain; Rec.Plain) { }
            }
        }
    }
}

codeunit 60100 "LT CUT Tests"
{
    Subtype = Test;

    var
        Assert: Codeunit Assert;

    local procedure Initialize(Stored: Boolean)
    var
        Row: Record "LT CUT Row";
    begin
        Row.DeleteAll();
        if not Stored then
            exit;
        Row."No." := 'R1';
        Row.Plain := 1000;
        Row.Name := 'Alpha';
        Row.Insert();
    end;

    // The answers of a control outside a cuegroup stay from here to Worksheet_AssertEquals_LongInteger; no test says what BC gives.
    [Test]
    procedure NoSourceTable_AsInteger()
    var
        Pg: TestPage "LT CUT No Source";
    begin
        Pg.OpenView();
        Assert.AreEqual('7', Format(Pg.VarInteger.AsInteger()), 'integer');
        Assert.AreEqual('1000', Format(Pg.VarLong.AsInteger(), 0, 9), 'long');
    end;

    [Test]
    procedure NoSourceTable_AsInteger_Text()
    var
        Pg: TestPage "LT CUT No Source";
        Seen: Integer;
    begin
        Pg.OpenView();
        asserterror Seen := Pg.VarText.AsInteger();
        Assert.AreEqual('Invalid Conversion. Source: String, Destination: NavInteger.', GetLastErrorText(), 'text');
    end;

    [Test]
    procedure NoSourceTable_AssertEquals()
    var
        Pg: TestPage "LT CUT No Source";
    begin
        Pg.OpenView();
        Pg.VarText.AssertEquals('Alpha');
        Pg.VarInteger.AssertEquals(7);
        Pg.VarLong.AssertEquals(1000);
    end;

    [Test]
    procedure NoRow_FlowField()
    var
        Pg: TestPage "LT CUT Card";
    begin
        Initialize(false);
        Pg.OpenView();
        Assert.AreEqual('', Pg.Lines.Value(), 'flow field');
    end;

    [Test]
    procedure NoRow_NumberFormats()
    var
        Pg: TestPage "LT CUT Card";
    begin
        Initialize(false);
        Pg.OpenView();
        Assert.AreEqual('', Pg.BlankOnField.Value(), 'on the field');
        Assert.AreEqual('', Pg.BlankZeroCue.Value(), 'on the control');
        Assert.AreEqual('', Pg.Places.Value(), 'decimal places');
    end;

    [Test]
    procedure NoRow_ExtensionControl()
    var
        Pg: TestPage "LT CUT Card";
    begin
        Initialize(false);
        Pg.OpenView();
        Assert.AreEqual('', Pg.ExtPlain.Value(), 'extension');
    end;

    [Test]
    procedure NoRow_SecondFilter()
    var
        Pg: TestPage "LT CUT Card";
    begin
        Initialize(false);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Pg.Filter.SetFilter("No.", 'Y');
        Assert.AreEqual('', Pg.Plain.Value(), 'integer');
        Assert.AreEqual('', Pg.Name.Value(), 'text');
    end;

    [Test]
    procedure NoRow_OpenEdit()
    var
        Pg: TestPage "LT CUT Card";
    begin
        Initialize(false);
        Pg.OpenEdit();
        Assert.AreEqual('', Pg.Plain.Value(), 'integer');
    end;

    [Test]
    procedure Worksheet_AssertEquals_LongInteger()
    var
        Pg: TestPage "LT CUT Worksheet";
    begin
        Initialize(true);
        Pg.OpenView();
        Pg.Plain.AssertEquals(1000);
    end;

    // In a plain cuegroup corpus PR 3315 measures these reads (TestCueTypedReadSources.al), in a wide one not: main's answers stay.
    [Test]
    procedure HiddenWideCue_ReadsAndComparesAsMain()
    var
        Pg: TestPage "LT CUT Card";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('1000', Format(Pg.HiddenPlain.AsInteger(), 0, 9), 'typed read');
        Pg.HiddenPlain.AssertEquals('');
        Pg.HiddenName.AssertEquals('');
    end;

    [Test]
    procedure FormattedAndExpressionWideCue_CompareAsMain()
    var
        Pg: TestPage "LT CUT Card";
    begin
        Initialize(true);
        Pg.OpenView();
        Pg.WideBlankZero.AssertEquals(1000);
        Pg.WideExpression.AssertEquals(1000);
    end;

    // A call that only reads does not change what the page without a row shows.
    [Test]
    procedure NoRow_AfterReads()
    var
        Pg: TestPage "LT CUT Card";
        Seen: Text;
        I: Integer;
    begin
        Initialize(false);
        Pg.OpenView();
        Assert.AreEqual('0', Pg.Plain.Value(), 'first');
        Seen := Pg.Plain.Caption() + Format(Pg.Plain.Visible()) + Format(Pg.Name.Enabled());
        Assert.AreEqual('0', Pg.Plain.Value(), 'after Caption, Visible and Enabled');
        Assert.AreEqual('0', Pg.GetField(PlainId()).Value(), 'by the id');
        Assert.AreEqual('0', Pg.Plain.Value(), 'after GetField');
        for I := 1 to 300 do
            Seen := Pg.Name.Value();
        Assert.AreEqual('0', Seen, 'after 300 reads');
    end;

    local procedure PlainId(): Integer
    begin
        exit(7747681);
    end;
}
