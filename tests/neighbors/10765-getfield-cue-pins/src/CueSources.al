// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/
//   dev-itpro/developer/methods-auto/testfield/testfield-value-method
// Scope: in-scope (Cloud-compatible)
// Fixtures used: Assert; BC versions: 27.5+
//
// Area: the Value of a control in a plain and a wide cuegroup of a Card, by what the control shows (a table field, a page variable, an
// expression, a FlowField, each also from a page extension), with BlankZero and BlankNumbers on the control and on the table field, for
// twelve numbers and ordinals of an Integer, a BigInteger, a Boolean, an Option and an Enum; and a row with and without values for eight
// other types.
// Result: the type and the value alone decide. An Integer and the ordinal of an Option or an Enum show themselves, or `999+` with more
// than three characters (1000, -100); a BigInteger, a Boolean and every other type show `0`, blank or not. What the control shows, the
// page extension and the blank properties change nothing, nor does CuegroupLayout = Wide.
// local object: the field classes, the properties and the extension controls are what is under test
enum 70247 "TP Cue Kind"
{
    Extensible = false;

    value(0; V0) { }
    value(1; V1) { }
    value(2; V2) { }
    value(9; V9) { }
    value(10; V10) { }
    value(99; V99) { }
    value(100; V100) { }
    value(999; V999) { }
    value(1000; V1000) { }
}

table 70247 "TP Cue Source Row"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; "No."; Code[20]) { }
        field(10; IntValue; Integer) { }
        field(20; IntFieldZero; Integer) { BlankZero = true; }
        field(30; IntFieldNums; Integer) { BlankNumbers = BlankNegAndZero; }
        field(11; BigValue; BigInteger) { }
        field(21; BigFieldZero; BigInteger) { BlankZero = true; }
        field(31; BigFieldNums; BigInteger) { BlankNumbers = BlankNegAndZero; }
        field(12; BoolValue; Boolean) { }
        field(22; BoolFieldZero; Boolean) { BlankZero = true; }
        field(32; BoolFieldNums; Boolean) { BlankNumbers = BlankNegAndZero; }
        field(13; OptValue; Option) { OptionMembers = Zero,One,Two; }
        field(23; OptFieldZero; Option) { BlankZero = true; OptionMembers = Zero,One,Two; }
        field(33; OptFieldNums; Option) { BlankNumbers = BlankNegAndZero; OptionMembers = Zero,One,Two; }
        field(14; EnumValue; Enum "TP Cue Kind") { }
        field(24; EnumFieldZero; Enum "TP Cue Kind") { BlankZero = true; }
        field(34; EnumFieldNums; Enum "TP Cue Kind") { BlankNumbers = BlankNegAndZero; }
        field(40; TextValue; Text[30]) { }
        field(41; CodeValue; Code[20]) { }
        field(42; DateValue; Date) { }
        field(43; TimeValue; Time) { }
        field(44; DateTimeValue; DateTime) { }
        field(45; GuidValue; Guid) { }
        field(46; DurationValue; Duration) { }
        field(47; FormulaValue; DateFormula) { }
        field(50; IntFlow; Integer) { FieldClass = FlowField; CalcFormula = lookup("TP Cue Source Row".IntValue where("No." = const('LINE'))); }
        field(51; BigFlow; BigInteger) { FieldClass = FlowField; CalcFormula = lookup("TP Cue Source Row".BigValue where("No." = const('LINE'))); }
        field(52; BoolFlow; Boolean) { FieldClass = FlowField; CalcFormula = lookup("TP Cue Source Row".BoolValue where("No." = const('LINE'))); }
        field(53; OptFlow; Option) { FieldClass = FlowField; CalcFormula = lookup("TP Cue Source Row".OptValue where("No." = const('LINE'))); OptionMembers = Zero,One,Two; }
        field(54; EnumFlow; Enum "TP Cue Kind") { FieldClass = FlowField; CalcFormula = lookup("TP Cue Source Row".EnumValue where("No." = const('LINE'))); }
        field(60; SumFlow; Integer) { FieldClass = FlowField; CalcFormula = sum("TP Cue Source Row".IntValue where("No." = const('LINE'))); }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

