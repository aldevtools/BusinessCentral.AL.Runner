// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/
//   dev-itpro/developer/methods-auto/testfield/testfield-value-method (and AsInteger, AsDecimal, AsBoolean, AsDate, AssertEquals)
// Scope: in-scope (Cloud-compatible)
// Fixtures used: none; BC versions: 27.5+
//
// Area: what a control in a cuegroup answers on a Card and a List that show no row, because the open found none or a filter of the test
// left none: after each call a test can make before the read, and for a FlowField, a control of a page extension and a control with
// BlankZero, BlankNumbers, DecimalPlaces or AutoFormatType. Corpus pull request 2898 has the plain fields without such a call.
// Result: no call changes the answer. Where the open found none, every control holds 0; where a filter took the row, an Integer and a
// Decimal hold an empty text, also through a FlowField, an extension or a number format, and a Text and a Boolean hold 0. Only
// clearing the filter brings the row back.
// Left out: AssertEquals of a number there, because BC then ends the test with an exception no AL code catches.
// local object: the pages and tables 70162 to 70167 hold the properties under test
table 70162 "TP Cue State Row"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; IntValue; Integer) { }
        field(3; TextValue; Text[30]) { }
        field(4; DecValue; Decimal) { }
        field(5; OptValue; Option) { OptionMembers = Zero,One; }
        field(10; IntBlankZero; Integer) { BlankZero = true; }
        field(11; IntBlankNeg; Integer) { BlankNumbers = BlankNeg; }
        field(12; DecPlaces; Decimal) { DecimalPlaces = 3 : 3; }
        field(13; DecAuto; Decimal) { AutoFormatType = 1; }
        field(20; LineCount; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("TP Cue State Line" where("Row No." = field("No.")));
        }
        field(21; HasLines; Boolean)
        {
            FieldClass = FlowField;
            CalcFormula = exist("TP Cue State Line" where("Row No." = field("No.")));
        }
        field(22; FirstName; Text[30])
        {
            FieldClass = FlowField;
            CalcFormula = lookup("TP Cue State Line".Name where("Row No." = field("No.")));
        }
        field(23; LineSum; Decimal)
        {
            FieldClass = FlowField;
            CalcFormula = sum("TP Cue State Line".Amount where("Row No." = field("No.")));
        }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 70163 "TP Cue State Line"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Row No."; Code[20]) { }
        field(2; "Line No."; Integer) { }
        field(3; Name; Text[30]) { }
        field(4; Amount; Decimal) { }
    }

    keys
    {
        key(PK; "Row No.", "Line No.") { Clustered = true; }
    }
}

page 70164 "TP Cue State Card"
{
    PageType = Card;
    SourceTable = "TP Cue State Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            cuegroup(Cues)
            {
                field(IntValue; Rec.IntValue) { }
                field(TextValue; Rec.TextValue) { }
                field(DecValue; Rec.DecValue) { }
                field(LineCount; Rec.LineCount) { }
                field(HasLines; Rec.HasLines) { }
                field(FirstName; Rec.FirstName) { }
                field(LineSum; Rec.LineSum) { }
                field(FieldBlankZero; Rec.IntBlankZero) { }
                field(FieldBlankNeg; Rec.IntBlankNeg) { }
                field(CtlBlankZero; Rec.IntValue) { BlankZero = true; }
                field(CtlDontBlank; Rec.IntValue) { BlankNumbers = DontBlank; }
                field(CtlNumsZero; Rec.IntValue) { BlankNumbers = BlankZero; }
                field(CtlNumsNeg; Rec.IntValue) { BlankNumbers = BlankNeg; }
                field(CtlNumsPos; Rec.IntValue) { BlankNumbers = BlankPos; }
                field(CtlNumsNegZero; Rec.IntValue) { BlankNumbers = BlankNegAndZero; }
                field(CtlNumsZeroPos; Rec.IntValue) { BlankNumbers = BlankZeroAndPos; }
                field(CtlIntAuto10; Rec.IntValue) { AutoFormatType = 10; AutoFormatExpression = '<Precision,1:1><Standard Format,0>'; }
                field(FieldPlaces; Rec.DecPlaces) { }
                field(CtlPlaces; Rec.DecValue) { DecimalPlaces = 3 : 3; }
                field(FieldAuto; Rec.DecAuto) { }
                field(CtlAuto1; Rec.DecValue) { AutoFormatType = 1; }
                field(CtlAuto10; Rec.DecValue) { AutoFormatType = 10; AutoFormatExpression = '<Precision,1:1><Standard Format,0>'; }
                field(CtlDecBlank; Rec.DecValue) { BlankZero = true; }
            }
            cuegroup(WideCues)
            {
                CuegroupLayout = Wide;

                field(WideInt; Rec.IntValue) { }
                field(WideBlankZero; Rec.IntValue) { BlankZero = true; }
                field(WideNumsNeg; Rec.IntValue) { BlankNumbers = BlankNeg; }
                field(WidePlaces; Rec.DecValue) { DecimalPlaces = 3 : 3; }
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
        }
    }
}

page 70165 "TP Cue State List"
{
    PageType = List;
    SourceTable = "TP Cue State Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            cuegroup(Cues)
            {
                field(IntValue; Rec.IntValue) { }
                field(TextValue; Rec.TextValue) { }
                field(DecValue; Rec.DecValue) { }
                field(LineCount; Rec.LineCount) { }
                field(HasLines; Rec.HasLines) { }
                field(FirstName; Rec.FirstName) { }
                field(LineSum; Rec.LineSum) { }
                field(FieldBlankZero; Rec.IntBlankZero) { }
                field(FieldBlankNeg; Rec.IntBlankNeg) { }
                field(CtlBlankZero; Rec.IntValue) { BlankZero = true; }
                field(CtlDontBlank; Rec.IntValue) { BlankNumbers = DontBlank; }
                field(CtlNumsZero; Rec.IntValue) { BlankNumbers = BlankZero; }
                field(CtlNumsNeg; Rec.IntValue) { BlankNumbers = BlankNeg; }
                field(CtlNumsPos; Rec.IntValue) { BlankNumbers = BlankPos; }
                field(CtlNumsNegZero; Rec.IntValue) { BlankNumbers = BlankNegAndZero; }
                field(CtlNumsZeroPos; Rec.IntValue) { BlankNumbers = BlankZeroAndPos; }
                field(CtlIntAuto10; Rec.IntValue) { AutoFormatType = 10; AutoFormatExpression = '<Precision,1:1><Standard Format,0>'; }
                field(FieldPlaces; Rec.DecPlaces) { }
                field(CtlPlaces; Rec.DecValue) { DecimalPlaces = 3 : 3; }
                field(FieldAuto; Rec.DecAuto) { }
                field(CtlAuto1; Rec.DecValue) { AutoFormatType = 1; }
                field(CtlAuto10; Rec.DecValue) { AutoFormatType = 10; AutoFormatExpression = '<Precision,1:1><Standard Format,0>'; }
                field(CtlDecBlank; Rec.DecValue) { BlankZero = true; }
            }
            cuegroup(WideCues)
            {
                CuegroupLayout = Wide;

                field(WideInt; Rec.IntValue) { }
                field(WideBlankZero; Rec.IntValue) { BlankZero = true; }
                field(WideNumsNeg; Rec.IntValue) { BlankNumbers = BlankNeg; }
                field(WidePlaces; Rec.DecValue) { DecimalPlaces = 3 : 3; }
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
        }
    }
}

pageextension 70166 "TP Cue State Card Ext" extends "TP Cue State Card"
{
    layout
    {
        addlast(Cues)
        {
            field(ExtInt; Rec.IntValue) { ApplicationArea = All; }
            field(ExtText; Rec.TextValue) { ApplicationArea = All; }
        }
    }
}

pageextension 70167 "TP Cue State List Ext" extends "TP Cue State List"
{
    layout
    {
        addlast(Cues)
        {
            field(ExtInt; Rec.IntValue) { ApplicationArea = All; }
            field(ExtText; Rec.TextValue) { ApplicationArea = All; }
        }
    }
}

