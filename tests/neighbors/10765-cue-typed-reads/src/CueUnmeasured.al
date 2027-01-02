// Cues of a Card without a source table, of a Worksheet, in a wide cuegroup with a format, and on a page without a row after other calls:
// corpus PR 3315 measures each (TestCuePageKinds.al, TestCuePlaces.al, TestCueWithoutRow.al). NoRow_ActionWithCode has main's answer, which
// no test measures.
table 60100 "LT CUT Row"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Plain; Integer) { }
        field(3; Name; Text[30]) { }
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
                field(Variable; Number) { }
            }
            cuegroup(WideCues)
            {
                CuegroupLayout = Wide;
                field(HiddenPlain; Rec.Plain) { HideValue = true; }
                field(HiddenName; Rec.Name) { HideValue = true; }
                field(WideBlankZero; Rec.Plain) { BlankZero = true; }
                field(WideExpression; Rec.Plain + 0) { }
                field(WideVariable; Number) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(DoNothing)
            {
                trigger OnAction()
                begin
                end;
            }
            action(Count)
            {
                trigger OnAction()
                begin
                    Number += 1;
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Number := 7;
    end;

    var
        Number: Integer;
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

page 60103 "LT CUT Navigate"
{
    PageType = NavigatePage;
    SourceTable = "LT CUT Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            cuegroup(Cues)
            {
                field(Name; Rec.Name) { }
                field(Done; Done) { }
            }
            group(Other)
            {
                field(Plain; Rec.Plain) { }
            }
        }
    }

    var
        Done: Boolean;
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

    // A new row of a dialog after another call than OpenNew runs on no cell: as on main.
    [Test]
    procedure Navigate_OpenNew_SetValue_AssertEquals()
    var
        Pg: TestPage "LT CUT Navigate";
    begin
        Initialize(false);
        Pg.OpenNew();
        Pg.Plain.SetValue(5);
        Pg.Name.AssertEquals('');
    end;

    // A Boolean against a Boolean cue off a Card runs on no cell: as on main.
    [Test]
    procedure Navigate_AssertEquals_Boolean()
    var
        Pg: TestPage "LT CUT Navigate";
    begin
        Initialize(true);
        Pg.OpenView();
        Pg.Done.AssertEquals(false);
    end;

    [Test]
    procedure WideCard_AssertEquals_ShortVariable()
    var
        Pg: TestPage "LT CUT Card";
    begin
        Initialize(true);
        Pg.OpenView();
        Pg.WideVariable.AssertEquals(7);
    end;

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
        Seen := Pg.VarText.AsInteger();
        Assert.AreEqual('0', Format(Seen), 'text');
    end;

    [Test]
    procedure NoSourceTable_AssertEquals()
    var
        Pg: TestPage "LT CUT No Source";
    begin
        Pg.OpenView();
        Pg.VarText.AssertEquals('0');
        Pg.VarInteger.AssertEquals(7);
        Pg.VarLong.AssertEquals('999+');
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
        Assert.AreEqual('0', Pg.Plain.Value(), 'integer');
        Assert.AreEqual('0', Pg.Name.Value(), 'text');
        Assert.AreEqual('0', Format(Pg.Variable.AsInteger(), 0, 9), 'variable');
        Pg.Variable.AssertEquals('0');
    end;

    [Test]
    procedure NoRow_WideVariable()
    var
        Pg: TestPage "LT CUT Card";
    begin
        Initialize(false);
        Pg.OpenView();
        Assert.AreEqual('0', Format(Pg.WideVariable.AsInteger(), 0, 9), 'variable');
        Pg.WideVariable.AssertEquals('0');
    end;

    [Test]
    procedure NoRow_ActionWithoutCode()
    var
        Pg: TestPage "LT CUT Card";
    begin
        Initialize(false);
        Pg.OpenView();
        Pg.DoNothing.Invoke();
        Assert.AreEqual('0', Pg.Plain.Value(), 'integer');
    end;

    [Test]
    procedure NoRow_ActionWithCode()
    var
        Pg: TestPage "LT CUT Card";
    begin
        Initialize(false);
        Pg.OpenView();
        Pg.Count.Invoke();
        Assert.AreEqual('', Pg.Plain.Value(), 'integer');
    end;

    [Test]
    procedure NoRow_OpenEdit()
    var
        Pg: TestPage "LT CUT Card";
    begin
        Initialize(false);
        Pg.OpenEdit();
        Assert.AreEqual('0', Pg.Plain.Value(), 'integer');
    end;

    [Test]
    procedure Worksheet_AssertEquals_LongInteger()
    var
        Pg: TestPage "LT CUT Worksheet";
    begin
        Initialize(true);
        Pg.OpenView();
        asserterror Pg.Plain.AssertEquals(1000);
        Assert.AreEqual('AssertEquals for Field: Plain Expected = ''1000'', Actual = ''999+''', GetLastErrorText(), 'compared');
    end;

    [Test]
    procedure HiddenWideCue_ReadsAndCompares()
    var
        Pg: TestPage "LT CUT Card";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('1000', Format(Pg.HiddenPlain.AsInteger(), 0, 9), 'typed read');
        Pg.HiddenPlain.AssertEquals('999+');
        Pg.HiddenName.AssertEquals('0');
    end;

    [Test]
    procedure FormattedAndExpressionWideCue_Compare()
    var
        Pg: TestPage "LT CUT Card";
    begin
        Initialize(true);
        Pg.OpenView();
        Pg.WideBlankZero.AssertEquals('999+');
        Pg.WideExpression.AssertEquals('999+');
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