page 70247 "TP Cue Sources"
{
    PageType = Card;
    SourceTable = "TP Cue Source Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            cuegroup(SourceCues)
            {
                field(IntField; Rec.IntValue) { }
                field(BigField; Rec.BigValue) { }
                field(BoolField; Rec.BoolValue) { }
                field(OptField; Rec.OptValue) { }
                field(EnumField; Rec.EnumValue) { }
                field(IntVar; IntVar) { }
                field(BigVar; BigVar) { }
                field(BoolVar; BoolVar) { }
                field(OptVar; OptVar) { }
                field(EnumVar; EnumVar) { }
                field(IntExpr; IntVar + 0) { }
                field(BigExpr; BigVar + 0) { }
                field(BoolExpr; not NotVar) { }
                field(OptExpr; OptOf()) { }
                field(EnumExpr; EnumOf()) { }
                field(IntFlow; Rec.IntFlow) { }
                field(BigFlow; Rec.BigFlow) { }
                field(BoolFlow; Rec.BoolFlow) { }
                field(OptFlow; Rec.OptFlow) { }
                field(EnumFlow; Rec.EnumFlow) { }
                field(SumFlow; Rec.SumFlow) { }
            }
            cuegroup(SourceWideCues)
            {
                CuegroupLayout = Wide;

                field(WideIntField; Rec.IntValue) { }
                field(WideBigField; Rec.BigValue) { }
                field(WideBoolField; Rec.BoolValue) { }
                field(WideOptField; Rec.OptValue) { }
                field(WideEnumField; Rec.EnumValue) { }
                field(WideIntVar; IntVar) { }
                field(WideBigVar; BigVar) { }
                field(WideBoolVar; BoolVar) { }
                field(WideOptVar; OptVar) { }
                field(WideEnumVar; EnumVar) { }
                field(WideIntExpr; IntVar + 0) { }
                field(WideBigExpr; BigVar + 0) { }
                field(WideBoolExpr; not NotVar) { }
                field(WideOptExpr; OptOf()) { }
                field(WideEnumExpr; EnumOf()) { }
                field(WideIntFlow; Rec.IntFlow) { }
                field(WideBigFlow; Rec.BigFlow) { }
                field(WideBoolFlow; Rec.BoolFlow) { }
                field(WideOptFlow; Rec.OptFlow) { }
                field(WideEnumFlow; Rec.EnumFlow) { }
                field(WideSumFlow; Rec.SumFlow) { }
            }
            cuegroup(FormatCues)
            {
                field(IntCtlZero; Rec.IntValue) { BlankZero = true; }
                field(BigCtlZero; Rec.BigValue) { BlankZero = true; }
                field(BoolCtlZero; Rec.BoolValue) { BlankZero = true; }
                field(OptCtlZero; Rec.OptValue) { BlankZero = true; }
                field(EnumCtlZero; Rec.EnumValue) { BlankZero = true; }
                field(IntCtlNums; Rec.IntValue) { BlankNumbers = BlankNegAndZero; }
                field(BigCtlNums; Rec.BigValue) { BlankNumbers = BlankNegAndZero; }
                field(BoolCtlNums; Rec.BoolValue) { BlankNumbers = BlankNegAndZero; }
                field(OptCtlNums; Rec.OptValue) { BlankNumbers = BlankNegAndZero; }
                field(EnumCtlNums; Rec.EnumValue) { BlankNumbers = BlankNegAndZero; }
                field(IntFieldZero; Rec.IntFieldZero) { }
                field(BigFieldZero; Rec.BigFieldZero) { }
                field(BoolFieldZero; Rec.BoolFieldZero) { }
                field(OptFieldZero; Rec.OptFieldZero) { }
                field(EnumFieldZero; Rec.EnumFieldZero) { }
                field(IntFieldNums; Rec.IntFieldNums) { }
                field(BigFieldNums; Rec.BigFieldNums) { }
                field(BoolFieldNums; Rec.BoolFieldNums) { }
                field(OptFieldNums; Rec.OptFieldNums) { }
                field(EnumFieldNums; Rec.EnumFieldNums) { }
            }
            cuegroup(FormatWideCues)
            {
                CuegroupLayout = Wide;

                field(WideIntCtlZero; Rec.IntValue) { BlankZero = true; }
                field(WideBigCtlZero; Rec.BigValue) { BlankZero = true; }
                field(WideBoolCtlZero; Rec.BoolValue) { BlankZero = true; }
                field(WideOptCtlZero; Rec.OptValue) { BlankZero = true; }
                field(WideEnumCtlZero; Rec.EnumValue) { BlankZero = true; }
                field(WideIntCtlNums; Rec.IntValue) { BlankNumbers = BlankNegAndZero; }
                field(WideBigCtlNums; Rec.BigValue) { BlankNumbers = BlankNegAndZero; }
                field(WideBoolCtlNums; Rec.BoolValue) { BlankNumbers = BlankNegAndZero; }
                field(WideOptCtlNums; Rec.OptValue) { BlankNumbers = BlankNegAndZero; }
                field(WideEnumCtlNums; Rec.EnumValue) { BlankNumbers = BlankNegAndZero; }
                field(WideIntFieldZero; Rec.IntFieldZero) { }
                field(WideBigFieldZero; Rec.BigFieldZero) { }
                field(WideBoolFieldZero; Rec.BoolFieldZero) { }
                field(WideOptFieldZero; Rec.OptFieldZero) { }
                field(WideEnumFieldZero; Rec.EnumFieldZero) { }
                field(WideIntFieldNums; Rec.IntFieldNums) { }
                field(WideBigFieldNums; Rec.BigFieldNums) { }
                field(WideBoolFieldNums; Rec.BoolFieldNums) { }
                field(WideOptFieldNums; Rec.OptFieldNums) { }
                field(WideEnumFieldNums; Rec.EnumFieldNums) { }
            }
            cuegroup(TypeCues)
            {
                field(TextType; Rec.TextValue) { }
                field(CodeType; Rec.CodeValue) { }
                field(DateType; Rec.DateValue) { }
                field(TimeType; Rec.TimeValue) { }
                field(DateTimeType; Rec.DateTimeValue) { }
                field(GuidType; Rec.GuidValue) { }
                field(DurationType; Rec.DurationValue) { }
                field(FormulaType; Rec.FormulaValue) { }
            }
            cuegroup(TypeWideCues)
            {
                CuegroupLayout = Wide;

                field(WideTextType; Rec.TextValue) { }
                field(WideCodeType; Rec.CodeValue) { }
                field(WideDateType; Rec.DateValue) { }
                field(WideTimeType; Rec.TimeValue) { }
                field(WideDateTimeType; Rec.DateTimeValue) { }
                field(WideGuidType; Rec.GuidValue) { }
                field(WideDurationType; Rec.DurationValue) { }
                field(WideFormulaType; Rec.FormulaValue) { }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        IntVar := Rec.IntValue;
        BigVar := Rec.BigValue;
        BoolVar := Rec.BoolValue;
        OptVar := Rec.OptValue;
        EnumVar := Rec.EnumValue;
        NotVar := not BoolVar;
    end;

    var
        IntVar: Integer;
        BigVar: BigInteger;
        BoolVar: Boolean;
        OptVar: Option Zero,One,Two;
        EnumVar: Enum "TP Cue Kind";
        NotVar: Boolean;

    local procedure OptOf(): Option Zero,One,Two
    begin
        exit(OptVar);
    end;

    local procedure EnumOf(): Enum "TP Cue Kind"
    begin
        exit(EnumVar);
    end;
}

pageextension 70247 "TP Cue Sources Ext" extends "TP Cue Sources"
{
    layout
    {
        addlast(Content)
        {
            cuegroup(ExtCues)
            {
                field(ExtIntField; Rec.IntValue) { }
                field(ExtBigField; Rec.BigValue) { }
                field(ExtBoolField; Rec.BoolValue) { }
                field(ExtOptField; Rec.OptValue) { }
                field(ExtEnumField; Rec.EnumValue) { }
                field(ExtIntVar; ExtIntVar) { }
                field(ExtBigVar; ExtBigVar) { }
                field(ExtBoolVar; ExtBoolVar) { }
                field(ExtOptVar; ExtOptVar) { }
                field(ExtEnumVar; ExtEnumVar) { }
                field(ExtIntFlow; Rec.IntFlow) { }
                field(ExtBigFlow; Rec.BigFlow) { }
                field(ExtBoolFlow; Rec.BoolFlow) { }
                field(ExtOptFlow; Rec.OptFlow) { }
                field(ExtEnumFlow; Rec.EnumFlow) { }
            }
            cuegroup(ExtWideCues)
            {
                CuegroupLayout = Wide;

                field(WideExtIntField; Rec.IntValue) { }
                field(WideExtBigField; Rec.BigValue) { }
                field(WideExtBoolField; Rec.BoolValue) { }
                field(WideExtOptField; Rec.OptValue) { }
                field(WideExtEnumField; Rec.EnumValue) { }
                field(WideExtIntVar; ExtIntVar) { }
                field(WideExtBigVar; ExtBigVar) { }
                field(WideExtBoolVar; ExtBoolVar) { }
                field(WideExtOptVar; ExtOptVar) { }
                field(WideExtEnumVar; ExtEnumVar) { }
                field(WideExtIntFlow; Rec.IntFlow) { }
                field(WideExtBigFlow; Rec.BigFlow) { }
                field(WideExtBoolFlow; Rec.BoolFlow) { }
                field(WideExtOptFlow; Rec.OptFlow) { }
                field(WideExtEnumFlow; Rec.EnumFlow) { }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        ExtIntVar := Rec.IntValue;
        ExtBigVar := Rec.BigValue;
        ExtBoolVar := Rec.BoolValue;
        ExtOptVar := Rec.OptValue;
        ExtEnumVar := Rec.EnumValue;
    end;

    var
        ExtIntVar: Integer;
        ExtBigVar: BigInteger;
        ExtBoolVar: Boolean;
        ExtOptVar: Option Zero,One,Two;
        ExtEnumVar: Enum "TP Cue Kind";
}

codeunit 70247 "TP Cue Source Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit Assert;

    local procedure Initialize()
    var
        Row: Record "TP Cue Source Row";
    begin
        Row.DeleteAll();
    end;

    // The row the page shows, and the row the lookups and the sum read.
    local procedure Store(Number: Integer)
    begin
        StoreAs('CARD', Number);
        StoreAs('LINE', Number);
    end;

    local procedure StoreAs(No: Code[20]; Number: Integer)
    var
        Row: Record "TP Cue Source Row";
    begin
        Row."No." := No;
        Row.IntValue := Number;
        Row.IntFieldZero := Number;
        Row.IntFieldNums := Number;
        Row.BigValue := Number;
        Row.BigFieldZero := Number;
        Row.BigFieldNums := Number;
        Row.BoolValue := Number <> 0;
        Row.BoolFieldZero := Number <> 0;
        Row.BoolFieldNums := Number <> 0;
        Row.OptValue := Number;
        Row.OptFieldZero := Number;
        Row.OptFieldNums := Number;
        if Number >= 0 then begin
            Row.EnumValue := Enum::"TP Cue Kind".FromInteger(Number);
            Row.EnumFieldZero := Row.EnumValue;
            Row.EnumFieldNums := Row.EnumValue;
        end;
        Row.Insert();
    end;

    local procedure StoreOtherTypes()
    var
        Row: Record "TP Cue Source Row";
    begin
        Row."No." := 'CARD';
        Row.TextValue := 'Alpha';
        Row.CodeValue := 'ALPHA';
        Row.DateValue := 20260401D;
        Row.TimeValue := 101500T;
        Row.DateTimeValue := CreateDateTime(20260401D, 101500T);
        Row.GuidValue := '{5d0a3e71-7c1b-4f0e-9a52-3b8f6b1c7a10}';
        Row.DurationValue := 60000;
        Evaluate(Row.FormulaValue, '<1M>');
        Row.Insert();
    end;

    local procedure Open(var Pg: TestPage "TP Cue Sources")
    begin
        Pg.OpenView();
        Pg.GoToKey('CARD');
    end;

    // Controls over table fields, in a plain cuegroup, number 0.
    [Test]
    procedure Field_Plain_0()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(0);
        Open(Pg);
        Assert.AreEqual(
            'IntField=0;BigField=0;BoolField=0;OptField=0;EnumField=0;',
            ReadField(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over table fields, in a plain cuegroup, number 2.
    [Test]
    procedure Field_Plain_2()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(2);
        Open(Pg);
        Assert.AreEqual(
            'IntField=2;BigField=0;BoolField=0;OptField=2;EnumField=2;',
            ReadField(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over table fields, in a plain cuegroup, number 1000.
    [Test]
    procedure Field_Plain_1000()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(1000);
        Open(Pg);
        Assert.AreEqual(
            'IntField=999+;BigField=0;BoolField=0;OptField=999+;EnumField=999+;',
            ReadField(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over table fields, in a wide cuegroup, number 0.
    [Test]
    procedure Field_Wide_0()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(0);
        Open(Pg);
        Assert.AreEqual(
            'WideIntField=0;WideBoolField=0;',
            ReadFieldWide(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over table fields, in a wide cuegroup, number 2.
    [Test]
    procedure Field_Wide_2()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(2);
        Open(Pg);
        Assert.AreEqual(
            'WideIntField=2;WideBoolField=0;',
            ReadFieldWide(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over table fields, in a wide cuegroup, number 1000.
    [Test]
    procedure Field_Wide_1000()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(1000);
        Open(Pg);
        Assert.AreEqual(
            'WideIntField=999+;WideBoolField=0;',
            ReadFieldWide(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over page variables, in a plain cuegroup, number 0.
    [Test]
    procedure Variable_Plain_0()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(0);
        Open(Pg);
        Assert.AreEqual(
            'IntVar=0;BigVar=0;BoolVar=0;OptVar=0;EnumVar=0;',
            ReadVariable(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over page variables, in a plain cuegroup, number 2.
    [Test]
    procedure Variable_Plain_2()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(2);
        Open(Pg);
        Assert.AreEqual(
            'IntVar=2;BigVar=0;BoolVar=0;OptVar=2;EnumVar=2;',
            ReadVariable(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over page variables, in a plain cuegroup, number 1000.
    [Test]
    procedure Variable_Plain_1000()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(1000);
        Open(Pg);
        Assert.AreEqual(
            'IntVar=999+;BigVar=0;BoolVar=0;OptVar=999+;EnumVar=999+;',
            ReadVariable(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over page variables, in a wide cuegroup, number 0.
    [Test]
    procedure Variable_Wide_0()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(0);
        Open(Pg);
        Assert.AreEqual(
            'WideIntVar=0;WideBoolVar=0;',
            ReadVariableWide(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over page variables, in a wide cuegroup, number 2.
    [Test]
    procedure Variable_Wide_2()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(2);
        Open(Pg);
        Assert.AreEqual(
            'WideIntVar=2;WideBoolVar=0;',
            ReadVariableWide(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over page variables, in a wide cuegroup, number 1000.
    [Test]
    procedure Variable_Wide_1000()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(1000);
        Open(Pg);
        Assert.AreEqual(
            'WideIntVar=999+;WideBoolVar=0;',
            ReadVariableWide(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over expressions, in a plain cuegroup, number 0.
    [Test]
    procedure Expression_Plain_0()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(0);
        Open(Pg);
        Assert.AreEqual(
            'IntExpr=0;BigExpr=0;BoolExpr=0;OptExpr=0;EnumExpr=0;',
            ReadExpression(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over expressions, in a plain cuegroup, number 2.
    [Test]
    procedure Expression_Plain_2()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(2);
        Open(Pg);
        Assert.AreEqual(
            'IntExpr=2;BigExpr=0;BoolExpr=0;OptExpr=2;EnumExpr=2;',
            ReadExpression(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over expressions, in a plain cuegroup, number 1000.
    [Test]
    procedure Expression_Plain_1000()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(1000);
        Open(Pg);
        Assert.AreEqual(
            'IntExpr=999+;BigExpr=0;BoolExpr=0;OptExpr=999+;EnumExpr=999+;',
            ReadExpression(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over expressions, in a wide cuegroup, number 0.
    [Test]
    procedure Expression_Wide_0()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(0);
        Open(Pg);
        Assert.AreEqual(
            'WideIntExpr=0;WideBoolExpr=0;',
            ReadExpressionWide(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over expressions, in a wide cuegroup, number 2.
    [Test]
    procedure Expression_Wide_2()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(2);
        Open(Pg);
        Assert.AreEqual(
            'WideIntExpr=2;WideBoolExpr=0;',
            ReadExpressionWide(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over expressions, in a wide cuegroup, number 1000.
    [Test]
    procedure Expression_Wide_1000()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(1000);
        Open(Pg);
        Assert.AreEqual(
            'WideIntExpr=999+;WideBoolExpr=0;',
            ReadExpressionWide(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over FlowFields, in a plain cuegroup, number 0.
    [Test]
    procedure FlowField_Plain_0()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(0);
        Open(Pg);
        Assert.AreEqual(
            'IntFlow=0;BigFlow=0;BoolFlow=0;OptFlow=0;EnumFlow=0;SumFlow=0;',
            ReadFlowField(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over FlowFields, in a plain cuegroup, number 2.
    [Test]
    procedure FlowField_Plain_2()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(2);
        Open(Pg);
        Assert.AreEqual(
            'IntFlow=2;BigFlow=0;BoolFlow=0;OptFlow=2;EnumFlow=2;SumFlow=2;',
            ReadFlowField(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over FlowFields, in a plain cuegroup, number 1000.
    [Test]
    procedure FlowField_Plain_1000()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(1000);
        Open(Pg);
        Assert.AreEqual(
            'IntFlow=999+;BigFlow=0;BoolFlow=0;OptFlow=999+;EnumFlow=999+;SumFlow=999+;',
            ReadFlowField(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over FlowFields, in a wide cuegroup, number 0.
    [Test]
    procedure FlowField_Wide_0()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(0);
        Open(Pg);
        Assert.AreEqual(
            'WideIntFlow=0;WideBoolFlow=0;WideSumFlow=0;',
            ReadFlowFieldWide(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over FlowFields, in a wide cuegroup, number 2.
    [Test]
    procedure FlowField_Wide_2()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(2);
        Open(Pg);
        Assert.AreEqual(
            'WideIntFlow=2;WideBoolFlow=0;WideSumFlow=2;',
            ReadFlowFieldWide(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over FlowFields, in a wide cuegroup, number 1000.
    [Test]
    procedure FlowField_Wide_1000()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(1000);
        Open(Pg);
        Assert.AreEqual(
            'WideIntFlow=999+;WideBoolFlow=0;WideSumFlow=999+;',
            ReadFlowFieldWide(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over table fields, the controls with BlankZero, in a plain cuegroup, number 0.
    [Test]
    procedure ControlBlankZero_Plain_0()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(0);
        Open(Pg);
        Assert.AreEqual(
            'IntCtlZero=0;BigCtlZero=0;BoolCtlZero=0;OptCtlZero=0;EnumCtlZero=0;',
            ReadControlBlankZero(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over table fields, the controls with BlankZero, in a plain cuegroup, number 2.
    [Test]
    procedure ControlBlankZero_Plain_2()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(2);
        Open(Pg);
        Assert.AreEqual(
            'IntCtlZero=2;BigCtlZero=0;BoolCtlZero=0;OptCtlZero=2;EnumCtlZero=2;',
            ReadControlBlankZero(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over table fields, the controls with BlankZero, in a plain cuegroup, number 1000.
    [Test]
    procedure ControlBlankZero_Plain_1000()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(1000);
        Open(Pg);
        Assert.AreEqual(
            'IntCtlZero=999+;BigCtlZero=0;BoolCtlZero=0;OptCtlZero=999+;EnumCtlZero=999+;',
            ReadControlBlankZero(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over table fields, the controls with BlankZero, in a wide cuegroup, number 0.
    [Test]
    procedure ControlBlankZero_Wide_0()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(0);
        Open(Pg);
        Assert.AreEqual(
            'WideIntCtlZero=0;WideBoolCtlZero=0;',
            ReadControlBlankZeroWide(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over table fields, the controls with BlankZero, in a wide cuegroup, number 2.
    [Test]
    procedure ControlBlankZero_Wide_2()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(2);
        Open(Pg);
        Assert.AreEqual(
            'WideIntCtlZero=2;WideBoolCtlZero=0;',
            ReadControlBlankZeroWide(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over table fields, the controls with BlankZero, in a wide cuegroup, number 1000.
    [Test]
    procedure ControlBlankZero_Wide_1000()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(1000);
        Open(Pg);
        Assert.AreEqual(
            'WideIntCtlZero=999+;WideBoolCtlZero=0;',
            ReadControlBlankZeroWide(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over table fields, the controls with BlankNumbers, in a plain cuegroup, number 0.
    [Test]
    procedure ControlBlankNumbers_Plain_0()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(0);
        Open(Pg);
        Assert.AreEqual(
            'IntCtlNums=0;BigCtlNums=0;BoolCtlNums=0;OptCtlNums=0;EnumCtlNums=0;',
            ReadControlBlankNumbers(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over table fields, the controls with BlankNumbers, in a plain cuegroup, number 2.
    [Test]
    procedure ControlBlankNumbers_Plain_2()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(2);
        Open(Pg);
        Assert.AreEqual(
            'IntCtlNums=2;BigCtlNums=0;BoolCtlNums=0;OptCtlNums=2;EnumCtlNums=2;',
            ReadControlBlankNumbers(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over table fields, the controls with BlankNumbers, in a plain cuegroup, number 1000.
    [Test]
    procedure ControlBlankNumbers_Plain_1000()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(1000);
        Open(Pg);
        Assert.AreEqual(
            'IntCtlNums=999+;BigCtlNums=0;BoolCtlNums=0;OptCtlNums=999+;EnumCtlNums=999+;',
            ReadControlBlankNumbers(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over table fields, the controls with BlankNumbers, in a wide cuegroup, number 0.
    [Test]
    procedure ControlBlankNumbers_Wide_0()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(0);
        Open(Pg);
        Assert.AreEqual(
            'WideIntCtlNums=0;WideBoolCtlNums=0;',
            ReadControlBlankNumbersWide(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over table fields, the controls with BlankNumbers, in a wide cuegroup, number 2.
    [Test]
    procedure ControlBlankNumbers_Wide_2()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(2);
        Open(Pg);
        Assert.AreEqual(
            'WideIntCtlNums=2;WideBoolCtlNums=0;',
            ReadControlBlankNumbersWide(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over table fields, the controls with BlankNumbers, in a wide cuegroup, number 1000.
    [Test]
    procedure ControlBlankNumbers_Wide_1000()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(1000);
        Open(Pg);
        Assert.AreEqual(
            'WideIntCtlNums=999+;WideBoolCtlNums=0;',
            ReadControlBlankNumbersWide(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over table fields with BlankZero, in a plain cuegroup, number 0.
    [Test]
    procedure FieldBlankZero_Plain_0()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(0);
        Open(Pg);
        Assert.AreEqual(
            'IntFieldZero=0;BigFieldZero=0;BoolFieldZero=0;OptFieldZero=0;EnumFieldZero=0;',
            ReadFieldBlankZero(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over table fields with BlankZero, in a plain cuegroup, number 2.
    [Test]
    procedure FieldBlankZero_Plain_2()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(2);
        Open(Pg);
        Assert.AreEqual(
            'IntFieldZero=2;BigFieldZero=0;BoolFieldZero=0;OptFieldZero=2;EnumFieldZero=2;',
            ReadFieldBlankZero(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over table fields with BlankZero, in a plain cuegroup, number 1000.
    [Test]
    procedure FieldBlankZero_Plain_1000()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(1000);
        Open(Pg);
        Assert.AreEqual(
            'IntFieldZero=999+;BigFieldZero=0;BoolFieldZero=0;OptFieldZero=999+;EnumFieldZero=999+;',
            ReadFieldBlankZero(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over table fields with BlankZero, in a wide cuegroup, number 0.
    [Test]
    procedure FieldBlankZero_Wide_0()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(0);
        Open(Pg);
        Assert.AreEqual(
            'WideIntFieldZero=0;WideBoolFieldZero=0;',
            ReadFieldBlankZeroWide(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over table fields with BlankZero, in a wide cuegroup, number 2.
    [Test]
    procedure FieldBlankZero_Wide_2()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(2);
        Open(Pg);
        Assert.AreEqual(
            'WideIntFieldZero=2;WideBoolFieldZero=0;',
            ReadFieldBlankZeroWide(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over table fields with BlankZero, in a wide cuegroup, number 1000.
    [Test]
    procedure FieldBlankZero_Wide_1000()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(1000);
        Open(Pg);
        Assert.AreEqual(
            'WideIntFieldZero=999+;WideBoolFieldZero=0;',
            ReadFieldBlankZeroWide(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over table fields with BlankNumbers, in a plain cuegroup, number 0.
    [Test]
    procedure FieldBlankNumbers_Plain_0()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(0);
        Open(Pg);
        Assert.AreEqual(
            'IntFieldNums=0;BigFieldNums=0;BoolFieldNums=0;OptFieldNums=0;EnumFieldNums=0;',
            ReadFieldBlankNumbers(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over table fields with BlankNumbers, in a plain cuegroup, number 2.
    [Test]
    procedure FieldBlankNumbers_Plain_2()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(2);
        Open(Pg);
        Assert.AreEqual(
            'IntFieldNums=2;BigFieldNums=0;BoolFieldNums=0;OptFieldNums=2;EnumFieldNums=2;',
            ReadFieldBlankNumbers(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over table fields with BlankNumbers, in a plain cuegroup, number 1000.
    [Test]
    procedure FieldBlankNumbers_Plain_1000()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(1000);
        Open(Pg);
        Assert.AreEqual(
            'IntFieldNums=999+;BigFieldNums=0;BoolFieldNums=0;OptFieldNums=999+;EnumFieldNums=999+;',
            ReadFieldBlankNumbers(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over table fields with BlankNumbers, in a wide cuegroup, number 0.
    [Test]
    procedure FieldBlankNumbers_Wide_0()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(0);
        Open(Pg);
        Assert.AreEqual(
            'WideIntFieldNums=0;WideBoolFieldNums=0;',
            ReadFieldBlankNumbersWide(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over table fields with BlankNumbers, in a wide cuegroup, number 2.
    [Test]
    procedure FieldBlankNumbers_Wide_2()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(2);
        Open(Pg);
        Assert.AreEqual(
            'WideIntFieldNums=2;WideBoolFieldNums=0;',
            ReadFieldBlankNumbersWide(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over table fields with BlankNumbers, in a wide cuegroup, number 1000.
    [Test]
    procedure FieldBlankNumbers_Wide_1000()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(1000);
        Open(Pg);
        Assert.AreEqual(
            'WideIntFieldNums=999+;WideBoolFieldNums=0;',
            ReadFieldBlankNumbersWide(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over table fields, the controls of a page extension, in a plain cuegroup, number 0.
    [Test]
    procedure ExtField_Plain_0()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(0);
        Open(Pg);
        Assert.AreEqual(
            'ExtIntField=0;ExtBigField=0;ExtBoolField=0;ExtOptField=0;ExtEnumField=0;',
            ReadExtField(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over table fields, the controls of a page extension, in a plain cuegroup, number 2.
    [Test]
    procedure ExtField_Plain_2()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(2);
        Open(Pg);
        Assert.AreEqual(
            'ExtIntField=2;ExtBigField=0;ExtBoolField=0;ExtOptField=2;ExtEnumField=2;',
            ReadExtField(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over table fields, the controls of a page extension, in a plain cuegroup, number 1000.
    [Test]
    procedure ExtField_Plain_1000()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(1000);
        Open(Pg);
        Assert.AreEqual(
            'ExtIntField=999+;ExtBigField=0;ExtBoolField=0;ExtOptField=999+;ExtEnumField=999+;',
            ReadExtField(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over table fields, the controls of a page extension, in a wide cuegroup, number 0.
    [Test]
    procedure ExtField_Wide_0()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(0);
        Open(Pg);
        Assert.AreEqual(
            'WideExtIntField=0;WideExtBoolField=0;',
            ReadExtFieldWide(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over table fields, the controls of a page extension, in a wide cuegroup, number 2.
    [Test]
    procedure ExtField_Wide_2()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(2);
        Open(Pg);
        Assert.AreEqual(
            'WideExtIntField=2;WideExtBoolField=0;',
            ReadExtFieldWide(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over table fields, the controls of a page extension, in a wide cuegroup, number 1000.
    [Test]
    procedure ExtField_Wide_1000()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(1000);
        Open(Pg);
        Assert.AreEqual(
            'WideExtIntField=999+;WideExtBoolField=0;',
            ReadExtFieldWide(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over variables of a page extension, in a plain cuegroup, number 0.
    [Test]
    procedure ExtVariable_Plain_0()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(0);
        Open(Pg);
        Assert.AreEqual(
            'ExtIntVar=0;ExtBigVar=0;ExtBoolVar=0;ExtOptVar=0;ExtEnumVar=0;',
            ReadExtVariable(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over variables of a page extension, in a plain cuegroup, number 2.
    [Test]
    procedure ExtVariable_Plain_2()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(2);
        Open(Pg);
        Assert.AreEqual(
            'ExtIntVar=2;ExtBigVar=0;ExtBoolVar=0;ExtOptVar=2;ExtEnumVar=2;',
            ReadExtVariable(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over variables of a page extension, in a plain cuegroup, number 1000.
    [Test]
    procedure ExtVariable_Plain_1000()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(1000);
        Open(Pg);
        Assert.AreEqual(
            'ExtIntVar=999+;ExtBigVar=0;ExtBoolVar=0;ExtOptVar=999+;ExtEnumVar=999+;',
            ReadExtVariable(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over variables of a page extension, in a wide cuegroup, number 0.
    [Test]
    procedure ExtVariable_Wide_0()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(0);
        Open(Pg);
        Assert.AreEqual(
            'WideExtIntVar=0;WideExtBoolVar=0;',
            ReadExtVariableWide(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over variables of a page extension, in a wide cuegroup, number 2.
    [Test]
    procedure ExtVariable_Wide_2()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(2);
        Open(Pg);
        Assert.AreEqual(
            'WideExtIntVar=2;WideExtBoolVar=0;',
            ReadExtVariableWide(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over variables of a page extension, in a wide cuegroup, number 1000.
    [Test]
    procedure ExtVariable_Wide_1000()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(1000);
        Open(Pg);
        Assert.AreEqual(
            'WideExtIntVar=999+;WideExtBoolVar=0;',
            ReadExtVariableWide(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over FlowFields, the controls of a page extension, in a plain cuegroup, number 0.
    [Test]
    procedure ExtFlowField_Plain_0()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(0);
        Open(Pg);
        Assert.AreEqual(
            'ExtIntFlow=0;ExtBigFlow=0;ExtBoolFlow=0;ExtOptFlow=0;ExtEnumFlow=0;',
            ReadExtFlowField(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over FlowFields, the controls of a page extension, in a plain cuegroup, number 2.
    [Test]
    procedure ExtFlowField_Plain_2()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(2);
        Open(Pg);
        Assert.AreEqual(
            'ExtIntFlow=2;ExtBigFlow=0;ExtBoolFlow=0;ExtOptFlow=2;ExtEnumFlow=2;',
            ReadExtFlowField(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over FlowFields, the controls of a page extension, in a plain cuegroup, number 1000.
    [Test]
    procedure ExtFlowField_Plain_1000()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(1000);
        Open(Pg);
        Assert.AreEqual(
            'ExtIntFlow=999+;ExtBigFlow=0;ExtBoolFlow=0;ExtOptFlow=999+;ExtEnumFlow=999+;',
            ReadExtFlowField(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over FlowFields, the controls of a page extension, in a wide cuegroup, number 0.
    [Test]
    procedure ExtFlowField_Wide_0()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(0);
        Open(Pg);
        Assert.AreEqual(
            'WideExtIntFlow=0;WideExtBoolFlow=0;',
            ReadExtFlowFieldWide(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over FlowFields, the controls of a page extension, in a wide cuegroup, number 2.
    [Test]
    procedure ExtFlowField_Wide_2()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(2);
        Open(Pg);
        Assert.AreEqual(
            'WideExtIntFlow=2;WideExtBoolFlow=0;',
            ReadExtFlowFieldWide(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls over FlowFields, the controls of a page extension, in a wide cuegroup, number 1000.
    [Test]
    procedure ExtFlowField_Wide_1000()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        Store(1000);
        Open(Pg);
        Assert.AreEqual(
            'WideExtIntFlow=999+;WideExtBoolFlow=0;',
            ReadExtFlowFieldWide(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls of eight other types in a plain cuegroup, the row blank.
    [Test]
    procedure OtherTypes_Plain_Blank()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        StoreAs('CARD', 0);
        Open(Pg);
        Assert.AreEqual(
            'TextType=0;CodeType=0;DateType=0;TimeType=0;DateTimeType=0;GuidType=0;DurationType=0;FormulaType=0;',
            ReadTypes(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls of eight other types in a plain cuegroup, the row filled.
    [Test]
    procedure OtherTypes_Plain_Filled()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        StoreOtherTypes();
        Open(Pg);
        Assert.AreEqual(
            'TextType=0;CodeType=0;DateType=0;TimeType=0;DateTimeType=0;GuidType=0;DurationType=0;FormulaType=0;',
            ReadTypes(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls of eight other types in a wide cuegroup, the row blank.
    [Test]
    procedure OtherTypes_Wide_Blank()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        StoreAs('CARD', 0);
        Open(Pg);
        Assert.AreEqual(
            'WideTextType=0;WideCodeType=0;',
            ReadTypesWide(Pg), 'Value of each control');
        Pg.Close();
    end;

    // Controls of eight other types in a wide cuegroup, the row filled.
    [Test]
    procedure OtherTypes_Wide_Filled()
    var
        Pg: TestPage "TP Cue Sources";
    begin
        Initialize();
        StoreOtherTypes();
        Open(Pg);
        Assert.AreEqual(
            'WideTextType=0;WideCodeType=0;',
            ReadTypesWide(Pg), 'Value of each control');
        Pg.Close();
    end;

    local procedure ReadField(var Pg: TestPage "TP Cue Sources") Shown: Text
    begin
        Shown += 'IntField=' + Pg.IntField.Value() + ';';
        Shown += 'BigField=' + Pg.BigField.Value() + ';';
        Shown += 'BoolField=' + Pg.BoolField.Value() + ';';
        Shown += 'OptField=' + Pg.OptField.Value() + ';';
        Shown += 'EnumField=' + Pg.EnumField.Value() + ';';
    end;

    local procedure ReadFieldWide(var Pg: TestPage "TP Cue Sources") Shown: Text
    begin
        Shown += 'WideIntField=' + Pg.WideIntField.Value() + ';';
        Shown += 'WideBoolField=' + Pg.WideBoolField.Value() + ';';
    end;

    local procedure ReadVariable(var Pg: TestPage "TP Cue Sources") Shown: Text
    begin
        Shown += 'IntVar=' + Pg.IntVar.Value() + ';';
        Shown += 'BigVar=' + Pg.BigVar.Value() + ';';
        Shown += 'BoolVar=' + Pg.BoolVar.Value() + ';';
        Shown += 'OptVar=' + Pg.OptVar.Value() + ';';
        Shown += 'EnumVar=' + Pg.EnumVar.Value() + ';';
    end;

    local procedure ReadVariableWide(var Pg: TestPage "TP Cue Sources") Shown: Text
    begin
        Shown += 'WideIntVar=' + Pg.WideIntVar.Value() + ';';
        Shown += 'WideBoolVar=' + Pg.WideBoolVar.Value() + ';';
    end;

    local procedure ReadExpression(var Pg: TestPage "TP Cue Sources") Shown: Text
    begin
        Shown += 'IntExpr=' + Pg.IntExpr.Value() + ';';
        Shown += 'BigExpr=' + Pg.BigExpr.Value() + ';';
        Shown += 'BoolExpr=' + Pg.BoolExpr.Value() + ';';
        Shown += 'OptExpr=' + Pg.OptExpr.Value() + ';';
        Shown += 'EnumExpr=' + Pg.EnumExpr.Value() + ';';
    end;

    local procedure ReadExpressionWide(var Pg: TestPage "TP Cue Sources") Shown: Text
    begin
        Shown += 'WideIntExpr=' + Pg.WideIntExpr.Value() + ';';
        Shown += 'WideBoolExpr=' + Pg.WideBoolExpr.Value() + ';';
    end;

    local procedure ReadFlowField(var Pg: TestPage "TP Cue Sources") Shown: Text
    begin
        Shown += 'IntFlow=' + Pg.IntFlow.Value() + ';';
        Shown += 'BigFlow=' + Pg.BigFlow.Value() + ';';
        Shown += 'BoolFlow=' + Pg.BoolFlow.Value() + ';';
        Shown += 'OptFlow=' + Pg.OptFlow.Value() + ';';
        Shown += 'EnumFlow=' + Pg.EnumFlow.Value() + ';';
        Shown += 'SumFlow=' + Pg.SumFlow.Value() + ';';
    end;

    local procedure ReadFlowFieldWide(var Pg: TestPage "TP Cue Sources") Shown: Text
    begin
        Shown += 'WideIntFlow=' + Pg.WideIntFlow.Value() + ';';
        Shown += 'WideBoolFlow=' + Pg.WideBoolFlow.Value() + ';';
        Shown += 'WideSumFlow=' + Pg.WideSumFlow.Value() + ';';
    end;

    local procedure ReadControlBlankZero(var Pg: TestPage "TP Cue Sources") Shown: Text
    begin
        Shown += 'IntCtlZero=' + Pg.IntCtlZero.Value() + ';';
        Shown += 'BigCtlZero=' + Pg.BigCtlZero.Value() + ';';
        Shown += 'BoolCtlZero=' + Pg.BoolCtlZero.Value() + ';';
        Shown += 'OptCtlZero=' + Pg.OptCtlZero.Value() + ';';
        Shown += 'EnumCtlZero=' + Pg.EnumCtlZero.Value() + ';';
    end;

    local procedure ReadControlBlankZeroWide(var Pg: TestPage "TP Cue Sources") Shown: Text
    begin
        Shown += 'WideIntCtlZero=' + Pg.WideIntCtlZero.Value() + ';';
        Shown += 'WideBoolCtlZero=' + Pg.WideBoolCtlZero.Value() + ';';
    end;

    local procedure ReadControlBlankNumbers(var Pg: TestPage "TP Cue Sources") Shown: Text
    begin
        Shown += 'IntCtlNums=' + Pg.IntCtlNums.Value() + ';';
        Shown += 'BigCtlNums=' + Pg.BigCtlNums.Value() + ';';
        Shown += 'BoolCtlNums=' + Pg.BoolCtlNums.Value() + ';';
        Shown += 'OptCtlNums=' + Pg.OptCtlNums.Value() + ';';
        Shown += 'EnumCtlNums=' + Pg.EnumCtlNums.Value() + ';';
    end;

    local procedure ReadControlBlankNumbersWide(var Pg: TestPage "TP Cue Sources") Shown: Text
    begin
        Shown += 'WideIntCtlNums=' + Pg.WideIntCtlNums.Value() + ';';
        Shown += 'WideBoolCtlNums=' + Pg.WideBoolCtlNums.Value() + ';';
    end;

    local procedure ReadFieldBlankZero(var Pg: TestPage "TP Cue Sources") Shown: Text
    begin
        Shown += 'IntFieldZero=' + Pg.IntFieldZero.Value() + ';';
        Shown += 'BigFieldZero=' + Pg.BigFieldZero.Value() + ';';
        Shown += 'BoolFieldZero=' + Pg.BoolFieldZero.Value() + ';';
        Shown += 'OptFieldZero=' + Pg.OptFieldZero.Value() + ';';
        Shown += 'EnumFieldZero=' + Pg.EnumFieldZero.Value() + ';';
    end;

    local procedure ReadFieldBlankZeroWide(var Pg: TestPage "TP Cue Sources") Shown: Text
    begin
        Shown += 'WideIntFieldZero=' + Pg.WideIntFieldZero.Value() + ';';
        Shown += 'WideBoolFieldZero=' + Pg.WideBoolFieldZero.Value() + ';';
    end;

    local procedure ReadFieldBlankNumbers(var Pg: TestPage "TP Cue Sources") Shown: Text
    begin
        Shown += 'IntFieldNums=' + Pg.IntFieldNums.Value() + ';';
        Shown += 'BigFieldNums=' + Pg.BigFieldNums.Value() + ';';
        Shown += 'BoolFieldNums=' + Pg.BoolFieldNums.Value() + ';';
        Shown += 'OptFieldNums=' + Pg.OptFieldNums.Value() + ';';
        Shown += 'EnumFieldNums=' + Pg.EnumFieldNums.Value() + ';';
    end;

    local procedure ReadFieldBlankNumbersWide(var Pg: TestPage "TP Cue Sources") Shown: Text
    begin
        Shown += 'WideIntFieldNums=' + Pg.WideIntFieldNums.Value() + ';';
        Shown += 'WideBoolFieldNums=' + Pg.WideBoolFieldNums.Value() + ';';
    end;

    local procedure ReadExtField(var Pg: TestPage "TP Cue Sources") Shown: Text
    begin
        Shown += 'ExtIntField=' + Pg.ExtIntField.Value() + ';';
        Shown += 'ExtBigField=' + Pg.ExtBigField.Value() + ';';
        Shown += 'ExtBoolField=' + Pg.ExtBoolField.Value() + ';';
        Shown += 'ExtOptField=' + Pg.ExtOptField.Value() + ';';
        Shown += 'ExtEnumField=' + Pg.ExtEnumField.Value() + ';';
    end;

    local procedure ReadExtFieldWide(var Pg: TestPage "TP Cue Sources") Shown: Text
    begin
        Shown += 'WideExtIntField=' + Pg.WideExtIntField.Value() + ';';
        Shown += 'WideExtBoolField=' + Pg.WideExtBoolField.Value() + ';';
    end;

    local procedure ReadExtVariable(var Pg: TestPage "TP Cue Sources") Shown: Text
    begin
        Shown += 'ExtIntVar=' + Pg.ExtIntVar.Value() + ';';
        Shown += 'ExtBigVar=' + Pg.ExtBigVar.Value() + ';';
        Shown += 'ExtBoolVar=' + Pg.ExtBoolVar.Value() + ';';
        Shown += 'ExtOptVar=' + Pg.ExtOptVar.Value() + ';';
        Shown += 'ExtEnumVar=' + Pg.ExtEnumVar.Value() + ';';
    end;

    local procedure ReadExtVariableWide(var Pg: TestPage "TP Cue Sources") Shown: Text
    begin
        Shown += 'WideExtIntVar=' + Pg.WideExtIntVar.Value() + ';';
        Shown += 'WideExtBoolVar=' + Pg.WideExtBoolVar.Value() + ';';
    end;

    local procedure ReadExtFlowField(var Pg: TestPage "TP Cue Sources") Shown: Text
    begin
        Shown += 'ExtIntFlow=' + Pg.ExtIntFlow.Value() + ';';
        Shown += 'ExtBigFlow=' + Pg.ExtBigFlow.Value() + ';';
        Shown += 'ExtBoolFlow=' + Pg.ExtBoolFlow.Value() + ';';
        Shown += 'ExtOptFlow=' + Pg.ExtOptFlow.Value() + ';';
        Shown += 'ExtEnumFlow=' + Pg.ExtEnumFlow.Value() + ';';
    end;

    local procedure ReadExtFlowFieldWide(var Pg: TestPage "TP Cue Sources") Shown: Text
    begin
        Shown += 'WideExtIntFlow=' + Pg.WideExtIntFlow.Value() + ';';
        Shown += 'WideExtBoolFlow=' + Pg.WideExtBoolFlow.Value() + ';';
    end;

    local procedure ReadTypes(var Pg: TestPage "TP Cue Sources") Shown: Text
    begin
        Shown += 'TextType=' + Pg.TextType.Value() + ';';
        Shown += 'CodeType=' + Pg.CodeType.Value() + ';';
        Shown += 'DateType=' + Pg.DateType.Value() + ';';
        Shown += 'TimeType=' + Pg.TimeType.Value() + ';';
        Shown += 'DateTimeType=' + Pg.DateTimeType.Value() + ';';
        Shown += 'GuidType=' + Pg.GuidType.Value() + ';';
        Shown += 'DurationType=' + Pg.DurationType.Value() + ';';
        Shown += 'FormulaType=' + Pg.FormulaType.Value() + ';';
    end;

    local procedure ReadTypesWide(var Pg: TestPage "TP Cue Sources") Shown: Text
    begin
        Shown += 'WideTextType=' + Pg.WideTextType.Value() + ';';
        Shown += 'WideCodeType=' + Pg.WideCodeType.Value() + ';';
    end;
}