codeunit 70164 "TP Cue No Row Calls"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit Assert;

    local procedure Initialize()
    var
        Row: Record "TP Cue State Row";
        Line: Record "TP Cue State Line";
    begin
        Row.DeleteAll();
        Line.DeleteAll();
    end;

    local procedure Store(IntValue: Integer; DecValue: Decimal)
    var
        Row: Record "TP Cue State Row";
        Line: Record "TP Cue State Line";
    begin
        Row."No." := 'R1';
        Row.IntValue := IntValue;
        Row.IntBlankZero := IntValue;
        Row.IntBlankNeg := IntValue;
        Row.TextValue := 'Alpha';
        Row.DecValue := DecValue;
        Row.DecPlaces := DecValue;
        Row.DecAuto := DecValue;
        Row.OptValue := IntValue;
        Row.Insert();
        Line."Row No." := 'R1';
        Line."Line No." := 1;
        Line.Name := 'Beta';
        Line.Amount := DecValue;
        Line.Insert();
    end;

    local procedure Failure(): Text
    begin
        exit('error ' + GetLastErrorCode() + ': ' + GetLastErrorText());
    end;

    // OpenView found no row, then NoCall: an Integer and a Text on a Card.
    [Test]
    procedure Card_NoRow_NoCall_Reads()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Pg.OpenView();
        CheckCard(Pg, 1,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '0|0|0|equal|error TestAssertEquals: AssertEquals for Field: IntValue Expected = '''', Actual = ''0''|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // OpenView found no row, then GetField: an Integer and a Text on a Card.
    [Test]
    procedure Card_NoRow_GetField_Reads()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Pg.OpenView();
        if Pg.GetField(411868592).Value() = '' then;
        CheckCard(Pg, 11,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '0|0|0|equal|error TestAssertEquals: AssertEquals for Field: IntValue Expected = '''', Actual = ''0''|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // OpenView found no row, then GetFieldOfTheControl: an Integer and a Text on a Card.
    [Test]
    procedure Card_NoRow_GetFieldOfTheControl_Reads()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Pg.OpenView();
        if Pg.GetField(8900375).Value() = '' then;
        CheckCard(Pg, 21,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '0|0|0|equal|error TestAssertEquals: AssertEquals for Field: IntValue Expected = '''', Actual = ''0''|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // OpenView found no row, then Caption: an Integer and a Text on a Card.
    [Test]
    procedure Card_NoRow_Caption_Reads()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Pg.OpenView();
        if Pg.IntValue.Caption() = '' then;
        CheckCard(Pg, 31,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '0|0|0|equal|error TestAssertEquals: AssertEquals for Field: IntValue Expected = '''', Actual = ''0''|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // OpenView found no row, then Visible: an Integer and a Text on a Card.
    [Test]
    procedure Card_NoRow_Visible_Reads()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Pg.OpenView();
        if Pg.IntValue.Visible() then;
        CheckCard(Pg, 41,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '0|0|0|equal|error TestAssertEquals: AssertEquals for Field: IntValue Expected = '''', Actual = ''0''|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // OpenView found no row, then EnabledAndEditable: an Integer and a Text on a Card.
    [Test]
    procedure Card_NoRow_EnabledAndEditable_Reads()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Pg.OpenView();
        if Pg.IntValue.Enabled() then;
        if Pg.IntValue.Editable() then;
        CheckCard(Pg, 51,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '0|0|0|equal|error TestAssertEquals: AssertEquals for Field: IntValue Expected = '''', Actual = ''0''|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // OpenView found no row, then PageCaption: an Integer and a Text on a Card.
    [Test]
    procedure Card_NoRow_PageCaption_Reads()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Pg.OpenView();
        if Pg.Caption() = '' then;
        CheckCard(Pg, 61,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '0|0|0|equal|error TestAssertEquals: AssertEquals for Field: IntValue Expected = '''', Actual = ''0''|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // OpenView found no row, then GetFilter: an Integer and a Text on a Card.
    [Test]
    procedure Card_NoRow_GetFilter_Reads()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Pg.OpenView();
        if Pg.Filter.GetFilter("No.") = '' then;
        CheckCard(Pg, 71,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '0|0|0|equal|error TestAssertEquals: AssertEquals for Field: IntValue Expected = '''', Actual = ''0''|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // OpenView found no row, then SecondFilter: an Integer and a Text on a Card.
    [Test]
    procedure Card_NoRow_SecondFilter_Reads()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'Y');
        CheckCard(Pg, 81,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '0|0|0|equal|error TestAssertEquals: AssertEquals for Field: IntValue Expected = '''', Actual = ''0''|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // OpenView found no row, then FilterOnOtherField: an Integer and a Text on a Card.
    [Test]
    procedure Card_NoRow_FilterOnOtherField_Reads()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Pg.OpenView();
        Pg.Filter.SetFilter(IntValue, '77');
        CheckCard(Pg, 91,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '0|0|0|equal|error TestAssertEquals: AssertEquals for Field: IntValue Expected = '''', Actual = ''0''|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // OpenView found no row, then FilterCleared: an Integer and a Text on a Card.
    [Test]
    procedure Card_NoRow_FilterCleared_Reads()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", '');
        CheckCard(Pg, 101,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '0|0|0|equal|error TestAssertEquals: AssertEquals for Field: IntValue Expected = '''', Actual = ''0''|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // OpenView found no row, then First: an Integer and a Text on a Card.
    [Test]
    procedure Card_NoRow_First_Reads()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Pg.OpenView();
        if Pg.First() then;
        CheckCard(Pg, 111,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '0|0|0|equal|error TestAssertEquals: AssertEquals for Field: IntValue Expected = '''', Actual = ''0''|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // OpenView found no row, then Last: an Integer and a Text on a Card.
    [Test]
    procedure Card_NoRow_Last_Reads()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Pg.OpenView();
        if Pg.Last() then;
        CheckCard(Pg, 121,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '0|0|0|equal|error TestAssertEquals: AssertEquals for Field: IntValue Expected = '''', Actual = ''0''|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // OpenView found no row, then Next: an Integer and a Text on a Card.
    [Test]
    procedure Card_NoRow_Next_Reads()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Pg.OpenView();
        if Pg.Next() then;
        CheckCard(Pg, 131,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '0|0|0|equal|error TestAssertEquals: AssertEquals for Field: IntValue Expected = '''', Actual = ''0''|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // OpenView found no row, then Previous: an Integer and a Text on a Card.
    [Test]
    procedure Card_NoRow_Previous_Reads()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Pg.OpenView();
        if Pg.Previous() then;
        CheckCard(Pg, 141,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '0|0|0|equal|error TestAssertEquals: AssertEquals for Field: IntValue Expected = '''', Actual = ''0''|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // OpenView found no row, then GoToKey: an Integer and a Text on a Card.
    [Test]
    procedure Card_NoRow_GoToKey_Reads()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Pg.OpenView();
        if Pg.GoToKey('X') then;
        CheckCard(Pg, 151,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '0|0|0|equal|error TestAssertEquals: AssertEquals for Field: IntValue Expected = '''', Actual = ''0''|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // OpenView found no row, then Action: an Integer and a Text on a Card.
    [Test]
    procedure Card_NoRow_Action_Reads()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Pg.OpenView();
        Pg.DoNothing.Invoke();
        CheckCard(Pg, 161,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '0|0|0|equal|error TestAssertEquals: AssertEquals for Field: IntValue Expected = '''', Actual = ''0''|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // OpenView found no row, then MatchingFilterThenNone: an Integer and a Text on a Card.
    [Test]
    procedure Card_NoRow_MatchingFilterThenNone_Reads()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'R1');
        Pg.Filter.SetFilter("No.", 'Y');
        CheckCard(Pg, 171,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '0|0|0|equal|error TestAssertEquals: AssertEquals for Field: IntValue Expected = '''', Actual = ''0''|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // a filter of the test took the row the page showed, then NoCall: an Integer and a Text on a Card.
    [Test]
    procedure Card_FilterWithoutMatch_NoCall_Reads()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckCard(Pg, 181,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '|error Argument: Invalid Conversion. Source: String, Destination: NavInteger.||' +
            'error TestAssertEquals: AssertEquals for Field: IntValue Expected = ''0'', Actual = ''''|equal|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // a filter of the test took the row the page showed, then GetField: an Integer and a Text on a Card.
    [Test]
    procedure Card_FilterWithoutMatch_GetField_Reads()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        if Pg.GetField(411868592).Value() = '' then;
        CheckCard(Pg, 191,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '|error Argument: Invalid Conversion. Source: String, Destination: NavInteger.||' +
            'error TestAssertEquals: AssertEquals for Field: IntValue Expected = ''0'', Actual = ''''|equal|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // a filter of the test took the row the page showed, then GetFieldOfTheControl: an Integer and a Text on a Card.
    [Test]
    procedure Card_FilterWithoutMatch_GetFieldOfTheControl_Reads()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        if Pg.GetField(8900375).Value() = '' then;
        CheckCard(Pg, 201,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '|error Argument: Invalid Conversion. Source: String, Destination: NavInteger.||' +
            'error TestAssertEquals: AssertEquals for Field: IntValue Expected = ''0'', Actual = ''''|equal|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // a filter of the test took the row the page showed, then Caption: an Integer and a Text on a Card.
    [Test]
    procedure Card_FilterWithoutMatch_Caption_Reads()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        if Pg.IntValue.Caption() = '' then;
        CheckCard(Pg, 211,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '|error Argument: Invalid Conversion. Source: String, Destination: NavInteger.||' +
            'error TestAssertEquals: AssertEquals for Field: IntValue Expected = ''0'', Actual = ''''|equal|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // a filter of the test took the row the page showed, then Visible: an Integer and a Text on a Card.
    [Test]
    procedure Card_FilterWithoutMatch_Visible_Reads()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        if Pg.IntValue.Visible() then;
        CheckCard(Pg, 221,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '|error Argument: Invalid Conversion. Source: String, Destination: NavInteger.||' +
            'error TestAssertEquals: AssertEquals for Field: IntValue Expected = ''0'', Actual = ''''|equal|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // a filter of the test took the row the page showed, then EnabledAndEditable: an Integer and a Text on a Card.
    [Test]
    procedure Card_FilterWithoutMatch_EnabledAndEditable_Reads()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        if Pg.IntValue.Enabled() then;
        if Pg.IntValue.Editable() then;
        CheckCard(Pg, 231,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '|error Argument: Invalid Conversion. Source: String, Destination: NavInteger.||' +
            'error TestAssertEquals: AssertEquals for Field: IntValue Expected = ''0'', Actual = ''''|equal|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // a filter of the test took the row the page showed, then PageCaption: an Integer and a Text on a Card.
    [Test]
    procedure Card_FilterWithoutMatch_PageCaption_Reads()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        if Pg.Caption() = '' then;
        CheckCard(Pg, 241,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '|error Argument: Invalid Conversion. Source: String, Destination: NavInteger.||' +
            'error TestAssertEquals: AssertEquals for Field: IntValue Expected = ''0'', Actual = ''''|equal|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // a filter of the test took the row the page showed, then GetFilter: an Integer and a Text on a Card.
    [Test]
    procedure Card_FilterWithoutMatch_GetFilter_Reads()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        if Pg.Filter.GetFilter("No.") = '' then;
        CheckCard(Pg, 251,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '|error Argument: Invalid Conversion. Source: String, Destination: NavInteger.||' +
            'error TestAssertEquals: AssertEquals for Field: IntValue Expected = ''0'', Actual = ''''|equal|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // a filter of the test took the row the page showed, then SecondFilter: an Integer and a Text on a Card.
    [Test]
    procedure Card_FilterWithoutMatch_SecondFilter_Reads()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Pg.Filter.SetFilter("No.", 'Y');
        CheckCard(Pg, 261,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '|error Argument: Invalid Conversion. Source: String, Destination: NavInteger.||' +
            'error TestAssertEquals: AssertEquals for Field: IntValue Expected = ''0'', Actual = ''''|equal|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // a filter of the test took the row the page showed, then FilterOnOtherField: an Integer and a Text on a Card.
    [Test]
    procedure Card_FilterWithoutMatch_FilterOnOtherField_Reads()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Pg.Filter.SetFilter(IntValue, '77');
        CheckCard(Pg, 271,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '|error Argument: Invalid Conversion. Source: String, Destination: NavInteger.||' +
            'error TestAssertEquals: AssertEquals for Field: IntValue Expected = ''0'', Actual = ''''|equal|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // a filter of the test took the row the page showed, then FilterCleared: an Integer and a Text on a Card.
    [Test]
    procedure Card_FilterWithoutMatch_FilterCleared_Reads()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Pg.Filter.SetFilter("No.", '');
        CheckCard(Pg, 281,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '5|5|5|error TestAssertEquals: AssertEquals for Field: IntValue Expected = ''0'', Actual = ''5''|' +
            'error TestAssertEquals: AssertEquals for Field: IntValue Expected = '''', Actual = ''5''|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // a filter of the test took the row the page showed, then First: an Integer and a Text on a Card.
    [Test]
    procedure Card_FilterWithoutMatch_First_Reads()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        if Pg.First() then;
        CheckCard(Pg, 291,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '|error Argument: Invalid Conversion. Source: String, Destination: NavInteger.||' +
            'error TestAssertEquals: AssertEquals for Field: IntValue Expected = ''0'', Actual = ''''|equal|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // a filter of the test took the row the page showed, then Last: an Integer and a Text on a Card.
    [Test]
    procedure Card_FilterWithoutMatch_Last_Reads()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        if Pg.Last() then;
        CheckCard(Pg, 301,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '|error Argument: Invalid Conversion. Source: String, Destination: NavInteger.||' +
            'error TestAssertEquals: AssertEquals for Field: IntValue Expected = ''0'', Actual = ''''|equal|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // a filter of the test took the row the page showed, then Next: an Integer and a Text on a Card.
    [Test]
    procedure Card_FilterWithoutMatch_Next_Reads()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        if Pg.Next() then;
        CheckCard(Pg, 311,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '|error Argument: Invalid Conversion. Source: String, Destination: NavInteger.||' +
            'error TestAssertEquals: AssertEquals for Field: IntValue Expected = ''0'', Actual = ''''|equal|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // a filter of the test took the row the page showed, then Previous: an Integer and a Text on a Card.
    [Test]
    procedure Card_FilterWithoutMatch_Previous_Reads()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        if Pg.Previous() then;
        CheckCard(Pg, 321,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '|error Argument: Invalid Conversion. Source: String, Destination: NavInteger.||' +
            'error TestAssertEquals: AssertEquals for Field: IntValue Expected = ''0'', Actual = ''''|equal|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // a filter of the test took the row the page showed, then GoToKey: an Integer and a Text on a Card.
    [Test]
    procedure Card_FilterWithoutMatch_GoToKey_Reads()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        if Pg.GoToKey('X') then;
        CheckCard(Pg, 331,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '|error Argument: Invalid Conversion. Source: String, Destination: NavInteger.||' +
            'error TestAssertEquals: AssertEquals for Field: IntValue Expected = ''0'', Actual = ''''|equal|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // a filter of the test took the row the page showed, then Action: an Integer and a Text on a Card.
    [Test]
    procedure Card_FilterWithoutMatch_Action_Reads()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Pg.DoNothing.Invoke();
        CheckCard(Pg, 341,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '|error Argument: Invalid Conversion. Source: String, Destination: NavInteger.||' +
            'error TestAssertEquals: AssertEquals for Field: IntValue Expected = ''0'', Actual = ''''|equal|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // a filter of the test took the row the page showed, then MatchingFilterThenNone: an Integer and a Text on a Card.
    [Test]
    procedure Card_FilterWithoutMatch_MatchingFilterThenNone_Reads()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Pg.Filter.SetFilter("No.", 'R1');
        Pg.Filter.SetFilter("No.", 'Y');
        CheckCard(Pg, 351,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '|error Argument: Invalid Conversion. Source: String, Destination: NavInteger.||' +
            'error TestAssertEquals: AssertEquals for Field: IntValue Expected = ''0'', Actual = ''''|equal|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // OpenEdit on an empty table: an Integer and a Text on a Card.
    [Test]
    procedure Card_NoRow_OpenEdit_Reads()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Pg.OpenEdit();
        CheckCard(Pg, 361,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '0|0|0|equal|error TestAssertEquals: AssertEquals for Field: IntValue Expected = '''', Actual = ''0''|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // OpenEdit, then a filter of the test took the row: an Integer and a Text on a Card.
    [Test]
    procedure Card_FilterWithoutMatch_OpenEdit_Reads()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenEdit();
        Pg.Filter.SetFilter("No.", 'X');
        CheckCard(Pg, 371,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '|error Argument: Invalid Conversion. Source: String, Destination: NavInteger.||' +
            'error TestAssertEquals: AssertEquals for Field: IntValue Expected = ''0'', Actual = ''''|equal|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // OpenView found no row: Value of the controls of the group FlowField on a Card.
    [Test]
    procedure Card_NoRow_FlowField_Value()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Pg.OpenView();
        CheckCard(Pg, 381,
            'LineCount|HasLines|FirstName|LineSum',
            '0');
        Pg.Close();
    end;

    // OpenView found no row: the typed read of the same controls on a Card.
    [Test]
    procedure Card_NoRow_FlowField_TypedRead()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Pg.OpenView();
        CheckCard(Pg, 385,
            'LineCount_AsInteger|HasLines_AsBoolean|FirstName_AsInteger|LineSum_AsDecimal',
            '0|error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|0|0');
        Pg.Close();
    end;

    // OpenView found no row: AssertEquals of '0' and of an empty text on the same controls of a Card.
    [Test]
    procedure Card_NoRow_FlowField_AssertEquals()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Pg.OpenView();
        CheckCard(Pg, 389,
            'LineCount_Zero|LineCount_Blank|HasLines_Zero|HasLines_Blank|FirstName_Zero|FirstName_Blank|LineSum_Zero|LineSum_Blank',
            'equal|error TestAssertEquals: AssertEquals for Field: LineCount Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: HasLines Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: FirstName Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: LineSum Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // OpenView found no row: Value of the controls of the group IntegerFormat on a Card.
    [Test]
    procedure Card_NoRow_IntegerFormat_Value()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Pg.OpenView();
        CheckCard(Pg, 397,
            'FieldBlankZero|FieldBlankNeg|CtlBlankZero|CtlDontBlank|CtlNumsZero|CtlNumsNeg|CtlNumsPos|CtlNumsNegZero|CtlNumsZeroPos|' +
            'CtlIntAuto10',
            '0');
        Pg.Close();
    end;

    // OpenView found no row: the typed read of the same controls on a Card.
    [Test]
    procedure Card_NoRow_IntegerFormat_TypedRead()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Pg.OpenView();
        CheckCard(Pg, 407,
            'FieldBlankZero_AsInteger|FieldBlankNeg_AsInteger|CtlBlankZero_AsInteger|CtlDontBlank_AsInteger|CtlNumsZero_AsInteger|' +
            'CtlNumsNeg_AsInteger|CtlNumsPos_AsInteger|CtlNumsNegZero_AsInteger|CtlNumsZeroPos_AsInteger|CtlIntAuto10_AsInteger',
            '0');
        Pg.Close();
    end;

    // OpenView found no row: AssertEquals of '0' and of an empty text on the same controls of a Card.
    [Test]
    procedure Card_NoRow_IntegerFormat_AssertEquals()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Pg.OpenView();
        CheckCard(Pg, 417,
            'FieldBlankZero_Zero|FieldBlankZero_Blank|FieldBlankNeg_Zero|FieldBlankNeg_Blank|CtlBlankZero_Zero|CtlBlankZero_Blank|' +
            'CtlDontBlank_Zero|CtlDontBlank_Blank|CtlNumsZero_Zero|CtlNumsZero_Blank|CtlNumsNeg_Zero|CtlNumsNeg_Blank|CtlNumsPos_Zero|' +
            'CtlNumsPos_Blank|CtlNumsNegZero_Zero|CtlNumsNegZero_Blank|CtlNumsZeroPos_Zero|CtlNumsZeroPos_Blank|CtlIntAuto10_Zero|' +
            'CtlIntAuto10_Blank',
            'equal|error TestAssertEquals: AssertEquals for Field: FieldBlankZero Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: FieldBlankNeg Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CtlBlankZero Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CtlDontBlank Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CtlNumsZero Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CtlNumsNeg Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CtlNumsPos Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CtlNumsNegZero Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CtlNumsZeroPos Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CtlIntAuto10 Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // OpenView found no row: Value of the controls of the group DecimalFormat on a Card.
    [Test]
    procedure Card_NoRow_DecimalFormat_Value()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Pg.OpenView();
        CheckCard(Pg, 437,
            'FieldPlaces|CtlPlaces|FieldAuto|CtlAuto1|CtlAuto10|CtlDecBlank',
            '0');
        Pg.Close();
    end;

    // OpenView found no row: the typed read of the same controls on a Card.
    [Test]
    procedure Card_NoRow_DecimalFormat_TypedRead()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Pg.OpenView();
        CheckCard(Pg, 443,
            'FieldPlaces_AsDecimal|CtlPlaces_AsDecimal|FieldAuto_AsDecimal|CtlAuto1_AsDecimal|CtlAuto10_AsDecimal|CtlDecBlank_AsDecimal',
            '0');
        Pg.Close();
    end;

    // OpenView found no row: AssertEquals of '0' and of an empty text on the same controls of a Card.
    [Test]
    procedure Card_NoRow_DecimalFormat_AssertEquals()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Pg.OpenView();
        CheckCard(Pg, 449,
            'FieldPlaces_Zero|FieldPlaces_Blank|CtlPlaces_Zero|CtlPlaces_Blank|FieldAuto_Zero|FieldAuto_Blank|CtlAuto1_Zero|CtlAuto1_Blank|' +
            'CtlAuto10_Zero|CtlAuto10_Blank|CtlDecBlank_Zero|CtlDecBlank_Blank',
            'equal|error TestAssertEquals: AssertEquals for Field: FieldPlaces Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CtlPlaces Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: FieldAuto Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CtlAuto1 Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CtlAuto10 Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CtlDecBlank Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // OpenView found no row: Value of the controls of the group ExtensionControl on a Card.
    [Test]
    procedure Card_NoRow_ExtensionControl_Value()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Pg.OpenView();
        CheckCard(Pg, 461,
            'ExtInt|ExtText',
            '0');
        Pg.Close();
    end;

    // OpenView found no row: the typed read of the same controls on a Card.
    [Test]
    procedure Card_NoRow_ExtensionControl_TypedRead()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Pg.OpenView();
        CheckCard(Pg, 463,
            'ExtInt_AsInteger|ExtText_AsInteger',
            '0');
        Pg.Close();
    end;

    // OpenView found no row: AssertEquals of '0' and of an empty text on the same controls of a Card.
    [Test]
    procedure Card_NoRow_ExtensionControl_AssertEquals()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Pg.OpenView();
        CheckCard(Pg, 465,
            'ExtInt_Zero|ExtInt_Blank|ExtText_Zero|ExtText_Blank',
            'equal|error TestAssertEquals: AssertEquals for Field: ExtInt Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: ExtText Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // OpenView found no row: Value of the controls of the group WideFormat on a Card.
    [Test]
    procedure Card_NoRow_WideFormat_Value()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Pg.OpenView();
        CheckCard(Pg, 469,
            'WideInt|WideBlankZero|WideNumsNeg|WidePlaces',
            '0');
        Pg.Close();
    end;

    // OpenView found no row: the typed read of the same controls on a Card.
    [Test]
    procedure Card_NoRow_WideFormat_TypedRead()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Pg.OpenView();
        CheckCard(Pg, 473,
            'WideInt_AsInteger|WideBlankZero_AsInteger|WideNumsNeg_AsInteger|WidePlaces_AsDecimal',
            '0');
        Pg.Close();
    end;

    // OpenView found no row: AssertEquals of '0' and of an empty text on the same controls of a Card.
    [Test]
    procedure Card_NoRow_WideFormat_AssertEquals()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Pg.OpenView();
        CheckCard(Pg, 477,
            'WideInt_Zero|WideInt_Blank|WideBlankZero_Zero|WideBlankZero_Blank|WideNumsNeg_Zero|WideNumsNeg_Blank|WidePlaces_Zero|' +
            'WidePlaces_Blank',
            'equal|error TestAssertEquals: AssertEquals for Field: WideInt Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WideBlankZero Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WideNumsNeg Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WidePlaces Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // a filter of the test took the row: Value of the controls of the group FlowField on a Card.
    [Test]
    procedure Card_FilterWithoutMatch_FlowField_Value()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckCard(Pg, 485,
            'LineCount|HasLines|FirstName|LineSum',
            '|0|0|');
        Pg.Close();
    end;

    // a filter of the test took the row: the typed read of the same controls on a Card.
    [Test]
    procedure Card_FilterWithoutMatch_FlowField_TypedRead()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckCard(Pg, 489,
            'LineCount_AsInteger|HasLines_AsBoolean|FirstName_AsInteger|LineSum_AsDecimal',
            'error Argument: Invalid Conversion. Source: String, Destination: NavInteger.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|0|' +
            'error AL:Format: The input string '''' was not in a correct format.');
        Pg.Close();
    end;

    // a filter of the test took the row: AssertEquals of '0' and of an empty text on the same controls of a Card.
    [Test]
    procedure Card_FilterWithoutMatch_FlowField_AssertEquals()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckCard(Pg, 493,
            'LineCount_Zero|LineCount_Blank|HasLines_Zero|HasLines_Blank|FirstName_Zero|FirstName_Blank|LineSum_Zero|LineSum_Blank',
            'error TestAssertEquals: AssertEquals for Field: LineCount Expected = ''0'', Actual = ''''|equal|equal|' +
            'error TestAssertEquals: AssertEquals for Field: HasLines Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: FirstName Expected = '''', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: LineSum Expected = ''0'', Actual = ''''|equal');
        Pg.Close();
    end;

    // a filter of the test took the row: Value of the controls of the group IntegerFormat on a Card.
    [Test]
    procedure Card_FilterWithoutMatch_IntegerFormat_Value()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckCard(Pg, 501,
            'FieldBlankZero|FieldBlankNeg|CtlBlankZero|CtlDontBlank|CtlNumsZero|CtlNumsNeg|CtlNumsPos|CtlNumsNegZero|CtlNumsZeroPos|' +
            'CtlIntAuto10',
            '');
        Pg.Close();
    end;

    // a filter of the test took the row: the typed read of the same controls on a Card.
    [Test]
    procedure Card_FilterWithoutMatch_IntegerFormat_TypedRead()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckCard(Pg, 511,
            'FieldBlankZero_AsInteger|FieldBlankNeg_AsInteger|CtlBlankZero_AsInteger|CtlDontBlank_AsInteger|CtlNumsZero_AsInteger|' +
            'CtlNumsNeg_AsInteger|CtlNumsPos_AsInteger|CtlNumsNegZero_AsInteger|CtlNumsZeroPos_AsInteger|CtlIntAuto10_AsInteger',
            'error Argument: Invalid Conversion. Source: String, Destination: NavInteger.');
        Pg.Close();
    end;

    // a filter of the test took the row: AssertEquals of '0' and of an empty text on the same controls of a Card.
    [Test]
    procedure Card_FilterWithoutMatch_IntegerFormat_AssertEquals()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckCard(Pg, 521,
            'FieldBlankZero_Zero|FieldBlankZero_Blank|FieldBlankNeg_Zero|FieldBlankNeg_Blank|CtlBlankZero_Zero|CtlBlankZero_Blank|' +
            'CtlDontBlank_Zero|CtlDontBlank_Blank|CtlNumsZero_Zero|CtlNumsZero_Blank|CtlNumsNeg_Zero|CtlNumsNeg_Blank|CtlNumsPos_Zero|' +
            'CtlNumsPos_Blank|CtlNumsNegZero_Zero|CtlNumsNegZero_Blank|CtlNumsZeroPos_Zero|CtlNumsZeroPos_Blank|CtlIntAuto10_Zero|' +
            'CtlIntAuto10_Blank',
            'error TestAssertEquals: AssertEquals for Field: FieldBlankZero Expected = ''0'', Actual = ''''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: FieldBlankNeg Expected = ''0'', Actual = ''''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CtlBlankZero Expected = ''0'', Actual = ''''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CtlDontBlank Expected = ''0'', Actual = ''''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CtlNumsZero Expected = ''0'', Actual = ''''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CtlNumsNeg Expected = ''0'', Actual = ''''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CtlNumsPos Expected = ''0'', Actual = ''''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CtlNumsNegZero Expected = ''0'', Actual = ''''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CtlNumsZeroPos Expected = ''0'', Actual = ''''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CtlIntAuto10 Expected = ''0'', Actual = ''''|equal');
        Pg.Close();
    end;

    // a filter of the test took the row: Value of the controls of the group DecimalFormat on a Card.
    [Test]
    procedure Card_FilterWithoutMatch_DecimalFormat_Value()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckCard(Pg, 541,
            'FieldPlaces|CtlPlaces|FieldAuto|CtlAuto1|CtlAuto10|CtlDecBlank',
            '');
        Pg.Close();
    end;

    // a filter of the test took the row: the typed read of the same controls on a Card.
    [Test]
    procedure Card_FilterWithoutMatch_DecimalFormat_TypedRead()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckCard(Pg, 547,
            'FieldPlaces_AsDecimal|CtlPlaces_AsDecimal|FieldAuto_AsDecimal|CtlAuto1_AsDecimal|CtlAuto10_AsDecimal|CtlDecBlank_AsDecimal',
            'error AL:Format: The input string '''' was not in a correct format.');
        Pg.Close();
    end;

    // a filter of the test took the row: AssertEquals of '0' and of an empty text on the same controls of a Card.
    [Test]
    procedure Card_FilterWithoutMatch_DecimalFormat_AssertEquals()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckCard(Pg, 553,
            'FieldPlaces_Zero|FieldPlaces_Blank|CtlPlaces_Zero|CtlPlaces_Blank|FieldAuto_Zero|FieldAuto_Blank|CtlAuto1_Zero|CtlAuto1_Blank|' +
            'CtlAuto10_Zero|CtlAuto10_Blank|CtlDecBlank_Zero|CtlDecBlank_Blank',
            'error TestAssertEquals: AssertEquals for Field: FieldPlaces Expected = ''0'', Actual = ''''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CtlPlaces Expected = ''0'', Actual = ''''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: FieldAuto Expected = ''0'', Actual = ''''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CtlAuto1 Expected = ''0'', Actual = ''''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CtlAuto10 Expected = ''0'', Actual = ''''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CtlDecBlank Expected = ''0'', Actual = ''''|equal');
        Pg.Close();
    end;

    // a filter of the test took the row: Value of the controls of the group ExtensionControl on a Card.
    [Test]
    procedure Card_FilterWithoutMatch_ExtensionControl_Value()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckCard(Pg, 565,
            'ExtInt|ExtText',
            '|0');
        Pg.Close();
    end;

    // a filter of the test took the row: the typed read of the same controls on a Card.
    [Test]
    procedure Card_FilterWithoutMatch_ExtensionControl_TypedRead()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckCard(Pg, 567,
            'ExtInt_AsInteger|ExtText_AsInteger',
            'error Argument: Invalid Conversion. Source: String, Destination: NavInteger.|0');
        Pg.Close();
    end;

    // a filter of the test took the row: AssertEquals of '0' and of an empty text on the same controls of a Card.
    [Test]
    procedure Card_FilterWithoutMatch_ExtensionControl_AssertEquals()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckCard(Pg, 569,
            'ExtInt_Zero|ExtInt_Blank|ExtText_Zero|ExtText_Blank',
            'error TestAssertEquals: AssertEquals for Field: ExtInt Expected = ''0'', Actual = ''''|equal|equal|' +
            'error TestAssertEquals: AssertEquals for Field: ExtText Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // a filter of the test took the row: Value of the controls of the group WideFormat on a Card.
    [Test]
    procedure Card_FilterWithoutMatch_WideFormat_Value()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckCard(Pg, 573,
            'WideInt|WideBlankZero|WideNumsNeg|WidePlaces',
            '');
        Pg.Close();
    end;

    // a filter of the test took the row: the typed read of the same controls on a Card.
    [Test]
    procedure Card_FilterWithoutMatch_WideFormat_TypedRead()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckCard(Pg, 577,
            'WideInt_AsInteger|WideBlankZero_AsInteger|WideNumsNeg_AsInteger|WidePlaces_AsDecimal',
            'error Argument: Invalid Conversion. Source: String, Destination: NavInteger.|' +
            'error Argument: Invalid Conversion. Source: String, Destination: NavInteger.|' +
            'error Argument: Invalid Conversion. Source: String, Destination: NavInteger.|' +
            'error AL:Format: The input string '''' was not in a correct format.');
        Pg.Close();
    end;

    // a filter of the test took the row: AssertEquals of '0' and of an empty text on the same controls of a Card.
    [Test]
    procedure Card_FilterWithoutMatch_WideFormat_AssertEquals()
    var
        Pg: TestPage "TP Cue State Card";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckCard(Pg, 581,
            'WideInt_Zero|WideInt_Blank|WideBlankZero_Zero|WideBlankZero_Blank|WideNumsNeg_Zero|WideNumsNeg_Blank|WidePlaces_Zero|' +
            'WidePlaces_Blank',
            'error TestAssertEquals: AssertEquals for Field: WideInt Expected = ''0'', Actual = ''''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WideBlankZero Expected = ''0'', Actual = ''''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WideNumsNeg Expected = ''0'', Actual = ''''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WidePlaces Expected = ''0'', Actual = ''''|equal');
        Pg.Close();
    end;

    // OpenView found no row, then NoCall: an Integer and a Text on a List.
    [Test]
    procedure List_NoRow_NoCall_Reads()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Pg.OpenView();
        CheckList(Pg, 1,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '0|0|0|equal|error TestAssertEquals: AssertEquals for Field: IntValue Expected = '''', Actual = ''0''|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // OpenView found no row, then GetField: an Integer and a Text on a List.
    [Test]
    procedure List_NoRow_GetField_Reads()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Pg.OpenView();
        if Pg.GetField(194217207).Value() = '' then;
        CheckList(Pg, 11,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '0|0|0|equal|error TestAssertEquals: AssertEquals for Field: IntValue Expected = '''', Actual = ''0''|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // OpenView found no row, then GetFieldOfTheControl: an Integer and a Text on a List.
    [Test]
    procedure List_NoRow_GetFieldOfTheControl_Reads()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Pg.OpenView();
        if Pg.GetField(961049152).Value() = '' then;
        CheckList(Pg, 21,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '0|0|0|equal|error TestAssertEquals: AssertEquals for Field: IntValue Expected = '''', Actual = ''0''|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // OpenView found no row, then Caption: an Integer and a Text on a List.
    [Test]
    procedure List_NoRow_Caption_Reads()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Pg.OpenView();
        if Pg.IntValue.Caption() = '' then;
        CheckList(Pg, 31,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '0|0|0|equal|error TestAssertEquals: AssertEquals for Field: IntValue Expected = '''', Actual = ''0''|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // OpenView found no row, then Visible: an Integer and a Text on a List.
    [Test]
    procedure List_NoRow_Visible_Reads()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Pg.OpenView();
        if Pg.IntValue.Visible() then;
        CheckList(Pg, 41,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '0|0|0|equal|error TestAssertEquals: AssertEquals for Field: IntValue Expected = '''', Actual = ''0''|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // OpenView found no row, then EnabledAndEditable: an Integer and a Text on a List.
    [Test]
    procedure List_NoRow_EnabledAndEditable_Reads()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Pg.OpenView();
        if Pg.IntValue.Enabled() then;
        if Pg.IntValue.Editable() then;
        CheckList(Pg, 51,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '0|0|0|equal|error TestAssertEquals: AssertEquals for Field: IntValue Expected = '''', Actual = ''0''|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // OpenView found no row, then PageCaption: an Integer and a Text on a List.
    [Test]
    procedure List_NoRow_PageCaption_Reads()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Pg.OpenView();
        if Pg.Caption() = '' then;
        CheckList(Pg, 61,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '0|0|0|equal|error TestAssertEquals: AssertEquals for Field: IntValue Expected = '''', Actual = ''0''|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // OpenView found no row, then GetFilter: an Integer and a Text on a List.
    [Test]
    procedure List_NoRow_GetFilter_Reads()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Pg.OpenView();
        if Pg.Filter.GetFilter("No.") = '' then;
        CheckList(Pg, 71,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '0|0|0|equal|error TestAssertEquals: AssertEquals for Field: IntValue Expected = '''', Actual = ''0''|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // OpenView found no row, then SecondFilter: an Integer and a Text on a List.
    [Test]
    procedure List_NoRow_SecondFilter_Reads()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'Y');
        CheckList(Pg, 81,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '0|0|0|equal|error TestAssertEquals: AssertEquals for Field: IntValue Expected = '''', Actual = ''0''|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // OpenView found no row, then FilterOnOtherField: an Integer and a Text on a List.
    [Test]
    procedure List_NoRow_FilterOnOtherField_Reads()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Pg.OpenView();
        Pg.Filter.SetFilter(IntValue, '77');
        CheckList(Pg, 91,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '0|0|0|equal|error TestAssertEquals: AssertEquals for Field: IntValue Expected = '''', Actual = ''0''|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // OpenView found no row, then FilterCleared: an Integer and a Text on a List.
    [Test]
    procedure List_NoRow_FilterCleared_Reads()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", '');
        CheckList(Pg, 101,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '0|0|0|equal|error TestAssertEquals: AssertEquals for Field: IntValue Expected = '''', Actual = ''0''|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // OpenView found no row, then First: an Integer and a Text on a List.
    [Test]
    procedure List_NoRow_First_Reads()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Pg.OpenView();
        if Pg.First() then;
        CheckList(Pg, 111,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '0|0|0|equal|error TestAssertEquals: AssertEquals for Field: IntValue Expected = '''', Actual = ''0''|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // OpenView found no row, then Last: an Integer and a Text on a List.
    [Test]
    procedure List_NoRow_Last_Reads()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Pg.OpenView();
        if Pg.Last() then;
        CheckList(Pg, 121,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '0|0|0|equal|error TestAssertEquals: AssertEquals for Field: IntValue Expected = '''', Actual = ''0''|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // OpenView found no row, then Next: an Integer and a Text on a List.
    [Test]
    procedure List_NoRow_Next_Reads()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Pg.OpenView();
        if Pg.Next() then;
        CheckList(Pg, 131,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '0|0|0|equal|error TestAssertEquals: AssertEquals for Field: IntValue Expected = '''', Actual = ''0''|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // OpenView found no row, then Previous: an Integer and a Text on a List.
    [Test]
    procedure List_NoRow_Previous_Reads()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Pg.OpenView();
        if Pg.Previous() then;
        CheckList(Pg, 141,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '0|0|0|equal|error TestAssertEquals: AssertEquals for Field: IntValue Expected = '''', Actual = ''0''|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // OpenView found no row, then GoToKey: an Integer and a Text on a List.
    [Test]
    procedure List_NoRow_GoToKey_Reads()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Pg.OpenView();
        if Pg.GoToKey('X') then;
        CheckList(Pg, 151,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '0|0|0|equal|error TestAssertEquals: AssertEquals for Field: IntValue Expected = '''', Actual = ''0''|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // OpenView found no row, then Action: an Integer and a Text on a List.
    [Test]
    procedure List_NoRow_Action_Reads()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Pg.OpenView();
        Pg.DoNothing.Invoke();
        CheckList(Pg, 161,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '0|0|0|equal|error TestAssertEquals: AssertEquals for Field: IntValue Expected = '''', Actual = ''0''|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // OpenView found no row, then MatchingFilterThenNone: an Integer and a Text on a List.
    [Test]
    procedure List_NoRow_MatchingFilterThenNone_Reads()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'R1');
        Pg.Filter.SetFilter("No.", 'Y');
        CheckList(Pg, 171,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '0|0|0|equal|error TestAssertEquals: AssertEquals for Field: IntValue Expected = '''', Actual = ''0''|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // a filter of the test took the row the page showed, then NoCall: an Integer and a Text on a List.
    [Test]
    procedure List_FilterWithoutMatch_NoCall_Reads()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckList(Pg, 181,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '|error Argument: Invalid Conversion. Source: String, Destination: NavInteger.||' +
            'error TestAssertEquals: AssertEquals for Field: IntValue Expected = ''0'', Actual = ''''|equal|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // a filter of the test took the row the page showed, then GetField: an Integer and a Text on a List.
    [Test]
    procedure List_FilterWithoutMatch_GetField_Reads()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        if Pg.GetField(194217207).Value() = '' then;
        CheckList(Pg, 191,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '|error Argument: Invalid Conversion. Source: String, Destination: NavInteger.||' +
            'error TestAssertEquals: AssertEquals for Field: IntValue Expected = ''0'', Actual = ''''|equal|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // a filter of the test took the row the page showed, then GetFieldOfTheControl: an Integer and a Text on a List.
    [Test]
    procedure List_FilterWithoutMatch_GetFieldOfTheControl_Reads()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        if Pg.GetField(961049152).Value() = '' then;
        CheckList(Pg, 201,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '|error Argument: Invalid Conversion. Source: String, Destination: NavInteger.||' +
            'error TestAssertEquals: AssertEquals for Field: IntValue Expected = ''0'', Actual = ''''|equal|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // a filter of the test took the row the page showed, then Caption: an Integer and a Text on a List.
    [Test]
    procedure List_FilterWithoutMatch_Caption_Reads()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        if Pg.IntValue.Caption() = '' then;
        CheckList(Pg, 211,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '|error Argument: Invalid Conversion. Source: String, Destination: NavInteger.||' +
            'error TestAssertEquals: AssertEquals for Field: IntValue Expected = ''0'', Actual = ''''|equal|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // a filter of the test took the row the page showed, then Visible: an Integer and a Text on a List.
    [Test]
    procedure List_FilterWithoutMatch_Visible_Reads()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        if Pg.IntValue.Visible() then;
        CheckList(Pg, 221,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '|error Argument: Invalid Conversion. Source: String, Destination: NavInteger.||' +
            'error TestAssertEquals: AssertEquals for Field: IntValue Expected = ''0'', Actual = ''''|equal|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // a filter of the test took the row the page showed, then EnabledAndEditable: an Integer and a Text on a List.
    [Test]
    procedure List_FilterWithoutMatch_EnabledAndEditable_Reads()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        if Pg.IntValue.Enabled() then;
        if Pg.IntValue.Editable() then;
        CheckList(Pg, 231,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '|error Argument: Invalid Conversion. Source: String, Destination: NavInteger.||' +
            'error TestAssertEquals: AssertEquals for Field: IntValue Expected = ''0'', Actual = ''''|equal|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // a filter of the test took the row the page showed, then PageCaption: an Integer and a Text on a List.
    [Test]
    procedure List_FilterWithoutMatch_PageCaption_Reads()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        if Pg.Caption() = '' then;
        CheckList(Pg, 241,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '|error Argument: Invalid Conversion. Source: String, Destination: NavInteger.||' +
            'error TestAssertEquals: AssertEquals for Field: IntValue Expected = ''0'', Actual = ''''|equal|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // a filter of the test took the row the page showed, then GetFilter: an Integer and a Text on a List.
    [Test]
    procedure List_FilterWithoutMatch_GetFilter_Reads()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        if Pg.Filter.GetFilter("No.") = '' then;
        CheckList(Pg, 251,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '|error Argument: Invalid Conversion. Source: String, Destination: NavInteger.||' +
            'error TestAssertEquals: AssertEquals for Field: IntValue Expected = ''0'', Actual = ''''|equal|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // a filter of the test took the row the page showed, then SecondFilter: an Integer and a Text on a List.
    [Test]
    procedure List_FilterWithoutMatch_SecondFilter_Reads()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Pg.Filter.SetFilter("No.", 'Y');
        CheckList(Pg, 261,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '|error Argument: Invalid Conversion. Source: String, Destination: NavInteger.||' +
            'error TestAssertEquals: AssertEquals for Field: IntValue Expected = ''0'', Actual = ''''|equal|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // a filter of the test took the row the page showed, then FilterOnOtherField: an Integer and a Text on a List.
    [Test]
    procedure List_FilterWithoutMatch_FilterOnOtherField_Reads()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Pg.Filter.SetFilter(IntValue, '77');
        CheckList(Pg, 271,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '|error Argument: Invalid Conversion. Source: String, Destination: NavInteger.||' +
            'error TestAssertEquals: AssertEquals for Field: IntValue Expected = ''0'', Actual = ''''|equal|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // a filter of the test took the row the page showed, then FilterCleared: an Integer and a Text on a List.
    [Test]
    procedure List_FilterWithoutMatch_FilterCleared_Reads()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Pg.Filter.SetFilter("No.", '');
        CheckList(Pg, 281,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '5|5|5|error TestAssertEquals: AssertEquals for Field: IntValue Expected = ''0'', Actual = ''5''|' +
            'error TestAssertEquals: AssertEquals for Field: IntValue Expected = '''', Actual = ''5''|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // a filter of the test took the row the page showed, then First: an Integer and a Text on a List.
    [Test]
    procedure List_FilterWithoutMatch_First_Reads()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        if Pg.First() then;
        CheckList(Pg, 291,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '|error Argument: Invalid Conversion. Source: String, Destination: NavInteger.||' +
            'error TestAssertEquals: AssertEquals for Field: IntValue Expected = ''0'', Actual = ''''|equal|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // a filter of the test took the row the page showed, then Last: an Integer and a Text on a List.
    [Test]
    procedure List_FilterWithoutMatch_Last_Reads()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        if Pg.Last() then;
        CheckList(Pg, 301,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '|error Argument: Invalid Conversion. Source: String, Destination: NavInteger.||' +
            'error TestAssertEquals: AssertEquals for Field: IntValue Expected = ''0'', Actual = ''''|equal|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // a filter of the test took the row the page showed, then Next: an Integer and a Text on a List.
    [Test]
    procedure List_FilterWithoutMatch_Next_Reads()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        if Pg.Next() then;
        CheckList(Pg, 311,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '|error Argument: Invalid Conversion. Source: String, Destination: NavInteger.||' +
            'error TestAssertEquals: AssertEquals for Field: IntValue Expected = ''0'', Actual = ''''|equal|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // a filter of the test took the row the page showed, then Previous: an Integer and a Text on a List.
    [Test]
    procedure List_FilterWithoutMatch_Previous_Reads()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        if Pg.Previous() then;
        CheckList(Pg, 321,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '|error Argument: Invalid Conversion. Source: String, Destination: NavInteger.||' +
            'error TestAssertEquals: AssertEquals for Field: IntValue Expected = ''0'', Actual = ''''|equal|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // a filter of the test took the row the page showed, then GoToKey: an Integer and a Text on a List.
    [Test]
    procedure List_FilterWithoutMatch_GoToKey_Reads()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        if Pg.GoToKey('X') then;
        CheckList(Pg, 331,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '|error Argument: Invalid Conversion. Source: String, Destination: NavInteger.||' +
            'error TestAssertEquals: AssertEquals for Field: IntValue Expected = ''0'', Actual = ''''|equal|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // a filter of the test took the row the page showed, then Action: an Integer and a Text on a List.
    [Test]
    procedure List_FilterWithoutMatch_Action_Reads()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Pg.DoNothing.Invoke();
        CheckList(Pg, 341,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '|error Argument: Invalid Conversion. Source: String, Destination: NavInteger.||' +
            'error TestAssertEquals: AssertEquals for Field: IntValue Expected = ''0'', Actual = ''''|equal|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // a filter of the test took the row the page showed, then MatchingFilterThenNone: an Integer and a Text on a List.
    [Test]
    procedure List_FilterWithoutMatch_MatchingFilterThenNone_Reads()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Pg.Filter.SetFilter("No.", 'R1');
        Pg.Filter.SetFilter("No.", 'Y');
        CheckList(Pg, 351,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '|error Argument: Invalid Conversion. Source: String, Destination: NavInteger.||' +
            'error TestAssertEquals: AssertEquals for Field: IntValue Expected = ''0'', Actual = ''''|equal|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // OpenEdit on an empty table: an Integer and a Text on a List.
    [Test]
    procedure List_NoRow_OpenEdit_Reads()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Pg.OpenEdit();
        CheckList(Pg, 361,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '0|0|0|equal|error TestAssertEquals: AssertEquals for Field: IntValue Expected = '''', Actual = ''0''|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // OpenEdit, then a filter of the test took the row: an Integer and a Text on a List.
    [Test]
    procedure List_FilterWithoutMatch_OpenEdit_Reads()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenEdit();
        Pg.Filter.SetFilter("No.", 'X');
        CheckList(Pg, 371,
            'IntValue|IntValue_AsInteger|IntValue_ById|IntValue_Zero|IntValue_Blank|TextValue|TextValue_AsInteger|TextValue_ById|TextValue_Zero|' +
            'TextValue_Blank',
            '|error Argument: Invalid Conversion. Source: String, Destination: NavInteger.||' +
            'error TestAssertEquals: AssertEquals for Field: IntValue Expected = ''0'', Actual = ''''|equal|0|0|0|equal|' +
            'error TestAssertEquals: AssertEquals for Field: TextValue Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // OpenView found no row: Value of the controls of the group FlowField on a List.
    [Test]
    procedure List_NoRow_FlowField_Value()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Pg.OpenView();
        CheckList(Pg, 381,
            'LineCount|HasLines|FirstName|LineSum',
            '0');
        Pg.Close();
    end;

    // OpenView found no row: the typed read of the same controls on a List.
    [Test]
    procedure List_NoRow_FlowField_TypedRead()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Pg.OpenView();
        CheckList(Pg, 385,
            'LineCount_AsInteger|HasLines_AsBoolean|FirstName_AsInteger|LineSum_AsDecimal',
            '0|error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|0|0');
        Pg.Close();
    end;

    // OpenView found no row: AssertEquals of '0' and of an empty text on the same controls of a List.
    [Test]
    procedure List_NoRow_FlowField_AssertEquals()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Pg.OpenView();
        CheckList(Pg, 389,
            'LineCount_Zero|LineCount_Blank|HasLines_Zero|HasLines_Blank|FirstName_Zero|FirstName_Blank|LineSum_Zero|LineSum_Blank',
            'equal|error TestAssertEquals: AssertEquals for Field: LineCount Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: HasLines Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: FirstName Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: LineSum Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // OpenView found no row: Value of the controls of the group IntegerFormat on a List.
    [Test]
    procedure List_NoRow_IntegerFormat_Value()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Pg.OpenView();
        CheckList(Pg, 397,
            'FieldBlankZero|FieldBlankNeg|CtlBlankZero|CtlDontBlank|CtlNumsZero|CtlNumsNeg|CtlNumsPos|CtlNumsNegZero|CtlNumsZeroPos|' +
            'CtlIntAuto10',
            '0');
        Pg.Close();
    end;

    // OpenView found no row: the typed read of the same controls on a List.
    [Test]
    procedure List_NoRow_IntegerFormat_TypedRead()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Pg.OpenView();
        CheckList(Pg, 407,
            'FieldBlankZero_AsInteger|FieldBlankNeg_AsInteger|CtlBlankZero_AsInteger|CtlDontBlank_AsInteger|CtlNumsZero_AsInteger|' +
            'CtlNumsNeg_AsInteger|CtlNumsPos_AsInteger|CtlNumsNegZero_AsInteger|CtlNumsZeroPos_AsInteger|CtlIntAuto10_AsInteger',
            '0');
        Pg.Close();
    end;

    // OpenView found no row: AssertEquals of '0' and of an empty text on the same controls of a List.
    [Test]
    procedure List_NoRow_IntegerFormat_AssertEquals()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Pg.OpenView();
        CheckList(Pg, 417,
            'FieldBlankZero_Zero|FieldBlankZero_Blank|FieldBlankNeg_Zero|FieldBlankNeg_Blank|CtlBlankZero_Zero|CtlBlankZero_Blank|' +
            'CtlDontBlank_Zero|CtlDontBlank_Blank|CtlNumsZero_Zero|CtlNumsZero_Blank|CtlNumsNeg_Zero|CtlNumsNeg_Blank|CtlNumsPos_Zero|' +
            'CtlNumsPos_Blank|CtlNumsNegZero_Zero|CtlNumsNegZero_Blank|CtlNumsZeroPos_Zero|CtlNumsZeroPos_Blank|CtlIntAuto10_Zero|' +
            'CtlIntAuto10_Blank',
            'equal|error TestAssertEquals: AssertEquals for Field: FieldBlankZero Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: FieldBlankNeg Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CtlBlankZero Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CtlDontBlank Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CtlNumsZero Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CtlNumsNeg Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CtlNumsPos Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CtlNumsNegZero Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CtlNumsZeroPos Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CtlIntAuto10 Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // OpenView found no row: Value of the controls of the group DecimalFormat on a List.
    [Test]
    procedure List_NoRow_DecimalFormat_Value()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Pg.OpenView();
        CheckList(Pg, 437,
            'FieldPlaces|CtlPlaces|FieldAuto|CtlAuto1|CtlAuto10|CtlDecBlank',
            '0');
        Pg.Close();
    end;

    // OpenView found no row: the typed read of the same controls on a List.
    [Test]
    procedure List_NoRow_DecimalFormat_TypedRead()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Pg.OpenView();
        CheckList(Pg, 443,
            'FieldPlaces_AsDecimal|CtlPlaces_AsDecimal|FieldAuto_AsDecimal|CtlAuto1_AsDecimal|CtlAuto10_AsDecimal|CtlDecBlank_AsDecimal',
            '0');
        Pg.Close();
    end;

    // OpenView found no row: AssertEquals of '0' and of an empty text on the same controls of a List.
    [Test]
    procedure List_NoRow_DecimalFormat_AssertEquals()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Pg.OpenView();
        CheckList(Pg, 449,
            'FieldPlaces_Zero|FieldPlaces_Blank|CtlPlaces_Zero|CtlPlaces_Blank|FieldAuto_Zero|FieldAuto_Blank|CtlAuto1_Zero|CtlAuto1_Blank|' +
            'CtlAuto10_Zero|CtlAuto10_Blank|CtlDecBlank_Zero|CtlDecBlank_Blank',
            'equal|error TestAssertEquals: AssertEquals for Field: FieldPlaces Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CtlPlaces Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: FieldAuto Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CtlAuto1 Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CtlAuto10 Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CtlDecBlank Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // OpenView found no row: Value of the controls of the group ExtensionControl on a List.
    [Test]
    procedure List_NoRow_ExtensionControl_Value()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Pg.OpenView();
        CheckList(Pg, 461,
            'ExtInt|ExtText',
            '0');
        Pg.Close();
    end;

    // OpenView found no row: the typed read of the same controls on a List.
    [Test]
    procedure List_NoRow_ExtensionControl_TypedRead()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Pg.OpenView();
        CheckList(Pg, 463,
            'ExtInt_AsInteger|ExtText_AsInteger',
            '0');
        Pg.Close();
    end;

    // OpenView found no row: AssertEquals of '0' and of an empty text on the same controls of a List.
    [Test]
    procedure List_NoRow_ExtensionControl_AssertEquals()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Pg.OpenView();
        CheckList(Pg, 465,
            'ExtInt_Zero|ExtInt_Blank|ExtText_Zero|ExtText_Blank',
            'equal|error TestAssertEquals: AssertEquals for Field: ExtInt Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: ExtText Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // OpenView found no row: Value of the controls of the group WideFormat on a List.
    [Test]
    procedure List_NoRow_WideFormat_Value()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Pg.OpenView();
        CheckList(Pg, 469,
            'WideInt|WideBlankZero|WideNumsNeg|WidePlaces',
            '0');
        Pg.Close();
    end;

    // OpenView found no row: the typed read of the same controls on a List.
    [Test]
    procedure List_NoRow_WideFormat_TypedRead()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Pg.OpenView();
        CheckList(Pg, 473,
            'WideInt_AsInteger|WideBlankZero_AsInteger|WideNumsNeg_AsInteger|WidePlaces_AsDecimal',
            '0');
        Pg.Close();
    end;

    // OpenView found no row: AssertEquals of '0' and of an empty text on the same controls of a List.
    [Test]
    procedure List_NoRow_WideFormat_AssertEquals()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Pg.OpenView();
        CheckList(Pg, 477,
            'WideInt_Zero|WideInt_Blank|WideBlankZero_Zero|WideBlankZero_Blank|WideNumsNeg_Zero|WideNumsNeg_Blank|WidePlaces_Zero|' +
            'WidePlaces_Blank',
            'equal|error TestAssertEquals: AssertEquals for Field: WideInt Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WideBlankZero Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WideNumsNeg Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WidePlaces Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // a filter of the test took the row: Value of the controls of the group FlowField on a List.
    [Test]
    procedure List_FilterWithoutMatch_FlowField_Value()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckList(Pg, 485,
            'LineCount|HasLines|FirstName|LineSum',
            '|0|0|');
        Pg.Close();
    end;

    // a filter of the test took the row: the typed read of the same controls on a List.
    [Test]
    procedure List_FilterWithoutMatch_FlowField_TypedRead()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckList(Pg, 489,
            'LineCount_AsInteger|HasLines_AsBoolean|FirstName_AsInteger|LineSum_AsDecimal',
            'error Argument: Invalid Conversion. Source: String, Destination: NavInteger.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|0|' +
            'error AL:Format: The input string '''' was not in a correct format.');
        Pg.Close();
    end;

    // a filter of the test took the row: AssertEquals of '0' and of an empty text on the same controls of a List.
    [Test]
    procedure List_FilterWithoutMatch_FlowField_AssertEquals()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckList(Pg, 493,
            'LineCount_Zero|LineCount_Blank|HasLines_Zero|HasLines_Blank|FirstName_Zero|FirstName_Blank|LineSum_Zero|LineSum_Blank',
            'error TestAssertEquals: AssertEquals for Field: LineCount Expected = ''0'', Actual = ''''|equal|equal|' +
            'error TestAssertEquals: AssertEquals for Field: HasLines Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: FirstName Expected = '''', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: LineSum Expected = ''0'', Actual = ''''|equal');
        Pg.Close();
    end;

    // a filter of the test took the row: Value of the controls of the group IntegerFormat on a List.
    [Test]
    procedure List_FilterWithoutMatch_IntegerFormat_Value()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckList(Pg, 501,
            'FieldBlankZero|FieldBlankNeg|CtlBlankZero|CtlDontBlank|CtlNumsZero|CtlNumsNeg|CtlNumsPos|CtlNumsNegZero|CtlNumsZeroPos|' +
            'CtlIntAuto10',
            '');
        Pg.Close();
    end;

    // a filter of the test took the row: the typed read of the same controls on a List.
    [Test]
    procedure List_FilterWithoutMatch_IntegerFormat_TypedRead()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckList(Pg, 511,
            'FieldBlankZero_AsInteger|FieldBlankNeg_AsInteger|CtlBlankZero_AsInteger|CtlDontBlank_AsInteger|CtlNumsZero_AsInteger|' +
            'CtlNumsNeg_AsInteger|CtlNumsPos_AsInteger|CtlNumsNegZero_AsInteger|CtlNumsZeroPos_AsInteger|CtlIntAuto10_AsInteger',
            'error Argument: Invalid Conversion. Source: String, Destination: NavInteger.');
        Pg.Close();
    end;

    // a filter of the test took the row: AssertEquals of '0' and of an empty text on the same controls of a List.
    [Test]
    procedure List_FilterWithoutMatch_IntegerFormat_AssertEquals()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckList(Pg, 521,
            'FieldBlankZero_Zero|FieldBlankZero_Blank|FieldBlankNeg_Zero|FieldBlankNeg_Blank|CtlBlankZero_Zero|CtlBlankZero_Blank|' +
            'CtlDontBlank_Zero|CtlDontBlank_Blank|CtlNumsZero_Zero|CtlNumsZero_Blank|CtlNumsNeg_Zero|CtlNumsNeg_Blank|CtlNumsPos_Zero|' +
            'CtlNumsPos_Blank|CtlNumsNegZero_Zero|CtlNumsNegZero_Blank|CtlNumsZeroPos_Zero|CtlNumsZeroPos_Blank|CtlIntAuto10_Zero|' +
            'CtlIntAuto10_Blank',
            'error TestAssertEquals: AssertEquals for Field: FieldBlankZero Expected = ''0'', Actual = ''''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: FieldBlankNeg Expected = ''0'', Actual = ''''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CtlBlankZero Expected = ''0'', Actual = ''''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CtlDontBlank Expected = ''0'', Actual = ''''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CtlNumsZero Expected = ''0'', Actual = ''''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CtlNumsNeg Expected = ''0'', Actual = ''''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CtlNumsPos Expected = ''0'', Actual = ''''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CtlNumsNegZero Expected = ''0'', Actual = ''''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CtlNumsZeroPos Expected = ''0'', Actual = ''''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CtlIntAuto10 Expected = ''0'', Actual = ''''|equal');
        Pg.Close();
    end;

    // a filter of the test took the row: Value of the controls of the group DecimalFormat on a List.
    [Test]
    procedure List_FilterWithoutMatch_DecimalFormat_Value()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckList(Pg, 541,
            'FieldPlaces|CtlPlaces|FieldAuto|CtlAuto1|CtlAuto10|CtlDecBlank',
            '');
        Pg.Close();
    end;

    // a filter of the test took the row: the typed read of the same controls on a List.
    [Test]
    procedure List_FilterWithoutMatch_DecimalFormat_TypedRead()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckList(Pg, 547,
            'FieldPlaces_AsDecimal|CtlPlaces_AsDecimal|FieldAuto_AsDecimal|CtlAuto1_AsDecimal|CtlAuto10_AsDecimal|CtlDecBlank_AsDecimal',
            'error AL:Format: The input string '''' was not in a correct format.');
        Pg.Close();
    end;

    // a filter of the test took the row: AssertEquals of '0' and of an empty text on the same controls of a List.
    [Test]
    procedure List_FilterWithoutMatch_DecimalFormat_AssertEquals()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckList(Pg, 553,
            'FieldPlaces_Zero|FieldPlaces_Blank|CtlPlaces_Zero|CtlPlaces_Blank|FieldAuto_Zero|FieldAuto_Blank|CtlAuto1_Zero|CtlAuto1_Blank|' +
            'CtlAuto10_Zero|CtlAuto10_Blank|CtlDecBlank_Zero|CtlDecBlank_Blank',
            'error TestAssertEquals: AssertEquals for Field: FieldPlaces Expected = ''0'', Actual = ''''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CtlPlaces Expected = ''0'', Actual = ''''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: FieldAuto Expected = ''0'', Actual = ''''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CtlAuto1 Expected = ''0'', Actual = ''''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CtlAuto10 Expected = ''0'', Actual = ''''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CtlDecBlank Expected = ''0'', Actual = ''''|equal');
        Pg.Close();
    end;

    // a filter of the test took the row: Value of the controls of the group ExtensionControl on a List.
    [Test]
    procedure List_FilterWithoutMatch_ExtensionControl_Value()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckList(Pg, 565,
            'ExtInt|ExtText',
            '|0');
        Pg.Close();
    end;

    // a filter of the test took the row: the typed read of the same controls on a List.
    [Test]
    procedure List_FilterWithoutMatch_ExtensionControl_TypedRead()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckList(Pg, 567,
            'ExtInt_AsInteger|ExtText_AsInteger',
            'error Argument: Invalid Conversion. Source: String, Destination: NavInteger.|0');
        Pg.Close();
    end;

    // a filter of the test took the row: AssertEquals of '0' and of an empty text on the same controls of a List.
    [Test]
    procedure List_FilterWithoutMatch_ExtensionControl_AssertEquals()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckList(Pg, 569,
            'ExtInt_Zero|ExtInt_Blank|ExtText_Zero|ExtText_Blank',
            'error TestAssertEquals: AssertEquals for Field: ExtInt Expected = ''0'', Actual = ''''|equal|equal|' +
            'error TestAssertEquals: AssertEquals for Field: ExtText Expected = '''', Actual = ''0''');
        Pg.Close();
    end;

    // a filter of the test took the row: Value of the controls of the group WideFormat on a List.
    [Test]
    procedure List_FilterWithoutMatch_WideFormat_Value()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckList(Pg, 573,
            'WideInt|WideBlankZero|WideNumsNeg|WidePlaces',
            '');
        Pg.Close();
    end;

    // a filter of the test took the row: the typed read of the same controls on a List.
    [Test]
    procedure List_FilterWithoutMatch_WideFormat_TypedRead()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckList(Pg, 577,
            'WideInt_AsInteger|WideBlankZero_AsInteger|WideNumsNeg_AsInteger|WidePlaces_AsDecimal',
            'error Argument: Invalid Conversion. Source: String, Destination: NavInteger.|' +
            'error Argument: Invalid Conversion. Source: String, Destination: NavInteger.|' +
            'error Argument: Invalid Conversion. Source: String, Destination: NavInteger.|' +
            'error AL:Format: The input string '''' was not in a correct format.');
        Pg.Close();
    end;

    // a filter of the test took the row: AssertEquals of '0' and of an empty text on the same controls of a List.
    [Test]
    procedure List_FilterWithoutMatch_WideFormat_AssertEquals()
    var
        Pg: TestPage "TP Cue State List";
    begin
        Initialize();
        Store(5, 1.5);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckList(Pg, 581,
            'WideInt_Zero|WideInt_Blank|WideBlankZero_Zero|WideBlankZero_Blank|WideNumsNeg_Zero|WideNumsNeg_Blank|WidePlaces_Zero|' +
            'WidePlaces_Blank',
            'error TestAssertEquals: AssertEquals for Field: WideInt Expected = ''0'', Actual = ''''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WideBlankZero Expected = ''0'', Actual = ''''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WideNumsNeg Expected = ''0'', Actual = ''''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WidePlaces Expected = ''0'', Actual = ''''|equal');
        Pg.Close();
    end;

    [TryFunction]
    local procedure TryCard1(var Pg: TestPage "TP Cue State Card"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            1: Shown := Pg.IntValue.Value();
            2: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            3: Shown := Pg.GetField(8900375).Value();
            4: Pg.IntValue.AssertEquals('0');
            5: Pg.IntValue.AssertEquals('');
            6: Shown := Pg.TextValue.Value();
            7: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            8: Shown := Pg.GetField(369359249).Value();
            9: Pg.TextValue.AssertEquals('0');
            10: Pg.TextValue.AssertEquals('');
            11: Shown := Pg.IntValue.Value();
            12: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            13: Shown := Pg.GetField(8900375).Value();
            14: Pg.IntValue.AssertEquals('0');
            15: Pg.IntValue.AssertEquals('');
            16: Shown := Pg.TextValue.Value();
            17: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            18: Shown := Pg.GetField(369359249).Value();
            19: Pg.TextValue.AssertEquals('0');
            20: Pg.TextValue.AssertEquals('');
            21: Shown := Pg.IntValue.Value();
            22: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            23: Shown := Pg.GetField(8900375).Value();
            24: Pg.IntValue.AssertEquals('0');
            25: Pg.IntValue.AssertEquals('');
            26: Shown := Pg.TextValue.Value();
            27: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            28: Shown := Pg.GetField(369359249).Value();
            29: Pg.TextValue.AssertEquals('0');
            30: Pg.TextValue.AssertEquals('');
            31: Shown := Pg.IntValue.Value();
            32: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            33: Shown := Pg.GetField(8900375).Value();
            34: Pg.IntValue.AssertEquals('0');
            35: Pg.IntValue.AssertEquals('');
            36: Shown := Pg.TextValue.Value();
            37: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            38: Shown := Pg.GetField(369359249).Value();
            39: Pg.TextValue.AssertEquals('0');
            40: Pg.TextValue.AssertEquals('');
        end;
    end;

    [TryFunction]
    local procedure TryCard2(var Pg: TestPage "TP Cue State Card"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            41: Shown := Pg.IntValue.Value();
            42: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            43: Shown := Pg.GetField(8900375).Value();
            44: Pg.IntValue.AssertEquals('0');
            45: Pg.IntValue.AssertEquals('');
            46: Shown := Pg.TextValue.Value();
            47: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            48: Shown := Pg.GetField(369359249).Value();
            49: Pg.TextValue.AssertEquals('0');
            50: Pg.TextValue.AssertEquals('');
            51: Shown := Pg.IntValue.Value();
            52: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            53: Shown := Pg.GetField(8900375).Value();
            54: Pg.IntValue.AssertEquals('0');
            55: Pg.IntValue.AssertEquals('');
            56: Shown := Pg.TextValue.Value();
            57: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            58: Shown := Pg.GetField(369359249).Value();
            59: Pg.TextValue.AssertEquals('0');
            60: Pg.TextValue.AssertEquals('');
            61: Shown := Pg.IntValue.Value();
            62: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            63: Shown := Pg.GetField(8900375).Value();
            64: Pg.IntValue.AssertEquals('0');
            65: Pg.IntValue.AssertEquals('');
            66: Shown := Pg.TextValue.Value();
            67: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            68: Shown := Pg.GetField(369359249).Value();
            69: Pg.TextValue.AssertEquals('0');
            70: Pg.TextValue.AssertEquals('');
            71: Shown := Pg.IntValue.Value();
            72: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            73: Shown := Pg.GetField(8900375).Value();
            74: Pg.IntValue.AssertEquals('0');
            75: Pg.IntValue.AssertEquals('');
            76: Shown := Pg.TextValue.Value();
            77: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            78: Shown := Pg.GetField(369359249).Value();
            79: Pg.TextValue.AssertEquals('0');
            80: Pg.TextValue.AssertEquals('');
        end;
    end;

    [TryFunction]
    local procedure TryCard3(var Pg: TestPage "TP Cue State Card"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            81: Shown := Pg.IntValue.Value();
            82: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            83: Shown := Pg.GetField(8900375).Value();
            84: Pg.IntValue.AssertEquals('0');
            85: Pg.IntValue.AssertEquals('');
            86: Shown := Pg.TextValue.Value();
            87: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            88: Shown := Pg.GetField(369359249).Value();
            89: Pg.TextValue.AssertEquals('0');
            90: Pg.TextValue.AssertEquals('');
            91: Shown := Pg.IntValue.Value();
            92: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            93: Shown := Pg.GetField(8900375).Value();
            94: Pg.IntValue.AssertEquals('0');
            95: Pg.IntValue.AssertEquals('');
            96: Shown := Pg.TextValue.Value();
            97: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            98: Shown := Pg.GetField(369359249).Value();
            99: Pg.TextValue.AssertEquals('0');
            100: Pg.TextValue.AssertEquals('');
            101: Shown := Pg.IntValue.Value();
            102: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            103: Shown := Pg.GetField(8900375).Value();
            104: Pg.IntValue.AssertEquals('0');
            105: Pg.IntValue.AssertEquals('');
            106: Shown := Pg.TextValue.Value();
            107: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            108: Shown := Pg.GetField(369359249).Value();
            109: Pg.TextValue.AssertEquals('0');
            110: Pg.TextValue.AssertEquals('');
            111: Shown := Pg.IntValue.Value();
            112: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            113: Shown := Pg.GetField(8900375).Value();
            114: Pg.IntValue.AssertEquals('0');
            115: Pg.IntValue.AssertEquals('');
            116: Shown := Pg.TextValue.Value();
            117: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            118: Shown := Pg.GetField(369359249).Value();
            119: Pg.TextValue.AssertEquals('0');
            120: Pg.TextValue.AssertEquals('');
        end;
    end;

    [TryFunction]
    local procedure TryCard4(var Pg: TestPage "TP Cue State Card"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            121: Shown := Pg.IntValue.Value();
            122: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            123: Shown := Pg.GetField(8900375).Value();
            124: Pg.IntValue.AssertEquals('0');
            125: Pg.IntValue.AssertEquals('');
            126: Shown := Pg.TextValue.Value();
            127: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            128: Shown := Pg.GetField(369359249).Value();
            129: Pg.TextValue.AssertEquals('0');
            130: Pg.TextValue.AssertEquals('');
            131: Shown := Pg.IntValue.Value();
            132: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            133: Shown := Pg.GetField(8900375).Value();
            134: Pg.IntValue.AssertEquals('0');
            135: Pg.IntValue.AssertEquals('');
            136: Shown := Pg.TextValue.Value();
            137: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            138: Shown := Pg.GetField(369359249).Value();
            139: Pg.TextValue.AssertEquals('0');
            140: Pg.TextValue.AssertEquals('');
            141: Shown := Pg.IntValue.Value();
            142: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            143: Shown := Pg.GetField(8900375).Value();
            144: Pg.IntValue.AssertEquals('0');
            145: Pg.IntValue.AssertEquals('');
            146: Shown := Pg.TextValue.Value();
            147: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            148: Shown := Pg.GetField(369359249).Value();
            149: Pg.TextValue.AssertEquals('0');
            150: Pg.TextValue.AssertEquals('');
            151: Shown := Pg.IntValue.Value();
            152: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            153: Shown := Pg.GetField(8900375).Value();
            154: Pg.IntValue.AssertEquals('0');
            155: Pg.IntValue.AssertEquals('');
            156: Shown := Pg.TextValue.Value();
            157: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            158: Shown := Pg.GetField(369359249).Value();
            159: Pg.TextValue.AssertEquals('0');
            160: Pg.TextValue.AssertEquals('');
        end;
    end;

    [TryFunction]
    local procedure TryCard5(var Pg: TestPage "TP Cue State Card"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            161: Shown := Pg.IntValue.Value();
            162: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            163: Shown := Pg.GetField(8900375).Value();
            164: Pg.IntValue.AssertEquals('0');
            165: Pg.IntValue.AssertEquals('');
            166: Shown := Pg.TextValue.Value();
            167: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            168: Shown := Pg.GetField(369359249).Value();
            169: Pg.TextValue.AssertEquals('0');
            170: Pg.TextValue.AssertEquals('');
            171: Shown := Pg.IntValue.Value();
            172: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            173: Shown := Pg.GetField(8900375).Value();
            174: Pg.IntValue.AssertEquals('0');
            175: Pg.IntValue.AssertEquals('');
            176: Shown := Pg.TextValue.Value();
            177: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            178: Shown := Pg.GetField(369359249).Value();
            179: Pg.TextValue.AssertEquals('0');
            180: Pg.TextValue.AssertEquals('');
            181: Shown := Pg.IntValue.Value();
            182: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            183: Shown := Pg.GetField(8900375).Value();
            184: Pg.IntValue.AssertEquals('0');
            185: Pg.IntValue.AssertEquals('');
            186: Shown := Pg.TextValue.Value();
            187: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            188: Shown := Pg.GetField(369359249).Value();
            189: Pg.TextValue.AssertEquals('0');
            190: Pg.TextValue.AssertEquals('');
            191: Shown := Pg.IntValue.Value();
            192: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            193: Shown := Pg.GetField(8900375).Value();
            194: Pg.IntValue.AssertEquals('0');
            195: Pg.IntValue.AssertEquals('');
            196: Shown := Pg.TextValue.Value();
            197: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            198: Shown := Pg.GetField(369359249).Value();
            199: Pg.TextValue.AssertEquals('0');
            200: Pg.TextValue.AssertEquals('');
        end;
    end;

    [TryFunction]
    local procedure TryCard6(var Pg: TestPage "TP Cue State Card"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            201: Shown := Pg.IntValue.Value();
            202: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            203: Shown := Pg.GetField(8900375).Value();
            204: Pg.IntValue.AssertEquals('0');
            205: Pg.IntValue.AssertEquals('');
            206: Shown := Pg.TextValue.Value();
            207: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            208: Shown := Pg.GetField(369359249).Value();
            209: Pg.TextValue.AssertEquals('0');
            210: Pg.TextValue.AssertEquals('');
            211: Shown := Pg.IntValue.Value();
            212: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            213: Shown := Pg.GetField(8900375).Value();
            214: Pg.IntValue.AssertEquals('0');
            215: Pg.IntValue.AssertEquals('');
            216: Shown := Pg.TextValue.Value();
            217: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            218: Shown := Pg.GetField(369359249).Value();
            219: Pg.TextValue.AssertEquals('0');
            220: Pg.TextValue.AssertEquals('');
            221: Shown := Pg.IntValue.Value();
            222: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            223: Shown := Pg.GetField(8900375).Value();
            224: Pg.IntValue.AssertEquals('0');
            225: Pg.IntValue.AssertEquals('');
            226: Shown := Pg.TextValue.Value();
            227: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            228: Shown := Pg.GetField(369359249).Value();
            229: Pg.TextValue.AssertEquals('0');
            230: Pg.TextValue.AssertEquals('');
            231: Shown := Pg.IntValue.Value();
            232: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            233: Shown := Pg.GetField(8900375).Value();
            234: Pg.IntValue.AssertEquals('0');
            235: Pg.IntValue.AssertEquals('');
            236: Shown := Pg.TextValue.Value();
            237: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            238: Shown := Pg.GetField(369359249).Value();
            239: Pg.TextValue.AssertEquals('0');
            240: Pg.TextValue.AssertEquals('');
        end;
    end;

    [TryFunction]
    local procedure TryCard7(var Pg: TestPage "TP Cue State Card"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            241: Shown := Pg.IntValue.Value();
            242: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            243: Shown := Pg.GetField(8900375).Value();
            244: Pg.IntValue.AssertEquals('0');
            245: Pg.IntValue.AssertEquals('');
            246: Shown := Pg.TextValue.Value();
            247: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            248: Shown := Pg.GetField(369359249).Value();
            249: Pg.TextValue.AssertEquals('0');
            250: Pg.TextValue.AssertEquals('');
            251: Shown := Pg.IntValue.Value();
            252: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            253: Shown := Pg.GetField(8900375).Value();
            254: Pg.IntValue.AssertEquals('0');
            255: Pg.IntValue.AssertEquals('');
            256: Shown := Pg.TextValue.Value();
            257: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            258: Shown := Pg.GetField(369359249).Value();
            259: Pg.TextValue.AssertEquals('0');
            260: Pg.TextValue.AssertEquals('');
            261: Shown := Pg.IntValue.Value();
            262: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            263: Shown := Pg.GetField(8900375).Value();
            264: Pg.IntValue.AssertEquals('0');
            265: Pg.IntValue.AssertEquals('');
            266: Shown := Pg.TextValue.Value();
            267: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            268: Shown := Pg.GetField(369359249).Value();
            269: Pg.TextValue.AssertEquals('0');
            270: Pg.TextValue.AssertEquals('');
            271: Shown := Pg.IntValue.Value();
            272: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            273: Shown := Pg.GetField(8900375).Value();
            274: Pg.IntValue.AssertEquals('0');
            275: Pg.IntValue.AssertEquals('');
            276: Shown := Pg.TextValue.Value();
            277: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            278: Shown := Pg.GetField(369359249).Value();
            279: Pg.TextValue.AssertEquals('0');
            280: Pg.TextValue.AssertEquals('');
        end;
    end;

    [TryFunction]
    local procedure TryCard8(var Pg: TestPage "TP Cue State Card"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            281: Shown := Pg.IntValue.Value();
            282: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            283: Shown := Pg.GetField(8900375).Value();
            284: Pg.IntValue.AssertEquals('0');
            285: Pg.IntValue.AssertEquals('');
            286: Shown := Pg.TextValue.Value();
            287: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            288: Shown := Pg.GetField(369359249).Value();
            289: Pg.TextValue.AssertEquals('0');
            290: Pg.TextValue.AssertEquals('');
            291: Shown := Pg.IntValue.Value();
            292: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            293: Shown := Pg.GetField(8900375).Value();
            294: Pg.IntValue.AssertEquals('0');
            295: Pg.IntValue.AssertEquals('');
            296: Shown := Pg.TextValue.Value();
            297: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            298: Shown := Pg.GetField(369359249).Value();
            299: Pg.TextValue.AssertEquals('0');
            300: Pg.TextValue.AssertEquals('');
            301: Shown := Pg.IntValue.Value();
            302: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            303: Shown := Pg.GetField(8900375).Value();
            304: Pg.IntValue.AssertEquals('0');
            305: Pg.IntValue.AssertEquals('');
            306: Shown := Pg.TextValue.Value();
            307: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            308: Shown := Pg.GetField(369359249).Value();
            309: Pg.TextValue.AssertEquals('0');
            310: Pg.TextValue.AssertEquals('');
            311: Shown := Pg.IntValue.Value();
            312: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            313: Shown := Pg.GetField(8900375).Value();
            314: Pg.IntValue.AssertEquals('0');
            315: Pg.IntValue.AssertEquals('');
            316: Shown := Pg.TextValue.Value();
            317: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            318: Shown := Pg.GetField(369359249).Value();
            319: Pg.TextValue.AssertEquals('0');
            320: Pg.TextValue.AssertEquals('');
        end;
    end;

    [TryFunction]
    local procedure TryCard9(var Pg: TestPage "TP Cue State Card"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            321: Shown := Pg.IntValue.Value();
            322: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            323: Shown := Pg.GetField(8900375).Value();
            324: Pg.IntValue.AssertEquals('0');
            325: Pg.IntValue.AssertEquals('');
            326: Shown := Pg.TextValue.Value();
            327: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            328: Shown := Pg.GetField(369359249).Value();
            329: Pg.TextValue.AssertEquals('0');
            330: Pg.TextValue.AssertEquals('');
            331: Shown := Pg.IntValue.Value();
            332: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            333: Shown := Pg.GetField(8900375).Value();
            334: Pg.IntValue.AssertEquals('0');
            335: Pg.IntValue.AssertEquals('');
            336: Shown := Pg.TextValue.Value();
            337: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            338: Shown := Pg.GetField(369359249).Value();
            339: Pg.TextValue.AssertEquals('0');
            340: Pg.TextValue.AssertEquals('');
            341: Shown := Pg.IntValue.Value();
            342: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            343: Shown := Pg.GetField(8900375).Value();
            344: Pg.IntValue.AssertEquals('0');
            345: Pg.IntValue.AssertEquals('');
            346: Shown := Pg.TextValue.Value();
            347: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            348: Shown := Pg.GetField(369359249).Value();
            349: Pg.TextValue.AssertEquals('0');
            350: Pg.TextValue.AssertEquals('');
            351: Shown := Pg.IntValue.Value();
            352: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            353: Shown := Pg.GetField(8900375).Value();
            354: Pg.IntValue.AssertEquals('0');
            355: Pg.IntValue.AssertEquals('');
            356: Shown := Pg.TextValue.Value();
            357: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            358: Shown := Pg.GetField(369359249).Value();
            359: Pg.TextValue.AssertEquals('0');
            360: Pg.TextValue.AssertEquals('');
        end;
    end;

    [TryFunction]
    local procedure TryCard10(var Pg: TestPage "TP Cue State Card"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            361: Shown := Pg.IntValue.Value();
            362: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            363: Shown := Pg.GetField(8900375).Value();
            364: Pg.IntValue.AssertEquals('0');
            365: Pg.IntValue.AssertEquals('');
            366: Shown := Pg.TextValue.Value();
            367: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            368: Shown := Pg.GetField(369359249).Value();
            369: Pg.TextValue.AssertEquals('0');
            370: Pg.TextValue.AssertEquals('');
            371: Shown := Pg.IntValue.Value();
            372: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            373: Shown := Pg.GetField(8900375).Value();
            374: Pg.IntValue.AssertEquals('0');
            375: Pg.IntValue.AssertEquals('');
            376: Shown := Pg.TextValue.Value();
            377: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            378: Shown := Pg.GetField(369359249).Value();
            379: Pg.TextValue.AssertEquals('0');
            380: Pg.TextValue.AssertEquals('');
            381: Shown := Pg.LineCount.Value();
            382: Shown := Pg.HasLines.Value();
            383: Shown := Pg.FirstName.Value();
            384: Shown := Pg.LineSum.Value();
            385: Shown := Format(Pg.LineCount.AsInteger(), 0, 9);
            386: Shown := Format(Pg.HasLines.AsBoolean(), 0, 9);
            387: Shown := Format(Pg.FirstName.AsInteger(), 0, 9);
            388: Shown := Format(Pg.LineSum.AsDecimal(), 0, 9);
            389: Pg.LineCount.AssertEquals('0');
            390: Pg.LineCount.AssertEquals('');
            391: Pg.HasLines.AssertEquals('0');
            392: Pg.HasLines.AssertEquals('');
            393: Pg.FirstName.AssertEquals('0');
            394: Pg.FirstName.AssertEquals('');
            395: Pg.LineSum.AssertEquals('0');
            396: Pg.LineSum.AssertEquals('');
            397: Shown := Pg.FieldBlankZero.Value();
            398: Shown := Pg.FieldBlankNeg.Value();
            399: Shown := Pg.CtlBlankZero.Value();
            400: Shown := Pg.CtlDontBlank.Value();
        end;
    end;

    [TryFunction]
    local procedure TryCard11(var Pg: TestPage "TP Cue State Card"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            401: Shown := Pg.CtlNumsZero.Value();
            402: Shown := Pg.CtlNumsNeg.Value();
            403: Shown := Pg.CtlNumsPos.Value();
            404: Shown := Pg.CtlNumsNegZero.Value();
            405: Shown := Pg.CtlNumsZeroPos.Value();
            406: Shown := Pg.CtlIntAuto10.Value();
            407: Shown := Format(Pg.FieldBlankZero.AsInteger(), 0, 9);
            408: Shown := Format(Pg.FieldBlankNeg.AsInteger(), 0, 9);
            409: Shown := Format(Pg.CtlBlankZero.AsInteger(), 0, 9);
            410: Shown := Format(Pg.CtlDontBlank.AsInteger(), 0, 9);
            411: Shown := Format(Pg.CtlNumsZero.AsInteger(), 0, 9);
            412: Shown := Format(Pg.CtlNumsNeg.AsInteger(), 0, 9);
            413: Shown := Format(Pg.CtlNumsPos.AsInteger(), 0, 9);
            414: Shown := Format(Pg.CtlNumsNegZero.AsInteger(), 0, 9);
            415: Shown := Format(Pg.CtlNumsZeroPos.AsInteger(), 0, 9);
            416: Shown := Format(Pg.CtlIntAuto10.AsInteger(), 0, 9);
            417: Pg.FieldBlankZero.AssertEquals('0');
            418: Pg.FieldBlankZero.AssertEquals('');
            419: Pg.FieldBlankNeg.AssertEquals('0');
            420: Pg.FieldBlankNeg.AssertEquals('');
            421: Pg.CtlBlankZero.AssertEquals('0');
            422: Pg.CtlBlankZero.AssertEquals('');
            423: Pg.CtlDontBlank.AssertEquals('0');
            424: Pg.CtlDontBlank.AssertEquals('');
            425: Pg.CtlNumsZero.AssertEquals('0');
            426: Pg.CtlNumsZero.AssertEquals('');
            427: Pg.CtlNumsNeg.AssertEquals('0');
            428: Pg.CtlNumsNeg.AssertEquals('');
            429: Pg.CtlNumsPos.AssertEquals('0');
            430: Pg.CtlNumsPos.AssertEquals('');
            431: Pg.CtlNumsNegZero.AssertEquals('0');
            432: Pg.CtlNumsNegZero.AssertEquals('');
            433: Pg.CtlNumsZeroPos.AssertEquals('0');
            434: Pg.CtlNumsZeroPos.AssertEquals('');
            435: Pg.CtlIntAuto10.AssertEquals('0');
            436: Pg.CtlIntAuto10.AssertEquals('');
            437: Shown := Pg.FieldPlaces.Value();
            438: Shown := Pg.CtlPlaces.Value();
            439: Shown := Pg.FieldAuto.Value();
            440: Shown := Pg.CtlAuto1.Value();
        end;
    end;

    [TryFunction]
    local procedure TryCard12(var Pg: TestPage "TP Cue State Card"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            441: Shown := Pg.CtlAuto10.Value();
            442: Shown := Pg.CtlDecBlank.Value();
            443: Shown := Format(Pg.FieldPlaces.AsDecimal(), 0, 9);
            444: Shown := Format(Pg.CtlPlaces.AsDecimal(), 0, 9);
            445: Shown := Format(Pg.FieldAuto.AsDecimal(), 0, 9);
            446: Shown := Format(Pg.CtlAuto1.AsDecimal(), 0, 9);
            447: Shown := Format(Pg.CtlAuto10.AsDecimal(), 0, 9);
            448: Shown := Format(Pg.CtlDecBlank.AsDecimal(), 0, 9);
            449: Pg.FieldPlaces.AssertEquals('0');
            450: Pg.FieldPlaces.AssertEquals('');
            451: Pg.CtlPlaces.AssertEquals('0');
            452: Pg.CtlPlaces.AssertEquals('');
            453: Pg.FieldAuto.AssertEquals('0');
            454: Pg.FieldAuto.AssertEquals('');
            455: Pg.CtlAuto1.AssertEquals('0');
            456: Pg.CtlAuto1.AssertEquals('');
            457: Pg.CtlAuto10.AssertEquals('0');
            458: Pg.CtlAuto10.AssertEquals('');
            459: Pg.CtlDecBlank.AssertEquals('0');
            460: Pg.CtlDecBlank.AssertEquals('');
            461: Shown := Pg.ExtInt.Value();
            462: Shown := Pg.ExtText.Value();
            463: Shown := Format(Pg.ExtInt.AsInteger(), 0, 9);
            464: Shown := Format(Pg.ExtText.AsInteger(), 0, 9);
            465: Pg.ExtInt.AssertEquals('0');
            466: Pg.ExtInt.AssertEquals('');
            467: Pg.ExtText.AssertEquals('0');
            468: Pg.ExtText.AssertEquals('');
            469: Shown := Pg.WideInt.Value();
            470: Shown := Pg.WideBlankZero.Value();
            471: Shown := Pg.WideNumsNeg.Value();
            472: Shown := Pg.WidePlaces.Value();
            473: Shown := Format(Pg.WideInt.AsInteger(), 0, 9);
            474: Shown := Format(Pg.WideBlankZero.AsInteger(), 0, 9);
            475: Shown := Format(Pg.WideNumsNeg.AsInteger(), 0, 9);
            476: Shown := Format(Pg.WidePlaces.AsDecimal(), 0, 9);
            477: Pg.WideInt.AssertEquals('0');
            478: Pg.WideInt.AssertEquals('');
            479: Pg.WideBlankZero.AssertEquals('0');
            480: Pg.WideBlankZero.AssertEquals('');
        end;
    end;

    [TryFunction]
    local procedure TryCard13(var Pg: TestPage "TP Cue State Card"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            481: Pg.WideNumsNeg.AssertEquals('0');
            482: Pg.WideNumsNeg.AssertEquals('');
            483: Pg.WidePlaces.AssertEquals('0');
            484: Pg.WidePlaces.AssertEquals('');
            485: Shown := Pg.LineCount.Value();
            486: Shown := Pg.HasLines.Value();
            487: Shown := Pg.FirstName.Value();
            488: Shown := Pg.LineSum.Value();
            489: Shown := Format(Pg.LineCount.AsInteger(), 0, 9);
            490: Shown := Format(Pg.HasLines.AsBoolean(), 0, 9);
            491: Shown := Format(Pg.FirstName.AsInteger(), 0, 9);
            492: Shown := Format(Pg.LineSum.AsDecimal(), 0, 9);
            493: Pg.LineCount.AssertEquals('0');
            494: Pg.LineCount.AssertEquals('');
            495: Pg.HasLines.AssertEquals('0');
            496: Pg.HasLines.AssertEquals('');
            497: Pg.FirstName.AssertEquals('0');
            498: Pg.FirstName.AssertEquals('');
            499: Pg.LineSum.AssertEquals('0');
            500: Pg.LineSum.AssertEquals('');
            501: Shown := Pg.FieldBlankZero.Value();
            502: Shown := Pg.FieldBlankNeg.Value();
            503: Shown := Pg.CtlBlankZero.Value();
            504: Shown := Pg.CtlDontBlank.Value();
            505: Shown := Pg.CtlNumsZero.Value();
            506: Shown := Pg.CtlNumsNeg.Value();
            507: Shown := Pg.CtlNumsPos.Value();
            508: Shown := Pg.CtlNumsNegZero.Value();
            509: Shown := Pg.CtlNumsZeroPos.Value();
            510: Shown := Pg.CtlIntAuto10.Value();
            511: Shown := Format(Pg.FieldBlankZero.AsInteger(), 0, 9);
            512: Shown := Format(Pg.FieldBlankNeg.AsInteger(), 0, 9);
            513: Shown := Format(Pg.CtlBlankZero.AsInteger(), 0, 9);
            514: Shown := Format(Pg.CtlDontBlank.AsInteger(), 0, 9);
            515: Shown := Format(Pg.CtlNumsZero.AsInteger(), 0, 9);
            516: Shown := Format(Pg.CtlNumsNeg.AsInteger(), 0, 9);
            517: Shown := Format(Pg.CtlNumsPos.AsInteger(), 0, 9);
            518: Shown := Format(Pg.CtlNumsNegZero.AsInteger(), 0, 9);
            519: Shown := Format(Pg.CtlNumsZeroPos.AsInteger(), 0, 9);
            520: Shown := Format(Pg.CtlIntAuto10.AsInteger(), 0, 9);
        end;
    end;

    [TryFunction]
    local procedure TryCard14(var Pg: TestPage "TP Cue State Card"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            521: Pg.FieldBlankZero.AssertEquals('0');
            522: Pg.FieldBlankZero.AssertEquals('');
            523: Pg.FieldBlankNeg.AssertEquals('0');
            524: Pg.FieldBlankNeg.AssertEquals('');
            525: Pg.CtlBlankZero.AssertEquals('0');
            526: Pg.CtlBlankZero.AssertEquals('');
            527: Pg.CtlDontBlank.AssertEquals('0');
            528: Pg.CtlDontBlank.AssertEquals('');
            529: Pg.CtlNumsZero.AssertEquals('0');
            530: Pg.CtlNumsZero.AssertEquals('');
            531: Pg.CtlNumsNeg.AssertEquals('0');
            532: Pg.CtlNumsNeg.AssertEquals('');
            533: Pg.CtlNumsPos.AssertEquals('0');
            534: Pg.CtlNumsPos.AssertEquals('');
            535: Pg.CtlNumsNegZero.AssertEquals('0');
            536: Pg.CtlNumsNegZero.AssertEquals('');
            537: Pg.CtlNumsZeroPos.AssertEquals('0');
            538: Pg.CtlNumsZeroPos.AssertEquals('');
            539: Pg.CtlIntAuto10.AssertEquals('0');
            540: Pg.CtlIntAuto10.AssertEquals('');
            541: Shown := Pg.FieldPlaces.Value();
            542: Shown := Pg.CtlPlaces.Value();
            543: Shown := Pg.FieldAuto.Value();
            544: Shown := Pg.CtlAuto1.Value();
            545: Shown := Pg.CtlAuto10.Value();
            546: Shown := Pg.CtlDecBlank.Value();
            547: Shown := Format(Pg.FieldPlaces.AsDecimal(), 0, 9);
            548: Shown := Format(Pg.CtlPlaces.AsDecimal(), 0, 9);
            549: Shown := Format(Pg.FieldAuto.AsDecimal(), 0, 9);
            550: Shown := Format(Pg.CtlAuto1.AsDecimal(), 0, 9);
            551: Shown := Format(Pg.CtlAuto10.AsDecimal(), 0, 9);
            552: Shown := Format(Pg.CtlDecBlank.AsDecimal(), 0, 9);
            553: Pg.FieldPlaces.AssertEquals('0');
            554: Pg.FieldPlaces.AssertEquals('');
            555: Pg.CtlPlaces.AssertEquals('0');
            556: Pg.CtlPlaces.AssertEquals('');
            557: Pg.FieldAuto.AssertEquals('0');
            558: Pg.FieldAuto.AssertEquals('');
            559: Pg.CtlAuto1.AssertEquals('0');
            560: Pg.CtlAuto1.AssertEquals('');
        end;
    end;

    [TryFunction]
    local procedure TryCard15(var Pg: TestPage "TP Cue State Card"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            561: Pg.CtlAuto10.AssertEquals('0');
            562: Pg.CtlAuto10.AssertEquals('');
            563: Pg.CtlDecBlank.AssertEquals('0');
            564: Pg.CtlDecBlank.AssertEquals('');
            565: Shown := Pg.ExtInt.Value();
            566: Shown := Pg.ExtText.Value();
            567: Shown := Format(Pg.ExtInt.AsInteger(), 0, 9);
            568: Shown := Format(Pg.ExtText.AsInteger(), 0, 9);
            569: Pg.ExtInt.AssertEquals('0');
            570: Pg.ExtInt.AssertEquals('');
            571: Pg.ExtText.AssertEquals('0');
            572: Pg.ExtText.AssertEquals('');
            573: Shown := Pg.WideInt.Value();
            574: Shown := Pg.WideBlankZero.Value();
            575: Shown := Pg.WideNumsNeg.Value();
            576: Shown := Pg.WidePlaces.Value();
            577: Shown := Format(Pg.WideInt.AsInteger(), 0, 9);
            578: Shown := Format(Pg.WideBlankZero.AsInteger(), 0, 9);
            579: Shown := Format(Pg.WideNumsNeg.AsInteger(), 0, 9);
            580: Shown := Format(Pg.WidePlaces.AsDecimal(), 0, 9);
            581: Pg.WideInt.AssertEquals('0');
            582: Pg.WideInt.AssertEquals('');
            583: Pg.WideBlankZero.AssertEquals('0');
            584: Pg.WideBlankZero.AssertEquals('');
            585: Pg.WideNumsNeg.AssertEquals('0');
            586: Pg.WideNumsNeg.AssertEquals('');
            587: Pg.WidePlaces.AssertEquals('0');
            588: Pg.WidePlaces.AssertEquals('');
        end;
    end;

    local procedure ReadCard(var Pg: TestPage "TP Cue State Card"; Cell: Integer): Text
    var
        Shown: Text;
        Done: Boolean;
    begin
        ClearLastError();
        case (Cell - 1) div 40 of
            0: Done := TryCard1(Pg, Cell, Shown);
            1: Done := TryCard2(Pg, Cell, Shown);
            2: Done := TryCard3(Pg, Cell, Shown);
            3: Done := TryCard4(Pg, Cell, Shown);
            4: Done := TryCard5(Pg, Cell, Shown);
            5: Done := TryCard6(Pg, Cell, Shown);
            6: Done := TryCard7(Pg, Cell, Shown);
            7: Done := TryCard8(Pg, Cell, Shown);
            8: Done := TryCard9(Pg, Cell, Shown);
            9: Done := TryCard10(Pg, Cell, Shown);
            10: Done := TryCard11(Pg, Cell, Shown);
            11: Done := TryCard12(Pg, Cell, Shown);
            12: Done := TryCard13(Pg, Cell, Shown);
            13: Done := TryCard14(Pg, Cell, Shown);
            14: Done := TryCard15(Pg, Cell, Shown);
        end;
        if Done then
            exit(Shown);
        exit(Failure());
    end;

    /// Reads the cells from First on, one for each name in Cells, and compares each with its value in Expected (one value: for all).
    local procedure CheckCard(var Pg: TestPage "TP Cue State Card"; First: Integer; Cells: Text; Expected: Text)
    var
        Names: List of [Text];
        Values: List of [Text];
        i: Integer;
    begin
        Names := Cells.Split('|');
        Values := Expected.Split('|');
        Assert.IsTrue(Values.Count() in [1, Names.Count()], 'one value, or one for each cell');
        for i := 1 to Names.Count() do
            if Values.Count() = 1 then
                Assert.AreEqual(Values.Get(1), ReadCard(Pg, First + i - 1), Names.Get(i))
            else
                Assert.AreEqual(Values.Get(i), ReadCard(Pg, First + i - 1), Names.Get(i));
    end;

    [TryFunction]
    local procedure TryList1(var Pg: TestPage "TP Cue State List"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            1: Shown := Pg.IntValue.Value();
            2: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            3: Shown := Pg.GetField(961049152).Value();
            4: Pg.IntValue.AssertEquals('0');
            5: Pg.IntValue.AssertEquals('');
            6: Shown := Pg.TextValue.Value();
            7: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            8: Shown := Pg.GetField(307776846).Value();
            9: Pg.TextValue.AssertEquals('0');
            10: Pg.TextValue.AssertEquals('');
            11: Shown := Pg.IntValue.Value();
            12: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            13: Shown := Pg.GetField(961049152).Value();
            14: Pg.IntValue.AssertEquals('0');
            15: Pg.IntValue.AssertEquals('');
            16: Shown := Pg.TextValue.Value();
            17: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            18: Shown := Pg.GetField(307776846).Value();
            19: Pg.TextValue.AssertEquals('0');
            20: Pg.TextValue.AssertEquals('');
            21: Shown := Pg.IntValue.Value();
            22: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            23: Shown := Pg.GetField(961049152).Value();
            24: Pg.IntValue.AssertEquals('0');
            25: Pg.IntValue.AssertEquals('');
            26: Shown := Pg.TextValue.Value();
            27: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            28: Shown := Pg.GetField(307776846).Value();
            29: Pg.TextValue.AssertEquals('0');
            30: Pg.TextValue.AssertEquals('');
            31: Shown := Pg.IntValue.Value();
            32: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            33: Shown := Pg.GetField(961049152).Value();
            34: Pg.IntValue.AssertEquals('0');
            35: Pg.IntValue.AssertEquals('');
            36: Shown := Pg.TextValue.Value();
            37: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            38: Shown := Pg.GetField(307776846).Value();
            39: Pg.TextValue.AssertEquals('0');
            40: Pg.TextValue.AssertEquals('');
        end;
    end;

    [TryFunction]
    local procedure TryList2(var Pg: TestPage "TP Cue State List"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            41: Shown := Pg.IntValue.Value();
            42: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            43: Shown := Pg.GetField(961049152).Value();
            44: Pg.IntValue.AssertEquals('0');
            45: Pg.IntValue.AssertEquals('');
            46: Shown := Pg.TextValue.Value();
            47: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            48: Shown := Pg.GetField(307776846).Value();
            49: Pg.TextValue.AssertEquals('0');
            50: Pg.TextValue.AssertEquals('');
            51: Shown := Pg.IntValue.Value();
            52: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            53: Shown := Pg.GetField(961049152).Value();
            54: Pg.IntValue.AssertEquals('0');
            55: Pg.IntValue.AssertEquals('');
            56: Shown := Pg.TextValue.Value();
            57: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            58: Shown := Pg.GetField(307776846).Value();
            59: Pg.TextValue.AssertEquals('0');
            60: Pg.TextValue.AssertEquals('');
            61: Shown := Pg.IntValue.Value();
            62: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            63: Shown := Pg.GetField(961049152).Value();
            64: Pg.IntValue.AssertEquals('0');
            65: Pg.IntValue.AssertEquals('');
            66: Shown := Pg.TextValue.Value();
            67: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            68: Shown := Pg.GetField(307776846).Value();
            69: Pg.TextValue.AssertEquals('0');
            70: Pg.TextValue.AssertEquals('');
            71: Shown := Pg.IntValue.Value();
            72: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            73: Shown := Pg.GetField(961049152).Value();
            74: Pg.IntValue.AssertEquals('0');
            75: Pg.IntValue.AssertEquals('');
            76: Shown := Pg.TextValue.Value();
            77: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            78: Shown := Pg.GetField(307776846).Value();
            79: Pg.TextValue.AssertEquals('0');
            80: Pg.TextValue.AssertEquals('');
        end;
    end;

    [TryFunction]
    local procedure TryList3(var Pg: TestPage "TP Cue State List"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            81: Shown := Pg.IntValue.Value();
            82: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            83: Shown := Pg.GetField(961049152).Value();
            84: Pg.IntValue.AssertEquals('0');
            85: Pg.IntValue.AssertEquals('');
            86: Shown := Pg.TextValue.Value();
            87: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            88: Shown := Pg.GetField(307776846).Value();
            89: Pg.TextValue.AssertEquals('0');
            90: Pg.TextValue.AssertEquals('');
            91: Shown := Pg.IntValue.Value();
            92: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            93: Shown := Pg.GetField(961049152).Value();
            94: Pg.IntValue.AssertEquals('0');
            95: Pg.IntValue.AssertEquals('');
            96: Shown := Pg.TextValue.Value();
            97: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            98: Shown := Pg.GetField(307776846).Value();
            99: Pg.TextValue.AssertEquals('0');
            100: Pg.TextValue.AssertEquals('');
            101: Shown := Pg.IntValue.Value();
            102: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            103: Shown := Pg.GetField(961049152).Value();
            104: Pg.IntValue.AssertEquals('0');
            105: Pg.IntValue.AssertEquals('');
            106: Shown := Pg.TextValue.Value();
            107: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            108: Shown := Pg.GetField(307776846).Value();
            109: Pg.TextValue.AssertEquals('0');
            110: Pg.TextValue.AssertEquals('');
            111: Shown := Pg.IntValue.Value();
            112: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            113: Shown := Pg.GetField(961049152).Value();
            114: Pg.IntValue.AssertEquals('0');
            115: Pg.IntValue.AssertEquals('');
            116: Shown := Pg.TextValue.Value();
            117: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            118: Shown := Pg.GetField(307776846).Value();
            119: Pg.TextValue.AssertEquals('0');
            120: Pg.TextValue.AssertEquals('');
        end;
    end;

    [TryFunction]
    local procedure TryList4(var Pg: TestPage "TP Cue State List"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            121: Shown := Pg.IntValue.Value();
            122: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            123: Shown := Pg.GetField(961049152).Value();
            124: Pg.IntValue.AssertEquals('0');
            125: Pg.IntValue.AssertEquals('');
            126: Shown := Pg.TextValue.Value();
            127: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            128: Shown := Pg.GetField(307776846).Value();
            129: Pg.TextValue.AssertEquals('0');
            130: Pg.TextValue.AssertEquals('');
            131: Shown := Pg.IntValue.Value();
            132: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            133: Shown := Pg.GetField(961049152).Value();
            134: Pg.IntValue.AssertEquals('0');
            135: Pg.IntValue.AssertEquals('');
            136: Shown := Pg.TextValue.Value();
            137: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            138: Shown := Pg.GetField(307776846).Value();
            139: Pg.TextValue.AssertEquals('0');
            140: Pg.TextValue.AssertEquals('');
            141: Shown := Pg.IntValue.Value();
            142: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            143: Shown := Pg.GetField(961049152).Value();
            144: Pg.IntValue.AssertEquals('0');
            145: Pg.IntValue.AssertEquals('');
            146: Shown := Pg.TextValue.Value();
            147: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            148: Shown := Pg.GetField(307776846).Value();
            149: Pg.TextValue.AssertEquals('0');
            150: Pg.TextValue.AssertEquals('');
            151: Shown := Pg.IntValue.Value();
            152: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            153: Shown := Pg.GetField(961049152).Value();
            154: Pg.IntValue.AssertEquals('0');
            155: Pg.IntValue.AssertEquals('');
            156: Shown := Pg.TextValue.Value();
            157: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            158: Shown := Pg.GetField(307776846).Value();
            159: Pg.TextValue.AssertEquals('0');
            160: Pg.TextValue.AssertEquals('');
        end;
    end;

    [TryFunction]
    local procedure TryList5(var Pg: TestPage "TP Cue State List"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            161: Shown := Pg.IntValue.Value();
            162: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            163: Shown := Pg.GetField(961049152).Value();
            164: Pg.IntValue.AssertEquals('0');
            165: Pg.IntValue.AssertEquals('');
            166: Shown := Pg.TextValue.Value();
            167: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            168: Shown := Pg.GetField(307776846).Value();
            169: Pg.TextValue.AssertEquals('0');
            170: Pg.TextValue.AssertEquals('');
            171: Shown := Pg.IntValue.Value();
            172: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            173: Shown := Pg.GetField(961049152).Value();
            174: Pg.IntValue.AssertEquals('0');
            175: Pg.IntValue.AssertEquals('');
            176: Shown := Pg.TextValue.Value();
            177: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            178: Shown := Pg.GetField(307776846).Value();
            179: Pg.TextValue.AssertEquals('0');
            180: Pg.TextValue.AssertEquals('');
            181: Shown := Pg.IntValue.Value();
            182: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            183: Shown := Pg.GetField(961049152).Value();
            184: Pg.IntValue.AssertEquals('0');
            185: Pg.IntValue.AssertEquals('');
            186: Shown := Pg.TextValue.Value();
            187: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            188: Shown := Pg.GetField(307776846).Value();
            189: Pg.TextValue.AssertEquals('0');
            190: Pg.TextValue.AssertEquals('');
            191: Shown := Pg.IntValue.Value();
            192: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            193: Shown := Pg.GetField(961049152).Value();
            194: Pg.IntValue.AssertEquals('0');
            195: Pg.IntValue.AssertEquals('');
            196: Shown := Pg.TextValue.Value();
            197: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            198: Shown := Pg.GetField(307776846).Value();
            199: Pg.TextValue.AssertEquals('0');
            200: Pg.TextValue.AssertEquals('');
        end;
    end;

    [TryFunction]
    local procedure TryList6(var Pg: TestPage "TP Cue State List"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            201: Shown := Pg.IntValue.Value();
            202: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            203: Shown := Pg.GetField(961049152).Value();
            204: Pg.IntValue.AssertEquals('0');
            205: Pg.IntValue.AssertEquals('');
            206: Shown := Pg.TextValue.Value();
            207: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            208: Shown := Pg.GetField(307776846).Value();
            209: Pg.TextValue.AssertEquals('0');
            210: Pg.TextValue.AssertEquals('');
            211: Shown := Pg.IntValue.Value();
            212: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            213: Shown := Pg.GetField(961049152).Value();
            214: Pg.IntValue.AssertEquals('0');
            215: Pg.IntValue.AssertEquals('');
            216: Shown := Pg.TextValue.Value();
            217: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            218: Shown := Pg.GetField(307776846).Value();
            219: Pg.TextValue.AssertEquals('0');
            220: Pg.TextValue.AssertEquals('');
            221: Shown := Pg.IntValue.Value();
            222: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            223: Shown := Pg.GetField(961049152).Value();
            224: Pg.IntValue.AssertEquals('0');
            225: Pg.IntValue.AssertEquals('');
            226: Shown := Pg.TextValue.Value();
            227: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            228: Shown := Pg.GetField(307776846).Value();
            229: Pg.TextValue.AssertEquals('0');
            230: Pg.TextValue.AssertEquals('');
            231: Shown := Pg.IntValue.Value();
            232: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            233: Shown := Pg.GetField(961049152).Value();
            234: Pg.IntValue.AssertEquals('0');
            235: Pg.IntValue.AssertEquals('');
            236: Shown := Pg.TextValue.Value();
            237: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            238: Shown := Pg.GetField(307776846).Value();
            239: Pg.TextValue.AssertEquals('0');
            240: Pg.TextValue.AssertEquals('');
        end;
    end;

    [TryFunction]
    local procedure TryList7(var Pg: TestPage "TP Cue State List"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            241: Shown := Pg.IntValue.Value();
            242: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            243: Shown := Pg.GetField(961049152).Value();
            244: Pg.IntValue.AssertEquals('0');
            245: Pg.IntValue.AssertEquals('');
            246: Shown := Pg.TextValue.Value();
            247: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            248: Shown := Pg.GetField(307776846).Value();
            249: Pg.TextValue.AssertEquals('0');
            250: Pg.TextValue.AssertEquals('');
            251: Shown := Pg.IntValue.Value();
            252: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            253: Shown := Pg.GetField(961049152).Value();
            254: Pg.IntValue.AssertEquals('0');
            255: Pg.IntValue.AssertEquals('');
            256: Shown := Pg.TextValue.Value();
            257: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            258: Shown := Pg.GetField(307776846).Value();
            259: Pg.TextValue.AssertEquals('0');
            260: Pg.TextValue.AssertEquals('');
            261: Shown := Pg.IntValue.Value();
            262: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            263: Shown := Pg.GetField(961049152).Value();
            264: Pg.IntValue.AssertEquals('0');
            265: Pg.IntValue.AssertEquals('');
            266: Shown := Pg.TextValue.Value();
            267: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            268: Shown := Pg.GetField(307776846).Value();
            269: Pg.TextValue.AssertEquals('0');
            270: Pg.TextValue.AssertEquals('');
            271: Shown := Pg.IntValue.Value();
            272: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            273: Shown := Pg.GetField(961049152).Value();
            274: Pg.IntValue.AssertEquals('0');
            275: Pg.IntValue.AssertEquals('');
            276: Shown := Pg.TextValue.Value();
            277: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            278: Shown := Pg.GetField(307776846).Value();
            279: Pg.TextValue.AssertEquals('0');
            280: Pg.TextValue.AssertEquals('');
        end;
    end;

    [TryFunction]
    local procedure TryList8(var Pg: TestPage "TP Cue State List"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            281: Shown := Pg.IntValue.Value();
            282: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            283: Shown := Pg.GetField(961049152).Value();
            284: Pg.IntValue.AssertEquals('0');
            285: Pg.IntValue.AssertEquals('');
            286: Shown := Pg.TextValue.Value();
            287: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            288: Shown := Pg.GetField(307776846).Value();
            289: Pg.TextValue.AssertEquals('0');
            290: Pg.TextValue.AssertEquals('');
            291: Shown := Pg.IntValue.Value();
            292: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            293: Shown := Pg.GetField(961049152).Value();
            294: Pg.IntValue.AssertEquals('0');
            295: Pg.IntValue.AssertEquals('');
            296: Shown := Pg.TextValue.Value();
            297: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            298: Shown := Pg.GetField(307776846).Value();
            299: Pg.TextValue.AssertEquals('0');
            300: Pg.TextValue.AssertEquals('');
            301: Shown := Pg.IntValue.Value();
            302: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            303: Shown := Pg.GetField(961049152).Value();
            304: Pg.IntValue.AssertEquals('0');
            305: Pg.IntValue.AssertEquals('');
            306: Shown := Pg.TextValue.Value();
            307: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            308: Shown := Pg.GetField(307776846).Value();
            309: Pg.TextValue.AssertEquals('0');
            310: Pg.TextValue.AssertEquals('');
            311: Shown := Pg.IntValue.Value();
            312: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            313: Shown := Pg.GetField(961049152).Value();
            314: Pg.IntValue.AssertEquals('0');
            315: Pg.IntValue.AssertEquals('');
            316: Shown := Pg.TextValue.Value();
            317: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            318: Shown := Pg.GetField(307776846).Value();
            319: Pg.TextValue.AssertEquals('0');
            320: Pg.TextValue.AssertEquals('');
        end;
    end;

    [TryFunction]
    local procedure TryList9(var Pg: TestPage "TP Cue State List"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            321: Shown := Pg.IntValue.Value();
            322: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            323: Shown := Pg.GetField(961049152).Value();
            324: Pg.IntValue.AssertEquals('0');
            325: Pg.IntValue.AssertEquals('');
            326: Shown := Pg.TextValue.Value();
            327: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            328: Shown := Pg.GetField(307776846).Value();
            329: Pg.TextValue.AssertEquals('0');
            330: Pg.TextValue.AssertEquals('');
            331: Shown := Pg.IntValue.Value();
            332: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            333: Shown := Pg.GetField(961049152).Value();
            334: Pg.IntValue.AssertEquals('0');
            335: Pg.IntValue.AssertEquals('');
            336: Shown := Pg.TextValue.Value();
            337: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            338: Shown := Pg.GetField(307776846).Value();
            339: Pg.TextValue.AssertEquals('0');
            340: Pg.TextValue.AssertEquals('');
            341: Shown := Pg.IntValue.Value();
            342: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            343: Shown := Pg.GetField(961049152).Value();
            344: Pg.IntValue.AssertEquals('0');
            345: Pg.IntValue.AssertEquals('');
            346: Shown := Pg.TextValue.Value();
            347: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            348: Shown := Pg.GetField(307776846).Value();
            349: Pg.TextValue.AssertEquals('0');
            350: Pg.TextValue.AssertEquals('');
            351: Shown := Pg.IntValue.Value();
            352: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            353: Shown := Pg.GetField(961049152).Value();
            354: Pg.IntValue.AssertEquals('0');
            355: Pg.IntValue.AssertEquals('');
            356: Shown := Pg.TextValue.Value();
            357: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            358: Shown := Pg.GetField(307776846).Value();
            359: Pg.TextValue.AssertEquals('0');
            360: Pg.TextValue.AssertEquals('');
        end;
    end;

    [TryFunction]
    local procedure TryList10(var Pg: TestPage "TP Cue State List"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            361: Shown := Pg.IntValue.Value();
            362: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            363: Shown := Pg.GetField(961049152).Value();
            364: Pg.IntValue.AssertEquals('0');
            365: Pg.IntValue.AssertEquals('');
            366: Shown := Pg.TextValue.Value();
            367: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            368: Shown := Pg.GetField(307776846).Value();
            369: Pg.TextValue.AssertEquals('0');
            370: Pg.TextValue.AssertEquals('');
            371: Shown := Pg.IntValue.Value();
            372: Shown := Format(Pg.IntValue.AsInteger(), 0, 9);
            373: Shown := Pg.GetField(961049152).Value();
            374: Pg.IntValue.AssertEquals('0');
            375: Pg.IntValue.AssertEquals('');
            376: Shown := Pg.TextValue.Value();
            377: Shown := Format(Pg.TextValue.AsInteger(), 0, 9);
            378: Shown := Pg.GetField(307776846).Value();
            379: Pg.TextValue.AssertEquals('0');
            380: Pg.TextValue.AssertEquals('');
            381: Shown := Pg.LineCount.Value();
            382: Shown := Pg.HasLines.Value();
            383: Shown := Pg.FirstName.Value();
            384: Shown := Pg.LineSum.Value();
            385: Shown := Format(Pg.LineCount.AsInteger(), 0, 9);
            386: Shown := Format(Pg.HasLines.AsBoolean(), 0, 9);
            387: Shown := Format(Pg.FirstName.AsInteger(), 0, 9);
            388: Shown := Format(Pg.LineSum.AsDecimal(), 0, 9);
            389: Pg.LineCount.AssertEquals('0');
            390: Pg.LineCount.AssertEquals('');
            391: Pg.HasLines.AssertEquals('0');
            392: Pg.HasLines.AssertEquals('');
            393: Pg.FirstName.AssertEquals('0');
            394: Pg.FirstName.AssertEquals('');
            395: Pg.LineSum.AssertEquals('0');
            396: Pg.LineSum.AssertEquals('');
            397: Shown := Pg.FieldBlankZero.Value();
            398: Shown := Pg.FieldBlankNeg.Value();
            399: Shown := Pg.CtlBlankZero.Value();
            400: Shown := Pg.CtlDontBlank.Value();
        end;
    end;

    [TryFunction]
    local procedure TryList11(var Pg: TestPage "TP Cue State List"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            401: Shown := Pg.CtlNumsZero.Value();
            402: Shown := Pg.CtlNumsNeg.Value();
            403: Shown := Pg.CtlNumsPos.Value();
            404: Shown := Pg.CtlNumsNegZero.Value();
            405: Shown := Pg.CtlNumsZeroPos.Value();
            406: Shown := Pg.CtlIntAuto10.Value();
            407: Shown := Format(Pg.FieldBlankZero.AsInteger(), 0, 9);
            408: Shown := Format(Pg.FieldBlankNeg.AsInteger(), 0, 9);
            409: Shown := Format(Pg.CtlBlankZero.AsInteger(), 0, 9);
            410: Shown := Format(Pg.CtlDontBlank.AsInteger(), 0, 9);
            411: Shown := Format(Pg.CtlNumsZero.AsInteger(), 0, 9);
            412: Shown := Format(Pg.CtlNumsNeg.AsInteger(), 0, 9);
            413: Shown := Format(Pg.CtlNumsPos.AsInteger(), 0, 9);
            414: Shown := Format(Pg.CtlNumsNegZero.AsInteger(), 0, 9);
            415: Shown := Format(Pg.CtlNumsZeroPos.AsInteger(), 0, 9);
            416: Shown := Format(Pg.CtlIntAuto10.AsInteger(), 0, 9);
            417: Pg.FieldBlankZero.AssertEquals('0');
            418: Pg.FieldBlankZero.AssertEquals('');
            419: Pg.FieldBlankNeg.AssertEquals('0');
            420: Pg.FieldBlankNeg.AssertEquals('');
            421: Pg.CtlBlankZero.AssertEquals('0');
            422: Pg.CtlBlankZero.AssertEquals('');
            423: Pg.CtlDontBlank.AssertEquals('0');
            424: Pg.CtlDontBlank.AssertEquals('');
            425: Pg.CtlNumsZero.AssertEquals('0');
            426: Pg.CtlNumsZero.AssertEquals('');
            427: Pg.CtlNumsNeg.AssertEquals('0');
            428: Pg.CtlNumsNeg.AssertEquals('');
            429: Pg.CtlNumsPos.AssertEquals('0');
            430: Pg.CtlNumsPos.AssertEquals('');
            431: Pg.CtlNumsNegZero.AssertEquals('0');
            432: Pg.CtlNumsNegZero.AssertEquals('');
            433: Pg.CtlNumsZeroPos.AssertEquals('0');
            434: Pg.CtlNumsZeroPos.AssertEquals('');
            435: Pg.CtlIntAuto10.AssertEquals('0');
            436: Pg.CtlIntAuto10.AssertEquals('');
            437: Shown := Pg.FieldPlaces.Value();
            438: Shown := Pg.CtlPlaces.Value();
            439: Shown := Pg.FieldAuto.Value();
            440: Shown := Pg.CtlAuto1.Value();
        end;
    end;

    [TryFunction]
    local procedure TryList12(var Pg: TestPage "TP Cue State List"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            441: Shown := Pg.CtlAuto10.Value();
            442: Shown := Pg.CtlDecBlank.Value();
            443: Shown := Format(Pg.FieldPlaces.AsDecimal(), 0, 9);
            444: Shown := Format(Pg.CtlPlaces.AsDecimal(), 0, 9);
            445: Shown := Format(Pg.FieldAuto.AsDecimal(), 0, 9);
            446: Shown := Format(Pg.CtlAuto1.AsDecimal(), 0, 9);
            447: Shown := Format(Pg.CtlAuto10.AsDecimal(), 0, 9);
            448: Shown := Format(Pg.CtlDecBlank.AsDecimal(), 0, 9);
            449: Pg.FieldPlaces.AssertEquals('0');
            450: Pg.FieldPlaces.AssertEquals('');
            451: Pg.CtlPlaces.AssertEquals('0');
            452: Pg.CtlPlaces.AssertEquals('');
            453: Pg.FieldAuto.AssertEquals('0');
            454: Pg.FieldAuto.AssertEquals('');
            455: Pg.CtlAuto1.AssertEquals('0');
            456: Pg.CtlAuto1.AssertEquals('');
            457: Pg.CtlAuto10.AssertEquals('0');
            458: Pg.CtlAuto10.AssertEquals('');
            459: Pg.CtlDecBlank.AssertEquals('0');
            460: Pg.CtlDecBlank.AssertEquals('');
            461: Shown := Pg.ExtInt.Value();
            462: Shown := Pg.ExtText.Value();
            463: Shown := Format(Pg.ExtInt.AsInteger(), 0, 9);
            464: Shown := Format(Pg.ExtText.AsInteger(), 0, 9);
            465: Pg.ExtInt.AssertEquals('0');
            466: Pg.ExtInt.AssertEquals('');
            467: Pg.ExtText.AssertEquals('0');
            468: Pg.ExtText.AssertEquals('');
            469: Shown := Pg.WideInt.Value();
            470: Shown := Pg.WideBlankZero.Value();
            471: Shown := Pg.WideNumsNeg.Value();
            472: Shown := Pg.WidePlaces.Value();
            473: Shown := Format(Pg.WideInt.AsInteger(), 0, 9);
            474: Shown := Format(Pg.WideBlankZero.AsInteger(), 0, 9);
            475: Shown := Format(Pg.WideNumsNeg.AsInteger(), 0, 9);
            476: Shown := Format(Pg.WidePlaces.AsDecimal(), 0, 9);
            477: Pg.WideInt.AssertEquals('0');
            478: Pg.WideInt.AssertEquals('');
            479: Pg.WideBlankZero.AssertEquals('0');
            480: Pg.WideBlankZero.AssertEquals('');
        end;
    end;

    [TryFunction]
    local procedure TryList13(var Pg: TestPage "TP Cue State List"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            481: Pg.WideNumsNeg.AssertEquals('0');
            482: Pg.WideNumsNeg.AssertEquals('');
            483: Pg.WidePlaces.AssertEquals('0');
            484: Pg.WidePlaces.AssertEquals('');
            485: Shown := Pg.LineCount.Value();
            486: Shown := Pg.HasLines.Value();
            487: Shown := Pg.FirstName.Value();
            488: Shown := Pg.LineSum.Value();
            489: Shown := Format(Pg.LineCount.AsInteger(), 0, 9);
            490: Shown := Format(Pg.HasLines.AsBoolean(), 0, 9);
            491: Shown := Format(Pg.FirstName.AsInteger(), 0, 9);
            492: Shown := Format(Pg.LineSum.AsDecimal(), 0, 9);
            493: Pg.LineCount.AssertEquals('0');
            494: Pg.LineCount.AssertEquals('');
            495: Pg.HasLines.AssertEquals('0');
            496: Pg.HasLines.AssertEquals('');
            497: Pg.FirstName.AssertEquals('0');
            498: Pg.FirstName.AssertEquals('');
            499: Pg.LineSum.AssertEquals('0');
            500: Pg.LineSum.AssertEquals('');
            501: Shown := Pg.FieldBlankZero.Value();
            502: Shown := Pg.FieldBlankNeg.Value();
            503: Shown := Pg.CtlBlankZero.Value();
            504: Shown := Pg.CtlDontBlank.Value();
            505: Shown := Pg.CtlNumsZero.Value();
            506: Shown := Pg.CtlNumsNeg.Value();
            507: Shown := Pg.CtlNumsPos.Value();
            508: Shown := Pg.CtlNumsNegZero.Value();
            509: Shown := Pg.CtlNumsZeroPos.Value();
            510: Shown := Pg.CtlIntAuto10.Value();
            511: Shown := Format(Pg.FieldBlankZero.AsInteger(), 0, 9);
            512: Shown := Format(Pg.FieldBlankNeg.AsInteger(), 0, 9);
            513: Shown := Format(Pg.CtlBlankZero.AsInteger(), 0, 9);
            514: Shown := Format(Pg.CtlDontBlank.AsInteger(), 0, 9);
            515: Shown := Format(Pg.CtlNumsZero.AsInteger(), 0, 9);
            516: Shown := Format(Pg.CtlNumsNeg.AsInteger(), 0, 9);
            517: Shown := Format(Pg.CtlNumsPos.AsInteger(), 0, 9);
            518: Shown := Format(Pg.CtlNumsNegZero.AsInteger(), 0, 9);
            519: Shown := Format(Pg.CtlNumsZeroPos.AsInteger(), 0, 9);
            520: Shown := Format(Pg.CtlIntAuto10.AsInteger(), 0, 9);
        end;
    end;

    [TryFunction]
    local procedure TryList14(var Pg: TestPage "TP Cue State List"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            521: Pg.FieldBlankZero.AssertEquals('0');
            522: Pg.FieldBlankZero.AssertEquals('');
            523: Pg.FieldBlankNeg.AssertEquals('0');
            524: Pg.FieldBlankNeg.AssertEquals('');
            525: Pg.CtlBlankZero.AssertEquals('0');
            526: Pg.CtlBlankZero.AssertEquals('');
            527: Pg.CtlDontBlank.AssertEquals('0');
            528: Pg.CtlDontBlank.AssertEquals('');
            529: Pg.CtlNumsZero.AssertEquals('0');
            530: Pg.CtlNumsZero.AssertEquals('');
            531: Pg.CtlNumsNeg.AssertEquals('0');
            532: Pg.CtlNumsNeg.AssertEquals('');
            533: Pg.CtlNumsPos.AssertEquals('0');
            534: Pg.CtlNumsPos.AssertEquals('');
            535: Pg.CtlNumsNegZero.AssertEquals('0');
            536: Pg.CtlNumsNegZero.AssertEquals('');
            537: Pg.CtlNumsZeroPos.AssertEquals('0');
            538: Pg.CtlNumsZeroPos.AssertEquals('');
            539: Pg.CtlIntAuto10.AssertEquals('0');
            540: Pg.CtlIntAuto10.AssertEquals('');
            541: Shown := Pg.FieldPlaces.Value();
            542: Shown := Pg.CtlPlaces.Value();
            543: Shown := Pg.FieldAuto.Value();
            544: Shown := Pg.CtlAuto1.Value();
            545: Shown := Pg.CtlAuto10.Value();
            546: Shown := Pg.CtlDecBlank.Value();
            547: Shown := Format(Pg.FieldPlaces.AsDecimal(), 0, 9);
            548: Shown := Format(Pg.CtlPlaces.AsDecimal(), 0, 9);
            549: Shown := Format(Pg.FieldAuto.AsDecimal(), 0, 9);
            550: Shown := Format(Pg.CtlAuto1.AsDecimal(), 0, 9);
            551: Shown := Format(Pg.CtlAuto10.AsDecimal(), 0, 9);
            552: Shown := Format(Pg.CtlDecBlank.AsDecimal(), 0, 9);
            553: Pg.FieldPlaces.AssertEquals('0');
            554: Pg.FieldPlaces.AssertEquals('');
            555: Pg.CtlPlaces.AssertEquals('0');
            556: Pg.CtlPlaces.AssertEquals('');
            557: Pg.FieldAuto.AssertEquals('0');
            558: Pg.FieldAuto.AssertEquals('');
            559: Pg.CtlAuto1.AssertEquals('0');
            560: Pg.CtlAuto1.AssertEquals('');
        end;
    end;

    [TryFunction]
    local procedure TryList15(var Pg: TestPage "TP Cue State List"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            561: Pg.CtlAuto10.AssertEquals('0');
            562: Pg.CtlAuto10.AssertEquals('');
            563: Pg.CtlDecBlank.AssertEquals('0');
            564: Pg.CtlDecBlank.AssertEquals('');
            565: Shown := Pg.ExtInt.Value();
            566: Shown := Pg.ExtText.Value();
            567: Shown := Format(Pg.ExtInt.AsInteger(), 0, 9);
            568: Shown := Format(Pg.ExtText.AsInteger(), 0, 9);
            569: Pg.ExtInt.AssertEquals('0');
            570: Pg.ExtInt.AssertEquals('');
            571: Pg.ExtText.AssertEquals('0');
            572: Pg.ExtText.AssertEquals('');
            573: Shown := Pg.WideInt.Value();
            574: Shown := Pg.WideBlankZero.Value();
            575: Shown := Pg.WideNumsNeg.Value();
            576: Shown := Pg.WidePlaces.Value();
            577: Shown := Format(Pg.WideInt.AsInteger(), 0, 9);
            578: Shown := Format(Pg.WideBlankZero.AsInteger(), 0, 9);
            579: Shown := Format(Pg.WideNumsNeg.AsInteger(), 0, 9);
            580: Shown := Format(Pg.WidePlaces.AsDecimal(), 0, 9);
            581: Pg.WideInt.AssertEquals('0');
            582: Pg.WideInt.AssertEquals('');
            583: Pg.WideBlankZero.AssertEquals('0');
            584: Pg.WideBlankZero.AssertEquals('');
            585: Pg.WideNumsNeg.AssertEquals('0');
            586: Pg.WideNumsNeg.AssertEquals('');
            587: Pg.WidePlaces.AssertEquals('0');
            588: Pg.WidePlaces.AssertEquals('');
        end;
    end;

    local procedure ReadList(var Pg: TestPage "TP Cue State List"; Cell: Integer): Text
    var
        Shown: Text;
        Done: Boolean;
    begin
        ClearLastError();
        case (Cell - 1) div 40 of
            0: Done := TryList1(Pg, Cell, Shown);
            1: Done := TryList2(Pg, Cell, Shown);
            2: Done := TryList3(Pg, Cell, Shown);
            3: Done := TryList4(Pg, Cell, Shown);
            4: Done := TryList5(Pg, Cell, Shown);
            5: Done := TryList6(Pg, Cell, Shown);
            6: Done := TryList7(Pg, Cell, Shown);
            7: Done := TryList8(Pg, Cell, Shown);
            8: Done := TryList9(Pg, Cell, Shown);
            9: Done := TryList10(Pg, Cell, Shown);
            10: Done := TryList11(Pg, Cell, Shown);
            11: Done := TryList12(Pg, Cell, Shown);
            12: Done := TryList13(Pg, Cell, Shown);
            13: Done := TryList14(Pg, Cell, Shown);
            14: Done := TryList15(Pg, Cell, Shown);
        end;
        if Done then
            exit(Shown);
        exit(Failure());
    end;

    /// Reads the cells from First on, one for each name in Cells, and compares each with its value in Expected (one value: for all).
    local procedure CheckList(var Pg: TestPage "TP Cue State List"; First: Integer; Cells: Text; Expected: Text)
    var
        Names: List of [Text];
        Values: List of [Text];
        i: Integer;
    begin
        Names := Cells.Split('|');
        Values := Expected.Split('|');
        Assert.IsTrue(Values.Count() in [1, Names.Count()], 'one value, or one for each cell');
        for i := 1 to Names.Count() do
            if Values.Count() = 1 then
                Assert.AreEqual(Values.Get(1), ReadList(Pg, First + i - 1), Names.Get(i))
            else
                Assert.AreEqual(Values.Get(i), ReadList(Pg, First + i - 1), Names.Get(i));
    end;
}
